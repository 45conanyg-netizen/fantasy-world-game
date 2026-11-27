extends Node2D
@export var map_id := "tide_forest"
var config: Dictionary
const FRIEZE=preload("res://assets/illustrated/frieze.png")
const SHELF=preload("res://assets/illustrated/shelf.png")
const LAND=preload("res://assets/illustrated/ground.png")
const LEDGE=preload("res://assets/illustrated/ledge.png")
const HUT=preload("res://assets/illustrated/hut.png")
const PORTAL=preload("res://assets/illustrated/gate.png")
const KEEPER=preload("res://assets/illustrated/keeper.png")

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	config = Ledger.db.maps[map_id]
	var bg = preload("res://scripts/scenery.gd").new()
	bg.chamber = map_id == "tide_chamber"
	bg.z_index = -5
	add_child(bg)
	surface(Rect2(0,262,config.width,110),false)
	for p in config.platforms:
		surface(Rect2(p[0],p[1],p[2],8),true)

func surface(rect: Rect2, one_way: bool):
	var body = StaticBody2D.new()
	var hit = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = rect.size
	hit.shape = shape
	hit.one_way_collision = one_way
	body.position = rect.get_center()
	body.add_child(hit)
	add_child(body)

func _draw():
	if config.is_empty(): return
	var chamber=map_id=="tide_chamber"
	var ground=FRIEZE if chamber else LAND
	var ledge=SHELF if chamber else LEDGE
	var width=int(config.width)
	var tile_width=540 if chamber else 238
	for x in range(0,width,tile_width):
		draw_texture_rect(ground,Rect2(x,259 if chamber else 233,tile_width+1,111 if chamber else 139),false)
	for p in config.platforms:
		draw_texture_rect(ledge,Rect2(p[0]-2,p[1]-(2 if chamber else 9),p[2]+4,17 if chamber else 30),false)
	if not chamber:
		draw_texture_rect(HUT,Rect2(config.npc-82,151,117,112),false)
		draw_texture_rect(KEEPER,Rect2(config.npc-18,213,36,49),false)
	draw_texture_rect(PORTAL,Rect2(config.gate-32,194,64,69),false)
