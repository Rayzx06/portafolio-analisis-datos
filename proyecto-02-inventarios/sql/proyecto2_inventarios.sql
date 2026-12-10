/* =====================================================================
   PROYECTO 2 · CONTROL DE INVENTARIOS Y ALERTAS
   Base: VentasAcademia (la misma del Proyecto 1; ejecuta antes
         proyecto1_ventas_completo.sql si aún no la tienes).
   Datos: 100 % ficticios. Periodo: 1-ene-2026 al 30-nov-2026 (334 días).
   Cómo ejecutarlo: abre este archivo en SSMS y pulsa F5 (todo el script).
   ===================================================================== */
USE VentasAcademia;
GO

-- BLOQUE 1 · Limpiar objetos del Proyecto 2 si ya existían
--   (solo borra lo de este proyecto; las tablas del Proyecto 1 no se tocan)
DROP PROCEDURE IF EXISTS dbo.usp_AlertasInventario;
DROP VIEW      IF EXISTS dbo.vw_EstadoInventario;
DROP TABLE     IF EXISTS dbo.MovimientosInventario;
DROP TABLE     IF EXISTS dbo.Inventario;
GO

-- BLOQUE 2 · Crear tablas
-- Inventario: una fila por producto con sus parámetros de reposición
CREATE TABLE dbo.Inventario (
    ProductoID     INT           NOT NULL PRIMARY KEY
                                 REFERENCES dbo.Productos(ProductoID),
    CostoUnitario  DECIMAL(10,2) NOT NULL,   -- lo que nos cuesta comprarlo
    StockInicial   INT           NOT NULL,   -- unidades al 1-ene-2026
    StockSeguridad INT           NOT NULL,   -- colchón mínimo ante imprevistos
    DiasEntrega    INT           NOT NULL    -- días que tarda el proveedor
);

-- MovimientosInventario: el "kárdex". Cada entrada (compra) o salida (venta)
CREATE TABLE dbo.MovimientosInventario (
    MovimientoID    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,  -- se numera solo
    ProductoID      INT           NOT NULL REFERENCES dbo.Productos(ProductoID),
    FechaMovimiento DATE          NOT NULL,
    TipoMovimiento  NVARCHAR(10)  NOT NULL
                    CHECK (TipoMovimiento IN (N'Entrada', N'Salida')),
    Cantidad        INT           NOT NULL CHECK (Cantidad > 0),
    Referencia      NVARCHAR(20)  NOT NULL,  -- orden de compra o número de venta
    DetalleID       INT           NULL REFERENCES dbo.DetalleVentas(DetalleID)
);
GO

-- BLOQUE 3 · Parámetros de inventario por producto
INSERT INTO dbo.Inventario (ProductoID, CostoUnitario, StockInicial, StockSeguridad, DiasEntrega) VALUES
    (1, 875.00, 12, 3, 21),
    (2, 224.35, 6, 4, 14),
    (3, 27.60, 6, 4, 10),
    (4, 17.95, 8, 5, 10),
    (5, 147.00, 10, 5, 20),
    (6, 336.00, 10, 3, 25),
    (7, 45.00, 8, 5, 12),
    (8, 209.99, 6, 3, 14),
    (9, 700.00, 6, 3, 21);
GO

