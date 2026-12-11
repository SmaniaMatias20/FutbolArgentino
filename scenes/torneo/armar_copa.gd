extends Control
## Armar la Copa Argentina: el jugador elige los participantes (Partida.EQUIPOS_COPA) de las divisiones visibles.
## Su equipo ya está adentro (★). Enter/clic marca o desmarca. Con ↓ desde la última fila se pasa
## a los botones de abajo (◀ ▶ elige, Enter aprieta, ↑ vuelve a la grilla).

var grilla: GrillaEquipos
var contador: Label
var botones: Array[Panel] = []
var acciones: Array[Callable] = []
var en_botones := false
var boton := 3   # el foco arranca en EMPEZAR cuando se baja a los botones

func _ready():
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.4)
	Estilo.cinta(self, "ARMÁ LA COPA ARGENTINA", 40, 560, 28)
	contador = Estilo.etiqueta("", 22, Vector2(0, 76), Vector2(1152, 34), Color.WHITE)
	add_child(contador)
	grilla = GrillaEquipos.new()
	add_child(grilla)
	grilla.position = Vector2(576 - grilla.size.x / 2, 114)
	grilla.marcados[Partida.equipo_j] = true
	grilla.bloqueados[Partida.equipo_j] = true
	grilla.ir_a(Partida.equipo_j)
	grilla.elegido.connect(func(v): en_botones = false; _alternar(v))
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
		b.mouse_entered.connect(func(): _foco_botones(true, i))
		add_child(b)
		botones.append(b)
		acciones.append(f)
	Estilo.ayuda(self, [["FLECHAS", "Moverse"], ["ENTER", "Marcar / Aceptar"], ["↓", "Botones de abajo"], ["R", "Al azar"], ["F", "Empezar"], ["ESC", "Volver"]])
	Estilo.boton_volver(self, _volver)
	_pintar()

func _pintar():
	var n := grilla.marcados.size()
	contador.text = "%d / %d equipos" % [n, Partida.EQUIPOS_COPA] + ("  ✓ ¡LISTO!" if n == Partida.EQUIPOS_COPA else "")
	contador.add_theme_color_override("font_color", Estilo.VERDE if n == Partida.EQUIPOS_COPA else Color.WHITE)
	for i in botones.size():
		Estilo.marcar(botones[i], en_botones and i == boton)
	if botones.size() > 3:
		(botones[3].get_node("texto") as Label).text = "✓ EMPEZAR" if n == Partida.EQUIPOS_COPA else "EMPEZAR"
	grilla.activa = not en_botones
	grilla.queue_redraw()

func _foco_botones(si: bool, i := boton):
	en_botones = si
	boton = wrapi(i, 0, botones.size())
	_pintar()

## Con la copa completa, el foco salta solo a EMPEZAR: Enter y a jugar.
func _si_completa():
	if grilla.marcados.size() == Partida.EQUIPOS_COPA:
		_foco_botones(true, 3)

func _alternar(v: Vector2i):
	if grilla.bloqueados.has(v):
		return
	if grilla.marcados.has(v):
		grilla.marcados.erase(v)
	elif grilla.marcados.size() < Partida.EQUIPOS_COPA:
		grilla.marcados[v] = true
	_pintar()
	_si_completa()

func _toda_division():
	for i in grilla.equipos().size():
		if grilla.marcados.size() >= Partida.EQUIPOS_COPA:
			break
		grilla.marcados[Vector2i(grilla.division, i)] = true
	_pintar()
	_si_completa()

func _azar():
	var resto := Partida.todos_los_equipos().filter(func(v): return not grilla.marcados.has(v))
	resto.shuffle()
	while grilla.marcados.size() < Partida.EQUIPOS_COPA and not resto.is_empty():
		grilla.marcados[resto.pop_back()] = true
	_pintar()
	_si_completa()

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
	if en_botones and not ev.is_action_pressed("ui_cancel") and not (ev is InputEventKey and ev.physical_keycode in [KEY_D, KEY_R, KEY_L, KEY_F]):
		if ev.is_action_pressed("ui_right"): _foco_botones(true, boton + 1)
		elif ev.is_action_pressed("ui_left"): _foco_botones(true, boton - 1)
		elif ev.is_action_pressed("ui_up"): _foco_botones(false)
		elif ev.is_action_pressed("ui_accept"): acciones[boton].call()
		return
	if ev.is_action_pressed("ui_down") and grilla.en_borde(1): _foco_botones(true)
	elif ev.is_action_pressed("ui_right"): grilla.mover(1, 0)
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
