# Proyecto 2 · Control de inventarios y alertas

## Problema de negocio
Con el Proyecto 1 la empresa ya sabe **qué vende**. La siguiente pregunta es operativa: **cuánto queda en bodega, qué hay que pedir antes de quedarse sin stock y dónde hay dinero inmovilizado en productos que no rotan**.

**Solución:** un kárdex en SQL Server alimentado por las ventas reales, una vista que calcula el estado de cada producto, un procedimiento almacenado de alertas y una página de Power BI con semáforo.

## Arquitectura

```mermaid
flowchart LR
    A[DetalleVentas<br/>Proyecto 1] -->|INSERT ... SELECT| C[(MovimientosInventario<br/>kárdex)]
    B[Órdenes de compra] --> C
    D[(Inventario<br/>parámetros)] --> E[vw_EstadoInventario]
    C --> E
    E --> F[usp_AlertasInventario]
    E --> G[Power BI<br/>Informe de inventario]
```

| Objeto | Tipo | Filas | Contenido |
|--------|------|-------|-----------|
| Inventario | Tabla | 9 | Costo, stock inicial, stock de seguridad y días de entrega por producto |
| MovimientosInventario | Tabla (kárdex) | 360 | 56 entradas (compras) y 304 salidas (generadas desde las ventas) |
| vw_EstadoInventario | Vista | 9 | Stock actual, punto de reposición, cobertura, rotación, clase ABC y estado |
| usp_AlertasInventario | Procedimiento | — | Qué pedir y cuánto; parámetro `@SoloCriticos` |

**Decisiones de diseño**
- Las salidas **no se escriben a mano**: se generan con `INSERT ... SELECT` desde `DetalleVentas`, así el inventario siempre cuadra con las ventas.
- Control de calidad con función ventana (`SUM() OVER`): el saldo día a día de ningún producto puede quedar negativo.
- La lógica de negocio vive en la **vista**, no en Power BI: cualquier herramienta que la lea obtiene las mismas cifras.

## Reglas de cálculo
- **Demanda diaria** = unidades vendidas ÷ 334 días (1-ene al 30-nov-2026).
- **Punto de reposición** = ⌈demanda diaria × días de entrega⌉ + stock de seguridad.
- **Cobertura** = stock actual ÷ demanda diaria (días que alcanza el stock).
- **Rotación** = unidades vendidas ÷ promedio entre stock inicial y final.
- **Clase ABC** por ingresos acumulados: A hasta 80 %, B hasta 95 %, C el resto.
- **Estado**: Crítico (stock ≤ seguridad), Reponer (stock ≤ punto de reposición), Exceso (más de 180 días de cobertura), Normal.
- **Cantidad a pedir** = punto de reposición + 30 días de venta − stock actual.

## Resultados (al 30 de noviembre de 2026)
| Indicador | Valor |
|-----------|-------|
| Valor del inventario | US$ 20,272.36 |
| Productos en alerta | 3 |
| Valor en exceso | US$ 662.40 |

- **Laptop Pro 14** (clase A, el producto que más ingresa) está en **estado crítico**: 2 unidades; hay que pedir 10.
- **Impresora láser** y **Silla de oficina** deben reponerse (pedir 8 cada una).
- **Teclado inalámbrico** tiene 210.9 días de cobertura: capital inmovilizado en un producto clase C.

![Informe de inventario en Power BI](img/tablero.png)

## Validación
Cada cifra del tablero se comparó con la consulta SQL equivalente ejecutada en SQL Server: las 9 filas de la vista, los totales por clase ABC y los tres indicadores de la franja coinciden.

## Power BI
- Vista y kárdex importados desde SQL Server; relaciones con `Productos` y `Calendario`.
- Medidas DAX: `Valor Inventario`, `Productos en Alerta`, `Valor en Exceso`, `Rotacion Global`, `Cantidad Sugerida`, `Stock al Cierre` y `Color Estado` (formato condicional del semáforo).
- Estilo de informe estadístico: tablas y figuras numeradas, títulos que responden qué, dónde y cuándo, y nota con la fuente.

## Archivos
- [`sql/proyecto2_inventarios.sql`](sql/proyecto2_inventarios.sql): tablas, datos ficticios, vista, procedimiento y consultas de análisis.
