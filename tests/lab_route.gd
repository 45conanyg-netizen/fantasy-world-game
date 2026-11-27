extends "res://tests/academy_route.gd"
func academy_finished():
	press_button("前往星种研究所")
	change("lab")
func _physics_process(dt):
	if mode=="lab_depart":
		tick+=1
		walk(game.room.config.gate)
		if absf(game.hero.position.x-game.room.config.gate)<15:
			game.interact()
			change("lab")
		return
	if mode!="lab":
		super._physics_process(dt)
		return
	tick+=1
	var h=game.hero
	if h.dead or tick>23000:
		print("FAIL lab physics route ",Ledger.s.map," ",h.position," ",Ledger.s.lab_quest," kills ",Ledger.s.flash_kills)
		get_tree().quit(1)
		return
	while Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats.str+=1
	for id in Ledger.db.forest.rare:
		if Ledger.s.bag.get(id,0)>0 and id!="star_staff": Ledger.use_item(id)
	if Ledger.s.hp<Ledger.stat("hp")*.65:
		for id in ["salve","c2_potion1","c2_potion0"]: Ledger.use_item(id)
	var c=game.room.config
	var goal=c.gate
	var enemy=null
	for f in get_tree().get_nodes_in_group("foes"):
		if f.get_parent()==game.room and f.hp>0 and (enemy==null or absf(f.position.x-h.position.x)<absf(enemy.position.x-h.position.x)): enemy=f
	if c.area==0 and Ledger.s.lab_quest<2:
		goal=c.npc
		if absf(h.position.x-goal)<16:
			game.interact()
			press_button("接取委托" if Ledger.s.lab_quest==0 else "交付三个头颅")
			game.ui.play()
			if Ledger.s.lab_quest==1:
				change("lab_depart")
				return
	elif enemy:
		goal=enemy.position.x
		if absf(h.position.x-goal)<36:
			for action in ["pulse","breaker","strike"]: h.attack(action)
	elif c.area==1 and Ledger.s.lab_quest==1:
		goal=24 if Ledger.s.bag.get("flash_head",0)>=3 else 1002
		if goal==24 and h.position.x<40: game.interact()
	elif absf(h.position.x-goal)<20:
		game.interact()
		if game.ui.page=="complete":
			print("PASS five chapters continuous physics route, elite kills ",Ledger.s.flash_kills," level ",Ledger.s.level," tick ",tick)
			lab_finished()
	walk(goal)

func lab_finished():
	mode="finished"
	super.finish(0)

