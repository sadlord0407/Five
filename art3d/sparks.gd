extends Node3D
## Tracks real weapon tips in world space. One additive draw call covers all
## transient effects. The warning glint lives on the blade itself.

const HONEY := Color("ffad43")
const HOT := Color("fff1ba")
const AQUA := Color("52edff")
const FROST := Color("d6fdff")
const UP := Vector3.UP
const LIFE := 0.173
var _mesh := ImmediateMesh.new()
var _material := StandardMaterial3D.new()
var _drawing := false
var _right := Vector3.RIGHT
var _up := Vector3.UP
var _toward := Vector3.BACK
var _trails := {}
var _wave := -1

func setup():
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var instance := MeshInstance3D.new()
	instance.name = "BladeLight"
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = _mesh
	add_child(instance)

func _v(p: Vector3, c: Color, alpha: float):
	if not _drawing:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_material)
		_drawing = true
	_mesh.surface_set_color(Color(c,clampf(alpha,0.0,1.0)))
	_mesh.surface_add_vertex(p)

func _strip(a: Vector3,b: Vector3,side_a: Vector3,side_b: Vector3,c: Color,fa: float,fb: float,inner: float):
	_v(a,c,fa)
	_v(b,c,fb)
	_v(b+side_b,c,fb*inner)
	_v(b+side_b,c,fb*inner)
	_v(a+side_a,c,fa*inner)
	_v(a,c,fa)

func _spark(at: Vector3, tail: Vector3, width: float, tint: Color, alpha: float):
	var side := _toward.cross(tail).normalized()*width
	var p := at + tail*0.21
	_v(at,HOT,alpha)
	_v(p+side,tint,alpha)
	_v(p-side,tint,alpha)
	_v(p+side,tint,alpha)
	_v(p-side,tint,alpha)
	_v(at+tail,tint,0.0)

func _mist(at: Vector3, radius: float, color: Color, alpha: float, stretch:=1.0):
	var prev := at+_right*radius
	for i in range(1,10):
		var a := i*TAU/9
		var tip := at+(_right*cos(a)+_up*sin(a)*stretch)*radius
		_v(at,color,alpha)
		_v(prev,color,0)
		_v(tip,color,0)
		prev=tip

func _flare(at: Vector3, scale_factor: float, tint: Color, alpha: float):
	_mist(at,scale_factor,tint,0.35*alpha)
	_mist(at,scale_factor*0.32,HOT,alpha)
	for i in 4:
		var a := i*PI/2+0.23
		var dir := _right*cos(a)+_up*sin(a)
		var length := scale_factor*(1.2 if i%2==0 else 0.63)
		_spark(at,dir*length,0.036*scale_factor,tint,alpha)

func _arc(center: Vector3, x: Vector3, y: Vector3, start: float, sweep: float, width: float, color: Color, power: float):
	var prev := Vector3.ZERO
	var prev_edge := Vector3.ZERO
	var prev_alpha := 0.0
	for i in 21:
		var k := i/20.0
		var angle := start+sweep*k
		var offset := x*cos(angle)+y*sin(angle)
		var tip := center+offset
		var taper := maxf(0.0,sin(k*PI))
		var edge := -offset.normalized()*width*taper
		var alpha := taper*power
		if i:
			_strip(prev,tip,prev_edge,edge,color,prev_alpha,alpha,0.0)
			_strip(prev,tip,prev_edge*0.16,edge*0.16,color,prev_alpha,alpha,0.64)
		prev=tip
		prev_edge=edge
		prev_alpha=alpha

func _impact(center: Vector3, t: float, kind: String, facing: Vector3):
	var parry := kind=="parry"
	var counter := kind=="counter" or parry
	var flash := clampf(1.0-3.6*t,0.0,1.0)
	var power := (1.0-t)*(1.0-t)
	var spread := 1.26 if parry else (0.95 if counter else 0.67)
	if flash>0:
		_flare(center,spread*(0.52+0.44*t),HONEY,flash)
		_mist(center,0.23*spread,HOT,flash)
	if parry:
		var outward := (facing+_right*0.34*signf(facing.dot(_right))).normalized()
		var r := 0.60+0.60*t
		var at := center - facing*0.29
		_arc(at,outward*r,UP*r*1.15,-1.23,2.64,0.089,AQUA,1.8*power)
		_arc(at,outward*r*1.07,UP*r*1.23,-0.89,1.91,0.025,HOT,1.24*power)
	var count := 42 if parry else (26 if counter else 14)
	for i in count:
		var phi := 2.39996*i
		var k := fposmod(i*0.3293+0.31,1.0)
		var ray := (_right*cos(phi)+_up*sin(phi)+_toward*0.7*sin(i*1.3)).normalized()
		var d := spread*(0.42+0.80*k)*(0.11+1.83*t-0.82*t*t)
		var p := center+ray*d-UP*(t*t*0.54)
		var hue := AQUA if parry and i%5==0 else (HONEY if i%3 else HOT)
		_spark(p,-ray*(0.07+0.22*k)*spread*(1.0-t)+UP*(t*0.064),0.007+0.011*k,hue,1.52*power)
		if i%4==2:
			_mist(p,0.052,hue,0.45*power)

