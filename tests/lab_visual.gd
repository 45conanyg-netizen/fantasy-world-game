extends Node
var game
func snap(id):
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	print("CAPTURE ",id," ",img.save_png("D:/FantasyWorld/tools/lab/"+id+".png"))
func _ready():
	call_deferred("run")
func run():
	game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	Ledger.save_path="user://lab-art-verification.json"
	Ledger.reset()
	Ledger.s.cleared=[1,2,3,4]
	Ledger.s.dean_won=true
	Ledger.s.runes=3
	Ledger.s.lab_quest=2
	Ledger.s.flash_kills=3
	game.enter("lab_lobby",Vector2(265,258))
	for i in 42: await get_tree().physics_frame
	await snap("reception")
	game.enter("lab_hall",Vector2(891,258))
	for i in 12: await get_tree().physics_frame
	for f in game.room.get_children():
		if f.get("kind")=="flash":
			f.face=-1
			f.begin_cast()
			f.release_move()
	for i in 19: await get_tree().physics_frame
	await snap("laughter")
	game.enter("lab_cloud",Vector2(352,258))
	for i in 48: await get_tree().physics_frame
	await snap("first-life")
	game.boss.hurt(999999,1,false)
	for i in 63: await get_tree().physics_frame
	await snap("second-life")
	get_tree().quit()
