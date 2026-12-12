# Jugabilidad

Todos los números están en `scenes/partido/partido.gd` (constantes al principio) y `autoload/partida.gd`.

## Cancha
- Pantalla base 1152×648. Piso (`SUELO`) en y = 510: los jugadores y los arcos están sobre la línea media de la cancha y el pasto sigue hacia adelante.
- Arcos: línea de gol a 85 px del borde (`ARCO_ANCHO`), travesaño 168 px arriba del piso (`TRAVESANO`). Es gol cuando la pelota cruza entera la línea por debajo del travesaño.
- El travesaño es un segmento sólido desde el fondo de la red hasta el palo: la pelota rebota en él y no se puede entrar al arco por arriba.
- Si la pelota queda arriba del arco, rueda hacia la cancha (`TECHO_RODAR`, 170 px/s): nunca se queda quieta en el techo de la red.
- Los jugadores no se meten en el arco: su centro llega hasta 28 px antes de la línea de gol (`ARCO_PISAR`), apoyados en el palo. Con esto, PC contra PC siguen saliendo unos 7 goles por partido.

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
- Radio 17, gravedad 1150, velocidad máxima 1500. El aire la frena (`ROCE_AIRE`, 0,35 por segundo en horizontal).
- Pica devolviendo el 80 % de la velocidad vertical (`PIQUE_REBOTE`) y pierde un 5 % de la horizontal en cada pique (`PIQUE_ROCE`). Por debajo de 55 px/s vertical (`PIQUE_MINIMO`) deja de picar y rueda, frenando 0,75 por segundo (`RUEDA_ROCE`). Todo cambia con el clima: con lluvia pica menos pero patina, con nieve se clava. El barro de la cancha gastada la frena más.
- Contra los costados de la pantalla rebota con el 60 % de la velocidad.
- Medición (PC contra PC, 6 partidos): antes la pelota quedaba casi quieta hasta 1 s seguido y salían 6 goles por partido; ahora como mucho 0,2 s, y unos 7,7 goles. Soltada sola con el mismo empuje, pica 12 veces y rueda unos 7 s (antes 6 piques y 3,5 s).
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

## Clásicos

Cuando se cruzan rivales históricos (tabla `CLASICOS` en `autoload/partida.gd`) el partido es un clásico, en cualquier modo:

- La cancha se llena (público 100 %), sin importar el club ni la tabla.
- El cartel de inicio dice el nombre del clásico ("¡SUPERCLÁSICO!", "¡CLÁSICO ROSARINO!"…) en vez de "¡A JUGAR!", y la tribuna recibe a los equipos con tres bengalas.
- Durante el partido las bengalas salen 2,5 veces más seguido, y cada gol del local prende tres.
- Ganarlo contra la PC (vs PC, liga o copa; no en 2 jugadores) deja una plaqueta en la vitrina: escudo de madera con el nombre del clásico, los dos escudos y el resultado.

Clásicos cargados: Boca–River (Superclásico), Racing–Independiente (de Avellaneda), Central–Newell's (rosarino), Estudiantes–Gimnasia (platense), San Lorenzo–Huracán (porteño), Talleres–Belgrano (cordobés), Unión–Colón (santafesino), Banfield–Lanús (del Sur), Gimnasia de Mendoza–Independiente Rivadavia (mendocino), Atlético Tucumán–San Martín de Tucumán (tucumano), Central Córdoba–Mitre de Santiago (santiagueño), Vélez–Ferro (del Oeste), Chacarita–Atlanta (de Villa Crespo) y Platense–Tigre (de zona norte).

## Sonido de la tribuna

La hinchada local canta temas grabados de su club: `assets/sonidos/hinchadas/<id del club>/` con 4 archivos `.ogg` (también sirven `.wav` o `.mp3`), de hasta 75 segundos cada uno, cortados de un enganchado o de una grabación de cancha. Hay de Boca, River, Racing e Independiente; los clubes sin carpeta usan `hinchadas/generico/` (un canto de hinchada de 30 segundos que se repite, con sus respiros y silencios). Para sumar un club alcanza con crear su carpeta.

