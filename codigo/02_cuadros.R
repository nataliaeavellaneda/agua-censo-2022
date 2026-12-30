# =============================================================================
# 02_cuadros.R
# Agua y desigualdad territorial en Argentina (Censo 2022)
#
# Que hace este script:
#   Usa las tablas limpias de datos/procesados (las arma 01_limpieza.R) y
#   calcula los cuadros de resultados. Los guarda en la carpeta resultados y
#   los muestra en la consola.
#
# Pregunta: la desigualdad en el acceso al agua de red en Argentina,
#   ¿se da sobre todo entre regiones o dentro de ellas?
# Hipotesis: la desigualdad es mayor dentro de cada region, entre
#   departamentos, que entre regiones.
#
# Indicador principal: porcentaje de hogares cuya agua para beber y cocinar
#   proviene de la red publica (agua corriente).
#
# Fuente: elaboracion propia con base en datos del INDEC. Censo Nacional de
#   Poblacion, Hogares y Viviendas 2022, procesado con Redatam 7.
#
# Como correrlo: con el proyecto abierto, source("codigo/02_cuadros.R")
#   (o correr todo junto con codigo/00_correr_todo.R).
# =============================================================================


# --- 1. Paquetes y datos -------------------------------------------------------

paquetes <- c("dplyr", "tidyr", "readr", "stringr")
faltantes <- paquetes[!paquetes %in% rownames(installed.packages())]
if (length(faltantes) > 0) install.packages(faltantes, repos = "https://cloud.r-project.org")

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(stringr)
})

carpeta_procesados <- file.path("datos", "procesados")
carpeta_resultados <- "resultados"
dir.create(carpeta_resultados, showWarnings = FALSE)

leer_tabla <- function(archivo) {
  read_csv(file.path(carpeta_procesados, archivo),
           col_types = cols(.default = col_guess(),
                            codigo_provincia = col_character(),
                            codigo_departamento = col_character()))
}

a_hogares         <- leer_tabla("a_hogares_por_procedencia.csv")
b_area            <- leer_tabla("b_hogares_procedencia_x_area_urbano_rural.csv")
c_clima_educativo <- leer_tabla("c_hogares_procedencia_x_clima_educativo.csv")
d_hacinamiento    <- leer_tabla("d_hogares_procedencia_x_hacinamiento.csv")
e_personas_edad   <- leer_tabla("e_personas_procedencia_x_edad.csv")
f_desague         <- leer_tabla("f_hogares_procedencia_x_desague.csv")


# --- 2. Provincias y regiones --------------------------------------------------
# Regiones estadisticas del INDEC. Gran Buenos Aires = Ciudad de Buenos Aires
# + los 24 partidos del conurbano. El resto de la provincia de Buenos Aires
# pertenece a la region Pampeana.

provincias <- tribble(
  ~codigo_provincia, ~provincia,             ~region,
  "02", "Ciudad de Buenos Aires",            "Gran Buenos Aires",
  "06", "Buenos Aires",                      "Pampeana",
  "10", "Catamarca",                         "Noroeste",
  "14", "Córdoba",                           "Pampeana",
  "18", "Corrientes",                        "Noreste",
  "22", "Chaco",                             "Noreste",
  "26", "Chubut",                            "Patagonia",
  "30", "Entre Ríos",                        "Pampeana",
  "34", "Formosa",                           "Noreste",
  "38", "Jujuy",                             "Noroeste",
  "42", "La Pampa",                          "Pampeana",
  "46", "La Rioja",                          "Noroeste",
  "50", "Mendoza",                           "Cuyo",
  "54", "Misiones",                          "Noreste",
  "58", "Neuquén",                           "Patagonia",
  "62", "Río Negro",                         "Patagonia",
  "66", "Salta",                             "Noroeste",
  "70", "San Juan",                          "Cuyo",
  "74", "San Luis",                          "Cuyo",
  "78", "Santa Cruz",                        "Patagonia",
  "82", "Santa Fe",                          "Pampeana",
  "86", "Santiago del Estero",               "Noroeste",
  "90", "Tucumán",                           "Noroeste",
  "94", "Tierra del Fuego",                  "Patagonia"
)

# Codigos INDEC de los 24 partidos del conurbano bonaerense
partidos_conurbano <- c("06028", "06035", "06091", "06260", "06270", "06274", "06371",
                        "06408", "06410", "06412", "06427", "06434", "06490", "06515",
                        "06539", "06560", "06568", "06658", "06749", "06756", "06760",
                        "06805", "06840", "06861")

