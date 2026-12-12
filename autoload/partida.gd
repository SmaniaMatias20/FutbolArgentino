extends Node
## Estado global: qué se eligió, torneos en curso (liga y Copa Argentina), opciones y guardado.

enum Modo { CPU, VERSUS, LIGA, COPA }
var modo := Modo.CPU:
	set(v):
		modo = v
		if v == Modo.LIGA: _tipo_torneo = "liga"
		elif v == Modo.COPA: _tipo_torneo = "copa"

## Estadios de la Liga Profesional: [id del club dueño, nombre]. Toman los colores del club.
## Todos usan las tribunas y canchas dibujadas (assets/cancha/), que por ahora se repiten.
const ESTADIOS_CLUBES := [
	["aldosivi", "José María Minella"], ["argentinos_juniors", "Diego Armando Maradona"],
	["atletico_tucuman", "Monumental José Fierro"], ["banfield", "Florencio Sola"],
	["barracas_central", "Claudio Chiqui Tapia"], ["belgrano", "Gigante de Alberdi"],
	["boca_juniors", "La Bombonera"], ["central_cordoba_sde", "Madre de Ciudades"],
	["defensa_y_justicia", "Norberto Tito Tomaghello"], ["deportivo_riestra", "Guillermo Laza"],
	["estudiantes_de_la_plata", "Jorge Luis Hirschi (UNO)"], ["estudiantes_de_rio_cuarto", "Antonio Candini"],
	["gimnasia_de_mendoza", "Víctor Legrotaglie"], ["gimnasia_de_la_plata", "El Bosque"],
	["huracan", "Tomás Adolfo Ducó"], ["independiente", "Libertadores de América"],
	["independiente_rivadavia", "Bautista Gargantini"], ["instituto", "Monumental de Alta Córdoba"],
	["lanus", "Ciudad de Lanús"], ["newell_s_old_boys", "Coloso Marcelo Bielsa"],
	["platense", "Ciudad de Vicente López"], ["racing_club", "El Cilindro"],
	["river_plate", "El Monumental"], ["rosario_central", "Gigante de Arroyito"],
	["san_lorenzo", "Nuevo Gasómetro"], ["sarmiento", "Eva Perón (Junín)"],
	["talleres", "Mario Alberto Kempes"], ["tigre", "José Dellagiovanna"],
	["union", "15 de Abril"], ["velez_sarsfield", "José Amalfitani"],
]

## Lista que elige la previa: primero "Estadio del local" (el del equipo que juega de local), después
## los de la Liga Profesional. Cada uno: {id, nombre, club (id del dueño o ""), c1, c2, fondo}.
var ESTADIOS: Array = []

## Equipos (data/equipos.json): divisiones con sus clubes. Un equipo se identifica con Vector2i(división, índice).
var divisiones: Array = []
var equipo_j := Vector2i(0, 6)   # Boca
var equipo_r := Vector2i(0, 22)  # River
var estadio := 0

const DIFICULTADES := [["FÁCIL", 0.2], ["NORMAL", 0.5], ["DIFÍCIL", 0.8], ["CRACK", 1.0]]
const COLORES_DIFICULTAD := ["5cc46a", "5fb6ff", "ff9a3c", "ff4d4d"]
const TIEMPOS := [30, 60, 90, 120]
## Tiempo extra si terminan empatados (no en la liga); si siguen empatados, gol de oro.
const TIEMPO_EXTRA := 30
var opciones := {dificultad = 1, tiempo = 1, tiempos_v = 2, vol_hinchada = VOLUMEN_NORMAL, vol_efectos = VOLUMEN_NORMAL}

## Volúmenes de 0 (apagado) a VOLUMEN_MAX, por separado para la hinchada y para los efectos
## (patadas, piques, silbato, gol...). VOLUMEN_NORMAL es el volumen con que se mezcló el juego;
## más arriba suena más fuerte que eso.
const VOLUMEN_MAX := 10
const VOLUMEN_NORMAL := 8

## Factor de volumen (amplitud) de "hinchada" o "efectos": 1.0 en VOLUMEN_NORMAL. Va al cuadrado
## para que cada paso se oiga parecido (el oído es logarítmico).
func volumen(cual: String) -> float:
	var n := clampi(int(opciones.get("vol_" + cual, VOLUMEN_NORMAL)), 0, VOLUMEN_MAX)
	return pow(float(n) / VOLUMEN_NORMAL, 2.0)

## Barrita para los menús: ■■■■■■■■□□, o APAGADO.
func texto_volumen(cual: String) -> String:
	var n := clampi(int(opciones.get("vol_" + cual, VOLUMEN_NORMAL)), 0, VOLUMEN_MAX)
	return "APAGADO" if n == 0 else "■".repeat(n) + "□".repeat(VOLUMEN_MAX - n)

func cambiar_volumen(cual: String, d: int):
	var n := int(opciones.get("vol_" + cual, VOLUMEN_NORMAL))
	opciones["vol_" + cual] = clampi(n + d, 0, VOLUMEN_MAX)

const ARCHIVO := "user://futbol_argentino.cfg"
const MENU := "res://scenes/menu/menu.tscn"
const SELECCION := "res://scenes/select/select.tscn"
const PARTIDO := "res://scenes/partido/partido.tscn"
const TORNEO := "res://scenes/torneo/torneo.tscn"
const ARMAR_COPA := "res://scenes/torneo/armar_copa.tscn"
const VITRINA := "res://scenes/vitrina/vitrina.tscn"

## Títulos ganados: id de equipo -> {ligas, copas}
var titulos := {}
## Vitrina: cada título ganado, con el equipo que se usó.
## Cada uno: {tipo: "copa" | "liga", torneo, equipo (id), nombre, c1, c2, fecha "AAAA-MM-DD"}.
var vitrina: Array = []
## Logros desbloqueados: id -> fecha "AAAA-MM-DD". Se ven en la vitrina, solapa LOGROS.
var logros := {}

