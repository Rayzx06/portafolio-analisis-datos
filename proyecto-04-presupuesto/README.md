# Proyecto 4 · Control presupuestario: presupuesto frente a real

## Problema de negocio
Finanzas necesita saber, a fin de noviembre, **qué centros de costo gastan más de lo aprobado, en qué cuentas y cómo cerraría el año** si todo sigue igual.

**Solución:** presupuesto y gasto real al mismo grano (centro × cuenta × mes) en SQL Server, una vista de ejecución acumulada, un semáforo de ±5 % y un procedimiento almacenado con dos escenarios de cierre.

## Arquitectura

```mermaid
flowchart LR
    A[(CentrosCosto)] --> V[vw_EjecucionPresupuestaria]
    B[(Cuentas)] --> V
    P[(Presupuesto<br/>12 meses)] --> V
    G[(GastoReal<br/>ene-nov)] --> V
    V --> C[Semáforo, cuentas, top 5]
    P --> S[usp_EscenariosCierre]
    G --> S
```

| Objeto | Filas | Contenido |
|--------|-------|-----------|
| fin.Presupuesto | 168 | 14 partidas × 12 meses; total anual US$ 608.260,00 |
| fin.GastoReal | 154 | 14 partidas × 11 meses; total US$ 559.436,40 |
| fin.vw_EjecucionPresupuestaria | 14 | Presupuesto y real acumulados, variación y % |
| fin.usp_EscenariosCierre | 5 | Cierre por centro según plan y según tendencia |

**Decisiones de diseño**
- **Mismo grano** en presupuesto y real, con clave primaria compuesta: se comparan meses equivalentes.
- La vista compara el real solo contra el presupuesto **de los meses ya transcurridos** (el mes de corte se calcula solo).
- Semáforo con tolerancia de **±5 %**: una desviación pequeña no es una alerta.

## Resultados (enero a noviembre de 2026)

| Centro | Presupuesto | Real | Variación | % | Estado |
|---|---|---|---|---|---|
| Marketing | 106.710,00 | 119.244,88 | +12.534,88 | +11,7 | Sobregasto |
| Logística | 114.400,00 | 119.371,07 | +4.971,07 | +4,3 | En rango |
| Administración | 88.000,00 | 87.618,21 | −381,79 | −0,4 | En rango |
| Ventas | 123.200,00 | 119.412,29 | −3.787,71 | −3,1 | En rango |
| Tecnología | 123.200,00 | 113.789,95 | −9.410,05 | −7,6 | Subejecución |
| **Total** | **555.510,00** | **559.436,40** | **+3.926,40** | **+0,7** | |

- **Marketing / Publicidad** explica casi todo el sobregasto: +11.086,90 (+20,2 %).
- **Tecnología / Software y licencias** gasta 22,1 % menos de lo previsto: presupuesto que podría reasignarse.
- Escenario de tendencia: Marketing cerraría el año **US$ 11.965,32 por encima** de su presupuesto anual; Tecnología, US$ 10.265,51 por debajo.

![Figura 1](img/figura1.png)
![Figura 2](img/figura2.png)

## Validación
- Resultados calculados de forma independiente (Python y SQLite) y después **ejecutados en SQL Server 2025 Express**: semáforo, cuentas, top 5 y escenarios coinciden al centavo.
- Control incluido en el script: 0 gastos sin presupuesto equivalente.

## Archivos
- [`sql/proyecto4_presupuesto.sql`](sql/proyecto4_presupuesto.sql): tablas, datos ficticios, vista, procedimiento y consultas.
