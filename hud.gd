extends Node2D
## All pointer captures live here. A released finger only affects its own action.
const TEXT := preload("res://fonts/Jost_400Regular.ttf")
const BOLD := preload("res://fonts/Jost_700Bold.ttf")
const TITLE := preload("res://fonts/CormorantGaramond_700Bold.ttf")
const INK := Color("091221")
const CREAM := Color("fff1cb")
const GOLD := Color("f2c883")
const ICE := Color("84fbff")
const MIST := Color("e5e7ed")
const PERKS := {
	"edge":["Острие","+15% к силе ударов","attack"],
	"wind":["Попутный ветер","Время до рывка −20%","dash"],
	"storm":["Удар грома","+36 к радиусу приземления","jump"],
	"stone":["Стальная воля","+18 к запасу здоровья","stone"],
	"spring":["Живой родник","Ещё +36 здоровья","spring"]
}
const ACTIONS := {
	"attack":[Vector2(1160,590),72.0], "dash":[Vector2(1015,615),51.0],
	"jump":[Vector2(1170,440),51.0], "block":[Vector2(1018,470),51.0]
}
const KEYBINDS := {
	KEY_J:"attack", KEY_Z:"attack", KEY_K:"dash", KEY_SHIFT:"dash", KEY_X:"dash",
	KEY_SPACE:"jump", KEY_L:"jump", KEY_F:"block", KEY_C:"block"
}
var game
var extra := 0.0
var captures := {}
var keys := {}
var muted := false
var help := false
var touch_ui := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var pointer := Vector2(-2000,-2000)

func joystick() -> Vector2:
	return Vector2(133-extra,582)

func action_xy(name: String) -> Vector2:
	return ACTIONS[name][0]+Vector2(extra,0)

func release_inputs():
	captures.clear()
	keys.clear()
	help = false

func direction() -> Vector2:
	var k := Vector2(int(keys.has(KEY_D) or keys.has(KEY_RIGHT))-int(keys.has(KEY_A) or keys.has(KEY_LEFT)),
		int(keys.has(KEY_S) or keys.has(KEY_DOWN))-int(keys.has(KEY_W) or keys.has(KEY_UP)))
	if k.length_squared() > 0: return k.normalized()
	return game.stick