## Logros: [id, nombre, cómo se consigue, ícono de la medalla]. Solo cuentan contra la PC.
const LOGROS := [
	["primer_triunfo", "PRIMER TRIUNFO", "Ganale un partido a la PC.", "1"],
	["arco_en_cero", "ARCO EN CERO", "Ganá un partido sin que te hagan goles.", "0"],
	["diez_a_cero", "PALIZA HISTÓRICA", "Ganá un partido 10 a 0.", "10"],
	["remontada", "REMONTADA", "Ganá un partido que ibas perdiendo por 2 goles.", "↑"],
	["gol_de_fuego", "GOL DE FUEGO", "Hacé un gol con el remate de fuego.", "⚡"],
	["bombonera", "GANAR EN LA BOMBONERA", "Ganale a Boca de visitante en la Bombonera.", "BJ"],
	["monumental", "GANAR EN EL MONUMENTAL", "Ganale a River de visitante en el Monumental.", "RP"],
	["superclasico", "SUPERCLÁSICO", "Ganá un Boca – River.", "SC"],
	["cinco_clasicos", "REY DE LOS CLÁSICOS", "Ganá 5 clásicos distintos.", "5"],
	["bajo_tormenta", "BAJO LA TORMENTA", "Ganá un partido con tormenta.", "☂"],
	["campeon", "CAMPEÓN", "Salí campeón de la liga o de la Copa Argentina.", "★"],
	["campeon_invicto", "CAMPEÓN INVICTO", "Salí campeón de la liga sin perder ningún partido.", "♛"],
	["doblete", "DOBLETE", "Ganá la liga y la Copa Argentina.", "2"],
	["campeon_crack", "CAMPEÓN CRACK", "Salí campeón en dificultad CRACK.", "C"],
	["desde_el_ascenso", "DESDE EL ASCENSO", "Ganá la Copa Argentina con un equipo del ascenso.", "↗"],
	["gol_de_cabeza", "CABECEADOR", "Hacé un gol de cabeza.", "◉"],
	["hat_trick", "HAT-TRICK", "Hacé 3 goles en un partido.", "3"],
	["goleada", "GOLEADA", "Ganá un partido por 5 goles o más de diferencia.", "5+"],
	["gol_relampago", "GOL RELÁMPAGO", "Hacé un gol a menos de 5 segundos de un saque.", "⚡"],
	["gol_de_oro", "GOL DE ORO", "Ganá un partido con gol de oro.", "Au"],
	["bajo_la_nieve", "BAJO LA NIEVE", "Ganá un partido con nieve.", "❄"],
	["contra_el_viento", "CONTRA EL VIENTO", "Ganá un partido con viento.", "≈"],
	["de_visitante", "GANAR DE VISITANTE", "Ganá un partido de liga o copa jugando de visitante.", "V"],
	["crack_vencido", "LE GANÉ AL CRACK", "Ganale a la PC en dificultad CRACK.", "C"],
	["diez_victorias", "DIEZ VICTORIAS", "Ganá 10 partidos contra la PC.", "10"],
]

## Pelotas: [id, nombre, logro que la desbloquea ("" = siempre), rebote, gravedad, roce].
## La física cambia un poco: la de básquet pica más, la de pool es pesada, la de vóley flota.
const PELOTAS := [
	["clasica", "Clásica", "", 1.0, 1.0, 1.0],
	["azul", "Azul", "primer_triunfo", 1.0, 1.0, 1.0],
	["roja", "Roja", "arco_en_cero", 1.0, 1.0, 1.0],
	["mundial", "Mundialista", "hat_trick", 1.0, 1.0, 1.0],
	["estrella", "Estrella", "gol_de_fuego", 1.05, 0.95, 1.0],
	["voley", "De vóley", "gol_de_cabeza", 1.1, 0.85, 1.0],
	["tenis", "De tenis", "gol_relampago", 1.15, 1.0, 0.9],
	["basquet", "De básquet", "goleada", 1.2, 1.05, 1.0],
	["beisbol", "De béisbol", "contra_el_viento", 0.85, 1.1, 1.1],
	["pool", "La 8 de pool", "crack_vencido", 0.7, 1.25, 1.2],
	["oro", "De oro", "campeon", 1.0, 1.0, 1.0],
]

func pelota_desbloqueada(id: String) -> bool:
	for p in PELOTAS:
		if p[0] == id:
			return p[2] == "" or logros.has(p[2])
	return false

func pelotas_desbloqueadas() -> Array:
	return PELOTAS.filter(func(p): return p[2] == "" or logros.has(p[2]))

## La pelota elegida (si dejó de estar disponible, la clásica).
func pelota_actual() -> Array:
	var id: String = opciones.get("pelota", "clasica")
	for p in PELOTAS:
		if p[0] == id and pelota_desbloqueada(id):
			return p
	return PELOTAS[0]

func ruta_pelota(id: String) -> String:
	return "res://assets/pelota/pelota.png" if id == "clasica" else "res://assets/pelota/%s.png" % id

func pelota_de_logro(id_logro: String) -> Array:
	for p in PELOTAS:
		if p[2] == id_logro:
			return p
	return []

## Contadores para logros (partidos ganados, etc.).
var contadores := {victorias = 0}

## Desbloquea un logro (si no lo tenía). Devuelve true si es nuevo.
func desbloquear(id: String) -> bool:
	if logros.has(id):
		return false
	logros[id] = Time.get_date_string_from_system()
	return true

func dificultad_partido_es_crack() -> bool:
	if modo in [Modo.LIGA, Modo.COPA] and not torneo.is_empty():
		return int(torneo.get("dificultad", opciones.dificultad)) == 3
	return int(opciones.dificultad) == 3

func logro(id: String) -> Array:
	for l in LOGROS:
		if l[0] == id:
			return l
	return []

## Al terminar un partido contra la PC (vs PC, liga o copa).
## `extra`: cabeza (bool, hizo un gol de cabeza), relampago (bool), oro (bool, se definió con gol de oro).
func revisar_logros_partido(g_mio: int, g_rival: int, perdia_por: int, clima_jugado: int, extra := {}):
	if g_mio >= 3:
		desbloquear("hat_trick")
	if extra.get("cabeza", false):
		desbloquear("gol_de_cabeza")
	if extra.get("relampago", false):
		desbloquear("gol_relampago")
	if g_mio > g_rival:
		contadores.victorias = int(contadores.get("victorias", 0)) + 1
		if contadores.victorias >= 10:
			desbloquear("diez_victorias")
		if g_mio - g_rival >= 5:
			desbloquear("goleada")
		if extra.get("oro", false):
			desbloquear("gol_de_oro")
		if clima_jugado == 2:
			desbloquear("bajo_la_nieve")
		if clima_jugado == 3:
			desbloquear("contra_el_viento")
		if dificultad_partido_es_crack():
			desbloquear("crack_vencido")
		if modo in [Modo.LIGA, Modo.COPA] and not extra.get("local", true):
			desbloquear("de_visitante")
		desbloquear("primer_triunfo")
		if g_rival == 0:
			desbloquear("arco_en_cero")
			if g_mio >= 10:
				desbloquear("diez_a_cero")
		if perdia_por >= 2:
			desbloquear("remontada")
		if clima_jugado == 4:
			desbloquear("bajo_tormenta")
		var cancha: String = _estadio_real().club
		var rival: String = equipo(equipo_r).id
		if rival == "boca_juniors" and cancha == "boca_juniors":
			desbloquear("bombonera")
		if rival == "river_plate" and cancha == "river_plate":
			desbloquear("monumental")
	_logros_desde_vitrina()
	guardar()

