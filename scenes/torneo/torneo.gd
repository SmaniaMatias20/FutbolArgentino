extends Control
## Pantalla del torneo en curso: tabla de la liga o cruces de la Copa, el próximo partido
## y los resultados de la última fecha/ronda.

var fuente: Font
var botones: Array[Panel] = []
var acciones: Array[Callable] = []
var elegido := 0
var t := 0.0
var lienzo: Control

func _ready():
	Partida.terminar_desafio()   # si venías de un desafío, vuelven tus ajustes
	fuente = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	if Partida.torneo.is_empty():
		_ir(Partida.MENU)
		return
	Partida.retomar_torneo()   # por si en el medio se jugó un partido suelto
	Estilo.fondo(self, load("res://assets/fondos/menu.png"), 0.35)
	lienzo = Control.new()
	lienzo.size = Vector2(1152, 648)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibujar)
	add_child(lienzo)
	var tor: Dictionary = Partida.torneo
	var defs := []
	if tor.campeon >= 0:
		defs = [["MENÚ", func(): Partida.abandonar_torneo(); _ir(Partida.MENU)]]
	elif tor.tipo == "copa" and tor.eliminado:
		defs = [["VER CÓMO SIGUE", _simular_resto], ["MENÚ", func(): _ir(Partida.MENU)]]
	elif Partida.mi_partido().is_empty():
		defs = [["SIMULAR FECHA (LIBRE)", func(): Partida.simular_fecha(); _ir(Partida.TORNEO)], ["MENÚ", func(): _ir(Partida.MENU)]]
	else:
		defs = [["¡A LA CANCHA!", func(): _ir(Partida.PARTIDO)], ["ABANDONAR", _abandonar], ["MENÚ", func(): _ir(Partida.MENU)]]
	for i in defs.size():
		var b := Estilo.boton(defs[i][0], "▶", Vector2(390, 44), 19)
		b.position = Vector2(724, 450 + i * 52)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		var f: Callable = defs[i][1]
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				f.call())
		b.mouse_entered.connect(func(): _marcar(i))
		add_child(b)
		botones.append(b)
		acciones.append(f)
	_marcar(0)
	Estilo.ayuda(self, [["↑ ↓", "Elegir"], ["ENTER", "Aceptar"], ["ESC", "Volver al menú"]])
	Estilo.boton_volver(self, func(): _ir(Partida.MENU), "MENÚ")

var _abandonar_confirmado := false
func _abandonar():
	if not _abandonar_confirmado:
		_abandonar_confirmado = true
		(botones[1].get_node("texto") as Label).text = "¿SEGURO? TOCÁ DE NUEVO"
		return
	Partida.abandonar_torneo()
	_ir(Partida.MENU)

func _simular_resto():
	while Partida.torneo.campeon < 0:
		Partida.simular_fecha()
	_ir(Partida.TORNEO)

func _marcar(i: int):
	elegido = wrapi(i, 0, botones.size())
	for k in botones.size():
		Estilo.marcar(botones[k], k == elegido)

func _process(dt: float):
	t += dt
	if lienzo:
		lienzo.queue_redraw()

func _unhandled_input(ev: InputEvent):
	if botones.is_empty():
		return
	if ev.is_action_pressed("ui_down"): _marcar(elegido + 1)
	elif ev.is_action_pressed("ui_up"): _marcar(elegido - 1)
	elif ev.is_action_pressed("ui_accept"): acciones[elegido].call()
	elif ev.is_action_pressed("ui_cancel"): _ir(Partida.MENU)

func _ir(escena: String):
	if get_viewport():
		get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(escena)

# ------------------------------------------------------------------ dibujo

func _texto(pos: Vector2, s: String, tam: int, col := Color.WHITE, ancho := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT):
	lienzo.draw_string_outline(fuente, pos, s, al, ancho, tam, 4, Estilo.TINTA)
	lienzo.draw_string(fuente, pos, s, al, ancho, tam, col)

func _eq(i: int) -> Dictionary:
	return Partida.equipo(Partida.torneo.equipos[i])

func _dibujar():
	var tor: Dictionary = Partida.torneo
	if tor.is_empty():
		return
	# título
	lienzo.draw_style_box(Estilo.caja(Estilo.AZUL, Estilo.ORO, 4, 12), Rect2(276, 8, 600, 48))
	var cab: String = Partida.ronda_nombre().to_upper() if tor.campeon < 0 else tor.nombre.to_upper() + " · TERMINADO"
	_texto(Vector2(276, 42), cab + " · " + Partida.DIFICULTADES[Partida.dificultad_torneo()][0], 22, Estilo.ORO, 600, HORIZONTAL_ALIGNMENT_CENTER)
	if tor.tipo == "liga":
		_dibujar_tabla(Rect2(20, 66, 680, 572))
	else:
		_dibujar_cruces(Rect2(20, 66, 680, 572))
	_dibujar_panel(Rect2(712, 66, 420, 372))

