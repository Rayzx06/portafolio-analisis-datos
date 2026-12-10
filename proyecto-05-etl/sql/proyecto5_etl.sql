/* =====================================================================
   PROYECTO 5 · AUTOMATIZACIÓN ETL CON VALIDACIONES
   Base: VentasAcademia · Esquema: etl
   Flujo: archivo CSV de sucursales → staging (todo texto) → validación →
          tabla limpia + tabla de rechazos + bitácora de cargas.
   Datos 100 % ficticios. El archivo trae errores a propósito.
   Ejecución: abrir en SSMS y pulsar F5.
   ===================================================================== */
USE VentasAcademia;
GO
IF SCHEMA_ID(N'etl') IS NULL EXEC(N'CREATE SCHEMA etl');
GO
DROP PROCEDURE IF EXISTS etl.usp_ProcesarArchivoVentas;
DROP TABLE     IF EXISTS etl.BitacoraCargas;
DROP TABLE     IF EXISTS etl.Rechazos;
DROP TABLE     IF EXISTS etl.VentasLimpias;
DROP TABLE     IF EXISTS etl.stg_VentasArchivo;
GO

-- BLOQUE 1 · Tablas
-- Staging: todo NVARCHAR para que ninguna fila falle al importar; se valida después
CREATE TABLE etl.stg_VentasArchivo (
    Archivo        NVARCHAR(100) NOT NULL,
    FilaArchivo    INT           NOT NULL,
    NroTicket      NVARCHAR(20)  NULL,
    Fecha          NVARCHAR(20)  NULL,
    Sucursal       NVARCHAR(40)  NULL,
    ProductoID     NVARCHAR(10)  NULL,
    Cantidad       NVARCHAR(10)  NULL,
    PrecioUnitario NVARCHAR(20)  NULL,
    CONSTRAINT PK_stg PRIMARY KEY (Archivo, FilaArchivo)
);
CREATE TABLE etl.VentasLimpias (        -- datos ya tipados y validados
    Archivo        NVARCHAR(100) NOT NULL,
    FilaArchivo    INT           NOT NULL,
    NroTicket      NVARCHAR(20)  NOT NULL UNIQUE,
    Fecha          DATE          NOT NULL,
    Sucursal       NVARCHAR(40)  NOT NULL,
    ProductoID     INT           NOT NULL REFERENCES dbo.Productos(ProductoID),
    Cantidad       INT           NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario DECIMAL(10,2) NOT NULL CHECK (PrecioUnitario > 0),
    CONSTRAINT PK_VentasLimpias PRIMARY KEY (Archivo, FilaArchivo)
);
CREATE TABLE etl.Rechazos (
    Archivo     NVARCHAR(100) NOT NULL,
    FilaArchivo INT           NOT NULL,
    Motivo      NVARCHAR(40)  NOT NULL,
    CONSTRAINT PK_Rechazos PRIMARY KEY (Archivo, FilaArchivo)
);
CREATE TABLE etl.BitacoraCargas (
    CargaID         INT IDENTITY(1,1) PRIMARY KEY,
    Archivo         NVARCHAR(100) NOT NULL,
    Inicio          DATETIME2(0)  NOT NULL,
    Fin             DATETIME2(0)  NULL,
    FilasLeidas     INT           NULL,
    FilasCargadas   INT           NULL,
    FilasRechazadas INT           NULL,
    Estado          NVARCHAR(10)  NOT NULL,
    MensajeError    NVARCHAR(4000) NULL
);
GO

