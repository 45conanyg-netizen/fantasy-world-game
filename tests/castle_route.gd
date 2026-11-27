extends "res://tests/playthrough.gd"
# Continue the existing physics route at the first beacon, with normal gear, HP and MP.
func finish(status):
	if status!=0 or mode=="finished":
		super.finish(status)
		return
	game.enter("castle_court")
	game.checkpoint()
	change("castle")

func _physics_process(dt):
	if mode!="castle":
		super._physics_process(dt)
		return
	tick+=1
	if game.hero.dead or tick>20000:
		print("FAIL continuous castle route ",Ledger.s.map," HP ",Ledger.s.hp)
		super.finish(1)
		return
	while Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats.str+=1
	if Ledger.s.hp<Ledger.stat("hp")/2:
		for id in ["c2_potion1","c2_potion0","salve"]: Ledger.use_item(id)
	var h=game.hero
	var destination=game.room.config.gate
	var target=null
	for enemy in get_tree().get_nodes_in_group("foes"):
		if enemy.get_parent()!=game.room or enemy.hp<=0: continue
		if target==null or absf(enemy.position.x-h.position.x)<absf(target.position.x-h.position.x): target=enemy
	if target!=null:
		destination=target.position.x
		if absf(destination-h.position.x)<32:
			for key in ["pulse","breaker","strike"]: h.attack(key)
	walk(destination)
	if target==null and absf(h.position.x-destination)<24:
		game.interact()
		if game.ui.page=="complete" and 2 in Ledger.s.cleared:
			print("PASS continuous first and second chapters, Lv ",Ledger.s.level," HP ",Ledger.s.hp," tick ",tick)
			castle_finished()

func castle_finished():
	mode="finished"
	super.finish(0)

