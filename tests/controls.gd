extends SceneTree
## Integration smoke tests, performed through Godot's viewport event dispatcher.
var game
var failed := 0

func _initialize():
	call_deferred("checks")

func touch(index: int, x: float, y: float, down: bool, cancel: bool = false):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = Vector2(x,y)
	event.pressed = down
	event.canceled = cancel
	root.push_input(event,true)

func tap(x: float, y: float):
	touch(0,x,y,true)
	touch(0,x,y,false)

func step(frames: int):
	for i in frames:
		game._physics_process(1.0 / 60.0)

func check(condition: bool, description: String):
	if not condition:
		failed += 1
		push_error(description)
	else: print("PASS  ",description)

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event,true)

func zones() -> bool:
	# Geometry is internal to combat. No polygons or decals preview attacks.
	var e := {"lock":Vector2(-51.72,88.19), "reach":216.0, "width":40.0,
		"arc":0.92, "dir":Vector2.RIGHT, "move":"ring"}
	for kind in ["ring","line","cut"]:
		e.move = kind
		for degree in range(0,360,3):
			e.dir = Vector2.from_angle(deg_to_rad(degree))
			for d in [0.97,1.03]:
				var point: Vector2 = e.lock + e.dir*e.reach*d
				if game.in_zone(e,point) != (d < 1): return false
				if kind=="line" and game.in_zone(e,e.lock+e.dir.orthogonal()*e.width*d)!=(d<1): return false
				if kind=="cut" and game.in_zone(e,e.lock+e.dir.rotated(e.arc*d)*70)!=(d<1): return false
	return true

func checks():
	root.size = Vector2i(1280,720)
	game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	await process_frame
	check(zones(),"1200 hit boundary probes")
	tap(775,605)
	check(game.controls.help,"Guide")
	tap(640,500)
	tap(640,516)
	check(game.mode == "play" and game.wave == 1,"Title to battle")
	touch(11,192,582,true)
	touch(6,1160,590,true)
	step(8)
	check(game.stick.x > 0.9 and game.hero.state == "charge" and game.hero.pos.x > 0,"Move and charge on separate IDs")
	touch(17,1015,615,true)
	step(1)
	check(game.hero.state == "dash" and game.hero.iframes > 0,"Dodge cancels charge")
	touch(17,700,400,false)
	touch(6,550,600,false)
	step(19)
	check(game.stick.x > 0.9 and not game.held and game.hero.state=="run","Release two fingers outside buttons, joystick still held")
	touch(11,80,563,false)
	check(game.stick == Vector2.ZERO,"Release joystick")
	touch(5,1160,590,true)
	step(5)
	touch(5,1160,590,false,true)
	step(1)
	check(game.hero.state=="idle" and not game.held,"OS touch cancellation never becomes an attack")
	touch(7,133,524,true)
	touch(5,1160,590,true)
	step(6)
	tap(1218,48)
	var at: Vector2 = game.hero.pos
	var stamp: float = game.elapsed
	step(180)
	check(game.mode=="pause" and game.hero.pos==at and game.elapsed==stamp and game.controls.captures.is_empty(),"Pause freezes time and clears fingers")
	tap(640,306)
	touch(5,1160,590,false)
	step(1)
	check(game.mode=="play" and game.hero.state=="idle","Resume, no ghost action")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.mode=="pause","Pause on loss of focus")
	tap(640,390)
	check(game.elapsed==0 and game.hero.hp==100,"Restart from pause")
	step(2400)
	check(game.mode=="lost" and game.hero.hp==0,"No input leads to defeat")
	tap(640,516)
	check(game.mode=="play" and game.hero.hp==100 and game.kill_count==0 and game.wave==1,"Fresh run from defeat")
	key(KEY_W,true)
	step(7)
	key(KEY_W,false)
	key(KEY_J,true)
	step(3)
	key(KEY_J,false)
	step(1)
	check(game.hero.pos.y<216 and game.hero.state=="slash","Keyboard walk and slash")
	key(KEY_P,true)
	key(KEY_P,false)
	tap(640,547)
	check(game.mode=="title","Home")
	key(KEY_B,true)
	key(KEY_B,false)
	step(5)
	key(KEY_F,true)
	step(13)
	check(game.wave==4 and game.guarding and game.hero.state=="block","Keyboard practice and guard")
	key(KEY_F,false)
	step(2)
	check(not game.guarding and game.hero.state=="idle","Guard key up")
	key(KEY_P,true)
	key(KEY_P,false)
	key(KEY_R,true)
	key(KEY_R,false)
	check(game.wave==4 and game.elapsed==0 and game.hero.hp==100,"Practice restart")
	key(KEY_P,true)
	key(KEY_P,false)
	tap(640,547)
	tap(505,605)
	step(5)
	check(game.mode=="play" and game.wave==4 and game.practice,"Practice duel")
	touch(8,1018,470,true)
	step(3)
	check(game.hero.state=="block" and game.parry_time>0,"Touch parry")
	touch(8,1018,470,false,true)
	step(14)
	check(game.hero.state=="idle","Guard cancel")
	key(KEY_P,true)
	key(KEY_P,false)
	tap(640,547)
	root.size = Vector2i(1600,720)
	await process_frame
	tap(800,516)
	touch(3,133,526,true)
	tap(1490,440)
	step(12)
	check(game.mode=="play" and game.hero.z > 50 and game.stick.y < -0.8,"20:9 phone controls and jump")
	touch(3,133,526,false)
	step(24)
	check(game.hero.state=="land" and game.hero.z==0,"Landing")
	tap(1460,48)
	await create_timer(0.25).timeout
	game.queue_free()
	await create_timer(0.22).timeout
	print("FAILURES ",failed)
	quit(1 if failed else 0)
