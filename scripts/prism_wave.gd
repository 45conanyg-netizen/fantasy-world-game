extends Node2D
var hero
var face=1
var power=1
var distance=0.0
func _physics_process(dt):
	var travel=dt*238
	position.x+=face*travel
	distance+=travel
	if is_instance_valid(hero) and absf(hero.position.x-position.x)<20 and absf(hero.position.y-position.y)<27:
		hero.hurt(power,face)
		queue_free()
	elif distance>=320: queue_free()
	queue_redraw()
func _draw():
	draw_set_transform(Vector2(0,-12),0,Vector2(face,0.7))
	for i in 3:
		draw_arc(Vector2(-7*i,0),17+distance*.045,-1.23,1.23,18,[Color("#daaeff"),Color("#8df2de"),Color("#ffe8a8")][i],2)
