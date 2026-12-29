# Diseño
## Acciones en cola (como Diner Dash)
Cada toque añade una acción a una cola FIFO (máximo 6), con un marcador numerado en el suelo.
Solo responden los sitios con acción: clientes, mesas/camas/mostradores/camillas/cuadras (también vacíos: el personaje va
allí y no hace nada) y puestos (barra, estantes, yunque, mostrador, hornos, calderos). Tocar el suelo no hace nada.
Al llegar a cada punto, si hay algo que hacer y se puede, lo hace; si no, pasa a la siguiente.
Si un cliente se va, se quitan las acciones que eran para él.
El botón "Cancelar" del marcador borra todas las acciones pendientes (y la selección de cliente): el personaje se
queda donde está y el siguiente toque vuelve a ser la acción 1. Lo que ya está haciendo en el sitio (hacer una cama) lo termina.
## Taberna: ciclo de un cliente
Llega > espera sitio > se sienta > pide > espera plato > come > paga > se va
## Armería: ciclo de un cliente
Llega > espera sitio > va al mostrador > pide comprar o reparar un objeto
- Comprar: el herrero coge el objeto del estante y se lo da > paga y se va
- Reparar: el herrero recoge el objeto roto > lo lleva al yunque > lo recoge arreglado > se lo devuelve > paga y se va
Precios de compra y reparación por objeto en data/venues.json
- El herrero lleva un objeto cada vez. Si necesita las manos libres (recoger un objeto roto o un arreglo) y lleva uno nuevo del estante, lo devuelve solo; el de un cliente no lo suelta
- Ir al yunque con un objeto nuevo del estante lo desecha siempre
## Posada: ciclo de un huésped
Llega > espera cama > se acuesta > duerme ("sleep_time", sin perder paciencia) > se despierta y deja la cama deshecha > paga y se va > el posadero hace la cama ("make_time", se queda quieto con una barra)
- Una cama deshecha no admite a nadie hasta que se hace
- Tocar una cama encola "cobrar si está despierto; si no hay nadie y está deshecha, hacerla" (dos toques seguidos = cobrar y hacer)
- Precio por persona: "price" del escenario
- Grupos: cada cliente puede traer "party" (1 o 2 personas) y cada cama tiene capacidad ("beds": [1, 2, ...]; 1 individual, 2 doble). Un grupo cabe en una cama de su capacidad o mayor y paga por persona.
  Una persona sola también puede ir a una doble, pero entonces no queda para los grupos
