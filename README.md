# Agua y desigualdad territorial en Argentina (Censo 2022)

**Autoras:** Natalia Avellaneda y Camila Rayen Godoy Peirone
**Curso:** Ciencia de Datos Aplicada a las Ciencias Sociales y a las Políticas Públicas, FLACSO Argentina, 2026

**Repositorio:** https://github.com/nataliaeavellaneda/agua-censo-2022

**Informe online:** https://rpubs.com/nataliaeavellaneda/agua-censo-2022

Este archivo es la guía del proyecto: qué se estudia, de dónde salen los datos y cómo repetir todo el trabajo.

**El informe completo está en `informe.html`** (se abre con doble clic en cualquier navegador). Lo genera el archivo `informe.Rmd`, que reúne el texto, los cuadros, los gráficos y los mapas.

---

## Pregunta

¿Dónde están las mayores diferencias en el acceso al agua de red en Argentina: entre regiones, entre provincias de una misma región o entre departamentos de una misma provincia?

## Hipótesis

1. La mayor parte de las diferencias está dentro de cada provincia, entre sus departamentos.
2. La falta de agua de red no es solo un problema de las zonas rurales: también hay una falta importante en zonas urbanas, sobre todo en el conurbano bonaerense.

## Datos

- **Fuente:** INDEC, Censo Nacional de Población, Hogares y Viviendas 2022. Base de viviendas particulares.
- **Indicador principal:** hogares cuya agua para beber y cocinar proviene de la red pública (agua corriente).
- **Unidad de análisis:** los 527 departamentos del país (partidos en Buenos Aires, comunas en la Ciudad), agrupados en las 6 regiones estadísticas del INDEC.
- **Cómo se obtuvieron:** con el sistema de procesamiento en línea REDATAM 7 del INDEC (https://redatam.indec.gob.ar). Se evaluó el paquete de R `censo2022arg`, pero las bases del INDEC que utiliza fueron retiradas el 4 de mayo de 2026 y su extracción requiere modificar el motor de procesamiento.

| Cuadro | Procedencia del agua cruzada con | Cuenta |
|---|---|---|
| A | Solo el departamento (se obtiene sumando el cuadro C) | Hogares |
| B | Área urbana o rural | Hogares |
| C | Clima educativo del hogar | Hogares |
| D | Hacinamiento (personas por cuarto) | Hogares |
| E | Edad, en grupos de cinco años | Personas |
| F | Desagüe del inodoro | Hogares con inodoro |

**Cita:** Fuente: elaboración propia con base en datos del INDEC. Censo Nacional de Población, Hogares y Viviendas 2022, procesado con Redatam 7.

## Organización de las carpetas

```
agua-censo-2022/
├── agua-censo-2022.Rproj        proyecto de RStudio (se abre primero)
├── README.md                    esta guía
├── informe.Rmd                  informe reproducible (texto + código)
├── informe.html                 el informe listo para leer, generado desde informe.Rmd
├── datos/
│   ├── crudos/                  cuadros descargados del INDEC, sin modificar
│   ├── procesados/              tablas limpias que arma el código
│   ├── control_indec/           totales oficiales del INDEC por provincia, para verificar
│   └── mapa/                    límites de los departamentos, para dibujar el mapa
├── codigo/
│   ├── 00_correr_todo.R         corre todo el proyecto en orden
│   ├── 01_limpieza.R            limpia los cuadros y controla los totales
│   ├── 02_cuadros.R             calcula los cuadros de resultados
│   ├── 03_graficos.R            dibuja los gráficos y los mapas
│   └── consultas_redatam/       la consulta exacta que se hizo al INDEC para cada cuadro
├── resultados/                  cuadros de resultados (archivos .csv)
│   └── graficos/                gráficos y mapas (imágenes .png)
└── documentos/                  cuestionario oficial del censo y logo para la portada del informe
```

## Cómo repetir el trabajo

**Lo que hace falta instalar (una sola vez):**
1. R: https://cran.r-project.org
2. RStudio: https://posit.co/download/rstudio-desktop
3. Los paquetes de R `readxl`, `dplyr`, `tidyr`, `readr`, `stringr`, `purrr`, `ggplot2`, `sf` y `leaflet` (los dos últimos sirven para los mapas), y `rmarkdown` y `knitr` para generar el informe. No hace falta instalarlos a mano: el código instala solo los que falten.

**Lo que hace falta descargar:** el proyecto, desde el repositorio (botón verde **Code** → **Download ZIP**). Nada más: los cuadros del INDEC ya están en `datos/crudos`. Si se quieren volver a pedir, las consultas exactas están en `codigo/consultas_redatam`.

**Pasos:**
1. Abrir `agua-censo-2022.Rproj` (doble clic). Se abre RStudio con el proyecto.
2. En la consola de RStudio, escribir `source("codigo/00_correr_todo.R")` y apretar Enter.
3. El código muestra una línea "OK" por cada control superado y, al final, los cuadros. Las tablas limpias quedan en `datos/procesados`, los cuadros en `resultados` y los gráficos y mapas en `resultados/graficos`.
4. Para volver a generar el informe, abrir `informe.Rmd` y apretar el botón **Knit**. Se crea `informe.html` con todo actualizado. Este paso también corre el procesamiento completo, así que el paso 2 es opcional.

## Controles automáticos

El código se detiene y avisa si algo no coincide. Verifica que:
- en cada departamento, las sumas coincidan con los totales del propio cuadro del INDEC;
- los cuadros B, C y D cuenten exactamente los mismos hogares;
- la consulta de prueba de Santa Cruz coincida con los datos nacionales;
- los hogares (15.932.302) y las personas (45.618.787) de cada provincia coincidan con los totales oficiales del INDEC.

## Métodos

1. **Limpieza:** una función en R convierte cada cuadro del INDEC (527 bloques, uno por departamento) en una tabla ordenada, con una fila por departamento, procedencia del agua y categoría.
2. **Indicador:** porcentaje de hogares con agua de red por departamento, provincia y región.
3. **Descomposición de la desigualdad:** la variación entre departamentos se separa en tres niveles: entre regiones, entre provincias de una misma región y entre departamentos de una misma provincia. Se calcula ponderando por cantidad de hogares y sin ponderar.
4. **Mapa:** los límites de los departamentos (`datos/mapa/limites_departamentos.geojson`) se basan en la cartografía censal del INDEC y se tomaron del repositorio público PoliticaArgentina/data_warehouse, el mismo que usa el paquete de R `geoAr`. Como ese mapa es anterior al Censo 2022, Chascomús y Lezama se muestran juntos, igual que Río Grande y Tolhuin. Las Islas Malvinas aparecen en gris porque no tienen datos censales.

## Resultados principales

- El 85% de los hogares tiene agua de red pública. 7,3 millones de personas viven en hogares sin red, entre ellas 537 mil niñas y niños de 0 a 4 años.
- La hipótesis 1 se sostiene: el 81% de la desigualdad entre departamentos se da dentro de una misma provincia; la región explica solo el 4%.
- La hipótesis 2 se sostiene: el conurbano bonaerense (75%) tiene menos acceso que cualquier provincia del país, y su área urbana tiene menos red que el área urbana de cualquier otra región.
- Los departamentos con menos acceso tienen dos perfiles: rurales del norte y urbanos del conurbano.

## Uso de inteligencia artificial

Para la programación en R se utilizó Claude (Anthropic), un asistente de inteligencia artificial: para elegir paquetes, escribir y corregir código, detectar errores y preparar gráficos y mapas. Cada resultado se verificó con los controles automáticos del código.

## Limitaciones

- La base cubre viviendas particulares: excluye viviendas colectivas y población en situación de calle.
- El censo registra la procedencia del agua, no su calidad.
- Los resultados son descriptivos: muestran dónde está la desigualdad, no sus causas.
