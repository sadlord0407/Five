extends Node2D
## Fixed-step combat simulation. Coordinates map to the arena’s horizontal XZ plane.
const RADIUS := 428.0
const MAX_DASH := 0.78
const MAX_JUMP := 1.85
const CHARGE := 0.30
const PARRY_WINDOW := 0.20
const PARRY_COOLDOWN := 0.45
const BLOCK_REDUCTION := 0.65
const SHATTER_TIME := 1.35
const FINALE_TIME := 1.90
const WAVES := [
	[["guard", Vector2(115,-245)]],
	[["heavy", Vector2(-26,-118)],["swift", Vector2(338,15)]],
	[["heavy", Vector2(0,-145)],["guard", Vector2(-317,-50)],["swift", Vector2(312,-48)]],
	[["boss", Vector2(155,-118)]]
]
# Health, run speed, preferred attack distance and base damage.
const ROLES := {
	"guard":[85,145,108,15], "swift":[65,216,190,13],
	"heavy":[152,84,150,23], "boss":[610,172,151,24]
}
var mode := "title"
var wave := 1
var hero: Dictionary
var enemies: Array = []
var fx: Array = []
var sound
var controls
var elapsed := 0.0
var attack_time := -1.0
var held := false
var guarding := false
var parry_time := 0.0
var parry_cd := 0.0
var request := ""
var buffer := 0.0
var combo_window := 0.0
var dash_cd := 0.0
var jump_cd := 0.0
var dash_max := MAX_DASH
var power := 1.0
var jump_range := 144.0
var kill_count := 0
var counter_count := 0
var evades := 0
var cleared := 0.0
var freeze := 0.0
var shake := 0.0
var message := ""
var notice := 0.0
var stick := Vector2.ZERO
var axis := Vector2.ZERO
var choice_set: Array
var upgrades := []
var danger_gap := 0.0

func fighter(kind: String, pos: Vector2) -> Dictionary:
	var hp: int = 100 if kind == "hero" else ROLES[kind][0]
	return {"kind":kind, "pos":pos, "hp":hp, "maxhp":hp, "state":"idle",
		"dir":pos.direction_to(Vector2.ZERO), "z":0.0, "phase":1, "flash":0.0,
		"age":0.0, "duration":0.0, "p":0.0, "move":"cut", "combo":0,
		"reach":122.0, "arc":1.25, "width":46.0, "iframes":0.0,
		"cool":0.5, "home":pos, "side":1.0, "step":0,
		"lock":pos, "fired":false, "repeat":false, "punish":false, "hit_hero":false}

func set_state(f: Dictionary, s: String, duration: float = 0.0):
	f.state = s
	f.age = 0.0
	f.duration = duration
	f.p = 0.0
	f.fired = false

func advance(f: Dictionary, dt: float):
	f.age += dt
	f.p = minf(1, f.age/f.duration) if f.duration > 0 else fmod(f.age*1.6,1.0)
	f.flash = maxf(f.flash - 7*dt,0)
	f.iframes = maxf(f.iframes-dt,0)
	f.cool = maxf(f.cool-dt,0)

func say(msg: String, seconds: float = 1.5):
	message = msg
	notice = seconds

func reset_input():
	held = false
	guarding = false
	parry_time = 0
	request = ""
	attack_time = -1.0
	buffer = 0
	stick = Vector2.ZERO
	axis = Vector2.ZERO
	if controls: controls.release_inputs()
	if hero and hero.state in ["charge","block"]: set_state(hero,"idle")

func soundtrack():
	sound.music("phase" if wave == 4 and enemies[0].phase == 2 else ("boss" if wave == 4 else "battle"))

func begin(w: int = 1, fresh: bool = false):
	if fresh or w == 1 or not hero:
		hero = fighter("hero",Vector2(0,208))
		dash_max = MAX_DASH
		jump_range = 144
		power = 1
		kill_count = 0
		counter_count = 0
		evades = 0
		elapsed = 0
		upgrades.clear()
	wave = w
	mode = "play"
	reset_input()
	hero.pos = Vector2(-215,130) if w == 4 else Vector2(0,216)
	hero.dir = hero.pos.direction_to(WAVES[w-1][0][1])
	hero.z = 0
	hero.iframes = 0
	hero.flash = 0
	set_state(hero,"idle")
	fx.clear()
	shake = 0
	freeze = 0
	combo_window = 0
	dash_cd = 0
	jump_cd = 0
	parry_cd = 0
	danger_gap = 0.4
	cleared = 0
	enemies.clear()
	for item in WAVES[w-1]:
		var e := fighter(item[0],item[1])
		e.side = -1 if e.pos.x > 0 else 1
		e.cool = 0.55 + enemies.size()*0.24
		enemies.append(e)
	soundtrack()
	sound.play("boss" if w == 4 else "start")
	match w:
		1: say("Заметишь золотой блик на клинке — нажми на щит",4.6)
		2: say("Перепрыгни удар и атакуй при приземлении",3)
		3: say("Уходи рывком в сторону от выпада",3)
		4: say("Отрази удар и бей, когда босс опустит меч",3)

