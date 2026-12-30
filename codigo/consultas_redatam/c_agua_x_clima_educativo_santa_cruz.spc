* Consulta al sistema REDATAM 7 del INDEC (Censo 2022, base de viviendas particulares)
* https://redatam.indec.gob.ar > Resultados basicos > Viviendas particulares > Cruces > Hogares
* Fecha de la consulta: 16/11/2026
* Archivo descargado: datos/crudos/c_agua_x_clima_educativo_santa_cruz.xlsx
* Programa copiado tal como lo mostro el sistema. Consulta de prueba: sirve para controlar el cuadro nacional.
RUNDEF Job
    SELECTION 'E:\servers\prod\arg\redbin\RpBases\censos\cpv2022\Sels\Prov78.sel'
    UNIVERSE VIVIENDA.TIPOVIVG=1
    OPTIONS
     FORLABEL 'Tipo de vivienda agrupado | Viviendas particulares'

TABLE ttito
     TITLE 'C Hogares por procedencia del agua y clima educativo del hogar por departamento Santa Cruz'
    AS CROSSTABS 
    OF HOGAR.AGUAORIG
     BY HOGAR.EDUHOG
    AREABREAK DPTO
     DECIMALS 2
     FOOTNOTE 'INDEC - CENSO NACIONAL DE POBLACION, HOGARES Y VIVIENDAS 2022;Instituto Nacional de Estadística y Censos;Procesado con Redatam 7, CEPAL/CELADE'
