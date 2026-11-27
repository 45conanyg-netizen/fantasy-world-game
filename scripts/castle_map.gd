extends "res://scripts/map.gd"

const PAINTINGS=[
	preload("res://assets/castle/painted/room0.jpg"),preload("res://assets/castle/painted/room1.jpg"),
	preload("res://assets/castle/painted/room2.jpg"),preload("res://assets/castle/painted/room3.jpg")]
const WALL=preload("res://assets/castle/painted/wall.png")
const BAT_LEDGE=preload("res://assets/castle/painted/ledge.png")
const ROSE_GATE=preload("res://assets/castle/painted/portal.png")
var panorama=Sprite2D.new()

func _ready():
	config=Ledger.db.maps[map_id]
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	panorama.texture=PAINTINGS[int(config.area)]
	panorama.centered=false
	panorama.scale=Vector2(736,414)/panorama.texture.get_size()
	panorama.z_index=-4
	add_child(panorama)
	surface(Rect2(0,262,config.width,110),false)
	for p in config.platforms: surface(Rect2(p[0],p[1],p[2],8),true)

func _process(_dt):
	var camera=get_viewport().get_camera_2d()
	if camera:
		var eye=clampf(camera.get_screen_center_position().x-320,0,config.width-640)
		panorama.position=Vector2(eye-96*eye/(config.width-640),-47)

func _draw():
	if config.is_empty(): return
	var tint=Color.WHITE
	for x in range(0,int(config.width),480):
		draw_texture_rect(WALL,Rect2(x,259,481,108),false,tint)
	for p in config.platforms:
		draw_texture_rect(BAT_LEDGE,Rect2(p[0]-2,p[1]-2,p[2]+4,19),false,Color("#dfacaa"))
	for x in [25,config.gate]:
		draw_texture_rect(ROSE_GATE,Rect2(x-27,196,54,67),false,Color("#bb879d"))
		if config.area==3 and not Ledger.s.get("castle_won",2 in Ledger.s.cleared):
			draw_rect(Rect2(x-15,227,30,35),Color("#901343a8"))
			for j in 4: draw_line(Vector2(x-12+j*8,226),Vector2(x-12+j*8,262),Color("#ffaaa2"),1)
