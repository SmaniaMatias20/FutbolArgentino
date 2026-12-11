# Jugabilidad

Todos los números están en `scenes/partido/partido.gd` (constantes al principio) y `autoload/partida.gd`.

## Cancha
- Pantalla base 1152×648. Piso (`SUELO`) en y = 510: los jugadores y los arcos están sobre la línea media de la cancha y el pasto sigue hacia adelante.
- Arcos: línea de gol a 85 px del borde (`ARCO_ANCHO`), travesaño 168 px arriba del piso (`TRAVESANO`). Es gol cuando la pelota cruza entera la línea por debajo del travesaño.
- El travesaño es un segmento sólido desde el fondo de la red hasta el palo: la pelota rebota en él y no se puede entrar al arco por arriba.

## Jugadores
| Valor | Número |
|---|---|
| Radio de la cabeza (colisión) | 40 |
| Velocidad al caminar | 340 px/s |
| Salto | 760 px/s hacia arriba, gravedad 1900 |
| Patada | dura 0,22 s; fuerza 690 |
| Cuerpo (colisión) | círculo de radio 24 entre la cabeza y los botines: frena las pelotas que vienen rodando |
| Botín (colisión) | radio 15, gira hacia adelante y arriba al patear |

- Si la pelota está alta, la patada sale más plana; si está baja, sale más elevada.
- **Cabezazo:** si el jugador sube y la toca con la cabeza, suma impulso hacia el arco rival.
- Un jugador puede pararse sobre la cabeza del otro.
- Bajo el travesaño la cabeza choca; por arriba no se puede meter dentro del arco.

## Pelota
- Radio 17, gravedad 1150, velocidad máxima 1500. El aire la frena (`ROCE_AIRE`, 0,6 por segundo en horizontal).
- Pica con un rebote de 0,68 y frena 10 % por pique (cambia con el clima).
- Física en subpasos para que a mucha velocidad no atraviese nada.

## Remate de fuego (poder)
- La barra se llena 7 % por segundo y 6 % por cada toque.
- Llena: tecla de poder → el botín brilla y la próxima patada que conecta es un remate recto al arco a 1150 px/s, sin gravedad, hasta que pica, rebota o entra.
- El rival que la toca queda **mareado** 1,3 s (sin control, con estrellitas).
- Se puede desactivar en los ajustes del amistoso.

## Localía (siempre activa)
El local tiene la hinchada a favor. Quién es local: en la liga y la copa, el que figura primero en el fixture/cruce, y se juega siempre en **su estadio**; en los partidos sueltos, el dueño del estadio elegido si es uno de los dos equipos y, si no, el jugador 1. En el marcador dice "LOCAL" debajo de su escudo.

La **hinchada es toda del local** (como en el fútbol argentino, sin público visitante): llena la tribuna con sus colores, banderas, bombos y trapos. Festeja los goles de su equipo y, si el gol es del visitante, se enoja o se agarra la cabeza.

**Cuánta gente va** depende del local (`Partida.asistencia()`): Boca y River llenan la cancha (100 %), los grandes y los clubes del interior con mucha gente andan entre 75 y 90 %, y los más chicos bajan hasta 35 %. En la liga suma estar arriba en la tabla (hasta +30 % el puntero) y resta estar abajo (hasta −25 % el último); pesa de a poco y cuenta del todo desde la fecha 5. En la copa cada ronda suma 10 % y la final se juega a cancha llena. Va del 20 al 100 %. Con menos gente quedan huecos en la tribuna (más en los costados) y hay menos tirantes (las tiras largas con los colores del club que cuelgan en el centro de la tribuna, abiertas en abanico: 7 con mucha gente, 5 o 3 con menos). El porcentaje aparece en el cartel de "¡A JUGAR!" y en la pantalla del torneo, junto al estadio. La convocatoria de cada club está en `CONVOCATORIA` (`autoload/partida.gd`).

**Bengalas:** de a ratos (cada 10 a 28 segundos con la cancha llena, más espaciadas con menos gente) alguien prende una bengala en un costado o en el medio de la tribuna, y a veces en dos lugares a la vez; con cada gol del local se prenden dos o tres. Larga humo de uno de los dos colores del club durante 5 a 9 segundos, y el viento se lo lleva.
| Ventaja | Detalle (`partido.gd`) |
|---|---|
| Barra de poder | se llena un 30 % más rápido (`LOCAL_CARGA_PODER`) |
| Silbidos | si el visitante toca la pelota a menos de 380 px del arco local, la tribuna lo silba ("¡FIUUU!") y su barra de poder baja (`SILBIDO_PODER`), como mucho una vez por segundo |
| Físico | 5 % más de velocidad, salto y fuerza de patada (`LOCAL_FISICO`) |
| PC | de local juega con +0,1 de dificultad y de visitante con −0,05 |
| Simulación | en los partidos simulados de liga y copa el local suma fuerza (`LOCALIA_SIMULADA` en `partida.gd`) |

Medido con `--demo` (PC contra PC): el local hizo el 56 % de los goles (37 contra 29 en ocho partidos).

## Saque
- Al arrancar, la pelota cae en el medio. Después de un gol, cae delante del que lo recibió, en su mitad.
- Durante 0,9 s (`SAQUE_SIN_PATEAR`) nadie puede patear: solo moverse y cabecear. Evita los goles directos desde el saque.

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

Con lluvia o tormenta la cancha se embarra a medida que pasa el partido: el barro frena la pelota que rueda y le baja el pique.

- Horario: noche (luces encendidas), día (cielo celeste y sol) o atardecer.
- En los amistosos se eligen (o "al azar"). En la liga y la copa salen al azar, casi siempre despejado.

## IA
- Piensa cada 0,06–0,32 s según la dificultad (más difícil = más seguido y con más anticipación).
- Se ubica detrás de la pelota respecto del arco que ataca; si la pelota quedó entre él y su arco, vuelve; si el rival ataca cerca de su arco, cubre.
- **Modo arquero:** si el rival llega antes a la pelota en su mitad, o la pelota viene rápido hacia su arco, vuelve a pararse delante de su arco (más seguido cuanto más difícil). Si la pelota viene alta hacia el arco y está cerca, salta a cabecearla.
- Salta cuando la pelota viene alta y cerca, patea cuando la tiene adelante, salta para tapar remates de fuego y usa el poder cuando tiene la pelota a tiro.
- En las dificultades bajas comete errores (se queda quieto, se ubica mal).
- Dificultad: Fácil 0,2 · Normal 0,5 · Difícil 0,8 · Crack 1,0. En la liga sube un poco con cada fecha; en la copa, con cada ronda y si el rival es de una división más alta.
- En la Liga y la Copa la dificultad se elige al empezar el torneo (después de elegir el equipo) y queda fija hasta terminarlo: cambiarla en Opciones solo afecta a los partidos sueltos. Cada título guarda la dificultad en que se ganó y la vitrina la muestra.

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

## Equilibrio (medición)
Con `--demo` (PC contra PC, dificultad Normal), un partido de 60 s pasó de unos 13 goles a un promedio de 7 (entre 2 y 11), con menos goles desde el saque. Contra una persona deberían ser menos, porque la PC ataca bien pero ahora también defiende. Para medir: imprimir los goles en `_revisar_gol` y correr varios partidos con `--fixed-fps 120 --quit-after 11000 -- --demo`.
