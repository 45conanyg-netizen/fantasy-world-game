extends "res://scripts/figure.gd"
# Castle actors use the same pose catalogue and foot anchor as the white dragon.
func _process(dt):
	super._process(dt)
	var moving=action in ["patrol","chase","move","rush"]
	var stride=sin(age*(12 if moving else 3))
	rotation=facing*(stride*0.045 if moving else 0.0)
	if kind in ["bat","raven"]: position.y=-4+stride*3
	elif kind!="duchess": position.y=-absf(stride)*(2 if moving else 0.5)