- Los temas van al azar, uno detrás del otro, con un respiro de 2 a 5 segundos entre uno y otro; el primero arranca por la mitad, como si ya vinieran cantando.
- Bajan un poco mientras hay peligro, casi se apagan con un gol del visitante y suben en el festejo. Más fuerte con más público y un poco más en los clásicos.
- **Silencios:**
  - Con la pelota a punto de entrar, la tribuna contiene la respiración: se calla de golpe hasta que la jugada se diluye o es gol.
  - Cada 25 a 45 segundos de juego se queda callada de 4 a 8 segundos y después arranca otro tema. Un gol corta el silencio.
  - En un final apretado (últimos 10 segundos con uno o ningún gol de diferencia, o gol de oro) no canta nadie.
- Volumen por separado, en Opciones y en la pausa: **Hinchada** (los cantos) y **Efectos** (patadas, piques, palo, silbato, gol, poder). Cada uno va de 0 (apagado) a 10; el 8 (`VOLUMEN_NORMAL`) es como se mezcló el juego, 9 y 10 suenan más fuerte. Cada paso multiplica la amplitud al cuadrado (`Partida.volumen`), así los pasos se oyen parejos.
- En la pausa la hinchada sigue cantando, para escuchar cómo queda; al subir o bajar los efectos suena una patada de prueba.
- Los guardados viejos con el sonido apagado arrancan con los dos volúmenes en 0.

## Logros

Quince desafíos (`LOGROS` en `autoload/partida.gd`) que se ven en la vitrina, solapa LOGROS. Solo cuentan los partidos contra la PC (vs PC, liga y copa). Al terminar el partido, los logros nuevos aparecen debajo de los botones.

| Logro | Cómo se consigue |
|---|---|
| Primer triunfo | Ganarle un partido a la PC |
| Arco en cero | Ganar sin que te hagan goles |
| Paliza histórica | Ganar 10 a 0 |
| Remontada | Ganar un partido que ibas perdiendo por 2 goles |
| Gol de fuego | Hacer un gol con el remate de fuego |
| Ganar en la Bombonera | Ganarle a Boca en la Bombonera |
| Ganar en el Monumental | Ganarle a River en el Monumental |
| Superclásico | Ganar un Boca–River |
| Rey de los clásicos | Ganar 5 clásicos distintos |
| Bajo la tormenta | Ganar con tormenta |
| Campeón | Salir campeón de la liga o de la copa |
| Campeón invicto | Salir campeón de la liga sin perder ningún partido |
| Doblete | Ganar la liga y la Copa Argentina |
| Campeón crack | Salir campeón en dificultad CRACK |
| Desde el ascenso | Ganar la Copa Argentina con un equipo que no es de Primera |

Los que salen de la vitrina (títulos y clásicos) también se dan al cargar un guardado viejo.

## Recibimiento
- Antes del pitazo inicial, la hinchada local recibe al equipo: 5,5 s (`REC_DURA`), u 8 s en un clásico (`REC_DURA_CLASICO`). No hay pelota en la cancha y arriba a la izquierda aparece el cartel "RECIBIMIENTO".
- Caen papelitos con los colores del club y blanco (360, o 650 en un clásico, menos si la cancha no está llena). Siguen cayendo un rato después del pitazo.
- Sobre cada bandeja se despliegan trapos con rayas de los colores del club: algo más de la mitad lleva el escudo en el medio (si el club tiene escudo en `assets/escudos`) y el resto va liso, sin nombres. Flamean, y al terminar se enrollan. En un clásico, una bandera gigante con el escudo tapa la bandeja de abajo. Siempre van detrás de los tirantes.
- Hay bengalas cada 0,6 a 1,2 s (más seguido en un clásico) y la hinchada salta y canta como en un festejo.
- Cualquier botón (menos Esc, que pausa) lo saltea, pasados 0,4 s. Después sale el cartel de inicio ("¡A JUGAR!" o el nombre del clásico) con el pitazo.

