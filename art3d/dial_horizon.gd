extends RefCounted
## Broken outer mechanisms. The scale of the armillary and the aqueducts is
## deliberately different so there is parallax when the camera swings round.
## All scenery is static and shares one draw call without shadow-map writes.

const COPPER := Color("9d6540")
const GOLD := Color("e6a454")
const EDGE := Color("ffe2a3")
const BLUE := Color("26314a")
const DARK := Color("372c42")
const STONE := Color("856975")
const JADE := Color("44f8f7")
const Y := Vector3.UP

var _p := PackedVector3Array()
var _c := PackedColorArray()
var _index := PackedInt32Array()
var _placement := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()

func _place(angle: float, radius: float, height: float, roll := 0.0):
	var frame := Basis(Vector3.UP,-angle)
	_placement = Transform3D(frame.rotated(frame.z,roll),-frame.z*radius + Y*height)

func _plate(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tone: Color):
	var i := _p.size()
	_p.append_array(PackedVector3Array([_placement*a,_placement*b,_placement*c,_placement*d]))
	for k in 4:
		_c.append(tone)
	_index.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func _step(center: Vector3, width: float, height: float, depth: float, tone: Color):
	var x := Vector3.RIGHT * width * 0.5
	var z := Vector3.BACK * depth * 0.5
	var front := center+z
	var back := center-z
	var h := Y*height
	_plate(front-x,front+x,front+x+h,front-x+h,tone)
	_plate(back-x,front-x,front-x+h,back-x+h,tone.lerp(EDGE,0.26))
	_plate(front+x,back+x,back+x+h,front+x+h,tone.darkened(0.35))
	_plate(back-x+h,front-x+h,front+x+h,back+x+h,tone.lerp(EDGE,0.62))


func _beam(a: Vector3, b: Vector3, width: float, color: Color):
	var offset := (b-a).normalized().cross(Vector3.BACK) * width*0.5
	_plate(a-offset,a+offset,b+offset,b-offset,color)

func _arc(center: Vector3, r: float, width: float, a: float, b: float, color: Color, count: int):
	var p := Vector3(cos(a),sin(a),0)
	for i in count:
		var t := lerpf(a,b,(i+1.0)/count)
		var q := Vector3(cos(t),sin(t),0)
		_plate(center+p*r,center+p*(r+width),center+q*(r+width),center+q*r,color)
		p=q

func _sapphire(center: Vector3, size: float):
	_arc(center,size,0.11,0,TAU,COPPER,20)
	_arc(center+Vector3.BACK*0.015,size+0.07,0.029,0.09,2.86,EDGE,12)
	for i in 12:
		var a := i*TAU/12.0
		var b := (i+1)*TAU/12.0
		var p := Vector3(cos(a),sin(a),0)
		var q := Vector3(cos(b),sin(b),0)
		var mid := center + Vector3(-0.067,0.085,0.12)
		var shade := JADE.lerp(EDGE,0.62) if i in [3,4] else JADE.darkened(0.55*maxf(0.0,-sin(a)))
		_plate(center+p*size,center+q*size,mid,mid,shade)
	var shine := center+Vector3(-0.095,0.084,0.15)
	_beam(shine-Y*0.065,shine+Y*0.065,0.025,Color.WHITE)
	_beam(shine-Vector3.RIGHT*0.085,shine+Vector3.RIGHT*0.085,0.024,Color.WHITE)

