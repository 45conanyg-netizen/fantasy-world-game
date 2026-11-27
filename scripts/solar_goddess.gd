extends "res://scripts/enemy.gd"
const Effect=preload("res://scripts/sun_attack.gd")
signal phase_checkpoint
var epoch=0
var shield=0
var elapsed=0.0
var stage_time=0.0
var cast_at=Vector2.ZERO
var descent_from=0.0
var break_flash=0.0
var arena_center=336.0

func _ready():
	super()
	phase=int(Ledger.s.sun.life)
	cfg=Ledger.enemy_cfg(kind,phase)
	hp=int(Ledger.s.sun.hp)
	shield=int(Ledger.s.sun.shield)
	position.y=220 if phase==3 else 262
	state="Weak" if Ledger.s.sun.weak>0 and phase==1 else "Intro"
	left=float(Ledger.s.sun.weak) if state=="Weak" else 1.4
	art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	$CollisionShape2D.shape.size=Vector2(44,78)
	$CollisionShape2D.position.y=-39
	active=true
	arena_center=hero.world_width*.5

func sync():
	Ledger.s.sun.life=phase
	Ledger.s.sun.hp=hp
	Ledger.s.sun.shield=shield
	Ledger.s.sun.weak=maxf(0,left) if state=="Weak" else 0.0

func refresh_difficulty():
	cfg=Ledger.enemy_cfg(kind,phase)
	hp=int(Ledger.s.sun.hp)
	shield=int(Ledger.s.sun.shield)
	queue_redraw()

func hurt(raw,_dir,crit):
	if state in ["Intro","Transition","Death"]: return
	Audio.enemy_hit()
	var damage=maxi(1,int(raw)-int(cfg.def)) if state!="Weak" else maxi(1,roundi(raw*1.2))
	art.flash=.16
	feedback.emit(position-Vector2(0,70),("护盾 " if shield>0 else "暴击 " if crit else "")+str(damage),Color("#ffdc85"))
	if shield>0:
		shield=maxi(0,shield-damage)
		if shield==0:
			break_flash=.45
			Audio.cue("sun_break")
			if phase==1:
				epoch+=1
				state="Weak"
				left=3.0
				move_name=""
				feedback.emit(position-Vector2(0,89),"破盾 · 虚弱 3 秒",Color.WHITE)
	else:
		hp=maxi(0,hp-damage)
		if hp==0:
			epoch+=1
			if phase<3:
				phase+=1
				cfg=Ledger.enemy_cfg(kind,phase)
				hp=cfg.hp
				shield=Ledger.sun_shield(phase)
				state="Transition"
				left=1.28
				stage_time=0.0
				step=0
				cooldown=.3
				if phase==3: position.y=minf(position.y,246)
				descent_from=position.y
				if phase==3:
					var cam=get_viewport().get_camera_2d()
					if cam:
						var shake=cam.create_tween()
						for shift in [Vector2(2,1),Vector2(-2,-1),Vector2(1,0),Vector2.ZERO]: shake.tween_property(cam,"offset",shift,.055)
				Audio.cue("sun_ascent" if phase==3 else "sun_crown")
				feedback.emit(position-Vector2(0,85),Ledger.db.sun.forms[phase-1],Color("#fff2a3"))
				sync()
				phase_checkpoint.emit()
			else:
				state="Death"
				left=1.28
				descent_from=position.y
				art.action="death"
				sync()
				encounter.emit(false)
				defeated.emit(kind,position)
	sync()
	queue_redraw()

