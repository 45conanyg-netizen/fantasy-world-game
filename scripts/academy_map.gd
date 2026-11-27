extends "res://scripts/map.gd"
const VIEWS=[preload("res://assets/academy/gate.jpg"),preload("res://assets/academy/dome.jpg"),preload("res://assets/academy/vault.jpg")]
const STONE=preload("res://assets/academy/floor.png")
const PLATFORM=preload("res://assets/academy/ledge.png")
const PORTAL_FRAME=preload("res://assets/academy/portal.png")
const TABLET=preload("res://assets/academy/tablet.png")
const LIA=preload("res://assets/academy/lia.png")
const SHEET=preload("res://assets/academy/a_page.png")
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
	var gold=Color("#f7d89b")
	for x in range(0,int(config.width),365): draw_texture_rect(STONE,Rect2(x,260,366,106),false,Color.WHITE)
	for p in config.platforms: draw_texture_rect(PLATFORM,Rect2(p[0],p[1]-2,p[2],19),false,Color.WHITE)
	if config.area==0: draw_texture_rect(LIA,Rect2(config.npc-20,207,41,55),false)
	var a=Ledger.db.academy
	if a.pages.has(map_id) and map_id not in Ledger.s.found_pages:
		var p=a.pages[map_id]
		draw_texture_rect(SHEET,Rect2(p[0]-9,p[1]-22+sin(age*2)*2,19,19),false)
	if config.area==2:
		draw_texture_rect(TABLET,Rect2(a.tablet-19,212,38,50),false)
		for i in 3:
			var p=a.rune_positions[i]
			var c=gold if Ledger.s.runes>i else Color("#9b9ccd")
			var v=Vector2(p[0],p[1]-22)
			draw_circle(v,16,Color("#35395b"))
			draw_arc(v,16,0,TAU,24,c,2)
			if i==0:
				var points=PackedVector2Array()
				for j in 11: points.append(v+Vector2.UP.rotated(j*PI/5)*(11 if j%2==0 else 5))
				draw_polyline(points,c,2)
			elif i==1:
				draw_circle(v,10,c)
				draw_circle(v+Vector2(4,-3),8,Color("#35395b"))
			else:
				draw_circle(v,6,c)
				for j in 8: draw_line(v+Vector2.RIGHT.rotated(j*PI/4)*8,v+Vector2.RIGHT.rotated(j*PI/4)*12,c,1)
		var lit=Ledger.s.runes==3
		if lit:
			for i in 24:
				var t=fmod(age*.45+i*.117,1.0)
				var pos=Vector2(755+sin(i*19+t*2)*55,254-t*97)
				draw_circle(pos,1.5,Color(1,.91,.65,1-t))
		draw_set_transform(Vector2(755,258),0,Vector2(1,.25))
		for j in 3: draw_arc(Vector2.ZERO,48+j*6,age,age+TAU,6, gold if lit else Color("#9290b8"),2)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_texture_rect(PORTAL_FRAME,Rect2(config.gate-37,178,74,84),false)
	var gate=Vector2(config.gate,233)
	var open=config.area==0 or (Ledger.s.dean_won and not Ledger.s.dean_fighting if config.area==1 else Ledger.s.runes==3)
	draw_set_transform(gate,0,Vector2(.65,1))
	draw_arc(Vector2.ZERO,32,0,TAU,40,gold,3)
	if open: draw_circle(Vector2.ZERO,29,Color("#99bdff77"))
	if config.area==1 and Ledger.s.dean_won:
		draw_circle(Vector2(0,0),7,Color("#e1e4ff"))
