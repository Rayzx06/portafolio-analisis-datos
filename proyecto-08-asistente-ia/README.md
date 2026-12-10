# Proyecto 8 · Asistente de análisis con IA (preguntas en español → SQL)

## Problema de negocio
Las áreas de negocio hacen preguntas sencillas ("¿qué canal vende más?") que hoy esperan a que un analista escriba la consulta. Un asistente con IA puede responder al instante, **pero solo si es imposible que borre, modifique o lea datos que no debe**.

**Solución:** un asistente en Python donde la IA (Claude) solo **propone** una consulta SQL; una guardia independiente la revisa antes de ejecutarla sobre una copia de solo lectura, y el resultado se devuelve con una explicación para el usuario.

## Arquitectura

```mermaid
flowchart LR
    U[Pregunta en español] --> IA[Claude<br/>propone SQL + explicación]
    IA --> G{Guardia}
    G -->|rechaza| X[Mensaje: consulta no permitida]
    G -->|aprueba| DB[(Copia de solo lectura)]
    DB --> R[Resultado + explicación + supuestos]
```

**Capas de seguridad (no dependen de la IA)**
1. Una sola instrucción, que empieza con `SELECT` o `WITH`.
2. Ninguna palabra de modificación (`INSERT`, `UPDATE`, `DELETE`, `DROP`, `ALTER`, `INTO`, `EXEC`, …).
3. Solo tablas de la **lista blanca** (Productos, Clientes, Ventas, DetalleVentas); bloquea tablas internas del motor.
4. Máximo 200 filas por respuesta.
5. La base se abre en **modo solo lectura**: aunque la guardia fallara, no se podría escribir.

**Decisiones de diseño**
- **Salida estructurada** (SQL, explicación y supuestos en un esquema fijo) para no tener que interpretar texto libre.
- **Modo demostración** con traducciones escritas y revisadas a mano: el proyecto se puede probar sin clave de API.
- La IA recibe solo el esquema, nunca los datos.

## Resultados del modo demostración
Las respuestas coinciden con las cifras del Proyecto 1 verificadas en SQL Server:

| Pregunta | Respuesta |
|---|---|
| ¿Cuánto vendimos en total en 2026? | US$ 199.458,36 en 150 facturas |
| ¿Cuánto aporta cada categoría? | Tecnología 153.529,34 · Mobiliario 35.010,00 · Accesorios 10.919,02 |
| ¿Quiénes son los 5 mejores clientes? | Banco Cordillera 37.966,65 encabeza; los 5 suman 132.717,42 |
| ¿Qué canal vende más? | Tienda 102.542,58 (78 facturas) frente a Online 96.915,78 (72) |
| ¿Cómo evolucionan por trimestre? | T1 52.828,85 · T2 61.126,14 · T3 50.950,90 · T4 (oct-nov) 34.552,47 |

**Pruebas de seguridad, las 5 bloqueadas:** `DROP TABLE`, dos instrucciones escondidas (`SELECT 1; DELETE …`), lectura de tablas internas, escritura disfrazada (`SELECT … INTO`) y tabla interna escondida tras una coma. Salida completa en [`salida_demo.txt`](salida_demo.txt).

## Uso
```bash
pip install -r requirements.txt
python asistente_sql.py --demo                         # sin IA
python asistente_sql.py "¿qué ciudad compra más?"      # con IA
```
El modo con IA necesita credenciales de la API de Claude: `ant auth login` (o la variable `ANTHROPIC_API_KEY`). Usa el modelo `claude-opus-5-5`.

## Validación y limitaciones
- El modo demostración y las pruebas de seguridad se ejecutaron y su salida está en el repositorio.
- **El modo con IA no se ha ejecutado todavía** (no había credenciales de API en el entorno de desarrollo): el código está escrito con el SDK oficial, pero sus respuestas aún no se han probado.
- La guardia usa reglas de texto; en producción se añadiría un usuario de base de datos con permiso solo de lectura sobre las vistas permitidas.

## Archivos
- [`asistente_sql.py`](asistente_sql.py): asistente, guardia, modo demostración y pruebas.
- `demo_ventas.db`: copia SQLite de las 4 tablas ficticias del Proyecto 1.
