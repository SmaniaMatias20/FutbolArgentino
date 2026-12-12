extends Node2D
## El partido: cabezones 1 contra 1 estilo "Head Ball".
## Física hecha a mano (círculos contra círculos y segmentos) para que se sienta igual en PC, web y celular.
## Todo se dibuja por código en _draw(); la interfaz (pausa, fin) va en una CanvasLayer.

const W := 1152.0
const H := 648.0
## Si la ventana es más alta que 16:9 (stretch "expand"), lo que sobra de alto se agrega arriba:
## la cancha queda abajo y arriba se ve más tribuna y cielo. El marcador sigue arriba de todo.
var extra := 0.0
## Ancho que sobra a cada costado en pantallas más anchas que 16:9 (celulares): la cancha queda
## centrada y a los costados se ve más tribuna, cielo y pasto. En PC (16:9 o más alta) es 0.
var margen_x := 0.0
const SUELO := 510.0            # donde pisan los botines y pica la pelota (línea media de la cancha)
const ARCO_ANCHO := 85.0        # la línea de gol (centro de la boca del arco dibujado) está a esta distancia del borde
const TRAVESANO := SUELO - 168.0   # altura (y) del travesaño (coincide con el del dibujo del arco)
const GRAVEDAD := 1900.0        # para los jugadores
const GRAV_PELOTA := 1150.0     # la pelota flota un poco más
const R := 40.0                 # radio de la cabeza
const BR := 17.0                # radio de la pelota
const BOTIN_R := 15.0
const CUERPO_R := 24.0
const VEL_CAMINAR := 340.0
const VEL_SALTO := 760.0
## Localía (siempre activa): el local tiene la hinchada a favor.
const LOCAL_CARGA_PODER := 1.3     # la barra de poder se llena un 30 % más rápido
const LOCAL_FISICO := 1.05         # 5 % más de velocidad, salto y fuerza de patada
const LOCAL_DIFICULTAD := 0.1      # si el local es la PC, juega un poco mejor
const VISITA_DIFICULTAD := -0.05   # y de visitante, un poco peor
const SILBIDO_PODER := 0.05        # cuánto le baja la barra al visitante cada silbido
const SILBIDO_ZONA := 380.0        # distancia al arco local en la que lo silban
const FUERZA_PATADA := 690.0
const DURACION_PATADA := 0.22
const CARGA_PODER := 0.07       # por segundo
const CARGA_TOQUE := 0.06
const ROCE_AIRE := 0.35         # por segundo, solo horizontal
## Pelota contra el piso, por clima (despejado, lluvia, nieve, viento, tormenta):
const PIQUE_REBOTE := [0.8, 0.68, 0.52, 0.8, 0.68]     # cuánto de la velocidad vertical devuelve cada pique
const PIQUE_ROCE := [0.95, 0.985, 0.86, 0.95, 0.985]   # cuánto conserva de la horizontal en cada pique
const RUEDA_ROCE := [0.75, 0.4, 2.2, 0.75, 0.4]        # freno por segundo cuando rueda (con lluvia patina, con nieve se clava)
const PIQUE_MINIMO := 55.0      # por debajo de esta velocidad vertical deja de picar y rueda

const FRASES_GOL := ["¡GOOOOOL!", "¡GOLAZO!", "¡ADENTRO, PAPÁ!", "¡LA PUSO EN EL ÁNGULO!", "¡TOMÁ MATE!", "¡DE MARADONA!", "¡PARA EL FONDO DE LA RED!"]
const PUBLICIDAD := ["FÚTBOL ARGENTINO", "DULCE DE LECHE", "YERBA MATE", "ALFAJORES", "CHORIPÁN", "FERNET", "¡VAMOS!"]

var jugadores: Array = []       # dos diccionarios (ver _nuevo_jugador)
var pelota := {}
var estado := "previa"          # recibimiento, previa, juego, gol, repeticion, fin, pausa
var estado_t := 0.0
var tiempo := 60.0
var gol_de_oro := false
var tiempo_extra := false
var sin_patear := 0.0
const SAQUE_SIN_PATEAR := 0.9
const SAQUE_ESPERA := 2.5   # la PC sin la pelota espera en su arco los primeros segundos del saque
const ARCO_PISAR := 28.0        # el centro del jugador no pasa de la línea de gol + esto (no se mete en el arco)
const TECHO_RODAR := 170.0      # velocidad con que la pelota se cae del techo del arco hacia la cancha

# clima: 0 despejado, 1 lluvia, 2 nieve, 3 viento, 4 tormenta · horario: 0 noche, 1 día, 2 atardecer
var clima := 0
var horario := 0
var viento := 0.0          # aceleración horizontal sobre la pelota
var gotas: Array = []      # partículas de lluvia o nieve
var relampago := 0.0

# gráficos opcionales: si no están, se dibuja por código
var tex_red: Texture2D
var tex_palo: Texture2D
var tex_pelota: Texture2D
var tex_cancha: Texture2D
var tex_cartel: Texture2D
var tex_tribuna: Texture2D
var tex_marcador: Texture2D
var tex_transmision: Texture2D
var desplazo := Vector2.ZERO
var cartel := ""
var cartel_sub := ""
var cartel_t := 0.0
var t := 0.0                    # reloj general para animaciones
var sacudida := 0.0
var festejo := 0.0              # la tribuna salta más después de un gol
var retumbo := 0.0              # el estadio retumba (gol, hinchada que explota): vaivén lento de la cámara
var bronca := 0.0               # y se enoja o se agarra la cabeza si el gol es del visitante

var est: Dictionary
var fondo: Texture2D
var fuente: Font
var publico: Array = []         # [pos, color, fase]
var rastro: Array = []          # posiciones de la pelota de fuego

var ui: CanvasLayer
var panel_fin: Control
var botones_fin: Array = []
var acciones_fin: Array = []
var elegido_fin := 0
var panel_pausa: Control

# táctil
var tactil := false
var toques := {}                # índice de dedo -> nombre de botón
const BOTONES_TACTILES := {izq = Vector2(80, 590), der = Vector2(200, 590), patada = Vector2(950, 590), salto = Vector2(1072, 590), poder = Vector2(1072, 470), pausa = Vector2(46, 46)}
## Botón de pausa táctil: arriba a la izquierda (también se pausa tocando el marcador).
const PAUSA_TACTIL_RADIO := 30.0
## Cuánto entra la zona segura del teléfono (cámara, bordes curvos) a cada costado, en píxeles del juego.
var seguro_izq := 0.0
var seguro_der := 0.0

# sonido
var sonidos := {}
var reproductor: Array = []

# ---------------------------------------------------------------- arranque

func _ready():
	extra = maxf(0.0, get_viewport_rect().size.y - H)
	margen_x = maxf(0.0, (get_viewport_rect().size.x - W) / 2)
	_calcular_zona_segura()
	get_viewport().size_changed.connect(_al_cambiar_tamano)
	randomize()
	fuente = load("res://assets/fonts/DejaVuSans-Bold.ttf")
	for par in [["tex_red", "res://assets/arco/red.png"], ["tex_palo", "res://assets/arco/palo.png"], ["tex_pelota", "res://assets/pelota/pelota.png"], ["tex_cartel", "res://assets/cancha/cartel.png"], ["tex_marcador", "res://assets/hud/marcador.png"]]:
		if ResourceLoader.exists(par[1]):
			set(par[0], load(par[1]))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# pelota elegida (desbloqueable con logros): textura y un poco de física propia
	pelota_def = Partida.pelota_actual()
	var ruta_p := Partida.ruta_pelota(pelota_def[0])
	if ResourceLoader.exists(ruta_p):
		tex_pelota = load(ruta_p)
	_elegir_cancha()
	for n in PUBLICIDAD_IMAGENES:
		var ruta := "res://assets/publicidad/%s.png" % n
		if ResourceLoader.exists(ruta):
			carteles.append(load(ruta))
	carteles.shuffle()
	# logo de la transmisión: uno al azar entre los que haya
	var logos := ["res://assets/hud/transmision.png", "res://assets/hud/transmision2.png"].filter(func(x): return ResourceLoader.exists(x))
	if not logos.is_empty():
		tex_transmision = load(logos.pick_random())
	_elegir_tribuna()
	if tex_cancha:
		var esc := W / tex_cancha.get_width()
		CANCHA_Y_DESTINO = SUELO + 3 - (CANCHA_MEDIO - CANCHA_Y_ORIGEN) * esc
	Partida.preparar_ajustes()
	clima = Partida.clima_partido
	horario = Partida.horario_partido
	for arg in OS.get_cmdline_user_args():   # para probar: -- --clima=4 --horario=1
		if arg.begins_with("--clima="): clima = int(arg.split("=")[1])
		if arg.begins_with("--horario="): horario = int(arg.split("=")[1])
	_armar_clima()
	est = Partida.ESTADIOS[Partida.estadio].duplicate()
	var cols := Partida.colores_estadio()
	est.c1 = cols[0]
	est.c2 = cols[1]
	if est.fondo != "":
		fondo = load(est.fondo)
	tiempo = Partida.duracion()
	tactil = DisplayServer.is_touchscreen_available()
	var cpu := Partida.modo != Partida.Modo.VERSUS
	jugadores = [_nuevo_jugador(1, false, Partida.equipo_j), _nuevo_jugador(-1, cpu, Partida.equipo_r)]
	if Partida.desafio_activo and Partida.desafio.get("objetivo", "") == "remontada":
		jugadores[1].goles = 1   # desafío "dalo vuelta": arrancás 0-1
	# si las camisetas se parecen mucho, el visitante usa la alternativa (su color secundario)
	var a: Color = jugadores[0].color
	var b: Color = jugadores[1].color
	if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.35:
		jugadores[1].color = jugadores[1].color2
		jugadores[1].color2 = b
		if Vector3(a.r - jugadores[1].color.r, a.g - jugadores[1].color.g, a.b - jugadores[1].color.b).length() < 0.35:
			jugadores[1].color = Color("2b2b2b")
	if "--demo" in OS.get_cmdline_user_args():   # CPU contra CPU, para probar el equilibrio
		jugadores[0].cpu = true
	_armar_publico()
	_armar_sonidos()
	logros_antes = Partida.logros.keys()
	ui = CanvasLayer.new()
	ui.offset = Vector2(margen_x, extra / 2)   # los carteles de pausa y fin, centrados
	add_child(ui)
	_armar_controles()
	_saque()
	var sub: String = Partida.nombre_estadio()
	if en_torneo():
		sub = Partida.ronda_nombre()
	sub += (" · Sin público" if Partida.asistencia() <= 0.0 else " · Público: %d%%" % int(round(Partida.asistencia() * 100)))
	es_clasico = Partida.clasico() != ""
	cartel_inicio = sub
	_empezar_recibimiento()

## Después del recibimiento: cartel de inicio y pitazo.
## Barra de controles abajo de todo (teclado). En 2 jugadores, las de cada uno. En el celular no
## se muestra: ahí están los botones táctiles.
var panel_controles: Control

func _armar_controles():
	if tactil or OS.has_feature("mobile"):
		return
	panel_controles = Control.new()
	panel_controles.size = Vector2(W, H)
	panel_controles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel_controles)
	var pares := []
	if Partida.modo == Partida.Modo.VERSUS:
		pares = [["A D", "J1 moverse"], ["W", "saltar"], ["ESPACIO", "patear"], ["E", "poder"],
			["← →", "J2 moverse"], ["↑", "saltar"], ["ENTER", "patear"], ["SHIFT", "poder"], ["ESC", "pausa"]]
	else:
		pares = [["← →  A D", "Moverse"], ["↑  W", "Saltar"], ["ESPACIO  J", "Patear"], ["E  K", "Remate de fuego"], ["ESC", "Pausa"]]
	Estilo.ayuda(panel_controles, pares)

func _arrancar():
	if es_clasico:   # clásico: cartel con su nombre, más largo
		_mostrar_cartel("¡%s!" % Partida.clasico(), cartel_inicio, 3.0)
		proxima_bengala = randf_range(4.0, 8.0)
	else:
		_mostrar_cartel("¡A JUGAR!", cartel_inicio, 2.0)
	_sonar("silbato")

func en_torneo() -> bool:
	return Partida.en_torneo()

func _nuevo_jugador(lado: int, cpu: bool, eq: Vector2i) -> Dictionary:
	var equipo := Partida.equipo(eq)
	return {
		lado = lado,
		mira = lado,            # hacia dónde mira el dibujo: gira según hacia dónde corre            # 1 = arranca a la izquierda y ataca el arco derecho
		eq = eq, cpu = cpu, pos = Vector2(), vel = Vector2(), en_piso = true,
		sprite = Partida.sprite_con_botin(equipo, 0 if cpu else Partida.botin_actual()), paso = 0.0, silbido_t = 0.0,
		local = (lado == 1) == Partida.jugador_es_local(),
		fisico = LOCAL_FISICO if (lado == 1) == Partida.jugador_es_local() else 1.0,
		patada_t = -1.0, pego = false, goles = 0, poder = 0.0, poder_listo = false,
		mareado = 0.0, ant = {}, ia = {objetivo = 0.0, pensar = 0.0, saltar = false, patear = false},
		color = Color(equipo.c1), color2 = Color(equipo.c2), equipo = equipo,
	}

## Jugador dibujado del equipo (Partida.sprite_de): tira de 21 cuadros de 150×150,
## con el centro de la cabeza en (75, 52,5). Cuadros: 0-7 correr, 8-14 salto, 15-20 patada.
const CUADRO := 150.0
const CABEZA := Vector2(75, 52.5)

func _cuadro(j: Dictionary) -> int:
	if j.patada_t >= 0.0:
		var f: float = j.patada_t / (DURACION_PATADA * 1.6)
		return [16, 17, 17, 18, 19][clampi(int(f * 5), 0, 4)]
	if estado == "gol" and pelota.get("ultimo", -1) == jugadores.find(j):
		return 11   # festejo: salta con la boca abierta
	if not j.en_piso:
		return 10 if j.vel.y < -250 else (11 if j.vel.y < 250 else 12)
	if absf(j.vel.x) > 40:
		return 1 + int(j.paso / 26.0) % 6
	return 0

## Saque: la pelota cae en la mitad del que recibió el último gol (al arrancar, en el medio)
## y durante SAQUE_SIN_PATEAR segundos nadie puede patear (sí moverse y cabecear).
func _saque(concede := -1):
	jugadores[0].pos = Vector2(300, _alto_piso())
	jugadores[1].pos = Vector2(W - 300, _alto_piso())
	sin_patear = SAQUE_SIN_PATEAR
	for j in jugadores:
		j.vel = Vector2.ZERO
		j.patada_t = -1.0
		j.mareado = 0.0
		j.mira = j.lado   # en el saque cada uno mira al arco rival
	var x := W / 2
	if concede >= 0:
		x = jugadores[concede].pos.x + jugadores[concede].lado * 70   # delante del que saca
	pelota = {pos = Vector2(x, 200), vel = Vector2(randf_range(-30, 30), 0), giro = 0.0, fuego = false, ultimo = -1}
	rastro.clear()
	pelotas_extra.clear()
	grabacion.clear()
	desde_saque = 0.0
	remate_de = -1

func _alto_piso() -> float:
	return SUELO - BOTIN_R * 2 - R + 6

# ---------------------------------------------------------------- bucle

func _physics_process(dt: float):
	t += dt
	cartel_t = maxf(0.0, cartel_t - dt)
	sacudida = maxf(0.0, sacudida - dt * 2.5)
	festejo = maxf(0.0, festejo - dt * 0.4)
	retumbo = maxf(0.0, retumbo - dt * 0.35)
	bronca = maxf(0.0, bronca - dt * 0.4)
	_sonido_tribuna(dt)
	if panel_controles:
		panel_controles.visible = estado != "pausa" and estado != "fin"
	if estado == "pausa" or estado == "fin":
		queue_redraw()
		return
	_actualizar_bengalas(dt)
	_mover_humo_cancha(dt)
	_mover_bengalas_aereas(dt)
	_mover_papelitos(dt)
	estado_t += dt
	_mover_clima(dt)
	match estado:
		"recibimiento":
			_mover_jugadores(dt, false)
			festejo = 1.0
			proxima_bengala_rec -= dt
			if proxima_bengala_rec <= 0.0:
				_tirar_bengalas(3)
				proxima_bengala_rec = randf_range(0.6, 1.2) * (0.6 if es_clasico else 1.0)
			proxima_aerea_rec -= dt
			if proxima_aerea_rec <= 0.0:
				_tirar_bengala_aerea()
				proxima_aerea_rec = randf_range(0.35, 0.8) * (0.6 if es_clasico else 1.0)
			if estado_t > rec_duracion:
				_fin_recibimiento()
		"previa":
			_mover_jugadores(dt, false)
			if estado_t > 1.6:
				estado = "juego"
		"juego":
			sin_patear = maxf(0.0, sin_patear - dt)
			if not gol_de_oro:
				tiempo -= dt
				if tiempo <= 0.0:
					tiempo = 0.0
					var empate: bool = jugadores[0].goles == jugadores[1].goles
					var vale := Partida.empate_permitido()   # liga y amistosos: el empate vale
					if empate and not vale and not tiempo_extra:
						tiempo_extra = true
						tiempo = Partida.TIEMPO_EXTRA
						_mostrar_cartel("¡TIEMPO EXTRA!", "%d segundos más" % Partida.TIEMPO_EXTRA, 2.2)
						_sonar("silbato")
						_saque()
						estado = "previa"
						estado_t = 0.0
					elif empate and not vale:
						gol_de_oro = true
						_mostrar_cartel("¡GOL DE ORO!", "El próximo gol gana", 2.0)
						_sonar("silbato")
					else:
						_terminar()
						return
			_mover_eventos(dt)
			_mover_jugadores(dt, true)
			_mover_pelota(dt)
			_mover_pelotas_extra(dt)
			_grabar(true)
			_contar(dt)
		"gol":
			_mover_jugadores(dt, false)
			_mover_pelota(dt)
			if estado_t <= REPE_DESPUES:
				_grabar(false)
			if estado_t > REPE_ESPERA:
				_empezar_repeticion()
		"repeticion":
			repe_t += dt
			repe_i += dt * Engine.physics_ticks_per_second * REPE_VELOCIDAD
			if repe_i >= grabacion.size() - 1:
				_fin_repeticion()
				return
			_aplicar_cuadro(repe_i)
	queue_redraw()

func _despues_del_gol():
	var limite := Partida.goles_limite()
	if gol_de_oro or (limite > 0 and maxi(jugadores[0].goles, jugadores[1].goles) >= limite):
		_terminar()
	else:
		_saque(1 - pelota.get("anoto", 0))
		estado = "previa"
		estado_t = 0.6

# ---------------------------------------------------------------- estadísticas del partido

## Remate: patada, cabezazo o remate de fuego hacia el arco rival, a menos de REMATE_ZONA de él.
## Va al arco si termina en gol o si el rival la toca cerca de su arco (atajada o despeje).
const REMATE_ZONA := 640.0
const ATAJADA_ZONA := 220.0
var remates := [0, 0]
var al_arco := [0, 0]
var remate_de := -1               # dueño del último remate todavía sin resolver
var remate_t := [-9.0, -9.0]      # cuándo remató cada uno (un cabezazo dura varios pasos)
var campo_rival := [0.0, 0.0]     # segundos con la pelota en el campo que ataca cada uno
var desde_saque := 0.0
var gol_rapido: Array = []        # [segundos desde el saque, quién lo hizo]

func _arco_rival_x(k: int) -> float:
	return W - ARCO_ANCHO if jugadores[k].lado == 1 else ARCO_ANCHO

func _remate(k: int):
	if t - remate_t[k] < 0.3 or signf(pelota.vel.x) != float(jugadores[k].lado):
		return
	if absf(pelota.pos.x - _arco_rival_x(k)) > REMATE_ZONA:
		return
	remate_t[k] = t
	remates[k] += 1
	remate_de = k

func _contar(dt: float):
	desde_saque += dt
	for k in 2:
		if (pelota.pos.x > W / 2) == (jugadores[k].lado == 1):
			campo_rival[k] += dt

# ---------------------------------------------------------------- recibimiento

## Antes del pitazo inicial la hinchada local recibe al equipo: papelitos, trapos con los colores
## del club desplegados sobre la tribuna, bengalas y el canto a todo volumen. En un clásico dura más,
## hay más de todo y una bandera gigante tapa la bandeja de abajo. Cualquier botón lo saltea.
const REC_DURA := 5.5
const REC_DURA_CLASICO := 8.0
const PAPELITOS := 360
const PAPELITOS_CLASICO := 650
var rec_duracion := REC_DURA
var rec_fin := -1.0                 # t en que terminó (los trapos se van enrollando)
var proxima_bengala_rec := 0.0
var cartel_inicio := ""
var papelitos: Array = []           # {pos, vel, color, giro, vgiro, tam, fase}
var trapos: Array = []              # {rect (px de la tribuna), colores, rayas, vertical, escudo, demora}
var tex_escudo_local: Texture2D     # assets/escudos/<id>.png del local, si tiene

func _empezar_recibimiento():
	estado = "recibimiento"
	estado_t = 0.0
	rec_duracion = REC_DURA_CLASICO if es_clasico else REC_DURA
	var asis := Partida.asistencia()
	var hc := Partida.colores_hinchada()
	var cols: Array = [hc[0], hc[1], Color.WHITE, hc[0], hc[1]]
	var n := int((PAPELITOS_CLASICO if es_clasico else PAPELITOS) * clampf(asis, 0.35, 1.0)) if asis > 0.0 else 0
	for i in n:
		papelitos.append({pos = Vector2(randf_range(-40 - margen_x, W + 40 + margen_x), randf_range(-extra - 700, -extra - 10)),
			vel = Vector2(randf_range(-30, 30), randf_range(70, 130)), color = cols[randi() % cols.size()],
			giro = randf() * TAU, vgiro = randf_range(-7, 7), tam = randf_range(7, 12), fase = randf() * TAU})
	_armar_trapos(hc, asis)
	_tirar_bengalas(3)
	proxima_bengala_rec = 0.5

