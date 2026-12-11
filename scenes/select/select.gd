extends Control
## Selección. Amistoso / 2 jugadores: jugador → equipo → rival → equipo rival → cancha.
## Liga y Copa: jugador → equipo (después va a la tabla de la liga o a armar la copa).
## Flechas + Enter, Esc vuelve; también con mouse o tocando.

const COLS := 10
const CELDA := Vector2(92, 74)
const ORIGEN := Vector2(576 - COLS * 96 / 2.0 + 2, 300)

var pasos: Array = []
var paso := 0
var cursor := 0
var celdas: Array[Panel] = []
var grilla: GrillaEquipos
var titulo: Panel
var izq: Dictionary
var der: Dictionary
var estadio_lbl: Label
var ayuda: Label
var panel_ajustes: Control
var filas: Array[Panel] = []
var fila := 0
const FILAS := ["tiempo", "clima", "horario", "empate", "goles", "poder", "jugar"]

func _ready():
	match Partida.modo:
		Partida.Modo.LIGA, Partida.Modo.COPA:
			pasos = ["jugador", "equipo"]
		_:
			pasos = ["jugador", "equipo", "rival", "equipo_r", "cancha", "ajustes"]
	Estilo.fondo(self, load("res://assets/fondos/bombonera.png"), 0.4)
	for i in Partida.JUGADORES.size():
		var p := Panel.new()
		p.size = CELDA
		p.position = ORIGEN + Vector2((i % COLS) * 96, (i / COLS) * 80)
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(_click.bind(i))
		var t := TextureRect.new()
		t.texture = Partida.retrato(i)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.position = Vector2(4, 4)
		t.size = CELDA - Vector2(8, 8)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(t)
		add_child(p)
		celdas.append(p)
	grilla = GrillaEquipos.new()
	add_child(grilla)
	grilla.position = Vector2(576 - grilla.size.x / 2, 282)
	grilla.elegido.connect(func(_v): _confirmar())
	grilla.cambio.connect(_pintar)
	var quien_der := "JUGADOR 2" if Partida.modo == Partida.Modo.VERSUS else "CPU"
	izq = _ficha(Vector2(40, 96), "JUGADOR 1")
	der = _ficha(Vector2(1152 - 40 - 330, 96), quien_der)
	if pasos.size() == 2:
		der.panel.visible = false
	else:
		add_child(Estilo.etiqueta("VS", 64, Vector2(426, 140), Vector2(300, 80), Estilo.ORO))
	estadio_lbl = Estilo.etiqueta("", 28, Vector2(0, 400), Vector2(1152, 50), Color.WHITE)
	add_child(estadio_lbl)
	ayuda = Estilo.etiqueta("Flechas para elegir · Enter confirma · Esc vuelve", 15, Vector2(0, 614), Vector2(1152, 26), Color(1, 1, 1, 0.7))
	add_child(ayuda)
	_armar_ajustes()
	cursor = Partida.jugador
	_pintar()

func _armar_ajustes():
	panel_ajustes = Control.new()
	panel_ajustes.position = Vector2(576 - 260, 280)
	add_child(panel_ajustes)
	for i in FILAS.size():
		var b := Estilo.boton("", "", Vector2(520, 40), 19)
		b.position = Vector2(0, i * 46)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				fila = i
				if FILAS[i] == "jugar": _confirmar()
				else: _cambiar_ajuste(-1 if ev.position.x < 260 else 1))
		panel_ajustes.add_child(b)
		filas.append(b)

func _texto_ajuste(k: String) -> String:
	var a := Partida.ajustes
	match k:
		"tiempo": return "TIEMPO: ◀ %d SEG ▶" % Partida.duracion()
		"clima": return "CLIMA: ◀ %s ▶" % Partida.CLIMAS[a.clima].to_upper()
		"horario": return "HORARIO: ◀ %s ▶" % Partida.HORARIOS[a.horario].to_upper()
		"empate": return "EMPATE: ◀ %s ▶" % ("VALE" if a.empate else "NO (TIEMPO EXTRA Y GOL DE ORO)")
		"goles": return "GOL LÍMITE: ◀ %s ▶" % ("SIN LÍMITE" if a.goles == 0 else "EL PRIMERO A %d" % Partida.GOLES_LIMITE[a.goles])
		"poder": return "REMATE DE FUEGO: ◀ %s ▶" % ("SÍ" if a.poder else "NO")
	return "¡A JUGAR!"

