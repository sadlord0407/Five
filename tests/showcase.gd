extends "res://tests/replay.gd"
## Automated 60 fps touch demonstration. Pass --fixed-fps 60 with --write-movie.
## Input follows the normal controls, including a timed parry in the first wave.

var guarded:=false

func run() -> void:
	root.size=Vector2i(1280,720)
	stage=load("res://main.tscn").instantiate()
	root.add_child(stage)
	current_scene=stage
	stage.set_physics_process(false)
	stage.controls.touch_ui=true
	for i in 88:
		stage._physics_process(DT)
		await process_frame
	tap(Vector2(640,516),0)
	for tick in 3600:
		if stage.mode == "choice":
			release_all()
			await wait_frames(54)
			tap(CHOICES[stage.choice_set.find("edge")],0)
		if stage.mode != "play":break
		observe()
		if tick%3==0 and stage.cleared<=0:
			var guard:Dictionary=stage.enemies[0]
			if stage.wave==1 and not guarded and guard.state=="wind" and stage.in_zone(guard,stage.hero.pos):
				release_sword()
				move_stick(Vector2.ZERO)
				if guard.duration-guard.age < .16:
					tap(Vector2(1018,470),7)
					guarded=true
			else:
				steer()
		stage._physics_process(DT)
		await process_frame
		if tick%120==0:print("Frame ",tick," ",stage.mode," ",stage.wave)
	print("Playback ",stage.mode," ",stage.counter_count)
	await wait_frames(102)
	stage.sound.set_muted(true)
	await wait_frames(6)
	var valid:bool=stage.mode=="won" and guarded and second_phase
	stage.queue_free()
	await wait_frames(1)
	quit(0 if valid else 1)
