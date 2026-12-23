extends RefCounted
# Local-only version store. NLS contains only the approved GLB and portable metadata.
const Plan=preload("res://editor/asset_plan.gd")
const Studio=preload("res://editor/model_studio.gd")
const Lib=preload("res://runtime/library.gd")
const Model=preload("res://runtime/model.gd")
const VERSION="nas-1.1"
const ROLES={"zombie":"enemigo","colonial":"edificio","cathedral":"edificio","wreck":"sólido","tree":"árbol","tank":"sólido","stretcher":"sólido"}
var root=ProjectSettings.globalize_path("user://asset_studio/versions")
var queue=[]
var active={}
var last=""
var notice="Biblioteca local"
var percent=0
var started=0
var stage=""
var planner=Plan.new()
var repair=0
var failure=""
var status_tick=0
var sequence=0

static func write_json(file,data):
	var f=FileAccess.open(file,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(data,"  ",true,true))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok

static func folder_entries(location,query="",limit=100):
	var rows=[]
	if not DirAccess.dir_exists_absolute(location): return rows
	var names=DirAccess.get_directories_at(location)
	names.sort()
	names.reverse()
	for id in names:
		if not id.is_valid_filename(): continue
		var path=location.path_join(id)
		var record=Model.read(path.path_join("index.json"))
		if not record.has_all(["label","key","tags","kind","versions","meta"]): continue
		var weight=Plan.score(query,str(record.label)+" "+str(record.tags))
		if query.strip_edges()!="" and weight==0: continue
		rows.append({"dir":path,"record":record,"score":weight})
	rows.sort_custom(func(a,b):return a.score>b.score if a.score!=b.score else a.dir>b.dir)
	return rows.slice(0,limit)

func enqueue(prompt,kind,style,quality,refs=[],options={}):
	if queue.size()>=12 or refs.size()>5 or quality not in [0,1,2] or style not in ["natural","cobre","nocturno"]:
		notice="Máximo 12 trabajos y 5 referencias."
		return false
	var label=prompt.strip_edges().left(400)
	if not label: notice="Escribe qué deseas construir."; return false
	if kind=="auto":
		kind=Plan.identify(label)
		if not kind:
			var design=Studio.Arsenal.exact("Genera con Blender "+label)
			if design: kind="recipe"; options={"recipe":design}
			else:
				for type in Studio.TYPES:
					if Plan.clean(label)==Plan.clean(type):
						kind="recipe"
						options={"recipe":Studio.DEFAULT.duplicate()}
						options.recipe.kind=type
						options.recipe.color=Studio.COLORS[Studio.TYPES.find(type)]
						break
		if not kind: kind="photo" if refs else "custom"
	if not kind=="custom" and options.has("plan"): return false
	if kind=="recipe" and not Studio.valid(options.get("recipe")): return false
	if kind=="photo" and refs.is_empty(): notice="Añade una fotografía."; return false
	if kind not in Plan.TAGS and not kind in ["custom","recipe","photo"]: return false
	var job={"prompt":label,"kind":kind,"style":style,"quality":quality,"version":VERSION,"refs":[]}
	for k in ["recipe","plan","replace","accent"]:
		if options.has(k): job[k]=options[k]
	if job.has("plan") and not Plan.valid(job.plan): notice="Diseño inválido"; return false
	if job.has("replace") and (not job.has("plan") or job.replace<0 or job.replace>=job.plan.parts.size()): return false
	for path in refs:
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()>16777216 or not path.get_extension().to_lower() in ["png","jpg","jpeg","webp"]:
			notice="Imagen no admitida o mayor de 16 MiB"
			return false
		job.refs.append({"extension":path.get_extension().to_lower(),"sha":FileAccess.get_sha256(path)})
	if kind=="custom" and (not job.has("plan") or job.has("replace")): job["planner"]="local"
	var key=JSON.stringify(job,"",true,true).sha256_text()
	for item in [active]+queue:
		if item.get("key")==key: notice="Ya está en cola"; return true
	for item in folder_entries(root,"",100000):
		if item.record.key==key and intact(item.dir,item.record):
			last=item.dir
			notice="Reutilizado de la biblioteca · sin generar"
			percent=100
			sequence+=1
			return true
	queue.append({"job":job,"key":key,"refs":refs.duplicate()})
	notice="En cola · "+label
	return true

