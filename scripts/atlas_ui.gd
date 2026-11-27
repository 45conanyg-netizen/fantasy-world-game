extends "res://scripts/ui.gd"
var chapter_entry=0
var selected_slot=0
var pending_item=""
var capture=""
var status=""
var selling=false
var inspect_label
var category="全部"
var difficulty_return="pause"
const COLORS={"普通":"594969","优秀":"386850","稀有":"325c9c","史诗":"774399","传说":"8d5526"}

const COURT=preload("res://assets/ui/brand/court.png")
const LOGO=preload("res://assets/ui/brand/logo.png")
const MASCOT=preload("res://assets/ui/brand/mascot.png")
const CHAPTER_COVERS=[
	preload("res://assets/ui/chapters/chapter_01_tidal_coast.png"),
	preload("res://assets/ui/chapters/chapter_02_crimson_castle.jpg"),
	preload("res://assets/ui/chapters/chapter_03_emerald.jpg"),
	preload("res://assets/ui/chapters/chapter_04_academy.jpg"),
	preload("res://assets/ui/chapters/chapter_05_starseed.jpg"),
	preload("res://assets/ui/chapters/chapter_06_solar.jpg"),
]
const MENU_MARKS=preload("res://assets/ui/title/menu_marks.svg")
const TITLE_IVORY=preload("res://assets/ui/title/ivory.svg")
const TITLE_AMETHYST=preload("res://assets/ui/title/amethyst.svg")

func plaque(texture):
	var frame=StyleBoxTexture.new()
	frame.texture=texture
	frame.content_margin_left=31
	frame.content_margin_right=21
	frame.content_margin_top=0
	frame.content_margin_bottom=0
	return frame

func title(message=""):
	clear()
	capture=""
	page="title"
	chapter_entry=0
	hud.hide()
	get_tree().paused=false
	var art=TextureRect.new()
	art.texture=COURT
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Prefs.language=="en":
		var wordmark=label(screen,"FANTASY WORLD",48,38,30,Dragon.PALE)
		wordmark.add_theme_constant_override("outline_size",5)
		wordmark.add_theme_color_override("font_outline_color",Dragon.DARK)
	else:
		artwork(screen,LOGO,Rect2(47,11,239,108))
	Audio.music(Audio.TITLE_THEME)
	var names=["开始游戏","继续游戏","章节总览","查看存档","按键绑定","游戏设置","退出游戏"]
	var actions=[open_page.bind("start"),continue_last,open_page.bind("chapters"),open_page.bind("slots"),open_page.bind("bindings"),open_page.bind("settings"),func():get_tree().quit()]
	var light=plaque(TITLE_IVORY)
	var violet=plaque(TITLE_AMETHYST)
	var serif=SystemFont.new()
	serif.font_names=PackedStringArray(["SimSun","Songti SC","Noto Serif CJK SC","Microsoft YaHei"])
	serif.font_weight=700
	var lettering=FontVariation.new()
	lettering.base_font=serif
	lettering.variation_embolden=.55
	var ink=Color("#403165")
	for i in names.size():
		var entry=Button.new()
		entry.name="TitleEntry%d"%i
		entry.text=Prefs.localize(names[i])
		screen.add_child(entry)
		entry.position=Vector2(86,130+i*30)
		entry.size=Vector2(161,24)
		entry.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		entry.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		entry.add_theme_font_override("font",lettering)
		entry.add_theme_font_size_override("font_size",13)
		entry.add_theme_constant_override("h_separation",3)
		entry.add_theme_stylebox_override("normal",violet if i==0 else light)
		for state in ["hover","pressed","hover_pressed","focus"]: entry.add_theme_stylebox_override(state,violet)
		for prefix in ["font","icon"]:
			entry.add_theme_color_override("font_color" if prefix=="font" else "icon_normal_color",Color.WHITE if i==0 else ink)
			for state in ["hover","pressed","hover_pressed","focus"]:
				entry.add_theme_color_override(prefix+"_"+state+"_color",Color.WHITE)
		var mark=AtlasTexture.new()
		mark.atlas=MENU_MARKS
		mark.region=Rect2((i if i<4 else i+1)*48,0,48,48)
		entry.icon=mark
		entry.add_theme_constant_override("icon_max_width",14)
		entry.pressed.connect(actions[i])
	if message!="":
		var note=label(screen,message,24,339,11,Color.WHITE)
		note.size.x=285
		note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_constant_override("outline_size",3)
		note.add_theme_color_override("font_outline_color",Color("#41315d"))

func continue_last():
	var i=Ledger.latest()
	if i<0: title("还没有冒险记录，请先开始游戏。")
	else: load_slot(i)