func _armar_trapos(hc: Array, asis: float):
	trapos.clear()
	if zonas_asientos.is_empty():
		return
	tex_escudo_local = Escudo.textura(Partida.equipo(Partida.equipo_local()))
	var con_escudo := tex_escudo_local != null
	var abajo: Rect2 = zonas_asientos[-1]
	if es_clasico:   # bandera gigante sobre la bandeja de abajo
		var r := Rect2(abajo.position.x + abajo.size.x * 0.12, abajo.position.y + abajo.size.y * 0.08, abajo.size.x * 0.76, abajo.size.y * 0.8)
		trapos.append({rect = r, colores = [hc[0], hc[1]], rayas = 7, vertical = true, escudo = con_escudo, demora = 0.3})
	for z: Rect2 in zonas_asientos:
		var cant := int(round(lerpf(2.0, 5.0, clampf(asis, 0.0, 1.0))))
		for i in cant:
			var ancho := z.size.x * randf_range(0.1, 0.16)
			var alto := minf(z.size.y * 0.42, ancho * 0.45)
			var x := z.position.x + z.size.x * (i + 0.5) / cant - ancho / 2 + randf_range(-20, 20)
			var y := z.position.y + randf_range(0.1, 0.45) * (z.size.y - alto)
			var r := Rect2(x, y, ancho, alto)
			if es_clasico and z == abajo and r.intersects(trapos[0].rect):
				continue
			var c := [hc[0], hc[1]] if randf() < 0.5 else [hc[1], hc[0]]
			trapos.append({rect = r, colores = c, rayas = [2, 3, 3, 5].pick_random(), vertical = randf() < 0.5,
				escudo = con_escudo and randf() < 0.55, demora = randf_range(0.0, 1.2)})   # con el escudo o lisos

func _fin_recibimiento():
	if estado != "recibimiento":
		return
	rec_fin = t
	festejo = 0.6
	estado = "previa"
	estado_t = 0.0
	_arrancar()

func _mover_papelitos(dt: float):
	if papelitos.is_empty():
		return
	var piso := SUELO + 40.0
	for p in papelitos:
		p.fase += dt * 3.0
		p.pos += (p.vel + Vector2(sin(p.fase) * 40.0 + viento * 0.02, 0)) * dt
		p.giro += p.vgiro * dt
	papelitos = papelitos.filter(func(p): return p.pos.y < piso)

func _dibujar_papelitos():
	for p in papelitos:
		var ancho: float = p.tam * absf(cos(p.giro))   # se dan vuelta mientras caen
		draw_rect(Rect2(p.pos - Vector2(ancho / 2, p.tam * 0.35), Vector2(maxf(ancho, 1.0), p.tam * 0.7)), p.color)

func _dibujar_trapos(origen: Vector2, esc: float, tinte: Color):
	if trapos.is_empty():
		return
	var vive := t - rec_fin if rec_fin >= 0.0 else -1.0
	var se_va := clampf(vive / 0.9, 0.0, 1.0) if vive >= 0.0 else 0.0   # al terminar se enrollan
	if se_va >= 1.0:
		trapos.clear()
		return
	for tr in trapos:
		var abre := smoothstep(0.0, 0.8, estado_t - tr.demora) if rec_fin < 0.0 else 1.0
		abre *= 1.0 - smoothstep(0.0, 1.0, se_va)
		if abre <= 0.0:
			continue
		var r: Rect2 = tr.rect
		var cols := 14
		var alto: float = r.size.y * abre
		var bandas: int = 1 if tr.vertical else tr.rayas
		if alto / bandas < 1.0:   # todavía enrollado: un polígono tan finito no se puede dibujar
			continue
		for i in cols:
			var x0: float = r.position.x + r.size.x * i / cols
			var x1: float = r.position.x + r.size.x * (i + 1) / cols
			var o0 := sin(t * 3.2 + x0 * 0.02) * r.size.y * 0.06
			var o1 := sin(t * 3.2 + x1 * 0.02) * r.size.y * 0.06
			for b in bandas:
				var y0: float = r.position.y + alto * b / bandas
				var y1: float = r.position.y + alto * (b + 1) / bandas
				var k: int = (i * tr.rayas / cols) if tr.vertical else b
				var col: Color = tr.colores[k % 2] * tinte
				var sombra := 0.85 + 0.15 * sin(t * 3.2 + x0 * 0.02 + 1.2)   # pliegues
				col = Color(col.r * sombra, col.g * sombra, col.b * sombra)
				draw_colored_polygon(PackedVector2Array([
					origen + Vector2(x0, y0 + o0) * esc, origen + Vector2(x1, y0 + o1) * esc,
					origen + Vector2(x1, y1 + o1) * esc, origen + Vector2(x0, y1 + o0) * esc]), col)
		if abre < 0.9:
			continue
		if tr.escudo:   # el escudo del club en el medio, flameando con la tela
			var e: float = minf(r.size.y * 0.82, r.size.x * 0.9)
			var cx: float = r.get_center().x
			var cy: float = r.get_center().y + sin(t * 3.2 + cx * 0.02) * r.size.y * 0.06
			draw_texture_rect(tex_escudo_local, Rect2(origen + Vector2(cx - e / 2, cy - e / 2) * esc, Vector2(e, e) * esc), false, tinte)

func _dibujar_recibimiento():
	var alto := H + extra
	var caja := Rect2(14, 14, 270, 44)
	draw_rect(caja, Color(0.04, 0.06, 0.12, 0.88))
	draw_rect(Rect2(caja.position, Vector2(6, caja.size.y)), Estilo.ORO)
	if fmod(t, 1.0) < 0.6:
		draw_circle(caja.position + Vector2(28, 22), 8, Color(0.95, 0.15, 0.15))
	draw_string(fuente, caja.position + Vector2(44, 31), "RECIBIMIENTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	var hinchada := "LA HINCHADA DE %s" % Partida.equipo(Partida.equipo_local()).nombre.to_upper()
	_texto_hud(caja.position + Vector2(8, caja.size.y + 20), hinchada, -1, 15, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
	if estado_t > REPE_SALTEAR:
		var a := 0.8 * clampf((estado_t - REPE_SALTEAR) * 3, 0, 1)
		draw_rect(Rect2(-margen_x, alto - 26, W + 2 * margen_x, 26), Color(0, 0, 0, 0.6 * a))
		draw_string(fuente, Vector2(0, alto - 8), "Tocá cualquier botón para empezar", HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color(1, 1, 1, a))

# ---------------------------------------------------------------- repetición del gol

## Se graba cada paso de física de la jugada; después del gol se vuelve a dibujar
## en cámara lenta. Cualquier botón (menos Esc, que pausa) la saltea.
const REPE_ANTES := 2.5          # segundos de jugada antes del gol
const REPE_DESPUES := 0.5        # y después, para ver la pelota en la red
const REPE_VELOCIDAD := 0.5      # cámara lenta
const REPE_ESPERA := 1.8         # festejo en vivo antes de la repetición
const REPE_SALTEAR := 0.4        # recién se puede saltear pasado este tiempo
var grabacion: Array = []        # [pelota pos, giro, fuego, rastro, [jugador...]] por paso
var repe_i := 0.0                # cuadro que se está mostrando (con decimales: se interpola)
var repe_t := 0.0
var repe_final: Array = []       # cómo quedó todo en vivo, para volver después

func _captura() -> Array:
	var js := []
	for j in jugadores:
		js.append([j.pos, j.vel, j.mira, j.paso, j.patada_t, j.en_piso, j.mareado, j.poder_listo])
	return [pelota.pos, pelota.giro, pelota.fuego, rastro.duplicate(), js]

func _grabar(recortar: bool):
	grabacion.append(_captura())
	if recortar:
		var tope := int(REPE_ANTES * Engine.physics_ticks_per_second)
		if grabacion.size() > tope:
			grabacion.pop_front()

func _aplicar_cuadro(i: float):
	var k := clampi(int(i), 0, grabacion.size() - 1)
	var a: Array = grabacion[k]
	var b: Array = grabacion[mini(k + 1, grabacion.size() - 1)]
	var f := i - k
	pelota.pos = a[0].lerp(b[0], f)
	pelota.giro = lerpf(a[1], b[1], f)
	pelota.fuego = a[2]
	rastro = a[3].duplicate()
	for n in jugadores.size():
		var j: Dictionary = jugadores[n]
		var ja: Array = a[4][n]
		var jb: Array = b[4][n]
		j.pos = ja[0].lerp(jb[0], f)
		j.vel = ja[1]
		j.mira = ja[2]
		j.paso = ja[3]
		j.patada_t = ja[4]
		j.en_piso = ja[5]
		j.mareado = ja[6]
		j.poder_listo = ja[7]

func _empezar_repeticion():
	if grabacion.size() < 2:
		_despues_del_gol()
		return
	repe_final = _captura()
	repe_i = 0.0
	repe_t = 0.0
	cartel_t = 0.0
	sacudida = 0.0
	estado = "repeticion"
	estado_t = 0.0
	_aplicar_cuadro(0.0)

func _fin_repeticion():
	grabacion = [repe_final]
	_aplicar_cuadro(0.0)
	grabacion.clear()
	_despues_del_gol()

# ---------------------------------------------------------------- jugadores

func _mover_jugadores(dt: float, control: bool):
	for k in 2:
		var j: Dictionary = jugadores[k]
		var ctl := {izq = false, der = false, salto = false, patada = false, poder = false}
		if control and j.mareado <= 0.0:
			ctl = _ia(j, jugadores[1 - k], dt) if j.cpu else _leer_controles(k)
		j.mareado = maxf(0.0, j.mareado - dt)
		if evento == "invertidos" and control and (not j.cpu or evento_t > EVENTOS.invertidos[2] - INVERTIDOS_CPU):
			var izq: bool = ctl.izq   # izquierda y derecha dadas vuelta (la PC se acostumbra enseguida)
			ctl.izq = ctl.der
			ctl.der = izq
		var ant: Dictionary = j.ant
		var dir := int(ctl.der) - int(ctl.izq)
		if dir != 0:
			j.mira = dir   # se da vuelta apenas cambia de dirección
		var agarre := 5.0 if clima in [1, 4] else 14.0       # en la lluvia los botines patinan
		var vel_max: float = VEL_CAMINAR * (0.82 if clima == 2 else 1.0) * j.fisico   # en la nieve cuesta correr
		j.paso += absf(j.vel.x) * dt
		j.vel.x = lerpf(j.vel.x, dir * vel_max, minf(1.0, dt * (agarre if j.en_piso else 7.0)))
		if ctl.salto and not ant.get("salto", false) and j.en_piso:
			j.vel.y = -VEL_SALTO * j.fisico
			j.en_piso = false
		if ctl.patada and not ant.get("patada", false) and j.patada_t < 0.0 and sin_patear <= 0.0:
			j.patada_t = 0.0
			j.pego = false
			j.mira = j.lado   # la patada siempre va hacia el arco rival: se da vuelta para patear
		if ctl.poder and not ant.get("poder", false) and j.poder >= 1.0 and not j.poder_listo:
			j.poder_listo = true
			_sonar("poder")
		j.ant = ctl
		if j.patada_t >= 0.0:
			j.patada_t += dt
			if j.patada_t > DURACION_PATADA * 1.6:
				j.patada_t = -1.0
		if estado == "juego" and Partida.poder_activo():
			j.poder = minf(1.0, j.poder + CARGA_PODER * dt * (LOCAL_CARGA_PODER if j.local else 1.0))
		j.silbido_t = maxf(0.0, j.silbido_t - dt)
		j.vel.y += GRAVEDAD * (LUNAR_GRAV if evento == "lunar" else 1.0) * dt
		j.pos += j.vel * dt
		_limitar_jugador(j)
	_choque_jugadores()

func _limitar_jugador(j: Dictionary):
	var piso := _alto_piso()
	if j.pos.y >= piso:
		j.pos.y = piso
		j.vel.y = 0.0
		j.en_piso = true
	j.pos.x = clampf(j.pos.x, R, W - R)
	var techo := -extra + CABEZA.y + 8   # la cabeza no se sale de la ventana (pasa con la gravedad lunar)
	if j.pos.y < techo:
		j.pos.y = techo
		j.vel.y = maxf(j.vel.y, 0.0)
	# los arcos: por arriba del travesaño no se entra; por abajo, la cabeza choca con el travesaño
	for lado in [-1, 1]:
		var adentro: bool = j.pos.x < ARCO_ANCHO + R if lado == -1 else j.pos.x > W - ARCO_ANCHO - R
		if not adentro:
			continue
		var borde := ARCO_ANCHO + R if lado == -1 else W - ARCO_ANCHO - R
		# por abajo tampoco: el cuerpo llega hasta la línea, no se mete en la red
		var linea := ARCO_ANCHO + ARCO_PISAR if lado == -1 else W - ARCO_ANCHO - ARCO_PISAR
		j.pos.x = maxf(j.pos.x, linea) if lado == -1 else minf(j.pos.x, linea)
		if j.pos.y - R < TRAVESANO + 6:
			if j.pos.y < TRAVESANO:          # arriba del travesaño: no se mete en el arco
				j.pos.x = borde
			else:                            # abajo: se golpea la cabeza
				j.pos.y = TRAVESANO + 6 + R
				j.vel.y = maxf(j.vel.y, 0.0)

func _choque_jugadores():
	var a: Dictionary = jugadores[0]
	var b: Dictionary = jugadores[1]
	var d: Vector2 = b.pos - a.pos
	var dist := d.length()
	if dist < R * 2 and dist > 0.01:
		var n := d / dist
		var empuje := (R * 2 - dist) / 2
		a.pos -= n * empuje
		b.pos += n * empuje
		# si uno cae encima del otro, queda parado sobre su cabeza
		if n.y > 0.6 and a.vel.y > 0:
			a.vel.y = 0; a.en_piso = true
		elif n.y < -0.6 and b.vel.y > 0:
			b.vel.y = 0; b.en_piso = true

func _botin(j: Dictionary) -> Vector2:
	# el botín cuelga debajo de la cabeza y, al patear, gira hacia adelante y arriba
	var ang: float = 0.0
	if j.patada_t >= 0.0:
		var f: float = clampf(j.patada_t / DURACION_PATADA, 0.0, 1.0)
		ang = sin(f * PI * 0.5) * deg_to_rad(115) if j.patada_t <= DURACION_PATADA else deg_to_rad(115) * (1.0 - (j.patada_t - DURACION_PATADA) / (DURACION_PATADA * 0.6))
	var base := Vector2(j.lado * 8, R + BOTIN_R - 4)
	return j.pos + Vector2(0, 6) + (base - Vector2(0, 6)).rotated(-j.lado * ang)

# ---------------------------------------------------------------- pelota

func _mover_pelota(dt: float):
	var p := pelota
	# subpasos para que a alta velocidad no atraviese nada
	var pasos := int(ceil(p.vel.length() * dt / (BR * 0.5))) + 1
	var h := dt / pasos
	for i in pasos:
		if not p.fuego:
			p.vel.y += GRAV_PELOTA * pelota_def[4] * (1.35 if evento == "pinchada" else (LUNAR_GRAV if evento == "lunar" else 1.0)) * h
			p.vel.x *= 1.0 - ROCE_AIRE * h   # el aire la frena un poco
			if p.pos.y < SUELO - BR - 4:
				p.vel.x += viento * h
		p.pos += p.vel * h
		_pelota_arcos(p)
		for k in 2:
			_pelota_jugador(p, k)
		_pelota_bordes(p, h)   # al final: un jugador no puede hundir la pelota en el pasto
		if estado == "juego":
			_revisar_gol(p)
	p.vel = p.vel.limit_length(1500.0)
	p.giro += p.vel.x * dt / BR
	if p.fuego:
		rastro.push_front(p.pos)
		if rastro.size() > 14:
			rastro.pop_back()
	elif not rastro.is_empty():
		rastro.pop_back()

func _pelota_bordes(p: Dictionary, h: float):
	if p.pos.y > SUELO - BR:
		p.pos.y = SUELO - BR
		if p.fuego:
			p.fuego = false
		if absf(p.vel.y) > PIQUE_MINIMO:
			if absf(p.vel.y) > 260: _sonar("pique", 0.4)
			p.vel.y = -p.vel.y * minf(0.95, PIQUE_REBOTE[clima] * pelota_def[3] * (0.25 if evento == "pinchada" else 1.0)) * (1.0 - desgaste * 0.25)
			p.vel.x *= lerpf(PIQUE_ROCE[clima], 0.85, desgaste)   # el barro la frena
		else:
			p.vel.y = 0.0
			p.vel.x *= maxf(0.0, 1.0 - lerpf(RUEDA_ROCE[clima] * pelota_def[5] * (3.0 if evento == "pinchada" else 1.0), 2.5, desgaste) * h)
	if p.pos.y < BR - extra:   # el techo es el borde de arriba de la ventana (más alta que 648, ver extra)
		p.pos.y = BR - extra
		p.vel.y = absf(p.vel.y) * 0.6
		p.fuego = false
	if p.pos.x < BR:
		p.pos.x = BR; p.vel.x = absf(p.vel.x) * 0.6; p.fuego = false
	elif p.pos.x > W - BR:
		p.pos.x = W - BR; p.vel.x = -absf(p.vel.x) * 0.6; p.fuego = false

func _pelota_arcos(p: Dictionary):
	# travesaños: segmentos con grosor que van del fondo de la red hasta el palo
	for seg in [[Vector2(0, TRAVESANO), Vector2(ARCO_ANCHO + 20, TRAVESANO)], [Vector2(W - ARCO_ANCHO - 20, TRAVESANO), Vector2(W, TRAVESANO)]]:
		var cerca := Geometry2D.get_closest_point_to_segment(p.pos, seg[0], seg[1])
		var d: Vector2 = p.pos - cerca
		var dist := d.length()
		if dist < BR + 5 and dist > 0.001:
			var n := d / dist
			p.pos = cerca + n * (BR + 5)
			var vn: float = p.vel.dot(n)
			if vn < 0:
				p.vel -= 1.65 * vn * n
				if absf(vn) > 300:
					_sonar("palo")
					sacudida = 0.3
			# arriba del arco no se queda: el techo de la red cae hacia la cancha y la pelota rueda afuera
			if n.y < -0.5:
				var hacia: float = 1.0 if seg[0].x == 0.0 else -1.0
				if p.vel.x * hacia < TECHO_RODAR:
					p.vel.x = hacia * TECHO_RODAR
			p.fuego = false

func _pelota_jugador(p: Dictionary, k: int):
	var j: Dictionary = jugadores[k]
	# el botín, si está pateando, le da con toda
	var b := _botin(j)
	var db: Vector2 = p.pos - b
	if db.length() < BR + BOTIN_R + 4:
		if j.patada_t >= 0.0 and j.patada_t <= DURACION_PATADA * 1.1 and not j.pego:
			j.pego = true
			_patear(p, j, k)
			return
		if db.length() < BR + BOTIN_R:
			_rebote(p, b, BR + BOTIN_R, j.vel, 0.45, k)
	# cuerpo (entre la cabeza y los botines): frena las pelotas que vienen rodando
	var cuerpo: Vector2 = j.pos + Vector2(j.lado * 4, R + 10)
	if not p.fuego and (p.pos - cuerpo).length() < BR + CUERPO_R:
		_rebote(p, cuerpo, BR + CUERPO_R, j.vel, 0.4, k)
		_despejar(p, j)
	var dh: Vector2 = p.pos - j.pos
	if dh.length() < BR + R:
		if p.fuego and p.ultimo != k:   # la pelota de fuego atropella y sigue
			j.mareado = 1.3
			j.vel = Vector2(signf(p.vel.x) * 260, -380)
			j.en_piso = false
			_sonar("palo")
			sacudida = 0.5
			p.pos = j.pos + dh.normalized() * (BR + R + 1)
			return
		_rebote(p, j.pos, BR + R, j.vel, 0.62, k)
		_despejar(p, j)
		# cabezazo: si salta y la toca, sale con más fuerza hacia el arco contrario
		p.cabeza = k if dh.y < 0 else -1   # último toque con la cabeza (para el logro)
		if not j.en_piso and j.vel.y < 0 and dh.y < 0:
			p.vel += Vector2(j.lado * 160, -120)
			_remate(k)

## Rebote defensivo: si la pelota le pega a un jugador cerca de su propio arco y sale hacia ese
## arco, se desvía hacia afuera (como un despeje). Evita goles en contra absurdos de rebote.
const DESPEJE_ZONA := 320.0

func _despejar(p: Dictionary, j: Dictionary):
	var arco_propio := 0.0 if j.lado == 1 else W
	if absf(p.pos.x - arco_propio) < DESPEJE_ZONA and p.vel.x * j.lado < 0.0:
		p.vel.x = absf(p.vel.x) * 0.55 * j.lado + j.lado * 120.0
		p.vel.y = minf(p.vel.y, -260.0)   # y para arriba, lejos del arco

func _rebote(p: Dictionary, centro: Vector2, distancia: float, vel_cuerpo: Vector2, rest: float, k: int):
	var d: Vector2 = p.pos - centro
	var n := d.normalized() if d.length() > 0.001 else Vector2.UP
	p.pos = centro + n * distancia
	var rel: Vector2 = p.vel - vel_cuerpo
	var vn := rel.dot(n)
	if vn < 0:
		p.vel -= (1.0 + rest) * vn * n
		p.vel += vel_cuerpo * 0.35
		if absf(vn) > 200:
			_sonar("toque", 0.5)
			_tocar(k)
	p.fuego = false if p.ultimo != k else p.fuego

func _patear(p: Dictionary, j: Dictionary, k: int):
	if j.poder_listo:
		# remate de fuego: recto al arco rival, sin gravedad hasta que pique
		j.poder_listo = false
		j.poder = 0.0
		var arco := Vector2(W - ARCO_ANCHO * 0.4 if j.lado == 1 else ARCO_ANCHO * 0.4, (TRAVESANO + SUELO) / 2 + randf_range(-30, 30))
		p.vel = (arco - p.pos).normalized() * 1150.0
		p.fuego = true
		p.ultimo = k
		sacudida = 0.6
		_sonar("fuego")
		_mostrar_cartel("¡REMATE DE FUEGO!", "", 0.9)
		_remate(k)
		return
	var altura := clampf((j.pos.y + R - p.pos.y) / 90.0, -0.3, 1.0)   # pelota alta = sale más plana
	var dir := Vector2(j.lado, -0.62 + altura * 0.35).normalized()
	p.vel = dir * FUERZA_PATADA * j.fisico * (0.6 if evento == "pinchada" else 1.0) + Vector2(j.vel.x * 0.4, 0)
	p.cabeza = -1
	p.fuego = false
	p.ultimo = k
	_tocar(k)
	_remate(k)
	_sonar("patada")
	sacudida = 0.15

func _tocar(k: int):
	if remate_de >= 0 and remate_de != k:   # el rival la toca: si fue cerca de su arco, el remate iba al arco
		if absf(pelota.pos.x - _arco_rival_x(remate_de)) < ATAJADA_ZONA and pelota.pos.y > TRAVESANO - 10:
			al_arco[remate_de] += 1
		remate_de = -1
	pelota.ultimo = k
	var j: Dictionary = jugadores[k]
	j.poder = minf(1.0, j.poder + CARGA_TOQUE)
	# la hinchada local silba al visitante cuando toca la pelota cerca del arco local
	if not j.local and j.silbido_t <= 0.0:
		var arco_local := 0.0 if jugadores[1 - k].lado == 1 else W
		if absf(pelota.pos.x - arco_local) < SILBIDO_ZONA:
			j.poder = maxf(0.0, j.poder - SILBIDO_PODER - CARGA_TOQUE)
			j.silbido_t = 1.0

func _revisar_gol(p: Dictionary):
	if p.get("borrar", false):
		return   # pelota extra que ya fue gol: se está yendo
	if p.pos.y < TRAVESANO:
		return
	var anota := -1
	if p.pos.x < ARCO_ANCHO - BR:
		anota = 1       # entró en el arco izquierdo: gol del jugador 2
	elif p.pos.x > W - ARCO_ANCHO + BR:
		anota = 0
	if anota < 0:
		return
	var j: Dictionary = jugadores[anota]
	j.goles += 2 if evento == "doble" else 1
	if p.get("extra", false):
		var limite := Partida.goles_limite()
		if not gol_de_oro and not (limite > 0 and j.goles >= limite):
			_gol_extra(p, anota)   # gol con una de las pelotas que cayeron: vale, pero se sigue jugando
			return
	p.anoto = anota
	if anota == 0 and not j.cpu:
		if p.get("cabeza", -1) == 0:
			gol_cabeza = true
		if desde_saque < 5.0:
			gol_relampago = true
	if remate_de != anota and p.get("ultimo", -1) == anota:   # gol de rebote: igual fue un remate
		remates[anota] += 1
		remate_de = anota
	if remate_de == anota:
		al_arco[anota] += 1
	remate_de = -1
	if gol_rapido.is_empty() or desde_saque < gol_rapido[0]:
		gol_rapido = [desde_saque, anota]
	if Partida.modo != Partida.Modo.VERSUS and not jugadores[0].cpu:
		perdia_por = maxi(perdia_por, jugadores[1].goles - jugadores[0].goles)
		if anota == 0 and p.fuego:
			Partida.desbloquear("gol_de_fuego")
	var frase: String = "¡GOLAZO!" if p.fuego else FRASES_GOL[randi() % FRASES_GOL.size()]
	_mostrar_cartel(frase, ("¡Vale doble! " if evento == "doble" else "") + "Gol de " + j.equipo.nombre, 2.2)
	estado = "gol"
	estado_t = 0.0
	festejo = 1.0 if j.local else 0.0   # la hinchada (toda local) solo festeja los goles de su equipo
	bronca = 0.0 if j.local else 1.0
	if j.local:
		_tirar_bengalas(3 if es_clasico else randi_range(2, 3))
		aereas_pendientes += randi_range(4, 6) if es_clasico else randi_range(3, 4)
	sacudida = 0.7
	retumbo = maxf(retumbo, 1.0 if j.local else 0.45)   # con gol del local se viene abajo el estadio
	_vibrar(450 if j.local else 250)
	p.vel *= 0.3
	p.fuego = false
	if silencio_t > 0.0 and canto:   # con el gol se acaba el silencio
		silencio_t = 0.0
		_proximo_tema()
	_sonar("gol")

# ---------------------------------------------------------------- controles

func _tecla(codigos: Array) -> bool:
	for c in codigos:
		if Input.is_physical_key_pressed(c):
			return true
	return false

func _leer_controles(k: int) -> Dictionary:
	var versus := Partida.modo == Partida.Modo.VERSUS
	var c := {}
	if k == 0 and not versus:
		c = {izq = _tecla([KEY_LEFT, KEY_A]), der = _tecla([KEY_RIGHT, KEY_D]), salto = _tecla([KEY_UP, KEY_W]),
			patada = _tecla([KEY_SPACE, KEY_J]), poder = _tecla([KEY_E, KEY_K, KEY_X])}
	elif k == 0:
		c = {izq = _tecla([KEY_A]), der = _tecla([KEY_D]), salto = _tecla([KEY_W]), patada = _tecla([KEY_SPACE, KEY_F]), poder = _tecla([KEY_E, KEY_G])}
	else:
		c = {izq = _tecla([KEY_LEFT]), der = _tecla([KEY_RIGHT]), salto = _tecla([KEY_UP]),
			patada = _tecla([KEY_ENTER, KEY_KP_ENTER, KEY_PERIOD, KEY_KP_0]), poder = _tecla([KEY_SHIFT, KEY_SLASH, KEY_KP_1])}
	# joystick: el 0 es del jugador 1, el 1 del jugador 2
	var dev := k
	if dev in Input.get_connected_joypads():
		var x := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		c.izq = c.izq or x < -0.4 or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT)
		c.der = c.der or x > 0.4 or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT)
		c.salto = c.salto or Input.is_joy_button_pressed(dev, JOY_BUTTON_A) or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP)
		c.patada = c.patada or Input.is_joy_button_pressed(dev, JOY_BUTTON_X) or Input.is_joy_button_pressed(dev, JOY_BUTTON_B)
		c.poder = c.poder or Input.is_joy_button_pressed(dev, JOY_BUTTON_Y) or Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)
	if k == 0 and tactil:
		for b in toques.values():
			c[b] = true
	return c

