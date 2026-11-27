extends RefCounted

const TEXT = Color("#392950")
const ACCENT = Color("#715128")
const LILAC = Color("#594281")
const MUTED = Color("#604e75")
const PEARL = Color("#f0e7f5")
const WELL = Color("#e7daef")
const EDGE = Color("#b39acc")
const GOLD = Color("#c5a570")
const DARK = Color("#2c2047")
const PALE = Color("#f8edff")
const VEIL = Color("#211833bc")
const CREST = preload("res://assets/ui/brand/crest.svg")
const LOCK = preload("res://assets/ui/brand/lock.svg")
const STARLIGHT = preload("res://assets/ui/brand/starlight.svg")

static func box(fill: Color, border: Color, radius := 5, shadow := false) -> StyleBoxFlat:
	var result = StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = border
	result.set_border_width_all(1 if border.a > 0 else 0)
	result.set_corner_radius_all(radius)
	if shadow:
		result.shadow_color = Color("#291a4c45")
		result.shadow_size = 4
		result.shadow_offset = Vector2(0,2)
	return result

static func build() -> Theme:
	var theme = Theme.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","Segoe UI"])
	theme.default_font = font
	theme.default_font_size = 11
	var states = {
		"normal":box(Color("#f7edf9"),EDGE),
		"hover":box(Color("#eee1ff"),GOLD),
		"pressed":box(Color("#634787"),GOLD),
		"hover_pressed":box(Color("#725398"),GOLD),
		"disabled":box(Color("#dbcee5"),Color("#cbb9d8")),
		"focus":box(Color.TRANSPARENT,Color("#8463bf")),
	}
	for kind in ["Button","OptionButton"]:
		for state in states:
			var skin = states[state]
			skin.content_margin_left = 4
			skin.content_margin_right = 4
			theme.set_stylebox(state,kind,skin)
		for state in ["font_color","font_hover_color","font_focus_color"]:
			theme.set_color(state,kind,TEXT)
		theme.set_color("font_pressed_color",kind,PALE)
		theme.set_color("font_hover_pressed_color",kind,PALE)
		theme.set_color("font_disabled_color",kind,Color("#6f607b"))
	for kind in ["Label","TooltipLabel","PopupMenu"]:
		theme.set_color("font_color",kind,TEXT)
	theme.set_color("font_hover_color","PopupMenu",DARK)
	theme.set_stylebox("panel","PopupMenu",box(PEARL,GOLD,5,true))
	theme.set_stylebox("hover","PopupMenu",box(Color("#dfc8f0"),EDGE,3))
	var tooltip = box(PEARL,GOLD,5,true)
	for side in [SIDE_TOP,SIDE_LEFT,SIDE_BOTTOM,SIDE_RIGHT]:
		tooltip.set_content_margin(side,7)
	theme.set_stylebox("panel","TooltipPanel",tooltip)
	for kind in ["HScrollBar","VScrollBar","HSlider"]:
		theme.set_stylebox("scroll",kind,box(WELL,EDGE,3))
		for state in ["grabber","grabber_highlight","grabber_pressed"]:
			theme.set_stylebox(state,kind,box(Color("#9777bd"),GOLD,3))
	var track=box(Color("#dfcdeb"),EDGE,3)
	track.content_margin_top=2
	track.content_margin_bottom=2
	theme.set_stylebox("slider","HSlider",track)
	theme.set_stylebox("grabber_area","HSlider",box(Color("#bc9edb"),EDGE,3))
	theme.set_stylebox("grabber_area_highlight","HSlider",box(Color("#c7abe4"),GOLD,3))
	var knob=GradientTexture2D.new()
	knob.width=12
	knob.height=12
	knob.fill=GradientTexture2D.FILL_RADIAL
	knob.fill_from=Vector2(.5,.5)
	knob.fill_to=Vector2(1,.5)
	knob.gradient=Gradient.new()
	knob.gradient.offsets=PackedFloat32Array([0,.72,.78,1])
	knob.gradient.colors=PackedColorArray([PALE,Color("#9b76c6"),Color("#705394"),Color.TRANSPARENT])
	for state in ["grabber","grabber_highlight","grabber_disabled"]:
		theme.set_icon(state,"HSlider",knob)
	return theme