static func intact(folder,record):
	for target in ["pc","android"]:
		var path=folder.path_join(target+".glb")
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=record.versions.get(target,{}).get("sha256",""): return false
	return true

func fail_job(msg):
	notice="Error · "+str(msg).left(320)
	failure=notice
	percent=0
	stage=""
	active={}
	sequence+=1

func stop():
	queue.clear()
	if active: fail_job("Trabajo cancelado. Se conservan las versiones verificadas.")

func start(s):
	if queue.is_empty() or s.worker or s.pid>0 or s.ai.pid>0 or s.app.game or s.target: return
	active=queue.pop_front()
	var job=active.job
	repair=0
	failure=""
	percent=1
	if not FileAccess.file_exists(Studio.binary(s)): return fail_job("Instala Blender en Modelos 3D")
	var folder=root.path_join(str(int(Time.get_unix_time_from_system()*1000))+"-"+Model.uid())
	if DirAccess.make_dir_recursive_absolute(folder)!=OK: return fail_job("Carpeta de biblioteca no disponible")
	active.dir=folder
	for i in active.refs.size():
		var target=folder.path_join("ref%d."%i+job.refs[i].extension)
		if DirAccess.copy_absolute(active.refs[i],target)!=OK or FileAccess.get_sha256(target)!=job.refs[i].sha: return fail_job("Referencia modificada o ausente")
	if job.kind in ["knight","zombie"]:
		var entry=Model.read("res://assets/kit.json")["knight" if job.kind=="knight" else "barbarian"]
		var path=Lib.resolve(entry,"")
		if FileAccess.get_sha256(path)!=entry.sha256: return fail_job("Origen KayKit sin verificar")
		var source=FileAccess.open(folder.path_join("source.glb"),FileAccess.WRITE)
		if not source: return fail_job("Sin espacio")
		source.store_buffer(FileAccess.get_file_as_bytes(path))
		source.close()
		if FileAccess.get_sha256(folder.path_join("source.glb"))!=entry.sha256: return fail_job("Copia incompleta")
		job.attribution=entry
	if job.kind=="custom" and (not job.has("plan") or job.has("replace")): return request_design(s)
	if job.kind=="photo":
		if not FileAccess.file_exists(s.python) or not FileAccess.file_exists(s.lab_script): return fail_job("Instala TripoSR en Laboratorio 3D")
		stage="photo"
		notice="TripoSR · primera foto"
		var resolution=[64,96,144][job.quality]
		var readings=s.hardware.sample()
		if readings.get("nv_total",0)>0 and readings.get("nv_free",0)<5242880000: resolution=64
		s.job="AssetStudio"
		started=Time.get_ticks_msec()
		s.pid=OS.create_process(s.python,[s.lab_script,folder.path_join("ref0."+job.refs[0].extension),folder.path_join("source.glb"),str(resolution)])
		if s.pid<=0: fail_job("No se pudo iniciar TripoSR")
		return
	launch(s)

func request_design(s):
	if not s.model_path: return fail_job("Este diseño libre requiere un GGUF en Asistente IA")
	planner=Plan.new()
	planner.parent_plan=active.job.get("plan",{})
	planner.part_index=active.job.get("replace",-1)
	stage="design"
	notice="Diseñando con GGUF local"
	started=Time.get_ticks_msec()
	s.ai.model=s.model_path
	s.select_engine()
	s.ai.ask(active.job.prompt+(" Corrige las medidas o el perfil anterior." if repair else ""),planner,s.app.db.data,s.app.idx,s.app.selected)