func load_slot(i):
	Ledger.save_path=Ledger.slot_paths[i]
	if chapter_entry>1 and chapter_entry-1 not in Ledger.slot_record(i).get("cleared",[]):
		status="此存档尚未通关上一章"
		open_page("start")
		return
	host.resume_save()
	if chapter_entry and is_instance_valid(host.hero):
		if chapter_entry==2: Ledger.s.castle_won=false
		host.enter(Ledger.db.chapters[chapter_entry-1].scene.get_file().get_basename())
		host.checkpoint()
	chapter_entry=0

func new_slot(i):
	selected_slot=i
	if Ledger.occupied(i): open_page("overwrite")
	else: open_page("difficulty")

func create_slot(difficulty):
	Ledger.save_path=Ledger.slot_paths[selected_slot]
	host.start_new(difficulty)

func request_delete(i):
	selected_slot=i
	open_page("delete")

func delete_slot():
	status="记录已删除" if Ledger.delete_slot(selected_slot) else "删除失败"
	open_page("slots")

func back():
	capture=""
	status=""
	match page:
		"confirm_sale","confirm_buy": open_page("shop")
		"discard": open_page("bag")
		"delete","overwrite","difficulty": open_page("slots")
		"start","new","slots","chapters","bindings": title()
		"replay": open_page("npc")
		"live_difficulty": open_page(difficulty_return)
		_: return false
	return true

func open_page(id):
	Audio.leave_title_music()
	if id=="live_difficulty" and page in ["pause","settings"]:
		difficulty_return=page
	if Ledger.s.chapter==6 and id in ["npc","journal","rewards","confirm_buy","confirm_sale"]:
		solar_page(id)
		return
	if Ledger.s.chapter==5 and id in ["npc","journal","complete","confirm_sale"]:
		lab_page(id)
		return
	if Ledger.s.chapter==4 and id in ["npc","journal","observatory","complete","tablet"]:
		academy_page(id)
		return
	if Ledger.s.chapter==3 and id in ["npc","journal","complete","rewards","confirm_sale"]:
		forest_page(id)
		return
	if id not in ["start","new","slots","chapters","bindings","settings","bag","shop","delete","overwrite","discard","replay","difficulty","live_difficulty"]:
		super.open_page(id)
		if id=="npc" and Ledger.s.boss_down:
			button(screen.get_child(-1),"再次挑战守闸人",18,201,150,open_page.bind("replay"))
		return
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(12,9,616,342))
	var titles={"start":"选择冒险记录","new":"全新存档","slots":"冒险记录","chapters":"章节总览","bindings":"按键绑定","settings":"游戏设置","bag":"行囊与装备","shop":"灯亭小铺","delete":"删除冒险记录","overwrite":"替换冒险记录","discard":"丢弃物品","replay":"再战潮汐女仆","difficulty":"选择游戏难度","live_difficulty":"游戏难度"}
	label(p,"达利欧的补给铺" if id=="shop" and Ledger.s.chapter==6 else "罗伯特的补给站" if id=="shop" and Ledger.s.chapter==5 else "艾琳的补给铺" if id=="shop" and Ledger.s.chapter==3 else titles[id],15,7,19)
	button(p,"返回",543,9,58,host.close_page)
	match id:
		"start","new","slots": slot_rows(p,id)
		"chapters": chapter_cards(p)
		"bindings": bindings(p)
		"settings": settings_page(p)
		"bag": inventory(p)
		"shop": shop(p)
		"delete","overwrite":
			label(p,("删除" if id=="delete" else "重新开始将替换")+" 第 %d 槽的冒险记录？"%(selected_slot+1),25,105,16)
			button(p,"确认删除" if id=="delete" else "确认重新开始",25,163,132,delete_slot if id=="delete" else open_page.bind("difficulty"))
			button(p,"取消",173,163,100,host.close_page)
		"difficulty","live_difficulty":
			var in_game=id=="live_difficulty"
			artwork(p,MASCOT,Rect2(424,94,166,206))
			label(p,"当前难度 · "+Ledger.difficulty_name(Ledger.s) if in_game else "冒险记录 %02d　·　难度随存档保存"%(selected_slot+1),25,55,14,GOLD)
			var descriptions=["原始战斗属性与经验。","主角基础属性和经验降低，敌人增强。","更强的敌人，更少的经验。"]
			for i in 3:
				var key=["easy","normal","hard"][i]
				var selected=in_game and Ledger.s.difficulty==key
				var caption=("◆ " if selected else "")+Ledger.balance.difficulty[key].name
				var apply_choice=select_difficulty.bind(key) if in_game else create_slot.bind(key)
				button(p,caption,25,103+i*58,105,apply_choice,not selected)
				label(p,descriptions[i],151,104+i*58,13)
		"discard":
			label(p,"丢弃一件「"+Ledger.db.items[pending_item].name+"」？",24,100,16)
			button(p,"确认丢弃",24,152,126,func():Ledger.remove_one(pending_item); open_page("bag"))
			button(p,"取消",164,152,100,host.close_page)
		"replay":
			label(p,"重新召唤守闸人，保留已点亮的航标。",24,100,15)
			button(p,"进入守闸室",24,152,134,func():Ledger.s.boss_down=false; host.enter("tide_chamber"); host.checkpoint())

