-- Define la carga inicial; no inserta registros hasta que un administrador la solicite.
BEGIN;
CREATE OR REPLACE FUNCTION public.admin_cargar_catalogo_inicial(p_token text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, pg_temp AS $function$
DECLARE
    v_catalogo jsonb := $catalogo${
  "atractivos": [
    {
      "id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d",
      "local_id": 1,
      "nombre": "Museo Arqueológico y Antropológico de Casablanca",
      "descripcion": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.",
      "nombre_en": "Archaeological and Anthropological Museum of Casablanca",
      "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory.",
      "imagen": "images/museo.jpg",
      "latitud": -33.3206622,
      "longitud": -71.4112624
    },
    {
      "id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
      "local_id": 2,
      "nombre": "Plaza de Armas de Casablanca",
      "descripcion": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
      "nombre_en": "Casablanca Main Square",
      "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
      "imagen": "images/plaza.jpg",
      "latitud": -33.32052365,
      "longitud": -71.41010835
    },
    {
      "id": "dda20210-be8b-5063-8849-37c8960d451e",
      "local_id": 3,
      "nombre": "Parroquia Santa Bárbara",
      "descripcion": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.",
      "nombre_en": "Santa Bárbara Parish",
      "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.",
      "imagen": "images/parroquia.jpg",
      "latitud": -33.32043946,
      "longitud": -71.41089435
    },
    {
      "id": "0836ef48-946b-5958-b4bc-76b3fa99d611",
      "local_id": 4,
      "nombre": "Biblioteca Pública Alejandro Galaz Jiménez",
      "descripcion": "La Biblioteca Pública Alejandro Galaz Jiménez integra el conjunto cultural de avenida Portales. Su nombre homenajea al poeta ligado a Casablanca y sus servicios acercan la lectura, el conocimiento y la memoria local a la comunidad.",
      "nombre_en": "Alejandro Galaz Jiménez Public Library",
      "descripcion_en": "The Alejandro Galaz Jiménez Public Library forms part of the Portales Avenue cultural complex. Its name honours the poet associated with Casablanca, while its services bring reading, knowledge and local memory to the community.",
      "imagen": "images/biblioteca.jpg",
      "latitud": -33.32085,
      "longitud": -71.4109738
    },
    {
      "id": "1f682273-6957-5dbf-8f87-adb8c349a333",
      "local_id": 5,
      "nombre": "Centro Cultural de Casablanca",
      "descripcion": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.",
      "nombre_en": "Casablanca Cultural Centre",
      "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.",
      "imagen": "images/centroCultural.jpg",
      "latitud": -33.32072069,
      "longitud": -71.41119225
    },
    {
      "id": "59ef1d81-6c45-5bc5-a20e-0c0be94944d6",
      "local_id": 6,
      "nombre": "Teatro Municipal",
      "descripcion": "El Teatro Municipal forma parte del conjunto cultural de avenida Portales 02. Acoge artes escénicas, conciertos y actividades de formación; su programación relaciona la creación artística con la vida cultural de Casablanca. El acceso depende del calendario de actividades.",
      "nombre_en": "Municipal Theatre",
      "descripcion_en": "The Municipal Theatre belongs to the cultural complex at 02 Portales Avenue. It hosts performing arts, concerts and educational activities, connecting artistic creation with Casablanca’s cultural life. Admission depends on the programme of events.",
      "imagen": "images/teatro.png",
      "latitud": -33.3209783,
      "longitud": -71.4110919
    },
    {
      "id": "720bb04e-faea-592a-b546-bcb7e2744ab0",
      "local_id": 7,
      "nombre": "Viña Casas del Bosque",
      "nombre_en": "Viña Casas del Bosque",
      "descripcion": "Fundada por la familia Cúneo Solari en 1993, Casas del Bosque se encuentra en Las Dichas. Su propuesta reúne vinos de clima frío, recorridos por la bodega y gastronomía vinculada al viñedo. Los jardines y el huerto de manejo orgánico forman parte de sus experiencias de visita.",
      "descripcion_en": "Founded by the Cúneo Solari family in 1993, Casas del Bosque lies in Las Dichas. Its visitor experiences combine cool-climate wines, winery tours and vineyard-based dining. Gardens and an organically managed vegetable plot also form part of the estate's visitor offer.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.3174912,
      "longitud": -71.4349889
    },
    {
      "id": "4f16fd54-af53-5203-8cd9-3b8f1ce64a14",
      "local_id": 8,
      "nombre": "Viña Emiliana",
      "nombre_en": "Viña Emiliana",
      "descripcion": "Emiliana inició su transformación hacia la agricultura orgánica y biodinámica en 1998. En Casablanca, las visitas presentan el suelo, la huerta, las variedades de vid y los animales que participan en el manejo del campo. La experiencia vincula la elaboración del vino con la biodiversidad del viñedo.",
      "descripcion_en": "Emiliana began its transition to organic and biodynamic farming in 1998. Its Casablanca visits introduce soils, the vegetable garden, grape varieties and animals involved in managing the estate. The experience connects winemaking with vineyard biodiversity.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.3588889,
      "longitud": -71.3094444
    },
    {
      "id": "54f66a25-1737-5059-9a57-f78c5b06f567",
      "local_id": 9,
      "nombre": "Viñedos Orgánicos Veramonte",
      "nombre_en": "Viñedos Orgánicos Veramonte",
      "descripcion": "Veramonte desarrolla una propuesta de viticultura orgánica en el Valle de Casablanca. Sus recorridos parten en La Casona e incorporan viñedos, bodega y espacios dedicados al suelo y la biodiversidad. Las experiencias con degustación presentan distintas expresiones de sus vinos y requieren reserva.",
      "descripcion_en": "Veramonte develops an organic winegrowing approach in Casablanca Valley. Tours begin at La Casona and include vineyards, the winery and spaces devoted to soil and biodiversity. Tasting experiences present different expressions of the estate's wines and require a booking.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.370378,
      "longitud": -71.294783
    },
    {
      "id": "daeb36a1-bee3-5d28-b0d1-2f41404272b0",
      "local_id": 10,
      "nombre": "Bodegas RE",
      "nombre_en": "Bodegas RE",
      "descripcion": "El proyecto familiar de Bodegas RE comenzó en 2008 y abrió su bodega de Casablanca en 2012. Su propuesta recupera el uso de tinajas de arcilla y lo combina con conocimientos actuales de elaboración. La visita incluye espacios de producción y una bodega subterránea, según la modalidad reservada.",
      "descripcion_en": "The Bodegas RE family project began in 2008 and opened its Casablanca winery in 2012. It combines clay-vessel traditions with contemporary winemaking knowledge. Depending on the booked experience, visits include production spaces and an underground cellar.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.304088,
      "longitud": -71.397765
    }
  ],
  "rutas": [
    {
      "id": "2a92f1d8-b3af-5b37-9d19-2c9ec57f5088",
      "local_id": 1,
      "nombre": "Museo de Casablanca",
      "descripcion": "La visita al museo reúne arqueología, paleontología y memoria campesina. La ficha del establecimiento incorpora una guía por temas y la información práctica de acceso.",
      "nombre_en": "Casablanca Museum",
      "descripcion_en": "The museum visit brings together archaeology, palaeontology and rural memory. The venue details include a thematic guide and practical visitor information.",
      "imagen": "images/museo.jpg",
      "paradas": [
        {
          "key": "museo",
          "order": 1,
          "name": "Museo Arqueológico y Antropológico de Casablanca",
          "description": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.",
          "id": "6a472313-4f88-5442-8fd2-c2111a5f3197",
          "atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d",
          "imagen": "images/museo.jpg",
          "latitud": -33.3206622,
          "longitud": -71.4112624,
          "nombre_en": "Museo Arqueológico y Antropológico de Casablanca",
          "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory."
        }
      ],
      "duracion_estimada_minutos": 60
    },
    {
      "id": "b6875fb0-5938-5ea5-9644-53c7fe5114dc",
      "local_id": 2,
      "nombre": "Casco Histórico",
      "descripcion": "El circuito enlaza doce hitos del centro de Casablanca: plazas, casas, comercio, vida cívica y patrimonio cultural. Su orden parte en El Control y termina en el conjunto del Centro Cultural y Museo.",
      "nombre_en": "Historic Centre",
      "descripcion_en": "This circuit connects twelve landmarks in central Casablanca: squares, houses, shops, civic life and cultural heritage. It begins at El Control and ends at the Cultural Centre and Museum complex.",
      "imagen": "maps/casco-historico.svg",
      "paradas": [
        {
          "key": "el_control",
          "order": 1,
          "name": "El Control",
          "description": "El obelisco recuerda el camino entre Valparaíso y Casablanca y conserva una inscripción fechada en 1930. Este hito abre el circuito histórico y permite reconocer la importancia del tránsito entre el puerto y el valle.",
          "id": "c8fdc6d6-3131-532b-a94c-f2d47f3d6908",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3170602,
          "longitud": -71.4088361,
          "nombre_en": "El Control",
          "descripcion_en": "The obelisk commemorates the road between Valparaíso and Casablanca and bears an inscription dated 1930. This landmark opens the historic circuit and recalls the importance of travel between the port and the valley.",
          "referencia_geografica": "Monolito del antiguo camino, junto a Constitución y Buin.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/11596399847"
        },
        {
          "key": "plaza_bicentenario",
          "order": 2,
          "name": "Plaza Bicentenario",
          "description": "La plaza forma parte del sector histórico de calle Chacabuco. Su entorno recuerda el crecimiento del barrio obrero, cuyos sitios comenzaron a entregarse a familias de Casablanca en 1953.",
          "id": "c55c39c9-498f-54a0-9d60-77dc44987103",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3181471,
          "longitud": -71.4050377,
          "nombre_en": "Plaza Bicentenario",
          "descripcion_en": "The square belongs to the historic Chacabuco Street area. Its surroundings recall the growth of the working-class neighbourhood, where plots began to be allocated to Casablanca families in 1953.",
          "referencia_geografica": "Sector de Chacabuco y Chapito indicado en el folleto.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Cruce de Chacabuco y Chapito; referencia del sector de la plaza, sin acceso preciso confirmado.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3181471&mlon=-71.4050377#map=18/-33.3181471/-71.4050377"
        },
        {
          "key": "casa_jorge_montt",
          "order": 3,
          "name": "Casa Presidente Jorge Montt",
          "description": "Esta parada recuerda a Jorge Montt Álvarez, nacido en Casablanca y presidente de Chile entre 1891 y 1896. Su trayectoria naval y política vincula la memoria de la comuna con la historia nacional.",
          "id": "03a56ada-b600-5767-8e6c-f623e353cbb7",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3195319,
          "longitud": -71.4065159,
          "nombre_en": "Casa Presidente Jorge Montt",
          "descripcion_en": "This stop recalls Jorge Montt Álvarez, born in Casablanca and president of Chile from 1891 to 1896. His naval and political career links the town’s memory with Chilean national history.",
          "referencia_geografica": "Referencia del folleto en Chacabuco, sector Yungay.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Cruce de Chacabuco con Yungay y Roberto Loyola; referencia del sector indicado en el folleto.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3195319&mlon=-71.4065159#map=18/-33.3195319/-71.4065159"
        },
        {
          "key": "casa_alejandro_galaz",
          "order": 4,
          "name": "Casa Poeta Alejandro Galaz",
          "description": "La parada evoca a Alejandro Galaz Jiménez (1905–1938), poeta estrechamente ligado a Casablanca. Su obra transforma escenas de la infancia y del paisaje cotidiano en poesía; entre sus títulos se encuentra Romance de infancia.",
          "id": "31986bdd-b821-5eeb-af44-58ed6186c187",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.32145155,
          "longitud": -71.4076343,
          "nombre_en": "Casa Poeta Alejandro Galaz",
          "descripcion_en": "This stop recalls Alejandro Galaz Jiménez (1905–1938), a poet closely associated with Casablanca. His work turns childhood scenes and everyday landscapes into poetry; his writings include Romance de infancia.",
          "referencia_geografica": "Referencia del folleto en Chacabuco, entre Portales y Maipú.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Tramo de Chacabuco entre avenida Diego Portales y Maipú; referencia representativa, sin puerta del inmueble confirmada.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32145155&mlon=-71.4076343#map=18/-33.32145155/-71.4076343"
        },
        {
          "key": "almacen_don_lalo",
          "order": 5,
          "name": "Almacén Don Lalo",
          "description": "Este comercio de calle Chacabuco aparece en el directorio turístico de Casablanca como Tienda Don Lalo. La parada acerca el circuito a la vida comercial del centro y a sus almacenes tradicionales.",
          "id": "cb6fd8be-d278-5cab-8ef7-3869344e848c",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.321789,
          "longitud": -71.4076913,
          "nombre_en": "Almacén Don Lalo",
          "descripcion_en": "This Chacabuco Street shop appears in Casablanca’s tourism directory as Tienda Don Lalo. The stop connects the circuit with the town centre’s commercial life and traditional neighbourhood shops.",
          "referencia_geografica": "Almacén tradicional en calle Chacabuco.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/2630721529"
        },
        {
          "key": "casa_julio_montt",
          "order": 6,
          "name": "Casa Julio Montt Salamanca",
          "description": "Esta parada recuerda a Julio Montt Salamanca (1861–1882), subteniente que participó en el combate de La Concepción durante la Guerra del Pacífico. Su memoria también está presente en la plaza y en el nombre de la Primera Compañía de Bomberos.",
          "id": "55eaf218-cecf-5708-9554-ea49309a951b",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.32173425,
          "longitud": -71.4083533,
          "nombre_en": "Casa Julio Montt Salamanca",
          "descripcion_en": "This stop recalls Julio Montt Salamanca (1861–1882), a second lieutenant who fought at La Concepción during the War of the Pacific. His memory is also present in the square and in the name of the First Fire Company.",
          "referencia_geografica": "Sector de avenida Portales, entre Chacabuco y Membrillar.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Tramo de avenida Diego Portales entre Chacabuco y Membrillar; referencia del sector histórico, sin inmueble preciso confirmado.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32173425&mlon=-71.4083533#map=18/-33.32173425/-71.4083533"
        },
        {
          "key": "cooperativa_agricola",
          "order": 7,
          "name": "Cooperativa Agrícola",
          "description": "La Cooperativa Agrícola y Lechera de Casablanca fue constituida en 1944 por 22 agricultores. Su presencia en avenida Portales recuerda la actividad productiva del valle y la colaboración entre sus habitantes.",
          "id": "5615524f-c114-57ff-8435-798413a6475a",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.321371,
          "longitud": -71.4097634,
          "nombre_en": "Cooperativa Agrícola",
          "descripcion_en": "The Casablanca Agricultural and Dairy Cooperative was established in 1944 by 22 farmers. Its presence on Portales Avenue recalls the valley’s productive life and cooperation among its residents.",
          "referencia_geografica": "Cooperativa Agrícola y Lechera, avenida Diego Portales.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/2626982612"
        },
        {
          "key": "plaza_armas",
          "order": 8,
          "name": "Plaza de Armas",
          "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
          "id": "8b027a01-40a8-5418-85d1-700c9a6cc3bb",
          "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
          "imagen": "images/plaza.jpg",
          "latitud": -33.32052365,
          "longitud": -71.41010835,
          "nombre_en": "Plaza de Armas",
          "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
          "referencia_geografica": "Plaza central, entre Constitución, Portales, Maipú y Óscar Bonilla.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"
        },
        {
          "key": "bomberos",
          "order": 9,
          "name": "1.ª Compañía de Bomberos",
          "description": "La Primera Compañía Julio Montt Salamanca fue fundada el 22 de abril de 1949, tras el incendio del Cine y Teatro Lux de 1947. La parada recuerda el antiguo cuartel de calle Maipú, frente a la Plaza de Armas, y el servicio voluntario de sus integrantes.",
          "id": "68f27757-6989-5f34-97f2-759ed97c18b5",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3202179,
          "longitud": -71.409838,
          "nombre_en": "1.ª Compañía de Bomberos",
          "descripcion_en": "The Julio Montt Salamanca First Fire Company was founded on 22 April 1949, following the 1947 Cine y Teatro Lux fire. This stop recalls its former Maipú Street station, facing the main square, and its members’ voluntary service.",
          "referencia_geografica": "Sitio del antiguo cuartel de calle Maipú, frente a la Plaza de Armas.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Frente de calle Maipú junto a la Plaza de Armas, entre Constitución y Óscar Bonilla; referencia del antiguo cuartel.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3202179&mlon=-71.409838#map=18/-33.3202179/-71.409838"
        },
        {
          "key": "municipalidad",
          "order": 10,
          "name": "I. Municipalidad de Casablanca",
          "description": "El edificio municipal de avenida Constitución 111 integra el conjunto cívico que rodea la Plaza de Armas. Reconocido en el inventario de conservación histórica, permite observar la continuidad entre patrimonio arquitectónico y administración local.",
          "id": "f1dcc275-90a2-5957-9732-0adcae88b022",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3197300133,
          "longitud": -71.4105246733,
          "nombre_en": "I. Municipalidad de Casablanca",
          "descripcion_en": "The town hall at 111 Constitución Avenue forms part of the civic ensemble around the main square. Listed in the historic conservation inventory, it connects architectural heritage with local government.",
          "referencia_geografica": "Edificio consistorial de avenida Constitución 111.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/282697152"
        },
        {
          "key": "parroquia_santa_barbara",
          "order": 11,
          "name": "Parroquia Santa Bárbara",
          "description": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.",
          "id": "3f52b10f-1aeb-5c7b-bc9b-cf6cd667a93a",
          "atractivo_id": "dda20210-be8b-5063-8849-37c8960d451e",
          "imagen": "images/parroquia.jpg",
          "latitud": -33.3204394615,
          "longitud": -71.4108943538,
          "nombre_en": "Parroquia Santa Bárbara",
          "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.",
          "referencia_geografica": "Parroquia Santa Bárbara, junto a la Plaza de Armas.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/132380618"
        },
        {
          "key": "centro_cultural_museo",
          "order": 12,
          "name": "Centro Cultural y Museo",
          "description": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.",
          "id": "cbef465b-5f47-5115-b70d-34a7d2b4c337",
          "atractivo_id": "1f682273-6957-5dbf-8f87-adb8c349a333",
          "imagen": "images/centroCultural.jpg",
          "latitud": -33.3207206875,
          "longitud": -71.41119225,
          "nombre_en": "Centro Cultural y Museo",
          "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.",
          "referencia_geografica": "Centro Cultural y Museo, avenida Diego Portales 02.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/1233828224"
        }
      ],
      "duracion_estimada_minutos": 120
    },
    {
      "id": "6d4f8a88-a6d3-5567-870c-25359cfc7f6f",
      "local_id": 3,
      "nombre": "Plaza de Armas",
      "descripcion": "El recorrido concentra la visita en la Plaza de Armas y su entorno cívico. El trazado de la villa, sus monumentos y los edificios vecinos permiten conocer la formación del centro de Casablanca.",
      "nombre_en": "Main Square",
      "descripcion_en": "This visit focuses on Plaza de Armas and its civic surroundings. The town plan, monuments and neighbouring buildings introduce the development of central Casablanca.",
      "imagen": "images/plaza.jpg",
      "paradas": [
        {
          "key": "plaza_armas",
          "order": 1,
          "name": "Plaza de Armas de Casablanca",
          "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
          "id": "8878943e-7d9e-5ec0-a6ec-1db47979149a",
          "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
          "imagen": "images/plaza.jpg",
          "latitud": -33.32052365,
          "longitud": -71.41010835,
          "nombre_en": "Plaza de Armas de Casablanca",
          "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"
        }
      ],
      "duracion_estimada_minutos": 60
    }
  ]
}$catalogo$::jsonb;
    v jsonb; s jsonb; v_insertado uuid;
    v_atractivos integer := 0; v_rutas integer := 0; v_paradas integer := 0;
BEGIN
    PERFORM public.exigir_administrador(p_token);
    -- Serializa únicamente dos cargas simultáneas de esta población.
    PERFORM pg_catalog.pg_advisory_xact_lock(20261029, 1);
    FOR v IN SELECT value FROM pg_catalog.jsonb_array_elements(v_catalogo->'atractivos') LOOP
        INSERT INTO public.atractivo(id, estado, imagen_principal, ubicacion)
        VALUES ((v->>'id')::uuid, 'borrador', v->>'imagen',
            CASE WHEN v->>'latitud' IS NOT NULL THEN public.ST_SetSRID(public.ST_MakePoint(
                (v->>'longitud')::double precision, (v->>'latitud')::double precision),4326) END)
        ON CONFLICT (id) DO NOTHING RETURNING id INTO v_insertado;
        IF v_insertado IS NOT NULL THEN
            v_atractivos := v_atractivos + 1;
            INSERT INTO public.atractivo_traduccion(atractivo_id,idioma_codigo,nombre,descripcion)
            VALUES (v_insertado,'es',v->>'nombre',v->>'descripcion'),
                   (v_insertado,'en',v->>'nombre_en',v->>'descripcion_en');
        END IF;
    END LOOP;
    FOR v IN SELECT value FROM pg_catalog.jsonb_array_elements(v_catalogo->'rutas') LOOP
        INSERT INTO public.ruta(id,estado,imagen_principal,duracion_estimada_minutos)
        VALUES ((v->>'id')::uuid,'borrador',v->>'imagen',(v->>'duracion_estimada_minutos')::integer)
        ON CONFLICT (id) DO NOTHING RETURNING id INTO v_insertado;
        IF v_insertado IS NOT NULL THEN
            v_rutas := v_rutas + 1;
            INSERT INTO public.ruta_traduccion(ruta_id,idioma_codigo,nombre,descripcion)
            VALUES (v_insertado,'es',v->>'nombre',v->>'descripcion'),
                   (v_insertado,'en',v->>'nombre_en',v->>'descripcion_en');
            -- Una ruta existente conserva sus paradas, incluso si se editaron o eliminaron.
            FOR s IN SELECT value FROM pg_catalog.jsonb_array_elements(v->'paradas') LOOP
                INSERT INTO public.ruta_parada(id,ruta_id,atractivo_id,orden,imagen_principal,ubicacion)
                VALUES ((s->>'id')::uuid,(v->>'id')::uuid,(s->>'atractivo_id')::uuid,
                    (s->>'order')::integer,s->>'imagen',
                    CASE WHEN s->>'latitud' IS NOT NULL THEN public.ST_SetSRID(public.ST_MakePoint(
                        (s->>'longitud')::double precision,(s->>'latitud')::double precision),4326) END);
                INSERT INTO public.ruta_parada_traduccion(parada_id,idioma_codigo,nombre,descripcion)
                VALUES ((s->>'id')::uuid,'es',s->>'name',s->>'description'),
                       ((s->>'id')::uuid,'en',s->>'nombre_en',s->>'descripcion_en');
                v_paradas := v_paradas + 1;
            END LOOP;
        END IF;
    END LOOP;
    RETURN pg_catalog.jsonb_build_object('atractivos_creados',v_atractivos,
        'rutas_creadas',v_rutas,'paradas_creadas',v_paradas);
END;
$function$;
GRANT INSERT (id,estado,imagen_principal,ubicacion) ON public.atractivo TO casablanca_admin_owner;
GRANT INSERT (id,estado,imagen_principal,duracion_estimada_minutos) ON public.ruta TO casablanca_admin_owner;
GRANT INSERT (id,ruta_id,atractivo_id,orden,imagen_principal,ubicacion) ON public.ruta_parada TO casablanca_admin_owner;
REVOKE ALL ON FUNCTION public.admin_cargar_catalogo_inicial(text) FROM PUBLIC;
GRANT CREATE ON SCHEMA public TO casablanca_admin_owner;
ALTER FUNCTION public.admin_cargar_catalogo_inicial(text) OWNER TO casablanca_admin_owner;
REVOKE CREATE ON SCHEMA public FROM casablanca_admin_owner;
GRANT EXECUTE ON FUNCTION public.admin_cargar_catalogo_inicial(text) TO casablanca_api;
COMMIT;
