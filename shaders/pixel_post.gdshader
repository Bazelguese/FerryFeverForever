// Contorno scuro dove il colore cambia bruscamente, come nella pixel art.
shader_type canvas_item;

uniform vec3 outline : source_color = vec3(0.025, 0.025, 0.075);
uniform float threshold = 0.22;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec3 r = texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb;
	vec3 d = texture(TEXTURE, UV + vec2(0.0, px.y)).rgb;
	float edge = max(distance(c, r), distance(c, d));
	COLOR = vec4(edge > threshold ? outline : c, 1.0);
}
