extends RefCounted
## Fully procedural paper-cut swordsmen. Coordinates are relative to the fighter's
## feet; the same projected vector drives the hand, sword tip and trail.

const NIGHT := Color("071420")
const INK := Color("102439")
const GOLD := Color("ecb55d")
const PEARL := Color("fff0bb")
const WHITE := Color("f3ffff")
const UP := Vector2.UP
const DOWN := Vector2.DOWN
const RIGHT := Vector2.RIGHT
const K := 0.595
# Light, midtone, shade, folded fabric, luminous edge, scarf.
const SWATCH := {
	"hero":[Color("fff7da"),Color("b7dbd7"),Color("487081"),Color("203552"),Color("63fffd"),Color("00bed4")],
	"guard":[Color("ff9f5c"),Color("d54827"),Color("851f22"),Color("431e31"),Color("ff9951"),Color("fc4726")],
	"swift":[Color("ffb6cb"),Color("c55290"),Color("7c285f"),Color("351e45"),Color("ff75c0"),Color("e72a88")],
	"heavy":[Color("ffe199"),Color("e29c3c"),Color("925020"),Color("412638"),Color("ffbf4f"),Color("ce3726")],
	"boss":[Color("ffbd6d"),Color("d93e25"),Color("821e2e"),Color("381c31"),Color("ff6a36"),Color("f32e1f")],
	"broken":[Color("ffadd6"),Color("b143a2"),Color("6b2376"),Color("341748"),Color("f07bff"),Color("e738d8")]
}

var c:Node2D
var halo:Texture2D
var light:Color
var mid:Color
var shade:Color
var fold:Color
var glow:Color
var silk:Color
var fade:float
var white:float
var big:bool
var heavy:bool
var hero:bool
var swift:bool
var rear:bool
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
var final_form:bool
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

# Bands of varying width, used for the fabric, sleeves and greaves.
func _band(a:Vector2,b:Vector2,w1:float,w2:float,color:Color) -> void:
	var n:=(b-a).orthogonal().normalized()
	_poly(a+n*w1,b+n*w2,b-n*w2,a-n*w1,color)

func _project(a:Vector2) -> Vector2:
	return Vector2(a.x,K*a.y)

func paint(canvas:Node2D,f:Dictionary,time:float) -> void:
	c=canvas
	var k:String=f.kind
	hero=k=="hero"
	big=k=="boss"
	swift=k=="swift"
	heavy=k=="heavy"
	final_form=big and f.phase==2
	var colors:Array=SWATCH["broken" if final_form else k]
	light=colors[0]
	mid=colors[1]
	shade=colors[2]
	fold=colors[3]
	glow=colors[4]
	silk=colors[5]
	var scale:=1.045 if hero else 1.0
	if big: scale=1.24
	elif heavy: scale=1.085
	elif swift: scale=0.93
	state=f.state
	p=clampf(f.p,0,1)
	t=time+(0.0 if hero else (1.1 if swift else (2.3 if big else (3.7 if heavy else 5.0))))
	white=clampf(f.flash*0.89,0.0,1.0)
	fade=1.0-smoothstep(0.12,0.94,p) if state=="dead" else 1.0
	var facing:Vector2=f.dir
	var sign_x:=1.0 if facing.x>=0 else -1.0
	heading=Vector2(absf(facing.x),facing.y).normalized()
	if heading.is_zero_approx(): heading=RIGHT
	front=_project(heading)
	rear=heading.y< -0.42
	c.draw_set_transform(f.origin-Vector2(0,f.z),0,Vector2(sign_x,1)*scale)
	_configure(f,scale)
	if hero:
		_shine(neck,Vector2(44,42),Color(glow,0.19))
	if final_form or state=="phase":
		_aura()
	_cloak()
	_streamers()
	if state=="dash":
		_speed_lines()
	if hilt_back:
		_weapon()
	_legs()
	_arms(false)
	_coat()
	_arms(true)
	_mask()
	if not hilt_back:
		_weapon()
	if state=="dead":
		_sparks()
	c.draw_set_transform(Vector2.ZERO)