func _gnomon():
	# The distant pointer is asymmetric. A cut-through eye and a blue gem
	# separate its gold silhouette from the coral sky.
	var left := Vector3(-3.7,0,0)
	var tip := Vector3(2.42,0,0)
	var top := Vector3(0,0.67,0)
	var bottom := Vector3(0,-0.57,0)
	var ridge := Vector3(0,0,0.28)
	_plate(left,top,tip,bottom,BLUE)
	_plate(left,top,ridge,ridge,Color("507085"))
	_plate(ridge,top,tip,tip,Color("345068"))
	_plate(left,bottom,ridge,ridge,BLUE)
	_plate(tip,bottom,ridge,ridge,Color("14243b"))
	for point in [top,bottom]:
		_beam(left,point,0.142,GOLD)
		_beam(point,tip,0.142,GOLD)
		_beam(left,point+Y*0.072,0.026,EDGE)
		_beam(point+Y*0.072,tip,0.026,EDGE)
	_beam(left,ridge,0.066,COPPER)
	for profile in [top,bottom]:
		var bevel := Vector3(0,profile.y*0.77,0.087)
		_beam(left,bevel,0.042,COPPER)
		_beam(bevel,tip,0.042,COPPER)
		for k in 5:
			var u := 0.23+k*0.13
			var n: Vector3 = bevel.lerp(left,u)
			_beam(n,n.lerp(ridge.lerp(left,u),0.32),0.026,GOLD)
		_beam(left,profile,0.077,COPPER)
		_beam(profile,tip,0.059,COPPER)
	_beam(Vector3(-2.65,0,0.123),Vector3(-0.43,0,0.31),0.078,JADE)
	var pivot := Vector3(0,0,0.28)
	_arc(pivot,0.44,0.038,0,TAU,EDGE,24)
	_arc(pivot,0.48,0.078,0,TAU,COPPER,24)
	for k in 12:
		var a := TAU*k/12.
		var ray := Vector3(cos(a),sin(a),0)
		_beam(pivot+ray*0.45+Vector3.BACK*0.035,pivot+ray*0.53+Vector3.BACK*0.035,0.028,GOLD)
	_beam(ridge,tip,0.054,GOLD)
	_beam(top+Vector3.BACK*0.14,ridge,0.061,GOLD)
	_beam(bottom+Vector3.BACK*0.14,ridge,0.061,COPPER)
	_arc(top,0.32,0.061,-0.2,3.34,GOLD,16)
	_arc(top,0.37,0.023,0.38,2.76,EDGE,12)
	_arc(top+Y*0.39,0.100,0.039,0,TAU,GOLD,12)
	_arc(top+Y*0.56,0.062,0.027,0,TAU,EDGE,10)
	_sapphire(Vector3.BACK*0.31,0.26)

func _arcade(count: int, ruined: int):
	const PITCH := 1.53
	var first := -PITCH*count*0.5
	for i in count+1:
		var base := Vector3(first+i*PITCH,-4.5,0)
		var h := 4.5 if i!=ruined else 3.98
		_step(base,0.41,h-0.20,0.50,STONE)
		_step(base+Y*(h-0.44),0.43,0.07,0.54,COPPER)
		_step(base+Y*(h-0.26),0.50,0.08,0.56,STONE)
		_step(base+Vector3(0.066,0,0.262),0.112,h-0.40,0.02,DARK)
		_step(base+Vector3(-0.121,0,0.265),0.042,h-0.20,0.033,GOLD)
		_step(base+Y*(h-0.20),0.59,0.12,0.58,DARK)
		_step(base+Y*(h-0.08),0.62,0.08,0.61,COPPER)
		if i>count-1 or i==ruined or i+1==ruined:
			continue
		var center := Vector3(first+(i+0.5)*PITCH,0,0)
		_arc(center,0.555,0.22,0,PI,STONE,10)
		_arc(center+Vector3.BACK*0.115,0.55,0.047,0,PI,GOLD,10)
		_step(center+Y*0.76,1.58,0.24,0.64,DARK)
		_step(center+Vector3(0,0.74,0.16),1.55,0.036,0.42,COPPER)
		_step(center+Y*1.00,1.58,0.056,0.76,GOLD)
		_step(center+Y*1.056,1.58,0.077,0.72,STONE)
		_step(center+Vector3(0,0.51,0.22),0.16,0.45,0.21,COPPER)
		if i==1 or i==3:
			_step(center+Y*1.13,0.37,0.29,0.44,STONE)
			_step(center+Y*1.42,0.21,0.49,0.23,DARK)
			_step(center+Y*1.87,0.32,0.06,0.32,COPPER)
			_step(center+Y*1.91,0.26,0.073,0.33,EDGE)

func _rail(radius: float, start: float, segments: int, slope: float):
	# Each block is a section of a massive suspended circular rail.
	for i in segments:
		var angle := start+i*0.104
		_place(angle,radius,-0.73+i*slope)
		var width := 0.101*radius
		_step(Vector3.ZERO,width,0.51,0.63,BLUE)
		_step(Y*0.46,width,0.072,0.77,COPPER)
		_step(Y*0.55,width,0.05,0.78,GOLD)
		_step(Vector3(0,0.06,0.31),width,0.053,0.052,COPPER)
		var c := Vector3(0,0.28,0.35)
		_beam(c+Vector3(-0.28,0,0),c+Vector3(0,0.11,0),0.034,GOLD)
		_beam(c+Vector3(0,0.11,0),c+Vector3(0.28,0,0),0.034,GOLD)
		_beam(c+Vector3(0.28,0,0),c+Vector3(0,-0.11,0),0.034,COPPER)
		_beam(c+Vector3(0,-0.11,0),c+Vector3(-0.28,0,0),0.034,COPPER)
		if i%3==0:
			_step(Vector3(0,-0.18,0.26),0.15,0.82,0.31,COPPER)
			_step(Y*0.64,0.22,0.14,0.47,GOLD)
		if i==0 or i==segments-1:
			var dx := -1.0 if i==0 else 1.0
			for j in 4:
				var size := _rng.randf_range(0.046,0.159)
				var chip := Vector3(dx*(0.62+0.18*j),_rng.randf_range(0.24,0.85),_rng.randf_range(-0.42,0.42))
				_step(chip,size,size*0.75,size*1.15,COPPER if j%2==0 else STONE)

