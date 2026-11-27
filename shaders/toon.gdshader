// Ombre a fasce nette, senza luci di scena: la direzione della luce è fissa.
shader_type spatial;
render_mode unshaded;

uniform vec3 base : source_color = vec3(1.0);
uniform vec3 light_dir = vec3(-0.5, 0.75, 0.6);
uniform float emissive = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.035, 0.045, 0.13);
uniform float fog_start = 13.0;
uniform float fog_end = 30.0;

varying vec3 world_normal;
varying float view_depth;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	view_depth = -(VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float d = dot(normalize(world_normal), normalize(light_dir));
	vec3 shade = base * vec3(0.30, 0.28, 0.52);
	vec3 mid = base * vec3(0.62, 0.58, 0.78);
	vec3 high = mix(base, vec3(1.0, 0.97, 0.85), 0.4);
	vec3 c = d > 0.8 ? high : (d > 0.3 ? base : (d > -0.15 ? mid : shade));
	c = mix(c, base, emissive);
	float f = clamp((view_depth - fog_start) / (fog_end - fog_start), 0.0, 1.0);
	f = floor(f * 5.0 + 0.5) / 5.0;
	c = mix(c, fog_color, f * (1.0 - emissive * 0.6));
	ALBEDO = mix(c, flash_color, flash);
}
