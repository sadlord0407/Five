extends RefCounted
## Articulated swordsmen. The bone-local illustrations in hero/ are made by
## generators/hero_art.py. Sword, wrist and trail share a projected trajectory.

const NIGHT := Color("071420")
const INK := Color("102439")
const GOLD := Color("ecb55d")
const PEARL := Color("fff0bb")
const WHITE := Color("f3ffff")
const UP := Vector2.UP
const DOWN := Vector2.DOWN
const RIGHT := Vector2.RIGHT
var projection := 0.48
const BRONZE := Color("884418")
const SUN := Color("ffd657")
const BLUE := Color("1331c4")
const AZURE := Color("216bff")
const RED := Color("dc0927")
const CRIMSON := Color("890624")
const FLAME := Color("ff4f33")
const GLOW := {
	"hero":Color("85fffa"), "guard":Color("ff8140"),
	"swift":Color("ff5b76"), "heavy":Color("ff7424")
}
const ART := {
	"profile":[preload("res://hero/hero_profile.png"),Rect2(-15,-26,30,31)],
	"nape":[preload("res://hero/hero_nape.png"),Rect2(-15,-26,30,31)],
	"doublet":[preload("res://hero/hero_doublet.png"),Rect2(-19,-9,38,47)],
	"collar":[preload("res://hero/hero_collar.png"),Rect2(-18,-10,35,25)],
	"sleeve":[preload("res://hero/hero_sleeve.png"),Rect2(-10,-8,20,32)],
	"bracer":[preload("res://hero/hero_bracer.png"),Rect2(-8,-5,16,28)],
	"glove":[preload("res://hero/hero_glove.png"),Rect2(-6,-5,13,15)],
	"hand":[preload("res://hero/hero_hand.png"),Rect2(-6,-5,14,20)],
	"thigh":[preload("res://hero/hero_thigh.png"),Rect2(-11,-9,22,42)],
	"greave":[preload("res://hero/hero_greave.png"),Rect2(-9,-8,18,39)],
	"boot":[preload("res://hero/hero_boot.png"),Rect2(-8,-8,25,17)],
	"coat":[preload("res://hero/hero_coat.png"),Rect2(-22,-10,44,60)],
	"white_sleeve":[preload("res://hero/hero_white_sleeve.png"),Rect2(-12,-9,24,36)],
	"pauldron":[preload("res://hero/hero_pauldron.png"),Rect2(-17,-13,33,31)],
	"guard":[preload("res://hero/hero_guard.png"),Rect2(-18,-27,34,36)],
	"heavy":[preload("res://hero/hero_heavy.png"),Rect2(-20,-30,40,40)],
	"swift":[preload("res://hero/hero_swift.png"),Rect2(-19,-27,34,36)],
}
var rig:Transform2D
var body_angle:float
var airborne:float
var body_width:float
var c:Node2D
var halo:Texture2D
var glow:Color
var fade:float
var white:float
var heavy:bool
var hero:bool
var swift:bool
var state:String
var p:float
var t:float
var front:Vector2
var heading:Vector2
var hip:Vector2
var rib:Vector2
var neck:Vector2
var head:Vector2
var wrist:Vector2
var tip:Vector2
var base:Vector2
var power:float
var progress:float
var sweep:float
var radius:float
var turn:float
var lean:float
var stride:float
var jump:float
var spin:bool
var poke:bool
var cut:bool
var hilt_back:bool
var anticipation:float

func _init() -> void:
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x-31.5,y-31.5).length()/31.5
			image.set_pixel(x,y,Color(1,1,1,pow(maxf(0.0,1.0-d),2.2)))
	halo=ImageTexture.create_from_image(image)

func _tint(color:Color) -> Color:
	if white>0.0:
		color=color.lerp(Color(1,1,1,color.a),white)
	color.a*=fade
	return color

func _poly(a:Vector2,b:Vector2,d:Vector2,e:Vector2,color:Color) -> void:
	var ink:=_tint(color)
	c.draw_primitive(PackedVector2Array([a,b,d,e]),PackedColorArray([ink,ink,ink,ink]),PackedVector2Array())

