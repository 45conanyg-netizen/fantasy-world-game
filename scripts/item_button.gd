extends Button

var detail_weapon := ""

func _make_custom_tooltip(words: String) -> Object:
	if detail_weapon.is_empty(): return null
	var row=HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	var preview=TextureRect.new()
	preload("res://scripts/weapon_display.gd").configure(preview,detail_weapon)
	preview.custom_minimum_size=Vector2(48,48)
	row.add_child(preview)
	var details=Label.new()
	details.text=words
	details.add_theme_font_size_override("font_size",11)
	row.add_child(details)
	return row
