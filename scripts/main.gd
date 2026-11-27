extends Node
var room
var hero
var boss
var camera
var backdrop
var ui


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	ui=preload("res://scripts/atlas_ui.gd").new()
	ui.host=self
	add_child(ui)
	to_title()

func discard(node):
	if is_instance_valid(node):
		remove_child(node)
		node.queue_free()

func to_title():
	get_tree().paused=false
	discard(room)
	discard(backdrop)
	room=null
	hero=null
	boss=null
	backdrop=preload("res://scripts/scenery.gd").new()
	backdrop.menu=true
	add_child(backdrop)
	ui.title()

func start_new(difficulty="easy"):
	Ledger.reset(difficulty)
	enter("tide_forest")
	checkpoint()

func resume_save():
	if Ledger.restore():
		enter(Ledger.s.map,Vector2(Ledger.s.pos[0],Ledger.s.pos[1]))
		if Ledger.load_note!="": ui.msg(Ledger.load_note)
	else:
		ui.title(Ledger.load_note)

func enter(id,at=Vector2.INF):
	var config=Ledger.db.maps[id]
	var number=int(config.get("chapter",1))
	if number>1 and number-1 not in Ledger.s.cleared: return
	if number==6 and config.area>0 and Ledger.sun_remaining(config.prev)>0:
		ui.msg("通道封闭 · 上一区域仍有守敌")
		return
	if id=="lab_cloud" and Ledger.s.lab_quest!=2: return
	if id=="lab_cloud" and 5 not in Ledger.s.cleared and Ledger.s.bean_life==0: Ledger.s.bean_life=1
	if id=="academy_vault" and not Ledger.s.dean_won: return
	if id=="academy_dome" and not Ledger.s.dean_won: Ledger.s.dean_fighting=true
	if id=="emerald_altar" and 3 not in Ledger.s.cleared: Ledger.s.cat_fighting=true
	Ledger.s.chapter=int(config.get("chapter",1))
	var ch=Ledger.db.chapters[Ledger.s.chapter-1]
	var locked=(id=="tide_chamber" and not Ledger.s.boss_down) or (id=="castle_throne" and not Ledger.s.get("castle_won",2 in Ledger.s.cleared))
	if id=="sun_core" and not Ledger.s.sun.won: locked=true
	if id=="lab_cloud" and Ledger.s.bean_life>0: locked=true
	if id=="academy_dome" and Ledger.s.dean_fighting: locked=true
	if id=="emerald_altar" and Ledger.s.cat_fighting: locked=true
	Audio.music(ch.get("boss_music","res://assets/audio/boss.wav") if locked else ch.music)
	discard(backdrop)
	backdrop=null
	discard(room)
	boss=null
	Ledger.s.map=id
	room=load("res://scenes/maps/"+id+".tscn").instantiate()
	room.process_mode=Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	hero=preload("res://scenes/player/warrior.tscn").instantiate()
	hero.world_width=room.config.width
	var spawn=room.config.spawn
	hero.position=Vector2(spawn[0],spawn[1]) if at==Vector2.INF else at
	room.add_child(hero)
	camera=Camera2D.new()
	camera.limit_top=0
	camera.limit_bottom=360
	camera.limit_left=0
	camera.limit_right=room.config.width
	camera.position_smoothing_enabled=Ledger.camera_smoothing
	camera.position_smoothing_speed=8
	camera.position.y=-75
	hero.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()
	hero.fell.connect(on_death)
	hero.feedback.connect(float_text)
	for entry in room.config.spawns:
		if number==6 and (Ledger.sun_token(id,entry[1]) in Ledger.s.sun.fallen or (entry[0]=="sol" and Ledger.s.sun.won)): continue
		if entry[0]=="bean" and Ledger.s.bean_life==0: continue
		if entry[0]=="dean" and not Ledger.s.dean_fighting: continue
		if entry[0]=="cat" and not Ledger.s.cat_fighting: continue
		if entry[0]=="maid" and Ledger.s.boss_down: continue
		if entry[0]=="duchess" and Ledger.s.get("castle_won",2 in Ledger.s.cleared): continue
		spawn_enemy(entry[0],entry[1])
	ui.play()
	if id=="sun_field": ui.msg("终章 · 穿过向日葵花海，回应神殿最后的召唤")
	if id=="sun_core" and Ledger.s.sun.won and not Ledger.s.sun.credits: ui.begin_ending()

