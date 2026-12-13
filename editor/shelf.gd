extends RefCounted
## Explicitly shared templates are single-resource NLS bundles under the user's profile.
const NLS=preload("res://editor/nls.gd")
const F=preload("res://editor/platforms.gd")
const PATH="user://templates/"

static func paths():
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(PATH)): return []
	var result=[]
	for filename in DirAccess.get_files_at(PATH):
		if filename.ends_with(".nls"): result.append(filename)
	return result

static func share(app,k):
	var doc=F.create("Plantilla")
	var e=app.db.data.assets[k].duplicate(true)
	doc.assets={k:e}
	var bundle=NLS.new()
	var base=ProjectSettings.globalize_path(PATH)
	if DirAccess.make_dir_recursive_absolute(base)!=OK: return false
	var file=e.label.validate_filename().left(60)+"-"+doc.id.left(8)+".nls"
	if not bundle.pack(base.path_join(file),doc,app.db.root):
		app.message(bundle.error)
		return false
	app.message("Plantilla disponible en Personajes de otros proyectos 2D")
	return true

static func include(app,filename):
	if not filename in paths(): return false
	var bundle=NLS.new()
	var doc=bundle.get_project(PATH+filename)
	if not doc or doc.mode!="2D" or doc.assets.size()!=1: return false
	var entry=doc.assets.values()[0]
	var copy=app.db.data.duplicate(true)
	var file=app.db.ingest(bundle.root.path_join("resources/"+entry.file),"png")
	if not file: return false
	entry.file=file
	var key="template_"+doc.id
	copy.assets[key]=entry
	app.commit(copy,"Plantilla incorporada · "+entry.label)
	app.filter.text=entry.label
	app.fill_palette(entry.label)
	return true