- Los niveles 1-3 son individuales. Los grupos empiezan en el nivel 4, con una cama doble, y llegan a ser la mitad de los clientes, con tres dobles
- Con un grupo elegido, tocar una cama individual lista suena a "no se puede" y el grupo sigue elegido
## Enfermería: cola con mostrador
La cola acaba en un mostrador y solo se atiende al primero (el que está en el mostrador); los demás esperan.
Al llegar al mostrador su paciencia pasa a "desk_patience".
- Comprar: la curandera coge la medicina del estante y la entrega en el mostrador > paga ("buy") y se va
- Curarse ("treat": true): se le lleva a una camilla libre > tumbado espera su medicina ("stretcher_patience") > se le da > se recupera ("recover_time", sin perder paciencia) > se levanta > paga ("treat") y se va
- Si el del mostrador viene a curarse y no hay camilla libre, bloquea la cola
- La curandera lleva una medicina cada vez; al coger otra deja la que llevaba
- Los estantes son las medicinas que pide algún cliente del nivel
## Panadería: ciclo de un cliente
Llega > espera sitio > va al mostrador > pide pan, empanada o tarta > se lo dan > paga ("price") y se va
- El panadero coge masa del estante, la mete en un horno vacío ("bake_time") y la saca hecha
- Lo horneado aguanta "burn_time" (la barra del horno se vacía); si se quema hay que limpiar el horno ("clean_time", se queda quieto)
- Con masa en las manos y el horno listo, hace el cambio: saca lo hecho y mete la masa
- Lo horneado no es de nadie en concreto: se puede adelantar trabajo. Al coger masa se tira lo que se llevara
## Establo: ciclo de un viajero
Llega > espera sitio > deja su caballo en una cuadra > el caballo pide de 1 a 3 cuidados en orden ("needs") > paga la suma y se va
- Cuidados: agua, heno y cepillo, cada uno en su estante. El bocadillo muestra el que toca y, en pequeño, los siguientes
- Mientras come, bebe o le cepillan ("time") no se pierde paciencia. Comer y beber lo hace solo; para cepillarlo, el mozo se queda con él ("work")
## Alquimista: ciclo de un cliente
Llega > espera sitio > va al mostrador > pide una poción > se la dan > paga ("price") y se va
- Cada poción sale de mezclar 2 ingredientes en un caldero ("recipes"; el orden da igual). El bocadillo muestra la poción y sus ingredientes
- El alquimista lleva hasta 2 ingredientes a la vez (con un tercero suelta el primero) o una poción
- Al echar el segundo ingrediente hierve ("brew_time"). Lo listo no se estropea. Una mezcla sin receta sale mal y hay que vaciar el caldero ("clean_time")
## Personajes
- Clientes: humanos, elfos y enanos, con varios colores de pelo. Es solo el aspecto: todos piden, esperan y pagan igual
- Cada zona tiene su mezcla, que se repite en orden (data/folk.json): más enanos en la armería, más elfos en el alquimista... Un nivel trae siempre a la misma gente
- Los dos de un grupo llevan la ropa del mismo color
- Al andar, clientes y trabajadores alternan los pies con un saltito. Los pasos salen del sprite quieto (nombre + "_step1" o "_step2"), así que un personaje nuevo no necesita más dibujos
## Niveles fijos
Cada nivel tiene su lista de clientes en data/venues.json ("customers"): cuándo llega cada uno ("at", segundos)
y qué pide ("item", "needs"; "repair" o "treat" si es reparación o cura; "party" si es un grupo). Siempre salen igual, en el mismo orden.
Si la cola está llena, el siguiente espera en la puerta. El nivel acaba al irse el último cliente o al agotarse el tiempo.
Los estantes de la armería son los objetos que algún cliente viene a comprar.
## Dificultad de los niveles
15 niveles por zona: 1-5 fáciles, 6-8 normales, 9-11 difíciles y 12-15 extremos ("difficulty" en cada nivel).
Jugando perfecto (bot sin tiempo de reacción) debe sobrar este tiempo, y el nivel durar:

| Dificultad | Sobra | Duración |
|---|---|---|
| easy (Fácil) | 25% | 1-2 min |
| medium (Normal) | 15% | 1-3 min |
| hard (Difícil) | 10% | 2-4 min |
| extreme (Extremo) | 5% | 3-5 min |

Estrellas sobre las monedas posibles: 1 = 40%, 2 = 65%, 3 = 85% (fácil), 88% (normal), 92% (difícil), 95% (extremo).
Paciencia más baja y llegadas más seguidas cuanto más difícil; los niveles difíciles usan más sitios (4 mesas, 4 mostradores...).
Los fáciles también deben dar 3 estrellas al jugador lento (0,9 s de reacción).
- tools/generate_levels.gd crea los niveles a partir de los parámetros de tools/level_specs.json (nombre, sitios, paciencia, qué se pide...)
  y calcula solo clientes, tiempo y estrellas. Los niveles 1-3 de taberna, armería, posada y enfermería son anteriores y no los toca ("keep")
- tools/balance_levels.gd mide los niveles con el jugador perfecto y el lento
## Pausa y botón atrás
- En el nivel, el botón "Pausa" congela todo (tiempo, clientes, personaje) y abre Continuar / Repetir / Salir
- Botón atrás de Android (Escape en el ordenador): pantalla anterior; en el nivel abre la pausa y en la pausa sigue; en el inicio y el mapa sale del juego
- Si la app pasa a segundo plano (llamada, botón de inicio, pantalla apagada) el nivel se pausa y el sonido se calla
## Pantallas alargadas
- El juego se dibuja siempre en un área de 640x360, centrada en la pantalla. Lo que sobra a los lados (o arriba y abajo en pantallas más cuadradas, como una tableta) se rellena con el decorado:
  más prado en el mapa, más pared y suelo en el inicio y la lista de niveles, y las paredes laterales del local dentro del nivel
