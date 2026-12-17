extends Node3D
## The Broken Blade. All joints, cloth and ornaments live in model space.
## The combat simulation owns position, facing, timing and damage.

const GOLD := Color("ecae51")
const PALE := Color("ffe191")
const BRONZE := Color("94512c")
const INK := Color("25132b")
const RUBY := Color("a10934")
const FIRE := Color("e52639")
const IVORY := Color("ffedc0")
const JEWEL := Color("86fff6")
const SHOULDER := Vector3(.345,.59,0)
const HILT := Vector3(.204,0.,0.)
const TIP := Vector3(2.57,.16,0)

var floating: Node3D
var chest: Node3D
var head: Node3D
var scarves: Node3D
var dress: Node3D
var halo: Node3D
var clocks: Array[Node3D]
var joints: Array
var sabre: Node3D
var regalia: ShaderMaterial
var silks: ShaderMaterial
var steel: ShaderMaterial
var clock_gold: ShaderMaterial
var _farewell := false
var _spin := 0.0
var _posed := false
var _maturity := 0.0
var _twist := 0.0
var _tail := 0.0
var _impact := 0.0
var _flow := 0.0
var _swing := 0.0
var _bend := 0.0
var _prep := 0.0
var _air := 0.0
var _hazard := 0.0
var _release := .20
var _sword_yaw := .24
var _pitch := -.10
var _wrist := Vector3(1.51,.26,-.12)
var _palm := Vector3(-1.49,.73,-.16)

# UV.x is the cloth's distance from its fastening. UV.y selects luminous
# details on the blade and crown. The same edge weights join hems to silk.
const SURFACE := """
shader_type spatial;
render_mode cull_disabled;
uniform float moment = 0.0;
uniform float flare = 0.0;
uniform float blow = 0.0;
uniform float hot = 0.0;
uniform float flash = 0.0;
uniform float metal = 0.0;
uniform float silk = 0.0;
uniform vec4 veil_hero = vec4(0.);
uniform float dissolve = 0.0;
varying vec3 ash;

void vertex(){
	ash = vec3(VERTEX.x, (MODEL_MATRIX*vec4(VERTEX,1.)).y, VERTEX.z);
	float w = UV.x;
	if (w>0.0) {
		float a = VERTEX.z*3.2 + VERTEX.y*3.7 + VERTEX.x*3.3 + moment*3.15;
		float b = VERTEX.x*2.1 + VERTEX.z*2.7 - moment*2.45;
		VERTEX.xz *= 1.0 + w*flare*0.16;
		VERTEX.x += w*(0.105*sin(a) + 0.054*cos(b) - blow*.15);
		VERTEX.y += w*(0.080*cos(a) + 0.085*sin(b) + 0.28*flare);
		VERTEX.z += w*(0.126*cos(b) + 0.046*sin(a) + 0.47*blow);
		float stream = smoothstep(2.5,3.0,UV2.y);
		float rip = w*10. - moment*3.6 + VERTEX.z*2.;
		VERTEX.y += .085*stream*w*sin(rip);
		float crest = w*w*sin(w*8.0 + VERTEX.z*1.45 - moment*2.80);
		VERTEX.y += crest*.11;
		VERTEX.z += crest*.055;
		VERTEX.z += .07*stream*w*cos(rip);
		NORMAL = normalize(NORMAL + vec3(-.18*cos(a)-.23*stream*cos(rip),.12*sin(b),.15*cos(b))*w);
	}
}
void fragment(){
	// Project each fragment onto a capsule at the player's actual depth.
	// The cloth can extend 2 m in front of the boss while her pivot is still
	// behind us. Only open the folds BETWEEN the lens and the character.
	if(veil_hero.w > 0.) {
		vec3 eye=(VIEW_MATRIX*vec4(veil_hero.xyz,1.)).xyz;
		vec2 d=VERTEX.xy*eye.z/min(-.01,VERTEX.z)-eye.xy;
		d.y=max(0.,abs(d.y)-.47);
		float fade=(1.-smoothstep(.29,.71,length(d)))*smoothstep(-.02,.41,VERTEX.z-eye.z);
		float threshold = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
		if(threshold<fade*.975) discard;
	}
	// The finishing stroke burns upwards. A static pattern is glued to
	// each mesh, so the embers sweep along the fabric instead of flickering.
	float embers = 0.;
	if (dissolve > 0.) {
		vec3 cell = floor(ash*vec3(25.,21.,27.));
		vec3 h = fract(cell * vec3(.1031,.1030,.0973));
		h += dot(h,h.yxz+33.33);
		float fleck = fract((h.x+h.y)*h.z);
		float heat = ash.y + .16*sin(ash.x*8.0+ash.z*6.5) + .09*sin(ash.z*13. + ash.y*9.) + (fleck-.5)*.47;
		float distance_to_flame = heat + .72 - 4.97*dissolve;
		if (distance_to_flame < 0.) discard;
		embers = 1.-smoothstep(.04,.59,distance_to_flame);
	}
	vec3 c = COLOR.rgb;
	float gilt = 0.0;
	if (silk>0.5) {
		float u = UV2.x;
		float v = UV.x;
		float hem = min(u,1.0-u);
		float wave = 21.0*u+2.5*sin(v*5.6+u*2.1);
		float ridge = pow(abs(cos(wave*.5)), 5.0);
		float velvet = sin(wave*.48+1.25);
		c *= .89+.209*ridge+.156*velvet;
		// Fine side-lit yarn follows the long folds on both sides.
		NORMAL = normalize(NORMAL + vec3(.13,.044,-.09)*sin(wave));
		c.gb += vec2(.027,.016)*ridge;
		c.r += .046*max(0.,sin(7.*v+u*2.));
		// The diamond-and-ray border follows every fold. Using local cloth
		// coordinates keeps the metallic embroidery fixed to the silk.
		if (UV2.y>.5) {
			float fine = max(.005, min(.075,fwidth(hem)*.66));
			float seam = abs(hem-.044-.016*cos(28.*v));
			float corner = abs(v-.768)+abs(hem-.075)*.69;
			float tooth = abs(v-.664)+abs(hem-.064)*.92;
			float dart = min(abs(corner-.027),abs(tooth-.012));
			float width = UV2.y>2.5 ? .012 : .017;
			gilt = 1.-smoothstep(width-fine, width+fine,hem);
			if(UV2.y<2.5) {
				gilt = max(gilt,.49*(1.-smoothstep(.001,.005+fine,seam)));
				gilt = max(gilt,(1.-smoothstep(.003,.007+fine*.36,dart))*.94);
				gilt = max(gilt,1.-smoothstep(.006,.012+fine*.25,corner));
				// Scattered gold sparks embroidered into the flared ends.
				float glint = abs(fract(u*4.5+.32)-.5)*.31 + abs(v-.865-.032*sin(31.0*u))*1.82;
				gilt = max(gilt,(1.-smoothstep(.008,.038+fine*.35, glint))*.92);
				float border = abs(v-.908-.034*cos(TAU*u));
				gilt = max(gilt,.52*(1.-smoothstep(.001,.005+min(.014,fwidth(v)),border)));
			}
			gilt = max(gilt,.86*(1.-smoothstep(.004,.014+min(.04,fwidth(v)*.4),1.-v)));
			gilt *= smoothstep(.12,.38,v);
			c = mix(c,mix(vec3(.79,.41,.10),vec3(1.,.91,.61),.55+.41*sin(v*23.+u*4.)),gilt);
		}
	}
	if(!OUTPUT_IS_SRGB) c = pow(c,vec3(2.2));
	float rim = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
	float gild = max(gilt,smoothstep(.4,.78,COLOR.g));
	ALBEDO = c;
	ROUGHNESS = mix(.49,.27, max(metal,gild));
	METALLIC = mix(.04,.52, max(metal,gild));
	float edge = .066 + .26*gild + .64*UV.y + .24*gilt;
	// Two broad reflections suggest the bright cloud bank in the polished
	// metal, even with the mobile renderer's single environment sample.
	vec3 reflection = reflect(-VIEW,NORMAL);
	float streak = abs(dot(reflection,vec3(.42,.84,-.35))-.24);
	vec3 shine = (gild+.45*metal)*vec3(1.,.76,.43)*(
		.46*(1.-smoothstep(.006,.135,streak))+.14*(1.-smoothstep(.01,.32,streak)));
	if (metal>.5 && ash.x>.24) {
		float sheen = abs(ash.x-1.47-.52*sin(moment*1.75));
		shine += vec3(1.,.67,.28)*(.19+1.41*UV.y)*(1.-smoothstep(.00,.33,sheen));
	}
	float sky = clamp(dot(NORMAL,vec3(-.68,.68,.26)),0.,1.);
	float sun = sky*sky*sky;
	vec3 warm = vec3(1.,.52,.18)*sun*(.172*silk+.35*gild+.28*metal);
	EMISSION = warm + shine + c*(edge + silk*.117) + vec3(1.,.58,.20)*rim*(.12+.24*silk+.16*gild)
			+ vec3(1.,.86,.6)*(hot*(.06 + UV.y*1.55) + .54*flash)
			+ embers * vec3(1.8,.54+.48*embers,.04+.34*embers);
}
"""

