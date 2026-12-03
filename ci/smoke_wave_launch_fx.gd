extends SceneTree
## -- --capture writes identical battle frames with/without the cue for visual QA.
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _duel():
	var game = load("res://main.tscn").instantiate()
	game.presentation.config_path = "user://qa-wave-fx.cfg"
	root.add_child(game)
	game._choose_faction(1)
	for child in game.get_children():
		if child is Timer and not child.is_stopped():
			child.stop()
	game.presentation.reduced_motion = false
	return game

func _capture(game, filename: String) -> void:
	game.arena.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty():
		image.save_png("user://" + filename + ".png")

func _run() -> void:
	var wants_capture := "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(720, 1280)
	var game = _duel()
	await process_frame
	_require(game.wave_launch_fx.routes.is_empty(), "A cue appears during prep.")
	var saved_camera: Vector2 = game.camera_offset
	var saved_zoom: float = game.camera_zoom
	game.controls[9].pressed.emit()
	var fx = game.wave_launch_fx
	_require(game.phase == "ATTACK" and game.remaining == game.ATTACK_TIME and not game.units.is_empty(),
		"Manual launch no longer starts combat immediately.")
	_require(fx.routes.size() == 6 and fx.started_at == game.visual_time,
		"Each side must show exactly one trace per occupied lane in a normal duel.")
	_require(game.camera_offset == saved_camera and game.camera_zoom == saved_zoom,
		"The wave cue changes the camera.")
	for side in 2:
		for lane in 3:
			var route: Dictionary = fx.routes[side * 3 + lane]
			_require(route["origin"] == game._point(lane, 0.0, side)
				and route["path"][0] == game._point(lane, fx.ROUTE_START, side)
				and route["path"][-1] == game._point(lane, fx.ROUTE_END, side),
				"Cue geometry does not follow the real lane and raid direction.")
	game.set_process(false)
	game.visual_time = fx.started_at + 0.25
	var units: Array = game.units.duplicate(true)
	var gold: Array = game.gold.duplicate()
	for dimensions in [Vector2i(720, 1280), Vector2i(1280, 720)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		for _frame in 5:
			await process_frame
		for route in fx.routes:
			for waypoint in route["path"]:
				_require(Rect2(Vector2.ZERO, game.arena.size).has_point(game._iso_transform() * waypoint),
					"A cue lane was cropped after rotation.")
		if wants_capture:
			var tag := str(dimensions.x) + "x" + str(dimensions.y)
			var preserved: Array[Dictionary] = fx.routes.duplicate()
			await _capture(game, "wave-fx-" + tag)
			fx.routes.clear()
			await _capture(game, "wave-plain-" + tag)
			fx.routes = preserved
		_require(game.units == units and game.gold == gold,
			"Draw and rotation changed combat state.")
	game.visual_time = fx.started_at + fx.DURATION + 0.01
	game.arena.queue_redraw()
	for _frame in 3:
		await process_frame
	_require(fx.routes.is_empty(), "Draw did not retire the cue after its duration.")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)

	game = _duel()
	game.presentation.reduced_motion = true
	# Verify timer launch reaches the same combat path, with no motion in this mode.
	game.remaining = game.SIM_STEP * 0.5
	game._tick()
	_require(game.phase == "ATTACK" and not game.units.is_empty() and game.wave_launch_fx.routes.is_empty(),
		"Reduced motion must skip only visuals, including for automatic launch.")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)

	game = _duel()
	var chapter := Story.index_for_id("dwarf_bells")
	_require(chapter >= 0, "Test fixture chapter was not found.")
	if chapter < 0:
		quit(1)
		return
	var mission: Dictionary = Story.MISSIONS[chapter].duplicate()
	mission["lanes"] = [1]
	game.campaign_index = chapter
	game.campaign_state = Runtime.new(chapter, mission)
	game.campaign_map_art = true
	# The separate soundtrack suite exercises campaign score playback and teardown.
	game.battle_score_started = true
	game.remaining = game.SIM_STEP * 0.5
	game._tick()
	fx = game.wave_launch_fx
	_require(game.phase == "ATTACK" and fx.routes.size() == 2, "Automatic launch marks a closed campaign lane.")
	for side in fx.routes.size():
		var route: Dictionary = fx.routes[side]
		_require(route["origin"] == game._point(1, 0.0, side) and route["path"][-1] == game._point(1, fx.ROUTE_END, side),
			"Campaign trace ignored the mission's custom road.")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	if failures == 0:
		print("Wave launch FX PASSED: manual/automatic combat, both orientations, expiry, reduced motion and custom campaign lanes")
	quit(0 if failures == 0 else 1)
