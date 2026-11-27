extends Node
var failures=0
var game
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures+=1
func button(text_value):
	for b in game.ui.screen.find_children("*","Button",true,false):
		if b.text==text_value and not b.disabled:
			b.pressed.emit()
			return true
	return false
func go_gate():
	game.hero.position.x=game.room.config.gate
	game.interact()
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("verify")
func verify():
	seed(73031)
	Ledger.slot_paths[0]="user://emerald-integration-qa.json"
	Ledger.save_path=Ledger.slot_paths[0]
	game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	if "--reload-emerald" in OS.get_cmdline_user_args():
		game.resume_save()
		check(Ledger.s.map=="emerald_altar" and Ledger.s.unlocked==[1,2,3,4] and Ledger.s.dew_quest==2,"new process restores map, quest, fourth chapter")
		check(Ledger.s.cat_collection.size()==4 and Ledger.s.cat_pending.is_empty() and Ledger.s.bag.get("prism_coat",0)>0,"new process restores four unique awards")
		Ledger.delete_slot(0)
		get_tree().quit(failures)
		return
	game.start_new()
	game.enter("emerald_entrance")
	check(Ledger.s.map=="tide_forest","chapter three gated")
	var legacy=Ledger.s.duplicate(true)
	for key in ["cat_collection","cat_pending","cat_fighting","bag_order","dew_quest"]: legacy.erase(key)
	legacy.cleared=[1,2]
	legacy.gold=164
	var f=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	game.ui.choose_chapter(3)
	game.ui.load_slot(0)
	check(Ledger.s.map=="emerald_entrance" and Ledger.s.gold==164 and Ledger.s.bag.sword==1,"legacy slot enters chapter three")
	var ch=Ledger.db.chapters[2]
	check(Audio.current==ch.music and Audio.decks[Audio.current_deck].playing,"forest score playing")
	var forest_audio=load(ch.music)
	var boss_audio=load(ch.boss_music)
	check(forest_audio.get_length()>10 and boss_audio.get_length()>10 and forest_audio.data!=boss_audio.data,"two different looping scores")
	for score in [forest_audio,boss_audio]:
		var peak=0
		for i in range(0,score.data.size()-1,254): peak=maxi(peak,absi(score.data.decode_s16(i)))
		check(peak>1800,"audible score "+score.resource_path)
	check(Ledger.db.forest.rare==["tail_spear","star_staff","cat_crown","prism_coat"] and Ledger.db.forest.common==["moss_sword","feather_bow","vine_axe","leaf_helm","moss_coat"],"explicit item ownership")
	for key in Ledger.db.forest.common+Ledger.db.forest.rare+["dew","mana","ration"]:
		var img=load(Ledger.db.items[key].icon).get_image()
		check(img.get_size()==(Vector2i(96,96) if Ledger.db.items[key].has("attack") else Vector2i(32,32)) and img.get_pixel(0,0).a<.01 and img.get_used_rect().has_area(),"transparent icon "+key)
	game.hero.position.x=game.room.config.npc
	game.interact()
	check(button("接取委托") and Ledger.s.dew_quest==1,"merchant quest acceptance")
	check(button("购买与出售"),"merchant shop opens")
	var old=Ledger.s.gold
	game.ui.trade("mana")
	check(Ledger.s.gold==old-Ledger.db.items.mana.price and Ledger.s.bag.mana==1 and not Ledger.buy("spear"),"supply purchase, stock boundary")
	Ledger.s.gold=0
	check(not Ledger.buy("ration"),"insufficient coins")
	Ledger.s.gold=old
	for id in ["moss","moth","vine"]:
		var entries=Ledger.db.mobs[id].drops.map(func(d):return d[0])
		check(entries==Ledger.db.forest.common+["dew"],"strict ordinary drop pool "+id)
		for i in 140: Ledger.award(id)
	check(Ledger.db.forest.common.size()==5 and Ledger.db.forest.rare.size()==4 and Ledger.db.mobs.cat.drops.is_empty(),"exact five and four; boss never calls common pool")
	for id in Ledger.db.forest.common:
		check(Ledger.s.bag.get(id,0)>0 and not Ledger.buy(id),"sampled ordinary drop "+id)
		Ledger.use_item(id)
		check(Ledger.s.gear.get(Ledger.db.items[id].slot)==id,"equipped "+id)
	Ledger.use_item("moss_sword")
	var count=Ledger.s.bag.moss_sword
	game.ui.shop_mode(true)
	game.ui.trade("moss_sword")
	check(game.ui.page=="confirm_sale" and Ledger.s.bag.moss_sword==count,"sale waits for confirmation")
	button("取消")
	check(Ledger.s.bag.moss_sword==count,"cancel preserves quantity")
	game.ui.trade("moss_sword")
	old=Ledger.s.gold
	check(button("确认出售") and Ledger.s.bag.moss_sword==count-1 and Ledger.s.gold==old+Ledger.db.items.moss_sword.sell,"confirmed sale pays coins")
	Ledger.s.bag.moss_sword=1
	check(not Ledger.sell("moss_sword") and not Ledger.sell("dew"),"protected equipped copy and quest items")
	game.ui.open_page("npc")
	old=Ledger.s.gold
	count=Ledger.s.bag.salve
	check(button("交付露珠") and Ledger.s.dew_quest==2 and Ledger.s.bag.salve==count+2 and Ledger.s.gold==old+65,"five dew quest payout")
	game.ui.open_page("bag")
	var cells=game.ui.screen.find_children("*","Button",true,false).filter(func(n):return n.get_script()==load("res://scripts/bag_cell.gd"))
	check(cells.size()==100,"100 interactive cells")
	var first=Ledger.slots()[0][0]
	cells[99]._drop_data(Vector2.ZERO,{"forest_bag_cell":0})
	check(Ledger.slots()[99][0]==first,"drag to final cell")
	var old_bag=Ledger.s.bag.duplicate()
	Ledger.s.bag={"salve":145}
	Ledger.sort_bag()
	Ledger.swap_slots(1,0)
	check(Ledger.slots()[0]==["salve",46] and Ledger.slots()[1]==["salve",99],"partial stack position is movable")
	Ledger.s.bag=old_bag
	Ledger.sort_bag()
	game.ui.play()
	go_gate()
	check(Ledger.s.map=="emerald_path" and game.room.config.spawns.size()==5,"path portal and real enemy spawns")
	go_gate()
	var b=game.boss
	var h=game.hero
	check(b.cfg.name=="炫彩猫娘" and b.move_set().map(func(m):return m.name)==["猫尾攻击","绒毛护盾","猫吼功"],"altar encounter has exactly three skills")
	check(Audio.current==ch.boss_music and Audio.decks[Audio.current_deck].playing,"boss crossfade active")
	h.position=b.position+Vector2(30,0)
	b.face=1
	b.step=0
	b.begin_cast()
	check(b.move_id=="tail" and b.state=="Cast" and b.left>.5,"tail warning")
	old=Ledger.s.hp
	h.position.y-=43
	b.release_move()
	check(Ledger.s.hp==old,"jump evades tail")
	h.position.y+=43
	h.immune=0
	b.release_move()
	check(Ledger.s.hp<old and h.recoil>0,"tail deals damage and knockback")
	b.begin_cast()
	b.release_move()
	var health=b.hp
	b.hurt(10,1,false)
	check(health-b.hp==maxi(1,2-b.cfg.def) and b.shield_time>0,"shield reduces damage by 80 percent")
	b._physics_process(2.41)
	health=b.hp
	b.hurt(10,1,false)
	check(health-b.hp==maxi(1,16-b.cfg.def) and b.weak_time>0,"shield expiry creates vulnerability")
	b.step=2
	b.begin_cast()
	b.release_move()
	var wave=game.room.get_child(-1)
	old=Ledger.s.hp
	h.position=wave.position+Vector2(0,-47)
	h.immune=0
	wave._physics_process(.01)
	check(Ledger.s.hp==old,"jump evades traveling roar")
	h.position=wave.position
	wave._physics_process(.01)
	check(Ledger.s.hp<old,"traveling roar hits at ground level")
	b.hurt(200,1,false)
	check(b.phase==2 and b.hp>0,"phase two below half")
	var restored_bag=Ledger.s.bag.duplicate()
	var restored_gear=Ledger.s.gear.duplicate()
	Ledger.s.bag={"salve":9900}
	Ledger.s.gear={}
	Ledger.s.gold=100
	check(not Ledger.buy("ration") and Ledger.s.gold==100,"full bag transaction is atomic")
	b.hurt(9999,1,false)
	check(Ledger.s.cat_pending.size()==1 and Ledger.s.cat_collection.is_empty() and Ledger.s.unlocked==[1,2,3,4],"full bag reserves reward and unlocks chapter four")
	check(Audio.current==ch.music and Ledger.restore() and Ledger.s.cat_pending.size()==1,"pending award survives reload")
	game.resume_save()
	check(game.boss==null,"defeated altar remains clear after load")
	Ledger.s.bag=restored_bag
	Ledger.s.gear=restored_gear
	h=game.hero
	h.position.x=150
	game.interact()
	check(button("领取箱中奖励") and Ledger.s.cat_collection.size()==1,"claim from altar interface")
	for i in 3:
		check(button("重复挑战"),"start rematch")
		b=game.boss
		check(b.hp==b.cfg.hp and b.phase==1 and b.step==0 and b.recharge.is_empty() and Ledger.s.gear==restored_gear and Audio.current==ch.boss_music,"fresh boss and preserved equipment")
		b.hurt(9999,1,false)
		check(Ledger.s.cat_collection.size()==i+2 and Ledger.s.cat_pending.is_empty(),"new unique award")
		game.hero.position.x=150
		game.interact()
	for id in Ledger.db.forest.rare:
		check(id in Ledger.s.cat_collection and Ledger.s.bag.get(id,0)==1 and not Ledger.buy(id),"exclusive collected "+id)
		Ledger.use_item(id)
		check(Ledger.s.gear.get(Ledger.db.items[id].slot)==id,"wearable boss reward "+id)
	button("重复挑战")
	old=Ledger.s.gold
	game.boss.hurt(9999,1,false)
	check(Ledger.s.cat_collection.size()==4 and Ledger.s.gold==old+Ledger.db.forest.completion_gold+Ledger.db.mobs.cat.gold,"post-collection currency")
	go_gate()
	check(game.ui.page=="complete" and game.checkpoint(),"chapter exit and persistent checkpoint")
	print("EMERALD RESULT ",failures)
	get_tree().quit(failures)
