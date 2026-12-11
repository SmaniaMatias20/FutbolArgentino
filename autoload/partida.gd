extends Node
## Estado global: qué se eligió, torneos en curso (liga y Copa Argentina), opciones y guardado.

enum Modo { CPU, VERSUS, LIGA, COPA }
var modo := Modo.CPU

## Personajes (cabezas): id = nombre del retrato en assets/retratos/.
const JUGADORES := [
	["hincha", "Pity", "El Hincha"], ["abuela", "Doña Chela", "La Abuela"], ["gaucho", "Don Segundo", "El Gaucho"],
	["arbitro", "Osvaldo", "El Árbitro"], ["boxeadora", "Romina", "La Boxeadora"], ["colectivero", "Raúl", "El Colectivero"],
	["cumbiera", "Yanina", "La Cumbiera"], ["parrillero", "Rulo", "El Parrillero"], ["patovica", "Toro", "El Patovica"],
	["taxista", "Ricardo", "El Tachero"], ["kiosquero", "Don Tito", "El Kiosquero"], ["mecanico", "Cacho", "El Mecánico"],
	["rockero", "Rocky", "El Rockero"], ["politico", "Dr. Ventura", "El Político"], ["maestra", "Agustina", "La Maestra"],
	["tio_borracho", "Damián", "El Tío Borracho"], ["trapito", "Chino", "El Trapito"], ["guardavidas", "Facu", "El Guardavidas"],
	["influencer", "Mica", "El Influencer"], ["gendarme", "Pereyra", "El Gendarme"], ["enfermera", "Marisa", "La Enfermera"],
	["delivery", "Brian", "El Delivery"], ["plomero", "Beto", "El Plomero"], ["mago", "Fantasio", "El Mago"],
	["bruja", "Doña Eulalia", "La Bruja"], ["tarotista", "Zulema", "La Tarotista"], ["drag", "Lola", "La Drag"],
	["garca", "Jorge", "El Garca"], ["gordo_compu", "Nahuel", "El Gordo Compu"], ["dealer", "Fede", "El Dealer"],
]

## Estadios: colores de la tribuna y fondo opcional. "local" toma los colores del equipo 1.
const ESTADIOS := [
	{id = "local", nombre = "Cancha del local", c1 = Color(), c2 = Color(), fondo = ""},
	{id = "bombonera", nombre = "La Bombonera", c1 = Color("103c8c"), c2 = Color("f2c418"), fondo = ""},
	{id = "monumental", nombre = "El Monumental", c1 = Color("f4f4f4"), c2 = Color("d01c24"), fondo = ""},
	{id = "cilindro", nombre = "El Cilindro", c1 = Color("74acdf"), c2 = Color("ffffff"), fondo = ""},
	{id = "gigante", nombre = "El Gigante de Arroyito", c1 = Color("1d4fa0"), c2 = Color("f5d21a"), fondo = ""},
	{id = "kempes", nombre = "Estadio Kempes", c1 = Color("74acdf"), c2 = Color("ffffff"), fondo = ""},
	{id = "potrero", nombre = "Potrero en Caminito", c1 = Color("444"), c2 = Color("888"), fondo = "res://assets/fondos/caminito.png"},
	{id = "obelisco", nombre = "Picado en el Obelisco", c1 = Color("444"), c2 = Color("888"), fondo = "res://assets/fondos/obelisco.png"},
]

## Equipos (data/equipos.json): divisiones con sus clubes. Un equipo se identifica con Vector2i(división, índice).
var divisiones: Array = []
var equipo_j := Vector2i(0, 6)   # Boca
var equipo_r := Vector2i(0, 22)  # River
var jugador := 0                 # personaje del jugador 1 (índice en JUGADORES)
var rival := 1
var estadio := 0

const DIFICULTADES := [["FÁCIL", 0.2], ["NORMAL", 0.5], ["DIFÍCIL", 0.8], ["CRACK", 1.0]]
const TIEMPOS := [60, 90, 120]
## Tiempo extra si terminan empatados (no en la liga); si siguen empatados, gol de oro.
const TIEMPO_EXTRA := 30
var opciones := {dificultad = 1, tiempo = 0, sonido = true}

