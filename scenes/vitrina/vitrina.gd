extends Control
## Vitrina de trofeos: cada título ganado (Partida.vitrina), del más nuevo al más viejo, con el
## escudo y el nombre del equipo que se usó, la fecha y el torneo. Flechas eligen, Esc vuelve.

const TROFEOS := {copa = "res://assets/trofeos/copa_argentina.png", liga = "res://assets/trofeos/liga_profesional.png"}
const NOMBRES := {copa = "COPA ARGENTINA", liga = "LIGA PROFESIONAL"}
const COLS := 7
const FILAS := 2
const ITEM := Vector2(150, 232)
const ORIGEN := Vector2(27, 116)
const SEP := Vector2(8, 12)

var fuente: Font
var texturas := {}
var lista: Array = []
var cursor := 0
var lienzo: Control

func _ready():
	fuente = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	for k in TROFEOS:
		if ResourceLoader.exists(TROFEOS[k]):
			texturas[k] = load(TROFEOS[k])
	lista = Partida.vitrina.duplicate()
	lista.reverse()   # lo más nuevo primero
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.35)
	Estilo.cinta(self, "VITRINA DE TROFEOS", 46, 560, 28)
	var copas := lista.filter(func(e): return e.tipo == "copa").size()
	var ligas := lista.size() - copas
	add_child(Estilo.etiqueta("%d %s  ·  %d %s" % [copas, "COPA ARGENTINA" if copas == 1 else "COPAS ARGENTINAS", ligas, "LIGA PROFESIONAL" if ligas == 1 else "LIGAS PROFESIONALES"],
		18, Vector2(0, 80), Vector2(1152, 30), Estilo.ORO))
	lienzo = Control.new()
	lienzo.size = Vector2(1152, 648)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibujar)
	add_child(lienzo)
	Estilo.boton_volver(self, _volver, "MENÚ")
	Estilo.ayuda(self, [["FLECHAS", "Elegir trofeo"], ["ESC", "Volver al menú"]] if not lista.is_empty() else [["ESC", "Volver al menú"]])

func _rect(i: int) -> Rect2:
	var k := i % (COLS * FILAS)
	return Rect2(ORIGEN + Vector2((k % COLS) * (ITEM.x + SEP.x), (k / COLS) * (ITEM.y + SEP.y)), ITEM)

func _dibujar():
	if lista.is_empty():
		_dibujar_vacia()
		return
	var por_pagina := COLS * FILAS
	var pagina := cursor / por_pagina
	var paginas := ceili(lista.size() / float(por_pagina))
	for i in range(pagina * por_pagina, mini(lista.size(), (pagina + 1) * por_pagina)):
		_dibujar_trofeo(lista[i], _rect(i), i == cursor)
	if paginas > 1:
		lienzo.draw_string(fuente, Vector2(0, 606), "◀◀   PÁGINA %d DE %d   ▶▶" % [pagina + 1, paginas], HORIZONTAL_ALIGNMENT_CENTER, 1152, 14, Color(1, 1, 1, 0.8))

