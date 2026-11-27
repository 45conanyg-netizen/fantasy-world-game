extends "res://scripts/enemy.gd"
var marks=[]
var burst=0.0

func hurt(dmg,dir,crit):
	super.hurt(dmg,dir,crit)
	if hp>0 and phase==1 and hp*2<=cfg.hp:
		phase=2
		burst=.76
		state="Attack"
		move_id=""
		left=burst
		cooldown=1.1
		feedback.emit(position-Vector2(0,92),"星阵共鸣 · Ⅱ",Color("#e8d4ff"))

func begin_cast():
	super.begin_cast()
	marks=[target,target+face*65] if phase==1 else [target-63,target,target+63]

func release_move():
	state="Attack"
	left=.55
	if move_id=="sigil":
		for x in marks:
			if absf(hero.position.x-x)<29 and absf(hero.position.y-position.y)<54: hero.hurt(attack_power(3),face)
	else:
		var count=(2 if phase==1 else 3) if move_id=="fan" else (3 if phase==1 else 4)
		for i in count:
			var shot=preload("res://scripts/astral_shot.gd").new()
			shot.caster=self
			shot.hero=hero
			shot.mode=move_id
			shot.index=i
			shot.face=face
			shot.power=cfg.atk
			shot.position=position+Vector2(17*face,-34)
			get_parent().add_child(shot)

func _physics_process(dt):
	burst=maxf(0,burst-dt)
	super._physics_process(dt)
	if burst>0 and hp>0: art.action="lamp"
	elif state=="Cast" and move_id=="fan": art.action="open"
	elif state=="Attack" and move_id=="fan" and left<.14: art.action="idle"

func _draw():
	if state=="Death":
		var progress=clampf(1-left/.52,0,1)
		for i in 14:
			var sparkle=Vector2(0,-48)+Vector2.RIGHT.rotated(i*TAU/14)*(15+progress*48)
			draw_circle(sparkle,2,Color(1,.9,.65,1-progress))
		return
	var c=Color("#c8a2ff")
	if phase==2:
		draw_set_transform(Vector2(0,-2),0,Vector2(1,.28))
		draw_arc(Vector2.ZERO,60,0,TAU,45,c,2)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if burst>0: draw_arc(Vector2(0,-50),18+(1-burst/.76)*76,0,TAU,48,c,4)
	if state not in ["Cast","Attack"]: return
	if move_id=="sigil":
		for x in marks:
			draw_set_transform(Vector2(x-position.x,-2),0,Vector2(1,.28))
			draw_circle(Vector2.ZERO,29,Color("#b388ff66"))
			draw_arc(Vector2.ZERO,29,0,TAU,32,c,2)
			if state=="Attack": draw_line(Vector2.ZERO,Vector2(0,-180),Color("#fff3d7"),5)
	elif move_id=="lamp":
		draw_circle(Vector2(face*20,-65),13+sin(Time.get_ticks_msec()*.012)*4,Color("#ecd39988"))
