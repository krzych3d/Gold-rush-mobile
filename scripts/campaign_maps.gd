extends RefCounted
## Campaign-only illustrations and authored lane centerlines in image UV space.
## UVs use the complete, uncropped artwork; both factions share
## exactly the same road, reversing progress rather than mirroring the terrain.
const SIZE := Vector2(2400.0, 1350.0)
const ASSETS := [
	"res://assets/epic/world/campaign_vargheim.jpg",
	"res://assets/epic/world/campaign_breathing_mountain.jpg",
	"res://assets/epic/world/campaign_mint.jpg",
	"res://assets/epic/world/campaign_feast.jpg",
	"res://assets/epic/world/campaign_vargheim.jpg",
	"res://assets/epic/story/throne.jpg",
	"res://assets/epic/world/campaign_breathing_mountain.jpg",
	"res://assets/epic/story/throne.jpg",
	"res://assets/epic/story/funeral_city.jpg",
	"res://assets/epic/world/campaign_market.jpg",
	"res://assets/epic/world/campaign_silk_tunnel.jpg",
	"res://assets/epic/world/campaign_market.jpg",
	"res://assets/epic/world/battlefield_goblins.png",
	"res://assets/epic/world/campaign_fate_loom.jpg",
	"res://assets/epic/world/campaign_vargheim.jpg",
	"res://assets/epic/story/funeral_city.jpg",
	"res://assets/epic/world/battlefield_void.png",
	"res://assets/epic/world/campaign_mint.jpg",
	"res://assets/epic/world/campaign_breathing_mountain.jpg",
	"res://assets/epic/story/throne.jpg",
	"res://assets/epic/world/battlefield_void.png",
	"res://assets/epic/world/battlefield_elves.png",
	"res://assets/epic/world/campaign_vargheim.jpg",
	"res://assets/epic/world/battlefield_elves.png",
	"res://assets/epic/world/battlefield_elves.png",
	"res://assets/epic/world/battlefield_clean.jpg",
	"res://assets/epic/world/battlefield_elves.png",
	"res://assets/epic/world/battlefield_elves.png",
]
const LAYOUTS := [0, 1, 2, 5, 0, 3, 1, 3, 4, 6, 7, 6, 8, 9, 0, 4, 10, 2, 1, 3, 10, 11, 0, 11, 11, 12, 11, 11]
const X_START := 0.105
const X_END := 0.905
# Seven equally spaced horizontal stations. Feet, not sprite centers, follow
# the road. The center routes pass below the painted funeral bier; the mountain
# bottom route stays on the stone ledge above the permanent geological chasm.
const ROAD_Y := [
	[
		[0.455, 0.422, 0.410, 0.400, 0.404, 0.411, 0.490],
		[0.585, 0.585, 0.615, 0.602, 0.581, 0.573, 0.555],
		[0.704, 0.734, 0.750, 0.747, 0.746, 0.729, 0.665]
	],
	[
		[0.414, 0.388, 0.389, 0.382, 0.374, 0.375, 0.468],
		[0.552, 0.551, 0.574, 0.554, 0.540, 0.532, 0.540],
		[0.650, 0.677, 0.670, 0.655, 0.645, 0.642, 0.635]
	],
	[
		[0.480, 0.478, 0.476, 0.476, 0.477, 0.478, 0.482],
		[0.490, 0.490, 0.490, 0.490, 0.490, 0.490, 0.490],
		[0.726, 0.736, 0.742, 0.742, 0.740, 0.736, 0.726]
	],
	[
		[0.500, 0.500, 0.500, 0.500, 0.500, 0.500, 0.500],
		[0.601, 0.601, 0.601, 0.601, 0.601, 0.601, 0.601],
		[0.719, 0.719, 0.719, 0.719, 0.719, 0.719, 0.719]
	],
	[
		[0.475, 0.474, 0.474, 0.474, 0.474, 0.474, 0.475],
		[0.586, 0.586, 0.586, 0.586, 0.586, 0.586, 0.586],
		[0.690, 0.690, 0.690, 0.690, 0.690, 0.690, 0.690]
	],
	[
		[0.465, 0.465, 0.465, 0.465, 0.465, 0.465, 0.465],
		[0.600, 0.600, 0.600, 0.600, 0.600, 0.600, 0.600],
		[0.758, 0.758, 0.758, 0.758, 0.758, 0.758, 0.758]
	],
	[
		[0.423, 0.423, 0.423, 0.423, 0.423, 0.423, 0.423],
		[0.580, 0.580, 0.580, 0.580, 0.580, 0.580, 0.580],
		[0.750, 0.750, 0.750, 0.750, 0.750, 0.750, 0.750]
	],
	[
		[0.472, 0.470, 0.468, 0.465, 0.463, 0.459, 0.456],
		[0.615, 0.613, 0.610, 0.604, 0.601, 0.599, 0.598],
		[0.755, 0.755, 0.754, 0.751, 0.750, 0.748, 0.746]
	],
	[
		[0.363, 0.342, 0.339, 0.326, 0.343, 0.340, 0.361],
		[0.525, 0.533, 0.528, 0.520, 0.532, 0.530, 0.530],
		[0.694, 0.729, 0.721, 0.715, 0.724, 0.724, 0.700]
	],
	[
		[0.440, 0.434, 0.431, 0.433, 0.429, 0.431, 0.438],
		[0.592, 0.587, 0.587, 0.587, 0.587, 0.587, 0.590],
		[0.766, 0.762, 0.767, 0.766, 0.766, 0.763, 0.761]
	],
	[ # The three bridges across the vertical rift in battlefield_void.png.
		[0.361, 0.333, 0.325, 0.324, 0.328, 0.333, 0.362],
		[0.512, 0.513, 0.519, 0.520, 0.519, 0.513, 0.512],
		[0.672, 0.716, 0.739, 0.738, 0.739, 0.716, 0.672]
	],
	[ # White Grove: stone bridge crowns, with separate ritual roads.
		[0.358, 0.310, 0.308, 0.292, 0.308, 0.309, 0.352],
		[0.526, 0.524, 0.524, 0.496, 0.523, 0.524, 0.527],
		[0.696, 0.749, 0.750, 0.720, 0.748, 0.749, 0.689]
	],
	[ # Yellow Field: the golden causeway from the original valley board.
		[0.409, 0.357, 0.346, 0.305, 0.346, 0.353, 0.425],
		[0.580, 0.574, 0.572, 0.525, 0.575, 0.576, 0.564],
		[0.694, 0.784, 0.790, 0.766, 0.788, 0.790, 0.674]
	]
]