func _dibujar_trofeo(e: Dictionary, r: Rect2, sel: bool):
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.88), Estilo.ORO if sel else Estilo.AZUL_BORDE, 4 if sel else 2, 10), r)
	# estante
	lienzo.draw_rect(Rect2(r.position.x + 8, r.position.y + 146, r.size.x - 16, 5), Color("8a5a2b"))
	lienzo.draw_rect(Rect2(r.position.x + 8, r.position.y + 151, r.size.x - 16, 2), Color("4a2e14"))
	var tex: Texture2D = texturas.get(e.tipo)
	if tex:
		var alto := 136.0
		var ancho := tex.get_width() * alto / tex.get_height()
		if sel:   # brillo detrás del elegido
			lienzo.draw_circle(r.position + Vector2(r.size.x / 2, 76), 58, Color(Estilo.ORO, 0.18))
		lienzo.draw_texture_rect(tex, Rect2(r.position.x + (r.size.x - ancho) / 2, r.position.y + 10, ancho, alto), false)
	# dificultad en la que se ganó (los títulos viejos no la tienen)
	var d: int = int(e.get("dificultad", -1))
	if d >= 0:
		var txt: String = Partida.DIFICULTADES[d][0]
		var chip := Rect2(r.position.x + r.size.x / 2 - 40, r.position.y + 128, 80, 18)
		lienzo.draw_style_box(Estilo.caja(Color(Partida.COLORES_DIFICULTAD[d]), Color(0, 0, 0, 0.5), 1, 9), chip)
		lienzo.draw_string(fuente, chip.position + Vector2(0, 14), txt, HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 12, Color("10183a"))
	# el equipo con el que se ganó
	var eq := {id = e.equipo, nombre = e.nombre, c1 = e.c1, c2 = e.c2}
	Escudo.dibujar(lienzo, Rect2(r.position + Vector2(r.size.x / 2 - 18, 158), Vector2(36, 36)), eq)
	var nombre: String = e.nombre
	lienzo.draw_string(fuente, r.position + Vector2(4, 210), nombre, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, 13 if nombre.length() < 17 else 10, Color.WHITE)
	var abajo: String = NOMBRES.get(e.tipo, "")
	if e.get("fecha", "") != "":
		var f: PackedStringArray = e.fecha.split("-")
		abajo = "%s/%s/%s" % [f[2], f[1], f[0]]
	lienzo.draw_string(fuente, r.position + Vector2(4, 226), abajo, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, 11, Estilo.ORO if e.tipo == "liga" else Estilo.CELESTE)

func _dibujar_vacia():
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.9), Estilo.AZUL_BORDE, 3, 12), Rect2(140, 124, 872, 452))
	var x := 576.0 - 170
	for k in ["copa", "liga"]:
		var tex: Texture2D = texturas.get(k)
		if tex:
			var alto := 230.0
			var ancho := tex.get_width() * alto / tex.get_height()
			lienzo.draw_texture_rect(tex, Rect2(x - ancho / 2, 160, ancho, alto), false, Color(0.12, 0.13, 0.2, 0.85))
			lienzo.draw_string(fuente, Vector2(x - 150, 420), NOMBRES[k], HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color(1, 1, 1, 0.6))
		x += 340
	lienzo.draw_string(fuente, Vector2(0, 490), "Todavía no ganaste ningún trofeo.", HORIZONTAL_ALIGNMENT_CENTER, 1152, 22, Color.WHITE)
	lienzo.draw_string(fuente, Vector2(0, 524), "Salí campeón de la Copa Argentina o de la Liga Profesional y van a quedar acá, con el equipo que usaste.", HORIZONTAL_ALIGNMENT_CENTER, 1152, 15, Color(1, 1, 1, 0.75))

func _mover(d: int):
	if lista.is_empty():
		return
	cursor = clampi(cursor + d, 0, lista.size() - 1)
	lienzo.queue_redraw()

func _unhandled_input(ev: InputEvent):
	if ev.is_action_pressed("ui_right"): _mover(1)
	elif ev.is_action_pressed("ui_left"): _mover(-1)
	elif ev.is_action_pressed("ui_down"): _mover(COLS)
	elif ev.is_action_pressed("ui_up"): _mover(-COLS)
	elif ev.is_action_pressed("ui_cancel"): _volver()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var pagina := cursor / (COLS * FILAS)
		if ev.position.y > 580 and ev.position.y < 612 and lista.size() > COLS * FILAS:
			# tocar a la izquierda o a la derecha de "PÁGINA X DE Y" cambia de página
			_mover(COLS * FILAS * (-1 if ev.position.x < 576 else 1))
			return
		for i in range(pagina * COLS * FILAS, mini(lista.size(), (pagina + 1) * COLS * FILAS)):
			if _rect(i).has_point(ev.position):
				cursor = i
				lienzo.queue_redraw()

func _volver():
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(Partida.MENU)
