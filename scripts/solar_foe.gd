extends "res://scripts/enemy.gd"
const Effect=preload("res://scripts/sun_attack.gd")
var epoch=0
var elapsed=0.0
var sequence=0
var ward=0.0
var extra_hit=false

func _ready():
	super()
	active=kind in ["aegis","lancer","cantor"]
	cooldown={"aegis":.4,"lancer":1.15,"cantor":1.8}.get(kind,.3)
	art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _physics_process(dt):
	elapsed+=dt
	left-=dt
	cooldown-=dt
	ward=maxf(0,ward-dt)
	if state=="Death":
		art.rotation=lerpf(art.rotation,face*.55,dt*6)
		if left<=0: queue_free()
		return
	if not is_instance_valid(hero) or hero.dead: return
	var dx=hero.position.x-position.x
	active=active or absf(dx)<190
	var side=-1 if dx>=0 else 1
	var offset={"aegis":19,"lancer":52,"cantor":153,"wisp":122}.get(kind,22)
	var spacing=hero.position.x+side*offset-position.x
	var goal=home+sin(elapsed+home)*23-position.x if not active else spacing
	velocity.y=clampf((hero.position.y-20+sin(elapsed*3)*7-position.y)*4,-110,100) if kind=="wisp" else minf(495,velocity.y+850*dt)
	match state:
		"Hurt":
			velocity.x=move_toward(velocity.x,0,dt*440)
			if left<=0: state="Idle"
		"Cast":
			velocity.x=0
			if left<=0: release_move()
		"Attack":
			velocity.x=face*245 if move_id=="lunge" else 0
			if move_id=="lunge": contact(33)
			if move_id=="double" and left<.27 and not extra_hit:
				extra_hit=true
				contact(65)
			if left<=0: state="Idle"
		_:
			if absf(dx)>1: face=1 if dx>0 else -1
			velocity.x=clampf(goal*3,-cfg.speed,cfg.speed)
			if kind in ["aegis","lancer","cantor"]:
				for ally in get_parent().get_children():
					if ally!=self and ally is CharacterBody2D and ally.get("kind") in ["aegis","lancer","cantor"] and ally.state!="Death":
						var gap=position.x-ally.position.x
						if absf(gap)<32: velocity.x+=(1 if gap>=0 else -1)*(32-absf(gap))*3
			state="Move" if absf(velocity.x)>3 else "Idle"
			if active and cooldown<=0 and absf(dx)<cfg.reach+12: begin_cast()
	move_and_slide()
	position.x=clampf(position.x,15,hero.world_width-15)
	art.facing=-face
	art.action=state.to_lower()
	art.rotation=face*(.13 if state=="Attack" else -.10 if state=="Cast" else .09*sin(elapsed*10) if state=="Move" else 0.0)
	art.scale=Vector2(1.08,.93) if state=="Cast" else Vector2(.93,1.06) if state=="Attack" else Vector2.ONE
	queue_redraw()

func begin_cast():
	var options={"aegis":["bash","ward"],"lancer":["lunge","double"],"cantor":["ball","ray"],"wisp":["ball"]}
	var moves=options.get(kind,["bite"])
	move_id=moves[sequence%moves.size()]
	sequence+=1
	state="Cast"
	left=cfg.delay
	cooldown=left+1.45
	extra_hit=false

func contact(reach):
	var dx=hero.position.x-position.x
	if dx*face>=-12 and absf(dx)<reach and absf(hero.position.y-position.y)<33:
		hero.hurt(cfg.atk,face)

func release_move():
	state="Attack"
	left=.35
	match move_id:
		"ward": ward=1.65
		"lunge": left=.36
		"double":
			left=1.04
			contact(65)
		"ray": Effect.launch(self,"ray",position-Vector2(0,24),Vector2.ZERO,.35,224,.4)
		"ball":
			var at=position-Vector2(0,21)
			Effect.launch(self,"orb",at,(hero.position-Vector2(0,23)-at).normalized()*175,0,8,1.9)
		_: contact(cfg.reach+9)

func hurt(dmg,dir,crit):
	super(maxi(1,int(dmg*.28)) if ward>0 and dir==-face else dmg,dir,crit)

func _draw():
	super()
	if state=="Death" or cfg.is_empty(): return
	if kind in ["aegis","lancer","cantor"]:
		draw_rect(Rect2(-18,-59,36,4),Color("#4a3540"))
		draw_rect(Rect2(-17,-58,34.0*hp/cfg.hp,2),Color("#ffce69"))
	if ward>0: draw_arc(Vector2(face*6,-22),21,-1.3 if face>0 else PI-1.3,1.3 if face>0 else PI+1.3,16,Color("#ffe5a0"),3)
