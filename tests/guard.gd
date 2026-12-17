extends "res://tests/run.gd"

func setup(hp:=610,phase:=1):
	stage.begin()
	stage.begin(4)
	var boss=stage.enemies[0]
	boss.hp = hp
	boss.phase = phase
	boss.pos = Vector2(100,0)
	stage.hero.pos = Vector2.ZERO
	stage.winding(boss)
	return boss

func tick(n:=1):
	for _i in n:
		stage._physics_process(DT)

func check(cond:bool, desc:String):
	if cond: print("PASS ", desc)
	else:
		print("FAIL ", desc)
		nfail+=1

var nfail := 0

func run() -> void:
	root.size = Vector2i(1280,720)
	stage = load("res://main.tscn").instantiate()
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.sound.set_muted(true)
	for n in [1,11,12,13,14,60]:
		var boss=setup()
		boss.duration = n * DT - 0.001
		stage.button("block",true)
		tick(n)
		if boss.state=="wind":
			stage.resolve(boss)
		check(stage.hero.hp==(100 if n<=12 else 92), "HP for guard frame %d = %d"%( [n,stage.hero.hp]))
		check(boss.hp==(571 if n<=12 else 610), "Boss HP on guard frame %d = %d"%[n,boss.hp])
	var boss = setup()
	stage.button("block",true)
	stage.button("block",false)
	tick(6)
	stage.resolve(boss)
	check(stage.hero.hp==100 and boss.hp==571,"quick tap")
	tick(12)
	check(stage.hero.state=="idle","drop guard after tap")
	boss = setup()
	stage.button("block",true)
	tick(2)
	stage.pause_game()
	check(not stage.guarding and stage.parry_time==0 and stage.hero.state=="idle","guard cleared on pause")
	stage.pause_game()
	tick(1)
	stage.resolve(boss)
	check(stage.hero.hp==76,"no phantom guard")
	boss = setup()
	stage.button("block",true)
	tick(20)
	stage.button("block",false)
	stage.button("block",true)
	tick()
	stage.resolve(boss)
	check(stage.hero.hp==92,"cooldown active")
	boss = setup()
	stage.button("block",true)
	tick(20)
	stage.resolve(boss)
	tick(22)
	check(stage.hero.state=="block" and boss.punish, "block persists and opens recovery")
	stage.button("block",false)
	stage.button("attack",true)
	stage.button("attack",false)
	tick()
	check(stage.hero.state=="slash", "immediate slash on guard release")
	boss=setup()
	stage.resolve(boss)
	tick(22)
	check(boss.state=="recover" and not boss.punish,"no reward for eating a blow")
	boss=setup(325)
	stage.button("block",true)
	tick()
	stage.resolve(boss)
	check(boss.state=="phase" and boss.phase==2 and boss.hp==286, "parry triggers phase II")
	boss=setup(250,2)
	tick(51)
	stage.button("block",true)
	tick(11)
	check(boss.state=="strike" and boss.hp==211 and stage.hero.hp==100,"phase II first parry")
	stage.button("block",false)
	tick(46)
	check(boss.state=="wind" and boss.repeat,"phase II followup queued")
	stage.button("block",true)
	tick(16)
	check(boss.state=="strike" and boss.hp==172 and stage.hero.hp==100,"phase II second parry")
	tick(22)
	check(boss.state=="recover" and boss.punish,"phase II opens after second parry")
	boss=setup(20,2)
	tick(51)
	stage.button("block",true)
	tick(11)
	check(boss.hp==0 and boss.state=="dead", "death on parry")
	tick(60)
	check(stage.mode=="play" and stage.cleared>0 and boss.state=="dead" and boss.p<1, "finishing blow has a death animation")
	stage.button("jump",true)
	check(stage.request.is_empty(), "no buffered input in finale")
	tick(ceil(stage.FINALE_TIME / DT) - 60 + 12)
	check(stage.mode=="won", "win on final parry")
	boss=setup()
	stage.hero.hp=1
	stage.button("block",true)
	tick(60)
	check(stage.mode=="lost" and stage.hero.state=="dead", "death from chip damage")
	stage.queue_free()
	quit(nfail)
