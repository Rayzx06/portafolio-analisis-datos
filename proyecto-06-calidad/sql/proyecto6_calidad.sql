/* =====================================================================
   PROYECTO 6 · AUDITORÍA Y CALIDAD DE DATOS
   Base: VentasAcademia · Esquema: calidad
   Idea: las reglas de calidad se guardan como DATOS en una tabla (catálogo),
         y un solo procedimiento las ejecuta todas, guarda el resultado, el
         detalle de cada fila con error y una bitácora de ejecuciones.
   Audita: tablas de ventas (P1), inventario (P2), archivo ETL (P5) y una
           exportación ficticia del CRM con errores puestos a propósito.
   Requisitos: haber ejecutado antes los scripts de los proyectos 1, 2 y 5.
   Datos 100 % ficticios. Ejecución: abrir en SSMS y pulsar F5.
   ===================================================================== */
USE VentasAcademia;
GO
IF SCHEMA_ID(N'calidad') IS NULL EXEC(N'CREATE SCHEMA calidad');
GO
DROP VIEW      IF EXISTS calidad.vw_ResultadoActual;
DROP PROCEDURE IF EXISTS calidad.usp_EjecutarControles;
DROP TABLE     IF EXISTS calidad.Hallazgos;
DROP TABLE     IF EXISTS calidad.Resultados;
DROP TABLE     IF EXISTS calidad.Ejecuciones;
DROP TABLE     IF EXISTS calidad.Reglas;
DROP TABLE     IF EXISTS calidad.CRM_Clientes;
GO

-- BLOQUE 1 · Tablas
-- Exportación del CRM tal como llega (sin restricciones, para poder auditarla)
CREATE TABLE calidad.CRM_Clientes (
    FilaID        INT           NOT NULL PRIMARY KEY,
    Codigo        NVARCHAR(10)  NULL,
    Nombre        NVARCHAR(100) NULL,
    Ciudad        NVARCHAR(50)  NULL,
    Email         NVARCHAR(120) NULL,
    FechaAlta     DATE          NULL,
    LimiteCredito DECIMAL(10,2) NULL
);
-- Catálogo de reglas: cada regla es una consulta que devuelve las claves con error
CREATE TABLE calidad.Reglas (
    ReglaID      CHAR(3)        NOT NULL PRIMARY KEY,
    Dimension    NVARCHAR(20)   NOT NULL
                 CHECK (Dimension IN (N'Integridad', N'Validez', N'Consistencia', N'Unicidad', N'Completitud')),
    Tabla        NVARCHAR(60)   NOT NULL,
    Descripcion  NVARCHAR(200)  NOT NULL,
    Severidad    NVARCHAR(5)    NOT NULL CHECK (Severidad IN (N'Alta', N'Media')),
    UmbralPct    DECIMAL(5,2)   NOT NULL,      -- % de error tolerado
    SqlEvaluadas NVARCHAR(MAX)  NOT NULL,      -- cuántas filas se revisan
    SqlErrores   NVARCHAR(MAX)  NOT NULL,      -- qué filas fallan (una columna: la clave)
    Activa       BIT            NOT NULL DEFAULT 1
);
CREATE TABLE calidad.Ejecuciones (
    EjecucionID INT IDENTITY(1,1) PRIMARY KEY,
    FechaCorte  DATE         NOT NULL,
    Inicio      DATETIME2(0) NOT NULL,
    Fin         DATETIME2(0) NULL,
    Comentario  NVARCHAR(200) NULL
);
CREATE TABLE calidad.Resultados (
    EjecucionID INT          NOT NULL REFERENCES calidad.Ejecuciones(EjecucionID),
    ReglaID     CHAR(3)      NOT NULL REFERENCES calidad.Reglas(ReglaID),
    Evaluadas   INT          NULL,
    Errores     INT          NULL,
    PctError    DECIMAL(5,2) NULL,
    Estado      NVARCHAR(10) NOT NULL,          -- Aprobada / Fallida / Error
    MensajeError NVARCHAR(4000) NULL,
    CONSTRAINT PK_Resultados PRIMARY KEY (EjecucionID, ReglaID)
);
CREATE TABLE calidad.Hallazgos (                 -- una fila por registro con error
    EjecucionID INT          NOT NULL,
    ReglaID     CHAR(3)      NOT NULL,
    Clave       NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_Hallazgos PRIMARY KEY (EjecucionID, ReglaID, Clave)
);
GO

