extends SceneTree
## Offline layout bake from the published enchanted-valley painting.
## Use one team template so the forest edges, bridges and vault footprints are
## identical, with calibrated lanes and distinct banner colours. No runtime work.

const SOURCE := "res://assets/epic/world/battlefield_clean.jpg"
const TARGET := "res://assets/epic/world/battlefield_standard.webp"
const WIDTH := 1920
const HEIGHT := 846
const HALF := 960
# Y measured at each original bridge/river axis. The varying source axis is
# mapped to the same output column to remove the original river's rightward drift.
const RIVER := [
	Vector2(0, 1050), Vector2(148, 1031), Vector2(244, 1045),
	Vector2(341, 1049), Vector2(444, 1065), Vector2(528, 1076),
	Vector2(600, 1085), Vector2(650, 1096), Vector2(741, 1098),
	Vector2(845, 1111),
]
# Measured walkable stone surfaces, rather than the darker faces under the
# arches. First column is fraction across the left half, other three are Y.
const DECKS := [
	Vector4(0.0, 292, 488, 685), Vector4(0.72, 294, 488, 683),
	Vector4(0.83, 295, 487, 681), Vector4(0.89, 286, 479, 678),
	Vector4(0.93, 262, 466, 669), Vector4(0.97, 247, 452, 658),
	Vector4(1.0, 243, 443, 646),
]
# _point() uses Y=-200, +45, +290 over the same 1060-unit game board.
const TRACKS := Vector3(263.38, 458.92, 654.45)

func _river_x(y: float) -> float:
	for i in range(1, RIVER.size()):
		var end: Vector2 = RIVER[i]
		if y <= end.x:
			var start: Vector2 = RIVER[i - 1]
			return lerpf(start.y, end.y, inverse_lerp(start.x, end.x, y))
	return RIVER[-1].y

func _decks(x: float) -> Vector3:
	for i in range(1, DECKS.size()):
		var end: Vector4 = DECKS[i]
		if x <= end.x:
			var start: Vector4 = DECKS[i - 1]
			var q: float = smoothstep(start.x, end.x, x)
			return Vector3(start.y, start.z, start.w).lerp(Vector3(end.y, end.z, end.w), q)
	return Vector3(DECKS[-1].y, DECKS[-1].z, DECKS[-1].w)

func _source_y(y: float, deck: Vector3) -> float:
	if y <= TRACKS.x:
		return lerpf(0.0, deck.x, y / TRACKS.x)
	if y <= TRACKS.y:
		return lerpf(deck.x, deck.y, inverse_lerp(TRACKS.x, TRACKS.y, y))
	if y <= TRACKS.z:
		return lerpf(deck.y, deck.z, inverse_lerp(TRACKS.y, TRACKS.z, y))
	return lerpf(deck.z, HEIGHT - 1.0, inverse_lerp(TRACKS.z, HEIGHT - 1.0, y))

func _sample(image: Image, x: float, y: float) -> Color:
	var i := floori(x)
	var j := floori(y)
	var next_y := mini(j + 1, HEIGHT - 1)
	var dx := x - float(i)
	var dy := y - float(j)
	return image.get_pixel(i, j).lerp(image.get_pixel(i + 1, j), dx).lerp(
		image.get_pixel(i, next_y).lerp(image.get_pixel(i + 1, next_y), dx), dy)

func _enemy_color(c: Color, x: float) -> Color:
	# Leave the water, grass and rock mirrored pixel-for-pixel. Change only
	# blue textiles and crystals on the fortress; preserve their shading.
	if x >= 375.0 or c.s < 0.32 or c.h < 0.48 or c.h > 0.72:
		return c
	return Color.from_hsv(fposmod(c.h - 0.59, 1.0), c.s * 0.87, c.v)

func _initialize() -> void:
	var image := Image.load_from_file(SOURCE)
	if image == null or image.get_size() != Vector2i(WIDTH, HEIGHT):
		push_error("The source enchanted-valley asset does not have the expected canvas")
		quit(1)
		return
	var output := Image.create(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
	for x in HALF:
		var ratio := (float(x) + 0.5) / HALF
		var deck := _decks(ratio)
		for y in HEIGHT:
			var yy := _source_y(float(y), deck)
			var sample := _sample(image, _river_x(yy) * ratio, yy)
			output.set_pixel(x, y, sample)
			output.set_pixel(WIDTH - 1 - x, y, _enemy_color(sample, x))
	var error := output.save_webp(TARGET, false)
	if error != OK:
		push_error("Could not save Standard battlefield: " + error_string(error))
		quit(1)
		return
	print("Baked Standard: paired blue/red vaults, centred river and three registered decks")
	quit(0)
