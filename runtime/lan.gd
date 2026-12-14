extends Node
## App-independent room protocol. Each room owns an isolated MultiplayerAPI branch.
const Policy=preload("res://runtime/lan_config.gd")
const V=Policy.V
signal changed
signal launched
signal ended(reason)
signal departed(id)
signal action(id,kind,number)
signal controls(id,sequence,turn,flags)
signal snapshot(sequence,body)
signal notification(kind,payload)
var api:SceneMultiplayer
var peer:ENetMultiplayerPeer
var radio:PacketPeerUDP
var found={}
var phase="idle"
var message=""
var settings
var commands=[]
var code=""
var nickname=""
var me=0
var hosting=false
var limit=4
var selection=0
var choices=0
var members={}
var epoch=0
var pending={}
var deadlines={}
var rates={}
var timeout=0
var next_ad=0
var address=""
var closing=false
var last_sequence=-1

func setup(config,fingerprint,total,allowed=[]):
	commands=allowed.duplicate()
	settings=config.duplicate()
	code=fingerprint
	choices=total
	limit=int(config.players)
	api=SceneMultiplayer.new()
	api.server_relay=false
	api.allow_object_decoding=false
	get_tree().set_multiplayer(api,get_path())
	api.peer_connected.connect(joined)
	api.peer_disconnected.connect(dropped)
	api.connected_to_server.connect(connected)
	api.connection_failed.connect(fail.bind("No se pudo conectar. Revisa la IP y la red local."))
	api.server_disconnected.connect(fail.bind("El anfitrión cerró la sala o se perdió la conexión."))

static func local_ip(ip):
	if not ip is String or ip.length()>15 or not ip.is_valid_ip_address() or ip.count(".")!=3: return false
	var a=ip.split(".")
	if not a[0].is_valid_int() or int(a[3])==255: return false
	return int(a[0]) in [10,127] or ip.begins_with("192.168.") or ip.begins_with("169.254.") or (int(a[0])==172 and int(a[1]) in range(16,32))

static func ips():
	return Array(IP.get_local_addresses()).filter(func(ip):return local_ip(ip) and not ip.begins_with("127."))

static func valid_name(value):
	return value is String and value.length() in range(1,17) and value==value.strip_edges() and RegEx.create_from_string("^[a-zA-Z0-9áéíóúüñÁÉÍÓÚÜÑ _.-]+$").search(value)!=null

func warn_user(reason):
	message=reason
	changed.emit()
	return false

func stop_radio():
	if radio: radio.close()
	radio=null
	found.clear()

func browse():
	if peer: return
	stop_radio()
	phase="browse"
	message=""
	if settings.discovery:
		radio=PacketPeerUDP.new()
		if radio.bind(Policy.DISCOVERY,"0.0.0.0")!=OK:
			stop_radio()
			message="Descubrimiento ocupado. Usa la IP."
	changed.emit()

func open_host(user,choice=0):
	if peer or not valid_name(user): return warn_user("Usa un nombre de 1 a 16 letras o números.")
	if choice<0 or choice>=choices: return false
	peer=ENetMultiplayerPeer.new()
	peer.set_bind_ip("0.0.0.0")
	if peer.create_server(Policy.PORT,limit-1,3)!=OK:
		peer=null
		return warn_user("No se pudo crear la sala. Puerto UDP 31878 ocupado.")
	stop_radio()
	hosting=true
	nickname=user
	me=1
	members[1]=[user,false]
	selection=choice
	phase="lobby"
	message=""
	api.multiplayer_peer=peer
	var list=ips()
	address=" / ".join(list) if list else "127.0.0.1"
	if settings.discovery:
		radio=PacketPeerUDP.new()
		if radio.bind(0,"0.0.0.0")==OK:
			radio.set_broadcast_enabled(true)
			radio.set_dest_address("255.255.255.255",Policy.DISCOVERY)
		else:
			stop_radio()
			message="Anuncios no disponibles. Comparte tu IP."
	changed.emit()
	return true

func connect_to(user,ip):
	if peer or not valid_name(user): return warn_user("Usa un nombre de 1 a 16 letras o números.")
	if not local_ip(ip): return warn_user("Introduce una dirección IPv4 local válida.")
	peer=ENetMultiplayerPeer.new()
	if peer.create_client(ip,Policy.PORT,3)!=OK:
		peer=null
		return warn_user("Error al iniciar la conexión.")
	stop_radio()
	nickname=user
	address=ip
	phase="joining"
	message="Conectando con "+ip
	timeout=Time.get_ticks_msec()+8500
	api.multiplayer_peer=peer
	changed.emit()
	return true

