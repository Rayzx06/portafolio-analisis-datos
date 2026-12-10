/* =====================================================================
   PROYECTO 3 · ANÁLISIS DE RECURSOS HUMANOS: AUSENTISMO Y ROTACIÓN
   Base: VentasAcademia · Esquema: rrhh
   Datos 100 % ficticios. Los empleados se identifican solo con un código
   (EMP-001…): no se guardan nombres ni datos personales sensibles.
   Periodo de análisis: 1-ene-2026 al 30-nov-2026.
   Ejecución: abrir en SSMS y pulsar F5.
   ===================================================================== */
USE VentasAcademia;
GO

-- BLOQUE 1 · Esquema propio para RR. HH. (un esquema agrupa tablas, como una carpeta)
IF SCHEMA_ID(N'rrhh') IS NULL EXEC(N'CREATE SCHEMA rrhh');
GO
DROP VIEW  IF EXISTS rrhh.vw_IndicadoresDepartamento;
DROP TABLE IF EXISTS rrhh.Ausencias;
DROP TABLE IF EXISTS rrhh.Empleados;
DROP TABLE IF EXISTS rrhh.Departamentos;
DROP TABLE IF EXISTS rrhh.Calendario;
GO

-- BLOQUE 2 · Tablas
CREATE TABLE rrhh.Departamentos (
    DepartamentoID INT          NOT NULL PRIMARY KEY,
    Departamento   NVARCHAR(40) NOT NULL
);
CREATE TABLE rrhh.Empleados (
    EmpleadoID     INT          NOT NULL PRIMARY KEY,
    Codigo         NVARCHAR(10) NOT NULL UNIQUE,      -- identificador anónimo
    DepartamentoID INT          NOT NULL REFERENCES rrhh.Departamentos(DepartamentoID),
    Cargo          NVARCHAR(20) NOT NULL,
    FechaIngreso   DATE         NOT NULL,
    FechaBaja      DATE         NULL,                 -- NULL = sigue activo
    MotivoBaja     NVARCHAR(15) NULL
        CHECK (MotivoBaja IN (N'Voluntaria', N'Involuntaria')),
    CONSTRAINT CK_Baja_Posterior CHECK (FechaBaja IS NULL OR FechaBaja > FechaIngreso)
);
CREATE TABLE rrhh.Ausencias (           -- una fila por día de ausencia
    AusenciaID INT          NOT NULL PRIMARY KEY,
    EmpleadoID INT          NOT NULL REFERENCES rrhh.Empleados(EmpleadoID),
    Fecha      DATE         NOT NULL,
    Tipo       NVARCHAR(15) NOT NULL
        CHECK (Tipo IN (N'Enfermedad', N'Personal', N'Injustificada')),
    CONSTRAINT UQ_Ausencia UNIQUE (EmpleadoID, Fecha)  -- no se registra dos veces el mismo día
);
CREATE TABLE rrhh.Calendario (
    Fecha      DATE NOT NULL PRIMARY KEY,
    EsLaboral  BIT  NOT NULL               -- 1 = lunes a viernes
);
GO

-- BLOQUE 3 · Calendario con CTE recursiva (genera un día por fila)
--   (DATEDIFF(DAY, '19000101', Fecha) % 7): 0 = lunes … 6 = domingo, sin depender del idioma
WITH Dias AS (
    SELECT CAST('2026-01-01' AS DATE) AS Fecha
    UNION ALL
    SELECT DATEADD(DAY, 1, Fecha) FROM Dias WHERE Fecha < '2026-11-30'
)
INSERT INTO rrhh.Calendario (Fecha, EsLaboral)
SELECT Fecha, CASE WHEN DATEDIFF(DAY, '19000101', Fecha) % 7 < 5 THEN 1 ELSE 0 END
FROM Dias
OPTION (MAXRECURSION 400);
GO

-- BLOQUE 4 · Datos
INSERT INTO rrhh.Departamentos (DepartamentoID, Departamento) VALUES
    (1, N'Ventas'),
    (2, N'Logística'),
    (3, N'Finanzas'),
    (4, N'Tecnología'),
    (5, N'Atención al Cliente');
