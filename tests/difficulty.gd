extends "res://tests/lab.gd"

func run():
	Ledger.slot_paths[0]="user://difficulty-qa-%d.json"%Time.get_ticks_usec()
	world=load("res://scenes/main/main.tscn").instantiate()
	add_child(world)
	for mode in ["easy","normal","hard"]:
		var index=["easy","normal","hard"].find(mode)
		var enemy_multiplier=[[1.0,1.0,1.0],[1.2,1.15,1.15],[1.45,1.3,1.3]][index]
		var hero_multiplier=[1.0,.9,.8][index]
		var xp_multiplier=[1.0,.9,.75][index]
		world.ui.new_slot(0) if index==0 else world.ui.open_page("difficulty")
		check(button(["简单","普通","困难"][index]),"create through menu "+mode)
		var initial=Ledger.s.stats
		Ledger.s.bag["qa_gear"]=1
		Ledger.db.items.qa_gear={"stats":{"str":3,"int":2,"atk":7,"def":5,"hp":9,"mp":4}}
		Ledger.s.gear={"武器":"qa_gear"}
		var base=[84+initial.str*2,4+initial.str,1,25+initial.int*3]
		var gear=[15,10,5,10]
		for i in 4:
			check(Ledger.stat(["hp","atk","def","mp"][i])==roundi(base[i]*hero_multiplier)+gear[i],"hero base and equipment "+mode+" "+str(i))
		Ledger.s.bag.erase("qa_gear")
		Ledger.s.gear={"武器":"sword"}
		Ledger.db.items.erase("qa_gear")
		var before=Ledger.s.xp
		Ledger.award("foam")
		check(Ledger.s.xp-before==roundi(10*xp_multiplier),"actual XP award "+mode)
		var previous={}
		for chapter in range(1,7):
			var lower=[]
			for tier in ["normal","elite","boss"]:
				var records=[]
				for id in Ledger.balance.profiles:
					var p=Ledger.balance.profiles[id]
					if p.chapter!=chapter or p.tier!=tier: continue
					var count=Ledger.balance.lives.get(id,[{}]).size()
					for life in range(1,count+1):
						var values=[]
						var config=Ledger.enemy_cfg(id,life)
						for i in 3:
							var key=["hp","atk","def"][i]
							var baseline=Ledger.enemy_value(id,key,life,"easy")
							check(config[key]==roundi(baseline*enemy_multiplier[i]),"single multiplier "+mode+" "+id+" "+str(life)+" "+key)
							values.append(config[key])
						records.append(values)
						print("STATS|%s|%d|%s|%s|%d|%d|%d|%d"%[mode,chapter,tier,id,life,values[0],values[1],values[2]])
				var max_values=[]
				for i in 3:
					var values=records.map(func(v):return v[i])
					if previous.has(tier): check(values.min()>previous[tier][i],"strict chapter growth "+mode+" "+str(chapter)+" "+tier+" "+str(i))
					if not lower.is_empty(): check(values.min()>lower[i] or (chapter==1 and i==2 and values.min()==0),"tier ordering "+mode+" "+str(chapter)+" "+tier+" "+str(i))
					max_values.append(values.max())
				previous[tier]=max_values
				lower=max_values
		Ledger.s.cleared=[1,2,3,4,5]
		Ledger.s.runes=3
		Ledger.s.dean_won=true
		Ledger.s.lab_quest=2
		Ledger.s.flash_kills=3
		Ledger.s.bean_life=1
		world.enter("lab_cloud")
		var bean=world.boss
		check(bean.hp==Ledger.enemy_value("bean","hp"),"spawn bean first life "+mode)
		bean.hurt(9999,1,false)
		check(bean.phase==2 and bean.hp==Ledger.enemy_value("bean","hp",2) and bean.cfg.atk==Ledger.enemy_value("bean","atk",2),"live bean transformation "+mode)
		for map_id in Ledger.db.sun.maps.slice(0,3):
			for entry in Ledger.db.maps[map_id].spawns: Ledger.s.sun.fallen.append(Ledger.sun_token(map_id,entry[1]))
		world.enter("sun_core")
		var god=world.boss
		for life in range(1,4):
			var expected=roundi(roundi(Ledger.enemy_value("sol","hp",life,"easy")*.5)*enemy_multiplier[0])
			check(god.hp==Ledger.enemy_value("sol","hp",life) and god.shield==expected,"live goddess HP and shield "+mode+" "+str(life))
			god.state="Cast"
			god.hurt(9999,1,false)
			check(god.state==("Weak" if life==1 else "Cast"),"preserve shield behavior "+mode+" "+str(life))
			if life<3: god.hurt(9999,1,false)
		world.hero.immune=100
		for i in 120: await get_tree().physics_frame
		check(god.position.y<247,"goddess still flying "+mode)
		world.checkpoint()
		world.resume_save()
		check(Ledger.s.difficulty==mode and world.boss.phase==3 and world.boss.shield==0,"difficulty and broken shield survive reload "+mode)
	var legacy=Ledger.s.duplicate(true)
	legacy.erase("difficulty")
	legacy.sun.hp=162
	legacy.sun.shield=0
	var file=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	world.resume_save()
	check(Ledger.s.difficulty=="easy" and world.boss.hp==roundi(162.0*Ledger.enemy_value("sol","hp",3)/325) and world.boss.shield==0,"legacy save uses easy and retains proportional boss damage")
	Ledger.delete_slot(0)
	print("DIFFICULTY RESULT ",failures)
	get_tree().quit(failures)
