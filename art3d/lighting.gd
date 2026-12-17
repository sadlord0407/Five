extends Node3D
## A sky painting beyond the play space and three lights on the physical stage.
var sky := ShaderMaterial.new()
var env := Environment.new()
var reflected := OmniLight3D.new()
var eclipse := 0.0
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
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("473356")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c5b5df")
	env.ambient_light_energy=0.42
	cam.environment=env
	sun=light(Color("ffdab1"),1.64)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=23.
	sun.shadow_bias=0.045
	sun.shadow_normal_bias=1.05
	sun.shadow_opacity=0.98
	sun.shadow_blur=1.12
	fill=light(Color("bfceff"),0.39)
	bounce=light(Color("ffba82"),0.27)
	# A single pooled, unshadowed light ties steel flashes to the stone floor.
	reflected.light_energy=0.
	reflected.omni_range=3.4
	reflected.omni_attenuation=1.82
	reflected.light_specular=.48
	add_child(reflected)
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
uniform float lift;
uniform float moment;
void fragment(){
	vec2 p=(UV-0.5)*2.;
	float r=length(p);
	float core=pow(max(0.,1.-r*r),2.)*(.54-.38*lift);
	vec3 hue=vec3(.040,.021,.080);
	float alpha=core;
	if(hero>0.){
		float a=atan(p.y,p.x+.00001);
		float dist=abs(r-.762);
		float aa=clamp(fwidth(r),.004,.024);
		float arc=smoothstep(.16,.37,abs(sin(a*2.+.61)));
		float edge=1.-smoothstep(.002,.006+aa,dist);
		float halo=1.-smoothstep(0.,.079,dist);
		float sweep=pow(max(0.,cos(a*2.+moment*2.8)),10.);
		float dust=pow(abs(cos(a*18.+moment*.58)),12.);
		float stars=dust*(1.-smoothstep(.005,.06,abs(r-.85)));
		float light=(.78*edge+.33*halo+.23*stars)*arc*(.66+.65*sweep);
		hue=mix(hue,vec3(.30,.94,1.)+sweep*.48,smoothstep(.0,.18,light));
		alpha+=light;
	}
	ALBEDO=hue;
	ALPHA=alpha;
}"""
	# Very few flecks near the camera, small enough to avoid obscuring a tell.
	dust=MultiMeshInstance3D.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=QuadMesh.new()
	mesh.mesh.size=Vector2(.093,.12)
	mesh.instance_count=180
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
	float d=distance(c,CAMERA_POSITION_WORLD);
	fade=pow(.5+.5*sin(seed*1.22+moment*1.66),2.5)*smoothstep(2.8,5.3,d);
	VERTEX.xy*=.57+.49*fract(seed*.2347);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(c,1.));
}
void fragment(){
	vec2 p=abs(UV-.5)*2.;
	float diamond=max(p.x,p.y)+2.3*min(p.x,p.y);
	ALBEDO=vec3(1.,.81,.43)+.26*(1.-smoothstep(.0,.5,diamond));
	ALPHA=fade*((1.-smoothstep(.12,.61,diamond))+.27*(1.-smoothstep(.0,1.,length(p))));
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

func light_frame(camera, t:float, models:Dictionary, game, front:bool, dt:float):
	sky.set_shader_parameter("turn",camera.orbit)
	sky.set_shader_parameter("cover",front)
	sky.set_shader_parameter("descent",maxf(0,-camera.rotation.x-.12))
	dust.material_override.set_shader_parameter("moment",t)
	var night:bool = not front and game.wave==4 and game.enemies[0].phase==2
	var darkness := 1.-smoothstep(.12,1.26,game.cleared) if night else 0.
	eclipse=lerpf(eclipse,darkness,1.-exp(-dt*(3.6 if night else 8.5)))
	sky.set_shader_parameter("eclipse",eclipse)
	sky.set_shader_parameter("clock_time",t)
	sun.rotation=Vector3(-.525,3.59-camera.orbit,0)
	fill.rotation=Vector3(-.35,-.69-camera.orbit,0)
	bounce.rotation=Vector3(-.17,1.37-camera.orbit,0)
	sun.light_energy=1.64-.38*eclipse
	sun.light_color=Color("ffdab1").lerp(Color("ffb78b"),eclipse)
	env.ambient_light_color=Color("c5b5df").lerp(Color("878fda"),eclipse)
	fill.light_color=Color("bfceff").lerp(Color("89baff"),eclipse)
	_contact_light(game,front)
	for key in models:
		var rig:Node3D=models[key]
		frames[key].visible=rig.visible
		if not rig.visible: continue
		frames[key].position=Vector3(rig.position.x,.028,rig.position.z)
		if key=="hero":
			frames[key].material_override.set_shader_parameter("moment",t)
			frames[key].material_override.set_shader_parameter("lift",smoothstep(.0,1.7,rig.position.y))

func _contact_light(game, front:bool):
	var strength:=0.0
	if not front:
		for event in game.fx:
			var f:float=1.-smoothstep(0.,.73,event.age/event.life)
			var watts:=0.
			var cold:=false
			match event.kind:
				"land","parry":
					watts=2.35
					cold=true
				"counter","block": watts=1.4
				"hit","hurt": watts=.63
				"shatter": watts=3.2
				"phase": watts=2.4
			if watts*f>strength:
				strength=watts*f
				reflected.position=Vector3(event.pos.x/55.,.82,event.pos.y/55.)
				reflected.light_color=Color("74dcff") if cold else Color("ffc16e")
	reflected.visible=strength>0.01
	reflected.light_energy=strength