func _input(ev: InputEvent):
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		ev = ev.duplicate()
		ev.position -= Vector2(margen_x, extra)   # la cancha está centrada y los botones, corridos hacia abajo
	if ev is InputEventScreenTouch:
		tactil = true
		if ev.pressed:
			for nombre in BOTONES_TACTILES:
				if nombre == "pausa":
					if estado in ["juego", "previa", "gol"] and ev.position.distance_to(_boton_tactil(nombre)) < PAUSA_TACTIL_RADIO + 14:
						_pausar(true)
						get_viewport().set_input_as_handled()
						return
				elif ev.position.distance_to(_boton_tactil(nombre)) < 62:
					toques[ev.index] = nombre
		else:
			toques.erase(ev.index)
	elif ev is InputEventScreenDrag and toques.has(ev.index):
		for nombre in ["izq", "der"]:
			if ev.position.distance_to(_boton_tactil(nombre)) < 62:
				toques[ev.index] = nombre

func _unhandled_input(ev: InputEvent):
	if estado == "fin":
		if ev.is_action_pressed("ui_right") or ev.is_action_pressed("ui_down"):
			_marcar_fin(elegido_fin + 1)
		elif ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_up"):
			_marcar_fin(elegido_fin - 1)
		elif ev.is_action_pressed("ui_accept"):
			acciones_fin[elegido_fin].call()
		return
	if estado == "pausa" and not botones_pausa.is_empty():
		var volumen: bool = PAUSA_ITEMS[elegido_pausa] in ["hinchada", "efectos"]
		if ev.is_action_pressed("ui_down"):
			_marcar_pausa(elegido_pausa + 1); return
		elif ev.is_action_pressed("ui_up"):
			_marcar_pausa(elegido_pausa - 1); return
		elif volumen and (ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right")):
			_accion_pausa(-1 if ev.is_action_pressed("ui_left") else 1); return
		elif ev.is_action_pressed("ui_accept"):
			_accion_pausa(1)
			get_viewport().set_input_as_handled()
			return
	if estado == "repeticion" and repe_t > REPE_SALTEAR and not ev.is_action_pressed("ui_cancel") and _saltea(ev):
		_fin_repeticion()
		get_viewport().set_input_as_handled()
		return
	if estado == "recibimiento" and estado_t > REPE_SALTEAR and not ev.is_action_pressed("ui_cancel") and _saltea(ev):
		_fin_recibimiento()
		get_viewport().set_input_as_handled()
		return
	var pausa_toque: bool = ev is InputEventScreenTouch and ev.pressed and ev.position.y < 80 and absf(ev.position.x - margen_x - W / 2) < 120
	if ev.is_action_pressed("ui_cancel") or pausa_toque or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
		_pausar(estado != "pausa")

func _saltea(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		return ev.pressed and not ev.echo
	if ev is InputEventJoypadButton:
		return ev.pressed and ev.button_index != JOY_BUTTON_START
	if ev is InputEventScreenTouch or ev is InputEventMouseButton:
		return ev.pressed
	return false

# ---------------------------------------------------------------- IA

func _ia(j: Dictionary, otro: Dictionary, dt: float) -> Dictionary:
	var dif: float = clampf(Partida.dificultad(j.eq) + (LOCAL_DIFICULTAD if j.local else VISITA_DIFICULTAD), 0.05, 1.0)
	var p := pelota
	for e in pelotas_extra:   # con varias pelotas, va a la que tiene más cerca
		if e.pos.distance_to(j.pos) < p.pos.distance_to(j.pos) - 60:
			p = e
	var s: float = j.lado                       # hacia dónde ataca
	var ia: Dictionary = j.ia
	ia.pensar -= dt
	if ia.pensar <= 0.0:
		ia.pensar = lerpf(0.32, 0.06, dif) * randf_range(0.7, 1.3)
		var futuro: Vector2 = p.pos + p.vel * lerpf(0.05, 0.3, dif)
		var propio_arco := W if s < 0 else 0.0
		var detras: bool = (p.pos.x - j.pos.x) * s < -10    # la pelota quedó entre él y su arco
		if detras:
			ia.objetivo = futuro.x - s * 90
		else:
			ia.objetivo = futuro.x - s * lerpf(70, 42, dif)
		# si el rival tiene la pelota cerca del arco propio, volver a cubrir
		if absf(p.pos.x - propio_arco) < 330 and p.vel.x * s < 0:
			ia.objetivo = lerpf(ia.objetivo, propio_arco + s * 150, 0.4)
		# modo arquero: si el rival llega antes a la pelota en mi mitad, o la pelota viene
		# rápido hacia mi arco, vuelvo a cubrir el arco (más seguido cuanto más difícil)
		var mi_dist: float = absf(j.pos.x - p.pos.x)
		var su_dist: float = absf(otro.pos.x - p.pos.x)
		var en_mi_mitad: bool = absf(p.pos.x - propio_arco) < W * 0.55
		var viene: bool = p.vel.x * s < -250 and absf(p.pos.x - propio_arco) < W * 0.6
		if ((su_dist + 30 < mi_dist and en_mi_mitad) or viene) and randf() < 0.6 + dif * 0.4:
			var guardia := propio_arco + s * (ARCO_ANCHO + 95)
			ia.objetivo = lerpf(guardia, futuro.x - s * 50, 0.25)
		# en el saque, el que no tiene la pelota espera cerca de su arco (evita goles desde el saque)
		if desde_saque < SAQUE_ESPERA and absf(p.pos.x - propio_arco) > W * 0.5:
			ia.objetivo = lerpf(propio_arco + s * (ARCO_ANCHO + 130), futuro.x, 0.15)
		ia.objetivo += randf_range(-1, 1) * (1.0 - dif) * 70
		var dx: float = p.pos.x - j.pos.x
		ia.saltar = absf(dx) < 130 and p.pos.y < j.pos.y - 55 and p.pos.y > j.pos.y - 260 and p.vel.y > -250 and randf() < 0.35 + dif * 0.6
		# defender un remate de fuego saltando
		if p.fuego and p.ultimo != jugadores.find(j) and randf() < dif * 0.7:
			ia.saltar = true
		# arquero: si la pelota viene alta hacia mi arco y estoy cerca, salto a cabecearla
		var cerca_arco: bool = absf(j.pos.x - propio_arco) < 260
		if cerca_arco and p.vel.x * s < -150 and p.pos.y < j.pos.y - 30 and absf(dx) < 220 and randf() < 0.3 + dif * 0.6:
			ia.saltar = true
		var adelante := dx * s
		ia.patear = adelante > -5 and adelante < 95 and absf(p.pos.y - (j.pos.y + R)) < 75 and randf() < 0.45 + dif * 0.5
		# el remate de fuego lo guarda para cuando está cerca del arco rival (no desde el saque)
		var cerca_rival: bool = absf(p.pos.x - (W - propio_arco)) < 650
		ia.poder = j.poder >= 1.0 and adelante > 0 and adelante < 220 and cerca_rival and desde_saque > SAQUE_ESPERA and randf() < 0.5
	var c := {izq = false, der = false, salto = ia.saltar, patada = ia.patear, poder = ia.get("poder", false)}
	var diff: float = ia.objetivo - j.pos.x
	if absf(diff) > 12:
		var lento := randf() > lerpf(0.75, 1.0, dif)   # los fáciles a veces se quedan dormidos
		if not lento:
			c.izq = diff < 0
			c.der = diff > 0
	ia.saltar = ia.saltar and not j.en_piso   # un solo pulso de salto
	if j.patada_t >= 0.0: ia.patear = false
	return c

# ---------------------------------------------------------------- fin, pausa y carteles

func _mostrar_cartel(texto: String, sub := "", dur := 1.5):
	cartel = texto
	cartel_sub = sub
	cartel_t = dur

var proximo_txt := ""   # en un torneo: contra quién es el partido que sigue

func _terminar():
	estado = "fin"
	cartel_t = 0.0   # que no quede un cartel del juego detrás de la pantalla final
	_sonar("silbato")
	var g0: int = jugadores[0].goles
	var g1: int = jugadores[1].goles
	var gano := g0 > g1
	var titulo := ""
	var sub: String = "%s %d - %d %s" % [jugadores[0].equipo.nombre, g0, g1, jugadores[1].equipo.nombre]
	acciones_fin = []
	var textos := []
	var premio := ""
	if Partida.desafio_activo:
		var logrado := Partida.desafio_logrado(g0, g1, gol_cabeza)
		var ya := Partida.desafio_cumplido_hoy()
		if logrado:
			Partida.registrar_desafio_cumplido()
		titulo = "¡DESAFÍO CUMPLIDO!" if logrado else "DESAFÍO NO CUMPLIDO"
		var r := Partida.racha_actual()
		if logrado and not ya:
			premio = "Racha: %d %s" % [r, "día" if r == 1 else "días seguidos"]
		elif logrado:
			premio = "Ya lo habías cumplido hoy · Racha: %d" % r
		else:
			premio = Partida.OBJETIVOS[Partida.desafio.objetivo] + " · Podés intentarlo de nuevo"
		textos = ["REINTENTAR", "MENÚ"]
		acciones_fin = [_reiniciar, func(): _ir(Partida.MENU)]
	elif Partida.modo == Partida.Modo.VERSUS:
		titulo = "EMPATE" if g0 == g1 else "¡GANÓ %s!" % (jugadores[0].equipo.nombre if gano else jugadores[1].equipo.nombre).to_upper()
		textos = ["REVANCHA", "CAMBIAR", "MENÚ"]
		acciones_fin = [_reiniciar, func(): _ir(Partida.SELECCION), func(): _ir(Partida.MENU)]
	elif en_torneo():
		Partida.registrar_mi_resultado(g0, g1)
		if g0 == g1:
			titulo = "EMPATE"
		elif Partida.modo == Partida.Modo.COPA:
			titulo = "¡PASASTE DE RONDA!" if gano else "ELIMINADO"
			if gano and Partida.torneo.campeon >= 0:
				titulo = "¡CAMPEÓN DE LA COPA!"
		else:
			titulo = "¡GANASTE!" if gano else "PERDISTE"
			if Partida.torneo.campeon == Partida.torneo.mio:
				titulo = "¡CAMPEÓN DE LA LIGA!"
		# ¿seguimos con el próximo partido o vamos a ver la tabla / los cruces?
		var ver := "VER TABLA" if Partida.torneo.tipo == "liga" else "VER CRUCES"
		var proximo := Partida.mi_partido()
		textos = [ver, "MENÚ PRINCIPAL"]
		acciones_fin = [func(): _ir(Partida.TORNEO), func(): _ir(Partida.MENU)]
		if not proximo.is_empty():
			textos.push_front("SIGUIENTE PARTIDO")
			acciones_fin.push_front(func():
				Partida.retomar_torneo()
				_reiniciar())
			var rival: Vector2i = Partida.torneo.equipos[proximo[0]]
			proximo_txt = "Próximo: %s %s (%s)" % [Partida.equipo(rival).nombre, Partida.estrellas(rival), "de local" if proximo[1] else "de visitante"]
	else:
		titulo = "¡GANASTE!" if gano else ("EMPATE" if g0 == g1 else "PERDISTE")
		textos = ["REVANCHA", "CAMBIAR", "MENÚ"]
		acciones_fin = [_reiniciar, func(): _ir(Partida.SELECCION), func(): _ir(Partida.MENU)]
	if es_clasico and gano and Partida.modo != Partida.Modo.VERSUS and not Partida.desafio_activo:
		Partida.registrar_clasico_ganado(g0, g1)
		titulo = "¡GANASTE EL CLÁSICO!" if Partida.clasico() != "SUPERCLÁSICO" else "¡GANASTE EL SUPERCLÁSICO!"
		premio = "♛ %s: nueva plaqueta en la vitrina" % Partida.clasico().capitalize()
	var nuevos := []
	if Partida.modo != Partida.Modo.VERSUS and not jugadores[0].cpu:
		Partida.revisar_logros_partido(g0, g1, perdia_por, clima, {cabeza = gol_cabeza, relampago = gol_relampago, oro = gol_de_oro, local = jugadores[0].local})
		nuevos = Partida.logros.keys().filter(func(id): return not id in logros_antes)
	panel_fin = Control.new()
	panel_fin.size = Vector2(W, H)
	ui.add_child(panel_fin)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.55)
	oscuro.position = Vector2(-margen_x, -extra / 2)
	oscuro.size = Vector2(W + 2 * margen_x, H + extra)
	oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_fin.add_child(oscuro)
	_armar_estadisticas()
	Estilo.cinta(panel_fin, titulo, 210, 600, 34)
	panel_fin.add_child(Estilo.etiqueta(sub, 24, Vector2(0, 260), Vector2(W, 50)))
	if premio != "":
		panel_fin.add_child(Estilo.etiqueta(premio, 19, Vector2(0, 302), Vector2(W, 36), Estilo.ORO))
	elif proximo_txt != "":
		panel_fin.add_child(Estilo.etiqueta(proximo_txt, 18, Vector2(0, 302), Vector2(W, 36), Estilo.CELESTE))
	if not nuevos.is_empty():
		var caja := Panel.new()
		caja.add_theme_stylebox_override("panel", Estilo.caja(Color(Estilo.AZUL, 0.92), Estilo.ORO, 2, 10))
		caja.position = Vector2(W / 2 - 440, 408)
		caja.size = Vector2(880, mini(nuevos.size(), 5) * 28 + 12)
		caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_fin.add_child(caja)
	for i in mini(nuevos.size(), 5):   # logros desbloqueados en este partido, debajo de los botones
		var l: Array = Partida.logro(nuevos[i])
		var bola := Partida.pelota_de_logro(nuevos[i])
		var txt := "● LOGRO: %s  ·  %s" % [l[1], l[2]] if bola.is_empty() else "● LOGRO: %s  ·  ¡Desbloqueaste la pelota %s!" % [l[1], bola[1]]
		panel_fin.add_child(Estilo.etiqueta(txt, 17, Vector2(0, 414 + i * 28), Vector2(W, 26), Estilo.ORO))
	botones_fin = []
	var ancho := 300.0 if textos.any(func(x): return x.length() > 10) else 220.0
	var x0 := W / 2 - (textos.size() * (ancho + 20) - 20) / 2
	for i in textos.size():
		var b := Estilo.boton(textos[i], "▶", Vector2(ancho, 48), 22 if ancho < 300.0 else 20)
		b.position = Vector2(x0 + i * (ancho + 20), 350)
		b.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				acciones_fin[i].call())
		b.mouse_entered.connect(func(): _marcar_fin(i))
		panel_fin.add_child(b)
		botones_fin.append(b)
	_marcar_fin(0)
	Estilo.ayuda(panel_fin, [["◀ ▶", "Elegir"], ["ENTER", "Aceptar"]])