func slot_rows(p,mode):
	for i in 3:
		var d=Ledger.slot_record(i)
		var row=panel(p,Rect2(15,50+i*82,586,73),Dragon.WELL,Dragon.EDGE)
		label(row,"冒险记录  0%d"%(i+1),10,6,13,GOLD)
		if d.is_empty():
			label(row,"记录异常" if Ledger.occupied(i) else "空存档",10,36,12,MUTED)
		else:
			var weapon_id=d.get("gear",{}).get("武器","")
			if preload("res://scripts/weapon_display.gd").GRIPS.has(weapon_id):
				icon(row,weapon_id,296,18,33)
			var stamp=Time.get_datetime_string_from_unix_time(int(d.saved_at)+Time.get_time_zone_from_system().bias*60,true)
			label(row,"白龙　%s　｜　%s　｜　%d 分 %02d 秒"%[Prefs.level_caption(d.level),Ledger.db.chapters[int(Ledger.db.maps[d.map].get("chapter",1))-1].name,int(d.get("seconds",0)/60),int(d.get("seconds",0))%60],10,27,11)
			label(row,Ledger.difficulty_name(d)+"　｜　最后保存　"+stamp,10,47,10,MUTED)
		button(row,"读取",340,26,65,load_slot.bind(i),not d.is_empty() and mode!="new" and (chapter_entry<=1 or chapter_entry-1 in d.cleared))
		button(row,"新建",414,26,65,new_slot.bind(i),chapter_entry<=1)
		button(row,"删除",487,26,65,request_delete.bind(i),Ledger.occupied(i))
	label(p,status,18,301,11,GOLD)

func choose_chapter(number):
	chapter_entry=number
	open_page("start")

