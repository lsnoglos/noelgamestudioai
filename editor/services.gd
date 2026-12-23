extends Node
const Studio=preload("res://editor/model_studio.gd")
var foundry=preload("res://editor/asset_bank.gd").new()
var recipe={}
var model_source=""
var render_revision=-1
var render_project=""
const Model=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const Sound=preload("res://runtime/audio.gd")
const Inference=preload("res://ai/inference.gd")
const Build=preload("res://exporters/build.gd")
var app
var ai=Inference.new()
var hardware=preload("res://editor/hardware.gd").new()
var models=Model.read("res://ai/models.json")
var remote=Model.read("res://providers/kaykit.json")
var cuda=false
var selected_model=models.keys()[0]
var request:HTTPRequest
const Download=preload("res://ai/download.gd")
var offset=0
var target=""
var info=""
var agent_log=""
var prompt=""
var proposal={}
var area_only=false
var revision=-1
var level=-1
var worker:Thread
var build
var job=""
var pid=-1
var lab_output=""
var audio
var config=ConfigFile.new()
var base=OS.get_executable_path().get_base_dir().path_join("tools")
var model_dir=ProjectSettings.globalize_path("user://models")
var model_path=""
var python=""
var lab_script=""
var progress
var download_info={}
var download_done:Callable
var provider_enabled=true
var output=""
var package="org.noel.bosque"
var version="1.0"
var platform="Windows"
var lab_resolution=96
var lab_source=""

func _ready():
	config.load("user://settings.cfg")
	model_dir=config.get_value("ai","directory",model_dir)
	model_path=config.get_value("ai","model","")
	selected_model=config.get_value("ai","choice",selected_model)
	if not models.has(selected_model): selected_model=models.keys()[0]
	provider_enabled=config.get_value("resources","online",true)
	if not config.has_section_key("ai","options"): ai.config.gpu=hardware.recommended(hardware.sample())
	ai.config.merge(config.get_value("ai","options",{}),true)
	cuda=config.get_value("ai","cuda",false) and cuda_available()
	select_engine()
	python=base.path_join("lab/venv/Scripts/python.exe")
	lab_script=base.path_join("lab/noel_worker.py")
	add_child(ai)
	ai.status.connect(func(msg): agent_log=msg)
	ai.delta.connect(func(txt): agent_log=txt)
	ai.proposal.connect(review)
	request=HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(download_complete)
	request.use_threads=true
	request.max_redirects=8
	request.timeout=1800
	for pair in ["models","kaykit"]:
		var path="user://"+pair+".json"
		if FileAccess.file_exists(path):
			var custom=Model.read(path)
			for key in custom:
				var e=custom[key]
				if not e is Dictionary or not e.get("url","").begins_with("https://") or not e.get("file","").is_valid_filename() or e.get("sha256","").length()!=64: continue
				if pair=="models" and e.file.ends_with(".gguf") and e.has_all(["bytes","arch","license","label"]): models[key]=e
				if pair=="kaykit" and e.file.ends_with(".glb") and e.has_all(["label","author","tags","license","role"]): remote[key]=e

func cuda_available():
	return OS.get_name()=="Windows" and FileAccess.file_exists(base.path_join("llama-cuda/llama-server.exe")) and hardware.sample().get("cuda",0)>=12000

func select_engine():
	var use_cuda=cuda and ai.config.gpu>0 and cuda_available()
	ai.executable=base.path_join("llama-cuda/llama-server.exe" if use_cuda else "llama/llama-server.exe")

func settings():
	select_engine()
	config.set_value("ai","cuda",cuda)
	config.set_value("ai","directory",model_dir)
	config.set_value("ai","model",model_path)
	config.set_value("ai","choice",selected_model)
	config.set_value("ai","options",ai.config)
	config.set_value("resources","online",provider_enabled)
	config.save("user://settings.cfg")

func report(msg):
	if app.page=="Asistente IA" and ai.pid<0 and not proposal: agent_log=""
	info=msg
	app.message(msg)

