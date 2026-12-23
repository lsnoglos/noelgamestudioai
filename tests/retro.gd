extends SceneTree
const Cart=preload("res://editor/retro_cart.gd")
const Build=preload("res://exporters/retro_build.gd")
var fails=0

func expect(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: fails+=1
	return ok

# Original minimal color diagnostics, no commercial code or media.
func sample(id):
	var b=PackedByteArray()
	if id==0:
		b.append_array("4e45531a010100000000000000000000".hex_decode())
		b.append_array("78d8a2008e00208e01202c022010fb2c022010fba93f8d0620a9008d0620a92a8d07204c2380".hex_decode())
		b.resize(16+16384+8192)
		for a in [0x3ffa,0x3ffc,0x3ffe]: b.encode_u16(16+a,0x8000)
	elif id==1:
		b.append_array("78a9808d00219c2121a91f8d22219c2221a90f8d002180fe".hex_decode())
		b.resize(32768)
		var title="NOEL COLOR TEST      ".to_ascii_buffer()
		for i in 21: b[0x7fc0+i]=title[i]
		b[0x7fd5]=0x20
		b[0x7fd7]=5
		b[0x7fd9]=1
		b.encode_u16(0x7ffc,0x8000)
		var sum16=510
		for v in b: sum16+=v
		b.encode_u16(0x7fde,sum16&65535)
		b.encode_u16(0x7fdc,(sum16&65535)^65535)
	else:
		# Header fixture only, deliberately not a bootable N64 game.
		b.append_array("80371240".hex_decode())
		b.resize(4096)
		b[32]=78
		b[62]=69
	return b

func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var folder=ProjectSettings.globalize_path("user://test_retro/"+Crypto.new().generate_random_bytes(6).hex_encode())
	if args.size(): folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	for i in 3:
		var src=sample(i)
		if i==2 and args.size()>=5: src=FileAccess.get_file_as_bytes(args[4])
		var path=folder.path_join("fixture."+Cart.EXTS[i][0])
		var f=FileAccess.open(path,FileAccess.WRITE)
		f.store_buffer(src)
		f.close()
		var c=Cart.new()
		expect(c.load_cart(path,i),"Identificar "+Cart.SYSTEMS[i])
		expect(not c.load_cart(path,(i+1)%3) and c.info.id==i,"Mantener la última importación válida")
		expect(not c.edit(-1,1) and not c.edit(src.size(),2),"Límites")
		expect(c.edit(64,88) and c.intact() and c.original[64]==src[64],"Solo copia")
		var copy=c.save_copy(folder)
		expect(FileAccess.get_sha256(copy)==Cart.sha(c.data) and c.intact(),"Guardar sin tocar el original")
		c.undo()
		expect(c.data==c.original and not c.edits,"Deshacer")
		if args.size()>=4:
			var build=Build.new()
			build.kit=args[1]
			build.runtime=args[2]
			if expect(build.build(c,args[3],folder,Cart.SYSTEMS[i]),args[3]+" "+Cart.SYSTEMS[i]+" "+build.error):
				print("EXPORT ",build.output)
				var report=FileAccess.open(folder.path_join(str(i)+".txt"),FileAccess.WRITE)
				report.store_string(build.output)
				report.close()
			else: print(build.android.log.slice(-4))
	var n64=sample(2)
	n64.bswap16(0,n64.size()/2)
	expect(Cart.inspect(n64,"v64").title=="N","V64")
	n64.bswap16(0,n64.size()/2)
	n64.bswap32(0,n64.size()/4)
	expect(Cart.inspect(n64,"n64").title=="N","N64 little-endian")
	var header=PackedByteArray()
	header.resize(512)
	header.append_array(sample(1))
	expect(Cart.inspect(header,"smc").title=="NOEL COLOR TEST","SMC con cabecera")
	expect(not Cart.inspect(sample(0).slice(0,22),"nes"),"Rechazar archivo truncado")
	var raw="Test0000".to_utf16_buffer()
	expect(Build.replace_field(raw,"Test0000","Test0001") and raw.get_string_from_utf16()=="Test0001","Campos de Android")
	quit(int(fails>0))
