/* =====================================================================
   PROYECTO 4 · CONTROL PRESUPUESTARIO: PRESUPUESTO FRENTE A REAL
   Base: VentasAcademia · Esquema: fin
   Datos 100 % ficticios. Presupuesto 2026 (12 meses) y gasto real ene–nov 2026.
   Ejecución: abrir en SSMS y pulsar F5.
   ===================================================================== */
USE VentasAcademia;
GO
IF SCHEMA_ID(N'fin') IS NULL EXEC(N'CREATE SCHEMA fin');
GO
DROP PROCEDURE IF EXISTS fin.usp_EscenariosCierre;
DROP VIEW      IF EXISTS fin.vw_EjecucionPresupuestaria;
DROP TABLE     IF EXISTS fin.GastoReal;
DROP TABLE     IF EXISTS fin.Presupuesto;
DROP TABLE     IF EXISTS fin.Cuentas;
DROP TABLE     IF EXISTS fin.CentrosCosto;
GO

-- BLOQUE 1 · Tablas
CREATE TABLE fin.CentrosCosto (
    CentroID INT          NOT NULL PRIMARY KEY,
    Centro   NVARCHAR(40) NOT NULL
);
CREATE TABLE fin.Cuentas (
    CuentaID INT          NOT NULL PRIMARY KEY,
    Cuenta   NVARCHAR(40) NOT NULL
);
CREATE TABLE fin.Presupuesto (          -- monto aprobado por centro, cuenta y mes
    CentroID INT           NOT NULL REFERENCES fin.CentrosCosto(CentroID),
    CuentaID INT           NOT NULL REFERENCES fin.Cuentas(CuentaID),
    Anio     INT           NOT NULL,
    Mes      TINYINT       NOT NULL CHECK (Mes BETWEEN 1 AND 12),
    Monto    DECIMAL(12,2) NOT NULL CHECK (Monto >= 0),
    CONSTRAINT PK_Presupuesto PRIMARY KEY (CentroID, CuentaID, Anio, Mes)
);
CREATE TABLE fin.GastoReal (            -- gasto contabilizado (mismo grano que el presupuesto)
    CentroID INT           NOT NULL REFERENCES fin.CentrosCosto(CentroID),
    CuentaID INT           NOT NULL REFERENCES fin.Cuentas(CuentaID),
    Anio     INT           NOT NULL,
    Mes      TINYINT       NOT NULL CHECK (Mes BETWEEN 1 AND 12),
    Monto    DECIMAL(12,2) NOT NULL,
    CONSTRAINT PK_GastoReal PRIMARY KEY (CentroID, CuentaID, Anio, Mes)
);
GO

-- BLOQUE 2 · Datos
INSERT INTO fin.CentrosCosto (CentroID, Centro) VALUES
    (1, N'Ventas'),
    (2, N'Logística'),
    (3, N'Administración'),
    (4, N'Tecnología'),
    (5, N'Marketing');
INSERT INTO fin.Cuentas (CuentaID, Cuenta) VALUES
    (1, N'Personal'),
    (2, N'Alquiler'),
    (3, N'Servicios básicos'),
    (4, N'Viajes'),
    (5, N'Publicidad'),
    (6, N'Software y licencias');
