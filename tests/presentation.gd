extends Node
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	var game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	var path=OS.get_environment("FW_SCREENSHOTS")
	Ledger.reset()
	game.enter("tide_forest")
	for id in Ledger.db.items: Ledger.receive(id)
	Ledger.use_item("spear")
	Ledger.use_item("helm")
	Ledger.use_item("coral")
	game.ui.open_page("bag")
	var peak=-200.0
	for bus in ["Master","Music"]: Audio.volume(bus,0.8,false)
	for i in 50:
		await get_tree().process_frame
		peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Music"),0))
	var deck=Audio.decks[Audio.current_deck]
	deck.seek(deck.stream.get_length()-0.15)
	await get_tree().create_timer(0.65,true).timeout
	var looped=deck.playing and deck.get_playback_position()<2.0
	print("LOOP WRAP ",looped,"  LIVE MUSIC PEAK dB ",peak)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.path_join("arsenal.png"))
	game.ui.open_page("chapters")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.path_join("chapters.png"))
	game.ui.open_page("shop")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path.path_join("market.png"))
	get_tree().quit(0 if peak>-70 and looped else 1)
