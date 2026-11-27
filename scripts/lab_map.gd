extends "res://scripts/map.gd"
const VIEWS=[preload("res://assets/lab/lobby.jpg"),preload("res://assets/lab/hall.jpg"),preload("res://assets/lab/cloud.jpg")]
const STONE=preload("res://assets/lab/floor.png")
const PLATFORM=preload("res://assets/lab/ledge.png")
const PORTAL_FRAME=preload("res://assets/lab/gate.png")
const COUNTER=preload("res://assets/lab/counter.png")
const ROBERT=preload("res://assets/lab/robert.png")
var sky=Sprite2D.new()
var age=0.0
func _ready():
	config=Ledger.db.maps[map_id]
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	sky.texture=VIEWS[int(config.area)]
	sky.centered=false
	sky.scale=Vector2(770,410)/sky.texture.get_size()
	sky.z_index=-5
	add_child(sky)
	surface(Rect2(0,262,config.width,107),false)
	for p in config.platforms: surface(Rect2(p[0],p[1],p[2],8),true)
func _process(dt):
	age+=dt
	var cam=get_viewport().get_camera_2d()
	if cam:
		var x=clampf(cam.get_screen_center_position().x-320,0,config.width-640)
		sky.position=Vector2(x-130*x/(config.width-640),-44)
	queue_redraw()
func _draw():
	if config.is_empty(): return
	for x in range(0,int(config.width),310):
		var size=STONE.get_size()
		draw_texture_rect_region(STONE,Rect2(x,259,311,106),Rect2(size.x*.14,0,size.x*.72,size.y))
	for p in config.platforms: draw_texture_rect(PLATFORM,Rect2(p[0],p[1]-3,p[2],22),false)
	for x in [25,config.gate]:
		var locked=(config.area==1 and x==config.gate and Ledger.s.lab_quest!=2) or (config.area==2 and Ledger.s.bean_life>0)
		draw_texture_rect(PORTAL_FRAME,Rect2(x-28,192,56,71),false)
		if locked:
			for i in 4: draw_line(Vector2(x-16,220+i*10),Vector2(x+16,220+i*10),Color("#f79bab"),2)
	if config.area==0:
		draw_texture_rect(COUNTER,Rect2(config.npc-72,213,64,50),false)
		draw_texture_rect(ROBERT,Rect2(config.npc-18,213,41,50),false)
