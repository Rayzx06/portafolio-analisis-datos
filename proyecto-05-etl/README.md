# Proyecto 5 · Automatización ETL con validaciones

## Problema de negocio
Cada mes las sucursales envían un archivo CSV de ventas hecho a mano, con errores: fechas imposibles, precios con símbolos, cantidades escritas en letras, filas repetidas. Cargarlo tal cual ensucia la base; revisarlo a mano toma horas.

**Solución:** un proceso ETL en SQL Server que carga el archivo a una tabla de paso, valida cada fila con reglas explícitas, separa lo válido de lo rechazado (con su motivo) y deja una bitácora de cada carga.

## Arquitectura

```mermaid
flowchart LR
    F[CSV de sucursales] -->|BULK INSERT / Power Query| S[(stg_VentasArchivo<br/>todo texto)]
    S --> P[usp_ProcesarArchivoVentas]
    P --> L[(VentasLimpias<br/>tipadas)]
    P --> R[(Rechazos<br/>con motivo)]
    P --> B[(BitacoraCargas)]
```

**Reglas, en orden** (la primera que falla es el motivo): fecha `dd/mm/aaaa` válida → producto existente → cantidad entera mayor que 0 → precio mayor que 0 → ticket no repetido.

**Decisiones de diseño**
- **Staging todo en texto:** ninguna fila falla al importar; los errores se detectan después, con calma.
- **`TRY_CONVERT`** en lugar de `CONVERT`: un valor inválido devuelve NULL en vez de detener la carga. `NULLIF` evita que un texto vacío se convierta en 1900-01-01 o en 0.
- **Duplicados con `ROW_NUMBER()`** por número de ticket: se acepta la primera aparición.
- **Idempotente:** si se ejecuta dos veces con el mismo archivo no duplica nada (la 2.ª carga inserta 0 filas).
- **Transacción con `TRY/CATCH`:** si algo falla, no queda nada a medias y la bitácora guarda el error.

## Resultados (archivo de diciembre de 2026)

| Carga | Filas leídas | Cargadas | Rechazadas | Estado |
|---|---|---|---|---|
| 1 | 124 | 108 | 16 | OK |
| 2 (repetida) | 124 | 0 | 0 | OK |

- Rechazos: fecha inválida 4, fila duplicada 4, cantidad inválida 3, producto inexistente 3, precio inválido 2.
- Importe válido: **US$ 81.535,07** (La Paz 28.491,37; Cochabamba 27.557,84; Santa Cruz 25.485,86).
- La consulta 3 entrega la lista de filas rechazadas con su valor original, lista para devolver a cada sucursal.

![Figura 1](img/figura1.png)

## Validación
Lógica comprobada primero en Python y después **ejecutada en SQL Server 2025 Express**: bitácora, motivos, detalle de las 16 filas e importes por sucursal coinciden.

## Archivos
- [`sql/proyecto5_etl.sql`](sql/proyecto5_etl.sql): tablas, procedimiento, carga de ejemplo y consultas.
- [`datos/ventas_sucursales_2026-12.csv`](datos/ventas_sucursales_2026-12.csv): el archivo ficticio con errores a propósito (separador `;`).