func _tri(a:Vector2,b:Vector2,d:Vector2,color:Color) -> void:
	var ink:=_tint(color)
	c.draw_primitive(PackedVector2Array([a,b,d]),PackedColorArray([ink,ink,ink]),PackedVector2Array())

func _stroke(a:Vector2,b:Vector2,color:Color,width:float=1.2) -> void:
	c.draw_line(a,b,_tint(color),width,true)

func _disc(v:Vector2,r:float,color:Color) -> void:
	c.draw_circle(v,r,_tint(color),true,-1,true)

func _shine(v:Vector2,r:Vector2,color:Color) -> void:
	color.a*=fade
	c.draw_texture_rect(halo,Rect2(v-r,r*2),false,color)

func _project(a:Vector2) -> Vector2:
	return Vector2(a.x,projection*a.y)

func paint(canvas:Node2D,f:Dictionary,time:float) -> void:
	c=canvas
	var k:String=f.kind
	hero=k=="hero"
	swift=k=="swift"
	heavy=k=="heavy"
	glow=GLOW[k]
	var scale:=1.045 if hero else 0.765
	if heavy: scale=0.855
	elif swift: scale=0.722
	state=f.state
	p=clampf(f.p,0,1)
	t=time+(0.0 if hero else (1.1 if swift else (3.7 if heavy else 5.0)))
	white=clampf(f.flash*0.89,0.0,1.0)
	fade=1.0-smoothstep(0.12,0.94,p) if state=="dead" else 1.0
	var facing:Vector2=f.dir
	var sign_x:=1.0 if facing.x>=0 else -1.0
	heading=Vector2(absf(facing.x),facing.y).normalized()
	if heading.is_zero_approx(): heading=RIGHT
	front=_project(heading)
	rig=Transform2D(0.0,Vector2(sign_x,1)*scale,0.0,f.origin-Vector2(0,f.z))
	c.draw_set_transform_matrix(rig)
	_configure(f,scale)
	if hero:
		_cape()
	else:
		_sash()
	if jump>0.0:
		_skyward()
	if state=="dash":
		_speed_lines()
	if hilt_back:
		_show_sword()
	_legs()
	_arm(false)
	_torso()
	_arm(true)
	_head()
	if not hilt_back:
		_show_sword()
	if state=="dead":
		_sparks()
	c.draw_set_transform(Vector2.ZERO)

func _configure(f:Dictionary,scale:float) -> void:
	var gait:=sin(t*(15.5 if swift else (8.0 if heavy else 12.6)))
	var breath:=sin(3.8*t)
	stride=gait if state=="run" else 0.0
	jump=sin(PI*p) if state=="jump" else 0.0
	var crouch:=0.0
	lean=0.0
	anticipation=0.0
	power=0.0
	progress=0.0
	cut=state=="slash" or state=="strike" or state=="land"
	poke=state=="thrust" or (not hero and f.move=="line")
	spin=state=="land" or (not hero and f.move=="ring")
	sweep=TAU if spin else (3.96 if hero and f.combo==2 else 3.04)
	turn=-1.0 if hero and f.combo==1 else 1.0
	radius=clampf(float(f.reach)/scale,72.0,180.0)
	if not hero and not spin and f.has("arc"):
		sweep=2.0*f.arc
	if poke and f.has("lock") and f.has("pos"):
		# The thrust range starts at the locked position before the dash.
		var current:Vector2=f.pos
		var ahead:=float(f.reach)-current.distance_to(f.lock)
		radius=clampf(ahead/scale,45.0,370.0)
	match state:
		"run":
			crouch=2.0+4.0*absf(stride)
			lean=10.0 if not swift else 16.0
		"charge","wind":
			anticipation=smoothstep(0.0,0.74,p)
			lean=-4.0*anticipation
			crouch=8.0*anticipation
		"slash":
			progress=smoothstep(0.08,0.58,p)
			power=smoothstep(0.0,0.31,p)*(1.0-smoothstep(0.51,1.0,p))
			crouch=5.0*power
			lean=13.0*power
		"thrust":
			progress=smoothstep(0.12,0.47,p)
			power=progress*(1.0-smoothstep(0.51,0.93,p))
			crouch=12.0*power+4.0*(1.0-smoothstep(0.0,0.6,p))
			lean=21.0*power-4.0*(1.0-progress)
		"jump":
			lean=9.0*jump
			crouch=5.0*jump
		"land":
			progress=0.5+0.5*smoothstep(0.0,0.55,p)
			power=1.0-smoothstep(0.2,0.94,p)
			lean=14.0*power
			crouch=14.0*power
		"strike":
			progress=0.5+0.5*smoothstep(0.0,0.33,p)
			power=0.64+0.36*progress
			lean=16.0*progress
			crouch=8.0*power
		"recover":
			power=1.0-smoothstep(0.64,1.0,p)
			crouch=12.0*power
			lean=14.0*power
			progress=1.0
		"dash":
			var push:=sin(PI*p)
			crouch=9.0+7.0*push
			lean=14.0+12.0*push
		"stun":
			lean=-14.0*(1.0-p)
			crouch=8.0*sin(PI*p)
		"dead":
			crouch=25.0*smoothstep(0.0,0.85,p)
			lean=17.0*p
	if heavy: crouch+=3.0
	airborne=smoothstep(0.00,0.26,p)*(1.0-smoothstep(0.71,1.0,p)) if state=="jump" else 0.0
	if state=="jump":
		lean+=airborne*(1.0+4.0*p)
		crouch-=7.0*airborne
	body_angle=0.08+lean*(0.011+0.017*heading.x)+0.045*breath
	if state=="land": body_angle+=power*0.28
	body_width=1.27 if heavy else (0.86 if swift else 0.94)
	hip=DOWN*(crouch-49.0)+front*lean*0.43
	rib=hip+UP.rotated(body_angle)*(29.0+breath*0.95)+front*1.5
	neck=rib+UP.rotated(body_angle)*5.2+front*1.2
	head=neck+Vector2(0.5,0)+front*(1.6+lean*0.09)
	base=rib+DOWN*17
	if state=="land": base+=DOWN*10
	_plan_sword()

