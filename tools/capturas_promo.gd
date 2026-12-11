extends SceneTree
## Capturas para redes: partidos PC vs PC en distintas canchas, equipos, horarios y climas (modo Normal).
## Guarda en la carpeta dada (por defecto /tmp/promo) un PNG por partido, en el momento con más acción.
## xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tools/capturas_promo.gd -- carpeta

# [local, visitante, horario (0 noche, 1 día, 2 atardecer), clima (0 despejado, 1 lluvia, 2 nieve, 3 viento, 4 tormenta)]
const TOMAS := [
	[6, 22, 0, 0], [22, 21, 1, 1], [21, 15, 2, 3], [15, 24, 0, 2],
	[19, 23, 0, 4], [23, 26, 1, 0], [24, 14, 2, 1], [29, 10, 1, 3],
]

func _initialize():
	var salida := "/tmp/promo"
	if OS.get_cmdline_user_args().size() > 0:
		salida = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(salida)
	var P = root.get_node("Partida")
	await process_frame
	var info := []
	for n in TOMAS.size():
		var tm: Array = TOMAS[n]
		seed(1000 + n)
		P.modo = P.Modo.CPU
		P.opciones.especial = false
		P.equipo_j = Vector2i(0, tm[0]); P.equipo_r = Vector2i(0, tm[1])
		P.estadio = 0
		P.ajustes.horario = tm[2]; P.ajustes.clima = tm[3]; P.ajustes.publico = 0
		var m = load("res://scenes/partido/partido.tscn").instantiate()
		root.add_child(m)
		m.jugadores[0].cpu = true
		for i in 60: await process_frame
		m._fin_recibimiento()
		var mejor := INF
		for i in 60 * 11:
			await process_frame
			if m.panel_controles: m.panel_controles.visible = false
			if i < 60 * 4 or m.estado != "juego" or m.cartel_t > 0.0:
				continue
			# más acción: la pelota en el aire, cerca de un jugador
			var p: Dictionary = m.pelota
			var d := INF
			for j in m.jugadores:
				d = minf(d, p.pos.distance_to(j.pos + Vector2(0, -40)))
			var valor := d - clampf(m.SUELO - p.pos.y, 0, 200) * 0.5
			if valor < mejor - 5:
				mejor = valor
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/%d.png" % [salida, n + 1])
		info.append("%d|%s|%s|%s|%s|%s" % [n + 1, P.equipo(P.equipo_j).nombre, P.equipo(P.equipo_r).nombre, P.nombre_estadio(), P.HORARIOS[tm[2]], P.CLIMAS[tm[3]]])
		m.queue_free()
		for i in 5: await process_frame
	var f := FileAccess.open(salida + "/info.txt", FileAccess.WRITE)
	f.store_string("\n".join(info))
	f.close()
	quit()
