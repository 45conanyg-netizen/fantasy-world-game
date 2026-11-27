extends "res://tests/emerald_route.gd"
func press_button(words):
	for b in game.ui.screen.find_children("*","Button",true,false):
		if b.text==words and not b.disabled:
			b.pressed.emit()
			return
func academy_finished():
	mode="finished"
	super.finish(0)

func emerald_finished():
	press_button("前往星辉魔法学院")
	change("academy")

func _physics_process(dt):
	if mode!="academy":
		super._physics_process(dt)
		return
	tick+=1
	var h=game.hero
	if h.dead or tick>22000:
		print("FAIL academy route ",Ledger.s.map," ",h.position," ",Ledger.s.runes)
		get_tree().quit(1)
		return
	if tick%12==7: Input.action_release("jump")
	while Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats.str+=1
	if Ledger.s.hp<Ledger.stat("hp")*.6:
		for id in ["salve","c2_potion1","c2_potion0"]: Ledger.use_item(id)
	var nearby=null
	for f in get_tree().get_nodes_in_group("foes"):
		if f.hp>0 and f.get_parent()==game.room and (nearby==null or absf(f.position.x-h.position.x)<absf(nearby.position.x-h.position.x)): nearby=f
	if nearby:
		walk(nearby.position.x)
		if absf(nearby.position.x-h.position.x)<38:
			for key in ["pulse","breaker","strike"]: h.attack(key)
	elif Ledger.s.map=="academy_vault":
		var i=int(Ledger.s.runes)
		var p=Ledger.db.academy.rune_positions[i]
		walk(p[0])
		if game.academy_target()==str(i):
			game.interact()
			if Ledger.s.runes==3:
				print("PASS four chapters via physics movement, jump, combat and rune interactions. ",tick)
				academy_finished()
		elif absf(h.position.x-p[0])<12 and h.is_on_floor() and tick%12==0: Input.action_press("jump")
	else:
		walk(game.room.config.gate)
		if absf(h.position.x-game.room.config.gate)<18:
			game.interact()
			if game.ui.page=="observatory": press_button("前往星辰秘库")
