extends SceneTree
## Prueba el evento "controles invertidos" del modo Especial.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_invertidos.gd

var fallas := 0

func _ok(c: bool, txt: String):
	print(("  ok   " if c else "  FALLA ") + txt)
	if not c: fallas += 1

func _correr(m, k: int, tecla: Key, seg: float) -> float:
	var j: Dictionary = m.jugadores[k]
	var x0: float = j.pos.x
	var ev := InputEventKey.new()
	ev.keycode = tecla; ev.physical_keycode = tecla; ev.pressed = true
	Input.parse_input_event(ev)
	for i in int(seg * 120):
		_quieta(m)
		await physics_frame
	ev = ev.duplicate(); ev.pressed = false
	Input.parse_input_event(ev)
	for i in 30:
		_quieta(m)
		await physics_frame
	return j.pos.x - x0

## la pelota guardada arriba en el medio, para que no haya goles ni choques durante la prueba
func _quieta(m):
	m.pelota.pos = Vector2(m.W / 2, -50); m.pelota.vel = Vector2.ZERO
	m.tiempo = 50.0

func _initialize():
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.VERSUS
	P.opciones.especial = true
	P.equipo_j = Vector2i(0, 0); P.equipo_r = Vector2i(0, 5)
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m._fin_recibimiento()
	for i in 240: await physics_frame
	m.proximo_evento = 999.0
	m.pelota.pos = Vector2(m.W / 2, 100); m.pelota.vel = Vector2.ZERO
	m.jugadores[0].pos.x = 300; m.jugadores[1].pos.x = 850
	# normal: D va a la derecha
	m.evento = ""
	var d := await _correr(m, 0, KEY_D, 0.4)
	_ok(d > 40, "normal: J1 con D va a la derecha (%.0f px)" % d)
	d = await _correr(m, 1, KEY_LEFT, 0.4)
	_ok(d < -40, "normal: J2 con ← va a la izquierda (%.0f px)" % d)
	# invertidos
	m.evento = "invertidos"; m.evento_t = 10.0
	d = await _correr(m, 0, KEY_D, 0.4)
	_ok(d < -40, "invertidos: J1 con D va a la izquierda (%.0f px)" % d)
	d = await _correr(m, 0, KEY_A, 0.4)
	_ok(d > 40, "invertidos: J1 con A va a la derecha (%.0f px)" % d)
	d = await _correr(m, 1, KEY_LEFT, 0.4)
	_ok(d > 40, "invertidos: J2 con ← va a la derecha (%.0f px)" % d)
	var j: Dictionary = m.jugadores[0]
	await _correr(m, 0, KEY_A, 0.2)
	_ok(j.mira == 1, "invertidos: el dibujo mira para donde corre de verdad")
	# saltar y patear no cambian
	var y0: float = j.pos.y
	var ev := InputEventKey.new(); ev.keycode = KEY_W; ev.physical_keycode = KEY_W; ev.pressed = true
	Input.parse_input_event(ev)
	for i in 15:
		_quieta(m)
		await physics_frame
	_ok(j.pos.y < y0 - 20, "invertidos: W sigue siendo saltar")
	ev = ev.duplicate(); ev.pressed = false; Input.parse_input_event(ev)
	for i in 120:
		_quieta(m)
		await physics_frame
	# al terminar vuelve todo
	m.evento_t = 0.01
	m._mover_eventos(0.1)
	_ok(m.evento == "", "el evento termina")
	d = await _correr(m, 0, KEY_D, 0.4)
	_ok(d > 40, "después: J1 con D vuelve a ir a la derecha (%.0f px)" % d)
	m.queue_free()
	await process_frame
	# la PC: confundida al principio, después se acostumbra y sigue jugando bien
	P.modo = P.Modo.CPU
	var goles := [0, 0]
	for k in 4:
		P.equipo_j = Vector2i(0, k * 4); P.equipo_r = Vector2i(0, k * 4 + 2)
		var mm = load("res://scenes/partido/partido.tscn").instantiate()
		root.add_child(mm)
		mm.jugadores[0].cpu = true
		mm._fin_recibimiento()
		var n := 0
		while mm.estado != "fin" and n < 120 * 240:
			if mm.estado == "juego" and mm.evento == "":
				mm.evento = "invertidos"; mm.evento_t = 10.0; mm.proximo_evento = 999.0
			await physics_frame
			n += 1
		print("  PC vs PC con invertidos seguidos: %d-%d" % [mm.jugadores[0].goles, mm.jugadores[1].goles])
		_ok(mm.estado == "fin", "el partido %d termina" % k)
		goles[0] += mm.jugadores[0].goles; goles[1] += mm.jugadores[1].goles
		mm.queue_free()
		await process_frame
	_ok(goles[0] + goles[1] > 0, "la PC igual hace goles (%d en total)" % (goles[0] + goles[1]))
	P.opciones.especial = false
	print("TODO OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
