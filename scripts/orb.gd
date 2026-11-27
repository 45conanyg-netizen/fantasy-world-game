extends Node2D
var crimson=false
var variant=""
var hero
var speed := Vector2.ZERO
var power := 1
var life := 3.5
func _physics_process(dt):
	life -= dt
	position += speed*dt
	if is_instance_valid(hero) and position.distance_to(hero.position-Vector2(0,24))<23:
		hero.hurt(power,signf(speed.x))
		queue_free()
	elif life<=0: queue_free()
func _draw():
	if variant=="book":
		draw_set_transform(Vector2.ZERO,position.x*.04,Vector2.ONE)
		draw_rect(Rect2(-6,-4,12,8),Color("#f4e7bd"))
		draw_line(Vector2(-4,0),Vector2(3,0),Color("#785f99"),1)
		return
	if variant=="spark":
		draw_circle(Vector2.ZERO,7,Color("#b5a2f7"))
		draw_circle(Vector2.ZERO,3,Color("#fffac9"))
		return
	draw_circle(Vector2.ZERO,7,Color("#ef96ab") if crimson else Color("#81e9e1"))
	draw_circle(Vector2(-1,-1),5,Color("#972f50") if crimson else Color("#369caf"))
	draw_rect(Rect2(-4,-4,3,2),Color.WHITE)
