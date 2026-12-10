# Proyecto 1 · Sistema de análisis de ventas

## Problema de negocio
Una distribuidora de tecnología y mobiliario de oficina guardaba sus ventas en varios Excel. Gerencia preguntaba siempre lo mismo: **cuánto vendemos, qué productos y clientes generan más ingresos y cómo evoluciona la tendencia**, y cada respuesta se armaba a mano.

**Solución:** una base de datos en SQL Server como fuente única y un tablero de Power BI conectado a ella.

## Arquitectura

```mermaid
flowchart LR
    A[Datos de ventas] --> B[(SQL Server<br/>VentasAcademia)]
    B --> C[Modelo Power BI<br/>estrella + Calendario]
    C --> D[Tablero de ventas]
```

### Modelo de datos (estrella)

```mermaid
erDiagram
    Clientes ||--o{ Ventas : "realiza"
    Ventas ||--o{ DetalleVentas : "contiene"
    Productos ||--o{ DetalleVentas : "se vende en"
    Calendario ||--o{ Ventas : "fecha"
```

| Tabla | Tipo | Filas | Contenido |
|-------|------|-------|-----------|
| Productos | Dimensión | 9 | Catálogo con categoría y precio |
| Clientes | Dimensión | 12 | Ciudad y segmento (Corporativo, Pyme, Consumidor) |
| Ventas | Cabecera | 150 | Una fila por factura: cliente, fecha y canal |
| DetalleVentas | Hechos | 304 | Una fila por producto vendido: cantidad y precio |

**Decisiones de diseño**
- Se separa la cabecera (`Ventas`) del detalle (`DetalleVentas`) para no repetir cliente y fecha en cada línea.
- `DetalleVentas.PrecioUnitario` guarda el precio **al momento de la venta**, así un cambio de catálogo no altera el histórico.
- Las claves foráneas impiden registrar ventas de productos o clientes inexistentes.

## SQL
Script: [`sql/01_crear_base_y_datos.sql`](sql/01_crear_base_y_datos.sql). Crea la base, las tablas y los datos, y es re-ejecutable.

Ejemplo, ingresos por categoría:
```sql
SELECT p.Categoria,
       SUM(d.Cantidad * d.PrecioUnitario) AS Ingresos,
       SUM(d.Cantidad)                    AS UnidadesVendidas
FROM dbo.DetalleVentas AS d
JOIN dbo.Productos     AS p ON p.ProductoID = d.ProductoID
GROUP BY p.Categoria
ORDER BY Ingresos DESC;
```

## Power BI
Medidas DAX: [`powerbi/medidas.dax`](powerbi/medidas.dax)

| Medida | Qué calcula |
|--------|-------------|
| Ingresos | `SUMX` de cantidad × precio por línea |
| Numero Ventas | Facturas distintas (`DISTINCTCOUNT`) |
| Ticket Promedio | Ingresos / Numero Ventas |
| Ingresos Mes Anterior | `CALCULATE` + `DATEADD(-1, MONTH)` |
| Variacion % | Cambio frente al mes anterior |

**Tablero:** indicadores generales, ingresos por categoría, ingresos por cliente, tendencia mensual frente al mes anterior y segmentadores por categoría y ciudad.

![Tablero de ventas en Power BI, estilo informe estadístico](img/tablero.png)

## Resultados (validados SQL = Power BI)

| Indicador | Valor |
|-----------|-------|
| Ingresos totales | 199,458.36 |
| Número de ventas | 150 |
| Ticket promedio | 1,329.72 |
| Ingresos Tecnología | 153,529.34 (77 %) |
| Mejor mes | Mayo: 32,376.77 (+124.0 % vs. abril) |
| Peor mes | Septiembre: 6,205.58 |

**Hallazgos**
- Tecnología concentra el 77 % de los ingresos.
- Los 4 principales clientes son corporativos; Banco Cordillera lidera con 37,966.65.
- Septiembre muestra una caída fuerte. En un caso real, primero se validaría que no falten datos antes de buscar una causa de negocio.

## Errores corregidos y aprendizajes
- Un eje de tiempo ordenado por valor dibuja una tendencia falsa: siempre se ordena cronológicamente.
- Las tarjetas resumían cifras ("1.33 mil"); se usó una tabla que respeta el formato de la medida.
- En SSMS hay que ejecutar sentencias completas: una selección parcial produce errores de sintaxis.
