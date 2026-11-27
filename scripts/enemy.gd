extends CharacterBody2D
signal defeated(id:String,at:Vector2)
signal feedback(at:Vector2, words:String, color:Color)
signal encounter(started:bool)
var kind := "foam"
var hero
var cfg: Dictionary
var hp := 1
var phase := 1
var state := "Idle"
var move_id := ""
var move_name := ""
var home := 0.0
var face := -1
var left := 0.0
var cooldown := 0.0
var step := 0
var active := false
var target := 0.0
var dash_end := 0.0
var art = preload("res://scripts/figure.gd").new()
var boss: bool: get = is_boss

func is_boss(): return Ledger.db.bosses.has(kind)

func move_set(): return Ledger.db.move_sets[Ledger.db.bosses[kind].moves]

func _ready():
	cfg = Ledger.enemy_cfg(kind)
	hp = int(cfg.hp)
	home = position.x
	add_to_group("foes")
	collision_layer = 4
	collision_mask = 1
	var hit = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(46,98) if boss else Vector2(30,40)
	hit.name="CollisionShape2D"
	hit.shape = shape
	hit.position.y = -shape.size.y/2
	add_child(hit)
	if kind in ["bat","retainer","hound","raven","guard","warlock","duchess"]:
		art.free()
		art=preload("res://scripts/castle_figure.gd").new()
	art.kind = kind
	add_child(art)

func _physics_process(dt):
	left -= dt
	cooldown -= dt
	velocity.y = minf(500,velocity.y+850*dt)
	if kind in ["bat","raven","moth","book","spark","probe"] and is_instance_valid(hero):
		var height=hero.position.y-13 if active else 234.0+sin(Time.get_ticks_msec()*.004)*8
		velocity.y=clampf((height-position.y)*3,-80,80)
	if state=="Death":
		if left<=0: queue_free()
		return
	if hero==null or not is_instance_valid(hero) or hero.dead: return
	var dx = hero.position.x-position.x
	var dy = absf(hero.position.y-position.y)
	if not active and absf(dx)<(345 if boss else 175):
		active = true
		if boss: encounter.emit(true)
	match state:
		"Cast":
			velocity.x = 0
			if left<=0: release_move()
		"Attack":
			velocity.x = 0
			if move_id=="rush":
				velocity.x = face*340
				if absf(dx)<24 and dy<34: hero.hurt(attack_power(3),face)
				if (position.x-dash_end)*face>=0: left=0
			if left<=0:
				state="Idle"
				velocity.x=0
		"Hurt":
			velocity.x = move_toward(velocity.x,0,500*dt)
			if left<=0: state="Idle"
		_:
			if active and not boss and absf(dx)>270: active=false
			if active:
				face = 1 if dx>=0 else -1
				var wanted = cfg.reach
				if boss and move_set()[step%move_set().size()].id not in ["sweep","tail"]: wanted=250
				if cooldown<=0 and absf(dx)<=wanted and (boss or dy<35):
					begin_cast()
				else:
					velocity.x = face*cfg.speed if absf(dx)>cfg.reach*0.72 else 0
					state = "Move" if velocity.x else "Idle"
			elif boss:
				state = "Idle"
				velocity.x=0
			else:
				var destination = home+sin(Time.get_ticks_msec()*0.0009+home)*34
				velocity.x = clampf((destination-position.x)*2,-24,24)
				if absf(velocity.x)>1: face=int(sign(velocity.x))
				state = "Move" if absf(velocity.x)>3 else "Idle"
	if kind in ["moss","vine"] and state=="Attack" and move_id=="bite": art.rotation=face*sin(left*10)*.12
	else: art.rotation=0
	if kind=="vine" and state=="Cast": art.rotation=-face*.11
	if cfg.has("castle_ai") and state=="Move": state="Chase" if active else "Patrol"
	move_and_slide()
	position.x = clampf(position.x,14,hero.world_width-14)
	art.facing = face
	art.action = state.to_lower()
	if state in ["Cast","Attack"] and boss: art.action = move_id
	queue_redraw()

func attack_power(extra):
	return Ledger.enemy_value(kind,"atk",phase,Ledger.s.difficulty,extra)

