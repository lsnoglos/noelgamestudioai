extends RefCounted
const Cart=preload("res://editor/retro_cart.gd")
const Android=preload("res://exporters/build.gd")
const CORES=["fceumm","snes9x","mupen64plus_next"]
const COMMON=["loader.js","emulator.min.js","emulator.min.css","compression/extract7z.js","compression/extractzip.js"]
const PLAYER=["Player.exe","Microsoft.Web.WebView2.Core.dll","Microsoft.Web.WebView2.WinForms.dll","WebView2Loader.dll","WebView2-LICENSE.txt"]
const HTML="""<!doctype html><html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<meta http-equiv="Content-Security-Policy" content="default-src 'self' blob: data:; script-src 'self' 'unsafe-inline' 'unsafe-eval' blob:; style-src 'self' 'unsafe-inline'; connect-src 'self' blob: data:; object-src 'none'; base-uri 'none'">
<title>Noel Retro</title>
<style>html,body,#screen{width:100%;height:100%;margin:0;background:#101822;color:white;overflow:hidden}#msg{position:absolute;top:45%;width:100%;text-align:center;font:18px sans-serif}</style>
</head><body><div id="msg">Iniciando…</div><div id="screen"></div>
<script>
window.addEventListener("error",e=>console.error("Retro: "+e.message));
window.addEventListener("unhandledrejection",e=>console.error("Retro: "+e.reason));
window.EJS_player="#screen";
window.EJS_gameUrl="cart.@EXT@";
window.EJS_core="@CORE@";
window.EJS_gameName="Retro-@ID@";
window.EJS_pathtodata="data/";
window.EJS_disableAutoLang=false;
window.EJS_startOnLoaded=true;
window.EJS_threads=false;
window.EJS_CacheLimit=0;
window.EJS_onGameStart=()=>{document.getElementById("msg").remove();document.title="NOEL_RUNNING";console.log("NoelRetro started @CORE@")};
</script><script src="data/loader.js"></script></body></html>"""
var error=""
var output=""
var kit=OS.get_executable_path().get_base_dir().path_join("tools/retro")
var runtime=ProjectSettings.globalize_path("user://retro-4.2.3/data")
var android=Android.new()

func fail(reason):
	error=reason
	return false

static func files(core):
	return COMMON+["cores/reports/"+core+".json","cores/"+core+"-wasm.data","cores/"+core+"-legacy-wasm.data"]

static func title(text):
	var clean=""
	for c in text:
		if c.to_upper() in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -" and c.length()==1 and c.unicode_at(0)<128: clean+=c
	return clean.strip_edges().left(24) if clean.strip_edges() else "Retro"

static func replace_field(raw,before,after):
	var a=before.to_utf16_buffer()
	var b=after.to_utf16_buffer()
	if a.size()!=b.size(): return false
	for i in range(raw.size()-a.size()+1):
		if raw[i]==a[0] and raw.slice(i,i+a.size())==a:
			for k in b.size(): raw[i+k]=b[k]
			return true
	return false

func collect(cart):
	var core=CORES[cart.info.id]
	var id=Cart.sha(cart.data)
	var page=HTML.replace("@EXT@",cart.info.ext).replace("@CORE@",core).replace("@ID@",id)
	var entries={"index.html":page.to_utf8_buffer(),"cart."+cart.info.ext:cart.data,"id.txt":id.to_utf8_buffer()}
	for path in files(core):
		var file=FileAccess.open(runtime.path_join(path),FileAccess.READ)
		if not file or file.get_length()==0 or file.get_length()>33554432:
			fail("Instala el motor 4.2.3. Falta "+path)
			return {}
		entries["data/"+path]=file.get_buffer(file.get_length())
	return entries

func put(folder,relative,bytes):
	var path=folder.path_join(relative)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK: return false
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f or not f.store_buffer(bytes): return false
	f.close()
	return FileAccess.get_sha256(path)==Cart.sha(bytes)

func windows(folder,name,entries):
	for path in PLAYER:
		var src=kit.path_join(path)
		if not FileAccess.file_exists(src): return fail("Falta la plantilla "+path)
		var bytes=FileAccess.get_file_as_bytes(src)
		if not bytes.size() or not put(folder,name+".exe" if path=="Player.exe" else path,bytes): return fail("No se pudo crear "+path)
	for path in entries:
		if not put(folder,"game/"+path,entries[path]): return fail("Falló la copia de "+path)
	output=folder.path_join(name+".exe")
	return true

func apk(folder,name,entries,cart):
	if not android.android_setup(): return fail(android.error)
	var manifest=FileAccess.get_file_as_bytes(kit.path_join("AndroidManifest.xml"))
	var dex=FileAccess.get_file_as_bytes(kit.path_join("classes.dex"))
	var app_id="org.noel.retro.r"+Cart.sha(cart.data).left(16)
	if not dex.size() or not replace_field(manifest,"org.noel.retro.r0000000000000000",app_id) or not replace_field(manifest,"NoelRetroGame00000000000",name.rpad(24)):
		return fail("Plantilla Android incompatible")
	var archive=ZIPPacker.new()
	var file=folder.path_join(name+".apk")
	if archive.open(file)!=OK: return fail("No se pudo crear el APK")
	var payload={"AndroidManifest.xml":manifest,"classes.dex":dex}
	for key in entries: payload["assets/"+key]=entries[key]
	for key in payload:
		if archive.start_file(key)!=OK or archive.write_file(payload[key])!=OK or archive.close_file()!=OK:
			archive.close()
			return fail("Error al empaquetar "+key)
	if archive.close()!=OK: return fail("Falló el APK")
	if not android.sign_apk(file): return fail(android.error)
	var reader=ZIPReader.new()
	if reader.open(file)!=OK: return fail("No se pudo comprobar el APK")
	var hash_read=Cart.sha(reader.read_file("assets/cart."+cart.info.ext))
	reader.close()
	if hash_read!=Cart.sha(cart.data): return fail("ROM distinta dentro del APK")
	output=file
	return true

func build(cart,target,dest,game):
	output=""
	error=""
	if not cart.intact() or not Cart.inspect(cart.data,cart.info.ext): return fail("Revisa la cabecera o vuelve a abrir el original")
	if target not in ["Windows","Android"]: return fail("Destino desconocido")
	var entries=collect(cart)
	if not entries: return false
	var folder=dest.path_join("Retro-"+Crypto.new().generate_random_bytes(8).hex_encode())
	if DirAccess.make_dir_absolute(folder)!=OK: return fail("Elige una carpeta de salida escribible")
	var name="Juego - "+title(game).left(16)
	var ok=windows(folder,name,entries) if target=="Windows" else apk(folder,name,entries,cart)
	if not ok: return false
	if not cart.intact(): return fail("El archivo de origen cambió durante la exportación")
	return true