-- BLOQUE 4 · Entradas: órdenes de compra recibidas (56 recepciones)
INSERT INTO dbo.MovimientosInventario (ProductoID, FechaMovimiento, TipoMovimiento, Cantidad, Referencia) VALUES
    (3, '2026-01-11', N'Entrada', 28, N'OC-2026-001'),
    (4, '2026-01-11', N'Entrada', 8, N'OC-2026-002'),
    (7, '2026-01-13', N'Entrada', 10, N'OC-2026-003'),
    (2, '2026-01-15', N'Entrada', 16, N'OC-2026-004'),
    (8, '2026-01-15', N'Entrada', 8, N'OC-2026-005'),
    (5, '2026-01-21', N'Entrada', 12, N'OC-2026-006'),
    (9, '2026-01-22', N'Entrada', 10, N'OC-2026-007'),
    (7, '2026-01-26', N'Entrada', 10, N'OC-2026-008'),
    (1, '2026-02-18', N'Entrada', 8, N'OC-2026-009'),
    (6, '2026-02-24', N'Entrada', 8, N'OC-2026-010'),
    (8, '2026-02-24', N'Entrada', 8, N'OC-2026-011'),
    (4, '2026-03-06', N'Entrada', 8, N'OC-2026-012'),
    (9, '2026-03-12', N'Entrada', 10, N'OC-2026-013'),
    (7, '2026-03-17', N'Entrada', 10, N'OC-2026-014'),
    (6, '2026-04-05', N'Entrada', 8, N'OC-2026-015'),
    (7, '2026-04-07', N'Entrada', 10, N'OC-2026-016'),
    (2, '2026-04-14', N'Entrada', 16, N'OC-2026-017'),
    (1, '2026-04-20', N'Entrada', 8, N'OC-2026-018'),
    (5, '2026-04-20', N'Entrada', 12, N'OC-2026-019'),
    (4, '2026-04-22', N'Entrada', 8, N'OC-2026-020'),
    (8, '2026-05-14', N'Entrada', 8, N'OC-2026-021'),
    (9, '2026-05-14', N'Entrada', 10, N'OC-2026-022'),
    (7, '2026-05-16', N'Entrada', 10, N'OC-2026-023'),
    (6, '2026-05-26', N'Entrada', 8, N'OC-2026-024'),
    (8, '2026-05-29', N'Entrada', 8, N'OC-2026-025'),
    (5, '2026-06-03', N'Entrada', 12, N'OC-2026-026'),
    (4, '2026-06-06', N'Entrada', 8, N'OC-2026-027'),
    (1, '2026-06-10', N'Entrada', 8, N'OC-2026-028'),
    (2, '2026-06-11', N'Entrada', 16, N'OC-2026-029'),
    (7, '2026-06-21', N'Entrada', 10, N'OC-2026-030'),
    (4, '2026-06-30', N'Entrada', 8, N'OC-2026-031'),
    (9, '2026-07-01', N'Entrada', 10, N'OC-2026-032'),
    (8, '2026-07-02', N'Entrada', 8, N'OC-2026-033'),
    (2, '2026-07-04', N'Entrada', 16, N'OC-2026-034'),
    (5, '2026-07-10', N'Entrada', 12, N'OC-2026-035'),
    (6, '2026-07-13', N'Entrada', 8, N'OC-2026-036'),
    (4, '2026-07-25', N'Entrada', 8, N'OC-2026-037'),
    (5, '2026-08-03', N'Entrada', 12, N'OC-2026-038'),
    (1, '2026-08-14', N'Entrada', 8, N'OC-2026-039'),
    (3, '2026-08-18', N'Entrada', 28, N'OC-2026-040'),
    (4, '2026-08-18', N'Entrada', 8, N'OC-2026-041'),
    (8, '2026-08-19', N'Entrada', 8, N'OC-2026-042'),
    (9, '2026-09-03', N'Entrada', 10, N'OC-2026-043'),
    (4, '2026-09-06', N'Entrada', 8, N'OC-2026-044'),
    (7, '2026-09-07', N'Entrada', 10, N'OC-2026-045'),
    (5, '2026-09-10', N'Entrada', 12, N'OC-2026-046'),
    (8, '2026-09-14', N'Entrada', 8, N'OC-2026-047'),
    (6, '2026-09-25', N'Entrada', 8, N'OC-2026-048'),
    (1, '2026-09-29', N'Entrada', 8, N'OC-2026-049'),
    (4, '2026-10-15', N'Entrada', 8, N'OC-2026-050'),
    (7, '2026-10-21', N'Entrada', 10, N'OC-2026-051'),
    (9, '2026-10-30', N'Entrada', 10, N'OC-2026-052'),
    (4, '2026-11-11', N'Entrada', 8, N'OC-2026-053'),
    (8, '2026-11-11', N'Entrada', 8, N'OC-2026-054'),
    (7, '2026-11-21', N'Entrada', 10, N'OC-2026-055'),
    (4, '2026-11-23', N'Entrada', 8, N'OC-2026-056');
GO

-- BLOQUE 5 · Salidas: se generan desde las ventas del Proyecto 1
--   No copiamos datos a mano: cada línea de DetalleVentas es una salida.
INSERT INTO dbo.MovimientosInventario (ProductoID, FechaMovimiento, TipoMovimiento, Cantidad, Referencia, DetalleID)
SELECT d.ProductoID,
       v.FechaVenta,
       N'Salida',
       d.Cantidad,
       N'V-' + CAST(v.VentaID AS NVARCHAR(10)),
       d.DetalleID