func pause_game():
	if mode == "play":
		mode = "pause"
		reset_input()
		sound.music("pause")
	elif mode == "pause":
		mode = "play"
		reset_input()
		soundtrack()

func finish(result: String):
	mode = result
	reset_input()
	sound.music("end")
	sound.play("win" if result == "won" else "lose")

func choose(index: int):
	if mode != "choice" or index < 0 or index >= choice_set.size(): return
	var perk: String = choice_set[index]
	upgrades.append(perk)
	match perk:
		"edge": power += 0.15
		"wind": dash_max *= 0.80
		"stone":
			hero.maxhp += 18
			hero.hp += 18
		"storm": jump_range += 36
		"spring": hero.hp += 36
	hero.hp = mini(hero.hp + 12,hero.maxhp)
	sound.play("select")
	begin(wave+1)

func queue_action(action: String):
	request = action
	buffer = 0.23

func button(action: String, down: bool):
	if mode != "play" or cleared > 0: return
	if action == "block":
		if down and not guarding:
			attack_time = -1
			request = ""
			buffer = 0
			# A short tap still gets the full window. Holding never renews it.
			if is_zero_approx(parry_cd):
				parry_time = PARRY_WINDOW
				parry_cd = PARRY_COOLDOWN
		guarding = down
	elif action == "attack":
		if down and not held and not guarding:
			parry_time = 0
			held = true
			attack_time = 0
		elif not down:
			if held and attack_time >= 0: queue_action("slash")
			held = false
			attack_time = -1
	elif down:
		# Defenses have priority, cancelling an uncommitted attack.
		parry_time = 0
		attack_time = -1
		queue_action(action)

func aim(distance: float) -> Vector2:
	var result: Vector2 = hero.dir if axis.is_zero_approx() else axis
	var best := INF
	for e in enemies:
		if e.hp <= 0: continue
		var v: Vector2 = e.pos - hero.pos
		var d := v.length()
		if d > distance or d < 0.01: continue
		var weight := d + 68*(1 - axis.dot(v.normalized()))
		if weight < best:
			best = weight
			result = v.normalized()
	return result.normalized()

func can_defend() -> bool:
	return hero.state in ["idle","run","charge","block"] or (
		hero.state in ["slash","thrust","land"] and hero.p >= 0.42)

func act():
	var s: String = hero.state
	var free := s in ["idle","run","charge","block"]
	var cancel := can_defend()
	if request == "dash" and cancel and dash_cd <= 0:
		hero.dir = hero.dir if axis.is_zero_approx() else axis.normalized()
		dash_cd = dash_max
		hero.iframes = 0.26
		set_state(hero,"dash",0.205)
		sound.play("dash")
		burst(hero.pos,"splash")
	elif request == "jump" and cancel and jump_cd <= 0:
		hero.dir = aim(270) if axis.is_zero_approx() else axis.normalized()
		hero.lock = hero.pos
		hero.home = (hero.pos + hero.dir*132.0).limit_length(RADIUS)
		jump_cd = MAX_JUMP
		set_state(hero,"jump",0.57)
		sound.play("jump")
		burst(hero.pos,"splash")
	elif request in ["slash","thrust"] and (free or (s == "slash" and hero.p >= 0.77)):
		if request == "thrust":
			hero.dir = aim(296)
			hero.lock = hero.pos
			hero.reach = 264.0
			set_state(hero,"thrust",0.39)
			combo_window = 0
		else:
			hero.dir = aim(175)
			hero.combo = (hero.combo+1)%3 if combo_window > 0 else 0
			hero.reach = 140.0 if hero.combo == 2 else 119.0
			set_state(hero,"slash",0.43 if hero.combo == 2 else 0.31)
			combo_window = 0.73
		sound.play(request)
	else: return
	request = ""
	buffer = 0.0

