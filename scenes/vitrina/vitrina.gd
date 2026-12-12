extends Control
## Vitrina, con dos solapas (Tab, Q/E o los gatillos del joystick cambian):
## - TROFEOS: cada título ganado (Partida.vitrina), del más nuevo al más viejo, con el escudo y el
##   nombre del equipo que se usó, la fecha y el torneo. Los clásicos ganados son plaquetas de
##   madera dibujadas acá, con los dos escudos y el resultado.
## - LOGROS: todos los de Partida.LOGROS; los conseguidos con medalla dorada y la fecha, los que
##   faltan en gris, con lo que hay que hacer para conseguirlos.
## Flechas eligen, Esc vuelve.

const TROFEOS := {copa = "res://assets/trofeos/copa_argentina.png", liga = "res://assets/trofeos/liga_profesional.png"}
const NOMBRES := {copa = "COPA ARGENTINA", liga = "LIGA PROFESIONAL", clasico = "CLÁSICO"}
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
var solapa := 0                 # 0 = trofeos, 1 = logros
var cursor_logro := 0
var ayuda: HBoxContainer
const SOLAPAS := [Rect2(346, 74, 224, 34), Rect2(582, 74, 224, 34)]
const L_COLS := 5
const L_ITEM := Vector2(212, 148)
const L_ORIGEN := Vector2(26, 120)
const L_SEP := Vector2(10, 10)

func _ready():
	Partida.terminar_desafio()   # si venías de un desafío, vuelven tus ajustes
	fuente = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	for k in TROFEOS:
		if ResourceLoader.exists(TROFEOS[k]):
			texturas[k] = load(TROFEOS[k])
	lista = Partida.vitrina.duplicate()
	lista.reverse()   # lo más nuevo primero
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # los clics y toques van a _unhandled_input
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.35)
	Estilo.cinta(self, "VITRINA", 40, 360, 28)
	lienzo = Control.new()
	lienzo.size = Vector2(1152, 648)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibujar)
	add_child(lienzo)
	Estilo.boton_volver(self, _volver, "MENÚ")
	ayuda = Estilo.ayuda(self, [])
	_cambiar_solapa(0)

func _cambiar_solapa(n: int):
	solapa = n
	Estilo.ayuda_llenar(ayuda, [["TAB", "Trofeos / Logros"], ["FLECHAS", "Elegir"], ["ESC", "Volver al menú"]])
	lienzo.queue_redraw()

func _resumen_trofeos() -> String:
	var copas := lista.filter(func(e): return e.tipo == "copa").size()
	var clasicos := lista.filter(func(e): return e.tipo == "clasico").size()
	var ligas := lista.size() - copas - clasicos
	var r := "%d %s  ·  %d %s" % [copas, "COPA ARGENTINA" if copas == 1 else "COPAS ARGENTINAS", ligas, "LIGA PROFESIONAL" if ligas == 1 else "LIGAS PROFESIONALES"]
	if clasicos > 0:
		r += "  ·  %d %s" % [clasicos, "CLÁSICO" if clasicos == 1 else "CLÁSICOS"]
	return r

