extends Control
## Menú principal: modos de juego y opciones. Teclado (↑ ↓ Enter, Esc vuelve), mouse o dedo.

const PRINCIPAL := ["desafio", "cpu", "versus", "liga", "copa", "vitrina", "opciones", "salir"]
const OPCIONES := ["dificultad", "tiempo", "hinchada", "efectos", "temblor", "pantalla", "controles", "volver"]
const ICONOS := {desafio = "⚑", temblor = "≈", continuar_liga = "▶", continuar_copa = "▶", cpu = "●", versus = "◆", liga = "≣", copa = "★", vitrina = "♛", opciones = "≡", salir = "✕",
	dificultad = "≡", tiempo = "◷", hinchada = "♫", efectos = "♪", pantalla = "□", controles = "✚", volver = "◀"}
const ANCHO := 440.0
const ALTO := 44.0
const PASO := 48.0
const CONTROLES_TXT := """MOVERSE: ← → o A D   ·   SALTAR: ↑ o W
PATEAR: ESPACIO o J   ·   PODER: E, K o X   ·   PAUSA: ESC

2 JUGADORES
J1: A D mover · W saltar · ESPACIO/F patear · E/G poder
J2: ← → mover · ↑ saltar · ENTER/. patear · SHIFT/- poder

JOYSTICK: palanca mover · A saltar · X/B patear · Y/RB poder"""

var items: Array = []
var botones: Array[Panel] = []
var elegido := 0
var en_opciones := false
var subtitulo: Label
var cartel_controles: Control
var cartel_es_desafio := false
var ayuda: HBoxContainer

func _ready():
	Partida.terminar_desafio()   # si venías de un desafío, vuelven tus ajustes
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.92)
	Estilo.logo(self, Vector2(576, 104), 0.6)
	subtitulo = Estilo.etiqueta("", 18, Vector2(0, 178), Vector2(1152, 30), Estilo.ORO)
	add_child(subtitulo)
	if Partida.total_titulos() > 0:
		add_child(Estilo.etiqueta("★ TÍTULOS: %d" % Partida.total_titulos(), 17, Vector2(892, 14), Vector2(240, 30), Estilo.ORO, HORIZONTAL_ALIGNMENT_RIGHT))
	ayuda = Estilo.ayuda(self, [])
	_armar()

func _armar():
	for b in botones:
		b.queue_free()
	botones.clear()
	items = OPCIONES.duplicate() if en_opciones else PRINCIPAL.duplicate()
	if OS.has_feature("mobile"):   # en el celular siempre es pantalla completa y se juega tocando
		items = items.filter(func(k): return not k in ["pantalla", "controles"])
		# 2 jugadores necesita dos joysticks (el táctil es solo del jugador 1)
		if Input.get_connected_joypads().size() < 2:
			items.erase("versus")
	if not en_opciones:
		for tipo in ["copa", "liga"]:   # quedan liga arriba y copa abajo
			if Partida.hay_torneo_en_curso(tipo):
				items.push_front("continuar_" + tipo)
	subtitulo.text = "OPCIONES" if en_opciones else ""
	if en_opciones:
		Estilo.ayuda_llenar(ayuda, [["↑ ↓", "Elegir"], ["◀ ▶", "Cambiar valor"], ["ENTER", "Aceptar"], ["ESC", "Volver al menú"]])
	else:
		Estilo.ayuda_llenar(ayuda, [["↑ ↓", "Elegir"], ["ENTER", "Aceptar"], ["CLIC", "También con el mouse"]])
	var y0 := 214.0
	var paso := minf(PASO, 392.0 / items.size())   # con muchas opciones (torneos en curso) se juntan un poco
	for i in items.size():
		var b := Estilo.boton("", ICONOS.get(items[i], "●"), Vector2(ANCHO, minf(ALTO, paso - 4)), 19)
		b.position = Vector2(576 - ANCHO / 2, y0 + i * paso)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(_click.bind(i))
		b.mouse_entered.connect(func(): elegido = i; _pintar())
		add_child(b)
		botones.append(b)
	elegido = clampi(elegido, 0, items.size() - 1)
	_pintar()

