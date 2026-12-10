# Proyecto 3 · Recursos humanos: ausentismo y rotación

## Problema de negocio
Recursos Humanos necesita saber **qué áreas pierden más personal y más días de trabajo**, para decidir dónde intervenir primero (clima laboral, carga de trabajo, salud ocupacional).

**Solución:** un modelo en SQL Server con empleados anónimos, un calendario de días laborables y una vista que calcula rotación y ausentismo por departamento con fórmulas estándar.

## Arquitectura

```mermaid
flowchart LR
    A[(Departamentos)] --> D[vw_IndicadoresDepartamento]
    B[(Empleados<br/>código anónimo)] --> D
    C[(Ausencias<br/>1 fila por día)] --> D
    K[(Calendario<br/>CTE recursiva)] --> D
    D --> E[Consultas: empresa, tipo, mes]
```

| Objeto | Filas | Contenido |
|--------|-------|-----------|
| rrhh.Departamentos | 5 | Áreas de la empresa |
| rrhh.Empleados | 61 | Código EMP-NNN, cargo, ingreso, baja y motivo |
| rrhh.Ausencias | 361 | Un día de ausencia por fila, con su tipo |
| rrhh.Calendario | 334 | 1-ene a 30-nov-2026; 238 días laborables |
| rrhh.vw_IndicadoresDepartamento | 5 | Plantilla, altas, bajas, rotación y ausentismo |

**Decisiones de diseño**
- **Privacidad:** sin nombres ni datos personales; la vista solo expone cifras agregadas por departamento.
- **Calendario con CTE recursiva** y un cálculo del día de la semana que no depende del idioma del servidor (`DATEDIFF(DAY,'19000101',Fecha) % 7`).
- Restricciones que impiden datos imposibles: `CHECK` de motivo de baja, baja posterior al ingreso, y `UNIQUE (EmpleadoID, Fecha)` para no registrar dos veces la misma ausencia.
- El total de la empresa se **recalcula con sumas**, no promediando porcentajes de departamentos (eso daría un resultado incorrecto).

## Reglas de cálculo
- **Rotación** = bajas del periodo ÷ plantilla promedio ((inicial + final) ÷ 2).
- **Ausentismo** = días de ausencia ÷ días laborables en que cada empleado tenía contrato.

## Resultados (1-ene a 30-nov-2026)

| Departamento | Plantilla inicial | Final | Bajas | Rotación | Días de ausencia | Ausentismo |
|---|---|---|---|---|---|---|
| Atención al Cliente | 12 | 12 | 5 (4 voluntarias) | 41,7 % | 121 | 4,39 % |
| Logística | 12 | 11 | 2 | 17,4 % | 104 | 3,69 % |
| Ventas | 14 | 14 | 1 | 7,1 % | 65 | 1,95 % |
| Tecnología | 9 | 9 | 0 | 0,0 % | 42 | 1,96 % |
| Finanzas | 7 | 7 | 0 | 0,0 % | 29 | 1,74 % |
| **Empresa** | **54** | **53** | **8** | **15,0 %** | **361** | **2,84 %** |

- **Atención al Cliente** concentra la mayor rotación (41,7 %, casi toda voluntaria) y el mayor ausentismo: es la prioridad.
- El 78,7 % de las ausencias son por enfermedad; las injustificadas son solo el 5,5 %.
- Octubre y noviembre son los meses con más ausencias (42 y 44 días).

![Figura 1](img/figura1.png)
![Figura 2](img/figura2.png)

## Validación
- Resultados calculados primero de forma independiente (Python y una copia en SQLite) y después **ejecutados en SQL Server 2025 Express**: las 5 filas de la vista, el total de la empresa, los tipos y los meses coinciden.
- Control incluido en el script: 0 ausencias en fin de semana o fuera del contrato.
- Las figuras se generaron con Python a partir de esos resultados.

## Archivos
- [`sql/proyecto3_rrhh.sql`](sql/proyecto3_rrhh.sql): esquema, tablas, calendario, datos ficticios, vista y consultas.