func _configure(f:Dictionary,scale:float) -> void:
	var gait:=sin(t*(15.5 if swift else (8.0 if heavy or big else 12.6)))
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
		"charge","wind","hold":
			anticipation=1.0 if state=="hold" else smoothstep(0.0,0.74,p)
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
		"phase":
			crouch=10.0*(1.0-smoothstep(0.1,0.5,p))-6.0*sin(PI*p)
			lean=-7.0*sin(PI*p)
		"dead":
			crouch=25.0*smoothstep(0.0,0.85,p)
			lean=17.0*p
	if big or heavy: crouch+=2.0
	hip=DOWN*(crouch-30.0)+front*lean*0.38
	rib=hip+UP*(21.0+breath*1.15-crouch*0.21)+front*lean*0.62
	neck=rib+UP*4+front*1.8
	head=neck+UP*9.5+front*(3.4+lean*0.2)
	base=rib+DOWN*9
	if state=="land": base+=DOWN*8
	_plan_sword()

func _angle(u:float) -> Vector2:
	return _project(heading.rotated((u-0.5)*sweep*turn))

func _point(u:float,r:float) -> Vector2:
	return base+_angle(u)*r+DOWN*((u-0.5)*(0.0 if spin else 18.0))

func _plan_sword() -> void:
	var d:=front
	var blade:=65.0 if big else (53.0 if heavy else (41.0 if swift else 56.0))
	var cross:=Vector2(absf(heading.y),-heading.x*K)
	var lateral:=pow(absf(heading.y),3.0)
	wrist=base+d*19+RIGHT*(3.0+14.0*lateral)+DOWN*5
	var idle_wrist:=wrist
	tip=wrist+(d+cross*0.44+UP*(0.31+0.05*sin(3.8*t)))*blade
	if big or heavy:
		tip=wrist+(d*0.79+cross*0.3+UP*0.88)*blade
	var idle_tip:=tip
	var rest:=0.0
	if state=="run" or state=="dash":
		wrist=base+d*9+RIGHT*(4+11*lateral)+DOWN*(4+stride*3)
		tip=wrist+(d*0.88+cross*0.33+DOWN*0.27)*blade
		if state=="dash" or swift:
			wrist=base-d*12+DOWN*5
			tip=wrist-d*blade-RIGHT*10+UP*7
	elif state=="jump" or state=="phase":
		wrist=base+RIGHT*17+UP*23
		tip=wrist+Vector2(-27,-blade*0.94)
	elif state=="charge" or (anticipation>0.0 and poke):
		wrist=idle_wrist.lerp(base-front*9+RIGHT*4+DOWN*7,anticipation)
		tip=idle_tip.lerp(wrist+d*blade*1.18,anticipation)
	elif anticipation>0.0:
		wrist=idle_wrist.lerp(_point(0,23),anticipation)
		tip=idle_tip.lerp(_point(0,blade+23),anticipation)
	elif cut or state=="thrust" or state=="recover":
		if poke:
			wrist=base+d*lerpf(-6.0,29.0,progress)
			tip=wrist+d*blade*1.13
		else:
			wrist=_point(progress,25)
			tip=_point(progress,minf(radius,blade+43.0))
		if state=="recover":
			# Blade dips toward the stones throughout the counterattack window.
			var drop:=smoothstep(0.0,0.20,p)
			wrist=wrist.lerp(base+Vector2(14,10)+d*6,drop)
			tip=tip.lerp(Vector2(wrist.x+blade*0.85,-2),drop)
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
	hilt_back=wrist.y<base.y-4.0 and not (state=="jump" or state=="phase")