func close():
	stop_radio()
	if peer:
		peer.close()
		api.multiplayer_peer=null
	peer=null
	phase="idle"
	me=0
	hosting=false
	epoch=0
	last_sequence=-1
	timeout=0
	members.clear()
	pending.clear()
	rates.clear()
	deadlines.clear()
	message=""
	closing=false
	if settings: limit=int(settings.players)

func _exit_tree():
	close()
	if api: get_tree().set_multiplayer(null,get_path())

func fail(reason):
	if closing or not peer: return
	closing=true
	finish_close.call_deferred(reason)

func finish_close(reason):
	if not closing: return
	close()
	ended.emit(reason)

func connected():
	if not peer or hosting: return
	me=api.get_unique_id()
	ask.rpc_id(1,0,"hello",[Policy.PROTOCOL,code,nickname])

func joined(id):
	if not hosting or not peer: return
	var connection=peer.get_peer(id)
	if not connection or not local_ip(connection.get_remote_address().trim_prefix("::ffff:")) or phase!="lobby":
		peer.disconnect_peer(id)
		return
	pending[id]=Time.get_ticks_msec()+5500

func dropped(id):
	if not hosting: return
	pending.erase(id)
	deadlines.erase(id)
	rates.erase(id)
	if members.erase(id):
		departed.emit(id)
		publish()

func reject(id,reason):
	if not peer or id==1: return
	refused.rpc_id(id,reason)
	pending.erase(id)
	deadlines[id]=Time.get_ticks_msec()+350

@rpc("authority","call_remote","reliable",0)
func refused(reason):
	if reason is String and reason.length()<=110: fail(reason)

func permit(id,commands):
	if id==1: return true
	var second=Time.get_ticks_msec()/1000
	if not rates.has(id) or rates[id][0]!=second: rates[id]=[second,0,0]
	var slot=1 if commands else 2
	rates[id][slot]+=1
	return rates[id][slot]<=(22 if commands else 64)

func send(kind,value=0):
	if not peer or not me: return
	if hosting: handle(1,kind,value)
	else: ask.rpc_id(1,epoch,kind,value)

@rpc("any_peer","call_remote","reliable",0)
func ask(round_id,kind,value):
	if not hosting or not round_id is int or (kind!="hello" and round_id!=epoch): return
	var id=api.get_remote_sender_id()
	if id in deadlines or not permit(id,true): return
	handle(id,kind,value)

func handle(id,kind,value):
	if not hosting or not kind is String or kind.length()>16: return
	if kind=="hello" and pending.has(id):
		if not value is Array or value.size()!=3 or value[0]!=Policy.PROTOCOL or value[1]!=code:
			reject(id,"Versión o proyecto incompatible. Abre el mismo juego.")
			return
		if not valid_name(value[2]) or members.values().any(func(m):return m[0].to_lower()==value[2].to_lower()):
			reject(id,"Elige otro nombre de jugador.")
			return
		if phase!="lobby" or members.size()>=limit:
			reject(id,"Sala completa o en carrera.")
			return
		pending.erase(id)
		members[id]=[value[2],false]
		publish()
		return
	if not members.has(id): return
	if kind=="ready" and phase=="lobby" and value is bool:
		members[id][1]=value
		publish()
	elif kind=="choice" and id==1 and phase=="lobby" and value is int and value>=0 and value<choices:
		selection=value
		for row in members.values(): row[1]=false
		publish()
	elif kind=="begin" and id==1 and can_start():
		epoch+=1
		phase="race"
		peer.refuse_new_connections=true
		for waiting in pending.keys(): reject(waiting,"Partida iniciada.")
		publish()
		launched.emit()
	elif value is int and value>=-1 and value<=255 and kind in commands:
		action.emit(id,kind,value)

func can_start():
	return hosting and phase=="lobby" and members.size()>=2 and members.values().all(func(row):return row[1])

func reopen():
	if not hosting or phase!="race": return
	phase="lobby"
	peer.refuse_new_connections=false
	for row in members.values(): row[1]=false
	publish()

func publish():
	if not hosting: return
	message=""
	for id in members:
		if id!=1: roster.rpc_id(id,Policy.PROTOCOL,code,epoch,phase,limit,selection,members)
	changed.emit()

