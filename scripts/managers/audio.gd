extends Node

const TITLE_THEME="res://assets/audio/title_theme.wav"
var decks=[]
var current=""
var current_deck=0
var fade:Tween
var effects=AudioStreamPlayer.new()
var hit_player=AudioStreamPlayer.new()
var last_hit_frame=-1
var cues={}
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	for bus in ["Music","Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	for i in 2:
		var player=AudioStreamPlayer.new()
		player.bus="Music"
		add_child(player)
		decks.append(player)
	add_child(effects)
	effects.bus="Effects"
	add_child(hit_player)
	hit_player.bus="Effects"
	hit_player.stream=make_hit_sound()
	for name in ["Master","Music","Effects"]: volume(name,Prefs.config.get_value("audio",name,0.75),false)
	for pair in [["swing",180],["equip",540],["coin",800],["sun_ascent",1070],["sun_break",245],["sun_crown",635],["sun_open",920]]:
		var w=AudioStreamWAV.new()
		w.mix_rate=12000
		w.format=AudioStreamWAV.FORMAT_16_BITS
		var bytes=PackedByteArray()
		bytes.resize(3600)
		for i in 1800:
			var t=i/12000.0
			bytes.encode_s16(i*2,int(4800*sin(TAU*pair[1]*t*(1+t))*exp(-t*25)))
		w.data=bytes
		cues[pair[0]]=w
func make_hit_sound():
	var hit=AudioStreamWAV.new()
	hit.mix_rate=22050
	hit.format=AudioStreamWAV.FORMAT_16_BITS
	var rng=RandomNumberGenerator.new()
	rng.seed=815
	var pcm=PackedByteArray()
	pcm.resize(3968)
	for i in 1984:
		var t=float(i)/hit.mix_rate
		var thump=sin(TAU*(220*t-600*t*t))*exp(-53*t)
		var crack=rng.randf_range(-1.0,1.0)*exp(-124*t)
		var fade_in=minf(1.0,float(i)/25)
		pcm.encode_s16(i*2,int((thump*.65+crack*.35)*fade_in*12800))
	hit.data=pcm
	return hit

func enemy_hit():
	var frame=Engine.get_physics_frames()
	if frame==last_hit_frame: return
	last_hit_frame=frame
	hit_player.play()

func volume(bus,value,persist=true):
	var index=AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(value,0.001)))
	AudioServer.set_bus_mute(index,value<=0)
	if persist: Prefs.set_option("audio",bus,value)
func cue(id):
	effects.stream=cues[id]
	effects.play()
func leave_title_music():
	if current!=TITLE_THEME: return
	if fade: fade.kill()
	for player in decks:
		player.stop()
		player.stream=null
	current=""

func music(path):
	if path==current: return
	var track=load(path) as AudioStreamWAV
	if not track: return
	leave_title_music()
	track.loop_mode=AudioStreamWAV.LOOP_FORWARD
	track.loop_end=int(track.get_length()*track.mix_rate)
	if fade: fade.kill()
	var old=decks[current_deck]
	current_deck=1-current_deck
	var next=decks[current_deck]
	next.stream=track
	next.volume_db=-45
	next.play()
	current=path
	fade=create_tween().set_parallel(true)
	fade.tween_property(next,"volume_db",0,0.65)
	fade.tween_property(old,"volume_db",-45,0.65)
	fade.chain().tween_callback(old.stop)

func shutdown():
	hit_player.stop()
	last_hit_frame=-1
	if fade: fade.kill()
	for player in decks+[effects]:
		player.stop()
		player.stream=null
	current=""

func _exit_tree():
	shutdown()
	# The mixer releases stopped playbacks from its audio callback.
	OS.delay_msec(100)
