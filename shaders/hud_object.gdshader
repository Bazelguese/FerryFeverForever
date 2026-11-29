// Un oggetto 3D dell'interfaccia, reso a parte su un fondo di un colore che
// non compare altrove: qui quel fondo sparisce, e l'oggetto resta ritagliato
// sopra la scena. I colori vengono ridotti a pochi livelli, come nella scena.
shader_type canvas_item;

uniform vec3 key : source_color = vec3(1.0, 0.0, 1.0);
uniform float levels = 9.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (distance(c.rgb, key) < 0.12) {
		discard;
	}
	COLOR = vec4(floor(c.rgb * levels + 0.5) / levels, 1.0);
}
