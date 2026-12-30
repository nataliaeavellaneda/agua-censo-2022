* Consulta al sistema REDATAM 7 del INDEC (Censo 2022, base de viviendas particulares)
* https://redatam.indec.gob.ar > Resultados basicos > Viviendas particulares > Cruces > Multiple
* Fecha de la consulta: 16/11/2026
* Archivo descargado: datos/crudos/e_personas_agua_x_edad.xlsx
* Programa copiado tal como lo mostro el sistema. Al cruzar una variable del hogar con una de la persona, el sistema cuenta personas.
RUNDEF Job
    SELECTION ALL
    UNIVERSE VIVIENDA.TIPOVIVG=1
    OPTIONS
     FORLABEL 'Tipo de vivienda agrupado | Viviendas particulares'

TABLE ttito
     TITLE 'E Personas por procedencia del agua y grupos de edad por departamento Total pais'
    AS CROSSTABS 
    OF HOGAR.AGUAORIG
     BY PERSONA.EDADQUI
    AREABREAK DPTO
     DECIMALS 2
     FOOTNOTE 'INDEC - CENSO NACIONAL DE POBLACION, HOGARES Y VIVIENDAS 2022;Instituto Nacional de Estadística y Censos;Procesado con Redatam 7, CEPAL/CELADE'