INSERT INTO rrhh.Empleados (EmpleadoID, Codigo, DepartamentoID, Cargo, FechaIngreso, FechaBaja, MotivoBaja) VALUES
    (1, N'EMP-001', 1, N'Jefe', N'2019-05-03', NULL, NULL),
    (2, N'EMP-002', 1, N'Analista', N'2021-08-01', NULL, NULL),
    (3, N'EMP-003', 1, N'Analista', N'2019-02-25', NULL, NULL),
    (4, N'EMP-004', 1, N'Analista', N'2024-12-20', NULL, NULL),
    (5, N'EMP-005', 1, N'Analista', N'2024-02-22', NULL, NULL),
    (6, N'EMP-006', 1, N'Analista', N'2023-07-04', NULL, NULL),
    (7, N'EMP-007', 1, N'Asistente', N'2020-09-09', N'2026-06-11', N'Involuntaria'),
    (8, N'EMP-008', 1, N'Asistente', N'2025-09-07', NULL, NULL),
    (9, N'EMP-009', 1, N'Asistente', N'2022-06-16', NULL, NULL),
    (10, N'EMP-010', 1, N'Analista', N'2021-12-31', NULL, NULL),
    (11, N'EMP-011', 1, N'Analista', N'2023-10-05', NULL, NULL),
    (12, N'EMP-012', 1, N'Analista', N'2019-01-03', NULL, NULL),
    (13, N'EMP-013', 1, N'Asistente', N'2023-02-17', NULL, NULL),
    (14, N'EMP-014', 1, N'Asistente', N'2024-06-23', NULL, NULL),
    (15, N'EMP-015', 2, N'Jefe', N'2022-02-19', NULL, NULL),
    (16, N'EMP-016', 2, N'Asistente', N'2022-01-29', N'2026-11-10', N'Voluntaria'),
    (17, N'EMP-017', 2, N'Analista', N'2022-10-09', NULL, NULL),
    (18, N'EMP-018', 2, N'Analista', N'2024-09-24', NULL, NULL),
    (19, N'EMP-019', 2, N'Asistente', N'2023-11-19', NULL, NULL),
    (20, N'EMP-020', 2, N'Analista', N'2023-05-17', NULL, NULL),
    (21, N'EMP-021', 2, N'Asistente', N'2024-06-15', N'2026-02-09', N'Involuntaria'),
    (22, N'EMP-022', 2, N'Asistente', N'2025-07-09', NULL, NULL),
    (23, N'EMP-023', 2, N'Asistente', N'2023-04-10', NULL, NULL),
    (24, N'EMP-024', 2, N'Analista', N'2019-05-15', NULL, NULL),
    (25, N'EMP-025', 2, N'Analista', N'2023-04-07', NULL, NULL),
    (26, N'EMP-026', 2, N'Asistente', N'2024-02-13', NULL, NULL),
    (27, N'EMP-027', 3, N'Jefe', N'2021-06-14', NULL, NULL),
    (28, N'EMP-028', 3, N'Analista', N'2024-02-24', NULL, NULL),
    (29, N'EMP-029', 3, N'Analista', N'2023-05-16', NULL, NULL),
    (30, N'EMP-030', 3, N'Asistente', N'2020-04-09', NULL, NULL),
    (31, N'EMP-031', 3, N'Asistente', N'2018-05-16', NULL, NULL),
    (32, N'EMP-032', 3, N'Analista', N'2023-02-20', NULL, NULL),
    (33, N'EMP-033', 3, N'Supervisor', N'2022-01-14', NULL, NULL),
    (34, N'EMP-034', 4, N'Jefe', N'2023-06-12', NULL, NULL),
    (35, N'EMP-035', 4, N'Analista', N'2023-03-27', NULL, NULL),
    (36, N'EMP-036', 4, N'Analista', N'2022-11-14', NULL, NULL),
    (37, N'EMP-037', 4, N'Asistente', N'2021-04-03', NULL, NULL),
    (38, N'EMP-038', 4, N'Asistente', N'2019-02-07', NULL, NULL),
    (39, N'EMP-039', 4, N'Asistente', N'2023-10-12', NULL, NULL),
    (40, N'EMP-040', 4, N'Supervisor', N'2020-01-20', NULL, NULL),
    (41, N'EMP-041', 4, N'Supervisor', N'2023-05-17', NULL, NULL),
    (42, N'EMP-042', 4, N'Asistente', N'2023-08-04', NULL, NULL),
    (43, N'EMP-043', 5, N'Jefe', N'2022-08-12', NULL, NULL),
    (44, N'EMP-044', 5, N'Asistente', N'2019-08-23', N'2026-01-15', N'Voluntaria'),
    (45, N'EMP-045', 5, N'Analista', N'2018-12-07', N'2026-03-17', N'Voluntaria'),
    (46, N'EMP-046', 5, N'Analista', N'2021-01-04', NULL, NULL),
    (47, N'EMP-047', 5, N'Asistente', N'2019-09-26', NULL, NULL),
    (48, N'EMP-048', 5, N'Analista', N'2024-06-10', NULL, NULL),
    (49, N'EMP-049', 5, N'Analista', N'2023-07-09', NULL, NULL),
    (50, N'EMP-050', 5, N'Asistente', N'2024-02-14', NULL, NULL),
    (51, N'EMP-051', 5, N'Analista', N'2024-09-15', NULL, NULL),
    (52, N'EMP-052', 5, N'Asistente', N'2018-12-12', N'2026-03-25', N'Involuntaria'),
    (53, N'EMP-053', 5, N'Analista', N'2021-06-07', N'2026-04-01', N'Voluntaria'),
    (54, N'EMP-054', 5, N'Supervisor', N'2018-02-27', N'2026-02-21', N'Voluntaria'),
    (55, N'EMP-055', 1, N'Asistente', N'2026-06-19', NULL, NULL),
    (57, N'EMP-057', 2, N'Asistente', N'2026-03-07', NULL, NULL),
    (58, N'EMP-058', 5, N'Asistente', N'2026-01-29', NULL, NULL),
    (59, N'EMP-059', 5, N'Analista', N'2026-04-22', NULL, NULL),
    (60, N'EMP-060', 5, N'Asistente', N'2026-04-11', NULL, NULL),
    (61, N'EMP-061', 5, N'Analista', N'2026-05-11', NULL, NULL),
    (62, N'EMP-062', 5, N'Supervisor', N'2026-03-21', NULL, NULL);
