extends Control
## Menú principal: modos y opciones rápidas. Teclado (↑ ↓ Enter), mouse o dedo.

var botones: Array[Panel] = []
var elegido := 0
var ITEMS := ["rapido_cpu", "rapido_vs", "cpu", "versus", "liga", "copa", "dificultad", "tiempo", "salir"]
const ICONOS := {rapido_cpu = "»", rapido_vs = "»", continuar = "▶", cpu = "●", versus = "◆", liga = "≣", copa = "★", dificultad = "≡", tiempo = "◷", salir = "✕"}

func _ready():
	Estilo.fondo(self, load("res://assets/fondos/bombonera.png"), 0.55)
	Estilo.logo(self, Vector2(576, 118), 0.68)
	if Partida.hay_torneo_en_curso():
		ITEMS.push_front("continuar")
	for i in ITEMS.size():
		var b := Estilo.boton("", ICONOS[ITEMS[i]], Vector2(380, 36), 18)
		b.position = Vector2(576 - 190, 218 + i * 40)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(_click.bind(i))
		b.mouse_entered.connect(func(): elegido = i; _pintar())
		add_child(b)
		botones.append(b)
	if Partida.total_titulos() > 0:
		add_child(Estilo.etiqueta("★ Títulos ganados: %d" % Partida.total_titulos(), 18, Vector2(0, 620), Vector2(1152, 26), Estilo.ORO))
	_pintar()

func _textos():
	var t := {continuar = "CONTINUAR " + ("LIGA" if Partida.torneo.get("tipo") == "liga" else "COPA"),
		rapido_cpu = "PARTIDO RÁPIDO VS PC", rapido_vs = "PARTIDO RÁPIDO 2 JUGADORES",
		cpu = "AMISTOSO VS PC (ELEGIR)", versus = "2 JUGADORES (ELEGIR)", liga = "TORNEO DE LIGA", copa = "COPA ARGENTINA",
		dificultad = "DIFICULTAD: " + Partida.DIFICULTADES[Partida.opciones.dificultad][0],
		tiempo = "TIEMPO: %d SEG" % Partida.duracion(), salir = "SALIR"}
	for i in botones.size():
		(botones[i].get_node("texto") as Label).text = t[ITEMS[i]]

func _pintar():
	_textos()
	for i in botones.size():
		Estilo.marcar(botones[i], i == elegido)

func _click(ev: InputEvent, i: int):
	if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		elegido = i
		_activar()

func _unhandled_input(ev: InputEvent):
	if ev.is_action_pressed("ui_down"):
		elegido = (elegido + 1) % ITEMS.size(); _pintar()
	elif ev.is_action_pressed("ui_up"):
		elegido = (elegido - 1 + ITEMS.size()) % ITEMS.size(); _pintar()
	elif ev.is_action_pressed("ui_accept"):
		_activar()

func _activar():
	match ITEMS[elegido]:
		"cpu":
			Partida.modo = Partida.Modo.CPU; _ir(Partida.SELECCION)
		"versus":
			Partida.modo = Partida.Modo.VERSUS; _ir(Partida.SELECCION)
		"rapido_cpu":
			Partida.partido_rapido(false); _ir(Partida.PARTIDO)
		"rapido_vs":
			Partida.partido_rapido(true); _ir(Partida.PARTIDO)
		"liga":
			Partida.modo = Partida.Modo.LIGA; _ir(Partida.SELECCION)
		"copa":
			Partida.modo = Partida.Modo.COPA; _ir(Partida.SELECCION)
		"continuar":
			Partida.modo = Partida.Modo.LIGA if Partida.torneo.tipo == "liga" else Partida.Modo.COPA
			_ir(Partida.TORNEO)
		"dificultad":
			Partida.opciones.dificultad = (Partida.opciones.dificultad + 1) % Partida.DIFICULTADES.size()
			Partida.guardar(); _pintar()
		"tiempo":
			Partida.opciones.tiempo = (Partida.opciones.tiempo + 1) % Partida.TIEMPOS.size()
			Partida.guardar(); _pintar()
		"salir":
			get_tree().quit()

func _ir(escena: String):
	get_viewport().set_input_as_handled()   # antes de cambiar de escena (después el viewport es null)
	get_tree().change_scene_to_file.call_deferred(escena)
