extends "res://scripts/enemy.gd"
signal transformed
var changing=0.0
func _ready():
	super._ready()
	if Ledger.s.bean_life==2: second_life()
func second_life():
	phase=2
	cfg=Ledger.enemy_cfg(kind,phase)
	hp=int(cfg.hp)
	step=0
	left=0
	cooldown=1.05
	state="Idle"
	move_id=""
	move_name=""
	remove_child(art)
	art.queue_free()
	art=preload("res://scripts/figure.gd").new()
	art.kind="cloud"
	art.facing=face
	add_child(art)
func hurt(dmg,dir,crit):
	if changing>0 or state=="Death": return
	if phase==1 and maxi(1,dmg-int(cfg.def))>=hp:
		Audio.enemy_hit()
		velocity=Vector2.ZERO
		second_life()
		changing=.92
		Ledger.s.bean_life=2
		transformed.emit()
		feedback.emit(position-Vector2(0,88),"核心重启 · 第二条生命",Color("#9af4ff"))
		Audio.cue("equip")
		queue_redraw()
	else: super.hurt(dmg,dir,crit)
func _physics_process(dt):
	if changing>0:
		changing=maxf(0,changing-dt)
		art.modulate.a=1-changing*.70
		queue_redraw()
		return
	super._physics_process(dt)
func release_move():
	state="Attack"
	left=.4
	var count=1
	if phase==2 and move_id in ["cube","pad"]: count=2
	for i in count:
		var fx=preload("res://scripts/lab_effect.gd").new()
		fx.caster=self
		fx.life_index=phase
		fx.mode=move_id
		fx.hero=hero
		fx.face=face
		fx.power=cfg.atk
		fx.enhanced=phase==2
		fx.offset=i*.21
		fx.position=Vector2(target+i*face*54,position.y) if move_id=="pad" else position+Vector2(face*12,-26 if move_id=="cube" else 0)
		get_parent().add_child(fx)
func _draw():
	if changing>0:
		for i in 3: draw_arc(Vector2(0,-45),8+fmod((1-changing)*95+i*20,64),0,TAU,36,Color("#94f1ff"),2)
	elif state=="Cast":
		if move_id=="pad":
			draw_set_transform(Vector2(target-position.x,-2),0,Vector2(1,.2))
			draw_arc(Vector2.ZERO,30,0,TAU,24,Color("#ffeeae"),2)
		else: super._draw()