func _cambiar_ajuste(d: int):
	var a := Partida.ajustes
	match FILAS[fila]:
		"tiempo": Partida.opciones.tiempo = wrapi(Partida.opciones.tiempo + d, 0, Partida.TIEMPOS.size())
		"clima": a.clima = wrapi(a.clima + d, 0, Partida.CLIMAS.size())
		"horario": a.horario = wrapi(a.horario + d, 0, Partida.HORARIOS.size())
		"empate": a.empate = not a.empate
		"goles": a.goles = wrapi(a.goles + d, 0, Partida.GOLES_LIMITE.size())
		"poder": a.poder = not a.poder
	Partida.guardar()
	_pintar()

func _ficha(pos: Vector2, quien: String) -> Dictionary:
	var p := Estilo.panel(pos, Vector2(330, 170))
	add_child(p)
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.position = Vector2(10, 10)
	t.size = Vector2(150, 150)
	p.add_child(t)
	p.add_child(Estilo.etiqueta(quien, 15, Vector2(170, 8), Vector2(150, 22), Estilo.CELESTE))
	var n := Estilo.etiqueta("", 22, Vector2(170, 32), Vector2(150, 34), Color.WHITE)
	p.add_child(n)
	var a := Estilo.etiqueta("", 15, Vector2(170, 64), Vector2(150, 22), Estilo.ORO)
	p.add_child(a)
	var e := Escudo.new()
	e.position = Vector2(222, 90)
	e.size = Vector2(46, 46)
	p.add_child(e)
	var eq := Estilo.etiqueta("", 13, Vector2(166, 138), Vector2(160, 26), Color.WHITE)
	eq.clip_text = true
	p.add_child(eq)
	return {panel = p, tex = t, nombre = n, apodo = a, escudo = e, equipo = eq}

func _llenar(f: Dictionary, i: int, v: Variant):
	if i < 0:
		f.tex.texture = null
		f.nombre.text = "?"
		f.apodo.text = ""
	else:
		f.tex.texture = Partida.retrato(i)
		f.nombre.text = Partida.JUGADORES[i][1]
		f.apodo.text = Partida.JUGADORES[i][2]
	if v == null:
		f.escudo.equipo = {}
		f.equipo.text = ""
	else:
		var e := Partida.equipo(v)
		f.escudo.equipo = e
		f.equipo.text = e.nombre
	f.escudo.queue_redraw()

func _pintar():
	var p: String = pasos[paso]
	if titulo:
		titulo.queue_free()
	var txt: String = {jugador = "ELEGÍ TU JUGADOR", equipo = "ELEGÍ TU EQUIPO", rival = "ELEGÍ EL RIVAL",
		equipo_r = "EQUIPO DEL RIVAL", cancha = "ELEGÍ LA CANCHA", ajustes = "AJUSTES DEL PARTIDO"}[p]
	if p == "equipo" and Partida.modo == Partida.Modo.LIGA:
		txt = "ELEGÍ TU EQUIPO (JUGÁS SU DIVISIÓN)"
	titulo = Estilo.cinta(self, txt, 46, 640 if txt.length() > 20 else 480, 26)
	var idx := pasos.find(p)
	_llenar(izq, cursor if p == "jugador" else Partida.jugador, grilla.actual() if p == "equipo" else (Partida.equipo_j if idx > 1 else null))
	if pasos.size() > 2:
		var r := -1
		if p == "rival":
			r = cursor
		elif idx > 2:
			r = Partida.rival
		_llenar(der, r, grilla.actual() if p == "equipo_r" else (Partida.equipo_r if idx > 3 or idx < 0 else null))
	var personajes: bool = p in ["jugador", "rival"]
	for i in celdas.size():
		celdas[i].visible = personajes
		var activo := i == cursor
		celdas[i].add_theme_stylebox_override("panel", Estilo.caja(Color(Estilo.AZUL, 0.9), Estilo.ORO if activo else Estilo.AZUL_BORDE, 4 if activo else 2, 8))
	grilla.visible = p in ["equipo", "equipo_r"]
	grilla.queue_redraw()
	ayuda.visible = not grilla.visible
	estadio_lbl.text = ("◀  %s  ▶" % Partida.nombre_estadio()) if p == "cancha" else ""
	panel_ajustes.visible = p == "ajustes"
	for i in filas.size():
		(filas[i].get_node("texto") as Label).text = _texto_ajuste(FILAS[i])
		Estilo.marcar(filas[i], i == fila)