func chapter_cards(p):
	var cleared=[]
	for slot in Ledger.slot_paths.size():
		for id in Ledger.slot_record(slot).get("cleared",[]):
			if id not in cleared: cleared.append(id)
	for i in Ledger.db.chapters.size():
		var ch=Ledger.db.chapters[i]
		var completed=i+1 in cleared
		var unlocked=i==0 or i in cleared
		var card=panel(p,Rect2(15+i%3*198,47+floori(i/3.0)*143,186,133),
			Color("#f5eadc") if completed else Dragon.PEARL if unlocked else Dragon.WELL,
			Dragon.GOLD if completed or unlocked else Dragon.EDGE)
		var pic=artwork(card,CHAPTER_COVERS[i],Rect2(5,5,176,62),TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		pic.name="ChapterCover%d"%i
		pic.modulate=Color("#9b8ba7") if not unlocked else Color.WHITE
		pic.mouse_filter=Control.MOUSE_FILTER_STOP
		pic.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		pic.tooltip_text=Prefs.localize("点击试听 · "+ch.name)
		pic.gui_input.connect(preview_music.bind(ch.music))
		var number=panel(card,Rect2(10,10,25,18),Dragon.DARK,Dragon.GOLD)
		label(number,"%02d"%(i+1),5,1,10,Dragon.PALE)
		if not unlocked:
			var locked=panel(card,Rect2(150,10,26,20),Dragon.DARK,Dragon.EDGE)
			artwork(locked,Dragon.LOCK,Rect2(6,3,14,14))
		else:
			artwork(card,Dragon.CREST,Rect2(153,71,21,15))
		label(card,ch.name+("·终章" if i==5 else ""),8,70,13)
		label(card,"✦  已通关" if completed else "已解锁" if unlocked else "未解锁",9,90,10,GOLD if completed else MUTED)
		button(card,"进入章节",7,106,172,choose_chapter.bind(i+1),unlocked and ch.scene!="")

func preview_music(event,path):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT: Audio.music(path)

func bindings(p):
	var i=0
	for action in Prefs.DEFAULTS:
		var x=20+i%2*295
		var y=53+floori(i/2.0)*42
		label(p,Ledger.db.skills.get(action,{}).get("name",Prefs.NAMES.get(action,action)),x,y+2)
		var names=[]
		for code in Prefs.keys(action): names.append(OS.get_keycode_string(code))
		button(p,"按下新键…" if capture==action else " / ".join(names),x+81,y,163,listen.bind(action))
		i+=1
	label(p,status,20,276,12,GOLD)
	button(p,"恢复默认按键",20,302,140,func():Prefs.reset_keys(); capture=""; status="已恢复默认按键"; open_page("bindings"))

func listen(action):
	capture=action
	status="按下要使用的按键"
	open_page("bindings")

func _input(e):
	if page!="bindings" or capture=="" or not e is InputEventKey or not e.pressed or e.echo: return
	var ok=Prefs.bind_key(capture,e.physical_keycode)
	status="绑定已保存" if ok else "该键已被占用，请选择其他按键"
	if ok: capture=""
	get_viewport().set_input_as_handled()
	open_page("bindings")

func settings_page(p):
	label(p,"语言",462,57,12)
	var language=OptionButton.new()
	language.name="LanguageSelector"
	p.add_child(language)
	language.position=Vector2(462,76)
	language.size=Vector2(126,24)
	language.add_item("中文")
	language.add_item("English")
	language.select(1 if Prefs.language=="en" else 0)
	language.item_selected.connect(func(index):
		var saved=Prefs.choose_language("en" if index==1 else "zh")
		open_page("settings")
		if not saved:
			label(screen.get_child(-1),"语言设置写入失败。",462,106,10,GOLD)
	)
	var i=0
	for bus in ["Master","Music","Effects"]:
		label(p,["主音量","背景音乐","音效"][i],24,56+i*41)
		var slider=HSlider.new()
		p.add_child(slider)
		slider.position=Vector2(135,58+i*41)
		slider.size=Vector2(280,18)
		slider.max_value=1.0
		slider.step=0.01
		slider.value=Prefs.config.get_value("audio",bus,0.75)
		slider.value_changed.connect(func(v): Audio.volume(bus,v))
		i+=1
	var full=Prefs.config.get_value("screen","full",false)
	button(p,"全屏　"+("开" if full else "关"),24,195,130,func():Prefs.set_option("screen","full",not full); Prefs.apply_display(); open_page("settings"))
	var sizes=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
	var current=Prefs.config.get_value("screen","size",sizes[1])
	button(p,"%d × %d"%[current.x,current.y],170,195,160,func():Prefs.set_option("screen","size",sizes[(sizes.find(current)+1)%sizes.size()]); Prefs.apply_display(); open_page("settings"),not full)
	button(p,"镜头平滑　"+("开" if Ledger.camera_smoothing else "关"),344,195,150,host.smooth)
	artwork(p,MASCOT,Rect2(470,221,116,105))
	var in_game=is_instance_valid(host.hero)
	if in_game:
		button(p,"难度 · "+Ledger.difficulty_name(Ledger.s),24,235,130,open_page.bind("live_difficulty"))
	button(p,"恢复默认设置",24,290 if in_game else 253,130,reset_options)

func select_difficulty(key):
	var saved=host.change_difficulty(key)
	open_page("live_difficulty")
	if not saved:
		label(screen.get_child(-1),"难度已生效，存档写入失败。",25,292,11,GOLD)

func reset_options():
	for bus in ["Master","Music","Effects"]: Audio.volume(bus,0.75)
	Prefs.set_option("screen","full",false)
	Prefs.set_option("screen","size",Vector2i(1280,720))
	Prefs.apply_display()
	if not Ledger.camera_smoothing: host.smooth()
	open_page("settings")
func icon(parent,id,x,y,sz):
	var pic=TextureRect.new()
	parent.add_child(pic)
	preload("res://scripts/weapon_display.gd").configure(pic,id)
	if parent is Button and preload("res://scripts/weapon_display.gd").GRIPS.has(id):
		parent.detail_weapon=id
	pic.position=Vector2(x,y)
	pic.size=Vector2(sz,sz)

func show_drops(names):
	msg("获得　"+"、".join(names))
	var column=0
	for id in preload("res://scripts/weapon_display.gd").GRIPS:
		if Ledger.db.items[id].name in names:
			icon(notice,id,column*25,19,24)
			column+=1

func describe(id):
	var item=Ledger.db.items[id]
	var attr=[]
	for k in item.stats: attr.append("%s +%d"%[Prefs.stat_caption(k),item.stats[k]])
	var words=item.name+"　"+item.rarity+" · "+item.slot+"\n"+"　".join(attr)
	if item.has("attack"):
		words+="\n射程 %d　间隔 %.2f 秒"%[item.attack.reach,item.attack.cd]
	if item.has("description"): words+="\n"+item.description
	return Prefs.localize(words+"\n"+item.source+"　售价 %d 金"%item.sell)

func inventory(p):
	var s=Ledger.s
	var left=panel(p,Rect2(13,45,218,281),Dragon.WELL,Dragon.EDGE)
	label(left,"白龙   "+Prefs.level_caption(s.level),9,5,14,GOLD)
	var avatar=preload("res://scripts/figure.gd").new()
	avatar.position=Vector2(36,82)
	avatar.scale=Vector2(0.85,0.85)
	left.add_child(avatar)
	label(left,"%s %d / %d\n%s %d / %d\n%s %d    %s %d"%[
		Prefs.stat_caption("hp"),s.hp,Ledger.stat("hp"),Prefs.stat_caption("mp"),s.mp,Ledger.stat("mp"),
		Prefs.stat_caption("atk"),Ledger.stat("atk"),Prefs.stat_caption("def"),Ledger.stat("def"),
	],80,28,11)
	var i=0
	for slot in ["武器","头盔","衣服","手套","鞋子","饰品"]:
		var id=s.gear.get(slot,"")
		var x=7+i%2*102
		var y=94+floori(i/2.0)*27
		var b=button(left,slot+" · "+("空" if id=="" else "卸下"),x,y,98,func():Ledger.unequip(slot); open_page("bag"),id!="")
		if id!="":
			if preload("res://scripts/weapon_display.gd").GRIPS.has(id):
				icon(b,id,1,2,19)
			else:
				icon(b,id,2,3,15)
			b.tooltip_text=describe(id)
		i+=1
	label(left,"属性点　%d"%s.points,9,178,11,GOLD)
	i=0
	for k in ["str","dex","int","luk"]:
		button(left,"%s %d  +"%[Prefs.stat_caption(k),Ledger.stat(k)],7+i%2*102,204+floori(i/2.0)*30,98,host.allocate.bind(k),s.points>0)
		i+=1
	var grid=Ledger.slots()
	label(p,"行囊  %d / 100"%Ledger.stacks().size(),240,44,12,GOLD)
	label(p,"%d 金"%s.gold,539,44,12,GOLD)
	var filters=["全部","武器","防具","消耗品","素材"]
	var picker=OptionButton.new()
	p.add_child(picker)
	picker.position=Vector2(378,40)
	picker.size=Vector2(74,22)
	for f in filters: picker.add_item(Prefs.localize(f))
	picker.select(filters.find(category))
	picker.item_selected.connect(func(n): category=filters[n]; open_page("bag"))
	button(p,"整理",461,40,59,func(): Ledger.sort_bag(); open_page("bag"))
	for j in Ledger.CAPACITY:
		var cell=preload("res://scripts/bag_cell.gd").new()
		p.add_child(cell)
		cell.index=j
		cell.refresh=open_page.bind("bag")
		cell.focus_mode=Control.FOCUS_NONE
		cell.position=Vector2(241+j%10*36,67+floori(j/10.)*24)
		cell.size=Vector2(34,23)
		var stack=grid[j]
		cell.add_theme_stylebox_override("normal",Dragon.box(Dragon.WELL,Dragon.EDGE,4))
		if stack==null: continue
		var id=stack[0]
		var item=Ledger.db.items[id]
		var group="防具" if item.slot in ["头盔","衣服","手套","鞋子","饰品"] else item.slot
		if category!="全部" and category!=group:
			cell.disabled=true
			continue
		cell.item_id=id
		cell.tooltip_text=describe(id)
		cell.add_theme_stylebox_override("normal",Dragon.box(Color("#fbf1f8"),Color(COLORS[item.rarity]).lightened(.42),4))
		icon(cell,id,6 if preload("res://scripts/weapon_display.gd").GRIPS.has(id) else 5,1,21)
		if stack[1]>1: label(cell,str(stack[1]),17,10,9,GOLD)
		cell.pressed.connect(host.item_action.bind(id))
		cell.gui_input.connect(bag_click.bind(id))
	label(p,"点击使用／穿戴　·　拖动换位　·　右键丢弃",241,310,10,MUTED)

func bag_click(event,id):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		pending_item=id
		open_page("discard")

func shop(p):
	button(p,"采购",14,46,80,shop_mode.bind(false),selling)
	button(p,"出售",99,46,80,shop_mode.bind(true),not selling)
	label(p,"持有 %d 金"%Ledger.s.gold,200,48,12,GOLD)
	label(p,Ledger.last_issue,359,49,11,GOLD)
	panel(p,Rect2(10,76,596,256),Dragon.WELL,Dragon.EDGE)
	var scroll=ScrollContainer.new()
	p.add_child(scroll)
	scroll.position=Vector2(14,81)
	scroll.size=Vector2(589,248)
	var grid=GridContainer.new()
	grid.columns=3
	scroll.add_child(grid)
	for id in Ledger.db.items:
		var item=Ledger.db.items[id]
		if Ledger.s.chapter in [3,5,6]:
			if selling and not Ledger.forest_sellable(id): continue
			if not selling and id not in (Ledger.db.sun.stock if Ledger.s.chapter==6 else Ledger.db.lab.stock if Ledger.s.chapter==5 else Ledger.db.forest.stock): continue
		elif not selling and id in ["mana","ration"]: continue
		if selling and Ledger.s.bag.get(id,0)<=0: continue
		if not selling and item.price<=0: continue
		var price=item.sell if selling else item.price
		var card=button(grid,"",0,0,186,trade.bind(id),selling or Ledger.s.chapter in [5,6] or Ledger.s.gold>=price)
		card.custom_minimum_size=Vector2(186,53)
		icon(card,id,6,7,36)
		label(card,item.name,49,4,12,Color(COLORS[item.rarity]))
		label(card,("售出" if selling else "购买")+"  %d 金"%price,49,27,11,GOLD)
		card.tooltip_text=describe(id)

func shop_mode(mode):
	selling=mode
	Ledger.last_issue=""
	open_page("shop")

func trade(id):
	Ledger.last_issue=""
	if Ledger.s.chapter==6:
		pending_item=id
		open_page("confirm_sale" if selling else "confirm_buy")
		return
	if selling and Ledger.s.chapter in [3,5]:
		pending_item=id
		open_page("confirm_sale")
		return
	if selling: Ledger.sell(id)
	else: Ledger.buy(id)
	if Ledger.s.chapter in [3,5]: host.checkpoint()
	open_page("shop")

func forest_page(id):
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(85,32,470,296))
	var titles={"npc":"森林商人·艾琳","journal":"收集森林露珠","rewards":"古树祭坛 · 守护灵赠礼","complete":"翡翠森境已通关","confirm_sale":"确认出售"}
	label(p,"翡翠森境　 /　 第三章",18,12,11,MINT)
	label(p,titles[id],18,35,20,GOLD)
	button(p,"返回",393,13,58,host.close_page)
	if id in ["npc","journal"]:
		var q=int(Ledger.s.dew_quest)
		var quantity=mini(5,int(Ledger.s.bag.get("dew",0)))
		label(p,["清晨的露珠能让萤灯亮上一整晚。愿意帮我收集五个吗？","森林露珠　%d / 5　　去小径寻找森林生灵。"%quantity,"委托已交付。今夜的萤灯会为你照亮归途。"][q],18,96,13)
		label(p,"交付奖励　65 金　·　生命药水 ×2",18,139,12,MINT)
		if id=="npc":
			if q<2: button(p,"接取委托" if q==0 else "交付露珠",18,191,128,do_dew,q==0 or quantity==5)
			button(p,"购买与出售",158,191,135,shop_mode.bind(false))
		label(p,status,18,247,11,GOLD)
	elif id=="confirm_sale":
		var it=Ledger.db.items[pending_item]
		icon(p,pending_item,18,93,38)
		label(p,"出售一件「%s」，获得 %d 金？"%[it.name,it.sell],72,105,14)
		button(p,"确认出售",18,174,110,func(): Ledger.sell(pending_item); host.checkpoint(); open_page("shop"))
		button(p,"取消",141,174,90,open_page.bind("shop"))
	else:
		if id=="complete": button(p,"前往星辉魔法学院",280,78,137,func(): host.enter("academy_gate"); host.checkpoint())
		label(p,"第四章航标已解锁" if id=="complete" else "再次挑战守护灵，可收集其余装备。",18,84,15)
		label(p,"炫彩猫娘套　%d / 4　　奖励箱　%d"%[Ledger.s.cat_collection.size(),Ledger.s.cat_pending.size()],18,124,13,MINT)
		for i in Ledger.db.forest.rare.size():
			var key=Ledger.db.forest.rare[i]
			icon(p,key,19+i*102,158,28)
			label(p,Ledger.db.items[key].name,17+i*102,186,10,GOLD if key in Ledger.s.cat_collection else MUTED)
		button(p,"领取箱中奖励",18,226,126,func(): Ledger.claim_cat(); host.checkpoint(); open_page(id),not Ledger.s.cat_pending.is_empty())
		button(p,"重复挑战",154,226,110,host.cat_replay)
		button(p,"返回森林入口",282,226,134,host.return_forest)
		if not Ledger.s.cat_pending.is_empty(): label(p,"请留出背包空间后领取。",18,261,11,GOLD)