## Repetición del gol
- Durante el juego se graba cada paso de física (pelota, rastro de fuego y cuerpo de cada jugador) de los últimos 2,5 s (`REPE_ANTES`), y se sigue grabando 0,5 s después del gol (`REPE_DESPUES`).
- Tras 1,8 s de festejo en vivo (`REPE_ESPERA`), la jugada se vuelve a dibujar a media velocidad (`REPE_VELOCIDAD`), interpolando entre cuadros. Arriba a la izquierda aparece el cartel "REPETICIÓN" y abajo, una franja de cine.
- Cualquier botón (menos Esc, que pausa) la saltea, pasados 0,4 s. Después sigue el saque, o el final si el gol terminó el partido.
- La grabación se borra en cada saque: nunca mezcla dos jugadas.

## Estadísticas del partido
En la pantalla final, arriba del resultado, un cuadro como el de la tele compara a los dos equipos:
- **Remates:** patadas, cabezazos o remates de fuego hacia el arco rival, a menos de 640 px de él (`REMATE_ZONA`). Un cabezazo cuenta una sola vez aunque toque la pelota varios pasos seguidos.
- **Remates al arco:** los que terminan en gol, o los que el rival toca a menos de 220 px de su arco y por debajo del travesaño (`ATAJADA_ZONA`: atajada o despeje en la línea). Un gol de rebote del que la tocó último cuenta como remate y como remate al arco; un gol en contra, no.
- **Juego en campo rival:** el porcentaje del tiempo de juego con la pelota en la mitad que ataca cada uno.
- **Gol más rápido:** el gol que llegó más rápido desde un saque, con el equipo que lo hizo.

## Saque
- Al arrancar, la pelota cae en el medio. Después de un gol, cae delante del que lo recibió, en su mitad.
- Durante 0,9 s (`SAQUE_SIN_PATEAR`) nadie puede patear: solo moverse y cabecear. Evita los goles directos desde el saque.

## Tiempo y empates
| Competencia | Empate | Si terminan iguales |
|---|---|---|
| Liga | vale (1 punto) | termina |
| Amistoso / partido rápido | vale por defecto | termina, o tiempo extra si se eligió "Empate: NO" |
| Copa Argentina | no existe | **tiempo extra** 30 s (`Partida.TIEMPO_EXTRA`) y después **gol de oro** |

- Duración: 30, 60, 90 o 120 s (menú o ajustes). El valor por defecto es 60 s; los guardados de antes de la opción de 30 s conservan la duración que tenían. El reloj se pone rojo en los últimos 10 s y muestra "+" en el tiempo extra y "ORO" en el gol de oro.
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
- Dificultad: Fácil 0,2 · Normal 0,5 · Difícil 0,8 · Crack 1,0. En la liga sube un poco con cada fecha (+0,006) y en la copa con cada ronda (+0,03).
- **Nivel de cada club** (`"nivel"` en `data/equipos.json`, de 1 a 5 estrellas dentro de su división; 3 si falta). Se ve en la elección de equipo, en el próximo partido del torneo y en la pantalla final. En la Liga y la Copa la dificultad elegida es la de un rival de 3 estrellas de tu división: cada estrella de más o de menos suma o resta 0,06 (`DIFICULTAD_ESTRELLA`) y cada división de diferencia 0,08 (`DIFICULTAD_DIVISION`). En Normal: Boca o River 0,62, Huracán 0,50, Sarmiento 0,38. En los partidos sueltos la dificultad es pareja.
- En la Liga y la Copa la dificultad se elige al empezar el torneo (después de elegir el equipo) y queda fija hasta terminarlo: cambiarla en Opciones solo afecta a los partidos sueltos. Cada título guarda la dificultad en que se ganó y la vitrina la muestra.