func handle(event: InputEvent):
	if event is InputEventScreenTouch:
		touch_ui = true
		pointer = Vector2(-2000,-2000)
		if event.canceled: release(event.index,true)
		elif event.pressed: press(event.index,to_local(event.position))
		else: release(event.index)
	elif event is InputEventScreenDrag:
		drag(event.index,to_local(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: press(-2,to_local(event.position))
		else: release(-2)
	elif event is InputEventMouseMotion:
		pointer = to_local(event.position)
		drag(-2,pointer)
	elif event is InputEventKey and not event.echo:
		var k: int = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			if k == KEY_M: mute()
			elif k == KEY_H: touch_ui = not touch_ui
			elif k == KEY_F1 and game.mode in ["title","pause"]: help = not help
			elif k in [KEY_ESCAPE,KEY_P]:
				if help: help = false
				else: game.pause_game()
			elif k == KEY_B and game.mode=="title" and not help: game.start_run(true)
			elif k == KEY_R and game.mode in ["won","lost","pause"]: game.start_run(game.practice)
			elif game.mode == "choice" and k in [KEY_1,KEY_2,KEY_3]: game.choose(k-KEY_1)
			elif k in [KEY_ENTER,KEY_KP_ENTER]:
				if help: help = false
				elif game.mode in ["title","lost","won"]: game.start_run(game.mode!="title" and game.practice)
				elif game.mode == "pause": game.pause_game()
			elif game.mode == "play":
				keys[k] = true
				if KEYBINDS.has(k): capture(-100-k,KEYBINDS[k])
		else:
			keys.erase(k)
			release(-100-k)

func mute():
	muted = not muted
	game.sound.set_muted(muted)
	game.sound.play("select")

func capture(id: int, what: String):
	if captures.has(id): return
	var first := not captures.values().has(what)
	captures[id] = what
	if first: game.button(what,true)

func press(id: int, p: Vector2):
	if p.distance_to(Vector2(1140+extra,48)) < 34:
		mute()
		return
	if help:
		help = false
		return
	match game.mode:
		"title","lost","won":
			if Rect2(452,469,376,94).has_point(p): game.start_run(game.mode!="title" and game.practice)
			elif game.mode=="title" and Rect2(378,570,255,75).has_point(p): game.start_run(true)
			elif game.mode=="title" and Rect2(647,570,255,75).has_point(p): help=true
			elif game.mode!="title" and Rect2(465,570,350,75).has_point(p): go_home()
		"choice":
			for i in 3:
				if Rect2(201+300*i,252,278,258).has_point(p): game.choose(i)
		"pause":
			if Rect2(450,268,380,81).has_point(p) or p.distance_to(Vector2(1218+extra,48)) < 40: game.pause_game()
			elif Rect2(450,355,380,70).has_point(p): game.start_run(game.practice)
			elif Rect2(450,433,380,68).has_point(p): help = true
			elif Rect2(450,513,380,68).has_point(p): go_home()
		"play":
			if p.distance_to(Vector2(1218+extra,48)) < 39:
				game.pause_game()
				return
			if not touch_ui and id == -2: return
			for key in ACTIONS:
				if p.distance_to(action_xy(key)) <= ACTIONS[key][1]+12:
					capture(id,key)
					return
			if p.distance_to(joystick()) < 150 and not captures.values().has("stick"):
				captures[id] = "stick"
				drag(id,p)

func go_home():
	game.reset_input()
	game.mode = "title"
	game.wave = 1
	game.fx.clear()
	game.enemies.clear()
	game.sound.music("title")
	game.hero = game.fighter("hero",Vector2(-306,235))
	game.hero.dir = Vector2(1,-0.3).normalized()

func drag(id: int, p: Vector2):
	if captures.get(id,"") == "stick":
		var v := (p-joystick())/59
		game.stick = v.limit_length(1.0) if v.length() > 0.13 else Vector2.ZERO

func release(id: int, canceled: bool = false):
	if not captures.has(id): return
	var which: String = captures[id]
	captures.erase(id)
	if which == "stick": game.stick = Vector2.ZERO
	elif not captures.values().has(which):
		if canceled and which == "attack": game.attack_time = -1
		game.button(which,false)

func label(s: String, x: float, y: float, size: int, color: Color = CREAM, font: Font = TEXT):
	var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var point := Vector2(roundf(x-width*0.5),roundf(y+size*0.32))
	if color != INK:
		draw_string(font,point+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(0.02,0.03,0.06,0.85))
	draw_string(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func diamond(x: float, y: float, r: float, c: Color):
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),c)

func plaque(x: float, y: float, w: float, h: float, color: Color, rim: Color):
	var p := PackedVector2Array()
	for a in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var corner := Vector2(x,y)+Vector2(a.x*w,a.y*h)*0.5
		var tx := Vector2(10*a.x,0)
		var ty := Vector2(0,10*a.y)
		p.append(corner-(ty if a.x*a.y > 0 else tx))
		p.append(corner-(tx if a.x*a.y > 0 else ty))
	draw_colored_polygon(p,color)
	p.append(p[0])
	draw_polyline(p,rim,1.6,true)

func star(p: Vector2, r: float, color: Color):
	var points := PackedVector2Array()
	for i in 8:
		var d := Vector2.from_angle(PI*i/4)
		points.append(p + d*r*(1.0 if i%2==0 else 0.26))
	draw_colored_polygon(points,color)

func header(s: String, y: float, size: int, side: float):
	side = maxf(side,TITLE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5+24)
	label(s,640,y,size,CREAM,TITLE)
	for i in [-1,1]:
		var p := Vector2(640+side*i,y)
		star(p,7,GOLD)
		draw_line(p+Vector2(11*i,0),p+Vector2(62*i,0),GOLD,1.0,true)
		diamond(p.x+62*i,y,2.5,GOLD)

func option(s: String, y: float, focus: bool = false):
	var hover := absf(pointer.x-640)<175 and absf(pointer.y-y)<32
	if focus:
		plaque(640,y,358,74,Color("161421f5"),GOLD)
		plaque(640,y,348,64,CREAM if hover else Color("f2d09a"),Color("fff4c9"))
		for i in [-1,1]: star(Vector2(640+i*145,y),8,Color("775130"))
		label(s,640,y,29,INK,BOLD)
	else:
		plaque(640,y,342,59,Color("2b3353f0" if hover else "0b1328dd"),GOLD if hover else Color("aa9476"))
		label(s,640,y,25,CREAM if hover else MIST)

func icon(name: String, point: Vector2, col: Color, scale_factor: float = 1.0):
	draw_set_transform(point,0,Vector2.ONE*scale_factor)
	match name:
		"attack":
			draw_colored_polygon(PackedVector2Array([Vector2(-15,5),Vector2(20,-30),Vector2(36,-36),Vector2(30,-20),Vector2(-5,15)]),col)
			draw_line(Vector2(-10,10),Vector2(28,-28),Color("5e98a4"),2,true)
			draw_line(Vector2(-23,2),Vector2(-2,23),col,6,true)
			draw_line(Vector2(-12,12),Vector2(-31,31),col,7,true)
			diamond(-31,31,5,col)
		"dash":
			for x in [-13,4]:
				draw_polyline(PackedVector2Array([Vector2(x,-17),Vector2(x+14,0),Vector2(x-5,17)]),col,6,true)
			for i in 3:
				draw_line(Vector2(-30+4*abs(i-1),-8+8*i),Vector2(-13,-8+8*i),col,2.7,true)
		"jump":
			for y in [-5,10]:
				draw_polyline(PackedVector2Array([Vector2(-20,y),Vector2(0,y-16),Vector2(20,y)]),col,5,true)
			draw_line(Vector2(0,2),Vector2(0,25),col,4,true)
		"block":
			var rim := PackedVector2Array([Vector2(0,-26),Vector2(22,-17),Vector2(19,6),
				Vector2(13,16),Vector2(0,26),Vector2(-13,16),Vector2(-19,6),Vector2(-22,-17),Vector2(0,-26)])
			draw_polyline(rim,col,4.5,true)
			star(Vector2(0,-2),13,col)
		"stone":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-22),Vector2(19,-14),Vector2(15,9),Vector2(0,24),Vector2(-15,9),Vector2(-19,-14)]),col)
			diamond(0,0,8,INK)
		"spring":
			draw_line(Vector2(0,-19),Vector2(0,19),col,9,true)
			draw_line(Vector2(-19,0),Vector2(19,0),col,9,true)
	draw_set_transform(Vector2.ZERO)

