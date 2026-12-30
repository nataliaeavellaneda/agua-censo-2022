* Consulta al sistema REDATAM 7 del INDEC (Censo 2022, base de viviendas particulares)
* https://redatam.indec.gob.ar > Resultados basicos > Viviendas particulares > Cruces > Hogares
* Fecha de la consulta: 16/11/2026
* Archivo descargado: datos/crudos/f_agua_x_desague.xlsx
* Programa copiado tal como lo mostro el sistema. Solo incluye hogares con inodoro.
RUNDEF Job
    SELECTION ALL
    UNIVERSE VIVIENDA.TIPOVIVG=1
    OPTIONS
     FORLABEL 'Tipo de vivienda agrupado | Viviendas particulares'

TABLE ttito
     TITLE 'F Hogares por procedencia del agua y desague del inodoro por departamento Total pais'
    AS CROSSTABS 
    OF HOGAR.AGUAORIG
     BY HOGAR.DESAGUE
    AREABREAK DPTO
     DECIMALS 2
     FOOTNOTE 'INDEC - CENSO NACIONAL DE POBLACION, HOGARES Y VIVIENDAS 2022;Instituto Nacional de Estadística y Censos;Procesado con Redatam 7, CEPAL/CELADE'
