extends Node
var db: Dictionary
var balance: Dictionary
const COMBAT_KEYS=["hp","atk","def"]
var animations: Dictionary
var s: Dictionary
var save_path := "user://voyage.json"
var slot_paths = ["user://voyage.json","user://voyage_2.json","user://voyage_3.json"]
var last_issue=""
var load_note := ""
var camera_smoothing := true

func _ready():
	db = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
	balance = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	animations = JSON.parse_string(FileAccess.get_file_as_string("res://assets/animations.json"))
	var settings = ConfigFile.new()
	if settings.load("user://settings.cfg") == OK:
		camera_smoothing = settings.get_value("display","smooth",true)
	reset()

const CAPACITY=100

func forest_defaults():
	if not s.has("difficulty"): s.difficulty="easy"
	for pair in [["lab_quest",0],["flash_kills",0],["heads_waiting",0],["bean_life",0],["dean_won",false],["dean_fighting",false],["dean_collection",[]],["dean_pending",[]],["runes",0],["page_quest",0],["found_pages",[]],["cat_collection",[]],["cat_pending",[]],["dew_quest",0],["bag_order",[]],["bag_counts",[]],["cat_fighting",false]]:
		if not s.has(pair[0]): s[pair[0]]=pair[1]
	if not s.has("sun"):
		s.sun={"fallen":[],"collected":[],"waiting":{},"life":1,"hp":enemy_value("sol","hp"),"shield":sun_shield(1),"weak":0.0,"won":false,"story":false,"credits":false}
	s.unlocked=[1]
	for chapter in range(1,6):
		if chapter not in s.cleared: break
		s.unlocked.append(chapter+1)

func sun_token(map_id,x):
	return "%s@%d"%[map_id,int(x)]

func sun_remaining(map_id):
	var count=0
	for entry in db.maps[map_id].spawns:
		if sun_token(map_id,entry[1]) not in s.sun.fallen: count+=1
	return count

func sun_claim():
	for id in s.sun.waiting.keys():
		while s.sun.waiting[id]>0 and receive(id): s.sun.waiting[id]-=1
		if s.sun.waiting[id]==0: s.sun.waiting.erase(id)
	return "奖励箱已领完" if s.sun.waiting.is_empty() else "背包空间不足，余下物品继续保管"

func toggle_smoothing():
	camera_smoothing = not camera_smoothing
	var settings = ConfigFile.new()
	settings.set_value("display","smooth",camera_smoothing)
	return settings.save("user://settings.cfg")

func reset(difficulty="easy"):
	s = {"seconds":0.0,"chapter":1,"role_name":"白龙","unlocked":[1],"version":1,"class":"warrior","level":1,"xp":0,"points":0,"stats":db.classes.warrior.duplicate(),"gold":8,"bag":{"sword":1,"salve":2},"gear":{"武器":"sword"},"skills":["breaker","pulse"],"hp":100,"mp":32,"map":"tide_forest","pos":[88,248],"quest":0,"kills":0,"cleared":[],"boss_down":false}
	s.difficulty=difficulty
	forest_defaults()
	s.hp = stat("hp")
	s.mp = stat("mp")

func bonus(key):
	var v = 0
	for id in s.gear.values():
		v += int(db.items[id].stats.get(key,0))
	return v

func difficulty_name(record):
	return balance.difficulty[record.get("difficulty","easy")].name

func enemy_value(id,key,life=1,difficulty="",extra=0):
	var profile=balance.profiles[id]
	var chapter=balance.chapters[int(profile.chapter)-1]
	var index=COMBAT_KEYS.find(key)
	var initial=balance.chapters[0].base[profile.tier][index]
	var chapter_base=maxf(chapter.base[profile.tier][index],roundf(initial*chapter.growth[index]))
	var value=chapter_base*profile.factor[index]
	if balance.lives.has(id):
		value+=balance.lives[id][life-1].get(key,0)
	var rule=balance.difficulty[difficulty if difficulty!="" else s.difficulty]
	return roundi((roundf(value)+extra)*rule.enemy[index])

func enemy_cfg(id,life=1):
	var config=db.mobs[id].duplicate()
	for key in COMBAT_KEYS:
		config[key]=enemy_value(id,key,life)
	return config

func sun_shield(life,difficulty=""):
	var base=roundi(enemy_value("sol","hp",life,"easy")*.5)
	var rule=balance.difficulty[difficulty if difficulty!="" else s.difficulty]
	return roundi(base*rule.enemy[0])

func scaled_remaining(current,previous_max,next_max):
	if current<=0 or previous_max<=0: return 0
	return clampi(roundi(float(current)*next_max/previous_max),1,next_max)