## Tabla de estadísticas arriba del título, como en la tele: valor del local a la izquierda,
## del visitante a la derecha y una barra partida con los colores de cada uno.
func _armar_estadisticas():
	var ancho := 600.0
	var x0 := W / 2 - ancho / 2
	var y0 := 2.0
	var caja := Panel.new()
	caja.add_theme_stylebox_override("panel", Estilo.caja(Color(Estilo.AZUL, 0.94), Estilo.AZUL_BORDE, 2, 10))
	caja.position = Vector2(x0, y0)
	caja.size = Vector2(ancho, 160)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_fin.add_child(caja)
	for k in 2:
		var nom: String = jugadores[k].equipo.nombre.to_upper()
		panel_fin.add_child(Estilo.etiqueta(nom, 15, Vector2(x0 + 16 + k * (ancho / 2 - 16), y0 + 6), Vector2(ancho / 2 - 32, 22), Estilo.ORO,
			HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT))
	var total: float = maxf(campo_rival[0] + campo_rival[1], 0.001)
	var pc0 := roundi(100.0 * campo_rival[0] / total)
	var filas := [
		["REMATES", remates[0], remates[1], str(remates[0]), str(remates[1])],
		["REMATES AL ARCO", al_arco[0], al_arco[1], str(al_arco[0]), str(al_arco[1])],
		["JUEGO EN CAMPO RIVAL", pc0, 100 - pc0, "%d%%" % pc0, "%d%%" % (100 - pc0)],
	]
	for i in filas.size():
		var f: Array = filas[i]
		var y := y0 + 32 + i * 34
		panel_fin.add_child(Estilo.etiqueta(f[3], 19, Vector2(x0 + 16, y), Vector2(70, 22), Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT))
		panel_fin.add_child(Estilo.etiqueta(f[0], 15, Vector2(x0, y), Vector2(ancho, 22)))
		panel_fin.add_child(Estilo.etiqueta(f[4], 19, Vector2(x0 + ancho - 86, y), Vector2(70, 22), Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT))
		var suma: float = f[1] + f[2]
		var parte := 0.5 if suma <= 0 else float(f[1]) / suma
		var barra := Rect2(x0 + 16, y + 24, ancho - 32, 5)
		for k in 2:
			var r := ColorRect.new()
			r.color = jugadores[k].color if suma > 0 else Color(1, 1, 1, 0.15)
			r.position = barra.position + Vector2(0 if k == 0 else barra.size.x * parte, 0)
			r.size = Vector2(barra.size.x * (parte if k == 0 else 1.0 - parte), barra.size.y)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel_fin.add_child(r)
	var rapido := "SIN GOLES"
	if not gol_rapido.is_empty():
		var seg := maxi(1, roundi(gol_rapido[0]))
		rapido = "GOL MÁS RÁPIDO: %s, a %d %s del saque" % [jugadores[gol_rapido[1]].equipo.nombre, seg, "segundo" if seg == 1 else "segundos"]
	panel_fin.add_child(Estilo.etiqueta(rapido, 16, Vector2(x0, y0 + 132), Vector2(ancho, 22), Estilo.CELESTE))

func _marcar_fin(i: int):
	elegido_fin = wrapi(i, 0, botones_fin.size())
	for k in botones_fin.size():
		Estilo.marcar(botones_fin[k], k == elegido_fin)

## En el celular, si el juego pasa a segundo plano (llamada, cambio de app), queda en pausa.
## NOTIFICATION_APPLICATION_PAUSED solo llega en Android e iOS: en PC no cambia nada.
func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_PAUSED:
		toques.clear()
		_pausar(true)

func _pausar(si: bool):
	if si and estado in ["juego", "previa", "gol", "repeticion", "recibimiento"]:
		set_meta("antes", estado)
		estado = "pausa"
		panel_pausa = Control.new()
		panel_pausa.size = Vector2(W, H)
		ui.add_child(panel_pausa)
		var oscuro := ColorRect.new()
		oscuro.color = Color(0, 0, 0, 0.5)
		oscuro.position = Vector2(-margen_x, -extra / 2)
		oscuro.size = Vector2(W + 2 * margen_x, H + extra)
		panel_pausa.add_child(oscuro)
		Estilo.cinta(panel_pausa, "PAUSA", 170, 360, 34)
		botones_pausa = []
		for k in PAUSA_ITEMS.size():
			var b := Estilo.boton("", PAUSA_ICONOS[k], Vector2(440, 44), 19)
			b.position = Vector2(W / 2 - 220, 222 + k * 52)
			b.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					elegido_pausa = k
					_accion_pausa(-1 if ev.position.x < 220 else 1))   # en los volúmenes: mitad izquierda baja, derecha sube
			b.mouse_entered.connect(func(): _marcar_pausa(k))
			panel_pausa.add_child(b)
			botones_pausa.append(b)
		_marcar_pausa(0)
		Estilo.ayuda(panel_pausa, [["↑ ↓", "Elegir"], ["◀ ▶", "Volumen"], ["ENTER", "Aceptar"], ["ESC", "Seguir jugando"]])
	elif not si and estado == "pausa":
		estado = get_meta("antes", "juego")
		if panel_pausa:
			panel_pausa.queue_free()
			panel_pausa = null
		botones_pausa = []

const PAUSA_ITEMS := ["seguir", "hinchada", "efectos", "menu"]
const PAUSA_ICONOS := ["▶", "♫", "♪", "✕"]
var botones_pausa: Array = []
var elegido_pausa := 0
var confirmar_abandono := false   # en liga/copa, "abandonar" pide un segundo toque
const GOLES_ABANDONO := 3         # abandonar un partido de torneo cuenta como derrota 0-3

## En liga y copa no se puede salir sin que cuente: salir es abandonar y perder 0-3.
func _se_abandona() -> bool:
	return en_torneo() and not Partida.mi_partido().is_empty()

func _marcar_pausa(i: int):
	elegido_pausa = wrapi(i, 0, botones_pausa.size())
	if PAUSA_ITEMS[elegido_pausa] != "menu":
		confirmar_abandono = false
	var salir := "SALIR AL MENÚ"
	if _se_abandona():
		salir = "¿SEGURO? PERDÉS 0-%d" % GOLES_ABANDONO if confirmar_abandono else "ABANDONAR (0-%d)" % GOLES_ABANDONO
	var textos := {seguir = "SEGUIR" if OS.has_feature("mobile") else "SEGUIR (Esc)", menu = salir,
		hinchada = "HINCHADA: ◀ %s ▶" % Partida.texto_volumen("hinchada"),
		efectos = "EFECTOS: ◀ %s ▶" % Partida.texto_volumen("efectos")}
	for k in botones_pausa.size():
		(botones_pausa[k].get_node("texto") as Label).text = textos[PAUSA_ITEMS[k]]
		Estilo.marcar(botones_pausa[k], k == elegido_pausa)

## d: -1 / +1 para los volúmenes (en los demás, cualquiera acepta).
func _accion_pausa(d: int):
	match PAUSA_ITEMS[elegido_pausa]:
		"seguir": _pausar(false)
		"menu":
			if not _se_abandona():
				_ir(Partida.MENU)
			elif not confirmar_abandono:
				confirmar_abandono = true
				_marcar_pausa(elegido_pausa)
			else:
				_abandonar()
		"hinchada", "efectos":
			Partida.cambiar_volumen(PAUSA_ITEMS[elegido_pausa], d)
			Partida.guardar()
			if PAUSA_ITEMS[elegido_pausa] == "efectos":
				_sonar("patada")   # para escuchar cómo queda
			_marcar_pausa(elegido_pausa)

## Abandonar un partido de liga o copa: cuenta como derrota 0-3 y se vuelve a la tabla o a los cruces.
func _abandonar():
	Partida.registrar_mi_resultado(0, GOLES_ABANDONO)
	_ir(Partida.TORNEO)

func _reiniciar():
	_ir(Partida.PARTIDO)

func _ir(escena: String):
	if get_viewport():
		get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(escena)

# ---------------------------------------------------------------- sonido (sintetizado, sin archivos)

func _armar_sonidos():
	var rate := 22050
	var hacer := func(dur: float, f: Callable) -> AudioStreamWAV:
		var n := int(dur * rate)
		var datos := PackedByteArray()
		datos.resize(n * 2)
		for i in n:
			var v := clampf(f.call(float(i) / rate, float(i) / n), -1.0, 1.0)
			datos.encode_s16(i * 2, int(v * 30000))
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = rate
		s.data = datos
		return s
	sonidos.patada = hacer.call(0.12, func(x, f): return (sin(x * TAU * lerpf(160, 50, f)) * 0.9 + randf_range(-0.3, 0.3)) * pow(1.0 - f, 2.5))
	sonidos.toque = hacer.call(0.08, func(x, f): return sin(x * TAU * lerpf(260, 120, f)) * pow(1.0 - f, 3) * 0.7)
	sonidos.pique = hacer.call(0.07, func(x, f): return sin(x * TAU * 90) * pow(1.0 - f, 3) * 0.6)
	sonidos.palo = hacer.call(0.35, func(x, f): return (sin(x * TAU * 880) * 0.5 + sin(x * TAU * 1320) * 0.3) * pow(1.0 - f, 3))
	sonidos.silbato = hacer.call(0.55, func(x, f): return sin(x * TAU * (2900 + sin(x * TAU * 32) * 180)) * 0.35 * minf(1.0, (1.0 - f) * 6) * minf(1.0, f * 30))
	sonidos.poder = hacer.call(0.4, func(x, f): return sin(x * TAU * lerpf(300, 1200, f)) * 0.4 * (1.0 - f))
	sonidos.fuego = hacer.call(0.5, func(x, f): return (randf_range(-1, 1) * 0.6 + sin(x * TAU * 70) * 0.4) * pow(1.0 - f, 1.5))
	# la tribuna: ruido que crece y se apaga
	var ruido := [0.0]
	sonidos.gol = hacer.call(2.2, func(x, f):
		ruido[0] = lerpf(ruido[0], randf_range(-1, 1), 0.25)
		return ruido[0] * 1.4 * sin(minf(f * 4.0, 1.0) * PI * 0.5) * (1.0 - f * f) + sin(x * TAU * 3000) * 0.15 * float(f < 0.12))
	for i in 6:
		var a := AudioStreamPlayer.new()
		add_child(a)
		reproductor.append(a)
	# cantos grabados de la hinchada del local (assets/sonidos/hinchadas/<id del club>/*.ogg):
	# van pasando al azar, uno detrás del otro. Los clubes sin carpeta usan hinchadas/generico/.
	var carpeta := "res://assets/sonidos/hinchadas/%s/" % Partida.equipo(Partida.equipo_local()).id
	if not DirAccess.dir_exists_absolute(carpeta):
		carpeta = "res://assets/sonidos/hinchadas/generico/"
	if DirAccess.dir_exists_absolute(carpeta):
		for f in ResourceLoader.list_directory(carpeta):
			if f.get_extension() in ["ogg", "wav", "mp3"]:
				temas.append(carpeta + f)
		temas.shuffle()
	if not temas.is_empty():
		canto = AudioStreamPlayer.new()
		canto.stream = load(temas[0])
		canto.volume_db = -60.0
		add_child(canto)

## Cantos de la hinchada local (grabados, por club). Bajan un poco mientras hay peligro, casi se
## apagan con un gol del visitante y suben en el festejo. Todo más fuerte con más público.
## Silencios: con la pelota a punto de entrar la tribuna contiene la respiración (se calla de
## golpe hasta que la jugada se diluye o es gol); cada tanto deja de cantar unos segundos y
## después arranca otro tema; entre tema y tema hay un respiro; y en un final apretado (últimos
## segundos con uno o ningún gol de diferencia, o gol de oro) no canta nadie.
const TRIBUNA_VOLUMEN := 0.8
const SILENCIO_CADA := Vector2(25.0, 45.0)    # segundos de juego entre silencios
const SILENCIO_DURA := Vector2(4.0, 8.0)
const ENTRE_TEMAS := Vector2(2.0, 5.0)        # respiro entre un canto y el siguiente
const FINAL_TENSO := 10.0                     # últimos segundos de un partido apretado
var canto: AudioStreamPlayer                  # null si el local no tiene cantos
var temas: Array = []                         # rutas de los cantos del local
var tema_actual := 0
var canto_vol := 0.0
var tension := 0.0            # 0 = la pelota lejos de los arcos, 1 = a punto de entrar
var silencio_t := 0.0         # > 0: la hinchada está callada
var proximo_silencio := randf_range(SILENCIO_CADA.x, SILENCIO_CADA.y)
var arrancado := false

func _sonido_tribuna(dt: float):
	if canto == null:
		return
	var vol_hinchada := Partida.volumen("hinchada")
	if estado == "pausa":   # en la pausa sigue cantando, para escuchar cómo queda el volumen
		if not canto.playing and vol_hinchada > 0.0:
			_proximo_tema()
		canto.volume_db = linear_to_db(maxf(maxf(canto_vol, 0.6) * TRIBUNA_VOLUMEN * vol_hinchada, 0.0005))
		return
	if not arrancado:   # el primero arranca por la mitad, como si ya vinieran cantando
		arrancado = true
		canto.play(randf() * canto.stream.get_length() * 0.6)
	elif not canto.playing and silencio_t <= 0.0:
		silencio_t = randf_range(ENTRE_TEMAS.x, ENTRE_TEMAS.y)   # terminó un tema: un respiro
	# peligro: cerca de la línea de gol, abajo (a la altura del arco) y yendo hacia el arco
	var objetivo := 0.0
	if estado == "juego" and not pelota.is_empty():
		var x: float = pelota.pos.x
		var hacia_izq: bool = x < W / 2
		var d: float = (x - ARCO_ANCHO) if hacia_izq else (W - ARCO_ANCHO - x)
		var cerca := clampf(1.0 - d / 330.0, 0.0, 1.0)
		var abajo := clampf((pelota.pos.y - (TRAVESANO - 170)) / 170.0, 0.25, 1.0)
		var va: float = -pelota.vel.x if hacia_izq else pelota.vel.x
		objetivo = pow(cerca, 1.4) * abajo * (1.15 if va > 150 else 1.0)
	tension = move_toward(tension, clampf(objetivo, 0, 1), dt * (3.0 if objetivo > tension else 1.2))
	# silencios cada tanto (no justo después de un gol)
	if estado == "juego" and festejo < 0.2 and bronca < 0.2:
		proximo_silencio -= dt
		if proximo_silencio <= 0.0:
			proximo_silencio = randf_range(SILENCIO_CADA.x, SILENCIO_CADA.y)
			silencio_t = randf_range(SILENCIO_DURA.x, SILENCIO_DURA.y)
	if silencio_t > 0.0:
		silencio_t = maxf(0.0, silencio_t - dt)
		if silencio_t == 0.0:   # vuelven a cantar con otro tema
			_proximo_tema()
	var final_tenso: bool = estado == "juego" and (gol_de_oro or (tiempo < FINAL_TENSO and absi(jugadores[0].goles - jugadores[1].goles) <= 1))
	var contiene := smoothstep(0.72, 0.92, tension) if festejo < 0.2 else 0.0   # nadie respira
	var base := (0.25 + 0.75 * Partida.asistencia() if Partida.asistencia() > 0.0 else 0.0) * (1.15 if es_clasico else 1.0)
	var quiere := base * (1.0 - tension * 0.5) * (1.0 - bronca * 0.85) * (1.0 + festejo * 0.5) * (0.4 if estado == "fin" else 1.0)
	if silencio_t > 0.0 or final_tenso:
		quiere = 0.0
	quiere *= 1.0 - contiene
	if vol_hinchada <= 0.0:
		quiere = 0.0
	# callarse es de golpe; volver a cantar, de a poco
	canto_vol = move_toward(canto_vol, quiere, dt * (4.0 if quiere < canto_vol else 1.5))
	canto.volume_db = linear_to_db(maxf(canto_vol * TRIBUNA_VOLUMEN * vol_hinchada, 0.0005))

func _proximo_tema():
	tema_actual = (tema_actual + 1) % temas.size()
	canto.stream = load(temas[tema_actual])
	canto.play()
	if estado == "juego":
		retumbo = maxf(retumbo, 0.35)   # arranca un tema nuevo: la tribuna explota y salta

func _sonar(nombre: String, vol := 1.0):
	var efectos := Partida.volumen("efectos")
	if efectos <= 0.0 or not sonidos.has(nombre):
		return
	for a in reproductor:
		if not a.playing:
			a.stream = sonidos[nombre]
			a.volume_db = linear_to_db(vol * efectos)
			a.play()
			return

# ---------------------------------------------------------------- dibujo

func _armar_publico():
	# la hinchada es toda del local: sus colores, más algo de blanco y ropa oscura
	var hc := Partida.colores_hinchada()
	if tex_tribuna:
		var asis := Partida.asistencia()
		_armar_hinchas(hc, asis)
		_armar_tirantes(hc, asis)
		return
	var colores := [est.c1, est.c2, Color.WHITE, Color("f1c27d"), Color("8d5524"), est.c1.darkened(0.3)]
	for fila in 15:
		var y := 120.0 + fila * 22
		var x := fmod(fila * 7.0, 14.0)
		while x < W:
			publico.append([Vector2(x, y), colores[randi() % colores.size()], randf() * TAU])
			x += randf_range(11, 17)

func _draw():
	desplazo = _temblor_camara() + Vector2(0, extra)   # sacudida + lo que sobra de alto (la cancha va abajo)
	draw_set_transform(desplazo)
	_dibujar_estadio()
	_dibujar_arco(-1, false)
	_dibujar_arco(1, false)
	for j in jugadores:
		_sombra(j.pos.x, 26)
	var sin_pelota: bool = estado == "recibimiento" or (estado == "pausa" and get_meta("antes", "") == "recibimiento")
	if not sin_pelota:
		_sombra(pelota.pos.x, 14)
		_dibujar_pelota()
		_dibujar_pelotas_extra()
	for j in jugadores:
		_dibujar_jugador(j)
	_dibujar_arco(-1, true)
	_dibujar_arco(1, true)
	_dibujar_papelitos()
	draw_set_transform(Vector2.ZERO)
	_dibujar_clima()
	_dibujar_evento()
	_dibujar_hud()
	if tactil and estado in ["juego", "previa", "gol"]:
		draw_set_transform(Vector2(0, extra))   # los botones, abajo
		_dibujar_tactil()

func _dibujar_estadio():
	if fondo:
		draw_texture_rect(fondo, Rect2(-margen_x, 0, W + 2 * margen_x, H), false, [Color(0.55, 0.58, 0.8), Color(0.9, 0.9, 0.92), Color(0.95, 0.75, 0.62)][horario])
	elif tex_tribuna and tex_cancha:
		_dibujar_tribuna()
	else:
		# cielo según el horario
		var cielo: Color = [Color("0b1330"), Color("7ec8f0"), Color("f08a4b")][horario]
		if clima in [1, 4]:
			cielo = cielo.darkened(0.35).lerp(Color("4a5160"), 0.4)
		draw_rect(Rect2(-margen_x, 0, W + 2 * margen_x, 110), cielo)
		if horario == 2:
			draw_rect(Rect2(-margen_x, 70, W + 2 * margen_x, 40), Color("f6c36a", 0.6))
		if horario > 0 and clima in [0, 3]:
			draw_circle(Vector2(W / 2 + 260, 60 if horario == 1 else 96), 28, Color("fff3b0") if horario == 1 else Color("ffd27a"))
		for lado in [140.0, W - 140.0]:     # torres de iluminación
			draw_rect(Rect2(lado - 3, 10, 6, 100), Color("2a3350"))
			draw_rect(Rect2(lado - 40, 6, 80, 22), Color("39425f"))
			for i in 5:
				draw_circle(Vector2(lado - 32 + i * 16, 17), 6, Color("fff7d0"))
			if horario != 1:
				draw_circle(Vector2(lado, 17), 70, Color(1, 1, 0.8, 0.06))
		# tribunas con franjas del club
		for fila in 16:
			var c: Color = est.c1 if (fila / 2) % 2 == 0 else est.c2
			draw_rect(Rect2(-margen_x, 106 + fila * 22, W + 2 * margen_x, 22), c.darkened(0.55 + 0.02 * (fila % 2)))
		var salto := 2.0 + festejo * 9.0
		for p in publico:
			var y: float = p[0].y - absf(sin(t * (3.0 + festejo * 6) + p[2])) * salto
			draw_rect(Rect2(p[0].x, y, 8, 8), p[1].darkened(0.15))
			draw_rect(Rect2(p[0].x + 1, y + 8, 6, 6), p[1].darkened(0.5))
		# banderas
		for i in 5:
			var x := 120.0 + i * 230
			var ola := sin(t * 3 + i) * 6
			var franjas := [Estilo.CELESTE, Color.WHITE, Estilo.CELESTE] if i % 2 == 0 else [est.c1, est.c2, est.c1]
			for k in 3:
				draw_colored_polygon(PackedVector2Array([Vector2(x, 160 + k * 18 + ola), Vector2(x + 90, 154 + k * 18 - ola), Vector2(x + 90, 172 + k * 18 - ola), Vector2(x, 178 + k * 18 + ola)]), franjas[k])
		# carteles de publicidad (justo arriba del pasto)
		var y_pub := CANCHA_Y_DESTINO - 44 if tex_cancha else SUELO - 104.0
		if tex_cartel:
			# dos carteles; el texto de cada uno cambia cada 4 segundos
			for i in 2:
				var r := Rect2(i * W / 2 + 4, y_pub, W / 2 - 8, 44)
				draw_texture_rect(tex_cartel, r, false)
				var txt: String = PUBLICIDAD[(int(t / 4.0) * 2 + i) % PUBLICIDAD.size()]
				var col: Color = est.c1 if est.c1.get_luminance() < 0.55 else est.c2
				if col.get_luminance() > 0.55:
					col = Estilo.TINTA
				draw_string_outline(fuente, Vector2(r.position.x, y_pub + 30), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, 5, Color(1, 1, 1, 0.8))
				draw_string(fuente, Vector2(r.position.x, y_pub + 30), txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, col)
		else:
			draw_rect(Rect2(-margen_x, y_pub, W + 2 * margen_x, 42), Color("101828"))
			for i in 6:
				var x := i * 200.0 + fmod(t * 30.0, 200.0) - 200
				var txt: String = PUBLICIDAD[posmod(i - int(t * 30.0 / 200.0), PUBLICIDAD.size())]
				var fondo_c: Color = est.c1 if i % 2 == 0 else est.c2
				draw_rect(Rect2(x + 6, y_pub + 4, 188, 34), fondo_c)
				draw_string(fuente, Vector2(x + 6, y_pub + 28), txt, HORIZONTAL_ALIGNMENT_CENTER, 188, 15, Estilo.TINTA if fondo_c.get_luminance() > 0.5 else Color.WHITE)
	# la cancha dibujada (assets/cancha/cancha.png), salvo en los potreros con fondo propio
	if tex_cancha and est.fondo == "":
		var tinte: Color = [Color(0.82, 0.86, 0.92), Color.WHITE, Color(1.0, 0.9, 0.8)][horario]
		if clima in [1, 4]:
			tinte = tinte.darkened(0.2)
		elif clima == 2:
			tinte = tinte.lerp(Color(0.95, 0.97, 1.0), 0.3)
		var origen := Rect2(0, CANCHA_Y_ORIGEN, tex_cancha.get_width(), tex_cancha.get_height() - CANCHA_Y_ORIGEN)
		var esc := W / tex_cancha.get_width()
		draw_rect(Rect2(-margen_x, CANCHA_Y_DESTINO, W + 2 * margen_x, H - CANCHA_Y_DESTINO), CESPED * tinte)
		for i in 6:   # franjas suaves en el césped de adelante
			var y := CANCHA_Y_DESTINO + origen.size.y * esc + i * 18.0
			draw_rect(Rect2(-margen_x, y, W + 2 * margen_x, 9), Color(1, 1, 1, 0.03))
		draw_texture_rect_region(tex_cancha, Rect2(0, CANCHA_Y_DESTINO, W, origen.size.y * esc), origen, tinte)
		if tex_barro and desgaste > 0.01:
			# la embarrada se alinea por su propio círculo central y aparece de a poco
			var eb := W / tex_barro.get_width()
			var y_barro := SUELO + 3 - barro_medio * eb
			draw_texture_rect(tex_barro, Rect2(0, y_barro, W, tex_barro.get_height() * eb), false, Color(tinte, desgaste))
		return
	# la cancha
	var pasto := Color("3f9a3a") if est.fondo == "" else Color("8a6a3c")
	var y0 := SUELO - 60.0   # borde de atrás de la cancha
	draw_rect(Rect2(-margen_x, y0, W + 2 * margen_x, H - y0), pasto)
	if est.fondo == "":
		for i in 9:
			if i % 2 == 0:
				draw_rect(Rect2(i * 128.0, y0, 128, H - y0), pasto.lightened(0.08))
	var linea := Color(1, 1, 1, 0.75)
	draw_line(Vector2(0, y0 + 12), Vector2(W, y0 + 12), linea, 3)
	draw_line(Vector2(0, H - 14), Vector2(W, H - 14), linea, 3)
	draw_line(Vector2(W / 2, y0 + 12), Vector2(W / 2, H - 14), linea, 3)
	_elipse(Vector2(W / 2, SUELO + 10), Vector2(150, 50), linea)
	for lado in [0.0, W]:
		var s := 1.0 if lado == 0.0 else -1.0
		draw_polyline(PackedVector2Array([Vector2(lado, y0 + 50), Vector2(lado + s * 200, y0 + 50), Vector2(lado + s * 230, H - 50), Vector2(lado, H - 50)]), linea, 3)