func _legs() -> void:
	var running:=state=="run"
	var spread:=15.5+(4.0 if big or heavy else 0.0)
	if state=="dash": spread+=12.0
	spread+=6.0*power
	for i in [-1.0,1.0]:
		var sign_leg:=float(i)
		var fore:=sign_leg>0
		var offset:=front*spread+Vector2(3+14*absf(heading.y),3)
		if running:
			offset=front*(21.5*stride)+Vector2(3+9*absf(heading.y),2)
		var foot:=offset*sign_leg
		if running:
			var period:=t*(15.5 if swift else (8.0 if heavy or big else 12.6))
			foot+=UP*maxf(0.0,sign_leg*cos(period))*11.0
		foot+=jump*(Vector2(-14,-9) if not fore else Vector2(-7,-13))
		var start:=hip+RIGHT*sign_leg*5
		var knee:=start.lerp(foot,0.51)+front*(6.0+lean*0.25+jump*6.0)+RIGHT*sign_leg*5.3+UP*(2.8+4.0*jump)
		var ankle:=foot+UP*4
		var trouser:=fold if fore else NIGHT
		var width:=1.22 if heavy or big else 1.0
		var heel:=foot-RIGHT*3
		var toe:=foot+front*7+RIGHT*4
		_poly(heel+UP*6,heel+DOWN,toe+DOWN,toe+UP*2.7,NIGHT)
		_tri(heel+UP*5,toe+UP*3,ankle+UP*3,shade if big or heavy else Color("815246"))
		_stroke(heel,toe,Color("6e5541") if fore else INK,1.3)
		_band(knee,ankle,5.5*width,3.1*width,NIGHT)
		_band(knee,ankle,4.5*width,2.6*width,shade if fore else fold)
		_band(knee+RIGHT*2,ankle+RIGHT*1,1.5,0.6,mid if fore else shade)
		var brace:=knee.lerp(ankle,0.46)
		_stroke(brace-Vector2(3,1),brace+Vector2(3,1),GOLD if heavy else Color("a78361"),1.5)
		_band(start,knee,8.7*width,7.9*width,NIGHT)
		_band(start,knee,7.5*width,6.5*width,trouser)
		_tri(start+UP*3,knee+Vector2(6,-5),knee+Vector2(-2,2),shade.darkened(0.28) if fore else fold)
		_tri(start,knee-UP*4,knee-RIGHT*4,NIGHT)
		if heavy or big:
			_poly(knee+UP*8,knee+RIGHT*8,knee+DOWN*7,knee-RIGHT*7,shade if fore else fold)
			_tri(knee+UP*8,knee+RIGHT*8,knee+DOWN*3,mid)
			_stroke(knee-RIGHT*6,knee+UP*8,light,1.4)
		elif fore:
			_stroke(knee+Vector2(-5,2),knee+Vector2(5,5),shade,1.5)

