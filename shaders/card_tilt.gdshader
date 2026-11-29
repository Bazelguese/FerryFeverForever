// Una carta in mano, vista in prospettiva come il ripiano del cruscotto su
// cui sta: si allontana verso l'alto, e tutte le carte convergono verso lo
// stesso punto sopra il centro della mano. Sposta solo i vertici: la carta
// resta disegnata dal suo script, pezzo per pezzo.
shader_type canvas_item;

// Quanto è inclinata: 0 dritta (alzata, trascinata), 1 appoggiata.
uniform float tilt = 0.0;
// Distanza in pixel del centro della carta dal centro della mano.
uniform float off = 0.0;
uniform vec2 size = vec2(72.0, 108.0);
// Altezza, nella carta, del bordo del ripiano: lì la carta non si muove.
uniform float pivot = 62.0;

void vertex() {
	float depth = (pivot - VERTEX.y) / pivot * tilt;
	float s = 1.0 / (1.0 + max(depth, -0.3) * 0.22);
	float from_center = VERTEX.x - size.x * 0.5 + off;
	VERTEX.x = from_center * s - off + size.x * 0.5;
	VERTEX.y = pivot - (pivot - VERTEX.y) * mix(1.0, 0.9, tilt) * mix(1.0, s, 0.5);
}
