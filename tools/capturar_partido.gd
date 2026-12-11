extends SceneTree
## Saca capturas del partido en sus distintos momentos (necesita pantalla: xvfb-run en Linux).
## godot --path . -s tools/capturar_partido.gd -- carpeta_salida

var salida := "/tmp/capturas"

func _initialize():
	for a in OS.get_cmdline_user_args():
		salida = a
	DirAccess.make_dir_recursive_absolute(salida)
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.CPU
	P.equipo_j = Vector2i(0, 6)
	P.equipo_r = Vector2i(0, 22)
	P.estadio = 0
	P.ajustes.clima = 0
	P.ajustes.horario = 0
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m.jugadores[0].cpu = true
	await _esperar(2.0)
	await _foto("1_recibimiento")
	m._fin_recibimiento()
	await _esperar(5.0)
	await _foto("2_juego")
	m._pausar(true)
	await _esperar(0.3)
	await _foto("3_pausa")
	m._pausar(false)
	m.tiempo = 0.05
	await _esperar(1.0)
	await _foto("4_fin")
	quit()

func _esperar(s: float):
	var t := 0.0
	while t < s:
		await process_frame
		t += 1.0 / 60.0

func _foto(nombre: String):
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [salida, nombre])