func import_glb(path:String,meta={}):
	if app.game: return
	if path.get_extension().to_lower()=="gltf":
		var converter=preload("res://editor/gltf_import.gd").new()
		var file=converter.convert(path)
		if not file: return report(converter.error)
		import_glb(file,{"label":path.get_file().get_basename(),"original":path.get_file()})
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		return
	var bank=Library.new()
	var obj=bank.decode(path)
	if not obj: return report(bank.error)
	obj.free()
	var name=app.db.ingest(path,"glb")
	if not name: return report("Error al copiar el modelo")
	var d=app.db.data.duplicate(true)
	var key="glb_"+name.left(12)
	for k in d.assets:
		if d.assets[k].get("sha256")==name.get_basename():
			report("Ya está en la biblioteca · "+d.assets[k].label)
			return
	var entry={"file":name,"original":path.get_file(),"label":path.get_file().get_basename(),"role":"adorno","local":true,"author":"","source":"local","license":"Sin confirmar","sha256":name.get_basename(),"date":Time.get_date_string_from_system()}
	entry.merge(bank.metadata,true)
	for k in ["label","role","license","author","source","tags","original","recipe","version","boxes","ambient_clip"]:
		if meta.has(k): entry[k]=meta[k]
	d.assets[key]=entry
	if entry.has("recipe"):
		if d.has("racing") and entry.recipe.kind in ["Clásico","Deportivo"]: d.racing.traffic.append(key)
		if model_source:
			d.memory.append({"request":model_source.left(400),"actions":["model.generate"]})
			if d.memory.size()>40: d.memory.pop_front()
	app.panel.asset_key=key
	app.commit(d,"Importación GLB · "+entry.label,false)
	app.filter.text=""
	app.fill_palette()
	report("%s · %d caras · %d animaciones"%[entry.label,entry.faces,entry.animations.size()])
	app.navigate("Recursos 3D")

func import_sound(path,key):
	var ext=path.get_extension().to_lower()
	if ext not in ["mp3","ogg","wav"] or not Sound.load_file(path): return report("No se pudo decodificar el audio")
	var f=app.db.ingest(path,ext)
	if not f: return report("Error al copiar el sonido")
	var d=app.db.data.duplicate(true)
	d.audio[key]={"file":f,"local":true,"label":path.get_file(),"license":"Sin confirmar","sha256":f.get_basename()}
	app.commit(d,"Sonido asignado · "+key,false)

func listen(k):
	if is_instance_valid(audio):
		audio.queue_free()
		audio=null
		if k=="": return
	if k=="" : return
	audio=Sound.new()
	audio.project=app.db.data
	audio.folder=app.db.root
	add_child(audio)
	audio.play(k)

func choose_model(path):
	if Inference.architecture(path) not in ["qwen2","qwen3","llama","gemma2","mistral3"]: return report("Formato GGUF no compatible")
	model_path=path
	settings()
	report("Modelo local · "+path.get_file())
	app.panel.draw()

func choose_catalog(k):
	selected_model=k
	model_path=""
	var path=model_dir.path_join(models[k].file)
	if FileAccess.file_exists(path): choose_model(path)
	else:
		settings()
		app.panel.draw()

func download(entry,folder,done):
	if target: return report("Hay una descarga en curso")
	if not entry.url.begins_with("https://") or not entry.file.is_valid_filename() or entry.sha256.length()!=64: return report("Origen o hash inválido")
	DirAccess.make_dir_recursive_absolute(folder)
	target=folder.path_join(entry.file)
	download_info=entry
	download_done=done
	if FileAccess.file_exists(target) and FileAccess.get_sha256(target)==entry.sha256:
		target=""
		done.call(folder.path_join(entry.file))
		return
	var headers=PackedStringArray(["Accept-Encoding: identity"])
	offset=Download.length(target+".part")
	var limit=int(entry.get("bytes",134217728))
	if offset>=limit: offset=0
	if offset>0: headers.append("Range: bytes="+str(offset)+"-")
	request.download_file=target+(".chunk" if offset>0 else ".part")
	request.body_size_limit=limit if limit<2147483647 else -1
	if request.request(entry.url,headers)!=OK:
		target=""
		return report("No se pudo iniciar la descarga")
	report("Descargando "+entry.label)

func download_complete(result,code,headers,_body):
	var dest=target
	target=""
	if not dest: return
	if result!=HTTPRequest.RESULT_SUCCESS or code not in [200,206]:
		return report("Descarga interrumpida · HTTP %d · error %d. Pulsa descargar para reintentar."%[code,result])
	if offset and not Download.combine(dest+".part",dest+".chunk",offset,code,headers): return report("No se pudo reanudar. Comprueba el origen y el espacio libre.")
	if FileAccess.get_sha256(dest+".part")!=download_info.sha256:
		DirAccess.remove_absolute(dest+".part")
		return report("El SHA-256 no coincide")
	if DirAccess.rename_absolute(dest+".part",dest)!=OK: return report("Error al guardar")
	download_done.call(dest)

func add_url(url,checksum):
	var name=Download.validate_model(url,checksum)
	if not name: return report("Se requiere URL pública HTTPS de un GGUF único y SHA-256")
	var entry={"label":name.get_basename(),"file":name,"url":url,"sha256":checksum.to_lower(),"bytes":17179869184}
	download(entry,model_dir,choose_model)

