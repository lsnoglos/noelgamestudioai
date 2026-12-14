extends RefCounted
const Q=preload("res://runtime/quality.gd")
const C=preload("res://runtime/capsules.gd")
const M=preload("res://runtime/model.gd")
const UI=preload("res://editor/ui.gd")
var app
var channel="albedo_map"
const LABELS={"shadows":"Sombras dinámicas","ssr":"SSR · Forward+","ssao":"Oclusión ambiental · Forward+","gi":"Iluminación SDFGI · Forward+","glow":"Resplandor HDR","advanced":"Preferir Forward+ / Mobile","exposure":"Exposición","contrast":"Contraste","saturation":"Saturación","density":"Partículas","distance":"Visibilidad (m)","relief":"Relieve","occlusion":"Oclusión","metallic":"Metal","roughness":"Rugosidad"}
const MAPS=["Albedo","Normales","Rugosidad","Metal","Oclusión"]

func change(k,v):
	var d=app.db.data.duplicate(true)
	var g=d.graphics
	if k=="profile": Q.profile(g,v)
	else:
		Q.profile(g,"Personalizado")
		g[k]=v
	app.commit(d,"Gráficos · "+str(v))

func material(k,v):
	var d=app.db.data.duplicate(true)
	var o=M.locate(d.levels[app.idx],app.selected)
	if not o or o.locked: return app.message("Selecciona un objeto desbloqueado")
	if not o.has("pbr"): o.pbr={}
	if k=="reset": o.erase("pbr")
	elif v==null: o.pbr.erase(k)
	else: o.pbr[k]=v
	app.commit(d,"Material · "+o.label)

func image(path):
	var file_handle=FileAccess.open(path,FileAccess.READ)
	var bytes=file_handle.get_buffer(file_handle.get_length()) if file_handle and file_handle.get_length()<=33554432 else PackedByteArray()
	if bytes.size()<24 or bytes.slice(16,20).hex_encode().hex_to_int()>4096 or bytes.slice(20,24).hex_encode().hex_to_int()>4096 or Image.new().load_png_from_buffer(bytes)!=OK: return app.message("Usa un mapa PNG de hasta 4096 × 4096 y 32 MiB")
	var file=app.db.ingest(path,"png")
	if not file: return app.message("Error al guardar la textura")
	var d=app.db.data.duplicate(true)
	var o=M.locate(d.levels[app.idx],app.selected)
	if not o or o.locked: return
	if not d.graphics.has("maps"): d.graphics.maps={}
	if not o.has("pbr"): o.pbr={}
	var sha=file.get_basename()
	if not sha in d.graphics.maps: d.graphics.maps[sha]={"file":file,"sha256":sha,"local":true,"label":path.get_file(),"license":"Sin confirmar","author":d.author}
	o.pbr[channel]=sha
	app.commit(d,"Mapa · "+path.get_file())

func draw(p):
	app=p.app
	var g=p.d.graphics
	p.section("Noel Graphics Studio")
	UI.choice(p.body,Q.OPTIONS,g.get("profile","Personalizado"),func(v):change("profile",v))
	var method=RenderingServer.get_current_rendering_method()
	p.text("Vista · "+method+"\nWindows · "+Q.renderer(p.d,"Windows")+"\nAndroid · "+Q.renderer(p.d,"Android")+"\nWeb · Compatibility")
	p.text("El motor se selecciona al exportar. La vista actual usa el cielo reflejado cuando no hay SSR.")
	p.section("Cielo y color")
	UI.choice(p.body,Q.SKIES,g.get("sky","Automático"),func(v):change("sky",v))
	UI.choice(p.body,Q.TONES,g.get("tone","Filmic"),func(v):change("tone",v))
	for key in ["light","wet","rain","water","fog","cycle","reflections"]:
		var spec=C.spec(key)
		var f=spec.params.value
		var row=UI.row(p.body)
		UI.stretch(UI.label(row,spec.name))
		var yes=C.find(p.a,key)>=0
		UI.action(row,"Quitar" if yes else "+ Activar",func():
			p.capsules.app=app
			p.capsules.apply("remove" if yes else "install",key))
		if yes:
			UI.number(p.body,f.name,C.read(p.a,key),f.minimum,f.maximum,f.step,func(v):
				p.capsules.app=app
				p.capsules.apply("configure",key,v))
	p.section("Calidad")
	for k in Q.FLAGS: UI.check(p.body,LABELS[k],g.get(k,false),func(v):change(k,v))
	for k in Q.LIMITS: UI.number(p.body,LABELS[k],g.get(k,1),Q.LIMITS[k][0],Q.LIMITS[k][1],1 if k=="distance" else .05,func(v):change(k,v))
	p.section("Superficies PBR")
	if not p.o: return p.text("Selecciona una instancia y abre Gráficos para editar sus mapas.")
	p.text(p.o.label+" · Los canales sin cambios conservan el GLB original.")
	var values=p.o.get("pbr",{})
	for k in Q.CUSTOM:
		UI.number(p.body,LABELS[k],values.get(k,.5),Q.CUSTOM[k][0],Q.CUSTOM[k][1],.05,func(v):material(k,v))
	UI.choice(p.body,MAPS,MAPS[Q.MAPS.find(channel)],func(v):
		channel=Q.MAPS[MAPS.find(v)]
		p.draw())
	p.button("Importar textura PNG",func():app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.png ; PNG"],image))
	if values.has(channel):
		var hash=values[channel]
		var item=g.maps[hash]
		p.text(item.label+" · Licencia para exportar")
		UI.field(p.body,item.license,func(v):
			var d=app.db.data.duplicate(true)
			d.graphics.maps[hash].license=v
			app.commit(d,"Licencia de textura"))
		p.button("Restaurar este mapa",material.bind(channel,null))
	p.button("Quitar ajustes PBR",material.bind("reset",null))
