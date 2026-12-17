extends "res://combat.gd"

const Swords = preload("res://swords.gd")
const Audio = preload("res://audio.gd")
const Courtyard = preload("res://courtyard.gd")
const Hud = preload("res://hud.gd")
const MINT := Color("7ffff9")
const WARM := Color("ffde95")
var swords = Swords.new()
var dancer = preload("res://dancer.gd").new()
var clockwork = preload("res://clockwork.gd").new()
var offset := Vector2.ZERO
var background
var intro := []
var projection := FLAT
var duel_camera := false
var framing := Vector2.ZERO
var margin := Vector2.ZERO
var closing := false

func _ready():
	get_tree().quit_on_go_back = false
	get_tree().auto_accept_quit = false
	background = Courtyard.new()
	background.z_index = -2
	add_child(background)
	sound = Audio.new()
	add_child(sound)
	controls = Hud.new()
	controls.game = self
	controls.top_level = true
	controls.z_index = 3
	add_child(controls)
	hero = fighter("hero",Vector2(-306,235))
	var rival := fighter("boss",Vector2(321,274))
	intro = [rival, hero]
	hero.dir = Vector2(1,-0.3).normalized()
	rival.dir = -hero.dir
	get_viewport().size_changed.connect(resize)
	resize()

func resize():
	margin = (get_viewport_rect().size - Vector2(1280,720))*0.5
	controls.position = margin
	controls.extra = clampf(margin.x,0,195)
	controls.queue_redraw()
	frame_arena(0.0)

func frame_arena(dt: float):
	# The duel uses a lower viewing angle. All attacks are projected with
	# exactly the same matrix as the floor and the world-space foot points.
	var duel := wave == 4 and mode != "title"
	var zoom := 1.38 if duel else 1.20
	if duel != duel_camera:
		duel_camera = duel
		framing = Vector2.ZERO
		background.set_eclipse(duel)
	projection = 0.37 if duel else FLAT
	swords.projection = projection
	dancer.projection = projection
	clockwork.projection = projection
	background.scale = Vector2(1.0,1.0 if duel else FLAT/0.595)
	background.position = offset * 0.5 + Vector2(0,CENTER.y*(1.0-background.scale.y))
	if duel and not enemies.is_empty() and mode == "play":
		# Follow only when either fighter approaches a screen edge.
		var h: Vector2 = hero.pos
		var b: Vector2 = enemies[0].pos
		var left := minf(h.x,b.x)
		var right := maxf(h.x,b.x)
		var target := Vector2.ZERO
		target.x = minf(0,left+237.0) + maxf(0,right-237.0)
		# When the player backs into a corner, leave the near edge visible
		# beyond a thumb resting on a button, as long as both fighters fit.
		if h.x > 136 and left > -150:
			target.x = maxf(target.x,minf(h.x-136,left+295.0))
		elif h.x < -189 and right < 120:
			target.x = minf(target.x,maxf(h.x+189,right-295.0))
		target.y = minf(0,minf(h.y,b.y)-32) + maxf(0,maxf(h.y,b.y)-194)
		target *= Vector2(-zoom,-zoom*projection)
		target.y = clampf(target.y,-104.0,119.0)
		framing = framing.lerp(target,1.0-exp(-dt*7.0))
	var camera := Vector2(0,81 if duel else 20) + framing
	scale = Vector2.ONE*zoom
	position = margin - CENTER*(zoom-1.0)+camera

func _notification(what):
	if not is_node_ready(): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if mode == "play": pause_game()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or (what == NOTIFICATION_WM_GO_BACK_REQUEST and mode == "title"):
		exit_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		pause_game()

func exit_game():
	if closing: return
	closing = true
	set_process_input(false)
	set_physics_process(false)
	sound.set_muted(true)
	# Give the mixer time to release its Ogg decoders before closing the tree.
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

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
	frame_arena(dt)
	queue_redraw()
	controls.queue_redraw()

func screen(v: Vector2) -> Vector2:
	return CENTER + Vector2(v.x,v.y*projection) + offset

func ellipse(pos: Vector2, radius: float, color: Color, width: float = -1):
	if radius < 0.1: return
	draw_set_transform(pos,0,Vector2(1,projection))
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
		# The full circle must not duplicate its first vertex for the fill.
		var intervals := 64.0 if e.move == "ring" else 63.0
		for i in 64:
			vertices.append(screen(e.lock+dir.rotated(lerpf(-extent,extent,i/intervals))*distance))
	return vertices