func _arms(near:bool) -> void:
	var side:=1.0 if near else -1.0
	var pauldron:=big or heavy
	var w:=1.36 if pauldron else (0.83 if swift else 1.0)
	var shoulder:=rib+Vector2(side*(9+absf(heading.y)*4),side*2.0)+UP
	var armed:=near!=hilt_back
	var hand:=wrist
	if not armed:
		hand=hip+Vector2(-20,-6)+front*(stride*-11+lean*-0.55)
		if not near: hand+=Vector2(0,-4)
		if (pauldron or anticipation>0) and state!="phase":
			hand=wrist-(tip-wrist).normalized()*8.0
		if state=="jump" or state=="phase":
			hand=shoulder+Vector2(-21,-6)
		else:
			hand+=Vector2(-4*power,-10*power)
	var bone:=hand-shoulder
	var bend:=sqrt(maxf(0.0,210.0-bone.length_squared()*0.25))
	var angle:=bone.orthogonal().normalized()
	if angle.y<0: angle=-angle
	var elbow:=shoulder.lerp(hand,0.5)+angle*bend
	if shoulder.distance_squared_to(hand)<18.0:
		elbow=shoulder+Vector2(-9,11)
	var sleeve:=mid if near else shade
	var leather:=Color("74444c") if near else fold
	_band(shoulder,elbow,7.7*w,7.8*w,NIGHT)
	_band(shoulder,elbow,6.5*w,6.6*w,sleeve)
	_band(shoulder+RIGHT*2,elbow,2.5*w,3*w,shade)
	_band(elbow,hand,5.1*w,3.6*w,NIGHT)
	_band(elbow,hand,4.1*w,2.6*w,leather)
	_band(elbow+UP,hand+UP,1.9*w,1.2*w,shade if pauldron else Color("bd8564"))
	var cuff:=elbow.lerp(hand,0.67)
	_band(elbow.lerp(hand,0.18),cuff,4.7*w,4.3*w,fold)
	_band(elbow.lerp(hand,0.18)+UP*2,cuff+UP*2,1.2*w,1*w,mid)
	_band(elbow.lerp(hand,0.61),elbow.lerp(hand,0.76),4.3*w,4.2*w,GOLD)
	var outer:=shoulder+RIGHT*side*w*8
	var peak:=shoulder+UP*w*6
	var inner:=shoulder-RIGHT*side*w*4
	var lip:=outer+DOWN*w*7-RIGHT*side
	_poly(peak,outer,lip,inner+DOWN*w*6,shade)
	_tri(peak,outer,inner+DOWN*w*6,sleeve)
	_stroke(peak,outer,light,1.45)
	if pauldron:
		_tri(outer,outer+Vector2(side*5,-8),peak,light)
		_stroke(lip+UP*2,inner+DOWN*w*3,GOLD,1.7)
		_stroke(lip+DOWN,inner+DOWN*w*6,mid,2.0)
		if big:
			_tri(outer,outer+Vector2(side*9,-13),peak-RIGHT*side*2,fold)
			_stroke(outer+Vector2(side*9,-13),peak,glow,1.75)
	_disc(hand,4.3*w,NIGHT)
	_disc(hand+UP*1.4,3.0*w,fold if armed else leather)
	if swift and not armed:
		var dagger:=hand+Vector2(-21,-8)
		_tri(hand+UP*2,dagger,hand+DOWN*2,Color("b1becd"))
		_stroke(hand+UP*2,dagger,PEARL)

func _coat() -> void:
	var width:=1.25 if heavy or big else (0.86 if swift else 1.0)
	var l:=rib+Vector2(-12*width,-3)
	var r:=rib+Vector2(12*width,-1)
	var a:=hip+Vector2(-9*width,0)
	var b:=hip+Vector2(9*width,1)
	var kick:=front*(-7.0-lean*0.8)+DOWN*2*sin(t*4.0)
	var tail:=a+Vector2(-10,13)+kick
	var tip_gown:=hip+Vector2(1,15)+kick*0.44
	var fringe:=b+Vector2(6,9)+kick*0.3
	_poly(a,b,fringe,tail,fold)
	_poly(a,hip,tip_gown,tail,shade)
	_tri(a,a+RIGHT*7,tail,mid)
	_tri(a+RIGHT*7,tip_gown,tail+RIGHT*5,fold)
	_tri(b,hip,fringe,mid)
	_stroke(tail+RIGHT*3,tip_gown,GOLD,1.1)
	if big or heavy:
		_stroke(a.lerp(tail,0.53),hip.lerp(tip_gown,0.57),mid,2.2)
		_stroke(b.lerp(fringe,0.6),hip.lerp(tip_gown,0.55),GOLD,1.9)
	_poly(l,r,b,a,fold)
	_poly(l,r,b+UP*6,a+UP*5,shade)
	_tri(l,r,b+UP*6,mid)
	_tri(l+DOWN*2,r.lerp(l,0.3),a+UP*6,light if hero else mid)
	_tri(l,l+DOWN*11,a+RIGHT*4,shade)
	_stroke(l+RIGHT*4,b+UP*6,fold,3.3)
	_stroke(r,a+UP*4,INK,4.8)
	_stroke(r+UP,a+UP*7,GOLD,1.35)
	_stroke(a+UP*3,b+UP*3,NIGHT,7.8)
	_stroke(a+UP*1,b+UP*1,GOLD,1.35)
	var buckle:=hip+front*5+UP*2
	_tri(buckle+UP*5,buckle+Vector2(-4,1),buckle+RIGHT*4,PEARL)
	_tri(buckle+DOWN*4,buckle+Vector2(-4,1),buckle+RIGHT*4,GOLD)
	_disc(buckle,1.5,glow)
	# Scarf knot and layered folded collar.
	_poly(neck+Vector2(-14,-4),neck+Vector2(12,-2),neck+Vector2(9,8),neck+Vector2(-9,6),shade)
	_poly(neck+Vector2(-15,-6),neck+Vector2(12,-4),neck+Vector2(9,5),neck+Vector2(-11,1),silk)
	_stroke(neck+Vector2(-13,-5),neck+Vector2(10,-2),glow,2.2)
	_stroke(neck+Vector2(-10,2),neck+Vector2(8,6),glow,1.2)
	var pin:=neck+Vector2(-10,2)
	_disc(pin,3.8,GOLD)
	_disc(pin+UP*0.8,1.8,PEARL)