INSERT INTO rrhh.Ausencias (AusenciaID, EmpleadoID, Fecha, Tipo) VALUES
    (1, 1, N'2026-02-26', N'Enfermedad'),
    (2, 1, N'2026-02-27', N'Enfermedad'),
    (3, 1, N'2026-08-13', N'Injustificada'),
    (4, 1, N'2026-11-09', N'Personal'),
    (5, 2, N'2026-01-01', N'Enfermedad'),
    (6, 2, N'2026-01-02', N'Enfermedad'),
    (7, 2, N'2026-05-05', N'Personal'),
    (8, 3, N'2026-10-20', N'Enfermedad'),
    (9, 3, N'2026-10-21', N'Enfermedad'),
    (10, 3, N'2026-11-17', N'Enfermedad'),
    (11, 4, N'2026-03-24', N'Enfermedad'),
    (12, 4, N'2026-03-25', N'Enfermedad'),
    (13, 4, N'2026-03-26', N'Enfermedad'),
    (14, 4, N'2026-03-27', N'Enfermedad'),
    (15, 4, N'2026-10-13', N'Enfermedad'),
    (16, 5, N'2026-01-15', N'Personal'),
    (17, 5, N'2026-02-09', N'Enfermedad'),
    (18, 5, N'2026-04-29', N'Injustificada'),
    (19, 5, N'2026-11-02', N'Enfermedad'),
    (20, 6, N'2026-01-26', N'Enfermedad'),
    (21, 6, N'2026-10-13', N'Enfermedad'),
    (22, 6, N'2026-10-14', N'Enfermedad'),
    (23, 6, N'2026-10-15', N'Injustificada'),
    (24, 7, N'2026-03-05', N'Personal'),
    (25, 7, N'2026-04-30', N'Personal'),
    (26, 8, N'2026-04-30', N'Enfermedad'),
    (27, 8, N'2026-05-01', N'Enfermedad'),
    (28, 8, N'2026-08-05', N'Enfermedad'),
    (29, 9, N'2026-02-10', N'Enfermedad'),
    (30, 9, N'2026-02-11', N'Enfermedad'),
    (31, 9, N'2026-02-12', N'Enfermedad'),
    (32, 9, N'2026-03-20', N'Enfermedad'),
    (33, 9, N'2026-03-23', N'Enfermedad'),
    (34, 9, N'2026-10-27', N'Enfermedad'),
    (35, 9, N'2026-10-28', N'Enfermedad'),
    (36, 10, N'2026-03-10', N'Enfermedad'),
    (37, 10, N'2026-10-29', N'Enfermedad'),
    (38, 11, N'2026-05-08', N'Enfermedad'),
    (39, 11, N'2026-07-08', N'Enfermedad'),
    (40, 11, N'2026-07-09', N'Enfermedad'),
    (41, 11, N'2026-07-10', N'Enfermedad'),
    (42, 12, N'2026-09-29', N'Personal'),
    (43, 13, N'2026-04-13', N'Enfermedad'),
    (44, 13, N'2026-05-27', N'Personal'),
    (45, 13, N'2026-07-16', N'Enfermedad'),
    (46, 13, N'2026-07-17', N'Enfermedad'),
    (47, 13, N'2026-07-27', N'Enfermedad'),
    (48, 13, N'2026-07-28', N'Enfermedad'),
    (49, 13, N'2026-07-29', N'Enfermedad'),
    (50, 13, N'2026-08-03', N'Enfermedad'),
    (51, 14, N'2026-02-24', N'Enfermedad'),
    (52, 14, N'2026-02-25', N'Enfermedad'),
    (53, 14, N'2026-09-01', N'Enfermedad'),
    (54, 14, N'2026-09-02', N'Enfermedad'),
    (55, 14, N'2026-09-03', N'Enfermedad'),
    (56, 14, N'2026-09-30', N'Enfermedad'),
    (57, 14, N'2026-10-01', N'Enfermedad'),
    (58, 15, N'2026-01-08', N'Enfermedad'),
    (59, 15, N'2026-01-09', N'Enfermedad'),
    (60, 15, N'2026-01-21', N'Enfermedad'),
    (61, 15, N'2026-01-22', N'Enfermedad'),
    (62, 15, N'2026-01-23', N'Enfermedad'),
    (63, 15, N'2026-10-06', N'Personal'),
    (64, 16, N'2026-02-16', N'Personal'),
    (65, 16, N'2026-02-27', N'Injustificada'),
    (66, 16, N'2026-04-09', N'Enfermedad'),
    (67, 16, N'2026-07-23', N'Enfermedad'),
    (68, 17, N'2026-05-26', N'Enfermedad'),
    (69, 17, N'2026-05-27', N'Enfermedad'),
    (70, 17, N'2026-05-28', N'Enfermedad'),
    (71, 17, N'2026-05-29', N'Enfermedad'),
    (72, 17, N'2026-10-16', N'Enfermedad'),
    (73, 17, N'2026-11-02', N'Enfermedad'),
    (74, 17, N'2026-11-03', N'Enfermedad'),
    (75, 17, N'2026-11-04', N'Enfermedad'),
    (76, 18, N'2026-02-19', N'Injustificada'),
    (77, 18, N'2026-03-17', N'Personal'),
    (78, 18, N'2026-04-20', N'Enfermedad'),
    (79, 18, N'2026-04-21', N'Enfermedad'),
    (80, 18, N'2026-04-22', N'Enfermedad'),
    (81, 18, N'2026-05-27', N'Enfermedad'),
    (82, 18, N'2026-05-28', N'Enfermedad'),
    (83, 18, N'2026-07-01', N'Enfermedad'),
    (84, 18, N'2026-07-17', N'Personal'),
    (85, 18, N'2026-10-15', N'Enfermedad'),
    (86, 18, N'2026-10-16', N'Enfermedad'),
    (87, 19, N'2026-08-17', N'Enfermedad'),
    (88, 19, N'2026-08-27', N'Enfermedad'),
    (89, 19, N'2026-08-28', N'Enfermedad'),
    (90, 19, N'2026-11-13', N'Enfermedad'),
    (91, 20, N'2026-02-12', N'Enfermedad'),
    (92, 20, N'2026-02-13', N'Enfermedad'),
    (93, 20, N'2026-02-25', N'Injustificada'),
    (94, 20, N'2026-03-03', N'Enfermedad'),
    (95, 20, N'2026-03-18', N'Personal'),
    (96, 20, N'2026-05-29', N'Personal'),
    (97, 20, N'2026-06-18', N'Enfermedad'),
    (98, 20, N'2026-06-25', N'Enfermedad'),
    (99, 20, N'2026-06-26', N'Enfermedad'),
    (100, 20, N'2026-09-28', N'Personal'),
    (101, 20, N'2026-10-28', N'Enfermedad'),
    (102, 20, N'2026-10-29', N'Enfermedad'),
    (103, 20, N'2026-10-30', N'Enfermedad'),
    (104, 20, N'2026-11-02', N'Enfermedad'),
    (105, 20, N'2026-11-03', N'Enfermedad'),
    (106, 20, N'2026-11-04', N'Enfermedad'),
    (107, 20, N'2026-11-10', N'Enfermedad'),
    (108, 20, N'2026-11-30', N'Personal'),
    (109, 22, N'2026-02-05', N'Enfermedad'),
    (110, 22, N'2026-02-06', N'Enfermedad'),
    (111, 22, N'2026-02-16', N'Enfermedad'),
    (112, 22, N'2026-02-17', N'Enfermedad'),
    (113, 22, N'2026-02-18', N'Enfermedad'),
    (114, 22, N'2026-03-18', N'Enfermedad'),
    (115, 22, N'2026-03-19', N'Enfermedad'),
    (116, 22, N'2026-05-19', N'Enfermedad'),
    (117, 22, N'2026-05-20', N'Enfermedad'),
    (118, 22, N'2026-05-21', N'Enfermedad'),
    (119, 22, N'2026-07-23', N'Enfermedad'),
    (120, 22, N'2026-07-24', N'Enfermedad'),
    (121, 22, N'2026-08-03', N'Enfermedad'),
    (122, 22, N'2026-08-04', N'Enfermedad'),
    (123, 22, N'2026-08-05', N'Enfermedad'),
    (124, 22, N'2026-08-06', N'Enfermedad'),
    (125, 22, N'2026-09-10', N'Personal'),
    (126, 22, N'2026-10-01', N'Personal'),
    (127, 23, N'2026-03-25', N'Personal'),
    (128, 23, N'2026-04-24', N'Enfermedad'),
    (129, 23, N'2026-06-01', N'Enfermedad'),
    (130, 23, N'2026-06-02', N'Enfermedad'),
    (131, 23, N'2026-06-03', N'Enfermedad'),
    (132, 23, N'2026-06-04', N'Enfermedad'),
    (133, 23, N'2026-06-29', N'Personal'),
    (134, 24, N'2026-01-12', N'Enfermedad'),
    (135, 24, N'2026-01-13', N'Enfermedad'),
    (136, 24, N'2026-01-14', N'Enfermedad'),
    (137, 24, N'2026-05-26', N'Enfermedad'),
    (138, 24, N'2026-05-27', N'Enfermedad'),
    (139, 24, N'2026-05-28', N'Enfermedad'),
    (140, 24, N'2026-05-29', N'Enfermedad'),
    (141, 24, N'2026-07-22', N'Enfermedad'),
    (142, 24, N'2026-07-23', N'Enfermedad'),
    (143, 24, N'2026-07-24', N'Enfermedad'),
    (144, 24, N'2026-11-03', N'Enfermedad'),
    (145, 25, N'2026-01-06', N'Enfermedad'),
    (146, 25, N'2026-06-22', N'Injustificada'),
    (147, 25, N'2026-07-15', N'Personal'),
    (148, 25, N'2026-09-18', N'Enfermedad'),
    (149, 25, N'2026-09-21', N'Enfermedad'),
    (150, 26, N'2026-07-15', N'Enfermedad'),
    (151, 26, N'2026-07-16', N'Enfermedad'),
    (152, 26, N'2026-08-21', N'Enfermedad'),
    (153, 26, N'2026-08-24', N'Enfermedad'),
    (154, 26, N'2026-08-25', N'Enfermedad'),
    (155, 26, N'2026-08-26', N'Enfermedad'),
    (156, 26, N'2026-09-09', N'Injustificada'),
    (157, 26, N'2026-10-14', N'Personal'),
    (158, 27, N'2026-03-04', N'Personal'),
    (159, 27, N'2026-04-16', N'Personal'),
    (160, 27, N'2026-04-20', N'Injustificada'),
    (161, 27, N'2026-07-27', N'Enfermedad'),
    (162, 27, N'2026-11-04', N'Enfermedad'),
    (163, 27, N'2026-11-05', N'Enfermedad'),
    (164, 27, N'2026-11-06', N'Enfermedad'),
    (165, 27, N'2026-11-16', N'Enfermedad'),
    (166, 27, N'2026-11-17', N'Enfermedad'),
    (167, 28, N'2026-07-28', N'Enfermedad'),
    (168, 28, N'2026-07-29', N'Enfermedad'),
    (169, 28, N'2026-07-30', N'Enfermedad'),
    (170, 28, N'2026-08-12', N'Injustificada'),
    (171, 29, N'2026-02-25', N'Enfermedad'),
    (172, 29, N'2026-10-21', N'Enfermedad'),
    (173, 29, N'2026-10-22', N'Enfermedad'),
    (174, 29, N'2026-10-23', N'Enfermedad'),
    (175, 30, N'2026-05-21', N'Enfermedad'),
    (176, 30, N'2026-05-22', N'Enfermedad'),
    (177, 32, N'2026-05-27', N'Enfermedad'),
    (178, 32, N'2026-05-28', N'Enfermedad'),
    (179, 33, N'2026-02-09', N'Enfermedad'),
    (180, 33, N'2026-05-12', N'Enfermedad'),
    (181, 33, N'2026-05-13', N'Enfermedad'),
    (182, 33, N'2026-08-03', N'Enfermedad'),
    (183, 33, N'2026-10-27', N'Enfermedad'),
    (184, 33, N'2026-10-28', N'Enfermedad'),
    (185, 33, N'2026-10-29', N'Enfermedad'),
    (186, 33, N'2026-11-06', N'Enfermedad'),
    (187, 34, N'2026-08-05', N'Enfermedad'),
    (188, 34, N'2026-08-06', N'Enfermedad'),
    (189, 35, N'2026-01-23', N'Injustificada'),
    (190, 35, N'2026-02-16', N'Personal'),
    (191, 35, N'2026-04-20', N'Enfermedad'),
    (192, 35, N'2026-04-21', N'Enfermedad'),
    (193, 35, N'2026-04-22', N'Enfermedad'),
    (194, 36, N'2026-01-23', N'Injustificada'),
    (195, 36, N'2026-06-11', N'Injustificada'),
    (196, 36, N'2026-06-26', N'Enfermedad'),
    (197, 36, N'2026-08-13', N'Enfermedad'),
    (198, 36, N'2026-11-09', N'Enfermedad'),
    (199, 36, N'2026-11-10', N'Enfermedad'),
    (200, 36, N'2026-11-11', N'Enfermedad'),
    (201, 37, N'2026-09-16', N'Injustificada'),
    (202, 37, N'2026-11-04', N'Personal'),
    (203, 38, N'2026-01-21', N'Personal'),
    (204, 38, N'2026-03-30', N'Injustificada'),
    (205, 38, N'2026-06-02', N'Personal'),
    (206, 38, N'2026-06-16', N'Enfermedad'),
    (207, 38, N'2026-06-17', N'Enfermedad'),
    (208, 38, N'2026-06-18', N'Enfermedad'),
    (209, 38, N'2026-06-19', N'Enfermedad'),
    (210, 38, N'2026-06-25', N'Personal'),
    (211, 38, N'2026-11-25', N'Enfermedad'),
    (212, 38, N'2026-11-26', N'Enfermedad'),
    (213, 38, N'2026-11-27', N'Enfermedad'),
    (214, 40, N'2026-02-16', N'Personal'),
    (215, 40, N'2026-06-19', N'Enfermedad'),
    (216, 40, N'2026-11-09', N'Enfermedad'),
    (217, 41, N'2026-03-26', N'Enfermedad'),
    (218, 41, N'2026-03-27', N'Enfermedad'),
    (219, 41, N'2026-08-10', N'Enfermedad'),
    (220, 41, N'2026-08-11', N'Enfermedad'),
    (221, 41, N'2026-08-31', N'Enfermedad'),
    (222, 41, N'2026-10-12', N'Personal'),
    (223, 42, N'2026-06-24', N'Enfermedad'),
    (224, 42, N'2026-06-25', N'Enfermedad'),
    (225, 42, N'2026-06-26', N'Enfermedad'),
    (226, 42, N'2026-07-15', N'Enfermedad'),
    (227, 42, N'2026-07-16', N'Enfermedad'),
    (228, 42, N'2026-11-13', N'Enfermedad'),
    (229, 43, N'2026-04-28', N'Enfermedad'),
    (230, 43, N'2026-04-29', N'Enfermedad'),
    (231, 43, N'2026-05-26', N'Enfermedad'),
    (232, 43, N'2026-05-27', N'Enfermedad'),
    (233, 43, N'2026-09-29', N'Enfermedad'),
    (234, 43, N'2026-10-27', N'Enfermedad'),
    (235, 43, N'2026-10-28', N'Enfermedad'),
    (236, 43, N'2026-10-29', N'Personal'),
    (237, 45, N'2026-01-13', N'Personal'),
    (238, 46, N'2026-08-10', N'Enfermedad'),
    (239, 46, N'2026-08-11', N'Enfermedad'),
    (240, 46, N'2026-08-18', N'Personal'),
    (241, 46, N'2026-09-07', N'Enfermedad'),
    (242, 47, N'2026-03-04', N'Personal'),
    (243, 47, N'2026-03-05', N'Enfermedad'),
    (244, 47, N'2026-03-06', N'Enfermedad'),
    (245, 47, N'2026-09-14', N'Personal'),
    (246, 47, N'2026-09-29', N'Enfermedad'),
    (247, 47, N'2026-09-30', N'Enfermedad'),
    (248, 47, N'2026-10-01', N'Enfermedad'),
    (249, 47, N'2026-10-28', N'Enfermedad'),
    (250, 48, N'2026-01-29', N'Injustificada'),
    (251, 48, N'2026-03-26', N'Personal'),
    (252, 48, N'2026-03-30', N'Personal'),
    (253, 48, N'2026-04-16', N'Enfermedad'),
    (254, 48, N'2026-06-17', N'Enfermedad'),
    (255, 48, N'2026-06-18', N'Enfermedad'),
    (256, 48, N'2026-06-19', N'Enfermedad'),
    (257, 48, N'2026-08-17', N'Enfermedad'),
    (258, 48, N'2026-10-26', N'Enfermedad'),
    (259, 48, N'2026-10-27', N'Enfermedad'),
    (260, 48, N'2026-10-28', N'Enfermedad'),
    (261, 48, N'2026-10-29', N'Enfermedad'),
    (262, 48, N'2026-11-23', N'Enfermedad'),
    (263, 48, N'2026-11-24', N'Enfermedad'),
    (264, 48, N'2026-11-25', N'Enfermedad'),
    (265, 48, N'2026-11-26', N'Enfermedad'),
    (266, 49, N'2026-02-25', N'Enfermedad'),
    (267, 49, N'2026-02-26', N'Enfermedad'),
    (268, 49, N'2026-02-27', N'Enfermedad'),
    (269, 49, N'2026-04-24', N'Enfermedad'),
    (270, 49, N'2026-05-08', N'Enfermedad'),
    (271, 49, N'2026-05-11', N'Enfermedad'),
    (272, 49, N'2026-05-22', N'Personal'),
    (273, 49, N'2026-07-03', N'Injustificada'),
    (274, 49, N'2026-09-02', N'Personal'),
    (275, 49, N'2026-09-08', N'Injustificada'),
    (276, 49, N'2026-10-29', N'Enfermedad'),
    (277, 49, N'2026-10-30', N'Enfermedad'),
    (278, 50, N'2026-02-06', N'Enfermedad'),
    (279, 50, N'2026-02-19', N'Injustificada'),
    (280, 50, N'2026-04-08', N'Enfermedad'),
    (281, 50, N'2026-04-09', N'Enfermedad'),
    (282, 50, N'2026-04-10', N'Enfermedad'),
    (283, 50, N'2026-04-20', N'Personal'),
    (284, 50, N'2026-07-08', N'Enfermedad'),
    (285, 50, N'2026-07-09', N'Enfermedad'),
    (286, 50, N'2026-07-10', N'Enfermedad'),
    (287, 50, N'2026-10-29', N'Personal'),
    (288, 50, N'2026-11-27', N'Personal'),
    (289, 51, N'2026-01-27', N'Personal'),
    (290, 51, N'2026-02-26', N'Enfermedad'),
    (291, 51, N'2026-02-27', N'Enfermedad'),
    (292, 51, N'2026-06-30', N'Enfermedad'),
    (293, 51, N'2026-07-01', N'Enfermedad'),
    (294, 51, N'2026-07-17', N'Enfermedad'),
    (295, 51, N'2026-09-07', N'Enfermedad'),
    (296, 51, N'2026-09-08', N'Enfermedad'),
    (297, 51, N'2026-10-13', N'Enfermedad'),
    (298, 51, N'2026-10-14', N'Enfermedad'),
    (299, 52, N'2026-02-02', N'Enfermedad'),
    (300, 52, N'2026-02-03', N'Enfermedad'),
    (301, 52, N'2026-02-04', N'Enfermedad'),
    (302, 52, N'2026-02-19', N'Enfermedad'),
    (303, 52, N'2026-02-20', N'Enfermedad'),
    (304, 53, N'2026-03-13', N'Enfermedad'),
    (305, 54, N'2026-02-20', N'Enfermedad'),
    (306, 55, N'2026-06-25', N'Personal'),
    (307, 55, N'2026-08-05', N'Enfermedad'),
    (308, 55, N'2026-08-14', N'Enfermedad'),
    (309, 55, N'2026-08-17', N'Enfermedad'),
    (310, 55, N'2026-11-10', N'Enfermedad'),
    (311, 55, N'2026-11-11', N'Enfermedad'),
    (312, 55, N'2026-11-12', N'Enfermedad'),
    (313, 55, N'2026-11-13', N'Enfermedad'),
    (314, 57, N'2026-04-23', N'Personal'),
    (315, 57, N'2026-07-24', N'Enfermedad'),
    (316, 57, N'2026-08-21', N'Enfermedad'),
    (317, 57, N'2026-09-21', N'Injustificada'),
    (318, 58, N'2026-03-20', N'Enfermedad'),
    (319, 58, N'2026-09-11', N'Personal'),
    (320, 58, N'2026-10-06', N'Enfermedad'),
    (321, 58, N'2026-10-07', N'Enfermedad'),
    (322, 58, N'2026-11-10', N'Enfermedad'),
    (323, 58, N'2026-11-11', N'Enfermedad'),
    (324, 58, N'2026-11-12', N'Enfermedad'),
    (325, 59, N'2026-04-22', N'Enfermedad'),
    (326, 59, N'2026-04-23', N'Enfermedad'),
    (327, 59, N'2026-05-28', N'Personal'),
    (328, 59, N'2026-06-02', N'Enfermedad'),
    (329, 59, N'2026-06-10', N'Personal'),
    (330, 59, N'2026-06-19', N'Personal'),
    (331, 59, N'2026-06-29', N'Personal'),
    (332, 59, N'2026-09-30', N'Personal'),
    (333, 60, N'2026-04-20', N'Enfermedad'),
    (334, 60, N'2026-05-13', N'Enfermedad'),
    (335, 60, N'2026-05-14', N'Enfermedad'),
    (336, 60, N'2026-05-15', N'Enfermedad'),
    (337, 60, N'2026-11-02', N'Enfermedad'),
    (338, 60, N'2026-11-03', N'Enfermedad'),
    (339, 61, N'2026-05-25', N'Enfermedad'),
    (340, 61, N'2026-05-26', N'Personal'),
    (341, 61, N'2026-08-10', N'Enfermedad'),
    (342, 61, N'2026-08-11', N'Enfermedad'),
    (343, 61, N'2026-08-26', N'Enfermedad'),
    (344, 61, N'2026-08-31', N'Personal'),
    (345, 61, N'2026-09-09', N'Enfermedad'),
    (346, 61, N'2026-09-10', N'Enfermedad'),
    (347, 61, N'2026-09-11', N'Enfermedad'),
    (348, 61, N'2026-09-29', N'Personal'),
    (349, 61, N'2026-11-06', N'Enfermedad'),
    (350, 62, N'2026-03-24', N'Personal'),
    (351, 62, N'2026-04-13', N'Enfermedad'),
    (352, 62, N'2026-04-14', N'Enfermedad'),
    (353, 62, N'2026-04-15', N'Enfermedad'),
    (354, 62, N'2026-04-16', N'Enfermedad'),
    (355, 62, N'2026-04-24', N'Enfermedad'),
    (356, 62, N'2026-04-27', N'Enfermedad'),
    (357, 62, N'2026-05-01', N'Enfermedad'),
    (358, 62, N'2026-05-04', N'Enfermedad'),
    (359, 62, N'2026-05-28', N'Enfermedad'),
    (360, 62, N'2026-09-02', N'Personal'),
    (361, 62, N'2026-11-27', N'Personal');
