# Proyecto 6 · Auditoría y calidad de datos

## Problema de negocio
Los tableros solo valen si los datos son confiables. La empresa necesita **medir la calidad de sus datos de forma repetible**, saber qué falla, dónde y en qué filas, y ver si mejora después de corregir.

**Solución:** un marco de auditoría en SQL Server donde las reglas de calidad se guardan como **datos** en un catálogo, y un único procedimiento las ejecuta todas, registra el resultado y el detalle de cada fila con error.

## Arquitectura

```mermaid
flowchart LR
    R[(Reglas<br/>catálogo de 13 reglas)] --> P[usp_EjecutarControles<br/>SQL dinámico]
    T1[(Ventas P1)] --> P
    T2[(Inventario P2)] --> P
    T3[(ETL P5)] --> P
    T4[(CRM_Clientes<br/>exportación con errores)] --> P
    P --> E[(Ejecuciones)]
    P --> S[(Resultados)]
    P --> H[(Hallazgos<br/>fila por fila)]
```

| Dimensión | Reglas | Ejemplo |
|---|---|---|
| Integridad | R01, R02 | Línea de venta sin factura; factura con cliente inexistente |
| Validez | R03, R05, R06, R07, R10, R11, R12 | Cantidades ≤ 0, fechas futuras, correos mal formados, límites negativos |
| Consistencia | R04, R13 | Precio que se aparta más de 20 % del de lista; ciudad fuera del catálogo |
| Unicidad | R08 | Código de cliente repetido |
| Completitud | R09 | Ciudad vacía |

**Decisiones de diseño**
- **Reglas como datos:** agregar un control es insertar una fila, sin tocar el procedimiento.
- Cada regla tiene **severidad y umbral** (% de error tolerado): no todo error detiene el negocio.
- **`sp_executesql` con parámetros** (`@FechaCorte`) en lugar de concatenar valores.
- Si una regla falla por un error técnico, se registra como "Error" y se sigue con las demás.
- La tabla `Hallazgos` guarda la clave de cada fila con error: la lista para devolver al área dueña del dato.

## Resultados (auditoría del 10 de diciembre de 2026)

| Ejecución | Reglas aprobadas | Índice de calidad |
|---|---|---|
| 1 · Auditoría inicial | 6 de 13 | 46,2 % |
| 2 · Tras estandarizar ciudades | 7 de 13 | 53,8 % |

- Las tablas de ventas e inventario **pasan las 6 reglas** (integridad, validez y consistencia de precios).
- El archivo ETL falla su umbral: 12,9 % de filas rechazadas frente a 5 % tolerado.
- La exportación del CRM tiene problemas en **20 de 40 filas**: 6 con código repetido, 4 sin ciudad, 4 con correo inválido, 2 con fecha futura, 2 con límite negativo y 2 con la ciudad mal escrita.
- La corrección automática (estandarizar "Lapaz" y "Sta. Cruz") resolvió R13; quedan 18 filas para devolver al área del CRM (consulta 4).

![Figura 1](img/figura1.png)

## Validación
Cada regla se probó primero en una copia de la base en SQLite y después el script completo se **ejecutó en SQL Server 2025 Express**: resultados por regla, índices y dimensiones coinciden.

## Archivos
- [`sql/proyecto6_calidad.sql`](sql/proyecto6_calidad.sql): requiere haber ejecutado antes los proyectos 1, 2 y 5.
