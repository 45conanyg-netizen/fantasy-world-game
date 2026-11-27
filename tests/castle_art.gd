extends Node
func _ready():
	var game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	Ledger.reset()
	Ledger.s.cleared=[1]
	for id in ["castle_court","castle_gallery","castle_feast","castle_throne"]:
		game.enter(id,Vector2(340,262))
		for i in 45: await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var path=OS.get_environment("FW_SCREENSHOTS").path_join(id+".png")
		print("CAPTURE ",id," ",get_viewport().get_texture().get_image().save_png(path))
	get_tree().quit()