orden_regiones <- c("Gran Buenos Aires", "Pampeana", "Noroeste", "Noreste", "Cuyo", "Patagonia")

agregar_geografia <- function(tabla) {
  tabla |>
    left_join(provincias, by = "codigo_provincia") |>
    mutate(
      region = if_else(codigo_departamento %in% partidos_conurbano, "Gran Buenos Aires", region),
      region = factor(region, levels = orden_regiones),
      # Grupo provincial para la descomposicion: la provincia de Buenos Aires
      # se divide en conurbano y resto, porque pertenecen a regiones distintas
      grupo_provincial = case_when(
        codigo_departamento %in% partidos_conurbano ~ "Buenos Aires (conurbano)",
        codigo_provincia == "06"                    ~ "Buenos Aires (resto)",
        TRUE                                        ~ provincia
      )
    )
}

if (sum(unique(a_hogares$codigo_departamento) %in% partidos_conurbano) != 24) {
  stop("No se encontraron los 24 partidos del conurbano")
}


# --- 3. Base por departamento --------------------------------------------------

departamentos <- a_hogares |>
  group_by(codigo_provincia, codigo_departamento, departamento) |>
  summarise(
    # Primero los hogares con red: si se suma antes el total, la columna
    # "hogares" pasa a ser un solo numero y el filtro deja de funcionar
    hogares_con_red = sum(hogares[procedencia_agua == "red_publica"]),
    hogares         = sum(hogares),
    .groups = "drop"
  ) |>
  mutate(pct_red = 100 * hogares_con_red / hogares) |>
  agregar_geografia()

personas <- e_personas_edad |>
  group_by(codigo_departamento) |>
  summarise(
    personas         = sum(cantidad),
    personas_sin_red = sum(cantidad[procedencia_agua != "red_publica"]),
    ninos_0_4_sin_red = sum(cantidad[procedencia_agua != "red_publica" & grupo_edad == "00 a 04"]),
    .groups = "drop"
  )

departamentos <- departamentos |> left_join(personas, by = "codigo_departamento")


# --- 4. Cuadro 1: hogares con red por region -----------------------------------

resumir_area <- function(tabla) {
  tabla |>
    summarise(
      .groups = "drop",
      departamentos = n(),
      # El minimo y el maximo van primero, mientras pct_red todavia es el
      # valor de cada departamento
      minimo = round(min(pct_red), 1),
      maximo = round(max(pct_red), 1),
      pct_red = round(100 * sum(hogares_con_red) / sum(hogares), 1),
      hogares = sum(hogares),
      personas_sin_red = sum(personas_sin_red),
      ninos_0_4_sin_red = sum(ninos_0_4_sin_red)
    ) |>
    relocate(minimo, maximo, .after = last_col())
}

cuadro_1 <- bind_rows(
  departamentos |> group_by(region) |> resumir_area() |> mutate(region = as.character(region)),
  departamentos |> resumir_area() |> mutate(region = "Total del país")
)


# --- 5. Cuadro 2: por provincia ------------------------------------------------

# La provincia de Buenos Aires aparece en dos filas: conurbano y resto.
cuadro_2 <- departamentos |>
  mutate(provincia = grupo_provincial) |>
  group_by(region, provincia) |>
  resumir_area() |>
  arrange(pct_red)


# --- 6. Cuadro 3: ¿donde esta la desigualdad? (descomposicion) -----------------
# Se descompone la variacion del porcentaje de hogares con red entre
# departamentos en tres partes:
#   - entre regiones
#   - entre provincias de una misma region
#   - entre departamentos de una misma provincia
# Version ponderada: cada departamento pesa segun su cantidad de hogares.
# Version sin ponderar: cada departamento pesa lo mismo.

descomponer <- function(tabla, ponderado = TRUE) {
  tabla <- tabla |> mutate(peso = if (ponderado) hogares else 1, p = pct_red)
  media_general <- weighted.mean(tabla$p, tabla$peso)
  tabla <- tabla |>
    group_by(region) |>
    mutate(media_region = weighted.mean(p, peso)) |>
    group_by(grupo_provincial) |>
    mutate(media_provincia = weighted.mean(p, peso)) |>
    ungroup()
  total              <- sum(tabla$peso * (tabla$p - media_general)^2)
  entre_regiones     <- sum(tabla$peso * (tabla$media_region - media_general)^2)
  entre_provincias   <- sum(tabla$peso * (tabla$media_provincia - tabla$media_region)^2)
  dentro_provincias  <- sum(tabla$peso * (tabla$p - tabla$media_provincia)^2)
  tibble(
    nivel = c("Entre regiones",
              "Entre provincias de una misma región",
              "Entre departamentos de una misma provincia"),
    porcentaje = round(100 * c(entre_regiones, entre_provincias, dentro_provincias) / total, 1)
  )
}

