extends RefCounted
## A short ground-plane cue, painted under traps and troops. No nodes, input or
## simulation timer; the arena's existing redraw and map transform do the work.
const DURATION := 1.05
const ROUTE_START := 0.015
const ROUTE_END := 0.40
const SAMPLE_COUNT := 7
const GOLD := Color("ffe6a5")
const SIDE_TINTS := [Color("84dbff"), Color("ff8b79")]

var started_at := -DURATION
var routes: Array[Dictionary] = []

func begin(game) -> void:
	routes.clear()
	if game.tutorial_mode or is_instance_valid(game.tutorial_session) or game.presentation.reduced_motion:
		return
	started_at = game.visual_time
	# Dedupe the actual spawn groups rather than hinting at an empty or locked lane.
	var seen := 0
	for unit in game.units:
		var side: int = unit["side"]
		var lane: int = unit["lane"]
		var bit: int = 1 << (side * 3 + lane)
		if seen & bit or not game._campaign_lane_open(lane):
			continue
		seen |= bit
		var path := PackedVector2Array()
		for sample in SAMPLE_COUNT:
			var progress := lerpf(ROUTE_START, ROUTE_END, float(sample) / float(SAMPLE_COUNT - 1))
			path.append(game._point(lane, progress, side))
		var faction: Color = game.RACE_COLORS[game.side_race(side)]
		routes.append({"path": path, "origin": game._point(lane, 0.0, side),
			"color": SIDE_TINTS[side].lerp(faction, 0.38)})

func paint(game) -> void:
	if routes.is_empty():
		return
	if game.phase != "ATTACK" or game.presentation.reduced_motion or game.tutorial_mode or is_instance_valid(game.tutorial_session):
		routes.clear()
		return
	var t: float = (game.visual_time - started_at) / DURATION
	if t >= 1.0:
		routes.clear()
		return
	var arena: CanvasItem = game.arena
	var battery: bool = game.presentation.effective_quality == "battery"
	# Ease in without a flash; retain a readable trace behind the advance.
	var strength := smoothstep(-0.02, 0.09, t) * (1.0 - smoothstep(0.35, 1.0, t))
	var advance := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.0)
	for route in routes:
		var path: PackedVector2Array = route["path"]
		var tint: Color = route["color"]
		if not battery:
			arena.draw_polyline(path, Color(tint, 0.17 * strength), 20.0, true)
		arena.draw_polyline(path, Color(tint, 0.56 * strength), 5.0, not battery)
		var tail := _sample(path, maxf(0.0, advance - 0.10))
		var tip := _sample(path, advance)
		if not tail.is_equal_approx(tip):
			arena.draw_line(tail, tip, Color(tint.lerp(GOLD, 0.55), 0.94 * strength), 11.0, not battery)
			if not battery:
				arena.draw_circle(tip, 7.0, Color(GOLD, 0.93 * strength))
		var origin: Vector2 = route["origin"]
		var forward: Vector2 = origin.direction_to(path[1])
		var across: Vector2 = forward.orthogonal()
		var marker := origin + forward * 29.0
		arena.draw_line(marker - forward * 14.0 + across * 13.0, marker, Color(tint, 0.84 * strength), 5.0, not battery)
		arena.draw_line(marker - forward * 14.0 - across * 13.0, marker, Color(tint, 0.84 * strength), 5.0, not battery)

func _sample(path: PackedVector2Array, progress: float) -> Vector2:
	var index := progress * float(SAMPLE_COUNT - 1)
	var before := mini(floori(index), SAMPLE_COUNT - 2)
	return path[before].lerp(path[before + 1], index - float(before))