func change_difficulty(key):
	var previous=s.difficulty
	var hp_max=stat("hp")
	var mp_max=stat("mp")
	var life=int(s.sun.life)
	s.difficulty=key
	s.hp=scaled_remaining(s.hp,hp_max,stat("hp"))
	s.mp=scaled_remaining(s.mp,mp_max,stat("mp"))
	s.sun.hp=scaled_remaining(s.sun.hp,enemy_value("sol","hp",life,previous),enemy_value("sol","hp",life))
	s.sun.shield=scaled_remaining(s.sun.shield,sun_shield(life,previous),sun_shield(life))

func enemy_xp(id):
	return roundi(db.mobs[id].xp*balance.difficulty[s.difficulty].xp)

func stat(key):
	if s.stats.has(key): return int(s.stats[key])+bonus(key)
	var base=0
	var equipment=bonus(key)
	match key:
		"atk":
			base=4+int(s.stats.str)
			equipment+=bonus("str")
		"def": base=1+int(s.level/2.0)
		"hp":
			base=78+int(s.level)*6+int(s.stats.str)*2
			equipment+=bonus("str")*2
		"mp":
			base=23+int(s.stats.int)*3+int(s.level)*2
			equipment+=bonus("int")*3
	return roundi(base*balance.difficulty[s.difficulty].hero)+equipment

func threshold(): return int(s.level)*25

func grant_xp(amount):
	s.xp += amount
	while s.xp >= threshold():
		s.xp -= threshold()
		s.level += 1
		s.points += 3
		s.hp = stat("hp")
		s.mp = stat("mp")

func award(id):
	var m = db.mobs[id]
	grant_xp(enemy_xp(id))
	s.gold += m.gold
	if s.quest == 1 and int(s.chapter)==1: s.kills = mini(s.kills+1,db.quest.target)
	var found = []
	if m.has("guaranteed_item"):
		s.flash_kills+=1
		if receive(m.guaranteed_item): found.append(db.items[m.guaranteed_item].name)
		else:
			s.heads_waiting+=1
			found.append("背包已满 · 头颅已转交罗伯特代管")
	for drop in m.drops:
		if randf() < drop[1]:
			if not receive(drop[0]):
				if s.chapter==6:
					s.sun.waiting[drop[0]]=s.sun.waiting.get(drop[0],0)+1
					found.append(db.items[drop[0]].name+"已存入神殿奖励箱")
					continue
				found.append("背包已满 · "+db.items[drop[0]].name+"未收入")
				continue
			found.append(db.items[drop[0]].name)
	return found

func use_item(id):
	if s.bag.get(id,0)<1: return
	var item = db.items[id]
	if item.slot=="素材": return
	Audio.cue("equip")
	if item.slot == "消耗品":
		var heal=int(item.stats.get("heal",0))
		var mana=int(item.stats.get("mana",0))
		if (heal==0 or s.hp>=stat("hp")) and (mana==0 or s.mp>=stat("mp")): return
		s.mp=mini(stat("mp"),s.mp+mana)
		s.bag[id] -= 1
		s.hp = mini(stat("hp"),s.hp+heal)
	else:
		s.gear[item.slot] = id
		s.hp = mini(s.hp,stat("hp"))
		s.mp = mini(s.mp,stat("mp"))

func buy(id):
	if s.chapter==6 and id not in db.sun.stock: return false
	if s.chapter==5 and id not in db.lab.stock: return false
	if s.chapter==3 and id not in db.forest.stock: return false
	var price = db.items[id].price
	if price <= 0 or s.gold < price:
		last_issue="金币不足或商品不可购买"
		return false
	if not receive(id): return false
	s.gold -= price
	Audio.cue("coin")
	return true

func save_game():
	s.saved_at=Time.get_unix_time_from_system()
	forest_defaults()
	var tmp = save_path+".tmp"
	var f = FileAccess.open(tmp,FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(s))
	f.flush()
	var good = f.get_error() == OK
	f.close()
	if not good: return false
	var bak = save_path+".bak"
	if FileAccess.file_exists(save_path):
		if valid(read_slot(save_path)):
			if DirAccess.copy_absolute(save_path,bak) != OK: return false
	return DirAccess.rename_absolute(tmp,save_path) == OK

func read_slot(path):
	if not FileAccess.file_exists(path): return null
	var raw = FileAccess.get_file_as_string(path)
	return JSON.parse_string(raw)