## Tribunas dibujadas. Cada estadio usa una según su número.
## Por cada imagen: borde de arriba y de abajo del cartel largo, y de arriba y de abajo de la
## zona de asientos donde va la hinchada (en píxeles de la imagen). El borde de abajo del
## cartel queda pegado al borde de atrás de la cancha.
const TRIBUNAS := [
	["res://assets/cancha/tribuna.png", 511.0, 583.0, 285.0, 500.0],
	["res://assets/cancha/tribuna2.png", 623.0, 688.0, 335.0, 512.0],
]
var tribuna_cartel := Vector2.ZERO   # (arriba, abajo) de la tribuna elegida
var tribuna_asientos := Vector2.ZERO # (arriba, abajo) de los asientos
var zonas_asientos: Array = []       # Rect2 de cada bandeja con gente (en píxeles de la imagen)
## Tribuna genérica para los clubes sin tribuna propia: la imagen base más dos capas grises
## (las butacas rojas y las negras del original) que se pintan al dibujar con los dos colores del
## dueño del estadio (modulate), así sirve para cualquier club sin costo de carga.
const TRIBUNA_GENERICA := ["res://assets/cancha/tribuna_generica.png", 900.0, 964.0,
	[Rect2(90, 470, 1500, 140), Rect2(70, 725, 1530, 140)],
	[[459, 90, 1590], [501, 90, 1590], [538, 90, 1590], [581, 90, 1590], [617, 90, 1590], [726, 70, 1600], [769, 70, 1600], [813, 70, 1600], [858, 70, 1600]],
	["res://assets/cancha/tribuna_generica_c1.png", "res://assets/cancha/tribuna_generica_c2.png"]]
var filas_tribuna: Array = []        # [y de los pies, x desde, x hasta] de cada fila, apoyada en un escalón
var capas_tribuna: Array = []        # [textura, color] que van encima de la tribuna genérica
var tribuna_sin_cielo := false       # las tribunas propias tienen el cielo transparente: se pinta aparte
var estrellas: Array = []
## Tribunas propias de algunos clubes (por id): imagen, arriba y abajo del cartel, y las bandejas
## (Rect2 en píxeles de la imagen) donde va la gente, para no tapar barandas ni palcos. Vienen con
## el cielo transparente: lo que se ve de cielo lo pinta _dibujar_cielo.
const TRIBUNAS_CLUB := {
	boca_juniors = ["res://assets/cancha/tribuna_boca.png", 752.0, 816.0,
		[Rect2(15, 235, 1395, 110), Rect2(15, 415, 1395, 110), Rect2(15, 590, 1395, 110)],
		[[243, 15, 1410], [289, 15, 1410], [316, 15, 1410], [469, 15, 1410], [497, 15, 1410], [614, 15, 1410], [640, 15, 1410], [676, 15, 1410]]],
	river_plate = ["res://assets/cancha/tribuna_river.png", 822.0, 886.0,
		[Rect2(0, 262, 1671, 110), Rect2(0, 501, 1671, 35), Rect2(0, 650, 1671, 110)],
		[[269, 0, 1671], [294, 0, 1671], [323, 0, 1671], [347, 0, 1671], [380, 0, 1671], [524, 0, 1671], [642, 0, 1671], [676, 0, 1671], [705, 0, 1671], [733, 0, 1671], [761, 0, 1671]]],
	racing_club = ["res://assets/cancha/tribuna_racing.png", 916.0, 980.0,
		[Rect2(0, 560, 1672, 110), Rect2(0, 782, 1672, 105)],
		[[594, 0, 1672], [632, 0, 1672], [670, 0, 1672], [803, 0, 1672], [841, 0, 1672], [878, 0, 1672]]],
	independiente = ["res://assets/cancha/tribuna_independiente.png", 876.0, 940.0,
		[Rect2(125, 440, 1415, 140), Rect2(100, 700, 1505, 140)],
		[[421, 125, 1540], [454, 125, 1540], [480, 125, 1540], [511, 125, 1540], [544, 125, 1540], [577, 125, 1540], [708, 100, 1605], [740, 100, 1605], [770, 100, 1605], [799, 100, 1605], [833, 100, 1605]]],
	san_lorenzo = ["res://assets/cancha/tribuna_san_lorenzo.png", 896.0, 960.0,   # una bandeja que se abre hacia abajo
		[Rect2(130, 455, 1412, 105), Rect2(105, 560, 1460, 105), Rect2(70, 665, 1530, 105), Rect2(45, 770, 1580, 90)],
		[[458, 130, 1542], [486, 130, 1542], [517, 130, 1542], [551, 130, 1542], [586, 105, 1565], [621, 105, 1565], [657, 105, 1565], [695, 70, 1600], [733, 70, 1600], [771, 70, 1600], [810, 45, 1625], [850, 45, 1625]]],
	velez_sarsfield = ["res://assets/cancha/tribuna_velez.png", 892.0, 956.0,
		[Rect2(100, 432, 1470, 140), Rect2(115, 662, 1440, 105), Rect2(60, 767, 1550, 70)],
		[[447, 100, 1570], [485, 100, 1570], [524, 100, 1570], [562, 100, 1570], [666, 115, 1555], [706, 115, 1555], [747, 115, 1555], [790, 60, 1610], [835, 60, 1610]]],
	rosario_central = ["res://assets/cancha/tribuna_central.png", 900.0, 964.0,
		[Rect2(85, 470, 1510, 140), Rect2(55, 720, 1560, 140)],
		[[480, 85, 1595], [515, 85, 1595], [548, 85, 1595], [582, 85, 1595], [614, 85, 1595], [719, 55, 1615], [753, 55, 1615], [789, 55, 1615], [824, 55, 1615], [861, 55, 1615]]],
	newell_s_old_boys = ["res://assets/cancha/tribuna_newells.png", 860.0, 924.0,   # bandeja de arriba escalonada
		[Rect2(545, 245, 580, 35), Rect2(435, 280, 800, 35), Rect2(320, 315, 1030, 35), Rect2(130, 350, 1415, 175),
		Rect2(130, 640, 1415, 105), Rect2(85, 745, 1500, 70)],
		[[267, 545, 1125], [297, 435, 1235], [338, 320, 1350], [366, 130, 1545], [398, 130, 1545], [432, 130, 1545], [467, 130, 1545], [500, 130, 1545], [535, 130, 1545], [638, 130, 1545], [662, 130, 1545], [693, 130, 1545], [724, 130, 1545], [756, 85, 1585], [789, 85, 1585], [822, 85, 1585]]],
}
var tirantes: Array = []             # {arriba, abajo (x en la imagen), color, fase}

func _elegir_tribuna():
	var lista := TRIBUNAS.filter(func(x): return ResourceLoader.exists(x[0]))
	if lista.is_empty():
		return
	var elegida: Array = lista[Partida.numero_estadio() % lista.size()]
	tex_tribuna = load(elegida[0])
	tribuna_cartel = Vector2(elegida[1], elegida[2])
	zonas_asientos = [Rect2(0, elegida[3], tex_tribuna.get_width(), elegida[4] - elegida[3])]
	var propia: Array = TRIBUNAS_CLUB.get(Partida._estadio_real().club, [])
	if propia.is_empty() and ResourceLoader.exists(TRIBUNA_GENERICA[0]):
		propia = TRIBUNA_GENERICA
		var col := Partida.colores_estadio()
		for k in 2:
			capas_tribuna.append([load(TRIBUNA_GENERICA[5][k]), col[k]])
	if not propia.is_empty() and ResourceLoader.exists(propia[0]):
		tex_tribuna = load(propia[0])
		tribuna_cartel = Vector2(propia[1], propia[2])
		zonas_asientos = propia[3]
		filas_tribuna = propia[4]
		tribuna_sin_cielo = true
		for i in 40:
			estrellas.append(Vector3(randf_range(-margen_x, W + margen_x), randf() * 260.0, randf_range(0.3, 1.0)))
	tribuna_asientos = Vector2(zonas_asientos[0].position.y, zonas_asientos[-1].end.y)

## Escala de la tribuna: cubre todo el ancho y llega hasta arriba de la pantalla (centrada).
func _esc_tribuna() -> float:
	if tribuna_sin_cielo:   # tienen el cielo aparte: alcanza con cubrir el ancho
		return maxf((W + 2 * margen_x) / tex_tribuna.get_width(), CANCHA_Y_DESTINO / tribuna_cartel.y)
	return maxf((W + 2 * margen_x) / tex_tribuna.get_width(), (CANCHA_Y_DESTINO + extra) / tribuna_cartel.y)

## Cielo detrás de las tribunas propias (que vienen sin cielo): un degradé de arriba al horizonte
## según el horario (noche con estrellas, día celeste, atardecer naranja) y gris si llueve o hay
## tormenta (más claro si nieva).
const CIELOS := [   # [arriba, horizonte] para noche, día y atardecer
	[Color("050a1f"), Color("1b2a5c")], [Color("2f86d8"), Color("b4e1f7")], [Color("3b3a78"), Color("f59a5a")]]

func _dibujar_cielo():
	var c: Array = CIELOS[horario]
	if clima in [1, 4]:
		c = [Color("17191f"), Color("3a3f48")] if horario == 0 else [Color("4a4f58"), Color("8a9099")]
	elif clima == 2:
		c = [Color("1d2230"), Color("4a5468")] if horario == 0 else [Color("9aa3ae"), Color("d5dade")]
	var abajo := CANCHA_Y_DESTINO
	var x0 := -margen_x
	var x1 := W + margen_x
	draw_polygon(PackedVector2Array([Vector2(x0, -extra), Vector2(x1, -extra), Vector2(x1, abajo), Vector2(x0, abajo)]),
		PackedColorArray([c[0], c[0], c[1], c[1]]))
	if horario == 0 and clima in [0, 3]:
		for e in estrellas:
			var brillo: float = e.z * (0.7 + 0.3 * sin(t * 2.0 + e.x))
			draw_rect(Rect2(e.x, e.y - extra, 2, 2), Color(1, 1, 1, brillo))
	elif horario == 1 and clima in [0, 3]:
		draw_circle(Vector2(W * 0.82, 40 - extra), 26, Color("fff3b0"))
		draw_circle(Vector2(W * 0.82, 40 - extra), 40, Color(1, 0.95, 0.7, 0.25))

func _dibujar_tribuna():
	var TRIBUNA_CARTEL_ARRIBA := tribuna_cartel.x
	var TRIBUNA_CARTEL_ABAJO := tribuna_cartel.y
	var esc := _esc_tribuna()
	var arriba := CANCHA_Y_DESTINO - TRIBUNA_CARTEL_ABAJO * esc
	var ancho := tex_tribuna.get_width() * esc
	var tinte: Color = [Color.WHITE, Color(1, 1, 1), Color(1.0, 0.86, 0.76)][horario]
	if clima in [1, 4]:
		tinte = tinte.darkened(0.25)
	tinte = tinte.darkened(0.5 * celulares_luz)   # con las linternas prendidas, la tribuna queda en penumbra
	if tribuna_sin_cielo:
		_dibujar_cielo()
	draw_texture_rect(tex_tribuna, Rect2((W - ancho) / 2, arriba, ancho, tex_tribuna.get_height() * esc), false, tinte)
	for capa in capas_tribuna:   # tribuna genérica: butacas con los colores del club
		draw_texture_rect(capa[0], Rect2((W - ancho) / 2, arriba, ancho, tex_tribuna.get_height() * esc), false, capa[1] * tinte)
	_dibujar_hinchada(Vector2((W - ancho) / 2, arriba), esc, tinte)
	_dibujar_bengalas(Vector2((W - ancho) / 2, arriba), esc, tinte)
	if horario == 1 and clima in [0, 3] and not tribuna_sin_cielo:
		# de día: aclarar el cielo nocturno de la imagen
		draw_rect(Rect2(-margen_x, -extra, W + 2 * margen_x, arriba + extra + 110 * esc), Color(0.5, 0.78, 0.95, 0.35))
	# publicidad sobre el cartel largo
	var y_cartel := arriba + TRIBUNA_CARTEL_ARRIBA * esc
	var alto := (TRIBUNA_CARTEL_ABAJO - TRIBUNA_CARTEL_ARRIBA) * esc
	if not carteles.is_empty():
		_dibujar_carteles_publicidad(y_cartel, alto)
		return
	var col: Color = est.c1 if est.c1.get_luminance() < 0.55 else est.c2
	if col.get_luminance() > 0.55:
		col = Estilo.TINTA
	var paso := 300.0
	var corrido := fmod(t * 40.0, paso)
	for i in range(-ceili(margen_x / paso), 6 + ceili(margen_x / paso)):
		var x := i * paso - corrido - paso / 2
		var txt: String = PUBLICIDAD[posmod(i + int(t * 40.0 / paso), PUBLICIDAD.size())]
		draw_string_outline(fuente, Vector2(x, y_cartel + alto * 0.72), txt, HORIZONTAL_ALIGNMENT_CENTER, paso, int(alto * 0.55), 5, Color(1, 1, 1, 0.8))
		draw_string(fuente, Vector2(x, y_cartel + alto * 0.72), txt, HORIZONTAL_ALIGNMENT_CENTER, paso, int(alto * 0.55), col)

## La hinchada local sobre los asientos de la tribuna: hinchas dibujados con ropa blanca
## (assets/hinchada: el morocho, el pelado y el rasta, en partes iguales) teñidos con los colores del local según
## su máscara *_ropa.png (rojo = camiseta, bandera, bombo y trapo; verde = pantalón; las zapatillas
## quedan blancas). Cada hincha tiene un papel (común, con trapo, con bombo o con bandera) y una pose
## para cada momento: normal, festejo (gol del local) y bronca (gol del visitante), alternando dos
## cuadros. Para que ande fluido en placas flojas y en celulares no se dibujan uno por uno: al empezar
## se "hornea" una imagen por fila, momento y compás (las filas de adelante tapan a las de atrás);
## cada cuadro dibuja solo esas ~6 imágenes.
const HINCHA_ALTO := 46.0          # alto de un hincha, en píxeles de la tribuna
const FILA_ALTO := 35.0            # separación de filas: deja ver la camiseta del de atrás
## Por tipo: tira de cuadros, máscara de ropa, cantidad de cuadros, dónde está la cabeza (fracción
## del ancho del cuadro) y las poses: pares [compás A, compás B] para [normal, festejo, bronca];
## cada hincha elige uno de cada lista.
const TIPOS_HINCHA := [
	{img = "res://assets/hinchada/hincha.png", ropa = "res://assets/hinchada/hincha_ropa.png", cuadros = 34, cabeza = 0.53, poses = {
		comun = [[[0, 1], [2, 9], [10, 11], [12, 21], [22, 23], [3, 0]], [[4, 5], [6, 7], [8, 5], [23, 4]], [[13, 14], [14, 15], [17, 18], [19, 20], [16, 17]]],
		trapo = [[[0, 1], [2, 9], [10, 11], [22, 23]], [[24, 25]], [[17, 18], [19, 20]]],
		bombo = [[[27, 28]], [[28, 29], [27, 29]], [[26, 26]]],
		bandera = [[[30, 31]], [[32, 33], [31, 32]], [[30, 30]]]}},
	{img = "res://assets/hinchada/pelado.png", ropa = "res://assets/hinchada/pelado_ropa.png", cuadros = 35, cabeza = 0.383, poses = {
		comun = [[[0, 1], [2, 9], [10, 11], [12, 21], [22, 23], [16, 4]], [[5, 6], [7, 8], [6, 7], [23, 5], [3, 5]], [[13, 14], [14, 15], [17, 18], [19, 20], [18, 19]]],
		trapo = [[[0, 1], [2, 9], [10, 11], [22, 23]], [[24, 25]], [[18, 19], [17, 20]]],
		bombo = [[[27, 28]], [[28, 29], [29, 30]], [[26, 26]]],
		bandera = [[[31, 34]], [[32, 33], [33, 32]], [[31, 31]]]}},
	{img = "res://assets/hinchada/rasta.png", ropa = "res://assets/hinchada/rasta_ropa.png", cuadros = 35, cabeza = 0.51, poses = {
		comun = [[[0, 1], [2, 9], [10, 11], [12, 21], [4, 0], [16, 12]], [[5, 7], [6, 8], [7, 6], [8, 5]], [[13, 14], [14, 15], [18, 19], [17, 20], [15, 13]]],
		trapo = [[[22, 23], [0, 1], [23, 22]], [[24, 25]], [[18, 19], [17, 20]]],
		bombo = [[[26, 27]], [[28, 29], [29, 30]], [[26, 26]]],
		bandera = [[[31, 34]], [[32, 33], [33, 32]], [[31, 31]]]}},
]
var hinchas: Array = []              # {x, fila, tipo, variante, poses: [[a, b] x 3], desfase}
var hinchas_filas: Array = []        # y de los pies de cada fila (en píxeles de la tribuna)
var hinchada_tex: Array = []         # [momento][compás][fila] -> ImageTexture

func _armar_hinchas(hc: Array, asistencia := 1.0):
	var tipos := []
	for k in TIPOS_HINCHA.size():
		if ResourceLoader.exists(TIPOS_HINCHA[k].img):
			tipos.append(k)
	if tipos.is_empty():
		return
	# con la tribuna sin llenar quedan huecos: manchones vacíos (ruido) más algún asiento suelto,
	# y la gente se junta un poco más en el centro
	var ruido := FastNoiseLite.new()
	ruido.seed = randi()
	ruido.frequency = 0.012
	# filas: las de la tribuna (cada una apoyada en el borde de un escalón) o, si no tiene, una cada
	# FILA_ALTO dentro de cada zona de asientos
	var filas := filas_tribuna.duplicate()
	if filas.is_empty():
		for z: Rect2 in zonas_asientos:
			for fz in int(z.size.y / FILA_ALTO):
				filas.append([z.position.y + (fz + 1) * FILA_ALTO + 4, z.position.x, z.end.x])
	for f in filas.size():
		var pie: float = filas[f][0]
		var desde: float = filas[f][1]
		var hasta: float = filas[f][2]
		hinchas_filas.append(pie)
		var x := desde + fmod(f * 12.0, 24.0)
		while x < hasta:
			var r := randf()
			var papel := "bombo" if r < 0.04 else ("bandera" if r < 0.10 else ("trapo" if r < 0.18 else "comun"))
			var tipo: int = tipos.pick_random()
			var poses := []
			for momento in 3:
				poses.append(TIPOS_HINCHA[tipo].poses[papel][momento].pick_random())
			# variante de ropa (ver _hornear_hinchada): casi todos con los colores del club
			var variante: int = [0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 4, 5].pick_random()
			var vacio := ruido.get_noise_2d(x, f * 40.0) * 0.6 + randf() * 0.4 + absf((x - desde) / (hasta - desde) - 0.5) * 0.4
			hinchas.append({x = x, fila = f, tipo = tipo, variante = variante, poses = poses, desfase = randi() % 2, vacio = vacio})
			x += randf_range(21, 27)
	if asistencia < 1.0:   # quedan los que tienen menos "vacío", tantos como la asistencia
		hinchas.sort_custom(func(a, b): return a.vacio < b.vacio)
		hinchas.resize(int(round(hinchas.size() * asistencia)))
		hinchas.sort_custom(func(a, b): return a.x < b.x if a.fila == b.fila else a.fila < b.fila)
	_hornear_hinchada(hc)