func _angle(u:float) -> Vector2:
	return _project(heading.rotated((u-0.5)*sweep*turn))

func _point(u:float,r:float) -> Vector2:
	return base+_angle(u)*r+DOWN*((u-0.5)*(0.0 if spin else 18.0))

func _plan_sword() -> void:
	var d:=front
	var blade:=70.0 if heavy else (51.0 if swift else (67.0 if hero else 65.0))
	var cross:=Vector2(absf(heading.y),-heading.x*projection)
	var lateral:=pow(absf(heading.y),3.0)
	wrist=base+d*21+RIGHT*(6.0+13.0*lateral)+DOWN*4
	var idle_wrist:=wrist
	tip=wrist+(d+cross*0.44+UP*(0.31+0.05*sin(3.8*t)))*blade
	if heavy:
		tip=wrist+(d*0.79+cross*0.3+UP*0.88)*blade
	var idle_tip:=tip
	var rest:=0.0
	if state=="run" or state=="dash":
		wrist=base+d*(14-stride*8)+RIGHT*(5+13*lateral)+DOWN*(3+stride*6)
		tip=wrist+(d*0.88+cross*0.33+DOWN*0.27)*blade
		if state=="dash" or swift:
			wrist=base-d*23+DOWN*6
			tip=wrist-d*blade-RIGHT*10+UP*7
	elif state=="jump":
		var lift:=smoothstep(0.0,0.29,p)
		var dive:=smoothstep(0.64,0.98,p)
		var raise_angle:=lerpf(lerpf(0.5,-1.10,lift),0.59,dive)
		var up:=rib+Vector2(12,-4)+Vector2.from_angle(raise_angle)*39
		wrist=idle_wrist.lerp(up,lift)
		var sword_angle:=lerpf(lerpf(-0.36,-2.304,lift),0.82,dive)
		tip=wrist+Vector2.from_angle(sword_angle)*(blade+6.0*lift)
	elif state=="charge" or (anticipation>0.0 and poke):
		wrist=idle_wrist.lerp(base-front*9+RIGHT*(4+16*lateral)+DOWN*7,anticipation)
		tip=idle_tip.lerp(wrist+d*blade*1.18,anticipation)
	elif anticipation>0.0:
		wrist=idle_wrist.lerp(_point(0,23),anticipation)
		tip=idle_tip.lerp(_point(0,blade+23),anticipation)
	elif cut or state=="thrust" or state=="recover":
		if poke:
			wrist=base+d*lerpf(-6.0,38.0,progress)+RIGHT*(17.0*lateral)*(1.0-progress)
			tip=wrist+d*blade*1.13
		else:
			wrist=_point(progress,33)
			tip=_point(progress,minf(radius,blade+54.0))
		if state=="recover":
			# Blade dips toward the stones throughout the counterattack window.
			var drop:=smoothstep(0.0,0.20,p)
			wrist=wrist.lerp(base+Vector2(14,10)+d*6,drop)
			tip=tip.lerp(Vector2(wrist.x+blade*0.77,-2),drop)
			rest=1.0-power
		elif hero:
			rest=smoothstep(0.61,1.0,p)
			if state=="slash" and p<0.08: rest=1.0-smoothstep(0.0,0.08,p)
		wrist=wrist.lerp(idle_wrist,rest)
		tip=tip.lerp(idle_tip,rest)
	elif state=="stun" or state=="dead":
		tip=wrist+d*blade*0.87+DOWN*27
	# Keep vertical stances easily readable against the body.
	if wrist.distance_squared_to(tip)<16.0:
		tip=wrist+RIGHT*14
	hilt_back=wrist.y<base.y-4.0 and state!="jump"


