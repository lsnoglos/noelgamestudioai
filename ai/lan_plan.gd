extends RefCounted
const Policy=preload("res://runtime/lan_config.gd")
const PARAMS={"mode":{"enum":Policy.MODES},"players":{"type":"integer","minimum":2,"maximum":4},"discovery":{"enum":[true,false]}}
static func compact(d,prompt):
	var q=prompt.to_lower()
	if not Policy.supports(d) or not ("multijugador" in q or "red local" in q or "lan.configure" in q or RegEx.create_from_string(r"\blan\b").search(q)): return {}
	var config=d.get("lan",Policy.DEFAULT)
	var guide="Configura el juego en JSON. mode LAN activa multijugador local y mantiene el individual. Individual desactiva la red. players es el máximo entre 2 y 4. discovery true busca salas automáticamente, false solo IP. Mantén los valores no solicitados. Configuración actual "+JSON.stringify(config)
	return {"guide":guide,"schema":{"type":"object","properties":PARAMS,"required":PARAMS.keys(),"additionalProperties":false},"decode":decode}

static func decode(data):
	var op=data.duplicate()
	op.tool="lan.configure"
	return {"ops":[op]}
