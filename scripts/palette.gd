extends RefCounted
## La tavolozza della scena: ogni pixel delle scene 3D (scontro e vetrina del menu) e della mappa finisce su uno di questi
## colori. Ricavata dai fotogrammi del gioco, dal più scuro al più chiaro;
## i colori d'identità (crema, giallo, arancio, corallo, verde acqua) sono fissati a mano.
## Al massimo 48 colori.

const COLORS: PackedStringArray = [
	"060118", "070818", "181128", "131735", "201832", "222141", "381f09", "3a2132",
	"2c2950", "412a38", "46305a", "273f59", "5a3626", "54474a", "573b97", "365570",
	"83422f", "875947", "635ab8", "5e6891", "ab542e", "9755a1", "a37114", "8a7c64",
	"818aac", "ea5139", "2cad7c", "aa84cc", "ee7420", "afa39d", "dd9250", "38cd93",
	"b6b1bc", "35e0b0", "f6b815", "e1d1bc", "f9e622", "f4e6c2", "fffd27", "ffffe5",
]


## Passa la tavolozza al passaggio finale, anche nello spazio in cui si
## misurano le distanze fra colori (Oklab).
static func apply(material: ShaderMaterial) -> void:
	var rgb := PackedVector3Array()
	var lab := PackedVector3Array()
	for code in COLORS:
		var c := Color(code)
		rgb.append(Vector3(c.r, c.g, c.b))
		lab.append(_oklab(c))
	material.set_shader_parameter("palette_rgb", rgb)
	material.set_shader_parameter("palette_lab", lab)
	material.set_shader_parameter("palette_count", rgb.size())


static func _oklab(c: Color) -> Vector3:
	var lin := c.srgb_to_linear()
	var l := pow(0.4122214708 * lin.r + 0.5363325363 * lin.g + 0.0514459929 * lin.b, 1.0 / 3.0)
	var m := pow(0.2119034982 * lin.r + 0.6806995451 * lin.g + 0.1073969566 * lin.b, 1.0 / 3.0)
	var s := pow(0.0883024619 * lin.r + 0.2817188376 * lin.g + 0.6299787005 * lin.b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)
