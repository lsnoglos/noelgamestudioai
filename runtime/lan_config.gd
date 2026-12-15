extends RefCounted
## The project contains policy only. No player identity, IP, socket or session state.
const V=preload("res://runtime/validate.gd")
const PROTOCOL=1
const DEFAULT={"mode":"Individual","players":4,"discovery":true,"version":PROTOCOL}
const MODES=["Individual","LAN"]
const PORT=31878
const DISCOVERY=31879

static func valid(c):
	return c is Dictionary and c.size()==4 and c.get("mode") in MODES and c.get("version")==PROTOCOL and V.finite(c.get("players"),2,4) and int(c.players)==c.players and c.get("discovery") is bool

static func supports(d):
	if d.get("mode","3D")!="3D": return false
	if d.has("racing"): return true
	return d.get("levels") is Array and not d.levels.is_empty() and d.levels.all(func(a):return a is Dictionary and a.get("capsules") is Array and a.capsules.any(func(item):return item is Dictionary and item.get("key")=="arena"))

static func configure(d,p):
	if not supports(d) or p.size()!=4 or p.get("tool")!="lan.configure": return false
	var c={"mode":p.get("mode"),"players":p.get("players"),"discovery":p.get("discovery"),"version":PROTOCOL}
	if not valid(c): return false
	c.players=int(c.players)
	d.lan=c
	return true

static func enabled(d):
	return supports(d) and valid(d.get("lan")) and d.lan.mode=="LAN"
