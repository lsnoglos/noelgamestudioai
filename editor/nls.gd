extends RefCounted
## NLS v1. Extract only content-addressed media, never filenames supplied by a ZIP.
const Model=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const MAX=536870912
const INDEX="user://recent.json"
var error=""
var root=""
var meta={}

static func digest(buf):
	var h=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(buf)
	return h.finish().hex_encode()

func fail(reason):
	error=reason
	return {}

static func remember(path,info):
	var list=Model.read(INDEX).get("items",[]).filter(func(x):return x.path!=path)
	var item=info.duplicate()
	item.erase("inventory")
	item.path=path
	list.push_front(item)
	var f=FileAccess.open(INDEX,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"items":list.slice(0,40)}))

func put(z,path,buf):
	return z.start_file(path)==OK and z.write_file(buf)==OK and z.close_file()==OK

func pack(path,data,folder):
	var now=Time.get_datetime_string_from_system(true)
	var payload=JSON.stringify(data,"",false,true).to_utf8_buffer()
	meta={"type":"Noel Game Studio Project","format":1,"app":"0.2","id":data.id,"name":data.name,"author":data.get("author",""),"mode":data.get("mode","3D"),"created":data.get("created",now),"modified":now,"description":data.description,"dependencies":["Noel Runtime 0.2"],"inventory":{},"project_sha256":digest(payload)}
	var z=ZIPPacker.new()
	error="Error al empaquetar NLS"
	if z.open(path)!=OK: return false
	if not put(z,"project.json",payload): return false
	for e in data.assets.values()+data.audio.values()+data.menu.get("pictures",{}).values()+data.graphics.get("maps",{}).values():
		var file=e.sha256+"."+e.file.get_extension()
		if meta.inventory.has(file): continue
		var src=Library.resolve(e,folder)
		var media=FileAccess.get_file_as_bytes(src)
		if media.is_empty() or digest(media)!=e.sha256:
			error="Falta el recurso o cambió su contenido · "+e.file
			return false
		if not put(z,"resources/"+file,media): return false
		meta.inventory[file]={"bytes":media.size(),"license":e.license,"sha256":e.sha256}
	if not put(z,"manifest.json",JSON.stringify(meta).to_utf8_buffer()) or z.close()!=OK: return false
	var verify=get_project(path,false)
	return not verify.is_empty()

# Strict single-disk ZIP32, no comments, encryption or links. Bound allocation before ZIPReader.
func directory(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<22 or f.get_length()>MAX: return {}
	var end=f.get_length()-22
	f.seek(end)
	if f.get_32()!=0x06054b50 or f.get_32()!=0: return {}
	var count=f.get_16()
	if count<2 or count>5100 or count!=f.get_16(): return {}
	var length=f.get_32()
	var pos=f.get_32()
	if pos+length!=end or f.get_16()!=0: return {}
	var flat=0
	var sizes={}
	for i in count:
		if pos+46>end: return {}
		f.seek(pos)
		var b=f.get_buffer(46)
		if b.decode_u32(0)!=0x02014b50 or b.decode_u16(8)&1 or not b.decode_u16(10) in [0,8]: return {}
		if (b.decode_u32(38)>>28)==10: return {}
		var n=b.decode_u16(28)
		if n<1 or n>128: return {}
		var name=f.get_buffer(n).get_string_from_ascii()
		var size=b.decode_u32(24)
		var ptr=b.decode_u32(42)
		if ptr+30+n+b.decode_u32(20)>end-length or (size==0 and name!="resources/") or sizes.has(name): return {}
		if name=="resources/" and size==0: pass
		elif name in ["project.json","manifest.json"]:
			if size>16777216: return {}
		elif not name.begins_with("resources/") or name.get_base_dir()!="resources" or not Model.safe_file(name.get_file()) or size>134217728: return {}
		flat+=size
		if flat>MAX: return {}
		sizes[name]=size
		pos+=46+n+b.decode_u16(30)+b.decode_u16(32)
		f.seek(ptr)
		if f.get_32()!=0x04034b50: return {}
		f.seek(ptr+26)
		if f.get_16()!=n: return {}
		f.get_16()
		if f.get_buffer(n).get_string_from_ascii()!=name: return {}
	return sizes if pos==end and sizes.has_all(["project.json","manifest.json"]) else {}

func get_project(path,extract=true):
	var files=directory(path)
	var z=ZIPReader.new()
	if not files or z.open(path)!=OK or z.get_files().size()!=files.size(): return fail("Contenedor NLS inválido o demasiado grande")
	meta={}
	var header=JSON.parse_string(z.read_file("manifest.json").get_string_from_utf8())
	var payload=z.read_file("project.json")
	if not header is Dictionary or header.get("type")!="Noel Game Studio Project" or header.get("format")!=1 or header.get("project_sha256")!=digest(payload) or not header.get("inventory") is Dictionary: return fail("Manifiesto o integridad NLS incorrectos")
	var d=JSON.parse_string(payload.get_string_from_utf8())
	if not d is Dictionary: return fail("Proyecto inválido")
	error=Model.check(d)
	if error: return {}
	if not header.get("created") is String or not header.get("modified") is String: return fail("Fechas NLS inválidas")
	if d.id!=header.get("id") or d.get("mode","3D")!=header.get("mode") or d.name!=header.get("name"): return fail("Identidad NLS incorrecta")
	root=ProjectSettings.globalize_path("user://work/"+d.id)
	if extract and DirAccess.make_dir_recursive_absolute(root+"/resources")!=OK: return fail("No se puede crear el espacio de trabajo")
	var used={}
	for e in d.assets.values()+d.audio.values()+d.menu.get("pictures",{}).values()+d.graphics.get("maps",{}).values():
		var file=e.sha256+"."+e.file.get_extension()
		var key="resources/"+file
		var row=header.inventory.get(file)
		if not files.has(key) or not row is Dictionary or row.get("sha256")!=e.sha256 or files[key]!=row.get("bytes"): return fail("Inventario incompleto")
		if not used.has(file):
			var buf=z.read_file(key)
			if buf.size()!=files[key] or digest(buf)!=e.sha256: return fail("Contenido alterado · "+file)
			if extract and (not FileAccess.file_exists(root+"/"+key) or FileAccess.get_sha256(root+"/"+key)!=e.sha256):
				var out=FileAccess.open(root+"/"+key,FileAccess.WRITE)
				if not out or not out.store_buffer(buf): return fail("Fallo al extraer "+file)
				out.close()
			used[file]=true
		if extract:
			e.local=true
			e.file=file
	z.close()
	if used.size()+2+int(files.has("resources/"))!=files.size() or used.size()!=header.inventory.size(): return fail("Archivos inesperados")
	meta=header
	return d