func move_hero(dt: float):
	advance(hero,dt)
	dash_cd = maxf(0,dash_cd-dt)
	jump_cd = maxf(0,jump_cd-dt)
	parry_cd = maxf(0,parry_cd-dt)
	combo_window -= dt
	if held and attack_time >= 0:
		attack_time += dt
		if attack_time >= CHARGE:
			queue_action("thrust")
			attack_time = -1.0
	if buffer > 0:
		act()
		buffer -= dt
	if hero.duration > 0 and hero.p >= 1:
		if hero.state == "jump":
			hero.z = 0
			hero.pos = hero.home
			hero.reach = jump_range
			set_state(hero,"land",0.225)
			sound.play("land")
			burst(hero.pos,"land",jump_range)
			strike()
			shake = 5.0
		else:
			set_state(hero,"idle")
	if guarding or parry_time > 0:
		if hero.state != "block" and can_defend(): set_state(hero,"block")
	elif hero.state == "block":
		set_state(hero,"idle")
	match hero.state:
		"block":
			hero.dir = aim(460)
			hero.pos += axis*dt*96
		"idle","run","charge":
			var charging := held and attack_time >= 0
			var s := "charge" if charging else ("idle" if axis.is_zero_approx() else "run")
			if s != hero.state: set_state(hero,s,CHARGE if charging else 0)
			if charging:
				hero.dir = aim(300)
				hero.p = minf(attack_time/CHARGE,1)
			elif not axis.is_zero_approx(): hero.dir = axis.normalized()
			else: hero.dir = aim(460)
			hero.pos += axis*dt*(115 if charging else 260)
		"dash":
			hero.pos += hero.dir*dt*(1030 - 380*hero.p)
			burst(hero.pos,"dash",0,hero.dir)
		"jump":
			hero.z = sin(PI*hero.p)*98.0
			hero.pos = hero.lock.lerp(hero.home,hero.p)
		"thrust":
			hero.pos = hero.lock + hero.dir*minf(hero.p/0.45,1.0)*150
			if hero.p < 0.46: burst(hero.pos,"dash",0,hero.dir)
			if hero.p >= 0.45 and not hero.fired: strike()
		"slash":
			if hero.p < 0.37: hero.pos += hero.dir*dt*225
			if hero.p >= 0.33 and not hero.fired: strike()
	hero.pos = hero.pos.limit_length(RADIUS)

func strike():
	hero.fired = true
	for e in enemies:
		if e.hp <= 0 or e.state == "phase": continue
		var v: Vector2 = e.pos-hero.pos
		var amount := 0
		match hero.state:
			"thrust":
				v = e.pos - hero.lock
				if absf(v.cross(hero.dir)) < 56 and v.dot(hero.dir) >= -15 and v.dot(hero.dir) <= hero.reach:
					amount = 41
			"land":
				if v.length() <= jump_range: amount = 31
			"slash":
				if v.length() <= hero.reach and (v.length() < 36 or hero.dir.dot(v.normalized()) >= (-0.42 if hero.combo == 2 else 0.04)):
					amount = [22,24,36][hero.combo]
		if amount: damage_enemy(e,roundi(amount*power))

func damage_enemy(e: Dictionary, damage: int, parried := false):
	var boss: bool = e.kind == "boss"
	var counter: bool = parried or (e.punish and e.state == "recover")
	if boss:
		damage = roundi(damage*(1.22 if counter else 0.45))
	elif counter: damage = roundi(damage*1.15)
	if counter:
		counter_count += 1
		sound.play("parry" if parried else "counter")
	else: sound.play("hit")
	e.hp = maxi(0,e.hp - damage)
	e.flash = 1.0
	freeze = 0.062 if counter else 0.044
	shake = 4 if counter else 2
	burst(e.pos,"counter" if counter else "hit")
	if e.hp <= 0:
		kill_count += 1
		set_state(e,"dead",SHATTER_TIME if boss else 0.48)
		if boss:
			freeze = 0.13
			sound.play("shatter")
			burst(e.pos,"shatter")
		else:
			sound.play("death")
			burst(e.pos,"death")
	elif boss and e.phase == 1 and e.hp <= e.maxhp*0.5:
		e.phase = 2
		e.step = 0
		set_state(e,"phase",1.38)
		sound.play("phase")
		soundtrack()
		burst(e.pos,"phase",275)
		say("Вторая фаза  ·  Берегись второго удара",3)
	elif e.kind in ["guard","swift"] and e.state in ["idle","run"]:
		set_state(e,"stun",0.14)
		e.pos = (e.pos + hero.pos.direction_to(e.pos)*19).limit_length(RADIUS)

