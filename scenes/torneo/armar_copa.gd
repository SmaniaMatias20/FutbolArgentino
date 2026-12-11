extends Control
## Armar la Copa Argentina: el jugador elige los participantes (Partida.EQUIPOS_COPA) de las divisiones visibles.
## Su equipo ya está adentro (★). Enter/clic marca o desmarca.

var grilla: GrillaEquipos
var contador: Label
var botones: Array[Panel] = []
var acciones: Array[Callable] = []

func _ready():
	Estilo.fondo(self, load("res://assets/fondos/bombonera.png"), 0.35)
	Estilo.cinta(self, "ARMÁ LA COPA ARGENTINA", 40, 560, 28)
	contador = Estilo.etiqueta("", 22, Vector2(0, 76), Vector2(1152, 34), Color.WHITE)
	add_child(contador)
	grilla = GrillaEquipos.new()
	add_child(grilla)
	grilla.position = Vector2(576 - grilla.size.x / 2, 114)
	grilla.marcados[Partida.equipo_j] = true
	grilla.bloqueados[Partida.equipo_j] = true
	grilla.ir_a(Partida.equipo_j)
	grilla.elegido.connect(_alternar)
	grilla.cambio.connect(_pintar)
	var defs := [["+ DIVISIÓN", "Marca toda la división", _toda_division], ["AL AZAR", "Completa al azar", _azar],
		["LIMPIAR", "Deja solo tu equipo", _limpiar], ["EMPEZAR", "", _empezar], ["VOLVER", "", _volver]]
	for i in defs.size():
		var b := Estilo.boton(defs[i][0], "", Vector2(206, 44), 18)
		b.position = Vector2(576 - 5 * 216 / 2.0 + i * 216 + 5, 548)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var f: Callable = defs[i][2]
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				f.call())
		add_child(b)
		botones.append(b)
	add_child(Estilo.etiqueta("Enter marca · D división · R al azar · L limpiar · F empezar · Esc vuelve", 14, Vector2(0, 606), Vector2(1152, 24), Color(1, 1, 1, 0.7)))
	_pintar()

func _pintar():
	var n := grilla.marcados.size()
	contador.text = "%d / %d equipos" % [n, Partida.EQUIPOS_COPA] + ("  ✓ ¡LISTO!" if n == Partida.EQUIPOS_COPA else "")
	contador.add_theme_color_override("font_color", Estilo.VERDE if n == Partida.EQUIPOS_COPA else Color.WHITE)
	if botones.size() > 3:
		Estilo.marcar(botones[3], n == Partida.EQUIPOS_COPA)
	grilla.queue_redraw()

func _alternar(v: Vector2i):
	if grilla.bloqueados.has(v):
		return
	if grilla.marcados.has(v):
		grilla.marcados.erase(v)
	elif grilla.marcados.size() < Partida.EQUIPOS_COPA:
		grilla.marcados[v] = true
	_pintar()

func _toda_division():
	for i in grilla.equipos().size():
		if grilla.marcados.size() >= Partida.EQUIPOS_COPA:
			break
		grilla.marcados[Vector2i(grilla.division, i)] = true
	_pintar()

func _azar():
	var resto := Partida.todos_los_equipos().filter(func(v): return not grilla.marcados.has(v))
	resto.shuffle()
	while grilla.marcados.size() < Partida.EQUIPOS_COPA and not resto.is_empty():
		grilla.marcados[resto.pop_back()] = true
	_pintar()

func _limpiar():
	grilla.marcados = {Partida.equipo_j: true}
	_pintar()

func _empezar():
	if grilla.marcados.size() != Partida.EQUIPOS_COPA:
		contador.text = "Faltan %d equipos (usá AL AZAR para completar)" % (Partida.EQUIPOS_COPA - grilla.marcados.size())
		contador.add_theme_color_override("font_color", Color("ff7a6a"))
		return
	Partida.nueva_copa(grilla.marcados.keys())
	_ir(Partida.TORNEO)

func _volver():
	_ir(Partida.SELECCION)

func _unhandled_input(ev: InputEvent):
	if ev.is_action_pressed("ui_right"): grilla.mover(1, 0)
	elif ev.is_action_pressed("ui_left"): grilla.mover(-1, 0)
	elif ev.is_action_pressed("ui_down"): grilla.mover(0, 1)
	elif ev.is_action_pressed("ui_up"): grilla.mover(0, -1)
	elif ev.is_action_pressed("ui_accept"): _alternar(grilla.actual())
	elif ev.is_action_pressed("ui_cancel"): _volver()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_D: _toda_division()
			KEY_R: _azar()
			KEY_L: _limpiar()
			KEY_F: _empezar()

func _ir(escena: String):
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(escena)
