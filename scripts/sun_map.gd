extends "res://scripts/map.gd"

var sky=Sprite2D.new()
var clock=0.0
var aperture=0.0
const GOLD=Color("#f4cc71")
const STONE=Color("#a87444")
const BASE=Color("#745237")

func _ready():
	config=Ledger.db.maps[map_id]
	sky.texture=load(Ledger.db.chapters[5].cover.get_base_dir()+"/"+["field","gallery","altar","core"][int(config.area)]+".jpg")
	sky.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	sky.centered=false
	sky.scale=Vector2(760,364)/sky.texture.get_size()
	sky.z_index=-5
	add_child(sky)
	surface(Rect2(0,262,config.width,105),false)
	for p in config.platforms: surface(Rect2(p[0],p[1],p[2],9),true)
	aperture=1.0 if opened() else 0.0

func opened():
	return Ledger.s.sun.won if config.area==3 else Ledger.sun_remaining(map_id)==0

func _process(dt):
	clock+=dt
	aperture=move_toward(aperture,1.0 if opened() else 0.0,dt*.85)
	var cam=get_viewport().get_camera_2d()
	if cam:
		var x=clampf(cam.get_screen_center_position().x-320,0,config.width-640)
		sky.position=Vector2(x-120*x/maxf(1,config.width-640),-12)
	if config.area==3:
		sky.modulate=Color.WHITE*lerpf(.72,1,clampf(clock*.6,0,1))
		sky.modulate.a=1
	queue_redraw()

func bloom(p,r):
	for j in 8:
		var angle=j*TAU/8
		draw_circle(p+Vector2.from_angle(angle)*r*.7,r*.42,GOLD)
	draw_circle(p,r*.45,BASE)

func _draw():
	if config.is_empty(): return
	var stone=preload("res://assets/sun/flower_soil.png") if config.area==0 else preload("res://assets/sun/frieze.png")
	for x in range(0,int(config.width),199):
		draw_texture_rect(stone,Rect2(x,259,200,103),false)
	if config.area==0 or (config.area==3 and Ledger.s.sun.won):
		for i in range(18,int(config.width),37):
			var h=8+posmod(i,10)
			draw_line(Vector2(i,260),Vector2(i+2,260-h),Color("#4b753d"),2)
			bloom(Vector2(i+2,259-h),4)
	for p in config.platforms:
		var x=p[0]; var y=p[1]; var length=p[2]
		draw_texture_rect(preload("res://assets/sun/ledge.png"),Rect2(x,y-1,length,13),false)
	var g=Vector2(config.gate,258)
	draw_arc(g-Vector2(0,28),23,PI,TAU,28,GOLD,4)
	for side in [-1,1]:
		draw_rect(Rect2(g.x+side*22-2,g.y-28,5,29),STONE)
		if aperture<1: draw_rect(Rect2(g.x+(0 if side>0 else -20)+side*aperture*18,g.y-31,20*(1-aperture),32),Color("#885923"))
	bloom(g-Vector2(0,51),5+aperture*2)
	if config.area==0:
		draw_texture_rect(preload("res://assets/sun/merchant.png"),Rect2(config.npc-24,210,51,52),false)
	if config.area==2:
		var dial=Vector2(config.width*.5,207)
		var shine=Color("#ffda71") if opened() else Color("#85663e")
		draw_arc(dial,16,0,TAU,28,shine,2)
		for j in 3:
			var mark=dial+Vector2.from_angle(-PI*.5+j*TAU/3)*16
			var token=Ledger.sun_token(map_id,config.spawns[j][1])
			draw_circle(mark,4,GOLD if token in Ledger.s.sun.fallen else BASE)
		if aperture>0:
			draw_arc(dial,19+aperture*9,clock,clock+TAU*.76,24,Color("#ffdc8489"),2)
			bloom(dial,7*aperture)
		draw_arc(Vector2(config.gate-43,230),12,0,TAU,24,GOLD if opened() else STONE,2)
		if aperture>0: bloom(Vector2(config.gate-43,230),9*aperture)
