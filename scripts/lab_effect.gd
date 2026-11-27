extends Node2D
var caster
var life_index=0
var mode="sound"
var hero
var face=1
var power=1
var enhanced=false
var age=0.0
var offset=0.0
var hit=false
var origin=Vector2.ZERO
func _ready():
	origin=position
func _physics_process(dt):
	if life_index>0 and (not is_instance_valid(caster) or caster.hp<=0 or caster.phase!=life_index):
		queue_free()
		return
	age+=dt
	var t=age-offset
	if t<0: return
	var impact=false
	var dx=hero.position.x-position.x if is_instance_valid(hero) else INF
	var dy=hero.position.y-position.y if is_instance_valid(hero) else INF
	match mode:
		"sound","pulse":
			var radial=t*(222 if mode=="sound" else 275)
			var limit=180 if mode=="sound" else (218 if enhanced else 142)
			var ahead=dx*face if mode=="sound" else absf(dx)
			impact=ahead>=0 and absf(ahead-radial)<18 and absf(dy)<33
			if radial>limit: queue_free()
		"cube":
			position.x=origin.x+face*t*(237 if enhanced else 193)
			position.y=origin.y-sin(t*5)*8
			impact=is_instance_valid(hero) and absf(hero.position.x-position.x)<18 and absf(hero.position.y-position.y-23)<24
			if t>1.75: queue_free()
		"pad":
			var wind=.48 if enhanced else .78
			impact=t>wind and absf(dx)<32 and absf(dy)<56
			if t>wind+.22: queue_free()
	if impact and not hit and is_instance_valid(hero):
		hit=true
		hero.hurt(power,int(sign(dx)) if dx!=0 else face)
	queue_redraw()
func _draw():
	var t=age-offset
	if t<0: return
	var c=Color("#fff29c") if mode=="sound" else Color("#75e8ff")
	match mode:
		"sound","pulse":
			draw_set_transform(Vector2(0,-13),0,Vector2(face,.45))
			var r=maxf(2,t*(222 if mode=="sound" else 275))
			for i in 3:
				var radius=maxf(1,r-i*6)
				draw_arc(Vector2.ZERO,radius,-1.02 if mode=="sound" else 0.0,1.02 if mode=="sound" else TAU,38,c,2)
		"cube":
			draw_set_transform(Vector2.ZERO,t*4,Vector2.ONE)
			draw_rect(Rect2(-8,-8,16,16),Color("#5475d6"))
			draw_rect(Rect2(-8,-8,16,16),c,false,2)
			draw_line(Vector2(-8,-8),Vector2(8,8),Color.WHITE,1)
		"pad":
			draw_rect(Rect2(-12,-65,24,15),Color("#304877"))
			draw_rect(Rect2(-10,-63,20,10),c,false,2)
			if enhanced:
				draw_circle(Vector2(-15,-59),4,Color.WHITE)
				draw_circle(Vector2(15,-59),4,Color.WHITE)
			if t>(.48 if enhanced else .78): draw_rect(Rect2(-29,-54,58,52),Color("#a7eaff88"))