func _ground(p: Vector3, t: float, size: float, landing: bool):
	var power := (1.0-t)*(1.0-t)
	var distance := size*(0.12+0.88*sqrt(t))
	var count := 18 if landing else 9
	for i in count:
		var k := fposmod(0.75488*i+0.2,1.0)
		var dir := Vector3(cos(i*2.4),0,sin(i*2.4))
		var at := p+dir*distance*(0.42+0.5*k)+UP*(0.04+t*0.26)
		_mist(at,(0.07+0.19*k+0.27*t),Color("ffd9ae"),0.29*power,0.56)
		var pebble := at+UP*sin(PI*t)*(0.06+0.25*k)
		_spark(pebble,-dir*0.09,0.012,HONEY,power)
	if landing:
		for i in 3:
			_arc(p+UP*0.06,Vector3.RIGHT*distance,Vector3.BACK*distance,TAU*i/3+t*0.25,1.78,0.115,AQUA,power)

func _wake(p: Vector3, dir: Vector3, t: float):
	var side := dir.cross(UP)
	var power := 1.0-t
	var phase := p.x*4.7+p.z*2.64
	var drift := side*sin(phase)*0.42
	var dust := p-dir*t*0.62+drift+UP*(0.09+0.22*t)
	_mist(dust,0.17+t*0.22,Color("ffe0b4"),0.26*power,0.58)
	for i in 2:
		var at := p-dir*t*0.41+drift*0.75+UP*(0.37+0.31*sin(phase*2.58+i*4.7)+t*0.16)
		_spark(at,-dir*(0.5+t*0.36)+UP*(0.13*t),0.013*power,AQUA,power*0.87)

func _scatter(at: Vector3, t: float, phase: bool):
	var power := 1.0-t
	var scale_factor := 1.7 if phase else 0.81
	for i in (38 if phase else 21):
		var k := fposmod(0.633*i+0.42,1.0)
		var drift := Vector3(cos(i*2.4),0,sin(i*2.4))*scale_factor
		var p := at+drift*(0.18+1.05*t)*k+UP*(0.25+fposmod(0.27*i,1.0)+t*(1.0+k))*scale_factor
		_spark(p,-UP*(0.06+0.15*k)-drift*0.05,0.019,HONEY,power)
		if i%4==0:
			_mist(p,0.10,HONEY,0.43*power)

# A translucent guard built in the plane of the crossed blades. Its nine
# sweeping marks close into a single crown only on a perfectly timed block.
func _aegis(center:Vector3, normal:Vector3, t:float, perfect:bool):
	var side := normal.cross(UP).normalized()
	var plane := (side*.78+_right*(.48 if side.dot(_right)>0. else -.48)).normalized()
	var fade := 1.-smoothstep(.16,.92,t)
	var r := (.69 if perfect else .49)*(.68+.48*ease(t,.24))
	_mist(center,r*.93,AQUA,.35*fade)
	for i in 3:
		var offset := i*TAU/3.+t*1.6
		_arc(center,plane*r,UP*r,offset,1.99,.094,AQUA,fade)
		if perfect:
			_arc(center,plane*r*1.18,UP*r*1.18,offset-.13,1.71,.022,HOT,fade)
	if perfect:
		for i in 9:
			var a:=i*TAU/9.+.3+t*t*1.2
			var ray := plane*cos(a)+UP*sin(a)
			var anchor := center+ray*(r*1.17)
			_spark(anchor,ray*(.062 if i%3 else .20),.025,HOT,fade)
			_spark(anchor,-ray*.056,.021,AQUA,fade)
		var flash:=1.-smoothstep(.0,.56,t)
		_spark(center,_right*r*2.3,.011,AQUA,flash)
		_spark(center,-_right*r*2.3,.011,AQUA,flash)