func circle_button(p: Vector2, r: float, active: bool, tint: Color):
	draw_circle(p,r+1,Color("050a2080"),true,-1,true)
	draw_circle(p,r,Color("295363ab") if active else Color("0b11266e"),true,-1,true)
	draw_circle(p,r,tint,false,1.55,true)
	draw_arc(p,r-4,PI*1.05,PI*1.78,35,Color(tint,0.55),1.0,true)

func controls():
	var j := joystick()
	circle_button(j,87,false,Color(GOLD,0.61))
	for i in 4:
		var d := Vector2.from_angle(i*PI/2)
		draw_colored_polygon(PackedVector2Array([j+76*d,j+62*d+9*d.orthogonal(),j+62*d-9*d.orthogonal()]),Color("daeff7bd"))
	var t: Vector2 = j + game.stick*57
	draw_circle(t,32,Color(CREAM,0.39),true,-1,true)
	draw_circle(t,32,Color(CREAM,0.8),false,1.8,true)
	for key in ACTIONS:
		var xy := action_xy(key)
		var r: float = ACTIONS[key][1]
		var active := captures.values().has(key)
		var cd: float = 0.0
		if key == "dash": cd = game.dash_cd/game.dash_max
		elif key == "jump": cd = game.jump_cd/game.MAX_JUMP
		var color := Color("fffbeb") if key == "attack" else Color("deffff")
		if key == "block" and active: color = ICE
		circle_button(xy,r,active,Color(GOLD,0.48 if cd>0 else 0.85))
		if cd > 0:
			draw_arc(xy,r-4,-PI/2,-PI/2+TAU*(1-cd),42,color,5,true)
			label("%.1f" % (game.dash_cd if key=="dash" else game.jump_cd),xy.x,xy.y,28,color,BOLD)
		else: icon(key,xy,color,1.23 if key=="attack" else 1)
		if key=="block" and game.parry_cd>0:
			draw_arc(xy,r-5,-PI/2,-PI/2+TAU*(1-game.parry_cd/game.PARRY_COOLDOWN),36,ICE,3,true)
		if key == "attack" and game.attack_time >= 0:
			draw_arc(xy,r+4,-PI/2,-PI/2+TAU*game.attack_time/game.CHARGE,40,ICE,6,true)

