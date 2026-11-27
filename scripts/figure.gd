extends Node2D
var kind := "warrior"
var action := "idle"
var facing := 1
var age := 0.0
var flash := 0.0
var skill_id := ""
var sheets := {}
var mount:Sprite2D
var held="~"
var bow_equipped := false

# Right-facing hand centers in the six frames of the warrior sheet.
const BOW_FOREARM = preload("res://assets/bows/idle_forearm.png")
const BOW_HANDS = [
	Vector2(17.5,-24.5), Vector2(13,-24), Vector2(15.5,-24),
	Vector2(20,-22), Vector2(21,-21), Vector2(20,-30),
]
const PALETTE = {".":"","#":"263143","w":"fff3e0","h":"d5c7e9","v":"9386ba","s":"efbc9f","b":"426183","n":"344766","t":"50bdb6","l":"b8edce","o":"cd8950","g":"fbd17d","r":"b86e72"}
const PIXELS = {
	"warrior":[".....w...w.....","....vhwhhw.....","...hhwwwhhh....","..hhssbswhh....","v.hhsss.hhh..v.","vh..hwh.hhh.hv.","vwh.vwbv.h.hwv.","vhhwwbbw..whhv.","..vwsbwbs.vv...","...hwwbwwh.....","...vwwbwwv...h.","...hhv.vhh.hhv.","....bb.bb.vv..."],
	"maid":["....wwww.......","...wbwbww......","..bbbbbbnb.....","..bsssbbsbb....","..bssbs..bb....",".bbnwwn..nb....",".bnswwns.bb....","..nbwwbn..b...b","..bnwwnb....bnb",".bbwwwwnb..bnb.",".bnwwwwnbnbbn..","nbnnwwnnbnn....","nbbbnnnbbn.....","....ww.ww......","....nn.nn......"],
	"foam":["....ll....","...lttl...","..ltwltt..",".lttttttt.","ttbtttbttt","ttttsttttt",".bttttttb.","..bbbbbb.."],
	"kelp":["..l....l..","..tl..lt..","...tttt...","l..ltlt..l","tttltltttt",".tttsttt..","..tbtbt...","...tttt...","..tb.bt..."],
	"crab":[".....ggg....","...googog...", "..oogooogo..","..oorooogo..","g..ooroog..g","og..oooon.go",".oobssbbooo.","..onoonoon..",".oo.o..o.oo."],
	"elite":[".....g.g....","....ggggg...","...googog...","..ogogogog..","..oorooogo..","g..ooroog..g","og..oooon.go",".oobssbbooo.","..onoonoon..",".oo.o..o.oo."]}
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	if kind=="warrior":
		mount=Sprite2D.new()
		mount.name="WeaponMount"
		add_child(mount)
		sync_mount()
	for key in Ledger.animations.get(kind,{}):
		var spec = Ledger.animations[kind][key]
		if ResourceLoader.exists(spec.path):
			sheets[key] = load(spec.path)

func _process(dt):
	age += dt
	if kind=="warrior": sync_mount()
	flash = maxf(0,flash-dt)
	queue_redraw()

func pose_bob() -> float:
	var run=action in ["move","run"]
	return floor(abs(sin(age*(12 if run else 3)))*(3 if run else 1.5))

func frame_index(spec: Dictionary) -> int:
	var step=int(age*spec.fps)%int(spec.frames)
	return int(spec.sequence[step]) if spec.has("sequence") else step

