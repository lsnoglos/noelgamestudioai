extends "res://runtime/lan.gd"
## The room protocol stays unchanged for Racing. This adapter adds bounded FPS controls.
signal arena_controls(id,sequence,move,aim,flags)

static func valid_input(sequence,move,aim,flags):
	return sequence is int and sequence>=0 and sequence<=2147483647 and move is Vector2 and move.is_finite() and move.length_squared()<=1.01 and aim is Vector2 and aim.is_finite() and absf(aim.x)<=PI+.01 and absf(aim.y)<=1.42 and flags is int and flags>=0 and flags<=3

func arena_frame(sequence,move,aim,flags):
	if phase!="race" or not valid_input(sequence,move,aim,flags): return
	if hosting: arena_controls.emit(1,sequence,move,aim,flags)
	else: arena_transmit.rpc_id(1,epoch,sequence,move,aim,flags)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func arena_transmit(round_id,sequence,move,aim,flags):
	if not hosting or phase!="race" or round_id!=epoch: return
	var id=api.get_remote_sender_id()
	if id not in members or not permit(id,false) or not valid_input(sequence,move,aim,flags): return
	arena_controls.emit(id,sequence,move,aim,flags)