## Los logros que salen de lo que ya hay en la vitrina (títulos y clásicos).
func _logros_desde_vitrina():
	var tipos := {}
	var clasicos := {}
	for e in vitrina:
		tipos[e.tipo] = true
		if e.tipo == "clasico":
			clasicos[e.torneo] = true
			if e.torneo == "SUPERCLÁSICO":
				desbloquear("superclasico")
		else:
			desbloquear("campeon")
			if int(e.get("dificultad", -1)) == 3:
				desbloquear("campeon_crack")
			if e.tipo == "copa":
				var v := buscar_equipo(e.equipo)
				if v.x > 0:
					desbloquear("desde_el_ascenso")
	if tipos.has("liga") and tipos.has("copa"):
		desbloquear("doblete")
	if clasicos.size() >= 5:
		desbloquear("cinco_clasicos")

# ======================================================================== básicos

## Celular: el botón "atrás" de Android hace lo mismo que Esc (volver en los menús, pausa en el partido).
func _notification(what: int):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for apretado in [true, false]:
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = apretado
			Input.parse_input_event(ev)

## Pantallas más altas que 16:9 (stretch "expand"): los menús, armados para 1152x648, quedan
## centrados en el alto; el partido usa el alto que sobra para mostrar más estadio (partido.gd).
## Más anchas (celulares): todo queda centrado en el ancho; los fondos de los menús
## (Estilo.fondo) y el estadio del partido se estiran a los costados.
var _escena_vista: Node
const ALTO_PC := 820   # = window_height_override de project.godot

func _process(_dt: float):
	if get_tree().current_scene != _escena_vista:
		_escena_vista = get_tree().current_scene
		_centrar_pantalla()

func _centrar_pantalla():
	var vp := get_viewport()
	var sobra := maxf(0.0, vp.get_visible_rect().size.y - 648.0)
	var sobra_x := maxf(0.0, vp.get_visible_rect().size.x - 1152.0)
	var es_partido := _escena_vista != null and _escena_vista.scene_file_path == PARTIDO
	vp.canvas_transform = Transform2D(0, Vector2(sobra_x / 2, 0.0 if es_partido else sobra / 2))

func _ready():
	get_viewport().size_changed.connect(_centrar_pantalla)
	randomize()
	var f := FileAccess.open("res://data/equipos.json", FileAccess.READ)
	# solo las divisiones visibles (las ocultas quedan en el JSON para versiones futuras)
	divisiones = JSON.parse_string(f.get_as_text()).divisiones.filter(func(d): return d.get("visible", true))
	EQUIPOS_COPA = mini(64, _potencia_de_dos(todos_los_equipos().size()))
	_armar_estadios()
	cargar()
	estadio = clampi(estadio, 0, ESTADIOS.size() - 1)
	# En PC se ve siempre lo mismo que en la ventana de 1152×820: en pantalla completa (o con la
	# ventana estirada) se agranda sin recortar el estadio, con franjas a los costados si sobra.
	# En el celular queda la base de 648 de alto con "expand", para que la cancha se vea más grande
	# y los costados se llenen con más estadio (margen_x).
	if not OS.has_feature("mobile"):
		get_tree().root.content_scale_size = Vector2i(1152, ALTO_PC)
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	aplicar_pantalla()

## Pantalla completa o ventana (opción del menú). En celular y web no se toca.
func aplicar_pantalla():
	if OS.has_feature("mobile") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var completa: bool = opciones.get("pantalla_completa", false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if completa else DisplayServer.WINDOW_MODE_WINDOWED)

func equipo(v: Vector2i) -> Dictionary:
	return divisiones[v.x].equipos[v.y]

func todos_los_equipos() -> Array:
	var out := []
	for d in divisiones.size():
		for i in divisiones[d].equipos.size():
			out.append(Vector2i(d, i))
	return out

## Nivel del club: 1 a 5 estrellas dentro de su división ("nivel" en data/equipos.json; 3 si falta).
func nivel(v: Vector2i) -> int:
	return clampi(int(equipo(v).get("nivel", 3)), 1, 5)

func estrellas(v: Vector2i) -> String:
	var n := nivel(v)
	return "★".repeat(n) + "☆".repeat(5 - n)

## Cuánto aprieta la PC por cada estrella arriba o abajo de 3 y por cada división de diferencia.
const DIFICULTAD_ESTRELLA := 0.06
const DIFICULTAD_DIVISION := 0.08

## Qué tan bien juega la PC con el equipo `v` (0..1). En Liga y Copa depende del rival:
## la dificultad elegida es la de un equipo de 3 estrellas de tu división; los de más estrellas
## o de divisiones más altas juegan mejor. Sin `v` (o fuera de un torneo), la dificultad pareja.
func dificultad(v := Vector2i(-1, -1)) -> float:
	var base: float = DIFICULTADES[dificultad_torneo() if en_torneo() else opciones.dificultad][1]
	if not en_torneo():
		return base
	if v.x < 0:
		v = equipo_r
	base += (nivel(v) - 3) * DIFICULTAD_ESTRELLA + (equipo_j.x - v.x) * DIFICULTAD_DIVISION
	if modo == Modo.COPA:
		base += torneo.ronda * 0.03   # cada ronda aprieta un poco más
	else:
		base += torneo.fecha * 0.006
	return clampf(base, 0.08, 1.0)

## Modo de juego: Normal o Especial (con eventos: corte de luz, pelota pinchada, gol doble...).
## En amistosos se elige en la previa; en liga y copa se elige al crear el torneo y queda fijo.
func es_especial() -> bool:
	if en_torneo():
		return bool(torneo.get("especial", false))
	return bool(opciones.get("especial", false))

## Dificultad (índice en DIFICULTADES) del torneo en curso: se elige al empezarlo y queda fija.
func dificultad_torneo() -> int:
	return int(torneo.get("dificultad", opciones.dificultad))

func duracion() -> int:
	return TIEMPOS[opciones.tiempo]

## Jugadores dibujados genéricos (assets/jugadores/<kit>.png), por colores de camiseta.
const KITS := ["amarillo_negro", "azul_amarillo", "azul_blanco", "azul_rojo", "celeste_blanco", "marron_blanco",
	"negro_blanco", "rojo_blanco", "verde_blanco", "verde_amarillo", "verde_negro", "violeta_blanco"]
const COLORES_KIT := {amarillo = Color("f2c418"), azul = Color("1d3f8f"), rojo = Color("d21f2b"), celeste = Color("74acdf"),
	marron = Color("6b3a1e"), negro = Color("1b1b1b"), blanco = Color("f4f4f4"), verde = Color("1f8a3c"), violeta = Color("5b2a86")}
var _sprites := {}

