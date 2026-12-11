class_name GrillaEquipos
extends Control
## Grilla con los equipos de una división, con pestaña de división (◀ nombre ▶).
## La usan la selección (un equipo) y "Armar la Copa" (varios marcados).
## Teclado: el dueño llama a mover(); mouse/dedo: se maneja acá.

signal elegido(v: Vector2i)
signal cambio

const COLS := 4
const CELDA := Vector2(268, 31)
const ARRIBA := 44.0

var division := 0
var cursor := 0
var marcados := {}       # Vector2i -> true
var bloqueados := {}     # Vector2i -> true (no se pueden desmarcar)
var fuente: Font
var activa := true       # false: el foco del teclado está afuera (botones), no se resalta el cursor

func _ready():
	fuente = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	size = Vector2(COLS * (CELDA.x + 6), ARRIBA + 9 * (CELDA.y + 3))
	mouse_filter = Control.MOUSE_FILTER_STOP

func equipos() -> Array:
	return Partida.divisiones[division].equipos

func actual() -> Vector2i:
	return Vector2i(division, cursor)

func ir_a(v: Vector2i):
	division = v.x
	cursor = v.y
	queue_redraw()
	cambio.emit()

func cambiar_division(d: int):
	division = wrapi(division + d, 0, Partida.divisiones.size())
	cursor = 0
	queue_redraw()
	cambio.emit()

## ¿Moverse en dy (±1) saldría de la grilla? Para pasar el foco a los botones de arriba o abajo.
func en_borde(dy: int) -> bool:
	if dy < 0:
		return cursor < COLS
	return cursor + COLS >= equipos().size()

func mover(dx: int, dy: int):
	var n := equipos().size()
	var nuevo := cursor + dx + dy * COLS
	if dx != 0 and (nuevo < 0 or nuevo >= n):
		cambiar_division(dx)
		if dx < 0:
			cursor = equipos().size() - 1
		return
	cursor = clampi(nuevo, 0, n - 1)
	queue_redraw()
	cambio.emit()

func _celda(i: int) -> Rect2:
	return Rect2(Vector2((i % COLS) * (CELDA.x + 6), ARRIBA + (i / COLS) * (CELDA.y + 3)), CELDA)

func _gui_input(ev: InputEvent):
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = ev.position
	if p.y < ARRIBA:
		cambiar_division(-1 if p.x < size.x / 2 else 1)
		return
	for i in equipos().size():
		if _celda(i).has_point(p):
			cursor = i
			queue_redraw()
			cambio.emit()
			elegido.emit(actual())
			return

func _draw():
	var ancho := size.x
	draw_style_box(Estilo.caja(Estilo.AZUL, Estilo.ORO, 3, 10), Rect2(ancho / 2 - 260, 0, 520, 36))
	draw_string(fuente, Vector2(ancho / 2 - 250, 26), "◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.ORO)
	draw_string(fuente, Vector2(ancho / 2 + 232, 26), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Estilo.ORO)
	draw_string(fuente, Vector2(ancho / 2 - 220, 26), Partida.divisiones[division].nombre.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 440, 19, Color.WHITE)
	var eq := equipos()
	for i in eq.size():
		var r := _celda(i)
		var v := Vector2i(division, i)
		var activo := i == cursor and activa
		var marcado := marcados.has(v)
		var fondo := Color(Estilo.AZUL, 0.92)
		if marcado:
			fondo = Color("1f5a2e")
		draw_style_box(Estilo.caja(fondo, Estilo.ORO if activo else Estilo.AZUL_BORDE, 3 if activo else 1, 6), r)
		Escudo.dibujar(self, Rect2(r.position + Vector2(4, 2), Vector2(29, 29)), eq[i])
		var nombre: String = eq[i].nombre
		var tam := 14 if nombre.length() < 24 else 11
		draw_string(fuente, r.position + Vector2(38, 22), nombre, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 62, tam, Color.WHITE)
		if marcado:
			draw_string(fuente, r.position + Vector2(r.size.x - 22, 23), "✓" if not bloqueados.has(v) else "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Estilo.ORO)
