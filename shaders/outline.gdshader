// Contorno ricavato dalla forma, non dal colore.
// - Dove la profondità salta (il bordo di un oggetto davanti a qualcosa di più
//   lontano) il pixel viene scurito: è il contorno esterno.
// - Dove la superficie piega (uno spigolo) il pixel viene schiarito: è la
//   luce sugli spigoli tipica della pixel art.
// - Dove sulla stessa superficie cambia la tinta (due vernici diverse, non
//   un'ombra) il pixel viene scurito un po': separa i pezzi di un modello.
// È un rettangolo che copre tutto lo schermo, disegnato dopo la scena.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float depth_threshold = 0.13;
uniform float crease_threshold = 0.55;
uniform float outline_darkness = 0.04;
uniform float crease_light = 0.22;
uniform float tint_threshold = 0.42;
uniform float tint_darkness = 0.18;
uniform vec3 outline_tint : source_color = vec3(0.03, 0.03, 0.09);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Posizione nello spazio della telecamera del pixel a queste coordinate.
vec3 view_pos(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_tex, uv).r;
	vec4 ndc = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
	vec4 view = inv_projection * ndc;
	return view.xyz / view.w;
}

// La tinta di un colore, senza la sua luminosità: così un'ombra sulla stessa
// vernice non viene scambiata per un bordo.
vec3 chroma(vec3 c) {
	return c / (dot(c, vec3(0.3, 0.59, 0.11)) + 0.06);
}

vec3 normal_at(vec2 uv, vec2 px, mat4 inv_projection) {
	vec3 c = view_pos(uv, inv_projection);
	vec3 r = view_pos(uv + vec2(px.x, 0.0), inv_projection);
	vec3 u = view_pos(uv + vec2(0.0, px.y), inv_projection);
	return normalize(cross(r - c, u - c));
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 color = texture(screen_tex, uv).rgb;

	vec3 c = view_pos(uv, INV_PROJECTION_MATRIX);
	float depth_c = -c.z;
	float farther = 0.0;
	float nearer = 0.0;
	vec2 offsets[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
	for (int i = 0; i < 4; i++) {
		float d = -view_pos(uv + offsets[i] * px, INV_PROJECTION_MATRIX).z;
		farther = max(farther, d - depth_c);
		nearer = max(nearer, depth_c - d);
	}

	vec3 right = texture(screen_tex, uv + vec2(px.x, 0.0)).rgb;
	vec3 down = texture(screen_tex, uv + vec2(0.0, px.y)).rgb;
	if (farther > depth_threshold) {
		// Bordo di un oggetto: resta una traccia del suo colore, molto scura.
		color = color * outline_darkness + outline_tint * (1.0 - outline_darkness);
	} else if (nearer < depth_threshold) {
		// Niente salto di profondità: guarda se la superficie piega.
		vec3 n = normal_at(uv, px, INV_PROJECTION_MATRIX);
		vec3 n_r = normal_at(uv + vec2(px.x, 0.0), px, INV_PROJECTION_MATRIX);
		vec3 n_u = normal_at(uv + vec2(0.0, px.y), px, INV_PROJECTION_MATRIX);
		float bend = min(dot(n, n_r), dot(n, n_u));
		float tint_jump = max(distance(chroma(color), chroma(right)), distance(chroma(color), chroma(down)));
		if (tint_jump > tint_threshold) {
			color = color * tint_darkness + outline_tint * (1.0 - tint_darkness);
		} else if (bend < crease_threshold) {
			color = color * (1.0 + crease_light) + vec3(crease_light * 0.12);
		}
	}
	ALBEDO = color;
}