# Mesh construction is batched per moving part.
class Form:
	var pos := PackedVector3Array()
	var colors := PackedColorArray()
	var tex := PackedVector2Array()
	var weave := PackedVector2Array()
	var indices := PackedInt32Array()

	func pt(v: Vector3, c: Color, w := 0.0, glow := 0.0):
		pos.append(v)
		colors.append(c)
		tex.append(Vector2(w,glow))

	func panel(a: int,b: int,c: int,d: int,flip:=false):
		if flip:
			indices.append_array(PackedInt32Array([a,d,c,a,c,b]))
		else:
			indices.append_array(PackedInt32Array([a,b,c,a,c,d]))

	# Circular rings, each one defined by height, width radius, depth radius,
	# then optional z and x offsets.
	func lathe(rings: Array, color: Color, count:=14, glow:=0.0):
		for j in rings.size():
			var data: Array = rings[j]
			var start := pos.size()
			var shift := Vector3(data[4] if data.size()>4 else 0.0, data[0], data[3] if data.size()>3 else 0.0)
			for i in count:
				var a := TAU*i/count
				pt(shift+Vector3(data[1]*sin(a),0,-data[2]*cos(a)),color,0,glow)
				if j>0:
					var k := start+i
					var n := start+(i+1)%count
					panel(k-count,n-count,n,k)

	func oval(center: Vector3, size: Vector3, color: Color, steps:=10, glow:=0.0):
		var rings := []
		for i in 8:
			var a := lerpf(-1.55,1.55,i/7.0)
			rings.append([center.y+size.y*sin(a), size.x*cos(a),size.z*cos(a),center.z,center.x])
		lathe(rings,color,steps,glow)

	func sweep(path: Array, widths: Array, c: Color, count:=7, glow:=0.0):
		var previous := Vector3.FORWARD
		for i in path.size():
			var tangent: Vector3 = (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
			if absf(tangent.dot(previous))>.98:
				previous = Vector3.UP if absf(tangent.y)<.95 else Vector3.RIGHT
			var right := previous.cross(tangent).normalized()
			previous = tangent.cross(right)
			var start := pos.size()
			for j in count:
				var a := TAU*j/count
				pt(path[i]+(previous*cos(a)+right*sin(a))*widths[mini(i,widths.size()-1)],c,0,glow)
				if i>0:
					var k := start+j
					var n := start+(j+1)%count
					panel(k-count,n-count,n,k)

	func line(path: Array,w: float,c: Color,glow:=0.0):
		sweep(path,[w],c,5,glow)

	func mount(parent: Node3D,mat: Material,label: String) -> MeshInstance3D:
		var normals := PackedVector3Array()
		normals.resize(pos.size())
		for i in range(0,indices.size(),3):
			var a := indices[i]
			var b := indices[i+1]
			var c := indices[i+2]
			var n := (pos[c]-pos[a]).cross(pos[b]-pos[a])
			normals[a]+=n
			normals[b]+=n
			normals[c]+=n
		for i in normals.size():
			normals[i] = Vector3.UP if normals[i].is_zero_approx() else normals[i].normalized()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = tex
		if not weave.is_empty(): arrays[Mesh.ARRAY_TEX_UV2] = weave
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var item := MeshInstance3D.new()
		item.mesh = mesh
		item.name = label
		item.material_override = mat
		item.extra_cull_margin = .85
		parent.add_child(item)
		return item

func _joint(parent: Node3D,label: String,pos:=Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.name = label
	parent.add_child(j)
	j.position = pos
	return j

func setup():
	var shader := Shader.new()
	shader.code = SURFACE
	regalia = ShaderMaterial.new()
	regalia.shader = shader
	silks = regalia.duplicate()
	silks.set_shader_parameter("silk",1.0)
	steel = regalia.duplicate()
	steel.set_shader_parameter("metal",.9)
	clock_gold = steel.duplicate()
	floating = _joint(self,"Ascension",Vector3.UP*2.10)
	dress = _joint(floating,"Train")
	chest = _joint(floating,"Spine")
	head = _joint(chest,"Crown",Vector3(0,.92,-.015))
	halo = _joint(floating,"Meridian",Vector3(0,.59,.34))
	_bodice()
	_mask()
	_couture()
	_orrery()
	_arms()
	_sabre()

func _bodice():
	var b := Form.new()
	b.lathe([[-.17,.295,.207],[0,.218,.166],[.13,.17,.135],[.31,.218,.168],[.44,.31,.22,-.026],[.51,.318,.221,-.027],[.59,.325,.155],[.67,.148,.115],[.70,.086,.084]],RUBY,22)
	b.lathe([[.637,.125,.111],[.72,.082,.073],[.87,.08,.076]],BRONZE)
	b.lathe([[.637,.201,.145],[.674,.17,.139],[.707,.101,.092]],GOLD)
	b.lathe([[.054,.214,.175],[.097,.203,.158],[.16,.19,.151]],INK)
	for y in [.044,.15]:
		var r: float = .227-y*.19
		b.lathe([[y,r,r*.82],[y+.024,r-.004,r*.82-.003]],PALE,20)
	for s in [-1,1]:
		b.oval(Vector3(.319*s,.596,0),Vector3(.124,.096,.127),GOLD,14)
		b.oval(Vector3(.329*s,.6,0),Vector3(.122,.085,.133),FIRE,14)
		b.line([Vector3(.338*s,.653,-.12),Vector3(.254*s,.606,-.166),Vector3(0,.50,-.271)],.019,GOLD)
		b.sweep([Vector3(.305*s,.53,-.135),Vector3(.196*s,.406,-.218),Vector3(.105*s,.326,-.174),Vector3(.067*s,.154,-.148)],[.01,.026,.023,.004],GOLD)
		b.line([Vector3(.19*s,.416,-.174),Vector3(.154*s,.288,-.135),Vector3(.10*s,.173,-.14)],.009,BRONZE)
		b.line([Vector3(.287*s,-.063,-.075),Vector3(.175*s,-.022,-.143),Vector3(0,.088,-.176)],.017,GOLD)
		b.line([Vector3(.351*s,.627,.092),Vector3(.12*s,.42,.151),Vector3(0,.32,.175)],.015,GOLD)
		b.line([Vector3(0,.32,.175),Vector3(.16*s,.14,.092)],.012,GOLD)
	b.sweep([Vector3(0,-.245,-.273),Vector3(0,.008,-.217),Vector3(0,.147,-.171)],[.002,.087,.01],GOLD,4)
	b.oval(Vector3(0,.015,-.271),Vector3(.038,.066,.028),JEWEL,8,.75)
	b.oval(Vector3(0,.558,-.241),Vector3(.047,.067,.032),GOLD,8)
	b.oval(Vector3(0,.554,-.267),Vector3(.024,.047,.022),IVORY,8,.48)
	# Gold prongs and fine cross-lacing at the waist.
	for s in [-1,1]:
		b.sweep([Vector3(.41*s,.722,-.011),Vector3(.359*s,.654,-.089),Vector3(.287*s,.59,-.137)],[.003,.035,.016],PALE)
		b.line([Vector3(.24*s,.55,-.19),Vector3(.122*s,.426,-.236),Vector3(.09*s,.366,-.21),Vector3(0,.291,-.182)],.008,PALE)
		b.line([Vector3(.113*s,.307,-.153),Vector3(.056*s,.244,-.16),Vector3(0,.219,-.176)],.007,GOLD)
		b.sweep([Vector3(0,.456,-.26),Vector3(.078*s,.366,-.222),Vector3(0,.17,-.167)],[.003,.017,.003],GOLD)
		b.sweep([Vector3(.24*s,.584,-.157),Vector3(.335*s,.66,-.087),Vector3(.435*s,.633,-.003),Vector3(.448*s,.608,.03)],[.008,.028,.016,.001],GOLD)
		b.sweep([Vector3(.28*s,.592,-.149),Vector3(.345*s,.612,-.132),Vector3(.412*s,.566,-.104)],[.004,.015,.003],PALE)
		b.sweep([Vector3(.15*s,.183,-.113),Vector3(.222*s,.082,-.084),Vector3(.307*s,.006,.029)],[.005,.033,.001],GOLD)
		for z in [-1,1]:
			b.line([Vector3(.005*s,.146,.166*z),Vector3(.173*s,.088,.112*z),Vector3(.226*s,.045,0)],.009,PALE)
	b.mount(chest,regalia,"Cuirass")

func _mask():
	var m := Form.new()
	m.lathe([[-.21,.022,.029,-.117],[-.13,.096,.115,-.051],[-.055,.132,.153,-.018],[.048,.156,.172],[.12,.145,.148],[.17,.107,.11],[.202,.025,.028]],INK,18)
	m.lathe([[.097,.159,.176],[.16,.126,.13],[.211,.068,.071],[.223,.002,.005]],Color("694233"),22)
	for s in [-1,1]:
		var horn := []
		var sizes := []
		for j in 17:
			var q := j/16.0
			var a := PI*(q-.56)
			horn.append(Vector3(s*(.157+.16*cos(a)+q*.034),.279+.225*sin(a),.016+q*.047))
			sizes.append(.003+.072*pow(1-q,1.25))
		m.sweep(horn,sizes,GOLD,12)
		var glint := []
		var ridge := []
		for j in horn.size():
			glint.append(horn[j]+Vector3(s*.60,-.20,-.815)*sizes[j])
			ridge.append(sizes[j]*.2)
		m.sweep(glint,ridge,PALE,5,.32)
		m.sweep([Vector3(.136*s,.067,-.08),Vector3(.113*s,.135,-.101),Vector3(.066*s,.197,-.073),Vector3(.025*s,.22,-.019)],[.009,.016,.009,.003],GOLD)
		m.sweep([Vector3(.145*s,.001,-.091),Vector3(.123*s,-.036,-.119),Vector3(.059*s,-.084,-.154),Vector3(.006*s,-.183,-.162)],[.002,.008,.007,.001],PALE)
		m.oval(Vector3(.145*s,.076,.012),Vector3(.061,.071,.067),BRONZE)
		m.line([Vector3(.142*s,.076,-.076),Vector3(.084*s,.064,-.157),Vector3(0,.124,-.163)],.014,GOLD)
		m.line([Vector3(.14*s,.00,-.102),Vector3(.119*s,-.071,-.117),Vector3(0,-.218,-.141)],.014,GOLD)
		m.sweep([Vector3(.024*s,-.036,-.181),Vector3(.05*s,-.017,-.175),Vector3(.074*s,-.008,-.162),Vector3(.111*s,-.014,-.13),Vector3(.13*s,-.029,-.105)],[.003,.013,.016,.008,.002],IVORY,7,1.25)
		m.sweep([Vector3(.143*s,-.036,.008),Vector3(.163*s,-.158,.013),Vector3(.162*s,-.199,.012)],[.006,.022,.002],PALE,6,.38)
	m.sweep([Vector3(0,.19,-.079),Vector3(0,.107,-.164),Vector3(0,-.06,-.181),Vector3(0,-.221,-.144)],[.003,.026,.014,.004],PALE)
	m.sweep([Vector3(0,.066,-.182),Vector3(0,.15,-.15),Vector3(0,.24,-.049)],[.001,.044,.001],GOLD,4)
	m.sweep([Vector3(0,.095,-.19),Vector3(0,.15,-.181),Vector3(0,.197,-.137)],[.002,.017,.002],IVORY,4,.53)
	m.mount(head,regalia,"SunlessMask")

# A continuous pleated lining and separate flaring overskirt panels. The
# waved ridges share a seam at the waist but have independent silk tips.
func _skirt_point(layer: int, panel: int,u: float,v: float) -> Vector3:
	var theta := (panel+u-.5)*TAU/9
	var side := sin(theta)
	var back := -cos(theta)
	var fold := sin(17*theta+v*2.2)*.061+sin(8*theta-v*2.7)*.11
	var fullness := v*v*(1.65-.65*v)
	var base := .218+.47*fullness+.15*sin(v*PI)
	var extent := 1.26-.094*back+.11*sin(theta*4+.3)+.082*cos(theta*9.)
	var lag := .26
	var lift := 0.0
	if layer==1:
		theta += .325 + v*.39
		base += .019+.51*fullness
		extent *= .826+.196*sin(u*PI)-.11*absf(side)
		fold += .13*sin(TAU*u+panel*2+v*2.6)
		lag += .06
		lift = (.09+.055*sin(7.3*theta+panel))*sin(PI*v)
	var r := base+fold*(.06+.94*v)
	var x := sin(theta)*r
	var z := -cos(theta)*r*.76
	var y := .014-v*extent+(.09+.15*side)*v*v*sin(4*theta+v*5.1)
	y += -.092*pow(v,3)*absf(side) - lift
	x -= lag*v*v*(.85+back*.52)
	z += lag*v*v*1.29
	return Vector3(x,y,z)

func _panel(loom: Form,layer: int,panel: int):
	var shade: Color = [Color("500c29"),Color("951231")][layer]
	var rows := 11
	var cols := 10
	for j in rows:
		var v := j/float(rows-1)
		for i in cols:
			var u := i/float(cols-1)
			var p := _skirt_point(layer,panel,u,v)
			var fold := .83+.15*cos(3*u*PI+v*4+panel*.97)+.08*sin(panel*2.81)
			var c := shade*fold
			c.a=1.0
			loom.weave.append(Vector2(u,0))
			var k := loom.pos.size()
			loom.pt(p,c,v)
			if i>0 and j>0: loom.panel(k-cols-1,k-cols,k,k-1,true)

func _ribbon(loom: Form,seed: float,start: Vector3,end: Vector3,width: float,turbulence: float,edge: bool):
	var cols := 6
	for j in 26:
		var t := j/25.0
		var path := start.lerp(end,t)
		var lift := sin(PI*t)
		path.y += turbulence*(sin(seed+TAU*t*1.57)*.20+sin(seed*.4+TAU*t*.63)*.14)*smoothstep(.0,.38,t)
		path.z += turbulence*(.30*sin(seed+t*TAU*1.17)*t+.22*lift)
		var twist := 1.27*sin(t*6.42+seed)+t*.6
		var direction := Vector3(.07*sin(seed),cos(twist),sin(twist))
		var breadth := width*(.31+.72*sin(PI*pow(t,.91)))*(1-smoothstep(.78,1.03,t))
		for i in cols:
			var u := i/float(cols-1)
			var p := path+direction*breadth*(u-.5)
			p.y += (.132+seed*.007)*sin(10*t-seed)*t*t
			p.y += sin(TAU*u+t*9)*breadth*.163
			p.x += sin(t*7+u*4+seed)*t*t*breadth*.47
			var color := FIRE.lerp(RUBY,.48+.38*cos(PI*u+seed))
			loom.weave.append(Vector2(u,3.0 if edge else 0.0))
			var k := loom.pos.size()
			loom.pt(p,color,t)
			if i>0 and j>0: loom.panel(k-cols-1,k-cols,k,k-1)

# Large train panels drape down from the belt, catch the updraft and
# taper to asymmetric points. The moving frame keeps each pleat continuous.
func _train(loom: Form,start: Vector3,outgoing: Vector3,incoming: Vector3,end: Vector3,width: float,roll: float,seed: float):
	var cols := 11
	for j in 24:
		var t := j/23.0
		var center := start.bezier_interpolate(outgoing,incoming,end,t)
		var tangent := start.bezier_derivative(outgoing,incoming,end,t).normalized()
		var across := tangent.cross(Vector3.FORWARD).normalized()
		var angle := roll*t+sin(seed+5.9*t)*.56
		var lateral := across.rotated(tangent,angle)
		var normal := lateral.cross(tangent)
		var open := width*.72*pow(sin(t*PI*.89),1.17)
		var span := (.115+open)*(1.-smoothstep(.80,1.037,t))
		for i in cols:
			var u := i/float(cols-1)
			var k := loom.pos.size()
			var ripple := sin(u*12.+seed+t*5.)*.075+sin(u*5.9-seed+t*2.)*.138
			var ripple2 := sin(u*4.2+t*7.1+seed)*.19
			var p := center+span*(lateral*(u-.5)+normal*ripple+tangent*t*t*ripple2)
			# Scalloped edges split into long, uneven pennants at the tips.
			var tear := sin(7.*u+seed) + .67*cos(14.*u-seed)
			p += (.14*tangent*tear+.052*sin(t*12.+seed+u*4.)*lateral)*smoothstep(.74,1.,t)
			var ruby := Color("960934").lerp(Color("f12c37"),.47+.43*sin(seed+3.*u))
			var c := ruby*(.87+.12*cos(u*9.-t*1.7)+.12*sin(t*7.+seed))
			c.a=1.0
			loom.weave.append(Vector2(u,2))
			loom.pt(p,c,t)
			if i>0 and j>0: loom.panel(k-cols-1,k-cols,k,k-1)

func _couture():
	var skirt := Form.new()
	for layer in 2:
		for panel in 9: _panel(skirt,layer,panel)
	# The near side sweeps to the left of the blade, the far side trails in the wind.
	_train(skirt,Vector3(.04,0,-.17),Vector3(.16,-.64,-.33),Vector3(.67,-.95,-1.20),Vector3(.57,-1.98,-.83),.78,.81,2.58)
	_train(skirt,Vector3(.17,0,-.094),Vector3(.41,-.99,-.54),Vector3(1.74,-.10,-.38),Vector3(1.94,-1.13,-.23),.90,1.30,.24)
	_train(skirt,Vector3(.19,0,-.07),Vector3(.67,-1.65,-.18),Vector3(1.55,-.18,-.41),Vector3(1.63,-1.44,-.16),1.08,-.82,2.35)
	_train(skirt,Vector3(.15,0,.08),Vector3(.62,-.85,.18),Vector3(1.35,-.12,.04),Vector3(1.75,-.92,.32),.91,1.46,-.18)
	_train(skirt,Vector3(-.06,0,-.16),Vector3(-.20,-1.60,-.44),Vector3(-1.93,-.41,-.47),Vector3(-2.34,-1.61,-.12),1.06,1.23,1.49)
	_train(skirt,Vector3(-.14,0,-.123),Vector3(-.59,-.87,-.11),Vector3(-2.24,-.38,.11),Vector3(-2.59,-1.83,.29),1.12,-.61,3.18)
	_train(skirt,Vector3(-.19,0,-.033),Vector3(-.52,-.78,.16),Vector3(-2.55,.12,.64),Vector3(-2.99,-1.21,.75),.79,.96,.37)
	_train(skirt,Vector3(-.12,0,.13),Vector3(-.39,-1.37,.57),Vector3(-2.39,-.35,.99),Vector3(-2.89,-1.64,1.02),1.18,-1.32,.94)
	_train(skirt,Vector3(.06,0,.17),Vector3(.25,-1.07,1.20),Vector3(-1.49,-.51,1.54),Vector3(-1.65,-1.47,1.23),1.28,1.1,2.17)
	_train(skirt,Vector3(.02,0,-.165),Vector3(-.44,-1.75,-1.19),Vector3(-1.68,-.88,-.57),Vector3(-2.03,-1.87,-.06),.94,-.82,.27)
	# Torn pennants rise above the heavy panels, following the same gust.
	_ribbon(skirt,.53,Vector3(-.21,-.19,.04),Vector3(-3.21,-.26,.21),.203,.82,true)
	_ribbon(skirt,.82,Vector3(-.23,-.18,.09),Vector3(-3.01,-.36,.30),.111,.78,false)
	_ribbon(skirt,1.98,Vector3(-.13,-.39,.12),Vector3(-3.08,-1.56,.71),.145,1.03,true)
	_ribbon(skirt,2.6,Vector3(.18,-.21,.045),Vector3(1.85,-.82,.12),.18,.75,true)
	_ribbon(skirt,2.1,Vector3(.24,-.24,.02),Vector3(2.12,-1.11,.13),.082,.85,false)
	_ribbon(skirt,4.23,Vector3(-.21,-.16,-.04),Vector3(-2.23,-1.70,-.56),.096,.86,true)
	skirt.mount(dress,silks,"SilkAndBrocade")
	var veil := Form.new()
	for i in 4:
		_ribbon(veil,i*1.92,Vector3(.04,.031,.097),Vector3(-1.18-i*.51,-.27-.132*i,.64+i*.188),.083+i*.013,.41+i*.023,i==2)
	scarves = veil.mount(floating,silks,"VotiveScarves")

func _orrery():
	var rim := Form.new()
	for radius in [.846,.895]:
		var path := []
		for i in 73:
			var a := lerpf(-1.72,1.72,i/72.0)
			path.append(Vector3(sin(a)*radius,cos(a)*radius,0))
		rim.line(path,.009 if radius<.87 else .014,GOLD,.35)
	for i in 33:
		var a := lerpf(-1.576,1.576,i/32.0)
		var dir := Vector3(sin(a),cos(a),0)
		rim.line([dir*.837,dir*(.936 if i%4==0 else .882)],.012 if i%4==0 else .006,PALE,.45)
	rim.mount(halo,clock_gold,"HourRail")
	var hand := Form.new()
	hand.lathe([[-.019,.001,.001],[.052,.023,.018],[.22,.024,.013],[.235,.034,.021],[.244,.048,.025],[.52,.044,.024],[.55,.079,.031],[.764,.001,.001]],GOLD,6,.36)
	hand.sweep([Vector3(-.124,.206,0),Vector3(0,.19,0),Vector3(.124,.206,0)],[.009,.034,.009],PALE,7,.4)
	hand.oval(Vector3(0,.193,-.016),Vector3(.042,.037,.029),BRONZE,8)
	hand.line([Vector3(0,.22,-.027),Vector3(0,.54,-.027),Vector3(0,.717,-.008)],.009,IVORY,.97)
	hand.sweep([Vector3(0,.312,-.018),Vector3(0,.543,-.028),Vector3(0,.72,0)],[.005,.026,.002],IVORY,5,.97)
	var base := hand.mount(halo,clock_gold,"Hand1")
	clocks.append(base)
	for i in range(1,9):
		var node := base.duplicate() as MeshInstance3D
		node.name = "Hand%d"%(i+1)
		halo.add_child(node)
		clocks.append(node)

func _arms():
	# Each bone points up in bind space. Two-link IK steers the elbow around
	# the axis from the shoulder to the desired hand position.
	for s in [1,-1]:
		var upper := Form.new()
		upper.lathe([[-.02,.087,.088],[.15,.086,.088],[.34,.072,.074],[.54,.053,.055],[.61,.058,.055]],BRONZE)
		upper.lathe([[.05,.099,.10],[.15,.095,.095],[.22,.091,.091],[.235,.085,.085]],GOLD)
		upper.lathe([[.26,.084,.087],[.278,.084,.087]],PALE)
		upper.lathe([[.347,.081,.079],[.352,.081,.079],[.415,.073,.073]],INK)
		upper.lathe([[.341,.083,.082],[.361,.081,.081]],GOLD)
		upper.lathe([[.417,.077,.077],[.433,.075,.075]],PALE)
		upper.oval(Vector3(0,.60,0),Vector3(.072,.072,.072),INK)
		var arm := upper.mount(chest,regalia,"Arm%d"%s)
		var fore := Form.new()
		fore.lathe([[.002,.062,.062],[.11,.085,.085],[.33,.061,.061],[.52,.041,.041],[.544,.052,.052],[.60,.062,.062]],GOLD)
		fore.lathe([[-.09,.018,.023],[.01,.104,.097],[.098,.101,.102],[.41,.069,.061],[.50,.052,.048]],INK,8)
		fore.lathe([[.031,.112,.109],[.065,.111,.109]],PALE,8)
		fore.lathe([[.431,.066,.066],[.449,.06,.06]],GOLD)
		for a in [PI/4,PI*.75,PI*1.25,PI*1.75]:
			var ridge := Vector3(sin(a),0,cos(a))
			fore.sweep([ridge*.107+Vector3.UP*.058,ridge*.094+Vector3.UP*.162,ridge*.077+Vector3.UP*.31,ridge*.062+Vector3.UP*.435],[.002,.029,.011,.001],GOLD,5,.05)
		fore.lathe([[.49,.068,.068],[.526,.06,.06]],PALE)
		for a in [0.,PI/2,PI,PI*1.5]:
			var dir := Vector3(sin(a),0,cos(a))
			fore.sweep([dir*.023+Vector3.DOWN*.11,dir*.106+Vector3.UP*.022,dir*.062+Vector3.UP*.41,dir*.047+Vector3.UP*.484],[.003,.019,.013,.006],GOLD)
		var bracer := fore.mount(chest,regalia,"Bracer%d"%s)
		var fingers := Form.new()
		fingers.oval(Vector3.ZERO,Vector3(.073,.093,.043),GOLD)
		if s==1:
			for i in 4:
				fingers.oval(Vector3(-.061+i*.038,.007,-.041),Vector3(.022,.069,.042),GOLD)
			fingers.oval(Vector3(.014,.053,-.05),Vector3(.064,.031,.033),PALE)
		else:
			# Distinct fingertips with a raised index and an unfurling thumb.
			for i in 4:
				var x := -.058+i*.038
				var reach:float = [.191,.231,.26,.224][i]
				var curl:float = [.019,-.026,-.014,.015][i]
				var fingertip := Vector3(x*2.32,reach,curl)
				var knuckle := Vector3(x*1.51,reach*.64,-.009)
				fingers.sweep([Vector3(x,.039,0),knuckle,fingertip.lerp(knuckle,.37)+Vector3(0,.012,-.022),fingertip],[.021,.017,.014,.003],PALE,7,.1)
			fingers.sweep([Vector3(.043,.001,0),Vector3(.097,.038,-.012),Vector3(.126,.107,-.044),Vector3(.162,.128,-.055)],[.031,.023,.016,.004],PALE,7,.1)
		var hand := fingers.mount(chest,regalia,"Palm%d"%s)
		joints.append([arm,bracer,hand])

# The single edge forms a shallow recurve, finishing in a hooked tip.
func _sabre():
	var b := Form.new()
	b.sweep([Vector3(-.247,0,0),Vector3(-.186,0,0),Vector3(.224,0,0)],[.026,.037,.039],INK,10)
	for i in 12:
		var x := -.19+i*.035
		b.line([Vector3(x,.0,0),Vector3(x+.011,.0,0)],.041,GOLD)
	b.oval(Vector3(-.232,0,0),Vector3(.054,.053,.053),PALE)
	for s in [-1,1]:
		b.sweep([Vector3(.12,.0,0),Vector3(.177,.064*s,0),Vector3(.236,.156*s,0),Vector3(.223,.24*s,0)],[.042,.062,.029,.002],GOLD,9)
		b.sweep([Vector3(.33,.097*s,0),Vector3(.236,.156*s,0),Vector3(.19,.166*s,0)],[.02,.039,.001],PALE)
	b.oval(Vector3(.204,0,0),Vector3(.103,.113,.081),BRONZE)
	b.oval(Vector3(.204,.0,-.061),Vector3(.067,.082,.036),GOLD)
	b.oval(Vector3(.204,.0,-.087),Vector3(.041,.056,.028),JEWEL,12,.63)
	var profiles := [-1.,-.90,-.74,-.64,-.51,.24,.53,.62,.79,.92,1.]
	var palette := [IVORY,PALE,GOLD,BRONZE,Color("96532b"),Color("532837"),BRONZE,GOLD,INK,GOLD,PALE]
	for s in [-1,1]:
		var inlay := []
		var filigree := []
		for i in 47:
			var t := i/46.0
			var x := lerpf(.233,TIP.x,t)
			var y := -.31*sin(PI*t)+.16*pow(t,5)
			var w := (.072+.083*sin(t*PI*.68))*(1.0-pow(t,7.0))
			inlay.append(Vector3(x,y+w*(.18+.25*sin(22*t)),s*.054*(1-t*t)))
			filigree.append(Vector3(x,y+w*(-.05+.2*sin(32*t-.2)),s*.054*(1-t*t)))
			for j in profiles.size():
				var u: float = profiles[j]
				var z: float = s*(1.-absf(u))*.052*(1.-t*t)
				var k := b.pos.size()
				b.pt(Vector3(x,y+w*u,z),palette[j],0,1.0 if (j<3 or j>=9) else .08)
				if i>0 and j>0:
					var n := profiles.size()
					b.panel(k-n-1,k-n,k,k-1,s==-1)
		b.line(inlay,.008,GOLD,.41)
		b.line(filigree,.006,PALE,.28)
	sabre=b.mount(chest,steel,"HourOfReckoning")

func hilt() -> Vector3:
	return sabre.to_global(HILT) if sabre else global_position

func tip() -> Vector3:
	return sabre.to_global(TIP) if sabre else global_position

func _aim_bone(bone: Node3D,a: Vector3,b: Vector3):
	var v := b-a
	bone.transform = Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(
		Vector3(1,v.length()/.6,1)),a)

func _conduct(index: int,target: Vector3,guide: Vector3) -> Vector3:
	var shoulder := SHOULDER if index==0 else SHOULDER*Vector3(-1,1,1)
	var d := (target-shoulder).limit_length(1.219)
	var n := d.normalized()
	var away := (guide-n*n.dot(guide)).normalized()
	var pivot := shoulder+d*.5+away*sqrt(maxf(0,.61*.61-.25*d.length_squared()))
	var at := shoulder+d
	_aim_bone(joints[index][0],shoulder,pivot)
	_aim_bone(joints[index][1],pivot,at)
	var hand: Node3D = joints[index][2]
	hand.position=at
	hand.basis=Basis(Quaternion(Vector3.UP,(at-pivot).normalized()))
	return at

func reset_motion():
	# Snap the next pose to its input when cutting to a new fight or title.
	_posed = false
	_spin = 0.0
	_release = .20

func pose(f: Dictionary,t: float,dt: float):
	# Freeze the skeleton and all motion layers exactly on the impact frame.
	if dt<=0.0 and _posed: return
	var s: String = f.state
	var p: float = f.p
	var move: String = f.move
	var late: bool = f.phase==2
	var dying := p if s=="dead" else 0.0
	var arch := smoothstep(.0,.23,dying)*(1.-smoothstep(.26,.58,dying))
	var collapse := smoothstep(.25,.77,dying)
	var fracture := smoothstep(.11,.85,dying)
	if _farewell or s=="dead":
		_farewell = s=="dead"
		for surface in [regalia,steel,silks]:
			surface.set_shader_parameter("dissolve",dying)
		clock_gold.set_shader_parameter("dissolve",1.38*dying)
	var shift := sin(p*PI) if s=="phase" else 0.0
	var winding := smoothstep(.0,.88,p) if s=="wind" else (1.0 if s=="hold" else 0.0)
	var peak := 0.0
	if s=="wind":
		peak = winding*.23 if late and not f.repeat else smoothstep(.52,.98,p)
	elif s=="hold":
		peak = .23+.77*smoothstep(.24,.92,p)
	elif s=="strike":
		peak = 1.-smoothstep(.0,.84,p)
	var speed := 1.0-exp(-dt*14.) if _posed else 1.0
	var rush := 1.0-exp(-dt*32.) if _posed else 1.0
	var drift := 1.0-exp(-dt*7.2) if _posed else 1.0
	_posed=true
	_maturity=lerpf(_maturity,1.0 if late else 0.0,drift)
	var recover := 1.0-smoothstep(.53,.95,p) if s=="recover" else 0.0
	var stroke := smoothstep(0.0,.72,p) if s=="strike" else 0.0
	var follow := smoothstep(0.,.35,p)*(1.-smoothstep(.72,1.,p)*.55) if s=="strike" else 0.0
	_prep=lerpf(_prep,winding,speed)
	_bend=lerpf(_bend,recover,speed)
	_swing=lerpf(_swing,follow,speed)
	_air=lerpf(_air,1.0 if s=="run" else 0.0,speed)
	_hazard=lerpf(_hazard,peak,rush)
	# The belt, the hanging train and the clock follow at different speeds.
	_twist=lerpf(_twist,-.27*_prep+.41*_swing+.29*shift,drift)
	_tail=lerpf(_tail,_twist,drift)
	_flow=lerpf(_flow,_air+.72*_swing+.26*shift,drift)
	_impact=lerpf(_impact,f.flash,speed)
	var tilt := .022*sin(2.20*t)+.017*sin(1.38*t+.72)
	var heave := .051*sin(2.18*t) + .016*sin(4.36*t+.36)+.11*_prep + .28*shift - .19*_bend
	floating.position = Vector3(.05*sin(1.88*t+.3)+.068*_prep-.124*_swing,2.10+heave+.24*arch-.17*collapse,
		.029*sin(2.18*t+.98)+.149*_impact-.179*_swing)
	dress.rotation.y = .081*sin(t*1.62)+.034*sin(3.13*t+.67)+_twist
	dress.rotation.x = -.035*cos(t*2.31)-.126*_flow
	dress.rotation.z = .035*sin(t*1.91+.68)-.12*(_twist-_tail)
	# The ring cut is a full spin. Wrap at the end of the stroke, when
	# orientation is identical to the start.
	if s=="strike" and move=="ring":
		_spin = TAU*(.44*smoothstep(0.,.997,p)+.56*p)
	else:
		_spin = lerpf(wrapf(_spin,-PI,PI),0.,speed)
	floating.rotation.y = _spin-.29*collapse
	chest.rotation = Vector3(-.076-.53*_bend-.13*_air-.18*_swing+tilt+.16*shift+.11*_impact+.49*arch-.70*collapse,
		.034-.20*_prep+.29*_swing+.069*sin(t*1.33),.045*sin(2.1*t)+.072*_prep-.094*_swing)
	head.rotation=Vector3(-.11+.19*_prep-.27*_bend-.044*sin(2.6*t)+.67*arch-.27*collapse,-.71*chest.rotation.y,.044*sin(t*1.74))
	# Loose scarves trail the posture without copying every nod.
	scarves.position = chest.transform*head.position
	scarves.rotation = Vector3(.18*chest.rotation.x-.046*_flow,.52*_tail,.034*sin(t*1.86)-.09*_swing)
	var wrist := Vector3(1.464,.305+.073*sin(t*2.2-.6),-.205+.089*cos(1.47*t))
	var palm := Vector3(-1.49+.032*sin(t*1.83),.78+.069*cos(2.25*t+.3),-.16+.103*sin(1.87*t+.6))
	var yaw := .46+.078*sin(t*1.74)
	var angle := -.083+.063*sin(t*2.05)
	if s=="wind" or s=="hold" or s=="strike":
		var k := 1.0 if s=="strike" else winding
		var extend := sin(stroke*PI)
		match move:
			"line":
				wrist=wrist.lerp(Vector3(.69,.46,.40),k)
				wrist=wrist.lerp(Vector3(.453,.32,-1.20),stroke)
				palm=palm.lerp(Vector3(-.593,1.24,-.78),k)
				palm=palm.lerp(Vector3(-1.21,.26,.28),stroke)
				yaw=lerpf(yaw,1.58,k)-.16*stroke
				angle=lerpf(angle,.04,k)-.32*stroke
			"ring":
				wrist=wrist.lerp(Vector3(.71,1.48,-.16),k)
				wrist=wrist.lerp(Vector3(1.49,.36,-.3),smoothstep(0.,.32,stroke))
				palm=palm.lerp(Vector3(-.602,1.49,-.19),k)
				palm=palm.lerp(Vector3(-1.41,.62,.01),stroke)
				angle=lerpf(angle,1.01,k)-1.14*smoothstep(0.,.23,stroke)
				yaw=lerpf(yaw,.681,k)-.42*stroke
			_:
				wrist=wrist.lerp(Vector3(1.25,.97,.47),k)
				wrist=wrist.lerp(Vector3(-.26,.13,-.86),stroke)+Vector3(0,.04,-.58)*extend
				palm=palm.lerp(Vector3(-1.1,1.14,-.35),k)
				palm=palm.lerp(Vector3(-1.20,.39,.46),stroke)
				yaw=lerpf(yaw,-.39,k)+3.10*stroke
				angle=lerpf(angle,.41,k)-.65*stroke
	if s=="recover":
		wrist=wrist.lerp(Vector3(.92,-.06,-.61),recover)
		palm=palm.lerp(Vector3(-.91,-.023,-.27),recover)
		yaw=lerpf(yaw,.74,recover)
		angle=lerpf(angle,-.25,recover)
	if s=="phase":
		wrist=wrist.lerp(Vector3(1.18,1.22,-.22),shift)
		palm=palm.lerp(Vector3(-1.18,1.22,-.22),shift)
		angle=lerpf(angle,.79,shift)
	if s=="dead":
		wrist = wrist.lerp(Vector3(1.42,.86,.29),arch).lerp(Vector3(.68,-.56,-.36),collapse)
		palm = palm.lerp(Vector3(-1.34,1.14,.15),arch).lerp(Vector3(-.73,-.49,-.28),collapse)
		angle = -.15-.96*collapse
		yaw = .05+collapse*.14
	# Ease out of the strike even when a second swing or parry interrupts
	# the recovery. Both hands decelerate through the turn.
	_release = 0. if s=="strike" else minf(.20,_release+dt)
	var coast := .057+.943*smoothstep(.0,.164,_release)
	var smoothing := rush if s=="strike" else speed*coast
	_wrist=_wrist.lerp(wrist,smoothing)
	_palm=_palm.lerp(palm,speed*(1. if s=="strike" else coast))
	_sword_yaw=lerpf(_sword_yaw,yaw,smoothing)
	_pitch=lerpf(_pitch,angle,smoothing)
	var grip := _conduct(0,_wrist,Vector3(.28,-.45,1))
	_conduct(1,_palm,Vector3(-.15,-.99,.35))
	sabre.position=grip
	sabre.rotation=Vector3(tilt*2.5+.097*sin(1.84*t-.77)+.24*_swing,_sword_yaw,_pitch)
	var fingers: Node3D = joints[1][2]
	fingers.rotate_object_local(Vector3.BACK,.087+.14*sin(1.76*t)+.26*_prep)
	fingers.rotate_object_local(Vector3.UP,-.31+.21*cos(2.2*t))
	joints[0][2].basis=sabre.basis
	halo.position.y=.814-.21*_bend+.048*sin(1.84*t)+.09*_tail
	halo.rotation=Vector3(-.12-.28*_bend+.044*sin(t*1.76),-.17*_tail,.049*cos(t*.96)+.071*_tail)
	for i in clocks.size():
		var blade := clocks[i]
		var a := (i-4)*(.345-.031*_prep)+.026*sin(t*1.9+i*.43)
		var distance := .836+.031*sin(t*3.+i*.77)+.089*_prep+.18*shift
		blade.position=Vector3(sin(a)*distance,cos(a)*distance,-.28*_hazard)
		blade.rotation=Vector3(-.93*_hazard-.11*_prep,0,-a)
		var length := (.79+.19*_maturity)+.14*_prep+.16*shift+.04*cos(t*2.9+i)
		blade.scale = Vector3(1.,length,1.)
		# The rail and the nine clock hands separate at death. Reuse the
		# existing meshes so the finish needs no particle simulation or draws.
		if dying>0.:
			var flight := smoothstep(.115+.018*(i%4),.78,dying)
			var scatter := sin(float(i)*14.02)
			blade.position += flight*Vector3(1.75*sin(a),1.0+scatter*.38,scatter*1.7)
			blade.rotation.x += flight*(1.41+scatter*2.8)
			blade.rotation.z += flight*(scatter*5.03)
			blade.scale *= 1.-.99*smoothstep(.41+.026*(i%4),.80,dying)
	silks.set_shader_parameter("moment",t)
	silks.set_shader_parameter("flare",.47*_prep+.74*_swing+.92*shift+.8*arch+.48*fracture)
	silks.set_shader_parameter("blow",_flow)
	steel.set_shader_parameter("moment",t)
	steel.set_shader_parameter("hot",.96*_hazard+.45*shift)
	clock_gold.set_shader_parameter("hot",.74*_hazard+.39*shift+(.13*_maturity)+.96*fracture)
	regalia.set_shader_parameter("flash",f.flash)
	silks.set_shader_parameter("flash",f.flash*.54)

func reveal(cam: Camera3D, player: Node3D):
	var p := player.position+Vector3.UP*.91
	var relative := cam.to_local(position)-cam.to_local(player.position)
	var nearby := relative.z > -2.65 and absf(relative.x) < 3.85
	var aperture := Vector4(p.x,p.y,p.z,1. if nearby else 0.)
	for surface in [silks,regalia,steel,clock_gold]:
		surface.set_shader_parameter("veil_hero",aperture)
