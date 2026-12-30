# =============================================================================
# 03_graficos.R
# Agua y desigualdad territorial en Argentina (Censo 2022)
#
# Que hace este script:
#   Usa las tablas limpias de datos/procesados (las arma 01_limpieza.R) y
#   dibuja tres graficos, que guarda en resultados/graficos:
#     1. donde esta la desigualdad (descomposicion en tres niveles)
#     2. hogares con agua de red por provincia
#     3. mapa de Argentina por departamento (y un detalle de Gran Buenos Aires)
#
# Limites de los departamentos para el mapa:
#   Archivo datos/mapa/limites_departamentos.geojson, basado en la cartografia
#   censal del INDEC, tomado del repositorio publico PoliticaArgentina/data_warehouse
#   (el mismo que usa el paquete de R geoAr). Si el archivo no esta, el script
#   lo descarga de:
#   https://github.com/PoliticaArgentina/data_warehouse/raw/master/geoAr/data/localidades_simplified.geojson
#
#   Ese mapa es anterior al Censo 2022, asi que tres cosas se ajustan:
#   - Los codigos de las comunas de la Ciudad cambian (comuna 1 = 02007, etc.).
#   - Lezama (06466) se separo de Chascomus: en el mapa se suman (06217).
#   - Tolhuin (94011) se separo de Rio Grande: en el mapa se suman (94007).
#     Ushuaia pasa de 94015 a 94014.
#
# Fuente: elaboracion propia con base en datos del INDEC. Censo Nacional de
#   Poblacion, Hogares y Viviendas 2022, procesado con Redatam 7.
#
# Como correrlo: con el proyecto abierto, source("codigo/03_graficos.R")
#   (o correr todo junto con codigo/00_correr_todo.R).
# =============================================================================


# --- 1. Paquetes y datos -------------------------------------------------------

paquetes <- c("dplyr", "readr", "stringr", "ggplot2", "sf")
faltantes <- paquetes[!paquetes %in% rownames(installed.packages())]
if (length(faltantes) > 0) install.packages(faltantes, repos = "https://cloud.r-project.org")

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(ggplot2)
  library(sf)
})

carpeta_graficos <- file.path("resultados", "graficos")
dir.create(carpeta_graficos, showWarnings = FALSE, recursive = TRUE)

a_hogares <- read_csv(file.path("datos", "procesados", "a_hogares_por_procedencia.csv"),
                      col_types = cols(.default = col_guess(),
                                       codigo_provincia = col_character(),
                                       codigo_departamento = col_character()))
cuadro_2 <- read_csv(file.path("resultados", "cuadro_2_provincias.csv"), show_col_types = FALSE)
cuadro_3 <- read_csv(file.path("resultados", "cuadro_3_descomposicion.csv"), show_col_types = FALSE)

fuente <- "Fuente: elaboración propia con base en datos del INDEC. Censo 2022, procesado con Redatam 7."

# Colores (una sola gama de azules; el naranja solo destaca el conurbano)
azul        <- "#257de0"
naranja     <- "#f47230"
gris_texto  <- "#666666"
gris_sin_dato <- "#e3e3e3"
azules <- c("#cce3fd", "#84b9f3", "#338ced", "#1b64be", "#0e3d7e")

tema <- theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(colour = gris_texto),
    plot.caption = element_text(colour = gris_texto, size = 8, hjust = 0),
    plot.title.position = "plot",
    plot.caption.position = "plot",
    panel.grid.minor = element_blank(),
    plot.background = element_rect(fill = "white", colour = NA)
  )


# --- 2. Grafico 1: donde esta la desigualdad -----------------------------------

datos_g1 <- cuadro_3 |>
  transmute(nivel = Nivel,
            porcentaje = `% de las diferencias (cada hogar cuenta igual)`) |>
  mutate(nivel = factor(nivel, levels = rev(nivel)))

g1 <- ggplot(datos_g1, aes(x = porcentaje, y = nivel)) +
  geom_col(fill = azul, width = 0.55) +
  geom_text(aes(label = paste0(format(porcentaje, decimal.mark = ","), "%")),
            hjust = -0.15, size = 4, colour = "#191919") +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 25),
                     labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(title = "¿Dónde está la desigualdad en el acceso al agua de red?",
       subtitle = "Qué parte de las diferencias entre departamentos corresponde a cada nivel (cada hogar cuenta igual)",
       x = NULL, y = NULL, caption = fuente) +
  tema +
  theme(panel.grid.major.y = element_blank(), plot.margin = margin(10, 25, 10, 10))

ggsave(file.path(carpeta_graficos, "grafico_1_descomposicion.png"), g1,
       width = 9, height = 3.6, dpi = 200)


# --- 3. Grafico 2: hogares con agua de red por provincia -----------------------

datos_g2 <- cuadro_2 |>
  transmute(provincia = Provincia,
            pct = `% de hogares con red pública`,
            conurbano = provincia == "Buenos Aires (conurbano)") |>
  arrange(pct) |>
  mutate(provincia = factor(provincia, levels = rev(provincia)))