FROM dbo.DetalleVentas AS d
JOIN dbo.Ventas        AS v ON v.VentaID = d.VentaID
ORDER BY v.FechaVenta, d.DetalleID;
GO

-- BLOQUE 6 · Validación de carga
SELECT (SELECT COUNT(*) FROM dbo.Inventario)                                     AS Productos,
       (SELECT COUNT(*) FROM dbo.MovimientosInventario WHERE TipoMovimiento = N'Entrada') AS Entradas,
       (SELECT COUNT(*) FROM dbo.MovimientosInventario WHERE TipoMovimiento = N'Salida')  AS Salidas;

-- Control de calidad: el stock nunca debe quedar negativo en ningún día.
--   Saldo acumulado por producto (función ventana). Si MinimoSaldo < 0 hay un error.
WITH Kardex AS (
    SELECT m.ProductoID,
           i.StockInicial + SUM(CASE WHEN m.TipoMovimiento = N'Entrada' THEN m.Cantidad ELSE -m.Cantidad END)
               OVER (PARTITION BY m.ProductoID
                     ORDER BY m.FechaMovimiento,
                              CASE WHEN m.TipoMovimiento = N'Entrada' THEN 0 ELSE 1 END,
                              m.MovimientoID
                     ROWS UNBOUNDED PRECEDING) AS Saldo
    FROM dbo.MovimientosInventario AS m
    JOIN dbo.Inventario            AS i ON i.ProductoID = m.ProductoID
)
SELECT ProductoID, MIN(Saldo) AS MinimoSaldo
FROM Kardex
GROUP BY ProductoID
ORDER BY ProductoID;
GO

-- BLOQUE 7 · Vista con el estado de cada producto al 30-nov-2026
--   Una vista es una consulta guardada con nombre: Power BI la lee como si fuera una tabla.
CREATE VIEW dbo.vw_EstadoInventario AS
WITH Mov AS (               -- total de entradas y salidas por producto
    SELECT ProductoID,
           SUM(CASE WHEN TipoMovimiento = N'Entrada' THEN Cantidad ELSE 0 END) AS Entradas,
           SUM(CASE WHEN TipoMovimiento = N'Salida'  THEN Cantidad ELSE 0 END) AS Salidas
    FROM dbo.MovimientosInventario
    GROUP BY ProductoID
),
Ing AS (                    -- ingresos por producto (para la clasificación ABC)
    SELECT ProductoID, SUM(Cantidad * PrecioUnitario) AS Ingresos
    FROM dbo.DetalleVentas
    GROUP BY ProductoID
),
Base AS (
    SELECT p.ProductoID, p.NombreProducto, p.Categoria,
           i.CostoUnitario, i.StockInicial, i.StockSeguridad, i.DiasEntrega,
           ISNULL(m.Entradas, 0) AS Entradas,
           ISNULL(m.Salidas, 0)  AS Salidas,
           i.StockInicial + ISNULL(m.Entradas, 0) - ISNULL(m.Salidas, 0) AS StockActual,
           ISNULL(m.Salidas, 0) / 334.0 AS DemandaDiaria,   -- unidades vendidas por día
           ISNULL(g.Ingresos, 0) AS Ingresos
    FROM dbo.Productos  AS p
    JOIN dbo.Inventario AS i ON i.ProductoID = p.ProductoID
    LEFT JOIN Mov       AS m ON m.ProductoID = p.ProductoID
    LEFT JOIN Ing       AS g ON g.ProductoID = p.ProductoID
),
Calc AS (
    SELECT *,
           -- Punto de reposición = lo que se vende mientras llega el pedido + colchón
           CAST(CEILING(DemandaDiaria * DiasEntrega) AS INT) + StockSeguridad AS PuntoReposicion,
           -- % acumulado de ingresos, de mayor a menor (base del ABC)
           SUM(Ingresos) OVER (ORDER BY Ingresos DESC ROWS UNBOUNDED PRECEDING)
             / SUM(Ingresos) OVER () AS PctAcumulado
    FROM Base
)
SELECT ProductoID, NombreProducto, Categoria,
       StockInicial, Entradas, Salidas, StockActual,
       StockSeguridad, DiasEntrega, DemandaDiaria, PuntoReposicion,
       CAST(StockActual / NULLIF(DemandaDiaria, 0) AS DECIMAL(10,1))          AS CoberturaDias,
       CAST(StockActual * CostoUnitario AS DECIMAL(12,2))                    AS ValorInventario,
       CAST(Salidas / NULLIF((StockInicial + StockActual) / 2.0, 0) AS DECIMAL(10,2)) AS Rotacion,
       CAST(Ingresos AS DECIMAL(12,2))                                       AS Ingresos,
       CAST(PctAcumulado * 100 AS DECIMAL(5,1))                              AS PctAcumulado,
       CASE WHEN PctAcumulado <= 0.80 THEN 'A'
            WHEN PctAcumulado <= 0.95 THEN 'B'
            ELSE 'C' END                                                     AS ClaseABC,
       CASE WHEN StockActual <= StockSeguridad  THEN N'Crítico'
            WHEN StockActual <= PuntoReposicion THEN N'Reponer'
            WHEN StockActual / NULLIF(DemandaDiaria, 0) > 180 THEN N'Exceso'
            ELSE N'Normal' END                                               AS Estado