func count_ok(v,minimum=0):
	return (typeof(v) in [TYPE_FLOAT,TYPE_INT]) and is_finite(v) and v==floor(v) and v>=minimum and v<=10000000

func valid(v):
	if not v is Dictionary: return false
	for key in ["version","level","xp","points","gold","hp","mp","kills","quest"]:
		if not count_ok(v.get(key)): return false
	if v.version!=1 or v.level<1 or v.quest>2 or v.get("class")!="warrior": return false
	if not v.get("map") is String or not db.maps.has(v.map): return false
	if not v.get("pos") is Array or v.pos.size()!=2: return false
	for n in v.pos:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return false
	if v.pos[0]<0 or v.pos[0]>db.maps[v.map].width or v.pos[1]<-400 or v.pos[1]>362: return false
	for key in ["bag","gear","stats"]:
		if not v.get(key) is Dictionary: return false
	for k in db.classes.warrior:
		if not count_ok(v.stats.get(k)): return false
	for id in v.bag:
		if not db.items.has(id) or not count_ok(v.bag[id]): return false
	for slot in v.gear:
		var id = v.gear[slot]
		if not id is String or not db.items.has(id) or db.items[id].slot!=slot or v.bag.get(id,0)<1: return false
	if not v.get("skills") is Array or not v.get("cleared") is Array or not v.get("boss_down") is bool: return false
	for id in v.skills:
		if not db.skills.has(id): return false
	for id in v.cleared:
		if not count_ok(id,1) or id>db.chapters.size(): return false
	for i in v.cleared.size(): v.cleared[i]=int(v.cleared[i])
	if db.maps[v.map].get("chapter",1)==2 and 1 not in v.cleared: return false
	if 2 in v.cleared and 1 not in v.cleared: return false
	if (3 in v.cleared or db.maps[v.map].get("chapter",1)==3) and 2 not in v.cleared: return false
	if (5 in v.cleared or db.maps[v.map].get("chapter",1)==5) and 4 not in v.cleared: return false
	for field in ["lab_quest","flash_kills","heads_waiting","bean_life"]:
		if not count_ok(v.get(field,0)): return false
	if v.get("lab_quest",0)>2 or v.get("bean_life",0)>2: return false
	if v.get("lab_quest",0)==2 and v.get("flash_kills",0)<db.lab.required: return false
	if (v.map=="lab_cloud" or 5 in v.cleared or v.get("bean_life",0)>0) and v.get("lab_quest",0)!=2: return false
	if (4 in v.cleared or db.maps[v.map].get("chapter",1)==4) and 3 not in v.cleared: return false
	if not v.get("dean_won",false) is bool or not v.get("dean_fighting",false) is bool: return false
	if not count_ok(v.get("runes",0)) or v.get("runes",0)>3: return false
	if (v.get("runes",0)>0 or v.map=="academy_vault") and not v.get("dean_won",false): return false
	if (4 in v.cleared)!=(v.get("runes",0)==3): return false
	if not count_ok(v.get("page_quest",0)) or v.get("page_quest",0)>2: return false
	if not v.get("found_pages",[]) is Array: return false
	var reserved=[]
	for field in ["dean_collection","dean_pending"]:
		if not v.get(field,[]) is Array: return false
		for id in v.get(field,[]):
			if id not in db.academy.rare or id in reserved: return false
			reserved.append(id)
	if not count_ok(v.get("dew_quest",0)) or v.get("dew_quest",0)>2: return false
	if not v.get("cat_fighting",false) is bool: return false
	var known=[]
	for key in ["cat_collection","cat_pending"]:
		if not v.get(key,[]) is Array: return false
		for id in v.get(key,[]):
			if id not in db.forest.rare or id in known: return false
			known.append(id)
	if (6 in v.cleared or db.maps[v.map].get("chapter",1)==6) and 5 not in v.cleared: return false
	var difficulty=v.get("difficulty","easy")
	if not difficulty is String or not balance.difficulty.has(difficulty): return false
	if v.has("sun"):
		var t=v.sun
		if not t is Dictionary: return false
		for k in ["fallen","collected"]:
			if not t.get(k) is Array: return false
		for k in ["won","story","credits"]:
			if not t.get(k) is bool: return false
		if t.won!=(6 in v.cleared) or (t.story and not t.won) or (t.credits and not t.story): return false
		if not count_ok(t.get("life"),1) or t.life>3: return false
		var life=int(t.life)
		var limit_hp=enemy_value("sol","hp",life,difficulty) if v.has("difficulty") else balance.sun_legacy.hp[life-1]
		var limit_shield=sun_shield(life,difficulty) if v.has("difficulty") else balance.sun_legacy.shield[life-1]
		if not count_ok(t.get("hp")) or t.hp>limit_hp or (t.hp==0)!=t.won: return false
		if not count_ok(t.get("shield")) or t.shield>limit_shield: return false
		if not (typeof(t.get("weak")) in [TYPE_INT,TYPE_FLOAT]) or t.weak<0 or t.weak>3: return false
		if not t.get("waiting") is Dictionary: return false
		for k in t.waiting:
			if not db.items.has(k) or not count_ok(t.waiting[k],1): return false
		for k in t.collected:
			if k not in db.sun.normal+db.sun.rare: return false
		var allowed=[]
		for map_id in db.sun.maps.slice(0,3):
			for entry in db.maps[map_id].spawns: allowed.append(sun_token(map_id,entry[1]))
		for k in t.fallen:
			if k not in allowed: return false
	elif 6 in v.cleared or db.maps[v.map].get("chapter",1)==6: return false
	var slots_needed=0
	for qty in v.bag.values(): slots_needed+=ceili(float(qty)/99)
	if slots_needed>CAPACITY: return false
	if not v.get("bag_order",[]) is Array or v.get("bag_order",[]).size()>CAPACITY: return false
	if not v.get("bag_counts",[]) is Array or v.get("bag_counts",[]).size()>CAPACITY: return false
	return true

