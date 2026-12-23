extends RefCounted
const SYSTEMS=["NES","SNES","Nintendo 64"]
const EXTS=[["nes"],["sfc","smc"],["z64","v64","n64"]]
const MAX_BYTES=67108864
var source=""
var original=PackedByteArray()
var data=PackedByteArray()
var digest=""
var info={}
var error=""
var history=[]
var edits={}

static func sha(bytes):
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

static func ascii(bytes):
	var title=""
	for b in bytes:
		title+=String.chr(b) if b>=32 and b<127 else " "
	return title.strip_edges()

static func rom_size(code,high,unit):
	if high==15: return (1<<(code>>2))*((code&3)*2+1) if code<108 else MAX_BYTES+1
	return (high*256+code)*unit

static func inspect(b,ext):
	var n=b.size()
	if n<16 or n>MAX_BYTES: return {}
	if ext=="nes" and b.slice(0,4).hex_encode()=="4e45531a":
		var nes2=(b[7]&12)==8
		var prg=rom_size(b[4],(b[9]&15) if nes2 else 0,16384)
		var chr_size=rom_size(b[5],(b[9]>>4) if nes2 else 0,8192)
		var mapper=(b[6]>>4)|(b[7]&240)|(((b[8]&15)<<8) if nes2 else 0)
		if not prg or 16+(512 if b[6]&4 else 0)+prg+chr_size>n: return {}
		return {"id":0,"title":"","ext":"nes","details":"%s   ·   Mapper %d   ·   PRG %d B   ·   CHR %d B"%["NES 2.0" if nes2 else "iNES",mapper,prg,chr_size]}
	if ext in EXTS[2] and n>=4096 and n%4==0:
		var order=["80371240","37804012","40123780"].find(b.slice(0,4).hex_encode())
		if order<0: return {}
		var head=b.slice(0,64)
		if order==1: head.bswap16(0,32)
		if order==2: head.bswap32(0,16)
		return {"id":2,"title":ascii(head.slice(32,52)),"ext":EXTS[2][order],"details":"%s   ·   Región %s   ·   Revisión %d"%[["Z64","V64","N64"][order],ascii(head.slice(62,63)),head[63]]}
	if ext not in EXTS[1] or n%32768 not in [0,512]: return {}
	var skip=n%32768
	var best=0
	var out={}
	for i in 3:
		var a=[0x7fc0,0xffc0,0x40ffc0][i]+skip
		if a+64>n or b.decode_u16(a+60)<0x8000: continue
		var score=0
		if (b.decode_u16(a+28)^b.decode_u16(a+30))==65535: score+=4
		if b[a+21] in [32,33,34,35,37,48,49,50,53] and (b[a+21]&1)==mini(i,1): score+=3
		if b[a+23] in range(5,15): score+=1
		var name=ascii(b.slice(a,a+21))
		if name.length()>=3: score+=1
		if score>=5 and score>best:
			best=score
			out={"id":1,"title":name,"ext":ext,"details":"%s probable   ·   Región %d   ·   Cabecera extra %d B"%[["LoROM","HiROM","ExHiROM"][i],b[a+25],skip]}
	return out

func load_cart(path,system):
	error=""
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>MAX_BYTES:
		error="No se pudo leer o supera 64 MiB."
		return false
	var bytes=file.get_buffer(file.get_length())
	var meta=inspect(bytes,path.get_extension().to_lower())
	if not meta or meta.id!=system:
		error="Cabecera incompatible, formato no admitido o cartucho incompleto."
		return false
	source=path
	digest=sha(bytes)
	data=bytes.duplicate()
	original=bytes
	info=meta
	history=[]
	edits={}
	return true

func edit(offset,value,record=true):
	if offset<0 or offset>=data.size() or value<0 or value>255 or data[offset]==value: return false
	if record:
		if history.size()>=4096: return false
		history.append([offset,data[offset]])
	data[offset]=value
	if data[offset]==original[offset]: edits.erase(offset)
	else: edits[offset]=value
	return true

func undo():
	if history:
		var step=history.pop_back()
		edit(step[0],step[1],false)

func intact():
	return not digest.is_empty() and FileAccess.get_sha256(source)==digest and sha(original)==digest

func save_copy(folder):
	if not intact(): return ""
	var dir=folder.path_join("Retro-"+Crypto.new().generate_random_bytes(8).hex_encode())
	if DirAccess.make_dir_absolute(dir)!=OK: return ""
	var out=dir.path_join("Juego."+info.ext)
	var file=FileAccess.open(out,FileAccess.WRITE)
	if not file or not file.store_buffer(data): return ""
	file.close()
	return out if FileAccess.get_sha256(out)==sha(data) and intact() else ""

