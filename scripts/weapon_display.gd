extends RefCounted

# Grip positions in the 96 px illustrations, measured from the upper left.
const GRIPS = {
	"c2_sword0": Vector2(16,78), "c2_sword1": Vector2(18,78), "c2_sword2": Vector2(18,78),
	"c2_spear0": Vector2(34,60), "c2_spear1": Vector2(33,61), "c2_spear2": Vector2(34,59),
	"c2_staff0": Vector2(31,63), "c2_staff1": Vector2(30,64), "c2_staff2": Vector2(31,65),
	"c2_bow0": Vector2(34,47), "c2_bow1": Vector2(34,47), "c2_bow2": Vector2(33,47),
	"c2_axe0": Vector2(31,61), "c2_axe1": Vector2(31,61), "c2_axe2": Vector2(30,61),
	"moss_sword": Vector2(22,75), "feather_bow": Vector2(28,48), "vine_axe": Vector2(30,65),
	"tail_spear": Vector2(38,57), "star_staff": Vector2(32,62),
	"a_sword": Vector2(34,75), "a_bow": Vector2(35,49), "a_axe": Vector2(31,65),
	"a_spear": Vector2(35,62), "a_staff": Vector2(48,64),
	"sun_sword": Vector2(47,78), "sun_bow": Vector2(41,48), "sun_axe": Vector2(47,64),
	"sun_spear": Vector2(48,61), "sun_staff": Vector2(29,66)
}

static func configure(pic: TextureRect, id: String):
	pic.texture=load(Ledger.db.items[id].icon)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if GRIPS.has(id) or not Ledger.db.items[id].has("attack") else CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
