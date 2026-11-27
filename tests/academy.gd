extends Node
var world
var failures=0
var visual=false
func check(ok,name):
	print("PASS " if ok else "FAIL ",name)
	if not ok: failures+=1
func click(name):
	for b in world.ui.screen.find_children("*","Button",true,false):
		if b.text==name and not b.disabled:
			b.pressed.emit()
			return true
	return false
func act(x,y=262):
	world.hero.position=Vector2(x,y)
	world.interact()
func rune(i):
	var p=Ledger.db.academy.rune_positions[i]
	act(p[0],p[1])
func snap(id):
	if visual:
		for i in (48 if id=="dome-play" else 12): await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/FantasyWorld/tools/academy/"+id+".png")
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func run():
	visual="--capture" in OS.get_cmdline_user_args()
	Ledger.slot_paths[0]="user://academy-verification.json"
	Ledger.save_path=Ledger.slot_paths[0]
	world=load("res://scenes/main/main.tscn").instantiate()
	add_child(world)
	if "--restore-academy" in OS.get_cmdline_user_args():
		world.resume_save()
		check(Ledger.s.map=="academy_vault" and Ledger.s.runes==3 and 5 in Ledger.s.unlocked,"fresh process portal and unlock")
		check(Ledger.s.dean_collection.size()==4 and Ledger.s.page_quest==2 and Ledger.s.gear.get("衣服")=="a_gown","fresh process equipment quest and collection")
		Ledger.delete_slot(0)
		get_tree().quit(failures)
		return
	world.start_new()
	world.enter("academy_gate")
	check(Ledger.s.map=="tide_forest","chapter requires forest victory")
	Ledger.s.cleared=[1,2,3]
	world.checkpoint()
	var legacy=Ledger.s.duplicate(true)
	for field in ["dean_won","dean_fighting","dean_collection","dean_pending","page_quest","found_pages","runes"]: legacy.erase(field)
	var file=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	world.ui.choose_chapter(4)
	world.ui.load_slot(0)
	var a=Ledger.db.academy
	var ch=Ledger.db.chapters[3]
	check(Ledger.s.map=="academy_gate" and Audio.current==ch.music,"chapter entry from selector")
	check(a.common.size()==5 and a.rare.size()==4 and Ledger.db.mobs.dean.drops.is_empty(),"nine exclusive equipment entries")
	for id in a.common+a.rare:
		var img=load(Ledger.db.items[id].icon).get_image()
		check(img.get_size()==(Vector2i(96,96) if Ledger.db.items[id].has("attack") else Vector2i(32,32)) and img.get_pixel(0,0).a<.01 and img.get_used_rect().has_area(),"transparent PNG "+id)
	for path in [ch.music,ch.boss_music]:
		var audio=load(path)
		var peak=0
		for i in range(0,audio.data.size()-1,512): peak=maxi(peak,absi(audio.data.decode_s16(i)))
		check(audio.get_length()>10 and peak>2000,"audible recording "+path)
	world.enter("academy_vault")
	check(Ledger.s.map=="academy_gate","vault blocked before victory")
	await snap("gate-play")
	act(190)
	check(world.ui.page=="npc" and click("接取委托"),"librarian quest")
	world.ui.play()
	act(460,213)
	check(Ledger.s.bag.get("a_page",0)==1,"exploration page received")
	act(460,213)
	check(Ledger.s.bag.a_page==1,"page pickup not repeatable")
	for id in ["book","spark","golem"]:
		var m=Ledger.db.mobs[id]
		var pool=m.drops.map(func(d):return d[0]).filter(func(k):return k!="a_page")
		check(pool==a.common,"ordinary equipment pool "+id)
		world.spawn_enemy(id,480)
		var foe=world.room.get_child(-1)
		world.hero.position=foe.position+Vector2(18,0)
		foe.face=1
		foe.begin_cast()
		foe.release_move()
		if id!="golem": check(world.room.get_child(-1).variant==id,"projectile "+id)
		else: check(world.hero.immune>0,"golem heavy hit")
		foe.hurt(99999,1,false)
		check(foe.state=="Death","death "+id)
	for i in 200: Ledger.award("book")
	for id in a.common:
		check(Ledger.s.bag.get(id,0)>0,"random ordinary reward "+id)
		Ledger.use_item(id)
		check(id in Ledger.s.gear.values(),"wear "+id)
	var old=Ledger.s.gold
	act(190)
	check(click("交付五张书页") and Ledger.s.page_quest==2 and Ledger.s.gold==old+85 and Ledger.s.bag.mana==2,"quest rewards and record")
	world.ui.play()
	act(world.room.config.gate)
	var b=world.boss
	var h=world.hero
	check(b.cfg.name=="星辉院长" and b.move_set().size()==3 and Audio.current==ch.boss_music,"dean entry music and moves")
	h.position=b.position-Vector2(94,0)
	await snap("dome-play")
	for stage in [1,2]:
		if stage==2:
			b.hurt(b.hp-int(b.cfg.hp/2)+int(b.cfg.def),1,false)
			check(b.hp*2==b.cfg.hp and b.phase==2 and b.burst>0,"phase at exactly half")
		for j in 3:
			b.step=j
			b.begin_cast()
			check(b.state=="Cast" and b.left>0 and b.cooldown>0,"telegraph "+b.move_name)
			h.immune=0
			var n=world.room.get_child_count()
			b.release_move()
			if j==1: check(b.marks.size()==stage+1 and h.immune>0,"rune detonation")
			else:
				var total=stage+(1 if j==0 else 2)
				check(world.room.get_child_count()==n+total,"projectile count "+b.move_name)
				var shot=world.room.get_child(n)
				if j==2:
					shot._physics_process(.1)
					check(not shot.launched,"orbit before homing")
				shot.age=1.4
				shot.position=h.position-Vector2(0,23)
				shot._physics_process(.01)
				check(shot.launched and h.immune>0,"projectile hits "+b.move_name)
	var keep=Ledger.s.bag.duplicate()
	var worn=Ledger.s.gear.duplicate()
	Ledger.s.bag={"mana":9900}
	Ledger.s.gear={}
	b.hurt(99999,1,false)
	check(Ledger.s.dean_won and Ledger.s.dean_pending.size()==1 and 4 not in Ledger.s.cleared and 5 not in Ledger.s.unlocked and Audio.current==ch.music,"victory opens vault only; full bag reserved")
	world.resume_save()
	check(world.boss==null and Ledger.s.dean_pending.size()==1,"pending and defeated state restored")
	Ledger.s.bag=keep
	Ledger.s.gear=worn
	act(world.room.config.gate)
	click("领取箱中奖励")
	check(Ledger.s.dean_collection.size()==1,"claim pending reward")
	click("前往星辰秘库")
	act(a.tablet)
	check(world.ui.page=="tablet","read tablet")
	world.ui.play()
	await snap("vault-play")
	rune(0)
	rune(2)
	check(Ledger.s.runes==0 and 5 not in Ledger.s.unlocked,"wrong order resets")
	rune(0)
	act(24)
	for i in 4:
		act(world.room.config.gate)
		click("重新挑战")
		b=world.boss
		check(b.hp==b.cfg.hp and b.phase==1 and b.step==0 and Ledger.s.runes==1 and Audio.current==ch.boss_music,"clean rematch preserves puzzle")
		old=Ledger.s.gold
		b.hurt(99999,1,false)
		if i==3: check(Ledger.s.gold==old+95+b.cfg.gold,"post-collection coins")
	for id in a.rare:
		check(Ledger.s.bag.get(id,0)==1 and id in Ledger.s.dean_collection,"unique reward "+id)
		Ledger.use_item(id)
		check(id in Ledger.s.gear.values(),"boss equipment "+id)
	act(world.room.config.gate)
	click("前往星辰秘库")
	rune(1)
	check(Ledger.s.runes==2 and 5 not in Ledger.s.unlocked,"moon alone insufficient")
	rune(2)
	check(world.ui.page=="complete" and Ledger.s.runes==3 and 5 in Ledger.s.unlocked,"central array portal and chapter five")
	world.ui.play()
	rune(0)
	check(Ledger.s.runes==3 and world.checkpoint(),"portal stays open")
	print("ACADEMY RESULT ",failures)
	get_tree().quit(failures)