func remove_model():
	var dest=model_dir.path_join(models[selected_model].file)
	if ai.pid>0 or target: return report("Libera el modelo antes de eliminarlo")
	if not FileAccess.file_exists(dest): return report("Modelo sin descargar")
	if FileAccess.get_sha256(dest)!=models[selected_model].sha256: return report("Archivo distinto al del catálogo. Se conserva.")
	if OS.move_to_trash(dest)!=OK: return report("No se pudo enviar a la papelera")
	if model_path==dest: model_path=""
	settings()
	app.panel.draw()
	report("Modelo enviado a la papelera")

func ask(text,only_area=false):
	if pid>0 or app.game or worker or target or ai.pid>0: return report("Termina la otra operación antes de generar")
	if not only_area and not app.flat:
		var design=preload("res://runtime/arsenal.gd").exact(text)
		if design:
			revision=app.db.revision
			level=app.idx
			area_only=false
			prompt=text
			proposal={}
			ai.usage={}
			review({"ops":[{"tool":"model.generate","recipe":design}]})
			return
	if not model_path: return report("Descarga o selecciona un GGUF")
	if ai.config.gpu>0:
		var mem=hardware.sample()
		if mem.get("nv_total",0)>0 and mem.nv_free<1073741824: return report("Menos de 1 GiB de VRAM libre. Elige CPU o libera memoria.")
	if not text.strip_edges(): return
	revision=app.db.revision
	level=app.idx
	area_only=only_area
	prompt=text
	proposal={}
	ai.model=model_path
	app.tools.root=app.db.root
	app.tools.area_scope=level if area_only else -1
	ai.ask(prompt,app.tools,app.db.data,app.idx,app.selected)
	app.tools.area_scope=-1

func review(value):
	if foundry.stage=="design":
		foundry.design_ready(self,value)
		return
	if revision!=app.db.revision or level!=app.idx:
		agent_log="El proyecto cambió. Genera una propuesta nueva."
		return
	var next={}
	if area_only:
		next=app.tools.plan_area(app.db.data,level,value)
	elif not app.flat and is_model(value):
		if Studio.matches_request(value.ops[0].get("recipe"),prompt): next={"valid":true}
		else:
			var recipe_value=value.ops[0].get("recipe",{})
			agent_log="No se generó ningún objeto: "+str(recipe_value.get("label","Geometría o parámetros no admitidos")).left(200) if recipe_value is Dictionary and recipe_value.get("kind")=="No compatible" else "Parámetros de modelo no admitidos; ajusta la descripción o reduce las piezas."
			proposal={}
			if app.page=="Asistente IA": app.panel.draw()
			return
	else: next=app.tools.plan(app.db.data,level,value)
	if not next:
		agent_log="Rechazado · "+app.tools.error
		return
	proposal=value
	agent_log="Revisar antes de aplicar\n"+JSON.stringify(value.ops,"  ")
	if ai.usage: agent_log+="\nTokens · %d de entrada y %d de salida"%[ai.usage.get("prompt_tokens",0),ai.usage.get("completion_tokens",0)]
	if app.page=="Asistente IA" or (area_only and app.page=="Mundos"): app.panel.draw()

func accept():
	if not proposal or app.game or app.idx!=level or app.db.revision!=revision: return report("Propuesta caducada")
	if not area_only and not app.flat and is_model(proposal):
		generate_model(proposal.ops[0].recipe,prompt)
		proposal={}
		return
	var d=app.tools.plan_area(app.db.data,level,proposal) if area_only else app.tools.plan(app.db.data,level,proposal)
	if not d: return report(app.tools.error)
	d.memory.append({"request":prompt.left(400),"actions":proposal.ops.map(func(o): return o.tool)})
	if d.memory.size()>40: d.memory.pop_front()
	proposal={}
	agent_log="Aplicado. Puedes deshacer el cambio."
	app.commit(d,"Plan local · "+prompt.left(70))

func is_model(value):
	var ops=value.get("ops")
	return ops is Array and ops.size()==1 and ops[0] is Dictionary and ops[0].get("tool")=="model.generate"