INSERT INTO fin.Presupuesto (CentroID, CuentaID, Anio, Mes, Monto) VALUES
    (1, 1, 2026, 1, N'9000.00'),
    (1, 1, 2026, 2, N'9000.00'),
    (1, 1, 2026, 3, N'9000.00'),
    (1, 1, 2026, 4, N'9000.00'),
    (1, 1, 2026, 5, N'9000.00'),
    (1, 1, 2026, 6, N'9000.00'),
    (1, 1, 2026, 7, N'9000.00'),
    (1, 1, 2026, 8, N'9000.00'),
    (1, 1, 2026, 9, N'9000.00'),
    (1, 1, 2026, 10, N'9000.00'),
    (1, 1, 2026, 11, N'9000.00'),
    (1, 1, 2026, 12, N'9000.00'),
    (1, 4, 2026, 1, N'1620.00'),
    (1, 4, 2026, 2, N'1620.00'),
    (1, 4, 2026, 3, N'1800.00'),
    (1, 4, 2026, 4, N'1800.00'),
    (1, 4, 2026, 5, N'1890.00'),
    (1, 4, 2026, 6, N'1800.00'),
    (1, 4, 2026, 7, N'1710.00'),
    (1, 4, 2026, 8, N'1800.00'),
    (1, 4, 2026, 9, N'1890.00'),
    (1, 4, 2026, 10, N'1890.00'),
    (1, 4, 2026, 11, N'1980.00'),
    (1, 4, 2026, 12, N'2340.00'),
    (1, 3, 2026, 1, N'400.00'),
    (1, 3, 2026, 2, N'400.00'),
    (1, 3, 2026, 3, N'400.00'),
    (1, 3, 2026, 4, N'400.00'),
    (1, 3, 2026, 5, N'400.00'),
    (1, 3, 2026, 6, N'400.00'),
    (1, 3, 2026, 7, N'400.00'),
    (1, 3, 2026, 8, N'400.00'),
    (1, 3, 2026, 9, N'400.00'),
    (1, 3, 2026, 10, N'400.00'),
    (1, 3, 2026, 11, N'400.00'),
    (1, 3, 2026, 12, N'400.00'),
    (2, 1, 2026, 1, N'7000.00'),
    (2, 1, 2026, 2, N'7000.00'),
    (2, 1, 2026, 3, N'7000.00'),
    (2, 1, 2026, 4, N'7000.00'),
    (2, 1, 2026, 5, N'7000.00'),
    (2, 1, 2026, 6, N'7000.00'),
    (2, 1, 2026, 7, N'7000.00'),
    (2, 1, 2026, 8, N'7000.00'),
    (2, 1, 2026, 9, N'7000.00'),
    (2, 1, 2026, 10, N'7000.00'),
    (2, 1, 2026, 11, N'7000.00'),
    (2, 1, 2026, 12, N'7000.00'),
    (2, 2, 2026, 1, N'2500.00'),
    (2, 2, 2026, 2, N'2500.00'),
    (2, 2, 2026, 3, N'2500.00'),
    (2, 2, 2026, 4, N'2500.00'),
    (2, 2, 2026, 5, N'2500.00'),
    (2, 2, 2026, 6, N'2500.00'),
    (2, 2, 2026, 7, N'2500.00'),
    (2, 2, 2026, 8, N'2500.00'),
    (2, 2, 2026, 9, N'2500.00'),
    (2, 2, 2026, 10, N'2500.00'),
    (2, 2, 2026, 11, N'2500.00'),
    (2, 2, 2026, 12, N'2500.00'),
    (2, 3, 2026, 1, N'900.00'),
    (2, 3, 2026, 2, N'900.00'),
    (2, 3, 2026, 3, N'900.00'),
    (2, 3, 2026, 4, N'900.00'),
    (2, 3, 2026, 5, N'900.00'),
    (2, 3, 2026, 6, N'900.00'),
    (2, 3, 2026, 7, N'900.00'),
    (2, 3, 2026, 8, N'900.00'),
    (2, 3, 2026, 9, N'900.00'),
    (2, 3, 2026, 10, N'900.00'),
    (2, 3, 2026, 11, N'900.00'),
    (2, 3, 2026, 12, N'900.00'),
    (3, 1, 2026, 1, N'6000.00'),
    (3, 1, 2026, 2, N'6000.00'),
    (3, 1, 2026, 3, N'6000.00'),
    (3, 1, 2026, 4, N'6000.00'),
    (3, 1, 2026, 5, N'6000.00'),
    (3, 1, 2026, 6, N'6000.00'),
    (3, 1, 2026, 7, N'6000.00'),
    (3, 1, 2026, 8, N'6000.00'),
    (3, 1, 2026, 9, N'6000.00'),
    (3, 1, 2026, 10, N'6000.00'),
    (3, 1, 2026, 11, N'6000.00'),
    (3, 1, 2026, 12, N'6000.00'),
    (3, 2, 2026, 1, N'1500.00'),
    (3, 2, 2026, 2, N'1500.00'),
    (3, 2, 2026, 3, N'1500.00'),
    (3, 2, 2026, 4, N'1500.00'),
    (3, 2, 2026, 5, N'1500.00'),
    (3, 2, 2026, 6, N'1500.00'),
    (3, 2, 2026, 7, N'1500.00'),
    (3, 2, 2026, 8, N'1500.00'),
    (3, 2, 2026, 9, N'1500.00'),
    (3, 2, 2026, 10, N'1500.00'),
    (3, 2, 2026, 11, N'1500.00'),
    (3, 2, 2026, 12, N'1500.00'),
    (3, 3, 2026, 1, N'500.00'),
    (3, 3, 2026, 2, N'500.00'),
    (3, 3, 2026, 3, N'500.00'),
    (3, 3, 2026, 4, N'500.00'),
    (3, 3, 2026, 5, N'500.00'),
    (3, 3, 2026, 6, N'500.00'),
    (3, 3, 2026, 7, N'500.00'),
    (3, 3, 2026, 8, N'500.00'),
    (3, 3, 2026, 9, N'500.00'),
    (3, 3, 2026, 10, N'500.00'),
    (3, 3, 2026, 11, N'500.00'),
    (3, 3, 2026, 12, N'500.00'),
    (4, 1, 2026, 1, N'8000.00'),
    (4, 1, 2026, 2, N'8000.00'),
    (4, 1, 2026, 3, N'8000.00'),
    (4, 1, 2026, 4, N'8000.00'),
    (4, 1, 2026, 5, N'8000.00'),
    (4, 1, 2026, 6, N'8000.00'),
    (4, 1, 2026, 7, N'8000.00'),
    (4, 1, 2026, 8, N'8000.00'),
    (4, 1, 2026, 9, N'8000.00'),
    (4, 1, 2026, 10, N'8000.00'),
    (4, 1, 2026, 11, N'8000.00'),
    (4, 1, 2026, 12, N'8000.00'),
    (4, 6, 2026, 1, N'3200.00'),
    (4, 6, 2026, 2, N'3200.00'),
    (4, 6, 2026, 3, N'3200.00'),
    (4, 6, 2026, 4, N'3200.00'),
    (4, 6, 2026, 5, N'3200.00'),
    (4, 6, 2026, 6, N'3200.00'),
    (4, 6, 2026, 7, N'3200.00'),
    (4, 6, 2026, 8, N'3200.00'),
    (4, 6, 2026, 9, N'3200.00'),
    (4, 6, 2026, 10, N'3200.00'),
    (4, 6, 2026, 11, N'3200.00'),
    (4, 6, 2026, 12, N'3200.00'),
    (5, 1, 2026, 1, N'4000.00'),
    (5, 1, 2026, 2, N'4000.00'),
    (5, 1, 2026, 3, N'4000.00'),
    (5, 1, 2026, 4, N'4000.00'),
    (5, 1, 2026, 5, N'4000.00'),
    (5, 1, 2026, 6, N'4000.00'),
    (5, 1, 2026, 7, N'4000.00'),
    (5, 1, 2026, 8, N'4000.00'),
    (5, 1, 2026, 9, N'4000.00'),
    (5, 1, 2026, 10, N'4000.00'),
    (5, 1, 2026, 11, N'4000.00'),
    (5, 1, 2026, 12, N'4000.00'),
    (5, 5, 2026, 1, N'4500.00'),
    (5, 5, 2026, 2, N'4500.00'),
    (5, 5, 2026, 3, N'5000.00'),
    (5, 5, 2026, 4, N'5000.00'),
    (5, 5, 2026, 5, N'5250.00'),
    (5, 5, 2026, 6, N'5000.00'),
    (5, 5, 2026, 7, N'4750.00'),
    (5, 5, 2026, 8, N'5000.00'),
    (5, 5, 2026, 9, N'5250.00'),
    (5, 5, 2026, 10, N'5250.00'),
    (5, 5, 2026, 11, N'5500.00'),
    (5, 5, 2026, 12, N'6500.00'),
    (5, 4, 2026, 1, N'630.00'),
    (5, 4, 2026, 2, N'630.00'),
    (5, 4, 2026, 3, N'700.00'),
    (5, 4, 2026, 4, N'700.00'),
    (5, 4, 2026, 5, N'740.00'),
    (5, 4, 2026, 6, N'700.00'),
    (5, 4, 2026, 7, N'660.00'),
    (5, 4, 2026, 8, N'700.00'),
    (5, 4, 2026, 9, N'740.00'),
    (5, 4, 2026, 10, N'740.00'),
    (5, 4, 2026, 11, N'770.00'),
    (5, 4, 2026, 12, N'910.00');
