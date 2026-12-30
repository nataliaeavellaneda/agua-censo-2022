* Consulta al sistema REDATAM 7 del INDEC (Censo 2022, base de viviendas particulares)
* https://redatam.indec.gob.ar > Resultados basicos > Viviendas particulares > Cruces > Hogares
* Fecha de la consulta: 16/11/2026
* Archivo descargado: datos/crudos/d_agua_x_hacinamiento.xlsx
* Programa reconstruido a partir de los parametros elegidos (el sistema no lo mostro). En el formulario se eligio la variable "Hacinamiento del hogar".
RUNDEF Job
    SELECTION ALL
    UNIVERSE VIVIENDA.TIPOVIVG=1
    OPTIONS
     FORLABEL 'Tipo de vivienda agrupado | Viviendas particulares'

TABLE ttito
     TITLE 'D Hogares por procedencia del agua y hacinamiento por departamento Total pais'
    AS CROSSTABS 
    OF HOGAR.AGUAORIG
     BY HOGAR.[nombre interno sin confirmar de la variable "Hacinamiento del hogar"]
    AREABREAK DPTO
     DECIMALS 2
     FOOTNOTE 'INDEC - CENSO NACIONAL DE POBLACION, HOGARES Y VIVIENDAS 2022;Instituto Nacional de Estadística y Censos;Procesado con Redatam 7, CEPAL/CELADE'