GO

-- BLOQUE 5 · Validación de carga
SELECT (SELECT COUNT(*) FROM rrhh.Empleados)  AS Empleados,
       (SELECT COUNT(*) FROM rrhh.Ausencias)  AS DiasAusencia,
       (SELECT COUNT(*) FROM rrhh.Calendario WHERE EsLaboral = 1) AS DiasLaborables;
-- Control: ninguna ausencia en fin de semana ni fuera del periodo de contrato (debe dar 0)
SELECT COUNT(*) AS AusenciasInvalidas
FROM rrhh.Ausencias  AS a
JOIN rrhh.Empleados  AS e ON e.EmpleadoID = a.EmpleadoID
JOIN rrhh.Calendario AS c ON c.Fecha = a.Fecha
WHERE c.EsLaboral = 0 OR a.Fecha < e.FechaIngreso OR a.Fecha >= ISNULL(e.FechaBaja, '9999-12-31');
GO

-- BLOQUE 6 · Vista de indicadores por departamento (solo datos agregados, sin códigos de empleado)
CREATE VIEW rrhh.vw_IndicadoresDepartamento AS
WITH Plantilla AS (
    SELECT DepartamentoID,
           SUM(CASE WHEN FechaIngreso <= '2026-01-01' AND (FechaBaja IS NULL OR FechaBaja > '2026-01-01') THEN 1 ELSE 0 END) AS PlantillaInicial,
           SUM(CASE WHEN FechaIngreso <= '2026-11-30' AND (FechaBaja IS NULL OR FechaBaja > '2026-11-30') THEN 1 ELSE 0 END) AS PlantillaFinal,
           SUM(CASE WHEN FechaIngreso >  '2026-01-01' AND FechaIngreso <= '2026-11-30' THEN 1 ELSE 0 END)                    AS Altas,
           SUM(CASE WHEN FechaBaja BETWEEN '2026-01-01' AND '2026-11-30' THEN 1 ELSE 0 END)                                  AS Bajas,
           SUM(CASE WHEN FechaBaja BETWEEN '2026-01-01' AND '2026-11-30' AND MotivoBaja = N'Voluntaria' THEN 1 ELSE 0 END)  AS BajasVoluntarias
    FROM rrhh.Empleados
    GROUP BY DepartamentoID
),
Programados AS (            -- días laborables en que cada empleado tenía contrato
    SELECT e.DepartamentoID, COUNT(*) AS DiasProgramados
    FROM rrhh.Empleados  AS e
    JOIN rrhh.Calendario AS c
      ON c.EsLaboral = 1
     AND c.Fecha >= e.FechaIngreso
     AND (e.FechaBaja IS NULL OR c.Fecha < e.FechaBaja)
    GROUP BY e.DepartamentoID
),
Aus AS (
    SELECT e.DepartamentoID, COUNT(*) AS DiasAusencia
    FROM rrhh.Ausencias AS a
    JOIN rrhh.Empleados AS e ON e.EmpleadoID = a.EmpleadoID
    GROUP BY e.DepartamentoID
)
SELECT d.Departamento,
       p.PlantillaInicial, p.PlantillaFinal, p.Altas, p.Bajas, p.BajasVoluntarias,
       -- Rotación = bajas ÷ plantilla promedio
       CAST(100.0 * p.Bajas / NULLIF((p.PlantillaInicial + p.PlantillaFinal) / 2.0, 0) AS DECIMAL(5,1)) AS RotacionPct,
       ISNULL(a.DiasAusencia, 0) AS DiasAusencia,
       g.DiasProgramados,
       -- Ausentismo = días perdidos ÷ días programados
       CAST(100.0 * ISNULL(a.DiasAusencia, 0) / NULLIF(g.DiasProgramados, 0) AS DECIMAL(5,2)) AS AusentismoPct
