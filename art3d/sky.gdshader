shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D clouds : source_color, filter_linear, repeat_disable;
uniform float turn = 0.0;
uniform bool cover = false;
uniform float descent = 0.0;
uniform float eclipse = 0.0;
uniform float clock_time = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
	float w = min(1.0,aspect*0.50);
	uv.x = (uv.x-0.5)*w + 0.5 - min(0.5-0.5*w, 0.046+0.026*sin(turn));
	uv.y = (uv.y+0.109+0.16*descent)*(2.5*w/aspect);
	if(cover){
		uv.x = (SCREEN_UV.x-.5)*w+.5+min(.5-.5*w,.034);
		uv.y = (SCREEN_UV.y+.014)*(2.5*w/aspect);
	}
	vec3 cloud = texture(clouds,uv).rgb;
	vec3 low = mix(vec3(.43,.27,.44), vec3(.071,.068,.195),smoothstep(.90,1.44,uv.y));
	cloud = mix(cloud,low,smoothstep(.87,1.,uv.y));
	// Coronal rays only outside the dark disc. Keep the centre bound to the
	// painting, even when the camera orbits or changes its vertical angle.
	vec2 d = (uv-vec2(.309,.413))*vec2(2.5,1.);
	float r = length(d);
	float a = atan(d.y,d.x+.00001);
	float ray = .5+.23*sin(47.*a+clock_time*.41)+.27*sin(a*23.-clock_time*.72);
	float fire = smoothstep(.102,.128,r)*(1.-smoothstep(.126,.42,r));
	vec3 twilight = mix(cloud*vec3(.50,.50,.77),vec3(1.,.68,.31),fire*ray*.29);
	vec3 tint = mix(cloud,twilight,eclipse*(1.-.94*fire));
	tint += vec3(1.,.59,.23)*fire*(.108+.23*eclipse)*ray;
	ALBEDO = tint*(1.-.29*dot(SCREEN_UV-.5,SCREEN_UV-.5));
}