func make(stone_noise: Texture2D) -> MeshInstance3D:
	_rng.seed=1409
	for arc in [[-0.95,7,0.027],[0.59,8,0.044],[2.0,10,0.031],[3.74,6,-0.019],[4.62,4,0.053]]:
		_rail(12.7,arc[0],arc[1],arc[2])
	for ruin in [[-0.37,25.0,-0.42,5,4],[0.69,28.0,-0.9,4,1],[1.18,22.0,-0.11,5,0],
			[2.04,27.0,-0.4,4,3],[3.7,23.0,-0.68,5,4],[4.7,25.0,-0.05,6,2]]:
		_place(ruin[0],ruin[1],ruin[2]-0.66)
		_arcade(ruin[3],ruin[4])
	_place(-0.544,16.40,1.06)
	_placement.basis = Basis(Vector3.UP,0.07)*Basis(Vector3.BACK,0.51)
	_gnomon()
	_place(2.57,16.40,0.97)
	_placement.basis = Basis(Vector3.UP,PI+0.07)*Basis(Vector3.BACK,-0.42)
	_gnomon()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_p
	arrays[Mesh.ARRAY_COLOR]=_c
	arrays[Mesh.ARRAY_INDEX]=_index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 position;
varying float visibility;
void vertex() {
	position = VERTEX;
	float depth = dot(VERTEX.xz,-normalize(INV_VIEW_MATRIX[2].xz));
	// A soft fade beyond the farthest playable point prevents foreground
	// occlusions when the camera follows a leap backwards across the rim.
	float pose = 1.0-smoothstep(0.16,0.285,INV_VIEW_MATRIX[2].y);
	visibility = pose * smoothstep(8.25,10.75,depth);
}
void fragment() {
	if(visibility<0.001) discard;
	float h = position.y;
	float r = length(position.xz);
	float distance_fog = smoothstep(16.0,28.0,r);
	float cloud = 1.0-smoothstep(-2.4,0.85,h);
	float relief = texture(grain,(position.xy+position.zz*vec2(0.7,0.37))*0.39).r;
	float stain = texture(grain,(position.xy+position.zz*vec2(0.7,0.37))*2.1).r;
	vec3 normal = normalize(cross(dFdx(position),dFdy(position)));
	if (dot(normal,INV_VIEW_MATRIX[2].xyz)<0.) normal = -normal;
	vec3 light = normalize(INV_VIEW_MATRIX[2].xyz*0.37+vec3(0.55,0.80,0.17));
	float facet = max(0.0,dot(normal,light));
	float weather = 0.69 + 0.42*facet + (relief-0.50)*0.37 + (stain-0.5)*0.29;
	vec3 brass = COLOR.rgb * vec3(1.06,0.95,1.0) * weather;
	vec3 haze = mix(vec3(0.99,0.72,0.47),vec3(0.75,0.41,0.53),cloud);
	vec3 color = mix(brass,haze,0.045+distance_fog*0.24+cloud*0.30);
	float silhouette = smoothstep(0.51,0.85,COLOR.r);
	color += silhouette * vec3(0.29,0.16,0.058) * (0.25 + relief);
	float polished = pow(max(0.0,dot(normal,normalize(light+INV_VIEW_MATRIX[2].xyz))),24.0);
	color += polished*silhouette*vec3(0.48,0.37,0.24);
	color += vec3(0.14,0.50,0.57)*smoothstep(0.27,0.49,COLOR.g-COLOR.r);
	float near_sky = 1.0-smoothstep(0.63,0.72,SCREEN_UV.y);
	ALBEDO=color;
	ALPHA=visibility*near_sky*smoothstep(-2.75,-0.60,h)*(1.0-0.18*cloud);
}
"""
	mat.set_shader_parameter("grain",stone_noise)
	mesh.surface_set_material(0,mat)
	var model := MeshInstance3D.new()
	model.name="OuterOrrery"
	model.mesh=mesh
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return model
