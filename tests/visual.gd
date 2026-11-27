extends Node
func snap(id):
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("FW_SCREENSHOTS").path_join(id+".png")
	var err=get_viewport().get_texture().get_image().save_png(path)
	print("CAPTURE ",id," ",error_string(err))
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	var game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	await snap("title")
	Ledger.reset()
	game.enter("tide_forest",Vector2(350,260))
	await get_tree().physics_frame
	await snap("forest")
	game.ui.open_page("bag")
	await snap("inventory")
	game.enter("tide_chamber",Vector2(445,262))
	for i in 55: await get_tree().physics_frame
	await snap("boss")
	get_tree().quit()
