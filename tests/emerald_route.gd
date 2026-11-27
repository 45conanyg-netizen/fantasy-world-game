extends "res://tests/castle_route.gd"
func castle_finished():
	game.enter("emerald_entrance")
	game.checkpoint()
	change("emerald")

func _physics_process(dt):
	if mode!="emerald":
		super._physics_process(dt)
		return
	tick+=1
	var h=game.hero
	if h.dead or tick>21000:
		print("FAIL forest physics route ",Ledger.s.map," ",h.position)
		get_tree().quit(1)
		return
	while Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats.str+=1
	if Ledger.s.hp<Ledger.stat("hp")*.6:
		for id in ["c2_potion1","c2_potion0","salve"]: Ledger.use_item(id)
	var target=null
	for f in get_tree().get_nodes_in_group("foes"):
		if f.hp>0 and f.get_parent()==game.room and (target==null or absf(f.position.x-h.position.x)<absf(target.position.x-h.position.x)): target=f
	var goal=game.room.config.gate if target==null else target.position.x
	walk(goal)
	if target!=null and absf(goal-h.position.x)<40:
		for key in ["pulse","breaker","strike"]: h.attack(key)
	if target==null and absf(goal-h.position.x)<22:
		game.interact()
		if game.ui.page=="complete":
			print("PASS continuous three chapter physics route Lv ",Ledger.s.level," HP ",Ledger.s.hp," tick ",tick)
			emerald_finished()

func emerald_finished():
	mode="finished"
	super.finish(0)
