extends SceneTree
## Prueba el evento "tres pelotas" del modo Especial.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_pelotas.gd
var fallas := 0
func _ok(c: bool, txt: String):
	print(("  ok   " if c else "  FALLA ") + txt)
	if not c: fallas += 1

func _nuevo(P):
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m._fin_recibimiento()
	return m

func _initialize():
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.VERSUS   # dos humanos quietos: nadie toca nada salvo lo que mueve la prueba
	P.opciones.especial = true
	P.equipo_j = Vector2i(0, 6); P.equipo_r = Vector2i(0, 22)
	var m = _nuevo(P)
	for i in 240: await physics_frame
	m.proximo_evento = 999.0
	m.evento = "pelotas"; m.evento_t = 15.0
	m._tirar_pelotas_extra()
	_ok(m.pelotas_extra.size() == 2, "caen 2 pelotas más (3 en total)")
	_ok(m.pelotas_extra[0].tex != m.tex_pelota, "las extra se ven distintas a la principal")
	# caen y quedan en la cancha
	m.pelota.pos = Vector2(m.W / 2, -80); m.pelota.vel = Vector2.ZERO
	for i in 240:
		m.tiempo = 50.0
		m.pelota.pos = Vector2(m.W / 2, -80); m.pelota.vel = Vector2.ZERO
		await physics_frame
	var todas_en_cancha := true
	for e in m.pelotas_extra:
		if e.pos.y > m.SUELO or e.pos.x < 0 or e.pos.x > m.W: todas_en_cancha = false
	_ok(todas_en_cancha, "las pelotas extra caen dentro de la cancha")
	# gol con una pelota extra: suma y se sigue jugando
	var e: Dictionary = m.pelotas_extra[0]
	var g0: int = m.jugadores[0].goles
	e.pos = Vector2(m.W - 40, m.SUELO - 40); e.vel = Vector2(400, 0)
	for i in 30:
		m.tiempo = 50.0
		m.pelota.pos = Vector2(m.W / 2, -80); m.pelota.vel = Vector2.ZERO
		await physics_frame
	_ok(m.jugadores[0].goles == g0 + 1, "el gol con la pelota extra vale (%d → %d)" % [g0, m.jugadores[0].goles])
	_ok(m.estado == "juego", "después del gol extra se sigue jugando, sin saque")
	_ok(m.pelotas_extra.size() == 1, "la pelota del gol se va (quedan %d extra)" % m.pelotas_extra.size())
	_ok(not m.pelota.has("extra"), "la principal sigue siendo la principal")
	# termina el evento: se llevan las que quedan
	m.evento_t = 0.01
	m._mover_eventos(0.1)
	_ok(m.pelotas_extra.is_empty(), "al terminar el evento se llevan las pelotas extra")
	# gol con la principal mientras hay extras: gol normal y saque limpio
	m.evento = "pelotas"; m.evento_t = 15.0
	m._tirar_pelotas_extra()
	m.pelota.pos = Vector2(40, m.SUELO - 40); m.pelota.vel = Vector2(-400, 0)
	var g1: int = m.jugadores[1].goles
	for i in 30: await physics_frame
	_ok(m.jugadores[1].goles == g1 + 1 and m.estado == "gol", "gol con la principal: festejo normal")
	while m.estado != "juego" and m.estado != "previa":
		await physics_frame
	_ok(m.pelotas_extra.is_empty(), "en el saque no quedan pelotas extra")
	m.queue_free()
	await process_frame
	# gol de oro con una pelota extra: termina el partido
	var m2 = _nuevo(P)
	for i in 260: await physics_frame
	m2.proximo_evento = 999.0
	m2.gol_de_oro = true
	m2.evento = "pelotas"; m2.evento_t = 15.0
	m2._tirar_pelotas_extra()
	var e2: Dictionary = m2.pelotas_extra[1]
	e2.pos = Vector2(40, m2.SUELO - 40); e2.vel = Vector2(-400, 0)
	for i in 20:
		m2.pelota.pos = Vector2(m2.W / 2, -80); m2.pelota.vel = Vector2.ZERO
		await physics_frame
	_ok(m2.estado == "gol" and m2.pelotas_extra.is_empty(), "gol de oro con pelota extra: es gol de verdad (estado %s)" % m2.estado)
	var n := 0
	while m2.estado != "fin" and n < 120 * 20:
		await physics_frame
		n += 1
	_ok(m2.estado == "fin", "y termina el partido")
	m2.queue_free()
	await process_frame
	# PC vs PC con tres pelotas todo el tiempo
	P.modo = P.Modo.CPU
	var total := 0
	for k in 4:
		P.equipo_j = Vector2i(0, k * 5); P.equipo_r = Vector2i(0, k * 5 + 1)
		var mm = _nuevo(P)
		mm.jugadores[0].cpu = true
		var raros := 0
		n = 0
		while mm.estado != "fin" and n < 120 * 300:
			if mm.estado == "juego" and mm.pelotas_extra.is_empty():
				mm.evento = "pelotas"; mm.evento_t = 15.0; mm.proximo_evento = 999.0
				mm._tirar_pelotas_extra()
			await physics_frame
			n += 1
			for b in [mm.pelota] + mm.pelotas_extra:
				if is_nan(b.pos.x) or b.pos.y > mm.SUELO or b.pos.x < -50 or b.pos.x > mm.W + 50: raros += 1
		print("  PC vs PC con tres pelotas: %d-%d en %.0f s" % [mm.jugadores[0].goles, mm.jugadores[1].goles, n / 120.0])
		_ok(mm.estado == "fin" and raros == 0, "partido %d: termina y ninguna pelota se escapa (%d raros)" % [k, raros])
		total += mm.jugadores[0].goles + mm.jugadores[1].goles
		mm.queue_free()
		await process_frame
	_ok(total > 0, "con tres pelotas hay goles (%d)" % total)
	P.opciones.especial = false
	print("TODO OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