func academy_page(id):
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(64,32,512,296))
	var titles={"npc":Ledger.db.academy.npc,"journal":"学院探索记录","tablet":"古代石碑","observatory":"星辉院长","complete":"第四章完成 · 星门开启"}
	label(p,"星辉魔法学院　／　第四章",18,12,11,MINT)
	label(p,titles[id],18,38,20,GOLD)
	button(p,"关闭",430,14,64,play)
	match id:
		"npc","journal":
			label(p,"学院结界误判了你的来意。去观测台找院长，她守着古代星核。",18,82,13)
			label(p,"遗失的星辰书页　%d / 5"%mini(5,int(Ledger.s.bag.get("a_page",0))),18,124,15,GOLD)
			label(p,["莉雅想请你寻找从典籍中飘走的五张书页。","寻找魔法书灵，或检查大门与秘库的高台。","已归还书页。莉雅将你的名字写入学院探索记录。"][int(Ledger.s.page_quest)],18,160,12)
			if id=="npc" and Ledger.s.page_quest<2:
				button(p,"接取委托" if Ledger.s.page_quest==0 else "交付五张书页",18,204,140,academy_quest,Ledger.s.page_quest==0 or Ledger.s.bag.get("a_page",0)>=5)
			label(p,status,18,252,11,MINT)
		"tablet":
			label(p,"夜幕初垂，一星引路。月轮随后，朝日终临。",18,105,16,GOLD)
			label(p,"石碑边缘刻着三枚符号：星纹、月纹、日纹。",18,151,13)
		"observatory":
			label(p,"你的力量足以守护星核。我为你开启秘库，余下的路由星纹指引。",18,83,13)
			label(p,"星辉贤者套　%d / 4　　待领取　%d"%[Ledger.s.dean_collection.size(),Ledger.s.dean_pending.size()],18,120,13,MINT)
			for i in Ledger.db.academy.rare.size():
				var reward=Ledger.db.academy.rare[i]
				if Ledger.db.items[reward].has("attack"): icon(p,reward,344+i*32,117,30)
			label(p,status,18,153,12,GOLD)
			button(p,"前往星辰秘库",18,207,137,func():host.enter("academy_vault");host.checkpoint())
			button(p,"重新挑战",171,207,116,func():Ledger.s.dean_fighting=true;host.enter("academy_dome");host.checkpoint())
			button(p,"领取箱中奖励",301,207,140,func():Ledger.claim_rewards(Ledger.s.dean_collection,Ledger.s.dean_pending);host.checkpoint();open_page(id),not Ledger.s.dean_pending.is_empty())
		"complete":
			label(p,"三纹归位，中央魔法阵点亮了秘库的传送门。",18,102,15)
			label(p,"第五章航标已解锁",18,148,15,GOLD)
			button(p,"返回学院大门",18,205,142,host.return_forest)
			button(p,"留在秘库",175,205,120,play)
			button(p,"前往星种研究所",311,205,153,func():host.enter("lab_lobby");host.checkpoint())

