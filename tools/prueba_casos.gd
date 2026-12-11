extends SceneTree
## Fuerza los casos límite del partido y verifica que terminen como corresponde.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_casos.gd

var P
var fallas := 0

func _initialize():
	P = root.get_node("Partida")
	await process_frame
	P.opciones.tiempo = 1
	P.equipo_j = Vector2i(0, 6)
	P.equipo_r = Vector2i(0, 22)
	P.estadio = 0

	# 1) Amistoso sin empate: empate al final -> tiempo extra -> gol de oro -> gol -> fin
	P.modo = P.Modo.CPU
	P.ajustes.empate = false
	P.ajustes.goles = 0
	var m = await _partido()
	m.tiempo = 0.02
	await _ticks(12)
	_ver(m.tiempo_extra and m.estado == "previa", "empate sin empate permitido -> tiempo extra")
	m.estado = "juego"
	m.tiempo = 0.02
	await _ticks(12)
	_ver(m.gol_de_oro, "empate después del tiempo extra -> gol de oro")
	_gol(m, 1)
	await _hasta(m, "fin", 600)
	_ver(m.estado == "fin" and m.jugadores[1].goles == 1, "gol de oro termina el partido")
	m.queue_free()

	# 2) Amistoso con empate permitido: termina empatado
	P.ajustes.empate = true
	m = await _partido()
	m.tiempo = 0.02
	await _ticks(12)
	_ver(m.estado == "fin" and not m.tiempo_extra, "empate permitido -> termina sin tiempo extra")
	m.queue_free()

	# 3) Gol límite (el primero a 3)
	P.ajustes.goles = 1
	m = await _partido()
	m.jugadores[0].goles = 2
	_gol(m, 0)
	await _hasta(m, "fin", 600)
	_ver(m.estado == "fin" and m.jugadores[0].goles == 3, "gol límite 3 termina el partido")
	m.queue_free()
	P.ajustes.goles = 0

	# 4) Liga: empate vale, abandonar desde la pausa cuenta 0-3
	P.modo = P.Modo.LIGA
	P.equipo_j = Vector2i(0, 6)
	P.nueva_liga()
	m = await _partido()
	m.tiempo = 0.02
	await _ticks(12)
	_ver(m.estado == "fin" and not m.tiempo_extra, "liga: el empate termina el partido")
	var pj: int = P.torneo.tabla[P.torneo.mio].pj
	_ver(pj == 1, "liga: el partido se registró en la tabla (PJ=%d)" % pj)
	m.queue_free()
	m = await _partido()
	m._pausar(true)
	_ver(m.estado == "pausa", "pausa")
	if m.has_method("_abandonar"):
		m._abandonar()
		await _ticks(2)
		var t: Dictionary = P.torneo.tabla[P.torneo.mio]
		_ver(t.pj == 2 and t.pp >= 1 and t.gc >= 3, "abandonar cuenta como derrota 0-3 (PJ=%d PP=%d GC=%d)" % [t.pj, t.pp, t.gc])
	if is_instance_valid(m): m.queue_free()
	P.abandonar_torneo()

	# 5) Copa: el empate va a tiempo extra
	P.modo = P.Modo.COPA
	var todos: Array = P.todos_los_equipos().filter(func(v): return v != P.equipo_j)
	todos.shuffle()
	P.nueva_copa([P.equipo_j] + todos.slice(0, P.EQUIPOS_COPA - 1))
	m = await _partido()
	m.tiempo = 0.02
	await _ticks(12)
	_ver(m.tiempo_extra, "copa: el empate va a tiempo extra")
	m.queue_free()
	P.abandonar_torneo()

	print("\n%s" % ("TODO OK" if fallas == 0 else "%d FALLAS" % fallas))
	quit()

func _partido():
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._fin_recibimiento()
	m.estado = "juego"
	m.estado_t = 0.0
	return m

func _gol(m, k: int):
	m.estado = "juego"
	m.pelota.pos = Vector2(m.W - 30 if k == 0 else 30, m.SUELO - 40)
	m.pelota.vel = Vector2.ZERO
	m._revisar_gol(m.pelota)

func _hasta(m, estado: String, max_ticks: int):
	for i in max_ticks:
		if m.estado == "repeticion":
			m._fin_repeticion()
		if m.estado == estado:
			return
		await physics_frame

func _ticks(n: int):
	for i in n:
		await physics_frame
	if OS.get_cmdline_user_args().has("--debug"):
		for m in root.get_children():
			if "tiempo" in m:
				print("    estado=", m.estado, " tiempo=", m.tiempo, " extra=", m.tiempo_extra)

func _ver(ok: bool, que: String):
	print(("  OK    " if ok else "  FALLA ") + que)
	if not ok:
		fallas += 1
