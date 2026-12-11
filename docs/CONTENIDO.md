# Cómo agregar o cambiar contenido

## Equipos (`data/equipos.json`)
Cada división tiene `nombre`, `visible` y una lista de `equipos`. Cada equipo:
```json
{"id": "boca_juniors", "nombre": "Boca Juniors", "c1": "#1d3f8f", "c2": "#f2c418", "kit": "azul_amarillo"}
```
| Campo | Para qué |
|---|---|
| `id` | identificador sin tildes ni espacios (escudo propio, títulos guardados) |
| `nombre` | lo que se muestra |
| `c1`, `c2` | colores principal y secundario: escudo genérico, camiseta de la cabeza, tribuna de "Cancha del local", HUD |
| `kit` | qué jugador dibujado usa (`assets/jugadores/<kit>.png`) |

Los colores de los clubes chicos se cargaron de memoria: conviene revisarlos.

Datos de la temporada 2026: Liga Profesional (30), Primera Nacional (36), Primera B Metro (22), Primera C (28) y Promocional Amateur (17, reemplazó a la Primera D desde 2024). El Torneo Federal A no está cargado.

## Activar u ocultar divisiones
En `data/equipos.json`, cada división tiene `"visible": true/false`. En la versión 1 solo la Liga Profesional está en `true`.
- Las ocultas no aparecen en ninguna pantalla ni en la Copa, pero sus datos quedan guardados.
- Al activarlas, la Copa Argentina pasa sola a 64 participantes (la potencia de 2 más grande que entra en los equipos visibles, con máximo 64).
- Si había un torneo guardado con equipos que dejaron de existir, se descarta al cargar.

## Jugadores dibujados (`assets/jugadores/`)
1. Hoja original: PNG con **fondo transparente**, mirando a la **derecha**, 3 filas: correr (8 cuadros), salto (7), patada (6). Puede tener sombra y destello en la patada: se borran solos.
2. Procesarla (necesita `pip install pillow numpy scipy`):
   ```
   python3 tools/procesar_jugador.py hoja.png azul_blanco
   ```
   Recorta los 21 cuadros, borra sombra y destello, los alinea por la cabeza y guarda `assets/jugadores/azul_blanco.png`.
3. Todos los equipos con `"kit": "azul_blanco"` pasan a usarlo.
4. **Jugador propio de un club** (tiene prioridad sobre el genérico): `python3 tools/procesar_jugador.py hoja.png equipos/river_plate` → `assets/jugadores/equipos/river_plate.png` (el nombre es el `id` del equipo en el JSON). Para que dos combinaciones compartan jugador (por ejemplo negro y amarillo con amarillo y negro), poné el mismo `kit` en el JSON.

Lista de lo que falta: [JUGADORES_FALTANTES.md](JUGADORES_FALTANTES.md).

## Escudos
Por defecto se dibuja un escudo genérico con los colores y las iniciales. Para usar uno propio: `assets/escudos/<id>.png` de 128×128 con fondo transparente (por ejemplo `assets/escudos/boca_juniors.png`). Los escudos oficiales son marcas de cada club: usar solo los que se tenga permiso para usar.

## Canchas
Tres modelos en `assets/cancha/` (`cancha.png`, `cancha2.png` teal, `cancha3.png` a rayas diagonales), en perspectiva baja y con fondo transparente alrededor. Cada estadio usa uno según su número. En `CANCHAS` (`partido.gd`) va, por cada imagen: la ruta, el borde de atrás del pasto y el centro del círculo central (en píxeles de la imagen) y el color del césped de alrededor. El centro del círculo queda bajo los pies de los jugadores; alrededor y adelante se rellena con ese césped. Se tiñe según el horario y el clima.

Para sumar otra cancha: borrar el fondo (si viene negro, como las que hay, el código de recorte está en el historial del repo), recortar las filas 190 a 560 si tiene el mismo tamaño que las actuales y agregar una línea en `CANCHAS`. Los estadios con fondo propio (potrero, Obelisco) siguen con cancha de tierra.

## Barro (cancha arruinada)
Cada cancha tiene su versión embarrada (`cancha_barro.png`, `cancha2_barro.png`, `cancha3_barro.png`, quinto y sexto dato de `CANCHAS`: ruta y centro del círculo). Con lluvia o tormenta aparece de a poco a medida que pasa el partido (`desgaste`: con lluvia llega a 0,6; con tormenta, a 1). El barro también frena la pelota que rueda y le baja el pique.