func _shatter(center:Vector3, age:float):
	var t:=age/1.90
	var p:=clampf(age/1.35,0.,1.)
	var peak:=smoothstep(.16,.45,p)*(1.-smoothstep(.73,1.,p))
	var origin:=center+UP*lerpf(.50,3.44,smoothstep(.20,.89,p))
	var front:=origin+_toward*.33
	if peak>0.:
		_mist(front,1.02,HONEY,.44*peak,.71)
		_flare(front,.45,HOT,.84*peak)
		_spark(front,_right*1.75,.012,HONEY,peak)
		_spark(front,-_right*1.75,.012,HONEY,peak)
	var radius:=.57+3.62*ease(t,.40)
	var wave:=1.-smoothstep(.14,.81,t)
	if wave>0.:
		for i in 6:
			var offset:=i*TAU/6.+t*.8
			_arc(center+UP*.079,Vector3.RIGHT*radius,Vector3.BACK*radius,offset,1.,.19,HONEY,wave)
			_arc(center+UP*.081,Vector3.RIGHT*radius*.86,Vector3.BACK*radius*.86,offset-.38,.98,.042,HOT,wave)
	# Embers leave from the same height as the rising dissolution front.
	# Use a deterministic path so physics interpolation needs no random state.
	for i in 105:
		var k:=fposmod(.618034*i+.031,1.)
		var start:=.13+.57*k
		var q:=clampf((t-start)/(.97-start),0.,1.)
		if q<=0. or q>=1.: continue
		var fade:=smoothstep(.0,.11,q)*(1.-smoothstep(.47,1.,q))
		var phi:=i*2.39996+q*(.72+.36*cos(i))
		var dir:=Vector3(cos(phi),0,sin(phi))
		var drift:=.44+.86*fposmod(i*.73,1.)
		var at:=center+dir*(.19+.91*(1.-k)+q*drift*2.14)
		at.y=.35+3.05*k+q*(1.74*drift+.55)
		var hue:=HONEY if i%4 else HOT
		if i%3==0:
			var size:=.09*(1.-q)*drift
			var across:=_right*size*sin(i+q*8.)
			var up:=(_up+_right*.41*cos(i))*size*1.5
			_strip(at-up,at+up,across,-across*.15,hue,.93*fade,fade,.2)
			_mist(at,.11,hue,.48*fade)
		else:
			_spark(at,(-UP-dir*.68)*(.052+.11*drift),.011*drift,hue,fade)
		if i%12==0:
			_flare(at,.13,HOT,fade)

func _charge(hilt:Vector3,tip:Vector3,p:float):
	var c:=hilt.lerp(tip,p)
	_flare(c,.11+.12*p,AQUA,.6+.35*p)
	var axis:=(tip-hilt).normalized()
	var side:=axis.cross(UP).normalized()
	var up:=side.cross(axis).normalized()
	for i in 9:
		var k:=fposmod(.19*i+p*1.1,1.)
		var a:=2.4*i+3.*p
		var q:=hilt.lerp(tip,k)+(side*cos(a)+up*sin(a))*.16*(1.-k)
		_spark(q,-axis*.11,.009,AQUA,sin(PI*k)*p)

# Draw a tapering ribbon between true tip positions. Interpolate the
# crossguard and tip together so a turn doesn't flip the ribbon normal.
func _swipe(trail:Array,hero:bool,boss:bool):
	var color:=Color("35d8ff") if hero else HONEY
	var edge:=FROST if hero else HOT
	var width:=.79 if boss else (.56 if hero else .38)
	for i in range(1,trail.size()):
		var a:Dictionary=trail[i-1]
		var b:Dictionary=trail[i]
		var before:Dictionary=trail[maxi(i-2,0)]
		var after:Dictionary=trail[mini(i+1,trail.size()-1)]
		var previous:Vector3 = a.tip
		var alpha:=clampf(1.-float(a.age)/LIFE,0.,1.)
		var va:Vector3 = (a.hilt-a.tip).normalized()*width*alpha
		var steps := 3 if a.tip.distance_squared_to(b.tip)>.19 else 1
		for j in range(1,steps+1):
			var f:=float(j)/steps
			var next:Vector3=a.tip.cubic_interpolate(b.tip,before.tip,after.tip,f)
			var grip:Vector3=a.hilt.lerp(b.hilt,f)
			var beta:=clampf(1.-lerpf(a.age,b.age,f)/LIFE,0.,1.)
			var vb:Vector3=(grip-next).normalized()*width*beta
			_strip(previous,next,va,vb,color,.61*alpha,.61*beta,.0)
			_strip(previous,next,va*.097,vb*.097,edge,.91*alpha,.91*beta,.04)
			_strip(previous,next,-va*.14,-vb*.14,color,.32*alpha,.32*beta,.0)
			_strip(previous+va*.41,next+vb*.41,va*.036,vb*.036,edge,.46*alpha,.46*beta,.0)
			previous=next
			alpha=beta
			va=vb