func _textos() -> Dictionary:
	var racha := Partida.racha_actual()
	var desafio := "DESAFÍO DEL DÍA" + ("  ✔" if Partida.desafio_cumplido_hoy() else "  ●") + ("   RACHA %d" % racha if racha > 0 else "")
	return {desafio = desafio, continuar_liga = "CONTINUAR LIGA", continuar_copa = "CONTINUAR COPA",
		cpu = "PARTIDO VS PC", versus = "2 JUGADORES", liga = "TORNEO DE LIGA", copa = "COPA ARGENTINA",
		vitrina = "VITRINA",
		opciones = "OPCIONES", salir = "SALIR",
		dificultad = "DIFICULTAD: ◀ %s ▶" % Partida.DIFICULTADES[Partida.opciones.dificultad][0],
		tiempo = "TIEMPO: ◀ %d SEG ▶" % Partida.duracion(),
		hinchada = "HINCHADA: ◀ %s ▶" % Partida.texto_volumen("hinchada"),
		efectos = "EFECTOS: ◀ %s ▶" % Partida.texto_volumen("efectos"),
		temblor = "TEMBLOR DE CÁMARA: ◀ %s ▶" % Partida.TEMBLORES[Partida.nivel_temblor()][0],
		pantalla = "PANTALLA: ◀ %s ▶" % ("COMPLETA" if Partida.opciones.get("pantalla_completa", false) else "VENTANA"),
		controles = "CONTROLES", volver = "VOLVER"}

func _pintar():
	var t := _textos()
	for i in botones.size():
		(botones[i].get_node("texto") as Label).text = t[items[i]]
		_estilo(botones[i], i == elegido)

## Barras como en el boceto del menú: azul noche con borde celeste; la elegida, dorada.
func _estilo(b: Panel, sel: bool):
	Estilo.marcar(b, sel)
	b.scale = Vector2(1.04, 1.04) if sel else Vector2.ONE
	var caja := Estilo.caja(Color("f5c518") if sel else Color("0b1a4a", 0.95), Color("fff1a8") if sel else Color("5aa8f0"), 3, 22)
	caja.shadow_color = Color(0, 0, 0, 0.45)
	caja.shadow_size = 6
	caja.shadow_offset = Vector2(0, 3)
	b.add_theme_stylebox_override("panel", caja)

func _click(ev: InputEvent, i: int):
	if cartel_controles:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		elegido = i
		# en las opciones, tocar la mitad izquierda baja el valor y la derecha lo sube
		_activar(-1 if ev.position.x < 210 else 1)

func _unhandled_input(ev: InputEvent):
	if cartel_controles and cartel_es_desafio:
		if ev.is_action_pressed("ui_accept") or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
			Partida.empezar_desafio()
			_ir(Partida.PARTIDO)
		elif ev.is_action_pressed("ui_cancel") or (ev is InputEventMouseButton and ev.pressed):
			cartel_controles.queue_free()
			cartel_controles = null
			cartel_es_desafio = false
			_armar()
			get_viewport().set_input_as_handled()
		return
	if cartel_controles:
		if ev.is_action_pressed("ui_accept") or ev.is_action_pressed("ui_cancel") or (ev is InputEventMouseButton and ev.pressed):
			cartel_controles.queue_free()
			cartel_controles = null
			_armar()
			get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("ui_down"):
		elegido = (elegido + 1) % items.size(); _pintar()
	elif ev.is_action_pressed("ui_up"):
		elegido = (elegido - 1 + items.size()) % items.size(); _pintar()
	elif ev.is_action_pressed("ui_left") and en_opciones:
		_activar(-1)
	elif ev.is_action_pressed("ui_right") and en_opciones:
		_activar(1)
	elif ev.is_action_pressed("ui_accept"):
		_activar(1)
	elif ev.is_action_pressed("ui_cancel") and en_opciones:
		_abrir_opciones(false)

func _abrir_opciones(si: bool):
	en_opciones = si
	elegido = 0
	_armar()
	if not si:
		elegido = items.find("opciones")
		_pintar()

func _activar(d: int):
	match items[elegido]:
		"desafio":
			_mostrar_desafio()
		"cpu":
			Partida.modo = Partida.Modo.CPU; _ir(Partida.SELECCION)
		"versus":
			Partida.modo = Partida.Modo.VERSUS; _ir(Partida.SELECCION)
		"liga":
			Partida.modo = Partida.Modo.LIGA; _ir(Partida.SELECCION)
		"copa":
			Partida.modo = Partida.Modo.COPA; _ir(Partida.SELECCION)
		"continuar_liga":
			Partida.modo = Partida.Modo.LIGA; _ir(Partida.TORNEO)
		"continuar_copa":
			Partida.modo = Partida.Modo.COPA; _ir(Partida.TORNEO)
		"vitrina":
			_ir(Partida.VITRINA)
		"opciones":
			_abrir_opciones(true)
		"volver":
			_abrir_opciones(false)
		"dificultad":
			Partida.opciones.dificultad = wrapi(Partida.opciones.dificultad + d, 0, Partida.DIFICULTADES.size())
			Partida.guardar(); _pintar()
		"tiempo":
			Partida.opciones.tiempo = wrapi(Partida.opciones.tiempo + d, 0, Partida.TIEMPOS.size())
			Partida.guardar(); _pintar()
		"hinchada", "efectos":
			Partida.cambiar_volumen(items[elegido], d)
			Partida.guardar(); _pintar()
		"temblor":
			Partida.opciones.temblor = wrapi(Partida.nivel_temblor() + d, 0, Partida.TEMBLORES.size())
			Partida.guardar(); _pintar()
			if Partida.temblor() > 0.0 and OS.has_feature("mobile"):
				Input.vibrate_handheld(int(120 * Partida.temblor()))   # para sentir cómo queda
		"pantalla":
			Partida.opciones.pantalla_completa = not Partida.opciones.get("pantalla_completa", false)
			Partida.aplicar_pantalla()
			Partida.guardar(); _pintar()
		"controles":
			_mostrar_controles()
		"salir":
			get_tree().quit()