func _dibujar_tabla(r: Rect2):
	var tor: Dictionary = Partida.torneo
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.9), Estilo.AZUL_BORDE, 3, 10), r)
	var pos := Partida.posiciones()
	var n := pos.size()
	var fila := minf(17.0, (r.size.y - 34) / n)
	var tam := 13 if fila >= 15 else 11
	var y := r.position.y + 24
	var cols := [["#", 8], ["EQUIPO", 34], ["PJ", 400], ["G", 440], ["E", 474], ["P", 508], ["DG", 548], ["PTS", 604]]
	for c in cols:
		_texto(Vector2(r.position.x + c[1], y), c[0], 13, Estilo.CELESTE)
	y += 6
	for k in n:
		var i: int = pos[k]
		var td: Dictionary = tor.tabla[i]
		var yy := y + (k + 1) * fila
		if i == tor.mio:
			lienzo.draw_rect(Rect2(r.position.x + 4, yy - fila + 3, r.size.x - 8, fila), Color(Estilo.ORO, 0.3))
		elif k % 2 == 0:
			lienzo.draw_rect(Rect2(r.position.x + 4, yy - fila + 3, r.size.x - 8, fila), Color(1, 1, 1, 0.05))
		var col := Estilo.ORO if i == tor.mio else Color.WHITE
		if k == 0 and tor.campeon >= 0:
			col = Estilo.VERDE
		Escudo.dibujar(lienzo, Rect2(r.position.x + 32, yy - fila + 4, fila - 2, fila - 2), _eq(i))
		var vals := [str(k + 1), _eq(i).nombre, str(td.pj), str(td.pg), str(td.pe), str(td.pp), "%+d" % (td.gf - td.gc), str(Partida.puntos(i))]
		for c in cols.size():
			var x: float = r.position.x + cols[c][1] + (20 if c == 1 else 0)
			_texto(Vector2(x, yy), vals[c], tam, col, 340 if c == 1 else -1)