## Jugador dibujado del equipo: el propio del club (assets/jugadores/equipos/<id>.png), si no
## el genérico de su kit y, si su kit todavía no está dibujado, el genérico de colores más parecidos.
func sprite_de(e: Dictionary) -> Texture2D:
	if _sprites.has(e.id):
		return _sprites[e.id]
	var tex: Texture2D = null
	for ruta in ["res://assets/jugadores/equipos/%s.png" % e.id, "res://assets/jugadores/%s.png" % e.get("kit", "")]:
		if ResourceLoader.exists(ruta):
			tex = load(ruta)
			break
	if tex == null:
		var mejor := INF
		var c1 := Color(e.c1)
		var c2 := Color(e.c2)
		for k in KITS:
			var partes: PackedStringArray = k.split("_")
			var d := _dist(c1, COLORES_KIT[partes[0]]) * 2.0 + _dist(c2, COLORES_KIT[partes[1]])
			var ruta := "res://assets/jugadores/%s.png" % k
			if d < mejor and ResourceLoader.exists(ruta):
				mejor = d
				tex = load(ruta)
	_sprites[e.id] = tex
	return tex

func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

## Temblor de cámara (goles, hinchada saltando) y vibración del celular: [nombre, fuerza].
const TEMBLORES := [["NO", 0.0], ["SUAVE", 0.5], ["NORMAL", 1.0], ["FUERTE", 1.6]]

func nivel_temblor() -> int:
	return clampi(int(opciones.get("temblor", 2)), 0, TEMBLORES.size() - 1)

func temblor() -> float:
	return TEMBLORES[nivel_temblor()][1]

## Botines: [nombre, color]. Color() vacío = los del sprite (negros).
const BOTINES := [["Clásicos", null], ["Fluo", Color(0.67, 1.0, 0.16)]]
var _sprites_botin := {}

func botin_actual() -> int:
	return clampi(int(opciones.get("botin", 0)), 0, BOTINES.size() - 1)

## Sprite del equipo con los botines pintados del color elegido. Usa la máscara de
## assets/jugadores/botines/ (tools/mascaras_botines.py) y conserva el sombreado del botín.
func sprite_con_botin(e: Dictionary, botin: int) -> Texture2D:
	var base := sprite_de(e)
	if base == null or botin <= 0 or botin >= BOTINES.size():
		return base
	var clave := "%s|%d" % [base.resource_path, botin]
	if _sprites_botin.has(clave):
		return _sprites_botin[clave]
	var ruta_m := base.resource_path.replace("assets/jugadores/", "assets/jugadores/botines/")
	if not ResourceLoader.exists(ruta_m):
		return base
	var img := base.get_image()
	var msk := (load(ruta_m) as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	if msk.is_compressed(): msk.decompress()
	img.convert(Image.FORMAT_RGBA8)
	msk.convert(Image.FORMAT_L8)
	if msk.get_size() != img.get_size():
		return base
	var px := img.get_data()
	var mk := msk.get_data()
	var col: Color = BOTINES[botin][1]
	for i in mk.size():
		if mk[i] > 127:
			var o := i * 4
			var l := (px[o] + px[o + 1] + px[o + 2]) / 3.0
			var k := clampf((l - 15.0) / 70.0, 0.0, 1.0) * 1.6
			var f := 0.35 + 0.65 * k
			px[o] = clampi(int(col.r * 255 * f), 0, 255)
			px[o + 1] = clampi(int(col.g * 255 * f), 0, 255)
			px[o + 2] = clampi(int(col.b * 255 * f), 0, 255)
	var tex := ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px))
	_sprites_botin[clave] = tex
	return tex

## Primer cuadro (quieto) del jugador dibujado, para mostrarlo en los menús.
func foto_de(e: Dictionary) -> Texture2D:
	var spr := sprite_de(e)
	if spr == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = spr
	at.region = Rect2(0, 0, 150, 150)
	return at

func _armar_estadios():
	ESTADIOS = [{id = "local", nombre = "Estadio del local", club = "", c1 = Color(), c2 = Color(), fondo = ""}]
	for par in ESTADIOS_CLUBES:
		var v := buscar_equipo(par[0])
		var e: Dictionary = equipo(v) if v.x >= 0 else {}
		ESTADIOS.append({id = par[0], nombre = par[1], club = par[0],
			c1 = Color(e.get("c1", "444444")), c2 = Color(e.get("c2", "888888")), fondo = ""})

## Vector2i del equipo con ese id, o (-1, -1) si no está entre los visibles.
func buscar_equipo(id: String) -> Vector2i:
	for v in todos_los_equipos():
		if equipo(v).id == id:
			return v
	return Vector2i(-1, -1)

## Índice en ESTADIOS de la cancha de un club, o 0 ("Estadio del local") si no tiene.
func estadio_de(v: Vector2i) -> int:
	var id: String = equipo(v).id
	for i in ESTADIOS.size():
		if ESTADIOS[i].club == id:
			return i
	return 0

## Equipo que juega de local: en los torneos lo dice el fixture; si no, el jugador 1.
func equipo_local() -> Vector2i:
	return equipo_j if jugador_es_local() else equipo_r

## "Estadio del local" se resuelve al estadio del equipo local (o "Cancha de ..." si no tiene).
func _estadio_real() -> Dictionary:
	var e: Dictionary = ESTADIOS[estadio]
	if e.id == "local" or en_torneo():   # en liga y copa se juega siempre en la cancha del local
		var i := estadio_de(equipo_local())
		if i > 0:
			return ESTADIOS[i]
		var q := equipo(equipo_local())
		return {id = "local", nombre = "Cancha de " + q.nombre, club = q.id, c1 = Color(q.c1), c2 = Color(q.c2), fondo = ""}
	return e

func colores_estadio() -> Array:
	var e := _estadio_real()
	return [e.c1, e.c2]

func nombre_estadio() -> String:
	return _estadio_real().nombre

## Número de estadio para elegir tribuna y cancha dibujadas (se repiten entre estadios).
func numero_estadio() -> int:
	var e := _estadio_real()
	return maxi(0, ESTADIOS.find(e)) if e.id != "local" else estadio

# ======================================================================== ajustes del partido
## Se eligen en la previa del partido (vs PC o 2 jugadores) y quedan guardados.
## Las competencias fijan el empate (liga: vale; copa: tiempo extra y gol de oro).
const CLIMAS := ["Despejado", "Lluvia", "Nieve", "Viento", "Tormenta", "Al azar"]
const HORARIOS := ["Noche", "Día", "Atardecer", "Al azar"]
const GOLES_LIMITE := [0, 3, 5, 7, 10]    # 0 = sin límite; si no, gana el primero en llegar
var ajustes := {clima = 0, horario = 0, empate = true, goles = 0, poder = true, publico = 0}
## Público elegible en amistosos: 0 = automático (convocatoria del club), después estadio vacío a lleno.
const PUBLICO := [-1.0, 0.0, 0.25, 0.5, 0.75, 1.0]

## Clima y horario que se usan en este partido (resuelve "Al azar").
var clima_partido := 0
var horario_partido := 0

