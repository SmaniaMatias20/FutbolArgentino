# Fútbol Argentino

Juego de cabezones 1 contra 1 (estilo *Head Ball*) hecho en **Godot 4.6**, con equipos del fútbol argentino, liga, Copa Argentina, clima y humor de cancha. Comparte estilo visual y tipografía con *Combate Argentino*.

**Versión 1:** solo está visible la **Liga Profesional (30 equipos)**. Los equipos de Primera Nacional, Primera B Metro, Primera C y Promocional Amateur (ex Primera D) están cargados pero ocultos (ver [docs/CONTENIDO.md](docs/CONTENIDO.md#activar-u-ocultar-divisiones)).

## Cómo abrirlo
1. Instalá [Godot 4.6](https://godotengine.org/download).
2. Abrí Godot → **Importar** → elegí `project.godot` de esta carpeta.
3. **F5** para jugar. Arranca en el menú principal.

## Modos
| Modo | Qué es |
|---|---|
| Partido vs PC / 2 jugadores | Elegís tu equipo y el del rival (o al azar con **R**) y en la previa: estadio (los 30 de la Liga Profesional), clima, horario, duración, dificultad (vs PC), empate, gol límite y remate de fuego. Los ajustes quedan guardados: Enter, Enter y a jugar. |
| Torneo de liga | Elegís tu equipo, que juega su división todos contra todos (Liga Profesional: 29 fechas), cada club de local en su estadio y con su hinchada. El resto de los partidos se simula. Tabla con PJ, G, E, P, DG y puntos. |
| Copa Argentina | Elegís los participantes (16 en esta versión, 64 con todas las divisiones activas) y se juega a eliminación directa. |

En la liga y la copa, después del equipo elegís la **dificultad del torneo** (y la duración de los partidos); queda fija hasta terminarlo. El torneo en curso se guarda: aparece **Continuar** en el menú.

**Vitrina:** dos solapas. En **Trofeos** queda cada Copa Argentina y cada Liga Profesional que ganás, con el escudo y el nombre del equipo que usaste, la dificultad y la fecha, y una plaqueta por cada clásico ganado. En **Logros** están los 15 desafíos (ganar 10 a 0, salir campeón invicto, ganarle a Boca en la Bombonera…), con medalla dorada los conseguidos.

**Hinchada que se escucha:** murmullo que sube cuando hay peligro de gol, cántico con bombo, "uhhh" en las que se erran, explosión con el gol del local y silbatina al visitante. Los sonidos se generan con `tools/generar_sonidos.py`.

## Reglas
- **Empates:** valen en la liga, los amistosos y los partidos rápidos. En la Copa (mata-mata) hay **tiempo extra** de 30 s y, si siguen iguales, **gol de oro**. En los amistosos se puede elegir "Empate: NO".
- **Remate de fuego:** la barra se llena con el tiempo y con cada toque; llena, la próxima patada va recta al arco y marea al rival que la toque.
- **Cabezazo:** saltando, la pelota sale con más fuerza.

Detalle completo en [docs/JUGABILIDAD.md](docs/JUGABILIDAD.md).

## Controles
| Acción | 1 jugador | Versus J1 | Versus J2 | Joystick |
|---|---|---|---|---|
| Moverse | ← → o A D | A D | ← → | Palanca / cruceta |
| Saltar | ↑ o W | W | ↑ | A |
| Patear | Espacio o J | Espacio o F | Enter o . | X / B |
| Poder | E, K o X | E o G | Shift o - | Y / RB |
| Pausa | Esc | Esc | Esc | Start |

En celular aparecen botones táctiles; tocar el marcador pausa. Los menús se manejan del todo con teclado (flechas, Enter, Esc), mouse o dedo; en Android el botón "atrás" hace de Esc.

## Documentación
| Documento | Qué cuenta |
|---|---|
| [docs/JUGABILIDAD.md](docs/JUGABILIDAD.md) | Reglas, números de la física, clima, IA, liga y copa |
| [docs/CODIGO.md](docs/CODIGO.md) | Cómo está armado el código: escenas, scripts y flujo |
| [docs/CONTENIDO.md](docs/CONTENIDO.md) | Cómo agregar equipos, jugadores dibujados, escudos, divisiones, estadios |
| [docs/JUGADORES_FALTANTES.md](docs/JUGADORES_FALTANTES.md) | Jugadores dibujados (propios de cada club y genéricos por colores) y cuáles faltan |

## Estructura
```
autoload/partida.gd         estado global: modos, equipos, ajustes, liga, copa, guardado
data/equipos.json           133 equipos 2026 por división (nombre, colores, kit, visible)
scenes/menu/                menú principal (modos y opciones: dificultad, duración, sonido, pantalla completa, controles)
scenes/select/              selección: equipo, equipo rival y previa (estadio, clima y reglas)
scenes/torneo/torneo.gd     tabla de la liga / cruces de la copa y próximo partido
scenes/torneo/armar_copa.gd elegir los participantes de la Copa Argentina
scenes/vitrina/             vitrina: trofeos (Partida.vitrina) y logros (Partida.logros)
scenes/partido/partido.gd   el partido: física, IA, clima, dibujo, HUD, sonido, pausa y final
scenes/ui/                  estilo de menús, escudo genérico, grilla de equipos
assets/jugadores/           jugadores genéricos por colores (kit); equipos/ tiene los propios de cada club
assets/fondos/menu.png      fondo de los menús
assets/trofeos/             copa_argentina.png y liga_profesional.png (vitrina y pantalla de campeón)
assets/arco/, assets/pelota/ arco (red atrás y palo adelante) y pelota
assets/cancha/              cancha en perspectiva
assets/escudos/             (opcional) escudos propios: <id>.png de 128×128
tools/                      procesar hojas de jugadores y prueba de torneos sin pantalla
```

## Créditos
- Fondos de selección y tipografía DejaVu Sans: de *Combate Argentino*.
- Jugadores, arco y pelota: dibujados a pedido para el juego.
- Escudos: genéricos con los colores e iniciales de cada club (no son los escudos oficiales, que son marcas de cada club).