INSERT INTO fin.GastoReal (CentroID, CuentaID, Anio, Mes, Monto) VALUES
    (1, 1, 2026, 1, N'8762.44'),
    (1, 1, 2026, 2, N'8642.85'),
    (1, 1, 2026, 3, N'8906.45'),
    (1, 1, 2026, 4, N'8689.48'),
    (1, 1, 2026, 5, N'8609.86'),
    (1, 1, 2026, 6, N'8911.43'),
    (1, 1, 2026, 7, N'9376.16'),
    (1, 1, 2026, 8, N'9270.41'),
    (1, 1, 2026, 9, N'9238.65'),
    (1, 1, 2026, 10, N'8749.74'),
    (1, 1, 2026, 11, N'9033.01'),
    (1, 4, 2026, 1, N'1346.25'),
    (1, 4, 2026, 2, N'1331.93'),
    (1, 4, 2026, 3, N'1469.75'),
    (1, 4, 2026, 4, N'1486.30'),
    (1, 4, 2026, 5, N'1675.17'),
    (1, 4, 2026, 6, N'1580.32'),
    (1, 4, 2026, 7, N'1498.07'),
    (1, 4, 2026, 8, N'1575.97'),
    (1, 4, 2026, 9, N'1557.25'),
    (1, 4, 2026, 10, N'1575.95'),
    (1, 4, 2026, 11, N'1704.37'),
    (1, 3, 2026, 1, N'409.28'),
    (1, 3, 2026, 2, N'414.19'),
    (1, 3, 2026, 3, N'415.20'),
    (1, 3, 2026, 4, N'383.47'),
    (1, 3, 2026, 5, N'404.23'),
    (1, 3, 2026, 6, N'406.87'),
    (1, 3, 2026, 7, N'400.24'),
    (1, 3, 2026, 8, N'387.11'),
    (1, 3, 2026, 9, N'398.94'),
    (1, 3, 2026, 10, N'383.57'),
    (1, 3, 2026, 11, N'417.38'),
    (2, 1, 2026, 1, N'7546.07'),
    (2, 1, 2026, 2, N'7314.68'),
    (2, 1, 2026, 3, N'7134.58'),
    (2, 1, 2026, 4, N'7577.66'),
    (2, 1, 2026, 5, N'7332.68'),
    (2, 1, 2026, 6, N'7558.33'),
    (2, 1, 2026, 7, N'7533.38'),
    (2, 1, 2026, 8, N'7286.10'),
    (2, 1, 2026, 9, N'7217.35'),
    (2, 1, 2026, 10, N'7352.01'),
    (2, 1, 2026, 11, N'7229.80'),
    (2, 2, 2026, 1, N'2415.33'),
    (2, 2, 2026, 2, N'2451.28'),
    (2, 2, 2026, 3, N'2578.15'),
    (2, 2, 2026, 4, N'2385.81'),
    (2, 2, 2026, 5, N'2386.58'),
    (2, 2, 2026, 6, N'2531.59'),
    (2, 2, 2026, 7, N'2445.11'),
    (2, 2, 2026, 8, N'2508.66'),
    (2, 2, 2026, 9, N'2492.81'),
    (2, 2, 2026, 10, N'2460.71'),
    (2, 2, 2026, 11, N'2624.32'),
    (2, 3, 2026, 1, N'977.31'),
    (2, 3, 2026, 2, N'999.21'),
    (2, 3, 2026, 3, N'978.03'),
    (2, 3, 2026, 4, N'1021.37'),
    (2, 3, 2026, 5, N'985.45'),
    (2, 3, 2026, 6, N'993.47'),
    (2, 3, 2026, 7, N'1032.89'),
    (2, 3, 2026, 8, N'989.92'),
    (2, 3, 2026, 9, N'1013.90'),
    (2, 3, 2026, 10, N'1048.75'),
    (2, 3, 2026, 11, N'967.78'),
    (3, 1, 2026, 1, N'5736.97'),
    (3, 1, 2026, 2, N'5837.32'),
    (3, 1, 2026, 3, N'6159.10'),
    (3, 1, 2026, 4, N'6069.26'),
    (3, 1, 2026, 5, N'5842.45'),
    (3, 1, 2026, 6, N'5898.64'),
    (3, 1, 2026, 7, N'5806.52'),
    (3, 1, 2026, 8, N'5975.41'),
    (3, 1, 2026, 9, N'5725.69'),
    (3, 1, 2026, 10, N'6118.38'),
    (3, 1, 2026, 11, N'6237.56'),
    (3, 2, 2026, 1, N'1568.21'),
    (3, 2, 2026, 2, N'1535.23'),
    (3, 2, 2026, 3, N'1568.98'),
    (3, 2, 2026, 4, N'1427.73'),
    (3, 2, 2026, 5, N'1468.35'),
    (3, 2, 2026, 6, N'1569.90'),
    (3, 2, 2026, 7, N'1541.29'),
    (3, 2, 2026, 8, N'1486.56'),
    (3, 2, 2026, 9, N'1566.50'),
    (3, 2, 2026, 10, N'1518.08'),
    (3, 2, 2026, 11, N'1547.69'),
    (3, 3, 2026, 1, N'489.67'),
    (3, 3, 2026, 2, N'484.57'),
    (3, 3, 2026, 3, N'497.21'),
    (3, 3, 2026, 4, N'481.82'),
    (3, 3, 2026, 5, N'494.08'),
    (3, 3, 2026, 6, N'523.09'),
    (3, 3, 2026, 7, N'491.57'),
    (3, 3, 2026, 8, N'475.47'),
    (3, 3, 2026, 9, N'477.24'),
    (3, 3, 2026, 10, N'483.48'),
    (3, 3, 2026, 11, N'514.19'),
    (4, 1, 2026, 1, N'7890.18'),
    (4, 1, 2026, 2, N'7832.27'),
    (4, 1, 2026, 3, N'7677.68'),
    (4, 1, 2026, 4, N'8385.40'),
    (4, 1, 2026, 5, N'7939.16'),
    (4, 1, 2026, 6, N'7766.33'),
    (4, 1, 2026, 7, N'7647.47'),
    (4, 1, 2026, 8, N'7644.22'),
    (4, 1, 2026, 9, N'7734.94'),
    (4, 1, 2026, 10, N'8141.46'),
    (4, 1, 2026, 11, N'7719.71'),
    (4, 6, 2026, 1, N'2381.41'),
    (4, 6, 2026, 2, N'2493.67'),
    (4, 6, 2026, 3, N'2433.37'),
    (4, 6, 2026, 4, N'2620.21'),
    (4, 6, 2026, 5, N'2401.72'),
    (4, 6, 2026, 6, N'2503.30'),
    (4, 6, 2026, 7, N'2564.34'),
    (4, 6, 2026, 8, N'2473.37'),
    (4, 6, 2026, 9, N'2617.72'),
    (4, 6, 2026, 10, N'2490.45'),
    (4, 6, 2026, 11, N'2431.57'),
    (5, 1, 2026, 1, N'3964.25'),
    (5, 1, 2026, 2, N'3814.75'),
    (5, 1, 2026, 3, N'3968.49'),
    (5, 1, 2026, 4, N'3899.43'),
    (5, 1, 2026, 5, N'4155.72'),
    (5, 1, 2026, 6, N'4132.42'),
    (5, 1, 2026, 7, N'3999.43'),
    (5, 1, 2026, 8, N'3812.66'),
    (5, 1, 2026, 9, N'3901.76'),
    (5, 1, 2026, 10, N'3896.96'),
    (5, 1, 2026, 11, N'3883.23'),
    (5, 5, 2026, 1, N'5211.20'),
    (5, 5, 2026, 2, N'5552.98'),
    (5, 5, 2026, 3, N'5736.81'),
    (5, 5, 2026, 4, N'5683.01'),
    (5, 5, 2026, 5, N'6514.91'),
    (5, 5, 2026, 6, N'5988.88'),
    (5, 5, 2026, 7, N'5929.80'),
    (5, 5, 2026, 8, N'5892.26'),
    (5, 5, 2026, 9, N'6497.99'),
    (5, 5, 2026, 10, N'6343.69'),
    (5, 5, 2026, 11, N'6735.37'),
    (5, 4, 2026, 1, N'806.77'),
    (5, 4, 2026, 2, N'787.05'),
    (5, 4, 2026, 3, N'839.38'),
    (5, 4, 2026, 4, N'849.71'),
    (5, 4, 2026, 5, N'953.09'),
    (5, 4, 2026, 6, N'909.98'),
    (5, 4, 2026, 7, N'866.54'),
    (5, 4, 2026, 8, N'860.70'),
    (5, 4, 2026, 9, N'933.17'),
    (5, 4, 2026, 10, N'946.27'),
    (5, 4, 2026, 11, N'976.22');
