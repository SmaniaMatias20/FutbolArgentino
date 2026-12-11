extends SceneTree
## Prueba la gravedad lunar del modo Especial: altura de salto, pelota, límites y partidos enteros.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_lunar.gd

var fallas := 0

func _ok(c: bool, txt: String):
	print(("  ok   " if c else "  FALLA ") + txt)
	if not c: fallas += 1

func _initialize():
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.CPU
	P.opciones.especial = true
	P.equipo_j = Vector2i(0, 0); P.equipo_r = Vector2i(0, 5)
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m._fin_recibimiento()
	for i in 240: await physics_frame
	var j: Dictionary = m.jugadores[0]
	j.cpu = false
	# 1) altura del salto, normal y lunar
	var alturas := {}
	for ev in ["", "lunar"]:
		m.evento = ev; m.evento_t = 99.0; m.proximo_evento = 999.0
		while not j.en_piso: await physics_frame
		var piso: float = j.pos.y
		j.vel.y = -m.VEL_SALTO * j.fisico; j.en_piso = false
		var tope := piso
		var n := 0
		while n < 1200:
			await physics_frame
			n += 1
			tope = minf(tope, j.pos.y)
			if j.en_piso and n > 5: break
		alturas[ev] = [piso - tope, n / 120.0, tope]
	print("  salto normal %.0f px (%.2f s) · lunar %.0f px (%.2f s), tope y=%.0f (techo %.0f)" % [alturas[""][0], alturas[""][1], alturas["lunar"][0], alturas["lunar"][1], alturas["lunar"][2], -m.extra])
	_ok(alturas["lunar"][0] > alturas[""][0] * 2.0, "en la luna se salta mucho más alto")
	_ok(alturas["lunar"][2] > -m.extra + 40, "el jugador no se sale de la pantalla por arriba")
	_ok(alturas["lunar"][1] < 3.5, "el salto lunar no dura una eternidad")
	# 2) la pelota flota más: tiempo en el aire desde la misma patada
	var vuelos := {}
	m.jugadores[1].cpu = false   # quietos y lejos, para que nadie toque la pelota
	m.jugadores[0].pos.x = 150; m.jugadores[1].pos.x = m.W - 150
	for ev in ["", "lunar"]:
		m.evento = ev
		var p: Dictionary = m.pelota
		p.pos = Vector2(m.W / 2.0, m.SUELO - m.BR - 2); p.vel = Vector2(0, -700)
		var n := 0
		var tope: float = p.pos.y
		await physics_frame
		while n < 2400:
			await physics_frame
			n += 1
			tope = minf(tope, p.pos.y)
			if p.vel.y >= 0.0: break   # llegó a lo más alto
		vuelos[ev] = [n / 120.0, tope]
	print("  pelota hasta lo más alto: normal %.2f s · lunar %.2f s (tope lunar y=%.0f)" % [vuelos[""][0], vuelos["lunar"][0], vuelos["lunar"][1]])
	_ok(vuelos["lunar"][0] > vuelos[""][0] * 1.4, "la pelota flota más en la luna")
	_ok(vuelos["lunar"][1] >= -m.extra, "la pelota rebota en el techo y no se escapa")
	# 3) al terminar vuelve la gravedad normal
	m.evento = "lunar"; m.evento_t = 0.01; m.proximo_evento = 999.0
	m._mover_eventos(0.1)
	_ok(m.evento == "", "el evento termina y vuelve la gravedad")
	m.queue_free()
	await process_frame
	# 4) partidos enteros CPU vs CPU con gravedad lunar todo el tiempo
	var raros := 0
	for k in 6:
		P.equipo_j = Vector2i(0, k * 3); P.equipo_r = Vector2i(0, k * 3 + 1)
		var mm = load("res://scenes/partido/partido.tscn").instantiate()
		root.add_child(mm)
		mm.jugadores[0].cpu = true
		mm._fin_recibimiento()
		var n := 0
		var quieta := 0.0
		var peor_quieta := 0.0
		while mm.estado != "fin" and n < 120 * 240:
			if mm.estado == "juego":
				mm.evento = "lunar"; mm.evento_t = 99.0; mm.proximo_evento = 999.0
			await physics_frame
			n += 1
			var pp: Dictionary = mm.pelota
			if is_nan(pp.pos.x) or is_nan(pp.pos.y) or pp.pos.x < -50 or pp.pos.x > mm.W + 50 or pp.pos.y > mm.SUELO + 5 or pp.pos.y < -mm.extra - 5:
				raros += 1
				if raros < 6: print("    raro pelota ", pp.pos, " ", mm.estado)
			for jj in mm.jugadores:
				if jj.pos.y > mm.SUELO + 2 or jj.pos.y < -mm.extra + mm.CABEZA.y or jj.pos.x < 0 or jj.pos.x > mm.W:
					raros += 1
					if raros < 6: print("    raro jugador ", jj.pos, " ", mm.estado)
			if mm.estado == "juego" and pp.vel.length() < 5.0 and pp.pos.y < mm.SUELO - mm.BR - 20:
				quieta += 1.0 / 120
				peor_quieta = maxf(peor_quieta, quieta)
			else:
				quieta = 0.0
		print("  partido %d: %d-%d en %.0f s · pelota trabada en el aire máx %.1f s" % [k, mm.jugadores[0].goles, mm.jugadores[1].goles, n / 120.0, peor_quieta])
		_ok(mm.estado == "fin", "el partido %d termina" % k)
		_ok(peor_quieta < 3.0, "la pelota no queda trabada arriba (partido %d)" % k)
		mm.queue_free()
		await process_frame
	_ok(raros == 0, "pelota y jugadores siempre dentro de la cancha (%d cuadros raros)" % raros)
	P.opciones.especial = false
	print("TODO OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
