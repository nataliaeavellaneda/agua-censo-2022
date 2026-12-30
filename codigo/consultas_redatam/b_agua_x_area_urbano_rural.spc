* Consulta al sistema REDATAM 7 del INDEC (Censo 2022, base de viviendas particulares)
* https://redatam.indec.gob.ar > Resultados basicos > Viviendas particulares > Cruces > Multiple
* Fecha de la consulta: 16/11/2026
* Archivo descargado: datos/crudos/b_agua_x_area_urbano_rural.xlsx
* Programa copiado tal como lo mostro el sistema.
RUNDEF Job
    SELECTION ALL
    UNIVERSE VIVIENDA.TIPOVIVG=1
    OPTIONS
     FORLABEL 'Tipo de vivienda agrupado | Viviendas particulares'

TABLE ttito
     TITLE 'B Hogares por procedencia del agua y area urbano rural por departamento Total pais'
    AS CROSSTABS 
    OF HOGAR.AGUAORIG
     BY VIVIENDA.URP
    AREABREAK DPTO
     DECIMALS 2
     FOOTNOTE 'INDEC - CENSO NACIONAL DE POBLACION, HOGARES Y VIVIENDAS 2022;Instituto Nacional de Estadística y Censos;Procesado con Redatam 7, CEPAL/CELADE'