func _part(name:String, at:Vector2, angle:float=0.0, size:=Vector2.ONE, shade_amount:float=1.0) -> void:
	var art:Array=ART[name]
	var boost:=shade_amount+white*3.7
	c.draw_set_transform_matrix(rig*Transform2D(angle,size,0.0,at))
	c.draw_texture_rect(art[0],art[1],false,Color(boost,boost,boost,fade))
	c.draw_set_transform_matrix(rig)

func _bone(name:String, a:Vector2, b:Vector2, length:float, width:float, amount:float=1.0) -> void:
	var axis:=b-a
	_part(name,a,axis.angle()-PI/2,Vector2(width,maxf(axis.length()/length,0.19)),amount)

# Two-bone pose in the view plane. The pole vector specifies the side of
# the line to bend toward, and projected foreshortening limits the bend.
func _joint(a:Vector2,b:Vector2,length:float,pole:Vector2,limit:float) -> Vector2:
	var span:=b-a
	var perp:=Vector2(-span.y,span.x).normalized()
	if perp.dot(pole)<0: perp=-perp
	var bend:=sqrt(maxf(0.0,length*length-span.length_squared()*0.25))
	return (a+b)*0.5+perp*minf(limit,bend)

func _legs() -> void:
	for side in [-1.0,1.0]:
		var s:=float(side)
		var leading:=s>0
		var hip_socket:=hip+Vector2(s*5.6,s*0.85)
		var shift:=22.0+(3.5 if heavy else 0.0)+power*8.0
		if state=="dash": shift+=14.0
		var stance:=front*shift+Vector2(3.2+14*absf(heading.y),3.4)
		var foot:=stance*s+UP*6
		var toe_angle:=0.0
		if state=="run":
			var angle:=t*(15.5 if swift else (8.0 if heavy else 12.6))
			var lift:=maxf(0.0,s*cos(angle))
			foot=(front*stride*27.0+Vector2(2.0+9*absf(heading.y),3.5))*s+UP*(6.0+lift*15)
			toe_angle=lift*(0.34-0.45*stride*s)
		elif state=="dash" and not leading:
			toe_angle=0.65
			foot+=UP*8
		var knee:=_joint(hip_socket,foot,27.5,Vector2(1,-0.5),14.5 if leading else 7.0)
		if not leading and state!="run":
			knee.x-=2.0
		if airborne>0:
			var beat:=sin((p-0.16)*PI)
			var in_flight:=hip_socket+Vector2(26,-12-2*beat) if leading else hip_socket+Vector2(-15,23)
			var ankle:=in_flight+Vector2(-18+beat*4,24-3*beat) if leading else in_flight+Vector2(-19,19-5*beat)
			knee=knee.lerp(in_flight,airborne)
			foot=foot.lerp(ankle,airborne)
			toe_angle=lerpf(toe_angle,1.11 if leading else 1.94,airborne)
		var width:=1.13 if heavy else (0.91 if swift else 1.0)
		var value:=1.0 if leading else 0.67
		_bone("thigh",hip_socket,knee,26.0,width,value)
		_bone("greave",knee,foot,26.0,width,value)
		_part("boot",foot,toe_angle,Vector2(width,1.0),value)