GO

-- BLOQUE 3 · Validación de carga
SELECT (SELECT COUNT(*) FROM fin.Presupuesto) AS FilasPresupuesto,
       (SELECT COUNT(*) FROM fin.GastoReal)   AS FilasGastoReal,
       (SELECT SUM(Monto) FROM fin.Presupuesto) AS PresupuestoAnual,
       (SELECT SUM(Monto) FROM fin.GastoReal)   AS GastoRealAcumulado;
-- Control: todo gasto debe tener presupuesto en el mismo centro, cuenta y mes (debe dar 0)
SELECT COUNT(*) AS GastoSinPresupuesto
FROM fin.GastoReal AS g
LEFT JOIN fin.Presupuesto AS p
  ON p.CentroID = g.CentroID AND p.CuentaID = g.CuentaID AND p.Anio = g.Anio AND p.Mes = g.Mes
WHERE p.CentroID IS NULL;
GO

-- BLOQUE 4 · Vista: ejecución acumulada (meses con gasto real) por centro y cuenta
CREATE VIEW fin.vw_EjecucionPresupuestaria AS
WITH UltimoMes AS (SELECT MAX(Mes) AS Mes FROM fin.GastoReal WHERE Anio = 2026),
Base AS (
    SELECT p.CentroID, p.CuentaID,
           SUM(CASE WHEN p.Mes <= u.Mes THEN p.Monto ELSE 0 END) AS PresupuestoAcum,
           SUM(p.Monto)                                          AS PresupuestoAnual,
           ISNULL(MAX(g.GastoAcum), 0)                                AS RealAcum
    FROM fin.Presupuesto AS p
    CROSS JOIN UltimoMes AS u
    LEFT JOIN (SELECT CentroID, CuentaID, SUM(Monto) AS GastoAcum
               FROM fin.GastoReal WHERE Anio = 2026
               GROUP BY CentroID, CuentaID) AS g
           ON g.CentroID = p.CentroID AND g.CuentaID = p.CuentaID
    WHERE p.Anio = 2026
    GROUP BY p.CentroID, p.CuentaID
)
SELECT c.Centro, k.Cuenta,
       b.PresupuestoAcum, b.RealAcum,
       b.RealAcum - b.PresupuestoAcum                                                AS Variacion,
       CAST(100.0 * (b.RealAcum - b.PresupuestoAcum) / NULLIF(b.PresupuestoAcum, 0) AS DECIMAL(6,1)) AS VariacionPct,
       b.PresupuestoAnual