FROM Calc;
GO

-- BLOQUE 8 · Procedimiento almacenado de alertas
--   Un procedimiento es un programa guardado que se ejecuta con EXEC y acepta parámetros.
CREATE PROCEDURE dbo.usp_AlertasInventario
    @SoloCriticos BIT = 0          -- 1 = solo productos en estado Crítico
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ProductoID, NombreProducto, ClaseABC, Estado,
           StockActual, StockSeguridad, PuntoReposicion, DiasEntrega,
           -- Pedir lo necesario para volver al punto de reposición + 30 días de venta
           PuntoReposicion + CAST(CEILING(DemandaDiaria * 30) AS INT) - StockActual AS CantidadSugerida
    FROM dbo.vw_EstadoInventario
    WHERE Estado IN (N'Crítico', N'Reponer')
      AND (@SoloCriticos = 0 OR Estado = N'Crítico')
    ORDER BY CASE Estado WHEN N'Crítico' THEN 1 ELSE 2 END, ClaseABC, ProductoID;
END;
GO

/* =====================================================================
   ANÁLISIS (solo lectura)
   ===================================================================== */

-- CONSULTA 1 · Estado de todo el inventario (semáforo)
SELECT ProductoID, NombreProducto, ClaseABC, Estado, StockActual,
       PuntoReposicion, CoberturaDias, Rotacion, ValorInventario
FROM dbo.vw_EstadoInventario
ORDER BY ProductoID;

-- CONSULTA 2 · Resumen ABC: cuántos productos, ingresos y valor en bodega por clase
SELECT ClaseABC,
       COUNT(*)             AS Productos,
       SUM(Ingresos)        AS Ingresos,
       SUM(ValorInventario) AS ValorInventario
FROM dbo.vw_EstadoInventario
GROUP BY ClaseABC
ORDER BY ClaseABC;

-- CONSULTA 3 · Alertas: qué pedir y cuánto
EXEC dbo.usp_AlertasInventario;                    -- críticos y por reponer
EXEC dbo.usp_AlertasInventario @SoloCriticos = 1;  -- solo críticos

-- CONSULTA 4 · Kárdex de un producto (Laptop Pro 14) con saldo día a día
SELECT m.FechaMovimiento, m.TipoMovimiento, m.Referencia,
       CASE WHEN m.TipoMovimiento = N'Entrada' THEN m.Cantidad END AS Entrada,
       CASE WHEN m.TipoMovimiento = N'Salida'  THEN m.Cantidad END AS Salida,
       i.StockInicial + SUM(CASE WHEN m.TipoMovimiento = N'Entrada' THEN m.Cantidad ELSE -m.Cantidad END)
           OVER (ORDER BY m.FechaMovimiento,
                          CASE WHEN m.TipoMovimiento = N'Entrada' THEN 0 ELSE 1 END,
                          m.MovimientoID
                 ROWS UNBOUNDED PRECEDING) AS Saldo
FROM dbo.MovimientosInventario AS m
JOIN dbo.Inventario            AS i ON i.ProductoID = m.ProductoID
WHERE m.ProductoID = 1
ORDER BY m.FechaMovimiento,
         CASE WHEN m.TipoMovimiento = N'Entrada' THEN 0 ELSE 1 END,
         m.MovimientoID;
