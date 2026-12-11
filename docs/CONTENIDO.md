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

## Tribunas
`assets/cancha/tribuna.png` y `tribuna2.png` (por ahora sin público). Cada estadio usa una según su número. En `TRIBUNAS` (`partido.gd`) va, por cada imagen, la ruta y el borde de arriba y de abajo del cartel largo en píxeles de la imagen: el de abajo se pega al borde de atrás de la cancha y sobre el cartel pasa la publicidad. Se escala para cubrir todo el ancho y llegar hasta arriba de la pantalla. Para sumar otra tribuna: agregar la imagen (recortada hasta el borde de abajo del cartel) y una línea en `TRIBUNAS`. Se aclara de día y se calienta al atardecer.

## Arco y pelota
- `assets/arco/red.png`: el arco completo (red y caños), ya preparado como **arco izquierdo**: el palo delantero queda hacia la cancha y la red sale hacia afuera. Se dibuja atrás de los jugadores.
- `assets/arco/palo.png`: solo el palo delantero (mismo tamaño y posición), recortado de la misma imagen; se dibuja adelante de los jugadores.
- El arco derecho es el izquierdo espejado. Se ubica con el palo de atrás sobre la línea de fondo, a la altura del área chica (`ARCO_ATRAS_DESTINO`), y el pie del palo delantero `ARCO_ADELANTE` (45 px) por debajo de la línea de juego. Escala `ARCO_ESCALA` = 0,3. Medidas de la imagen en `partido.gd` (`ARCO_ATRAS_X`, `ARCO_PIE_DELANTERO`).
- La colisión: travesaño en `TRAVESANO` (168 px arriba del piso, igual que el dibujo) desde el borde hasta el palo delantero; es gol al cruzar `ARCO_ANCHO` (100 px del borde) por debajo del travesaño.
- `assets/pelota/pelota.png`: la pelota, gira por código.
- Si se borran, se dibujan por código como antes.

## Personajes (caras)
`Partida.JUGADORES`: `[id, nombre, apodo]`, con la cara en `assets/retratos/<id>.png` (de Combate Argentino). Se usan para los equipos que todavía no tienen jugador dibujado.

## Estadios
`Partida.ESTADIOS`: `{id, nombre, c1, c2, fondo}`. Con `fondo = ""` se dibuja un estadio con la tribuna en los colores `c1`/`c2`; con una imagen (`res://assets/fondos/...`) se usa de fondo y la cancha es de tierra. `local` toma los colores del equipo 1.

## Frases, publicidad y sonidos
En `partido.gd`: `FRASES_GOL` (cartel al hacer un gol), `PUBLICIDAD` (carteles que pasan) y `_armar_sonidos()` (efectos sintetizados).