func _mostrar_controles():
	Estilo.ayuda_llenar(ayuda, [["ENTER", "Cerrar"], ["ESC", "Cerrar"]])
	cartel_controles = Control.new()
	cartel_controles.size = Vector2(1152, 648)
	add_child(cartel_controles)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.6)
	oscuro.size = cartel_controles.size
	cartel_controles.add_child(oscuro)
	var p := Estilo.panel(Vector2(146, 150), Vector2(860, 360), Estilo.ORO)
	cartel_controles.add_child(p)
	p.add_child(Estilo.etiqueta("CONTROLES", 26, Vector2(0, 14), Vector2(860, 40), Estilo.ORO))
	p.add_child(Estilo.etiqueta(CONTROLES_TXT, 17, Vector2(20, 60), Vector2(820, 250)))
	p.add_child(Estilo.etiqueta("Enter, Esc o tocá para volver", 14, Vector2(0, 318), Vector2(860, 30), Color(1, 1, 1, 0.7)))
	move_child(ayuda.get_parent().get_child(ayuda.get_index() - 1), -1)   # la barra de ayuda queda arriba del cartel
	move_child(ayuda, -1)

## Cartel del desafío del día: qué hay que hacer, en qué condiciones y la racha. Enter juega.
func _mostrar_desafio():
	var d := Partida.desafio_de_hoy()
	Estilo.ayuda_llenar(ayuda, [["ENTER", "Jugar"], ["ESC", "Volver"]])
	cartel_controles = Control.new()
	cartel_es_desafio = true
	cartel_controles.size = Vector2(1152, 648)
	add_child(cartel_controles)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.6)
	oscuro.position = Vector2(-600, -400)   # tapa toda la pantalla, aunque sea más alta o ancha que 1152x648
	oscuro.size = Vector2(2400, 1600)
	oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel_controles.add_child(oscuro)
	var p := Estilo.panel(Vector2(146, 120), Vector2(860, 420), Estilo.ORO)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel_controles.add_child(p)
	var fecha: Dictionary = Time.get_date_dict_from_system()
	p.add_child(Estilo.etiqueta("DESAFÍO DEL DÍA · %02d/%02d" % [fecha.day, fecha.month], 26, Vector2(0, 14), Vector2(860, 40), Estilo.ORO))
	p.add_child(Estilo.etiqueta("%s  vs  %s" % [Partida.equipo(d.yo).nombre.to_upper(), Partida.equipo(d.rival).nombre.to_upper()], 24, Vector2(0, 74), Vector2(860, 40)))
	var obj := Estilo.etiqueta(Partida.texto_desafio(d), 21, Vector2(30, 128), Vector2(800, 64), Estilo.CELESTE)
	obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(obj)
	p.add_child(Estilo.etiqueta(Partida.detalles_desafio(d), 17, Vector2(0, 204), Vector2(860, 30), Color(1, 1, 1, 0.85)))
	var racha := Partida.racha_actual()
	var estado := "✔ Ya lo cumpliste hoy" if Partida.desafio_cumplido_hoy() else ("¡No cortes la racha!" if racha > 0 else "Cumplilo para empezar una racha")
	p.add_child(Estilo.etiqueta("RACHA: %d %s" % [racha, "día" if racha == 1 else "días"], 30, Vector2(0, 250), Vector2(860, 44), Estilo.ORO))
	p.add_child(Estilo.etiqueta("Mejor racha: %d · Cumplidos: %d" % [int(Partida.desafios.mejor), int(Partida.desafios.total)], 16, Vector2(0, 296), Vector2(860, 26), Color(1, 1, 1, 0.75)))
	p.add_child(Estilo.etiqueta(estado, 18, Vector2(0, 326), Vector2(860, 30)))
	p.add_child(Estilo.etiqueta("ENTER o tocá para jugar  ·  ESC para volver", 15, Vector2(0, 378), Vector2(860, 26), Color(1, 1, 1, 0.7)))
	move_child(ayuda.get_parent().get_child(ayuda.get_index() - 1), -1)
	move_child(ayuda, -1)

func _ir(escena: String):
	get_viewport().set_input_as_handled()   # antes de cambiar de escena (después el viewport es null)
	get_tree().change_scene_to_file.call_deferred(escena)