func burst(pos: Vector2, kind: String, radius: float = 0, dir := Vector2.ZERO):
	var life := 0.34
	if kind == "dash": life = 0.19
	if kind == "shatter": life = FINALE_TIME
	if kind == "parry": life = 0.46
	if kind == "phase" or kind == "death": life = 0.8
	fx.append({"pos":pos,"kind":kind,"life":life,"age":0.0,"radius":radius,"dir":dir})

# The windup facing, damage check and dash endpoint share one snapshot.
func winding(e: Dictionary, repeat: bool = false):
	e.repeat = repeat
	if not repeat: e.hit_hero = false
	e.punish = false
	e.lock = e.pos
	e.dir = e.pos.direction_to(hero.pos)
	if e.dir.is_zero_approx(): e.dir = Vector2.DOWN
	var length := 0.69
	e.arc = 1.20
	e.width = 44.0
	e.reach = 140.0
	e.move = "cut"
	match e.kind:
		"guard":
			length = 0.68
		"heavy":
			length = 1.04
			e.move = "ring"
			e.reach = 186.0
		"swift":
			length = 0.58
			e.move = "line"
			e.reach = 282.0
			e.width = 39.0
		"boss":
			var far: bool = e.pos.distance_to(hero.pos) > 165
			if repeat:
				e.move = "ring"
				length = 0.58
			else:
				e.move = "line" if far else ["cut","ring","cut","line"][e.step%4]
				if e.phase == 2 and e.step%2 == 0: e.move = "line" if far else "cut"
				length = 0.79 if e.phase == 1 else 0.44
			e.reach = {"ring":213.0,"cut":205.0,"line":360.0}[e.move]
			e.arc = 1.47
			e.width = 60.0
	danger_gap = 0.52
	set_state(e,"wind",length)
	sound.play("warn")

func in_zone(e: Dictionary, point: Vector2) -> bool:
	var v: Vector2 = point - e.lock
	match e.move:
		"ring": return v.length() <= e.reach
		"line": return v.dot(e.dir) >= -8 and v.dot(e.dir) <= e.reach and absf(v.cross(e.dir)) <= e.width
		_: return v.length() <= e.reach and (v.is_zero_approx() or v.normalized().dot(e.dir) >= cos(e.arc))

func resolve(e: Dictionary):
	set_state(e,"strike",0.235 if e.kind == "boss" else 0.26)
	sound.play("heavy" if e.kind in ["heavy","boss"] else "slash")
	if not in_zone(e,hero.pos): return
	if hero.z > 25 or hero.iframes > 0:
		if hero.state in ["jump","dash"]:
			evades += 1
			burst(hero.pos,"dodge")
			sound.play("counter")
			dash_cd = maxf(0,dash_cd - 0.28)
		return
	var damage: int = ROLES[e.kind][3]
	if hero.state == "block":
		if parry_time > 0:
			parry_time = 0
			damage_enemy(e,roundi(32*power),true)
			burst(hero.pos,"parry",0,hero.dir)
			freeze = maxf(0.105,freeze)
			shake = 5
			return
		damage = roundi(damage*(1.0-BLOCK_REDUCTION))
	else:
		e.hit_hero = true
	hero.hp = maxi(0,hero.hp - damage)
	hero.iframes = 0.64
	hero.z = 0
	hero.flash = 1.0
	attack_time = -1
	if hero.state == "block":
		sound.play("block")
		shake = 3
		freeze = 0.05
		burst(hero.pos,"block",0,hero.dir)
	else:
		set_state(hero,"stun",0.17)
		hero.pos = (hero.pos + e.lock.direction_to(hero.pos)*26).limit_length(RADIUS)
		sound.play("hurt")
		shake = 7
		freeze = 0.085
		burst(hero.pos,"hurt")
	if hero.hp <= 0:
		set_state(hero,"dead",0.6)
		finish("lost")

