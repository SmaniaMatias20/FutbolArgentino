extends Control
## Selección. Vs PC / 2 jugadores: equipo del jugador 1 → equipo rival → previa (estadio, clima,
## horario y reglas del partido). Liga y Copa: tu equipo → dificultad y duración del torneo (queda fija
## hasta terminarlo y se anota en la vitrina) → la tabla o armar la copa.
## Flechas + Enter, Esc vuelve, R elige un equipo al azar; también con mouse o tocando.

var pasos: Array = []
var paso := 0
var grilla: GrillaEquipos
var titulo: Panel
var izq: Dictionary
var der: Dictionary
var vs: Label
var azar: Panel
var ayuda: HBoxContainer
var volver_btn: Panel
var panel_previa: Control
var filas: Array[Panel] = []
var claves: Array = []
var fila := 0
var en_azar := false   # foco del teclado en el botón AL AZAR (↑ desde la primera fila de la grilla)

func _ready():
	Partida.terminar_desafio()   # si venías de un desafío, vuelven tus ajustes
	match Partida.modo:
		Partida.Modo.LIGA, Partida.Modo.COPA:
			pasos = ["equipo", "previa"]
		_:
			pasos = ["equipo", "equipo_r", "previa"]
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.45)
	grilla = GrillaEquipos.new()
	add_child(grilla)
	grilla.position = Vector2(576 - grilla.size.x / 2, 282)
	grilla.elegido.connect(func(_v): _confirmar())
	grilla.cambio.connect(_pintar)
	var quien_der := "JUGADOR 2" if Partida.modo == Partida.Modo.VERSUS else "CPU"
	izq = _ficha(Vector2(40, 96), "JUGADOR 1")
	der = _ficha(Vector2(1152 - 40 - 330, 96), quien_der)
	vs = Estilo.etiqueta("VS", 64, Vector2(426, 120), Vector2(300, 80), Estilo.ORO)
	add_child(vs)
	if _es_torneo():
		der.panel.visible = false
		vs.visible = false
	azar = Estilo.boton("AL AZAR (R)", "?", Vector2(220, 40), 17)
	azar.position = Vector2(576 - 110, 214)
	azar.mouse_filter = Control.MOUSE_FILTER_STOP
	azar.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_al_azar())
	azar.mouse_entered.connect(func(): en_azar = true; _pintar())
	azar.mouse_exited.connect(func(): en_azar = false; _pintar())
	add_child(azar)
	_armar_previa()
	ayuda = Estilo.ayuda(self, [])
	volver_btn = Estilo.boton_volver(self, _volver)
	grilla.ir_a(Partida.equipo_j)
	_pintar()

# ---------------------------------------------------------------- previa (estadio, clima y reglas)

func _armar_previa():
	panel_previa = Control.new()
	panel_previa.position = Vector2(576 - 290, 282)
	add_child(panel_previa)
	if _es_torneo():
		claves = ["modo", "pelota", "botines", "dificultad", "tiempo", "jugar"]
		panel_previa.position.y = 300
	else:
		claves = ["modo", "pelota", "botines", "estadio", "publico", "clima", "horario", "tiempo"]
		if Partida.modo == Partida.Modo.CPU:
			claves.append("dificultad")
		claves.append_array(["empate", "goles", "poder", "jugar"])
	for i in claves.size():
		var paso_fila: float = minf(36.0, 324.0 / claves.size())   # que entren todas arriba de la barra de ayuda
		var b := Estilo.boton("", "", Vector2(580, paso_fila - 4), 16)
		b.position = Vector2(0, i * paso_fila)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				fila = i
				if claves[i] == "jugar": _confirmar()
				else: _cambiar(-1 if ev.position.x < 290 else 1))
		b.mouse_entered.connect(func(): fila = i; _pintar())
		panel_previa.add_child(b)
		filas.append(b)
	(filas[-1].get_node("icono") as Label).text = "▶"
	# dibujito de la pelota elegida en su fila
	bola_icono = TextureRect.new()
	bola_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bola_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bola_icono.position = Vector2(548, 2)
	bola_icono.size = Vector2(24, 24)
	bola_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filas[claves.find("pelota")].add_child(bola_icono)