func spawn_enemy(id,x):
	var enemy=load(Ledger.db.bosses[id].scene if Ledger.db.bosses.has(id) else Ledger.db.mobs[id].get("scene","res://scenes/monsters/creature.tscn")).instantiate()
	enemy.kind=id
	enemy.hero=hero
	enemy.position=Vector2(x,258)
	enemy.defeated.connect(on_defeat.bind(Ledger.sun_token(Ledger.s.map,x)))
	enemy.feedback.connect(float_text)
	room.add_child(enemy)
	if enemy.boss:
		boss=enemy
		enemy.art.modulate.a=0.25
		enemy.art.create_tween().tween_property(enemy.art,"modulate:a",1.0,0.6)
		enemy.encounter.connect(on_encounter)
	elif Ledger.s.chapter!=6:
		enemy.defeated.connect(func(_id,_at): schedule_spawn(id,x))
	if id=="sol":
		enemy.phase_checkpoint.connect(func():
			checkpoint()
			ui.msg("太阳神女　·　"+Ledger.db.sun.forms[enemy.phase-1])
		)
	if id=="bean": enemy.transformed.connect(checkpoint)
	if id in ["duchess","cat","dean","bean","sol"]:
		enemy.active=true
		enemy.encounter.emit(true)

func schedule_spawn(id,x):
	var timer=Timer.new()
	timer.one_shot=true
	room.add_child(timer)
	timer.timeout.connect(func():
		spawn_enemy(id,x)
		timer.queue_free()
	)
	timer.start(Ledger.db.lab.elite_respawn if id=="flash" else 32)

func on_encounter(started):
	if Ledger.s.chapter==6:
		Audio.music(Ledger.db.chapters[5].boss_music if started else Ledger.db.sun.ending_music)
		ui.msg("太阳神女　·　"+Ledger.db.sun.forms[boss.phase-1] if started else "日轮平息 · 神殿的向日葵再次盛开")
		return
	if Ledger.s.chapter==5:
		var ch=Ledger.db.chapters[4]
		Audio.music(ch.boss_music if started else ch.music)
		ui.msg("云端主控室 · 豆神" if started else "云端核心恢复稳定")
		return
	if Ledger.s.chapter==4:
		var ch=Ledger.db.chapters[3]
		Audio.music(ch.boss_music if started else ch.music)
		ui.msg("星辰观测台 · 星辉院长" if started else "结界消散")
		return
	if Ledger.s.chapter==3:
		var ch=Ledger.db.chapters[2]
		Audio.music(ch.boss_music if started else ch.music)
		ui.msg("古树祭坛 · 炫彩猫娘" if started else "祭坛重归宁静")
		return
	if Ledger.s.chapter==2:
		var ch=Ledger.db.chapters[1]
		Audio.music(ch.boss_music if started else ch.music)
		ui.msg("王座封锁 · 绯月公女" if started else "封印消退 · 第三章已解锁")
		return
	Audio.music("res://assets/audio/boss.wav" if started else Ledger.db.chapters[0].music)
	ui.msg("守闸室 · 潮汐女仆" if started else "守闸室的潮声平息了")

func float_text(at,words,color):
	var l=Label.new()
	l.text=Prefs.localize(words)
	l.position=at-Vector2(10,0)
	l.z_index=8
	l.theme=ui.canvas.theme
	l.add_theme_font_size_override("font_size",12)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("outline_size",3)
	room.add_child(l)
	var t=l.create_tween().set_parallel(true)
	t.tween_property(l,"position:y",l.position.y-23,0.7)
	t.tween_property(l,"modulate:a",0.0,0.7)
	t.chain().tween_callback(l.queue_free)

