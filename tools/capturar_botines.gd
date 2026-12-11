extends SceneTree
## Graba cuadros de un partido CPU vs CPU con botines de color (necesita pantalla: xvfb-run).
## godot --path . --fixed-fps 60 -s tools/capturar_botines.gd -- carpeta_salida [botin]

var salida := "/tmp/botines"

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: salida = args[0]
	DirAccess.make_dir_recursive_absolute(salida)
	var P = root.get_node("Partida")
	await process_frame
	P.modo = P.Modo.CPU
	P.equipo_j = Vector2i(0, 6)
	P.equipo_r = Vector2i(0, 22)
	P.estadio = 0
	P.ajustes.clima = 0
	P.ajustes.horario = 0
	P.opciones.botin = int(args[1]) if args.size() > 1 else 1
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	m.jugadores[0].cpu = true
	for i in 120: await process_frame
	m._fin_recibimiento()
	for i in 60: await process_frame
	for n in 150:
		await process_frame
		await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var j: Dictionary = m.jugadores[0]
		img.save_png("%s/f%03d_%d_%d.png" % [salida, n, int(j.pos.x), int(j.pos.y)])
	P.opciones.botin = 0
	quit()
