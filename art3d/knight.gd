extends Node3D
## A jointed suit of armour. The rigid pieces are lofted once and batched by
## joint. Positions below are in metres in a right-handed, -Z facing frame.

const INK := Color("11142b")
const LEATHER := Color("291f33")
const NIGHT := Color("202945")
const STEEL := Color("41547c")
const GOLD := Color("f4b54e")
const LIGHT := Color("ffea9f")
const BRONZE := Color("ae6230")
const SILVER := Color("d4edff")
const BLUE := Color("1e4cdd")
const CYAN := Color("3bf4ff")
const WINE := Color("561634")
const RED := Color("d53542")
const BONE := Color("eedfbd")
const SKIN := Color("bd7451")

# A single opaque shader handles tempered steel, enamel, wool, hair and
# bronze. Surface response is packed into UV and UV2 at mesh generation,
# keeping every articulated segment in one draw call.
const ARMOUR := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float flash = 0.0;
uniform float wind_phase = 0.0;
uniform float gust = 0.0;
varying float contour;

void vertex(){
	// Free tips lift slightly against the prevailing wind. Roots sit on
	// the head and use zero weight.
	if (UV2.x > 0.0) {
		float flex=UV2.x*UV2.x;
		float wind=sin(wind_phase*5.2+UV2.y*3.1-UV2.x*3.5);
		VERTEX.y+=flex*(0.014*wind+gust*0.023);
		VERTEX.x+=flex*(0.011*cos(wind_phase*4.1-UV2.y*4.4)+gust*0.015);
	}
	contour=UV2.y;
}

