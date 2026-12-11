# Jugadores que faltan dibujar

Cada equipo usa el jugador `assets/jugadores/<kit>.png` según sus colores (campo `kit` en `data/equipos.json`, formato `principal_secundario`). Los equipos con los mismos colores comparten jugador. Mientras falte el dibujo, el equipo usa la cabeza del personaje elegido.

**Formato de la hoja original:** PNG con fondo transparente, mirando a la derecha, 3 filas: correr (8 cuadros), salto (7) y patada (6). La sombra y el destello de la patada se borran solos. Se procesa con `python3 tools/procesar_jugador.py <kit>` (ver [CONTENIDO.md](CONTENIDO.md)).

## Liga Profesional (visible en esta versión)

| Kit | Equipos |
|---|---|
| blanco_rojo | Barracas Central, Huracán, River Plate |
| blanco_azul | Gimnasia de La Plata, Vélez Sarsfield |
| azul_blanco | Independiente Rivadavia, Talleres |
| verde_amarillo | Aldosivi |
| amarillo_verde | Defensa y Justicia |
| blanco_negro | Gimnasia de Mendoza |
| granate_blanco | Lanús |
| rojo_negro | Newell's Old Boys |

## Todas las divisiones (incluye las ocultas)

| Kit | Equipos |
|---|---|
| azul_blanco | Independiente Rivadavia, Talleres, Ciudad de Bolívar, Godoy Cruz, Midland, Sportivo Italiano, UAI Urquiza, Argentino de Rosario, Juventud Unida, Puerto Nuevo, Lamadrid, Náutico Hacoaj, Everton (La Plata), Barrancas FC |
| rojo_negro | Newell's Old Boys, Colón, Defensores de Belgrano, Chacarita Juniors, Patronato |
| blanco_rojo | Barracas Central, Huracán, River Plate, Deportivo Morón |
| verde_amarillo | Aldosivi, San Miguel, Flandria |
| blanco_negro | Gimnasia de Mendoza, All Boys, Estudiantes de Caseros |
| blanco_azul | Gimnasia de La Plata, Vélez Sarsfield, Quilmes |
| rojo_azul | Deportivo Armenio, Deportivo Paraguayo |
| rojo_amarillo | Centro Español, Deportivo Español |
| amarillo_verde | Defensa y Justicia |
| granate_blanco | Lanús |
| azul_negro | Almagro |
| blanco_celeste | Gimnasia y Tiro |
| azul_celeste | Güemes (SdE) |
| rojo_celeste | Tristán Suárez |
| celeste_rojo | Arsenal de Sarandí |
| amarillo_azul | Brown de Adrogué |
| celeste_negro | Villa San Carlos |
| naranja_azul | Berazategui |
| rojo_verde | J. J. Urquiza |
| verde_rojo | Central Ballester |
| blanco_verde | Luján |
| naranja_verde | Las Mandarinas |
