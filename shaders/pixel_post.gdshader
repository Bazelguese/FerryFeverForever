// Dalla resa 3D alla pixel art: pochi livelli di colore, contorno scuro,
// bordi dello schermo più bui e una leggera tinta polverosa.
shader_type canvas_item;

uniform vec3 outline : source_color = vec3(0.025, 0.025, 0.075);
uniform float threshold = 0.27;
uniform float levels = 14.0;

vec3 grade(vec3 c) {
	c = floor(c * levels + 0.5) / levels;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.92);
	return c * mix(vec3(0.86, 0.9, 1.12), vec3(1.08, 1.0, 0.9), smoothstep(0.1, 0.7, l));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = grade(texture(TEXTURE, UV).rgb);
	vec3 r = grade(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb);
	vec3 d = grade(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb);
	float edge = max(distance(c, r), distance(c, d));
	vec3 col = edge > threshold ? outline : c;
	vec2 q = floor(UV / px) * px - vec2(0.5);
	float v = clamp(1.0 - dot(q, q) * 1.5, 0.0, 1.0);
	col *= 0.55 + 0.45 * floor(v * 5.0 + 0.5) / 5.0;
	COLOR = vec4(col, 1.0);
}
