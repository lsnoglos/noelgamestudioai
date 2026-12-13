extends RefCounted
## Range responses may be ignored by the host. A 200 replaces the partial, a 206 appends only at the expected offset.
static func length(path):
	var f=FileAccess.open(path,FileAccess.READ)
	return f.get_length() if f else 0

static func combine(part,chunk,offset,code,headers):
	if code==200: return DirAccess.rename_absolute(chunk,part)==OK
	if code!=206 or offset!=length(part): return false
	var valid=false
	for h in headers:
		if h.to_lower().begins_with("content-range: bytes "+str(offset)+"-"): valid=true
	if not valid: return false
	var dest=FileAccess.open(part,FileAccess.READ_WRITE)
	var src=FileAccess.open(chunk,FileAccess.READ)
	if not dest or not src: return false
	dest.seek_end()
	while src.get_position()<src.get_length():
		var block=src.get_buffer(mini(1048576,src.get_length()-src.get_position()))
		if not block: return false
		dest.store_buffer(block)
		if dest.get_error()!=OK: return false
	src.close()
	dest.close()
	DirAccess.remove_absolute(chunk)
	return true

static func validate_model(url,hash_value):
	var filename=url.split("?")[0].get_file()
	if not url.begins_with("https://") or "@" in url or "?" in url or "#" in url: return ""
	if not filename.is_valid_filename() or not filename.ends_with(".gguf"): return ""
	if hash_value.length()!=64 or not hash_value.is_valid_hex_number(false): return ""
	return filename
