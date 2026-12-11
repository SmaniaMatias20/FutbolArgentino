extends SceneTree
## Prueba el evento "bengalas a la cancha" del modo Especial.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_humo.gd
var fallas := 0
func _ok(c: bool, txt: String):
	print(("  ok   " if c else "  FALLA ") + txt)
	if not c: fallas += 1

func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

func _initialize():
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.CPU
	P.opciones.especial = true
	P.ajustes.publico = 0
	P.equipo_j = Vector2i(0, 6); P.equipo_r = Vector2i(0, 22)
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m.jugadores[0].cpu = true
	m._fin_recibimiento()
	for i in 120: await physics_frame
	m.evento = "humo"; m.evento_t = 16.0; m.proximo_evento = 999.0
	m._tirar_bengalas_cancha()
	_ok(m.bengalas_cancha.size() == 3, "caen 3 bengalas")
	var hc: Array = P.colores_hinchada()
	var maximo := 0
	var en_piso := 0
	for i in 120 * 20:
		m.tiempo = 50.0
		m.pelota.pos = Vector2(m.W / 2, -50); m.pelota.vel = Vector2.ZERO   # sin goles que corten el evento
		await physics_frame
		maximo = maxi(maximo, m.humo_cancha.size())
		if i == 240:
			en_piso = m.bengalas_cancha.filter(func(b): return b.en_piso).size()
			var xs: Array = m.bengalas_cancha.map(func(b): return b.pos.x)
			xs.sort()
			_ok(xs[0] < m.W * 0.4 and xs[2] > m.W * 0.6, "repartidas por toda la cancha (x: %s)" % str(xs.map(func(x): return int(x))))
			var bien := true
			for b in m.bengalas_cancha:
				if b.pos.y < m.SUELO or b.pos.y > m.SUELO + 100: bien = false
			_ok(bien, "caen en el pasto, no afuera")
		if i == 120 * 4:
			var del_local := true
			for h in m.humo_cancha:
				var c: Color = h.color
				if _dist(c, hc[0]) > 0.6 and _dist(c, hc[1]) > 0.6: del_local = false
			_ok(del_local, "el humo es de los colores del local")
	_ok(en_piso == 3, "las 3 bengalas llegan al piso")
	_ok(maximo > 120 and maximo <= m.HUMO_CANCHA_MAX, "llena la pantalla sin pasarse del tope (%d nubes)" % maximo)
	_ok(m.humo_cancha.is_empty() and m.bengalas_cancha.is_empty(), "a los 20 s el humo se disipó del todo")
	_ok(m.evento == "", "el evento terminó")
	m.queue_free()
	await process_frame
	# sin público: no hay bengalas
	P.ajustes.publico = 1
	var m2 = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m2)
	m2._fin_recibimiento()
	await physics_frame
	m2._tirar_bengalas_cancha()
	_ok(m2.bengalas_cancha.is_empty(), "sin público no cae ninguna bengala")
	var sale := false
	for k in 300:
		m2.evento = ""; m2.proximo_evento = 0.0; m2.tiempo = 50.0
		m2._mover_eventos(0.01)
		if m2.evento == "humo": sale = true
	_ok(not sale, "sin público el evento nunca sale")
	P.ajustes.publico = 0
	P.opciones.especial = false
	print("TODO OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