func _mask() -> void:
	var helmet:=heavy or big
	var crown:=head+Vector2(-2,-13)
	var jaw:=head+front*5.0+DOWN*9
	var left:=head+Vector2(-10,-1)
	var right:=head+Vector2(10,-2)
	_poly(crown,right,jaw,left,NIGHT)
	_tri(crown,right,left,fold)
	if not rear:
		var nose:=head+front*7+DOWN*3
		var face:=Color("f1c092") if hero or swift else (PEARL if not helmet else Color("526276"))
		_tri(left+DOWN*2,right+DOWN*2,jaw,face.darkened(0.36))
		_poly(head+Vector2(-6,-3),right+UP,right+DOWN*6,jaw,face)
		if helmet:
			_poly(left+DOWN*2,right+DOWN*2,nose+DOWN*3,jaw,NIGHT)
			_stroke(nose+UP*5,jaw,shade,2.6)
		var eye:=nose+Vector2(-2,-1.4)
		_stroke(eye+Vector2(-3,-1),eye+RIGHT*1.5,NIGHT,3.5)
		_stroke(eye+Vector2(-3,-1),eye+RIGHT*1.5,glow,1.25)
		if absf(heading.y)>0.59:
			_stroke(eye+Vector2(3,0),eye+Vector2(6,-1),NIGHT,3.3)
			_stroke(eye+Vector2(3,0),eye+Vector2(6,-1),glow,1.25)
		if swift or hero:
			_tri(head+Vector2(-6,3),jaw+DOWN*2,nose+Vector2(2,2),INK)
		_shine(eye,Vector2(13,7),Color(glow,0.45))
	if helmet:
		var fan:=crown+UP*(5 if not big else 9)+front*4
		_poly(fan,right,head+DOWN*2,left,shade)
		_tri(fan,right,head+DOWN*2,mid)
		_tri(fan,head+DOWN*2,left,fold)
		_stroke(fan,head+DOWN*2,light,1.7)
		_stroke(fan,left,light,1.4)
		_tri(left,left+Vector2(-4,10),left+RIGHT*6,shade)
		_stroke(left+Vector2(-4,10),left+RIGHT*6,mid,1.6)
		if big:
			for s in [-1,1]:
				var root:=head+Vector2(s*6,-5)
				var bend:=head+Vector2(s*16,-11)
				var point:=head+Vector2(s*18,-24)
				_tri(root,bend+DOWN*2,bend+UP*5,mid)
				_tri(bend+DOWN*2,bend-RIGHT*s*5,point,light)
				_stroke(bend+DOWN*2,point,glow)
				_stroke(bend+DOWN*2,root,glow,1.8)
			_shine(head+UP*4,Vector2(20,9),Color(glow,0.6))
	elif hero or swift:
		# Swept spikes and a high, ribbon-bound ponytail.
		var hair:=Color("75a5b6") if hero else Color("271c39")
		var rim:=Color("efffff") if hero else Color("ff9dc2")
		var band:=head+Vector2(-9,-9)
		var lock:=band+Vector2(-9,-5+sin(6*t)*1.4)
		_tri(band+RIGHT*5,lock+UP*4,lock+Vector2(-2,6),shade)
		_tri(band+UP*3,lock+UP*3,lock+Vector2(-7,3),hair)
		_stroke(lock+UP*3,band+UP*2,rim,1.4)
		if swift:
			_tri(lock,lock+Vector2(-5,-4),lock+Vector2(-23,8*sin(t*7)),hair)
		_stroke(band+Vector2(2,-3),band+Vector2(-2,3),GOLD,2.5)
		_poly(crown,right+UP*3,head+Vector2(-1,1),left+DOWN*6,hair)
		_tri(crown,crown+Vector2(-11,-3),left+DOWN*5,hair)
		_tri(left+DOWN*4,left+Vector2(-8,2),crown,hair)
		_tri(crown,crown+Vector2(7,-3),right+DOWN*6,hair)
		_tri(crown,right+Vector2(4,2),head+Vector2(6,-1),hair)
		_tri(crown,head+Vector2(-2,6),head+Vector2(6,-4),hair)
		if hero:
			_tri(crown+Vector2(-11,-3),right+UP*3,left+RIGHT*2,mid)
			_tri(crown+Vector2(7,-3),right+Vector2(4,2),crown+UP,WHITE)
			_tri(crown+UP,head+Vector2(4,-3),right+UP*4,Color("c2eef4"))
			_tri(crown+Vector2(-7,-1),head+Vector2(-8,3),head+Vector2(-3,-4),shade)
			_stroke(band+Vector2(-3,-4),band+Vector2(-4,1),glow,1.9)
		_stroke(crown+Vector2(-8,-1),crown,rim,1.4)
		_stroke(crown,right+UP*3,rim,1.5)
		_stroke(left+Vector2(-4,2),left+Vector2(3,-2),rim,1.1)
		if swift:
			_stroke(head+Vector2(-11,-2),head+Vector2(10,-3),silk,3.1)
		if rear:
			_tri(left+DOWN*4,right+DOWN*5,head+DOWN*10,hair)
			_stroke(left+DOWN*3,head+DOWN*7,rim)
	else:
		# The guard wears a peaked vermilion hood and a porcelain mask.
		var peak:=crown+Vector2(-5,-3)
		_poly(peak,right+UP*2,left+DOWN*8,left-RIGHT*4,shade)
		_tri(peak,right+UP*2,left-RIGHT*4,mid)
		_stroke(peak,right+UP*2,light,1.6)
		_stroke(left-RIGHT*4,peak,light,1.5)
		if rear:
			_tri(left-RIGHT*4,right+UP*2,head+DOWN*9,shade)
		else:
			_stroke(right+UP*2,left+DOWN*8,light,1.2)