func generate_model(params,source=""):
	if pid>0 or ai.pid>0 or app.game or worker: return report("Termina el proceso anterior")
	if app.flat or not Studio.valid(params): return report("Receta no válida")
	var program=Studio.binary(self)
	var script=base.path_join("noel_model.py") if OS.get_name()=="Windows" else ProjectSettings.globalize_path("res://scripts/noel_model.py")
	if not FileAccess.file_exists(program) or not FileAccess.file_exists(script): return report("Instala Blender desde Modelos 3D")
	var name=ProjectSettings.globalize_path("user://model-"+Model.uid())
	lab_output=name+".glb"
	var f=FileAccess.open(name+".json",FileAccess.WRITE)
	if not f: return report("Sin espacio para la receta")
	recipe=params.duplicate(true)
	model_source=source
	render_revision=app.db.revision
	render_project=app.db.data.id
	f.store_string(JSON.stringify(recipe))
	f.close()
	job="GLB"
	pid=OS.create_process(program,["--background","--factory-startup","--disable-autoexec","--python-exit-code","1","--python",script,"--",name+".json",lab_output])
	report("Generando "+recipe.kind+" en Blender…" if pid>0 else "No se pudo iniciar Blender")
	if pid<=0: clear_model()

func clear_model():
	for ext in ["glb","json"]:
		var path=lab_output.get_basename()+"."+ext
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

func reconstruct(path):
	if app.game or pid>0 or ai.pid>0: return report("Libera el motor activo")
	if not FileAccess.file_exists(python) or not FileAccess.file_exists(lab_script): return report("Instala el laboratorio local en Configuración")
	lab_output=ProjectSettings.globalize_path("user://reconstruccion-"+Model.uid()+".glb")
	lab_source=path.get_file()
	pid=OS.create_process(python,[lab_script,path,lab_output,str(lab_resolution)])
	job="TripoSR"
	report("Reconstruyendo "+lab_source if pid>0 else "Error de arranque")

func install(k):
	if pid>0 or ai.pid>0: return report("Termina el proceso anterior")
	var setup=base.path_join("install.py")
	if not FileAccess.file_exists(setup): return report("Usa el paquete Windows para instalar componentes")
	var uv=base.path_join("uv.exe")
	pid=OS.create_process(uv,["run","--no-config","--no-project","--managed-python","--python","3.12.10",setup,k])
	job=k
	report("Instalando "+k if pid>0 else "No se pudo iniciar el instalador")

func export_game(folder):
	if worker or app.game: return report("Hay una operación activa")
	output=""
	build=Build.new()
	worker=Thread.new()
	var fn=build.build.bind(app.db.data.duplicate(true),app.db.root,platform,folder,package,version)
	worker.start(fn)
	report("Preparando "+platform)

func cancel():
	foundry.stop()
	if worker: build.cancel()
	if target:
		request.cancel_request()
		target=""
	if ai.pid>0: ai.stop()
	if pid>0:
		OS.kill(pid)
		pid=-1
		if job=="GLB": clear_model()
	proposal={}
	agent_log=""
	report("Operación cancelada")

func _process(_dt):
	if worker and not worker.is_alive():
		var ok=worker.wait_to_finish()
		worker=null
		if ok: output=build.result
		report("Generado · "+output if ok else build.error+"\n"+"\n".join(build.log).right(600))
		if app.page=="Exportar": app.panel.draw()
	if pid>0 and not OS.is_process_running(pid):
		var code=OS.get_process_exit_code(pid)
		pid=-1
		if job=="AssetStudio": foundry.completed(self,code)
		elif job=="GLB":
			if render_revision!=app.db.revision or render_project!=app.db.data.id or app.game: report("El proyecto cambió. Repite la generación.")
			elif code==0 and FileAccess.file_exists(lab_output): import_glb(lab_output,Studio.meta(recipe))
			else: report("Blender no generó el GLB · "+str(code))
			clear_model()
		elif job=="TripoSR":
			if code==0 and FileAccess.file_exists(lab_output): import_glb(lab_output,{"label":"3D · "+lab_source,"source":"TripoSR"})
			else:
				var err=lab_output.get_basename()+".error"
				report("Fallo de reconstrucción · "+(FileAccess.get_file_as_string(err).right(240) if FileAccess.file_exists(err) else str(code)))
		else: report("Instalación terminada" if code==0 else "Falló "+job+" · revisa tools/install.log")
		if job=="Blender" and app.page=="Modelos 3D": app.panel.draw()
	foundry.tick(self)
	if is_instance_valid(progress):
		var text=info
		if target: text="Descargando · %.1f MB"%((offset+request.get_downloaded_bytes())/1048576.0)
		if (app.page=="Asistente IA" or (area_only and app.page=="Mundos")) and agent_log: text=agent_log
		if worker: text="Compilando "+platform+"…"
		progress.text=text.right(900)

func _exit_tree():
	cancel()
	if worker: worker.wait_to_finish()