func _dibujar_solapas():
	var textos := ["TROFEOS (%d)" % lista.size(), "LOGROS %d/%d" % [Partida.logros.size(), Partida.LOGROS.size()]]
	for i in 2:
		var r: Rect2 = SOLAPAS[i]
		var activa := i == solapa
		lienzo.draw_style_box(Estilo.caja(Estilo.ORO if activa else Color(Estilo.AZUL, 0.9), Estilo.TINTA if activa else Estilo.AZUL_BORDE, 2, 8), r)
		lienzo.draw_string(fuente, r.position + Vector2(0, 24), textos[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Estilo.TINTA if activa else Color(1, 1, 1, 0.8))

func _rect(i: int) -> Rect2:
	var k := i % (COLS * FILAS)
	return Rect2(ORIGEN + Vector2((k % COLS) * (ITEM.x + SEP.x), (k / COLS) * (ITEM.y + SEP.y)), ITEM)

func _dibujar():
	_dibujar_solapas()
	if solapa == 1:
		_dibujar_logros()
		return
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
	else:
		lienzo.draw_string(fuente, Vector2(0, 606), _resumen_trofeos(), HORIZONTAL_ALIGNMENT_CENTER, 1152, 14, Estilo.ORO)

const L_POR_PAGINA := 15   # 5 × 3; con más logros, se pasa de página

func _rect_logro(i: int) -> Rect2:
	var j := i % L_POR_PAGINA
	return Rect2(L_ORIGEN + Vector2((j % L_COLS) * (L_ITEM.x + L_SEP.x), (j / L_COLS) * (L_ITEM.y + L_SEP.y)), L_ITEM)

func _paginas_logros() -> int:
	return ceili(Partida.LOGROS.size() / float(L_POR_PAGINA))

func _dibujar_logros():
	var pagina := cursor_logro / L_POR_PAGINA
	for i in range(pagina * L_POR_PAGINA, mini(Partida.LOGROS.size(), (pagina + 1) * L_POR_PAGINA)):
		var l: Array = Partida.LOGROS[i]
		var r := _rect_logro(i)
		var tiene: bool = Partida.logros.has(l[0])
		var sel := i == cursor_logro
		lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.9 if tiene else 0.75), Estilo.ORO if sel else Estilo.AZUL_BORDE, 4 if sel else 2, 10), r)
		# medalla: cinta y disco (dorado si se consiguió, gris si falta)
		var c := r.position + Vector2(r.size.x / 2, 44)
		var cinta1 := Color("2f6fd6") if tiene else Color("4a4f5c")
		var cinta2 := Color("f4f4f4") if tiene else Color("6a6f7c")
		lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(-18, -36), c + Vector2(-4, -36), c + Vector2(2, -10), c + Vector2(-12, -10)]), cinta1)
		lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(4, -36), c + Vector2(18, -36), c + Vector2(12, -10), c + Vector2(-2, -10)]), cinta2)
		if tiene and sel:
			lienzo.draw_circle(c, 34, Color(Estilo.ORO, 0.25))
		lienzo.draw_circle(c, 25, Color("8a6a1c") if tiene else Color("3a3e48"))
		lienzo.draw_circle(c, 22, Color("e6bf4f") if tiene else Color("5a5f6b"))
		lienzo.draw_circle(c, 17, Color("d1a63a") if tiene else Color("4e5360"))
		var icono: String = l[3] if tiene else "?"
		lienzo.draw_string(fuente, c + Vector2(-25, 7), icono, HORIZONTAL_ALIGNMENT_CENTER, 50, _tam_que_entra(icono, 20, 30), Color("4a2e08") if tiene else Color(1, 1, 1, 0.5))
		# nombre, cómo se consigue y fecha
		var nombre: String = l[1]
		lienzo.draw_string(fuente, r.position + Vector2(6, 90), nombre, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12, _tam_que_entra(nombre, 15, r.size.x - 14), Estilo.ORO if tiene else Color(1, 1, 1, 0.75))
		lienzo.draw_multiline_string(fuente, r.position + Vector2(8, 108), l[2], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 11, 2, Color(1, 1, 1, 0.85 if tiene else 0.55))
		var bola := Partida.pelota_de_logro(l[0])
		if tiene:
			var f: PackedStringArray = String(Partida.logros[l[0]]).split("-")
			var fecha := "%s/%s/%s" % [f[2], f[1], f[0]] if f.size() == 3 else ""
			if not bola.is_empty():
				fecha += "  ·  ⚽ " + bola[1]
			lienzo.draw_string(fuente, r.position + Vector2(0, 142), fecha, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Estilo.CELESTE)
		elif not bola.is_empty():
			lienzo.draw_string(fuente, r.position + Vector2(0, 142), "Premio: pelota " + bola[1].to_lower(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color(1, 0.85, 0.4, 0.8))
	var resumen := "%d DE %d LOGROS CONSEGUIDOS" % [Partida.logros.size(), Partida.LOGROS.size()]
	if _paginas_logros() > 1:
		resumen = "◀◀   PÁGINA %d DE %d   ▶▶     %s" % [pagina + 1, _paginas_logros(), resumen]
	lienzo.draw_string(fuente, Vector2(0, 606), resumen, HORIZONTAL_ALIGNMENT_CENTER, 1152, 14, Estilo.ORO)

func _dibujar_trofeo(e: Dictionary, r: Rect2, sel: bool):
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.88), Estilo.ORO if sel else Estilo.AZUL_BORDE, 4 if sel else 2, 10), r)
	# estante
	lienzo.draw_rect(Rect2(r.position.x + 8, r.position.y + 146, r.size.x - 16, 5), Color("8a5a2b"))
	lienzo.draw_rect(Rect2(r.position.x + 8, r.position.y + 151, r.size.x - 16, 2), Color("4a2e14"))
	var tex: Texture2D = texturas.get(e.tipo)
	if e.tipo == "clasico":
		if sel:
			lienzo.draw_circle(r.position + Vector2(r.size.x / 2, 76), 58, Color(Estilo.ORO, 0.18))
		_dibujar_plaqueta(e, Rect2(r.position.x + (r.size.x - 104) / 2, r.position.y + 10, 104, 132))
	elif tex:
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

