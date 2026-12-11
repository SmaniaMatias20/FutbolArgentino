# Jugabilidad

Todos los números están en `scenes/partido/partido.gd` (constantes al principio) y `autoload/partida.gd`.

## Cancha
- Pantalla base 1152×648. Piso (`SUELO`) en y = 510: los jugadores y los arcos están sobre la línea media de la cancha y el pasto sigue hacia adelante.
- Arcos: 120 px de profundidad (`ARCO_ANCHO`), más metidos en la cancha, travesaño 192 px por encima del piso (`TRAVESANO`). Es gol cuando la pelota cruza entera la línea del palo por debajo del travesaño.
- El travesaño es un segmento sólido desde el fondo de la red hasta el palo: la pelota rebota en él y no se puede entrar al arco por arriba.

## Jugadores
| Valor | Número |
|---|---|
| Radio de la cabeza (colisión) | 40 |
| Velocidad al caminar | 340 px/s |
| Salto | 760 px/s hacia arriba, gravedad 1900 |
| Patada | dura 0,22 s; fuerza 980 |
| Botín (colisión) | radio 15, gira hacia adelante y arriba al patear |

- Si la pelota está alta, la patada sale más plana; si está baja, sale más elevada.
- **Cabezazo:** si el jugador sube y la toca con la cabeza, suma impulso hacia el arco rival.
- Un jugador puede pararse sobre la cabeza del otro.
- Bajo el travesaño la cabeza choca; por arriba no se puede meter dentro del arco.

## Pelota
- Radio 17, gravedad 1050 (flota un poco más que los jugadores), velocidad máxima 1500.
- Pica con un rebote de 0,68 y frena 10 % por pique (cambia con el clima).
- Física en subpasos para que a mucha velocidad no atraviese nada.

## Remate de fuego (poder)
- La barra se llena 7 % por segundo y 6 % por cada toque.
- Llena: tecla de poder → el botín brilla y la próxima patada que conecta es un remate recto al arco a 1350 px/s, sin gravedad, hasta que pica, rebota o entra.
- El rival que la toca queda **mareado** 1,3 s (sin control, con estrellitas).
- Se puede desactivar en los ajustes del amistoso.

## Tiempo y empates
| Competencia | Empate | Si terminan iguales |
|---|---|---|
| Liga | vale (1 punto) | termina |
| Amistoso / partido rápido | vale por defecto | termina, o tiempo extra si se eligió "Empate: NO" |
| Copa Argentina | no existe | **tiempo extra** 30 s (`Partida.TIEMPO_EXTRA`) y después **gol de oro** |

- Duración: 60, 90 o 120 s (menú o ajustes). El reloj se pone rojo en los últimos 10 s y muestra "+" en el tiempo extra y "ORO" en el gol de oro.
- **Gol límite** (amistosos): sin límite, o gana el primero en llegar a 3, 5, 7 o 10.

## Clima y horario
| Clima | Efecto |
|---|---|
| Despejado | normal |
| Lluvia | la pelota patina (frena poco), pica menos; los botines resbalan (aceleran más lento) |
| Nieve | la pelota pica mucho menos y se frena; se corre un 18 % más lento |
| Viento | empuja la pelota en el aire, con ráfagas que cambian de lado (indicador debajo del marcador) |
| Tormenta | lluvia + viento + relámpagos |

- Horario: noche (luces encendidas), día (cielo celeste y sol) o atardecer.
- En los amistosos se eligen (o "al azar"). En la liga y la copa salen al azar, casi siempre despejado.

## IA
- Piensa cada 0,06–0,32 s según la dificultad (más difícil = más seguido y con más anticipación).
- Se ubica detrás de la pelota respecto del arco que ataca; si la pelota quedó entre él y su arco, vuelve; si el rival ataca cerca de su arco, cubre.
- Salta cuando la pelota viene alta y cerca, patea cuando la tiene adelante, salta para tapar remates de fuego y usa el poder cuando tiene la pelota a tiro.
- En las dificultades bajas comete errores (se queda quieto, se ubica mal).
- Dificultad: Fácil 0,2 · Normal 0,5 · Difícil 0,8 · Crack 1,0. En la liga sube un poco con cada fecha; en la copa, con cada ronda y si el rival es de una división más alta.

## Liga
- Todos contra todos a una rueda (método del círculo). Con número impar de equipos, uno queda libre cada fecha.
- Victoria 3 puntos, empate 1. Orden: puntos, diferencia de gol, goles a favor.
- Los partidos que no juega el jugador se simulan: goles con distribución de Poisson según la "fuerza" del equipo (división más alta = más fuerte, más algo de azar).
- El que termina primero es campeón y suma un título.

## Copa Argentina
- Participantes elegidos por el jugador (su equipo siempre está). Cantidad: 64, o la potencia de 2 más grande que entra en los equipos visibles (16 en la versión 1 con solo la Liga Profesional).
- Cruces al azar; eliminación directa hasta la final. Los empates simulados se definen por sorteo (alargue simulado).
- Si el jugador queda eliminado puede ver cómo sigue (simula hasta el campeón).

## Guardado
`user://futbol_argentino.cfg`: opciones, ajustes del partido, títulos ganados por equipo y el torneo en curso.
