/* =====================================================================
   PROYECTO 7 · SERIE HISTÓRICA PARA EL PRONÓSTICO
   Carga en SQL Server los 71 meses de ingresos (ene-2021 a nov-2026) que usa
   el script de Python pronostico_ventas.py, para que la fuente sea la base.
   Datos 100 % ficticios. Ejecución: abrir en SSMS y pulsar F5.
   ===================================================================== */
USE VentasAcademia;
GO
DROP TABLE IF EXISTS dbo.VentasMensualesHistoricas;
GO
CREATE TABLE dbo.VentasMensualesHistoricas (
    Mes      DATE          NOT NULL PRIMARY KEY,   -- primer día del mes
    Ingresos DECIMAL(12,2) NOT NULL
);
GO
INSERT INTO dbo.VentasMensualesHistoricas (Mes, Ingresos) VALUES
    (N'2021-01-01', 12856.66),
    (N'2021-02-01', 12061.10),
    (N'2021-03-01', 15498.88),
    (N'2021-04-01', 13319.87),
    (N'2021-05-01', 15208.43),
    (N'2021-06-01', 14533.69),
    (N'2021-07-01', 14648.70),
    (N'2021-08-01', 15891.42),
    (N'2021-09-01', 13521.65),
    (N'2021-10-01', 14709.84),
    (N'2021-11-01', 16077.50),
    (N'2021-12-01', 19399.66),
    (N'2022-01-01', 13679.43),
    (N'2022-02-01', 13944.21),
    (N'2022-03-01', 13905.42),
    (N'2022-04-01', 14681.67),
    (N'2022-05-01', 16567.32),
    (N'2022-06-01', 15394.24),
    (N'2022-07-01', 15986.40),
    (N'2022-08-01', 16875.72),
    (N'2022-09-01', 14417.99),
    (N'2022-10-01', 15754.15),
    (N'2022-11-01', 17320.90),
    (N'2022-12-01', 18817.81),
    (N'2023-01-01', 14225.64),
    (N'2023-02-01', 14384.55),
    (N'2023-03-01', 15741.53),
    (N'2023-04-01', 16403.73),
    (N'2023-05-01', 17184.44),
    (N'2023-06-01', 17720.67),
    (N'2023-07-01', 18134.19),
    (N'2023-08-01', 17386.06),
    (N'2023-09-01', 16372.95),
    (N'2023-10-01', 18182.66),
    (N'2023-11-01', 18914.73),
    (N'2023-12-01', 21285.95),
    (N'2024-01-01', 15133.06),
    (N'2024-02-01', 15800.17),
    (N'2024-03-01', 17781.12),
    (N'2024-04-01', 16634.13),
    (N'2024-05-01', 18944.46),
    (N'2024-06-01', 18030.27),
    (N'2024-07-01', 17903.70),
    (N'2024-08-01', 17862.16),
    (N'2024-09-01', 17793.13),
    (N'2024-10-01', 18786.56),
    (N'2024-11-01', 19614.73),
    (N'2024-12-01', 21804.67),
    (N'2025-01-01', 15986.80),
    (N'2025-02-01', 16839.64),
    (N'2025-03-01', 18403.63),
    (N'2025-04-01', 19015.77),
    (N'2025-05-01', 19885.64),
    (N'2025-06-01', 19655.92),
    (N'2025-07-01', 20553.68),
    (N'2025-08-01', 19951.21),
    (N'2025-09-01', 18971.13),
    (N'2025-10-01', 19422.50),
    (N'2025-11-01', 21220.46),
    (N'2025-12-01', 24076.78),
    (N'2026-01-01', 17274.15),
    (N'2026-02-01', 17400.09),
    (N'2026-03-01', 19481.37),
    (N'2026-04-01', 22183.67),
    (N'2026-05-01', 20376.09),
    (N'2026-06-01', 21124.37),
    (N'2026-07-01', 20919.35),
    (N'2026-08-01', 21124.55),
    (N'2026-09-01', 20500.33),
    (N'2026-10-01', 21386.69),
    (N'2026-11-01', 22282.92);
GO

-- CONSULTA 1 · Ingresos por año y crecimiento frente al año anterior (meses comparables)
WITH Anual AS (
    SELECT YEAR(Mes) AS Anio, COUNT(*) AS Meses, SUM(Ingresos) AS Ingresos,
           SUM(CASE WHEN MONTH(Mes) <= 11 THEN Ingresos END) AS IngresosEneNov
    FROM dbo.VentasMensualesHistoricas
    GROUP BY YEAR(Mes)
)
SELECT Anio, Meses, Ingresos, IngresosEneNov,
       CAST(100.0 * (IngresosEneNov - LAG(IngresosEneNov) OVER (ORDER BY Anio))
            / LAG(IngresosEneNov) OVER (ORDER BY Anio) AS DECIMAL(5,1)) AS CrecimientoEneNovPct
FROM Anual
ORDER BY Anio;

-- CONSULTA 2 · Estacionalidad: promedio de cada mes del año (2021-2025, años completos)
SELECT MONTH(Mes) AS NumMes, CAST(AVG(Ingresos) AS DECIMAL(12,2)) AS PromedioIngresos
FROM dbo.VentasMensualesHistoricas
WHERE YEAR(Mes) <= 2025
GROUP BY MONTH(Mes)
ORDER BY NumMes;
