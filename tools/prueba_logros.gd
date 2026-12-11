extends SceneTree
## Verifica los logros nuevos y que desbloqueen pelotas.
## godot --headless --path . -s tools/prueba_logros.gd

var P
var fallas := 0

func _initialize():
	P = root.get_node("Partida")
	await process_frame
	P.logros = {}
	P.contadores = {victorias = 0}
	_ver(P.pelotas_desbloqueadas().size() == 1, "al empezar solo está la clásica")
	P.opciones.pelota = "pool"
	_ver(P.pelota_actual()[0] == "clasica", "una pelota bloqueada no se puede usar (queda la clásica)")
	P.modo = P.Modo.CPU
	P.opciones.dificultad = 3
	P.revisar_logros_partido(6, 0, 0, 3, {cabeza = true, relampago = true, oro = false, local = true})
	for id in ["primer_triunfo", "arco_en_cero", "hat_trick", "goleada", "gol_de_cabeza", "gol_relampago", "contra_el_viento", "crack_vencido"]:
		_ver(P.logros.has(id), "logro " + id)
	_ver(not P.logros.has("bajo_la_nieve"), "sin nieve no hay logro de nieve")
	P.revisar_logros_partido(1, 0, 0, 2, {oro = true})
	_ver(P.logros.has("bajo_la_nieve") and P.logros.has("gol_de_oro"), "nieve y gol de oro")
	for i in 8:
		P.revisar_logros_partido(1, 0, 0, 0)
	_ver(P.logros.has("diez_victorias"), "diez victorias (contador=%d)" % P.contadores.victorias)
	var ids: Array = P.pelotas_desbloqueadas().map(func(p): return p[0])
	_ver(ids.size() >= 9, "pelotas desbloqueadas: %s" % ", ".join(ids))
	P.opciones.pelota = "pool"
	_ver(P.pelota_actual()[0] == "pool", "elegir la de pool una vez desbloqueada")
	for p in P.PELOTAS:
		_ver(ResourceLoader.exists(P.ruta_pelota(p[0])), "imagen de la pelota " + p[0])
		if p[2] != "":
			_ver(not P.logro(p[2]).is_empty(), "el logro de la pelota %s existe" % p[0])
	P.logros = {}
	P.contadores = {victorias = 0}
	P.opciones.pelota = "clasica"
	P.guardar()
	print("\n%s" % ("TODO OK" if fallas == 0 else "%d FALLAS" % fallas))
	quit()

func _ver(ok: bool, que: String):
	print(("  OK    " if ok else "  FALLA ") + que)
	if not ok:
		fallas += 1