func begin_cast():
	state = "Cast"
	velocity.x = 0
	if boss:
		var skill = move_set()[step%move_set().size()]
		step += 1
		move_id = skill.id
		move_name = skill.name
		left = skill.wind*(Ledger.db.bosses[kind].fast_cast if phase==2 else 1.0)
		cooldown = left+skill.cd*(Ledger.db.bosses[kind].fast_recovery if phase==2 else 1.0)
	else:
		move_id = {"book":"orb","spark":"orb","warlock":"orb","moth":"orb","vine":"thorn","moss":"bounce","probe":"bounce"}.get(kind,"bite")
		left = cfg.delay
		cooldown = left+0.95
	target = hero.position.x
	dash_end = clampf(position.x+face*145,12,hero.world_width-12)

func release_move():
	state = "Attack"
	left = 0.24
	var dx = hero.position.x-position.x
	var dy = absf(hero.position.y-position.y)
	match move_id:
		"orb":
			var shot = preload("res://scripts/orb.gd").new()
			shot.variant=kind
			shot.crimson=kind in ["duchess","warlock"]
			shot.hero = hero
			shot.power = cfg.atk
			shot.position = position-Vector2(0,52 if boss else 25)
			shot.speed = (hero.position-Vector2(0,24)-shot.position).normalized()*151
			get_parent().add_child(shot)
		"thorn":
			if absf(hero.position.x-target)<22 and absf(target-position.x)<=cfg.reach+6 and dy<45: hero.hurt(cfg.atk,face)
		"bounce":
			velocity.y=-140
			if dx*face>=-4 and absf(dx)<=cfg.reach and dy<29: hero.hurt(cfg.atk,face)
		"rush": left=0.43
		"ring":
			if absf(hero.position.x-target)<=38 and dy<24: hero.hurt(attack_power(3),face)
		_:
			var reach = 62 if boss else float(cfg.reach)
			if dx*face>=-6 and absf(dx)<=reach and dy<32: hero.hurt(cfg.atk,face)

func refresh_difficulty():
	var previous_max=cfg.hp
	cfg=Ledger.enemy_cfg(kind,phase)
	hp=Ledger.scaled_remaining(hp,previous_max,cfg.hp)
	queue_redraw()

func hurt(dmg,dir,crit):
	if state=="Death": return
	Audio.enemy_hit()
	dmg=maxi(1,dmg-int(cfg.get("def",0)))
	hp = maxi(0,hp-dmg)
	art.flash = 0.13
	feedback.emit(position-Vector2(0,36),("暴击 " if crit else "")+str(dmg),Color("#ffdf8e") if crit else Color.WHITE)
	if hp==0:
		state = "Death"
		left = 0.52
		art.action = "death"
		var tween = create_tween()
		tween.tween_property(art,"modulate:a",0,0.5)
		if boss: encounter.emit(false)
		defeated.emit(kind,position)
	elif boss:
		if hp<cfg.hp*Ledger.db.bosses[kind].phase_at and phase==1:
			phase=2
			feedback.emit(position-Vector2(0,54),"虹光苏醒 · 二阶段" if kind=="cat" else "涨潮 · 二阶段",Color("#8af6e4"))
		if state in ["Idle","Move"]:
			state="Hurt"
			left=0.10
	else:
		state="Hurt"
		left=0.19
		velocity.x=dir*85
	queue_redraw()

func _draw():
	if cfg.is_empty() or state=="Death": return
	if not boss and (hp<cfg.hp or kind=="elite"):
		draw_rect(Rect2(-12,-54,24,2),Color("#2a3442"))
		draw_rect(Rect2(-12,-54,24.0*hp/cfg.hp,2),Color("#efa66c"))
	if state not in ["Cast","Attack"]: return
	var c = Color("#ffb96e") if state=="Cast" else Color("#95f9f3")
	if state=="Attack" and move_id=="thorn":
		draw_line(Vector2(target-position.x,0),Vector2(target-position.x+4,-43),Color("#98dc8c"),4)
	if move_id=="ring" and state=="Attack":
		draw_arc(Vector2(target-position.x,0),37,PI,TAU,18,c,3)