func restore():
	load_note = ""
	for path in [save_path,save_path+".bak"]:
		var candidate = read_slot(path)
		if valid(candidate):
			s = candidate
			if not s.has("difficulty") and s.has("sun"):
				var life=int(s.sun.life)
				s.sun.hp=roundi(s.sun.hp*enemy_value("sol","hp",life,"easy")/balance.sun_legacy.hp[life-1])
				s.sun.shield=roundi(s.sun.shield*sun_shield(life,"easy")/balance.sun_legacy.shield[life-1])
			s.seconds=float(s.get("seconds",0))
			s.chapter=int(db.maps[s.map].get("chapter",1))
			s.role_name="白龙"
			forest_defaults()
			for k in ["version","level","xp","points","gold","hp","mp","kills","quest"]:
				s[k]=int(s[k])
			for i in s.cleared.size(): s.cleared[i]=int(s.cleared[i])
			for k in s.stats: s.stats[k]=int(s.stats[k])
			for k in s.bag: s.bag[k]=int(s.bag[k])
			s.pos=[float(s.pos[0]),float(s.pos[1])]
			s.hp = clampi(s.hp,1,stat("hp"))
			s.mp = clampi(s.mp,0,stat("mp"))
			if path != save_path: load_note = "已从备份恢复航海记录"
			return true
	load_note = "航海记录缺失、损坏或版本不兼容"
	return false
func stacks():
	var result=[]
	for id in s.bag:
		var remaining=int(s.bag[id])
		while remaining>0:
			result.append([id,mini(99,remaining)])
			remaining-=99
	return result
func receive(id):
	if int(s.bag.get(id,0))%99==0 and stacks().size()>=CAPACITY:
		last_issue="背包已满"
		return false
	s.bag[id]=s.bag.get(id,0)+1
	if id in db.sun.normal+db.sun.rare and id not in s.sun.collected: s.sun.collected.append(id)
	return true
func unequip(slot):
	s.gear.erase(slot)
	s.hp=mini(s.hp,stat("hp"))
	s.mp=mini(s.mp,stat("mp"))
func remove_one(id):
	if s.bag.get(id,0)<=0: return false
	if s.bag[id]==1 and id in s.gear.values(): unequip(db.items[id].slot)
	s.bag[id]-=1
	if s.bag[id]==0: s.bag.erase(id)
	return true
func sell(id):
	if (s.chapter in [3,5,6] or db.items[id].get("quest_item",false)) and not forest_sellable(id): return false
	if not remove_one(id): return false
	s.gold+=db.items[id].sell
	Audio.cue("coin")
	return true
func slots():
	# The quantity dictionary remains compatible with earlier saves. This array remembers physical cell positions.
	var waiting={}
	for stack in stacks():
		if not waiting.has(stack[0]): waiting[stack[0]]=[]
		waiting[stack[0]].append(stack)
	var grid=[]
	grid.resize(CAPACITY)
	var order=s.bag_order
	var counts=s.bag_counts
	order.resize(CAPACITY)
	counts.resize(CAPACITY)
	# Keep the partial stack at its dragged position even among stacks of the same item.
	for i in CAPACITY:
		var id=order[i]
		if not (id is String and waiting.has(id)): continue
		var wanted=waiting[id].find([id,counts[i]])
		if wanted>=0: grid[i]=waiting[id].pop_at(wanted)
	for i in CAPACITY:
		var id=order[i]
		if grid[i]!=null: continue
		if id is String and waiting.has(id) and not waiting[id].is_empty():
			grid[i]=waiting[id].pop_front()
		else: order[i]=""
	var empty=0
	for id in waiting:
		for stack in waiting[id]:
			while empty<CAPACITY and grid[empty]!=null: empty+=1
			if empty==CAPACITY: break
			grid[empty]=stack
			order[empty]=id
	for i in CAPACITY: counts[i]=grid[i][1] if grid[i]!=null else 0
	return grid

