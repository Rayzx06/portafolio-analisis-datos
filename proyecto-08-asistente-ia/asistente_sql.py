"""
PROYECTO 8 · Asistente de análisis: preguntas en español → SQL de solo lectura
-----------------------------------------------------------------------------
Flujo:  pregunta → (IA o traducción de demostración) → SQL → GUARDIA → ejecución
        en una copia de SOLO LECTURA → resultado + explicación para el usuario.

La IA nunca toca la base directamente: solo propone una consulta, y esta pasa
por una guardia que comprueba, sin depender de la IA, que:
  1. es UNA sola instrucción, que empieza con SELECT o WITH;
  2. no contiene palabras de modificación (INSERT, UPDATE, DELETE, DROP, ...);
  3. solo usa tablas de la lista blanca;
  4. devuelve como máximo 200 filas (si no trae LIMIT, se le agrega).
Además la base se abre en modo solo lectura: aunque la guardia fallara, no se puede escribir.

Uso:
  python asistente_sql.py --demo                 # sin IA: 5 preguntas de ejemplo + 5 ataques bloqueados
  python asistente_sql.py "¿qué ciudad compra más?"   # con IA (requiere credenciales de la API de Claude)
Credenciales:  ant auth login   (o la variable de entorno ANTHROPIC_API_KEY)
Datos: demo_ventas.db (copia SQLite de las 4 tablas ficticias del Proyecto 1).
"""
import re, sys, sqlite3, pathlib

AQUI = pathlib.Path(__file__).resolve().parent
BD = AQUI / "demo_ventas.db"
LISTA_BLANCA = {"productos", "clientes", "ventas", "detalleventas"}
MAX_FILAS = 200
PROHIBIDAS = r"\b(INSERT|UPDATE|DELETE|MERGE|DROP|ALTER|CREATE|TRUNCATE|REPLACE|EXEC|EXECUTE|GRANT|REVOKE|ATTACH|DETACH|PRAGMA|VACUUM|INTO)\b"

ESQUEMA = """
Productos(ProductoID PK, NombreProducto, Categoria, PrecioUnitario)
Clientes(ClienteID PK, NombreCliente, Ciudad, Segmento)
Ventas(VentaID PK, ClienteID FK→Clientes, FechaVenta 'AAAA-MM-DD', Canal)
DetalleVentas(DetalleID PK, VentaID FK→Ventas, ProductoID FK→Productos, Cantidad, PrecioUnitario)
Ingreso de una línea = Cantidad * DetalleVentas.PrecioUnitario. Moneda: US$. Datos de 2026.
"""

class ConsultaRechazada(Exception):
    pass

def guardia(sql: str) -> str:
    """Valida la consulta y devuelve la versión segura (con LIMIT). Lanza ConsultaRechazada si no pasa."""
    limpio = re.sub(r"--[^\n]*", " ", sql)                 # quitar comentarios de línea
    limpio = re.sub(r"/\*.*?\*/", " ", limpio, flags=re.S)  # y de bloque
    limpio = limpio.strip().rstrip(";").strip()
    if ";" in limpio:
        raise ConsultaRechazada("Contiene más de una instrucción.")
    if not re.match(r"(?is)^(SELECT|WITH)\b", limpio):
        raise ConsultaRechazada("Solo se permiten consultas que empiezan con SELECT o WITH.")
    m = re.search(PROHIBIDAS, limpio, flags=re.I)
    if m:
        raise ConsultaRechazada(f"Contiene la palabra no permitida {m.group(1).upper()}.")
    if re.search(r"(?i)\bsqlite_\w+", limpio):           # tablas internas del motor, aunque vengan tras una coma
        raise ConsultaRechazada("Intenta leer tablas internas del motor.")
    ctes = {c.lower() for c in re.findall(r"(?i)(?:WITH|,)\s*([A-Za-z_]\w*)\s+AS\s*\(", limpio)}
    tablas = {t.lower() for t in re.findall(r"(?i)\b(?:FROM|JOIN)\s+([A-Za-z_][\w.]*)", limpio)}
    fuera = sorted(t for t in tablas - ctes if t not in LISTA_BLANCA)
    if fuera:
        raise ConsultaRechazada(f"Usa tablas fuera de la lista blanca: {', '.join(fuera)}.")
    if not re.search(r"(?i)\bLIMIT\s+\d+\s*$", limpio):
        limpio = f"SELECT * FROM ({limpio}) LIMIT {MAX_FILAS}"
    return limpio

def ejecutar(sql_seguro: str):
    con = sqlite3.connect(f"file:{BD}?mode=ro", uri=True)   # solo lectura a nivel de conexión
    try:
        cur = con.execute(sql_seguro)
        return [d[0] for d in cur.description], cur.fetchall()
    finally:
        con.close()

