extends CanvasLayer
var host
var canvas := Control.new()
var screen := Control.new()
var hud := Control.new()
var page := ""
var hp
var mp
var xp
var level
var hint
var boss_label
var zone
var solar_ward
var solar_status
var boss_hp
var skills
var notice
var timer := 0.0
const Dragon = preload("res://scripts/dragon_theme.gd")
const MILK = Dragon.TEXT
const GOLD = Dragon.ACCENT
const MINT = Dragon.LILAC
const MUTED = Dragon.MUTED
const INK = Dragon.PEARL
var boss_frame: Panel
var boss_portrait: TextureRect
const BOSS_PORTRAITS = {
	"maid": preload("res://assets/ui/portraits/maid.png"),
	"duchess": preload("res://assets/ui/portraits/duchess.png"),
	"cat": preload("res://assets/ui/portraits/cat.png"),
	"dean": preload("res://assets/ui/portraits/dean.png"),
	"bean": preload("res://assets/ui/portraits/bean.png"),
	"sol": preload("res://assets/ui/portraits/sol.png"),
}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.theme = Dragon.build()
	for c in [hud,screen]:
		canvas.add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	make_hud()

func artwork(parent,texture,rect,fit=TextureRect.STRETCH_KEEP_ASPECT_CENTERED):
	var pic=TextureRect.new()
	parent.add_child(pic)
	pic.texture=texture
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=fit
	pic.position=rect.position
	pic.size=rect.size
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return pic

func panel(parent,r,c,b):
	var p = Panel.new()
	parent.add_child(p)
	p.position=r.position
	p.size=r.size
	p.add_theme_stylebox_override("panel",Dragon.box(c,b,0 if b.a==0 else 7,parent==screen and b.a>0))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return p

func page_frame(rect):
	if is_instance_valid(host.hero):
		panel(screen,Rect2(0,0,640,360),Dragon.VEIL,Color.TRANSPARENT)
	else:
		var backdrop=artwork(screen,Dragon.STARLIGHT,Rect2(0,0,640,360),TextureRect.STRETCH_SCALE)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame=panel(screen,rect,INK,Dragon.GOLD)
	var rule=ColorRect.new()
	rule.color=Dragon.EDGE
	rule.position=Vector2(15,39)
	rule.size=Vector2(rect.size.x-30,1)
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(rule)
	artwork(frame,Dragon.CREST,Rect2(rect.size.x-111,9,27,19))
	return frame

func label(parent,words,x,y,sz=12,col=MILK):
	var l=Label.new()
	parent.add_child(l)
	l.text=Prefs.localize(words)
	if Prefs.language=="en" and parent is Panel and l.text.length()>65:
		l.custom_minimum_size.x=maxf(60,parent.size.x-x-14)
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.position=Vector2(x,y)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Dragon.PALE if parent==hud else col)
	if parent==hud:
		l.add_theme_constant_override("outline_size",3)
		l.add_theme_color_override("font_outline_color",Dragon.DARK)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return l

func button(parent,words,x,y,w,callable,enabled=true):
	var b=preload("res://scripts/item_button.gd").new()
	parent.add_child(b)
	b.text=Prefs.localize(words)
	b.clip_text=Prefs.language=="en"
	b.position=Vector2(x,y)
	b.size=Vector2(w,23)
	b.disabled=not enabled
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(callable)
	return b

func bar(parent,x,y,w,h,c):
	var b=ProgressBar.new()
	parent.add_child(b)
	b.position=Vector2(x,y)
	b.show_percentage=false
	b.add_theme_font_size_override("font_size",1)
	b.add_theme_stylebox_override("background",Dragon.box(Dragon.WELL,Color.TRANSPARENT,2))
	b.add_theme_stylebox_override("fill",Dragon.box(c,Color.TRANSPARENT,2))
	b.size=Vector2(w,h)
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return b

