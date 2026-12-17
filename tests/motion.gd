extends "res://tests/run.gd"
## A fixed-tick regression for locomotion and the transition out of a duel.
## Foot positions are tested in arena space, where a planted boot stays put
## even as its parent translates. Capture no screenshots or generated assets.

var failures := 0

func check(ok:bool, description:String) -> void:
	if not ok:
		push_error(description)
		failures += 1
	else:
		print("PASS ",description)

func step(count:int) -> void:
	for i in count: stage._physics_process(DT)

func run() -> void:
	root.size=Vector2i(1280,720)
	stage=load("res://main.tscn").instantiate()
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	stage.sound.set_muted(true)
	stage.start_run(true)
	move_stick(stage.hero.pos.direction_to(stage.enemies[0].pos))
	var knight=stage.models.hero
	var previous:=[Vector3.ZERO,Vector3.ZERO]
	var planted:=[0,0]
	var longest:=[0,0]
	for tick in 52:
		step(1)
		for k in 2:
			var heel:Vector3=knight.limbs[5*k+2].global_position
			if previous[k].distance_to(heel)<.001 and absf(heel.y-.121)<.003:
				planted[k]+=1
				longest[k]=maxi(longest[k],planted[k])
			else:
				planted[k]=0
			previous[k]=heel
	check(longest[0]>=6 and longest[1]>=6,"both feet held on the ground during support %s"%[longest])
	release_all()
	stage.start_run(true)
	var boss=stage.enemies[0]
	stage.damage_enemy(boss,2000)
	step(1)
	var edge:Vector3=knight.tip()
	var rival_edge:Vector3=stage.models.boss.tip()
	step(3)
	check(knight.tip().is_equal_approx(edge) and stage.models.boss.tip().is_equal_approx(rival_edge),"both weapon tips locked on impact")
	step(56)
	stage.pause_game()
	var age:float=stage.cleared
	var camera_frame:Transform3D=stage.cam.global_transform
	step(15)
	check(stage.mode=="pause" and stage.cleared==age and stage.cam.global_transform.is_equal_approx(camera_frame),"pause freezes the final camera and animation")
	stage.pause_game()
	step(57)
	check(stage.cleared>1.60 and not stage.models.boss.visible and stage.mode=="play","boss has dissolved before the victory screen")
	var salute:Vector3=knight.tip()-knight.hilt()
	check(salute.normalized().dot(Vector3.UP)>.95,"hero salutes at the end of the duel")
	step(27)
	check(stage.mode=="won","duel ends after the salute")
	stage.start_run(true)
	step(2)
	check(stage.models.boss.visible and stage.enemies[0].hp==610 and stage.fx.is_empty(),"rematch restores boss and clears all effects")
	check(is_zero_approx(stage.models.boss.silks.get_shader_parameter("dissolve")),"cloth material restored after rematch")
	check((knight.tip()-knight.hilt()).normalized().y < 0.,"blade back at the ready")
	stage.queue_free()
	await process_frame
	quit(1 if failures else 0)