func preparar_ajustes():
	var c: int = ajustes.clima
	var h: int = ajustes.horario
	if modo in [Modo.LIGA, Modo.COPA]:
		c = 5   # en las competencias el clima es sorpresa (casi siempre despejado)
		h = 3
	clima_partido = c if c < 5 else ([0, 0, 0, 1, 2, 3, 4] as Array).pick_random()
	horario_partido = h if h < 3 else randi() % 3

func empate_permitido() -> bool:
	match modo:
		Modo.LIGA: return true
		Modo.COPA: return false
		_: return ajustes.empate

func goles_limite() -> int:
	return 0 if modo in [Modo.LIGA, Modo.COPA] else GOLES_LIMITE[ajustes.goles]

func poder_activo() -> bool:
	return true if modo in [Modo.LIGA, Modo.COPA] else ajustes.poder

## Equipo al azar (distinto de "menos").
func equipo_al_azar(menos := Vector2i(-1, -1)) -> Vector2i:
	var todos := todos_los_equipos().filter(func(v): return v != menos)
	return todos.pick_random()

# ======================================================================== torneos
## torneo = {
##   tipo: "liga" | "copa", nombre, equipos: Array de Vector2i, mio: índice en equipos,
##   liga:  fixture (fechas: Array de [a, b]), fecha, tabla (Array de {pj,pg,pe,pp,gf,gc})
##   copa:  cruces de la ronda actual ([a, b]), ronda, eliminado
##   resultados: [a, b, ga, gb] de la última fecha/ronda;  campeon: -1 o índice
## }
## Se guardan una liga y una copa a la vez; `torneo` es la del modo actual (LIGA o COPA; en los
## partidos sueltos, la última que se usó).
var torneos := {liga = {}, copa = {}}
var _tipo_torneo := "liga"
var torneo: Dictionary:
	get: return torneos[_tipo_torneo]
	set(v): torneos[_tipo_torneo] = v
const RONDAS_COPA := ["32avos de final", "16avos de final", "Octavos de final", "Cuartos de final", "Semifinal", "FINAL"]
## Participantes de la Copa: 64, o la potencia de 2 más grande que entre en los equipos visibles
## (con solo la Liga Profesional, 30 equipos → 16).
var EQUIPOS_COPA := 64

func _potencia_de_dos(n: int) -> int:
	var p := 2
	while p * 2 <= n:
		p *= 2
	return p

func nueva_liga():
	var div := equipo_j.x
	var eq := []
	for i in divisiones[div].equipos.size():
		eq.append(Vector2i(div, i))
	var tabla := []
	for i in eq.size():
		tabla.append({pj = 0, pg = 0, pe = 0, pp = 0, gf = 0, gc = 0})
	torneo = {tipo = "liga", nombre = divisiones[div].nombre, equipos = eq, mio = eq.find(equipo_j),
		fixture = _todos_contra_todos(eq.size()), fecha = 0, tabla = tabla, resultados = [], campeon = -1, ronda = 0,
		dificultad = opciones.dificultad, especial = bool(opciones.get("especial", false))}
	_preparar_partido_torneo()
	guardar()

## Método del círculo: n-1 fechas (con n impar, uno queda libre cada fecha).
func _todos_contra_todos(n: int) -> Array:
	var ids := range(n)
	if n % 2 == 1:
		ids.append(-1)
	ids.shuffle()
	var m := ids.size()
	var fechas := []
	for f in m - 1:
		var partidos := []
		for i in m / 2:
			var a: int = ids[i]
			var b: int = ids[m - 1 - i]
			if a >= 0 and b >= 0:
				partidos.append([a, b] if f % 2 == 0 else [b, a])
		fechas.append(partidos)
		ids.insert(1, ids.pop_back())
	return fechas

func nueva_copa(elegidos: Array):
	var eq := elegidos.duplicate()
	eq.shuffle()
	var cruces := []
	for i in range(0, eq.size(), 2):
		cruces.append([i, i + 1])
	torneo = {tipo = "copa", nombre = "Copa Argentina", equipos = eq, mio = eq.find(equipo_j),
		cruces = cruces, ronda = 0, eliminado = false, resultados = [], campeon = -1, fecha = 0,
		dificultad = opciones.dificultad, especial = bool(opciones.get("especial", false))}
	_preparar_partido_torneo()
	guardar()

## Partido del jugador en la fecha/ronda actual: [rival, es_local] o [] si queda libre o eliminado.
func mi_partido() -> Array:
	if torneo.is_empty() or torneo.campeon >= 0:
		return []
	if torneo.tipo == "copa" and torneo.eliminado:
		return []
	var lista: Array = torneo.fixture[torneo.fecha] if torneo.tipo == "liga" else torneo.cruces
	for p in lista:
		if p[0] == torneo.mio: return [p[1], true]
		if p[1] == torneo.mio: return [p[0], false]
	return []

## ¿El jugador 1 juega de local? En los torneos lo decide el fixture. En los partidos sueltos
## es local el dueño del estadio elegido si es uno de los dos; si no, el jugador 1.
func jugador_es_local() -> bool:
	if en_torneo():
		var mp := mi_partido()
		return mp.is_empty() or mp[1]
	return ESTADIOS[estadio].club == "" or ESTADIOS[estadio].club != equipo(equipo_r).id

func en_torneo() -> bool:
	return modo in [Modo.LIGA, Modo.COPA] and not torneo.is_empty()

## Al volver a un torneo (después de un partido suelto, por ejemplo): tu equipo, el rival
## de la fecha y la cancha del local según el fixture.
func retomar_torneo():
	if torneo.is_empty():
		return
	equipo_j = torneo.equipos[torneo.mio]
	_preparar_partido_torneo()

## Colores de la hinchada: la del equipo local (en el fútbol argentino no hay público visitante).
## Clásicos: rivales de toda la vida. Cuando se cruzan, la cancha se llena, el cartel de
## inicio dice el nombre del clásico, hay más bengalas y ganarlo deja un trofeo en la vitrina.
const CLASICOS := [
	["boca_juniors", "river_plate", "SUPERCLÁSICO"],
	["racing_club", "independiente", "CLÁSICO DE AVELLANEDA"],
	["rosario_central", "newell_s_old_boys", "CLÁSICO ROSARINO"],
	["estudiantes_de_la_plata", "gimnasia_de_la_plata", "CLÁSICO PLATENSE"],
	["san_lorenzo", "huracan", "CLÁSICO PORTEÑO"],
	["talleres", "belgrano", "CLÁSICO CORDOBÉS"],
	["union", "colon", "CLÁSICO SANTAFESINO"],
	["banfield", "lanus", "CLÁSICO DEL SUR"],
	["gimnasia_de_mendoza", "independiente_rivadavia", "CLÁSICO MENDOCINO"],
	["atletico_tucuman", "san_martin_de_tucuman", "CLÁSICO TUCUMANO"],
	["central_cordoba_sde", "atletico_mitre_sde", "CLÁSICO SANTIAGUEÑO"],
	["velez_sarsfield", "ferro_carril_oeste", "CLÁSICO DEL OESTE"],
	["chacarita_juniors", "atlanta", "CLÁSICO DE VILLA CRESPO"],
	["platense", "tigre", "CLÁSICO DE ZONA NORTE"],
]

