# Cómo está armado el código

Godot 4.6, GDScript, renderizador **Compatibility** (anda en web y celular). Pantalla base 1152×648, física a 120 por segundo. Casi todo se dibuja por código (`_draw`), sin escenas complejas: cada `.tscn` es un nodo raíz con su script.

## Flujo de pantallas
```
menu ──► select (vs PC / 2 jugadores: equipo → equipo rival → previa) ──► partido
  │──► select (liga: equipo) ──► torneo ◄──► partido
  │──► select (copa: equipo) ──► armar_copa ──► torneo ◄──► partido
  └──► continuar ──► torneo
```
- Antes de cambiar de escena se marca el input como manejado (`get_viewport().set_input_as_handled()`) y se usa `change_scene_to_file.call_deferred`.

## `autoload/partida.gd` (singleton `Partida`)
| Parte | Qué tiene |
|---|---|
| Selección | `modo` (`CPU`, `VERSUS`, `LIGA`, `COPA`), `equipo_j`/`equipo_r` (`Vector2i(división, índice)`), `estadio` |
| Datos | `ESTADIOS`, `sprite_de(equipo)` / `foto_de(equipo)` (jugador dibujado), `divisiones` (solo las visibles de `data/equipos.json`), `equipo(v)`, `todos_los_equipos()` |
| Ajustes | `ajustes` (clima, horario, empate, goles, poder), `preparar_ajustes()`, `empate_permitido()`, `goles_limite()`, `poder_activo()`, `equipo_al_azar()`, `aplicar_pantalla()` |
| Torneos | `torneo` (diccionario, ver abajo), `nueva_liga()`, `nueva_copa(elegidos)`, `mi_partido()`, `registrar_mi_resultado()`, `simular_fecha()`, `posiciones()`, `puntos()`, `ronda_nombre()`, `EQUIPOS_COPA` |
| Títulos | `titulos` (cuenta por club) y `vitrina` (cada título: `tipo`, `torneo`, `equipo`, `nombre`, `c1`, `c2`, `fecha`); los guardados viejos se pasan a `vitrina` al cargar |
| Guardado | `guardar()`, `cargar()` en `user://futbol_argentino.cfg` |

Estructura de `torneo`:
```
tipo: "liga" | "copa"      nombre       equipos: Array[Vector2i]     mio: índice de mi equipo
liga:  fixture (fechas de [a, b])   fecha   tabla (pj, pg, pe, pp, gf, gc por equipo)
copa:  cruces ([a, b] de la ronda)  ronda   eliminado
resultados: [a, b, goles_a, goles_b] de la última fecha     campeon: -1 o índice
```
`_cerrar_fecha()` mete el resultado del jugador, simula el resto, actualiza la tabla o arma los cruces siguientes, y prepara el próximo rival (`equipo_r` y estadio: de local juega en "Cancha del local").

## `scenes/partido/partido.gd`
| Sección | Qué hace |
|---|---|
| arranque | carga ajustes, clima, estadio, jugadores (con su `sprite` según el kit del equipo), cambia la camiseta del visitante si se parece, sonidos |
| bucle (`_physics_process`) | estados `previa` → `juego` → `gol` → … → `fin` (+ `pausa`); reloj, tiempo extra, gol de oro, gol límite |
| jugadores | movimiento, salto, patada, poder, límites y arcos, choque entre jugadores, posición del botín (`_botin`) |
| pelota | subpasos, bordes, travesaños, choque con cabeza y botín, patada, remate de fuego, `_revisar_gol` |
| controles | teclado (`is_physical_key_pressed`), joysticks 0 y 1, botones táctiles |
| IA | `_ia()`: objetivo, salto, patada y poder según la dificultad |
| fin, pausa y carteles | `_terminar()` (registra el resultado en torneos y arma los botones), `_pausar()` |
| sonido | efectos sintetizados al arrancar (`AudioStreamWAV`), sin archivos |
| dibujo | estadio (tribuna, publicidad, cielo según horario), arcos (imagen o código), jugadores (sprite o cabeza+botín), pelota (imagen o código), HUD, clima, táctil |
| hinchada | `_armar_hinchas()` reparte los hinchas (morocho o pelado, papel y variante de ropa) y `_hornear_hinchada()` tiñe las tiras con los colores del local y pinta una imagen por fila, momento (normal, festejo, bronca) y compás; cada cuadro dibuja solo una imagen por fila (~6). Dibujar los hinchas uno por uno bajaba el partido a ~12 FPS en una placa floja (GT 710); así anda a ~140. Tarda unos 0,3 s al cargar el partido. |

