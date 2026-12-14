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

static func configure(d,p):
	if not d.has("racing") or p.size()!=4 or p.get("tool")!="lan.configure": return false
	var c={"mode":p.get("mode"),"players":p.get("players"),"discovery":p.get("discovery"),"version":PROTOCOL}
	if not valid(c): return false
	c.players=int(c.players)
	d.lan=c
	return true

static func enabled(d):
	return valid(d.get("lan")) and d.lan.mode=="LAN"