FROM rrhh.Departamentos AS d
JOIN Plantilla          AS p ON p.DepartamentoID = d.DepartamentoID
JOIN Programados        AS g ON g.DepartamentoID = d.DepartamentoID
LEFT JOIN Aus           AS a ON a.DepartamentoID = d.DepartamentoID;
GO

/* =====================================================================
   ANÁLISIS (solo lectura)
   ===================================================================== */
-- CONSULTA 1 · Indicadores por departamento
SELECT * FROM rrhh.vw_IndicadoresDepartamento ORDER BY RotacionPct DESC;

-- CONSULTA 2 · Indicadores de toda la empresa (se recalculan con sumas, no promediando porcentajes)
SELECT SUM(PlantillaInicial) AS PlantillaInicial,
       SUM(PlantillaFinal)   AS PlantillaFinal,
       SUM(Bajas)            AS Bajas,
       CAST(100.0 * SUM(Bajas) / ((SUM(PlantillaInicial) + SUM(PlantillaFinal)) / 2.0) AS DECIMAL(5,1)) AS RotacionPct,
       SUM(DiasAusencia)     AS DiasAusencia,
       SUM(DiasProgramados)  AS DiasProgramados,
       CAST(100.0 * SUM(DiasAusencia) / SUM(DiasProgramados) AS DECIMAL(5,2)) AS AusentismoPct
FROM rrhh.vw_IndicadoresDepartamento;

-- CONSULTA 3 · Días de ausencia por tipo
SELECT Tipo, COUNT(*) AS Dias,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS Pct
FROM rrhh.Ausencias
GROUP BY Tipo
ORDER BY Dias DESC;

-- CONSULTA 4 · Ausencias por mes (tendencia)
SELECT MONTH(Fecha) AS Mes, COUNT(*) AS DiasAusencia
FROM rrhh.Ausencias
GROUP BY MONTH(Fecha)
ORDER BY Mes;
