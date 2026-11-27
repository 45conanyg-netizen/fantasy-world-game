extends Node
var failures := 0
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures += 1
func _ready():
	var m = load("res://scenes/maps/tide_forest.tscn").instantiate()
	add_child(m)
	var p = load("res://scenes/player/warrior.tscn").instantiate()
	p.position = Vector2(192,230)
	p.world_width = m.config.width
	m.add_child(p)
	for i in 45: await get_tree().physics_frame
	check(p.is_on_floor() and abs(p.position.y-262)<1,"floor collision")
	Input.action_press("jump")
	Input.action_press("right")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	for i in 38: await get_tree().physics_frame
	Input.action_release("right")
	for i in 30: await get_tree().physics_frame
	check(p.position.x>270 and p.is_on_floor() and abs(p.position.y-224)<1,"jump onto upper platform")
	get_tree().quit(failures)
