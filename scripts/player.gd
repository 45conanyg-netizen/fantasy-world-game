extends CharacterBody2D
signal fell
signal feedback(at:Vector2, words:String, color:Color)
var art = preload("res://scripts/figure.gd").new()
var facing := 1
var busy := 0.0
var immune := 0.0
var recoil := 0.0
var regen := 0.0
var buffer := 0.0
var grace := 0.0
var dead := false
var cd := {}
var world_width := 640.0

func _ready():
	collision_layer = 2
	collision_mask = 1
	var hit = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(24,49)
	hit.shape = shape
	hit.position.y = -24.5
	add_child(hit)
	add_child(art)

func _physics_process(dt):
	if dead: return
	busy = maxf(0,busy-dt)
	immune = maxf(0,immune-dt)
	for k in cd: cd[k] = maxf(0,cd[k]-dt)
	regen += dt
	if regen>=1.5:
		regen = 0
		Ledger.s.mp = mini(Ledger.stat("mp"),Ledger.s.mp+1)
	var axis = Input.get_axis("left","right")
	if axis!=0: facing = int(sign(axis))
	grace = 0.10 if is_on_floor() else maxf(0,grace-dt)
	buffer = 0.12 if Input.is_action_just_pressed("jump") else maxf(0,buffer-dt)
	velocity.y = minf(520,velocity.y+850*dt)
	if buffer>0 and grace>0:
		velocity.y = -352
		buffer = 0
		grace = 0
	velocity.x = axis*145+recoil
	recoil = move_toward(recoil,0,750*dt)
	move_and_slide()
	position.x = clampf(position.x,9,world_width-9)
	art.facing = facing
	if busy<=0:
		art.action = "run" if axis else "idle"
		if not is_on_floor(): art.action = "jump" if velocity.y<0 else "fall"
	for k in ["strike","breaker","pulse"]:
		if Input.is_action_just_pressed(k): attack(k)
	if position.y>360: die()

func attack(id):
	if busy>0 or cd.get(id,0)>0 or dead: return
	var weapon=Ledger.db.items.get(Ledger.s.gear.get("武器",""),{})
	var skill=weapon.get("attack",{"mp":0,"cd":0.4,"mult":0.6,"reach":28,"shot":""})
	if id!="strike":
		if id not in Ledger.s.skills: return
		skill = Ledger.db.skills[id]
	if Ledger.s.mp<skill.mp: return
	Ledger.s.mp -= skill.mp
	var cooldown_multiplier := 4.0 / 3.0 if id != "strike" and Ledger.s.difficulty == "hard" else 1.0
	cd[id] = skill.cd * cooldown_multiplier
	busy = 0.20
	art.skill_id = id
	art.action = "attack" if id=="strike" else "cast"
	Audio.cue("swing")
	if skill.get("shot","")!="":
		var projectile=preload("res://scripts/weapon_shot.gd").new()
		projectile.magic=skill.shot=="magic"
		projectile.solar=projectile.magic and id=="strike" and Ledger.s.gear.get("武器","")=="sun_staff"
		projectile.direction=facing
		projectile.distance=skill.reach
		projectile.damage=roundi((Ledger.stat("atk")+(Ledger.stat("int") if projectile.magic else 0))*skill.mult)
		projectile.position=position+Vector2(facing*13,-25)
		if id=="strike" and skill.shot=="arrow":
			art.facing=facing
			art.sync_mount()
			var release_point=art.mount.position+Vector2(2*facing,0)
			projectile.position=get_parent().to_local(art.to_global(release_point))
		get_parent().add_child(projectile)
		return
	for foe in get_tree().get_nodes_in_group("foes"):
		var offset = foe.global_position-global_position
		if offset.y < -48 or offset.y > foe.get_node("CollisionShape2D").shape.size.y+12 or absf(offset.x)>skill.reach: continue
		if id!="pulse" and offset.x*facing < -7: continue
		var crit = randf()<minf(0.48,0.04+Ledger.stat("luk")*0.008+Ledger.stat("dex")*0.003)
		var dmg = roundi(Ledger.stat("atk")*skill.mult*(1.65 if crit else 1))
		foe.hurt(dmg,facing,crit)

func hurt(raw,dir):
	if immune>0 or dead: return
	var dmg = maxi(1,raw-Ledger.stat("def"))
	Ledger.s.hp = maxi(0,Ledger.s.hp-dmg)
	feedback.emit(position-Vector2(0,30),str(-dmg),Color("#ffab94"))
	immune = 0.65
	recoil = dir*125
	art.flash = 0.17
	busy = 0.15
	art.action = "hurt"
	if Ledger.s.hp<=0: die()

func die():
	if dead: return
	dead = true
	art.action = "death"
	fell.emit()