func droplet(center: Vector2, fill: float):
	var points := PackedVector2Array()
	points.append(center+Vector2(0,-23))
	for i in 21:
		var angle := lerpf(-0.50,PI+0.50,i/20.0)
		points.append(center+Vector2(0,4)+Vector2.from_angle(angle)*12.5)
	draw_colored_polygon(points,Color("12324c"))
	points.append(points[0])
	draw_polyline(points,Color("17344a"),5.6,true)
	draw_polyline(points,Color("fbdeb2"),2.1,true)
	if fill > 0.001:
		var size := 10.6*sqrt(fill)
		var pos := center+Vector2(0,14-size)
		draw_circle(pos,size,Color("18c4ba"),true,-1,true)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-size*0.91,-size*0.4),
			pos-Vector2(0,2.04*size),pos+Vector2(size*0.91,-size*0.4)]),Color("21cbbd"))
		draw_arc(pos,size*0.74,0.55,PI,20,ICE,2.2,true)
		draw_circle(pos-Vector2(size*0.4,size*0.34),size*0.23,Color("ccffed"))

func boss_meter(boss: Dictionary):
	label("СЛОМАННЫЙ КЛИНОК    %s" % ("I" if boss.phase==1 else "II"),640,21,25,CREAM,TITLE)
	var y := 51.0
	var left := Vector2(434,y)
	var right := Vector2(846,y)
	var bronze := Color("4c2723")
	draw_line(left,right,bronze,18)
	draw_line(left,right,GOLD,15)
	draw_line(left,right,INK,12)
	var extent: float = 412.0*clampf(float(boss.hp)/boss.maxhp,0,1)
	if extent > 0:
		draw_rect(Rect2(left.x,y-5,extent,10),Color("a5112f"))
		draw_rect(Rect2(left.x,y-5,extent,3),Color("dd2d41"))
		draw_rect(Rect2(left.x,y-5,extent,1),Color("f77959"))
	for side in [-1,1]:
		var edge := Vector2(640+side*206,y)
		var tip := edge+Vector2(side*37,0)
		var p := PackedVector2Array([tip,edge+Vector2(0,-12),edge+Vector2(0,12)])
		draw_colored_polygon(p,bronze)
		p.append(tip)
		draw_polyline(p,GOLD,1.8,true)
		diamond(edge.x+side*10,y,4,CREAM)
	diamond(640,y,14,GOLD)
	diamond(640,y,11,bronze)
	star(Vector2(640,y),6,CREAM)