## Guía de cada zona
- La primera vez que se juega en una zona sale un cartel con 4 o 5 pasos (dibujo y frase) y el nivel espera parado hasta tocar "¡A jugar!"
- Se puede volver a ver con el botón "Ayuda" de la lista de niveles. El botón atrás también lo cierra
- Textos en data/guides.json. Las guías ya vistas se guardan en el dispositivo (user://settings.json), no en la cuenta
## Música y sonido
- Una canción por zona y otra para el inicio y el mapa; se repiten sin corte. En la pausa y el resultado suena la de la zona, más baja
- Efectos: elegir y sentar a un cliente, apuntar una acción, coger, servir, plato o arreglo listo, llamada de quien vuelve a necesitar atención, cobrar,
  cliente que se va enfadado, comida quemada o mezcla estropeada, últimos 10 segundos, estrellas, ganar y perder
- Botones para quitar la música y los efectos, por separado, en el mapa y en la pausa. Se guardan en el dispositivo
- Volúmenes en data/audio.json. Los sonidos los crea tools/generate_audio.gd a partir de texto (melodías propias en tools/music_scores.json);
  para cambiar uno se edita y se vuelve a crear con --only=nombre
## Desbloqueo de niveles y zonas
Cuentan las estrellas de todas las zonas juntas (7 zonas x 15 niveles x 3 = 315). Reglas en data/unlocks.json.
Además, para abrir un nivel hay que tener al menos 1 estrella en el anterior de su zona. Un nivel ya superado nunca se vuelve a cerrar.
- Niveles 1-10: un porcentaje de las estrellas que dan los niveles 1-10 anteriores (los de las zonas anteriores y los de la propia zona),
  redondeado hacia abajo: 70% del 1 al 6, 80% del 7 al 9 y 90% el 10. Una zona se abre a la vez que su nivel 1: 0, 21, 42, 63, 84, 105 y 126 estrellas
- Niveles 11-15: 200 estrellas el nivel 11 de la primera zona, 10 más por zona y 2 más por nivel (de 200 a 268).
  Los niveles 1-10 de todas las zonas suman 210, así que los primeros piden el 95% de lo que se puede tener, y los últimos el 86%

Los niveles cerrados muestran las estrellas que piden, o un candado si ya se tienen y falta superar el nivel anterior.
Al terminar un nivel, si para el siguiente faltan estrellas, el resultado dice cuántas.
## Energía
Cantidades en data/energy.json. Se guarda en el dispositivo (user://energy.json), no en la cuenta.
- Empezar un nivel gasta 1, también al repetirlo (desde la pausa o el resultado). Tope de 10; se empieza con 10
- Se recarga 1 punto cada 5 minutos, también con el juego cerrado. La cuenta empieza al bajar del tope
- El mapa y los niveles muestran la energía y lo que falta para el siguiente punto; al tocarla se abre el panel de energía
- Sin energía no se puede jugar: sale el panel con el aviso "¡Sin energía!" y, en cuanto hay un punto, el botón "Jugar" empieza el nivel que se quería.
  Si pasa al repetir desde la pausa, la partida en pausa no se pierde
- Anuncio con recompensa: +2 puntos (sin pasar del tope), 5 al día como mucho; el día cambia a medianoche del móvil. Con la energía llena no se ofrece
- Usa el reloj del móvil: adelantarlo recarga energía. Evitarlo pide un servidor
## Anuncios
AdMob, solo en Android, con un plugin propio (plugins/rewarded_ads_android). Identificadores en data/ads.json.
- Las versiones de depuración usan siempre los anuncios de prueba de Google; en el ordenador se simula uno de 3 segundos
- La versión final usa los identificadores de "android". Mientras estén vacíos no hay anuncios (el panel lo dice)
- Antes del primer anuncio real se pide el consentimiento de privacidad donde es obligatorio (mensaje que se crea en AdMob)
## Pendiente de definir
- Tienda: comprar energía y qué más vender
- Paciencia, precios, tiempos, propinas, combos
- Objetivos de nivel y progresión