@rpc("authority","call_remote","reliable",0)
func roster(protocol,tag,round_id,stage,capacity,choice,rows):
	if hosting or not peer or closing: return
	if protocol!=Policy.PROTOCOL or tag!=code or not round_id is int or round_id<epoch or not stage in ["lobby","race"] or not capacity is int or capacity<2 or capacity>4 or not choice is int or choice<0 or choice>=choices:
		fail("Sala incompatible.")
		return
	if not rows is Dictionary or rows.size()>capacity or not rows.has(1) or not rows.has(me): return
	for id in rows:
		var row=rows[id]
		if not id is int or id<1 or not row is Array or row.size()!=2 or not valid_name(row[0]) or not row[1] is bool: return
	var launch=stage=="race" and round_id>epoch
	epoch=round_id
	phase=stage
	timeout=0
	limit=capacity
	selection=choice
	members=rows
	message=""
	changed.emit()
	if launch:
		last_sequence=-1
		launched.emit()

func input_frame(sequence,turn,flags):
	if phase!="race": return
	if hosting: controls.emit(1,sequence,turn,flags)
	else: transmit.rpc_id(1,epoch,sequence,turn,flags)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func transmit(round_id,sequence,turn,flags):
	if not hosting or round_id!=epoch or phase!="race": return
	var id=api.get_remote_sender_id()
	if id not in members or not permit(id,false): return
	if not sequence is int or sequence<0 or sequence>2147483647 or not V.finite(turn,-1,1) or not flags is int or flags<0 or flags>3: return
	controls.emit(id,sequence,turn,flags)

func state_for(id,sequence,body):
	if not hosting or phase!="race" or not members.has(id): return
	if id==1: snapshot.emit(sequence,body)
	else: receive_frame.rpc_id(id,epoch,sequence,body)

@rpc("authority","call_remote","unreliable_ordered",2)
func receive_frame(round_id,sequence,body):
	if phase!="race" or round_id!=epoch or not sequence is int or sequence<=last_sequence or not body is Array or body.size()>12: return
	last_sequence=sequence
	snapshot.emit(sequence,body)

func tell(id,kind,payload):
	if not hosting or not members.has(id): return
	if id==1: notification.emit(kind,payload)
	else: receive_event.rpc_id(id,epoch,kind,payload)

@rpc("authority","call_remote","reliable",0)
func receive_event(round_id,kind,payload):
	if round_id==epoch and kind is String and kind.length()<32: notification.emit(kind,payload)

func beacon():
	return ("NOEL|%d|%s|%d|%d|%s"%[Policy.PROTOCOL,code,members.size(),limit,nickname]).to_utf8_buffer()

func announcement(ip,packet,now):
	if not local_ip(ip) or packet.size()>120 or packet.size()<12: return false
	for b in packet:
		if b<32: return false
	var fields=packet.get_string_from_utf8().split("|")
	if fields.size()!=6 or fields[0]!="NOEL" or fields[1]!=str(Policy.PROTOCOL) or fields[2]!=code: return false
	if not valid_name(fields[5]) or fields[3] not in ["1","2","3"] or fields[4] not in ["2","3","4"] or int(fields[3])>=int(fields[4]): return false
	if found.size()>=12 and not ip in found: return false
	for other in found.keys():
		if found[other][0]==fields[5]:
			if ip=="127.0.0.1" and other!=ip: return true
			if other=="127.0.0.1" and other!=ip: found.erase(other)
	found[ip]=[fields[5],int(fields[3]),int(fields[4]),now+3300]
	return true

func _process(_dt):
	var now=Time.get_ticks_msec()
	if timeout and now>=timeout: fail("Sin respuesta. Comprueba red, versión y plazas.")
	if hosting:
		for id in pending.keys():
			if now>=pending[id]: reject(id,"Tiempo de acceso agotado.")
		for id in deadlines.keys():
			if now>=deadlines[id]:
				deadlines.erase(id)
				peer.disconnect_peer(id)
		if radio and now>=next_ad and phase=="lobby" and members.size()<limit:
			next_ad=now+850
			var data=beacon()
			radio.set_dest_address("255.255.255.255",Policy.DISCOVERY)
			if radio.put_packet(data)!=OK: message="No se pudo anunciar. Usa la IP."
			# Some adapters suppress their own broadcast. Also support two copies locally.
			radio.set_dest_address("127.0.0.1",Policy.DISCOVERY)
			radio.put_packet(data)
	elif phase=="browse" and radio:
		for i in mini(16,radio.get_available_packet_count()):
			var packet=radio.get_packet()
			announcement(radio.get_packet_ip().trim_prefix("::ffff:"),packet,now)
		for ip in found.keys():
			if found[ip][3]<now: found.erase(ip)
