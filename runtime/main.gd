extends Node
func _ready():
	var data=preload("res://runtime/model.gd").read("res://game.noel")
	var game=preload("res://runtime/game.gd").new()
	add_child(game)
	game.setup(data,"res://")
	print("Noel runtime | ",data.name," | ",game.world.nodes.size())
