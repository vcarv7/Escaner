# JSON de la lista de accesos (v1)

Formato para exportar la lista de accesos desde la web y cargarla en la app
(Reporte → Importar). Es el equivalente en JSON del `.xlsx` de la lista de
accesos.

- **Formato**: `siga-lista-accesos`
- **Versión**: `1`
- **Codificación**: UTF-8
- **Nombre sugerido**: `lista-de-accesos.json`

## Estructura

```json
{
  "formato": "siga-lista-accesos",
  "version": 1,
  "generadoEn": "2026-10-26T12:40:00-04:00",
  "accesos": [
    {
      "solapin": "12345",
      "nombre": "Ana Pérez",
      "area": "Informática",
      "evento": "Doble almuerzo",
      "fecha": "2026-10-26",
      "hora": "12:34:56",
      "puerta": "121",
      "estado": "Acceso"
    }
  ]
}
```

`generadoEn` es informativo (puede omitirse). La app solo exige `formato`,
`version` y `accesos`.

## Campos de cada acceso

| Campo | Obligatorio | Tipo | Reglas |
|---|---|---|---|
| `solapin` | Sí | string | Identificador de la persona. Se normaliza a mayúsculas. |
| `evento` | Sí | string | `Desayuno`, `Doble desayuno`, `Almuerzo`, `Doble almuerzo`, `Comida` o `Doble comida` (sin distinguir mayúsculas). |
| `fecha` | Sí | string | `yyyy-MM-dd`, hora local del comedor. |
| `hora` | Sí | string | `HH:mm` o `HH:mm:ss`, hora local del comedor. |
| `puerta` | No | string | Número de puerta, por ejemplo `121`. Se usa para complejo/comedor. |
| `estado` | No | string | `Acceso` (por defecto) o `Denegado` (sin distinguir mayúsculas). |
| `nombre` | No | string | Nombre de la persona. Respaldo si no está en el catálogo local. |
| `area` | No | string | Área o estructura. Respaldo si no está en el catálogo local. |

## Reglas de importación

- Un objeto por **intento**, incluidos los denegados.
- La app unifica por persona + evento + día: el intento más temprano queda
  válido y el resto denegado; reimportar sanea duplicados.
- Los accesos importados **no descuentan** el plan de comidas.
- Las filas inválidas (falta `solapin`, `evento`, `fecha` u `hora`, o tienen
  valores fuera de rango) se descartan y se informan en el resumen.
- Los campos desconocidos se ignoran.

## Compatibilidad

- Se acepta `credencial` como alias legado de `solapin`.
- También se acepta un **array plano** en la raíz, sin el sobre versionado.
- Los `.xlsx` exportados antes del cambio (columna `Credencial`) siguen
  importándose; la columna nueva es `Solapín`.