func on_defeat(id,at,token=""):
	if Ledger.s.chapter==6 and (token in Ledger.s.sun.fallen or (id=="sol" and Ledger.s.sun.won)): return
	var old_level=Ledger.s.level
	var drops=Ledger.award(id)
	var m=Ledger.db.mobs[id]
	float_text(at-Vector2(0,16),"+%d 金   +%d EXP"%[m.gold,Ledger.enemy_xp(id)],Color("#efd08a"))
	if drops.size(): ui.show_drops(drops)
	if old_level!=Ledger.s.level: ui.msg("升至 %s　可在行囊分配属性点"%Prefs.level_caption(Ledger.s.level))
	if Ledger.s.chapter==6:
		if id=="sol":
			Ledger.s.sun.won=true
			if 6 not in Ledger.s.cleared: Ledger.s.cleared.append(6)
			for reward in Ledger.db.sun.rare:
				if not Ledger.receive(reward): Ledger.s.sun.waiting[reward]=1
			var closing_room=room
			get_tree().create_timer(1.4,false).timeout.connect(func():
				if is_instance_valid(closing_room) and room==closing_room: ui.begin_ending()
			)
		else:
			Ledger.s.sun.fallen.append(token)
			if Ledger.sun_remaining(Ledger.s.map)==0:
				Audio.cue("sun_open")
				ui.msg("三座神像同时亮起 · 通往太阳神殿核心的黄金门已开启" if room.config.area==2 else "守敌已清除 · 前方通道已开启")
		checkpoint()
		return
	if id=="flash": checkpoint()
	if id=="bean":
		Ledger.s.bean_life=0
		if 5 not in Ledger.s.cleared: Ledger.s.cleared.append(5)
		checkpoint()
		ui.msg("豆神已被击败 · 第六章航标已解锁")
	if id=="dean":
		Ledger.s.dean_won=true
		Ledger.s.dean_fighting=false
		var reward=Ledger.unique_reward(Ledger.db.academy,Ledger.s.dean_collection,Ledger.s.dean_pending)
		checkpoint()
		ui.status=reward
		ui.msg("院长认可了你的实力 · "+reward)
	if id=="cat":
		ui.msg(Ledger.cat_reward())
		checkpoint()
	if id=="duchess":
		Ledger.s.castle_won=true
		if 2 not in Ledger.s.cleared: Ledger.s.cleared.append(2)
		room.queue_redraw()
		checkpoint()
	if id=="maid":
		Ledger.s.boss_down=true
		checkpoint()

func on_death():
	var timer=Timer.new()
	timer.one_shot=true
	hero.add_child(timer)
	timer.timeout.connect(func(): ui.open_page("death"))
	timer.start(0.45)

func revive():
	Ledger.s.hp=Ledger.stat("hp")
	Ledger.s.mp=Ledger.stat("mp")
	return_forest()

func return_forest():
	enter("sun_field" if Ledger.s.chapter==6 else "lab_lobby" if Ledger.s.chapter==5 else "academy_gate" if Ledger.s.chapter==4 else "emerald_entrance" if Ledger.s.chapter==3 else ("castle_court" if Ledger.s.chapter==2 else "tide_forest"))
	checkpoint()

func checkpoint():
	Ledger.s.pos=[hero.position.x,hero.position.y]
	var ok=Ledger.save_game()
	if not ok: ui.msg("写入存档失败，可从暂停菜单重试")
	return ok

func manual_save():
	ui.play()
	if checkpoint(): ui.msg("冒险记录已保存")

func _process(dt):
	if is_instance_valid(hero) and not get_tree().paused: Ledger.s.seconds+=dt

func close_page():
	if ui.back(): return
	if ui.page=="settings" and hero!=null:
		ui.open_page("pause")
	elif hero==null:
		get_tree().paused=false
		ui.title()
	elif ui.page=="shop":
		ui.open_page("npc")
	else: ui.play()

func change_difficulty(key):
	if not is_instance_valid(hero) or not Ledger.balance.difficulty.has(key): return false
	if Ledger.s.difficulty==key: return true
	Ledger.change_difficulty(key)
	for foe in get_tree().get_nodes_in_group("foes"):
		if foe.get_parent()==room and foe.hp>0: foe.refresh_difficulty()
	return checkpoint()

func smooth():
	var err=Ledger.toggle_smoothing()
	if is_instance_valid(camera): camera.position_smoothing_enabled=Ledger.camera_smoothing
	ui.open_page("settings")
	if err!=OK: ui.msg("显示设置写入失败")

func item_action(id):
	Ledger.use_item(id)
	ui.open_page("bag")

func allocate(key):
	if Ledger.s.points>0:
		Ledger.s.points-=1
		Ledger.s.stats[key]+=1
	ui.open_page("bag")