## Tira de cuadros de un tipo de hincha, achicada al alto fh y teñida con cada variante de ropa.
func _tiras_teñidas(tipo: Dictionary, fh: int, variantes: Array) -> Array:
	var base := (load(tipo.img) as Texture2D).get_image()
	var mascara := (load(tipo.ropa) as Texture2D).get_image()
	var fw := int(round(fh * float(base.get_width()) / tipo.cuadros / base.get_height()))
	for img in [base, mascara]:
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(fw * tipo.cuadros, fh, Image.INTERPOLATE_LANCZOS if img == base else Image.INTERPOLATE_BILINEAR)
	var m := mascara.get_data()
	var teñibles := PackedInt32Array()
	for i in range(0, m.size(), 4):
		if m[i] > 3 or m[i + 1] > 3:
			teñibles.append(i)
	var tiras := []
	for v in variantes:
		var d := base.get_data()
		var cam: Color = v[0]
		var pan: Color = v[1]
		for i in teñibles:
			var kc := m[i] / 255.0
			var kp := m[i + 1] / 255.0
			for c in 3:
				d[i + c] = int(d[i + c] * lerpf(1.0, cam[c], kc) * lerpf(1.0, pan[c], kp))
		tiras.append(Image.create_from_data(base.get_width(), base.get_height(), false, Image.FORMAT_RGBA8, d))
	return [fw, tiras]

func _hornear_hinchada(hc: Array):
	var esc := _esc_tribuna()
	var fh := int(round(HINCHA_ALTO * esc))
	# variantes de ropa [camiseta, pantalón]
	var variantes := [[hc[0], hc[1]], [hc[0], hc[0]], [hc[1], hc[0]], [hc[1], hc[1]], [Color.WHITE, hc[0]], [Color("2b2b33"), Color("2b2b33")]]
	var por_tipo := {}
	for h in hinchas:
		if not por_tipo.has(h.tipo):
			por_tipo[h.tipo] = _tiras_teñidas(TIPOS_HINCHA[h.tipo], fh, variantes)
	var ancho := int(ceil(tex_tribuna.get_width() * esc))
	hinchada_tex = []
	for momento in 3:
		var compases := []
		for compas in 2:
			var filas_img := []
			for f in hinchas_filas.size():
				filas_img.append(Image.create_empty(ancho, fh, false, Image.FORMAT_RGBA8))
			for h in hinchas:
				var fw: int = por_tipo[h.tipo][0]
				var cuadro: int = h.poses[momento][(compas + h.desfase) % 2]
				var x := int(h.x * esc - fw * TIPOS_HINCHA[h.tipo].cabeza)
				filas_img[h.fila].blend_rect(por_tipo[h.tipo][1][h.variante], Rect2i(cuadro * fw, 0, fw, fh), Vector2i(x, 0))
			compases.append(filas_img.map(func(img): return ImageTexture.create_from_image(img)))
		hinchada_tex.append(compases)

func _dibujar_hinchada(origen: Vector2, esc: float, tinte: Color):
	hinchada_origen = origen
	hinchada_esc = esc
	var luz := tinte.darkened(0.1 if horario == 1 else 0.3)
	if not hinchada_tex.is_empty():
		var momento := 1 if festejo > 0.2 else (2 if bronca > 0.2 else 0)
		var periodo: float = [0.38, 0.16, 0.55][momento]
		var salto: float = [1.5, 7.0, 0.5][momento] * esc
		for f in hinchas_filas.size():   # de atrás para adelante
			var compas := (int(t / periodo) + f) % 2
			var dy := absf(sin(t * (3.0 + festejo * 7.0) + f * 0.8)) * salto
			draw_texture(hinchada_tex[momento][compas][f], origen + Vector2(0, (hinchas_filas[f] - HINCHA_ALTO) * esc - dy), luz)
	_dibujar_celulares(origen, esc)
	_dibujar_trapos(origen, esc, tinte)   # los trapos del recibimiento, detrás de los tirantes
	_dibujar_tirantes(origen, esc, luz)

## Tirantes: tiras largas con los colores del club que bajan desde arriba de la tribuna hasta la
## baranda, por encima de la gente. Van juntos en el centro, abiertos en abanico y alternando los
## dos colores (7 con mucha gente, 5 o 3 con menos), y se mecen con el viento.
const TIRANTE_ANCHO := 20.0          # en píxeles de la tribuna
const TIRANTE_SEPARACION := 46.0

func _armar_tirantes(hc: Array, asistencia: float):
	var n := 7 if asistencia >= 0.75 else (5 if asistencia >= 0.45 else (3 if asistencia > 0.0 else 0))
	var alto := tribuna_asientos.y - tribuna_asientos.x
	var medio: float = zonas_asientos[0].get_center().x
	for k in n:
		var d := k - (n - 1) / 2.0      # 0 en el del medio; negativo a la izquierda
		var x := medio + d * TIRANTE_SEPARACION
		tirantes.append({arriba = x, abajo = x + d * 0.12 * alto, color = hc[k % 2], fase = randf() * TAU})

func _dibujar_tirantes(origen: Vector2, esc: float, luz: Color):
	const TRAMOS := 10
	var y0 := tribuna_asientos.x - 6.0
	var y1 := tribuna_asientos.y - 4.0
	var deriva := viento * 0.004
	for ti in tirantes:
		var izq := PackedVector2Array()
		var der := PackedVector2Array()
		for i in TRAMOS + 1:
			var s := float(i) / TRAMOS
			var panza := sin(s * PI) * (sin(t * 1.3 + ti.fase) * 5.0 + deriva)   # se mece, más en el medio
			var x: float = lerpf(ti.arriba, ti.abajo, s) + panza
			var y := lerpf(y0, y1, s)
			var a := TIRANTE_ANCHO * lerpf(0.85, 1.15, s) / 2.0    # un poco más ancho abajo (más cerca)
			izq.append(origen + Vector2(x - a, y) * esc)
			der.append(origen + Vector2(x + a, y) * esc)
		der.reverse()
		var sombra := izq + der
		for i in sombra.size():
			sombra[i] += Vector2(3, 3) * esc
		draw_colored_polygon(sombra, Color(0, 0, 0, 0.3))
		var col: Color = ti.color * luz
		var n := izq.size()
		for i in TRAMOS:   # pliegues: cada tramo con un poco más o menos de luz
			var pl := 1.0 - 0.18 * absf(sin(i * 1.7 + ti.fase + t * 0.8))
			draw_colored_polygon(PackedVector2Array([izq[i], izq[i + 1], der[n - 2 - i], der[n - 1 - i]]), Color(col.r * pl, col.g * pl, col.b * pl))
		draw_polyline(izq, col.darkened(0.35), 1.5 * esc)
		var reverso := der.duplicate()
		reverso.reverse()
		draw_polyline(reverso, col.lightened(0.25), 1.5 * esc)

## Bengalas: de a ratos (y siempre con un gol del local) alguien de la tribuna prende una y sale
## humo del color del club, de un costado, del medio o de los dos lados a la vez. El humo son
## manchas redondas difusas (una sola textura, así se dibujan todas juntas) que suben, se
## agrandan, se las lleva el viento y se apagan. Con menos público hay menos bengalas.
const BENGALA_CADA := Vector2(10.0, 28.0)   # segundos entre bengalas (con la cancha llena)
const HUMO_MAX := 150                        # tope de manchas de humo a la vez
var bengalas: Array = []    # {x, y (en píxeles de la tribuna), color, vida}
var humo: Array = []        # {pos, vel, r, vida, dur, color}
var proxima_bengala := randf_range(6.0, 16.0)
const CLASICO_BENGALAS := 0.4   # en un clásico las bengalas salen 2,5 veces más seguido
var es_clasico := false
## Logros: los que ya tenía al empezar (para mostrar los nuevos al final) y la peor
## desventaja del jugador 1 (para la remontada).
var logros_antes: Array = []
var perdia_por := 0
var pelota_def: Array = ["clasica", "Clásica", "", 1.0, 1.0, 1.0]   # ver Partida.PELOTAS
var gol_cabeza := false      # para los logros: el jugador 1 hizo un gol de cabeza
var gol_relampago := false   # y uno en los primeros 5 s después de un saque
var tex_humo: Texture2D

func _tirar_bengalas(n: int):
	if Partida.asistencia() <= 0.0:
		return   # estadio vacío: ni bengalas ni humo
	if hinchas_filas.is_empty() or tex_tribuna == null:
		return
	var hc := Partida.colores_hinchada()
	var zonas := [[0.05, 0.3], [0.38, 0.62], [0.7, 0.95]]
	zonas.shuffle()
	for i in mini(n, 3):
		var z: Array = zonas[i]
		var zona: Rect2 = zonas_asientos[0]
		bengalas.append({x = zona.position.x + zona.size.x * randf_range(z[0], z[1]), y = hinchas_filas[randi() % hinchas_filas.size()] - HINCHA_ALTO * 0.75,
			color = hc[randi() % 2], vida = randf_range(5.0, 9.0), emitir = 0.0})

func _actualizar_bengalas(dt: float):
	proxima_bengala -= dt
	if proxima_bengala <= 0.0 and Partida.asistencia() <= 0.0:
		proxima_bengala = 5.0   # estadio vacío: nadie tira bengalas
	elif proxima_bengala <= 0.0:
		_tirar_bengalas(1 if randf() < 0.6 else 2)
		proxima_bengala = randf_range(BENGALA_CADA.x, BENGALA_CADA.y) / maxf(Partida.asistencia(), 0.3)
		if es_clasico:
			proxima_bengala *= CLASICO_BENGALAS
	for b in bengalas:
		b.vida -= dt
		b.emitir -= dt
		while b.emitir <= 0.0 and humo.size() < HUMO_MAX:
			b.emitir += 0.1
			humo.append({pos = Vector2(b.x + randf_range(-6, 6), b.y), vel = Vector2(randf_range(-16, 16), randf_range(-60, -40)),
				r = randf_range(12, 17), vida = 0.0, dur = randf_range(3.4, 4.6), color = b.color})
		b.emitir = maxf(b.emitir, 0.0)
	bengalas = bengalas.filter(func(b): return b.vida > 0.0)
	var deriva := viento * 0.03 + 6.0
	for h in humo:
		h.vida += dt
		h.pos += (h.vel + Vector2(deriva * minf(h.vida, 1.5), 0)) * dt
		h.vel.y *= 1.0 - 0.35 * dt
		h.r += dt * 24.0
	humo = humo.filter(func(h): return h.vida < h.dur)

func _dibujar_bengalas(origen: Vector2, esc: float, tinte: Color):
	if humo.is_empty() and bengalas.is_empty():
		return
	if tex_humo == null:
		var g := GradientTexture2D.new()
		g.width = 64
		g.height = 64
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.5, Color(1, 1, 1, 0.55))
		g.gradient = gr
		tex_humo = g
	for h in humo:
		var k: float = h.vida / h.dur
		var a := 0.7 * minf(1.0, h.vida * 3.0) * (1.0 - k) * (1.0 - k * 0.5)
		var c: Color = h.color.lerp(Color(0.85, 0.85, 0.85), k * 0.35) * tinte
		c.a = a
		var r: float = h.r * esc
		draw_texture_rect(tex_humo, Rect2(origen + h.pos * esc - Vector2(r, r), Vector2(r, r) * 2), false, c)
	for b in bengalas:   # el fuego de la bengala, que titila
		var r := (11.0 + sin(t * 37.0 + b.x) * 2.0 + randf() * 1.5) * esc
		var p: Vector2 = origen + Vector2(b.x, b.y) * esc
		draw_texture_rect(tex_humo, Rect2(p - Vector2(r, r) * 2, Vector2(r, r) * 4), false, Color(1.0, 0.35, 0.15, 0.55))
		draw_texture_rect(tex_humo, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1.0, 0.9, 0.6, 0.95))

## Carteles de publicidad (imágenes en assets/publicidad): dos a la vez sobre el cartel largo;
## cada CARTEL_SEGUNDOS se funden (baja la opacidad) y aparece el siguiente.
const PUBLICIDAD_IMAGENES := ["coke_cola", "campair", "guaimayen", "matias_smania"]
const CARTEL_SEGUNDOS := 5.0
const CARTEL_FUNDIDO := 0.7
const CARTEL_MARGEN := 112.0   # lo que tapan los arcos a cada lado
const CARTEL_PROPORCION := 10.0  # ancho / alto de cada cartel (las imágenes ideales: 1000×100)
var carteles: Array = []

func _dibujar_carteles_publicidad(y: float, alto: float):
	# tapar el cartel gris de la tribuna con un fondo oscuro (los carteles van encima)
	var alto_h := (W / 2 - CARTEL_MARGEN - 6) / CARTEL_PROPORCION
	var y_fondo := minf(y, y + alto / 2 - alto_h / 2) - 1
	draw_rect(Rect2(-margen_x, y_fondo, W + 2 * margen_x, maxf(alto, alto_h) + 2), Color("0a0f1c"))
	draw_line(Vector2(-margen_x, y_fondo), Vector2(W + margen_x, y_fondo), Color(1, 1, 1, 0.25), 2)
	var n := carteles.size()
	var ciclo := int(t / CARTEL_SEGUNDOS)
	var resto := fmod(t, CARTEL_SEGUNDOS)
	var fundido := clampf((resto - (CARTEL_SEGUNDOS - CARTEL_FUNDIDO)) / CARTEL_FUNDIDO, 0.0, 1.0)
	for i in 2:
		# rellenan el cartel gris: cada uno ocupa media franja, dentro del borde
		# entre los dos arcos, para que no los tapen: cada uno media franja
		var x0 := CARTEL_MARGEN + i * (W / 2 - CARTEL_MARGEN)
		var ancho := W / 2 - CARTEL_MARGEN - 6
		var alto_c := ancho / CARTEL_PROPORCION   # franja fija de 10 a 1, centrada en el cartel
		var hueco := Rect2(x0 + 3, y + alto / 2 - alto_c / 2, ancho, alto_c)
		var actual: Texture2D = carteles[(ciclo * 2 + i) % n]
		var siguiente: Texture2D = carteles[((ciclo + 1) * 2 + i) % n]
		_cartel_en(actual, hueco, 1.0 - fundido)
		if fundido > 0.0:
			_cartel_en(siguiente, hueco, fundido)
		# detrás del arco de ese lado el cartel sigue: otro cartel, cortado justo en el borde
		var costado := Rect2(-margen_x, hueco.position.y, x0 + margen_x, hueco.size.y) if i == 0 else Rect2(hueco.end.x + 3, hueco.position.y, W + margen_x - hueco.end.x - 3, hueco.size.y)
		var otro_a: Texture2D = carteles[(ciclo * 2 + i + 2) % n]
		var otro_b: Texture2D = carteles[((ciclo + 1) * 2 + i + 2) % n]
		_cartel_cortado(otro_a, costado, hueco.size, i == 0, 1.0 - fundido)
		if fundido > 0.0:
			_cartel_cortado(otro_b, costado, hueco.size, i == 0, fundido)

## Dibuja solo un pedazo de un cartel de tamaño completo `tam`: el final (si es el costado
## izquierdo, como si el cartel siguiera hacia afuera de la pantalla) o el principio (costado derecho).
func _cartel_cortado(tex: Texture2D, zona: Rect2, tam: Vector2, final: bool, a: float):
	if zona.size.x <= 1:
		return
	var esc := tex.get_width() / tam.x
	var w := zona.size.x * esc
	var h := minf(tex.get_height(), tam.y * esc)
	var y0 := (tex.get_height() - h) / 2
	var origen := Rect2(tex.get_width() - w if final else 0.0, y0, w, h)
	draw_texture_rect_region(tex, zona, origen, Color(1, 1, 1, a))

func _cartel_en(tex: Texture2D, hueco: Rect2, a: float):
	var asp := float(tex.get_width()) / tex.get_height()
	var asp_h := hueco.size.x / hueco.size.y
	if absf(asp - asp_h) / asp_h < 0.3:
		# proporción parecida: llena el hueco recortando parejo lo poquito que sobra
		var origen := Rect2(0, 0, tex.get_width(), tex.get_height())
		if asp < asp_h:
			var h := tex.get_width() / asp_h
			origen = Rect2(0, (tex.get_height() - h) / 2, tex.get_width(), h)
		else:
			var w := tex.get_height() * asp_h
			origen = Rect2((tex.get_width() - w) / 2, 0, w, tex.get_height())
		draw_texture_rect_region(tex, hueco, origen, Color(1, 1, 1, a))
		return
	# proporción distinta: entra entero, centrado, sin recortar nada
	var tam := Vector2(hueco.size.x, hueco.size.x / asp)
	if tam.y > hueco.size.y:
		tam = Vector2(hueco.size.y * asp, hueco.size.y)
	draw_texture_rect(tex, Rect2(hueco.get_center() - tam / 2, tam), false, Color(1, 1, 1, a))

func _elipse(c: Vector2, r: Vector2, col: Color):
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, col, 3)

## Cancha dibujada (assets/cancha/cancha.png, transparente alrededor): se ubica de modo que la
## mitad de la cancha (centro del círculo central, y=171 en la imagen) quede bajo los pies
## (SUELO + 3). El borde de arriba del pasto está en y=14. Alrededor se rellena con césped liso.
## Modelos de cancha: [imagen, borde de atrás del pasto, centro del círculo central (y en la
## imagen), color del césped de alrededor, versión embarrada (o ""), centro del círculo en la
## embarrada]. Cada estadio usa uno según su número.
const CANCHAS := [
	["res://assets/cancha/cancha.png", 14.0, 171.0, Color("0b6e07"), "res://assets/cancha/cancha_barro.png", 174.0],
	["res://assets/cancha/cancha2.png", 41.0, 188.5, Color("006e58"), "res://assets/cancha/cancha2_barro.png", 188.5],
	["res://assets/cancha/cancha3.png", 15.0, 170.5, Color("4a6a02"), "res://assets/cancha/cancha3_barro.png", 158.0],
]
## Con lluvia o tormenta la cancha se embarra a medida que pasa el partido (0 = intacta, 1 = barro).
var tex_barro: Texture2D
var barro_medio := 0.0
var desgaste := 0.0
var CANCHA_Y_ORIGEN := 14.0
var CANCHA_MEDIO := 171.0
var CESPED := Color("0b6e07")

func _elegir_cancha():
	var lista := CANCHAS.filter(func(x): return ResourceLoader.exists(x[0]))
	if lista.is_empty():
		return
	var c: Array = lista[(Partida.numero_estadio() + 1) % lista.size()]
	tex_cancha = load(c[0])
	CANCHA_Y_ORIGEN = c[1]
	CANCHA_MEDIO = c[2]
	CESPED = c[3]
	if c.size() > 4 and ResourceLoader.exists(c[4]):
		tex_barro = load(c[4])
		barro_medio = c[5]
var CANCHA_Y_DESTINO := 0.0

## Arco dibujado (assets/arco), tal cual la imagen = arco izquierdo (el derecho se espeja).
## red.png: el arco completo, atrás de los jugadores. palo.png: solo el marco de adelante
## (los caños más cercanos a la cámara), adelante de los jugadores.
## Medidas en la imagen (1024×1536): boca del arco entre el palo cercano (x=626, pie y=1427) y
## el lejano (x=791, pie y=1159); su centro (708,5; 1293) se ubica en (ARCO_ANCHO, SUELO).
const ARCO_ESCALA := 0.17
const ARCO_BOCA := Vector2(708.5, 1293.0)

func _arco_rect(tex: Texture2D) -> Rect2:
	var o := Vector2(ARCO_ANCHO, SUELO) - ARCO_BOCA * ARCO_ESCALA
	return Rect2(o, Vector2(tex.get_width(), tex.get_height()) * ARCO_ESCALA)

func _dibujar_arco(lado: int, frente: bool):
	var tex: Texture2D = tex_palo if frente else tex_red
	if tex:
		if lado == 1:   # el derecho es el izquierdo espejado
			draw_set_transform(desplazo + Vector2(W, 0), 0, Vector2(-1, 1))
		draw_texture_rect(tex, _arco_rect(tex), false)
		draw_set_transform(desplazo)
		return
	var x_palo := ARCO_ANCHO if lado == -1 else W - ARCO_ANCHO
	var x_fondo := 0.0 if lado == -1 else W
	if not frente:
		# red (atrás de los jugadores)
		var red := Color(1, 1, 1, 0.28)
		for i in 9:
			var x := lerpf(x_fondo, x_palo, i / 8.0)
			draw_line(Vector2(x, TRAVESANO), Vector2(x, SUELO), red, 1.5)
		for i in 11:
			var y := lerpf(TRAVESANO, SUELO, i / 10.0)
			draw_line(Vector2(x_fondo, y), Vector2(x_palo, y), red, 1.5)
		draw_line(Vector2(x_fondo + lado * -8, TRAVESANO), Vector2(x_fondo + lado * -8, SUELO), Color(0.85, 0.85, 0.85), 5)
	else:
		# palo y travesaño (adelante)
		draw_line(Vector2(x_fondo, TRAVESANO), Vector2(x_palo + lado * -4, TRAVESANO), Color.WHITE, 10)
		draw_line(Vector2(x_palo, TRAVESANO - 5), Vector2(x_palo, SUELO), Color.WHITE, 10)
		draw_line(Vector2(x_palo - 2, TRAVESANO), Vector2(x_palo - 2, SUELO), Color(0.75, 0.75, 0.8), 3)