func academy_quest():
	var q=Ledger.db.academy.quest
	if Ledger.s.page_quest==0:
		Ledger.s.page_quest=1
	elif Ledger.s.page_quest==1 and Ledger.s.bag.get("a_page",0)>=q.required:
		var before=Ledger.s.bag.duplicate()
		for i in int(q.required): Ledger.remove_one("a_page")
		for i in int(q.potions):
			if not Ledger.receive("mana"):
				Ledger.s.bag=before
				status="请为魔力药水留出空间。"
				open_page("npc")
				return
		Ledger.s.gold+=q.gold
		Ledger.s.page_quest=2
		status="已获得 %d 金、魔力药水 ×2 和学院探索记录"%q.gold
	host.checkpoint()
	open_page("npc")

func lab_page(id):
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(65,30,510,300))
	label(p,"星种研究所　／　第五章",18,14,11,MINT)
	var titles={"npc":"罗伯特 · 补给与门禁","journal":Ledger.db.lab.quest,"complete":"云端主控室已恢复","confirm_sale":"确认出售"}
	label(p,titles[id],18,39,20,GOLD)
	button(p,"返回",427,14,62,host.close_page)
	if id=="complete":
		label(p,"两枚生命核心均已解除。第六章航标已解锁。",18,100,15)
		button(p,"再战豆神",18,183,130,func():Ledger.s.bean_life=1; host.enter("lab_cloud");host.checkpoint())
		button(p,"返回前厅",165,183,126,host.return_forest)
		button(p,"前往太阳神殿",305,183,140,func():host.enter("sun_field");host.checkpoint())
	elif id=="confirm_sale":
		var it=Ledger.db.items[pending_item]
		icon(p,pending_item,18,99,34)
		label(p,"出售一件「%s」，获得 %d 金？"%[it.name,it.sell],66,106,14)
		button(p,"确认出售",18,179,124,func():Ledger.sell(pending_item);host.checkpoint();open_page("shop"))
		button(p,"取消",157,179,100,open_page.bind("shop"))
	else:
		var s=Ledger.s
		var held=int(s.bag.get("flash_head",0))
		label(p,["主控室请求身份验证。带回三个闪光的头颅，我就为你授权。","走廊东段检测到黄色闪光。它捧腹大笑时，请避开前方声波。","交付记录已确认。你的主控室通行权限永久有效。"][int(s.lab_quest)],18,89,12)
		label(p,"收集闪光的头颅　%d / 3　　已击败 %d 次"%[3 if s.lab_quest==2 else mini(3,held),s.flash_kills],18,133,14,GOLD)
		if s.heads_waiting>0: label(p,"代管 %d 个 · 腾出背包空间后与罗伯特交谈领取"%s.heads_waiting,18,164,11,MINT)
		if id=="npc":
			if s.lab_quest<2: button(p,"接取委托" if s.lab_quest==0 else "交付三个头颅",18,205,139,func(): status=Ledger.lab_contract();host.checkpoint();open_page("npc"),s.lab_quest==0 or held>=3)
			button(p,"购买与出售",171,205,132,shop_mode.bind(false))
		label(p,status,18,256,11,GOLD)