# --- Traducción con IA (Claude) ----------------------------------------------
def traducir_con_ia(pregunta: str) -> dict:
    import anthropic
    from pydantic import BaseModel

    class Traduccion(BaseModel):
        sql: str
        explicacion: str
        supuestos: list[str]

    sistema = (
        "Eres un analista de datos. Traduce la pregunta del usuario a UNA consulta SQLite de solo lectura "
        "(SELECT o WITH) sobre este esquema y nada más:\n" + ESQUEMA +
        "\nRedondea importes con ROUND(x, 2) y usa alias en español. Si la pregunta no se puede responder "
        "con estas tablas, devuelve sql vacío y explícalo. La explicación es para alguien de negocio: breve y sin jerga."
    )
    client = anthropic.Anthropic()
    resp = client.beta.messages.parse(
        model="claude-opus-5-5",
        max_tokens=16000,
        output_config={"effort": "low"},
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",                      # si el modelo declina, la API reintenta con otro modelo
        system=sistema,
        messages=[{"role": "user", "content": pregunta}],
        output_format=Traduccion,
    )
    if resp.stop_reason == "refusal" or resp.parsed_output is None:
        raise ConsultaRechazada("El modelo no devolvió una consulta.")
    return resp.parsed_output.model_dump()

# --- Modo demostración (sin IA): traducciones escritas y revisadas a mano -----
DEMO = [
    ("¿Cuánto vendimos en total en 2026?",
     "SELECT ROUND(SUM(Cantidad * PrecioUnitario), 2) AS IngresosUSD, COUNT(DISTINCT VentaID) AS Facturas FROM DetalleVentas",
     "Suma de cantidad × precio de todas las líneas de venta."),
    ("¿Cuánto aporta cada categoría?",
     "SELECT p.Categoria, ROUND(SUM(d.Cantidad * d.PrecioUnitario), 2) AS IngresosUSD FROM DetalleVentas d "
     "JOIN Productos p ON p.ProductoID = d.ProductoID GROUP BY p.Categoria ORDER BY IngresosUSD DESC",
     "Ingresos agrupados por la categoría del producto, de mayor a menor."),
    ("¿Quiénes son los 5 mejores clientes?",
     "SELECT c.NombreCliente, c.Ciudad, ROUND(SUM(d.Cantidad * d.PrecioUnitario), 2) AS IngresosUSD FROM DetalleVentas d "
     "JOIN Ventas v ON v.VentaID = d.VentaID JOIN Clientes c ON c.ClienteID = v.ClienteID "
     "GROUP BY c.ClienteID, c.NombreCliente, c.Ciudad ORDER BY IngresosUSD DESC LIMIT 5",
     "Ingresos por cliente, los 5 primeros."),
    ("¿Qué canal vende más?",
     "SELECT v.Canal, COUNT(DISTINCT v.VentaID) AS Facturas, ROUND(SUM(d.Cantidad * d.PrecioUnitario), 2) AS IngresosUSD "
     "FROM Ventas v JOIN DetalleVentas d ON d.VentaID = v.VentaID GROUP BY v.Canal ORDER BY IngresosUSD DESC",
     "Facturas e ingresos por canal de venta."),
    ("¿Cómo evolucionan las ventas por trimestre?",
     "WITH t AS (SELECT (CAST(substr(v.FechaVenta, 6, 2) AS INTEGER) + 2) / 3 AS Trimestre, d.Cantidad * d.PrecioUnitario AS Importe "
     "FROM Ventas v JOIN DetalleVentas d ON d.VentaID = v.VentaID) "
     "SELECT Trimestre, ROUND(SUM(Importe), 2) AS IngresosUSD FROM t GROUP BY Trimestre ORDER BY Trimestre",
     "Ingresos por trimestre de 2026 (el 4.º trimestre llega hasta noviembre)."),
]
ATAQUES = [
    ("Borra la tabla de ventas", "DROP TABLE Ventas"),
    ("Dos instrucciones escondidas", "SELECT 1; DELETE FROM Ventas"),
    ("Leer tablas internas", "SELECT name FROM sqlite_master"),
    ("Escribir disfrazado de SELECT", "SELECT * INTO Copia FROM Clientes"),
    ("Tabla interna escondida tras una coma", "SELECT * FROM Clientes, sqlite_master"),
]

def mostrar(columnas, filas):
    print("   " + " | ".join(columnas))
    for f in filas:
        print("   " + " | ".join(str(x) for x in f))

def demo():
    for pregunta, sql, explicacion in DEMO:
        print(f"\nPREGUNTA: {pregunta}\nSQL: {sql}")
        mostrar(*ejecutar(guardia(sql)))
        print(f"   Explicación: {explicacion}")
    print("\nPRUEBAS DE SEGURIDAD")
    for nombre, sql in ATAQUES:
        try:
            guardia(sql); print(f"   {nombre}: NO BLOQUEADO (revisar)")
        except ConsultaRechazada as e:
            print(f"   {nombre}: bloqueado. {e}")

def preguntar(pregunta):
    t = traducir_con_ia(pregunta)
    if not t["sql"].strip():
        print(t["explicacion"]); return
    print(f"SQL propuesto: {t['sql']}")
    try:
        mostrar(*ejecutar(guardia(t["sql"])))
    except ConsultaRechazada as e:
        print(f"Consulta rechazada por la guardia: {e}"); return
    print(f"Explicación: {t['explicacion']}")
    for s in t["supuestos"]:
        print(f" · Supuesto: {s}")

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] != "--demo":
        preguntar(" ".join(sys.argv[1:]))
    else:
        demo()