func make_hud():
	var frame=panel(hud,Rect2(10,8,211,52),Dragon.PEARL,Dragon.EDGE)
	var hero_portrait=artwork(frame,preload("res://assets/ui/portraits/hero.png"),Rect2(5,5,42,42))
	hero_portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	level=label(frame,"",52,2,9)
	level.add_theme_constant_override("line_spacing",0)
	hp=bar(frame,52,26,151,6,Color("#be5c96"))
	mp=bar(frame,52,35,151,4,Color("#7972cd"))
	xp=bar(frame,52,43,151,3,Color("#b98439"))
	boss_frame=panel(hud,Rect2(229,8,241,52),Dragon.PEARL,Dragon.EDGE)
	boss_frame.hide()
	boss_portrait=artwork(boss_frame,null,Rect2(5,5,42,42))
	boss_portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	boss_label=label(boss_frame,"",52,5,10)
	boss_hp=bar(boss_frame,52,26,181,6,Color("#985ccf"))
	solar_ward=bar(boss_frame,52,27,181,4,Color("#b88731"))
	solar_status=label(boss_frame,"",52,33,8)
	zone=label(hud,"",489,9,11,MINT)
	hint=label(hud,"",13,311,12,GOLD)
	skills=label(hud,"",13,334,11,MILK)
	notice=label(hud,"",203,65,12,MINT)

func msg(words):
	for child in notice.get_children(): child.queue_free()
	notice.text=Prefs.localize(words)
	timer=3.5

func _process(dt):
	if not hud.visible or not is_instance_valid(host.hero): return
	timer-=dt
	notice.visible=timer>0
	var s=Ledger.s
	for set in [[hp,s.hp,Ledger.stat("hp")],[mp,s.mp,Ledger.stat("mp")],[xp,s.xp,Ledger.threshold()]]:
		set[0].max_value=set[2]
		set[0].value=set[1]
	level.text="%s  %s\n%s %d/%d   %s %d"%[
		Prefs.localize("白龙"),Prefs.level_caption(s.level),
		Prefs.stat_caption("hp"),s.hp,Ledger.stat("hp"),Prefs.stat_caption("mp"),s.mp,
	]
	hint.text=Prefs.localize(host.context_hint().replace("E   ",Prefs.key_name("interact")+"   "))
	zone.text=Prefs.localize(("%02d  /  %s"%[s.chapter,host.room.config.name]) if s.chapter>=2 else "01  /  "+("潮汐海岸" if s.map=="tide_forest" else "守闸室"))
	var cds=[]
	for key in ["breaker","pulse"]:
		var t=host.hero.cd.get(key,0.0)
		cds.append("%.1fs"%t if t>0 else Ledger.db.skills[key].name)
	skills.text=Prefs.localize("%s 普攻    %s %s    %s %s    ·    %s 行囊    %s 委托    %s 暂停" % [Prefs.key_name("strike"),Prefs.key_name("breaker"),cds[0],Prefs.key_name("pulse"),cds[1],Prefs.key_name("bag"),Prefs.key_name("journal"),Prefs.key_name("pause")])
	var boss=host.boss
	var shown=is_instance_valid(boss) and boss.active and boss.hp>0
	var sun=shown and boss.kind=="sol"
	boss_frame.visible=shown
	boss_hp.position.y=18 if sun else 26
	solar_ward.visible=sun
	solar_status.visible=sun
	boss_label.visible=shown
	boss_hp.visible=shown
	if shown:
		var portrait:Texture2D=BOSS_PORTRAITS.get(boss.kind)
		if boss_portrait.texture!=portrait: boss_portrait.texture=portrait
		boss_hp.max_value=boss.cfg.hp
		boss_hp.value=boss.hp
		boss_label.text=Prefs.localize("%s   %s   %s" % [boss.cfg.name,["Ⅰ","Ⅱ","Ⅲ"][boss.phase-1],boss.move_name if boss.state=="Cast" else ""])
		if sun:
			solar_ward.max_value=Ledger.sun_shield(boss.phase)
			solar_ward.value=boss.shield
			boss_label.text=Prefs.localize("太阳神女　生命 %d/3　%s"%[boss.phase,Ledger.db.sun.forms[boss.phase-1]])
			solar_status.text=Prefs.localize("%s %d/%d　护盾 %d/%d　%s"%[Prefs.stat_caption("hp"),boss.hp,boss.cfg.hp,boss.shield,solar_ward.max_value,"虚弱" if boss.state=="Weak" else boss.move_name if boss.state=="Cast" else ""])
		if boss.kind=="bean": boss_label.text="豆神　生命 %d / 2　%s"%[boss.phase,boss.move_name if boss.state=="Cast" else ""]

