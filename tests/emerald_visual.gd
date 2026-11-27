extends Node
var game
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("capture")
func snap(id):
	await RenderingServer.frame_post_draw
	var path=OS.get_environment("FW_SCREENSHOTS").path_join(id+".png")
	print("CAPTURE ",id," ",get_viewport().get_texture().get_image().save_png(path))
func capture():
	game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	Ledger.reset()
	Ledger.s.cleared=[1,2]
	Ledger.save_path="user://emerald-art-qa.json"
	for pair in [["emerald_entrance",230],["emerald_path",440],["emerald_altar",365]]:
		game.enter(pair[0],Vector2(pair[1],258))
		for i in 30: await get_tree().physics_frame
		await snap(pair[0])
	for id in Ledger.db.forest.common+Ledger.db.forest.rare+["dew","mana","ration"]: Ledger.receive(id)
	game.ui.open_page("bag")
	await snap("emerald_inventory")
	game.ui.play()
	game.enter("emerald_entrance")
	game.ui.open_page("shop")
	await snap("emerald_shop")
	get_tree().quit()