var bola_icono: TextureRect

func _texto_previa(k: String) -> String:
	var a := Partida.ajustes
	match k:
		"pelota":
			var pa := Partida.pelota_actual()
			return "PELOTA: ◀ %s ▶   (%d/%d)" % [pa[1].to_upper(), Partida.pelotas_desbloqueadas().size(), Partida.PELOTAS.size()]
		"modo": return "MODO%s: ◀ %s ▶" % [" DEL TORNEO" if _es_torneo() else "", "ESPECIAL (CON EVENTOS)" if Partida.opciones.get("especial", false) else "NORMAL"]
		"botines": return "BOTINES: ◀ %s ▶" % Partida.BOTINES[Partida.botin_actual()][0].to_upper()
		"estadio":
			var n := Partida.nombre_estadio().to_upper()
			return "ESTADIO: ◀ %s ▶" % (("DEL LOCAL · " + n) if Partida.estadio == 0 else n)
		"publico":
			var pp: int = a.get("publico", 0)
			if pp == 0: return "PÚBLICO: ◀ AUTOMÁTICO (%d%%) ▶" % int(round(Partida.asistencia() * 100))
			return "PÚBLICO: ◀ %s ▶" % ("SIN PÚBLICO" if Partida.PUBLICO[pp] == 0.0 else "ESTADIO LLENO" if Partida.PUBLICO[pp] == 1.0 else "%d%%" % int(Partida.PUBLICO[pp] * 100))
		"clima": return "CLIMA: ◀ %s ▶" % Partida.CLIMAS[a.clima].to_upper()
		"horario": return "HORARIO: ◀ %s ▶" % Partida.HORARIOS[a.horario].to_upper()
		"tiempo": return "DURACIÓN: ◀ %d SEG ▶" % Partida.duracion()
		"dificultad": return "DIFICULTAD%s: ◀ %s ▶" % [" DEL TORNEO" if _es_torneo() else "", Partida.DIFICULTADES[Partida.opciones.dificultad][0]]
		"empate": return "EMPATE: ◀ %s ▶" % ("VALE" if a.empate else "NO: ALARGUE Y GOL DE ORO")
		"goles": return "GOL LÍMITE: ◀ %s ▶" % ("SIN LÍMITE" if a.goles == 0 else "EL PRIMERO A %d" % Partida.GOLES_LIMITE[a.goles])
		"poder": return "REMATE DE FUEGO: ◀ %s ▶" % ("SÍ" if a.poder else "NO")
	if Partida.modo == Partida.Modo.LIGA: return "¡EMPEZAR LA LIGA!"
	if Partida.modo == Partida.Modo.COPA: return "ARMAR LA COPA"
	return "¡A JUGAR!"

func _cambiar(d: int):
	var a := Partida.ajustes
	match claves[fila]:
		"pelota":
			var lista := Partida.pelotas_desbloqueadas()
			var i := 0
			for k in lista.size():
				if lista[k][0] == Partida.pelota_actual()[0]:
					i = k
			Partida.opciones.pelota = lista[wrapi(i + d, 0, lista.size())][0]
		"modo": Partida.opciones.especial = not Partida.opciones.get("especial", false)
		"botines": Partida.opciones.botin = wrapi(Partida.botin_actual() + d, 0, Partida.BOTINES.size())
		"estadio": Partida.estadio = wrapi(Partida.estadio + d, 0, Partida.ESTADIOS.size())
		"publico": a.publico = wrapi(int(a.get("publico", 0)) + d, 0, Partida.PUBLICO.size())
		"clima": a.clima = wrapi(a.clima + d, 0, Partida.CLIMAS.size())
		"horario": a.horario = wrapi(a.horario + d, 0, Partida.HORARIOS.size())
		"tiempo": Partida.opciones.tiempo = wrapi(Partida.opciones.tiempo + d, 0, Partida.TIEMPOS.size())
		"dificultad": Partida.opciones.dificultad = wrapi(Partida.opciones.dificultad + d, 0, Partida.DIFICULTADES.size())
		"empate": a.empate = not a.empate
		"goles": a.goles = wrapi(a.goles + d, 0, Partida.GOLES_LIMITE.size())
		"poder": a.poder = not a.poder
		_: return
	Partida.guardar()
	_pintar()

