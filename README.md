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
| Partido rápido vs PC / 2 jugadores | Equipos, personajes y cancha al azar, directo a jugar. Usa los últimos ajustes elegidos. |
| Amistoso vs PC / 2 jugadores | Elegís personaje, equipo, rival, equipo rival, cancha y ajustes del partido. |
| Torneo de liga | Tu equipo juega su división todos contra todos (Liga Profesional: 29 fechas). El resto de los partidos se simula. Tabla con PJ, G, E, P, DG y puntos. |
| Copa Argentina | Elegís los participantes (16 en esta versión, 64 con todas las divisiones activas) y se juega a eliminación directa. |

El torneo en curso se guarda: aparece **Continuar** en el menú.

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

En celular aparecen botones táctiles; tocar el marcador pausa.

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
scenes/menu/                menú principal
scenes/select/              selección: personaje, equipo, rival, cancha y ajustes
scenes/torneo/torneo.gd     tabla de la liga / cruces de la copa y próximo partido
scenes/torneo/armar_copa.gd elegir los participantes de la Copa Argentina
scenes/partido/partido.gd   el partido: física, IA, clima, dibujo, HUD, sonido, pausa y final
scenes/ui/                  estilo de menús, escudo genérico, grilla de equipos
assets/jugadores/           jugadores genéricos por colores (kit); equipos/ tiene los propios de cada club
assets/arco/, assets/pelota/ arco (red atrás y palo adelante) y pelota
assets/cancha/              cancha en perspectiva
assets/retratos/            caras de los personajes (de Combate Argentino)
assets/escudos/             (opcional) escudos propios: <id>.png de 128×128
tools/                      procesar hojas de jugadores y prueba de torneos sin pantalla
```

## Créditos
- Personajes (caras), fondos y tipografía DejaVu Sans: de *Combate Argentino*.
- Jugadores, arco y pelota: dibujados a pedido para el juego.
- Escudos: genéricos con los colores e iniciales de cada club (no son los escudos oficiales, que son marcas de cada club).