g2 <- ggplot(datos_g2, aes(x = pct, y = provincia)) +
  geom_segment(aes(x = 0, xend = pct, yend = provincia), colour = "#d9d9d9", linewidth = 0.6) +
  geom_point(aes(colour = conurbano), size = 3) +
  geom_text(aes(label = format(pct, decimal.mark = ",")), hjust = -0.5, size = 3,
            colour = "#191919") +
  scale_colour_manual(values = c(`FALSE` = azul, `TRUE` = naranja), guide = "none") +
  scale_x_continuous(limits = c(0, 105), breaks = seq(0, 100, 25),
                     labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(title = "Hogares con agua de red pública, por provincia",
       subtitle = "La provincia de Buenos Aires se divide en conurbano (en naranja) y resto",
       x = NULL, y = NULL, caption = fuente) +
  tema +
  theme(panel.grid.major.y = element_blank())

ggsave(file.path(carpeta_graficos, "grafico_2_provincias.png"), g2,
       width = 8, height = 8, dpi = 200)


# --- 4. Grafico 3: mapa por departamento ---------------------------------------

archivo_mapa <- file.path("datos", "mapa", "limites_departamentos.geojson")
if (!file.exists(archivo_mapa)) {
  dir.create(dirname(archivo_mapa), showWarnings = FALSE, recursive = TRUE)
  download.file("https://github.com/PoliticaArgentina/data_warehouse/raw/master/geoAr/data/localidades_simplified.geojson",
                archivo_mapa, mode = "wb")
}

mapa <- read_sf(archivo_mapa) |>
  mutate(codigo_mapa = if_else(
    codprov_censo == "02",
    paste0("02", sprintf("%03d", as.integer(coddepto_censo) * 7)),  # comunas: 02007, 02014...
    paste0(codprov_censo, coddepto_censo)
  ))

# Codigos del Censo 2022 que en el mapa estan unidos o tienen otro numero
equivalencias <- c("06218" = "06217", "06466" = "06217",   # Chascomus + Lezama
                   "94008" = "94007", "94011" = "94007",   # Rio Grande + Tolhuin
                   "94015" = "94014")                      # Ushuaia

pct_sin_red <- a_hogares |>
  mutate(codigo_mapa = recode(codigo_departamento, !!!equivalencias)) |>
  group_by(codigo_mapa) |>
  summarise(pct_sin_red = 100 * sum(hogares[procedencia_agua != "red_publica"]) / sum(hogares),
            .groups = "drop") |>
  mutate(rango = cut(pct_sin_red,
                     breaks = c(-Inf, 5, 15, 30, 50, Inf),
                     labels = c("Menos de 5%", "5% a 15%", "15% a 30%", "30% a 50%", "Más de 50%")))

mapa_datos <- mapa |> left_join(pct_sin_red, by = "codigo_mapa")

# Las Islas Malvinas (94021) no tienen datos del Censo 2022: se dibujan en gris.
sin_datos <- mapa_datos |> filter(is.na(rango))
con_datos <- mapa_datos |> filter(!is.na(rango))

dibujar_mapa <- function(titulo, subtitulo, limites_x, limites_y, etiquetas = NULL) {
  g <- ggplot() +
    geom_sf(data = sin_datos, fill = gris_sin_dato, colour = "white", linewidth = 0.08) +
    geom_sf(data = con_datos, aes(fill = rango), colour = "white", linewidth = 0.08) +
    scale_fill_manual(values = azules, drop = FALSE, name = "Hogares sin\nagua de red") +
    coord_sf(xlim = limites_x, ylim = limites_y, expand = FALSE) +
    labs(title = titulo, subtitle = subtitulo, x = NULL, y = NULL,
         caption = paste0(fuente, "\nEn gris: Islas Malvinas, sin datos del Censo 2022.")) +
    tema +
    theme(axis.text = element_blank(), panel.grid = element_blank(),
          legend.position = "right")
  if (!is.null(etiquetas)) {
    g <- g + geom_sf_text(data = etiquetas, aes(label = nombre), size = 2.6,
                          colour = "#191919", fontface = "bold")
  }
  g
}

g3 <- dibujar_mapa("Hogares sin agua de red pública, por departamento",
                   "Argentina, Censo 2022",
                   c(-74, -53), c(-55.2, -21.5))
ggsave(file.path(carpeta_graficos, "grafico_3_mapa_argentina.png"), g3,
       width = 6.5, height = 10, dpi = 200)

# Detalle de Gran Buenos Aires, con el nombre de los 24 partidos del conurbano
partidos_conurbano <- c("06028", "06035", "06091", "06260", "06270", "06274", "06371",
                        "06408", "06410", "06412", "06427", "06434", "06490", "06515",
                        "06539", "06560", "06568", "06658", "06749", "06756", "06760",
                        "06805", "06840", "06861")
nombres <- a_hogares |> distinct(codigo_departamento, departamento)
etiquetas_gba <- con_datos |>
  filter(codigo_mapa %in% partidos_conurbano) |>
  left_join(nombres, by = c("codigo_mapa" = "codigo_departamento")) |>
  mutate(nombre = str_wrap(departamento, 12))
suppressWarnings(st_agr(etiquetas_gba) <- "constant")
etiquetas_gba <- suppressWarnings(st_point_on_surface(etiquetas_gba))

g4 <- dibujar_mapa("Hogares sin agua de red pública: Gran Buenos Aires",
                   "Ciudad de Buenos Aires (comunas, sin nombre) y los 24 partidos del conurbano, Censo 2022",
                   c(-59.05, -58.1), c(-35.05, -34.3), etiquetas = etiquetas_gba)
ggsave(file.path(carpeta_graficos, "grafico_4_mapa_gran_buenos_aires.png"), g4,
       width = 9, height = 8, dpi = 200)

message("Listo. Gráficos guardados en ", carpeta_graficos)