# ---------------------------------------------------------------- fichas de los equipos

func _ficha(pos: Vector2, quien: String) -> Dictionary:
	var p := Estilo.panel(pos, Vector2(330, 170))
	add_child(p)
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = Vector2(6, 10)
	t.size = Vector2(150, 150)
	p.add_child(t)
	p.add_child(Estilo.etiqueta(quien, 15, Vector2(166, 8), Vector2(156, 22), Estilo.CELESTE))
	var s := Estilo.etiqueta("", 14, Vector2(166, 30), Vector2(156, 18), Estilo.ORO)   # nivel del club
	p.add_child(s)
	var e := Escudo.new()
	e.position = Vector2(219, 50)
	e.size = Vector2(50, 50)
	p.add_child(e)
	var n := Estilo.etiqueta("", 16, Vector2(162, 98), Vector2(164, 44), Color.WHITE)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(n)
	var d := Estilo.etiqueta("", 12, Vector2(162, 140), Vector2(164, 22), Estilo.ORO)
	d.clip_text = true
	p.add_child(d)
	return {panel = p, tex = t, escudo = e, nombre = n, division = d, estrellas = s}

func _llenar(f: Dictionary, v: Variant):
	if v == null:
		f.tex.texture = null
		f.escudo.equipo = {}
		f.nombre.text = "?"
		f.division.text = ""
		f.estrellas.text = ""
	else:
		var e := Partida.equipo(v)
		f.tex.texture = Partida.foto_de(e)
		f.escudo.equipo = e
		f.nombre.text = e.nombre
		f.division.text = Partida.divisiones[v.x].nombre
		f.estrellas.text = Partida.estrellas(v)
	f.escudo.queue_redraw()

# ---------------------------------------------------------------- pantalla

func _pintar():
	var p: String = pasos[paso]
	if titulo:
		titulo.queue_free()
	var txt: String = {equipo = "ELEGÍ TU EQUIPO", equipo_r = "ELEGÍ EL RIVAL", previa = "PREVIA DEL PARTIDO"}[p]
	if p == "previa" and _es_torneo():
		txt = "LIGA PROFESIONAL: DIFICULTAD" if Partida.modo == Partida.Modo.LIGA else "COPA ARGENTINA: DIFICULTAD"
	if p == "equipo" and Partida.modo == Partida.Modo.LIGA:
		txt = "ELEGÍ TU EQUIPO (JUGÁS SU DIVISIÓN)"
	elif p == "equipo" and Partida.modo == Partida.Modo.VERSUS:
		txt = "JUGADOR 1: ELEGÍ TU EQUIPO"
	elif p == "equipo_r" and Partida.modo == Partida.Modo.VERSUS:
		txt = "JUGADOR 2: ELEGÍ TU EQUIPO"
	titulo = Estilo.cinta(self, txt, 46, 640 if txt.length() > 20 else 480, 26)
	move_child(volver_btn, -1)   # adelante de las franjas de la cinta
	_llenar(izq, grilla.actual() if p == "equipo" else Partida.equipo_j)
	if not _es_torneo():
		_llenar(der, grilla.actual() if p == "equipo_r" else (Partida.equipo_r if p == "previa" else null))
	var eligiendo: bool = p in ["equipo", "equipo_r"]
	grilla.visible = eligiendo
	grilla.queue_redraw()
	azar.visible = eligiendo
	en_azar = en_azar and eligiendo
	Estilo.marcar(azar, en_azar)
	grilla.activa = not en_azar
	(volver_btn.get_node("texto") as Label).text = "MENÚ" if paso == 0 else "VOLVER"
	var esc := "Volver al menú" if paso == 0 else "Paso anterior"
	if eligiendo:
		Estilo.ayuda_llenar(ayuda, [["FLECHAS", "Elegir equipo"], ["◀ ▶", "En los bordes: otra división"], ["ENTER", "Confirmar"], ["R o ↑", "Al azar"], ["ESC", esc]])
	else:
		Estilo.ayuda_llenar(ayuda, [["↑ ↓", "Elegir"], ["◀ ▶", "Cambiar valor"], ["ENTER", "Empezar" if _es_torneo() else "¡A jugar!"], ["ESC", esc]])
	panel_previa.visible = p == "previa"
	if bola_icono:
		bola_icono.texture = load(Partida.ruta_pelota(Partida.pelota_actual()[0]))
	for i in filas.size():
		(filas[i].get_node("texto") as Label).text = _texto_previa(claves[i])
		Estilo.marcar(filas[i], i == fila)

