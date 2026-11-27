extends "res://scripts/enemy.gd"

func move_set():
	var moves=Ledger.db.move_sets.blood
	return moves.slice((phase-1)*2,phase*2)

func hurt(dmg,dir,crit):
	super.hurt(dmg,dir,crit)
	if hp<=0: return
	var thresholds=Ledger.db.bosses[kind].thresholds
	var next=3 if hp<=cfg.hp*thresholds[1] else (2 if hp<=cfg.hp*thresholds[0] else 1)
	if next>phase:
		phase=next
		step=0
		state="Hurt"
		left=0.42
		cooldown=0.6
		feedback.emit(position-Vector2(0,96),"血月临空" if phase==3 else "夜翼苏醒",Color("#ffd188"))

func release_move():
	var dx=absf(hero.position.x-position.x)
	var dy=absf(hero.position.y-position.y)
	match move_id:
		"orb":
			var wave=preload("res://scripts/blood_wave.gd").new()
			wave.position=position+Vector2(12*face,0)
			wave.hero=hero
			wave.power=cfg.atk
			wave.face=face
			get_parent().add_child(wave)
		"sweep":
			if dx<=68 and (hero.position.x-position.x)*face>=-6 and dy<36: hero.hurt(cfg.atk,face)
		"bats":
			# The ring stays around its caster until recovery.
			left=0.82
			state="Attack"
			return
		"fall","ritual":
			var ritual=move_id=="ritual"
			if absf(hero.position.x-target)<=(66 if ritual else 49) and dy<(68 if ritual else 28):
				var health=Ledger.s.hp
				hero.hurt(attack_power(6 if ritual else 4),face)
				if ritual and Ledger.s.hp<health: hp=mini(cfg.hp,hp+16)
		_:
			super.release_move()
			return
	state="Attack"
	left=0.3

func _physics_process(dt):
	super._physics_process(dt)
	if state=="Attack" and move_id=="bats" and is_instance_valid(hero) and not hero.dead:
		if hero.position.distance_to(position)<73: hero.hurt(attack_power(2),face)

func _draw():
	super._draw()
	if state not in ["Cast","Attack"]: return
	var color=Color("#ef8795") if state=="Cast" else Color("#ffcb88")
	if move_id in ["fall","ritual"]:
		var r=66 if move_id=="ritual" else 49
		var x=target-position.x
		draw_set_transform(Vector2(x,-2),0,Vector2(1,.2))
		draw_arc(Vector2.ZERO,r,0,TAU,28,color,2)
		draw_set_transform(Vector2.ZERO)
		if state=="Attack": draw_rect(Rect2(x-r,-(68 if move_id=="ritual" else 28),r*2,68 if move_id=="ritual" else 28),Color("#e7567559"))
	if move_id=="sweep":
		draw_set_transform(Vector2(0,-26),0,Vector2(face,1))
		draw_arc(Vector2.ZERO,63,-0.9,0.35,22,color,2 if state=="Cast" else 5)
	if move_id in ["ritual","fall"]:
		var x=target-position.x
		var center=Vector2(x,-70 if move_id=="ritual" else -55)
		draw_arc(center,15,0,TAU,36,color,2)
		draw_arc(center+Vector2(5,-3),10,0,TAU,28,color,1)
		if state=="Attack": draw_line(center,Vector2(x,-2),color,4)
	if move_id=="bats":
		draw_arc(Vector2(0,-13),73,0,TAU,40,color,2)
		for i in 7:
			var a=Time.get_ticks_msec()*.006+i*TAU/7
			var center=Vector2(cos(a)*68,-17+sin(a)*32)
			draw_polyline(PackedVector2Array([center+Vector2(-8,-5),center,center+Vector2(8,-5)]),color,3)
