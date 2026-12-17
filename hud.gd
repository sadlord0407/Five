extends Node2D
## All pointer captures live here. A released finger only affects its own action.
const TEXT := preload("res://fonts/Jost_400Regular.ttf")
const BOLD := preload("res://fonts/Jost_700Bold.ttf")
const TITLE := preload("res://fonts/CormorantGaramond_700Bold.ttf")
const INK := Color("091221")
const CREAM := Color("fff1cb")
const GOLD := Color("ebba71")
const ICE := Color("84fbff")
const MIST := Color("c8dde4")
const PERKS := {
	"edge":["Острие","+15% к силе ударов","attack"],
	"wind":["Попутный ветер","Время до рывка −20%","dash"],
	"storm":["Удар грома","+36 к радиусу приземления","jump"],
	"stone":["Стальная воля","+18 к запасу здоровья","stone"],
	"spring":["Живой родник","Ещё +36 здоровья","spring"]
}
const ACTIONS := {"attack":[Vector2(1160,590),72.0],"dash":[Vector2(1015,615),51.0],"jump":[Vector2(1170,440),51.0]}
const KEYBINDS := {KEY_J:"attack",KEY_Z:"attack",KEY_K:"dash",KEY_SHIFT:"dash",KEY_X:"dash",KEY_SPACE:"jump",KEY_L:"jump"}
var game
var extra := 0.0
var captures := {}
var keys := {}
var muted := false
var help := false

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
		if event.canceled: release(event.index,true)
		elif event.pressed: press(event.index,to_local(event.position))
		else: release(event.index)
	elif event is InputEventScreenDrag:
		drag(event.index,to_local(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: press(-2,to_local(event.position))
		else: release(-2)
	elif event is InputEventMouseMotion:
		drag(-2,to_local(event.position))
	elif event is InputEventKey and not event.echo:
		var k: int = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			if k == KEY_M: mute()
			elif k in [KEY_ESCAPE,KEY_P]:
				if help: help = false
				else: game.pause_game()
			elif k == KEY_R and game.mode in ["won","lost","pause"]: game.begin()
			elif game.mode == "choice" and k in [KEY_1,KEY_2,KEY_3]: game.choose(k-KEY_1)
			elif k in [KEY_ENTER,KEY_KP_ENTER]:
				if help: help = false
				elif game.mode in ["title","lost","won"]: game.begin()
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
			if Rect2(452,469,376,94).has_point(p): game.begin()
			elif Rect2(465,570,350,75).has_point(p):
				if game.mode == "title": help = true
				else: go_home()
		"choice":
			for i in 3:
				if Rect2(201+300*i,252,278,258).has_point(p): game.choose(i)
		"pause":
			if Rect2(450,268,380,81).has_point(p) or p.distance_to(Vector2(1218+extra,48)) < 40: game.pause_game()
			elif Rect2(450,355,380,70).has_point(p): game.begin()
			elif Rect2(450,433,380,68).has_point(p): help = true
			elif Rect2(450,513,380,68).has_point(p): go_home()
		"play":
			if p.distance_to(Vector2(1218+extra,48)) < 39:
				game.pause_game()
				return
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
	game.fx.clear()
	game.red = 0
	game.sound.music("title")
	game.hero = game.fighter("hero",Vector2(-306,235))
	game.hero.dir = Vector2(1,-0.3).normalized()
	game.intro[1] = game.hero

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

func header(s: String, y: float, size: int, side: float):
	side = maxf(side,TITLE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5+22)
	label(s,640,y,size,CREAM,TITLE)
	for i in [-1,1]:
		diamond(640+side*i,y,4,GOLD)
		draw_line(Vector2(640+side*i,y),Vector2(640+(side+40)*i,y),GOLD,1.5)

func option(s: String, y: float, focus: bool = false):
	if focus:
		plaque(640,y,356,78,Color("112735"),GOLD)
		plaque(640,y,344,66,Color("194457"),Color("b39163"))
		for i in [-1,1]: diamond(640+i*145,y,4,GOLD)
	else: plaque(640,y,342,61,Color("09192cdd"),Color("6e8899"))
	label(s,640,y,28 if focus else 24,CREAM if focus else MIST,BOLD if focus else TEXT)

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
		"stone":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-22),Vector2(19,-14),Vector2(15,9),Vector2(0,24),Vector2(-15,9),Vector2(-19,-14)]),col)
			diamond(0,0,8,INK)
		"spring":
			draw_line(Vector2(0,-19),Vector2(0,19),col,9,true)
			draw_line(Vector2(-19,0),Vector2(19,0),col,9,true)
	draw_set_transform(Vector2.ZERO)

