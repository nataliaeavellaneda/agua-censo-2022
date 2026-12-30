# =============================================================================
# 01_limpieza.R
# Agua y desigualdad territorial en Argentina (Censo 2022)
#
# Que hace este script:
#   1. Lee los cuadros que se descargaron del sistema REDATAM 7 del INDEC
#      (carpeta datos/crudos).
#   2. Los convierte en tablas ordenadas: una fila por departamento,
#      procedencia del agua y categoria.
#   3. Controla que no se haya perdido ni alterado ningun dato.
#   4. Guarda las tablas limpias en datos/procesados.
#
# De donde salen los datos crudos:
#   Sistema REDATAM 7 del INDEC, https://redatam.indec.gob.ar
#   Resultados basicos > Viviendas particulares > Cruces.
#   Las consultas exactas estan en codigo/consultas_redatam/.
#   Los cuadros ya estan descargados en datos/crudos: no hace falta volver a
#   pedirlos para correr este script.
#
# Fuente: elaboracion propia con base en datos del INDEC. Censo Nacional de
#   Poblacion, Hogares y Viviendas 2022, procesado con Redatam 7.
#
# Como correrlo:
#   Abrir agua-censo-2022.Rproj en RStudio y ejecutar
#   source("codigo/01_limpieza.R")
#   (o correr todo junto con codigo/00_correr_todo.R).
# =============================================================================


# --- 1. Paquetes ---------------------------------------------------------------
# Se instalan solo los que falten en la computadora.

paquetes <- c("readxl", "dplyr", "tidyr", "readr", "stringr", "purrr")
faltantes <- paquetes[!paquetes %in% rownames(installed.packages())]
if (length(faltantes) > 0) install.packages(faltantes, repos = "https://cloud.r-project.org")

suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(stringr)
  library(purrr)
})


# --- 2. Carpetas ---------------------------------------------------------------
# Las rutas son relativas a la carpeta del proyecto: por eso hay que abrir
# el archivo .Rproj antes de correr el script.

carpeta_crudos     <- file.path("datos", "crudos")
carpeta_procesados <- file.path("datos", "procesados")
carpeta_control    <- file.path("datos", "control_indec")
dir.create(carpeta_procesados, showWarnings = FALSE, recursive = TRUE)


# --- 3. Codigos para la procedencia del agua -----------------------------------
# Cada etiqueta oficial del INDEC (variable HOGAR.AGUAORIG) recibe un codigo
# corto. Se reconoce cada etiqueta por palabras sin tildes, para que funcione
# igual en cualquier computadora.
#   Red publica (agua corriente)                  -> red_publica
#   Perforacion con bomba a motor                 -> perforacion_bomba_motor
#   Perforacion con bomba manual                  -> perforacion_bomba_manual
#   Pozo sin bomba                                -> pozo_sin_bomba
#   Transporte por cisterna, agua de lluvia, rio,
#   canal, arroyo o acequia                       -> cisterna_lluvia_rio
#   Otra procedencia                              -> otra

codificar_procedencia <- function(etiqueta) {
  case_when(
    str_detect(etiqueta, "^Red p")                 ~ "red_publica",
    str_detect(etiqueta, "^Perforaci.*motor")      ~ "perforacion_bomba_motor",
    str_detect(etiqueta, "^Perforaci.*manual")     ~ "perforacion_bomba_manual",
    str_detect(etiqueta, "^Pozo sin bomba")        ~ "pozo_sin_bomba",
    str_detect(etiqueta, "^Transporte por cister") ~ "cisterna_lluvia_rio",
    str_detect(etiqueta, "^Otra procedencia")      ~ "otra",
    TRUE ~ NA_character_
  )
}


# --- 4. Funcion que lee un cuadro de REDATAM -----------------------------------
# Cada archivo descargado tiene un bloque por departamento:
#   fila "AREA # 78007 | Corpen Aike"  -> codigo y nombre del departamento
#   tres filas mas abajo               -> las categorias de la columna
#   despues                            -> una fila por procedencia del agua,
#                                         hasta la fila "Total"
# Al final hay un bloque "RESUMEN" con el total del pais, que no se usa.
# Los ceros vienen escritos como "-".

