extends Node
const DEFAULTS={"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"jump":[KEY_SPACE,KEY_UP],"strike":[KEY_J],"breaker":[KEY_K],"pulse":[KEY_L],"interact":[KEY_E],"bag":[KEY_I],"journal":[KEY_Q],"pause":[KEY_ESCAPE]}
const NAMES={"left":"左移","right":"右移","jump":"跳跃","strike":"普攻","interact":"互动","bag":"行囊","journal":"委托","pause":"暂停"}
const CHINESE_STATS = {
	"hp":"生命", "mp":"魔力", "atk":"攻击", "def":"防御", "str":"力量",
	"dex":"敏捷", "int":"智力", "luk":"幸运", "heal":"恢复生命", "mana":"恢复魔力",
}
const ENGLISH_UI_PATH = "res://data/ui_en.json"
var language := "zh"
var ui_phrases := RegEx.new()
var english: Dictionary
var config=ConfigFile.new()
var path="user://preferences.cfg"
func _ready():
	config.load(path)
	english=JSON.parse_string(FileAccess.get_file_as_string(ENGLISH_UI_PATH))
	ui_phrases.compile("[\\p{Han}，。！？：、；「」《》]+")
	apply_language(str(config.get_value("ui","language","zh")))
	for action in DEFAULTS: apply_keys(action)
	apply_display()
func set_option(group,key,value):
	config.set_value(group,key,value)
	return config.save(path)
func apply_language(locale: String):
	language="en" if locale=="en" else "zh"
	DisplayServer.window_set_title("Fantasy World" if language=="en" else "幻想大陆")

func choose_language(locale: String) -> bool:
	var previous=language
	apply_language(locale)
	if set_option("ui","language",language)==OK: return true
	config.set_value("ui","language",previous)
	apply_language(previous)
	return false

func stat_caption(key: String) -> String:
	return key.to_upper() if language=="en" else CHINESE_STATS.get(key,key)

func level_caption(value: int) -> String:
	return "Lv.%d"%value if language=="en" else "等级 %d"%value

func localize(words: String) -> String:
	if language!="en": return words
	var result=""
	var offset=0
	for match in ui_phrases.search_all(words):
		var start=match.get_start()
		var end=match.get_end()
		var source=match.get_string()
		var translated=english.get(source,source)
		if not english.has(source):
			for part in ["、","，","。","："]:
				if not source.contains(part): continue
				var terms=source.split(part)
				for i in terms.size(): terms[i]=english.get(terms[i],terms[i])
				translated=english.get(part,", ").join(terms).strip_edges()
				break
		result+=words.substr(offset,start-offset)
		if start>0 and words.substr(start-1,1).is_valid_int(): result+=" "
		result+=translated
		if end<words.length() and words.substr(end,1).is_valid_int(): result+=" "
		offset=end
	return result+words.substr(offset)

func keys(action): return config.get_value("keys",action,DEFAULTS[action])
func key_name(action): return OS.get_keycode_string(keys(action)[0])
func apply_keys(action):
	if not InputMap.has_action(action): InputMap.add_action(action)
	InputMap.action_erase_events(action)
	for k in keys(action):
		var event=InputEventKey.new()
		event.physical_keycode=k
		InputMap.action_add_event(action,event)
func bind_key(action,code):
	for other in DEFAULTS:
		if other!=action and code in keys(other): return false
	set_option("keys",action,[code])
	apply_keys(action)
	return true
func reset_keys():
	if config.has_section("keys"): config.erase_section("keys")
	for a in DEFAULTS: apply_keys(a)
	config.save(path)
func apply_display():
	if DisplayServer.get_name()=="headless": return
	var full=config.get_value("screen","full",false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	if not full: DisplayServer.window_set_size(config.get_value("screen","size",Vector2i(1280,720)))