func _cloth_point(start:Vector2,u:float,span:float,offset:float) -> Vector2:
	var wind:=8.0 if state=="dash" or state=="run" else 4.5
	var drop:=(0.0 if state=="dash" else 10.0)-front.y*17.0
	if state=="jump": drop+=20.0*cos(PI*p)
	return start+Vector2(-u*span,u*(drop+offset+wind*sin(t*5.5-7*u+offset*0.1))-5.0*sin(PI*u))

func _cloak() -> void:
	if swift: return
	var knot:=neck+Vector2(-7,0)
	var span:=(47.0 if hero else 38.0)+lean*0.9+(10.0 if big else 0.0)
	var prev:=knot
	var low:=knot+DOWN*13
	for i in range(1,8):
		var u:=float(i)/7
		var now:=_cloth_point(knot,u,span,7)
		var edge:=now+DOWN*((17 if not big else 32)+sin(u*PI)*6)*minf(1.0,2*(1-u))+RIGHT*4
		var base_color:=Color("108fa5") if hero else shade
		_poly(prev,now,edge,low,base_color)
		_tri(prev,low,edge,Color("125877") if hero else fold)
		_stroke(prev,now,silk,2.1)
		_stroke(low,edge,GOLD if hero else mid,1.4)
		if i==3 or i==5:
			_tri(low,edge,low+Vector2(-13,7 if big else 3),base_color)
		prev=now
		low=edge

