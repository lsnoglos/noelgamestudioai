extends RefCounted
## Repack a glTF 2.0 document without asking an external DCC to convert it.
## Restrict sidecars to a single selected directory. Reject external network URLs.
const MAX=134217728
var error=""
var folder=""
var packed=PackedByteArray()

func fail(message):
	error=message
	return ""

func source(uri):
	if not uri is String: return PackedByteArray()
	if uri.begins_with("data:") and uri.contains(";base64,"):
		return Marshalls.base64_to_raw(uri.get_slice(",",1))
	var file=uri.uri_decode()
	if not file.is_valid_filename() or not file.get_extension().to_lower() in ["bin","png","jpg","jpeg","webp"]: return PackedByteArray()
	var path=folder.path_join(file)
	var dir=DirAccess.open(folder)
	if not dir or dir.is_link(file): return PackedByteArray()
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>MAX-packed.size(): return PackedByteArray()
	return f.get_buffer(f.get_length())

func align_data():
	while packed.size()%4: packed.append(0)

func convert(path):
	packed.clear()
	folder=path.get_base_dir()
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>MAX: return fail("glTF inaccesible o demasiado grande")
	var doc=JSON.new()
	if doc.parse(f.get_as_text())!=OK or not doc.data is Dictionary: return fail("glTF ilegible")
	var d=doc.data
	if not d.get("buffers") is Array or not d.get("bufferViews") is Array or not d.get("images",[]) is Array: return fail("Estructura glTF incompleta")
	var starts=[]
	for buffer in d.buffers:
		if not buffer is Dictionary: return fail("Búfer no válido")
		var b=source(buffer.get("uri"))
		if b.is_empty() or b.size()!=buffer.get("byteLength") or packed.size()+b.size()>MAX: return fail("Búfer externo no permitido, ausente o incompleto")
		starts.append(packed.size())
		packed.append_array(b)
		align_data()
	for v in d.bufferViews:
		if not v is Dictionary or not (v.get("buffer") is float or v.get("buffer") is int) or int(v.buffer)<0 or int(v.buffer)>=starts.size(): return fail("Referencia de búfer inválida")
		v.byteOffset=int(v.get("byteOffset",0))+starts[int(v.buffer)]
		v.buffer=0
	for tex in d.get("images",[]):
		if not tex is Dictionary: return fail("Imagen no válida")
		if not tex.has("uri"): continue
		var b=source(tex.uri)
		if b.size()<12 or b.size()+packed.size()>MAX: return fail("Textura no disponible. Usa archivos vecinos o incrustados")
		if b[0]==137 and b[1]==80: tex.mimeType="image/png"
		elif b[0]==255 and b[1]==216: tex.mimeType="image/jpeg"
		elif b.slice(8,12).get_string_from_ascii()=="WEBP": tex.mimeType="image/webp"
		else: return fail("Formato de textura no admitido")
		tex.erase("uri")
		tex.bufferView=d.bufferViews.size()
		d.bufferViews.append({"buffer":0,"byteLength":b.size(),"byteOffset":packed.size()})
		packed.append_array(b)
		align_data()
	d.buffers=[{"byteLength":packed.size()}]
	var header=JSON.stringify(d,"",false,true).to_utf8_buffer()
	while header.size()%4: header.append(32)
	if header.size()>33554432 or header.size()+packed.size()+28>MAX: return fail("El GLB supera 128 MiB")
	var dest="user://"+preload("res://runtime/model.gd").uid()+".glb"
	var out=FileAccess.open(dest,FileAccess.WRITE)
	if not out: return fail("No se pudo crear el GLB")
	out.store_32(0x46546c67)
	out.store_32(2)
	out.store_32(header.size()+packed.size()+28)
	out.store_32(header.size())
	out.store_32(0x4e4f534a)
	out.store_buffer(header)
	out.store_32(packed.size())
	out.store_32(0x004e4942)
	out.store_buffer(packed)
	out.close()
	return dest