func _click(ev: InputEvent, i: int):
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		cursor = i
		_confirmar()

func _input(ev: InputEvent):
	# en el paso de la cancha: tocar a los costados cambia, en el centro confirma
	if pasos[paso] == "cancha" and ev is InputEventMouseButton and ev.pressed:
		var x: float = ev.position.x
		if x < 380: _mover(-1, 0)
		elif x > 772: _mover(1, 0)
		else: _confirmar()

func _unhandled_input(ev: InputEvent):
	if ev.is_action_pressed("ui_right"): _mover(1, 0)
	elif ev.is_action_pressed("ui_left"): _mover(-1, 0)
	elif ev.is_action_pressed("ui_down"): _mover(0, 1)
	elif ev.is_action_pressed("ui_up"): _mover(0, -1)
	elif ev.is_action_pressed("ui_accept"): _confirmar()
	elif ev.is_action_pressed("ui_cancel"): _volver()

func _mover(dx: int, dy: int):
	match pasos[paso]:
		"cancha":
			if dx != 0:
				Partida.estadio = wrapi(Partida.estadio + dx, 0, Partida.ESTADIOS.size())
		"equipo", "equipo_r":
			grilla.mover(dx, dy)
			return
		"ajustes":
			if dy != 0:
				fila = wrapi(fila + dy, 0, FILAS.size())
			elif FILAS[fila] != "jugar":
				_cambiar_ajuste(dx)
				return
		_:
			cursor = wrapi(cursor + dx + dy * COLS, 0, celdas.size())
	_pintar()

func _confirmar():
	match pasos[paso]:
		"jugador":
			Partida.jugador = cursor
			grilla.ir_a(Partida.equipo_j)
		"equipo":
			Partida.equipo_j = grilla.actual()
			if Partida.modo == Partida.Modo.LIGA:
				Partida.nueva_liga()
				_ir(Partida.TORNEO)
				return
			if Partida.modo == Partida.Modo.COPA:
				_ir(Partida.ARMAR_COPA)
				return
			cursor = Partida.rival if Partida.rival != Partida.jugador else (Partida.jugador + 1) % celdas.size()
		"rival":
			if cursor == Partida.jugador:
				return
			Partida.rival = cursor
			grilla.ir_a(Partida.equipo_r)
		"equipo_r":
			if grilla.actual() == Partida.equipo_j:
				return
			Partida.equipo_r = grilla.actual()
		"ajustes":
			if FILAS[fila] != "jugar":
				fila = FILAS.size() - 1
				_pintar()
				return
			_ir(Partida.PARTIDO)
			return
	paso += 1
	_pintar()

func _volver():
	if paso == 0:
		_ir(Partida.MENU)
		return
	paso -= 1
	match pasos[paso]:
		"jugador": cursor = Partida.jugador
		"rival": cursor = Partida.rival
		"equipo": grilla.ir_a(Partida.equipo_j)
		"equipo_r": grilla.ir_a(Partida.equipo_r)
	_pintar()

func _ir(escena: String):
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(escena)
