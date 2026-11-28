// Ombre a fasce nette con ombre portate vere, più macchie di ruggine e sporco.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;

uniform vec3 base : source_color = vec3(1.0);
uniform float emissive = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float grime = 0.0;
uniform vec3 grime_color : source_color = vec3(0.42, 0.19, 0.09);
uniform float seed = 0.0;
// Per i modelli importati: colore da una texture, poi ritinto.
uniform bool use_tex = false;
uniform sampler2D tex : source_color, filter_nearest;
uniform float desaturate = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
// Quanto avvicinare ogni colore al più simile della nostra tavolozza (0-1).
uniform float palette_snap = 0.0;
const vec3 PALETTE[16] = vec3[](
	vec3(0.8879, 0.4342, 0.0130),
	vec3(0.5271, 0.2307, 0.0080),
	vec3(0.2542, 0.0578, 0.0144),
	vec3(0.1070, 0.0252, 0.0080),
	vec3(0.0232, 0.0273, 0.0685),
	vec3(0.2122, 0.2918, 0.5841),
	vec3(0.0423, 0.0578, 0.1683),
	vec3(0.7605, 0.0865, 0.0423),
	vec3(0.8632, 0.7605, 0.5210),
	vec3(0.5841, 0.3613, 0.2086),
	vec3(0.1590, 0.1981, 0.1022),
	vec3(0.0685, 0.0865, 0.0513),
	vec3(0.1470, 0.0685, 0.0273),
	vec3(0.0116, 0.0137, 0.0296),
	vec3(0.2623, 0.0908, 0.0176),
	vec3(0.0782, 0.0802, 0.1384));
// Lo sfondo resta più scuro dei personaggi, così i dettagli si leggono.
uniform float tone = 0.55;

varying vec3 local_pos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 c = base;
	if (use_tex) {
		c = texture(tex, UV).rgb;
		c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), desaturate) * tint;
		if (palette_snap > 0.0) {
			vec3 best = PALETTE[0];
			float best_d = 100.0;
			for (int i = 0; i < PALETTE.length(); i++) {
				vec3 diff = sqrt(c) - sqrt(PALETTE[i]);
				float d = dot(diff, diff);
				if (d < best_d) {
					best_d = d;
					best = PALETTE[i];
				}
			}
			c = mix(c, best, palette_snap);
		}
	}
	if (grime > 0.0) {
		// Chiazze larghe, non puntini: lo sporco deve leggersi come macchie.
		float big = hash(floor(local_pos * 1.7 + seed));
		float mid = hash(floor(local_pos * 4.0 + seed * 1.7));
		float n = big * 0.6 + mid * 0.4;
		if (n > 1.0 - grime * 0.45) {
			c = mix(c, grime_color, 0.42);
		} else if (n < grime * 0.22) {
			c *= 0.86;
		}
	}
	c = mix(c, flash_color, flash);
	ALBEDO = c * (1.0 - emissive) * tone;
	EMISSION = c * emissive;
	ROUGHNESS = 1.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float v = ATTENUATION < 0.5 ? -1.0 : d;
		vec3 ramp = v > 0.8 ? vec3(1.2, 1.16, 1.04)
			: (v > 0.3 ? vec3(1.0) : (v > -0.15 ? vec3(0.62, 0.58, 0.78) : vec3(0.30, 0.28, 0.52)));
		DIFFUSE_LIGHT += ramp;
	} else {
		float a = clamp(ATTENUATION * max(d * 0.6 + 0.4, 0.0), 0.0, 1.0);
		DIFFUSE_LIGHT += floor(a * 4.0 + 0.5) / 4.0 * LIGHT_COLOR * 0.15;
	}
}
