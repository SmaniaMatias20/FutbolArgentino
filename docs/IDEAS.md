# Ideas para más adelante

Cosas decididas pero que todavía no se hacen. Cuando se implementen, pasan a [JUGABILIDAD.md](JUGABILIDAD.md) y se borran de acá.

## Modo carrera (ascensos y descensos)
- Elegir un equipo de cualquier división y jugar temporada tras temporada, subiendo o bajando de categoría según cómo termine la liga.
- Se apoya en lo que ya existe: las 5 divisiones cargadas en `data/equipos.json`, el nivel por equipo (`nivel`), la liga y la simulación de partidos (`Partida._fuerza`).

## Trofeo de Campeones
- Va junto con el modo carrera: al cerrar cada temporada, una final entre el campeón de la liga y el de la Copa Argentina.
- Partido único, con las reglas de la copa (sin empate: tiempo extra y gol de oro).
- Tiene su propio trofeo y su lugar en la vitrina.
- Si el mismo equipo ganó la liga y la copa, no se juega (o lo juega contra el subcampeón de la liga; a definir).
