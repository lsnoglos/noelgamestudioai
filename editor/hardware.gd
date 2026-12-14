extends RefCounted
## Do not confuse the DXGI process budget with free device memory.
var readings={}
var probe=""
var last=0
func _init():
	probe=OS.get_executable_path().get_base_dir().path_join("tools/hardware.exe")

func sample():
	if OS.get_name()!="Windows" or not FileAccess.file_exists(probe): return {}
	if Time.get_ticks_msec()-last<5000 and readings: return readings
	var result=[]
	if OS.execute(probe,[],result)==0 and result:
		var parsed=JSON.parse_string(result[0])
		if parsed is Dictionary:
			last=Time.get_ticks_msec()
			readings=parsed
	return readings

func summarize():
	var info=sample()
	if not info: return "VRAM y CUDA · sin lectura"
	var lines=[]
	if info.nv_total:
		lines.append("NVIDIA · %.1f de %.1f GiB libres"%[info.nv_free/1073741824.0,info.nv_total/1073741824.0])
	else: lines.append("VRAM dedicada · %.1f GiB"%(info.dedicated/1073741824.0))
	lines.append("CUDA · "+("%d.%d"%[int(info.cuda/1000),int(info.cuda/10)%100] if info.cuda else "sin detectar"))
	return "\n".join(lines)

static func recommended(info):
	var free=info.get("nv_free",0)/1073741824.0
	if free>=7: return 99
	if free>=4: return 18
	if free>=2.5: return 8
	return 0
