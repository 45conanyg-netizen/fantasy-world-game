extends Node2D
# Parallax is sampled in world coordinates so the same landscape works on the title screen.
var chamber := false
var menu := false
var drift := 0.0
var eye := 0.0

func _process(delta):
	drift += delta
	if menu:
		eye = drift * 3.0
	elif get_viewport().get_camera_2d():
		eye = get_viewport().get_camera_2d().get_screen_center_position().x - 320.0
	position.x = 0 if menu else floor(eye)
	queue_redraw()

const COAST=preload("res://assets/illustrated/forest.jpg")
const SLUICE=preload("res://assets/illustrated/chamber.jpg")
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
func _draw():
	var texture=SLUICE if chamber else COAST
	var width=710 if chamber else 846
	var offset=(sin(drift*0.065)*0.5+0.5)*(width-640) if menu else clampf(eye*(0.17 if not chamber else 0.35),0,width-640)
	draw_texture_rect(texture,Rect2(-offset,-43,width,width*2.0/3.0),false)