func purchase(id):
	Ledger.last_issue=""
	Ledger.buy(id)
	ui.open_page("shop")

func quest_action():
	if Ledger.s.quest==0:
		Ledger.s.quest=1
	elif Ledger.s.quest==1 and Ledger.s.kills>=Ledger.db.quest.target:
		Ledger.s.quest=2
		Ledger.s.gold+=Ledger.db.quest.gold
	checkpoint()
	ui.open_page("npc")

func cat_replay():
	if Ledger.s.map!="emerald_altar" or 3 not in Ledger.s.cleared or Ledger.s.cat_fighting: return
	Ledger.s.cat_fighting=true
	enter("emerald_altar")
	checkpoint()

func forest_hint():
	var cfg=room.config
	if cfg.area==0 and absf(hero.position.x-cfg.npc)<49: return "E   与森林商人·艾琳交谈"
	if cfg.area==2 and Ledger.s.cat_fighting: return "跳过低位横扫与声浪，绒盾散去时反击"
	if cfg.area==2 and absf(hero.position.x-150)<44: return "E   祭坛 · 领取奖励／重复挑战"
	if hero.position.x<55: return "E   返回"+Ledger.db.maps[cfg.prev].name
	if absf(hero.position.x-cfg.gate)<48:
		return "E   通关出口" if cfg.next=="" else "E   进入"+Ledger.db.maps[cfg.next].name
	return ["向东寻找通往萤光小径的藤门","循萤火向东，前往古树祭坛","入口旁的星石可领取奖励并再次挑战"][int(cfg.area)]

func forest_interact():
	var cfg=room.config
	if cfg.area==0 and absf(hero.position.x-cfg.npc)<49: ui.open_page("npc")
	elif cfg.area==2 and Ledger.s.cat_fighting: return
	elif cfg.area==2 and absf(hero.position.x-150)<44: ui.open_page("rewards")
	elif hero.position.x<55:
		enter(cfg.prev,Vector2(Ledger.db.maps[cfg.prev].gate-55,249))
		checkpoint()
	elif absf(hero.position.x-cfg.gate)<48:
		if cfg.next!="":
			enter(cfg.next)
			checkpoint()
		elif checkpoint(): ui.open_page("complete")

func academy_target():
	var c=room.config
	var a=Ledger.db.academy
	var h=hero.position
	if c.area==0 and absf(h.x-c.npc)<45: return "lia"
	if a.pages.has(Ledger.s.map) and Ledger.s.map not in Ledger.s.found_pages:
		var p=a.pages[Ledger.s.map]
		if h.distance_to(Vector2(p[0],p[1]))<42: return "page"
	if c.area==2:
		for i in 3:
			var p=a.rune_positions[i]
			if h.distance_to(Vector2(p[0],p[1]))<38: return str(i)
		if absf(h.x-a.tablet)<36 and h.y>220: return "tablet"
	if absf(h.x-c.gate)<42: return "gate"
	if h.x<55: return "back"
	return ""

func academy_hint():
	var t=academy_target()
	if t.is_valid_int(): return "E   激活"+Ledger.db.academy.runes[int(t)]+"　%d / 3"%Ledger.s.runes
	match t:
		"lia": return "E   与莉雅交谈"
		"page": return "E   拾起星辰书页"
		"tablet": return "E   阅读古代石碑"
		"back": return "E   返回上一区域"
		"gate":
			if room.config.area==1: return "E   秘库通道／再次挑战" if not Ledger.s.dean_fighting else "观测台被结界封锁"
			if room.config.area==2: return "E   穿过传送门" if Ledger.s.runes==3 else "传送门沉睡中"
			return "E   进入星辰观测台"
	return ["拜访莉雅，向东前往观测台","留意扇刃与地面星阵" if Ledger.s.dean_fighting else "穿过观测台东侧星门，寻找秘库","寻找石碑与三座符文台　%d / 3"%Ledger.s.runes][int(room.config.area)]

