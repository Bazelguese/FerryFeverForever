extends RefCounted
## La tavolozza della scena: ogni pixel delle scene 3D (scontro e vetrina del menu) finisce su uno di questi
## colori. Ricavata dai fotogrammi del gioco, dal più scuro al più chiaro;
## i colori d'identità (crema, giallo, arancio, corallo, verde acqua) sono fissati a mano.
## Al massimo 48 colori.

const COLORS: PackedStringArray = [
	"060118", "060222", "070818", "181128", "181839", "201832", "2a1829", "381f09",
	"22294a", "412a38", "273c59", "523318", "32438b", "54474a", "365570", "724542",
	"734096", "9d5119", "635ab8", "73685c", "5e6891", "9755a1", "ae6a4b", "8f8581",
	"818aac", "ea5139", "2cad7c", "ee7420", "b78bcc", "b09c7e", "dd9250", "38cd93",
	"b6b1bc", "35e0b0", "f6b815", "e1d1bc", "a9e6c5", "f9e622", "f4e6c2", "fffd27",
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