leer_cuadro_redatam <- function(archivo, variable_columna) {

  crudo <- read_excel(archivo, col_names = FALSE, col_types = "text",
                      .name_repair = "minimal")
  crudo <- as.data.frame(crudo)
  names(crudo) <- paste0("x", seq_len(ncol(crudo)))

  etiquetas <- coalesce(crudo$x2, "")
  inicios_de_bloque <- which(str_detect(etiquetas, "^AREA #"))
  if (length(inicios_de_bloque) == 0) {
    stop("No se encontraron bloques 'AREA #' en ", archivo)
  }

  # Lee un solo bloque (un departamento)
  leer_bloque <- function(inicio) {
    codigo_departamento <- str_extract(etiquetas[inicio], "\\d+")
    departamento        <- str_squish(crudo$x3[inicio])

    encabezado <- unlist(crudo[inicio + 3, ], use.names = FALSE)
    columnas   <- which(!is.na(encabezado) & seq_along(encabezado) >= 3)
    categorias <- str_squish(encabezado[columnas])

    primera_fila <- inicio + 4
    fila_total   <- primera_fila - 1 +
      which(str_squish(etiquetas[primera_fila:nrow(crudo)]) == "Total")[1]
    bloque <- crudo[primera_fila:fila_total, c(2, columnas)]
    names(bloque) <- c("fila", categorias)

    bloque |>
      mutate(fila = str_squish(fila)) |>
      pivot_longer(-fila, names_to = "categoria", values_to = "valor") |>
      mutate(
        valor = str_remove_all(valor, "\\s"),
        valor = if_else(valor == "-" | is.na(valor), "0", valor),
        cantidad = as.numeric(valor),
        codigo_departamento = codigo_departamento,
        departamento = departamento
      ) |>
      select(codigo_departamento, departamento, fila, categoria, cantidad)
  }

  largo <- map_dfr(inicios_de_bloque, leer_bloque)

  # Control 1: en cada departamento, las categorias suman la columna "Total"
  control_1 <- largo |>
    filter(fila != "Total", categoria != "Total") |>
    group_by(codigo_departamento, fila) |>
    summarise(suma = sum(cantidad), .groups = "drop") |>
    inner_join(largo |> filter(categoria == "Total") |>
                 select(codigo_departamento, fila, total = cantidad),
               by = c("codigo_departamento", "fila"))
  if (any(control_1$suma != control_1$total)) {
    stop("Control fallido en ", basename(archivo),
         ": las categorias no suman el total de la fila")
  }

  # Control 2: en cada departamento, las procedencias suman la fila "Total"
  control_2 <- largo |>
    filter(fila != "Total") |>
    group_by(codigo_departamento, categoria) |>
    summarise(suma = sum(cantidad), .groups = "drop") |>
    inner_join(largo |> filter(fila == "Total") |>
                 select(codigo_departamento, categoria, total = cantidad),
               by = c("codigo_departamento", "categoria"))
  if (any(control_2$suma != control_2$total)) {
    stop("Control fallido en ", basename(archivo),
         ": las procedencias no suman el total de la columna")
  }

  # Tabla final: sin filas ni columnas de totales
  limpia <- largo |>
    filter(fila != "Total", categoria != "Total") |>
    rename(procedencia_agua_etiqueta = fila) |>
    mutate(procedencia_agua = codificar_procedencia(procedencia_agua_etiqueta),
           codigo_provincia = str_sub(codigo_departamento, 1, 2)) |>
    select(codigo_provincia, codigo_departamento, departamento,
           procedencia_agua, procedencia_agua_etiqueta, categoria, cantidad)

  if (any(is.na(limpia$procedencia_agua))) {
    stop("Hay una procedencia del agua sin codigo en ", basename(archivo))
  }

  names(limpia)[names(limpia) == "categoria"] <- variable_columna

  message(sprintf("OK  %-45s %3d departamentos, %s casos",
                  basename(archivo), n_distinct(limpia$codigo_departamento),
                  format(sum(limpia$cantidad), big.mark = ".", decimal.mark = ",")))
  limpia
}


# --- 5. Leer los cinco cuadros -------------------------------------------------

b_area <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "b_agua_x_area_urbano_rural.xlsx"), "area_urbano_rural")

c_clima_educativo <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "c_agua_x_clima_educativo.xlsx"), "clima_educativo")

d_hacinamiento <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "d_agua_x_hacinamiento.xlsx"), "hacinamiento")

e_personas_edad <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "e_personas_agua_x_edad.xlsx"), "grupo_edad")

f_desague <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "f_agua_x_desague.xlsx"), "desague_inodoro")


# --- 6. Cuadro A: hogares por procedencia del agua y departamento ---------------
# No se pidio aparte al INDEC: son los totales del cuadro C
# (incluye la categoria "No corresponde" del clima educativo).

