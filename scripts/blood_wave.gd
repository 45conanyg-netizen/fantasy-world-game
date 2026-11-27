extends Node2D
var hero
var face=1
var power=20
var distance=0.0
func _physics_process(dt):
	var dx=205.0*dt
	distance+=dx
	position.x+=face*dx
	if is_instance_valid(hero) and absf(hero.position.x-position.x)<17 and absf(hero.position.y-position.y)<32:
		hero.hurt(power,face)
		queue_free()
	elif distance>265: queue_free()
func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2(face,1))
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-44),Vector2(6,-35),Vector2(15,-19),Vector2(9,-7),Vector2(-10,0),Vector2(0,-16),Vector2(1,-25)]),Color("#dd4265"))
	draw_polyline(PackedVector2Array([Vector2(-9,-42),Vector2(7,-31),Vector2(12,-18),Vector2(6,-9)]),Color("#ffd1b2"),2)