func _sombra(x: float, r: float):
	draw_set_transform(Vector2(x, SUELO + 2 + extra), 0, Vector2(1, 0.25))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.3))
	draw_set_transform(desplazo)

func _dibujar_pelota():
	var p := pelota
	for i in rastro.size():
		var f := 1.0 - float(i) / rastro.size()
		draw_circle(rastro[i], BR * (0.4 + f * 0.8), Color(1, 0.45 + f * 0.4, 0.1, f * 0.7))
	if p.fuego:
		draw_circle(p.pos, BR + 8 + sin(t * 40) * 2, Color(1, 0.5, 0.1, 0.5))
	if tex_pelota:
		var lado := BR * 2.1
		if evento == "pinchada":   # chata y apoyada abajo
			draw_set_transform(desplazo + p.pos + Vector2(0, BR * 0.35), 0.0, Vector2(1.15, 0.65))
			draw_texture_rect(tex_pelota, Rect2(-lado / 2, -lado / 2, lado, lado), false, Color(0.8, 0.8, 0.8))
		else:
			draw_set_transform(desplazo + p.pos, p.giro, Vector2.ONE)
			draw_texture_rect(tex_pelota, Rect2(-lado / 2, -lado / 2, lado, lado), false)
		draw_set_transform(desplazo)
		return
	draw_circle(p.pos, BR, Color.WHITE)
	for i in 5:   # gajos negros que giran
		var a: float = p.giro + TAU * i / 5.0
		draw_circle(p.pos + Vector2(cos(a), sin(a)) * BR * 0.62, BR * 0.26, Color("1d1d1d"))
	draw_circle(p.pos, BR * 0.28, Color("1d1d1d"))
	draw_arc(p.pos, BR, 0, TAU, 24, Color("1d1d1d"), 2)

func _dibujar_jugador(j: Dictionary):
	if j.silbido_t > 0.0:   # la hinchada local lo silba
		var a: float = clampf(j.silbido_t * 2, 0, 1)
		var y: float = j.pos.y - R - 30 - (1.0 - j.silbido_t) * 25
		draw_string_outline(fuente, Vector2(j.pos.x - 60, y), "¡FIUUU!", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 4, Color(0, 0, 0, a))
		draw_string(fuente, Vector2(j.pos.x - 60, y), "¡FIUUU!", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(1, 0.85, 0.3, a))
	var spr: Texture2D = j.sprite
	if spr:
		var c := _cuadro(j)
		var giro := sin(t * 18) * 0.2 if j.mareado > 0 else 0.0
		draw_set_transform(desplazo + j.pos, giro, Vector2(j.mira, 1))
		if j.poder_listo:
			draw_circle(Vector2(20, 55), 22 + sin(t * 30) * 3, Color(1, 0.5, 0.1, 0.5))
		draw_texture_rect_region(spr, Rect2(-CABEZA, Vector2(CUADRO, CUADRO)), Rect2(c * CUADRO, 0, CUADRO, CUADRO))
		draw_set_transform(desplazo)
		if j.mareado > 0:
			for i in 3:
				var a := t * 6 + TAU * i / 3
				draw_string(fuente, j.pos + Vector2(cos(a) * 34 - 8, -R - 10 + sin(a) * 8), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.ORO)
		return
	var b := _botin(j)
	# botín
	var ang: float = (b - j.pos).angle() - PI / 2
	draw_set_transform(b + desplazo, ang, Vector2(1, 1))
	if j.poder_listo:
		draw_circle(Vector2.ZERO, BOTIN_R + 9 + sin(t * 30) * 3, Color(1, 0.5, 0.1, 0.55))
	var bota := PackedVector2Array()
	for v in [Vector2(-10, -10), Vector2(8, -10), Vector2(10, 2), Vector2(22, 6), Vector2(22, 14), Vector2(-12, 14)]:
		bota.append(Vector2(v.x * j.lado, v.y))
	draw_colored_polygon(bota, j.color)
	draw_polyline(bota + PackedVector2Array([bota[0]]), Estilo.TINTA, 2)
	draw_line(Vector2(-12 * j.lado, 14), Vector2(22 * j.lado, 14), Color.WHITE, 3)
	draw_set_transform(desplazo)
	# cabeza dibujada (solo si falta el jugador dibujado): piel, pelo y ojos mirando al arco que ataca
	var mareo := sin(t * 18) * 0.25 if j.mareado > 0 else 0.0
	draw_circle(j.pos, R, Color("e0ac7e"))
	draw_arc(j.pos, R - 6, PI + 0.35 + mareo, TAU - 0.35 + mareo, 16, Color("3a2416"), 12)
	for k in [-1, 1]:
		var ojo: Vector2 = j.pos + Vector2((6 + k * 9) * j.mira, -2).rotated(mareo)
		draw_circle(ojo, 4, Color.WHITE)
		draw_circle(ojo + Vector2(2 * j.mira, 0), 2, Estilo.TINTA)
	draw_arc(j.pos, R, 0, TAU, 40, Estilo.TINTA, 4)
	draw_arc(j.pos, R - 3, deg_to_rad(200), deg_to_rad(250), 8, Color(1, 1, 1, 0.5), 3)
	# camiseta: una franja de color debajo del mentón
	draw_arc(j.pos, R + 3, deg_to_rad(55), deg_to_rad(125), 14, j.color, 7)
	draw_arc(j.pos, R + 3, deg_to_rad(80), deg_to_rad(100), 6, j.color2, 7)
	if j.mareado > 0:
		for i in 3:
			var a := t * 6 + TAU * i / 3
			draw_string(fuente, j.pos + Vector2(cos(a) * 34 - 8, -R - 6 + sin(a) * 8), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.ORO)

## Marcador dibujado (assets/hud/marcador.png, 2085×338). Posiciones de cada hueco en la imagen.
const MARCADOR_ANCHO := 500.0
const MARC_ESCUDO := [122.0, 1960.0]       # centro x de los escudos (izquierda, derecha)
const MARC_NOMBRE := [[215.0, 735.0], [1345.0, 1865.0]]   # desde / hasta x de los nombres
const MARC_GOLES := [830.0, 1252.0]        # centro x de los goles
const MARC_RELOJ := 1040.0                 # centro x del reloj
const MARC_CENTRO_Y := 208.0               # centro y de la franja

func _dibujar_hud():
	if tex_marcador:
		_dibujar_marcador()
	else:
		_dibujar_marcador_simple()
	if tex_transmision:   # logo de la transmisión, arriba a la derecha
		var ancho := 120.0
		var alto := ancho * tex_transmision.get_height() / tex_transmision.get_width()
		draw_texture_rect(tex_transmision, Rect2(W - ancho - 12, 12, ancho, alto), false, Color(1, 1, 1, 0.95))
	var momento: String = get_meta("antes", "") if estado == "pausa" else estado
	if momento == "repeticion":
		_dibujar_repeticion()
	elif momento == "recibimiento":
		_dibujar_recibimiento()
	_dibujar_carteles()