static func texture(index: int) -> Texture2D:
	if index < 0 or index >= ASSETS.size():
		return null
	var path: String = ASSETS[index]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

static func point(index: int, lane: int, progress: float, side: int) -> Vector2:
	var t: float = progress if side == 0 else 1.0 - progress
	var rows: Array = ROAD_Y[LAYOUTS[clampi(index, 0, LAYOUTS.size() - 1)]][clampi(lane, 0, 2)]
	var station: float = clampf(t, 0.0, 1.0) * float(rows.size() - 1)
	var i: int = mini(int(floor(station)), rows.size() - 2)
	var fraction: float = station - float(i)
	# Ease between authored points with continuous tangents. Keep x monotonic
	# so an attacker faces right/left throughout and flips only on return.
	var y: float = lerpf(float(rows[i]), float(rows[i + 1]), smoothstep(0.0, 1.0, fraction))
	var uv := Vector2(lerpf(X_START, X_END, t), y)
	return (uv - Vector2(0.5, 0.5)) * SIZE

static func road_length(index: int, lane: int) -> float:
	var result := 0.0
	var last := point(index, lane, 0.0, 0)
	for step in range(1, 25):
		var next := point(index, lane, float(step) / 24.0, 0)
		result += last.distance_to(next)
		last = next
	return result