cuadro_3 <- descomponer(departamentos, ponderado = TRUE) |>
  rename(ponderado = porcentaje) |>
  left_join(descomponer(departamentos, ponderado = FALSE) |> rename(sin_ponderar = porcentaje),
            by = "nivel")


# --- 7. Cuadro 4: los departamentos con menos acceso ---------------------------

perfil <- departamentos |>
  select(codigo_departamento) |>
  left_join(
    b_area |> group_by(codigo_departamento) |>
      summarise(pct_rural = 100 * sum(cantidad[area_urbano_rural != "Urbano"]) / sum(cantidad),
                .groups = "drop"),
    by = "codigo_departamento") |>
  left_join(
    c_clima_educativo |> filter(clima_educativo != "No corresponde") |>
      group_by(codigo_departamento) |>
      summarise(pct_clima_bajo = 100 * sum(cantidad[clima_educativo %in% c("Muy bajo", "Bajo")]) / sum(cantidad),
                .groups = "drop"),
    by = "codigo_departamento") |>
  left_join(
    d_hacinamiento |> group_by(codigo_departamento) |>
      summarise(pct_hacinamiento_critico = 100 * sum(cantidad[str_detect(hacinamiento, "^M.s de 3")]) / sum(cantidad),
                .groups = "drop"),
    by = "codigo_departamento")

departamentos <- departamentos |> left_join(perfil, by = "codigo_departamento")

cuadro_4 <- departamentos |>
  arrange(pct_red) |>
  slice_head(n = 20) |>
  transmute(departamento, provincia, region, hogares,
            hogares_sin_red = hogares - hogares_con_red,
            pct_red = round(pct_red, 1),
            pct_rural = round(pct_rural, 1),
            pct_clima_bajo = round(pct_clima_bajo, 1),
            pct_hacinamiento_critico = round(pct_hacinamiento_critico, 1))


# --- 8. Cuadro 5: urbano y rural, por region -----------------------------------
# Nota: en Gran Buenos Aires no hay hogares en area rural agrupada (queda vacio).

cuadro_5 <- b_area |>
  left_join(departamentos |> select(codigo_departamento, region), by = "codigo_departamento") |>
  group_by(region, area_urbano_rural) |>
  summarise(pct_red = round(100 * sum(cantidad[procedencia_agua == "red_publica"]) / sum(cantidad), 1),
            .groups = "drop") |>
  mutate(pct_red = if_else(is.nan(pct_red), NA_real_, pct_red)) |>
  pivot_wider(names_from = area_urbano_rural, values_from = pct_red) |>
  select(region, Urbano, `Rural agrupada`, `Rural dispersa`)


# --- 9. Cuadro 6: clima educativo del hogar, por region ------------------------

niveles_educativos <- c("Muy bajo", "Bajo", "Medio", "Alto", "Muy alto")

cuadro_6 <- c_clima_educativo |>
  filter(clima_educativo %in% niveles_educativos) |>
  left_join(departamentos |> select(codigo_departamento, region), by = "codigo_departamento") |>
  group_by(region, clima_educativo) |>
  summarise(pct_red = round(100 * sum(cantidad[procedencia_agua == "red_publica"]) / sum(cantidad), 1),
            .groups = "drop") |>
  mutate(clima_educativo = factor(clima_educativo, levels = niveles_educativos)) |>
  arrange(clima_educativo) |>
  pivot_wider(names_from = clima_educativo, values_from = pct_red)


# --- 10. Cuadro 7: agua de pozo con desague en el propio terreno ---------------
# Hogares que toman agua de perforacion o pozo y, a la vez, desaguan el
# inodoro en el propio terreno (camara septica y pozo ciego, solo pozo ciego,
# u hoyo). El desague cercano puede contaminar el agua de napa.
# El censo no mide la calidad del agua: es una situacion de riesgo.
# El total de este cuadro es menor porque no incluye hogares sin inodoro.

pozo_propio <- c("perforacion_bomba_motor", "perforacion_bomba_manual", "pozo_sin_bomba")