const ARCHIVO := "user://futbol_argentino.cfg"
const MENU := "res://scenes/menu/menu.tscn"
const SELECCION := "res://scenes/select/select.tscn"
const PARTIDO := "res://scenes/partido/partido.tscn"
const TORNEO := "res://scenes/torneo/torneo.tscn"
const ARMAR_COPA := "res://scenes/torneo/armar_copa.tscn"

## Títulos ganados: id de equipo -> {ligas, copas}
var titulos := {}

# ======================================================================== básicos

func _ready():
	randomize()
	var f := FileAccess.open("res://data/equipos.json", FileAccess.READ)
	# solo las divisiones visibles (las ocultas quedan en el JSON para versiones futuras)
	divisiones = JSON.parse_string(f.get_as_text()).divisiones.filter(func(d): return d.get("visible", true))
	EQUIPOS_COPA = mini(64, _potencia_de_dos(todos_los_equipos().size()))
	cargar()

func equipo(v: Vector2i) -> Dictionary:
	return divisiones[v.x].equipos[v.y]

func todos_los_equipos() -> Array:
	var out := []
	for d in divisiones.size():
		for i in divisiones[d].equipos.size():
			out.append(Vector2i(d, i))
	return out

func dificultad() -> float:
	var base: float = DIFICULTADES[opciones.dificultad][1]
	if modo == Modo.COPA and not torneo.is_empty():
		# rivales de divisiones más altas juegan mejor, y cada ronda aprieta un poco más
		return clampf(base + (equipo_j.x - equipo_r.x) * 0.06 + torneo.ronda * 0.03, 0.1, 1.0)
	if modo == Modo.LIGA and not torneo.is_empty():
		return clampf(base + torneo.fecha * 0.006, 0.1, 1.0)
	return base

func duracion() -> int:
	return TIEMPOS[opciones.tiempo]

func retrato(i: int) -> Texture2D:
	return load("res://assets/retratos/%s.png" % JUGADORES[i][0])

func colores_estadio() -> Array:
	var e: Dictionary = ESTADIOS[estadio]
	if e.id == "local":
		var q := equipo(equipo_j)
		return [Color(q.c1), Color(q.c2)]
	return [e.c1, e.c2]

func nombre_estadio() -> String:
	var e: Dictionary = ESTADIOS[estadio]
	return "Cancha de " + equipo(equipo_j).nombre if e.id == "local" else e.nombre

## Personaje que usa un equipo rival (siempre el mismo para el mismo club, y distinto al del jugador).
func personaje_de(v: Vector2i) -> int:
	var i: int = absi(hash(equipo(v).id)) % JUGADORES.size()
	return (i + 1) % JUGADORES.size() if i == jugador else i

# ======================================================================== ajustes del partido
## Se eligen antes de un amistoso. El partido rápido usa los últimos elegidos.
## Las competencias fijan el empate (liga: vale; copa: tiempo extra y gol de oro).
const CLIMAS := ["Despejado", "Lluvia", "Nieve", "Viento", "Tormenta", "Al azar"]
const HORARIOS := ["Noche", "Día", "Atardecer", "Al azar"]
const GOLES_LIMITE := [0, 3, 5, 7, 10]    # 0 = sin límite; si no, gana el primero en llegar
var ajustes := {clima = 0, horario = 0, empate = true, goles = 0, poder = true}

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

## Partido rápido: personajes, equipos y cancha al azar, directo a jugar.
func partido_rapido(versus: bool):
	modo = Modo.VERSUS if versus else Modo.CPU
	jugador = randi() % JUGADORES.size()
	rival = (jugador + 1 + randi() % (JUGADORES.size() - 1)) % JUGADORES.size()
	var todos := todos_los_equipos()
	todos.shuffle()
	equipo_j = todos[0]
	equipo_r = todos[1]
	estadio = randi() % ESTADIOS.size()