func swap_slots(a,b):
	var grid=slots()
	if a<0 or b<0 or a>=CAPACITY or b>=CAPACITY or grid[a]==null: return
	var previous=s.bag_order[b]
	s.bag_order[b]=s.bag_order[a]
	s.bag_order[a]=previous
	var quantity=s.bag_counts[b]
	s.bag_counts[b]=s.bag_counts[a]
	s.bag_counts[a]=quantity

func sort_bag():
	var order=[]
	for stack in stacks(): order.append(stack[0])
	order.sort_custom(func(a,b): return db.items[a].slot+db.items[a].name<db.items[b].slot+db.items[b].name)
	s.bag_order=order
	s.bag_counts=[]

func forest_sellable(id):
	if not db.items.has(id) or db.items[id].get("quest_item",false): return false
	return s.bag.get(id,0)>(1 if id in s.gear.values() else 0) and db.items[id].sell>0

func cat_reward():
	s.cat_fighting=false
	if 3 not in s.cleared: s.cleared.append(3)
	forest_defaults()
	return unique_reward(db.forest,s.cat_collection,s.cat_pending)

func unique_reward(config,collected,pending):
	var pool=[]
	for id in config.rare:
		if id not in collected and id not in pending: pool.append(id)
	if pool.is_empty():
		s.gold+=config.completion_gold
		return "守护灵赠礼 · %d 金"%config.completion_gold
	var id=pool.pick_random()
	if receive(id):
		collected.append(id)
		return "获得 "+db.items[id].name
	pending.append(id)
	return "行囊已满 · "+db.items[id].name+" 已存入奖励箱"

func claim_cat():
	claim_rewards(s.cat_collection,s.cat_pending)

func claim_rewards(collected,pending):
	for id in pending.duplicate():
		if not receive(id): break
		collected.append(id)
		pending.erase(id)

func collect_heads():
	while s.heads_waiting>0 and receive("flash_head"):
		s.heads_waiting-=1

func lab_contract():
	var required=int(db.lab.required)
	if s.lab_quest==0:
		s.lab_quest=1
		return "已接取 · "+db.lab.quest
	collect_heads()
	if s.lab_quest==2: return "主控室权限已登记"
	if s.flash_kills<required or s.bag.get("flash_head",0)<required: return "需要三次击败黄色闪光，并交付三个头颅"
	for i in required: remove_one("flash_head")
	s.lab_quest=2
	return "已交付三个头颅 · 云端主控室门禁已开放"

func dew_action():
	var q=db.forest.quest
	if s.dew_quest==0:
		s.dew_quest=1
		return "已接取 · 收集森林露珠"
	if s.dew_quest!=1 or s.bag.get("dew",0)<q.required: return "需要五个森林露珠"
	var before=s.bag.duplicate()
	for i in int(q.required): remove_one("dew")
	for i in int(q.potions):
		if not receive("salve"):
			s.bag=before
			return "请为药水留出空间，再交付露珠"
	s.gold+=q.gold
	s.dew_quest=2
	return "委托完成 · %d 金、生命药水 ×%d"%[q.gold,q.potions]

func slot_record(i):
	for suffix in ["",".bak"]:
		var path=slot_paths[i]+suffix
		var data=read_slot(path)
		if valid(data):
			for j in data.cleared.size(): data.cleared[j]=int(data.cleared[j])
			data.saved_at=data.get("saved_at",FileAccess.get_modified_time(path))
			return data
	return {}
func occupied(i):
	return FileAccess.file_exists(slot_paths[i]) or FileAccess.file_exists(slot_paths[i]+".bak")
func latest():
	var index=-1
	var best=-1.0
	for i in slot_paths.size():
		var data=slot_record(i)
		if data.get("saved_at",-1)>best:
			best=data.saved_at
			index=i
	return index
func delete_slot(i):
	for suffix in [".bak",".tmp",""]:
		var path=slot_paths[i]+suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK: return false
	return true