func _arm(near:bool) -> void:
	var armed:=near!=hilt_back
	var side:=1.0 if armed else -1.0
	var socket:=rib+Vector2(side*(8.0+absf(heading.y)*3.0)*body_width,0.0).rotated(body_angle)
	var hand:=wrist
	if not armed:
		hand=hip+Vector2(-24,-6)+front*(stride*14.0-0.40*lean)
		if state=="charge" or heavy or state=="wind":
			hand=wrist-(tip-wrist).normalized()*10.5
		elif state=="jump":
			hand=hand.lerp(rib+Vector2(-41,26-6*sin(PI*p)),airborne)
		elif state=="dash":
			hand=rib+front*27+Vector2(6,17)
		elif cut or state=="thrust":
			hand=hand.lerp(rib+Vector2(-36,4),power)
		else: hand+=UP*8*power
	var reach:=socket.distance_to(hand)
	if reach>39.5:
		socket+=socket.direction_to(hand)*minf(8.0,reach-39.5)
	var elbow:=_joint(socket,hand,18.7,Vector2(-0.55,1),13.0)
	if state=="jump" and armed:
		elbow=elbow.lerp(socket.lerp(hand,0.49)+Vector2(1.3,0.3),airborne)
	var width:=1.13 if heavy else (0.85 if swift else 0.94)
	var amount:=1.0 if near else 0.83
	_bone("sleeve" if hero else "white_sleeve",socket,elbow,18,width,amount)
	_bone("bracer",elbow,hand,17.0,width,amount)
	if heavy:
		_part("pauldron",socket,body_angle-side*0.16,Vector2.ONE,amount)
	var holding:=armed or heavy or swift or state=="charge" or state=="wind"
	var angle:=(hand-elbow).angle()-PI/2
	if state=="jump" and not armed: angle-=airborne*0.53
	_part("glove" if holding else "hand",hand,angle,Vector2(width,width),amount)
	if swift and not armed:
		var end:=hand+Vector2(-31,-9)
		_stroke(hand,end,INK,3.4)
		_stroke(hand,end,WHITE,1.4)
		_stroke(hand+Vector2(-6,-6),hand+Vector2(-9,4),GOLD,2.8)

func _torso() -> void:
	var body_length:=rib.distance_to(hip)/29.0
	_part("doublet" if hero else "coat",rib,body_angle,Vector2(body_width,body_length))

func _head() -> void:
	var angle:=0.01+body_angle*0.33+0.10*heading.y
	if state=="jump": angle+=airborne*0.10
	if hero:
		var view:="nape" if heading.y< -0.71 else "profile"
		_part(view,head+DOWN*1.5,angle,Vector2(0.94,0.94))
		_part("collar",neck+DOWN*2,body_angle*0.85)
	else:
		var role:="guard"
		if swift:
			role="swift"
			_ribbon(head+Vector2(-9,-14),53,-16.0,4.0,CRIMSON,FLAME)
		elif heavy: role="heavy"
		_part(role,head+DOWN*1.5,angle)

func _show_sword() -> void:
	if hero:
		var start:=wrist+wrist.direction_to(tip)*7
		_stroke(start,tip,Color("281629"),7.3)
		var along:=wrist.direction_to(tip)
		var across:=along.orthogonal()
		_tri(tip-across*3.65,tip+across*3.65,tip+along*10,Color("281629"))
		_tri(tip-across*2.4,tip+across*2.4,tip+along*7,SUN)
		_tri(tip,tip+across*2.4,tip+along*7,WHITE)
	if hero and cut and not poke:
		_lumen()
	_weapon()
	var axis:=(tip-wrist).normalized()
	if hero:
		var cross:=axis.orthogonal()
		_stroke(wrist+axis*9,tip,Color("ffcf40"),2.2)
		_stroke(wrist+axis*9+cross,tip+cross,Color("fffeda"),1.0)
		var center:=wrist+axis*7
		for s in [-1.0,1.0]:
			var a:Vector2=center+cross*7.5*s
			_stroke(a,center+axis*3+cross*s*9.5,BRONZE,2.1)
			_stroke(a,center+axis*3+cross*s*9.5,PEARL,1.0)
		_disc(center,3.2,BRONZE)
		_disc(center,2.3,SUN)
		_disc(center,1.33,AZURE)
		_part("glove",wrist,axis.angle()-PI/2,Vector2(0.91,0.91))

