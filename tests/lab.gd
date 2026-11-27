extends Node
var world
var failures=0
var capture=false
func check(ok,name):
	print("PASS " if ok else "FAIL ",name)
	if not ok: failures+=1
func button(words):
	for b in world.ui.screen.find_children("*","Button",true,false):
		if b.text==words and not b.disabled:
			b.pressed.emit()
			return true
	return false
func interact(x):
	world.hero.position=Vector2(x,261)
	world.interact()
func find_foe(id):
	for f in world.room.get_children():
		if f is CharacterBody2D and f!=world.hero and f.kind==id and f.hp>0: return f
	return null
func snap(id):
	if capture:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/FantasyWorld/tools/lab/"+id+".png")
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	capture="--capture" in args
	Ledger.slot_paths[0]="user://ch5-independent-verification.json"
	Ledger.save_path=Ledger.slot_paths[0]
	world=load("res://scenes/main/main.tscn").instantiate()
	add_child(world)
	if "--reload-lab" in args:
		world.resume_save()
		check(Ledger.s.map=="lab_cloud" and Ledger.s.bean_life==0 and 6 in Ledger.s.unlocked and world.boss==null,"cross-process chapter and boss state")
		check(Ledger.s.lab_quest==2 and Ledger.s.flash_kills==3 and Ledger.s.bag.get("flash_head",0)==0,"cross-process delivered inventory")
		Ledger.delete_slot(0)
		get_tree().quit(failures)
		return
	world.start_new()
	world.enter("lab_lobby")
	check(Ledger.s.map=="tide_forest","chapter five locked before four")
	var legacy=Ledger.s.duplicate(true)
	legacy.cleared=[1,2,3,4]
	legacy.runes=3
	legacy.dean_won=true
	for k in ["lab_quest","flash_kills","heads_waiting","bean_life"]: legacy.erase(k)
	var file=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	world.ui.choose_chapter(5)
	world.ui.load_slot(0)
	var ch=Ledger.db.chapters[4]
	check(Ledger.s.map=="lab_lobby" and Ledger.s.lab_quest==0 and Ledger.s.unlocked==[1,2,3,4,5],"legacy chapter four slot enters lab")
	check(Ledger.db.maps.values().filter(func(v):return v.get("chapter",1)==5).size()==3,"three zones")
	for audio in [ch.music,ch.boss_music]:
		var track=load(audio)
		var peak=0
		for n in range(0,track.data.size()-1,514): peak=maxi(peak,absi(track.data.decode_s16(n)))
		check(track.get_length()>10 and peak>1800,"non-silent score "+audio)
	check(Audio.current==ch.music and Audio.decks[Audio.current_deck].playing,"exploration playback")
	await snap("lobby-play")
	interact(188)
	check(button("接取委托") and Ledger.s.lab_quest==1,"Robert contract")
	check(button("购买与出售"),"Robert opens shop")
	Ledger.s.gold=0
	world.ui.trade("mana")
	check(Ledger.s.bag.get("mana",0)==0 and Ledger.last_issue!="","insufficient funds")
	Ledger.s.gold=50
	world.ui.trade("mana")
	check(Ledger.s.bag.mana==1 and Ledger.s.gold==40,"purchase and debit")
	Ledger.receive("lab_chip")
	world.ui.shop_mode(true)
	world.ui.trade("lab_chip")
	check(world.ui.page=="confirm_sale" and button("确认出售") and Ledger.s.gold==48,"material sale")
	world.ui.play()
	interact(world.room.config.gate)
	check(Ledger.s.map=="lab_hall","lobby to hall")
	interact(world.room.config.gate)
	world.enter("lab_cloud")
	check(Ledger.s.map=="lab_hall","door and direct scene guards")
	for id in ["probe","gel","warden"]:
		var m=find_foe(id)
		world.hero.position=m.position+Vector2(15,0)
		world.hero.immune=0
		m.face=1
		m.begin_cast()
		m.release_move()
		check(world.hero.immune>0,"attack "+id)
		m.hurt(5,1,false)
		check(m.state=="Hurt","hit reaction "+id)
		m.hurt(99999,1,false)
		check(m.state=="Death" and not Ledger.db.mobs[id].has("guaranteed_item"),"ordinary defeat "+id)
	var elite=find_foe("flash")
	check(not elite.boss and elite.cfg.name=="黄色闪光","named non-boss elite")
	world.hero.position=elite.position+Vector2(40,0)
	elite.face=1
	elite.begin_cast()
	elite._physics_process(.01)
	check(elite.move_id=="sound" and elite.art.action=="laugh","belly laugh telegraph")
	elite.release_move()
	var wave=world.room.get_child(-1)
	check(wave.mode=="sound" and wave.power==elite.cfg.atk,"single sonic effect")
	world.hero.immune=0
	world.hero.position=wave.position-Vector2(40,0)
	wave._physics_process(.16)
	check(world.hero.immune==0,"behind the wave is safe")
	world.hero.position=wave.position+Vector2(40,0)
	wave._physics_process(.02)
	check(world.hero.immune>0,"wave hits forward")
	elite._physics_process(.6)
	check(elite.art.action!="laugh","returns to idle after laugh")
	var bag=Ledger.s.bag.duplicate()
	var gear=Ledger.s.gear.duplicate()
	Ledger.s.bag={"mana":9900}
	Ledger.s.gear={}
	check(not Ledger.buy("salve") and Ledger.last_issue=="背包已满","full bag purchase blocked")
	elite.hurt(99999,1,false)
	check(Ledger.s.flash_kills==1 and Ledger.s.heads_waiting==1,"one guaranteed head held when full")
	world.hero.position=Vector2(85,261)
	for i in 530: await get_tree().physics_frame
	check(find_foe("flash")!=null,"fixed elite respawns on timer")
	Ledger.s.bag=bag
	Ledger.s.gear=gear
	interact(24)
	interact(188)
	check(Ledger.s.bag.flash_head==1 and Ledger.s.heads_waiting==0 and not button("交付三个头颅"),"recover reserved head, one insufficient")
	check(not Ledger.sell("flash_head"),"quest token protected")
	world.ui.play()
	for n in [2,3]:
		interact(world.room.config.gate)
		find_foe("flash").hurt(99999,1,false)
		check(Ledger.s.bag.flash_head==n and Ledger.s.flash_kills==n,"one head per kill "+str(n))
		interact(world.room.config.gate)
		check(Ledger.s.map=="lab_hall","kills alone do not unlock")
		interact(24)
	world.checkpoint()
	world.resume_save()
	check(Ledger.s.lab_quest==1 and Ledger.s.bag.flash_head==3,"quest progress reload")
	interact(188)
	check(button("交付三个头颅") and Ledger.s.lab_quest==2 and Ledger.s.bag.get("flash_head",0)==0,"consume three real tokens")
	world.ui.play()
	interact(world.room.config.gate)
	interact(world.room.config.gate)
	var b=world.boss
	check(b.phase==1 and b.cfg.name=="豆神" and b.art.kind=="bean" and Audio.current==ch.boss_music,"first life encounter")
	var room=world.room
	var hero=world.hero
	var place=b.position
	var player_pos=hero.position
	var gold=Ledger.s.gold
	for phase in [1,2]:
		check(b.move_set().size()==3,"three core skills")
		for i in 3:
			b.step=i
			b.begin_cast()
			var n=room.get_child_count()
			b.release_move()
			var fx=room.get_child(-1)
			check(fx.mode==["cube","pulse","pad"][i] and fx.enhanced==(phase==2) and room.get_child_count()-n==(2 if phase==2 and i!=1 else 1),"skill "+fx.mode+" form "+str(phase))
			Ledger.s.hp=Ledger.stat("hp")
			world.hero.immune=0
			if fx.mode=="pad": world.hero.position=fx.position
			elif fx.mode=="pulse": world.hero.position=fx.position+Vector2(10,0)
			else: world.hero.position=fx.position+Vector2(0,23)
			fx._physics_process(fx.offset+((.51 if phase==2 else .8) if fx.mode=="pad" else .03))
			check(world.hero.immune>0,"damage collision "+fx.mode+" life "+str(phase))
		if phase==1:
			player_pos=world.hero.position
			b.hurt(99999,1,false)
			check(world.room==room and world.hero==hero and hero.position==player_pos and b.position==place and b.hp==Ledger.enemy_value("bean","hp",2),"in-place transformation with full second HP")
			check(b.phase==2 and b.art.kind=="cloud" and Audio.current==ch.boss_music and Ledger.s.gold==gold and 5 not in Ledger.s.cleared and 6 not in Ledger.s.unlocked,"no premature reward or chapter clear")
			b.hurt(99999,1,false)
			check(b.hp==b.cfg.hp,"transform protected")
			world.resume_save()
			b=world.boss
			room=world.room
			check(b.phase==2 and Ledger.s.bean_life==2,"resume directly at second life")
	b.hurt(99999,1,false)
	check(5 in Ledger.s.cleared and 6 in Ledger.s.unlocked and Ledger.s.bean_life==0 and Audio.current==ch.music,"second life victory and music")
	interact(world.room.config.gate)
	check(button("再战豆神") and world.boss.phase==1 and Ledger.s.lab_quest==2 and 6 in Ledger.s.unlocked,"rechallenge preserves access")
	world.boss.hurt(99999,1,false)
	for i in 60: await get_tree().physics_frame
	world.boss.hurt(99999,1,false)
	check(world.checkpoint(),"final checkpoint")
	print("LAB RESULT ",failures)
	get_tree().quit(failures)