func health():
	for i in 3:
		droplet(Vector2(51-extra+i*36,43),clampf(float(game.hero.hp)*3/game.hero.maxhp-i,0,1))
	if game.wave < 4:
		header("ВОЛНА    "+["I","II","III"][game.wave-1],37,30,99)
	else:
		boss_meter(game.enemies[0])
	var pause_pos := Vector2(1218+extra,48)
	circle_button(pause_pos,21,false,GOLD)
	for i in [-1,1]:
		draw_line(pause_pos+Vector2(5*i,-9),pause_pos+Vector2(5*i,9),CREAM,4,true)
	if not touch_ui: return
	controls()
	if game.wave == 4 and game.enemies[0].state == "recover":
		if game.enemies[0].punish:
			plaque(640,672,200,36,Color("091626cf"),Color(ICE,0.6))
			label("КОНТРАТАКА",640,671,20,ICE,BOLD)
	elif game.notice > 0 and game.cleared == 0:
		var w := TEXT.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+48
		plaque(640,675,w,43,Color("091626de"),Color(GOLD,0.53))
		label(game.message,640,674,22,CREAM)

func audio_icon():
	var c := Vector2(1140+extra,48)
	circle_button(c,21,false,Color(GOLD,0.78))
	draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-4),c+Vector2(-8,-4),c+Vector2(0,-11),c+Vector2(0,11),c+Vector2(-8,4),c+Vector2(-12,4)]),CREAM)
	if muted:
		for i in [1,-1]: draw_line(c+Vector2(4,5*i),c+Vector2(13,-5*i),CREAM,2,true)
	else:
		for i in [7,12]: draw_arc(c,i,-0.9,0.9,18,CREAM,2,true)

func cards():
	header("ВОЛНА   "+["I","II","III"][game.wave-1]+"   ПРОЙДЕНА",123,45,242)
	label("Выбери одно улучшение",640,183,25,MIST)
	var hp: int = game.hero.hp
	var hp_cap: int = game.hero.maxhp
	var heal := mini(12,hp_cap-hp)
	for i in 3:
		var x := 340+300*i
		var key: String = game.choice_set[i]
		var perk: Array = PERKS[key]
		var desc: String = perk[1]
		var enabled := true
		if key == "spring":
			var extra_hp := mini(36,hp_cap-hp-heal)
			enabled = extra_hp > 0
			desc = "Ещё +%d здоровья" % extra_hp if enabled else "Не даст прибавки"
		var hover := Rect2(x-139,252,278,258).has_point(pointer)
		var accent := GOLD if enabled else Color("9aa2b2")
		plaque(x,381,278,258,Color("192542f0" if hover else "0d1429ef"),accent)
		plaque(x,381,268,248,Color.TRANSPARENT,Color(accent,0.45 if hover else 0.17))
		circle_button(Vector2(x,321),42,false,accent)
		icon(perk[2],Vector2(x,321),CREAM if enabled else accent,0.83 if perk[2]=="attack" else 1.03)
		label(perk[0],x,397,31,CREAM if enabled else accent,TITLE)
		label(desc,x,438,19,MIST)
		if touch_ui: star(Vector2(x,481),7,accent)
		else: label(str(i+1),x,479,20,accent,BOLD)
	label("Здоровье    %d / %d" % [hp,hp_cap],640,567,25,ICE)
	label("Любой выбор восстановит %d здоровья" % heal if heal > 0 else "Здоровье полное",640,611,22,MIST)

