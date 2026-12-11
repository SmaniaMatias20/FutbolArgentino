class_name Escudo
extends Control
## Escudo de un equipo. Si hay assets/escudos/<id>.png lo usa; si no, dibuja un escudo
## genérico con los colores del club y sus iniciales (no imita ningún escudo real).

var equipo: Dictionary = {}

func _draw():
	dibujar(self, Rect2(Vector2.ZERO, size), equipo)

static var _cache := {}

static func textura(e: Dictionary) -> Texture2D:
	if e.is_empty():
		return null
	if not _cache.has(e.id):
		var ruta := "res://assets/escudos/%s.png" % e.id
		_cache[e.id] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _cache[e.id]

static func iniciales(nombre: String) -> String:
	var salteo := ["de", "del", "la", "las", "los", "y", "el", "fc", "club"]
	var out := ""
	for p in nombre.replace("(", " ").replace(")", " ").replace(".", " ").split(" ", false):
		if p.to_lower() in salteo or p == "'s":
			continue
		out += p.substr(0, 1).to_upper()
		if out.length() >= 3:
			break
	return out

static func dibujar(ci: CanvasItem, r: Rect2, e: Dictionary):
	if e.is_empty():
		return
	var tex := textura(e)
	if tex:
		ci.draw_texture_rect(tex, r, false)
		return
	var c1 := Color(e.c1)
	var c2 := Color(e.c2)
	var w := r.size.x
	var h := r.size.y
	var o := r.position
	var forma := PackedVector2Array([o + Vector2(0.08 * w, 0.06 * h), o + Vector2(0.92 * w, 0.06 * h), o + Vector2(0.92 * w, 0.55 * h),
		o + Vector2(0.5 * w, 0.97 * h), o + Vector2(0.08 * w, 0.55 * h)])
	ci.draw_colored_polygon(forma, c1)
	# banda diagonal con el color secundario
	var banda := PackedVector2Array([o + Vector2(0.08 * w, 0.30 * h), o + Vector2(0.35 * w, 0.06 * h), o + Vector2(0.62 * w, 0.06 * h),
		o + Vector2(0.08 * w, 0.62 * h)])
	ci.draw_colored_polygon(Geometry2D.intersect_polygons(banda, forma)[0] if not Geometry2D.intersect_polygons(banda, forma).is_empty() else banda, c2)
	ci.draw_polyline(forma + PackedVector2Array([forma[0]]), Color("0c1020"), maxf(1.5, w / 26.0))
	var f: Font = ThemeDB.fallback_font
	var tam := int(h * 0.3)
	var txt := iniciales(e.nombre)
	var pos := o + Vector2(0, h * 0.58)
	var texto_col := Color.WHITE if c1.get_luminance() < 0.6 else Color("0c1020")
	ci.draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, w, tam, maxi(2, tam / 5), Color("0c1020") if texto_col == Color.WHITE else Color.WHITE)
	ci.draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, w, tam, texto_col)