func telegraph(e: Dictionary):
	var progress: float = e.p
	var danger := Color("e0371f")
	if e.phase == 2 and not e.repeat:
		if e.state == "hold":
			progress = 0.62 + e.p*0.38
			danger = Color("ce5526") if e.p < 0.65 else Color("ff4937")
		else:
			progress *= 0.62
			danger = Color("ca531b")
	if e.state == "strike": progress = 1
	var poly := zone_points(e,1.0)
	var strength: float = 1.0-e.p if e.state == "strike" else 1.0
	draw_colored_polygon(poly,Color(danger,0.12*strength))
	if progress > 0.005:
		draw_colored_polygon(zone_points(e,progress),Color(danger,0.14*strength))
	poly.append(poly[0])
	var launching: bool = e.kind=="boss" and e.phase==2 and (e.state=="strike" or (e.state=="hold" and e.p>0.69) or (e.repeat and e.p>0.71))
	if launching:
		draw_polyline(poly,Color(Color("7d0921"),0.99*strength),8.0,true)
		draw_polyline(poly,Color(Color("ff2935"),strength),5.4,true)
		danger = Color("fffacc")
	else:
		draw_polyline(poly,Color(Color("8a1710"),0.76*strength),5.4,true)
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
	if boss:
		clockwork.fan(self,f,time,screen(f.lock))
		dancer.paint(self,f,time)
	else:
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
		draw_arc(feet-Vector2(0,128),11,-PI/2,TAU*f.p-PI/2,28,MINT,3,true)
	if f.state == "recover" and f.punish:
		var y: float = 232 if boss else 116
		var v := feet-Vector2(0,y+sin(time*13)*3)
		var indicator := PackedVector2Array([v-Vector2(11,7),v,v+Vector2(11,-7)])
		draw_polyline(indicator,Color("164857"),9,true)
		draw_polyline(indicator,MINT,4,true)

func wind():
	# Small sunlit flecks cross the scene. Never obscure a telegraph.
	for i in 35:
		var x := fposmod(174.77*i+time*(22+i%8*7),1800)-260
		var y := fposmod(293*i+cos(time*1.2+i*4)*13-time*(18+i%8),730)-5
		var v := Vector2(x,y)
		var phase := sin(4*time+i)
		var d := Vector2(1.4+2*phase,1)
		draw_line(v-d,v+d,Color(1,0.84,0.43,0.70),1.5,true)

func cast_shadow(f: Dictionary):
	var v := screen(f.pos)
	var boss: bool = f.kind == "boss"
	var length := 92 if boss else 58
	var shade := Color("48324b52")
	var d := Vector2(0.82,0.45) if wave == 4 else Vector2(-1,0.48)
	var w := Vector2(0,17 if boss else 10)
	var tip := v+d*length
	draw_colored_polygon(PackedVector2Array([v-w,v+d*15-w*1.5,tip-w,tip+d*5+w*0.5,v+w]),shade)
	ellipse(v,45 if boss else 30,Color("3425435c"))
	if f.kind == "hero" and f.state in ["dash","thrust"] and f.age < 0.22:
		var axis := Vector2(f.dir.x,f.dir.y*projection)
		for i in 3:
			var start := v-axis*(i+1)*36-Vector2(0,38)
			var ink := Color(0.06,0.59,0.68,0.41-0.10*i)
			draw_line(start-axis*34,start+axis*9,ink,20,true)
			draw_circle(start+axis*7-Vector2(0,15),8,ink)
			draw_line(start,start+Vector2(0,23)-axis*27,ink,8,true)

func effect(a: Dictionary):
	var t: float = a.age/a.life
	var at := screen(a.pos)
	var ink := MINT
	var alpha := 1.0-t
	match a.kind:
		"dash":
			var d := Vector2(a.dir.x,a.dir.y*projection)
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

func foot_warning() -> bool:
	# A fingertip can physically hide part of the floor. Mark the hero's
	# actual contact point as well, using the same test as combat.gd.
	if mode != "play" or hero.z > 25 or hero.iframes > 0: return false
	for e in enemies:
		if e.state in ["wind","hold"] and in_zone(e,hero.pos): return true
	return false

func _draw():
	var group := intro.duplicate() if mode == "title" else enemies + [hero]
	group.sort_custom(func(a,b): return a.pos.y < b.pos.y)
	for f in group:
		if f.state == "dead": continue
		var feet := screen(f.pos)
		cast_shadow(f)
		if f.kind == "hero":
			if foot_warning():
				ellipse(feet,33,Color("690926"),7.3)
				ellipse(feet,33,Color("ff283e"),5.0)
				ellipse(feet,33,Color("fff9c4"),1.8)
			else:
				ellipse(feet,34,Color("0a728597"),4.6)
				ellipse(feet,33,Color(MINT,0.86),1.9)
			if f.state == "jump": ellipse(screen(f.home),jump_range,Color(MINT,0.4),2.1)
		elif f.state in ["wind","hold","strike"]:
			telegraph(f)
		elif f.state == "recover" and f.punish:
			ellipse(feet,58*(1.0-f.p*0.3),Color("084f5f"),5.2)
			ellipse(feet,58*(1.0-f.p*0.3),MINT,2.6)
	for a in fx:
		if a.kind in ["splash","dash"]: effect(a)
	for f in group:
		if f.kind != "hero": show_fighter(f)
	show_fighter(hero)
	for a in fx:
		if a.kind not in ["splash","dash"]: effect(a)
	wind()
	if red > 0: draw_rect(Rect2(-280,-130,1840,980),Color(1,0.08,0.07,red*0.38))
