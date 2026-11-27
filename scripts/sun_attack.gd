extends Node2D
# The same shape is used for the ground warning and the active collision.
var source
var hero
var epoch=0
var mode="blade"
var speed=Vector2.ZERO
var wait=0.0
var travel=0.0
var lifetime=2.6
var radius=10.0
var power=1
var hit=false
var face=1
var origin:Vector2
var aim:Vector2
const SUN=Color("#ffcf62")
const EDGE=Color("#9c512d")

static func launch(owner_node,kind,at,vector,delay,width,duration):
	var fx=load("res://scripts/sun_attack.gd").new()
	fx.source=owner_node
	fx.epoch=owner_node.epoch
	fx.hero=owner_node.hero
	fx.power=owner_node.cfg.atk
	fx.mode=kind
	fx.position=at
	fx.origin=at
	fx.speed=vector
	fx.aim=fx.hero.position-Vector2(0,22)
	fx.wait=delay
	fx.radius=width
	fx.lifetime=duration
	fx.face=owner_node.face
	fx.z_index=4
	owner_node.get_parent().add_child(fx)
	return fx

func _physics_process(dt):
	if not is_instance_valid(source) or source.state=="Death" or source.epoch!=epoch or not is_instance_valid(hero):
		queue_free()
		return
	wait-=dt
	if wait>0:
		if mode=="judgment" and wait>.42: position.x=move_toward(position.x,hero.position.x,44*dt)
		queue_redraw()
		return
	travel+=dt
	var body=hero.position-Vector2(0,23)
	var inside=false
	if mode in ["pillar","star","judgment"]:
		inside=absf(body.x-position.x)<radius+6 and body.y<position.y+7 and body.y>position.y-230
	elif mode=="ray":
		var rel=body-position
		inside=rel.x*face>=-6 and rel.x*face<=radius and absf(rel.y)<14
	else:
		if mode=="seeker" and travel<.72:
			speed=speed.lerp((body-position).normalized()*speed.length(),minf(.95,dt*1.7))
		var last=position
		position+=speed*dt
		if position!=last: inside=Geometry2D.get_closest_point_to_segment(body,last,position).distance_to(body)<radius+10
	if inside and not hit and not hero.dead:
		hit=true
		hero.hurt(power,1 if body.x>=origin.x else -1)
	if travel>=lifetime: queue_free()
	queue_redraw()

func _draw():
	var charge=wait>0
	if mode in ["pillar","star","judgment"]:
		var light=Color("#ffe5a1") if not charge else SUN
		draw_set_transform(Vector2(0,-2),0,Vector2(1,.25))
		draw_arc(Vector2.ZERO,radius,0,TAU,32,EDGE,4)
		draw_arc(Vector2.ZERO,radius,0,TAU,32,light,2)
		draw_set_transform(Vector2.ZERO)
		if mode=="pillar":
			for j in 8: draw_circle(Vector2.from_angle(j*TAU/8)*8-Vector2(0,6),3,SUN)
		else: draw_circle(Vector2(0,-163),5+3*cos(wait*6),SUN)
		if not charge:
			draw_rect(Rect2(-radius,-229,2*radius,228),Color("#ffc14c64"))
			draw_line(Vector2(0,-227),Vector2.ZERO,light,4)
	elif mode=="ray":
		draw_line(Vector2.ZERO,Vector2(face*radius,0),Color("#ffce7659") if charge else SUN,2 if charge else 7)
	elif mode=="bird":
		if charge: draw_line(Vector2.ZERO,Vector2(face*520,0),Color("#ffbd5c89"),2)
		draw_set_transform(Vector2.ZERO,0,Vector2(-face,1))
		draw_texture_rect(preload("res://assets/sun/crow.png"),Rect2(-23,-18,46,34),false)
	elif mode in ["orb","seeker"]:
		draw_circle(Vector2.ZERO,radius,EDGE)
		draw_circle(Vector2.ZERO,radius-2,SUN)
		draw_circle(Vector2(-2,-2),3,Color("#fff3c0"))
	else:
		draw_set_transform(Vector2.ZERO,speed.angle(),Vector2.ONE)
		draw_arc(Vector2.ZERO,radius,-1.24,1.24,12,EDGE,5)
		draw_arc(Vector2.ZERO,radius,-1.24,1.24,12,SUN,3)