func _dibujar_cruces(r: Rect2):
	var tor: Dictionary = Partida.torneo
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.9), Estilo.AZUL_BORDE, 3, 10), r)
	var lista: Array = tor.cruces if tor.campeon < 0 else []
	if tor.campeon >= 0:
		_texto(r.position + Vector2(0, 220), "CAMPEÓN DE LA COPA ARGENTINA", 26, Estilo.ORO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		# la copa y el escudo del campeón, lado a lado
		_trofeo("res://assets/trofeos/copa_argentina.png", Rect2(r.position + Vector2(r.size.x / 2 - 150, 230), Vector2(110, 200)))
		Escudo.dibujar(lienzo, Rect2(r.position + Vector2(r.size.x / 2 - 10, 260), Vector2(140, 140)), _eq(tor.campeon))
		_texto(r.position + Vector2(0, 470), _eq(tor.campeon).nombre.to_upper(), 30, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var dos_cols := lista.size() > 8
	var por_col := ceili(lista.size() / 2.0) if dos_cols else lista.size()
	var fila := minf(48.0, (r.size.y - 20) / por_col)
	var ancho := r.size.x / (2.0 if dos_cols else 1.0)
	var tam := 12 if dos_cols else 17
	for k in lista.size():
		var p: Array = lista[k]
		var cx := r.position.x + (k / por_col) * ancho + 8
		var cy := r.position.y + 12 + (k % por_col) * fila
		var mio: bool = p[0] == tor.mio or p[1] == tor.mio
		if mio:
			lienzo.draw_rect(Rect2(cx - 4, cy, ancho - 8, fila - 2), Color(Estilo.ORO, 0.3 + sin(t * 4) * 0.1))
		var e := fila - 6
		Escudo.dibujar(lienzo, Rect2(cx, cy + 2, e, e), _eq(p[0]))
		Escudo.dibujar(lienzo, Rect2(cx + ancho - 16 - e, cy + 2, e, e), _eq(p[1]))
		var col := Estilo.ORO if mio else Color.WHITE
		var mitad := (ancho - 16 - 2 * e) / 2 - 14
		_texto(Vector2(cx + e + 4, cy + fila * 0.62), _eq(p[0]).nombre, tam, col, mitad)
		_texto(Vector2(cx + e + mitad + 4, cy + fila * 0.62), "vs", tam, Estilo.CELESTE, 28, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(cx + e + mitad + 32, cy + fila * 0.62), _eq(p[1]).nombre, tam, col, mitad, HORIZONTAL_ALIGNMENT_RIGHT)

## Trofeo (assets/trofeos/) dentro del rectángulo, sin deformarlo. Las texturas quedan guardadas:
## si se cargaran solo dentro del dibujo, se liberarían antes de mostrarse (salen blancas).
var _texturas := {}
func _trofeo(ruta: String, r: Rect2):
	if not _texturas.has(ruta):
		_texturas[ruta] = load(ruta) if ResourceLoader.exists(ruta) else null
	var tex: Texture2D = _texturas[ruta]
	if tex == null:
		return
	var esc := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var tam := tex.get_size() * esc
	lienzo.draw_texture_rect(tex, Rect2(r.position + (r.size - tam) / 2, tam), false)

func _dibujar_panel(r: Rect2):
	var tor: Dictionary = Partida.torneo
	lienzo.draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.92), Estilo.ORO, 3, 10), r)
	var x := r.position.x
	var y := r.position.y
	var mp := Partida.mi_partido()
	if tor.campeon >= 0:
		var gane: bool = tor.campeon == tor.mio
		_texto(Vector2(x, y + 50), "¡SALISTE CAMPEÓN!" if gane else "Campeón: " + _eq(tor.campeon).nombre, 22 if gane else 17, Estilo.ORO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if gane:   # tu trofeo al lado del escudo
			var ruta := "res://assets/trofeos/%s.png" % ("liga_profesional" if tor.tipo == "liga" else "copa_argentina")
			_trofeo(ruta, Rect2(x + r.size.x / 2 - 110, y + 70, 74, 140))
			Escudo.dibujar(lienzo, Rect2(x + r.size.x / 2 - 20, y + 80, 120, 120), _eq(tor.campeon))
			var d := Partida.dificultad_torneo()
			_texto(Vector2(x, y + 228), "Ganado en dificultad " + Partida.DIFICULTADES[d][0], 17, Color(Partida.COLORES_DIFICULTAD[d]), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			Escudo.dibujar(lienzo, Rect2(x + r.size.x / 2 - 60, y + 80, 120, 120), _eq(tor.campeon))
		if tor.tipo == "liga":
			var puesto: int = Partida.posiciones().find(tor.mio) + 1
			_texto(Vector2(x, y + 252), "Terminaste %dº con %d puntos" % [puesto, Partida.puntos(tor.mio)], 17, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif not mp.is_empty():
		_texto(Vector2(x, y + 30), "PRÓXIMO PARTIDO", 16, Estilo.CELESTE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		Escudo.dibujar(lienzo, Rect2(x + 40, y + 46, 100, 100), _eq(tor.mio))
		Escudo.dibujar(lienzo, Rect2(x + r.size.x - 140, y + 46, 100, 100), _eq(mp[0]))
		_texto(Vector2(x, y + 108), "VS", 30, Estilo.ORO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x + 10, y + 192), Partida.estrellas(tor.equipos[tor.mio]), 17, Estilo.ORO, 180, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x + r.size.x - 190, y + 192), Partida.estrellas(tor.equipos[mp[0]]), 17, Estilo.ORO, 180, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x + 10, y + 170), _eq(tor.mio).nombre, 14, Color.WHITE, 180, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x + r.size.x - 190, y + 170), _eq(mp[0]).nombre, 14, Color.WHITE, 180, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x, y + 218), ("De local · " if mp[1] else "De visitante · ") + Partida.nombre_estadio() + " · Público %d%%" % int(round(Partida.asistencia() * 100)), 13, Estilo.CELESTE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif tor.tipo == "copa" and tor.eliminado:
		_texto(Vector2(x, y + 60), "QUEDASTE AFUERA", 24, Color("ff7a6a"), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_texto(Vector2(x, y + 60), "Esta fecha tenés libre", 20, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# resultados de la última fecha/ronda
	var res: Array = tor.resultados
	if res.is_empty():
		return
	var y0 := y + (282 if tor.campeon >= 0 else 246)   # con campeón, debajo de la dificultad y el puesto
	_texto(Vector2(x, y0), "ÚLTIMOS RESULTADOS", 13, Estilo.CELESTE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# primero el del jugador, después algunos más
	var orden := res.duplicate()
	orden.sort_custom(func(a, b): return int(a[0] == tor.mio or a[1] == tor.mio) > int(b[0] == tor.mio or b[1] == tor.mio))
	for k in mini(orden.size(), 4 if tor.campeon >= 0 else 6):
		var q: Array = orden[k]
		var mio: bool = q[0] == tor.mio or q[1] == tor.mio
		var col := Estilo.ORO if mio else Color.WHITE
		var yy := y0 + 20 + k * 19
		_texto(Vector2(x + 10, yy), _eq(q[0]).nombre, 12, col, 170, HORIZONTAL_ALIGNMENT_RIGHT)
		_texto(Vector2(x + 180, yy), "%d - %d" % [q[2], q[3]], 13, col, 60, HORIZONTAL_ALIGNMENT_CENTER)
		_texto(Vector2(x + 240, yy), _eq(q[1]).nombre, 12, col, 170)