func _lumen() -> void:
	var strength:=1.0-smoothstep(0.47,0.85,p)
	if strength<=0.005 or progress<0.03: return
	var tail:=maxf(0.0,progress-0.94)
	var a:=_wave(tail,radius)
	var b:=a
	for i in range(1,33):
		var u:=i/32.0
		var theta:=lerpf(tail,progress,u)
		var out:=_wave(theta,radius+2.7*u)
		var inside:=_wave(theta,radius-25*u)
		var bright:=Color("a6fff9",strength*u*0.79)
		var dim:=Color("10b4cf",strength*u*0.035)
		_strip(a,out,inside,b,bright,dim)
		a=out
		b=inside

func _strip(a:Vector2,b:Vector2,d:Vector2,e:Vector2,top:Color,low:Color) -> void:
	var u:=_tint(top)
	var v:=_tint(low)
	c.draw_primitive(PackedVector2Array([a,b,d,e]),PackedColorArray([u,u,v,v]),PackedVector2Array())


# A travelling fold runs from the pin at the shoulder to the outer gold hem.
# The outer cloth falls behind the body on takeoff and unfurls on the descent.
func _fold_point(anchor:Vector2,u:float,length:float,drop:float,v:float=0.0) -> Vector2:
	var a:=1.0-u
	var flow:=t*4.3-6.2*u+0.38*v
	var swell:=(6.0+7.0*airborne)*u*sin(flow)
	var lift:=airborne*(29.0*cos(p*PI)-6.0)
	var tail:=drop+lift-13*heading.y-10.0*airborne
	var x:=-length*(u*0.92+0.08*u*u)-v*(10.0*u-1.0)
	var y:=-20.0*a*u+u*u*tail+swell+v*(11+23*sin(u*PI*0.76))
	y+=6*airborne*sin(u*PI*2.4)*u
	if state=="dash": y-=7*u
	return anchor+Vector2(x,y)

func _ribbon(anchor:Vector2,span:float,drop:float,width:float,cloth:Color,rim:Color) -> void:
	var prev:=anchor
	var old:=width
	for i in range(1,17):
		var u:=i/16.0
		var point:=_fold_point(anchor,u,span,drop)
		var next:=width*(1.0-pow(u,4.0))*(0.85+0.15*cos(t*4.1-u*7))
		_strip(prev,point,point+DOWN*next,prev+DOWN*old,cloth,cloth.darkened(0.42))
		_stroke(prev,point,rim,1.0)
		prev=point
		old=next

func _sash() -> void:
	var knot:=hip+Vector2(-6,-9)
	var span:=(82.0 if swift else 67.0)+lean
	_ribbon(knot,span,-5.0,8.1,RED,CRIMSON)
	_ribbon(knot+DOWN*4,span*0.82,9.0,5.4,CRIMSON,FLAME)

