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

# Menu transitions are cosmetic. Hit targets stay active in their final
# position from the first frame.
const NIGHT := Color("101328")
const HONEY := Color("b67b40")
const PEARL := Color("ffffec")
const AZURE := Color("54dff3")
const ROMAN := ["I","II","III"]
var page := ""
var age := 0.0
var clock := 0.0
var blade_lag := 1.0
var health_lag := 1.0
var pulse := {}

# Render the detailed metalwork once. One small transparent texture supplies
# every static touch target, independent of device aspect ratio and DPI.
const ATLAS := {
	"stick": Rect2(0,0,184,184), "attack": Rect2(186,0,164,164),
	"dash": Rect2(352,0,116,116), "jump": Rect2(470,0,116,116),
	"block": Rect2(352,118,116,116), "knob": Rect2(470,118,64,64),
	"filled": Rect2(534,118,50,50), "empty": Rect2(586,118,50,50),
	"volume": Rect2(474,184,50,50), "mute": Rect2(528,184,50,50),
	"pause": Rect2(582,184,50,50), "boss": Rect2(0,236,500,64)
}
var baking := false
var cache: SubViewport

func _ready():
	if baking:
		set_process(false)
		return
	if DisplayServer.get_name()=="headless": return
	cache=SubViewport.new()
	cache.size=Vector2i(1280,608)
	cache.transparent_bg=true
	cache.disable_3d=true
	cache.gui_disable_input=true
	cache.render_target_update_mode=SubViewport.UPDATE_ONCE
	var paint = get_script().new()
	paint.baking=true
	paint.scale=Vector2.ONE*2
	cache.add_child(paint)
	add_child(cache)

func _notification(what):
	# Android can recreate its graphics context after a long background pause.
	if what==NOTIFICATION_APPLICATION_RESUMED and is_instance_valid(cache):
		cache.render_target_update_mode=SubViewport.UPDATE_ONCE

func paint_atlas():
	for item in ATLAS:
		var p:Vector2 = ATLAS[item].get_center()
		match item:
			"stick": draw_stick(p)
			"knob": draw_knob(p)
			"filled": droplet(p,1.0,1.0)
			"empty": droplet(p,0.0,0.0)
			"pause","volume","mute": draw_quick(p,item)
			"boss": meter_frame(p)
			_:
				dial(p,ACTIONS[item][1]-6,item=="attack")
				icon(item,p,1.16 if item=="attack" else 0.92)

func stamp(key:String,center:Vector2,factor:=1.0,opacity:=1.0):
	if not cache:return
	var r:Rect2 = ATLAS[key]
	var extent:=r.size*factor
	draw_texture_rect_region(cache.get_texture(),Rect2(center-extent*.5,extent),
		Rect2(r.position*2,r.size*2),Color(1,1,1,opacity))


func _process(dt:float):
	clock += dt
	var next_page: String = "guide" if help else game.mode
	if next_page != page:
		page = next_page
		age = 0.0
		pulse.clear()
		blade_lag = 1.0
		health_lag = 1.0
	age += dt
	if page == "play":
		var vitality: float = float(game.hero.hp)/game.hero.maxhp
		if age <= dt: health_lag = vitality
		health_lag = maxf(vitality,health_lag-dt*0.4)
		if game.wave==4:
			var boss: Dictionary = game.enemies[0]
			var ratio: float = float(boss.hp)/boss.maxhp
			if age <= dt: blade_lag = ratio
			blade_lag = maxf(ratio,blade_lag-dt*0.21)
		for key in ACTIONS:
			var goal := 1.0 if captures.values().has(key) else 0.0
			pulse[key] = move_toward(pulse.get(key,0.0),goal,dt*(18 if goal>0 else 7))
	self_modulate.a = 1.0 if page == "play" else lerpf(0.91,1.0,smoothstep(0,0.18,age))
	if page == "play" and game.wave == 4 and game.cleared>0:
		self_modulate.a=1.0-smoothstep(0,0.28,game.cleared)
	queue_redraw()

