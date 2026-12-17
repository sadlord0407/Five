extends "res://tests/run.gd"
## Render the test drive, including a lateral evasion and jumping counter.
## godot --fixed-fps 60 --script res://tests/replay.gd
## With a rendering display, add -- --frames to save PNGs under user://.
const THUMB := SWORD+Vector2(-25,-28)
var thumb_pass := false
const PHOTOS := {1216:"01-pause", 1232:"02-volley", 1274:"03-leap", 1280:"03-ring", 1308:"04-counter"}

func steer() -> void:
	if not showcase(): super.steer()

func wait_frames(n: int):
	if DisplayServer.get_name() == "headless": return
	for i in n: await process_frame

func run() -> void:
	root.size = Vector2i(1600 if OS.get_cmdline_user_args().has("--wide") else 1280,720)
	stage = load("res://main.tscn").instantiate()
	root.add_child(stage)
	current_scene = stage
	stage.set_physics_process(false)
	var interactive := DisplayServer.get_name() != "headless"
	var capture := interactive and OS.get_cmdline_user_args().has("--frames")
	if not interactive: stage.sound.set_muted(true)
	await wait_frames(54)
	tap(Vector2(640,516),0)
	for tick in 10800:
		if stage.mode == "choice":
			release_all()
			await wait_frames(49)
			tap(CHOICES[stage.choice_set.find("edge")],0)
		if stage.mode != "play": break
		observe()
		if tick % 3 == 0 and stage.cleared <= 0: steer()
		stage._physics_process(DT)
		if OS.get_cmdline_user_args().has("--thumb") and tick in [1274,1280]: probe_thumb(tick)
		if PHOTOS.has(tick):
			var boss: Dictionary = stage.enemies[0]
			print(tick," ",PHOTOS[tick]," ",boss.state," ",boss.move," ",boss.p," hero ",stage.hero.state)
			if capture:
				await RenderingServer.frame_post_draw
				var path: String = "user://"+PHOTOS[tick]+".png"
				var error := root.get_texture().get_image().save_png(path)
				print(ProjectSettings.globalize_path(path)," ",error_string(error))
		if interactive: await process_frame
	release_all()
	print("Replay ",stage.mode," ",stage.kill_count," ",stage.counter_count," ",stage.evades)
	var ok: bool = stage.mode == "won" and second_phase and delayed_attack and followup
	if OS.get_cmdline_user_args().has("--thumb"): ok = ok and thumb_pass
	await wait_frames(78)
	stage.sound.set_muted(true)
	await create_timer(0.22).timeout
	stage.queue_free()
	await create_timer(0.18).timeout
	quit(0 if ok else 1)

# Read the tell, evade through the enemy, then clear the follow-up from the left.
func showcase() -> bool:
	if OS.get_cmdline_user_args().has("--thumb"): return thumb()
	if OS.get_cmdline_user_args().has("--lateral"): return lateral()
	if stage.wave != 4:
		return false
	var b: Dictionary = stage.enemies[0]
	if b.phase != 2 or b.hp <= 0 or b.step > 0:
		return false
	var h: Dictionary = stage.hero
	release_sword()
	if b.state in ["phase","idle","run"]:
		var toward: Vector2 = b.pos + Vector2(212,-12) - h.pos
		move_stick(toward if toward.length() > 7.0 else Vector2.ZERO)
		return true
	if b.repeat and b.state == "wind" and b.p >= 0.18 and stage.jump_cd <= 0 and h.state in ["idle","run"]:
		move_stick(h.pos.direction_to(b.pos))
		tap(JUMP,4)
	elif not b.repeat and h.state == "run" and b.state == "wind" and h.pos.x-b.pos.x < 128 and stage.dash_cd <= 0:
		move_stick(Vector2.LEFT)
		tap(DASH,3)
	elif h.state not in ["jump","dash"]:
		var retreat: Vector2 = Vector2(-263,104)-h.pos
		move_stick(retreat if retreat.length()>7.0 else Vector2.ZERO)
	return true

# Read-only observation, no state edits. Operate the same three touch buttons and joystick.
func lateral() -> bool:
	if stage.wave != 4:
		return false
	var b: Dictionary = stage.enemies[0]
	if b.phase != 2 or b.hp <= 0 or b.step > 0:
		return false
	var h: Dictionary = stage.hero
	release_sword()
	var gap := 134.0 if b.state == "phase" else 258.0
	if b.state=="strike" or b.repeat:
		gap = 279.0
	var target: Vector2 = b.pos + Vector2(gap, 28)
	var to_target: Vector2 = target-h.pos
	if b.repeat and b.state == "wind" and b.duration - b.age < 0.12 and stage.jump_cd <= 0 and h.state in ["idle","run"]:
		move_stick(h.pos.direction_to(b.pos))
		tap(JUMP, 4)
	elif h.state != "jump":
		move_stick(to_target if to_target.length() > 7.0 else Vector2.ZERO)
	return true

# Touch-only alternate route. Finger 2 remains down through the second ring
# while a separate finger initiates a jumping counter from inside the circle.
func thumb() -> bool:
	if stage.wave != 4: return false
	var b: Dictionary = stage.enemies[0]
	if b.phase != 2 or b.hp <= 0 or b.step > 0: return false
	var h: Dictionary = stage.hero
	if b.state in ["phase", "idle", "run"]:
		release_sword()
		var lure: Vector2 = b.pos + Vector2(212,32) - h.pos
		move_stick(lure if lure.length() > 7 else Vector2.ZERO)
	elif b.repeat and b.state == "wind" and b.p >= 0.45:
		if not sword_down:
			var pad := THUMB
			if OS.get_cmdline_user_args().has("--wide"): pad.x += 160
			touch(pad,2,true)
			sword_down = true
			charging = true
		if b.p >= 0.73 and stage.jump_cd <= 0 and h.state in ["idle","run","charge"]:
			move_stick(h.pos.direction_to(b.pos))
			tap(JUMP,4)
	elif b.repeat and b.state == "strike":
		release_sword()
	else:
		release_sword()
		var sidestep: Vector2 = Vector2(232,244)-h.pos
		move_stick(sidestep if sidestep.length() > 7 else Vector2.ZERO)
	return true

func probe_thumb(tick: int):
	var pad := THUMB
	if OS.get_cmdline_user_args().has("--wide"): pad.x += 160
	var finger: Vector2 = display_point(pad)
	var edges: Array = stage.controls.warning_contours()
	var gap := INF
	for edge in edges:
		for i in range(1,edge.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(stage.controls.to_local(finger),edge[i-1],edge[i])
			gap = minf(gap,stage.controls.to_global(nearest).distance_to(finger))
	var feet: Vector2 = stage.to_global(stage.screen(stage.hero.pos))
	var marked: bool = stage.foot_warning()
	var held: bool = stage.controls.captures.get(2,"") == "attack"
	print("Thumb ",tick," gap ",gap," foot distance ",feet.distance_to(finger)," danger ",marked," held ",held," hero ",stage.hero.state)
	var visible: bool = gap > 50.0 and gap != INF and feet.distance_to(finger)>100 and held
	if tick == 1274: thumb_pass = visible and marked
	if tick == 1280: thumb_pass = thumb_pass and visible and stage.hero.state == "jump" and not marked