func _cape() -> void:
	var knot:=neck+Vector2(-5,-3)
	var span:=69.0+lean*0.86+airborne*12
	_ribbon(knot,span*1.55,-13.0,6.0,BLUE,SUN)
	_ribbon(knot+DOWN*2,span*1.31,-2.0,4.9,AZURE,BLUE)
	var top:=knot
	var crest:=knot+DOWN*2
	var fold_edge:=knot+DOWN*5
	var border:=knot+DOWN*9
	var hem:=knot+DOWN*11
	var strip:=PackedVector2Array()
	var braid:=PackedVector2Array()
	var lip:=PackedVector2Array()
	var ridge:=PackedVector2Array()
	for i in range(1,25):
		var u:=i/24.0
		var depth:=1.0-0.23*pow(u,5)
		var a:=_fold_point(knot,u,span,10)
		var b:=_fold_point(knot,u,span,10,0.22*depth)
		var d:=_fold_point(knot,u,span,10,0.43*depth)
		var e:=_fold_point(knot,u,span,10,0.86*depth)
		var f:=_fold_point(knot,u,span,10,depth)
		var sunlit:=0.52+0.39*sin(10*u-t*4.3)
		var shine:=Color("376aff").lerp(Color("142aa9"),sunlit)
		var shade_blue:=Color("1422a6").lerp(Color("08134d"),sunlit)
		_strip(top,a,b,crest,Color("438fff"),shine)
		_strip(crest,b,d,fold_edge,shine,Color("102bbd"))
		_strip(fold_edge,d,e,border,Color("1235db"),shade_blue)
		_strip(border,e,f,hem,shade_blue,Color("07163d"))
		lip.append(f)
		ridge.append(a)
		strip.append(e)
		if i>6 and i<23:
			var peak:=e.lerp(d,0.16+0.45*pow(absf(sin((u-0.25)*PI*4.5)),4))
			braid.append(peak)
			if i==9 or i==14 or i==19:
				_disc(peak,1.45,PEARL)
		top=a
		crest=b
		fold_edge=d
		border=e
		hem=f
	c.draw_polyline(lip,_tint(GOLD),1.9,true)
	c.draw_polyline(strip,_tint(PEARL),1.05,true)
	c.draw_polyline(ridge,_tint(Color("709dff")),1.3,true)
	c.draw_polyline(braid,_tint(GOLD),1.24,true)
	# The embroidered star bends with the silk.
	var star:=_fold_point(knot,0.39,span,10,0.37)
	for j in 8:
		var spoke:=Vector2.from_angle(TAU*j/8.0)
		var radius_px:=7.0 if j%2==0 else 4.0
		_tri(star+spoke.orthogonal()*1.4,star+spoke*radius_px,star-spoke.orthogonal()*1.4,SUN)
	_disc(star,2.1,PEARL)
	# A folded point and a second sash streaming from the belt.
	_tri(top,hem,hem+Vector2(-10,-4),Color("1426a1"))
	_stroke(hem,hem+Vector2(-10,-4),SUN)
	_ribbon(hip+UP*6,46+lean,5.0,4.5,BLUE,GOLD)

func _skyward() -> void:
	var dive:=smoothstep(0.64,0.98,p)
	if dive<=0: return
	var prev:=wrist+Vector2.from_angle(-2.304)*73
	for i in range(1,25):
		var u:=float(i)/24
		var a:=wrist+Vector2.from_angle(-2.304+dive*3.124*u)*73
		_tri(wrist,prev,a,Color(glow,u*dive*0.28))
		_stroke(prev,a,Color(glow,u*dive),7.1)
		_stroke(prev,a,Color(WHITE,u*dive),3.1)
		prev=a

func _speed_lines() -> void:
	for i in 5:
		var a:=hip+Vector2(-9,-i*6)
		var b:=a-front*(78+17*sin(i*8+t*7))
		_tri(a+DOWN*2,b,a+UP*2.2,Color(glow,0.36))
		_stroke(a,b,Color(glow,0.42),1.1)

func _sparks() -> void:
	for i in 9:
		var a:=rib+Vector2(sin(i*8.0)*33*p,-p*(34+36*cos(4.0*i)))
		_stroke(a,a-UP*4,glow,2.0)

