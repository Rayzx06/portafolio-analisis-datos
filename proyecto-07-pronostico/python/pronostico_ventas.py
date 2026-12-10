"""
PROYECTO 7 · Pronóstico de ingresos mensuales con Python
Datos 100 % ficticios (semilla fija). Serie: ene-2021 a nov-2026 (71 meses), en US$.
Método:
  1. Separar los últimos 12 meses como prueba (corte temporal: nunca se mezcla el futuro con el pasado).
  2. Entrenar 3 modelos con los meses anteriores: ingenuo estacional, media móvil de 3 meses y Holt-Winters.
  3. Comparar con MAE, RMSE y MAPE sobre la prueba y elegir el de menor MAPE.
  4. Reentrenar el elegido con toda la serie y pronosticar 6 meses (dic-2026 a may-2027),
     con un intervalo aproximado de ±1,96 × RMSE de la prueba.
Uso: python pronostico_ventas.py   (lee ventas_mensuales.csv de la misma carpeta)
"""
import sys, pathlib
import numpy as np, pandas as pd
from statsmodels.tsa.holtwinters import ExponentialSmoothing

AQUI = pathlib.Path(__file__).resolve().parent
H_PRUEBA, H_FUTURO = 12, 6

def generar_datos(ruta):
    """Crea la serie ficticia: tendencia + estacionalidad + ruido (semilla 77)."""
    rng = np.random.default_rng(77)
    meses = pd.date_range("2021-01-01", "2026-11-01", freq="MS")
    t = np.arange(len(meses))
    estacional = np.array([-0.10, -0.12, -0.02, 0.00, 0.03, 0.01, 0.02, 0.04, -0.01, 0.03, 0.08, 0.22])
    nivel = 14000 + 95 * t
    valores = nivel * (1 + estacional[meses.month - 1]) + rng.normal(0, 600, len(t))
    df = pd.DataFrame({"Mes": meses.strftime("%Y-%m-%d"), "Ingresos": np.round(valores, 2)})
    df.to_csv(ruta, index=False)
    return df

def metricas(real, pred):
    real, pred = np.asarray(real), np.asarray(pred)
    err = real - pred
    return {"MAE": np.mean(np.abs(err)), "RMSE": np.sqrt(np.mean(err**2)), "MAPE": np.mean(np.abs(err / real)) * 100}

def modelos(entreno, h):
    """Devuelve el pronóstico de h meses de cada modelo."""
    out = {}
    # Ingenuo estacional: el mismo mes del año anterior
    out["Ingenuo estacional"] = np.array([entreno.iloc[-12 + (i % 12)] for i in range(h)])
    # Media móvil de 3 meses: el promedio de los últimos 3 meses, plano hacia adelante
    out["Media móvil (3 meses)"] = np.repeat(entreno.iloc[-3:].mean(), h)
    # Holt-Winters aditivo: nivel + tendencia + estacionalidad de 12 meses
    hw = ExponentialSmoothing(entreno, trend="add", seasonal="add", seasonal_periods=12,
                              initialization_method="estimated").fit(optimized=True)
    out["Holt-Winters"] = hw.forecast(h).to_numpy()
    return out

def main():
    ruta = AQUI / "ventas_mensuales.csv"
    df = pd.read_csv(ruta) if ruta.exists() else generar_datos(ruta)
    serie = pd.Series(df["Ingresos"].to_numpy(), index=pd.to_datetime(df["Mes"]))
    serie.index.freq = "MS"
    entreno, prueba = serie.iloc[:-H_PRUEBA], serie.iloc[-H_PRUEBA:]

    preds = modelos(entreno, H_PRUEBA)
    tabla = pd.DataFrame({m: metricas(prueba, p) for m, p in preds.items()}).T.sort_values("MAPE")
    print("Evaluación en la prueba (", prueba.index[0].strftime("%Y-%m"), "a", prueba.index[-1].strftime("%Y-%m") + ")")
    print(tabla.round(2).to_string())
    mejor = tabla.index[0]
    rmse = tabla.loc[mejor, "RMSE"]

    futuro_idx = pd.date_range(serie.index[-1] + pd.offsets.MonthBegin(1), periods=H_FUTURO, freq="MS")
    fut = modelos(serie, H_FUTURO)[mejor]
    pron = pd.DataFrame({"Mes": futuro_idx.strftime("%Y-%m"), "Pronostico": fut.round(2),
                         "Inferior95": (fut - 1.96 * rmse).round(2), "Superior95": (fut + 1.96 * rmse).round(2)})
    print("\nModelo elegido:", mejor)
    print(pron.to_string(index=False))
    pd.DataFrame({"Mes": prueba.index.strftime("%Y-%m"), "Real": prueba.values,
                  **{m: np.round(p, 2) for m, p in preds.items()}}).to_csv(AQUI / "prueba_modelos.csv", index=False)
    tabla.round(4).to_csv(AQUI / "metricas.csv")
    pron.to_csv(AQUI / "pronostico_6_meses.csv", index=False)
    return serie, entreno, prueba, preds, tabla, mejor, pron

if __name__ == "__main__":
    main()
