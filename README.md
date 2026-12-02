# Proyecto-Bases-de-Datos
El proyecto busca analizar las estadísticas sobre educación en Estados Unidos

Es posible acceder a los datos originales mediante:
https://collegescorecard.ed.gov/data/
Y https://catalog.data.gov/dataset/college-scorecard

Los datos tratan acerca de varias instituciones en Estados Unidos, y pueden ser utilizados para compararlas.
El organismo que la emite es el Departamento de Educación de Estados Unidos.
La obtención de los datos es ayudar a elegir de manera informada a qué universidad entrar.
Se alojan en un xlsx y un zip en la fuente original. Yo los descargué a mi computadora y de ahí obtuve los datos.
Sus actualizaciones no tienen calendario fijo, sin embargo segun el registro de cambios a la página del departamento, suelen cambiar 3 o 4 veces por año.
El diccionario tiene varios datos, pero los más importantes son:
CONTROL - Dice si la institución es pública, privada con o sin fines de lucro
COSTT4_A - Costo promedio de asistencia anual (incluye colegiatura, vivienda, etc)
GRAD_DEBT_MDN - Mide la mediana de la deuda de los egresados
MEAN_EARN_WNE_P10 - La mediana del ingreso de los egresados 10 años después de salir
De estos, las últimas tres son cuantitativas mientras que el control es cualitativa (categórica, hay tres categorías)
No hay columnas de texto libre, pero sí hay textuales, como puede ser la de CONTROL.
Trabajaremos sobre un estado estático, pero la variable MEAN_EARN_WNE_P10 está relacionado al tiempo pues mide el ingreso en 10 años
El objetivo principal de este análisis es entender estas cuatro variables y las relaciones entre ellas. 
No veo muchos dilemas éticos en el procesamiento de estos datos, pues el gobierno de Estados Unidos está publicando estos datos de manera deliberada para que podamos entenderlos y analizarlos. Creo, por el contrario, que al hacer esto estamos utilizando esos datos para aquello por lo que fueron puestos ahí en un principio.

se usan cuatro scripts. El script 01_crear_staging.sql crea el esquema staging y la tabla institucion_raw, donde se guardan las 11 columnas del proyecto como texto. El script cargar_staging.py lee del CSV las columnas UNITID, INSTNM, CITY, STABBR, ST_FIPS, T4APPROVALDATE, CONTROL, CONTROL_PEPS, COSTT4_A, GRAD_DEBT_MDN y MD_EARN_WNE_P10, y las carga en esa tabla. El script 03_limpiar_staging.sql crea la tabla staging.institucion, convierte los valores PS y NA en nulos, asigna los tipos de dato correctos y define UNITID como llave primaria. Por último, 04_analisis_exploratorio.sql contiene las consultas del análisis exploratorio.

Para cargar los datos, primero se guarda el archivo Most-Recent-Cohorts-Institution.csv en la carpeta data y se instalan las librerías con pip3 install pandas psycopg2-binary. Después se crea la base de datos college_scorecard y se ejecuta en ella el script 01. Luego, desde la terminal, se define la conexión con export DATABASE_URL="postgresql://usuario:contraseña@localhost:5423/college_scorecard" y se ejecuta python3 scripts/cargar_staging.py data/Most-Recent-Cohorts-Institution.csv. Finalmente se ejecutan los scripts 03 y 04 en la misma base.

El análisis exploratorio mostró que UNITID es la única columna con valores únicos (6,272 en 6,272 filas). La fecha de aprobación para ayuda federal (T4APPROVALDATE) va del 1 de enero de 1965 al 18 de noviembre de 2025. El costo anual (COSTT4_A) va de 3,976 a 95,168 dólares, con un promedio de 32,704; la deuda mediana (GRAD_DEBT_MDN) va de 0 a 50,350, con un promedio de 15,408; y el ingreso a 10 años (MD_EARN_WNE_P10) va de 14,374 a 166,642, con un promedio de 48,641.

En cuanto a duplicados, 81 nombres de institución se repiten; el caso más frecuente es Cortiva Institute, que aparece 6 veces. Las columnas STABBR y ST_FIPS son redundantes, ya que tienen una relación uno a uno, y CONTROL_PEPS repite la información de CONTROL. Por tipo de institución, hay 2,047 públicas, 1,900 privadas sin fines de lucro y 2,325 privadas con fines de lucro.

Los valores nulos se concentran en COSTT4_A (3,044), GRAD_DEBT_MDN (1,496), MD_EARN_WNE_P10 (983), T4APPROVALDATE (494) y CONTROL_PEPS (21); el resto de las columnas no tiene nulos. Entre las inconsistencias encontradas, CONTROL y CONTROL_PEPS no coinciden en 70 instituciones, Best Care College reporta una deuda mediana de 0 y Beulah Heights University tiene una deuda mayor que su ingreso anual.