func _weapon() -> void:
	if cut and not poke:
		_swing_arc()
	if poke and (state=="strike" or state=="thrust"):
		var value:=power*(1.0-smoothstep(0.24,0.90,p)) if not hero else power
		var end:=(base-front*lean)+front*radius
		var normal:=front.orthogonal().normalized()
		for i in [-1,1]:
			_tri(base+normal*(i*15),base,end,Color(glow,0.39*value))
			_stroke(base+normal*(i*6),end,Color(glow,0.8*value),1.6)
		_stroke(wrist,end,Color(WHITE,value),3.5)
		_shine(end,Vector2(30,23),Color(glow,value))
	var axis:=(tip-wrist).normalized()
	var edge:=axis.orthogonal()
	var guard:=wrist+axis*7
	var pommel:=wrist-axis*10
	var width:=4.0 if heavy else (1.65 if swift else 2.05)
	var metal:=SUN if hero else Color("a8a1b5")
	_stroke(guard,pommel,NIGHT,5.0)
	_stroke(guard,pommel,Color("976439"),2.1)
	_stroke(pommel,pommel+axis*2,GOLD,4.0)
	var taper:=tip-axis*10
	_stroke(guard,tip,BRONZE if hero else NIGHT,width*2+1.6)
	_poly(guard-edge*width,taper-edge*width,tip,guard+edge*width,metal)
	_poly(guard+edge*width,taper+edge*width*0.8,tip,guard,Color("ed9f1b") if hero else WHITE)
	_stroke(guard+edge*width,taper+edge*width*0.8,WHITE,1.2)
	_stroke(taper+edge*width*0.8,tip,WHITE,1.1)
	var span:=10.0 if heavy else 7.0
	_stroke(guard-edge*span,guard+edge*span,NIGHT,4.8)
	_stroke(guard-edge*span,guard+edge*span,GOLD,2.7)
	_disc(guard,2.6,PEARL)
	if state=="recover" and p>0.14 and p<0.68:
		_shine(tip,Vector2(16,6),Color(GOLD,0.72))
		for i in 3:
			var spark:=fposmod(p*5.1+i*0.39,1.0)
			var pos:=tip+Vector2((i-1)*spark*13,-sin(spark*PI)*8)
			_stroke(pos,pos+Vector2(1,2),Color(PEARL,1.0-spark),1.4)
	elif anticipation>0.0 or power>0.1:
		var alpha:=maxf(anticipation,power)
		_stroke(guard,tip,Color(glow,alpha*0.3),width*3.1)
		_shine(tip,Vector2(20,18),Color(glow,alpha))
		var size:=alpha*(6.0+3.0*sin(21*t))
		_stroke(tip-RIGHT*size,tip+RIGHT*size,Color(WHITE,alpha))
		_stroke(tip+UP*size,tip+DOWN*size,Color(WHITE,alpha))
		_disc(tip,1.6,WHITE)

func _wave(u:float,r:float) -> Vector2:
	# Counteracting the body lean keeps the impact rim aligned with the hitbox.
	return _point(u,r)-front*lean

func _swing_arc() -> void:
	var alpha:=1.0-smoothstep(0.47,0.85,p)
	if state=="strike": alpha=1.0-smoothstep(0.17,0.64,p)
	if alpha<=0.001 or progress<=0.005: return
	var count:=28 if spin else 18
	var tail:=maxf(0.0,progress-0.82)
	var r:=radius
	var prev:=_wave(tail,r)
	var inside:=prev
	var prev_glow:=prev
	for i in range(1,count+1):
		var u:=float(i)/count
		var angle:=lerpf(tail,progress,u)
		var end:=_wave(angle,r)
		var inner:=_wave(angle,r-31.0*u)
		var middle:=_wave(angle,r-10.0*u)
		_poly(inside,prev,end,inner,Color(glow,alpha*u*0.24))
		_poly(prev_glow,prev,end,middle,Color(glow,alpha*u*0.61))
		_stroke(prev,end,Color(Color("008496") if hero else CRIMSON,alpha*u*0.40),10.0*u)
		_stroke(prev,end,Color(glow,alpha*u*0.76),7.0*u)
		_stroke(prev,end,Color(WHITE,alpha*sqrt(u)),1.1+2.6*u)
		_stroke(inside,inner,Color(glow,alpha*u*0.69),1.2)
		if i%8<5:
			_stroke(_wave(lerpf(tail,progress,u-1.0/count),r+7),_wave(angle,r+7),Color(glow,alpha*u*0.75),1.6)
		prev=end
		prev_glow=middle
		inside=inner
	var gap:=tip.distance_to(prev)
	if gap>6 and (state=="strike" or p<0.66):
		var normal:=(prev-tip).normalized().orthogonal()
		var w:=minf(10.0,gap*0.21)
		_tri(tip+normal*w,tip-normal*w,prev,Color(glow,alpha*0.31))
		_tri(tip+normal*w*0.38,tip-normal*w*0.38,prev,Color(glow,alpha*0.7))
		_stroke(tip,prev,Color(WHITE,alpha*0.91),1.7)
	_shine(prev,Vector2(24,24),Color(glow,alpha))