func _dibujar_repeticion():
	var alto := H + extra
	draw_rect(Rect2(-margen_x, 0, W + 2 * margen_x, alto), Color(0.12, 0.16, 0.3, 0.16))   # tono de video viejo
	# franjas de cine que entran al empezar
	var franja := 26.0 * clampf(repe_t * 4, 0, 1)
	draw_rect(Rect2(-margen_x, alto - franja, W + 2 * margen_x, franja), Color(0, 0, 0, 0.85))
	# cartel arriba a la izquierda, como en la tele
	var caja := Rect2(14, 14, 236, 44)
	draw_rect(caja, Color(0.04, 0.06, 0.12, 0.88))
	draw_rect(Rect2(caja.position, Vector2(6, caja.size.y)), Estilo.ORO)
	if fmod(t, 1.0) < 0.6:
		draw_circle(caja.position + Vector2(28, 22), 8, Color(0.95, 0.15, 0.15))
	draw_string(fuente, caja.position + Vector2(44, 31), "REPETICIÓN", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	_texto_hud(caja.position + Vector2(8, caja.size.y + 20), "CÁMARA LENTA", -1, 15, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
	if repe_t > REPE_SALTEAR:
		var txt := "Tocá cualquier botón para seguir"
		draw_string(fuente, Vector2(0, alto - 8), txt, HORIZONTAL_ALIGNMENT_CENTER, W, 15, Color(1, 1, 1, 0.8 * clampf((repe_t - REPE_SALTEAR) * 3, 0, 1)))

func _texto_hud(pos: Vector2, txt: String, ancho: float, tam: int, col: Color, al := HORIZONTAL_ALIGNMENT_CENTER):
	draw_string_outline(fuente, pos, txt, al, ancho, tam, maxi(3, tam / 6), Color("06101f"))
	draw_string(fuente, pos, txt, al, ancho, tam, col)

func _dibujar_marcador():
	var esc := MARCADOR_ANCHO / tex_marcador.get_width()
	var o := Vector2((W - MARCADOR_ANCHO) / 2, 0)
	draw_texture_rect(tex_marcador, Rect2(o, Vector2(tex_marcador.get_width(), tex_marcador.get_height()) * esc), false)
	var cy := o.y + MARC_CENTRO_Y * esc
	var f := MARCADOR_ANCHO / 720.0   # los tamaños de letra se pensaron para 720 de ancho
	for k in 2:
		var j: Dictionary = jugadores[k]
		var e := 46.0 * f
		Escudo.dibujar(self, Rect2(Vector2(o.x + MARC_ESCUDO[k] * esc - e / 2, cy - e / 2), Vector2(e, e)), j.equipo)
		if j.local:
			_texto_hud(Vector2(o.x + MARC_ESCUDO[k] * esc - 30, cy + e / 2 + 12), "LOCAL", 60, 10, Estilo.ORO)
		var nom: String = j.equipo.nombre.to_upper()
		var x0: float = o.x + MARC_NOMBRE[k][0] * esc
		var ancho: float = (MARC_NOMBRE[k][1] - MARC_NOMBRE[k][0]) * esc
		var tam := int((18 if nom.length() <= 12 else (14 if nom.length() <= 17 else 11)) * f * 1.1)
		_texto_hud(Vector2(x0, cy + tam * 0.36), nom, ancho, tam, Color.WHITE)
		_texto_hud(Vector2(o.x + MARC_GOLES[k] * esc - 30, cy + 15 * f), str(j.goles), 60, int(40 * f), Estilo.ORO)
		# barra de poder debajo del marcador
		if Partida.poder_activo():
			var barra := Rect2(x0 + 6, o.y + tex_marcador.get_height() * esc + 1, ancho - 12, 7)
			draw_rect(barra, Color(0, 0, 0, 0.55))
			var lleno := barra
			lleno.size.x *= j.poder
			if k == 1:
				lleno.position.x = barra.end.x - lleno.size.x
			var col: Color = Color(1, 0.55 + sin(t * 12) * 0.2, 0.1) if j.poder >= 1.0 else Color("74acdf")
			draw_rect(lleno, col)
			draw_rect(barra, Color(1, 1, 1, 0.8), false, 1.5)
			if j.poder >= 1.0 and not j.poder_listo:
				_texto_hud(Vector2(barra.position.x, barra.end.y + 12), "¡PODER LISTO!", barra.size.x, 10, Estilo.ORO)
	var reloj := "ORO" if gol_de_oro else ("+" if tiempo_extra else "") + "%d" % int(ceil(tiempo))
	_texto_hud(Vector2(o.x + MARC_RELOJ * esc - 40, cy + 9 * f), reloj, 80, int((24 if reloj.length() < 4 else 18) * f), Color("ff5a4a") if tiempo < 10 and not gol_de_oro else Color.WHITE)

func _dibujar_marcador_simple():
	# marcador
	var cx := W / 2
	var caja := Rect2(cx - 300, 8, 600, 70)
	draw_style_box(Estilo.caja(Color(Estilo.AZUL, 0.92), Estilo.ORO, 3, 12), caja)
	for k in 2:
		var j: Dictionary = jugadores[k]
		var x := cx - 290 if k == 0 else cx + 90
		var nom: String = j.equipo.nombre.to_upper()
		draw_string(fuente, Vector2(x + (34 if k == 0 else 0), 36), nom, HORIZONTAL_ALIGNMENT_LEFT if k == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 166, 16 if nom.length() < 16 else 11, Color.WHITE)
		Escudo.dibujar(self, Rect2(Vector2(x if k == 0 else x + 170, 14), Vector2(30, 30)), j.equipo)
		# barra de poder
		if not Partida.poder_activo():
			continue
		var barra := Rect2(x, 48, 200, 14)
		draw_rect(barra, Color(0, 0, 0, 0.5))
		var lleno := barra
		lleno.size.x *= j.poder
		if k == 1:
			lleno.position.x = barra.end.x - lleno.size.x
		var col: Color = Color(1, 0.55 + sin(t * 12) * 0.2, 0.1) if j.poder >= 1.0 else j.color
		draw_rect(lleno, col)
		draw_rect(barra, Color.WHITE, false, 1.5)
		if j.poder >= 1.0 and not j.poder_listo:
			draw_string(fuente, Vector2(barra.position.x, 76), "¡PODER LISTO!", HORIZONTAL_ALIGNMENT_CENTER, 200, 12, Estilo.ORO)
	draw_string(fuente, Vector2(cx - 80, 54), str(jugadores[0].goles), HORIZONTAL_ALIGNMENT_CENTER, 60, 40, Estilo.ORO)
	draw_string(fuente, Vector2(cx + 20, 54), str(jugadores[1].goles), HORIZONTAL_ALIGNMENT_CENTER, 60, 40, Estilo.ORO)
	var reloj := "ORO" if gol_de_oro else ("+" if tiempo_extra else "") + str(int(ceil(tiempo)))
	draw_rect(Rect2(cx - 22, 20, 44, 32), Color("0c1020"))
	draw_string(fuente, Vector2(cx - 22, 44), reloj, HORIZONTAL_ALIGNMENT_CENTER, 44, 20 if reloj.length() < 3 else 16, Color("ff5a4a") if tiempo < 10 and not gol_de_oro else Color.WHITE)

func _dibujar_carteles():
	# cartel grande
	if cartel_t > 0.0:
		var entra := clampf((2.4 - cartel_t) * 6, 0.0, 1.0) if cartel_t > 1.0 else 1.0
		var a := clampf(cartel_t * 3, 0.0, 1.0)
		var tam := int(64 * lerpf(1.6, 1.0, entra))
		var ancho_txt := fuente.get_string_size(cartel, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		if ancho_txt > W - 60:   # los nombres largos (clásicos) se achican para entrar
			tam = int(tam * (W - 60) / ancho_txt)
		draw_string_outline(fuente, Vector2(0, 280 + extra / 2), cartel, HORIZONTAL_ALIGNMENT_CENTER, W, tam, 16, Color(Estilo.TINTA, a))
		draw_string(fuente, Vector2(0, 280 + extra / 2), cartel, HORIZONTAL_ALIGNMENT_CENTER, W, tam, Color(Estilo.ORO, a))
		if cartel_sub != "":
			draw_string_outline(fuente, Vector2(0, 326 + extra / 2), cartel_sub, HORIZONTAL_ALIGNMENT_CENTER, W, 26, 8, Color(Estilo.TINTA, a))
			draw_string(fuente, Vector2(0, 326 + extra / 2), cartel_sub, HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(1, 1, 1, a))

## Dónde va cada botón táctil (en coordenadas de la cancha, sin el `extra`): en pantallas anchas
## se corren a los bordes reales, para los pulgares, sin meterse en la zona de la cámara.
func _boton_tactil(n: String) -> Vector2:
	var c: Vector2 = BOTONES_TACTILES[n]
	if n == "pausa":
		return Vector2(c.x - margen_x + seguro_izq, c.y - extra)   # arriba de todo, no abajo con los otros
	return Vector2(c.x - margen_x + seguro_izq, c.y) if c.x < W / 2 else Vector2(c.x + margen_x - seguro_der, c.y)

## Si la pantalla cambia de tamaño con el partido empezado (pantalla completa que termina de
## aplicarse, celular que gira), se rearman las medidas y lo que depende de ellas.
func _al_cambiar_tamano():
	var e := maxf(0.0, get_viewport_rect().size.y - H)
	var m := maxf(0.0, (get_viewport_rect().size.x - W) / 2)
	if is_equal_approx(e, extra) and is_equal_approx(m, margen_x):
		return
	extra = e
	margen_x = m
	_calcular_zona_segura()
	if ui:
		ui.offset = Vector2(margen_x, extra / 2)
	gotas.clear()
	_armar_clima()
	if tex_tribuna and not hinchas.is_empty():
		_hornear_hinchada(Partida.colores_hinchada())
	queue_redraw()

func _calcular_zona_segura():
	var z := Estilo.zona_segura(self)
	seguro_izq = z.x
	seguro_der = z.y

func _dibujar_tactil():
	var nombres := {izq = "◀", der = "▶", patada = "PATEAR", salto = "▲", poder = "PODER", pausa = "❚❚"}
	for n in BOTONES_TACTILES:
		var c: Vector2 = _boton_tactil(n)
		var apretado: bool = n in toques.values()
		if n == "pausa":
			draw_circle(c, PAUSA_TACTIL_RADIO, Color(0, 0, 0, 0.35))
			draw_arc(c, PAUSA_TACTIL_RADIO, 0, TAU, 32, Color(1, 1, 1, 0.6), 2)
			draw_string(fuente, c + Vector2(-30, 7), nombres[n], HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color(1, 1, 1, 0.9))
			continue
		var col: Color = Color(1, 1, 1, 0.35 if apretado else 0.18)
		if n == "poder" and jugadores[0].poder >= 1.0:
			col = Color(1, 0.55, 0.1, 0.6)
		draw_circle(c, 50, col)
		draw_arc(c, 50, 0, TAU, 32, Color(1, 1, 1, 0.5), 2)
		draw_string(fuente, c + Vector2(-50, 7), nombres[n], HORIZONTAL_ALIGNMENT_CENTER, 100, 16 if n.length() > 4 else 26, Color(1, 1, 1, 0.85))

# ---------------------------------------------------------------- clima

func _armar_clima():
	var n: int = int([0, 170, 130, 0, 230][clima] * (W + 2 * margen_x) / W)
	for i in n:
		gotas.append(Vector2(randf_range(-margen_x, W + margen_x), randf() * (H + extra)))

func _mover_clima(dt: float):
	if clima in [1, 4] and estado == "juego":
		# lluvia: se embarra hasta la mitad en un partido; tormenta: hasta el barro total
		var tope := 0.6 if clima == 1 else 1.0
		desgaste = minf(tope, desgaste + dt / Partida.duracion() * tope * 1.1)
	if clima in [3, 4]:
		# ráfagas que cambian de lado de a poco
		viento = sin(t * 0.25) * 520.0 + sin(t * 1.3) * 120.0
	relampago = maxf(0.0, relampago - dt * 2.5)
	if clima == 4 and randf() < dt * 0.12:
		relampago = 1.0
		sacudida = maxf(sacudida, 0.2)
	var caida := 900.0 if clima in [1, 4] else 70.0
	for i in gotas.size():
		var g: Vector2 = gotas[i]
		g.y += caida * dt
		g.x += (viento * 0.25 + (sin(t * 2 + i) * 30.0 if clima == 2 else 0.0)) * dt
		if g.y > H + extra:
			g = Vector2(randf_range(-margen_x, W + margen_x), -10)
		g.x = fposmod(g.x + margen_x, W + 2 * margen_x) - margen_x
		gotas[i] = g

func _dibujar_clima():
	if clima in [1, 4]:
		var d := Vector2(viento * 0.012, 16)
		for g in gotas:
			draw_line(g, g + d, Color(0.8, 0.86, 1.0, 0.65), 2.0)
	elif clima == 2:
		for g in gotas:
			draw_circle(g, 2.5, Color(1, 1, 1, 0.85))
	if relampago > 0.0:
		draw_rect(Rect2(-margen_x, 0, W + 2 * margen_x, H + extra), Color(1, 1, 1, relampago * 0.45))
	if clima != 0:
		var txt: String = ["", "LLUVIA", "❄ NIEVE", "VIENTO", "TORMENTA"][clima]
		if clima in [3, 4]:
			txt += "  " + ("➜" if viento > 0 else "⬅") + " %d" % int(absf(viento) / 30.0)
		draw_string_outline(fuente, Vector2(W / 2 - 150, 112), txt, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, 4, Estilo.TINTA)
		draw_string(fuente, Vector2(W / 2 - 150, 112), txt, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, Color.WHITE)

# ---------------------------------------------------------------- modo Especial: eventos

## Cada tanto, en el modo Especial, pasa algo raro: corte de luz, baja tensión, pelota pinchada o
## gol doble. Uno por vez, con cartel al empezar y al terminar.
const EVENTO_CADA := Vector2(14.0, 24.0)    # segundos entre eventos
const EVENTOS := {
	apagon = ["¡SE CORTÓ LA LUZ!", "A oscuras: seguí la pelota", 6.0],
	tension = ["¡BAJA TENSIÓN!", "Las luces no aguantan", 9.0],
	pinchada = ["¡SE PINCHÓ LA PELOTA!", "No pica y pesa una tonelada", 10.0],
	doble = ["¡GOL DOBLE!", "Los goles valen 2", 15.0],
	lunar = ["¡GRAVEDAD LUNAR!", "Saltos altísimos y la pelota flota", 12.0],
	pelotas = ["¡TRES PELOTAS!", "Cayeron dos más de la tribuna: valen todas", 15.0],
	humo = ["¡BENGALAS A LA CANCHA!", "La hinchada local tiró bengalas", 16.0],
	invertidos = ["¡CONTROLES INVERTIDOS!", "Izquierda es derecha y derecha es izquierda", 10.0],
}
const INVERTIDOS_CPU := 2.5   # segundos que tarda la PC en acostumbrarse a los controles invertidos
const LUNAR_GRAV := 0.4     # gravedad (jugadores y pelota) durante la gravedad lunar
var evento := ""            # el que está pasando ahora ("" = ninguno)
var evento_t := 0.0         # cuánto le queda
var proximo_evento := randf_range(8.0, 14.0)
var luz_evento := 1.0       # 1 = luz normal, 0 = a oscuras (corte de luz y baja tensión)

func _mover_eventos(dt: float):
	if not Partida.es_especial():
		return
	if evento == "":
		proximo_evento -= dt
		if proximo_evento <= 0.0 and tiempo > 6.0:
			var posibles: Array = EVENTOS.keys()
			if Partida.asistencia() <= 0.0:
				posibles = posibles.filter(func(k): return str(k) != "humo")   # sin gente nadie tira bengalas
			evento = posibles.pick_random()
			evento_t = EVENTOS[evento][2]
			_mostrar_cartel(EVENTOS[evento][0], EVENTOS[evento][1], 1.8)
			if evento == "humo":
				_tirar_bengalas_cancha()
			elif evento == "pelotas":
				_tirar_pelotas_extra()
			_sonar("silbato")
	else:
		evento_t -= dt
		if evento_t <= 0.0:
			match evento:
				"apagon", "tension": _mostrar_cartel("¡VOLVIÓ LA LUZ!", "", 1.2)
				"pinchada": _mostrar_cartel("¡PELOTA NUEVA!", "", 1.2)
				"doble": _mostrar_cartel("SE TERMINÓ EL GOL DOBLE", "", 1.2)
				"lunar": _mostrar_cartel("¡VOLVIÓ LA GRAVEDAD!", "", 1.2)
				"invertidos": _mostrar_cartel("¡CONTROLES NORMALES!", "", 1.2)
				"pelotas":
					_mostrar_cartel("¡SE LLEVARON LAS PELOTAS!", "Queda una sola", 1.2)
					pelotas_extra.clear()
				"humo": pass   # el humo se va disipando solo (ver _mover_humo_cancha)
			evento = ""
			proximo_evento = randf_range(EVENTO_CADA.x, EVENTO_CADA.y)
	# luz: el corte titila al irse y al volver; la baja tensión parpadea todo el rato
	var quiere := 1.0
	match evento:
		"apagon":
			var dur: float = EVENTOS.apagon[2]
			var pasado := dur - evento_t
			quiere = 0.0
			if pasado < 0.6 or evento_t < 0.5:
				quiere = 1.0 if randf() < 0.35 else 0.1
		"tension":
			quiere = randf_range(0.25, 0.6) if randf() < 0.15 else luz_evento
	luz_evento = quiere if evento in ["apagon", "tension"] and quiere != luz_evento and randf() < 0.5 else lerpf(luz_evento, quiere, minf(1.0, dt * 8))

func _dibujar_evento():
	_dibujar_bengalas_aereas()
	if estado == "fin":
		return
	_dibujar_humo_cancha()
	if luz_evento < 0.99:
		draw_rect(Rect2(-margen_x - 20, 0, W + 2 * margen_x + 40, H + extra + 200), Color(0.0, 0.0, 0.04, (1.0 - luz_evento) * 0.9))
		if not pelota.is_empty() and estado in ["juego", "gol", "previa"]:   # la pelota se ve apenas
			var pp: Vector2 = pelota.pos + Vector2(0, extra)
			draw_circle(pp, BR + 4, Color(1, 1, 1, (1.0 - luz_evento) * 0.25))
			draw_arc(pp, BR + 2, 0, TAU, 24, Color(1, 1, 1, (1.0 - luz_evento) * 0.8), 2)
	if evento == "doble":   # cartelito fijo mientras dura
		var x := W / 2.0 - 70
		var y := 100.0
		draw_rect(Rect2(x, y, 140, 30), Color(0.9, 0.15, 0.1, 0.9))
		draw_string(fuente, Vector2(x, y + 22), "GOL x2  %d\"" % ceili(evento_t), HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color.WHITE)
	elif evento == "lunar":
		draw_rect(Rect2(-margen_x - 20, 0, W + 2 * margen_x + 40, H + extra + 200), Color(0.35, 0.3, 0.75, 0.12))
		var x := W / 2.0 - 120
		var y := 100.0
		draw_rect(Rect2(x, y, 240, 30), Color(0.25, 0.2, 0.55, 0.9))
		draw_string(fuente, Vector2(x, y + 22), "GRAVEDAD LUNAR  %d\"" % ceili(evento_t), HORIZONTAL_ALIGNMENT_CENTER, 240, 16, Color(0.85, 0.9, 1.0))
	elif evento == "invertidos":
		var x := W / 2.0 - 130
		var y := 100.0
		draw_rect(Rect2(x, y, 260, 30), Color(0.55, 0.1, 0.5, 0.9))
		draw_string(fuente, Vector2(x, y + 22), "◀▶ INVERTIDOS  %d\"" % ceili(evento_t), HORIZONTAL_ALIGNMENT_CENTER, 260, 16, Color.WHITE)
		for j in jugadores:   # flechitas que giran sobre la cabeza de los afectados
			if j.cpu and evento_t <= EVENTOS.invertidos[2] - INVERTIDOS_CPU:
				continue
			var c: Vector2 = j.pos + desplazo + Vector2(0, -CABEZA.y - 18)
			for i in 2:
				var a := t * 5 + PI * i
				draw_arc(c, 16, a, a + 2.2, 12, Color(1, 0.4, 0.9, 0.95), 3)
				var punta := c + Vector2(cos(a + 2.2), sin(a + 2.2)) * 16
				draw_circle(punta, 4, Color(1, 0.4, 0.9, 0.95))
	elif evento == "pinchada":
		var x := W / 2.0 - 120
		var y := 100.0
		draw_rect(Rect2(x, y, 240, 30), Color(0.1, 0.1, 0.1, 0.85))
		draw_string(fuente, Vector2(x, y + 22), "PELOTA PINCHADA  %d\"" % ceili(evento_t), HORIZONTAL_ALIGNMENT_CENTER, 240, 16, Color(1, 0.85, 0.3))

# ---- bengalas a la cancha: caen 3 desde la tribuna y llenan todo de humo del color del local

const HUMO_CANCHA_MAX := 220
const HUMO_EMITE := 8.0          # segundos que larga humo cada bengala
const HUMO_ALFA := 0.085         # alfa de cada nube (se suman: tapa, pero se sigue viendo el juego)
var bengalas_cancha: Array = []  # {pos, vel, en_piso, emitir, vida, color}
var humo_cancha: Array = []      # {pos, vel, r, crece, vida, dur, color}
var tex_nube: Texture2D

func _tirar_bengalas_cancha():
	if Partida.asistencia() <= 0.0:
		return   # sin gente no hay quien las tire
	var hc := Partida.colores_hinchada()
	for k in 3:   # una por tercio de cancha, así el humo tapa todo parejo
		var x := W * (0.2 + 0.3 * k) + randf_range(-60, 60)
		var destino := Vector2(clampf(x + randf_range(-70, 70), 140, W - 140), SUELO + randf_range(15, 95))
		var desde := Vector2(x, randf_range(-60, 140))
		var dur := randf_range(0.9, 1.3)
		var vel := Vector2((destino.x - desde.x) / dur, (destino.y - desde.y) / dur - 0.5 * 900.0 * dur)
		bengalas_cancha.append({pos = desde, vel = vel, en_piso = false, emitir = 0.0, vida = 0.0, color = hc[k % 2], llega = destino.y})

func _mover_humo_cancha(dt: float):
	for b in bengalas_cancha:
		b.vida += dt
		if not b.en_piso:
			b.vel.y += 900.0 * dt
			b.pos += b.vel * dt
			if b.vel.y > 0 and b.pos.y >= b.llega:
				b.pos.y = b.llega
				b.en_piso = true
				b.vida = 0.0
		elif b.vida < HUMO_EMITE:
			b.emitir -= dt
			while b.emitir <= 0.0 and humo_cancha.size() < HUMO_CANCHA_MAX:
				b.emitir += 0.07
				var c: Color = b.color.lerp(Color.WHITE, randf_range(0.1, 0.35))
				humo_cancha.append({pos = b.pos + Vector2(randf_range(-8, 8), -6), vel = Vector2(randf_range(-170, 170), randf_range(-170, -60)),
					r = randf_range(24, 40), crece = randf_range(40, 70), vida = 0.0, dur = randf_range(6.0, 9.0), color = c})
	bengalas_cancha = bengalas_cancha.filter(func(b): return not b.en_piso or b.vida < HUMO_EMITE + 1.0)
	for h in humo_cancha:
		h.vida += dt
		h.pos += h.vel * dt
		h.vel *= 1.0 - 0.45 * dt      # se frena y se queda flotando
		h.vel.y -= 6.0 * dt           # sube despacito
		h.r += h.crece * dt
	humo_cancha = humo_cancha.filter(func(h): return h.vida < h.dur)

func _dibujar_humo_cancha():
	if humo_cancha.is_empty() and bengalas_cancha.is_empty():
		return
	_preparar_nube()
	# velo parejo sobre toda la pantalla, del color del local: crece con el humo y se va con él
	var velo := clampf(humo_cancha.size() / 140.0, 0.0, 1.0)
	if velo > 0.0:
		var hc := Partida.colores_hinchada()
		var cv: Color = hc[0].lerp(Color.WHITE, 0.25)
		cv.a = 0.22 * velo
		draw_rect(Rect2(-margen_x - 20, 0, W + 2 * margen_x + 40, H + extra + 200), cv)
	for h in humo_cancha:
		var k: float = h.vida / h.dur
		var a: float = HUMO_ALFA * minf(1.0, h.vida * 2.0) * (1.0 - k * k)
		var c: Color = h.color
		c.a = a
		draw_texture_rect(tex_nube, Rect2(h.pos + desplazo - Vector2(h.r, h.r), Vector2(h.r, h.r) * 2), false, c)
	_dibujar_bengalas_cancha()

func _preparar_nube():
	if tex_nube == null:
		var g := GradientTexture2D.new()
		g.width = 64
		g.height = 64
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.55, Color(1, 1, 1, 0.6))
		g.gradient = gr
		tex_nube = g

func _dibujar_bengalas_cancha():
	for b in bengalas_cancha:   # la bengala encendida, con su brillo
		if b.en_piso and b.vida >= HUMO_EMITE:
			continue
		var p: Vector2 = b.pos + desplazo
		var r := 7.0 + sin(t * 40 + b.pos.x) * 1.5
		draw_texture_rect(tex_nube, Rect2(p - Vector2(r, r) * 3, Vector2(r, r) * 6), false, Color(1.0, 0.35, 0.15, 0.6))
		draw_texture_rect(tex_nube, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1.0, 0.95, 0.7, 1.0))
		draw_line(p, p + Vector2(0, 10), Color(0.2, 0.2, 0.2), 4)

# ---- tres pelotas: caen dos más desde la tribuna y todas valen

var pelotas_extra: Array = []   # mismas claves que pelota + extra = true, tex, rastro
var _tex_extra: Array = []

func _tirar_pelotas_extra():
	if _tex_extra.is_empty():   # otras pelotas del juego, para distinguirlas de la principal
		for d in Partida.PELOTAS:
			if d[0] != pelota_def[0] and ResourceLoader.exists(Partida.ruta_pelota(d[0])):
				_tex_extra.append(load(Partida.ruta_pelota(d[0])))
	_tex_extra.shuffle()
	for k in 2:
		var x := W * (0.3 + 0.4 * k) + randf_range(-80, 80)
		pelotas_extra.append({pos = Vector2(x, -extra + 30), vel = Vector2(randf_range(-120, 120), randf_range(50, 150)), giro = 0.0,
			fuego = false, ultimo = -1, extra = true, rastro = [],
			tex = _tex_extra[k % _tex_extra.size()] if not _tex_extra.is_empty() else tex_pelota})

func _mover_pelotas_extra(dt: float):
	if pelotas_extra.is_empty():
		return
	var principal := pelota
	var rastro_p := rastro
	for e in pelotas_extra.duplicate():
		pelota = e          # _mover_pelota (y los choques, patadas y goles) trabajan sobre "pelota"
		rastro = e.rastro
		_mover_pelota(dt)
		if estado == "gol":   # gol de oro o gol límite con una pelota extra: pasa a ser la principal
			pelotas_extra.clear()
			return
		pelota = principal
		rastro = rastro_p
	pelotas_extra = pelotas_extra.filter(func(e): return not e.get("borrar", false))

func _gol_extra(p: Dictionary, anota: int):
	var j: Dictionary = jugadores[anota]
	p.borrar = true
	_mostrar_cartel("¡GOL!", ("¡Vale doble! " if evento == "doble" else "") + "Gol de " + j.equipo.nombre + " con otra pelota", 1.6)
	festejo = 1.0 if j.local else 0.0
	bronca = 0.0 if j.local else 1.0
	sacudida = 0.4
	retumbo = maxf(retumbo, 0.8 if j.local else 0.4)
	_vibrar(350)
	_sonar("gol")

func _dibujar_pelotas_extra():
	if pelotas_extra.is_empty() or estado not in ["juego", "pausa"]:
		return
	var principal := pelota
	var tex := tex_pelota
	var rastro_p := rastro
	for e in pelotas_extra:
		pelota = e
		tex_pelota = e.tex
		rastro = e.rastro
		_sombra(e.pos.x, 14)
		_dibujar_pelota()
	pelota = principal
	tex_pelota = tex
	rastro = rastro_p

# ---- temblor de cámara: "se mueve la cancha"

## Sacudida corta (golpes, goles) + el estadio que retumba: la cancha sube y baja al ritmo
## del salto de la hinchada. Lo regula Opciones → Temblor de cámara (0 = nada).
func _temblor_camara() -> Vector2:
	var k := Partida.temblor()
	if k <= 0.0:
		return Vector2.ZERO
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * sacudida * 10 * k
	var gente := Partida.asistencia()
	# la hinchada salta: festejo después de un gol, recibimiento y retumbo
	var salto := maxf(retumbo, festejo * 0.6) * gente
	if salto > 0.01:
		var pulso := absf(sin(t * PI * 2.3))          # ~2,3 saltos por segundo, como el bombo
		off.y += pulso * salto * 9.0 * k
		off.x += sin(t * PI * 1.15) * salto * 3.0 * k
		off += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * retumbo * gente * 2.5 * k   # vibra el cemento
	return off

func _vibrar(ms: int):
	var k := Partida.temblor()
	if k > 0.0 and OS.has_feature("mobile"):
		Input.vibrate_handheld(int(ms * k))

# ---- luces de celulares: de noche, en los últimos segundos, la tribuna prende las linternas

const CELULARES_DESDE := 15.0   # segundos que faltan cuando empiezan a prenderse
const CELULARES_PARTE := 0.3    # de cada 10 hinchas, 3 levantan el celular
var celulares_luz := 0.0        # 0 = apagados, 1 = todos prendidos (sube y baja de a poco)

func _celulares_quieren() -> bool:
	if horario != 0 or Partida.asistencia() <= 0.0:
		return false
	if gol_de_oro:
		return estado in ["juego", "gol", "repeticion", "previa"]
	return estado in ["juego", "gol", "repeticion", "previa"] and tiempo <= CELULARES_DESDE

func _dibujar_celulares(origen: Vector2, esc: float):
	celulares_luz = move_toward(celulares_luz, 1.0 if _celulares_quieren() else 0.0, get_process_delta_time() * 0.6)
	if celulares_luz <= 0.0 or hinchas.is_empty():
		return
	_preparar_nube()
	for i in hinchas.size():
		var h: Dictionary = hinchas[i]
		var azar := fmod(i * 0.6180339 + h.fila * 0.137, 1.0)   # fijo por hincha: siempre los mismos
		if azar > CELULARES_PARTE:
			continue
		# se van prendiendo de a uno, no todos juntos
		var prendido := clampf((celulares_luz - azar / CELULARES_PARTE * 0.6) / 0.4, 0.0, 1.0)
		if prendido <= 0.0:
			continue
		var vaiven := sin(t * 2.2 + azar * 40.0) * 5.0                 # mueven el brazo de lado a lado
		var p := origen + Vector2(h.x + vaiven, hinchas_filas[h.fila] - HINCHA_ALTO - 6.0 - absf(sin(t * 1.1 + azar * 9.0)) * 3.0) * esc
		var brillo := prendido * (0.85 + 0.15 * sin(t * 7.0 + azar * 30.0))
		var r := 16.0 * esc
		draw_texture_rect(tex_nube, Rect2(p - Vector2(r, r) * 2.2, Vector2(r, r) * 4.4), false, Color(0.75, 0.88, 1.0, 0.35 * brillo))   # halo grande
		draw_texture_rect(tex_nube, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.92, 0.97, 1.0, 0.95 * brillo))       # resplandor
		draw_circle(p, maxf(2.6, 4.0 * esc), Color(1.0, 1.0, 1.0, brillo))                                                          # la linterna

# ---- bengalas aéreas: un hincha la tira para arriba desde la tribuna; sube dejando chispas y humo

var hinchada_origen := Vector2.ZERO
var hinchada_esc := 1.0
var bengalas_aereas: Array = []   # {pos, vel, vida, dur, color}
var aereas_pendientes := 0        # las que faltan tirar en el festejo de un gol
var proxima_aerea := 0.0
var proxima_aerea_rec := 0.3
const GRAV_AEREA := 300.0
var chispas_aereas: Array = []    # {pos, vel, vida, dur, color, r, humo}

func _tirar_bengala_aerea():
	if hinchas.is_empty() or Partida.asistencia() <= 0.0 or not Partida.local_es_grande():
		return
	var h: Dictionary = hinchas.pick_random()
	var p := hinchada_origen + Vector2(h.x, hinchas_filas[h.fila] - HINCHA_ALTO * 0.6) * hinchada_esc
	# del color del local; los muy oscuros (azul marino, negro) se aclaran para que brillen
	var col: Color = Partida.colores_hinchada().pick_random()
	if col.get_luminance() < 0.35:
		col = col.lightened(0.45)
	# sube hasta un tope al azar dentro de la pantalla, sin salirse por arriba
	var tope := -extra + randf_range(50.0, 150.0)
	var subida := maxf(60.0, p.y - tope)
	var vy := -sqrt(2.0 * GRAV_AEREA * subida)
	bengalas_aereas.append({pos = p, vel = Vector2(randf_range(-70, 70), vy), vida = 0.0, dur = -vy / GRAV_AEREA + randf_range(0.2, 0.5), color = col})

func _mover_bengalas_aereas(dt: float):
	if aereas_pendientes > 0:   # después de un gol salen de a una, escalonadas
		proxima_aerea -= dt
		if proxima_aerea <= 0.0:
			_tirar_bengala_aerea()
			aereas_pendientes -= 1
			proxima_aerea = randf_range(0.2, 0.5)
	for b in bengalas_aereas:
		b.vida += dt
		b.vel.y += GRAV_AEREA * dt
		b.vel.x += sin(b.vida * 9.0) * 60.0 * dt      # zigzaguea un poco, como las de verdad
		b.pos += b.vel * dt
		for k in 3:   # chispas
			chispas_aereas.append({pos = b.pos, vel = -b.vel * 0.15 + Vector2(randf_range(-60, 60), randf_range(-30, 60)),
				vida = 0.0, dur = randf_range(0.25, 0.5), color = b.color.lerp(Color(1, 1, 0.8), randf() * 0.6), r = randf_range(1.5, 3.0), humo = false})
		if randf() < 0.7:   # estela de humo
			chispas_aereas.append({pos = b.pos, vel = Vector2(randf_range(-15, 15), randf_range(-10, 10)),
				vida = 0.0, dur = randf_range(1.8, 2.6), color = b.color.lerp(Color(0.85, 0.85, 0.85), 0.55), r = randf_range(5, 8), humo = true})
	bengalas_aereas = bengalas_aereas.filter(func(b): return b.vida < b.dur)
	for c in chispas_aereas:
		c.vida += dt
		c.pos += c.vel * dt
		if c.humo:
			c.r += 16.0 * dt
			c.vel.y -= 8.0 * dt
		else:
			c.vel.y += 300.0 * dt
	chispas_aereas = chispas_aereas.filter(func(c): return c.vida < c.dur)

func _dibujar_bengalas_aereas():
	if bengalas_aereas.is_empty() and chispas_aereas.is_empty():
		return
	_preparar_nube()
	for c in chispas_aereas:
		var k: float = c.vida / c.dur
		var p: Vector2 = c.pos + desplazo
		if c.humo:
			var col: Color = c.color
			col.a = 0.35 * (1.0 - k)
			draw_texture_rect(tex_nube, Rect2(p - Vector2(c.r, c.r), Vector2(c.r, c.r) * 2), false, col)
		else:
			var col2: Color = c.color
			col2.a = 1.0 - k
			draw_circle(p, c.r * (1.0 - k * 0.5), col2)
	for b in bengalas_aereas:
		var p: Vector2 = b.pos + desplazo
		var parpadeo := 0.85 + 0.15 * sin(b.vida * 50.0)
		draw_texture_rect(tex_nube, Rect2(p - Vector2(30, 30), Vector2(60, 60)), false, Color(b.color.r, b.color.g, b.color.b, 0.55 * parpadeo))
		draw_texture_rect(tex_nube, Rect2(p - Vector2(10, 10), Vector2(20, 20)), false, Color(1, 1, 0.9, parpadeo))
		draw_circle(p, 3.5, Color(1, 1, 1))
