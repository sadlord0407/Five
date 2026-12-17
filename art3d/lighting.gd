extends Node3D
## A sky painting beyond the play space and three lights on the physical stage.
var sky := ShaderMaterial.new()
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var bounce: DirectionalLight3D
var frames := {}
var mat := ShaderMaterial.new()
var dust: MultiMeshInstance3D

func light(color:Color, power:float) -> DirectionalLight3D:
	var node:=DirectionalLight3D.new()
	node.light_color=color
	node.light_energy=power
	add_child(node)
	return node

func setup(cam:Camera3D):
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("473356")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d2c5eb")
	env.ambient_light_energy=0.50
	cam.environment=env
	sun=light(Color("ffe1bb"),1.27)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=31.
	sun.shadow_bias=0.045
	sun.shadow_normal_bias=1.05
	sun.shadow_opacity=0.90
	sun.shadow_blur=1.25
	fill=light(Color("bccfff"),0.46)
	bounce=light(Color("ffca8e"),0.32)
	sky.shader=preload("res://art3d/sky.gdshader")
	sky.set_shader_parameter("clouds",preload("res://art3d/eclipse.png"))
	var backdrop:=MeshInstance3D.new()
	var rectangle:=QuadMesh.new()
	rectangle.size=Vector2(212.,100.)
	backdrop.mesh=rectangle
	backdrop.material_override=sky
	backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(backdrop)
	backdrop.position=Vector3(0,0,-64)
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float hero;
void fragment(){
	vec2 p=(UV-0.5)*2.;
	float r=length(p);
	float core=pow(max(0.,1.-r*r),2.)*.43;
	float edge=1.-smoothstep(.008,.025,abs(r-.785));
	float arc=smoothstep(0.09,.15,abs(sin(atan(p.y,p.x)*2.+.61)));
	ALBEDO=mix(vec3(.06,.027,.085),vec3(.25,1.,1.),edge*arc*hero);
	ALPHA=core+.77*edge*arc*hero;
}"""
	# Very few flecks near the camera, small enough to avoid obscuring a tell.
	dust=MultiMeshInstance3D.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=QuadMesh.new()
	mesh.mesh.size=Vector2(.026,.044)
	mesh.instance_count=92
	var rng:=RandomNumberGenerator.new()
	rng.seed=2064
	for i in mesh.instance_count:
		var pos:=Vector3(rng.randf_range(-11,11),rng.randf_range(.18,6.5),rng.randf_range(-11,11))
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
	var sparkle:=ShaderMaterial.new()
	sparkle.shader=Shader.new()
	sparkle.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float moment;
varying float fade;
void vertex(){
	float seed=float(INSTANCE_ID);
	vec3 c=MODEL_MATRIX[3].xyz;
	c+=vec3(sin(seed+moment*.71),.46*sin(moment*.88+seed*2.),.24*cos(seed+moment*.63));
	fade=pow(.5+.5*sin(seed*1.22+moment*1.66),3.);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(c,1.));
}
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	ALBEDO=vec3(1.,.78,.39);
	ALPHA=fade*(1.-smoothstep(.15,1.,p.x+p.y));
}"""
	dust.multimesh=mesh
	dust.material_override=sparkle
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)

func put_shadow(key:String):
	var s:=MeshInstance3D.new()
	s.mesh=PlaneMesh.new()
	var size:=2.95 if key=="boss" else (1.61 if key=="hero" else 1.39)
	s.mesh.size=Vector2(size,size)
	s.material_override=mat.duplicate()
	s.material_override.set_shader_parameter("hero",1.0 if key=="hero" else 0.0)
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	frames[key]=s

func light_frame(camera, t:float, models:Dictionary):
	sky.set_shader_parameter("turn",camera.orbit)
	sky.set_shader_parameter("descent",maxf(0,-camera.rotation.x-.12))
	dust.material_override.set_shader_parameter("moment",t)
	sun.rotation=Vector3(-.66,2.84-camera.orbit,0)
	fill.rotation=Vector3(-.51,-.66-camera.orbit,0)
	bounce.rotation=Vector3(-.22,1.37-camera.orbit,0)
	for key in models:
		var rig:Node3D=models[key]
		frames[key].visible=rig.visible
		frames[key].position=Vector3(rig.position.x,.028,rig.position.z)
