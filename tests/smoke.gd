extends Node
var failures := 0
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures+=1

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	Ledger.save_path="user://test_%s.json"%Time.get_ticks_usec()
	var game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	check(game.ui.page=="title","title scene")
	game.start_new()
	var h=game.hero
	check(h.world_width==1840 and game.camera.is_current(),"forest camera and bounds")
	h.position.x=160
	game.interact()
	check(game.ui.page=="npc","NPC interaction")
	game.quest_action()
	game.close_page()
	var foe=get_tree().get_nodes_in_group("foes")[0]
	h.position=foe.position-Vector2(20,0)
	var before=foe.hp
	h.attack("strike")
	check(foe.hp<before,"directional melee hit")
	h.busy=0
	h.attack("breaker")
	check(Ledger.s.mp==Ledger.stat("mp")-5 and h.cd.breaker>0,"skill cost and cooldown")
	var mana=Ledger.s.mp
	h.busy=0
	h.attack("breaker")
	check(Ledger.s.mp==mana,"cooldown prevents duplicate cast")
	for i in 3:
		get_tree().get_nodes_in_group("foes")[i].hurt(900,1,false)
	check(Ledger.s.kills==3 and Ledger.s.level>1 and Ledger.s.points>0,"loot, quest kills and level")
	game.allocate("str")
	check(Ledger.s.stats.str==7,"attribute allocation")
	var gold=Ledger.s.gold
	game.purchase("coat")
	game.item_action("coat")
	check(Ledger.s.gear.get("衣服")=="coat" and Ledger.s.gold==gold-14 and Ledger.stat("def")>=3,"shop, bag, equip")
	h.position.x=160
	game.ui.play()
	game.interact()
	game.quest_action()
	game.close_page()
	h.position.x=1760
	game.interact()
	check(Ledger.s.map=="tide_chamber" and is_instance_valid(game.boss),"quest unlocks boss room")
	var b=game.boss
	h=game.hero
	h.position=b.position-Vector2(22,0)
	for i in 3: await get_tree().physics_frame
	check(b.active,"encounter begins")
	b.hurt(125,1,false)
	check(b.phase==2,"half-health phase transition")
	for i in 4:
		b.step=i
		b.begin_cast()
		check(b.state=="Cast" and b.move_id==b.move_set()[i].id,"telegraph "+b.move_id)
		h.immune=0
		var hp=Ledger.s.hp
		b.release_move()
		if i in [0,2]: check(Ledger.s.hp<hp,"boss hit "+b.move_id)
		if i==1: check(b.get_parent().get_child(-1).get_script()==load("res://scripts/orb.gd"),"water projectile spawned")
	b.hurt(500,1,false)
	check(Ledger.s.boss_down and Ledger.s.bag.get("pearl",0)==1,"boss death and unique item")
	h.position.x=672
	game.interact()
	check(game.ui.page=="complete" and 1 in Ledger.s.cleared,"chapter completed")
	game.return_forest()
	game.hero.hurt(99999,1)
	check(game.hero.dead,"player death")
	game.revive()
	check(not game.hero.dead and Ledger.s.hp==Ledger.stat("hp"),"respawn")
	var record=Ledger.s.duplicate(true)
	Ledger.reset()
	check(Ledger.restore() and Ledger.s.cleared==record.cleared and Ledger.s.gear==record.gear and Ledger.s.pos==record.pos,"disk save/load round trip")
	var f=FileAccess.open(Ledger.save_path,FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	check(Ledger.restore() and Ledger.load_note!="","recover corrupted primary from backup")
	var future=record.duplicate(true)
	future.version=99
	check(not Ledger.valid(future),"reject invalid version")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(Ledger.save_path+suffix)
	print("CAMPAIGN TEST FINISHED failures=",failures)
	get_tree().quit(failures)
