extends "res://tests/lab_route.gd"

func lab_finished():
	press_button("前往太阳神殿")
	change("sun")

func _physics_process(dt):
	if mode!="sun":
		super._physics_process(dt)
		return
	tick+=1
	if Ledger.s.sun.won and game.ui.page=="title":
		print("PASS continuous six-chapter physics route and automatic ending, level ",Ledger.s.level," HP ",Ledger.s.hp," tick ",tick)
		mode="finished"
		finish(0)
		return
	if tick>36000 or game.hero.dead:
		print("FAIL final route ",Ledger.s.map," ",Ledger.s.sun," ",tick)
		finish(1)
		return
	while Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats.str+=1
	var h=game.hero
	if Ledger.s.hp<Ledger.stat("hp")*.7:
		for id in ["salve","ration","c2_potion1","c2_potion0"]: Ledger.use_item(id)
	if Ledger.s.bag.get("sun_sword",0)>0: Ledger.use_item("sun_sword")
	if Ledger.s.sun.won:
		Input.action_release("left")
		Input.action_release("right")
		return
	var foe=null
	for f in game.room.get_children():
		if f is CharacterBody2D and f!=h and f.hp>0 and (foe==null or absf(f.position.x-h.position.x)<absf(foe.position.x-h.position.x)): foe=f
	var goal=foe.position.x if foe else game.room.config.gate
	walk(goal)
	if foe and absf(goal-h.position.x)<39:
		h.facing=1 if goal>h.position.x else -1
		if foe.kind=="sol" and foe.phase==3 and foe.position.y<h.position.y-42 and h.is_on_floor() and tick%14==0: Input.action_press("jump")
		for key in ["pulse","breaker","strike"]: h.attack(key)
	elif not foe and absf(goal-h.position.x)<18: game.interact()
	if tick%14==5: Input.action_release("jump")
