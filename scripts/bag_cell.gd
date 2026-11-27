extends "res://scripts/item_button.gd"
var index:int
var item_id=""
var refresh:Callable
func _get_drag_data(_point):
	if item_id=="": return null
	var preview=TextureRect.new()
	preload("res://scripts/weapon_display.gd").configure(preview,item_id)
	preview.custom_minimum_size=Vector2(25,25)
	set_drag_preview(preview)
	return {"forest_bag_cell":index}

func _can_drop_data(_point,data):
	return data is Dictionary and data.has("forest_bag_cell") and not disabled

func _drop_data(_point,data):
	Ledger.swap_slots(int(data.forest_bag_cell),index)
	refresh.call_deferred()
