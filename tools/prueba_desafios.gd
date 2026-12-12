extends SceneTree
## Prueba el desafío del día: que sea el mismo en la misma fecha, la racha y el partido.
## godot --headless --path . --fixed-fps 120 -s tools/prueba_desafios.gd
var fallas := 0
func _ok(c: bool, txt: String):
	print(("  ok   " if c else "  FALLA ") + txt)
	if not c: fallas += 1

func _initialize():
	var P = root.get_node("Partida")
	await process_frame
	var guardado: Dictionary = P.desafios.duplicate()
	# 1) mismo día, mismo desafío; días distintos, desafíos distintos
	var a: Dictionary = P.desafio_de("2026-12-12")
	_ok(a == P.desafio_de("2026-12-12"), "la misma fecha da siempre el mismo desafío")
	var distintos := {}
	var bien := true
	for k in 60:
		var f := Time.get_date_string_from_unix_time(1797000000 + k * 86400)
		var d: Dictionary = P.desafio_de(f)
		distintos[P.texto_desafio(d) + P.detalles_desafio(d)] = true
		if d.yo == d.rival or P.equipo(d.yo).id in P.GRANDES or d.clima >= P.CLIMAS.size() - 1 or d.horario >= P.HORARIOS.size() - 1:
			bien = false
	_ok(distintos.size() >= 55, "60 días seguidos dan desafíos distintos (%d)" % distintos.size())
	_ok(bien, "siempre con un equipo chico, rival distinto y clima/horario concretos")
	print("  hoy: ", P.texto_desafio(P.desafio_de_hoy()), " — ", P.detalles_desafio(P.desafio_de_hoy()))
	# 2) racha
	P.desafios = {ultimo = P.ayer(), racha = 3, mejor = 5, total = 9}
	P.desafio = {fecha = P.hoy()}
	_ok(P.racha_actual() == 3, "si lo cumpliste ayer, la racha sigue viva")
	P.registrar_desafio_cumplido()
	_ok(P.desafios.racha == 4 and P.desafios.ultimo == P.hoy() and P.desafios.total == 10, "cumplir hoy suma 1 a la racha (4)")
	P.registrar_desafio_cumplido()
	_ok(P.desafios.racha == 4 and P.desafios.total == 10, "cumplirlo dos veces el mismo día no suma de nuevo")
	P.desafios = {ultimo = "2026-01-01", racha = 7, mejor = 7, total = 20}
	_ok(P.racha_actual() == 0, "si pasó más de un día, la racha se cortó (muestra 0)")
	P.registrar_desafio_cumplido()
	_ok(P.desafios.racha == 1 and P.desafios.mejor == 7, "y vuelve a empezar desde 1 (la mejor queda en 7)")
	P.desafio = {fecha = "2026-01-01"}
	P.desafios.ultimo = P.ayer()
	P.registrar_desafio_cumplido()
	_ok(P.desafios.ultimo == P.ayer(), "el desafío de otro día no cuenta (pasó la medianoche jugando)")
	# 3) objetivos
	P.desafio = {objetivo = "por_dos"}
	_ok(P.desafio_logrado(3, 1, false) and not P.desafio_logrado(2, 1, false), "ganar por 2")
	P.desafio = {objetivo = "invicto"}
	_ok(P.desafio_logrado(1, 0, false) and not P.desafio_logrado(3, 1, false), "ganar sin recibir goles")
	P.desafio = {objetivo = "cabeza"}
	_ok(P.desafio_logrado(1, 0, true) and not P.desafio_logrado(1, 0, false), "ganar con gol de cabeza")
	P.desafio = {objetivo = "tres"}
	_ok(P.desafio_logrado(3, 2, false) and not P.desafio_logrado(2, 0, false), "ganar con 3 goles")
	P.desafio = {objetivo = "ganar"}
	_ok(not P.desafio_logrado(1, 1, false), "empatar no alcanza")
	# 4) tus ajustes vuelven al terminar
	P.desafios = {ultimo = "", racha = 0, mejor = 0, total = 0}
	P.ajustes.clima = 3; P.ajustes.publico = 2; P.opciones.dificultad = 0; P.opciones.especial = false
	P.equipo_j = Vector2i(0, 1)
	P.empezar_desafio()
	_ok(P.desafio_activo and P.equipo_j == P.desafio.yo and P.ajustes.clima == P.desafio.clima, "el desafío arma su partido")
	P.terminar_desafio()
	_ok(not P.desafio_activo and P.ajustes.clima == 3 and P.ajustes.publico == 2 and P.opciones.dificultad == 0 and P.equipo_j == Vector2i(0, 1), "al salir vuelven tus ajustes")
	# 5) el partido: remontada arranca 0-1 y el final registra la racha
	P.empezar_desafio()
	P.desafio.objetivo = "remontada"
	var m = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m)
	_ok(m.jugadores[0].goles == 0 and m.jugadores[1].goles == 1, "remontada: arranca 0-1")
	m.jugadores[0].goles = 2
	m._terminar()
	_ok(P.desafios.racha == 1 and P.desafio_cumplido_hoy(), "ganando 2-1 se cumple y la racha queda en 1")
	_ok(m.acciones_fin.size() == 2, "al final: reintentar o menú")
	m.queue_free()
	await process_frame
	var m2 = load("res://scenes/partido/partido.tscn").instantiate()
	root.add_child(m2)
	m2.jugadores[0].goles = 0; m2.jugadores[1].goles = 1
	m2._terminar()
	_ok(P.desafios.racha == 1, "perder después de cumplirlo no corta nada")
	m2.queue_free()
	await process_frame
	# 6) el menú: botón, cartel y opciones
	var menu = load("res://scenes/menu/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	_ok(not P.desafio_activo and P.ajustes.clima == 3, "volver al menú termina el desafío")
	_ok(menu.items[0] == "desafio", "el desafío del día está primero en el menú")
	print("  botón: ", menu._textos().desafio)
	menu.elegido = 0
	menu._activar(1)
	_ok(menu.cartel_controles != null and menu.cartel_es_desafio, "se abre el cartel del desafío")
	menu.cartel_controles.queue_free(); menu.cartel_controles = null; menu.cartel_es_desafio = false
	menu._abrir_opciones(true)
	_ok(menu.items.has("temblor"), "las opciones abren bien (con temblor)")
	menu.queue_free()
	P.desafios = guardado
	P.ajustes.clima = 0; P.ajustes.publico = 0; P.opciones.dificultad = 1
	print("TODO OK" if fallas == 0 else "FALLAS: %d" % fallas)
	quit()
