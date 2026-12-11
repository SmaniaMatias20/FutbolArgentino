extends SceneTree
## Mide la jugabilidad con partidos PC contra PC, sin pantalla y a toda velocidad.
## godot --headless --path . --fixed-fps 120 -s tools/medir_partidos.gd -- [partidos_por_config]
## Por cada configuración informa goles, goles en contra, goles desde el saque, pelota trabada,
## jugadores fuera de lugar y valores inválidos.

var P
var configs := []
var actual := -1
var partido: Node
var n_por_config := 6
var resultados := {}
var r: Dictionary
var quieta_t := 0.0
var ult_goles := [0, 0]
var saque_t := 0.0
var ultimo_estado := ""
var ticks := 0
var contacto := []     # [k, pos de la pelota, tick] del último roce de un jugador con la pelota
var detalle := "--detalle" in OS.get_cmdline_user_args()

func _initialize():
	P = root.get_node("Partida")
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int(): n_por_config = int(a)
	# [nombre, dificultad, clima, empate]
	for d in 4:
		configs.append(["dif %s" % P.DIFICULTADES[d][0], d, 0, true])
	configs.append(["lluvia", 1, 1, true])
	configs.append(["nieve", 1, 2, true])
	configs.append(["viento", 1, 3, true])
	configs.append(["tormenta", 1, 4, true])
	configs.append(["sin empate", 1, 0, false])
	_siguiente()

func _siguiente():
	if partido:
		partido.queue_free()
		partido = null
	actual += 1
	if actual >= configs.size() * n_por_config:
		_informe()
		quit()
		return
	var c: Array = configs[actual / n_por_config]
	r = resultados.get(c[0], {partidos = 0, goles = 0, en_contra = 0, saque = 0, trabada = 0, fuera = 0, invalido = 0, empates = 0, extra = 0, oro = 0, local = 0, visita = 0, max_goles = 0, min_goles = 99, ticks = 0})
	resultados[c[0]] = r
	P.modo = P.Modo.CPU
	P.opciones.dificultad = c[1]
	P.opciones.tiempo = 1   # 60 s
	P.ajustes.clima = c[2]
	P.ajustes.horario = 0
	P.ajustes.empate = c[3]
	P.ajustes.goles = 0
	P.ajustes.poder = true
	var todos: Array = P.todos_los_equipos()
	todos.shuffle()
	P.equipo_j = todos[0]
	P.equipo_r = todos[1]
	P.estadio = 0
	partido = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(partido)
	partido.jugadores[0].cpu = true
	ult_goles = [0, 0]
	quieta_t = 0.0
	saque_t = 0.0
	ticks = 0

func _physics_process(_dt: float) -> bool:
	if not partido:
		return false
	ticks += 1
	var e: String = partido.estado
	if e == "recibimiento":
		partido._fin_recibimiento()
	elif e == "repeticion":
		partido._fin_repeticion()
	if e == "juego" and ultimo_estado != "juego":
		saque_t = 0.0
	ultimo_estado = e
	if e == "juego":
		for k in 2:
			var j: Dictionary = partido.jugadores[k]
			var pp: Vector2 = partido.pelota.pos
			if pp.distance_to(j.pos) < partido.R + partido.BR + 4 or pp.distance_to(partido._botin(j)) < partido.BOTIN_R + partido.BR + 6:
				contacto = [k, pp, ticks, j.patada_t >= 0.0]
		saque_t += _dt
		var p: Dictionary = partido.pelota
		if p.vel.length() < 15.0:
			quieta_t += _dt
		else:
			quieta_t = 0.0
		if quieta_t > 4.0:
			r.trabada += 1
			print("  pelota quieta 4 s en ", p.pos)
			quieta_t = -999.0
		if not (is_finite(p.pos.x) and is_finite(p.pos.y)):
			r.invalido += 1
		if p.pos.x < -50 or p.pos.x > partido.W + 50 or p.pos.y > partido.SUELO + 5:
			r.fuera += 1
			print("  pelota fuera de lugar ", p.pos)
		for j in partido.jugadores:
			if j.pos.x < 0 or j.pos.x > partido.W or j.pos.y > partido.SUELO:
				r.fuera += 1
				print("  jugador fuera de lugar ", j.pos)
	for k in 2:
		var g: int = partido.jugadores[k].goles
		if g > ult_goles[k]:
			r.goles += 1
			if k == 0: r.local += 1
			else: r.visita += 1
			if not contacto.is_empty() and contacto[0] == 1 - k and ticks - contacto[2] < 240:
				r.en_contra += 1
				if detalle:
					var arco_propio: float = 0.0 if partido.jugadores[1 - k].lado == 1 else partido.W
					print("  en contra: la tocó a %d px de su arco, %s, %.1f s antes" % [absf(contacto[1].x - arco_propio), "pateando" if contacto[3] else "rebote", (ticks - contacto[2]) / 120.0])
			if saque_t < 3.0:
				r.saque += 1
				if detalle:
					print("  gol rápido (%.1f s) de %s; sacó %s" % [saque_t, "local" if k == 0 else "visita", "local" if partido.pelota.get("anoto", 0) == 1 else "?"])
			ult_goles[k] = g
	if partido.tiempo_extra and not r.get("_extra_visto", false):
		r.extra += 1
		r._extra_visto = true
	if e == "fin" or ticks > 120 * 400:
		var g0: int = partido.jugadores[0].goles
		var g1: int = partido.jugadores[1].goles
		r.partidos += 1
		r.ticks += ticks
		if g0 == g1: r.empates += 1
		if partido.gol_de_oro: r.oro += 1
		r.max_goles = maxi(r.max_goles, g0 + g1)
		r.min_goles = mini(r.min_goles, g0 + g1)
		r.erase("_extra_visto")
		if ticks > 120 * 400:
			print("  PARTIDO SIN TERMINAR")
		_siguiente()
	return false

func _informe():
	print("\n%-14s %5s %6s %7s %6s %6s %7s %6s %5s %5s %5s %6s" % ["config", "part", "goles", "rango", "contra", "saque", "local%", "empat", "extra", "oro", "trab", "fuera"])
	for k in resultados:
		var x: Dictionary = resultados[k]
		var n: int = maxi(1, x.partidos)
		print("%-14s %5d %6.1f %3d-%-3d %6d %6d %6.0f%% %6d %5d %5d %5d %6d" % [k, x.partidos, float(x.goles) / n, x.min_goles, x.max_goles, x.en_contra, x.saque, 100.0 * x.local / maxi(1, x.goles), x.empates, x.extra, x.oro, x.trabada, x.fuera])
