shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D clouds : source_color, filter_linear, repeat_disable;
uniform float turn = 0.0;
uniform float descent = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
	// Keep the angular size of the eclipse independent of display width.
	float w = min(1.0,aspect*0.50);
	uv.x = (uv.x-0.5)*w + 0.5 - min(0.5-0.5*w, 0.046+0.009*sin(turn));
	uv.y = (uv.y+0.109+0.16*descent)*(2.5*w/aspect);
	vec3 cloud = texture(clouds,uv).rgb;
	// Distant haze below the hand-painted cloud bank.
	vec3 low = mix(vec3(.43,.27,.44), vec3(.071,.068,.195),smoothstep(.90,1.44,uv.y));
	ALBEDO = mix(cloud,low,smoothstep(.87,1.,uv.y));
}