func clear():
	for c in screen.get_children():
		screen.remove_child(c)
		c.queue_free()

func title(message=""):
	clear()
	page="title"
	hud.hide()
	panel(screen,Rect2(0,0,276,360),Dragon.PEARL,Dragon.GOLD)
	label(screen,"F A N T A S Y    W O R L D",34,40,12,GOLD)
	label(screen,"幻想大陆",31,68,42)
	label(screen,"第一章   /   潮汐海岸",35,136,15,MINT)
	button(screen,"启程   ·   新的航行",35,188,178,func(): open_page("confirm") if FileAccess.file_exists(Ledger.save_path) else host.start_new())
	button(screen,"继续航行",35,219,178,host.resume_save,FileAccess.file_exists(Ledger.save_path) or FileAccess.file_exists(Ledger.save_path+".bak"))
	button(screen,"设置",35,250,85,func():open_page("settings"))
	button(screen,"退出",128,250,85,func():get_tree().quit())
	label(screen,message if message else "A / D 移动     空格跳跃     E 交互",35,315,10,MUTED)

func play():
	clear()
	page=""
	hud.show()
	get_tree().paused=false

func open_page(id):
	clear()
	page=id
	get_tree().paused=true
	var p=page_frame(Rect2(86,30,468,300))
	var titles={"pause":"冒险暂停","settings":"显示设置","bag":"行囊与装备","journal":"航行委托","npc":"守灯人 · 榆婆","shop":"灯亭小铺","death":"潮灯为你再亮","complete":"航标已点亮","confirm":"开始新的航行"}
	label(p,titles.get(id,""),15,7,19)
	if id not in ["death","complete"]:
		button(p,"关闭",395,13,56,host.close_page)
	match id:
		"pause":
			button(p,"继续游戏",18,78,140,play)
			button(p,"记录当前位置",18,111,140,host.manual_save)
			button(p,"返回标题",18,144,140,host.to_title)
			button(p,"显示设置",18,177,140,func():open_page("settings"))
			button(p,"难度 · "+Ledger.difficulty_name(Ledger.s),18,210,140,func():open_page("live_difficulty"))
			label(p,"%s / %s 移动　%s 跳跃\n%s 普攻　%s %s　%s %s\n%s 互动　%s 行囊　%s 委托"%[Prefs.key_name("left"),Prefs.key_name("right"),Prefs.key_name("jump"),Prefs.key_name("strike"),Prefs.key_name("breaker"),Ledger.db.skills.breaker.name,Prefs.key_name("pulse"),Ledger.db.skills.pulse.name,Prefs.key_name("interact"),Prefs.key_name("bag"),Prefs.key_name("journal")],177,79,12,MUTED)
		"settings":
			button(p,"镜头平滑   "+("开" if Ledger.camera_smoothing else "关"),18,81,160,host.smooth)
		"confirm":
			label(p,"启程会以新角色进度替换当前冒险记录。",18,78,13)
			button(p,"开始新航行",18,126,140,host.start_new)
		"death":
			label(p,"罗伯特已将你送回前厅。" if Ledger.s.chapter==5 else "学院的星灯重新亮起。" if Ledger.s.chapter==4 else "艾琳在森林入口为你备好了补给。" if Ledger.s.chapter==3 else "烛火仍在前庭燃烧。" if Ledger.s.chapter==2 else "你听见远处的灯铃。守灯人已在入口等候。",18,76,13)
			button(p,"返回研究所前厅" if Ledger.s.chapter==5 else "返回学院大门" if Ledger.s.chapter==4 else "返回森林入口" if Ledger.s.chapter==3 else "返回古堡前庭" if Ledger.s.chapter==2 else "回到灯亭",18,126,140,host.revive)
		"complete":
			label(p,"血月退去，王座厅重归寂静。\n第二章已完成，第三章已解锁。" if Ledger.s.chapter==2 else "守闸室的雾散了。绯月古堡的航标浮出水面。\n第一章已完成，航行记录已更新。",18,80,13)
			if Ledger.s.chapter==2: button(p,"前往翡翠森境",18,123,150,func():host.enter("emerald_entrance");host.checkpoint())
			if Ledger.s.chapter==1: button(p,"前往绯月古堡",18,123,150,func():host.enter("castle_court");host.checkpoint())
			button(p,"返回古堡前庭" if Ledger.s.chapter==2 else "返回潮汐海岸",18,157,150,host.return_forest)
		"bag": inventory(p)
		"shop":
			label(p,"金币   %d"%Ledger.s.gold,18,59,12,GOLD)
			var i=0
			for item in Ledger.db.items:
				var d=Ledger.db.items[item]
				if d.price<=0: continue
				button(p,"%s   %d 金"%[d.name,d.price],18+(i%2)*210,87+floori(i/2.0)*37,196,host.purchase.bind(item),Ledger.s.gold>=d.price)
				i+=1
		"journal","npc":
			var s=Ledger.s
			var q=["灯亭的守灯人正在等候旅行者。","林中生灵扰乱了航灯。清理 %d / %d 只，再回灯亭复命。"%[s.kills,Ledger.db.quest.target],"潮灯已经修好。沿林道向东，在石门处进入守闸室。"][int(s.quest)]
			if s.boss_down: q="潮汐女仆已退去。前往守闸室东端点亮航标。"
			if 1 in s.cleared: q="第一章已完成。下一段航线通往绯月古堡。"
			if s.chapter==2: q="穿过长廊与宴会厅，在王座厅击败绯月公女。" if not s.get("castle_won",2 in s.cleared) else "古堡已解放，第三章航标已解锁。"
			label(p,"绯月古堡" if s.chapter==2 else Ledger.db.quest.name,18,70,16,GOLD)
			label(p,q,18,107,12)
			if id=="npc":
				if s.quest==0: button(p,"接下委托",18,165,130,host.quest_action)
				if s.quest==1 and s.kills>=Ledger.db.quest.target: button(p,"交付 · 领取酬金",18,165,130,host.quest_action)
				button(p,"查看商品",165,165,120,func():open_page("shop"))
			label(p,"绯月古堡   /   王座档案" if s.chapter==2 else "潮汐海岸   /   灯湾档案",18,259,10,MUTED)