func design_ready(s,proposal):
	if stage!="design" or not active: return
	var proposed=proposal.get("asset_design")
	if not Plan.valid(proposed) or (planner.part_index>=0 and proposed.parts.size()!=1):
		if repair<1:
			repair+=1
			request_design(s)
		else: fail_job("El plan no superó la validación en dos intentos")
		return
	if planner.part_index>=0:
		active.job.plan.parts[planner.part_index]=proposed.parts[0]
		active.job.erase("replace")
	else: active.job.plan=proposed
	launch(s)

func launch(s):
	if not write_json(active.dir.path_join("job.json"),active.job): return fail_job("Sin espacio para receta")
	var script=s.base.path_join("noel_assets.py") if OS.get_name()=="Windows" else ProjectSettings.globalize_path("res://scripts/noel_assets.py")
	if not FileAccess.file_exists(script): return fail_job("Falta el generador de Asset Studio")
	notice="Iniciando Blender"
	s.job="AssetStudio"
	stage="blender"
	started=Time.get_ticks_msec()
	s.pid=OS.create_process(Studio.binary(s),["-b","--factory-startup","-t",str(clampi(OS.get_processor_count()-2,1,6)),"--disable-autoexec","--python-exit-code","1","--python",script,"--",active.dir])
	if s.pid<=0: fail_job("No se pudo iniciar Blender")

func tick(s):
	if not active:
		if not queue.is_empty(): start(s)
		return
	var now=Time.get_ticks_msec()
	if now-started>600000:
		s.cancel()
		notice="Se detuvo al alcanzar 10 minutos por fase"
		return
	if stage=="design":
		if s.ai.pid<=0: fail_job(s.agent_log)
		return
	if stage=="blender" and now-status_tick>=250:
		status_tick=now
		var info=Model.read(active.dir.path_join("progress.json"))
		if info: percent=info.percent; notice=info.label

func completed(s,code):
	if not active: return
	var folder=active.dir
	if code!=0:
		var error_path=folder.path_join("source.error" if stage=="photo" else "failure.txt")
		return fail_job(FileAccess.get_file_as_string(error_path).right(300) if FileAccess.file_exists(error_path) else "Proceso finalizado con código "+str(code))
	if stage=="photo": return launch(s)
	var job=active.job
	var report=Model.read(folder.path_join("report.json"))
	if not report.has_all(["pc","android","meters","views","center"]): return fail_job("Informe incompleto")
	var versions={}
	for target in ["pc","android"]:
		var path=folder.path_join(target+".glb")
		if FileAccess.get_sha256(path)!=report[target].sha256: return fail_job("Integridad incorrecta")
		var lib=Lib.new()
		var node=lib.decode(path)
		if not node: return fail_job(lib.error)
		node.free()
		versions[target]=report[target]
		versions[target].godot_clips=lib.metadata.animations
		if report[target].clips and not lib.metadata.animations: return fail_job("Se perdieron las animaciones")
	var entry=job.get("attribution",{})
	var label=job.get("plan",{}).get("label",job.prompt.left(72))
	var tags=" ".join(Plan.TAGS.get(job.kind,[]))+" "+job.prompt
	var meta={"label":label,"role":ROLES.get(job.kind,"adorno"),"tags":tags,"author":entry.get("author","Noel Asset Studio"),"source":entry.get("source","Noel Asset Studio"),"version":VERSION,"license":"Sin confirmar" if job.refs else "CC0-1.0"}
	if job.kind=="recipe":
		meta.merge(Studio.meta(job.recipe),true)
		if job.refs: meta.license="Sin confirmar"
	elif meta.role in ["edificio","sólido","árbol"]: meta.boxes=[report.center+report.meters]
	var record={"key":active.key,"label":label,"tags":tags,"kind":job.kind,"versions":versions,"meta":meta,"meters":report.meters}
	if not write_json(folder.path_join("index.tmp"),record) or DirAccess.rename_absolute(folder.path_join("index.tmp"),folder.path_join("index.json"))!=OK: return fail_job("No se pudo guardar el índice")
	last=folder
	active={}
	stage=""
	sequence+=1
	percent=100
	notice="Verificado · "+label
