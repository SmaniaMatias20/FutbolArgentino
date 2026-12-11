extends SceneTree
## Prueba sin pantalla: arma una liga y una copa y las simula enteras.
## godot --headless --path . -s tools/prueba_torneos.gd
func _initialize():
	var P = root.get_node("Partida")
	await process_frame   # dejar que el autoload Partida termine su _ready
	for d in P.divisiones.size():
		P.modo = P.Modo.LIGA
		P.equipo_j = Vector2i(d, 0)
		P.nueva_liga()
		var fechas: int = P.torneo.fixture.size()
		while P.torneo.campeon < 0:
			var mp: Array = P.mi_partido()
			if mp.is_empty(): P.simular_fecha()
			else: P.registrar_mi_resultado(randi() % 4, randi() % 4)
		var pj := 0
		for t in P.torneo.tabla: pj += t.pj
		print("%s: %d equipos, %d fechas, PJ total %d, campeón %s" % [P.torneo.nombre, P.torneo.equipos.size(), fechas, pj, P.equipo(P.torneo.equipos[P.torneo.campeon]).nombre])
	P.equipo_j = Vector2i(0, 3)
	var todos: Array = P.todos_los_equipos().filter(func(v): return v != P.equipo_j)
	todos.shuffle()
	var sel := [P.equipo_j] + todos.slice(0, P.EQUIPOS_COPA - 1)
	P.modo = P.Modo.COPA
	P.nueva_copa(sel)
	while P.torneo.campeon < 0:
		print("  ", P.ronda_nombre(), " cruces=", P.torneo.cruces.size(), " mi partido=", P.mi_partido())
		var mp: Array = P.mi_partido()
		if mp.is_empty(): P.simular_fecha()
		else: P.registrar_mi_resultado(3, 1)
	print("Copa campeón: ", P.equipo(P.torneo.equipos[P.torneo.campeon]).nombre, "  títulos: ", P.titulos)
	P.abandonar_torneo()
	P.modo = P.Modo.LIGA
	P.abandonar_torneo()
	quit()
