extends RefCounted
## The eclipse dancer uses a two-bone IK arm rig and independently suspended silks.
## Textures are four times the pose resolution, so they stay sharp on high-DPI phones.
const MASK := preload("res://dancer/mask.png")
const BODY := preload("res://dancer/chest.png")
const SKIRT := preload("res://dancer/skirt.png")
const TRAIN := preload("res://dancer/veil.png")
const SWORD := preload("res://dancer/sabre.png")
const ARM := preload("res://dancer/upper.png")
const BRACER := preload("res://dancer/fore.png")
const FIST := preload("res://dancer/fist.png")
const HAND := preload("res://dancer/hand.png")
var projection := 0.48
var c: Node2D
var anchor := Vector2.ZERO
var sign_x := 1.0
var fade := 1.0
var brightness := 1.0
var stature := 1.0

func place(art: Texture2D, pivot: Vector2, at: Vector2, radians: float, shape := Vector2.ONE, opacity := 1.0):
	var scale := Vector2(sign_x,1)*stature
	c.draw_set_transform(anchor + at*scale,radians*sign_x,shape*scale)
	c.draw_texture_rect(art,Rect2(-pivot,art.get_size()*0.25),false,Color(brightness,brightness,brightness,opacity*fade))

func segment(art: Texture2D, start: Vector2, end: Vector2, width: float):
	var edge := end-start
	place(art,Vector2(9,11),start,edge.angle(),Vector2(edge.length()/37.0,width))

func arm(shoulder: Vector2, wrist: Vector2, armed: bool, turn: float):
	var d := wrist-shoulder
	var bend := sqrt(maxf(0,39*39-d.length_squared()*0.25))
	var n := d.normalized().orthogonal()
	var elbow := shoulder + d*0.51 + n*bend*(-1 if armed else 1)
	segment(ARM,shoulder,elbow,0.98)
	segment(BRACER,elbow,wrist,0.95)
	if armed:
		place(FIST,Vector2(8,9),wrist,turn)
	else:
		place(HAND,Vector2(5,9),wrist,(wrist-elbow).angle()-0.28)

func paint(canvas: Node2D, f: Dictionary, now: float):
	c = canvas
	anchor = f.origin
	sign_x = -1.0 if f.dir.x < 0 else 1.0
	var state: String = f.state
	var p: float = f.p
	var phase: bool = f.phase == 2
	stature = 1.19 if phase else 1.11
	var swing := smoothstep(0,0.73,p) if state == "strike" else 0.0
	var held := smoothstep(0.0,0.88,p) if state == "wind" else (1.0 if state == "hold" else 0.0)
	var bow := 0.0
	if state == "recover": bow = 1-smoothstep(0.59,1,p)
	var release := 0.0
	if state == "hold": release = smoothstep(0.68,0.90,p)
	if state == "wind" and f.repeat: release = smoothstep(0.75,0.89,p)
	if state == "strike": release = 1.0-smoothstep(0.43,1.0,p)
	var action := sin(PI*p) if state == "phase" else 0.0
	var settle := p if state == "dead" else 0.0
	fade = 1.0-smoothstep(0.08,0.9,settle)
	brightness = 1.0-0.24*release+0.82*f.flash
	var rise := 4*sin(now*2.65)+12*held+action*16-14*bow-42*settle
	var spin := (sin(PI*swing)*0.52+0.32*swing) if state == "strike" else 0.0
	var body_angle := 0.10+0.075*sin(now*2.1)+0.48*bow+spin+0.17*held
	var hip := Vector2(-7*held,-98-rise)
	var neck := hip+Vector2(0,-40).rotated(body_angle)
	var head := neck + Vector2(3,-13).rotated(body_angle)
	var shoulder := neck+Vector2(11,9).rotated(body_angle)
	var loose := neck+Vector2(-12,8).rotated(body_angle)
	var offhand := loose+Vector2(-68,-6+7.0*sin(now*2.8)-held*21+bow*32-action*19)
	var reach := Vector2(65,22+sin(now*2.65)*4)
	var angle: float = -0.06+f.dir.y*0.24
	if state in ["wind","hold"]:
		if f.move == "line":
			reach = reach.lerp(Vector2(21,34),held)
			angle = lerpf(angle,0.08,held)
		elif f.move == "ring":
			reach = reach.lerp(Vector2(65,37),held)
			angle = lerpf(angle,-0.20,held)
		else:
			reach = reach.lerp(Vector2(59,-39),held)
			angle = lerpf(angle,-0.50,held)
	elif state == "phase":
		reach = reach.lerp(Vector2(44,-54),action)
		angle -= action*0.75
	elif state == "strike":
		reach = Vector2(73,2).rotated(-0.30+0.89*swing)
		angle = -0.43+swing*0.78+f.dir.y*0.23
		if f.move=="line":
			angle = atan2(f.dir.y*projection,absf(f.dir.x))
			reach = Vector2(73,0).rotated(angle)
	elif state == "recover":
		reach = reach.lerp(Vector2(35,56),bow)
		angle = lerpf(angle,0.38,bow)
	var grip := shoulder+reach
	var tilt := sin(now*3.3)*0.07+spin*0.12
	var robe := Vector2(1.05-0.30*release,1.02+0.12*held)
	# Wind is always behind her, so cloth cannot cover the aimed sector.
	for i in 3:
		var k := 0.67+i*0.18
		var twist := 0.2*sin(now*3.2-i*1.4) - 0.21*i+0.27*held
		place(TRAIN,Vector2(164,32),hip+Vector2(-4,5+12*i),twist,Vector2(k*robe.x,0.84),1-0.71*release)
	place(TRAIN,Vector2(164,32),neck,0.36+0.1*sin(now*4),Vector2(0.8,0.33),0.93-0.54*release)
	# The outer folds billow inward on the updraft, then pull away
	# before the active edge crosses the floor.
	if held > 0.01:
		place(TRAIN,Vector2(164,32),hip,0.32+0.14*sin(now*5),Vector2(-0.92,0.59),held*(1.0-release)*0.91)
		place(TRAIN,Vector2(164,32),hip,0.54+0.06*sin(now*5),Vector2(-0.66,0.59),held*(1.0-release)*0.97)
	arm(loose,offhand,false,0)
	place(SKIRT,Vector2(141,13),hip,tilt,robe)
	place(TRAIN,Vector2(164,32),hip,0.05+0.09*sin(now*3.3),Vector2(0.58,0.56),0.88-0.41*release)
	place(BODY,Vector2(27,14),neck,body_angle)
	place(MASK,Vector2(40,41),head,0.08+0.45*body_angle+f.dir.y*0.15)
	arm(shoulder,grip,true,angle)
	place(SWORD,Vector2(30,23),grip,angle,Vector2(0.92,0.89))
	place(FIST,Vector2(8,9),grip,angle)
	c.draw_set_transform(Vector2.ZERO)
	if state == "strike" and f.move != "line" and p < 0.78:
		var points := PackedVector2Array()
		var sweep: float = TAU if f.move=="ring" else 2.0*f.arc
		for i in 45:
			var d: Vector2 = f.dir.rotated(sweep*(i/44.0-0.50+0.38*swing))
			points.append(anchor+Vector2(0,-34)+Vector2(d.x,d.y*projection)*f.reach)
		var strength := 1.0-smoothstep(0.03,0.78,p)
		c.draw_polyline(points,Color(0.96,0.20,0.08,strength*0.27),11,true)
		c.draw_polyline(points,Color(1.0,0.72,0.34,strength*0.92),3.0,true)
		c.draw_polyline(points,Color(1.0,0.98,0.84,strength),1.35,true)