a_hogares <- c_clima_educativo |>
  group_by(codigo_provincia, codigo_departamento, departamento,
           procedencia_agua, procedencia_agua_etiqueta) |>
  summarise(hogares = sum(cantidad), .groups = "drop")


# --- 7. Controles entre cuadros ------------------------------------------------

# 7.1 Los cuadros B, C y D cuentan los mismos hogares: sus totales por
#     departamento y procedencia tienen que ser identicos.
totales <- function(tabla) {
  tabla |> group_by(codigo_departamento, procedencia_agua) |>
    summarise(cantidad = sum(cantidad), .groups = "drop")
}
for (nombre in c("b_area", "d_hacinamiento")) {
  comparacion <- full_join(totales(c_clima_educativo), totales(get(nombre)),
                           by = c("codigo_departamento", "procedencia_agua"),
                           suffix = c("_c", "_otro"))
  if (any(is.na(comparacion$cantidad_c) | is.na(comparacion$cantidad_otro) |
          comparacion$cantidad_c != comparacion$cantidad_otro)) {
    stop("Los totales del cuadro C no coinciden con ", nombre)
  }
}
message("OK  Los cuadros B, C y D cuentan exactamente los mismos hogares.")

# 7.2 Santa Cruz: la consulta de prueba (solo Santa Cruz) tiene que coincidir
#     con los datos de Santa Cruz del cuadro nacional.
prueba_santa_cruz <- leer_cuadro_redatam(
  file.path(carpeta_crudos, "c_agua_x_clima_educativo_santa_cruz.xlsx"), "clima_educativo")
santa_cruz_nacional <- c_clima_educativo |> filter(codigo_provincia == "78")
coinciden <- isTRUE(all.equal(
  arrange(prueba_santa_cruz, codigo_departamento, procedencia_agua, clima_educativo)$cantidad,
  arrange(santa_cruz_nacional, codigo_departamento, procedencia_agua, clima_educativo)$cantidad
))
if (!coinciden) stop("Santa Cruz no coincide entre la consulta provincial y la nacional")
message("OK  Santa Cruz coincide entre la consulta provincial y la nacional.")

# 7.3 Totales oficiales del INDEC por provincia (datos/control_indec):
#     hogares y poblacion en viviendas particulares.
control_hogares   <- read_csv(file.path(carpeta_control, "control_hogares.csv"),
                              col_types = cols(codigo = "c"))
control_poblacion <- read_csv(file.path(carpeta_control, "control_poblacion.csv"),
                              col_types = cols(codigo = "c"))

hogares_por_provincia <- a_hogares |>
  group_by(codigo_provincia) |> summarise(hogares = sum(hogares)) |>
  inner_join(control_hogares, by = c("codigo_provincia" = "codigo"))
if (nrow(hogares_por_provincia) != 24 ||
    any(hogares_por_provincia$hogares != hogares_por_provincia$total_hogares)) {
  stop("Los hogares por provincia no coinciden con los totales oficiales del INDEC")
}
personas_por_provincia <- e_personas_edad |>
  group_by(codigo_provincia) |> summarise(personas = sum(cantidad)) |>
  inner_join(control_poblacion, by = c("codigo_provincia" = "codigo"))
if (nrow(personas_por_provincia) != 24 ||
    any(personas_por_provincia$personas != personas_por_provincia$pob_viv_particulares)) {
  stop("Las personas por provincia no coinciden con los totales oficiales del INDEC")
}
message("OK  Hogares y personas coinciden con los totales oficiales del INDEC en las 24 provincias.")


# --- 8. Guardar las tablas limpias --------------------------------------------

write_csv(a_hogares,         file.path(carpeta_procesados, "a_hogares_por_procedencia.csv"))
write_csv(b_area,            file.path(carpeta_procesados, "b_hogares_procedencia_x_area_urbano_rural.csv"))
write_csv(c_clima_educativo, file.path(carpeta_procesados, "c_hogares_procedencia_x_clima_educativo.csv"))
write_csv(d_hacinamiento,    file.path(carpeta_procesados, "d_hogares_procedencia_x_hacinamiento.csv"))
write_csv(e_personas_edad,   file.path(carpeta_procesados, "e_personas_procedencia_x_edad.csv"))
write_csv(f_desague,         file.path(carpeta_procesados, "f_hogares_procedencia_x_desague.csv"))

message("\nListo. Tablas limpias guardadas en ", carpeta_procesados)
message("Total de hogares: ", format(sum(a_hogares$hogares), big.mark = ".", decimal.mark = ","),
        " | Total de personas: ", format(sum(e_personas_edad$cantidad), big.mark = ".", decimal.mark = ","))