-- BLOQUE 2 · Datos: exportación del CRM (40 filas, con errores a propósito)
INSERT INTO calidad.CRM_Clientes (FilaID, Codigo, Nombre, Ciudad, Email, FechaAlta, LimiteCredito) VALUES
    (1, N'CRM-1001', N'Distribuidora Del Valle', N'La Paz', N'contacto@distribuidoradelvalle.example.com', N'2025-06-09', 15000.00),
    (2, N'CRM-1002', N'Importadora Del Valle', N'La Paz', N'contacto@importadoradelvalle.example.com', N'2026-02-21', 25000.00),
    (3, N'CRM-1003', N'Librería Mirador', N'Lapaz', N'contacto@libreriamirador.example.com', N'2025-08-17', 8000.00),
    (4, N'CRM-1004', N'Distribuidora Cumbre', N'Santa Cruz', N'contacto@distribuidoracumbre.example.com', N'2025-01-14', 8000.00),
    (5, N'CRM-1005', N'Ferretería Cumbre', NULL, N'contacto@ferreteriacumbre.example.com', N'2025-07-26', 20000.00),
    (6, N'CRM-1006', N'Comercial Chiquitana', N'Cochabamba', N'contacto@comercialchiquitana.example.com', N'2023-08-18', 8000.00),
    (7, N'CRM-1007', N'Consultora Illimani', N'Santa Cruz', N'contacto@consultoraillimani.example.com', N'2023-01-20', -5000.00),
    (8, N'CRM-1008', N'Librería Titicaca', N'Santa Cruz', N'contacto@libreriatiticaca.example.com', N'2024-02-25', 10000.00),
    (9, N'CRM-1009', N'Panadería Tunari', N'La Paz', N'contacto@panaderiatunari.example.com', N'2024-09-19', 10000.00),
    (10, N'CRM-1010', N'Distribuidora Los Andes', N'Santa Cruz', N'contactodistribuidoralosandes.example.com', N'2024-10-18', 10000.00),
    (11, N'CRM-1011', N'Ferretería Pando', N'La Paz', N'contacto@ferreteriapando.example.com', N'2024-09-27', 15000.00),
    (12, N'CRM-1012', N'Importadora Illimani', NULL, N'contacto@importadoraillimani.example.com', N'2026-06-04', 10000.00),
    (13, N'CRM-1013', N'Ferretería Illimani', N'Cochabamba', N'contacto@ferreteriaillimani.example.com', N'2026-08-31', 20000.00),
    (14, N'CRM-1014', N'Panadería Sajama', N'Cochabamba', N'contacto@panaderiasajama.example.com', N'2027-03-15', 10000.00),
    (15, N'CRM-1015', N'Consultora Cumbre', N'La Paz', N'contacto@consultoracumbre.example.com', N'2024-03-23', 5000.00),
    (16, N'CRM-1016', N'Consultora Del Valle', N'Cochabamba', N'contacto@consultoradelvalle.example.com', N'2023-01-26', 15000.00),
    (17, N'CRM-1017', N'Consultora Titicaca', N'Cochabamba', N'contacto@consultoratiticaca.example.com', N'2025-07-27', 5000.00),
    (18, N'CRM-1018', N'Panadería Chiquitana', N'La Paz', N'con tacto@panaderiachiquitana.example.com', N'2026-07-19', 25000.00),
    (19, N'CRM-1019', N'Importadora Amazonía', N'Cochabamba', N'contacto@importadoraamazonia.example.com', N'2023-08-03', 5000.00),
    (20, N'CRM-1020', N'Consultora Pando', N'Cochabamba', N'contacto@consultorapando.example.com', N'2023-02-05', -1.00),
    (21, N'CRM-1021', N'Servicios Mirador', N'Santa Cruz', N'contacto@serviciosmirador.example.com', N'2026-02-02', 25000.00),
    (22, N'CRM-1022', N'Servicios Cumbre', N'Santa Cruz', N'contacto@servicioscumbre.example.com', N'2023-07-27', 15000.00),
    (23, N'CRM-1023', N'Distribuidora Chiquitana', N'Cochabamba', N'contacto@distribuidorachiquitana.example.com', N'2023-07-23', 25000.00),
    (24, N'CRM-1024', N'Ferretería Titicaca', N'La Paz', N'contacto@sindominio', N'2026-05-13', 5000.00),
    (25, N'CRM-1025', N'Comercial Tunari', N'La Paz', N'contacto@comercialtunari.example.com', N'2026-10-05', 8000.00),
    (26, N'CRM-1026', N'Farmacia Tunari', N'Sta. Cruz', N'contacto@farmaciatunari.example.com', N'2025-02-03', 20000.00),
    (27, N'CRM-1027', N'Inversiones Del Valle', NULL, N'contacto@inversionesdelvalle.example.com', N'2025-04-29', 10000.00),
    (28, N'CRM-1028', N'Servicios Sajama', N'Santa Cruz', N'contacto@serviciossajama.example.com', N'2023-12-11', 8000.00),
    (29, N'CRM-1029', N'Servicios Titicaca', N'La Paz', N'contacto@serviciostiticaca.example.com', N'2026-12-28', 5000.00),
    (30, N'CRM-1008', N'Distribuidora Titicaca', N'La Paz', N'contacto@distribuidoratiticaca.example.com', N'2025-03-14', 20000.00),
    (31, N'CRM-1031', N'Panadería Mirador', N'Cochabamba', NULL, N'2026-04-26', 25000.00),
    (32, N'CRM-1032', N'Farmacia Chiquitana', N'Cochabamba', N'contacto@farmaciachiquitana.example.com', N'2025-02-11', 8000.00),
    (33, N'CRM-1033', N'Distribuidora Amazonía', N'   ', N'contacto@distribuidoraamazonia.example.com', N'2024-11-28', 25000.00),
    (34, N'CRM-1034', N'Comercial Cumbre', N'Cochabamba', N'contacto@comercialcumbre.example.com', N'2023-06-18', 25000.00),
    (35, N'CRM-1035', N'Librería Chiquitana', N'Santa Cruz', N'contacto@libreriachiquitana.example.com', N'2025-01-13', 25000.00),
    (36, N'CRM-1015', N'Inversiones Los Andes', N'Cochabamba', N'contacto@inversioneslosandes.example.com', N'2026-10-02', 20000.00),
    (37, N'CRM-1037', N'Panadería Los Andes', N'Cochabamba', N'contacto@panaderialosandes.example.com', N'2025-12-31', 8000.00),
    (38, N'CRM-1038', N'Distribuidora Sajama', N'Cochabamba', N'contacto@distribuidorasajama.example.com', N'2023-09-11', 25000.00),
    (39, N'CRM-1022', N'Importadora Cumbre', N'La Paz', N'contacto@importadoracumbre.example.com', N'2024-04-06', 20000.00),
    (40, N'CRM-1040', N'Servicios Chiquitana', N'Santa Cruz', N'contacto@servicioschiquitana.example.com', N'2024-10-29', 25000.00);