## Liga
- Todos contra todos a una rueda (método del círculo). Con número impar de equipos, uno queda libre cada fecha.
- Victoria 3 puntos, empate 1. Orden: puntos, diferencia de gol, goles a favor.
- Los partidos que no juega el jugador se simulan: goles con distribución de Poisson según la "fuerza" del equipo: la división (1,0 por división), el nivel (0,25 por estrella, `FUERZA_ESTRELLA`) y algo de azar.
- Medido en 400 ligas simuladas de 30 equipos: un equipo de 5★ salió campeón el 53 % de las veces, uno de 4★ el 33 %, uno de 3★ el 12 %, uno de 2★ el 2 % y uno de 1★ casi nunca. Cada uno de los 5★ (Boca, River, Racing, Estudiantes) ganó alrededor del 14 %. En la copa, por ser eliminación directa, hay más sorpresas.
- El que termina primero es campeón y suma un título.

## Al terminar un partido de torneo
- En liga y copa, la pantalla final ofrece **SIGUIENTE PARTIDO** (arranca directo el de la fecha o ronda que sigue, y muestra contra quién y si es de local o de visitante), **VER TABLA** (o **VER CRUCES** en la copa) y **MENÚ PRINCIPAL**.
- Si no hay próximo partido (quedás libre la fecha que sigue, te eliminaron o el torneo terminó), solo aparecen VER TABLA o VER CRUCES y MENÚ PRINCIPAL. Desde la tabla se simula la fecha libre o se ve cómo sigue la copa.

- **Abandonar:** en liga y copa, la pausa no ofrece "Salir al menú" sino **ABANDONAR (0-3)**. Pide confirmar con un segundo toque ("¿SEGURO? PERDÉS 0-3"); el partido cuenta como derrota 0-3 aunque fueras ganando (en la copa, quedás eliminado) y se vuelve a la tabla o a los cruces (`_abandonar`, `GOLES_ABANDONO` en `partido.gd`). El torneo se guarda al cerrar cada fecha.

## Copa Argentina
- Participantes elegidos por el jugador (su equipo siempre está). Cantidad: 64, o la potencia de 2 más grande que entra en los equipos visibles (16 en la versión 1 con solo la Liga Profesional).
- Cruces al azar; eliminación directa hasta la final. Los empates simulados se definen por sorteo (alargue simulado).
- Si el jugador queda eliminado puede ver cómo sigue (simula hasta el campeón).

## Guardado
`user://futbol_argentino.cfg`: opciones, ajustes del partido, títulos ganados por equipo y los torneos en curso: **una liga y una copa a la vez**, cada una con su equipo (`Partida.torneos`). El menú muestra CONTINUAR LIGA y/o CONTINUAR COPA; empezar o abandonar una no toca la otra. Los guardados viejos (un solo torneo) se pasan solos al lugar que corresponde.

## Equilibrio (medición)
Con `--demo` (PC contra PC, dificultad Normal), un partido de 60 s pasó de unos 13 goles a un promedio de 7 (entre 2 y 11), con menos goles desde el saque. Contra una persona deberían ser menos, porque la PC ataca bien pero ahora también defiende. Para medir: imprimir los goles en `_revisar_gol` y correr varios partidos con `--fixed-fps 120 --quit-after 11000 -- --demo`.

## Pruebas automáticas
| Herramienta | Qué hace |
|---|---|
| `godot --headless --path . --fixed-fps 120 -s tools/medir_partidos.gd -- 4` | 4 partidos PC contra PC por cada dificultad y clima (y sin empate). Informa goles, rango, goles en contra, goles desde el saque, % del local, empates, tiempo extra, gol de oro, pelota trabada y fuera de lugar. Con `--detalle` explica cada gol en contra y cada gol rápido. |
| `godot --headless --path . --fixed-fps 120 -s tools/prueba_casos.gd` | Fuerza empate → tiempo extra → gol de oro, empate permitido, gol límite, liga (empate y tabla), pausa, abandonar (0-3) y copa (tiempo extra). |
| `godot --headless --path . -s tools/prueba_menus.gd` | Recorre los menús con el teclado: partido vs PC, pausa, salir, vitrina. |
| `godot --headless --path . -s tools/prueba_torneos.gd` | Simula una liga y una copa enteras. |
| `xvfb-run godot --path . -s tools/capturar_partido.gd -- carpeta` | Capturas del recibimiento, el juego, la pausa y el final. |

