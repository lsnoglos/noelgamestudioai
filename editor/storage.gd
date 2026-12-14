extends RefCounted
const Model=preload("res://runtime/model.gd")
const NLS=preload("res://editor/nls.gd")
var data:Dictionary
var path=""
var root=""
var undo_stack=[]
var redo_stack=[]
var dirty=false
var error=""
var revision=0

func adopt(value:Dictionary,location=""):
	data=value
	if not data.has("created"): data.created=Time.get_datetime_string_from_system(true)
	if not data.has("mode"): data.mode="3D"
	if not data.has("author"): data.author=""
	root=location.get_base_dir() if location else ""
	path=location
	undo_stack.clear()
	redo_stack.clear()
	dirty=location.is_empty()
	revision+=1

func open(filename:String) -> bool:
	var source=FileAccess.open(filename,FileAccess.READ)
	if source and source.get_length()>4 and source.get_32()==0x04034b50:
		source.close()
		var nls=NLS.new()
		var doc=nls.get_project(filename)
		error=nls.error
		if not doc: return false
		adopt(doc,filename)
		root=nls.root
		if filename.ends_with(".nls"): NLS.remember(filename,nls.meta)
		return true
	if not source or source.get_length()>67108864 or filename.ends_with(".nls"):
		error="No se puede abrir o supera 64 MB"
		return false
	source.close()
	var d=Model.read(filename)
	error=Model.check(d)
	if not error.is_empty(): return false
	adopt(d,filename)
	return true

func apply(next:Dictionary,note:String) -> bool:
	error=Model.check(next)
	if error: return false
	undo_stack.append(data)
	if undo_stack.size()>40: undo_stack.pop_front()
	redo_stack.clear()
	data=next
	data.history.append({"time":Time.get_datetime_string_from_system(true),"change":note})
	if data.history.size()>100: data.history.pop_front()
	dirty=true
	revision+=1
	return true

func travel(undo:bool):
	var src=undo_stack if undo else redo_stack
	var dst=redo_stack if undo else undo_stack
	if src.is_empty(): return
	dst.append(data)
	data=src.pop_back()
	dirty=true
	revision+=1

static func atomic(filename:String,value:Dictionary) -> bool:
	var p=ProjectSettings.globalize_path(filename)
	if DirAccess.make_dir_recursive_absolute(p.get_base_dir())!=OK: return false
	var temp=p+".tmp-"+Model.uid()
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if f==null: return false
	f.store_string(JSON.stringify(value,"",false,true))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or Model.check(Model.read(temp)):
		DirAccess.remove_absolute(temp)
		return false
	if FileAccess.file_exists(p):
		if DirAccess.copy_absolute(p,p+".bak")!=OK:
			DirAccess.remove_absolute(temp)
			return false
	return DirAccess.rename_absolute(temp,p)==OK

func save(filename:String,autosave=false) -> bool:
	error=Model.check(data)
	if error or filename.is_empty(): return false
	if filename.ends_with(".nls"):
		var p=ProjectSettings.globalize_path(filename)
		DirAccess.make_dir_recursive_absolute(p.get_base_dir())
		var temp=p+".tmp-"+Model.uid()
		var nls=NLS.new()
		if not nls.pack(temp,data,root):
			error=nls.error
			DirAccess.remove_absolute(temp)
			return false
		if (FileAccess.file_exists(p) and DirAccess.copy_absolute(p,p+".bak")!=OK) or DirAccess.rename_absolute(temp,p)!=OK:
			error="Error al reemplazar NLS"
			return false
		path=p
		dirty=false
		NLS.remember(path,nls.meta)
		return true
	var dest=filename.get_base_dir()
	if dest!=root:
		for entry in data.assets.values()+data.audio.values()+data.menu.get("pictures",{}).values()+data.graphics.get("maps",{}).values():
			if not entry.get("local",false): continue
			var src=root.path_join("resources/"+entry.file)
			var target=dest.path_join("resources/"+entry.file)
			if FileAccess.file_exists(target) and FileAccess.get_sha256(target)==entry.sha256: continue
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(target))!=OK:
				error="No se pudo copiar "+entry.file
				return false
	if not atomic(filename,data):
		error="No se pudo escribir el proyecto"
		return false
	if not autosave:
		path=filename
		root=dest
		dirty=false
	return true

func recover_path() -> String:
	return ProjectSettings.globalize_path("user://work/"+data.id+"/recovery.auto")

func ingest(source:String,ext:String) -> String:
	if root.is_empty(): root=ProjectSettings.globalize_path("user://work/"+data.id)
	var file=FileAccess.get_sha256(source)+"."+ext
	if not Model.safe_file(file): return ""
	var dest=ProjectSettings.globalize_path(root.path_join("resources/"+file))
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	if not FileAccess.file_exists(dest) and DirAccess.copy_absolute(ProjectSettings.globalize_path(source),dest)!=OK: return ""
	return file
