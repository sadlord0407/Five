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
const BRONZE := Color("884418")
const SUN := Color("ffd657")
const BLUE := Color("1331c4")
const AZURE := Color("216bff")
const RED := Color("dc0927")
const CRIMSON := Color("890624")
const FLAME := Color("ff4f33")
const VELVET := Color("4a0424")
const SWATCH := {
	"hero":[Color("476695"),Color("253755"),Color("121e39"),Color("0a1128"),Color("85fffa"),BLUE],
	"guard":[Color("fff8e5"),Color("eee8da"),Color("b29e9a"),Color("4a3451"),Color("ff8140"),RED],
	"swift":[Color("ffffef"),Color("f6edeb"),Color("bc9aab"),Color("461938"),Color("ff5b76"),RED],
	"heavy":[Color("fff7d7"),Color("fff6e9"),Color("ae8a68"),Color("5a3540"),Color("ff7424"),CRIMSON],
	"boss":[Color("ffcf56"),FLAME,CRIMSON,VELVET,Color("ff372a"),RED],
	"broken":[Color("fff6bd"),FLAME,CRIMSON,VELVET,Color("ffb621"),RED]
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
var twist:float
var tilt:float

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
	var scale:=1.125 if hero else 1.0
	if big: scale=1.355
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
	if big:
		_dancer(time)
		c.draw_set_transform(Vector2.ZERO)
		return
	if hero:
		_cape()
	else:
		_sash()
	if jump>0.0:
		_skyward()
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
	if heavy: crouch+=2.0
	hip=DOWN*(crouch-30.0)+front*lean*0.38
	rib=hip+UP*(21.0+breath*1.15-crouch*0.21)+front*lean*0.62
	neck=rib+UP*4+front*1.8
	head=neck+UP*9.5+front*(3.4+lean*0.2)
	base=rib+DOWN*9
	if state=="land": base+=DOWN*8
	if not big: _plan_sword()

func _angle(u:float) -> Vector2:
	return _project(heading.rotated((u-0.5)*sweep*turn))

func _point(u:float,r:float) -> Vector2:
	return base+_angle(u)*r+DOWN*((u-0.5)*(0.0 if spin else 18.0))

func _plan_sword() -> void:
	var d:=front
	var blade:=53.0 if heavy else (41.0 if swift else 60.0)
	var cross:=Vector2(absf(heading.y),-heading.x*K)
	var lateral:=pow(absf(heading.y),3.0)
	wrist=base+d*19+RIGHT*(3.0+14.0*lateral)+DOWN*5
	var idle_wrist:=wrist
	tip=wrist+(d+cross*0.44+UP*(0.31+0.05*sin(3.8*t)))*blade
	if heavy:
		tip=wrist+(d*0.79+cross*0.3+UP*0.88)*blade
	var idle_tip:=tip
	var rest:=0.0
	if state=="run" or state=="dash":
		wrist=base+d*9+RIGHT*(4+11*lateral)+DOWN*(4+stride*3)
		tip=wrist+(d*0.88+cross*0.33+DOWN*0.27)*blade
		if state=="dash" or swift:
			wrist=base-d*12+DOWN*5
			tip=wrist-d*blade-RIGHT*10+UP*7
	elif state=="jump":
		var lift:=smoothstep(0.0,0.32,p)
		var dive:=smoothstep(0.57,1.0,p)
		wrist=idle_wrist.lerp(base+Vector2(18,-25),lift).lerp(base+Vector2(23,9),dive)
		var sword_angle:=lerpf(lerpf(-0.36,-2.12,lift),0.74,dive)
		tip=wrist+Vector2.from_angle(sword_angle)*blade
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
	var spread:=15.5+(4.0 if heavy else 0.0)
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
			var period:=t*(15.5 if swift else (8.0 if heavy else 12.6))
			foot+=UP*maxf(0.0,sign_leg*cos(period))*11.0
		foot+=jump*(Vector2(-14,-9) if not fore else Vector2(-7,-13))
		var start:=hip+RIGHT*sign_leg*5
		var knee:=start.lerp(foot,0.51)+front*(6.0+lean*0.25+jump*6.0)+RIGHT*sign_leg*5.3+UP*(2.8+4.0*jump)
		var ankle:=foot+UP*4
		var trouser:=fold if fore else NIGHT
		var width:=1.22 if heavy else 1.0
		var heel:=foot-RIGHT*3
		var toe:=foot+front*7+RIGHT*4
		_poly(heel+UP*6,heel+DOWN,toe+DOWN,toe+UP*2.7,NIGHT)
		_tri(heel+UP*5,toe+UP*3,ankle+UP*3,shade if heavy else Color("815246"))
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
		if heavy:
			_poly(knee+UP*8,knee+RIGHT*8,knee+DOWN*7,knee-RIGHT*7,shade if fore else fold)
			_tri(knee+UP*8,knee+RIGHT*8,knee+DOWN*3,mid)
			_stroke(knee-RIGHT*6,knee+UP*8,light,1.4)
		elif fore:
			_stroke(knee+Vector2(-5,2),knee+Vector2(5,5),shade,1.5)

func _arms(near:bool) -> void:
	var side:=1.0 if near else -1.0
	var pauldron:=heavy
	var w:=1.36 if pauldron else (0.84 if swift or hero else 1.0)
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
	var leather:=Color("8c4526") if hero else (Color("74444c") if near else fold)
	_band(shoulder,elbow,7.7*w,7.8*w,NIGHT)
	_band(shoulder,elbow,6.5*w,6.6*w,sleeve)
	_band(shoulder+RIGHT*2,elbow,2.5*w,3*w,shade)
	_band(elbow,hand,5.1*w,3.6*w,NIGHT)
	_band(elbow,hand,4.1*w,2.6*w,leather)
	_band(elbow+UP,hand+UP,1.9*w,1.2*w,shade if pauldron else (Color("bd6333") if hero else Color("bd8564")))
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
	_disc(hand,4.3*w,NIGHT)
	_disc(hand+UP*1.4,3.0*w,fold if armed else leather)
	if heavy:
		_tri(peak,outer,lip,Color("d58e36"))
		_stroke(peak,outer,PEARL,1.6)
		_stroke(lip,outer,BRONZE,1.6)
	if swift and not armed:
		var dagger:=hand+Vector2(-21,-8)
		_tri(hand+UP*2,dagger,hand+DOWN*2,Color("b1becd"))
		_stroke(hand+UP*2,dagger,PEARL)

func _coat() -> void:
	var width:=1.25 if heavy else (0.86 if swift else (0.89 if hero else 1.0))
	var l:=rib+Vector2(-12*width,-3)
	var r:=rib+Vector2(12*width,-1)
	var a:=hip+Vector2(-9*width,0)
	var b:=hip+Vector2(9*width,1)
	var kick:=front*(-7.0-lean*0.8)+DOWN*2*sin(t*4.0)
	var tail:=a+(Vector2(-4,7) if hero else Vector2(-10,13))+kick
	var tip_gown:=hip+Vector2(1,9 if hero else 15)+kick*0.44
	var fringe:=b+Vector2(6,9)+kick*0.3
	_poly(a,b,fringe,tail,fold)
	_poly(a,hip,tip_gown,tail,shade)
	_tri(a,a+RIGHT*7,tail,mid)
	_tri(a+RIGHT*7,tip_gown,tail+RIGHT*5,fold)
	_tri(b,hip,fringe,mid)
	_stroke(tail+RIGHT*3,tip_gown,GOLD,1.1)
	if heavy:
		_stroke(a.lerp(tail,0.53),hip.lerp(tip_gown,0.57),mid,2.2)
		_stroke(b.lerp(fringe,0.6),hip.lerp(tip_gown,0.55),GOLD,1.9)
	_poly(l,r,b,a,fold)
	_poly(l,r,b+UP*6,a+UP*5,shade)
	_tri(l,r,b+UP*6,mid)
	_tri(l+DOWN*2,r.lerp(l,0.3),a+UP*6,mid if hero else light)
	_tri(l,l+DOWN*11,a+RIGHT*4,shade)
	_stroke(l+RIGHT*4,b+UP*6,fold,3.3)
	_stroke(r,a+UP*4,INK,4.8)
	_stroke(r+UP,a+UP*7,GOLD,1.35)
	_stroke(a+UP*3,b+UP*3,NIGHT if hero else RED,7.8)
	_stroke(a+UP*1,b+UP*1,GOLD,1.35)
	var buckle:=hip+front*5+UP*2
	_tri(buckle+UP*5,buckle+Vector2(-4,1),buckle+RIGHT*4,PEARL)
	_tri(buckle+DOWN*4,buckle+Vector2(-4,1),buckle+RIGHT*4,GOLD)
	_disc(buckle,1.5,glow)
	# Scarf knot and layered folded collar.
	_poly(neck+Vector2(-14,-4),neck+Vector2(12,-2),neck+Vector2(9,8),neck+Vector2(-9,6),shade)
	_poly(neck+Vector2(-15,-6),neck+Vector2(12,-4),neck+Vector2(9,5),neck+Vector2(-11,1),silk)
	_stroke(neck+Vector2(-13,-5),neck+Vector2(10,-2),AZURE if hero else FLAME,2.2)
	_stroke(neck+Vector2(-10,2),neck+Vector2(8,6),SUN if hero else CRIMSON,1.2)
	var pin:=neck+Vector2(-10,2)
	_disc(pin,3.8,GOLD)
	_disc(pin+UP*0.8,1.8,PEARL)

func _mask() -> void:
	if hero:
		_hero_head()
		return
	# The order of white masks. Distinct silhouettes for speed, reach and weight.
	var left:=head+Vector2(-10,-1)
	var right:=head+Vector2(10,-2)
	var top:=head+Vector2(-3,-11)
	var chin:=head+DOWN*9+front*5
	var ridge:=head+front*6
	_poly(top,right,chin,left,fold)
	_poly(top,right+DOWN*2,chin+UP,left+DOWN*3,mid)
	_tri(top,ridge,chin+UP,light)
	_tri(left,ridge,chin,shade)
	_tri(ridge,right,chin+UP,WHITE)
	_stroke(left,chin,fold,1.3)
	_stroke(chin,right,fold,1.2)
	if not rear:
		_stroke(ridge+UP*4,ridge+DOWN*5,RED,1.7)
		_stroke(ridge+Vector2(-6,-1),ridge+DOWN,NIGHT,2.3)
		_stroke(ridge+Vector2(2,1),ridge+Vector2(5,-1),NIGHT,1.6)
	if heavy:
		var peak:=top+UP*5+front*4
		_poly(peak,right,head+UP,left,BRONZE)
		_tri(peak,right,head+UP,GOLD)
		_tri(peak,head+UP,left,mid)
		_stroke(peak,head+UP,light,1.7)
		_stroke(peak,left,fold,1.4)
		_tri(left,left+Vector2(-4,10),left+RIGHT*6,shade)
		_stroke(left+Vector2(-4,10),left+RIGHT*6,mid,1.6)
		_tri(left+UP*3,top,top+Vector2(-7,-3),CRIMSON)
	elif swift:
		var lock:=top+Vector2(-7,-1)
		_tri(lock,lock+UP*6,lock+Vector2(-15,6*sin(t*7)),NIGHT)
		_stroke(lock+UP*4,lock+Vector2(-26,7*sin(t*7)),CRIMSON,2.9)
		_poly(top,right+UP*2,head+UP*2,left+DOWN*7,fold)
		_tri(top,lock+UP*2,left+DOWN*7,NIGHT)
		_stroke(left+UP*2,right+UP*2,RED,3.1)
		_stroke(left+UP*3,right+UP*3,FLAME)
	else:
		var peak:=top+Vector2(-4,-3)
		_poly(peak,right+UP*3,left+DOWN*9,left-RIGHT*4,shade)
		_tri(peak,right+UP*3,left-RIGHT*4,mid)
		_stroke(peak,right+UP*3,light,1.5)
		_stroke(left-RIGHT*4,peak,fold,1.5)
		_stroke(right+UP*3,left+DOWN*9,CRIMSON,1.5)
	if rear:
		_tri(left-RIGHT*2,right+UP*2,head+DOWN*9,shade)
		_stroke(left,head+DOWN*5,mid)

func _hero_head() -> void:
	var left:=head+Vector2(-9,-2)
	var right:=head+Vector2(10,-3)
	var chin:=head+DOWN*9+front*4.5
	var nose:=head+DOWN*3+front*7.0
	var skin:=Color("7c361e")
	var shadow:=Color("421d24")
	var sunlit:=Color("b75e30")
	_band(head,neck,6.7,4.2,shadow)
	_poly(left,head+UP*9,right,chin,shadow)
	_tri(left+RIGHT*2,right,chin,skin)
	_poly(head+UP*3,right,nose+Vector2(2,1),chin+UP,sunlit)
	_tri(nose+RIGHT*2,chin,head,skin)
	_disc(head+Vector2(-6,1),2.6,sunlit)
	_disc(head+Vector2(-6,4),1.45,SUN)
	if not rear:
		var eye:=nose+Vector2(-2,-2.6)
		_stroke(eye+Vector2(-4,-1),eye+RIGHT,NIGHT,2.3)
		_stroke(eye+Vector2(-2.5,0),eye+RIGHT,WHITE,1.1)
		_stroke(nose+DOWN*3,nose+Vector2(-3,3),shadow)
	else:
		_tri(left+DOWN*3,right+DOWN*2,chin+UP*4,shadow)
	# Short sunlit curls, with a cool rim in the reflected sky light.
	var crown:=head+Vector2(-2,-11)
	var rim:=Color("9e966f")
	var hair:=Color("fff1c0")
	_poly(crown,right+UP*3,left+DOWN*3,left-RIGHT*2,rim)
	for i in range(7):
		var angle:=lerpf(-PI*1.04,-0.07,float(i)/6.0)
		var tuft:=head+Vector2(cos(angle)*8.8,sin(angle)*7.2-3)
		_disc(tuft,3.6,BRONZE)
		_disc(tuft+UP*0.45,3.25,hair)
	_poly(left+UP*2,crown+UP*2,right+UP*3,head+Vector2(1,-3),hair)
	_tri(left+UP*3,head+RIGHT,head+Vector2(-9,1),rim)
	_tri(right+UP*6,head+Vector2(3,-1),head+UP*6,WHITE)
	_stroke(crown+Vector2(-6,1),crown+Vector2(5,-1),WHITE,2.0)
	_tri(crown+Vector2(-7,0),head+Vector2(-3,-5),left+UP*3,PEARL)

func _cloth_point(start:Vector2,u:float,span:float,offset:float) -> Vector2:
	var wind:=9.0 if state=="dash" or state=="run" else 5.0
	var drop:=(0.0 if state=="dash" else 11.0)-front.y*17.0
	if state=="jump": drop+=27.0*cos(PI*p)
	return start+Vector2(-u*span,u*(drop+offset+wind*sin(t*5.5-7*u+offset*0.1))-7.0*sin(PI*u))

func _ribbon(anchor:Vector2,span:float,drop:float,width:float,cloth:Color,rim:Color) -> void:
	var prev:=anchor
	var old:=width
	for i in range(1,11):
		var u:=float(i)*0.1
		var point:=_cloth_point(anchor,u,span,drop)
		var next:=width*(1.0-pow(u,6))
		_poly(prev,point,point+DOWN*next,prev+DOWN*old,cloth)
		_stroke(prev,point,rim,1.3)
		prev=point
		old=next

func _sash() -> void:
	var knot:=hip+Vector2(-6,-6)
	var span:=(68.0 if swift else 48.0)+lean
	_ribbon(knot,span,-3.0,6.7,RED,CRIMSON)
	_ribbon(knot,span*0.82,5.0,5.0,CRIMSON,FLAME)

func _cape() -> void:
	var knot:=neck+Vector2(-3,-4)
	var span:=51.0+lean*0.9
	_ribbon(knot,span*1.73,-10.0,6.5,BLUE,SUN)
	_ribbon(knot+DOWN*3,span*1.47,0.0,4.8,AZURE,BLUE)
	var prev:=knot
	var lower:=knot+DOWN*15
	var pattern:=knot+DOWN*13
	for i in range(1,11):
		var u:=float(i)/10.0
		var now:=_cloth_point(knot,u,span,5)
		var depth:=(17.0+11.0*sin(u*PI))*(1.0-0.58*pow(u,5))
		var edge:=now+DOWN*depth+RIGHT*(4-10*u)
		var border:=edge.lerp(now,0.2)
		var rich:=Color("14248b") if i<6 else BLUE
		_poly(prev,now,edge,lower,rich)
		_tri(prev,lower,edge,Color("0b1761") if i<5 else Color("13269f"))
		_tri(prev,now,edge.lerp(now,0.65),AZURE)
		_stroke(prev,now,Color("4488ff"),1.7)
		_stroke(lower,edge,GOLD,1.6)
		_stroke(pattern,border,SUN,1.25)
		if i==5 or i==8:
			var a:=now.lerp(edge,0.54)
			_stroke(border+RIGHT*4,a,SUN,1.3)
			_stroke(a,border-RIGHT*3,SUN,1.3)
			_disc(a,1.85,PEARL)
		prev=now
		lower=edge
		pattern=border
	_tri(prev,lower,lower+Vector2(-11,-4),BLUE)
	_stroke(lower,lower+Vector2(-11,-4),SUN)
	_ribbon(hip+UP*4,43+lean,5.0,4.5,BLUE,GOLD)

func _skyward() -> void:
	# An overhead draw followed by a diving slash.
	var dive:=smoothstep(0.57,1.0,p)
	if dive<=0: return
	var prev:=wrist+Vector2.from_angle(-2.12)*60
	for i in range(1,13):
		var u:=float(i)/12
		var a:=wrist+Vector2.from_angle(-2.12+dive*2.86*u)*60
		_tri(wrist,prev,a,Color(glow,u*dive*0.25))
		_stroke(prev,a,Color(glow,u*dive),4.1)
		_stroke(prev,a,Color(WHITE,u*dive),1.7)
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

# The masked dancer floats above the dial. Her sleeves and individual skirt
# panels follow separate arcs so the attack rhythm remains visible in silhouette.
func _dancer(time:float) -> void:
	var rise:=sin(2.65*time)*2.2
	var bow:=power if state=="recover" else 0.0
	var lift:=sin(PI*p)*9 if state=="phase" else anticipation*3.0
	if state=="dead": lift-=p*42
	# Twist through the spine while the hips lag behind the shoulders.
	var turn_in:=0.0
	if state=="strike": turn_in=sin(PI*(p*0.7+0.15))
	twist=0.09*sin(1.8*time)+0.15*heading.x-0.38*anticipation+0.42*turn_in+0.22*bow
	tilt=0.10+0.14*heading.x+0.12*heading.y+0.52*twist+0.15*bow
	hip=Vector2(0,-49-rise-lift+bow*6)+front*lean*0.4
	rib=hip+Vector2(sin(1.8*time)*2,-23+bow*6).rotated(twist*0.62)+front*lean*0.58
	neck=rib+UP.rotated(twist)*6
	head=neck+UP.rotated(tilt)*(11-bow*3)+front*(3.0+4*bow)
	base=rib+DOWN*16
	_dancer_pose(bow)
	if final_form:
		_shine(hip,Vector2(85,90),Color(SUN,0.49))
		for i in 10:
			var u:=fposmod(time*0.83+i*0.37,1.0)
			var a:=Vector2((41+12*sin(7*i))*cos(i*4+time),-5-u*111)
			_tri(a+RIGHT*1.8,a-RIGHT*1.8,a+Vector2(sin(5*t+i)*4,-10),Color(SUN,0.92*sin(u*PI)))
	for s in [-1.0,1.0]:
		_dancer_ribbon(neck+RIGHT*s*7,s,0)
		_dancer_ribbon(hip+RIGHT*s*4,s,1)
	_dress()
	if hilt_back:
		_golden_arm(wrist,true)
		_weapon()
	var offhand:=rib+Vector2(-40+sin(t*2.0)*4,7+7*sin(t*1.8))
	offhand+=Vector2(-4,-31)*anticipation
	if state=="phase": offhand+=Vector2(6,-33)*sin(PI*p)
	if state=="strike": offhand+=Vector2(1,-18)
	if state=="recover": offhand+=Vector2(14,15)*power
	_golden_arm(offhand,false)
	_bodice()
	_visage()
	if not hilt_back:
		_golden_arm(wrist,true)
		_weapon()
	if state=="dead": _sparks()

func _dancer_pose(bow:float) -> void:
	var home:=rib+Vector2(36,9+4*sin(2.65*t))+front*4
	var home_tip:=home+Vector2(74,-50+sin(2.65*t)*6)
	wrist=home
	tip=home_tip
	if state=="run":
		wrist+=Vector2(0,-6)
		tip=home+Vector2(81,15)
	elif state=="phase":
		wrist=home.lerp(rib+Vector2(29,-28),sin(PI*p))
		tip=wrist+Vector2(72,-53)
	elif anticipation>0:
		# Lifting the scimitar high makes the extra beat legible.
		var up:=rib+Vector2(28,-25)
		var raised:=Vector2(50,-69)
		if poke:
			up=rib+Vector2(11,26)
			raised=Vector2(89,-10)
		elif spin:
			up=rib+Vector2(-26,-18)
			raised=Vector2(-71,-39)
		wrist=home.lerp(up,anticipation)
		tip=wrist+(home_tip-home).lerp(raised,anticipation)
	elif state=="strike" or state=="recover":
		var catching:=smoothstep(0.0,0.23,p) if state=="recover" else 0.0
		var d:=front if poke else _angle(progress)
		wrist=base+d*37
		tip=base+d*minf(135.0,maxf(105.0,radius))
		if state=="recover":
			wrist=wrist.lerp(rib+Vector2(25,24),catching).lerp(home,1.0-bow)
			tip=tip.lerp(Vector2(109,-2),catching).lerp(home_tip,1.0-bow)
	hilt_back=(wrist.x<rib.x-3.0 or (wrist.y<rib.y and absf(wrist.x-rib.x)<13.0))

func _dancer_ribbon(anchor:Vector2,s:float,index:int) -> void:
	var prev:=anchor
	var last:=5.0
	var wide:=(71.0 if index==0 else 59.0)+anticipation*13.0
	for i in range(1,14):
		var u:=float(i)/13
		var wave:=sin(t*4.8+s*1.5-6*u+index*2.7)
		var y:=u*(11.0+wave*10+sin(3*t+s)*5)-13.0*sin(u*PI)*s
		if index==1: y+=u*5
		var pos:=anchor+Vector2(s*wide*u-lean*u,y)
		var width:=(6.4 if index==0 else 4.0)*(1.0-u*u*u)
		_poly(prev,pos,pos+DOWN*width,prev+DOWN*last,RED if wave>0 else CRIMSON)
		_stroke(prev,pos,SUN if final_form and index==0 else FLAME,1.1)
		last=width
		prev=pos

func _train(s:float,layer:int) -> void:
	# The outside of each silk panel lags, then lashes around on a turn.
	var anchor:=hip+Vector2(s*5,1)
	var prev:=anchor
	var last:=7.0
	var length:=(68.0 if layer==0 else 83.0)+anticipation*8.0
	var beat:=t*4.1+s*1.35+layer*2.4
	for i in range(1,14):
		var u:=float(i)/13
		var wind:=sin(beat-u*6)
		var x:=s*length*(u*u*0.55+u*0.45)-lean*u
		var y:=(43.0 if layer==0 else 29.0)*sin(PI*u*0.61)+11.0*u*wind
		var next:=anchor+Vector2(x,y-10*u*u+twist*x*0.24)
		var width:=(11.0 if layer==0 else 6.8)*(1.0-pow(u,3.1))
		_poly(prev,next,next+DOWN*width,prev+DOWN*last,RED if wind>0 else CRIMSON)
		_tri(prev+DOWN*last,next+DOWN*width,next+DOWN*width*0.47,VELVET if wind<0 else CRIMSON)
		_stroke(prev,next,SUN if final_form else FLAME,1.3)
		prev=next
		last=width

func _dress() -> void:
	var billow:=3.0*sin(3.6*t)+anticipation*7.0
	for side in [-1.0,1.0]:
		_train(side,0)
	for layer in [0,1]:
		var base_y:=41.0 if layer==0 else 28.0
		for j in range(-4,5):
			var s:=float(j)/4.0
			var width:=(49.0 if layer==0 else 39.0)+billow
			var wind:=sin(t*3.9+j*0.93+layer*1.3)
			var reach:=base_y-absf(s)*13.0+wind*4.0
			var root:=hip+Vector2(s*9,-3+layer*2)
			var center:=hip+Vector2(s*width*0.47+wind*3-lean*0.2,reach*0.53)
			var end:=hip+Vector2(s*width+wind*8-lean*0.5,reach)
			var side:=RIGHT*7.6
			var tip1:=end+Vector2(-7,1+sin(j)*5)
			var tip2:=end+Vector2(7,-5+6*cos(j))
			var point:=end+Vector2(s*11,5+wind*4)
			var bright:=RED if layer==1 else CRIMSON
			var shadow:=CRIMSON if layer==1 else VELVET
			_poly(root-RIGHT*2,root+RIGHT*2,center+side,center-side,shadow)
			_tri(root,center-side,center,bright)
			_poly(center-side,center+side,tip2,tip1,bright)
			_tri(center-side,tip1,point,shadow)
			_tri(center+side,tip2,point,shadow)
			_tri(center,point,tip2,FLAME if layer==1 else RED)
			if final_form or (layer==1 and j%2==0):
				_stroke(tip1,point,SUN if final_form else GOLD,1.25)
				_stroke(point,tip2,PEARL if final_form else BRONZE,1.1)
				if final_form:
					_stroke(center,point,SUN,1.15)
			if layer==1 and j%2==1:
				_stroke(root,center,FLAME,1.3)
	for side in [-1.0,1.0]:
		_train(side,1)
	# A long central strip swings opposite the outer skirt.
	var pennant:=hip+Vector2(-7*sin(t*4.8),45+3*sin(2.1*t))
	_tri(hip-RIGHT*9,hip+RIGHT*9,pennant,CRIMSON)
	_tri(hip,hip+RIGHT*8,pennant,RED)
	_stroke(hip-RIGHT*7,pennant,SUN,1.25)
	_stroke(hip+RIGHT*7,pennant,GOLD,1.25)
	_disc(hip.lerp(pennant,0.66),2.6,SUN)

func _bodice() -> void:
	var waist:=hip+UP*8
	var a:=rib+Vector2(-14,-4).rotated(twist)
	var b:=rib+Vector2(14,-4).rotated(twist)
	_band(neck+UP*3,rib,4.1,4.8,GOLD)
	_poly(a,b,waist+RIGHT*6,waist-RIGHT*6,VELVET)
	_tri(a,b,waist,RED)
	_tri(a,rib,waist-RIGHT*5,FLAME)
	_poly(waist-RIGHT*6,waist+RIGHT*6,hip+RIGHT*11,hip-RIGHT*11,CRIMSON)
	for s in [-1.0,1.0]:
		var peak:=rib+Vector2(s*13,-5).rotated(twist)
		var hem:Vector2=hip+RIGHT*s*11
		_tri(peak,rib+Vector2(s*18,-13).rotated(twist),rib+RIGHT*s*7,CRIMSON)
		_stroke(peak,waist+RIGHT*s*5,GOLD,1.7)
		_stroke(waist+RIGHT*s*5,hem,PEARL if final_form else GOLD,1.55)
		_stroke(hem,hip+DOWN*4,SUN,2.1)
		_stroke(peak,rib+DOWN*4,PEARL if final_form else SUN,2.0)
		_stroke(peak,rib+Vector2(s*18,-13).rotated(twist),SUN,1.5)
	_band(waist-UP*2,waist+UP*1,6.5,6.5,GOLD)
	_disc(rib+DOWN*3,3.2,BRONZE)
	_disc(rib+DOWN*3,2.3,PEARL)
	if final_form: _shine(rib,Vector2(25,35),Color(SUN,0.73))

func _golden_arm(hand:Vector2,armed:bool) -> void:
	var s:=1.0 if armed and not hilt_back else -1.0
	var shoulder:=rib+Vector2(s*12,-2).rotated(twist)
	var elbow:=shoulder.lerp(hand,0.49)+Vector2(s*4,10)
	var joint:=elbow.lerp(hand,0.80)
	_band(shoulder,elbow,4.2,2.7,BRONZE)
	_band(shoulder+UP,elbow+UP,3.0,2.0,GOLD)
	_stroke(shoulder+UP*2,elbow+UP,PEARL,1.3)
	_disc(elbow,3.1,BRONZE)
	_band(elbow,hand,3.7,1.8,BRONZE)
	_band(elbow+UP,hand,2.9,1.25,SUN)
	_stroke(elbow+UP*2,hand,PEARL,1.2)
	_band(joint,joint.lerp(hand,0.49),3.2,3.5,CRIMSON)
	_disc(shoulder,4.4,GOLD)
	_disc(shoulder+UP*1.2,2.7,PEARL)
	_disc(hand,2.7,SUN)
	if not armed:
		for i in range(3):
			var nail:=hand+Vector2(-7+i,1-2*i)
			_stroke(hand+UP*i,nail,BRONZE,1.65)
			_stroke(hand+UP*i,nail,PEARL,0.95)

func _visage() -> void:
	var crest:=head+UP.rotated(tilt)*11
	var chin:=head+DOWN.rotated(tilt)*11+front*6
	var left:=head+Vector2(-10,-4).rotated(tilt)
	var right:=head+Vector2(10,-4).rotated(tilt)
	_poly(crest,right+RIGHT*2,chin+DOWN,left-RIGHT*2,VELVET)
	for side in [-1.0,1.0]:
		_horn(side)
		var point:=head+Vector2(side*10,-1).rotated(tilt)
		var ribbon:=head+Vector2(side*(17+3*sin(t*5.0)),30)
		_tri(point,point+RIGHT*side*5,ribbon,CRIMSON)
		_stroke(point,ribbon,GOLD,1.1)
	var ridge:=head+front*7
	_poly(crest,right,chin,left,BRONZE)
	_tri(crest,left,ridge,GOLD)
	_tri(crest,ridge,right,PEARL if final_form else SUN)
	_tri(left,ridge,chin,Color("b25814"))
	_tri(ridge,right,chin,GOLD)
	_stroke(crest,ridge,WHITE,1.5)
	_stroke(ridge,chin,PEARL,1.2)
	_stroke(left,crest,SUN,1.4)
	_stroke(crest,right,PEARL,1.5)
	_stroke(left,chin,PEARL if final_form else BRONZE,1.5)
	_stroke(right,chin,PEARL if final_form else SUN,1.3)
	if final_form:
		_shine(head,Vector2(28,28),Color(SUN,0.87))
		_disc(crest,2.4,WHITE)

func _horn(s:float) -> void:
	var root:=head+Vector2(s*7,-2).rotated(tilt)
	var prev:=root
	var width:=4.5
	for i in range(1,10):
		var u:=float(i)/9
		var point:=root+Vector2(s*(16*sin(u*PI*0.78)-6*u),-30*u+3*sin(u*PI)).rotated(tilt*0.59)
		var shape:=4.6*(1.0-pow(u,1.5))
		_poly(prev-RIGHT*width,point-RIGHT*shape,point+RIGHT*shape,prev+RIGHT*width,BRONZE)
		_poly(prev,point,point+RIGHT*shape*s,prev+RIGHT*width*s,GOLD)
		_stroke(prev+RIGHT*width*s,point+RIGHT*shape*s,PEARL if final_form else SUN,1.3)
		_stroke(prev-RIGHT*width*s,point-RIGHT*shape*s,SUN if final_form else BRONZE,1.35)
		prev=point
		width=shape

func _scimitar(guard:Vector2,normal:Vector2) -> void:
	var prior:=guard
	var thickness:=3.7
	var origin:=guard+normal*5
	for i in range(1,16):
		var u:=float(i)/15
		var center:=guard.lerp(tip,u)-normal*14*sin(PI*u)
		var width:=(3.7+3.6*sin(PI*u))*minf(1.0,3.4*(1.0-u))
		var high:=center+normal*width
		var low:=center-normal*width
		_poly(prior+normal*thickness,high,low,prior-normal*thickness,BRONZE)
		_poly(prior+normal*thickness,high,center,prior,GOLD)
		_poly(prior,center,low,prior-normal*thickness,SUN)
		_stroke(prior,center,BRONZE,1.0)
		_stroke(prior-normal*thickness,low,WHITE if final_form else PEARL,1.9)
		_stroke(prior+normal*thickness,high,BRONZE,1.6)
		prior=center
		thickness=width
	_tri(origin,guard.lerp(tip,0.32)+normal*3,guard,BRONZE)
	_stroke(origin,guard.lerp(tip,0.32)+normal*3,SUN,1.5)

func _sun_guard(guard:Vector2,edge:Vector2,axis:Vector2) -> void:
	for s in [-1.0,1.0]:
		var root:Vector2=guard+edge*s*4
		var bend:Vector2=guard+edge*s*11
		var end:Vector2=guard+edge*s*14+axis*6
		_tri(root-axis*3,bend-axis*1.6,root+axis*5,BRONZE)
		_tri(root+axis*4,bend-axis*1.6,end,SUN)
		_stroke(bend-axis*1.6,end,BRONZE,1.4)
		_stroke(root+axis*2,end,PEARL,1.1)
	_disc(guard,4.2,BRONZE)
	_disc(guard,3.4,SUN)
	_disc(guard,2.3,RED)
	_disc(guard+UP,0.95,WHITE)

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
	var width:=5.4 if big else (4.0 if heavy else (1.65 if swift else 2.05))
	var metal:=SUN if hero else Color("a8a1b5")
	_stroke(guard,pommel,NIGHT,5.0)
	_stroke(guard,pommel,Color("976439"),2.1)
	_stroke(pommel,pommel+axis*2,GOLD,4.0)
	if big:
		_scimitar(guard,edge)
	else:
		var taper:=tip-axis*10
		_stroke(guard,tip,BRONZE if hero else NIGHT,width*2+1.6)
		_poly(guard-edge*width,taper-edge*width,tip,guard+edge*width,metal)
		_poly(guard+edge*width,taper+edge*width*0.8,tip,guard,Color("ed9f1b") if hero else WHITE)
		_stroke(guard+edge*width,taper+edge*width*0.8,WHITE,1.2)
		_stroke(taper+edge*width*0.8,tip,WHITE,1.1)
	var span:=10.0 if big or heavy else 7.0
	_stroke(guard-edge*span,guard+edge*span,NIGHT,4.8)
	_stroke(guard-edge*span,guard+edge*span,GOLD,2.7)
	_disc(guard,2.6,PEARL)
	if big: _sun_guard(guard,edge,axis)
	if state=="recover" and p>0.14 and p<0.68:
		_shine(tip,Vector2(16,6),Color(GOLD,0.72))
		for i in 3:
			var spark:=fposmod(p*5.1+i*0.39,1.0)
			var pos:=tip+Vector2((i-1)*spark*13,-sin(spark*PI)*8)
			_stroke(pos,pos+Vector2(1,2),Color(PEARL,1.0-spark),1.4)
	elif anticipation>0.0 or power>0.1:
		var alpha:=maxf(anticipation,power)
		if state=="hold": alpha=0.22+0.78*smoothstep(0.43,0.89,p)
		if not big: _stroke(guard,tip,Color(glow,alpha*0.3),width*3.1)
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

