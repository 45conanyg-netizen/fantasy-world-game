extends Node
var failures=0
var world
func check(ok,caption):
	print("PASS " if ok else "FAIL ",caption)
	if not ok: failures+=1
func foes():
	return get_tree().get_nodes_in_group("foes").filter(func(f):return f.get_parent()==world.room)
func exit_right():
	world.hero.position.x=world.room.config.gate
	world.interact()
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	seed(592)
	for i in 3: Ledger.slot_paths[i]="user://castle_test_%s_%d.json"%[Time.get_ticks_usec(),i]
	Ledger.save_path=Ledger.slot_paths[0]
	world=load("res://scenes/main/main.tscn").instantiate()
	add_child(world)
	world.start_new()
	world.enter("castle_court")
	check(Ledger.s.map=="tide_forest","chapter two locked for new save")
	world.enter("tide_chamber")
	world.boss.hurt(999,1,false)
	exit_right()
	check(Ledger.s.unlocked==[1,2],"first clear unlocks second")
	world.to_title()
	world.ui.open_page("chapters")
	var cards=world.ui.screen.find_children("*","Button",true,false)
	var second=cards.filter(func(b):return b.text=="进入章节")[1]
	check(not second.disabled,"chapter two card enabled")
	second.pressed.emit()
	world.ui.load_slot(0)
	check(Ledger.s.map=="castle_court" and Ledger.s.chapter==2,"chapter card and slot load")
	for t in 20: await get_tree().physics_frame
	check(Audio.current==Ledger.db.chapters[1].music and Audio.decks[Audio.current_deck].playing,"exploration music active")
	var seen=[]
	for area in 3:
		check(foes().size()==world.room.config.spawns.size(),"spawn points "+world.room.config.name)
		for f in foes():
			if f.kind not in seen: seen.append(f.kind)
			var before=f.hp
			world.hero.position=f.position-Vector2(20,0)
			world.hero.facing=1
			world.hero.busy=0
			world.hero.cd.clear()
			world.hero.attack("strike")
			check(f.hp<before,"normal player attack hits "+f.kind)
			f.hero.immune=0
			Ledger.s.hp=Ledger.stat("hp")
			f.face=-1
			f.begin_cast()
			f.release_move()
			if f.kind=="warlock":
				for t in 25: await get_tree().physics_frame
			check(Ledger.s.hp<Ledger.stat("hp"),"monster attack hits "+f.kind)
			f.hurt(999,1,false)
		exit_right()
	check(seen.size()==6,"six independent enemies fought")
	check(Ledger.s.map=="castle_throne" and Audio.current==Ledger.db.chapters[1].boss_music,"throne encounter switches music")
	world.hero.position.x=28
	world.interact()
	exit_right()
	check(Ledger.s.map=="castle_throne" and world.ui.page=="","sealed entrance and exit")
	var b=world.boss
	for phase in [1,2,3]:
		if phase>1: b.hurt(b.hp+b.cfg.def-int(b.cfg.hp*(0.6 if phase==2 else 0.25)),1,false)
		check(b.phase==phase,"HP threshold "+str(phase))
		for i in 2:
			world.hero.position=b.position+Vector2(23,0)
			world.hero.immune=0
			Ledger.s.hp=Ledger.stat("hp")
			b.face=1
			b.begin_cast()
			check(b.state=="Cast" and b.left>0 and b.cooldown>b.left,"windup "+b.move_name)
			b.release_move()
			for t in 18: await get_tree().physics_frame
			check(Ledger.s.hp<Ledger.stat("hp"),"damaging skill "+b.move_name)
	b.hurt(9999,1,false)
	check(Ledger.s.unlocked==[1,2,3] and 2 in Ledger.s.cleared and Audio.current==Ledger.db.chapters[1].music,"victory restores music and unlocks chapter three")
	check(Ledger.s.bag.get("c2_relic0",0)>0 and Ledger.s.bag.get("c2_relic3",0)>0,"guaranteed Boss drops collected")
	world.ui.open_page("bag")
	check(world.ui.screen.find_children("*","TextureRect",true,false).any(func(pic):return pic.texture and "assets/castle/items" in pic.texture.resource_path),"castle loot visible in bag")
	world.ui.play()
	exit_right()
	check(world.ui.page=="complete","victory exit unlocked")
	var count=0
	for id in Ledger.db.items:
		if not id.begins_with("c2_"): continue
		var item=Ledger.db.items[id]
		var texture=load(item.icon)
		check(texture and texture.get_size()==(Vector2(96,96) if Ledger.db.items[id].has("attack") else Vector2(32,32)) and texture.get_image().get_pixel(0,0).a==0,"transparent icon "+id)
		check(Ledger.db.mobs.values().any(func(m):return m.drops.any(func(drop):return drop[0]==id and drop[1]>0)),"drop table "+id)
		var bag=Ledger.s.bag.duplicate()
		check(Ledger.receive(id),"pickup "+id)
		if item.has("attack"): 
			Ledger.use_item(id)
			world.hero.art.sync_mount()
			var equipped_path="res://assets/bows/%s.png"%id if item.attack.shot=="arrow" else texture.resource_path
			check(world.hero.art.mount.texture.resource_path==equipped_path,"weapon equipped "+id)
		elif item.slot in ["衣服","头盔","饰品"]:
			Ledger.unequip(item.slot)
			var key=item.stats.keys()[0]
			var before=Ledger.stat(key)
			Ledger.use_item(id)
			check(Ledger.stat(key)==before+item.stats[key],"armor/accessory stats "+id)
		elif item.slot=="消耗品":
			Ledger.s.hp=1
			Ledger.s.mp=0
			Ledger.use_item(id)
			check(Ledger.s.hp>1 or Ledger.s.mp>0,"consumable "+id)
		world.checkpoint()
		var copy=Ledger.s.bag.duplicate()
		var equipment=Ledger.s.gear.duplicate()
		Ledger.reset()
		check(Ledger.restore() and Ledger.s.chapter==2 and Ledger.s.unlocked==[1,2,3] and Ledger.s.bag==copy and Ledger.s.gear==equipment,"save restore "+id)
		if item.slot in Ledger.s.gear: Ledger.unequip(item.slot)
		Ledger.s.bag=bag
		count+=1
	check(count==44,"all 44 items")
	world.resume_save()
	check(not is_instance_valid(world.boss) and Ledger.s.map=="castle_throne","completed castle reload")
	world.to_title()
	world.ui.open_page("chapters")
	var placeholders=world.ui.screen.find_children("*","Button",true,false).filter(func(button):return button.text=="开发中")
	check(placeholders.is_empty(),"six playable chapters with no future placeholders")
	Ledger.delete_slot(0)
	print("CASTLE RESULT ",failures)
	get_tree().quit(failures)
