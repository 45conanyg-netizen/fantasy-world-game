extends "res://tests/lab.gd"

func wait_frames(n):
	for i in n: await get_tree().physics_frame

func capture_sun(id):
	if capture:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/FantasyWorld/tools/sun/"+id+".png")

func live():
	return world.room.get_children().filter(func(n):return n is CharacterBody2D and n!=world.hero and n.hp>0)

func run():
	var args=OS.get_cmdline_user_args()
	capture="--capture" in args
	Ledger.slot_paths=["user://sun-independent-verification.json","user://sun-independent-b.json","user://sun-independent-c.json"]
	Ledger.save_path=Ledger.slot_paths[0]
	world=load("res://scenes/main/main.tscn").instantiate()
	add_child(world)
	if "--resume" in args:
		world.resume_save()
		check(Ledger.s.sun.won and Ledger.s.sun.credits and world.ui.page=="" and world.boss==null,"fresh process restores victory without replay")
		check(Ledger.s.sun.collected.size()==5 and Ledger.s.sun.waiting.is_empty(),"all five collection flags persist")
		Ledger.delete_slot(0)
		get_tree().quit(failures)
		return
	seed(6006)
	world.start_new()
	world.enter("sun_field")
	check(Ledger.s.chapter==1,"fifth chapter required")
	var legacy=Ledger.s.duplicate(true)
	legacy.cleared=[1,2,3,4,5]
	legacy.dean_won=true
	legacy.runes=3
	legacy.lab_quest=2
	legacy.flash_kills=3
	legacy.erase("sun")
	var file=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	world.ui.choose_chapter(6)
	world.ui.load_slot(0)
	var ch=Ledger.db.chapters[5]
	check(Ledger.s.map=="sun_field" and Ledger.s.unlocked==[1,2,3,4,5,6],"legacy chapter five slot enters finale")
	check(Ledger.db.maps.values().filter(func(m):return m.get("chapter",1)==6).size()==4 and Ledger.db.chapters.size()==6,"exactly four rooms and six chapters")
	for path in [ch.music,ch.boss_music,Ledger.db.sun.ending_music]:
		var track=load(path)
		var peak=0
		for j in range(0,track.data.size()-1,514): peak=maxi(peak,absi(track.data.decode_s16(j)))
		check(peak>2000 and track.get_length()>10,"audible score "+path)
	check(Audio.current==ch.music and Audio.decks[Audio.current_deck].playing,"field music playback")
	await capture_sun("field-play")
	interact(180)
	check(button("购买与出售"),"Dario opens original shop")
	Ledger.s.gold=0
	world.ui.trade("mana")
	check(world.ui.page=="confirm_buy" and button("确认交易") and Ledger.last_issue!="" and Ledger.s.gold==0,"confirm purchase and insufficient gold")
	Ledger.s.gold=100
	world.ui.trade("mana")
	check(button("确认交易") and Ledger.s.bag.mana==1 and Ledger.s.gold==90,"purchase credits inventory and debits gold")
	world.ui.shop_mode(true)
	world.ui.trade("mana")
	check(button("确认交易") and Ledger.s.bag.get("mana",0)==0 and Ledger.s.gold>90,"confirmed sale")
	world.ui.play()
	for id in ["bloom","wisp","idol"]:
		check(Ledger.db.mobs[id].drops.map(func(d):return d[0])==Ledger.db.sun.normal,"normal drop pool "+id)
	for id in Ledger.db.sun.normal+Ledger.db.sun.rare:
		var tex=load(Ledger.db.items[id].icon)
		check(tex.get_size()==(Vector2(96,96) if Ledger.db.items[id].has("attack") else Vector2(32,32)) and tex.get_image().get_pixel(0,0).a<.1,"transparent weapon icon "+id)
	for id in ["sun_field","sun_gallery","sun_altar"]:
		var c=world.room.config
		check(Ledger.s.map==id and Ledger.sun_remaining(id)==live().size(),"encounter "+id)
		interact(c.gate)
		check(Ledger.s.map==id,"exit locked "+id)
		if id=="sun_altar":
			check(live().size()==3 and live().all(func(n):return n.cfg.name=="神女护卫" and n.active),"three active guards at once")
			await capture_sun("altar-play")
			for n in live():
				for j in 2:
					n.begin_cast()
					n.release_move()
				check(n.sequence==2,"two guard moves "+n.kind)
			live()[0].hurt(9999,1,false)
			world.resume_save()
			check(live().size()==2 and Ledger.sun_remaining(id)==2,"defeated guard stays dead after reload")
			world.enter("sun_core")
			check(world.room.config.area==2,"core denies early entry")
		for n in live(): n.hurt(9999,1,false)
		check(Ledger.sun_remaining(id)==0,"gate opens after every target "+id)
		interact(c.gate)
	var b=world.boss
	check(b.kind=="sol" and Audio.current==ch.boss_music,"boss entry and score")
	world.hero.immune=999
	await wait_frames(95)
	for life in range(1,4):
		check(b.phase==life and b.hp==Ledger.enemy_value("sol","hp",life) and b.shield==Ledger.sun_shield(life),"full independent HP and shield "+str(life))
		var x=b.position.x
		for i in 3:
			b.step=i
			b.begin_cast()
			check(b.move_name==Ledger.db.move_sets.sun[(life-1)*3+i].name and b.state=="Cast","wind-up "+b.move_name)
			b.release_move()
			var effects=world.room.get_children().filter(func(n):return n.get_script()==preload("res://scripts/sun_attack.gd"))
			check(not effects.is_empty(),"spawn attack "+b.move_name)
			var fx=effects[-1]
			if fx.mode in ["star","pillar","judgment"]: world.hero.position=fx.position
			elif fx.mode=="ray": world.hero.position=fx.position+Vector2(fx.face*16,23)
			else: world.hero.position=fx.position+Vector2(0,23)
			var prev=Ledger.s.hp
			world.hero.immune=0
			fx.wait=0
			fx._physics_process(.015)
			check(Ledger.s.hp<prev,"damage collision "+b.move_name)
			world.hero.immune=999
			Ledger.s.hp=Ledger.stat("hp")
		if life==3:
			await capture_sun("flight-play")
			var player=world.hero
			var saved_bag=Ledger.s.bag.duplicate()
			var saved_gear=Ledger.s.gear.duplicate()
			var collected=Ledger.s.sun.collected.duplicate()
			var ward=b.shield
			for weapon in Ledger.db.sun.normal+Ledger.db.sun.rare:
				Ledger.receive(weapon)
				Ledger.use_item(weapon)
				var ranged=Ledger.db.items[weapon].attack.get("shot","")!=""
				player.position=b.position+Vector2(-47 if ranged else -17,0)
				player.facing=1
				player.busy=0
				player.cd.clear()
				player.attack("strike")
				for projectile in world.room.get_children():
					if projectile.get_script()==preload("res://scripts/weapon_shot.gd"):
						for n in 16:
							projectile._physics_process(1.0/60)
							if projectile.is_queued_for_deletion(): break
				check(b.shield<ward,"player hits airborne form with "+weapon)
				b.shield=ward
			Ledger.s.bag=saved_bag
			Ledger.s.gear=saved_gear
			Ledger.s.sun.collected=collected
			var low=false
			var stayed=true
			for i in 240:
				await get_tree().physics_frame
				stayed=stayed and b.position.y<251 and b.position.x>=25 and b.position.x<=world.hero.world_width-25
				low=low or b.position.y>=218
			check(stayed and low and not is_equal_approx(x,b.position.x),"sustained flight through casts and reachable lows")
		var hp=b.hp
		b.hurt(18,1,false)
		var shield=b.shield
		world.checkpoint()
		world.resume_save()
		b=world.boss
		world.hero.immune=999
		check(b.hp==hp and b.shield==shield and b.phase==life,"midfight restoration "+str(life))
		await wait_frames(95)
		b.begin_cast()
		b.hurt(9999,1,false)
		check(b.shield==0 and b.hp==hp and (b.state=="Weak" if life==1 else b.state=="Cast"),"shield break behavior "+str(life))
		if life==1:
			check(is_equal_approx(b.left,3.0),"three second vulnerability")
			await capture_sun("weak-play")
			await wait_frames(185)
			check(b.state!="Weak","weakness ends")
		if life==3:
			for k in Ledger.db.sun.normal:
				if k not in Ledger.s.sun.collected: Ledger.receive(k)
			Ledger.s.bag={"salve":9900}
			Ledger.s.gear={}
		b.hurt(9999,1,false)
		if life<3:
			var after=b.hp
			b.hurt(9999,1,false)
			check(world.boss==b and b.state=="Transition" and b.hp==after and b.shield>0 and not Ledger.s.sun.won,"invulnerable transition in place")
			await wait_frames(90)
	check(Ledger.s.sun.won and Ledger.s.cleared==[1,2,3,4,5,6] and Ledger.s.unlocked==[1,2,3,4,5,6],"permanent game completion, no seventh chapter")
	check(Ledger.s.sun.waiting.get("sun_spear")==1 and Ledger.s.sun.waiting.get("sun_staff")==1,"both guaranteed rewards protected with full bag")
	await wait_frames(95)
	check(world.ui.page=="ending" and Audio.current==Ledger.db.sun.ending_music,"ending follows descent, ending music plays")
	for j in 7: world.ui.advance_film()
	check(world.ui.page=="title" and Ledger.s.sun.story and Ledger.s.sun.credits,"six memories return directly to the title after saving")
	world.resume_save()
	Ledger.s.bag.salve-=198
	world.ui.open_page("rewards")
	check(button("领取奖励") and Ledger.s.sun.waiting.is_empty(),"claim both delayed rewards")
	for k in Ledger.db.sun.rare:
		Ledger.use_item(k)
		world.hero.art.sync_mount()
		check(world.hero.art.mount.texture.resource_path==Ledger.db.items[k].icon and Ledger.s.gear["武器"]==k,"held weapon switches "+k)
		Ledger.unequip("武器")
	world.checkpoint()
	check(Ledger.valid(Ledger.read_slot(Ledger.save_path)),"final save valid")
	print("SUN SUITE failures=",failures)
	get_tree().quit(failures)
