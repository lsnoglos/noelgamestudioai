extends SceneTree
const U=preload("res://editor/updater.gd")
var errors=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _init():
	var assets=[]
	for name in ["NoelStudio-Update.json","NoelStudio-core.zip","NoelStudio-tools.zip","SHA256SUMS.txt"]:
		assets.append({"name":name})
	var releases=[{"tag_name":"v0.2.0-alpha.9","draft":false,"assets":assets},{"tag_name":"v0.2.0-alpha.11","draft":false,"assets":assets},{"tag_name":"v0.2.0-alpha.20","draft":true,"assets":assets},{"tag_name":"v0.2.0-alpha.21","draft":false,"assets":[]}]
	check(U.available(releases,"v0.2.0-alpha.9")=="v0.2.0-alpha.11","Detectar Alpha más reciente por número y activos")
	check(U.available(releases,"v0.2.0-alpha.11")=="","No reinstalar ni bajar versión")
	check(U.number_of("v0.2.0-alpha.12;bad")==-1 and U.number_of("v0.2.0-alpha.")==-1,"Rechazar etiquetas no válidas")
	quit(1 if errors else 0)