func label(s:String, x:float, y:float, size:int, color:=CREAM, font:Font=TEXT):
	var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var point := Vector2(roundf(x-width*0.5),roundf(y+size*0.32))
	if color != INK:
		if size>=30 or font==TITLE:
			draw_string_outline(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,2,Color(INK,0.62*color.a))
		draw_string(font,point+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(INK,0.85*color.a))
	draw_string(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func poly(coords:PackedFloat32Array, color:Color):
	var pts := PackedVector2Array()
	for i in range(0,coords.size(),2): pts.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(pts,color)

func star(p: Vector2, r:float, c:Color):
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(p + Vector2.from_angle(PI*i/4)*r*(1.0 if i%2==0 else 0.24))
	draw_colored_polygon(pts,c)

func jewel(p: Vector2, r:float, c:Color):
	var u:=Vector2.UP*r
	var v:=Vector2.RIGHT*r*0.8
	draw_polygon(PackedVector2Array([p+u,p+v,p-u,p-v]),PackedColorArray([PEARL,c,c.darkened(0.7),c]))
	draw_polyline(PackedVector2Array([p+u,p+v,p-u,p-v,p+u]),CREAM,1.1,true)

func fade_panel(start:float,end:float,a:float,b:float):
	var c := Color("070c20")
	var p := PackedVector2Array([Vector2(-750,start),Vector2(2030,start),Vector2(2030,end),Vector2(-750,end)])
	draw_polygon(p,PackedColorArray([Color(c,a),Color(c,a),Color(c,b),Color(c,b)]))

# A beam narrows to a point in the direction of the signed width.
func beam(x:float,y:float,w:float,h:float,c:Color):
	draw_polygon(PackedVector2Array([Vector2(x,y-h),Vector2(x+w,y),Vector2(x,y+h)]),
			PackedColorArray([c,Color(c,0.0),c]))

func header(s:String, y:float, size:int):
	var half := TITLE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5+20
	for i in [-1,1]:
		var x: float = 640+half*i
		beam(x+i*5,y,100*i,1.3,GOLD)
		jewel(Vector2(x,y),5,GOLD)
		star(Vector2(x+18*i,y),4.0+sin(clock*2.1),PEARL)
	label(s,640,y,size,CREAM,TITLE)

func sigil(point:Vector2, r:float):
	# The nine drifting hour hands echo the dancer's halo.
	draw_circle(point,r,Color("13132a"),true,-1,true)
	draw_circle(point,r,GOLD,false,1.5,true)
	draw_arc(point,r-3,0.4,3.1,32,CREAM,1.2,true)
	for i in 9:
		var ray := Vector2.from_angle(i*TAU/9-PI/2+0.10*sin(clock*0.5))
		draw_line(point+ray*(r+3),point+ray*(r+8),GOLD,1.4,true)
		jewel(point+ray*(r+11),2.2,GOLD)
	var glint := point+Vector2.from_angle(-0.8+0.22*sin(clock))*r
	star(glint,8+2*sin(clock*2),PEARL)
	star(point,5,Color(GOLD,0.86))

func option(s:String,y:float,focus:=false,x:=640.0,w:=346.0):
	var hover := absf(pointer.x-x)<w*.5 and absf(pointer.y-y)<33
	var h := 32.0 if focus else 27.0
	var u := w*.5
	var light := Color("fff3cc") if focus else Color("233459ef" if hover else "17203bdf")
	var dark := Color("e2af65" if focus else "0b1024ed")
	if focus and hover: dark=Color("ffda8b")
	var pts := PackedVector2Array([
		Vector2(-u,0),Vector2(-u+22,-h),Vector2(u-22,-h),
		Vector2(u,0),Vector2(u-22,h),Vector2(-u+22,h)])
	var colors := PackedColorArray()
	for p in pts: colors.append(light.lerp(dark,(p.y+h)/(h*2)))
	draw_set_transform(Vector2(x,y))
	draw_polygon(pts,colors)
	pts.append(pts[0])
	draw_polyline(pts,NIGHT,5,true)
	draw_polyline(pts,CREAM if focus or hover else Color(GOLD,0.77),1.4,true)
	if focus:
		draw_set_transform(Vector2(x,y),0,Vector2(0.97,0.86))
		draw_polyline(pts,HONEY,1.0,true)
		draw_set_transform(Vector2(x,y))
		for sign_x in [-1,1]:
			var tip := Vector2(u*sign_x,0)
			beam(tip.x,0,sign_x*80,1.3,GOLD)
			star(tip+Vector2(19*sign_x,0),4+1.3*sin(clock*2),PEARL)
			jewel(tip,10,Color("48cde5"))
			star(tip-Vector2(31*sign_x,0),9,HONEY)
		var gleam := sin(clock*0.74)*u*0.78
		star(Vector2(gleam,-h),5,PEARL)
	draw_set_transform(Vector2.ZERO)
	label(s,x,y,29 if focus else 23,INK if focus else CREAM,TITLE if focus else TEXT)

func icon(kind:String, p:Vector2, scale_factor:float=1.0):
	var c := PEARL
	var edge := GOLD
	draw_set_transform(p,PI/4 if kind=="attack" else 0.0,Vector2.ONE*scale_factor)
	match kind:
		"attack":
			# Gilt quillons, a two-tone fuller and a faceted jewel in the hilt.
			poly([0,-46,8,-28,5,16,-5,16,-8,-28],INK)
			poly([0,-44,6,-27,4,15,-4,15,-6,-27],c)
			poly([0,-39,5,-26,3,12,0,15],Color("8fbada"))
			poly([0,-29,1,8,0,13,-1,8],Color("315281"))
			poly([-4,14,4,14,3,36,-3,36],edge)
			poly([-1,19,1,19,1,35,-1,35],Color("67432c"))
			poly([-21,5,-12,11,0,12,12,11,21,5,16,15,5,18,0,22,-5,18,-16,15],edge)
			poly([-20,6,-12,11,0,12,12,11,20,6,13,14,-13,14],c)
			jewel(Vector2(0,14),6,AZURE)
			jewel(Vector2(0,37),5,edge)
		"block","stone":
			poly([0,-28,24,-19,21,6,15,17,0,29,-15,17,-21,6,-24,-19],edge)
			poly([0,-24,20,-16,17,5,12,14,0,24,-12,14,-17,5,-20,-16],Color("142746"))
			poly([0,-22,18,-15,15,4,11,13,0,21],Color("33688b"))
			poly([-23,-19,0,-28,23,-19,16,-18,0,-23,-16,-18],c)
			star(Vector2(0,-2),16,c)
			jewel(Vector2(0,-2),5,AZURE)
		"jump":
			poly([0,-30,10,-3,3,-7,0,22,-3,-7,-10,-3],c)
			for i in [-1,1]:
				poly([6*i,-17,28*i,0,11*i,-5],edge)
				poly([6*i,0,23*i,12,7*i,7],c)
				poly([7*i,12,15*i,19,6*i,18],edge)
			star(Vector2(0,26),4,edge)
		"dash":
			poly([-34,-5,-6,-7,3,0,-5,7,-27,7,-7,2],edge)
			poly([-17,-22,0,-22,21,0,0,22,-12,22,7,0],c)
			poly([4,-25,15,-20,33,0,15,20,4,25,24,0],edge)
			poly([-30,-15,-14,-16,-9,-11],c)
			poly([-27,15,-8,11,-13,16],c)
		"glint":
			star(Vector2.ZERO,29,edge)
			star(Vector2.ZERO,20,c)
			jewel(Vector2.ZERO,8,AZURE)
		"spring":
			poly([0,-30,19,2,17,15,8,23,-8,23,-17,15,-19,2],AZURE)
			star(Vector2(0,6),14,c)
	draw_set_transform(Vector2.ZERO)

func dial(p:Vector2, r:float, major:=false):
	var rim:=Color(GOLD,0.86)
	draw_circle(p,r,Color("0c142859"),true,-1,true)
	draw_circle(p,r*0.71,Color("13142a3e"),true,-1,true)
	draw_circle(p,r,Color(INK,0.52),false,3.5,true)
	draw_circle(p,r,rim,false,1.4,true)
	for i in 4:
		var angle:=i*PI/2
		draw_arc(p,r-4,angle+0.20,angle+1.36,16,Color(rim,0.62),1.3,true)
		var d := Vector2.from_angle(angle)
		if major: jewel(p+d*r,4.3,AZURE)
		else: draw_line(p+d*(r-7),p+d*(r+1),rim,1.5,true)

func draw_stick(j:Vector2):
	draw_circle(j,82,Color("0e132b32"),true,-1,true)
	for i in 4:
		var a := i*PI/2
		var d := Vector2.from_angle(a)
		var offset := d.orthogonal()*9
		draw_arc(j,81,a+0.15,a+PI/2-0.15,28,Color(INK,0.35),3.6,true)
		draw_arc(j,81,a+0.15,a+PI/2-0.15,28,Color(CREAM,0.77),1.4,true)
		draw_polyline(PackedVector2Array([j+75*d+offset,j+83*d,j+75*d-offset]),CREAM,2.4,true)
		star(j+68*d,4,GOLD)

func draw_knob(t:Vector2):
	draw_circle(t,27,Color("14224188"),true,-1,true)
	draw_circle(t,27,CREAM,false,1.4,true)
	draw_circle(t,22,Color("b2d8fd53"),true,-1,true)
	star(t,12,CREAM)

func controls():
	var j := joystick()
	stamp("stick",j)
	stamp("knob",j+game.stick*57)
	for key in ACTIONS:
		var xy := action_xy(key)
		var r: float = ACTIONS[key][1]-6.0
		var power: float = pulse.get(key,0.0)
		var cd := 0.0
		if key == "dash": cd = game.dash_cd/game.dash_max
		elif key == "jump": cd = game.jump_cd/game.MAX_JUMP
		stamp(key,xy,1.0-0.055*power,.45 if cd>0 else 1.)
		if power>0.01:
			draw_circle(xy,r+3+power*4,Color(ICE,power*0.86),false,2,true)
			draw_circle(xy,r,Color(ICE,power*.16),true,-1,true)
		if cd > 0:
			draw_circle(xy,r-2,Color(NIGHT,0.55),true,-1,true)
			draw_arc(xy,r-4,-PI/2,-PI/2+TAU*(1-cd),42,PEARL,3.5,true)
			label("%.1f" % (game.dash_cd if key=="dash" else game.jump_cd),xy.x,xy.y,26,PEARL,BOLD)

		if key=="block" and game.parry_cd>0:
			draw_arc(xy,r-4,-PI/2,-PI/2+TAU*(1-game.parry_cd/game.PARRY_COOLDOWN),36,ICE,3,true)
		if key=="attack" and game.attack_time>=0:
			draw_arc(xy,r+3,-PI/2,-PI/2+TAU*game.attack_time/game.CHARGE,40,ICE,4,true)

func droplet(center:Vector2,fill:float,lag:float):
	var points:=PackedVector2Array([center+Vector2(0,-22)])
	for i in 21:
		var angle := lerpf(-0.50,PI+0.50,i/20.0)
		points.append(center+Vector2(0,4)+Vector2.from_angle(angle)*12.5)
	draw_colored_polygon(points,Color("191a35"))
	points.append(points[0])
	draw_polyline(points,Color("1a1428"),5.8,true)
	draw_polyline(points,GOLD,2.2,true)
	if lag>fill:
		draw_circle(center+Vector2(0,4),10.4*sqrt(lag),Color("d84"),true,-1,true)
	if fill > 0.001:
		var size := 10.5*sqrt(fill)
		var pos := center+Vector2(0,14-size)
		draw_circle(pos,size,Color("087cba"),true,-1,true)
		draw_polygon(PackedVector2Array([pos+Vector2(-size,0),pos-Vector2(0,2.04*size),pos+Vector2(size,0)]),
			PackedColorArray([Color("08bcb8"),Color("17759b"),Color("08d0cd")]))
		draw_circle(pos+Vector2(0,size*.10),size*.86,Color("08c5c7"),true,-1,true)
		draw_arc(pos,size*0.74,0.55,PI,20,ICE,2.2,true)
		draw_circle(pos-Vector2(size*0.4,size*0.34),size*0.23,PEARL)
		star(pos+Vector2(size*.36,-size*.81),size*.26,ICE)

func meter_frame(pivot:Vector2):
	var y := pivot.y
	var left := pivot-Vector2(206,0)
	var right := pivot+Vector2(206,0)
	draw_line(left,right,NIGHT,18)
	draw_line(left,right,GOLD,14)
	draw_line(left,right,INK,11)
	for side in [-1,1]:
		var edge := Vector2(pivot.x+side*206,y)
		var tip := edge+Vector2(side*37,0)
		var p := PackedVector2Array([tip,edge+Vector2(0,-12),edge+Vector2(0,12)])
		draw_polygon(p,PackedColorArray([Color("7b4338"),Color("61262a"),NIGHT]))
		p.append(tip)
		draw_polyline(p,GOLD,1.8,true)
		jewel(edge+Vector2(side*10,0),4.7,GOLD)

func boss_meter(boss:Dictionary):
	label("СЛОМАННЫЙ КЛИНОК    %s" % ("I" if boss.phase==1 else "II"),640,22,25,CREAM,TITLE)
	var y := 51.0
	stamp("boss",Vector2(640,y))
	var extent: float = 412.0*clampf(float(boss.hp)/boss.maxhp,0,1)
	if blade_lag*412 > extent: draw_rect(Rect2(434,y-4,blade_lag*412,8),GOLD)
	if extent>0:
		draw_rect(Rect2(434,y-4,extent,8),Color("97112e"))
		draw_rect(Rect2(434,y-4,extent,4),Color("d52840"))
		draw_rect(Rect2(434,y-4,extent,1),Color("fc8b72"))
	jewel(Vector2(640,y),13,HONEY)
	draw_circle(Vector2(640,y),8,NIGHT,true,-1,true)
	star(Vector2(640,y),6,PEARL)

func draw_quick(c:Vector2,what:String):
	draw_circle(c,20,Color(NIGHT,.55),true,-1,true)
	draw_circle(c,20,Color(GOLD,.85),false,1.3,true)
	draw_arc(c,17,PI,PI*1.72,24,Color(CREAM,.72),1,true)
	if what=="pause":
		for sign_x in [-1,1]:
			draw_line(c+Vector2(sign_x*4,-8),c+Vector2(sign_x*4,8),CREAM,4,true)
		return
	draw_colored_polygon(PackedVector2Array([c+Vector2(-11,-3),c+Vector2(-7,-3),c+Vector2(0,-10),c+Vector2(0,10),c+Vector2(-7,3),c+Vector2(-11,3)]),CREAM)
	if what=="mute":
		for i in [1,-1]: draw_line(c+Vector2(3,4*i),c+Vector2(11,-4*i),CREAM,2,true)
	else:
		for i in [6,10]: draw_arc(c,i,-0.9,0.9,18,CREAM,2,true)

func quick_icons(in_play:bool):
	stamp("mute" if muted else "volume",Vector2(1140+extra,48))
	if in_play: stamp("pause",Vector2(1218+extra,48))

func health():
	var hp:float=float(game.hero.hp)/game.hero.maxhp
	for i in 3:
		var p:=Vector2(51-extra+i*36,41)
		var fill:=clampf(hp*3-i,0,1)
		if fill==1.0: stamp("filled",p)
		elif health_lag*3<=i: stamp("empty",p)
		else: droplet(p,fill,clampf(health_lag*3-i,0,1))
	if game.wave < 4: header("ВОЛНА   "+ROMAN[game.wave-1],37,29)
	else: boss_meter(game.enemies[0])
	if not touch_ui: return
	controls()
	if game.cleared>0: return
	var caption: String = game.message if game.notice>0 else ""
	var tone := CREAM
	var strength := smoothstep(0,.4,game.notice)
	if game.wave == 4 and game.enemies[0].state=="recover":
		if not game.enemies[0].punish: return
		caption = "КОНТРАТАКА"
		tone = ICE
		strength = 1.0
	if caption.is_empty(): return
	var w := TEXT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var start := 640-w*.5-18
	var end := 640+w*.5+18
	var band := Color(NIGHT,0.80*strength)
	var clear := Color(NIGHT,0)
	draw_polygon(PackedVector2Array([Vector2(start-45,686),Vector2(start,669),Vector2(end,669),Vector2(end+45,686),Vector2(end,703),Vector2(start,703)]),
		PackedColorArray([clear,band,band,clear,band,band]))
	label(caption,640,685,20,Color(tone,strength))
	for x in [start,end]: star(Vector2(x,686),4.5,Color(GOLD,strength))

func cards():
	header("ВОЛНА   "+ROMAN[game.wave-1]+"   ПРОЙДЕНА",121,45)
	label("Выбери одно улучшение",640,179,24,MIST)
	var hp: int = game.hero.hp
	var hp_cap: int = game.hero.maxhp
	var heal := mini(12,hp_cap-hp)
	for i in 3:
		var x := 340+300*i
		var key: String = game.choice_set[i]
		var perk: Array = PERKS[key]
		var desc: String = perk[1]
		if key == "spring":
			var extra_hp := mini(36,hp_cap-hp-heal)
			desc = "Ещё +%d здоровья" % extra_hp if extra_hp>0 else "Не даст прибавки"
		var hover := Rect2(x-139,252,278,258).has_point(pointer)
		var lift:= 8 if hover else 0
		var y:= 381.0-lift+13.0*(1.0-smoothstep(0,0.24,age-i*0.045))
		var accent: Color = {"edge":GOLD,"wind":AZURE,"storm":Color("a99cfb"),"stone":Color("ffb378"),"spring":ICE}[key]
		draw_set_transform(Vector2(x,y))
		var border := PackedVector2Array([
			Vector2(0,-143),Vector2(122,-124),Vector2(138,-108),Vector2(138,102),
			Vector2(122,118),Vector2(0,139),Vector2(-122,118),Vector2(-138,102),
			Vector2(-138,-108),Vector2(-122,-124)])
		var glow := NIGHT.lerp(accent,0.30 if hover else 0.16)
		draw_polygon(border,PackedColorArray([glow,glow,NIGHT,NIGHT,INK,glow,INK,NIGHT,NIGHT,glow]))
		border.append(border[0])
		draw_polyline(border,accent if hover else GOLD,1.7,true)
		draw_set_transform(Vector2(x,y),0,Vector2(.96,.95))
		draw_polyline(border,Color(accent,0.30),1,true)
		draw_set_transform(Vector2.ZERO)
		var pos := Vector2(x,y-56)
		for k in 16:
			var ray:=Vector2.from_angle(TAU*k/16.0+clock*.07)
			draw_line(pos+ray*42,pos+ray*(55 if k%2==0 else 48),Color(accent,0.45),1,true)
		draw_circle(pos,40,Color(INK,0.72),true,-1,true)
		draw_circle(pos,40,Color(accent,0.81),false,1.25,true)
		icon(perk[2],pos,0.83 if key=="edge" else 1)
		label(perk[0],x,y+15,29,CREAM,TITLE)
		label(desc,x,y+54,19,MIST)
		if touch_ui: jewel(Vector2(x,y+100),8,accent)
		else: label(str(i+1),x,y+100,20,accent,BOLD)
		for side in [-1,1]: beam(x+side*20,y+101,side*66,1.1,accent)
	label("Здоровье    %d / %d" % [hp,hp_cap],640,579,25,ICE)
	label("Любой выбор восстановит %d здоровья" % heal if heal>0 else "Здоровье полное",640,621,22,MIST)

func guide():
	header("ШКОЛА КЛИНКА",95,48)
	var lessons := [
		["dash","Движение и рывок","Левый джойстик и двойная стрелка" if touch_ui else "WASD для движения, K для рывка"],
		["attack","Серия и выпад","Нажимай или удерживай меч" if touch_ui else "Нажимай или удерживай J"],
		["jump","Прыжок с ударом","Стрелка вверх для прыжка" if touch_ui else "Пробел для прыжка"],
		["block","Блок","Зажми щит, чтобы снизить урон на 65%" if touch_ui else "Зажми F или C для защиты от 65% урона"],
		["glint","Замах","Следи за золотым бликом на клинке"],
		["block","Парирование","Поставь блок за 0,2 с до удара"],
		["dash","Тяжёлый удар","Уйди рывком или перепрыгни удар"],
		["attack","Контратака","Защитись и бей, когда босс опустит меч"]
	]
	for i in lessons.size():
		var lesson:Array=lessons[i]
		var x:=345+int(i>=4)*590
		var y:=208+(i%4)*100
		icon(lesson[0],Vector2(x-212,y),0.72)
		label(lesson[1],x+27,y-18,27,GOLD,TITLE)
		label(lesson[2],x+27,y+18,21,MIST)
	for i in [-1,1]: draw_line(Vector2(640,364+i*18),Vector2(640,364+i*213),Color(GOLD,.37),1.0,true)
	jewel(Vector2(640,364),8,AZURE)
	label("Коснись экрана, чтобы вернуться" if touch_ui else "H  ·  Экранные кнопки      Esc  ·  Назад",640,633,22,GOLD)

func title_page():
	fade_panel(-900,0,0.9,0.75)
	fade_panel(0,234,0.75,0)
	fade_panel(414,720,0,0.82)
	fade_panel(720,1620,0.82,1.0)
	var reveal := 1.0-smoothstep(0,0.46,age)
	sigil(Vector2(640,41-reveal*5),17)
	header("ДЕВЯТЫЙ КРУГ",102-reveal*7,69)
	label("Три волны    ·    Один поединок",640,151-reveal*7,21,CREAM)
	option("Начать бой",516+reveal*9,true)
	option("Дуэль" if touch_ui else "Дуэль    ·    B",605+reveal*9,false,505,248)
	option("Управление",605+reveal*9,false,775,248)
	if not touch_ui:
		label("Enter  ·  Начать      WASD  ·  Движение      J  ·  Меч      F  ·  Блок      K  ·  Рывок      Пробел  ·  Прыжок",640,682,19,MIST)

func result_page():
	var won:bool = game.mode=="won"
	sigil(Vector2(640,81),23)
	header("ПОБЕДА" if won else "ПОРАЖЕНИЕ",168,68)
	label("Сломанный Клинок повержен" if won else ("Сломанный Клинок" if game.wave==4 else "Волна %d" % game.wave),640,231,25,MIST)
	var values := [game.kill_count,game.evades,game.counter_count]
	for i in 3:
		var x := 405+235*i
		var tween := smoothstep(0,0.41,age-i*0.07)
		label(str(values[i]),x,329+10*(1-tween),50,GOLD,TITLE)
		label(["Побеждено","Уклонения","Контрудары"][i],x,381,22,MIST)
		for side in [-1,1]: beam(x+side*15,419,side*65,1.0,GOLD)
		jewel(Vector2(x,419),6,AZURE)
	option("Ещё раз",516,true)
	option("В меню",605)

func _draw():
	if baking:
		paint_atlas()
		return
	if game.mode == "play":
		if game.wave==4 and game.cleared>=0.28: return
		fade_panel(-900,0,0.7,0.55)
		fade_panel(0,100,0.55,0)
		health()
		quick_icons(true)
		return
	if game.mode == "title" and not help:
		title_page()
	else:
		draw_rect(Rect2(-750,-1200,2780,3500),Color(NIGHT,0.80 if help else 0.72))
		if help: guide()
		elif game.mode == "choice": cards()
		elif game.mode == "pause":
			sigil(Vector2(640,84),22)
			header("ПАУЗА",168,62)
			option("Продолжить",308,true)
			option("Начать заново",390)
			option("Управление",467)
			option("В меню",547)
			if not touch_ui: label("Esc  ·  Продолжить       H  ·  Экранные кнопки       M  ·  Звук",640,667,20,MIST)
		else: result_page()
	quick_icons(false)
