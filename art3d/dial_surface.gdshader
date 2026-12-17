shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All slabs share world-space stone grain. UV is local to one block, UV2 is
// its size in metres, and COLOR.a is a constant random sample per block.
uniform vec4 tint : source_color;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D fissures : repeat_enable, filter_linear_mipmap;
uniform int surface_kind;
uniform float gleam;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec2 p = point.xz + point.y * vec2(0.6, 0.8);
	vec2 q = vec2(0.8 * p.x + 0.6 * p.y, -0.6 * p.x + 0.8 * p.y);
	float vein = texture(grain_map, q * 0.105).r;
	float grain = texture(grain_map, p * 0.41).r;
	float pits = texture(grain_map, q * 1.95).r;
	float flecks = texture(grain_map, p * 5.83).r;
	float fracture = texture(fissures, p * 0.134 + 0.012 * vec2(grain, pits)).r;
	float crack = (1.0 - smoothstep(0.008, 0.043, fracture)) * smoothstep(0.46, 0.61, vein);
	float grit = pits + 0.74 * flecks - 0.87;
	float patina = smoothstep(0.31, 0.82, 0.50 * grain + 0.50 * vein + grit * 0.37);
	vec3 base = tint.rgb;
	float wet = clamp(vein - 0.47 + 0.35 * grit, -0.5, 0.5);
	float facet = 1.0;
	float gold = 0.0;
	float bump = 0.0;
	float tilt = 0.0;
	if (surface_kind == 0 || surface_kind == 1) {
		// Half-width of a pixel at the joint controls the fade at grazing angles.
		vec2 sides = min(UV, 1.0 - UV) * UV2;
		vec2 blur = clamp(fwidth(UV) * UV2 * 0.54, vec2(0.0007), vec2(0.062));
		vec2 joint = sides - (0.006 + grit * 0.023 + (grain - 0.5) * 0.012 + crack * 0.012);
		vec2 groove = smoothstep(-blur, blur, joint);
		vec2 chamfer = smoothstep(-blur, blur, joint - 0.012);
		float core = groove.x * groove.y;
		float bevel = core - chamfer.x * chamfer.y;
		float fade = 1.0 - smoothstep(0.019, 0.064, max(blur.x, blur.y));
		tilt = bevel * (UV.y - 0.5) * 0.46 * fade;
		facet = 1.0 + (COLOR.a - 0.5) * 0.23 + grit * 0.38 + (patina - 0.5) * 0.36;
		facet *= 1.0 - (1.0 - core) * 0.62 * fade + bevel * (0.38 - UV.y * 0.33) * fade;
		if (surface_kind == 0) {
			// Cool stone with fine deposits of pale calcite and tiny dark pits.
			float calcite = abs(vein + 0.29 * grain + 0.18 * pits - 0.81);
			float marbling = 1.0 - smoothstep(0.008, 0.029, calcite);
			base += vec3(0.078, 0.042, -0.021) * (vein - 0.38);
			base += vec3(0.065, 0.048, 0.036) * marbling * smoothstep(0.41, 0.60, grain);
			facet *= 1.0 - crack * 0.44 - 0.30 * (1.0 - smoothstep(0.15, 0.32, flecks));
			bump = 0.25;
			ROUGHNESS = clamp(0.71 - 0.42 * wet - 0.08 * patina, 0.42, 0.91);
			SPECULAR = 0.30;
			METALLIC = 0.06;
		} else {
			// Gold-filled seams in the blue stone and occasional pyrite grains.
			gold = min(1.0, (1.0 - core) * fade * 0.68 + crack * 0.63 + smoothstep(0.79, 0.94, pits));
			bump = 0.09;
			ROUGHNESS = clamp(0.40 - 0.23 * wet, 0.22, 0.60);
			METALLIC = 0.24;
		}
	} else {
		facet = 0.90 + 0.20 * patina + 0.25 * grit;
		bump = 0.048;
		ROUGHNESS = clamp(0.31 - 0.30 * wet + 0.10 * grit, 0.15, 0.59);
		METALLIC = 0.57;
	}
	vec3 relief = vec3((grain - 0.5) * bump, 0.0, (pits - 0.5) * bump + tilt);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(relief, 0.0)).xyz);
	ALBEDO = mix(base * facet, vec3(0.85, 0.52, 0.21), gold);
	EMISSION = base * gleam * facet;
}
