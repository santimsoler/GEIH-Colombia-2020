# GEIH Colombia 2020 — Encuestas de hogares Q1 y Q2

TP de Desarrollo Económico Aplicado (Maestría en Economía Aplicada, UBA).
Profesora: Vera Chiodi. Alumnos: César Leonardo Ferrer y Santiago Martínez Soler.

| Archivo | Qué es |
|---|---|
| `TP_GEIH_Colombia_2020.pdf` | Texto: fuente, población, panel, representatividad y cambios de 2020 |
| `TP_GEIH_Colombia_2020_nota.pdf` (y `.docx`) | Nota metodológica: respuesta a los 5 puntos con la línea del do-file, traslado del ejemplo de Argentina, análisis por trimestre y por mes, trabajo efectivo y formulario reducido |
| `TP_GEIH_Colombia_2020.do` | Do-file: arma la base de Q1 y Q2 y construye las variables |
| `geih_colombia_2020_q1q2.dta` | Base resultante, generada con el do-file en Stata (`trimestre`, `mes_n`, `sector`, `seccion`, `trab_limpieza`, `cuarentena`, `cuarentena_mes`, `trabajo_efectivo`) |
| `zips/` | Microdatos originales del DANE, enero a junio de 2020 (descarga: https://microdatos.dane.gov.co/index.php/catalog/780/get-microdata) |
| `docs/` | Documentación metodológica y cuestionarios |

Para correr el do-file, cambiar la ruta `global root` por la carpeta del repo.