func do_dew():
	status=Ledger.dew_action()
	host.checkpoint()
	open_page("npc")

func solar_page(id):
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(65,30,510,300))
	label(p,"第六章　／　太阳神殿",18,14,11,GOLD)
	label(p,{"npc":"太阳商人·达利欧","journal":"神殿手记","rewards":"神殿奖励箱","confirm_buy":"确认采购","confirm_sale":"确认出售"}[id],18,41,21)
	button(p,"返回",427,14,62,host.close_page)
	if id in ["confirm_buy","confirm_sale"]:
		var it=Ledger.db.items[pending_item]
		var buying=id=="confirm_buy"
		icon(p,pending_item,20,103,40)
		label(p,("购买" if buying else "出售")+"一件「%s」　%d 金"%[it.name,it.price if buying else it.sell],76,112,15,GOLD)
		button(p,"确认交易",20,178,138,func():
			if buying: Ledger.buy(pending_item)
			else: Ledger.sell(pending_item)
			host.checkpoint()
			open_page("shop")
		)
		button(p,"取消",170,178,110,open_page.bind("shop"))
		return
	if id=="npc":
		label(p,"从花海往东走。三座神像都点亮时，日轮才会开门。",19,96,14)
		button(p,"购买与出售",20,176,138,shop_mode.bind(false))
	elif id=="journal":
		label(p,"花海守敌　%d　　回廊守敌　%d　　祭坛护卫　%d"%[Ledger.sun_remaining("sun_field"),Ledger.sun_remaining("sun_gallery"),Ledger.sun_remaining("sun_altar")],19,103,14)
		label(p,"六章冒险已通关" if Ledger.s.sun.won else "穿过黄金门，在神殿核心迎战太阳神女。",19,139,14,GOLD)
	else:
		var names=[]
		for k in Ledger.s.sun.waiting: names.append("%s ×%d"%[Ledger.db.items[k].name,Ledger.s.sun.waiting[k]])
		label(p,"奖励箱已清空" if names.is_empty() else "　".join(names),20,102,12)
		var column=0
		for key in Ledger.s.sun.waiting:
			if preload("res://scripts/weapon_display.gd").GRIPS.has(key):
				icon(p,key,20+column*34,128,30)
				column+=1
	if id!="rewards":
		button(p,"查看奖励箱",177,176,130,open_page.bind("rewards"))
	else:
		button(p,"领取奖励",20,175,132,func():status=Ledger.sun_claim();host.checkpoint();open_page("rewards"),not Ledger.s.sun.waiting.is_empty())
	label(p,status,19,239,12,GOLD)