## Nombre del clásico que se juega (equipo del jugador 1 contra el rival) o "" si no es clásico.
func clasico() -> String:
	var a: String = equipo(equipo_j).id
	var b: String = equipo(equipo_r).id
	for c in CLASICOS:
		if (c[0] == a and c[1] == b) or (c[0] == b and c[1] == a):
			return c[2]
	return ""

## Ganar un clásico (no en 2 jugadores) deja una plaqueta en la vitrina.
func registrar_clasico_ganado(g_mio: int, g_rival: int):
	var q := equipo(equipo_j)
	var r := equipo(equipo_r)
	vitrina.append({tipo = "clasico", torneo = clasico(), equipo = q.id, nombre = q.nombre, c1 = q.c1, c2 = q.c2,
		rival = r.id, rival_nombre = r.nombre, rival_c1 = r.c1, rival_c2 = r.c2, resultado = "%d - %d" % [g_mio, g_rival],
		fecha = Time.get_date_string_from_system(), dificultad = dificultad_torneo() if en_torneo() else int(opciones.dificultad)})
	guardar()

# ---------------------------------------------------------------- desafío del día
## Un desafío por día, el mismo para todos: se arma con el azar sembrado con la fecha del
## dispositivo (sin servidor). No da premios: solo lleva la racha de días seguidos cumplidos.
const OBJETIVOS := {
	ganar = "Ganale",
	por_dos = "Ganale por 2 goles o más",
	invicto = "Ganale sin que te hagan un gol",
	cabeza = "Ganale con al menos un gol de cabeza",
	tres = "Ganale metiendo 3 goles o más",
	remontada = "Arrancás perdiendo 0-1: ¡dalo vuelta!",
}
var desafios := {ultimo = "", racha = 0, mejor = 0, total = 0}   # se guarda
var desafio_activo := false
var desafio := {}                 # el que se está jugando
var _respaldo_desafio := {}

## Fecha local de hoy y de ayer, "AAAA-MM-DD".
func hoy() -> String:
	return Time.get_date_string_from_system()

func ayer() -> String:
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) + bias * 60 - 86400)