func _weapon(f: Dictionary, model: Node3D, dt: float):
	var role: String = f.kind
	var hero := role=="hero"
	var boss := role=="boss"
	if f.state=="dead" or not is_instance_valid(model) or not model.visible:
		_trails.erase(role)
		return
	var tip: Vector3 = model.tip()
	var hilt: Vector3 = model.hilt()
	if hero and f.state=="charge" and f.p>.22: _charge(hilt,tip,smoothstep(.22,1.,f.p))
	if not hero and f.state in ["wind","hold"] and not (f.phase==2 and f.state=="wind" and not f.repeat):
		var remaining: float = f.duration-f.age
		if remaining<0.2:
			var intensity := smoothstep(0.0,0.18,0.20-remaining)
			_flare(hilt.lerp(tip,.24+.76*intensity),.22+(.43 if boss else .29)*intensity,HONEY,.34+.66*intensity)
			_mist(hilt,.32,HONEY,.54*intensity)
	var trail: Array = _trails.get(role,[])
	for sample in trail:
		sample.age+=dt
	while trail.size()>0 and trail.front().age>=LIFE:
		trail.pop_front()
	var attack: bool = (f.state in ["strike","slash"] and f.p<0.79) or (f.state=="thrust" and f.p<0.60)
	if attack and dt>0.0:
		if not trail.is_empty() and tip.distance_to(trail.back().tip)>3.5:
			trail.clear()
		if trail.is_empty() or tip.distance_squared_to(trail.back().tip)>0.0004:
			trail.append({"age":0.0,"tip":tip,"hilt":hilt})
	_trails[role] = trail
	if trail.size()>1: _swipe(trail,hero,boss)

func update_fx(game,dt: float):
	if game.mode=="pause": return
	_mesh.clear_surfaces()
	_drawing=false
	if game.mode!="play" or game.wave!=_wave:
		_trails.clear()
		_wave=game.wave
		if game.mode!="play": return
	var basis_cam: Basis = game.cam.global_transform.basis
	_right=basis_cam.x
	_up=basis_cam.y
	_toward=basis_cam.z
	var step := 0.0 if game.freeze>0 else dt
	_weapon(game.hero,game.models.get("hero"),step)
	for f in game.enemies:
		_weapon(f,game.models.get(f.kind),step)
	var facing := Vector3(game.hero.dir.x,0,game.hero.dir.y).normalized()
	for event in game.fx:
		var p := Vector3(event.pos.x/55.0,0.0,event.pos.y/55.0)
		var t := clampf(event.age/event.life,0.0,1.0)
		match event.kind:
			"dash":
				_wake(p,Vector3(event.dir.x,0,event.dir.y),t)
			"splash","land":
				_ground(p,t,event.radius/55.0 if event.kind=="land" else 0.87,event.kind=="land")
			"phase","death":
				_scatter(p,t,event.kind=="phase")
			"shatter":
				_shatter(p,event.age)
			"block","parry":
				var normal:=Vector3(event.dir.x,0,event.dir.y).normalized()
				var center:=p+normal*.53+UP*1.13
				_aegis(center,normal,t,event.kind=="parry")
				_impact(center,t,event.kind,normal)
			"dodge":
				_arc(p+UP*0.69,Vector3.RIGHT*0.72,Vector3.BACK*0.72,0.7+t*3.2,4.0,0.065,AQUA,1.0-t)
			"counter","hit","hurt":
				var high: bool = game.wave==4 and event.kind!="hurt" and event.pos.distance_to(game.hero.pos)>40
				_impact(p+UP*(1.49 if high else 1.05)+_toward*0.31,t,event.kind,facing)
	if _drawing:
		_mesh.surface_end()