func academy_interact():
	var c=room.config
	var t=academy_target()
	if t.is_valid_int():
		if Ledger.s.runes==3: return
		if int(t)==Ledger.s.runes:
			Ledger.s.runes+=1
			Audio.cue("coin")
			if Ledger.s.runes==3:
				if 4 not in Ledger.s.cleared: Ledger.s.cleared.append(4)
				ui.open_page("complete")
			else: ui.msg("符文点亮　%d / 3"%Ledger.s.runes)
		else:
			Ledger.s.runes=0
			Audio.cue("swing")
			ui.msg("顺序错误 · 三枚符文熄灭了")
		checkpoint()
	elif t=="lia": ui.open_page("npc")
	elif t=="page":
		if Ledger.receive("a_page"):
			Ledger.s.found_pages.append(Ledger.s.map)
			checkpoint()
			ui.msg("获得遗失的星辰书页")
		else: ui.msg("背包已满")
	elif t=="tablet": ui.open_page("tablet")
	elif t=="back" and not (c.area==1 and Ledger.s.dean_fighting):
		enter(c.prev,Vector2(Ledger.db.maps[c.prev].gate-52,250))
		checkpoint()
	elif t=="gate":
		if c.area==0:
			enter(c.next)
			checkpoint()
		elif c.area==1 and not Ledger.s.dean_fighting: ui.open_page("observatory")
		elif c.area==2 and Ledger.s.runes==3: ui.open_page("complete")

func lab_hint():
	var c=room.config
	if c.area==0 and absf(hero.position.x-c.npc)<46: return "E   与罗伯特交谈"
	if c.area==2 and Ledger.s.bean_life>0: return "主控室已封锁 · 击破两枚生命核心"
	if absf(hero.position.x-c.gate)<45:
		if c.area==1 and Ledger.s.lab_quest!=2: return "门禁未授权 · 回前厅交付三个闪光的头颅"
		if c.area==2: return "E   云端终端／重新挑战"
		return "E   前往"+Ledger.db.maps[c.next].name
	if hero.position.x<55: return "E   返回上一区域"
	if c.area==1 and Ledger.s.lab_quest!=2: return "闪光的头颅　%d / 3　·　走廊东段的精英会重新出现"%mini(3,Ledger.s.bag.get("flash_head",0)+Ledger.s.heads_waiting)
	return ["前厅的机器人负责补给与门禁委托","沿实验区走廊前往云端主控室","主控室已恢复"][int(c.area)]

func lab_interact():
	var c=room.config
	if c.area==0 and absf(hero.position.x-c.npc)<46:
		Ledger.collect_heads()
		ui.status=""
		ui.open_page("npc")
	elif c.area==2 and Ledger.s.bean_life>0: return
	elif hero.position.x<55:
		enter(c.prev,Vector2(Ledger.db.maps[c.prev].gate-55,249))
		checkpoint()
	elif absf(hero.position.x-c.gate)<45:
		if c.area==2: ui.open_page("complete")
		elif c.area==1 and Ledger.s.lab_quest!=2: ui.msg("需要罗伯特的门禁授权")
		else:
			enter(c.next)
			checkpoint()

func sun_hint():
	var c=room.config
	if c.area==0 and absf(hero.position.x-c.npc)<47: return "E   与太阳商人·达利欧交谈"
	if c.area==3:
		if Ledger.s.sun.won and hero.position.x<49: return "E   返回日轮审判祭坛"
		if Ledger.s.sun.won: return "E   太阳祭坛 · 领取寄存奖励"
		return "跳起迎击低飞的神女，避开金色落点" if boss.phase==3 else "日耀形态破盾后会虚弱，留意地面光阵"
	if absf(hero.position.x-c.gate)<48 and Ledger.sun_remaining(Ledger.s.map)==0: return "E   进入"+Ledger.db.maps[c.next].name
	if hero.position.x<49: return "E   返回上一区域"
	return ("剩余神女护卫　" if c.area==2 else "剩余守敌　")+str(Ledger.sun_remaining(Ledger.s.map))

func sun_interact():
	var c=room.config
	if c.area==0 and absf(hero.position.x-c.npc)<47:
		ui.open_page("npc")
	elif hero.position.x<49 and (c.area!=3 or Ledger.s.sun.won):
		enter(c.prev,Vector2(Ledger.db.maps[c.prev].gate-55,250))
		checkpoint()
	elif c.area==3 and Ledger.s.sun.won: ui.open_page("rewards")
	elif c.area!=3 and absf(hero.position.x-c.gate)<48:
		if Ledger.sun_remaining(Ledger.s.map)>0: ui.msg("击败区域内全部守敌后开启")
		else:
			enter(c.next)
			checkpoint()

