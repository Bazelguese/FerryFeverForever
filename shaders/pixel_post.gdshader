// Ultimo passaggio sulla scena 3D. Ogni pixel finisce su uno dei colori
// della tavolozza (scripts/palette.gd); dove una sfumatura cade a metà fra
// due colori, i due si alternano a scacchiera (retinatura ordinata).
// Il contorno lo fa outline.gdshader, a partire dalla forma.
shader_type canvas_item;

const int MAX_COLORS = 48;
uniform vec3 palette_rgb[48];
uniform vec3 palette_lab[48];
uniform int palette_count = 0;
// Quanto si spinge la retinatura: 0 = nessuna, solo il colore più vicino.
uniform float dither = 0.035;
// Scatto intero della telecamera: la trama resta attaccata al mondo e non
// allo schermo, così non "nuota" quando la telecamera si sposta.
uniform vec2 cell = vec2(0.0);
// Correzione del colore e bordi bui: servono alle scene 3D, non alla mappa.
uniform bool scene_look = true;

const float BAYER[16] = {
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
};

vec3 grade(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.92);
	return c * mix(vec3(0.86, 0.9, 1.12), vec3(1.08, 1.0, 0.9), smoothstep(0.1, 0.7, l));
}

vec3 to_oklab(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	vec3 lin = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	vec3 lms = vec3(
		dot(lin, vec3(0.4122214708, 0.5363325363, 0.0514459929)),
		dot(lin, vec3(0.2119034982, 0.6806995451, 0.1073969566)),
		dot(lin, vec3(0.0883024619, 0.2817188376, 0.6299787005)));
	lms = pow(lms, vec3(1.0 / 3.0));
	return vec3(
		dot(lms, vec3(0.2104542553, 0.7936177850, -0.0040720468)),
		dot(lms, vec3(1.9779984951, -2.4285922050, 0.4505937099)),
		dot(lms, vec3(0.0259040371, 0.7827717662, -0.8086757660)));
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec3 col = texture(TEXTURE, UV).rgb;
	if (scene_look) {
		col = grade(col);
		// Bordi dello schermo più bui, a gradini: così le superfici piatte
		// restano piatte e la retinatura compare solo nelle sfumature vere.
		vec2 q = pixel * TEXTURE_PIXEL_SIZE - vec2(0.5);
		float v = clamp(1.0 - dot(q, q) * 1.5, 0.0, 1.0);
		col *= 0.55 + 0.45 * floor(v * 5.0 + 0.5) / 5.0;
	}

	if (palette_count > 0) {
		vec3 lab = to_oklab(col);
		vec2 m = mod(pixel + cell, 4.0);
		float threshold = (BAYER[int(m.y) * 4 + int(m.x)] + 0.5) / 16.0 - 0.5;
		lab.x += threshold * dither;
		float best = 1e9;
		for (int i = 0; i < palette_count && i < MAX_COLORS; i++) {
			vec3 d = lab - palette_lab[i];
			float dist = dot(d, d);
			if (dist < best) {
				best = dist;
				col = palette_rgb[i];
			}
		}
	}
	COLOR = vec4(col, 1.0);
}