func _streamers() -> void:
	var anchor:=neck+Vector2(-8,0)
	var distance:=44.0+lean*1.1+(10.0 if hero or big else 0.0)
	if heavy: distance*=0.6
	for j in range(2):
		var prev:=anchor
		var width:=6.0 if j==0 else 3.0
		for i in range(1,9):
			var u:=float(i)/8.0
			var point:=_cloth_point(anchor,u,distance*(1.0 if j==0 else 0.85),-9.0 if j==0 else 4.0)
			var next:=width*(1.0-u*u*u)
			_poly(prev,point,point+DOWN*next,prev+DOWN*width,silk if j==0 else mid)
			_stroke(prev,point,glow,1.45)
			prev=point
			width=next

func _aura() -> void:
	_shine(rib,Vector2(69,86),Color(glow,0.25))
	for i in 9:
		var u:=fposmod(t*0.82+i*0.37,1.0)
		var a:=Vector2((22+12*sin(7*i))*cos(i*4+t),-15-u*88)
		_tri(a+RIGHT*2,a-RIGHT*2,a+Vector2(sin(5*t+i)*4,-14),Color(glow,0.85*sin(u*PI)))
		_shine(a,Vector2(12,16),Color(glow,0.4*sin(u*PI)))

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
	var width:=5.4 if big else (4.0 if heavy else (1.65 if swift else 2.2))
	var metal:=Color("76adc9") if hero else Color("a8a1b5")
	_stroke(guard,pommel,NIGHT,5.0)
	_stroke(guard,pommel,Color("976439"),2.1)
	_stroke(pommel,pommel+axis*2,GOLD,4.0)
	if big:
		var fracture:=guard.lerp(tip,0.55)
		var floating:=fracture+axis*(4.5+1.3*sin(t*8.0))
		_poly(guard+edge*width,fracture+edge*width,fracture-edge*width-axis*4,guard-edge*width,fold)
		_tri(guard-edge*width,fracture-edge*width-axis*4,guard+edge*width,mid)
		_stroke(guard+edge*width,fracture+edge*width,PEARL,1.4)
		_stroke(fracture+edge*width,fracture-edge*width-axis*4,glow,2.4)
		var base_tip:=tip-axis*13
		_poly(floating+edge*width,base_tip+edge*width*0.83,tip,floating-edge*width-axis*4,shade)
		_tri(floating-edge*width-axis*4,base_tip-edge*width*0.82,tip,mid)
		_stroke(floating+edge*width,floating-edge*width-axis*4,glow,2.4)
		_stroke(floating-edge*width-axis*4,tip,glow,1.6)
		_stroke(floating+edge*width,base_tip+edge*width*0.83,PEARL,1.8)
		_stroke(base_tip+edge*width*0.83,tip,PEARL,1.5)
		_shine(fracture,Vector2(22,22),Color(glow,0.92))
	else:
		var taper:=tip-axis*10
		_stroke(guard,tip,NIGHT,width*2+1)
		_poly(guard-edge*width,taper-edge*width,tip,guard+edge*width,metal)
		_poly(guard+edge*width,taper+edge*width*0.8,tip,guard,WHITE)
		_stroke(guard+edge*width,taper+edge*width*0.8,WHITE,1.2)
		_stroke(taper+edge*width*0.8,tip,WHITE,1.1)
	var span:=10.0 if big or heavy else 7.0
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
		if state=="hold": alpha=0.22+0.78*smoothstep(0.43,0.89,p)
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
		_stroke(prev,end,Color(glow,alpha*u*0.34),9.0*u)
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