`assets/cancha/futuro/cancha_tierra.png`: cancha de tierra guardada para los equipos del ascenso (todavía no se usa; borde de atrás en y=52 y centro del círculo en y=176 del recorte).

## Tribunas
`assets/cancha/tribuna.png` y `tribuna2.png` (por ahora sin público). Cada estadio usa una según su número. En `TRIBUNAS` (`partido.gd`) va, por cada imagen, la ruta y el borde de arriba y de abajo del cartel largo en píxeles de la imagen: el de abajo se pega al borde de atrás de la cancha y sobre el cartel pasa la publicidad. Se escala para cubrir todo el ancho y llegar hasta arriba de la pantalla. Para sumar otra tribuna: agregar la imagen (recortada hasta el borde de abajo del cartel) y una línea en `TRIBUNAS`. Se aclara de día y se calienta al atardecer.

## Arco y pelota
- `assets/arco/red.png`: el arco completo tal cual la imagen original (es el **arco izquierdo**; el derecho se espeja). Se dibuja atrás de los jugadores.
- `assets/arco/palo.png`: la cara de adelante del arco (caños y red del costado más cercano a la cámara), mismo tamaño y posición; se dibuja adelante de los jugadores y de la pelota, así cuando la pelota entra queda detrás de esa red.
- Ubicación: el centro de la boca del arco (entre el palo cercano y el lejano, `ARCO_BOCA` en píxeles de la imagen) va en la línea de gol (`ARCO_ANCHO`, 85 px del borde) a la altura de la línea de juego. Escala `ARCO_ESCALA` = 0,17.
- Colisión: travesaño en `TRAVESANO` (168 px arriba del piso); es gol al cruzar `ARCO_ANCHO` por debajo del travesaño.
- `assets/pelota/pelota.png`: la pelota, gira por código.
- Si se borran, se dibujan por código como antes.

## Personajes (caras)
`Partida.JUGADORES`: `[id, nombre, apodo]`, con la cara en `assets/retratos/<id>.png` (de Combate Argentino). Se usan para los equipos que todavía no tienen jugador dibujado.

## Estadios
`Partida.ESTADIOS`: `{id, nombre, c1, c2, fondo}`. Con `fondo = ""` se dibuja un estadio con la tribuna en los colores `c1`/`c2`; con una imagen (`res://assets/fondos/...`) se usa de fondo y la cancha es de tierra. `local` toma los colores del equipo 1.

## Carteles de publicidad
`assets/publicidad/*.png` (la lista está en `PUBLICIDAD_IMAGENES`, `partido.gd`). Se muestran dos a la vez sobre el cartel largo de la tribuna, en orden al azar, y cada 5 s (`CARTEL_SEGUNDOS`) se funden y aparecen los siguientes. Van sobre el cartel de la tribuna, tapado con un fondo oscuro, entre los dos arcos (`CARTEL_MARGEN`), cada uno en una franja fija de 10 a 1 (`CARTEL_PROPORCION`; imagen ideal 1000×100). Si la imagen tiene una proporción parecida, llena la franja recortando parejo lo poco que sobra; si es muy distinta, entra entera con un poco de fondo oscuro. Detrás de cada arco el cartel sigue con el pedazo de otro cartel, como si continuara fuera de la pantalla. Para sumar uno: un PNG rectangular apaisado (≈14:1), sin bordes, y agregar su nombre a la lista. Si no hay imágenes, pasa la publicidad en texto.

## Marcador y logo de la transmisión
- `assets/hud/marcador.png`: el marcador vacío (2085×338). Se dibuja arriba al centro con 500 px de ancho (`MARCADOR_ANCHO`; las letras se escalan solas); encima van los escudos, nombres, goles y reloj. Las posiciones de cada hueco, en píxeles de la imagen, están en `MARC_ESCUDO`, `MARC_NOMBRE`, `MARC_GOLES`, `MARC_RELOJ` y `MARC_CENTRO_Y` (`partido.gd`). Las barras de poder van justo debajo. Si se borra la imagen, se usa el marcador simple dibujado por código.
- `assets/hud/transmision.png` y `transmision2.png`: logos de la transmisión; en cada partido sale uno al azar, arriba a la derecha (120 px de ancho). Para sumar otro, agregarlo a la lista en `_ready()` de `partido.gd`.

## Frases, publicidad y sonidos
En `partido.gd`: `FRASES_GOL` (cartel al hacer un gol), `PUBLICIDAD` (carteles que pasan) y `_armar_sonidos()` (efectos sintetizados).
