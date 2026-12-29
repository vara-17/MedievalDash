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
## Siguiente
- Anuncios reales: crear la app y el bloque de anuncios con recompensa en AdMob, poner sus identificadores en data/ads.json ("android") y crear allí el mensaje de consentimiento. Falta también un botón para cambiar ese consentimiento, que Google pide en Europa
- Tienda: comprar energía y lo que se decida
- Probar a mano la dificultad de los niveles y las 3 zonas nuevas en el móvil
- Posada: niveles con grupos de 2 y camas dobles
- Más variedad de clientes (humano, enano, elfo) y 2 frames de animación
- Propinas por rapidez
## Bugs conocidos
- Ninguno