func approach(e: Dictionary, dt: float):
	var to_hero: Vector2 = hero.pos - e.pos
	var dist := to_hero.length()
	var role: Array = ROLES[e.kind]
	var speed: float = role[1]
	e.dir = to_hero.normalized() if dist > 1 else Vector2.DOWN
	var direction: Vector2 = e.dir
	var reach: float = role[2]
	var ready: bool = e.cool <= 0 and danger_gap <= 0
	if e.kind == "boss":
		if e.phase == 2: speed *= 1.23
		if e.step%4 == 3 or e.step%2 == 0: reach = 306
	if e.kind == "heavy":
		# Hold the centre while allies are alive. Alone, step out and pursue.
		if enemies.any(func(a): return a != e and a.hp > 0) and dist > 180:
			direction = e.pos.direction_to(Vector2.ZERO) if e.pos.length() > 40 else Vector2.ZERO
	elif e.kind == "swift" and dist > 110:
		direction = e.dir.rotated(e.side*(0.65 if ready else 1.25))
	if ready and dist <= reach:
		winding(e)
		return
	if dist < minf(reach,123) and not ready:
		direction = e.dir.rotated(e.side*1.92) if e.kind != "heavy" else Vector2.ZERO
		speed *= 0.48
	var next: String = "idle" if direction.is_zero_approx() else "run"
	if next != e.state: set_state(e,next)
	e.pos = (e.pos + direction*speed*dt).limit_length(RADIUS)

func move_enemy(e: Dictionary, dt: float):
	advance(e,dt)
	match e.state:
		"wind":
			if e.p >= 1:
				if e.phase == 2 and not e.repeat:
					set_state(e,"hold",0.54)
				else: resolve(e)
		"hold":
			if e.p >= 1: resolve(e)
		"strike":
			if e.move == "line":
				e.pos = (e.lock + e.dir * e.reach * 0.78 * ease(e.p,0.4)).limit_length(RADIUS)
			if e.p >= 1:
				if e.phase == 2 and not e.repeat:
					winding(e,true)
				else:
					# A counter requires avoiding or guarding every hit of the sequence.
					e.punish = not e.hit_hero
					e.side *= -1
					e.step += 1
					set_state(e,"recover",{"boss":1.11 if e.phase == 2 else 0.92,
						"guard":0.56,"swift":0.52,"heavy":0.88}[e.kind])
		"recover","phase","stun":
			if e.p >= 1:
				if e.state != "stun": e.cool = 0.19 if e.kind == "boss" else 0.42
				e.punish = false
				set_state(e,"idle")
		"run","idle": approach(e,dt)

func separate():
	# Keep the enemy planted while the player reads its windup.
	for e in enemies:
		if e.hp <= 0: continue
		if hero.state not in ["dash","jump","thrust"] and hero.hp > 0:
			var gap: Vector2 = hero.pos-e.pos
			var length := gap.length()
			var min_distance := 96.0 if e.kind == "boss" else (64.0 if e.kind == "heavy" else 48.0)
			if length < min_distance:
				var push := gap.normalized() if length > 0.01 else Vector2.DOWN
				hero.pos = (e.pos + push*min_distance).limit_length(RADIUS)
		if e.state not in ["run","idle"]: continue
		for a in enemies:
			if a == e or a.hp <= 0: continue
			var d: Vector2 = e.pos-a.pos
			if d.length() < 65:
				e.pos = (e.pos + d.normalized()*(65-d.length())*0.45).limit_length(RADIUS)

func simulate(dt: float):
	if mode != "play": return
	if freeze > 0:
		freeze -= dt
		return
	elapsed += dt
	notice -= dt
	shake = maxf(0,shake-dt*37)
	danger_gap -= dt
	for i in range(fx.size()-1,-1,-1):
		fx[i].age += dt
		if fx[i].age >= fx[i].life: fx.remove_at(i)
	if cleared > 0:
		cleared += dt
		for e in enemies: advance(e,dt)
		advance(hero,dt)
		if hero.p >= 1 and hero.duration > 0: set_state(hero,"idle")
		if cleared >= (FINALE_TIME if wave == 4 else 0.82):
			if wave == 4: finish("won")
			else:
				mode = "choice"
				choice_set = [["edge","wind","spring"],["stone","storm","edge"],["wind","edge","spring"]][wave-1]
				if choice_set[2] == "spring" and hero.hp + 12 >= hero.maxhp:
					choice_set[2] = "storm"
				reset_input()
				sound.music("pause")
				sound.play("select")
		return
	move_hero(dt)
	var alive := 0
	for e in enemies:
		if e.hp > 0:
			move_enemy(e,dt)
			if mode != "play": return
			if e.hp > 0: alive += 1
		else: advance(e,dt)
	parry_time = maxf(0,parry_time-dt)
	# Avoid an extra parry frame from rounding 0.20 - 12 * (1/60).
	if is_zero_approx(parry_time): parry_time = 0
	separate()
	if alive == 0:
		cleared = dt
		reset_input()
