extends SceneTree
const GameScene = preload("res://main.tscn")
const Account = preload("res://scripts/account_progress.gd")
const Drain = preload("res://ci/drain_game_audio.gd")
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, why: String) -> void:
	if not ok:
		failed = true
		push_error(why)

func prime(game) -> void:
	game._choose_faction(0)
	game.rng.seed = 515
	game.bot_race = 2
	game.gold = [1600, 1600]
	game.purchase_guard(0, 1)
	game.purchase_trap(1, 0, 1)
	game.purchase_trap(1, 2, 2)
	game.purchase_unit(0, 1, 1)

func fixture(start_quick: bool = true):
	var game = GameScene.instantiate()
	game.account = Account.new("user://qa-speed-" + Crypto.new().generate_random_bytes(5).hex_encode() + ".cfg")
	game.presentation.music_enabled = false
	game.presentation.campaign_voices = false
	game.presentation.wave_summary_auto = false
	root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	await process_frame
	if start_quick: prime(game)
	return game

func state(game) -> Array:
	var actors := []
	for unit in game.units:
		var actor: Dictionary = unit.duplicate(true)
		actor.erase("previous_position") # Drawing interpolates over the whole batch at ×2.
		actors.append(actor)
	return [game.phase, game.wave, game.gold.duplicate(), game.interest_last.duplicate(),
		actors, game.traps.duplicate(true), game.guards.duplicate(true), game.wave_ledger.match_deliveries()]

func tap(button: Button) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func _run() -> void:
	var normal = await fixture()
	var fast = await fixture()
	normal.hide()
	var button := fast.battle_shell.speed_button as Button
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540)]:
		root.size = dimensions
		fast.size = Vector2(dimensions)
		for _frame in 5: await process_frame
		require(button.is_visible_in_tree() and not button.disabled and button.text == "×1",
			"Quick Play speed is not offered before the first attack")
		var before := [button.get_global_rect(), fast.battlefield_frame.get_global_rect(), fast.battle_shell.dock.get_global_rect()]
		await tap(button)
		require(fast.battle_speed == 2 and button.text == "×2", "Real tap did not change speed")
		require(before == [button.get_global_rect(), fast.battlefield_frame.get_global_rect(), fast.battle_shell.dock.get_global_rect()],
			"Speed toggle shifts the board or dock")
		await tap(button)
		require(fast.battle_speed == 1, "Second tap did not restore normal speed")

	fast.toggle_battle_speed()
	var prep: float = fast.remaining
	fast._on_match_clock()
	require(is_equal_approx(prep - float(fast.remaining), fast.SIM_STEP), "Fast combat also shortened preparation")
	normal._on_match_clock()
	normal._begin_attack()
	fast._begin_attack()
	for _step in 80:
		normal._on_match_clock()
		normal._on_match_clock()
		fast._on_match_clock()
		require(state(normal) == state(fast) and is_equal_approx(normal.remaining, fast.remaining),
			"Twice as fast changed real gold, movement, units, traps or wave timing")
	require(is_equal_approx(fast.account_battle_seconds, normal.account_battle_seconds)
		and is_equal_approx(fast.account_compressed_seconds * 2.0, fast.account_battle_seconds),
		"Fast combat changed simulated rewards or counts the extra step as real ad watch eligibility")
	fast.remaining = 0.02
	fast._on_match_clock()
	require(fast.phase == "PREP" and is_equal_approx(fast.remaining, fast.PREP_TIME), "Fast clock consumed part of next prep")
	var campaign_normal = await fixture(false)
	var campaign = await fixture(false)
	campaign_normal.hide()
	fast.hide()
	for g in [campaign_normal, campaign]:
		g.rng.seed = 273
		g._start_campaign(0)
		require(g.campaign_index == 0 and is_instance_valid(g.campaign_overlay) and g.battle_speed == 1,
			"Campaign briefing or normal speed missing")
		var briefing_clock: float = g.remaining
		g.toggle_battle_speed()
		g._on_match_clock()
		require(g.battle_speed == 1 and g.remaining == briefing_clock, "Campaign briefing didn't pause combat/speed")
		g._close_campaign_overlay()
		g.gold = [1600, 1600]
		g.purchase_guard(0, 1)
		g.purchase_trap(1, 0, 1)
		g.purchase_unit(0, 1, 1)
	var story_button := campaign.battle_shell.speed_button as Button
	for dimensions in [Vector2i(540, 960), Vector2i(960, 540)]:
		root.size = dimensions
		campaign.size = Vector2(dimensions)
		for _frame in 5: await process_frame
		require(story_button.is_visible_in_tree() and not story_button.disabled and story_button.text == "×1",
			"Campaign speed is not offered before the first attack")
		var before := [story_button.get_global_rect(), campaign.battlefield_frame.get_global_rect(), campaign.battle_shell.dock.get_global_rect()]
		await tap(story_button)
		require(campaign.battle_speed == 2 and story_button.text == "×2", "Real tap did not change campaign speed")
		require(before == [story_button.get_global_rect(), campaign.battlefield_frame.get_global_rect(), campaign.battle_shell.dock.get_global_rect()],
			"Campaign toggle shifted the board or dock")
		await tap(story_button)
		require(campaign.battle_speed == 1, "Second campaign tap did not restore normal speed")
	campaign.toggle_battle_speed()
	var campaign_prep: float = campaign.remaining
	campaign._on_match_clock()
	campaign_normal._on_match_clock()
	require(is_equal_approx(campaign_prep - float(campaign.remaining), campaign.SIM_STEP),
		"Campaign speed shortened preparation")
	campaign_normal._begin_attack()
	campaign._begin_attack()
	for _step in 80:
		campaign_normal._on_match_clock()
		campaign_normal._on_match_clock()
		campaign._on_match_clock()
		require(state(campaign_normal) == state(campaign) and is_equal_approx(campaign_normal.remaining, campaign.remaining)
			and is_equal_approx(campaign_normal.campaign_state.battle_seconds, campaign.campaign_state.battle_seconds)
			and campaign_normal.campaign_delivered == campaign.campaign_delivered,
			"Campaign goals or deterministic simulation differ at ×2")
	campaign._present_campaign("intro")
	var frozen := state(campaign)
	var frozen_remaining: float = campaign.remaining
	campaign._on_match_clock()
	require(frozen == state(campaign) and is_equal_approx(frozen_remaining, campaign.remaining),
		"Fast combat advanced through a campaign dialogue")
	campaign._close_campaign_overlay()
	campaign.remaining = 0.02
	campaign._on_match_clock()
	require(campaign.phase == "PREP" and is_equal_approx(campaign.remaining, campaign.PREP_TIME),
		"Fast campaign clock consumed the next prep")
	require(is_instance_valid(campaign.campaign_overlay), "Chapter-one interlude skipped")
	await Drain.free_game(self, campaign)
	await Drain.free_game(self, campaign_normal)
	var tutorial = await fixture(false)
	tutorial._start_tutorial(0)
	require(is_instance_valid(tutorial.tutorial_session) and not tutorial.can_change_battle_speed(),
		"Guided tutorial exposed speed")
	await Drain.free_game(self, tutorial)
	await Drain.free_game(self, fast)
	await Drain.free_game(self, normal)
	if not failed:
		print("Battle speed PASSED: real taps, stable portrait and landscape, timekeeping, bit-for-bit paired combat state and campaign dialogue and normal preparation")
	quit(1 if failed else 0)