func _physics_process(dt):
	elapsed+=dt
	stage_time+=dt
	left-=dt
	break_flash=maxf(0,break_flash-dt)
	if state=="Death":
		position.y=lerpf(descent_from,262,clampf(1-left/1.28,0,1))
		art.modulate.a=clampf(left/1.28,0,1)
		if left<=0: queue_free()
		queue_redraw()
		return
	if not is_instance_valid(hero) or hero.dead: return
	var dx=hero.position.x-position.x
	if state!="Cast": face=1 if dx>0 else -1
	art.facing=-face
	if phase==3:
		var desired=clampf(hero.position.x+sin(stage_time*.91)*89,52,hero.world_width-52)
		position.x=move_toward(position.x,desired,dt*81)
		var altitude=211+sin(stage_time*1.12)*22
		position.y=lerpf(descent_from,altitude,clampf(1-left/1.28,0,1)) if state=="Transition" else altitude
	var pose="idle"
	match state:
		"Intro","Transition":
			pose="rise" if phase==3 else "cast"
			if left<=0:
				state="Idle"
				cooldown=.42
		"Weak":
			pose="weak"
			art.modulate=Color("#89797d")
			Ledger.s.sun.weak=maxf(0,left)
			if left<=0:
				state="Idle"
				cooldown=.34
				art.modulate=Color.WHITE
		"Cast":
			pose="aircast" if phase==3 else "cast"
			if left<=0: release_move()
		"Attack":
			pose="aircast" if phase==3 else "cast"
			if left<=0: state="Idle"
		_:
			cooldown-=dt
			if phase<3 and absf(dx)>87:
				position.x=clampf(position.x+face*cfg.speed*dt,32,hero.world_width-32)
			if phase==3:
				pose="hover" if absf(cos(stage_time*1.12))<.33 else "glide" if absf(dx)>64 else "descend" if cos(stage_time*1.12)>0 else "rise"
			if cooldown<=0: begin_cast()
	if art.flash>.07 and phase==3 and state not in ["Cast","Transition"]: pose="hurt"
	art.action=pose
	queue_redraw()

func begin_cast():
	var moves=move_set()
	var ability=moves[(phase-1)*3+step%3]
	step+=1
	move_id=ability.id
	move_name=ability.name
	state="Cast"
	left=ability.wind
	cooldown=ability.cd
	cast_at=hero.position
	feedback.emit(position-Vector2(0,83),move_name,Color("#ffda82"))

func release_move():
	var hand=position+Vector2(face*21,-45)
	var floor_at=Vector2(clampf(cast_at.x,25,hero.world_width-25),262)
	state="Attack"
	left=.33
	match move_id:
		"arc":
			for i in 2: Effect.launch(self,"blade",position+Vector2(face*17,-19),Vector2(face*(189+i*24),0),i*.27,12,2.7)
		"flower","stars","wheel":
			var count=2 if move_id=="flower" else 3
			for i in count:
				var offset=[0,87,-94][i]
				var at=floor_at+Vector2(face*offset,0)
				at.x=clampf(at.x,22,hero.world_width-22)
				Effect.launch(self,{"flower":"pillar","stars":"star","wheel":"judgment"}[move_id],at,Vector2.ZERO,.60+i*.31,17+i*2,.28)
		"arrow":
			for i in 3:
				var at=hand+Vector2((i-1)*17,-i%2*12)
				Effect.launch(self,"seeker",at,(cast_at-Vector2(0,23)-at).normalized()*163,i*.25,6,2.45)
		"crow":
			var at=Vector2(15 if face>0 else hero.world_width-15,241)
			Effect.launch(self,"bird",at,Vector2(face*360,0),.64,13,2)
		"triple":
			for i in 3: Effect.launch(self,"blade",position+Vector2(face*20,-23-i*6),Vector2(face*[258,210,183][i],[0,15,0][i]),i*.38,9+i*3,2.6)
		"cannon": Effect.launch(self,"pillar",floor_at,Vector2.ZERO,.60,31,.85)
		"feather":
			var angle=(cast_at-Vector2(0,19)-hand).angle()
			for i in 5: Effect.launch(self,"blade",hand,Vector2.from_angle(angle+(i-2)*.24)*182,.09,8,2.2)

func _draw():
	if cfg.is_empty() or state=="Death": return
	var center=Vector2(0,-40)
	if shield>0:
		draw_set_transform(center,0,Vector2(.81,1))
		draw_arc(Vector2.ZERO,47+sin(elapsed*3),0,TAU,48,Color("#ffe09da6"),2)
		for j in 6: draw_circle(Vector2.from_angle(elapsed*.7+j*TAU/6)*47,2,Color("#fff0b6"))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if break_flash>0 or state in ["Intro","Transition"]:
		var radius=45+(1-break_flash/.45)*24 if break_flash>0 else 48+sin(elapsed*8)*8
		for j in 8: draw_arc(center,radius,j*TAU/8,j*TAU/8+.37,8,Color("#ffcf6e"),2)
	if state=="Cast":
		var r=23+sin(elapsed*12)*3
		if move_id=="wheel": r=42+(1-left)*17
		draw_arc(center+Vector2(0,-25),r,0,TAU,30,Color("#f9be54"),2)
		for j in 8: draw_circle(center+Vector2(0,-25)+Vector2.from_angle(elapsed+j*TAU/8)*r,2,Color("#ffea9b"))