var film_index=0
var film_time=0.0
var film_save_error: Label
const MEMORIES=["潮水退去，守灯人又点起了海岸的第一盏灯。","绯月古堡的长窗里，烛光终于安稳下来。","森林里的萤火贴着露水，照亮归家的路。","观测台重新打开穹顶，学生们数着整夜的星。","主控室的信号越过云层，送来了平安的消息。","白龙回望花海。六章旅途的尽头，也是万物如常的一天。"]

func begin_ending():
	if Ledger.s.sun.credits: return
	hud.hide()
	get_tree().paused=true
	Audio.music(Ledger.db.sun.ending_music)
	film_time=0
	film_index=0
	show_memory()
	if Ledger.s.sun.story: finish_film()

func show_memory():
	clear()
	film_save_error=null
	page="ending"
	var index=maxi(0,film_index-1)
	var ch=Ledger.db.chapters[index]
	var memory=CHAPTER_COVERS[index]
	if film_index==0: memory=preload("res://assets/sun/core.jpg")
	var pic=TextureRect.new()
	screen.add_child(pic)
	pic.texture=memory
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size=Vector2(640,360)
	pic.modulate.a=.35
	pic.create_tween().tween_property(pic,"modulate:a",1,.6)
	var panel_box=panel(screen,Rect2(0,239,640,121),Dragon.PEARL,Dragon.GOLD)
	label(panel_box,"太阳神女" if film_index==0 else ch.name,27,13,17,GOLD)
	label(panel_box,"你让日轮重归平静。愿你守住的每一道微光，都能照亮回家的路。" if film_index==0 else MEMORIES[index],27,45,13)
	if film_index==0:
		label(panel_box,"日轮圣枪、圣女神谕　·　可在神殿奖励箱领取满包寄存物品" if not Ledger.s.sun.waiting.is_empty() else "已收入行囊　·　日轮圣枪、圣女神谕",27,83,10,GOLD)
	if film_index<6:
		button(panel_box,"下一幕",524,82,91,advance_film)
	button(panel_box,"返回主菜单",395 if film_index<6 else 494,82,120,finish_film)

func _process(dt):
	super(dt)
	if page=="ending" and not is_instance_valid(film_save_error):
		film_time+=dt
		if film_time>=4.8: advance_film()

func advance_film():
	if film_index>=6:
		finish_film()
		return
	film_time=0
	film_index+=1
	show_memory()

func skip_film():
	finish_film()

func finish_film():
	Ledger.s.sun.story=true
	Ledger.s.sun.credits=true
	if host.checkpoint(): host.to_title()
	elif not is_instance_valid(film_save_error):
		film_save_error=label(screen,"写入失败，请再次选择返回主菜单",27,224,12,GOLD)