## Plaqueta de un clásico ganado: escudo de madera con chapa dorada, el nombre del clásico,
## los dos escudos (el ganador a la izquierda) y el resultado.
func _dibujar_plaqueta(e: Dictionary, r: Rect2):
	var punta := r.size.y * 0.16
	var forma := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end - Vector2(0, punta),
		r.position + Vector2(r.size.x / 2, r.size.y), Vector2(r.position.x, r.end.y - punta)])
	var sombra := PackedVector2Array()
	for v in forma:
		sombra.append(v + Vector2(3, 4))
	lienzo.draw_colored_polygon(sombra, Color(0, 0, 0, 0.45))
	lienzo.draw_colored_polygon(forma, Color("7a4a22"))
	# vetas de la madera
	for i in 6:
		var y := r.position.y + 10 + i * 19
		lienzo.draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y + 3), Color("6a3d1a"), 2)
	var borde := forma.duplicate()
	borde.append(forma[0])
	lienzo.draw_polyline(borde, Color("4a2a10"), 3)
	lienzo.draw_polyline(borde, Color(Estilo.ORO, 0.85), 1)
	# chapa dorada con el nombre
	var chapa := Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, 30)
	lienzo.draw_rect(chapa, Color("d9b24a"))
	lienzo.draw_rect(chapa, Color("8a6a1c"), false, 1)
	var nombre: String = e.get("torneo", "CLÁSICO")
	var partes := nombre.split(" ", false, 1)
	var linea1: String = partes[0]
	var linea2: String = partes[1] if partes.size() > 1 else ""
	lienzo.draw_string(fuente, chapa.position + Vector2(0, 13 if linea2 != "" else 20), linea1, HORIZONTAL_ALIGNMENT_CENTER, chapa.size.x, _tam_que_entra(linea1, 10 if linea2 != "" else 11, chapa.size.x - 4), Color("3a2408"))
	if linea2 != "":
		lienzo.draw_string(fuente, chapa.position + Vector2(0, 25), linea2, HORIZONTAL_ALIGNMENT_CENTER, chapa.size.x, _tam_que_entra(linea2, 9, chapa.size.x - 4), Color("3a2408"))
	# los dos escudos
	var cx := r.position.x + r.size.x / 2
	Escudo.dibujar(lienzo, Rect2(cx - 44, r.position.y + 46, 38, 38), {id = e.equipo, nombre = e.nombre, c1 = e.c1, c2 = e.c2})
	Escudo.dibujar(lienzo, Rect2(cx + 6, r.position.y + 46, 38, 38), {id = e.get("rival", ""), nombre = e.get("rival_nombre", ""), c1 = e.get("rival_c1", "#888888"), c2 = e.get("rival_c2", "#ffffff")})
	# resultado en una chapita
	var res := Rect2(cx - 26, r.position.y + 90, 52, 18)
	lienzo.draw_rect(res, Color("d9b24a"))
	lienzo.draw_rect(res, Color("8a6a1c"), false, 1)
	lienzo.draw_string(fuente, res.position + Vector2(0, 14), e.get("resultado", ""), HORIZONTAL_ALIGNMENT_CENTER, res.size.x, 13, Color("3a2408"))

## Tamaño de letra (hasta `tam`) con el que el texto entra en `ancho`.
func _tam_que_entra(txt: String, tam: int, ancho: float) -> int:
	while tam > 6 and fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		tam -= 1
	return tam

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
	lienzo.draw_string(fuente, Vector2(0, 550), "Los clásicos que ganes también suman una plaqueta.", HORIZONTAL_ALIGNMENT_CENTER, 1152, 15, Color(1, 1, 1, 0.75))

func _mover(d: int):
	if solapa == 1:
		cursor_logro = clampi(cursor_logro + d, 0, Partida.LOGROS.size() - 1)
	elif not lista.is_empty():
		cursor = clampi(cursor + d, 0, lista.size() - 1)
	lienzo.queue_redraw()

func _unhandled_input(ev: InputEvent):
	var cols := L_COLS if solapa == 1 else COLS
	var cambia: bool = (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_TAB, KEY_Q, KEY_E]) \
		or (ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])
	if cambia:
		_cambiar_solapa(1 - solapa)
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("ui_right"): _mover(1)
	elif ev.is_action_pressed("ui_left"): _mover(-1)
	elif ev.is_action_pressed("ui_down"): _mover(cols)
	elif ev.is_action_pressed("ui_up"): _mover(-cols)
	elif ev.is_action_pressed("ui_cancel"): _volver()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		ev = make_input_local(ev)   # la pantalla puede estar corrida (Partida._centrar_pantalla)
		for i in 2:
			if SOLAPAS[i].has_point(ev.position):
				_cambiar_solapa(i)
				return
		if solapa == 1:
			if ev.position.y > 580 and ev.position.y < 612 and _paginas_logros() > 1:
				_mover(L_POR_PAGINA * (-1 if ev.position.x < 576 else 1))
				return
			var pag := cursor_logro / L_POR_PAGINA
			for i in range(pag * L_POR_PAGINA, mini(Partida.LOGROS.size(), (pag + 1) * L_POR_PAGINA)):
				if _rect_logro(i).has_point(ev.position):
					cursor_logro = i
					lienzo.queue_redraw()
			return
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