### Revisión del 11/12/2026
- La pelota se hundía en el pasto cuando un botín la aplastaba: ahora el piso se aplica después de los choques con los jugadores.
- Goles en contra de rebote: si la pelota le pega a un jugador a menos de 320 px de su arco y sale hacia ese arco, se desvía hacia afuera como un despeje (`DESPEJE_ZONA`).
- Saque: la PC que no tiene la pelota espera cerca de su arco los primeros 2,5 s (`SAQUE_ESPERA`), y no usa el remate de fuego desde el saque ni lejos del arco rival.
- Barra de controles abajo durante el partido (en 2 jugadores, las de cada uno).
- Medición (4 partidos de 60 s por configuración): promedio de 3 a 6,5 goles por partido según dificultad y clima, ningún partido trabado, sin pelotas ni jugadores fuera de lugar. Antes de la revisión: 7 a 11.

## Logros y pelotas
Hay 25 logros (`Partida.LOGROS`); se ven en la vitrina, solapa LOGROS, de a 15 por página. Diez de ellos desbloquean una pelota (`Partida.PELOTAS`). La pelota se elige en la previa de cualquier partido (primera fila, solo las desbloqueadas) y queda guardada en `opciones.pelota`.

| Pelota | Se desbloquea con | Física |
|---|---|---|
| Clásica | siempre | normal |
| Azul | PRIMER TRIUNFO | normal |
| Roja | ARCO EN CERO | normal |
| Mundialista | HAT-TRICK (3 goles en un partido) | normal |
| Estrella | GOL DE FUEGO | pica un poco más y flota |
| De vóley | CABECEADOR (gol de cabeza) | flota |
| De tenis | GOL RELÁMPAGO (gol a menos de 5 s de un saque) | pica más y rueda más |
| De básquet | GOLEADA (ganar por 5 o más) | pica mucho |
| De béisbol | CONTRA EL VIENTO (ganar con viento) | pica poco, más pesada |
| La 8 de pool | LE GANÉ AL CRACK | pesada, casi no pica |
| De oro | CAMPEÓN | normal |

Los otros logros nuevos: GOL DE ORO, BAJO LA NIEVE, GANAR DE VISITANTE (en liga o copa) y DIEZ VICTORIAS (contador en `Partida.contadores`). Al terminar un partido, si un logro desbloquea una pelota, el cartel lo avisa. Prueba: `tools/prueba_logros.gd`.

## Modo Especial (eventos)

Se elige en la previa (fila MODO: Normal / Especial). En liga y copa se elige al crear el torneo y queda guardado en `torneo.especial`. `Partida.es_especial()` dice si el partido actual es Especial.

Cada 14 a 24 segundos (el primero entre 8 y 14) pasa un evento al azar, de a uno, con cartel al empezar y al terminar (`EVENTOS` en partido.gd):

| Evento | Dura | Qué hace |
|---|---|---|
| Corte de luz | 6 s | Pantalla a oscuras (titila al irse y al volver); la pelota se ve con un aro tenue |
| Baja tensión | 9 s | Las luces parpadean y bajan a ratos |
| Pelota pinchada | 10 s | Pica 75 % menos, pesa 35 % más, rueda menos, la patada sale 40 % más floja; se dibuja chata |
| Gol doble | 15 s | Los goles valen 2; cartel "GOL x2" con cuenta regresiva |
| Gravedad lunar | 12 s | Gravedad al 40 % para jugadores y pelota: el salto pasa de ~164 a ~416 px y la pelota tarda 2,5 veces más en subir. Prueba: `tools/prueba_lunar.gd` |
| Controles invertidos | 10 s | Izquierda y derecha dadas vuelta para los humanos (teclado, joystick y táctil); saltar, patear y poder no cambian. La PC está confundida los primeros 2,5 s y después se acostumbra. Prueba: `tools/prueba_invertidos.gd` |
| Bengalas a la cancha | 16 s | Caen 3 bengalas desde la tribuna (una por tercio de cancha) y largan humo 8 s con los colores del local; un velo parejo tapa toda la pantalla pero se sigue viendo el juego, y el humo se disipa solo. No sale sin público. Prueba: `tools/prueba_humo.gd` |
| Tres pelotas | 15 s | Caen 2 pelotas más desde la tribuna (con el dibujo de otras pelotas del juego). Un gol con una extra vale y se sigue jugando sin saque; esa pelota se va. Un gol con la principal es un gol normal y en el saque se van las extra. En gol de oro o gol límite, el gol con una extra cuenta como gol normal. La PC va a la pelota que tiene más cerca. Al terminar se llevan las que quedan. Prueba: `tools/prueba_pelotas.gd` |