func inventory(p):
	var s=Ledger.s
	label(p,"持有物品   /   %d 金"%s.gold,18,58,12,GOLD)
	var i=0
	for id in s.bag:
		if s.bag[id]<=0: continue
		var d=Ledger.db.items[id]
		var worn=s.gear.get(d.slot)==id
		var b=button(p,("%s  "%("◆" if worn else "◇"))+d.name+" ×%d"%s.bag[id],18+(i%2)*117,83+floori(i/2.0)*33,112,host.item_action.bind(id))
		b.tooltip_text=Prefs.localize(d.rarity+" · "+d.slot+"  "+str(d.stats))
		i+=1
	label(p,"角色属性   /   可分配 %d"%s.points,263,58,12,GOLD)
	i=0
	for k in ["str","dex","int","luk"]:
		label(p,"%s     %d"%[Prefs.stat_caption(k),Ledger.stat(k)],264,85+i*30)
		button(p,"+",381,82+i*30,44,host.allocate.bind(k),s.points>0)
		i+=1
	label(p,"%s %d       %s %d"%[Prefs.stat_caption("atk"),Ledger.stat("atk"),Prefs.stat_caption("def"),Ledger.stat("def")],264,214,12,MINT)
	label(p,"◆ 已穿戴　选择物品即可穿戴或使用",18,256,11,MUTED)