func _draw():
	var hop=pose_bob()
	var squash = 0.65 if action=="death" else 1.0
	draw_set_transform(Vector2(0,-hop),0,Vector2(facing,squash))
	var pose=action if sheets.has(action) else "idle"
	if sheets.has(pose):
		var spec=Ledger.animations[kind][pose]
		var size=Vector2(spec.size[0],spec.size[1])
		var frame=frame_index(spec)
		var display=size*spec.get("display_scale",1)
		var tint=Color(1.6,1.3,1.3) if flash>0 else Color.WHITE
		draw_texture_rect_region(sheets[pose],Rect2(-display.x/2,-display.y,display.x,display.y),Rect2(Vector2(frame*size.x,0),size),tint)
		if bow_equipped and frame in [0,3]:
			# These poses overlay the extended forearm from the existing attack frame.
			var pixel_scale: float=spec.get("display_scale",1.0)
			var arm_origin=Vector2(146,91) if frame==0 else Vector2(154,98)
			var forearm=Rect2((arm_origin-Vector2(size.x/2,size.y))*pixel_scale,BOW_FOREARM.get_size()*pixel_scale)
			draw_texture_rect(BOW_FOREARM,forearm,false,tint)
	else:
		var pixels = PIXELS.get(kind,PIXELS.foam)
		var unit=7 if kind=="maid" else (5 if kind in ["foam","kelp","elite"] else 4)
		for y in pixels.size():
			var line: String = pixels[y]
			for x in line.length():
				if line[x]==".": continue
				var color = Color.WHITE if flash>0 else Color(PALETTE[line[x]])
				draw_rect(Rect2((x-line.length()/2.0)*unit,(y-pixels.size())*unit,unit,unit),color)
	if kind=="warrior" and action=="cast" and skill_id=="pulse":
		draw_arc(Vector2(0,-11),46,PI,TAU,20,Color("#e7d69b"),1)

func sync_mount():
	var id=Ledger.s.gear.get("武器","")
	if held!=id:
		held=id
		var item: Dictionary=Ledger.db.items.get(id,{})
		bow_equipped=item.get("attack",{}).get("shot","")=="arrow"
		mount.show_behind_parent=bow_equipped
		mount.flip_h=false
		mount.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if bow_equipped or preload("res://scripts/weapon_display.gd").GRIPS.has(id) else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		if bow_equipped:
			mount.texture=load("res://assets/bows/%s.png"%id)
		else:
			mount.texture=load(item.icon) if not item.is_empty() else null
	if id=="": return
	var spec=Ledger.db.items[id].attack
	if bow_equipped:
		var poses: Dictionary=Ledger.animations.get(kind,{})
		var hand: Vector2=BOW_HANDS[frame_index(poses.get(action,poses.idle))]
		mount.flip_h=facing<0
		mount.rotation=0
		mount.scale=Vector2.ONE*0.375
		var hand_height=hand.y*(0.65 if action=="death" else 1.0)
		mount.position=Vector2(hand.x*facing,hand_height-pose_bob())
		return
	var factor=float(spec.size)*(0.5 if id=="sun_staff" else 1.0)
	var texture_scale=factor*32.0/mount.texture.get_width()
	mount.scale=Vector2(facing*texture_scale,texture_scale)
	mount.rotation=facing*(0.64 if action in ["attack","cast"] else -0.12)
	var hand=Vector2(9,-25)
	if action=="attack": hand=Vector2(20,-21)
	elif action=="cast": hand=Vector2(-6,-23)
	elif action=="run": hand=Vector2(13,-24)
	var anchor=spec.get("grip",[-10,10])
	var grip=-Vector2(anchor[0]*facing,anchor[1])*factor
	if preload("res://scripts/weapon_display.gd").GRIPS.has(id):
		if action=="cast": hand=Vector2(12,-23)
		if action not in ["attack","cast"] and id in ["a_staff","sun_axe","sun_spear","sun_sword","sun_bow"]:
			mount.rotation=facing*0.28
		var pixel_grip:Vector2=preload("res://scripts/weapon_display.gd").GRIPS[id]-mount.texture.get_size()/2
		grip=-pixel_grip*mount.scale
	mount.position=Vector2(hand.x*facing,hand.y-floor(abs(sin(age*(12 if action=="run" else 3)))*(3 if action=="run" else 1.5)))+grip.rotated(mount.rotation)
