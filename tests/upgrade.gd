extends Node
var failures=0
var game
func check(condition,what):
	print("PASS " if condition else "FAIL ",what)
	if not condition: failures+=1
func btn(parent,word):
	for c in parent.find_children("*","Button",true,false):
		if c.text==word: return c
	return null
func press(word):
	var b=btn(game.ui.screen,word)
	if b and not b.disabled:
		b.pressed.emit()
		return true
	return false
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	Prefs.path="user://upgrade-qa-preferences.cfg"
	Prefs.config=ConfigFile.new()
	Prefs._ready()
	if "--verify-keys" in OS.get_cmdline_user_args():
		check(is_equal_approx(Prefs.config.get_value("audio","Music",-1.0),0.42),"volume survives process restart")
		check(Prefs.keys("strike")==[KEY_F] and InputMap.action_get_events("strike")[0].physical_keycode==KEY_F,"bindings survive process restart")
		DirAccess.remove_absolute(Prefs.path)
		get_tree().quit(failures)
		return
	for i in 3: Ledger.slot_paths[i]="user://upgrade-qa-%s-%s.json"%[Time.get_ticks_usec(),i]
	game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	var ui=game.ui
	check(ui.screen.find_children("*","Button",true,false).size()==7,"seven main menu entries")
	press("继续游戏")
	check(ui.page=="title","continue with no records")
	for pair in [["开始游戏","start"],["查看存档","slots"],["按键绑定","bindings"],["游戏设置","settings"],["章节总览","chapters"]]:
		check(press(pair[0]) and ui.page==pair[1],pair[0])
		if ui.page=="chapters": check(ui.screen.find_children("ChapterCover*","TextureRect",true,false).size()==6,"six chapter landscapes")
		game.close_page()
	for i in 3:
		ui.new_slot(i)
		ui.create_slot("easy")
		Ledger.s.gold=100+i
		game.checkpoint()
		game.to_title()
	for i in 3: check(Ledger.slot_record(i).gold==100+i,"independent save slot "+str(i+1))
	ui.load_slot(1)
	check(Ledger.s.gold==101,"load selected slot")
	game.to_title()
	ui.new_slot(1)
	check(ui.page=="overwrite" and Ledger.slot_record(1).gold==101,"overwrite confirmation")
	ui.request_delete(1)
	check(Ledger.occupied(1),"delete confirmation")
	ui.delete_slot()
	check(not Ledger.occupied(1) and Ledger.occupied(0) and Ledger.occupied(2),"delete only chosen slot")
	ui.continue_last()
	check(is_instance_valid(game.hero),"continue recent valid record")
	check(not Prefs.bind_key("strike",KEY_A) and Prefs.bind_key("strike",KEY_F),"key conflict and remap")
	ui.open_page("settings")
	var sliders=ui.screen.find_children("*","HSlider",true,false)
	var test_volume=0.43 if is_equal_approx(sliders[1].value,0.42) else 0.42
	sliders[1].value=test_volume
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))),test_volume),"settings slider controls music bus")
	ui.play()
	var tracks=[]
	for ch in Ledger.db.chapters:
		var audio=load(ch.music)
		check(audio.get_length()>10 and audio.data.size()>10000 and not tracks.has(ch.music),"exploration audio "+str(ch.id))
		tracks.append(ch.music)
	var track=Audio.decks[Audio.current_deck]
	check(track.playing and track.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"live looping deck")
	game.enter("tide_chamber")
	check(Audio.current.ends_with("boss.wav"),"boss music fade in")
	game.boss.hurt(9999,1,false)
	check(Audio.current==tracks[0],"boss death restores exploration music")
	game.enter("tide_forest")
	check(game.hero.get_child(0).shape.size.y==49,"resized player collider")
	for id in Ledger.db.items:
		var tex=load(Ledger.db.items[id].icon)
		var edge=96 if Ledger.db.items[id].has("attack") else 32
		check(tex and tex.get_size()==Vector2(edge,edge),"PNG icon "+id)
	for id in ["sword","spear","staff","bow","axe"]:
		Ledger.receive(id)
		Ledger.use_item(id)
		game.hero.art.sync_mount()
		var expected_path="res://assets/bows/bow.png" if id=="bow" else Ledger.db.items[id].icon
		check(game.hero.art.mount.texture.resource_path==expected_path,"weapon mount "+id)
		if id in ["staff","bow"]:
			var foe=get_tree().get_nodes_in_group("foes").filter(func(e):return e.get_parent()==game.room)[0]
			game.hero.position=foe.position-Vector2(82,0)
			game.hero.cd.clear()
			game.hero.busy=0
			var target_hp=foe.hp
			game.hero.attack("strike")
			for i in 28: await get_tree().physics_frame
			check(foe.hp<target_hp,"ranged hit "+id)
	var mount=game.hero.art.mount.texture
	var defense=Ledger.stat("def")
	Ledger.receive("helm")
	Ledger.use_item("helm")
	game.hero.art.sync_mount()
	check(Ledger.stat("def")>defense and game.hero.art.mount.texture==mount,"armor stats independent of weapon mount")
	ui.open_page("bag")
	check(ui.page=="bag" and ui.screen.find_children("*","TextureRect",true,false).size()>5,"inventory icons rendered")
	ui.pending_item="salve"
	var quantity=Ledger.s.bag.salve
	ui.open_page("discard")
	game.close_page()
	check(Ledger.s.bag.salve==quantity,"cancel discard preserves stack")
	ui.open_page("discard")
	press("确认丢弃")
	check(Ledger.s.bag.salve==quantity-1,"confirmed discard removes one")
	var gold=Ledger.s.gold
	Ledger.sell("helm")
	check(Ledger.s.gold>gold and not Ledger.s.gear.has("头盔"),"sell equipped final copy")
	game.checkpoint()
	var contents=Ledger.s.bag.duplicate()
	Ledger.reset()
	check(Ledger.restore() and Ledger.s.gear["武器"]=="axe" and Ledger.s.bag==contents,"persistent gear and items")
	Ledger.s.bag={"salve":9900}
	check(Ledger.stacks().size()==100 and not Ledger.receive("helm"),"100 slots and full message")
	for i in 3: Ledger.delete_slot(i)
	game.to_title()
	check(press("退出游戏"),"exit menu activation")
	print("UPGRADE RESULT ",failures)
	if failures>0: get_tree().quit(failures)