Los datos se descomponen en cuatro entidades: estado (cada estado con su código FIPS), tipo_control (el catálogo de tipos de institución), institucion (los datos de identificación de cada institución) e indicador (costo, deuda e ingreso de cada institución). Se separa indicador de institucion porque las métricas vienen de fuentes distintas a los datos de identificación.

![Diagrama entidad-relación](img/DIAGRAMA_E-R.png)

Las dependencias funcionales no triviales identificadas son las siguientes. UNITID determina a todas las demás columnas, ya que identifica de forma única a cada institución. STABBR determina a ST_FIPS y ST_FIPS determina a STABBR, porque cada estado tiene un único código FIPS, como se comprobó en la etapa 2. CONTROL determina su descripción, según el diccionario de datos. CONTROL_PEPS, en cambio, no depende de CONTROL, porque en 70 instituciones no coinciden. No existen dependencias multivaluadas no triviales: cada institución tiene un solo valor de cada atributo, por lo que ningún atributo toma un conjunto de valores independiente de los demás.

La tabla original ya cumple la primera forma normal, porque todos sus valores son atómicos y UNITID funciona como llave primaria. También cumple la segunda forma normal, porque la llave tiene un solo atributo y no puede haber dependencias parciales. No cumple la tercera forma normal por la dependencia transitiva UNITID → STABBR → ST_FIPS, así que se crea la tabla estado y en institucion solo se conserva STABBR como llave foránea. Los códigos de CONTROL se llevan a la tabla tipo_control con su descripción, para no repetir el significado del código en cada institución. CONTROL_PEPS se elimina porque representa el mismo concepto que CONTROL con información inconsistente, y se conserva CONTROL por provenir de IPEDS, la fuente oficial. El esquema resultante está en forma normal de Boyce-Codd, porque en cada tabla todos los determinantes son llaves candidatas: en estado, tanto STABBR como ST_FIPS son llaves, y en tipo_control, institucion e indicador el único determinante es la llave primaria. Por último, como el esquema está en forma normal de Boyce-Codd y no tiene dependencias multivaluadas no triviales, también cumple la cuarta forma normal.

Para crear el esquema normalizado se usa el script crear_esquema.sql, que crea el esquema normalizado y sus cuatro tablas con sus llaves primarias, llaves foráneas y restricciones. El script cargar_esquema.sql llena las tablas a partir de staging.institucion: inserta los 59 estados distintos, los tres tipos de control con su descripción, las 6,272 instituciones y sus 6,272 registros de indicadores. Para ejecutarlos, después de completar la etapa 2, se corre primero crear_esquema.sql y luego cargar_esquema.sql en la base college_scorecard.

El objetivo es comparar el costo, la deuda y el ingreso de los egresados según el tipo de institución. Las consultas están en scripts/analisis_resultados.sql y usan filtrado, agrupamiento, agregaciones, funciones de ventana (NTILE, ROW_NUMBER y RANK) y dos atributos enriquecidos: deuda sobre ingreso e ingreso sobre deuda.

| Tipo | Costo promedio | Deuda promedio | Ingreso promedio | Deuda / ingreso | En el 25 % de menor ingreso | En el 25 % de mayor ingreso |
|---|---:|---:|---:|---:|---:|---:|
| Pública | 20,466 | 14,299 | 52,386 | 0.28 | 7.3 % | 22.2 % |
| Privada sin fines de lucro | 52,534 | 21,489 | 60,858 | 0.38 | 8.7 % | 49.0 % |
| Privada con fines de lucro | 34,356 | 12,462 | 39,717 | 0.32 | 56.7 % | 9.2 % |

Las públicas tienen la mejor relación entre deuda e ingreso. Las privadas sin fines de lucro tienen los ingresos más altos, pero también la mayor deuda. Las privadas con fines de lucro cuestan más que las públicas y más de la mitad está entre las instituciones con egresados de menores ingresos.

Al ordenar las instituciones de cada tipo por ingreso sobre deuda, las primeras son United States Merchant Marine Academy entre las públicas, New Community Career & Technical Institute entre las privadas sin fines de lucro e Industrial Management Training Institute entre las privadas con fines de lucro. Por estado, el ingreso promedio más alto está en Massachusetts (64,686), seguido de Connecticut y Nueva York.

En conclusión, el tipo de institución sí se relaciona con el costo, la deuda y el ingreso de los egresados, aunque dentro de cada tipo hay diferencias grandes entre instituciones.

La API está en api/main.py y permite hacer operaciones CRUD sobre las tablas estado, tipo_control, institucion e indicador.

Para configurar el entorno se instalan con pip las librerías fastapi, uvicorn y psycopg2-binary, y se define la variable de entorno DATABASE_URL con la dirección de la base college_scorecard. Para ejecutar el servicio se corre uvicorn con la aplicación api.main:app desde la carpeta del repositorio. Para consumir la API se abre http://127.0.0.1:8000/docs en el navegador, donde se pueden probar las operaciones GET, POST, PUT y DELETE de las rutas /estados, /tipos-control, /instituciones e /indicadores.