void fragment(){
	vec3 rgb=COLOR.rgb;
	float metal=UV.x;
	float shine=1.0-UV.y;
	vec3 n=normalize(NORMAL);
	vec3 eye=normalize(VIEW);
	float grazing=1.0-clamp(dot(n,eye),0.0,1.0);
	float rim=grazing*grazing*grazing;
	vec3 refl=reflect(-eye,n);
	// Two narrow, softly reflected bands of light from the clouds and
	// dial guide the eye along curved plates and the blade bevels.
	float band=abs(refl.y+0.19*refl.x-0.24);
	float sky=1.0-smoothstep(0.014,0.055+0.18*UV.y,band);
	float floor_bounce=1.0-smoothstep(0.0,0.25,abs(refl.y+0.41));
	float sunlit=smoothstep(-0.54,0.46,dot(n,vec3(-0.44,0.89,0.07)));
	vec3 copper=vec3(1.0,0.65,0.28);
	vec3 edge=mix(vec3(0.30,0.41,0.74),vec3(1.0,0.79,0.52),sunlit);
	vec3 glint=(vec3(0.61,0.74,1.0)*sky+0.45*copper*floor_bounce)*metal*shine;
	glint*=mix(vec3(0.53),rgb,0.72)*0.88;
	vec3 tint=rgb*(0.97+contour*0.067);
	if(!OUTPUT_IS_SRGB) tint=pow(max(tint,vec3(0.0)),vec3(2.15));
	ALBEDO=tint;
	ROUGHNESS=UV.y;
	METALLIC=metal*0.53;
	SPECULAR=0.31+0.34*metal;
	EMISSION=glint+edge*(0.115+0.47*metal)*rim+tint*(0.078+0.043*metal)+vec3(1.0,0.79,0.46)*flash;
}
"""


# Revolved cross sections [height, lateral radius, depth, z, peak]. Peak
# lowers the middle of the plate to make a pointed, heraldic silhouette.
class Forge:
	var pts := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var ix := PackedInt32Array()
	var flex := PackedVector2Array()

	func _stitch(a:int,b:int,n:int):
		for i in n:
			var j := (i+1)%n
			ix.append_array(PackedInt32Array([a+i,a+j,b+i,a+j,b+j,b+i]))

	func plate(c:Color, rings:Array, n:=12, ofs:=Vector3.ZERO, rot:=Basis.IDENTITY):
		for j in rings.size():
			var r:Array=rings[j]
			var first:=pts.size()
			var lo:Array=rings[maxi(j-1,0)]
			var hi:Array=rings[mini(j+1,rings.size()-1)]
			var slope:=float(lo[1]-hi[1])/maxf(0.0001,hi[0]-lo[0])
			for i in n:
				var a:=TAU*i/n
				var x:=sin(a)
				var z:=-cos(a)
				var y:float=r[0]-(float(r[4])*pow(absf(z),4.0) if r.size()>4 else 0.0)
				var cen:float=r[3] if r.size()>3 else 0.0
				pts.append(ofs+rot*Vector3(x*r[1],y,z*r[2]+cen))
				ns.append(rot*Vector3(x,slope,z*float(r[1])/maxf(0.00001,r[2])).normalized())
				cs.append(c)
			if j>0: _stitch(first-n,first,n)

	func oval(c:Color,center:Vector3,r:Vector3,n:=10,rot:=Basis.IDENTITY):
		var sections:=[]
		var rings:=3 if r.length_squared()<.0015 else (4 if n<=7 else 6)
		for j in rings+1:
			var a:=PI*(float(j)/rings-0.5)
			sections.append([r.y*sin(a),r.x*maxf(cos(a),0.002),r.z*maxf(cos(a),0.002)])
		plate(c,sections,n,center,rot)

	# Bending tapered sweeps for sculpted locks, tapered inlays and lens edges.
	func plume(c:Color,a:Vector3,b:Vector3,d:Vector3,w:float,thin:=0.7,n:=6):
		var t:=(d-a).normalized()
		var side:=t.cross(Vector3.UP)
		if side.length_squared()<0.03: side=t.cross(Vector3.RIGHT)
		side=side.normalized()
		for j in 6:
			var p:=j/5.0
			var point:=a.lerp(b,p).lerp(b.lerp(d,p),p)
			var axis:=(b-a).lerp(d-b,p).normalized()
			var z:=side.cross(axis).normalized()
			var rad:=w*(0.75+0.85*sin(p*PI))*pow(1.001-p,0.85)
			var first:=pts.size()
			for i in n:
				var angle:=TAU*i/n
				var v:=side*sin(angle)-z*cos(angle)*thin
				pts.append(point+v*rad)
				ns.append((v+axis*w*p*2.0).normalized())
				cs.append(c.lightened(0.2*p))
			if j>0: _stitch(first-n,first,n)

	# Curved locks have a rounded top, a parted edge and a separate shadow
	# plane below. Use a cubic guide so the wind lifts the tip after the turn.
	func lock(c:Color,a:Vector3,b:Vector3,d:Vector3,e:Vector3,w:float,normal:Vector3):
		flex.resize(pts.size())
		var seed:=a.x*13.0+e.z*16.0
		for j in 8:
			var t:=j/7.0
			var u:=1.0-t
			var center:=a*(u*u*u)+b*(3*t*u*u)+d*(3*u*t*t)+e*(t*t*t)
			var tangent:=((b-a)*u*u+2*(d-b)*u*t+(e-d)*t*t).normalized()
			var side:=tangent.cross(normal).normalized()
			var out:=side.cross(tangent)
			var rad:=w*(.78+.32*sin(PI*t))*pow(1.001-t,0.67)
			var first:=pts.size()
			for i in 7:
				var x:=sin(TAU*i/7.0)
				var z:=-cos(TAU*i/7.0)
				var v:=x*side+z*out*.56
				pts.append(center+rad*v)
				flex.append(Vector2(t,sin(seed)))
				ns.append((v+tangent*.17*t+out*.21).normalized())
				cs.append(c.lerp(Color("fffdf2"),.18+.24*z+.14*t).darkened(.11 if i==2 else .0))
			if j>0: _stitch(first-7,first,7)

	func line(c:Color,a:Vector3,b:Vector3,r:float,s:=1.0,facets:=6):
		var axis:=(b-a).normalized()
		var rot:=Basis(Quaternion(Vector3.UP,axis))
		plate(c,[[0.0,r,r],[a.distance_to(b),r*s,r*s]],facets,a,rot)

	func mount(parent:Node3D,mat:Material) -> MeshInstance3D:
		var m:=ArrayMesh.new()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=pts
		data[Mesh.ARRAY_NORMAL]=ns
		data[Mesh.ARRAY_COLOR]=cs
		if mat is ShaderMaterial:
			var response:=PackedVector2Array()
			var table:={}
			for c in cs:
				if not table.has(c):
					var surface:=Vector2(.12,.6)
					if c.r>.59 and c.g>c.b*1.425 and c.g>.29:
						surface=Vector2(.81,.30)
					elif c.b>.76 and c.g>.63:
						surface=Vector2(.23,.46) if not flex.is_empty() else Vector2(.83,.235)
					elif c.b>.67:
						surface=Vector2(.52,.28)
					elif c.b>c.r*1.49 and c.b>.29:
						surface=Vector2(.55,.39)
					elif c.b>c.r*1.49:
						surface=Vector2(.24,.55)
					table[c]=surface
				response.append(table[c])
			flex.resize(pts.size())
			data[Mesh.ARRAY_TEX_UV]=response
			data[Mesh.ARRAY_TEX_UV2]=flex
		data[Mesh.ARRAY_INDEX]=ix
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var obj:=MeshInstance3D.new()
		obj.mesh=m
		obj.material_override=mat
		parent.add_child(obj)
		return obj

var rig:=Node3D.new()
var chest:Node3D
var head:Node3D
var hands:Array[Node3D]=[]
var limbs:Array[Node3D]=[]
var sword:Node3D
var offhand:Node3D
var material:Material
var enamel:ShaderMaterial
var cloth:ShaderMaterial
var mantle_node:MeshInstance3D
var pennant:ShaderMaterial
var resting:=0.0
var hero:bool
var tank:bool
var swift:bool
var accent:Color
var sleeve:Color
var mail:Color
var trim:Color
var blade_length:float
var run:=0.0
var foot_cycle:=0.0
var torso_yaw:=0.0
var old_aim:=Vector3.FORWARD
var old_hand:=Vector3.ZERO
var _left_hand:=Vector3.ZERO
var _stance:=Vector3.ZERO
var _ankles:=[Vector3.ZERO,Vector3.ZERO]
var _lean:=0.
var _guard:=0.
var _step:=Vector3.ZERO
var _heading:=Vector3.FORWARD
var _bank:=0.
var _cloth_speed:=0.
var _cape_turn:=0.
var _grip_roll:=0.
var _anchor:=[Vector3.ZERO,Vector3.ZERO]
var _support:=[false,false]
var _heels:=[0.,0.]
var _last_ground:=Vector3.ZERO
var _both:=0.
var _cloth_torsion:=0.
var initialized:=false

func setup(kind:String):
	hero=kind=="hero"
	tank=kind=="heavy"
	swift=kind=="swift"
	accent=BLUE if hero else (BONE if swift else (NIGHT if tank else RED))
	sleeve=NIGHT if hero else (Color("c4b1a3") if swift else Color("302839"))
	mail=Color("314269") if hero else (Color("493e50") if tank else (Color("fff3dd") if swift else Color("c3b8ad")))
	trim=GOLD if hero or tank or swift else BONE
	blade_length=1.67 if hero else (1.15 if tank else (2.327 if swift else 1.48))
	add_child(rig)
	rig.scale=Vector3(1.48,1.25,1.35) if tank else (Vector3(0.8,0.89,0.83) if swift else Vector3.ONE)
	if hero:
		enamel=ShaderMaterial.new()
		var shader:=Shader.new()
		shader.code=ARMOUR
		enamel.shader=shader
		material=enamel
	else:
		var ordinary:=StandardMaterial3D.new()
		ordinary.vertex_color_use_as_albedo=true
		ordinary.vertex_color_is_srgb=true
		ordinary.roughness=0.40
		ordinary.metallic=0.22
		ordinary.cull_mode=BaseMaterial3D.CULL_DISABLED
		ordinary.emission_enabled=true
		ordinary.emission=Color(1.0,0.77,0.43)
		ordinary.emission_energy_multiplier=0.0
		material=ordinary
	_build_torso()
	_build_head()
	for s in [-1,1]:
		_build_leg(s)
		_build_arm(s)
	sword=_hammer() if tank else (_spear() if swift else _weapon())
	if tank: offhand=_shield()
	_build_cape()

func _star_pin(g:Forge,at:Vector3,radius:float,n:Vector3):
	var x:=Vector3.UP.cross(n).normalized()
	for i in 8:
		var a:=i*TAU/8
		var ray:=x*sin(a)+Vector3.UP*cos(a)
		var scale_factor:=1.0 if i%2==0 else .62
		g.line(LIGHT if i%2==0 else GOLD,at,at+ray*radius*scale_factor,radius*.16,.028)
	g.oval(CYAN,at+n*.003,Vector3.ONE*radius*.15,5)

func _build_torso():
	var g:=Forge.new()
	# Leather tunic, overlapping abdominal lames and ridged breastplate.
	g.plate(sleeve,[[-0.14,0.15,0.1],[0.01,0.189,0.129],[0.17,0.141,0.102],[0.4,0.226,0.148],[0.57,0.219,0.1],[0.615,0.075,0.09]],16)
	for j in 3:
		var h:=0.11+j*0.065
		var w:=0.162+j*0.013
		g.plate(mail.darkened(0.40-j*0.07),[[h,w,0.124,0,.036],[h+.016,w+.012,.138,0,.036],[h+.088,w+.002,.14,0,.028]])
		g.plate(trim,[[h+.008,w+.009,.135,0,.036],[h+.017,w+.014,.141,0,.036]])
	g.plate(mail,[[.303,.181,.136,0,.063],[.332,.202,.153,0,.055],[.447,.249,.178,-.008,.017],[.542,.238,.133],[.584,.162,.109],[.606,.084,.079]],16)
	g.plate(trim,[[.317,.195,.148,0,.063],[.33,.205,.158,0,.061]],16)
	if hero:
		g.plate(INK,[[.076,.181,.147],[.129,.173,.142]])
		g.plate(trim,[[.103,.181,.147],[.112,.179,.148]])
		for j in 16:
			var a:=j*TAU/16.
			var pt:=Vector3(.191*sin(a),.027,-.151*cos(a))
			g.oval(GOLD,pt,Vector3(.012,.014,.01),6)
	g.plate(LEATHER,[[-.018,.202,.158],[.06,.184,.149],[.077,.175,.141]],16)
	g.plate(trim,[[-.018,.204,.16],[-.005,.205,.16]],16)
	g.plate(trim,[[.065,.185,.153],[.077,.178,.144]],16)
	g.oval(trim,Vector3(0,.033,-.157),Vector3(.066,.056,.018),8)
	g.oval(accent,Vector3(0,.033,-.173),Vector3(.035,.035,.013),6)
	# Side skirts, hanging straps and brooches.
	for s in [-1,1]:
		var side:=Vector3(.17*s,.0,0)
		var rot:=Basis(Vector3.BACK,s*.23)
		g.plate(sleeve,[[-.172,.088,.16,0,.073],[-.154,.096,.165,0,.073],[-.05,.057,.132],[.035,.02,.088]],10,side,rot)
		g.plate(trim,[[-.172,.095,.164,0,.073],[-.162,.105,.17,0,.073]],10,side,rot)
		if hero:
			if s==1: g.plate(mail,[[.208,.207,.14,0,.051],[.245,.207,.138,0,.048],[.252,.202,.134,0,.052]])
			g.plate(trim,[[-.146,.102,.162,0,.066],[-.139,.104,.162,0,.066]],10,side,rot)
			for h in [-.09,-.047,-.002]:
				g.oval(GOLD,side+rot*Vector3(.075*s,h,.029),Vector3(.009,.009,.011),6)
			g.line(GOLD,Vector3(.017*s,.282,.144),Vector3(.171*s,.461,.115),.006,.87)
			g.line(GOLD,Vector3(.022*s,.282,.139),Vector3(.163*s,.402,.14),.004,.76)
		g.line(trim,Vector3(s*.201,.54,-.081),Vector3(0,.343,-.17),.014,.58)
		g.line(trim,Vector3(s*.165,.351,-.093),Vector3(0,.31,-.16),.009,.3)
		g.oval(trim,Vector3(.203*s,.553,-.104),Vector3(.055,.056,.025))
		g.oval(accent,Vector3(.203*s,.553,-.121),Vector3(.043,.043,.02))
		for k in 3:
			g.oval(GOLD,Vector3(.155*s,.03,.073*(k-1)),Vector3(.043,.015,.013),6)
	g.oval(trim,Vector3(0,.415,-.187),Vector3(.047,.078,.019),4)
	g.oval(CYAN if hero else RED,Vector3(0,.416,-.202),Vector3(.02,.052,.016),4)
	g.plate(INK,[[.514,.07,.081],[.712,.076,.079]])
	g.plate(accent.darkened(.36),[[.53,.138,.115,0,.077],[.574,.163,.153,0,.047],[.604,.126,.146,0,.019],[.65,.138,.117],[.655,.085,.085]],16)
	g.plate(accent,[[.551,.155,.157,0,.041],[.58,.164,.151,0,.023],[.622,.139,.139,-.006,.026]],16)
	chest=g.mount(rig,material)

func _build_head():
	var g:=Forge.new()
	if hero:
		# Broader temples, a tapered jaw and a lowered, swept brow. These
		# silhouettes remain distinct on both sides when the camera rotates.
		var cheek:=Color("da956e")
		g.plate(cheek,[[-.132,.03,.041,-.08],[-.116,.058,.074,-.058],[-.075,.094,.109,-.021],[-.039,.109,.124,-.016],[.008,.118,.123,-.012],[.064,.121,.122,-.009],[.141,.086,.091]],16)
		g.plate(cheek.lightened(.09),[[-.065,.006,.017,-.133],[-.056,.019,.016,-.147],[-.045,.013,.017,-.141],[.008,.005,.011,-.125]],8)
		g.line(Color("86392c"),Vector3(-.031,-.084,-.134),Vector3(.031,-.084,-.134),.0036)
		for s in [-1,1]:
			g.oval(cheek,Vector3(.116*s,-.033,-.013),Vector3(.021,.044,.026),8)
			g.oval(SKIN.darkened(.18),Vector3(.133*s,-.031,-.014),Vector3(.006,.023,.017),8)
			g.oval(trim,Vector3(.127*s,-.063,-.021),Vector3(.009,.011,.01),6)
			g.line(Color("322039"),Vector3(.014*s,-.001,-.138),Vector3(.087*s,.024,-.106),.008,.37)
			g.line(Color("221b30"),Vector3(.017*s,-.017,-.14),Vector3(.087*s,-.004,-.109),.010,.59)
			g.line(Color("fff3e1"),Vector3(.018*s,-.022,-.141),Vector3(.078*s,-.012,-.119),.007,.81)
			g.oval(Color("213d59"),Vector3(.044*s,-.019,-.135),Vector3(.01,.012,.008),8)
			g.oval(Color("9bdcfb"),Vector3(.046*s,-.013,-.143),Vector3(.004,.004,.003),6)
		g.plate(NIGHT,[[-.161,.104,.115],[-.128,.114,.114,.004],[-.095,.108,.082,.018]])
		g.oval(Color("b9b7d4"),Vector3(0,.067,.017),Vector3(.135,.124,.141),14)
		g.oval(Color("8889ab"),Vector3(0,.017,.069),Vector3(.12,.117,.115),12)
		# Fan out from the crown. Stagger clumps in the nape, temple and crown
		# tiers. They sweep in distinct directions instead of parallel spikes.
		for j in 3:
			for i in 9:
				var a:float=(i-4)*.372+.173*(j%2)
				var v:=Vector3(sin(a),0,cos(a))
				var side:=Vector3(cos(a),0,-sin(a))
				var pair:=sin(i*13.5+j*6.92)
				var twist:=cos(i*4.72+j*3.027)
				var lead:=Vector3(-.019,.15-j*.057,-.002)+v*.063
				var shoulder:=Vector3(.012,.174-j*.081+.022*pair,.011)+v*.153
				var curl:=Vector3(-.017,.064-j*.067+.024*twist,.046)+v*(.158+.017*pair)
				var end:=Vector3(.009,.09-j*.088+.041*twist,.119)+v*(.144+.046*pair)
				var hue:=Color("ebe8fa").lerp(Color("837c97"),.302*j+.133*pair)
				var outward:=(v+Vector3.UP*(.98-.3*j)).normalized()
				g.lock(hue,lead,shoulder-side*.035,curl+side*.048,end+side*(.054+.053*twist),.055-.006*j,outward)
		# A few upturned flyaways break the backlit silhouette.
		for i in 9:
			var k:=(i-4)*.25
			var x:=k*.1
			var r:=sin(4.2*i)
			g.lock(Color("f1ecfb"),Vector3(x,.125,-.046),
				Vector3(x+.04,.232+.045*r,-.008),Vector3(x-.035,.168-.072*k*k,.141),
				Vector3(x+.074*r,.225-.081*k*k+.037*r,.21+.042*r),.033+.007*r,Vector3.UP)
		for i in 8:
			var k:=(i-3.5)/3.5
			var z:=-.15+.082*k*k
			var x:=.132*k
			g.lock(Color("e1dff4").darkened(.057*absf(k)),Vector3(x*.47,.144,-.021),
				Vector3(x-.009,.183,z-.014),Vector3(x+.06,.094,z-.064),
				Vector3(x+.008,.071+.039*sin(i*5.1)-.099*k*k,z-.013),.04,Vector3(k*.65,.536,-1))
		for s in [-1,1]:
			var normal:=Vector3(.8*s,.56,-.21)
			g.lock(Color("d6d5e9"),Vector3(.055*s,.164,-.008),Vector3(.173*s,.119,-.132),
				Vector3(.118*s,.013,.022),Vector3(.191*s,.059,.131),.052,normal)
			g.lock(Color("f8efff"),Vector3(.043*s,.148,-.036),Vector3(.118*s,.248,-.028),
				Vector3(.119*s,.075,.136),Vector3(.165*s,.159,.252),.021,normal)
			g.lock(Color("ebe6fa"),Vector3(.058*s,.146,-.048),Vector3(.163*s,.19,-.079),
				Vector3(.158*s,.081,.124),Vector3(.171*s,.101,.175),.032,normal)
			g.lock(Color("fcf5ff"),Vector3(.026*s,.162,-.009),Vector3(.012*s,.249,-.142),
				Vector3(.086*s,.182,-.068),Vector3(.12*s,.237,.034),.012,normal)
			g.lock(Color("bbb9d9"),Vector3(.102*s,.09,-.062),Vector3(.146*s,.051,-.121),
				Vector3(.119*s,-.023,-.051),Vector3(.115*s,-.052,-.067),.025,normal)

	else:
		g.plate(mail,[[-.146,.075,.105,-.036],[-.042,.148,.155],[.037,.156,.161],[.114,.129,.123],[.173,.01,.017]],10)
		g.plate(INK,[[-.06,.143,.164,-.006,.035],[.015,.157,.172,0,.035]])
		g.plate(trim,[[.011,.16,.174,0,.035],[.031,.162,.17,0,.035]])
		g.oval(trim,Vector3(0,-.034,-.169),Vector3(.027,.125,.031),4)
		for s in [-1,1]:
			g.line(LIGHT,Vector3(.016*s,-.038,-.181),Vector3(.101*s,-.014,-.129),.009,.32)
			g.oval(trim,Vector3(.127*s,-.024,.0),Vector3(.034,.11,.066),6)
			if tank:
				g.plume(GOLD,Vector3(.131*s,.027,.0),Vector3(.354*s,.08,.018),Vector3(.278*s,.31,.04),.061,.96)
		if not tank and not swift:
			g.plume(RED,Vector3(0,.139,0),Vector3(0,.334,.1),Vector3(0,.039,.318),.065,.57)
		if tank:
			for i in 7:
				var x:float=(i-3.0)*.029
				g.line(INK,Vector3(x,-.024,-.167+x*x*3),Vector3(x*.71,-.118,-.162+x*x*3),.009,.79)
			for i in 20:
				var a:=TAU*i/20
				var b:=TAU*(i+1)/20
				g.line(GOLD,Vector3(0,.188+.109*sin(a),.076+.109*cos(a)),Vector3(0,.188+.109*sin(b),.076+.109*cos(b)),.012)
		if swift:
			g.plume(GOLD,Vector3(0,.074,-.128),Vector3(0,.016,-.225),Vector3(0,-.199,-.219),.047,.95)
			for i in 7:
				var x:=float(i-3)/3
				g.plume(Color("fffaef"),Vector3(x*.1,.096,-.045),Vector3(x*.15,.393-.1*absf(x),.132),Vector3(x*.173,.317-.156*absf(x),.58-.148*absf(x)),.049,.74)
			for j in [-1,1]:
				g.plume(trim,Vector3(.017*j,.004,-.178),Vector3(.149*j,.073,-.128),Vector3(.223*j,.134,.097),.029)
	head=g.mount(rig,material)

func _build_leg(s:int):
	var g:=Forge.new()
	g.plate(sleeve,[[-.49,.075,.084],[-.318,.097,.099],[-.159,.113,.119],[-.067,.119,.12],[.027,.095,.091],[.063,.05,.064]])
	g.plate(LEATHER,[[-.34,.101,.105],[-.291,.104,.111]])
	for h in [-.329,-.296]:
		g.plate(trim,[[h,.104,.111],[h+.009,.105,.112]])
	g.oval(trim,Vector3(.102*s,-.312,.0),Vector3(.013,.027,.028),6)
	if hero:
		g.plate(mail,[[-.262,.11,.112,0,.037],[-.228,.112,.114,0,.027],[-.186,.115,.122]])
		g.plate(GOLD,[[-.266,.111,.113,0,.037],[-.255,.114,.116,0,.037]])
		g.line(GOLD,Vector3(.111*s,-.174,.0),Vector3(.10*s,-.285,.0),.006,.81)
	g.line(mail,Vector3(s*.08,-.076,-.084),Vector3(.073*s,-.286,-.07),.023,.51)
	limbs.append(g.mount(rig,material))
	g=Forge.new()
	g.plate(INK,[[-.493,.07,.082],[-.411,.071,.078],[-.195,.092,.105],[-.049,.082,.089],[.01,.07,.067]])
	g.plate(mail.darkened(.17),[[-.405,.068,.077],[-.388,.076,.086],[-.157,.104,.107],[-.121,.098,.11],[-.089,.082,.088]])
	g.plate(trim,[[-.154,.102,.114,0,.035],[-.139,.111,.118,0,.035],[-.123,.104,.116,0,.035]])
	if hero:
		for h in [-.365,-.291,-.216]:
			var rad:float=.075+(.38+h)*.15
			g.plate(INK,[[h,rad,.094,0,.026],[h+.024,rad+.003,.101,0,.024]])
			g.plate(trim,[[h+.019,rad+.001,.098,0,.026],[h+.024,rad+.003,.101,0,.024]])
		_star_pin(g,Vector3(.089*s,-.254,.013),.042,Vector3.RIGHT*s)
	if hero:
		var spin:=Basis(Vector3.FORWARD,-.142*s)
		g.plate(mail.darkened(.21),[[-.106,.076,.049,0,.055],[-.082,.098,.065,0,.045],[.01,.086,.062],[.058,.063,.049],[.095,.004,.018]],8,Vector3(.063*s,-.068,.018),spin)
		g.plate(trim,[[-.106,.078,.05,0,.055],[-.098,.088,.062,0,.049]],8,Vector3(.063*s,-.068,.018),spin)
		_star_pin(g,Vector3(.163*s,-.1,.033),.049,Vector3.RIGHT*s)
		g.line(GOLD,Vector3(0,-.187,.112),Vector3(.002,-.395,.091),.009,.08)
	g.line(trim,Vector3(0,-.17,-.114),Vector3(.0,-.402,-.082),.013,.16)
	g.oval(mail,Vector3(.0,0,-.039),Vector3(.099,.111,.082),8)
	g.oval(trim,Vector3(.0,.012,-.117),Vector3(.07,.081,.017),4)
	g.oval(sleeve,Vector3(.0,.012,-.126),Vector3(.048,.061,.015),4)
	g.plate(trim,[[-.446,.074,.082],[-.419,.076,.086]])
	if hero:
		# A tapered raised rib down the greave continues the line of
		# the knee plate when the rear leg is foreshortened.
		g.plate(NIGHT,[[-.391,.012,.016],[-.318,.026,.032],[-.156,.033,.075],[-.136,.027,.06]],7,Vector3(.071*s,0,.027))
		g.line(GOLD,Vector3(.105*s,-.15,.008),Vector3(.084*s,-.389,.024),.007,.28)
		g.line(BRONZE,Vector3(.086*s,-.389,.021),Vector3(.075*s,-.424,.038),.006,.86)
	limbs.append(g.mount(rig,material))
	g=Forge.new()
	g.oval(INK,Vector3(0,-.001,.0),Vector3(.084,.087,.098))
	g.plate(LEATHER,[[-.115,.093,.183,-.077],[-.081,.098,.186,-.077],[-.056,.098,.183,-.077]],10)
	g.plate(trim,[[-.083,.099,.187,-.077],[-.072,.099,.185,-.077]],10)
	g.plate(sleeve,[[-.073,.099,.183,-.077],[-.022,.088,.157,-.053],[.051,.076,.087]],10)
	g.oval(mail,Vector3(0,-.047,-.178),Vector3(.093,.044,.091),8)
	g.oval(INK,Vector3(0,-.112,-.124),Vector3(.09,.011,.122),8)
	g.oval(INK,Vector3(0,-.112,.038),Vector3(.08,.011,.06),8)
	if hero:
		g.plate(NIGHT,[[-.091,.08,.051],[-.028,.09,.055],[.017,.059,.032],[.054,.003,.002]],8,Vector3(0,0,.064))
		g.line(trim,Vector3(.087*s,-.069,.074),Vector3(.05*s,.032,.087),.005,.73)
		g.line(BRONZE,Vector3(.092*s,-.073,-.14),Vector3(.075*s,-.02,-.154),.006,.6)
		g.line(trim,Vector3(.075*s,-.02,-.154),Vector3(0,.004,-.165),.006,.66)
	limbs.append(g.mount(rig,material))

func _build_arm(s:int):
	var g:=Forge.new()
	g.plate(sleeve,[[-.358,.064,.071],[-.25,.074,.075],[-.147,.092,.092],[.028,.079,.074]])
	g.plate(LEATHER,[[-.259,.078,.08],[-.198,.089,.089]])
	g.plate(trim,[[-.247,.081,.083],[-.229,.084,.086]])
	g.oval(INK,Vector3(0,-.327,.0),Vector3(.074,.084,.076),8)
	if hero:
		g.plate(mail.darkened(.16),[[-.413,.002,.016],[-.37,.064,.052],[-.316,.08,.067],[-.285,.061,.048],[-.239,.004,.016]],8,Vector3(.031*s,0,.033))
		g.line(GOLD,Vector3(.029*s,-.252,.064),Vector3(.046*s,-.322,.106),.006,1.08)
		g.line(GOLD,Vector3(.046*s,-.322,.106),Vector3(.035*s,-.405,.054),.007,.46)
	var k:=1.31 if tank else (0.86 if swift else 1.0)
	# Segmented shoulder pauldron with concentric gilded rim.
	for j in 2:
		var v:=Vector3(.02*s,.002-.096*j,.0)
		var r:=(.151 if hero else .161)*k-.026*j
		g.plate(mail.darkened(.17*j),[[-.09,r*.82,r*.82],[-.064,r*.95,r*.95],[-.018,r,r],[.061,r*.91,r*.91],[.12,r*.6,r*.6],[.138,.003,.003]],12,v)
		g.plate(BRONZE,[[-.091,r*.86,r*.86],[-.076,r*.98,r*.98],[-.022,r*1.01,r*1.01]],14,v)
		g.plate(trim,[[-.081,r*.91,r*.91],[-.066,r*1.01,r*1.01],[-.041,r*1.016,r*1.016],[-.032,r*.99,r*.99]],14,v)
		g.plate(LIGHT,[[-.071,r*1.02,r*1.02],[-.064,r*1.023,r*1.023]],14,v)
		if hero:
			g.plate(mail.darkened(.23),[[-.018,r*1.02,r*1.02],[.001,r*1.015,r*1.015],[.064,r*.935,r*.935],[.12,r*.634,r*.634],[.136,.008,.019]],14,v)
			g.plate(trim,[[.007,r*1.021,r*1.021],[.014,r*1.02,r*1.02]],14,v)
	g.oval(trim,Vector3((.021+.149*k)*s,.016,.0),Vector3(.021,.061,.064),10)
	g.oval(accent,Vector3((.03+.149*k)*s,.016,.0),Vector3(.014,.052,.053),10)
	if hero:
		_star_pin(g,Vector3(.194*s,.016,0),.055,Vector3.RIGHT*s)
		for j in 9:
			var a:=float(j+1)/10.0*PI
			g.oval(LIGHT,Vector3((.021+.151*sin(a))*s,-.05,.15*cos(a)),Vector3.ONE*.008,6)
		# Cloak brooch centered behind each shoulder.
		g.oval(trim,Vector3(.014*s,.058,.147),Vector3(.072,.071,.025),12)
		g.oval(BLUE,Vector3(.014*s,.058,.157),Vector3(.062,.063,.024),12)
		_star_pin(g,Vector3(.014*s,.058,.182),.059,Vector3.BACK)
	else:
		g.oval(LIGHT,Vector3((.042+.16*k)*s,.016,.0),Vector3(.007,.043,.019),4)
	if tank:
		g.plume(GOLD,Vector3(.078*s,.056,.0),Vector3(.19*s,.177,.027),Vector3(.237*s,.28,.047),.058)
	limbs.append(g.mount(rig,material))
	g=Forge.new()
	g.plate(INK,[[-.321,.047,.056],[-.197,.073,.069],[-.038,.077,.083],[.004,.063,.065]])
	g.plate(mail,[[-.276,.056,.061],[-.174,.076,.078],[-.092,.083,.087],[-.06,.081,.08]])
	g.plate(trim,[[-.276,.062,.066],[-.255,.065,.072]])
	g.plate(trim,[[-.102,.086,.09],[-.076,.086,.091]])
	if hero:
		g.plate(BRONZE,[[-.277,.062,.068],[-.27,.068,.073],[-.261,.068,.072]])
		g.plate(LIGHT,[[-.264,.068,.072],[-.259,.068,.073]])
		g.plate(NIGHT,[[-.25,.006,.008],[-.18,.023,.041],[-.117,.025,.05],[-.094,.006,.009]],6,Vector3(.064*s,0,0))
		g.line(LIGHT,Vector3(.092*s,-.133,.011),Vector3(.079*s,-.237,.0),.006,.19)
		for j in 3:
			var a:=j*TAU/3
			g.line(GOLD,Vector3(.083*sin(a),-.108,.083*cos(a)),Vector3(.061*sin(a+.351),-.259,.061*cos(a+.351)),.006,.18)
			g.line(GOLD,Vector3(.083*sin(a),-.108,.083*cos(a)),Vector3(.059*sin(a-.352),-.259,.059*cos(a-.352)),.006,.18)
	g.line(trim,Vector3(.083*s,-.111,.0),Vector3(.059*s,-.249,.0),.013,.4)
	limbs.append(g.mount(rig,material))
	g=Forge.new()
	g.oval(INK,Vector3(.021*s,-.008,.016),Vector3(.059,.084,.053))
	for j in 4:
		var point:=Vector3(.017*s,.048-j*.035,-.044)
		g.oval(INK,point,Vector3(.062,.018,.037),8)
		g.oval(mail.darkened(.38),point+Vector3(.018*s,.001,-.019),Vector3(.029,.017,.024),7)
		g.oval(sleeve,point+Vector3(-.049*s,-.003,.031),Vector3(.022,.02,.044),7)
	g.oval(mail,Vector3(.047*s,.01,-.014),Vector3(.027,.053,.052),6)
	g.line(INK,Vector3(-s*.049,.058,.03),Vector3(-s*.051,.015,-.056),.027,.86)
	hands.append(g.mount(rig,material))

func _hammer() -> Node3D:
	var g:=Forge.new()
	g.plate(LEATHER,[[-.369,.001,.001],[-.307,.046,.046],[-.234,.036,.036],[.778,.038,.038],[1.104,.054,.054]],10)
	g.plate(GOLD,[[-.365,.003,.003],[-.314,.073,.073],[-.245,.041,.041]],8)
	for j in 12:
		var h:=-.189+.074*j
		g.plate(BRONZE,[[h,.041,.041],[h+.028,.041,.041]],10)
	g.plate(GOLD,[[.607,.056,.056],[.694,.068,.068],[.763,.126,.124]],8)
	g.plate(GOLD,[[1.01,.087,.087],[1.073,.079,.079],[1.146,.003,.003]],8)
	var o:=Vector3(0,.892,.0)
	var r:=Basis(Vector3.BACK,PI*.5)
	var w:=.343
	g.plate(mail,[[-w,.085,.084],[-.322,.173,.176],[-.199,.178,.178],[-.167,.137,.137],[.167,.137,.137],[.199,.178,.178],[.322,.173,.176],[w,.087,.084]],8,o,r)
	for s in [-1,1]:
		g.plate(GOLD,[[-.042,.171,.171],[-.019,.187,.187],[.019,.187,.187],[.042,.171,.171]],8,o+Vector3(.298*s,0,0),r)
		g.plate(GOLD,[[-.025,.153,.153],[.0,.187,.187],[.025,.153,.153]],8,o+Vector3(.192*s,0,0),r)
		g.plate(BRONZE,[[-.029,.135,.135],[.0,.153,.153],[.029,.135,.135]],8,o+Vector3(.07*s,0,0),r)
	g.oval(GOLD,o,Vector3(.134,.134,.17),8)
	g.oval(INK,o,Vector3(.098,.098,.184),8)
	g.oval(LIGHT,o,Vector3(.073,.073,.197),4)
	return g.mount(rig,material)

func _shield() -> Node3D:
	var g:=Forge.new()
	# A bowed heater shield with radiating brass spokes and an eight-point star.
	g.plate(INK,[[-.736,.002,.002],[-.588,.285,.082],[-.534,.362,.094],[.397,.378,.088],[.489,.295,.077],[.493,.009,.041]],12)
	g.plate(mail,[[-.666,.012,.016],[-.525,.271,.076],[-.478,.332,.094],[.385,.347,.09],[.456,.239,.077],[.525,.008,.048]],12,Vector3(0,0,-.029))
	for s in [-1,1]:
		var points:=[Vector3(0,-.74,-.009),Vector3(.285*s,-.589,-.019),Vector3(.365*s,-.543,-.023),
			Vector3(.378*s,.468,-.022),Vector3(.235*s,.431,-.077),Vector3(0,.582,-.077)]
		for i in range(1,points.size()):
			g.line(GOLD,points[i-1],points[i],.033,1.0,8)
			g.oval(GOLD,points[i],Vector3(.036,.036,.036),8)
		for i in 6:
			g.oval(LIGHT,Vector3(.34*s,-.42+.148*i,-.076),Vector3(.016,.016,.013),7)
		for h in [-.294,-.196,.064,.157]:
			g.line(BRONZE,Vector3(.361*s,h,-.056),Vector3(.112*s,h,-.137),.013)
		g.line(GOLD,Vector3(.249*s,.422,-.089),Vector3(.117*s,.197,-.147),.011)
		g.line(GOLD,Vector3(.239*s,-.523,-.097),Vector3(.103*s,-.286,-.151),.011)
	var center:=Vector3(0,-.048,-.144)
	for j in 24:
		var a:=j*TAU/24.0
		var v:=Vector3(sin(a),cos(a),0.0)
		var v2:=Vector3(sin(a+TAU/24.0),cos(a+TAU/24.0),0.0)
		g.line(GOLD,center+v*.277,center+v2*.277,.014,1.0,8)
		if j%3==0:
			g.line(GOLD,center,center+v*(.472 if j%12==0 else .241),.043,.033)
		else:
			g.line(BRONZE,center+v*.223,center+v*.273,.007,.82)
	g.oval(trim,center,Vector3(.114,.114,.061),10)
	g.oval(INK,center+Vector3(0,0,-.03),Vector3(.085,.085,.051),10)
	g.oval(LIGHT,center+Vector3(0,0,-.05),Vector3(.058,.058,.044),4)
	return g.mount(rig,material)

func _spear() -> Node3D:
	var g:=Forge.new()
	g.plate(BRONZE,[[-.944,.001,.001],[-.767,.044,.043],[-.658,.025,.025],[1.687,.025,.025],[1.727,.052,.052]],8)
	g.plate(LEATHER,[[-.253,.038,.038],[.192,.036,.036]],10)
	for h in [-.666,-.278,.19,.707,1.286,1.467]:
		g.plate(GOLD,[[h,.026,.026],[h+.047,.04,.04],[h+.087,.026,.026]],8)
	g.plate(GOLD,[[1.568,.052,.052],[1.63,.127,.074],[1.825,.094,.05],[2.327,.001,.001]],4)
	g.plate(SILVER,[[1.783,.111,.038],[2.327,.001,.001]],4)
	g.plate(INK,[[1.667,.077,.074],[1.873,.059,.054],[2.198,.001,.016]],4)
	g.oval(GOLD,Vector3(0,1.657,.0),Vector3(.075,.075,.085),8)
	g.oval(CYAN,Vector3(0,1.657,.0),Vector3(.053,.053,.093),6)
	for s in [-1,1]:
		g.plume(GOLD,Vector3(s*.093,1.756,0),Vector3(s*.2,1.618,0),Vector3(s*.059,1.522,0),.032,.92)
	return g.mount(rig,material)

func _weapon() -> Node3D:
	var g:=Forge.new()
	var w:=.057
	g.plate(LEATHER,[[-.322,.02,.021],[-.282,.033,.033],[.152,.03,.031]])
	for i in 8:
		var h:=-.24+i*.046
		g.plate(BRONZE,[[h,.034,.034],[h+.012,.034,.034]])
	g.plate(trim,[[-.394,.002,.002],[-.334,.061,.055],[-.271,.033,.028],[-.249,.035,.031]],6)
	g.oval(CYAN if hero else RED,Vector3(0,-.325,.0),Vector3(.038,.035,.065),6)
	# Lozenge-section silver blade. Edges, spine, fuller and primary bevel
	# are separate surfaces in the same rigid mesh.
	var near:=.194
	var far:=blade_length
	g.plate(SILVER if not tank else BONE,[[near,w*.92,.023],[near+.177,w*1.11,.025],[far*.79,w*.71,.018],[far,.0004,.0004]],4)
	for s in [-1,1]:
		g.line(LIGHT if tank else SILVER,Vector3(w*1.11*s,near+.174,0),Vector3(w*.71*s,far*.79,0),.008,.73)
		g.line(Color.WHITE,Vector3(w*.71*s,far*.79,0),Vector3(0,far,.0),.006,.072)
		g.plume(trim,Vector3(.014*s,.133,.0),Vector3(.14*s,.158,.0),Vector3(.211*s,.044,.0),.034,.77)
		g.plume(BRONZE,Vector3(.029*s,.137,.0),Vector3(.121*s,.197,.0),Vector3(.165*s,.224,.0),.038,.76)
		for side in [-1,1]:
			g.plume(LIGHT,Vector3(.031*s,.135,.057*side),Vector3(.147*s,.122,.032*side),Vector3(.208*s,.049,.0),.01,.72)
			g.line(GOLD,Vector3(.136*s,.141,.024*side),Vector3(.0,.341,.033*side),.012,.085)
			g.line(LIGHT,Vector3(.136*s,.141,.024*side),Vector3(.0,.071,.029*side),.007,.211)
		g.plume(LIGHT,Vector3(.052*s,.17,.0),Vector3(.134*s,.168,.0),Vector3(.174*s,.258,.0),.023,.85)
		g.line(trim,Vector3(.145*s,.108,-.033),Vector3(.016*s,.324,-.022),.015,.2)
	g.plate(mail.darkened(.05),[[.245,w*.62,.03],[.38,w*.52,.035],[far*.84,.001,.018]],4)
	g.plate(LIGHT,[[.271,.009,.034],[.314,.006,.036],[far*.721,.001,.023]],4)
	g.plate(BRONZE,[[.064,.014,.022],[.155,.118,.069],[.263,.069,.039],[.335,.005,.013]],4)
	g.oval(INK,Vector3(0,.179,.0),Vector3(.087,.079,.073),8)
	for s in [-1,1]:
		g.oval(GOLD,Vector3(0,.179,.042*s),Vector3(.074,.071,.043),6)
	g.oval(LIGHT,Vector3(0,.179,.0),Vector3(.064,.054,.088),8)
	g.oval(Color("0591c3") if hero else RED,Vector3(0,.179,.0),Vector3(.049,.045,.101),6)
	g.oval(Color.WHITE,Vector3(-.008,.186,0),Vector3(.012,.017,.106),4)
	if hero:
		# Dark sapphire channel edged in steel. The crossguard repeats
		# the compass motif in the cloak clasp.
		g.plate(Color("193965"),[[.269,.013,.038],[.357,.019,.041],[far*.86,.001,.018]],4)
		g.plate(Color("b8f5ff"),[[.292,.005,.046],[.461,.006,.041],[far*.795,.001,.021]],4)
		for face in [-1,1]:
			var hub:=Vector3(0,.179,.081*face)
			for i in 8:
				var angle:=i*TAU/8.
				var ray:=Vector3(sin(angle),cos(angle),-.12*face)
				var span:=.106 if i%2==0 else .075
				g.line(LIGHT,hub+ray*.043,hub+ray*span,.012,.064,4)
	return g.mount(rig,material)

func grip() -> Vector3:
	return sword.global_position

func hilt() -> Vector3:
	# Base of the striking part, not the end of the polearm's shaft.
	var t:=1.55 if swift else (.69 if tank else .22)
	return sword.to_global(Vector3.UP*t)

func tip() -> Vector3:
	return sword.to_global(Vector3.UP*blade_length)

func _build_cape():
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.4,1.7)
	plane.subdivide_width=39 if hero else 19
	plane.subdivide_depth=30 if hero else 13
	cloth=ShaderMaterial.new()
	cloth.shader=preload("res://art3d/knight_cape.gdshader")
	cloth.set_shader_parameter("mantle",hero)
	cloth.set_shader_parameter("heavy",tank)
	cloth.set_shader_parameter("lancer",swift)
	var mi:=MeshInstance3D.new()
	mi.mesh=plane
	mi.material_override=cloth
	mi.custom_aabb=AABB(Vector3(-1.6,-1.2,-.3),Vector3(3.2,2.3,2.6))
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	chest.add_child(mi)
	mantle_node=mi
	if hero:
		pennant=cloth.duplicate()
		pennant.set_shader_parameter("lining",true)
		var lining:=MeshInstance3D.new()
		lining.mesh=plane
		lining.material_override=pennant
		lining.custom_aabb=mi.custom_aabb
		mi.add_child(lining)

# Analytic two-joint IK. The pole vector keeps elbows out and knees forward.
func _bend(a:Vector3,b:Vector3,pole:Vector3,length1:float,length2:float)->Vector3:
	var ab:=b-a
	var d:=maxf(.025,ab.length())
	var along:=ab/d
	var u:=clampf((d*d+length1*length1-length2*length2)/(2.0*d),.025,d*.70)
	var h:=sqrt(maxf(0.0,length1*length1-u*u))
	return a+ab*(u/d)+(pole-along*along.dot(pole)).normalized()*h

func _set_link(item:Node3D,a:Vector3,b:Vector3,length:float):
	var v:=(b-a).normalized()
	var side:=Vector3.RIGHT-v*v.x
	if side.length_squared()<.01: side=Vector3.BACK-v*v.z
	side=side.normalized()
	var axis:=-v
	item.transform=Transform3D(Basis(side,axis*a.distance_to(b)/length,side.cross(axis)),a)

func _blade_pose(item:Node3D,at:Vector3,d:Vector3,twist:float):
	var axis:=d.normalized()
	var side:=axis.cross(Vector3.UP)
	if side.length_squared()<.02: side=axis.cross(Vector3.BACK)
	side=side.normalized().rotated(axis,twist)
	item.transform=Transform3D(Basis(side,axis,side.cross(axis)),at)

func reset_motion():
	initialized=false
	_support.fill(false)
	_heels.fill(0.)
	_both=0.
	_cloth_torsion=0.
	_step=Vector3.ZERO
	run=0.
	resting=0.
	foot_cycle=0.
	_bank=0.
	_guard=0.
	_cape_turn=0.
	_cloth_speed=0.
	_heading=Vector3.FORWARD

func travel(local_step:Vector3, spin:float, dt:float):
	_step=Vector3(local_step.x,0.,local_step.z)
	# Let the torso lead a turn and the free edge of the cloak trail it.
	_bank=lerpf(_bank,clampf(spin*.016,-.20,.20),1.-exp(-dt*12.))
	_cape_turn=lerpf(_cape_turn,clampf(spin*.058,-.52,.52),1.-exp(-dt*6.7))
	if _step.length()>.0002:
		_heading=_heading.lerp(_step.normalized(),1.-exp(-dt*16.))

# Use distance travelled for stride phase. Each planted foot moves rearward
# at ground speed until toe-off, then swings forward on a smooth arc.
func _pace(k:int,side:float,cycle:float,contact:float)->Vector3:
	var u:=fposmod(foot_cycle/TAU+.5*k,1.)
	var swing:=clampf((u-contact)/(1.-contact),0.,1.)
	var lift:=sin(swing*PI)*(1.+.27*cos(swing*PI))
	var reach:float=.5-u/contact if u<contact else smoothstep(0.,1.,swing)-.5
	var q:=_heading.normalized()*reach*(cycle*contact)
	q.x+=(.204 if hero else .162)*side
	q.y=.121+lift*(.242 if hero or swift else .17)
	return q

func pose(f:Dictionary,t:float,dt:float,finale:=0.):
	var state:String=f.state
	var p:float=f.p
	var ground:=global_position*Vector3(1,0,1)
	var stride_distance:=ground.distance_to(_last_ground) if initialized else 0.
	_last_ground=ground
	var moving:=state in ["run","charge","block"] and _step.length()>.002
	var dash:=state=="dash" or state=="thrust"
	var air:=state=="jump"
	var cut:=state=="slash" or state=="strike"
	var wind:=state=="wind" or state=="hold"
	var fallen:=smoothstep(0.0,.81,p) if state=="dead" else 0.0
	var hurt:=sin(PI*p) if state=="stun" else 0.0
	var jump:=sin(PI*p) if air else 0.0
	var low:=1.0-smoothstep(.24,.98,p) if state=="land" else 0.0
	var recover:=1.0-smoothstep(.60,1.0,p) if state=="recover" else 0.0
	var rush:=sin(sqrt(p)*PI) if dash else 0.0
	var slide:=rush if state=="dash" else 0.0
	var charge:=smoothstep(.0,.84,p) if state=="charge" else 0.0
	var focus:=smoothstep(.0,.9,p) if wind else 0.0
	_guard=lerpf(_guard,1. if state=="block" else 0.,1.-exp(-dt*44.))
	var brace:=_guard
	var flash:float=f.get("flash",0.0)
	var blend:=1.0-exp(-dt*20.0) if initialized else 1.0
	var walking:=state in ["charge","block"]
	run=lerpf(run,(.58 if walking else 1.) if moving else 0.0,blend)
	# Rise out of the lunge and salute as the final chime rings out.
	var salute:=smoothstep(.35,1.21,finale)
	resting=lerpf(resting,1.-salute if hero and state=="idle" else 0.0,blend)
	var cycle:=1.26 if walking else (2.32 if hero or swift else 1.69)
	var contact:=.548 if walking or tank else (.423 if hero else .409)
	if moving: foot_cycle=fposmod(foot_cycle+TAU*minf(.195,stride_distance/rig.scale.z)/cycle,TAU)
	var stride:=cos(foot_cycle)*run
	var bob:=.033*run*(1.+cos(foot_cycle*2.0+.44))
	var breath:=.013*sin(t*3.24)
	var strike:=0.0
	var press:=0.0
	var lift_both:=0.0
	var hand:=Vector3(.438,.22,-.302)
	var aim:=Vector3(.38,-.18,-1.0)
	var roll:=1.18
	var turn:=-.23
	var left:=Vector3(-.361,.257,-.414)
	if not hero:
		hand=Vector3(.406,.194,-.328)
		aim=Vector3(-.27,.49,-1.0)
	if hero and state=="idle":
		var guard_shift:=.5+.5*sin(t*1.857)
		hand=Vector3(.605,-.059+guard_shift*.094,-.428)
		aim=Vector3(.472,-.401+.121*guard_shift,-1.0)
		left=Vector3(-.341,-.261+guard_shift*.107,-.478)
		turn=-.41+.162*guard_shift
	if run>.01:
		hand=hand.lerp(Vector3(.488,.138+.092*stride,-.232-stride*.201) if hero else Vector3(.418,.077,.019-stride*.132),run)
		aim=aim.lerp(Vector3(.47,-.243+.102*stride,-.89) if hero else Vector3(.63,-.29,-.63),run)
		left=left.lerp(Vector3(-.362,.145-.177*stride,-.133+.366*stride),run)
		turn+=stride*.277
	if state=="block":
		lift_both=1.
		hand=Vector3(.008,.478,-.494)
		aim=Vector3(-.644,.798,-.325)
		left=hand-aim.normalized()*.152
		left.x-=.065
		turn=.514
		roll=.53
	elif air:
		lift_both=1.-smoothstep(.67,.94,p)
		hand=Vector3(.148,.951,-.151).lerp(Vector3(.313,.18,-.459),smoothstep(.61,.95,p))
		aim=Vector3(.373,.86,.62).lerp(Vector3(.34,-.19,-.938),smoothstep(.61,.96,p))
		left=hand-aim.normalized()*.141+Vector3(-.047,.007,-.012)
	elif state=="charge" or dash:
		var thrust:=smoothstep(.0,.36,p) if state=="thrust" else 0.0
		hand=Vector3(.428,.285,.146).lerp(Vector3(.165,.352,-.736),thrust)
		aim=Vector3(-.148,.026,-1.0)
		press=thrust
		if state=="dash":
			aim=Vector3(.73,-.19,.85)
			hand=Vector3(.497,.10,.187)
		left=Vector3(-.365,.369,-.589).lerp(Vector3(-.432,.314,.363),thrust)
		left=left.lerp(Vector3(-.364,-.626,-.235),slide)
		turn=lerpf(-.67,.629,thrust)
	elif wind:
		hand=hand.lerp(Vector3(.428,.562,.217),focus)
		aim=aim.lerp(Vector3(1.0,.41,.436).normalized(),focus)
		left=left.lerp(Vector3(-.366,.391,-.528),focus)
		turn=-.78*focus
		if tank:
			hand.y+=.196*focus
			aim.y+=.672*focus
		if swift:
			aim=Vector3(-.152,-.096,-1.0)
	elif cut:
		var index:=int(f.get("combo",0))
		var sign_swing:=-1.0 if index==1 else 1.0
		var finish:=index==2 or tank
		# The elbow leads the edge. Cross the opponent's centre line on
		# the first active frame, then let the weight finish the cut.
		var sweep:=smoothstep(.097,.548,p-.024 if index==1 else p) if hero else smoothstep(.0,.527,p)
		var hold:=smoothstep(.0,.13,p) if hero else 1.0
		var settle:=smoothstep(.666,1.0,p)
		var angle:=lerpf(1.897,-1.94,sweep)*sign_swing
		var high:=lerpf(.535,-.362,sweep)
		if index==1:
			high=lerpf(-.271,.587,sweep)
		if finish:
			angle*=.61
			high=lerpf(1.29,-.447,sweep)
			lift_both=hold*(1.-settle)
		var dir:=Vector3(sin(angle),high,-cos(angle)).normalized()
		var elbow_lead:=angle*.758-.176*sign_swing
		var reach:=Vector3(.212+.455*sin(elbow_lead),.363+high*.335,-.191-.514*cos(elbow_lead))
		if hero:
			press=smoothstep(.108,.419,p)*(1.-settle)
			if finish:
				reach=Vector3(.042+.188*sin(angle),.375+.386*high,-.218-.347*cos(angle))
		hand=hand.lerp(reach,hold*(1.0-settle))
		aim=aim.lerp(dir,hold*(1.0-settle))
		turn=lerpf(turn,clampf(-angle*.411+.164*sign_swing,-.738,.754),hold*(1.0-settle))
		roll-=.644*hold*(1.0-settle)
		left=left.lerp(Vector3(-.498,.263,-.196-.358*sin(angle)),hold*(1.-settle))
		strike=sin(PI*sweep)
		if swift:
			hand=Vector3(.202,.365,-.514)
			aim=Vector3(-.138,.0,-1.0)
	elif recover>.0 or low>.0:
		hand.y-=.164*(recover+low)
		aim=aim.lerp(Vector3(.87,-.284,-.42),recover+low)
		left=left.lerp(Vector3(-.48,-.262,-.307),low)
	elif hurt>.0:
		hand.y+=.285*hurt
		aim.y+=.553*hurt
		left.x-=.259*hurt
	if swift:
		if not wind and not cut:
			aim=Vector3(.295,.348,-1)
		if wind:
			hand=Vector3(.463,.259,.265)
			left=Vector3(-.461,.315,-.523)
		if cut:
			hand=Vector3(.193,.404,-.624)
			left=Vector3(-.385,.46,.485)
			turn=.68
			strike=1.0-p
		roll=.494
	if tank:
		left=Vector3(-.429,.256,-.416)
		if wind:
			left.x-=.145*focus
			left.z+=.235*focus
		if cut:
			left.x-=.195
			left.z+=.311
		roll=.15
	if salute>0.:
		var sweep:=smoothstep(.68,1.39,finale)
		hand=hand.lerp(Vector3(.32,.13,-.41),salute)
		hand=hand.lerp(Vector3(.082,.423,-.406),sweep)
		aim=aim.slerp(Vector3(.92,.11,-.46),salute)
		aim=aim.slerp(Vector3(-.07,.996,-.12),sweep)
		left=left.lerp(Vector3(-.28,-.076,-.094),salute)
		turn=lerpf(turn,.15,salute)
		roll=lerpf(roll,.21,sweep)
	var forward:=.162+resting*(.404+.043*sin(t*1.857))+.21*slide+.233*brace+(.289 if hero else .23)*run+.465*rush+.36*low+.27*recover-.315*hurt+.154*strike+.127*press+.16*charge+.18*jump
	forward-=.125*salute
	var body_blend:=1.-exp(-dt*(37. if low>0. or dash or cut else 24.)) if initialized else 1.
	_lean=lerpf(_lean,forward,body_blend)
	forward=_lean
	torso_yaw=lerpf(torso_yaw,turn,body_blend)
	var torso:=Basis(Vector3.RIGHT,-forward)*Basis(Vector3.UP,torso_yaw)*Basis(Vector3.BACK,.053*stride-.078*focus+_bank)
	var hip:=Vector3(-stride*.044+.042*press,.883-.189*resting+breath+bob-(.123*run if hero else .0)-.205*rush-.128*slide-.243*low-.082*focus-.099*charge-.063*strike-.133*brace,-.082*rush-.086*press-.038*resting)
	if hero and cut: hip.y-=.088
	_stance=_stance.lerp(hip,body_blend)
	hip=_stance
	chest.transform=Transform3D(torso,hip)
	var glance:float=.013*(run+resting) if hero else 0.0
	head.transform=Transform3D(Basis(Vector3.UP,torso_yaw*.39+glance)*Basis(Vector3.RIGHT,-forward*.24+hurt*.36-.21*smoothstep(1.38,1.75,finale)),hip+torso*Vector3(0,.763,-.045))
	# Smooth stance changes while keeping attack impact frames decisive.
	var attack_blend:=1.0-exp(-dt*54.0) if cut or dash or state=="block" else blend
	if not initialized:
		old_hand=hand
		_left_hand=left
		_grip_roll=roll
		old_aim=aim.normalized()
	old_hand=old_hand.lerp(hand,attack_blend)
	_left_hand=_left_hand.lerp(left,attack_blend)
	left=_left_hand
	_grip_roll=lerpf(_grip_roll,roll,attack_blend)
	roll=_grip_roll
	var target:=aim.normalized()
	var arc:=old_aim.angle_to(target)
	if arc>.0001:
		if arc>PI-.01: target=(target+Vector3.UP*.017).normalized()
		var alpha:=minf(attack_blend,(47. if cut else 25.)*dt/arc)
		old_aim=old_aim.slerp(target,alpha).normalized()
	_both=lerpf(_both,lift_both,attack_blend)
	var primary:=hip+torso*Vector3(.236,.484,-.017)
	var grip_point:=hip+old_hand-Vector3.BACK*forward*.238
	grip_point=primary+(grip_point-primary).limit_length(.659)
	_blade_pose(sword,grip_point,old_aim,roll)
	for k in 2:
		var side:=float(k*2-1)
		var i:=k*5
		var ankle:=Vector3((.238+.114*resting)*side,.121,-(.262+.302*resting)*side)
		var step_pos:=_pace(k,side,cycle,contact)
		ankle=ankle.lerp(step_pos,minf(1.,run*(1.72 if walking else 1.)))
		if brace>0:
			ankle.z-=.205*side*brace*(1.-run*1.72)
			ankle.x+=.082*side*brace
		if dash or low>.0 or charge>.0 or strike>.0:
			ankle.z-=side*(.338*rush+.235*low+.121*charge+.144*strike)
			ankle.x+=side*(.073*low+.052*rush)
		if hero and cut:
			ankle.z-=side*.109
			if side>0: ankle.z-=.139*press
		if air:
			ankle.y+=jump*(.356+.042*side)
			ankle.z+=jump*(.152-.222*side)
		if initialized:
			ankle=_ankles[k].lerp(ankle,1.-exp(-dt*(72. if moving else 39.)))
		# Anchor support in arena coordinates. The camera and facing
		# can both change mid-stride. Release the pin at toe-off, or
		# when a hard reversal would stretch the leg.
		var phase:=fposmod(foot_cycle/TAU+.5*k,1.)
		var support:=moving and phase<=contact and run>.39
		if support:
			ankle.y=.121
			var planted:=rig.to_local(_anchor[k]) if _support[k] else ankle
			if planted.distance_squared_to(ankle)<.048:
				ankle=planted
			_anchor[k]=rig.to_global(ankle)
		_support[k]=support
		_ankles[k]=ankle
		var thigh:=hip+Vector3(side*.106,0,stride*side*.048)
		var knee:=_bend(thigh,ankle,Vector3(side*(.265+.196*resting),0,-1),.454,.461)
		_set_link(limbs[i],thigh,knee,.458)
		_set_link(limbs[i+1],knee,ankle,.474)
		limbs[i+2].position=ankle
		var swing:=clampf((phase-contact)/(1.-contact),0.,1.)
		var pitch:=-maxf(0.0,ankle.y-.121)*1.65
		if moving and not support:
			pitch=sin(swing*PI)*lerpf(-1.06,.36,smoothstep(.25,.89,swing))*run
		_heels[k]=0. if support else lerpf(_heels[k],pitch,1.-exp(-dt*42.))
		limbs[i+2].rotation=Vector3(_heels[k],-side*(.25-.17*run)+.213*resting*(1.-side),0)
		var shoulder:=hip+torso*Vector3(.236*side,.484,-.017)
		var wrist:=grip_point
		if k==0:
			wrist=hip+left-Vector3.BACK*forward*.238
			wrist=wrist.lerp(grip_point-old_aim*.154,_both)
			wrist=shoulder+(wrist-shoulder).limit_length(.662+.028*_both)
		var elbow:=_bend(shoulder,wrist,Vector3(side*.806,-.81,.849),.343,.321)
		_set_link(limbs[i+3],shoulder,elbow,.332)
		_set_link(limbs[i+4],elbow,wrist,.311)
		hands[k].position=wrist
		hands[k].basis=Basis(Quaternion(Vector3.DOWN,(wrist-elbow).normalized()))
		if k==1:
			# Orient each curled finger around the hilt while the wrist turns.
			hands[k].basis=sword.basis*Basis(Vector3.UP,-1.31)
		elif _both>.001:
			hands[k].basis=hands[k].basis.slerp(sword.basis*Basis(Vector3.UP,1.31),_both)
		elif tank:
			offhand.position=wrist+Vector3(-.056,.023,-.124)
			offhand.rotation=Vector3(-.176,.549+.516*focus+.54*strike,.125)
	rig.rotation.x=1.483*fallen
	rig.position.y=-.06*fallen
	if hero:
		enamel.set_shader_parameter("flash",flash*.76)
		enamel.set_shader_parameter("wind_phase",t)
		enamel.set_shader_parameter("gust",_cloth_speed)
	else:
		(material as StandardMaterial3D).emission_energy_multiplier=flash*.49
	var collar:=Vector3(0,.591,.125)
	_cloth_torsion=lerpf(_cloth_torsion,torso_yaw,1.-exp(-dt*6.) if initialized else 1.)
	var lift:=Basis(Vector3.UP,.54*(_cloth_torsion-torso_yaw))*Basis(Vector3.RIGHT,forward*.74)
	mantle_node.transform=Transform3D(lift,collar-lift*collar)
	_cloth_speed=lerpf(_cloth_speed,clampf(.243+run*.43+rush*.863+jump*.39,0.,1.),1.-exp(-dt*11.) if initialized else 1.)
	for fabric in [cloth,pennant]:
		if fabric==null: continue
		fabric.set_shader_parameter("phase",t)
		fabric.set_shader_parameter("speed",_cloth_speed)
		fabric.set_shader_parameter("drift",torso_yaw*.174-_cape_turn)
		fabric.set_shader_parameter("flash",flash*.42)
	initialized=true
