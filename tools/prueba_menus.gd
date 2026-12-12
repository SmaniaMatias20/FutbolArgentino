extends SceneTree
## Recorre los menús con el teclado (como un jugador) y verifica a qué pantalla se llega.
## godot --headless --path . -s tools/prueba_menus.gd

var fallas := 0

func _initialize():
	await process_frame
	change_scene_to_file("res://scenes/menu/menu.tscn")
	await _esperar(20)
	_ver("menu", "arranca en el menú")
	# Desafío del día (primera opción): Enter abre el cartel, Esc lo cierra
	await _tecla(KEY_ENTER)
	_ver_cond(current_scene.cartel_es_desafio, "DESAFÍO DEL DÍA abre su cartel")
	await _tecla(KEY_ESCAPE)
	_ver_cond(current_scene.cartel_controles == null, "Esc cierra el cartel del desafío")
	# Partido vs PC: segunda opción -> selección
	await _tecla(KEY_DOWN)
	await _tecla(KEY_ENTER)
	_ver("select", "PARTIDO VS PC abre la selección")
	# elegir equipo, rival y lo que pida, con Enter, hasta llegar al partido
	for i in 8:
		if _escena() == "partido":
			break
		await _tecla(KEY_ENTER)
	_ver("partido", "con Enter se llega al partido")
	# Esc pausa, y salir al menú
	await _esperar(30)
	await _tecla(KEY_ESCAPE)
	var m = current_scene
	_ver_cond(m.estado == "pausa", "Esc pausa el partido")
	await _tecla(KEY_ESCAPE)
	_ver_cond(m.estado != "pausa", "Esc de nuevo sigue jugando")
	await _tecla(KEY_ESCAPE)
	for i in 3:
		await _tecla(KEY_DOWN)
	await _tecla(KEY_ENTER)
	await _esperar(10)
	_ver("menu", "SALIR AL MENÚ vuelve al menú")
	# Vitrina y volver
	for i in 5:
		await _tecla(KEY_DOWN)
	await _tecla(KEY_ENTER)
	await _esperar(10)
	_ver("vitrina", "VITRINA abre la vitrina")
	await _tecla(KEY_ESCAPE)
	await _esperar(10)
	_ver("menu", "Esc vuelve de la vitrina al menú")
	# Desafío: Enter en el cartel arranca el partido del desafío
	await _tecla(KEY_ENTER)
	await _tecla(KEY_ENTER)
	await _esperar(20)
	_ver("partido", "Enter en el cartel del desafío arranca el partido")
	_ver_cond(root.get_node("Partida").desafio_activo, "el partido es el del desafío")
	print("\n%s" % ("TODO OK" if fallas == 0 else "%d FALLAS" % fallas))
	quit()

func _escena() -> String:
	return current_scene.scene_file_path.get_file().get_basename() if current_scene else ""

func _tecla(k: Key):
	for presionada in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = presionada
		Input.parse_input_event(ev)
		await _esperar(3)
	await _esperar(8)

func _esperar(n: int):
	for i in n:
		await process_frame

func _ver(escena: String, que: String):
	_ver_cond(_escena() == escena, que + " (está en: %s)" % _escena())

func _ver_cond(ok: bool, que: String):
	print(("  OK    " if ok else "  FALLA ") + que)
	if not ok:
		fallas += 1
