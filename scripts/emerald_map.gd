extends "res://scripts/map.gd"
const VIEWS=[preload("res://assets/emerald/entrance.jpg"),preload("res://assets/emerald/path.jpg"),preload("res://assets/emerald/altar.jpg")]
const TILES=preload("res://assets/emerald/forest_tiles.tres")
var turf=TILES.get_source(0).texture
var branch=TILES.get_source(1).texture
var arch=TILES.get_source(2).texture
var stall=TILES.get_source(3).texture
const EILEEN=preload("res://assets/emerald/eileen.png")
var panorama=Sprite2D.new()
var elapsed=0.0
func _ready():
	config=Ledger.db.maps[map_id]
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	panorama.texture=VIEWS[int(config.area)]
	panorama.centered=false
	panorama.scale=Vector2(764,398)/panorama.texture.get_size()
	panorama.z_index=-5
	add_child(panorama)
	surface(Rect2(0,262,config.width,110),false)
	for p in config.platforms: surface(Rect2(p[0],p[1],p[2],8),true)

func _process(dt):
	elapsed+=dt
	var camera=get_viewport().get_camera_2d()
	if camera:
		var eye=clampf(camera.get_screen_center_position().x-320,0,config.width-640)
		panorama.position=Vector2(eye-124*eye/(config.width-640),-28)
	queue_redraw()

func _draw():
	if config.is_empty(): return
	for x in range(0,int(config.width),247):
		var flip=int(x/247.0)%2==1
		draw_set_transform(Vector2(x+247 if flip else x,0),0,Vector2(-1 if flip else 1,1))
		draw_texture_rect(turf,Rect2(-2,254,251,114),false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for p in config.platforms: draw_texture_rect(branch,Rect2(p[0]-2,p[1]-4,p[2]+4,24),false)
	for x in [26,config.gate]: draw_texture_rect(arch,Rect2(x-27,194,54,69),false)
	if config.area==2:
		var stone=Vector2(150,251)
		draw_colored_polygon(PackedVector2Array([stone+Vector2(0,-23),stone+Vector2(9,-11),stone+Vector2(0,5),stone+Vector2(-9,-11)]),Color("#95eee0"))
		draw_line(stone+Vector2(0,-21),stone+Vector2(-4,-10),Color.WHITE,2)
		if Ledger.s.cat_fighting:
			for gate in [26,config.gate]:
				for j in 3: draw_arc(Vector2(gate,244),12+j*4,PI,TAU,22,Color("#dec3fb"),1.5)
	if config.area==0:
		draw_texture_rect(stall,Rect2(config.npc-65,191,110,72),false)
		draw_texture_rect(EILEEN,Rect2(config.npc-20,211,42,51),false)
	for i in range(32):
		var dot=Vector2(fmod(i*83.71,config.width)+7*sin(elapsed+i),125+fmod(i*23.3,120)+8*cos(elapsed*.8+i))
		var a=.55+.35*sin(elapsed*2+i)
		draw_circle(dot,2.8,Color(.86,1,.57,a*.22))
		draw_circle(dot,1.15,Color(1,1,.74,a))
