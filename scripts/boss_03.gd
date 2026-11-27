extends "res://scripts/enemy.gd"
var shield_time=0.0
var weak_time=0.0
var recharge={}
var shimmer=0.0

func begin_cast():
	var skill=move_set()[step%move_set().size()]
	if recharge.get(skill.id,0)>0: return
	super.begin_cast()
	recharge[move_id]=left+skill.cd
	cooldown=left+0.85
	if move_id=="shield": cooldown=left+skill.duration+skill.weak+.25

func release_move():
	state="Attack"
	left=.34
	match move_id:
		"tail":
			var dx=(hero.position.x-position.x)*face
			if dx>=-4 and dx<=cfg.reach and absf(hero.position.y-position.y)<25: hero.hurt(cfg.atk,face)
		"shield":
			shield_time=move_set()[1].duration
			left=shield_time
		"roar":
			var wave=preload("res://scripts/prism_wave.gd").new()
			wave.position=position+Vector2(15*face,0)
			wave.face=face
			wave.power=attack_power(2)
			wave.hero=hero
			get_parent().add_child(wave)

func _physics_process(dt):
	shimmer+=dt
	for id in recharge: recharge[id]=maxf(0,recharge[id]-dt)
	if weak_time>0:
		weak_time=maxf(0,weak_time-dt)
	if shield_time>0 and state!="Death":
		shield_time=maxf(0,shield_time-dt)
		if shield_time==0:
			weak_time=move_set()[1].weak
			state="Hurt"
			left=weak_time
			feedback.emit(position-Vector2(0,80),"绒盾散开 · 虚弱",Color("#ffdb91"))
	super._physics_process(dt)
	if state=="Cast": art.action="windup" if move_id!="shield" else "shield"

func hurt(dmg,dir,crit):
	var adjusted=maxi(1,roundi(dmg*(.2 if shield_time>0 else (1.6 if weak_time>0 else 1.0))))
	super.hurt(adjusted,dir,crit)

func _draw():
	if cfg.is_empty() or state=="Death": return
	if state=="Cast":
		if move_id!="shield":
			draw_arc(Vector2(face*19,-28),12+sin(shimmer*14)*3,0,TAU,20,Color("#fce1ff"),2)
	if state=="Attack" and move_id=="tail":
		draw_set_transform(Vector2(0,-8),0,Vector2(face,.42))
		draw_arc(Vector2.ZERO,cfg.reach,-1.2,.24,30,Color("#f8bbff"),5)
	if shield_time>0 or (state=="Cast" and move_id=="shield"):
		for i in 16:
			var a=shimmer*1.5+i*TAU/16
			var center=Vector2(cos(a)*47,-46+sin(a)*50)
			draw_circle(center,6,Color.from_hsv(float(i)/16,.35,1,.78))
		draw_arc(Vector2(0,-45),47,0,TAU,48,Color("#e2c1ff"),1.6)
