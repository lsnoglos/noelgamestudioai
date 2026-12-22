extends RefCounted
# Solamente ejecutables locales instalados por el usuario, nunca rutas del NLS.
var process = {}
var buffer = ""
var deadline = 0
var ready = false
var pending = ""

var hash_mb=8
var think_ms=450

func launch():
	if OS.get_name()=="Android":
		if not Engine.has_singleton("AndroidRuntime"): return
		var activity=Engine.get_singleton("AndroidRuntime").getActivity()
		var lib=activity.getClassLoader().findLibrary("stockfish")
		if lib is String and lib.ends_with("/libstockfish.so") and FileAccess.file_exists(lib):
			connect_engine(lib)
		return
	if OS.get_name() not in ["Windows","Linux"]: return
	var path = OS.get_executable_path().get_base_dir().path_join("stockfish.exe" if OS.get_name()=="Windows" else "stockfish")
	if OS.get_name()=="Linux" and not FileAccess.file_exists(path): path="/usr/games/stockfish"
	if OS.get_name()=="Windows": path=ProjectSettings.globalize_path("user://stockfish18.exe")
	if FileAccess.file_exists(path): connect_engine(path)

func connect_engine(path):
	process=OS.execute_with_pipe(path,[],false)
	if process:
		send("uci")
		deadline=Time.get_ticks_msec()+5000

func send(line):
	process.stdio.store_string(line+"\n")
	process.stdio.flush()

func search(moves,level):
	pending="setoption name Skill Level value %d\nposition startpos moves %s\ngo movetime %d"%[level*2," ".join(moves),think_ms]
	deadline=Time.get_ticks_msec()+3000

func poll():
	if not process: return ""
	if deadline and Time.get_ticks_msec()>deadline:
		close()
		return ""
	var bytes=process.stdio.get_buffer(16384)
	buffer+=bytes.get_string_from_ascii()
	while buffer.contains("\n"):
		var line=buffer.get_slice("\n",0).strip_edges()
		buffer=buffer.substr(buffer.find("\n")+1)
		if line=="uciok": send("setoption name Threads value 1\nsetoption name Hash value %d\nisready"%hash_mb)
		if line=="readyok":
			ready=true
			if not pending: deadline=0
		if line.begins_with("bestmove "):
			deadline=0
			return line.get_slice(" ",1)
	if ready and pending:
		send(pending)
		pending=""
	return ""

func close():
	if process:
		if OS.is_process_running(process.pid): OS.kill(process.pid)
		process={}
	ready=false
	buffer=""
	pending=""
