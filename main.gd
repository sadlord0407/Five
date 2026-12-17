extends "res://combat.gd"
## The simulation uses planar distances. Each 55 simulation units = one metre
## on the XZ plane. The camera drives input axes, never the collision tests.
const Knight = preload("res://art3d/knight.gd")
const Empress = preload("res://art3d/empress.gd")
const Audio = preload("res://audio.gd")
const Hud = preload("res://hud.gd")
var cam = preload("res://art3d/duel_camera.gd").new()
var light_rig = preload("res://art3d/lighting.gd").new()
var world := Node3D.new()
var sparks = preload("res://art3d/sparks.gd").new()
var models := {}
var intro := []
var margin := Vector2.ZERO
var closing := false
var last_set := -1
var practice := false
var motion := {}
var view_time := 0.0
var pose_clock := 0.0

func _ready():
	get_tree().quit_on_go_back = false
	get_tree().auto_accept_quit = false
	sound = Audio.new()
	add_child(sound)
	controls = Hud.new()
	controls.game = self
	controls.z_index = 3
	add_child(controls)
	add_child(world)
	world.add_child(cam)
	world.add_child(light_rig)
	light_rig.setup(cam)
	# UI and input always use full display resolution. Limit only the 3D
	# viewport on very dense phone displays.
	if OS.has_feature("android"):
		get_viewport().scaling_3d_scale = clampf(1024.0/maxi(1,DisplayServer.window_get_size().y),0.55,1.)
	world.add_child(sparks)
	sparks.setup()
	var dial = preload("res://art3d/dial.gd").new()
	world.add_child(dial)
	dial.setup()
	for kind in ["hero","guard","heavy","swift","boss"]:
		var rig: Variant = Empress.new() if kind == "boss" else Knight.new()
		models[kind] = rig
		world.add_child(rig)
		if kind == "boss": rig.setup()
		else: rig.setup(kind)
		rig.visible = false
		light_rig.put_shadow(kind)
	hero = fighter("hero",Vector2(-215,130))
	intro = [hero.duplicate(),fighter("boss",Vector2(155,-118))]
	intro[0].dir = intro[0].pos.direction_to(intro[1].pos)
	intro[1].dir = -intro[0].dir
	intro[1].phase = 2
	get_viewport().size_changed.connect(resize)
	resize()
	refresh(1.0/60.0)

func resize():
	margin = (get_viewport_rect().size - Vector2(1280,720))*0.5
	controls.position = margin
	controls.extra = clampf(margin.x,0,195)
	controls.queue_redraw()

func start_run(duel:bool = false):
	practice = duel
	last_set = -1
	begin(4 if duel else 1, true)
	# Do not rotate the initial input through the previous shot's camera.
	refresh(1./60.)

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if mode == "play": pause_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and controls.help:
		controls.help = false
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or (what == NOTIFICATION_WM_GO_BACK_REQUEST and mode == "title"):
		exit_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		pause_game()

func exit_game():
	if closing: return
	closing = true
	set_process_input(false)
	set_physics_process(false)
	sound.set_muted(true)
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func _exit_tree():
	if sound: sound.set_muted(true)

func _input(event:InputEvent):
	if controls: controls.handle(event)

func _physics_process(dt: float):
	if mode in ["title","play"]:
		var stop := mode=="play" and freeze>0.
		if mode == "play":
			axis = controls.direction().rotated(cam.orbit)
			simulate(dt)
		view_time += dt
		refresh(dt,stop)
	controls.queue_redraw()

func _pose_actor(rig, f:Dictionary, cut:bool, dt:float):
	var target := Vector3(f.pos.x,f.z,f.pos.y)/55.
	var yaw := atan2(-f.dir.x,-f.dir.y) if not f.dir.is_zero_approx() else float(rig.rotation.y)
	if cut:
		motion[f.kind] = {"last":target,"spin":0.}
		rig.position=target
		rig.rotation.y=yaw
		rig.reset_motion()
	var m:Dictionary = motion[f.kind]
	# The simulation reacts immediately. Only the visible body banks and
	# catches up to knockback. Dash and sword impacts keep a tighter leash.
	var quick:bool = f.state in ["thrust","slash","dash","block","strike"]
	var rate := 44.0 if quick else 26.0
	var delta_yaw := angle_difference(rig.rotation.y,yaw)
	var turn := clampf(delta_yaw*rate,-22.,22.)
	m.spin = lerpf(m.spin,turn,1.-exp(-dt*rate*1.22))
	var change:float = m.spin*dt
	if change*delta_yaw>=0 and absf(change)>absf(delta_yaw):
		change=delta_yaw
		m.spin=0.
	rig.rotation.y += change
	var lag:Vector3 = (rig.position-target)*exp(-dt*(57.0 if quick else 33.0))
	rig.position=target+lag.limit_length(.24)
	if f.kind!="boss":
		rig.travel(rig.basis.inverse()*(target-m.last),m.spin,dt)
	m.last=target
	if f.kind=="hero":
		var foot := int(rig.foot_cycle >= PI)
		rig.pose(f,pose_clock,dt,cleared if wave==4 and mode=="play" else 0.)
		if mode=="play" and f.state in ["run","charge","block"] and foot != int(rig.foot_cycle >= PI):
			sound.play("foot")
	else:
		rig.pose(f,pose_clock,dt)

func refresh(dt:float, hit_stop:=false):
	if not hit_stop: pose_clock+=dt
	var front:bool = mode=="title"
	var take := 0 if front else wave
	var player:Dictionary = intro[0] if front else hero
	var rivals:Array = [intro[1]] if front else enemies
	if take!=last_set:
		for key in models: models[key].visible=false
	var finale := cleared if take==4 else 0.0
	cam.follow(player,rivals,take,dt,0.0 if front else shake,view_time,finale,fx if not front else [])
	for f in rivals+[player]:
		var rig = models[f.kind]
		rig.visible = not (f.state=="dead" and f.p>=1.)
		if not rig.visible: continue
		if not hit_stop or take!=last_set: _pose_actor(rig,f,take!=last_set,dt)
	if models.boss.visible: models.boss.reveal(cam,models.hero)
	light_rig.light_frame(cam,view_time,models,self,front,dt)
	sparks.update_fx(self,dt)
	if take!=last_set: world.reset_physics_interpolation()
	last_set=take
	queue_redraw()

func _draw():
	if mode != "play": return
	for e in enemies:
		if e.kind=="boss" or e.hp<=0: continue
		var top:Vector3 = models[e.kind].position+Vector3.UP*(2.56 if e.kind=="heavy" else 2.17)
		if cam.is_position_behind(top): continue
		var p:Vector2 = cam.unproject_position(top)
		var length:=62.0 if e.kind=="heavy" else 48.0
		var a:=p-Vector2(length*.5,0)
		var b:=a+Vector2.RIGHT*length
		draw_line(a,b,Color("20172dd6"),7.)
		draw_line(a,a.lerp(b,float(e.hp)/e.maxhp),Color("ffcc71"),3.)
