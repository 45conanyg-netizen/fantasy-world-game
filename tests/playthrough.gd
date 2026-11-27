extends Node
# Walk the whole route under the normal physics loop, without assigning HP, position or quest flags.
var game
var tick := 0
var mode := "npc"
var at_tick := 0
func _ready():
	seed(2101)
	Ledger.save_path="user://route_%s.json"%Time.get_ticks_usec()
	game=load("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	game.start_new()
func change(next):
	print("ROUTE ",tick," ",next)
	mode=next
	at_tick=tick
func walk(x):
	var delta_x=x-game.hero.position.x
	for k in ["left","right"]: Input.action_release(k)
	if absf(delta_x)>3:
		Input.action_press("right" if delta_x>0 else "left")
func _physics_process(_dt):
	tick+=1
	if tick>9000 or game.hero.dead:
		print("FAIL route ",mode," hero ",game.hero.position," HP ",Ledger.s.hp)
		finish(1)
		return
	var h=game.hero
	match mode:
		"npc","deliver":
			walk(game.room.config.npc)
			if absf(h.position.x-game.room.config.npc)<12:
				game.interact()
				game.quest_action()
				game.close_page()
				change("hunt" if mode=="npc" else "gate")
		"hunt","boss":
			var target=null
			for foe in get_tree().get_nodes_in_group("foes"):
				if foe.hp<=0 or foe.get_parent()!=game.room: continue
				if target==null or absf(foe.position.x-h.position.x)<absf(target.position.x-h.position.x): target=foe
			if target:
				walk(target.position.x)
				if absf(target.position.x-h.position.x)<33:
					for key in ["pulse","breaker","strike"]:
						h.attack(key)
			if mode=="hunt" and Ledger.s.kills>=Ledger.db.quest.target: change("deliver")
			if mode=="boss" and Ledger.s.boss_down: change("exit")
		"gate","exit":
			walk(game.room.config.gate)
			if absf(h.position.x-game.room.config.gate)<24:
				game.interact()
				if mode=="gate" and Ledger.s.map=="tide_chamber": change("boss")
				elif mode=="exit" and 1 in Ledger.s.cleared:
					print("PASS physics playthrough through chapter beacon, HP ",Ledger.s.hp)
					finish(0)
func finish(status):
	for suffix in ["",".bak"]:
		if FileAccess.file_exists(Ledger.save_path+suffix): DirAccess.remove_absolute(Ledger.save_path+suffix)
	get_tree().quit(status)