func guide():
	plaque(640,358,908,570,Color("0c132af8"),GOLD)
	header("ШКОЛА КЛИНКА",132,41,184)
	var lines := [
		"Левый джойстик для движения, двойная стрелка вправо для рывка." if touch_ui else "WASD или стрелки для движения, K или Shift для рывка.",
		"Коснись меча для удара, удерживай для выпада." if touch_ui else "Нажимай J для серии ударов, удерживай для выпада.",
		"Стрелка вверх для прыжка с ударом." if touch_ui else "Пробел для прыжка с ударом при приземлении.",
		"Удерживай щит, чтобы снизить урон на 65%." if touch_ui else "Удерживай F или C, чтобы снизить урон на 65%.",
		"Золотой блик на клинке предупреждает об ударе.",
		"Блок в последние 0,2 с перед ударом парирует атаку.",
		"От тяжёлого удара уходи рывком или прыжком.",
		"Когда босс опустит меч, бей в ответ."
	]
	var icons := ["dash","attack","jump","block","stone","block","dash","attack"]
	for i in lines.size():
		var y := 190+i*47
		icon(icons[i],Vector2(264,y),GOLD,0.62)
		label(lines[i],673,y,23,MIST)
	label("Коснись экрана, чтобы вернуться" if touch_ui else "H  ·  Экранные кнопки      Esc  ·  Назад",640,580,22,GOLD)

func fade_panel(start: float, end: float, a: float, b: float):
	var c := Color("070c20")
	var points := PackedVector2Array([Vector2(-750,start),Vector2(2030,start),Vector2(2030,end),Vector2(-750,end)])
	draw_polygon(points,PackedColorArray([Color(c,a),Color(c,a),Color(c,b),Color(c,b)]))

func title_page():
	# Keep the duel visible through the open space between title and commands.
	fade_panel(-900,0,0.9,0.83)
	fade_panel(0,282,0.83,0)
	fade_panel(403,720,0,0.9)
	fade_panel(720,1620,0.9,1.0)
	var crest := Vector2(640,51)
	draw_circle(crest,20,Color("0e122a"),true,-1,true)
	draw_circle(crest,20,GOLD,false,1.6,true)
	draw_arc(crest,16,0.48,2.92,28,CREAM,1.4,true)
	star(crest+Vector2(12,-16),8,CREAM)
	for i in 9:
		var ray := Vector2.from_angle(PI*1.5 + i*TAU/9)
		draw_line(crest+ray*24,crest+ray*(32 if i==0 else 28),GOLD,1.4,true)
	header("ДЕВЯТЫЙ КРУГ",119,68,286)
	label("Три волны    ·    Один поединок",640,172,22,CREAM)
	option("Начать бой",516,true)
	for i in 2:
		var x := 505+270*i
		plaque(x,605,247,61,Color("0a162ee8"),Color(GOLD,.7))
		label(("Дуэль" if touch_ui else "Дуэль   ·   B") if i==0 else "Управление",x,605,24,CREAM)
	if not touch_ui:
		label("Enter  ·  Начать      WASD  ·  Движение      J  ·  Меч      F  ·  Блок      K  ·  Рывок      Пробел  ·  Прыжок",640,682,20,MIST)

func result_page():
	var won: bool = game.mode == "won"
	header("ПОБЕДА" if won else "ПОРАЖЕНИЕ",160,71,244)
	label("Сломанный Клинок повержен" if won else ("Сломанный Клинок" if game.wave==4 else "Волна %d" % game.wave),640,233,26,MIST)
	var values := [game.kill_count,game.evades,game.counter_count]
	for i in 3:
		var x := 405+235*i
		label(str(values[i]),x,326,52,GOLD,TITLE)
		label(["Побеждено","Уклонения","Контрудары"][i],x,385,23,MIST)
	option("Ещё раз",516,true)
	option("В меню",605)

func _draw():
	if game.mode == "play":
		fade_panel(-900,0,0.7,0.64)
		fade_panel(0,108,0.64,0)
		health()
	elif game.mode == "title" and not help:
		title_page()
	else:
		draw_rect(Rect2(-750,-1200,2780,3500),Color("070c20bf"))
		if help: guide()
		elif game.mode == "choice": cards()
		elif game.mode == "pause":
			header("ПАУЗА",165,63,135)
			option("Продолжить",308,true)
			option("Начать заново",390)
			option("Управление",467)
			option("В меню",547)
			if not touch_ui: label("Esc  ·  Продолжить       H  ·  Экранные кнопки       M  ·  Звук",640,667,20,MIST)
		else: result_page()
	audio_icon()