func warning_contours() -> Array:
	# Map the visible attack boundaries into the fixed HUD once per frame.
	var edges := []
	var view := global_transform.affine_inverse() * (game as Node2D).global_transform
	for e in game.enemies:
		if e.state not in ["wind","hold","strike"]: continue
		var poly: PackedVector2Array = view * game.zone_points(e,1.0)
		poly.append(poly[0])
		edges.append(poly)
	return edges

func overlaps_warning(center: Vector2, radius: float, edges: Array) -> bool:
	var limit := (radius+12.0)*(radius+12.0)
	for e in edges:
		for i in range(1,e.size()):
			var v := Geometry2D.get_closest_point_to_segment(center,e[i-1],e[i])
			if v.distance_squared_to(center) <= limit: return true
	return false

func circle_button(p: Vector2, r: float, active: bool, tint: Color, through := false):
	if through:
		# Keep the finger target and cooldown at the original position.
		# Only the paint fades, to expose the red and white boundary.
		draw_circle(p,r,Color("14304731" if active else "0b25341c"),true,-1,true)
		draw_circle(p,r,Color(tint,0.51),false,1.65,true)
		return
	draw_circle(p,r+3,Color("0e102956"),true,-1,true)
	draw_circle(p,r,Color("217283cb") if active else Color("16354869"),true,-1,true)
	draw_circle(p,r,tint,false,2,true)
	draw_arc(p,r-5,PI*1.09,PI*1.75,35,Color(tint,0.53),1.5,true)

func controls():
	var j := joystick()
	var edges := warning_contours()
	circle_button(j,87,false,Color("c7dfedad"),overlaps_warning(j,87,edges))
	for i in 4:
		var d := Vector2.from_angle(i*PI/2)
		draw_colored_polygon(PackedVector2Array([j+76*d,j+62*d+9*d.orthogonal(),j+62*d-9*d.orthogonal()]),Color("daeff7bd"))
	var t: Vector2 = j + game.stick*57
	draw_circle(t,32,Color("c0e8ff77"),true,-1,true)
	draw_circle(t,32,Color("edfffccc"),false,1.8,true)
	for key in ACTIONS:
		var xy := action_xy(key)
		var r: float = ACTIONS[key][1]
		var active := captures.values().has(key)
		var cd: float = {"dash":game.dash_cd/game.dash_max,"jump":game.jump_cd/game.MAX_JUMP,"attack":0.0}[key]
		var color := Color("fffbeb") if key == "attack" else Color("deffff")
		var through := overlaps_warning(xy,r,edges)
		circle_button(xy,r,active,Color(color,0.46 if cd > 0 else 0.85),through)
		if through: color.a = 0.73
		if cd > 0:
			draw_arc(xy,r-4,-PI/2,-PI/2+TAU*(1-cd),42,color,5,true)
			label("%.1f" % (game.dash_cd if key=="dash" else game.jump_cd),xy.x,xy.y,28,color,BOLD)
		else: icon(key,xy,color,1.23 if key=="attack" else 1)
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

