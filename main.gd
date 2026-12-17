extends "res://combat.gd"

const Swords = preload("res://swords.gd")
const Audio = preload("res://audio.gd")
const Courtyard = preload("res://courtyard.gd")
const Hud = preload("res://hud.gd")
const MINT := Color("7ffff9")
const WARM := Color("ffde95")
var swords = Swords.new()
var offset := Vector2.ZERO
var background
var intro := []

func _ready():
	get_tree().quit_on_go_back = false
	background = Courtyard.new()
	background.z_index = -2
	add_child(background)
	sound = Audio.new()
	add_child(sound)
	controls = Hud.new()
	controls.game = self
	controls.z_index = 3
	add_child(controls)
	hero = fighter("hero",Vector2(-240,100))
	var rival := fighter("boss",Vector2(279,131))
	intro = [rival, hero]
	hero.dir = Vector2(1,-0.3).normalized()
	rival.dir = -hero.dir
	get_viewport().size_changed.connect(resize)
	resize()

func resize():
	position = (get_viewport_rect().size - Vector2(1280,720))*0.5
	controls.extra = clampf(position.x,0,195)
	controls.queue_redraw()

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if mode == "play": pause_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == "title": get_tree().quit()
		else: pause_game()

func _input(event: InputEvent):
	if controls: controls.handle(event)

func _physics_process(dt: float):
	if mode != "pause": time += dt
	if mode == "play":
		axis = controls.direction()
		simulate(dt)
		offset = Vector2(sin(time*446),cos(time*301))*shake
	else:
		offset = Vector2.ZERO
	background.position = offset * 0.5
	queue_redraw()
	controls.queue_redraw()

func screen(v: Vector2) -> Vector2:
	return CENTER + Vector2(v.x,v.y*FLAT) + offset

func ellipse(pos: Vector2, radius: float, color: Color, width: float = -1):
	if radius < 0.1: return
	draw_set_transform(pos,0,Vector2(1,FLAT))
	draw_circle(Vector2.ZERO,radius,color,width < 0,width,true)
	draw_set_transform(Vector2.ZERO)

func zone_points(e: Dictionary, k: float) -> PackedVector2Array:
	var vertices := PackedVector2Array()
	var dir: Vector2 = e.dir
	var distance: float = e.reach*k
	if e.move == "line":
		var w: Vector2 = dir.orthogonal()*e.width
		for v in [-8*dir-w,distance*dir-w,distance*dir+w,-8*dir+w]:
			vertices.append(screen(e.lock + v))
	else:
		if e.move != "ring": vertices.append(screen(e.lock))
		var extent: float = PI if e.move == "ring" else e.arc
		for i in 64:
			vertices.append(screen(e.lock+dir.rotated(lerpf(-extent,extent,i/63.0))*distance))
	return vertices

func telegraph(e: Dictionary):
	var progress: float = e.p
	var danger := Color("ff5944")
	if e.phase == 2 and not e.repeat:
		if e.state == "hold":
			progress = 0.62 + e.p*0.38
			danger = Color("ff66df") if e.p < 0.65 else Color("ff4937")
		else:
			progress *= 0.62
			danger = Color("ef71ff")
	if e.state == "strike": progress = 1
	var poly := zone_points(e,1.0)
	var strength: float = 1.0-e.p if e.state == "strike" else 1.0
	draw_colored_polygon(poly,Color(danger,0.15*strength))
	if progress > 0.005:
		draw_colored_polygon(zone_points(e,progress),Color(danger,0.21*strength))
	poly.append(poly[0])
	draw_polyline(poly,Color(danger,0.20*strength),7,true)
	draw_polyline(poly,Color(danger.lerp(Color.WHITE,0.48 if progress > 0.92 else 0.1),strength),2,true)
	if progress > 0.02 and progress < 1:
		var fill := zone_points(e,progress)
		fill.append(fill[0])
		draw_polyline(fill,Color(danger.lightened(0.6),0.72),1.4,true)