# ======================================================================== torneos
## torneo = {
##   tipo: "liga" | "copa", nombre, equipos: Array de Vector2i, mio: índice en equipos,
##   liga:  fixture (fechas: Array de [a, b]), fecha, tabla (Array de {pj,pg,pe,pp,gf,gc})
##   copa:  cruces de la ronda actual ([a, b]), ronda, eliminado
##   resultados: [a, b, ga, gb] de la última fecha/ronda;  campeon: -1 o índice
## }
var torneo := {}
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
		fixture = _todos_contra_todos(eq.size()), fecha = 0, tabla = tabla, resultados = [], campeon = -1, ronda = 0}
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
		cruces = cruces, ronda = 0, eliminado = false, resultados = [], campeon = -1, fecha = 0}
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

## ¿El jugador 1 juega de local? En los torneos lo decide el fixture; en amistosos y partidos
## rápidos el jugador 1 siempre es local.
func jugador_es_local() -> bool:
	if modo in [Modo.LIGA, Modo.COPA]:
		var mp := mi_partido()
		return mp.is_empty() or mp[1]
	return true

func _preparar_partido_torneo():
	var mp := mi_partido()
	if mp.is_empty():
		return
	equipo_r = torneo.equipos[mp[0]]
	rival = personaje_de(equipo_r)
	estadio = 0 if mp[1] else 1 + absi(hash(equipo(equipo_r).id)) % (ESTADIOS.size() - 1)

func ronda_nombre() -> String:
	if torneo.is_empty():
		return ""
	if torneo.tipo == "liga":
		return "%s · Fecha %d de %d" % [torneo.nombre, mini(torneo.fecha + 1, torneo.fixture.size()), torneo.fixture.size()]
	# la primera ronda depende de cuántos equipos haya (64 → 32avos, 16 → octavos)
	var ronda: int = RONDAS_COPA.size() - int(round(log(torneo.cruces.size() * 2.0) / log(2.0)))
	return "Copa Argentina · " + RONDAS_COPA[clampi(ronda, 0, RONDAS_COPA.size() - 1)]

func _fuerza(v: Vector2i) -> float:
	return 5.0 - v.x + randf_range(-1.2, 1.2)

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

func total_titulos() -> int:
	var n := 0
	for k in titulos:
		n += titulos[k].ligas + titulos[k].copas
	return n

func _torneo_valido() -> bool:
	for v in torneo.get("equipos", []):
		if v.x >= divisiones.size() or v.y >= divisiones[v.x].equipos.size():
			return false
	return true

func hay_torneo_en_curso() -> bool:
	return not torneo.is_empty() and torneo.campeon < 0

func abandonar_torneo():
	torneo = {}
	guardar()

# ======================================================================== guardado

func guardar():
	var c := ConfigFile.new()
	c.set_value("opciones", "valores", opciones)
	c.set_value("progreso", "titulos", titulos)
	c.set_value("opciones", "ajustes", ajustes)
	c.set_value("torneo", "estado", torneo)
	c.set_value("torneo", "seleccion", [jugador, equipo_j, modo])
	c.save(ARCHIVO)

func cargar():
	var c := ConfigFile.new()
	if c.load(ARCHIVO) != OK:
		return
	var o = c.get_value("opciones", "valores", {})
	for k in o:
		opciones[k] = o[k]
	titulos = c.get_value("progreso", "titulos", {})
	var a = c.get_value("opciones", "ajustes", {})
	for k in a:
		ajustes[k] = a[k]
	torneo = c.get_value("torneo", "estado", {})
	if not torneo.is_empty() and not _torneo_valido():
		torneo = {}   # era de una división que ahora está oculta
	var sel = c.get_value("torneo", "seleccion", [])
	if sel.size() == 3 and not torneo.is_empty():
		jugador = sel[0]
		equipo_j = sel[1]
		modo = sel[2]
		_preparar_partido_torneo()
