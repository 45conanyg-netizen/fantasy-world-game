extends "res://scripts/enemy.gd"
func begin_cast():
	super.begin_cast()
	move_id="sound"
	move_name="声波攻击"
	cooldown=left+1.65
func release_move():
	state="Attack"
	left=.52
	var sound=preload("res://scripts/lab_effect.gd").new()
	sound.mode="sound"
	sound.hero=hero
	sound.face=face
	sound.power=cfg.atk
	sound.position=position
	get_parent().add_child(sound)
func _physics_process(dt):
	super._physics_process(dt)
	if state in ["Cast","Attack"]:
		art.action="laugh"
		art.facing=-face
		art.rotation=.045*sin(left*35)
func _draw():
	if state=="Cast":
		draw_arc(Vector2(face*17,-28),10+sin(left*12)*2,-1,1,12,Color("#fff4ae"),2)
	if state!="Death":
		draw_string(ThemeDB.fallback_font,Vector2(-22,-65),cfg.get("name",""),HORIZONTAL_ALIGNMENT_CENTER,50,10,Color("#fff0a2"))
