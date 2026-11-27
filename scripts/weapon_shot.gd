extends Node2D
var direction=1
var distance=0.0
var damage=1
var magic=false
var solar=false
func _physics_process(dt):
	var dx=minf(distance,dt*(235 if magic else 350))
	position.x+=direction*dx
	distance-=dx
	for foe in get_tree().get_nodes_in_group("foes"):
		if foe.hp<=0 or foe.get_parent()!=get_parent(): continue
		var shape=foe.get_node("CollisionShape2D")
		var bounds=Rect2(shape.global_position-shape.shape.size/2,shape.shape.size)
		if bounds.grow(3).has_point(global_position):
			foe.hurt(damage,direction,false)
			queue_free()
			return
	if distance<=0: queue_free()
func _draw():
	if solar:
		for ray in 8:
			var angle=ray*TAU/8.0
			var tip=Vector2.from_angle(angle)
			draw_line(tip*5,tip*9,Color("#a64f20"),3,true)
			draw_line(tip*5,tip*8.5,Color("#ffb52e"),1.5,true)
		draw_circle(Vector2.ZERO,6,Color("#a64f20"),true,-1,true)
		draw_circle(Vector2.ZERO,5.2,Color("#ffc737"),true,-1,true)
		draw_circle(Vector2(-1,-1),3.4,Color("#fff3a2"),true,-1,true)
	elif magic:
		draw_circle(Vector2.ZERO,6,Color("#3985b0"))
		draw_circle(Vector2.ZERO,3,Color("#c6f7e9"))
	else:
		draw_line(Vector2(-9*direction,0),Vector2(5*direction,0),Color("#edcb92"),2)
		draw_colored_polygon(PackedVector2Array([Vector2(7*direction,0),Vector2(1*direction,-3),Vector2(1*direction,3)]),Color("#a0dfd8"))
