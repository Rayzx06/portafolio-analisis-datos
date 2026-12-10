# Proyecto 7 · Pronóstico de ingresos con Python

## Problema de negocio
Para planificar compras y flujo de caja, la empresa necesita **estimar los ingresos de los próximos 6 meses** y saber cuánto confiar en esa estimación.

**Solución:** una serie mensual de casi 6 años guardada en SQL Server, tres modelos de pronóstico en Python comparados con un **corte temporal** honesto, y el pronóstico del mejor modelo con un intervalo de incertidumbre.

## Método

```mermaid
flowchart LR
    A[(VentasMensualesHistoricas<br/>ene-2021 a nov-2026)] --> B[Entrenamiento<br/>hasta nov-2025]
    A --> C[Prueba<br/>dic-2025 a nov-2026]
    B --> M1[Ingenuo estacional]
    B --> M2[Media móvil 3 meses]
    B --> M3[Holt-Winters]
    M1 & M2 & M3 --> C
    C --> E[MAE, RMSE, MAPE]
    E --> F[Pronóstico 6 meses]
```

**Decisiones de diseño**
- **Corte temporal, no aleatorio:** en series de tiempo nunca se entrena con meses posteriores a los que se evalúan.
- **Modelos de referencia simples** (ingenuo estacional, media móvil): un modelo complejo solo vale si les gana.
- **MAPE** como métrica principal porque se explica fácil al negocio ("nos equivocamos en promedio un 3 %"); MAE y RMSE en US$ como respaldo.

## Resultados

| Modelo | MAE (US$) | RMSE (US$) | MAPE |
|---|---|---|---|
| **Holt-Winters** | **655,77** | **936,69** | **3,15 %** |
| Ingenuo estacional | 1.368,28 | 1.569,60 | 6,50 % |
| Media móvil (3 meses) | 1.715,91 | 2.021,51 | 8,29 % |

| Mes | Pronóstico | Intervalo aproximado de 95 % |
|---|---|---|
| 2026-12 | 24.687,31 | 22.851,40 a 26.523,23 |
| 2027-01 | 19.069,68 | 17.233,76 a 20.905,59 |
| 2027-02 | 19.281,97 | 17.446,05 a 21.117,89 |
| 2027-03 | 21.011,80 | 19.175,88 a 22.847,72 |
| 2027-04 | 21.249,44 | 19.413,53 a 23.085,36 |
| 2027-05 | 22.237,37 | 20.401,45 a 24.073,28 |

- Holt-Winters reduce el error a **menos de la mitad** que el mejor modelo simple, porque capta tendencia y estacionalidad (pico en diciembre, caída en enero-febrero).
- Los ingresos de enero a noviembre crecieron 6,7 % en 2026 frente a 2025 (consulta 1 del script SQL).

![Figura 1](img/figura1.png)
![Figura 2](img/figura2.png)

## Validación y limitaciones
- La serie cargada en SQL Server se verificó en SQL Server 2025 Express (totales por año y promedios mensuales coinciden con el CSV que usa Python).
- El script de Python se ejecutó en un entorno de Python 3 con pandas y statsmodels; las métricas y el pronóstico de esta página son su salida.
- El intervalo es aproximado (± 1,96 × RMSE de la prueba): supone errores parecidos a los del último año.
- Datos ficticios con semilla fija: un caso real necesitaría revisar eventos atípicos y actualizar el modelo cada mes.

## Archivos
- [`sql/proyecto7_serie_historica.sql`](sql/proyecto7_serie_historica.sql): tabla con la serie y consultas de crecimiento y estacionalidad.
- [`python/pronostico_ventas.py`](python/pronostico_ventas.py): entrenamiento, evaluación y pronóstico (`pip install -r requirements.txt`, luego `python pronostico_ventas.py`).
- `python/metricas.csv`, `python/prueba_modelos.csv`, `python/pronostico_6_meses.csv`: salidas del script.