GO

-- BLOQUE 3 · Catálogo de reglas (13 reglas en 5 dimensiones de calidad)
INSERT INTO calidad.Reglas (ReglaID, Dimension, Tabla, Descripcion, Severidad, UmbralPct, SqlEvaluadas, SqlErrores) VALUES
    (N'R01', N'Integridad', N'dbo.DetalleVentas', N'Línea de venta sin factura (cabecera) existente', N'Alta', 0,
     N'SELECT COUNT(*) FROM dbo.DetalleVentas',
     N'SELECT CAST(d.DetalleID AS NVARCHAR(50)) FROM dbo.DetalleVentas AS d WHERE NOT EXISTS (SELECT 1 FROM dbo.Ventas AS v WHERE v.VentaID = d.VentaID)'),
    (N'R02', N'Integridad', N'dbo.Ventas', N'Factura con cliente inexistente', N'Alta', 0,
     N'SELECT COUNT(*) FROM dbo.Ventas',
     N'SELECT CAST(v.VentaID AS NVARCHAR(50)) FROM dbo.Ventas AS v WHERE NOT EXISTS (SELECT 1 FROM dbo.Clientes AS c WHERE c.ClienteID = v.ClienteID)'),
    (N'R03', N'Validez', N'dbo.DetalleVentas', N'Cantidad o precio menor o igual a cero', N'Alta', 0,
     N'SELECT COUNT(*) FROM dbo.DetalleVentas',
     N'SELECT CAST(DetalleID AS NVARCHAR(50)) FROM dbo.DetalleVentas WHERE Cantidad <= 0 OR PrecioUnitario <= 0'),
    (N'R04', N'Consistencia', N'dbo.DetalleVentas', N'Precio de venta que se aparta más de 20 % del precio de lista', N'Media', 5,
     N'SELECT COUNT(*) FROM dbo.DetalleVentas',
     N'SELECT CAST(d.DetalleID AS NVARCHAR(50)) FROM dbo.DetalleVentas AS d JOIN dbo.Productos AS p ON p.ProductoID = d.ProductoID WHERE ABS(d.PrecioUnitario - p.PrecioUnitario) > 0.20 * p.PrecioUnitario'),
    (N'R05', N'Validez', N'dbo.Ventas', N'Fecha de venta posterior a la fecha de corte', N'Alta', 0,
     N'SELECT COUNT(*) FROM dbo.Ventas',
     N'SELECT CAST(VentaID AS NVARCHAR(50)) FROM dbo.Ventas WHERE FechaVenta > @FechaCorte'),
    (N'R06', N'Validez', N'dbo.MovimientosInventario', N'Movimiento de inventario con cantidad menor o igual a cero', N'Alta', 0,
     N'SELECT COUNT(*) FROM dbo.MovimientosInventario',
     N'SELECT CAST(MovimientoID AS NVARCHAR(50)) FROM dbo.MovimientosInventario WHERE Cantidad <= 0'),
    (N'R07', N'Validez', N'etl.stg_VentasArchivo', N'Filas del archivo de sucursales rechazadas por la ETL', N'Media', 5,
     N'SELECT COUNT(*) FROM etl.stg_VentasArchivo',
     N'SELECT CAST(FilaArchivo AS NVARCHAR(50)) FROM etl.Rechazos'),
    (N'R08', N'Unicidad', N'calidad.CRM_Clientes', N'Código de cliente repetido', N'Alta', 0,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE Codigo IN (SELECT Codigo FROM calidad.CRM_Clientes GROUP BY Codigo HAVING COUNT(*) > 1)'),
    (N'R09', N'Completitud', N'calidad.CRM_Clientes', N'Ciudad vacía', N'Media', 5,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE Ciudad IS NULL OR LTRIM(RTRIM(Ciudad)) = '''''),
    (N'R10', N'Validez', N'calidad.CRM_Clientes', N'Correo vacío o con formato no válido', N'Media', 5,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE Email IS NULL OR Email NOT LIKE ''%_@_%._%'' OR Email LIKE ''% %'''),
    (N'R11', N'Validez', N'calidad.CRM_Clientes', N'Fecha de alta posterior a la fecha de corte', N'Alta', 0,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE FechaAlta > @FechaCorte'),
    (N'R12', N'Validez', N'calidad.CRM_Clientes', N'Límite de crédito negativo', N'Alta', 0,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE LimiteCredito < 0'),
    (N'R13', N'Consistencia', N'calidad.CRM_Clientes', N'Ciudad escrita fuera del catálogo oficial', N'Media', 0,
     N'SELECT COUNT(*) FROM calidad.CRM_Clientes',
     N'SELECT CAST(FilaID AS NVARCHAR(50)) FROM calidad.CRM_Clientes WHERE LTRIM(RTRIM(Ciudad)) <> '''' AND Ciudad NOT IN (SELECT Ciudad FROM dbo.Clientes)');
GO

-- BLOQUE 4 · Procedimiento que ejecuta todas las reglas activas
--   Usa SQL dinámico (sp_executesql) porque la consulta de cada regla vive en la tabla.
--   Si una regla falla por error técnico, se anota y se sigue con las demás.
CREATE PROCEDURE calidad.usp_EjecutarControles
    @FechaCorte DATE,
    @Comentario NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @EjecucionID INT, @ReglaID CHAR(3), @SqlEval NVARCHAR(MAX), @SqlErr NVARCHAR(MAX),
            @Umbral DECIMAL(5,2), @Evaluadas INT, @Errores INT, @Pct DECIMAL(5,2), @Sql NVARCHAR(MAX);

    INSERT INTO calidad.Ejecuciones (FechaCorte, Inicio, Comentario) VALUES (@FechaCorte, SYSDATETIME(), @Comentario);
    SET @EjecucionID = SCOPE_IDENTITY();

    CREATE TABLE #Err (Clave NVARCHAR(50));

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT ReglaID, SqlEvaluadas, SqlErrores, UmbralPct FROM calidad.Reglas WHERE Activa = 1 ORDER BY ReglaID;
    OPEN cur;
    FETCH NEXT FROM cur INTO @ReglaID, @SqlEval, @SqlErr, @Umbral;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            TRUNCATE TABLE #Err;
            -- a) cuántas filas se evalúan
            SET @Sql = N'SELECT @n = (' + @SqlEval + N');';
            EXEC sp_executesql @Sql, N'@FechaCorte DATE, @n INT OUTPUT', @FechaCorte = @FechaCorte, @n = @Evaluadas OUTPUT;
            -- b) qué filas fallan
            INSERT INTO #Err (Clave)
            EXEC sp_executesql @SqlErr, N'@FechaCorte DATE', @FechaCorte = @FechaCorte;
            SELECT @Errores = COUNT(*) FROM #Err;
            SET @Pct = CASE WHEN @Evaluadas > 0 THEN CAST(100.0 * @Errores / @Evaluadas AS DECIMAL(5,2)) ELSE 0 END;

            INSERT INTO calidad.Resultados (EjecucionID, ReglaID, Evaluadas, Errores, PctError, Estado)
            VALUES (@EjecucionID, @ReglaID, @Evaluadas, @Errores, @Pct,
                    CASE WHEN @Pct <= @Umbral THEN N'Aprobada' ELSE N'Fallida' END);

            INSERT INTO calidad.Hallazgos (EjecucionID, ReglaID, Clave)
            SELECT DISTINCT @EjecucionID, @ReglaID, Clave FROM #Err;
        END TRY
        BEGIN CATCH
            INSERT INTO calidad.Resultados (EjecucionID, ReglaID, Estado, MensajeError)
            VALUES (@EjecucionID, @ReglaID, N'Error', ERROR_MESSAGE());
        END CATCH;
        FETCH NEXT FROM cur INTO @ReglaID, @SqlEval, @SqlErr, @Umbral;
    END
    CLOSE cur; DEALLOCATE cur;

    UPDATE calidad.Ejecuciones SET Fin = SYSDATETIME() WHERE EjecucionID = @EjecucionID;
END;
GO

-- Vista: resultado de la última ejecución con los datos de cada regla
CREATE VIEW calidad.vw_ResultadoActual AS
SELECT r.EjecucionID, g.ReglaID, g.Dimension, g.Tabla, g.Descripcion, g.Severidad, g.UmbralPct,
       r.Evaluadas, r.Errores, r.PctError, r.Estado
FROM calidad.Resultados AS r
JOIN calidad.Reglas     AS g ON g.ReglaID = r.ReglaID
WHERE r.EjecucionID = (SELECT MAX(EjecucionID) FROM calidad.Ejecuciones);
GO

-- BLOQUE 5 · Ciclo de calidad: auditar → corregir lo que se puede → volver a auditar
EXEC calidad.usp_EjecutarControles @FechaCorte = '2026-12-10', @Comentario = N'Auditoría inicial';
GO
-- Corrección: estandarizar los nombres de ciudad mal escritos (se puede hacer aquí).
-- Los demás errores (correos, fechas, límites, códigos repetidos) se devuelven al área dueña del CRM.
UPDATE calidad.CRM_Clientes SET Ciudad = N'La Paz'     WHERE Ciudad = N'Lapaz';
UPDATE calidad.CRM_Clientes SET Ciudad = N'Santa Cruz' WHERE Ciudad = N'Sta. Cruz';
GO
EXEC calidad.usp_EjecutarControles @FechaCorte = '2026-12-10', @Comentario = N'Tras estandarizar ciudades';
GO

/* =====================================================================
   RESULTADOS (solo lectura)
   ===================================================================== */
-- CONSULTA 1 · Resultado por regla (última ejecución)
SELECT ReglaID, Dimension, Tabla, Descripcion, Severidad, UmbralPct, Evaluadas, Errores, PctError, Estado
FROM calidad.vw_ResultadoActual
ORDER BY ReglaID;

-- CONSULTA 2 · Índice de calidad por ejecución (% de reglas aprobadas)
SELECT e.EjecucionID, e.Comentario,
       SUM(CASE WHEN r.Estado = N'Aprobada' THEN 1 ELSE 0 END) AS Aprobadas,
       COUNT(*) AS Reglas,
       CAST(100.0 * SUM(CASE WHEN r.Estado = N'Aprobada' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,1)) AS IndiceCalidadPct
FROM calidad.Ejecuciones AS e
JOIN calidad.Resultados  AS r ON r.EjecucionID = e.EjecucionID
GROUP BY e.EjecucionID, e.Comentario
ORDER BY e.EjecucionID;

-- CONSULTA 3 · Índice por dimensión (última ejecución)
SELECT Dimension,
       SUM(CASE WHEN Estado = N'Aprobada' THEN 1 ELSE 0 END) AS Aprobadas,
       COUNT(*) AS Reglas
FROM calidad.vw_ResultadoActual
GROUP BY Dimension
ORDER BY Dimension;

-- CONSULTA 4 · Lista para devolver al área del CRM: cada fila con sus errores
SELECT c.FilaID, c.Codigo, c.Nombre, c.Ciudad, c.Email, c.FechaAlta, c.LimiteCredito,
       STRING_AGG(g.Descripcion, N' | ') WITHIN GROUP (ORDER BY g.ReglaID) AS Problemas
FROM calidad.Hallazgos    AS h
JOIN calidad.Reglas       AS g ON g.ReglaID = h.ReglaID
JOIN calidad.CRM_Clientes AS c ON CAST(c.FilaID AS NVARCHAR(50)) = h.Clave
WHERE g.Tabla = N'calidad.CRM_Clientes'
  AND h.EjecucionID = (SELECT MAX(EjecucionID) FROM calidad.Ejecuciones)
GROUP BY c.FilaID, c.Codigo, c.Nombre, c.Ciudad, c.Email, c.FechaAlta, c.LimiteCredito
ORDER BY c.FilaID;