-- BLOQUE 2 · Procedimiento de carga
--   Reglas, en orden (la primera que falla es el motivo): fecha dd/mm/aaaa válida,
--   producto existente, cantidad entera > 0, precio > 0, ticket no repetido.
--   Es idempotente: si se ejecuta dos veces con el mismo archivo no duplica nada.
CREATE PROCEDURE etl.usp_ProcesarArchivoVentas
    @Archivo NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CargaID INT, @Cargadas INT = 0, @Rechazadas INT = 0;

    INSERT INTO etl.BitacoraCargas (Archivo, Inicio, Estado)
    VALUES (@Archivo, SYSDATETIME(), N'En curso');
    SET @CargaID = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1) Tipar con TRY_CONVERT: si un valor no se puede convertir, devuelve NULL en vez de error
        SELECT s.Archivo, s.FilaArchivo, LTRIM(RTRIM(s.NroTicket)) AS NroTicket, LTRIM(RTRIM(s.Sucursal)) AS Sucursal,
               TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(s.Fecha)), ''), 103)                                   AS FechaT,
               TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(s.ProductoID)), ''))                                    AS ProductoT,
               TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(s.Cantidad)), ''))                                      AS CantidadT,
               TRY_CONVERT(DECIMAL(10,2), NULLIF(REPLACE(LTRIM(RTRIM(s.PrecioUnitario)), N'$', N''), '')) AS PrecioT
        INTO #Tipado
        FROM etl.stg_VentasArchivo AS s
        WHERE s.Archivo = @Archivo;

        -- 2) Evaluar reglas
        SELECT t.*,
               CASE WHEN t.FechaT IS NULL                                     THEN N'Fecha inválida'
                    WHEN NOT EXISTS (SELECT 1 FROM dbo.Productos AS p
                                     WHERE p.ProductoID = t.ProductoT)        THEN N'Producto inexistente'
                    WHEN t.CantidadT IS NULL OR t.CantidadT <= 0              THEN N'Cantidad inválida'
                    WHEN t.PrecioT   IS NULL OR t.PrecioT   <= 0              THEN N'Precio inválido'
               END AS Motivo
        INTO #Evaluado
        FROM #Tipado AS t;

        -- 3) Duplicados: entre las filas válidas, el mismo ticket solo se acepta la primera vez
        WITH Dup AS (
            SELECT Motivo, ROW_NUMBER() OVER (PARTITION BY NroTicket ORDER BY FilaArchivo) AS rn
            FROM #Evaluado WHERE Motivo IS NULL
        )
        UPDATE Dup SET Motivo = N'Fila duplicada' WHERE rn > 1;

        -- 4) Cargar válidas (sin repetir filas ya cargadas en una ejecución anterior)
        INSERT INTO etl.VentasLimpias (Archivo, FilaArchivo, NroTicket, Fecha, Sucursal, ProductoID, Cantidad, PrecioUnitario)
        SELECT e.Archivo, e.FilaArchivo, e.NroTicket, e.FechaT, e.Sucursal, e.ProductoT, e.CantidadT, e.PrecioT
        FROM #Evaluado AS e
        WHERE e.Motivo IS NULL
          AND NOT EXISTS (SELECT 1 FROM etl.VentasLimpias AS v WHERE v.Archivo = e.Archivo AND v.FilaArchivo = e.FilaArchivo);
        SET @Cargadas = @@ROWCOUNT;

        INSERT INTO etl.Rechazos (Archivo, FilaArchivo, Motivo)
        SELECT e.Archivo, e.FilaArchivo, e.Motivo
        FROM #Evaluado AS e
        WHERE e.Motivo IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM etl.Rechazos AS r WHERE r.Archivo = e.Archivo AND r.FilaArchivo = e.FilaArchivo);
        SET @Rechazadas = @@ROWCOUNT;

        COMMIT TRANSACTION;

        UPDATE etl.BitacoraCargas
        SET Fin = SYSDATETIME(), FilasLeidas = (SELECT COUNT(*) FROM #Tipado),
            FilasCargadas = @Cargadas, FilasRechazadas = @Rechazadas, Estado = N'OK'
        WHERE CargaID = @CargaID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;   -- si algo falla, no queda nada a medias
        UPDATE etl.BitacoraCargas
        SET Fin = SYSDATETIME(), Estado = N'Error', MensajeError = ERROR_MESSAGE()
        WHERE CargaID = @CargaID;
        THROW;
    END CATCH
END;
GO

-- BLOQUE 3 · Importar el archivo a staging
--   En producción se usaría BULK INSERT (o Power Query / Power Automate) con el CSV:
--   BULK INSERT etl.stg_VentasArchivo FROM 'C:\ETL\entrada\ventas_sucursales_2026-12.csv'
--     WITH (FIRSTROW = 2, FIELDTERMINATOR = ';', CODEPAGE = '65001');
--   Para que el script funcione sin rutas locales, aquí las filas vienen incluidas:
INSERT INTO etl.stg_VentasArchivo (Archivo, FilaArchivo, NroTicket, Fecha, Sucursal, ProductoID, Cantidad, PrecioUnitario) VALUES
    (N'ventas_sucursales_2026-12.csv', 1, N'T-5001', N'02/12/2026', N'Santa Cruz', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 2, N'T-5002', N'03/12/2026', N'Santa Cruz', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 3, N'T-5003', N'08/12/2026', N'Cochabamba', N'9', N'2', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 4, N'T-6011', N'09/12/2026', N'La Paz', N'6', N'1', N'abc'),
    (N'ventas_sucursales_2026-12.csv', 5, N'T-5004', N'09/12/2026', N'Santa Cruz', N'1', N'2', N'$1250.00'),
    (N'ventas_sucursales_2026-12.csv', 6, N'T-5005', N'01/12/2026', N'Santa Cruz', N'8', N'3', N'$299.99'),
    (N'ventas_sucursales_2026-12.csv', 7, N'T-6001', N'31/02/2026', N'La Paz', N'3', N'2', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 8, N'T-5006', N'11/12/2026', N'Cochabamba', N'7', N'1', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 9, N'T-5007', N'06/12/2026', N'Cochabamba', N'1', N'1', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 10, N'T-5008', N'10/12/2026', N'Cochabamba', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 11, N'T-5009', N'09/12/2026', N'Santa Cruz', N'3', N'2', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 12, N'T-5010', N'12/12/2026', N'Cochabamba', N'7', N'3', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 13, N'T-5011', N'14/12/2026', N'Cochabamba', N'2', N'1', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 14, N'T-6008', N'06/12/2026', N'La Paz', N'2', N'0', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 15, N'T-5012', N'06/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 16, N'T-5013', N'08/12/2026', N'La Paz', N'2', N'2', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 17, N'T-5014', N'07/12/2026', N'La Paz', N'9', N'2', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 18, N'T-5015', N'04/12/2026', N'Santa Cruz', N'6', N'3', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 19, N'T-5016', N'01/12/2026', N'Cochabamba', N'1', N'1', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 20, N'T-5017', N'09/12/2026', N'La Paz', N'5', N'5', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 21, N'T-5018', N'11/12/2026', N'Cochabamba', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 22, N'T-5019', N'08/12/2026', N'Santa Cruz', N'8', N'1', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 23, N'T-5020', N'09/12/2026', N'La Paz', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 24, N'T-6006', N'04/12/2026', N'La Paz', N'X1', N'2', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 25, N'T-5021', N'07/12/2026', N'La Paz', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 26, N'T-5022', N'12/12/2026', N'La Paz', N'4', N'2', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 27, N'T-5023', N'13/12/2026', N'Cochabamba', N'7', N'1', N' 75.00 '),
    (N'ventas_sucursales_2026-12.csv', 28, N'T-6003', N'05/12/2O26', N'Cochabamba', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 29, N'T-5024', N'07/12/2026', N'La Paz', N'9', N'2', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 30, N'T-6010', N'08/12/2026', N'Cochabamba', N'8', N'dos', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 31, N'T-5025', N'14/12/2026', N'Santa Cruz', N'3', N'2', N'$45.99'),
    (N'ventas_sucursales_2026-12.csv', 32, N'T-5026', N'01/12/2026', N'Santa Cruz', N'5', N'3', N' 210.00 '),
    (N'ventas_sucursales_2026-12.csv', 33, N'T-5027', N'11/12/2026', N'La Paz', N'9', N'1', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 34, N'T-5028', N'09/12/2026', N'La Paz', N'8', N'1', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 35, N'T-5029', N'14/12/2026', N'La Paz', N'7', N'2', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 36, N'T-5030', N'03/12/2026', N'Cochabamba', N'5', N'2', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 37, N'T-5031', N'09/12/2026', N'La Paz', N'2', N'2', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 38, N'T-5032', N'09/12/2026', N'Santa Cruz', N'2', N'2', N'$320.50'),
    (N'ventas_sucursales_2026-12.csv', 39, N'T-5033', N'05/12/2026', N'La Paz', N'2', N'1', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 40, N'T-6002', N'15/13/2026', N'Santa Cruz', N'1', N'1', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 41, N'T-5034', N'08/12/2026', N'La Paz', N'8', N'1', N'$299.99'),
    (N'ventas_sucursales_2026-12.csv', 42, N'T-5035', N'13/12/2026', N'Cochabamba', N'9', N'1', N' 1000.00 '),
    (N'ventas_sucursales_2026-12.csv', 43, N'T-5036', N'12/12/2026', N'Santa Cruz', N'2', N'1', N'$320.50'),
    (N'ventas_sucursales_2026-12.csv', 44, N'T-5037', N'10/12/2026', N'La Paz', N'2', N'2', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 45, N'T-5038', N'13/12/2026', N'Cochabamba', N'7', N'3', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 46, N'T-6012', N'10/12/2026', N'Santa Cruz', N'9', N'1', N''),
    (N'ventas_sucursales_2026-12.csv', 47, N'T-5039', N'08/12/2026', N'Santa Cruz', N'6', N'2', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 48, N'T-5040', N'08/12/2026', N'La Paz', N'9', N'3', N' 1000.00 '),
    (N'ventas_sucursales_2026-12.csv', 49, N'T-5041', N'10/12/2026', N'Cochabamba', N'6', N'2', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 50, N'T-5042', N'12/12/2026', N'La Paz', N'8', N'5', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 51, N'T-5043', N'02/12/2026', N'Santa Cruz', N'2', N'1', N'$320.50'),
    (N'ventas_sucursales_2026-12.csv', 52, N'T-5044', N'03/12/2026', N'La Paz', N'7', N'1', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 53, N'T-5045', N'09/12/2026', N'Cochabamba', N'4', N'2', N'$29.90'),
    (N'ventas_sucursales_2026-12.csv', 54, N'T-5046', N'10/12/2026', N'La Paz', N'8', N'1', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 55, N'T-5047', N'06/12/2026', N'Santa Cruz', N'8', N'2', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 56, N'T-5048', N'01/12/2026', N'La Paz', N'6', N'3', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 57, N'T-5049', N'01/12/2026', N'Cochabamba', N'5', N'1', N' 210.00 '),
    (N'ventas_sucursales_2026-12.csv', 58, N'T-5050', N'02/12/2026', N'La Paz', N'3', N'1', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 59, N'T-6007', N'05/12/2026', N'Cochabamba', N'15', N'1', N'10.00'),
    (N'ventas_sucursales_2026-12.csv', 60, N'T-5051', N'02/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 61, N'T-5052', N'14/12/2026', N'Santa Cruz', N'3', N'3', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 62, N'T-5053', N'14/12/2026', N'Cochabamba', N'7', N'2', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 63, N'T-5054', N'05/12/2026', N'La Paz', N'8', N'3', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 64, N'T-5055', N'14/12/2026', N'Santa Cruz', N'9', N'5', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 65, N'T-5056', N'10/12/2026', N'La Paz', N'6', N'2', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 66, N'T-5057', N'11/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 67, N'T-5058', N'06/12/2026', N'La Paz', N'9', N'1', N' 1000.00 '),
    (N'ventas_sucursales_2026-12.csv', 68, N'T-5059', N'07/12/2026', N'Cochabamba', N'3', N'1', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 69, N'T-5060', N'06/12/2026', N'Cochabamba', N'7', N'3', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 70, N'T-5061', N'10/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 71, N'T-5062', N'02/12/2026', N'Cochabamba', N'9', N'1', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 72, N'T-5063', N'08/12/2026', N'Cochabamba', N'8', N'2', N'$299.99'),
    (N'ventas_sucursales_2026-12.csv', 73, N'T-5064', N'04/12/2026', N'La Paz', N'2', N'2', N'$320.50'),
    (N'ventas_sucursales_2026-12.csv', 74, N'T-5065', N'12/12/2026', N'Santa Cruz', N'6', N'2', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 75, N'T-5009', N'09/12/2026', N'Santa Cruz', N'3', N'2', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 76, N'T-5066', N'12/12/2026', N'Cochabamba', N'9', N'4', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 77, N'T-5067', N'06/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 78, N'T-6004', N'', N'La Paz', N'7', N'2', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 79, N'T-5068', N'10/12/2026', N'Santa Cruz', N'6', N'3', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 80, N'T-5069', N'03/12/2026', N'Santa Cruz', N'4', N'5', N' 29.90 '),
    (N'ventas_sucursales_2026-12.csv', 81, N'T-5070', N'06/12/2026', N'Cochabamba', N'3', N'2', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 82, N'T-5071', N'05/12/2026', N'La Paz', N'4', N'4', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 83, N'T-5072', N'12/12/2026', N'La Paz', N'9', N'1', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 84, N'T-5073', N'03/12/2026', N'La Paz', N'5', N'2', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 85, N'T-5074', N'09/12/2026', N'Cochabamba', N'7', N'1', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 86, N'T-5037', N'10/12/2026', N'La Paz', N'2', N'2', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 87, N'T-5075', N'14/12/2026', N'La Paz', N'3', N'1', N'$45.99'),
    (N'ventas_sucursales_2026-12.csv', 88, N'T-5076', N'03/12/2026', N'Santa Cruz', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 89, N'T-5077', N'04/12/2026', N'Santa Cruz', N'2', N'3', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 90, N'T-5078', N'10/12/2026', N'Cochabamba', N'1', N'1', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 91, N'T-5079', N'08/12/2026', N'Cochabamba', N'8', N'1', N'299.99'),
    (N'ventas_sucursales_2026-12.csv', 92, N'T-5080', N'02/12/2026', N'La Paz', N'2', N'2', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 93, N'T-5081', N'13/12/2026', N'Santa Cruz', N'4', N'5', N'$29.90'),
    (N'ventas_sucursales_2026-12.csv', 94, N'T-5082', N'10/12/2026', N'La Paz', N'1', N'2', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 95, N'T-5036', N'12/12/2026', N'Santa Cruz', N'2', N'1', N'$320.50'),
    (N'ventas_sucursales_2026-12.csv', 96, N'T-5083', N'12/12/2026', N'Santa Cruz', N'4', N'1', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 97, N'T-5084', N'03/12/2026', N'Cochabamba', N'6', N'5', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 98, N'T-5085', N'04/12/2026', N'La Paz', N'5', N'3', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 99, N'T-5086', N'07/12/2026', N'Santa Cruz', N'1', N'2', N' 1250.00 '),
    (N'ventas_sucursales_2026-12.csv', 100, N'T-5087', N'09/12/2026', N'La Paz', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 101, N'T-5088', N'14/12/2026', N'Cochabamba', N'4', N'4', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 102, N'T-5089', N'11/12/2026', N'Cochabamba', N'2', N'1', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 103, N'T-5090', N'06/12/2026', N'Santa Cruz', N'2', N'3', N'320.50'),
    (N'ventas_sucursales_2026-12.csv', 104, N'T-5091', N'14/12/2026', N'Santa Cruz', N'7', N'3', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 105, N'T-5092', N'07/12/2026', N'Santa Cruz', N'3', N'1', N'45.99'),
    (N'ventas_sucursales_2026-12.csv', 106, N'T-5093', N'09/12/2026', N'Cochabamba', N'4', N'2', N'29.90'),
    (N'ventas_sucursales_2026-12.csv', 107, N'T-5094', N'05/12/2026', N'La Paz', N'6', N'1', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 108, N'T-5095', N'01/12/2026', N'Cochabamba', N'1', N'2', N'$1250.00'),
    (N'ventas_sucursales_2026-12.csv', 109, N'T-5096', N'08/12/2026', N'Cochabamba', N'1', N'4', N'1250.00'),
    (N'ventas_sucursales_2026-12.csv', 110, N'T-5097', N'04/12/2026', N'Cochabamba', N'4', N'1', N' 29.90 '),
    (N'ventas_sucursales_2026-12.csv', 111, N'T-5098', N'02/12/2026', N'La Paz', N'7', N'2', N'75.00'),
    (N'ventas_sucursales_2026-12.csv', 112, N'T-5099', N'07/12/2026', N'La Paz', N'4', N'3', N' 29.90 '),
    (N'ventas_sucursales_2026-12.csv', 113, N'T-5100', N'13/12/2026', N'Santa Cruz', N'4', N'4', N'$29.90'),
    (N'ventas_sucursales_2026-12.csv', 114, N'T-5101', N'04/12/2026', N'Santa Cruz', N'6', N'2', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 115, N'T-5102', N'02/12/2026', N'Santa Cruz', N'6', N'1', N'480.00'),
    (N'ventas_sucursales_2026-12.csv', 116, N'T-5103', N'10/12/2026', N'La Paz', N'9', N'3', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 117, N'T-5104', N'03/12/2026', N'Santa Cruz', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 118, N'T-5105', N'07/12/2026', N'Cochabamba', N'5', N'1', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 119, N'T-6005', N'03/12/2026', N'Santa Cruz', N'12', N'1', N'99.00'),
    (N'ventas_sucursales_2026-12.csv', 120, N'T-5106', N'05/12/2026', N'Santa Cruz', N'9', N'2', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 121, N'T-5014', N'07/12/2026', N'La Paz', N'9', N'2', N'1000.00'),
    (N'ventas_sucursales_2026-12.csv', 122, N'T-5107', N'10/12/2026', N'Santa Cruz', N'4', N'2', N' 29.90 '),
    (N'ventas_sucursales_2026-12.csv', 123, N'T-6009', N'07/12/2026', N'Santa Cruz', N'5', N'-2', N'210.00'),
    (N'ventas_sucursales_2026-12.csv', 124, N'T-5108', N'03/12/2026', N'Santa Cruz', N'4', N'1', N'29.90');
GO

-- BLOQUE 4 · Ejecutar la carga dos veces (la segunda demuestra que no duplica)
EXEC etl.usp_ProcesarArchivoVentas @Archivo = N'ventas_sucursales_2026-12.csv';
EXEC etl.usp_ProcesarArchivoVentas @Archivo = N'ventas_sucursales_2026-12.csv';
GO

/* =====================================================================
   RESULTADOS (solo lectura)
   ===================================================================== */
-- CONSULTA 1 · Bitácora: la 1.ª carga procesa todo; la 2.ª carga 0 filas nuevas
SELECT CargaID, Archivo, FilasLeidas, FilasCargadas, FilasRechazadas, Estado FROM etl.BitacoraCargas ORDER BY CargaID;

-- CONSULTA 2 · Rechazos por motivo
SELECT Motivo, COUNT(*) AS Filas FROM etl.Rechazos GROUP BY Motivo ORDER BY Filas DESC;

-- CONSULTA 3 · Detalle de rechazos con el valor original (para devolver a la sucursal)
SELECT r.FilaArchivo, r.Motivo, s.NroTicket, s.Fecha, s.ProductoID, s.Cantidad, s.PrecioUnitario
FROM etl.Rechazos AS r
JOIN etl.stg_VentasArchivo AS s ON s.Archivo = r.Archivo AND s.FilaArchivo = r.FilaArchivo
ORDER BY r.FilaArchivo;

-- CONSULTA 4 · Ventas limpias por sucursal
SELECT Sucursal, COUNT(*) AS Tickets, SUM(Cantidad * PrecioUnitario) AS Importe
FROM etl.VentasLimpias
GROUP BY Sucursal
ORDER BY Importe DESC;
