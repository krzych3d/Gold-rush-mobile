extends SceneTree
## Six live campaign entries. Rather than setting note flags, drive the
## production attack, deployment, settlement and courier paths that earn them.
const Dispatch = preload("res://scripts/campaign_field_dispatch.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Account = preload("res://scripts/account_progress.gd")
const ElfTrial = preload("res://scripts/elf_trial.gd")
const GameScene = preload("res://main.tscn")
var failed := false
var paths := PackedStringArray()
var stamp := Crypto.new().generate_random_bytes(5).hex_encode()

func _initialize() -> void: call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _frames(count: int = 4) -> void:
	for _n in count: await process_frame

func _fixture(id: String, locale: String):
	var path := "user://qa-field-dispatch-%s-%s.cfg" % [stamp, id]
	paths.append(path)
	var game = GameScene.instantiate()
	game.account = Account.new(path)
	game.account.total_xp = Account.xp_for_level(10)
	var mission := Story.index_for_id(id)
	for data in Story.MISSIONS:
		if data["id"] != id:
			game.account.campaign_completed.append(data["id"])
	game.presentation.music_enabled = false
	game.presentation.campaign_voices = false
	game.presentation.wave_summary_auto = false
	game.presentation.language = locale
	root.add_child(game)
	for node in game.get_children():
		if node is Timer: node.stop()
	game._start_campaign(mission)
	await _frames()
	require(game.campaign_index == mission and is_instance_valid(game.campaign_overlay), id + ": real campaign did not open")
	if not is_instance_valid(game.campaign_overlay): return game
	var banner := _panel(game)
	require(banner != null and not banner.visible, id + ": dispatch appears over prologue")
	var intro = game.campaign_overlay
	for _page in 40:
		if not is_instance_valid(game.campaign_overlay): break
		intro.advance.pressed.emit()
	await _frames()
	require(game.campaign_overlay == null and game.phase == "PREP" and banner != null and not banner.visible, id + ": battle entry or idle silence broken")
	return game

func _panel(game) -> Control:
	return game.battle_shell.get_node_or_null("CampaignFieldDispatch") as Control

func _verify(game, id: String, event: String, locale: String) -> void:
	await _frames()
	var panel := _panel(game)
	require(panel != null and panel.visible, id + ": no field dispatch for " + event)
	if panel == null or not panel.visible: return
	var expected: Array = Dispatch.CHAPTERS[id][event]
	require(panel.find_child("DispatchSpeaker", true, false).text.ends_with(expected[0]), id + ": wrong in-world speaker")
	require(panel.find_child("DispatchLine", true, false).text == expected[1 if locale == "pl" else 2], id + ": missing translated outcome")
	var gold: Array = game.gold.duplicate()
	var remaining: float = game.remaining
	var wave: int = game.wave
	var xp: int = game.account.total_xp
	panel._process(0.025)
	require(game.gold == gold and game.wave == wave and game.remaining == remaining and game.account.total_xp == xp,
		id + ": dispatch touched campaign rules, timing or progression")

func _bounded_layout(game) -> void:
	var panel := _panel(game)
	if panel == null: return
	for dims in [Vector2i(540, 960), Vector2i(1280, 720)]:
		root.size = dims
		game.size = Vector2(dims)
		await _frames()
		var rect := panel.get_global_rect()
		require(panel.visible and game.battle_shell.get_global_rect().encloses(rect), "Dispatch is clipped after a live rotation")
		require(not rect.intersects(game.battle_shell.header.get_global_rect()) and not rect.intersects(game.battle_shell.dock.get_global_rect()),
			"Dispatch competes with the main objective, global HUD or combat controls")
		require(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and panel.find_child("DispatchLine", true, false).mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"Dispatch can swallow a map tap")

func _fresh_wave(game) -> void:
	game._end_wave()
	await _frames()
	if is_instance_valid(game.campaign_overlay):
		require(not _panel(game).visible, "A field dispatch competes with an active dialogue")
		game._close_campaign_overlay()
	await _frames()

func _dwarf() -> void:
	var g = await _fixture("dwarf_bells", "pl")
	g._begin_attack()
	await _frames()
	require(not _panel(g).visible, "Dwarf reinforcements are announced before they arrive")
	await _fresh_wave(g)
	g._begin_attack()
	await _verify(g, "dwarf_bells", "watch", "pl")
	await _bounded_layout(g)
	var panel := _panel(g)
	panel._process(Dispatch.HOLD_SECONDS)
	panel._process(0.05)
	require(not panel.visible and panel._seen.size() == 1, "The same reinforcement dispatch repeats indefinitely")
	await _release(g)

func _carry_from_vault(g) -> void:
	var lane: int = g.campaign_state.artifact_lane(g.wave)
	require(g.purchase_unit(0, lane, 1), "Could not recruit a paid heist carrier")
	g._begin_attack()
	for unit in g.units:
		if unit["side"] == 0 and unit["kind"] == 1 and unit["lane"] == lane:
			unit["position"] = 0.999
			break
	g._simulate(0.05)
	require(g.campaign_state.artifact_state == "carried", "Field dispatch did not receive a genuine vault extraction")

func _goblin() -> void:
	var g = await _fixture("goblin_contract", "en")
	_carry_from_vault(g)
	await _verify(g, "goblin_contract", "carried", "en")
	await _release(g)

func _elf() -> void:
	var g = await _fixture("elf_vigil", "pl")
	require(g.purchase_guard(0, g.campaign_state.elf.vigil_lane(1)), "Could not place the vigil guard")
	g._begin_attack()
	await _fresh_wave(g)
	require(g.campaign_state.elf.flames == 1, "Guard settlement didn't retain a flame")
	await _verify(g, "elf_vigil", "flame", "pl")
	await _release(g)

	var puzzle = await _fixture("elf_birdless_wood", "en")
	var wrong: int = -1
	for road in 3:
		if not puzzle.campaign_state.elf.rune_accepted(road, 0):
			wrong = road
			break
	require(puzzle.purchase_unit(0, wrong, 2), "Could not hire the rune messenger")
	puzzle._begin_attack()
	for unit in puzzle.units:
		if unit.get("elf_ritual_messenger", false):
			unit["position"] = ElfTrial.RUNE_POSITION
			break
	puzzle._simulate(0.05)
	require(puzzle.campaign_state.elf.attempt == ElfTrial.RuneResult.WRONG_ROAD, "Wrong rune was not actually triggered")
	await _verify(puzzle, "elf_birdless_wood", "rune_wrong", "en")
	require(not _panel(puzzle)._seen.has("rune_open"), "Failed ritual receives a success message")
	await _release(puzzle)

func _void() -> void:
	var g = await _fixture("void_bowl", "en")
	_carry_from_vault(g)
	await _verify(g, "void_bowl", "bowl", "en")
	await _release(g)

func _finale() -> void:
	var g = await _fixture("convergence_table", "pl")
	var path: int = g.campaign_state.convergence.lane_for(1)
	require(g.purchase_unit(0, path, 1), "Could not hire the correct finale carrier")
	g._begin_attack()
	for unit in g.units:
		if unit["side"] == 0 and unit["kind"] == 1 and unit["lane"] == path:
			unit["position"] = 0.0001
			unit["returning"] = true
			unit["carried"] = 1
			break
	g._simulate(0.05)
	require(g.campaign_state.convergence.count() == 1 and g.phase == "ATTACK", "Finale didn't earn exactly one genuine seal")
	await _verify(g, "convergence_table", "seal", "pl")
	await _release(g)

func _release(game) -> void:
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)

func _run() -> void:
	await _dwarf()
	await _goblin()
	await _elf()
	await _void()
	await _finale()
	var tally := [0, 0, 0, 0, 0]
	for id in Dispatch.CHAPTERS:
		var chapter := Story.index_for_id(id)
		require(chapter >= 0, "Dispatch points at a missing chapter: " + id)
		if chapter < 0: continue
		tally[Story.book_for(chapter)] += 1
		for note in Dispatch.CHAPTERS[id].values():
			require(note.size() == 3 and not str(note[0]).is_empty() and note[1] != note[2], id + ": field note isn't bilingual")
	require(tally == [3, 3, 3, 3, 1], "All campaign books need equal coverage plus the convergence finale")
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	await create_timer(0.12).timeout
	if not failed:
		print("Campaign field dispatch PASSED: 13 covered chapters, four live opening books plus ritual/finale, PL/EN, rotation, no modal or balance changes")
	quit(1 if failed else 0)