func show_fighter(f: Dictionary):
	if f.state == "dead" and f.p >= 1: return
	var feet := screen(f.pos)
	var is_hero: bool = f.kind == "hero"
	var boss: bool = f.kind == "boss"
	f.origin = feet
	draw_set_transform(feet)
	swords.paint(self,f,time)
	draw_set_transform(Vector2.ZERO)
	if mode == "title" or f.hp <= 0: return
	if not is_hero and not boss:
		var size := 65 if f.kind == "heavy" else 52
		var at := feet-Vector2(size*0.5,101 if f.kind == "heavy" else 89)
		draw_rect(Rect2(at-Vector2(2,2),Vector2(size+4,9)),Color("081122"))
		draw_rect(Rect2(at,Vector2(float(size)*f.hp/f.maxhp,5)),Color("ffc173") if f.kind=="heavy" else Color("ff7555"))
	if is_hero and f.state == "charge":
		draw_arc(feet-Vector2(0,96),11,-PI/2,TAU*f.p-PI/2,28,MINT,3,true)
	if f.state == "recover" and f.punish:
		var y: float = 136 if boss else 116
		var v := feet-Vector2(0,y+sin(time*13)*3)
		draw_polyline(PackedVector2Array([v-Vector2(10,7),v,v+Vector2(10,-7)]),MINT,4,true)

func weather():
	# Independent deterministic rain, with sparse ripples anchored to the stone.
	for i in 28:
		var t := fmod(time*1.12+i*0.037,1)
		var pos := screen(Vector2.from_angle(i*2.389+t*0.001)*(85+i*12.3))
		ellipse(pos,2.0+16*t,Color(0.64,0.86,1,(1-t)*0.34),1)
	for i in 145:
		var y := fmod(19.4*i+(392.0+i%9*32)*time,770.0)-25
		var x := fposmod(i*643.7-y*0.18-time*6,1800)-260
		var length := 6.0+i%8*2.0
		draw_line(Vector2(x,y),Vector2(x-0.18*length,y+length),Color(0.61,0.84,1,0.085+0.03*(i%4)),1.1,true)
	for i in 23:
		var t := fmod(time*0.39+i/23.0,1)
		var pos := Vector2((167 if i%2 else 1112)+sin(i*19+t*5)*42,480-(i%3)*115-125*t)
		draw_circle(pos,1.6,Color(1,0.64,0.27,sin(PI*t)*0.86))

func effect(a: Dictionary):
	var t: float = a.age/a.life
	var at := screen(a.pos)
	var ink := MINT
	var alpha := 1.0-t
	match a.kind:
		"dash":
			var d := Vector2(a.dir.x,a.dir.y*FLAT)
			draw_line(at-Vector2(0,43),at-Vector2(0,35)-d*52,Color(MINT,alpha*0.4),10*alpha+0.5,true)
			draw_line(at-Vector2(0,15),at-Vector2(0,14)-d*29,Color(MINT,alpha*0.75),3,true)
			return
		"phase","land","splash":
			if a.kind == "phase": ink = Color("f577ff")
			if a.kind == "splash": a.radius = 43
			ellipse(at,a.radius*sqrt(t),Color(ink,alpha*0.6),alpha*4+0.8)
			ellipse(at,a.radius*t,Color(Color.WHITE,alpha*0.48),1.6)
			if a.kind != "land": return
		"hurt": ink = Color("ff633a")
		"counter","hit","death": ink = WARM
		"dodge": ellipse(at,38+t*42,Color(MINT,alpha),2)
	if a.kind != "land": at.y -= 35
	for i in (20 if a.kind == "death" else 12):
		var dir := Vector2.from_angle(i*2.398)
		var v := dir*(35+i%5*11)*sqrt(t)
		var p := at + v + Vector2(0,38*t*t-18*t)
		draw_line(p,p+dir*(2+alpha*14),Color(ink,alpha),2.6*alpha+0.2,true)
	if t < 0.32: draw_circle(at,12*(1-t*3),Color(1,1,0.9,0.94))

func _draw():
	var group := intro.duplicate() if mode == "title" else enemies + [hero]
	group.sort_custom(func(a,b): return a.pos.y < b.pos.y)
	for f in group:
		if f.state == "dead": continue
		var feet := screen(f.pos)
		ellipse(feet,49 if f.kind == "boss" else 34,Color(0.015,0.03,0.065,0.46))
		if f.kind == "hero":
			ellipse(feet,34,Color(MINT,0.15))
			ellipse(feet,33,Color(MINT,0.86),1.9)
			if f.state == "jump": ellipse(screen(f.home),jump_range,Color(MINT,0.4),2.1)
		elif f.state in ["wind","hold","strike"]:
			telegraph(f)
		elif f.state == "recover" and f.punish:
			ellipse(feet,58*(1.0-f.p*0.3),Color(MINT,0.64),2.6)
	for a in fx:
		if a.kind in ["splash","dash"]: effect(a)
	for f in group: show_fighter(f)
	for a in fx:
		if a.kind not in ["splash","dash"]: effect(a)
	weather()
	if red > 0: draw_rect(Rect2(-280,-130,1840,980),Color(1,0.08,0.07,red*0.38))
