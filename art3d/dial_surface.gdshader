shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// UV and UV2 hold the local coordinates and dimensions of a single block.
// Stone and metals share continuous grain at the same physical scale.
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
	vec2 footprint = fwidth(p);
	float pixel = max(footprint.x, footprint.y);
	float fine = 1.0 - smoothstep(0.007, 0.035, pixel);
	float detail = 1.0 - smoothstep(0.018, 0.080, pixel);
	float vein = texture(grain_map, q * vec2(0.075, 0.13)).r;
	float grain = texture(grain_map, p * 0.43).r;
	float pits = texture(grain_map, q * 1.93).r;
	float flecks = texture(grain_map, p * 5.31).r;
	float fracture = texture(fissures, p * 0.105 + 0.009 * vec2(grain, pits)).r;
	float broken = smoothstep(0.48, 0.67, vein - 0.14 * (grain - 0.5));
	float crack = (1.0 - smoothstep(0.006, 0.033, fracture)) * broken * detail;
	float grit = (pits - 0.50) * detail + 0.86 * (flecks - 0.5) * fine;
	float patina = smoothstep(0.28, 0.81, 0.40 * grain + 0.60 * vein + grit * 0.22);
	float wet = clamp(vein - 0.47 + 0.31 * grit, -0.5, 0.5);
	float perimeter = smoothstep(3.20, 7.85, length(point.xz));
	vec3 base = tint.rgb;
	float facet = 1.0;
	float gold = 0.0;
	float bump = 0.0;
	float tilt = 0.0;
	float spec = 0.46;
	if (surface_kind == 0 || surface_kind == 1) {
		// Project the joint and chamfer widths independently. A subpixel
		// joint loses contrast as well as sharpness towards the far rim.
		vec2 sides = min(UV, 1.0 - UV) * UV2;
		vec2 blur = clamp(fwidth(UV) * UV2 * 0.72, vec2(0.0009), vec2(0.077));
		float chipped = smoothstep(0.59, 0.76, 0.55 * pits + 0.45 * grain) * fine;
		float damage = (0.022 * chipped + 0.016 * crack + 0.011 * grit);
		float corner = 0.024 - (sides.x + sides.y) * 0.43;
		vec2 joint = sides - (0.005 + damage + max(0.0, corner) * (0.42 + grain));
		vec2 groove = smoothstep(-blur, blur, joint);
		vec2 chamfer = smoothstep(-blur, blur, joint - (0.009 + 0.32 * damage));
		float core = groove.x * groove.y;
		float bevel = core - chamfer.x * chamfer.y;
		float fade = 1.0 - smoothstep(0.004, 0.036, max(blur.x, blur.y));
		tilt = bevel * (UV.y - 0.5) * 0.23 * fade;
		facet = 0.96 + (COLOR.a - 0.5) * 0.17 + grit * 0.29 + (patina - 0.5) * 0.22;
		facet *= 1.0 - (1.0 - core) * 0.59 * fade + bevel * (0.26 - UV.y * 0.24) * fade;
		if (surface_kind == 0) {
			// Veins of pale calcite, shallow pits, sunlit chips and a cool rim.
			float calcite = abs(vein + 0.21 * grain + 0.05 * grit - 0.68);
			float marbling = (1.0 - smoothstep(0.005, 0.037, calcite)) * detail;
			base += vec3(0.043, 0.033, 0.014) * marbling * smoothstep(0.42, 0.67, grain);
			base += vec3(0.083, 0.046, -0.032) * (vein - 0.37);
			base *= mix(vec3(0.97, 0.98, 0.98), vec3(0.68, 0.76, 0.89), perimeter);
			float pitted = 1.0 - smoothstep(0.14, 0.28, flecks);
			facet *= 1.0 - crack * 0.31 - 0.29 * pitted * fine;
			gold = (bevel * chipped + crack * 0.24) * fade * 0.52;
			bump = 0.12;
			ROUGHNESS = clamp(0.76 - 0.36 * wet - 0.09 * patina, 0.49, 0.91);
			spec = 0.23;
			METALLIC = 0.05;
		} else {
			// Gold-filled joins, pyrite and fragments of dark stone.
			gold = min(1.0, (1.0 - core) * fade * 0.66 + crack * 0.53 + smoothstep(0.73, 0.87, pits) * fine);
			bump = 0.064;
			// A satin finish keeps the numerals legible under the low sun.
			ROUGHNESS = clamp(0.70 - 0.17 * wet, 0.55, 0.81);
			spec = 0.23;
			METALLIC = 0.08;
		}
	} else {
		facet = 0.90 + 0.20 * patina + 0.31 * grit;
		bump = 0.049;
		ROUGHNESS = clamp(0.43 - 0.20 * wet + 0.10 * grit, 0.32, 0.63);
		METALLIC = 0.51;
		// Preserve the alternating brass edge bevels. Etch only the broad
		// centre of the band, so the ornament never leaks onto the compass.
		if (surface_kind == 3 && UV2.y < 0.1 && UV2.x > 0.5) {
			vec2 d = abs(UV - 0.5);
			float width = max(0.035, fwidth(UV.y) * 0.55);
			float lip = smoothstep(0.37 - width, 0.37 + width, d.y);
			float lozenge = abs(14.0 * d.x + d.y - 0.255);
			float ornament = 1.0 - smoothstep(0.015, 0.045 + width, lozenge);
			float groove = 1.0 - smoothstep(0.015, 0.058 + width, abs(d.y - 0.30));
			facet *= 0.77 + 0.19 * patina - 0.30 * groove * fine;
			gold = (0.68 * lip + 0.68 * ornament) * detail;
		}
	}
	vec3 relief = vec3((grain - 0.5) * bump, 0.0, (pits - 0.5) * bump * detail + tilt);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(relief, 0.0)).xyz);
	ALBEDO = mix(base * facet, vec3(0.90, 0.58, 0.25), gold);
	SPECULAR = spec;
	EMISSION = base * gleam * facet;
}
