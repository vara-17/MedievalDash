# Estado
## Hecho
- Godot 4.7.2 exportando a Samsung
- Repositorio en GitHub (vara-17/MedievalDash)
- Ambientación: edad media (tabernas, armerías...)
- Cola de espera, elegir mesa, camarero, barra con cola, niveles en JSON, menú y progreso local
- Sprites en texto 16x16 (x2): tabernero, cliente, mesa, jarra, casa, árbol, espada, escudo, casco, yunque, herrero, suelo de piedra
- Pantallas: inicio (login) > mapa de escenarios > niveles del escenario > nivel > resultado
- Fuente pixel art Pixelify Sans
- Pausa en el nivel, botón atrás de Android y pausa al pasar a segundo plano
- Interfaz de madera y pergamino (UiDraw): marcador con monedas, barra hacia las estrellas y reloj; estrellas, candado, puerta, barra y barril con sprite
- Código ordenado por carpetas (core, online, art, ui, screens, levels); taberna y armería sobre una base común (ServiceLevel, ServiceCustomer, Spot, Staff)
- Escenarios en data/venues.json: taberna, armería, posada, enfermería, panadería, establo y alquimista, con 15 niveles cada uno de fácil a extremo; progreso guardado por escenario
- Desbloqueo por estrellas totales (data/unlocks.json): niveles 1-10 progresivos y 11-15 para quien consigue casi todas
- Energía para jugar niveles (tope 10, 1 punto cada 5 minutos) y anuncios con recompensa (+2, 5 al día)
- Icono de la app: tabernero con jarra, con capas para Android (también con tema) y versión para Google Play
- Música por zona y efectos de sonido, creados por tools/generate_audio.gd; se quitan por separado en el mapa y en la pausa
- Guía de cada zona la primera vez que se juega en ella, y con el botón "Ayuda" de la lista de niveles
- Juego centrado en pantallas alargadas, con el decorado llenando los lados
- Elfos y enanos entre los clientes, colores de pelo y animación al andar de clientes y trabajadores
- Posada: grupos de 2 y camas dobles desde el nivel 4
## Siguiente
- Anuncios reales: crear la app y el bloque de anuncios con recompensa en AdMob, poner sus identificadores en data/ads.json ("android") y crear allí el mensaje de consentimiento. Falta también un botón para cambiar ese consentimiento, que Google pide en Europa
- Tienda: comprar energía y lo que se decida
- Probar a mano en el móvil la dificultad de los niveles, las 3 zonas nuevas y el volumen de la música y los efectos
- Propinas por rapidez
## Bugs conocidos
- Ninguno
