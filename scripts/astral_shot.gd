extends Node2D
var caster
var hero
var mode=""
var index=0
var face=1
var power=1
var age=0.0
var launched=false
var direction=Vector2.RIGHT
func _physics_process(dt):
	age+=dt
	if not is_instance_valid(caster) or caster.hp<=0 or not is_instance_valid(hero) or age>4.1:
		queue_free()
		return
	if mode=="lamp" and age<.72+index*.32:
		var angle=age*3+index*TAU/4
		position=caster.position+Vector2(cos(angle)*42,-50+sin(angle)*28)
		return
	if mode=="fan" and age<index*.22: return
	var aim=(hero.position-Vector2(0,23)-position).normalized()
	if not launched:
		direction=aim if mode=="lamp" else Vector2(face,0)
		launched=true
	if mode=="lamp":
		direction=direction.rotated(clampf(direction.angle_to(aim),-dt*.75,dt*.75))
	position+=direction*(170 if mode=="lamp" else 215)*dt
	if position.distance_to(hero.position-Vector2(0,23))<19:
		hero.hurt(power,face)
		queue_free()
func _draw():
	if mode=="fan":
		if age<index*.22: return
		draw_set_transform(Vector2.ZERO,0,Vector2(face,1))
		draw_arc(Vector2(-8,0),15,-1.22,1.22,20,Color("#b48cff"),4)
	else:
		draw_circle(Vector2.ZERO,8,Color("#bc9aff99"))
		draw_circle(Vector2.ZERO,4,Color("#fff1ba"))