## El desafío de una fecha: siempre el mismo para la misma fecha.
func desafio_de(fecha: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("desafio-" + fecha)
	var chicos := []
	var grandes := []
	for i in divisiones[0].equipos.size():
		(grandes if str(divisiones[0].equipos[i].get("id", "")) in GRANDES else chicos).append(i)
	var yo: int = chicos[rng.randi() % chicos.size()]
	var otros := (grandes if rng.randf() < 0.65 else chicos).filter(func(i): return i != yo)
	var rival: int = otros[rng.randi() % otros.size()]
	var objetivos := OBJETIVOS.keys()
	var finde: bool = Time.get_datetime_dict_from_datetime_string(fecha, true).weekday in [0, 6]
	return {
		fecha = fecha,
		yo = Vector2i(0, yo), rival = Vector2i(0, rival),
		local = rng.randf() < 0.5,
		clima = rng.randi() % (CLIMAS.size() - 1),   # sin "Al azar"
		horario = rng.randi() % (HORARIOS.size() - 1),
		objetivo = str(objetivos[rng.randi() % objetivos.size()]),
		especial = rng.randf() < 0.2,
		dificultad = clampi((2 if finde else 1) + (1 if rng.randf() < 0.25 else 0), 0, DIFICULTADES.size() - 1),
	}

func desafio_de_hoy() -> Dictionary:
	return desafio_de(hoy())

## Racha vigente: si el último cumplido no fue hoy ni ayer, se cortó.
func racha_actual() -> int:
	return int(desafios.racha) if desafios.ultimo in [hoy(), ayer()] else 0

func desafio_cumplido_hoy() -> bool:
	return desafios.ultimo == hoy()

func texto_desafio(d: Dictionary) -> String:
	var rival: String = equipo(d.rival).nombre
	var o: String = OBJETIVOS[d.objetivo]
	if d.objetivo == "remontada":
		return "%s contra %s. %s" % [equipo(d.yo).nombre, rival, o]
	return "%s a %s con %s" % [o, rival, equipo(d.yo).nombre]

func detalles_desafio(d: Dictionary) -> String:
	return "%s · %s · %s · Dificultad %s%s" % ["De local" if d.local else "De visitante", HORARIOS[d.horario], CLIMAS[d.clima],
		DIFICULTADES[d.dificultad][0].capitalize(), " · Modo Especial" if d.especial else ""]

## Prepara el partido del desafío (guarda tus ajustes para devolverlos al terminar).
func empezar_desafio():
	if not desafio_activo:
		_respaldo_desafio = {ajustes = ajustes.duplicate(), dificultad = opciones.dificultad, especial = opciones.get("especial", false),
			equipo_j = equipo_j, equipo_r = equipo_r, estadio = estadio, modo = modo}
	desafio = desafio_de_hoy()
	desafio_activo = true
	modo = Modo.CPU
	equipo_j = desafio.yo
	equipo_r = desafio.rival
	estadio = 0 if desafio.local else estadio_de(desafio.rival)
	if not desafio.local and estadio == 0:   # el rival no tiene cancha propia: jugás de local
		desafio.local = true
	ajustes.clima = desafio.clima
	ajustes.horario = desafio.horario
	ajustes.publico = 0
	ajustes.goles = 0
	ajustes.empate = true
	ajustes.poder = true
	opciones.dificultad = desafio.dificultad
	opciones.especial = desafio.especial

func terminar_desafio():
	if not desafio_activo:
		return
	desafio_activo = false
	var r := _respaldo_desafio
	ajustes = r.ajustes
	opciones.dificultad = r.dificultad
	opciones.especial = r.especial
	equipo_j = r.equipo_j
	equipo_r = r.equipo_r
	estadio = r.estadio
	modo = r.modo

## ¿Se cumplió el objetivo? g0/g1: tus goles y los del rival; cabeza: hiciste un gol de cabeza.
func desafio_logrado(g0: int, g1: int, cabeza: bool) -> bool:
	if g0 <= g1:
		return false
	match desafio.get("objetivo", "ganar"):
		"por_dos": return g0 - g1 >= 2
		"invicto": return g1 == 0
		"cabeza": return cabeza
		"tres": return g0 >= 3
	return true

## Anota el desafío cumplido (una vez por día) y actualiza la racha.
func registrar_desafio_cumplido():
	if desafio.get("fecha", "") != hoy() or desafios.ultimo == hoy():
		return   # el desafío era de otro día (pasó la medianoche jugando) o ya estaba cumplido
	desafios.racha = int(desafios.racha) + 1 if desafios.ultimo == ayer() else 1
	desafios.mejor = maxi(int(desafios.mejor), int(desafios.racha))
	desafios.total = int(desafios.total) + 1
	desafios.ultimo = hoy()
	guardar()

## Los cinco grandes: solo sus hinchadas tiran bengalas aéreas.
const GRANDES := ["boca_juniors", "river_plate", "racing_club", "independiente", "san_lorenzo"]

func local_es_grande() -> bool:
	return str(equipo(equipo_local()).get("id", "")) in GRANDES

func colores_hinchada() -> Array:
	var q := equipo(equipo_local())
	return [Color(q.c1), Color(q.c2)]

## Convocatoria de cada club: qué parte de la tribuna llena de local en un partido común
## (1.0 = estadio lleno). Los que no están en la lista usan CONVOCATORIA_DIVISION.
const CONVOCATORIA := {
	boca_juniors = 1.0, river_plate = 1.0,
	racing_club = 0.9, independiente = 0.88, san_lorenzo = 0.88,
	rosario_central = 0.82, newell_s_old_boys = 0.82, talleres = 0.8, belgrano = 0.78,
	estudiantes_de_la_plata = 0.75, velez_sarsfield = 0.72, huracan = 0.72, gimnasia_de_la_plata = 0.72,
	union = 0.68, instituto = 0.66, atletico_tucuman = 0.66, lanus = 0.62, banfield = 0.6,
	independiente_rivadavia = 0.6, gimnasia_de_mendoza = 0.56, central_cordoba_sde = 0.55,
	sarmiento = 0.52, aldosivi = 0.52, argentinos_juniors = 0.5, platense = 0.5, tigre = 0.48,
	estudiantes_de_rio_cuarto = 0.45, defensa_y_justicia = 0.4, barracas_central = 0.36, deportivo_riestra = 0.35,
}
const CONVOCATORIA_DIVISION := [0.5, 0.45, 0.38, 0.32, 0.28]

## Qué parte de la tribuna ocupa la hinchada local (0.2 a 1.0): la convocatoria del club y, en
## los torneos, cómo viene: en la liga suma estar arriba en la tabla y resta estar abajo (pesa
## más a medida que avanzan las fechas); en la copa cada ronda trae más gente y la final llena.
func asistencia() -> float:
	var p: int = clampi(int(ajustes.get("publico", 0)), 0, PUBLICO.size() - 1)
	if not en_torneo() and p > 0:
		return PUBLICO[p]   # amistoso con el público elegido en la previa
	if clasico() != "":
		return 1.0   # en un clásico la cancha se llena siempre
	var v := equipo_local()
	var a: float = CONVOCATORIA.get(equipo(v).id, CONVOCATORIA_DIVISION[clampi(v.x, 0, CONVOCATORIA_DIVISION.size() - 1)])
	if en_torneo():
		var i: int = torneo.equipos.find(v)
		if torneo.tipo == "liga" and i >= 0 and torneo.equipos.size() > 1:
			var puesto: float = posiciones().find(i) / float(torneo.equipos.size() - 1)   # 0 = puntero, 1 = último
			a += lerpf(0.3, -0.25, puesto) * minf(int(torneo.fecha) / 5.0, 1.0)
		elif torneo.tipo == "copa":
			a += 0.1 * int(torneo.ronda)
			if torneo.cruces.size() == 1:   # la final
				a = 1.0
	return clampf(a, 0.2, 1.0)

func _preparar_partido_torneo():
	var mp := mi_partido()
	if mp.is_empty():
		return
	equipo_r = torneo.equipos[mp[0]]
	estadio = 0   # juega en la cancha del local (la suya o la del rival, según el fixture)

func ronda_nombre() -> String:
	if torneo.is_empty():
		return ""
	if torneo.tipo == "liga":
		return "%s · Fecha %d de %d" % [torneo.nombre, mini(torneo.fecha + 1, torneo.fixture.size()), torneo.fixture.size()]
	# la primera ronda depende de cuántos equipos haya (64 → 32avos, 16 → octavos)
	var ronda: int = RONDAS_COPA.size() - int(round(log(torneo.cruces.size() * 2.0) / log(2.0)))
	return "Copa Argentina · " + RONDAS_COPA[clampi(ronda, 0, RONDAS_COPA.size() - 1)]

## Peso de cada estrella en los partidos simulados (una división de diferencia pesa 1.0).
## Con 0.25, en una liga de 30 cada equipo de 5 estrellas sale campeón ~13 % de las veces,
## uno de 4 ~5 %, uno de 3 ~1 % y los de 1 o 2 casi nunca, pero puede pasar.
const FUERZA_ESTRELLA := 0.25

func _fuerza(v: Vector2i) -> float:
	return 5.0 - v.x + (nivel(v) - 3) * FUERZA_ESTRELLA + randf_range(-1.2, 1.2)

func _goles(media: float) -> int:   # Poisson
	var n := 0
	var l := exp(-media)
	var p := randf()
	while p > l and n < 9:
		n += 1
		p *= randf()
	return n

## El primero de cada cruce/partido es el local: suma LOCALIA_SIMULADA de fuerza.
const LOCALIA_SIMULADA := 0.4

func _simular(a: Vector2i, b: Vector2i) -> Array:
	var fa := _fuerza(a) + LOCALIA_SIMULADA
	var fb := _fuerza(b)
	return [_goles(clampf(1.3 + (fa - fb) * 0.45, 0.2, 4.0)), _goles(clampf(1.3 + (fb - fa) * 0.45, 0.2, 4.0))]

## Lo llama el partido al terminar.
func registrar_mi_resultado(g_mio: int, g_rival: int):
	var mp := mi_partido()
	if mp.is_empty():
		return
	_cerrar_fecha([torneo.mio, mp[0], g_mio, g_rival])

## Para avanzar cuando el jugador queda libre o ya está eliminado de la copa.
func simular_fecha():
	_cerrar_fecha([])

func _cerrar_fecha(mio: Array):
	var resultados := []
	var lista: Array = torneo.fixture[torneo.fecha] if torneo.tipo == "liga" else torneo.cruces
	for p in lista:
		var r: Array
		if not mio.is_empty() and (p[0] == mio[0] or p[1] == mio[0]):
			r = [p[0], p[1], mio[2], mio[3]] if p[0] == mio[0] else [p[0], p[1], mio[3], mio[2]]
		else:
			var g := _simular(torneo.equipos[p[0]], torneo.equipos[p[1]])
			if torneo.tipo == "copa" and g[0] == g[1]:   # en la copa no hay empate: alargue simulado
				g[randi() % 2] += 1
			r = [p[0], p[1], g[0], g[1]]
		resultados.append(r)
	torneo.resultados = resultados
	if torneo.tipo == "liga":
		for r in resultados:
			_sumar(r[0], r[2], r[3])
			_sumar(r[1], r[3], r[2])
		torneo.fecha += 1
		if torneo.fecha >= torneo.fixture.size():
			torneo.campeon = posiciones()[0]
			_titulo("ligas")
	else:
		var ganadores := []
		for r in resultados:
			var g: int = r[0] if r[2] > r[3] else r[1]
			ganadores.append(g)
			if (r[0] == torneo.mio or r[1] == torneo.mio) and g != torneo.mio:
				torneo.eliminado = true
		torneo.ronda += 1
		if ganadores.size() == 1:
			torneo.campeon = ganadores[0]
			_titulo("copas")
		else:
			var cruces := []
			for i in range(0, ganadores.size(), 2):
				cruces.append([ganadores[i], ganadores[i + 1]])
			torneo.cruces = cruces
	_preparar_partido_torneo()
	guardar()

func _sumar(i: int, gf: int, gc: int):
	var t: Dictionary = torneo.tabla[i]
	t.pj += 1
	t.gf += gf
	t.gc += gc
	if gf > gc: t.pg += 1
	elif gf == gc: t.pe += 1
	else: t.pp += 1

func puntos(i: int) -> int:
	return torneo.tabla[i].pg * 3 + torneo.tabla[i].pe

## Índices ordenados por puntos, diferencia de gol y goles a favor.
func posiciones() -> Array:
	var orden := range(torneo.equipos.size())
	orden.sort_custom(func(a, b):
		var ta: Dictionary = torneo.tabla[a]
		var tb: Dictionary = torneo.tabla[b]
		if puntos(a) != puntos(b): return puntos(a) > puntos(b)
		if ta.gf - ta.gc != tb.gf - tb.gc: return ta.gf - ta.gc > tb.gf - tb.gc
		return ta.gf > tb.gf)
	return orden

func _titulo(clave: String):
	if torneo.campeon != torneo.mio:
		return
	var id: String = equipo(torneo.equipos[torneo.mio]).id
	if not titulos.has(id):
		titulos[id] = {ligas = 0, copas = 0}
	titulos[id][clave] += 1
	var q := equipo(torneo.equipos[torneo.mio])
	vitrina.append({tipo = "liga" if clave == "ligas" else "copa", torneo = torneo.nombre, equipo = id,
		nombre = q.nombre, c1 = q.c1, c2 = q.c2, fecha = Time.get_date_string_from_system(),
		dificultad = dificultad_torneo()})
	if clave == "ligas" and int(torneo.tabla[torneo.mio].pp) == 0:
		desbloquear("campeon_invicto")
	_logros_desde_vitrina()

func _vitrina_desde_titulos():
	for id in titulos:
		var v := buscar_equipo(id)
		var q: Dictionary = equipo(v) if v.x >= 0 else {nombre = id.capitalize(), c1 = "#888888", c2 = "#ffffff"}
		for clave in ["ligas", "copas"]:
			for i in titulos[id].get(clave, 0):
				vitrina.append({tipo = "liga" if clave == "ligas" else "copa", torneo = "Copa Argentina" if clave == "copas" else "Liga",
					equipo = id, nombre = q.nombre, c1 = q.c1, c2 = q.c2, fecha = ""})

func total_titulos() -> int:
	var n := 0
	for k in titulos:
		n += titulos[k].ligas + titulos[k].copas
	return n

func _torneo_valido(t: Dictionary) -> bool:
	for v in t.get("equipos", []):
		if v.x >= divisiones.size() or v.y >= divisiones[v.x].equipos.size():
			return false
	return true

func hay_torneo_en_curso(tipo := "") -> bool:
	var t: Dictionary = torneos[tipo] if tipo != "" else torneo
	return not t.is_empty() and t.campeon < 0

func abandonar_torneo():
	torneo = {}
	guardar()

# ======================================================================== guardado

func guardar():
	var c := ConfigFile.new()
	var op := opciones.duplicate()
	if desafio_activo:   # no guardar la dificultad ni el modo del desafío como si fueran tuyos
		op.dificultad = _respaldo_desafio.dificultad
		op.especial = _respaldo_desafio.especial
	c.set_value("opciones", "valores", op)
	c.set_value("progreso", "titulos", titulos)
	c.set_value("progreso", "vitrina", vitrina)
	c.set_value("progreso", "logros", logros)
	c.set_value("progreso", "contadores", contadores)
	c.set_value("progreso", "desafios", desafios)
	c.set_value("opciones", "ajustes", _respaldo_desafio.ajustes if desafio_activo else ajustes)
	c.set_value("torneo", "torneos", torneos)
	c.set_value("torneo", "seleccion", [equipo_j, modo])
	c.save(ARCHIVO)

func cargar():
	var c := ConfigFile.new()
	if c.load(ARCHIVO) != OK:
		return
	var o = c.get_value("opciones", "valores", {})
	for k in o:
		opciones[k] = o[k]
	if opciones.has("sonido"):   # guardado viejo: un solo SÍ/NO para todo el sonido
		if not opciones.sonido and not o.has("vol_hinchada"):
			opciones.vol_hinchada = 0
			opciones.vol_efectos = 0
		opciones.erase("sonido")
	if int(o.get("tiempos_v", 1)) < 2:   # guardado viejo, sin la opción de 30 s: el índice corre uno
		opciones.tiempo = clampi(int(o.get("tiempo", 0)) + 1, 0, TIEMPOS.size() - 1)
		opciones.tiempos_v = 2
	titulos = c.get_value("progreso", "titulos", {})
	vitrina = c.get_value("progreso", "vitrina", [])
	if vitrina.is_empty():
		_vitrina_desde_titulos()   # guardados viejos: solo tenían la cuenta por club
	logros = c.get_value("progreso", "logros", {})
	var ds = c.get_value("progreso", "desafios", {})
	for k in ds:
		desafios[k] = ds[k]
	var cn = c.get_value("progreso", "contadores", {})
	for k in cn:
		contadores[k] = cn[k]
	_logros_desde_vitrina()   # los títulos ganados antes de que existieran los logros también cuentan
	var a = c.get_value("opciones", "ajustes", {})
	for k in a:
		ajustes[k] = a[k]
	var ts: Dictionary = c.get_value("torneo", "torneos", {})
	var viejo: Dictionary = c.get_value("torneo", "estado", {})   # guardado viejo: un solo torneo
	if ts.is_empty() and not viejo.is_empty():
		ts = {viejo.tipo: viejo}
	for k in torneos:
		var t: Dictionary = ts.get(k, {})
		torneos[k] = t if _torneo_valido(t) else {}   # si no, era de una división que ahora está oculta
	var sel = c.get_value("torneo", "seleccion", [])
	if sel.size() == 3:
		sel = sel.slice(1)   # guardado viejo: [personaje, equipo, modo]
	if sel.size() == 2:
		modo = sel[1]
	if sel.size() == 2 and not torneo.is_empty():
		equipo_j = sel[0]
		modo = sel[1]
		_preparar_partido_torneo()