FROM Base AS b
JOIN fin.CentrosCosto AS c ON c.CentroID = b.CentroID
JOIN fin.Cuentas      AS k ON k.CuentaID = b.CuentaID;
GO

-- BLOQUE 5 · Procedimiento: escenarios de cierre del año por centro de costo
--   Escenario A (plan): real acumulado + presupuesto de los meses que faltan
--   Escenario B (tendencia): real acumulado ÷ meses transcurridos × 12
CREATE PROCEDURE fin.usp_EscenariosCierre
    @Anio INT = 2026
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @UltimoMes INT = (SELECT MAX(Mes) FROM fin.GastoReal WHERE Anio = @Anio);
    WITH R AS (
        SELECT CentroID, SUM(Monto) AS RealAcum FROM fin.GastoReal WHERE Anio = @Anio GROUP BY CentroID
    ), P AS (
        SELECT CentroID,
               SUM(Monto) AS PresupuestoAnual,
               SUM(CASE WHEN Mes > @UltimoMes THEN Monto ELSE 0 END) AS PresupuestoRestante
        FROM fin.Presupuesto WHERE Anio = @Anio GROUP BY CentroID
    )
    SELECT c.Centro,
           p.PresupuestoAnual,
           r.RealAcum + p.PresupuestoRestante                          AS CierreEscenarioA,
           CAST(r.RealAcum * 12 / @UltimoMes AS DECIMAL(12,2))          AS CierreEscenarioB,
           CAST(r.RealAcum * 12 / @UltimoMes AS DECIMAL(12,2)) - p.PresupuestoAnual AS DesvioEscenarioB
    FROM fin.CentrosCosto AS c
    JOIN R ON R.CentroID = c.CentroID
    JOIN P ON P.CentroID = c.CentroID
    ORDER BY DesvioEscenarioB DESC;