func context_hint():
	if Ledger.s.chapter==6: return sun_hint()
	if Ledger.s.chapter==5: return lab_hint()
	if Ledger.s.chapter==4: return academy_hint()
	if Ledger.s.chapter==3: return forest_hint()
	if Ledger.s.chapter==2:
		var cfg=room.config
		if absf(hero.position.x-cfg.gate)<48:
			if cfg.next!="": return "E   进入"+Ledger.db.maps[cfg.next].name
			return "E   完成章节" if Ledger.s.get("castle_won",2 in Ledger.s.cleared) else "血印封门 · 击败绯月公女"
		if hero.position.x<56:
			if cfg.area==3 and not Ledger.s.get("castle_won",2 in Ledger.s.cleared): return "血印封门"
			return "E   返回"+(Ledger.db.maps[cfg.prev].name if cfg.prev!="" else "潮汐海岸")
		return ["穿过蔷薇前庭，寻找城堡东门","沿烛廊向东，提防夜卫的伏击","越过宴桌，前往王座厅","击败公女，解除血印"][int(cfg.area)] if not Ledger.s.get("castle_won",2 in Ledger.s.cleared) else "王座封印已解开"
	if Ledger.s.map=="tide_forest" and absf(hero.position.x-room.config.npc)<54: return "E   与守灯人交谈"
	if absf(hero.position.x-room.config.gate)<48:
		if Ledger.s.map=="tide_chamber": return "E   点亮航标" if Ledger.s.boss_down else "击败守闸人以解锁航标"
		return "E   进入守闸室" if Ledger.s.quest==2 else "石门紧闭 · 返回灯亭完成委托"
	if Ledger.s.map=="tide_chamber" and hero.position.x<55: return "E   返回灯亭"
	if Ledger.s.map=="tide_forest" and Ledger.s.quest==0: return "前往灯亭与守灯人交谈    "+("→" if hero.position.x<room.config.npc else "←")
	return ""

func interact():
	if Ledger.s.chapter==6:
		sun_interact()
		return
	if Ledger.s.chapter==5:
		lab_interact()
		return
	if Ledger.s.chapter==4:
		academy_interact()
		return
	if Ledger.s.chapter==3:
		forest_interact()
		return
	if Ledger.s.chapter==2:
		var cfg=room.config
		if hero.position.x<56:
			if cfg.area==3 and not Ledger.s.get("castle_won",2 in Ledger.s.cleared): return
			if cfg.prev=="": enter("tide_forest")
			else: enter(cfg.prev,Vector2(Ledger.db.maps[cfg.prev].gate-56,248))
			checkpoint()
		elif absf(hero.position.x-cfg.gate)<48:
			if cfg.next!="":
				enter(cfg.next)
				checkpoint()
			elif Ledger.s.get("castle_won",2 in Ledger.s.cleared) and checkpoint(): ui.open_page("complete")
		return
	if Ledger.s.map=="tide_forest":
		if absf(hero.position.x-room.config.npc)<54: ui.open_page("npc")
		elif absf(hero.position.x-room.config.gate)<48 and Ledger.s.quest==2:
			enter("tide_chamber")
			checkpoint()
	elif hero.position.x<55: return_forest()
	elif absf(hero.position.x-room.config.gate)<48 and Ledger.s.boss_down:
		if 1 not in Ledger.s.cleared: Ledger.s.cleared.append(1)
		if checkpoint(): ui.open_page("complete")

func _unhandled_input(e):
	if e is InputEventKey and e.echo: return
	if ui.page=="ending":
		if e.is_action_pressed("pause"): ui.skip_film()
		elif e.is_action_pressed("interact"): ui.advance_film()
		return
	if e.is_action_pressed("pause"):
		if ui.page in ["death","complete","title"]: return
		if ui.page!="": close_page()
		elif not hero.dead: ui.open_page("pause")
	elif is_instance_valid(hero) and not hero.dead:
		if e.is_action_pressed("bag") and ui.page in ["","bag"]:
			if ui.page=="bag": ui.play()
			else: ui.open_page("bag")
		elif e.is_action_pressed("journal") and ui.page in ["","journal"]:
			if ui.page=="journal": ui.play()
			else: ui.open_page("journal")
		elif e.is_action_pressed("interact") and ui.page=="": interact()