func health():
	for i in 3:
		droplet(Vector2(52-extra+i*38,46),clampf(float(game.hero.hp)*3/game.hero.maxhp-i,0,1))
	label("%d / %d" % [game.hero.hp,game.hero.maxhp],204-extra,45,20,Color.WHITE,BOLD)
	if game.wave < 4:
		header("ВОЛНА  0%d" % game.wave,43,33,110)
	else:
		var boss: Dictionary = game.enemies[0]
		label("СЛОМАННЫЙ КЛИНОК   %s" % ("I" if boss.phase == 1 else "II"),640,23,25,CREAM,TITLE)
		var edge := Color("713429")
		for w in [20,16,12]:
			var color: Color = {20:edge,16:GOLD,12:INK}[w]
			draw_line(Vector2(464,53),Vector2(816,53),color,w)
		var amount: float = float(boss.hp)/boss.maxhp
		if amount > 0:
			draw_rect(Rect2(465,48,350*amount,10),Color("c71f35"))
			draw_rect(Rect2(465,48,350*amount,3),Color("fe7655"))
		for side in [1,-1]:
			var tip := Vector2(640+side*219,53)
			var end := Vector2(640+side*173,53)
			var decoration := PackedVector2Array([tip,end+Vector2(0,-13),end+Vector2(0,13)])
			draw_colored_polygon(decoration,edge)
			decoration.append(tip)
			draw_polyline(decoration,Color("ffcc66"),2,true)
			diamond(end.x+side*10,53,5,CREAM)
		draw_circle(Vector2(640,53),11,edge)
		draw_circle(Vector2(640,53),9,GOLD,false,2.5,true)
		diamond(640,53,5,CREAM)
		if boss.punish and boss.state == "recover":
			plaque(640,671,203,37,Color("103142e5"),ICE)
			label("КОНТРАТАКА",640,670,20,ICE,BOLD)
	if game.notice > 0 and game.cleared == 0 and not (game.wave==4 and game.enemies[0].state=="recover"):
		var w := TEXT.get_string_size(game.message,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+58
		plaque(640,678,w,47,Color("07152fe8"),Color("537288"))
		label(game.message,640,677,22,MIST)

func audio_icon():
	var c := Vector2(1140+extra,48)
	circle_button(c,25,false,Color("cedfe5ad"))
	draw_colored_polygon(PackedVector2Array([c+Vector2(-13,-4),c+Vector2(-8,-4),c+Vector2(0,-12),c+Vector2(0,12),c+Vector2(-8,4),c+Vector2(-13,4)]),MIST)
	if muted:
		for i in [1,-1]: draw_line(c+Vector2(4,5*i),c+Vector2(14,-5*i),MIST,2,true)
	else:
		for i in [7,12]: draw_arc(c,i,-0.9,0.9,18,MIST,2,true)

func cards():
	header("ВОЛНА  0%d  ПРОЙДЕНА" % game.wave,138,46,240)
	label("Выбери одно улучшение",640,201,26,MIST)
	for i in 3:
		var x := 340+300*i
		var perk: Array = PERKS[game.choice_set[i]]
		plaque(x,381,278,258,Color("0d1f35f7"),GOLD)
		circle_button(Vector2(x,321),44,false,Color("9edbdc"))
		icon(perk[2],Vector2(x,321),ICE,0.85 if perk[2]=="attack" else 1.05)
		label(perk[0],x,399,31,CREAM,TITLE)
		label(perk[1],x,442,19,MIST)
		diamond(x,482,5,GOLD)
	label("Любой выбор восстанавливает 12 здоровья",640,571,24,ICE)

func guide():
	plaque(640,357,838,552,Color("081a2bf6"),GOLD)
	header("ШКОЛА КЛИНКА",140,41,181)
	for i in 5:
		var at := Vector2(309,224+i*72)
		var icons := ["dash","attack","jump","stone","spring"]
		icon(icons[i],at,ICE,0.73)
		var lines := ["Джойстик или WASD для движения. Рывок — K.",
			"Меч или J для серии. Удержание — выпад.",
			"Прыжок или пробел. Удар при приземлении.",
			"Уходи из красной зоны до её заполнения.",
			"Бирюзовая метка даёт бонус к урону."]
		label(lines[i],669,at.y,26,MIST)
	label("Коснись экрана, чтобы вернуться",640,582,23,GOLD)

func _draw():
	# The two upper buttons and attack controls move toward the edges on wide devices.
	var black := Color("030d1f")
	var upper := Color(black,0.63)
	var lower := Color(black,0.0)
	draw_polygon(PackedVector2Array([Vector2(-700,0),Vector2(2000,0),Vector2(2000,95),Vector2(-700,95)]),
		PackedColorArray([upper,upper,lower,lower]))
	if game.mode == "play":
		health()
		controls()
		var pos := Vector2(1218+extra,48)
		circle_button(pos,25,false,Color("cedfe5ad"))
		for i in [-1,1]: draw_line(pos+Vector2(5*i,-10),pos+Vector2(5*i,10),MIST,5,true)
	else:
		var is_title: bool = game.mode == "title"
		draw_rect(Rect2(-750,-1200,2780,3500),Color(black,0.41 if is_title else 0.75))
		if help: guide()
		elif is_title:
			for i in 9:
				var d := Vector2.from_angle(-PI/2+TAU*i/9)
				diamond(640+d.x*41,98+d.y*41,5 if i==0 else 3,GOLD)
			draw_circle(Vector2(640,98),33,Color("142b42de"),true,-1,true)
			draw_circle(Vector2(640,98),33,GOLD,false,1.6,true)
			icon("attack",Vector2(640,98),CREAM,0.6)
			header("ДЕВЯТЫЙ КРУГ",210,84,344)
			label("Три волны   ·   Один поединок",640,277,27,MIST)
			option("Начать бой",516,true)
			option("Управление",605)
		elif game.mode == "choice": cards()
		elif game.mode == "pause":
			header("ПАУЗА",168,65,135)
			option("Продолжить",308,true)
			option("Начать заново",390)
			option("Управление",467)
			option("В меню",547)
		else:
			var won: bool = game.mode == "won"
			header("ПОБЕДА" if won else "ПОРАЖЕНИЕ",184,78,265)
			label("Сломанный Клинок повержен" if won else ("Сломанный Клинок" if game.wave==4 else "Волна 0%d" % game.wave),640,260,29,MIST)
			for i in 3:
				var x := 405+235*i
				var values := [game.kill_count,game.evades,game.counter_count]
				label(str(values[i]),x,342,53,ICE,TITLE)
				label(["Побеждено","Уклонения","Контрудары"][i],x,397,23,MIST)
			option("Ещё раз",516,true)
			option("В меню",605)
	audio_icon()
