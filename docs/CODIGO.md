# Cómo está armado el código

Godot 4.6, GDScript, renderizador **Compatibility** (anda en web y celular). Pantalla base 1152×648, física a 120 por segundo. Casi todo se dibuja por código (`_draw`), sin escenas complejas: cada `.tscn` es un nodo raíz con su script.

## Flujo de pantallas
```
menu ──► (partido rápido) ─────────────────────────────► partido
  │──► select (amistoso: personaje → equipo → rival → equipo rival → cancha → ajustes) ──► partido
  │──► select (liga: personaje → equipo) ──► torneo ◄──► partido
  │──► select (copa: personaje → equipo) ──► armar_copa ──► torneo ◄──► partido
  └──► continuar ──► torneo
```
- Antes de cambiar de escena se marca el input como manejado (`get_viewport().set_input_as_handled()`) y se usa `change_scene_to_file.call_deferred`.

## `autoload/partida.gd` (singleton `Partida`)
| Parte | Qué tiene |
|---|---|
| Selección | `modo` (`CPU`, `VERSUS`, `LIGA`, `COPA`), `jugador`/`rival` (personajes), `equipo_j`/`equipo_r` (`Vector2i(división, índice)`), `estadio` |
| Datos | `JUGADORES` (30 personajes), `ESTADIOS`, `divisiones` (solo las visibles de `data/equipos.json`), `equipo(v)`, `todos_los_equipos()` |
| Ajustes | `ajustes` (clima, horario, empate, goles, poder), `preparar_ajustes()`, `empate_permitido()`, `goles_limite()`, `poder_activo()`, `partido_rapido()` |
| Torneos | `torneo` (diccionario, ver abajo), `nueva_liga()`, `nueva_copa(elegidos)`, `mi_partido()`, `registrar_mi_resultado()`, `simular_fecha()`, `posiciones()`, `puntos()`, `ronda_nombre()`, `EQUIPOS_COPA` |
| Guardado | `guardar()`, `cargar()` en `user://futbol_argentino.cfg` |

Estructura de `torneo`:
```
tipo: "liga" | "copa"      nombre       equipos: Array[Vector2i]     mio: índice de mi equipo
liga:  fixture (fechas de [a, b])   fecha   tabla (pj, pg, pe, pp, gf, gc por equipo)
copa:  cruces ([a, b] de la ronda)  ronda   eliminado
resultados: [a, b, goles_a, goles_b] de la última fecha     campeon: -1 o índice
```
`_cerrar_fecha()` mete el resultado del jugador, simula el resto, actualiza la tabla o arma los cruces siguientes, y prepara el próximo rival (`equipo_r`, personaje y estadio: de local juega en "Cancha del local").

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

Parámetros de prueba (después de `--`): `--demo` (CPU contra CPU), `--clima=0..4`, `--horario=0..2`.
```
godot --path . res://scenes/partido/partido.tscn -- --demo --clima=4 --horario=0
```

### Jugador dibujado
`_cargar_sprite(equipo)` busca `assets/jugadores/equipos/<id>.png` y, si no está, `assets/jugadores/<kit>.png`. Formato: tira de 21 cuadros de 150×150, cabeza centrada en (75, 52,5). `_cuadro(j)` elige el cuadro:
| Cuadros | Uso |
|---|---|
| 0 | quieto |
| 1–6 | correr (avanza con la distancia recorrida) |
| 10, 11, 12 | en el aire: subiendo, arriba, cayendo |
| 11 | festejo (el que hizo el gol) |
| 16–19 | patada |

Se espeja para el jugador de la derecha. Mareado: el cuadro quieto tambaleando con estrellitas.

## Otras escenas
| Archivo | Qué hace |
|---|---|
| `scenes/menu/menu.gd` | menú con teclado, mouse y dedo; muestra "Continuar" si hay torneo en curso |
| `scenes/select/select.gd` | pasos según el modo; usa `GrillaEquipos` para los equipos y un panel de ajustes |
| `scenes/torneo/torneo.gd` | tabla de posiciones o cruces, próximo partido y últimos resultados; dibuja en un `Control` hijo (`lienzo`) para quedar arriba del fondo |
| `scenes/torneo/armar_copa.gd` | marcar participantes: de a uno, división entera, al azar, limpiar |
| `scenes/ui/estilo.gd` | `Estilo`: paneles, botones, cintas, logo, colores (de Combate Argentino) |
| `scenes/ui/escudo.gd` | `Escudo`: escudo genérico (colores + iniciales) o `assets/escudos/<id>.png` |
| `scenes/ui/grilla_equipos.gd` | `GrillaEquipos`: equipos de una división con pestañas ◀ ▶ |

## Pruebas
- `godot --headless --path . -s tools/prueba_torneos.gd`: simula una liga completa por división visible y una copa entera.
- `godot --headless --path . res://scenes/partido/partido.tscn --fixed-fps 120 --quit-after 9000 -- --demo`: partido entero CPU contra CPU.
