extends "res://tests/replay.gd"
## Check the competition for screen space between two moving fighters. Samples
## come from an entire touch replay, including the boss's dash past the lens.
var sampled := 0
var missed := 0
var first_duel := true
var crossings := 0
var duel_frames := 0

func observe():
	super.observe()
	if stage.last_set != stage.wave: return
	var viewport := root.get_visible_rect()
	var camera:Camera3D = stage.cam
	for f in stage.enemies + [stage.hero]:
		var model:Node3D = stage.models[f.kind]
		if f.hp<=0 or not model.visible: continue
		var height:float = {"boss":3.52,"hero":1.85,"guard":1.85,"heavy":2.32,"swift":1.67}[f.kind]
		for point in [model.position,model.position+Vector3.UP*height]:
			var screen:Vector2 = camera.unproject_position(point)
			sampled += 1
			if camera.is_position_behind(point) or not viewport.has_point(screen):
				if missed == 0: push_error("Framing %s in wave %d at %.2f s: %s" % [f.kind,stage.wave,stage.elapsed,screen])
				missed += 1
	# Detect prolonged overlaps with the boss on the near side. This is a
	# framing proxy based on torso centres, not a test of individual pixels.
	if stage.wave==4 and stage.cleared<=0:
		duel_frames+=1
		var hero:Vector3=stage.models.hero.position
		var boss:Vector3=stage.models.boss.position
		var a:=camera.unproject_position(hero+Vector3.UP)
		var b:=camera.unproject_position(boss+Vector3.UP*1.25)
		if a.distance_to(b)<viewport.size.y*.142 and camera.to_local(hero).z<camera.to_local(boss).z:
			crossings+=1
	if stage.wave==4 and first_duel:
		first_duel=false
		var hero_x := camera.unproject_position(stage.models.hero.position).x/viewport.size.x
		var boss_x := camera.unproject_position(stage.models.boss.position).x/viewport.size.x
		if hero_x>.39 or boss_x<.57:
			missed += 1
			push_error("The opening duel should frame the player at left and the boss at right.")

func run() -> void:
	await super.run()
	print("Projected ",sampled," points, outside ",missed)
	print("Close overlap with boss in front ",crossings," / ",duel_frames)
	if missed>0 or sampled<4000 or first_duel or duel_frames<60 or crossings>duel_frames*.04: quit(1)