Parámetros de prueba (después de `--`): `--demo` (CPU contra CPU), `--clima=0..4`, `--horario=0..2`.
```
godot --path . res://scenes/partido/partido.tscn -- --demo --clima=4 --horario=0
```

### Jugador dibujado
`Partida.sprite_de(equipo)` busca `assets/jugadores/equipos/<id>.png`, después `assets/jugadores/<kit>.png` y, si ese kit no está dibujado, el genérico de colores más parecidos (`KITS`). Formato: tira de 21 cuadros de 150×150, cabeza centrada en (75, 52,5). `_cuadro(j)` elige el cuadro:
| Cuadros | Uso |
|---|---|
| 0 | quieto |
| 1–6 | correr (avanza con la distancia recorrida) |
| 10, 11, 12 | en el aire: subiendo, arriba, cayendo |
| 11 | festejo (el que hizo el gol) |
| 16–19 | patada |

Se espeja según `mira`: hacia donde corre el jugador; al patear y en cada saque vuelve a mirar al arco rival. Mareado: el cuadro quieto tambaleando con estrellitas.

## Otras escenas
| Archivo | Qué hace |
|---|---|
| `scenes/menu/menu.gd` | menú con teclado, mouse y dedo; "Continuar" si hay torneo en curso; submenú de opciones y cartel de controles |
| `scenes/select/select.gd` | pasos según el modo; usa `GrillaEquipos` para los equipos, botón al azar (R) y la previa con estadio, clima y reglas |
| `scenes/torneo/torneo.gd` | tabla de posiciones o cruces, próximo partido y últimos resultados; dibuja en un `Control` hijo (`lienzo`) para quedar arriba del fondo |
| `scenes/vitrina/vitrina.gd` | trofeos ganados en estantes de 7 × 2 por página, con el equipo usado y la fecha |
| `scenes/torneo/armar_copa.gd` | marcar participantes: de a uno, división entera, al azar, limpiar |
| `scenes/ui/estilo.gd` | `Estilo`: paneles, botones, cintas, logo, colores (de Combate Argentino) |
| `scenes/ui/escudo.gd` | `Escudo`: escudo genérico (colores + iniciales) o `assets/escudos/<id>.png` |
| `scenes/ui/grilla_equipos.gd` | `GrillaEquipos`: equipos de una división con pestañas ◀ ▶ |

## Pruebas
- `godot --headless --path . -s tools/prueba_torneos.gd`: simula una liga completa por división visible y una copa entera.
- `godot --headless --path . res://scenes/partido/partido.tscn --fixed-fps 120 --quit-after 9000 -- --demo`: partido entero CPU contra CPU.

## Menús: teclado, mouse y dedo
Todo se puede hacer con teclado (flechas, Enter, Esc), con mouse o tocando. Cada pantalla muestra abajo la barra de ayuda con las teclas.
- Selección: ↑ desde la primera fila de la grilla va a AL AZAR.
- Armar la Copa: ↓ desde la última fila pasa a los botones de abajo (◀ ▶ y Enter); al completar los 16 el foco salta a EMPEZAR.
- Pausa y fin del partido: ◀ ▶ y Enter.
- Vitrina: en el celular, tocar a los costados de "PÁGINA X DE Y" cambia de página.
- Celular: el botón "atrás" de Android equivale a Esc (`Partida._notification`, con `quit_on_go_back` apagado).

## Pantallas más altas que 16:9
El proyecto se diseñó en 1152×648, pero usa stretch `expand` y la ventana arranca en 1152×820. Si sobra alto:
- **Partido:** `extra` (`partido.gd`) es el alto que sobra. Todo lo del juego (cancha, arcos, jugadores, pelota, tribuna) se dibuja corrido `extra` hacia abajo con `desplazo`, así que arriba se ve más tribuna y cielo. El marcador queda arriba, los botones táctiles abajo (y sus toques se corrigen en `_input`), y los carteles de gol, pausa y fin quedan centrados. El techo donde rebota la pelota es el borde de arriba de la ventana (`BR - extra`), no el del área de 648.
- **Menús y demás pantallas:** `Partida._centrar_pantalla()` corre el lienzo para centrar lo armado en 1152×648, con franjas oscuras (el color de fondo del proyecto) arriba y abajo.
- En una pantalla 16:9 (o en pantalla completa en un monitor 16:9) `extra` es 0 y todo se ve como antes.