END;
GO

/* =====================================================================
   ANÁLISIS (solo lectura)
   ===================================================================== */
-- CONSULTA 1 · Ejecución por centro de costo con semáforo (±5 %)
SELECT Centro,
       SUM(PresupuestoAcum) AS PresupuestoAcum,
       SUM(RealAcum)        AS RealAcum,
       SUM(Variacion)       AS Variacion,
       CAST(100.0 * SUM(Variacion) / SUM(PresupuestoAcum) AS DECIMAL(6,1)) AS VariacionPct,
       CASE WHEN 100.0 * SUM(Variacion) / SUM(PresupuestoAcum) >  5 THEN N'Sobregasto'
            WHEN 100.0 * SUM(Variacion) / SUM(PresupuestoAcum) < -5 THEN N'Subejecución'
            ELSE N'En rango' END AS Estado
FROM fin.vw_EjecucionPresupuestaria
GROUP BY Centro
ORDER BY VariacionPct DESC;

-- CONSULTA 2 · Ejecución por cuenta de gasto
SELECT Cuenta, SUM(PresupuestoAcum) AS PresupuestoAcum, SUM(RealAcum) AS RealAcum,
       CAST(100.0 * SUM(Variacion) / SUM(PresupuestoAcum) AS DECIMAL(6,1)) AS VariacionPct
FROM fin.vw_EjecucionPresupuestaria
GROUP BY Cuenta
ORDER BY VariacionPct DESC;

-- CONSULTA 3 · Las 5 partidas (centro + cuenta) con mayor desvío absoluto
SELECT TOP 5 Centro, Cuenta, PresupuestoAcum, RealAcum, Variacion, VariacionPct
FROM fin.vw_EjecucionPresupuestaria
ORDER BY ABS(Variacion) DESC;

-- CONSULTA 4 · Escenarios de cierre
EXEC fin.usp_EscenariosCierre;
