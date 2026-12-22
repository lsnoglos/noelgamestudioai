extends Node
func _ready():
	var data=preload("res://runtime/model.gd").read("res://game.noel")
	if data.has("chess"):
		var board=preload("res://runtime/chess.gd").new()
		add_child(board)
		board.setup(data,"res://")
		return
	if data.get("mode")=="2D":
		var game2=preload("res://runtime/game2.gd").new()
		add_child(game2)
		game2.setup(data,"res://")
		print("Noel runtime | ",data.name," | ",game2.area.objects.size())
		return
	if data.has("racing"):
		var race=preload("res://runtime/race.gd").new()
		add_child(race)
		race.setup(data,"res://")
		print("Noel runtime | ",data.name," | Carreras 3D")
		return
	var game=preload("res://runtime/game.gd").new()
	add_child(game)
	game.setup(data,"res://")
	print("Noel runtime | ",data.name," | ",game.world.nodes.size())