## Temblor de cámara

- Golpes y goles: sacudida corta (como antes).
- **Retumbo**: la cancha sube y baja al ritmo del salto de la hinchada (~2,3 saltos por segundo) y vibra el cemento. Pasa con los goles (fuerte con gol del local, más suave con gol visitante), cuando arranca un tema nuevo de la hinchada, en el recibimiento y en el festejo. Es proporcional a la cantidad de público: sin gente no tiembla.
- En el celular, los goles además hacen vibrar el teléfono.
- Opciones → **Temblor de cámara**: No / Suave / Normal (por defecto) / Fuerte. Con "No" no hay sacudida, retumbo ni vibración.

## Luces de celulares

Solo de noche y con público: cuando faltan 15 segundos (o durante todo el gol de oro), 3 de cada 10 hinchas levantan el celular con la linterna prendida. Se van prendiendo de a uno, mueven el brazo de lado a lado y la tribuna queda en penumbra para que se luzcan. Al terminar el partido se apagan de a poco.

## Bengalas aéreas

**Solo los cinco grandes** (Boca, River, Racing, Independiente y San Lorenzo, en `Partida.GRANDES`) cuando son locales. Un hincha al azar tira una bengala para arriba desde su lugar en la tribuna: sube zigzagueando, deja chispas y una estela de humo, y se apaga sola sin salirse de la pantalla. Son de los colores del local (los muy oscuros se aclaran para que brillen). Salen durante todo el recibimiento (más seguido en los clásicos) y en los goles del local (3 o 4, de a una; 4 a 6 en los clásicos). Sin público no hay.

## Desafío del día

- Primera opción del menú: **DESAFÍO DEL DÍA** (● si no lo jugaste hoy, ✔ si ya lo cumpliste, y la racha).
- Cambia a la medianoche del dispositivo. Se arma con el azar sembrado con la fecha (`Partida.desafio_de(fecha)`), así que el mismo día es el mismo desafío para todos, sin servidor.
- Siempre jugás con un equipo chico (no de los cinco grandes) contra un rival (65 % de las veces un grande), de local o de visitante, con clima y horario sorteados; 20 % de las veces en modo Especial. Dificultad Normal entre semana y Difícil el fin de semana (a veces un punto más).
- Objetivos (`Partida.OBJETIVOS`): ganar, ganar por 2, ganar sin recibir goles, ganar con un gol de cabeza, ganar metiendo 3, y "dalo vuelta" (arrancás 0-1).
- **Sin premios: solo la racha**, como Duolingo. Cumplirlo hoy suma 1 si lo cumpliste ayer; si no, vuelve a 1. Si pasa un día sin cumplirlo, la racha se corta. Se guarda también la mejor racha y el total cumplido (`progreso/desafios`).
- Intentos ilimitados; cumplirlo dos veces el mismo día no suma. Si la medianoche pasa en medio del partido, ese desafío ya no cuenta.
- Tus ajustes (clima, horario, público, dificultad, modo, equipos) se guardan antes y vuelven al salir del desafío.
- Prueba: `tools/prueba_desafios.gd`.