func _unhandled_input(ev: InputEvent):
	if ev.is_action_pressed("ui_right"): _mover(1, 0)
	elif ev.is_action_pressed("ui_left"): _mover(-1, 0)
	elif ev.is_action_pressed("ui_down"): _mover(0, 1)
	elif ev.is_action_pressed("ui_up"): _mover(0, -1)
	elif ev.is_action_pressed("ui_accept"): _confirmar()
	elif ev.is_action_pressed("ui_cancel"): _volver()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R: _al_azar()

func _mover(dx: int, dy: int):
	match pasos[paso]:
		"equipo", "equipo_r":
			if en_azar:
				if dy > 0:
					en_azar = false
					_pintar()
				return
			if dy < 0 and grilla.en_borde(-1):
				en_azar = true
				_pintar()
				return
			grilla.mover(dx, dy)
			return
		"previa":
			if dy != 0:
				fila = wrapi(fila + dy, 0, filas.size())
			elif claves[fila] != "jugar":
				_cambiar(dx)
				return
	_pintar()

func _al_azar():
	match pasos[paso]:
		"equipo":
			grilla.ir_a(Partida.equipo_al_azar())
			_confirmar()
		"equipo_r":
			grilla.ir_a(Partida.equipo_al_azar(Partida.equipo_j))
			_confirmar()

func _confirmar():
	if en_azar and pasos[paso] in ["equipo", "equipo_r"]:
		en_azar = false
		_al_azar()
		return
	match pasos[paso]:
		"equipo":
			Partida.equipo_j = grilla.actual()
			if _es_torneo():
				fila = claves.size() - 1
			else:
				grilla.ir_a(Partida.equipo_r if Partida.equipo_r != Partida.equipo_j else Partida.equipo_al_azar(Partida.equipo_j))
		"equipo_r":
			if grilla.actual() == Partida.equipo_j:
				return   # no puede jugar contra sí mismo
			Partida.equipo_r = grilla.actual()
			fila = filas.size() - 1   # cursor en "¡A JUGAR!": Enter dos veces y a la cancha
		"previa":
			if claves[fila] != "jugar":
				fila = filas.size() - 1
				_pintar()
				return
			if Partida.modo == Partida.Modo.LIGA:
				Partida.nueva_liga()   # guarda la dificultad elegida en el torneo
				_ir(Partida.TORNEO)
			elif Partida.modo == Partida.Modo.COPA:
				_ir(Partida.ARMAR_COPA)   # la copa toma la dificultad al armarse
			else:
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
		"equipo": grilla.ir_a(Partida.equipo_j)
		"equipo_r": grilla.ir_a(Partida.equipo_r)
	_pintar()

func _es_torneo() -> bool:
	return Partida.modo in [Partida.Modo.LIGA, Partida.Modo.COPA]

func _ir(escena: String):
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(escena)