cuadro_7 <- f_desague |>
  left_join(departamentos |> select(codigo_departamento, region), by = "codigo_departamento") |>
  group_by(region) |>
  summarise(
    hogares_con_inodoro = sum(cantidad),
    hogares_pozo_y_desague_en_terreno =
      sum(cantidad[procedencia_agua %in% pozo_propio & !str_detect(desague_inodoro, "^A red")]),
    .groups = "drop"
  ) |>
  mutate(pct = round(100 * hogares_pozo_y_desague_en_terreno / hogares_con_inodoro, 1))


# --- 11. Guardar con titulos de columna para leer ------------------------------

titulos <- c(
  "Región"                                          = "region",
  "Provincia"                                       = "provincia",
  "Departamento"                                    = "departamento",
  "Departamentos"                                   = "departamentos",
  "Hogares"                                         = "hogares",
  "Hogares sin red"                                 = "hogares_sin_red",
  "% de hogares con red pública"                    = "pct_red",
  "Personas que viven en hogares sin red"           = "personas_sin_red",
  "Niñas y niños de 0 a 4 años en hogares sin red"  = "ninos_0_4_sin_red",
  "Departamento con menos acceso (%)"               = "minimo",
  "Departamento con más acceso (%)"                 = "maximo",
  "Nivel"                                           = "nivel",
  "% de las diferencias (cada hogar cuenta igual)" = "ponderado",
  "% de las diferencias (cada departamento cuenta igual)"              = "sin_ponderar",
  "% de hogares rurales"                            = "pct_rural",
  "% de hogares con nivel educativo bajo o muy bajo"               = "pct_clima_bajo",
  "% de hogares con hacinamiento crítico (más de 3 personas por cuarto)"    = "pct_hacinamiento_critico",
  "Hogares con inodoro"                             = "hogares_con_inodoro",
  "Hogares con agua de pozo y desagüe en el terreno" = "hogares_pozo_y_desague_en_terreno",
  "% de hogares con agua de pozo y desagüe en el terreno" = "pct",
  "% de hogares con red: urbano"                               = "Urbano",
  "% de hogares con red: rural agrupado"                       = "Rural agrupada",
  "% de hogares con red: rural disperso"                       = "Rural dispersa",
  "% de hogares con red: nivel educativo muy bajo"                       = "Muy bajo",
  "% de hogares con red: nivel educativo bajo"                           = "Bajo",
  "% de hogares con red: nivel educativo medio"                          = "Medio",
  "% de hogares con red: nivel educativo alto"                           = "Alto",
  "% de hogares con red: nivel educativo muy alto"                       = "Muy alto"
)

guardar <- function(cuadro, nombre_archivo) {
  para_leer <- cuadro |> rename(any_of(titulos))
  write_csv(para_leer, file.path(carpeta_resultados, paste0(nombre_archivo, ".csv")), na = "")
  para_leer
}

cuadro_1 <- guardar(cuadro_1, "cuadro_1_regiones")
cuadro_2 <- guardar(cuadro_2, "cuadro_2_provincias")
cuadro_3 <- guardar(cuadro_3, "cuadro_3_descomposicion")
cuadro_4 <- guardar(cuadro_4, "cuadro_4_rezagados")
cuadro_5 <- guardar(cuadro_5, "cuadro_5_urbano_rural")
cuadro_6 <- guardar(cuadro_6, "cuadro_6_clima_educativo")
cuadro_7 <- guardar(cuadro_7, "cuadro_7_pozo_y_desague")


# --- 12. Mostrar ---------------------------------------------------------------

options(width = 150, pillar.width = 150)
cat("\n=== Cuadro 1. Hogares con agua de red pública, por región ===\n");          print(cuadro_1, width = Inf)
cat("\n=== Cuadro 2. Por provincia (de menor a mayor acceso) ===\n");               print(cuadro_2, n = Inf, width = Inf)
cat("\n=== Cuadro 3. ¿Dónde está la desigualdad? (% de la variación total) ===\n"); print(cuadro_3, width = Inf)
cat("\n=== Cuadro 4. Los 20 departamentos con menos acceso ===\n");                 print(cuadro_4, n = Inf, width = Inf)
cat("\n=== Cuadro 5. % con red pública: urbano y rural, por región ===\n");         print(cuadro_5, width = Inf)
cat("\n=== Cuadro 6. % con red pública según clima educativo del hogar ===\n");     print(cuadro_6, width = Inf)
cat("\n=== Cuadro 7. Hogares con agua de pozo y desagüe en el terreno ===\n");      print(cuadro_7, width = Inf)
cat("\nCuadros guardados en la carpeta resultados\n")
