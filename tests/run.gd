extends SceneTree
## Headless integration test: a touchscreen-only run, from the title to victory.
## godot --headless --path . --script res://tests/run.gd
const DT := 1.0 / 60.0
const STICK := Vector2(133, 582)
const SWORD := Vector2(1160, 590)
const DASH := Vector2(1015, 615)
const JUMP := Vector2(1170, 440)
const CHOICES := [Vector2(340, 383), Vector2(640, 383), Vector2(940, 383)]

var stage
var dragging := false
var sword_down := false
var charging := false
var seen := {}
var waves := []
var second_phase := false
var delayed_attack := false
var followup := false
var phase_start_counters := 0

func _initialize() -> void:
	run.call_deferred()

func display_point(pos: Vector2) -> Vector2:
	# On the 20:9 test viewport the stick remains pinned to the left,
	# the action buttons shift right, and the cards stay centred.
	if not OS.get_cmdline_user_args().has("--wide") or pos == STICK:
		return pos
	if pos in [SWORD, JUMP, DASH, Vector2(1140,48)]:
		return pos + Vector2(320,0)
	return pos + Vector2(160,0)

func touch(pos: Vector2, index: int, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = display_point(pos)
	event.index = index
	event.pressed = down
	stage._input(event)

func tap(pos: Vector2, index: int) -> void:
	touch(pos, index, true)
	touch(pos, index, false)

func move_stick(direction: Vector2) -> void:
	if not dragging:
		dragging = true
		touch(STICK, 1, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = STICK + direction.rotated(-stage.cam.orbit).normalized() * 60.0
	stage._input(drag)

func release_sword() -> void:
	if sword_down:
		touch(SWORD, 2, false)
		sword_down = false
		charging = false

func release_all() -> void:
	release_sword()
	if dragging:
		touch(STICK, 1, false)
		dragging = false

func steer() -> void:
	var h: Dictionary = stage.hero
	var target: Dictionary
	var danger: Dictionary
	var nearest := INF
	var eta := INF
	for e in stage.enemies:
		if e.hp <= 0 or e.state == "phase":
			continue
		var distance: float = h.pos.distance_to(e.pos)
		if distance < nearest:
			nearest = distance
			target = e
		# Phase II has a visible hold before the first attack of a pair.
		if e.state == "wind" and e.phase == 2 and not e.repeat:
			continue
		if e.state in ["wind", "hold"] and stage.in_zone(e, h.pos):
			var remaining: float = e.duration - e.age
			if remaining < eta:
				eta = remaining
				danger = e
	if target.is_empty():
		release_sword()
		move_stick(Vector2.ZERO)
		return
	var direction: Vector2 = h.pos.direction_to(target.pos)
	var can_move: bool = h.state in ["idle", "run", "charge"]
	var cancel: bool = can_move or (h.state in ["slash", "thrust", "land"] and h.p >= 0.42)
	if cancel and eta <= 0.35:
		# Land on the attacker, accounting for its marked dash along the line.
		var endpoint: Vector2 = danger.lock
		if danger.move == "line":
			endpoint += danger.dir * danger.reach * 0.75
		if stage.jump_cd <= 0 and eta >= 0.1:
			release_sword()
			move_stick(h.pos.direction_to(endpoint))
			tap(JUMP, 4)
			return
		if stage.dash_cd <= 0 and eta <= 0.18:
			release_sword()
			move_stick(h.pos.direction_to(endpoint))
			tap(DASH, 3)
			return
	move_stick(direction)
	if sword_down:
		if not charging or h.state != "charge":
			release_sword()
		return
	if eta <= 0.32:
		return
	if (can_move or (h.state == "slash" and h.p > 0.56)) and nearest <= 128:
		touch(SWORD, 2, true)
		sword_down = true
	elif can_move and 210 < nearest and nearest < 295 and target.kind != "boss":
		touch(SWORD, 2, true)
		sword_down = true
		charging = true

func observe() -> void:
	if stage.wave not in waves:
		waves.append(stage.wave)
		print("Wave %d at %.2fs   HP %d   perks %s" % [
			stage.wave, stage.elapsed, stage.hero.hp, stage.upgrades
		])
	if stage.wave == 4:
		var boss: Dictionary = stage.enemies[0]
		if boss.phase == 2:
			if not second_phase:
				print("Boss phase II at %.2fs   HP %d" % [stage.elapsed, stage.hero.hp])
				phase_start_counters = stage.counter_count
				second_phase = true
			delayed_attack = delayed_attack or boss.state == "hold"
			followup = followup or (boss.state == "strike" and boss.repeat)
	seen[stage.hero.state] = true

func run() -> void:
	# The dummy display starts square, which would shift every touch vertically.
	root.size = Vector2i(1280, 720)
	if OS.get_cmdline_user_args().has("--wide"): root.size = Vector2i(1600,720)
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		push_error("Main scene failed to load.")
		quit(1)
		return
	stage = scene.instantiate()
	root.add_child(stage)
	stage.set_physics_process(false)
	if not stage.has_method("simulate") or stage.mode != "title":
		push_error("Expected the title screen.")
		quit(1)
		return
	tap(Vector2(640, 516), 0)
	# Manual 60 Hz simulation. Decide at 20 Hz and operate buttons via separate fingers.
	for tick in range(60 * 180):
		if stage.mode == "choice":
			release_all()
			var index: int = stage.choice_set.find("edge")
			tap(CHOICES[maxi(0, index)], 0)
		if stage.mode != "play":
			break
		observe()
		if tick % 3 == 0 and stage.cleared <= 0:
			steer()
		stage._physics_process(DT)
	release_all()
	var passed: bool = (
		stage.mode == "won" and waves == [1, 2, 3, 4]
		and second_phase and delayed_attack and followup
		and stage.counter_count > phase_start_counters
		and stage.kill_count == 7 and stage.upgrades.size() == 3
		and seen.has_all(["slash", "thrust", "jump", "land", "dash"])
	)
	print("Result %s   time %.2fs   HP %s   kills %d   counters %d   evades %d" % [
		stage.mode, stage.elapsed, stage.hero.get("hp"), stage.kill_count,
		stage.counter_count, stage.evades
	])
	print("States ", seen.keys(), "   phase II ", second_phase,
		"   hold ", delayed_attack, "   second strike ", followup)
	print("TOUCH RUN PASS" if passed else "TOUCH RUN FAIL")
	# Mute via the HUD and allow the mixer to release queued voices before exiting.
	tap(Vector2(1140, 48), 0)
	await create_timer(0.20).timeout
	stage.queue_free()
	await create_timer(0.18).timeout
	quit(0 if passed else 1)
