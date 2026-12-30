# =============================================================================
# 00_correr_todo.R
# Agua y desigualdad territorial en Argentina (Censo 2022)
#
# Corre el proyecto completo, en orden:
#   1. 01_limpieza.R: lee los cuadros del INDEC (datos/crudos), los limpia,
#      controla los totales y guarda las tablas limpias (datos/procesados).
#   2. 02_cuadros.R: calcula los cuadros de resultados (resultados).
#   3. 03_graficos.R: dibuja los graficos y los mapas (resultados/graficos).
#
# Como correrlo:
#   Abrir agua-censo-2022.Rproj en RStudio y ejecutar
#   source("codigo/00_correr_todo.R")
# =============================================================================

source(file.path("codigo", "01_limpieza.R"), encoding = "UTF-8")
source(file.path("codigo", "02_cuadros.R"), encoding = "UTF-8")
source(file.path("codigo", "03_graficos.R"), encoding = "UTF-8")
