extends SceneTree
## Owns elf mechanics and the actual mobile puzzle/choice flow, not mocked wins.
const Game = preload("res://scripts/game.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Prefs = preload("res://scripts/mobile_settings.gd")
const Maps = preload("res://scripts/campaign_maps.gd")
const IDS := ["elf_vigil", "elf_drowned_village", "elf_birdless_wood", "elf_dead_wedding", "elf_noon", "elf_white_grove", "elf_eternity"]
var path := "user://qa-elf-" + Crypto.new().generate_random_bytes(6).hex_encode() + ".cfg"
var failures := PackedStringArray()

func require(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func fixture(id: String, choices: Dictionary = {}):
	var i: int = Story.index_for_id(id)
	var data: Dictionary = Story.MISSIONS[i]
	var game = Game.new()
	game.account = Profile.new(path)
	game.account_match_id = "qa-elf-fixture"
	game.presentation.wave_summary_auto = false
	game.campaign_index = i
	game.campaign_state = Runtime.new(i, data, choices)
	game.selected_race = 2
	game.bot_race = int(data["enemy"])
	game.gold = [int(data["gold"]), 950]
	game.phase = "PREP"
	game.campaign_state.prepare(game)
	return game

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_registry()
	_vigil_and_tide()
	_riddles()
	_wedding()
	_noon()
	_roots_and_endings()
	await _menu_and_voice()
	await create_timer(0.20).timeout
	for profile in ["", "-copy", "-give_years", "-keep_ward", "-settings"]:
		for suffix in ["", ".bak", ".pending"]:
			DirAccess.remove_absolute(path + profile + suffix)
	if failures.is_empty():
		print("Elf campaign PASSED: seven gated chapters, real vigil, symmetric flood, two deduced runes, noncombat wedding, sunlight, paid carriers, both persistent consequences, PL/EN phone menu and voices")
	quit(0 if failures.is_empty() else 1)

func _registry() -> void:
	var account = Profile.new(path)
	var names: Array = Story.indices_for_race(2)
	require(names.size() == IDS.size() and not Story.unlocked(account, names[0]), "A low-level profile enters the White Grove")
	account.total_xp = Profile.xp_for_level(5) - 1
	require(not Story.unlocked(account, names[0]), "The elves unlock prematurely")
	account.total_xp = Profile.xp_for_level(5)
	for n in names.size():
		var i: int = names[n]
		require(i == Story.index_for_id(IDS[n]) and Story.chapter_number(i) == n + 1 and Story.MISSIONS[i]["requires"] == (IDS[n - 1] if n > 0 else ""), "Elf chapter order or prerequisite changed")
		require(Story.unlocked(account, i) and (n == 6 or not Story.unlocked(account, names[n + 1])), "Can skip a chapter")
		require(Story.next_chapter_index(i) == (-1 if n == 6 else names[n + 1]), "Next chapter crosses books")
		require(Maps.texture(i) != null, "Elf chapter has missing artwork")
		for road in 3:
			for step in range(11):
				var t: float = step / 10.0
				var p: Vector2 = Maps.point(i, road, t, 0)
				require(p.is_equal_approx(Maps.point(i, road, 1.0 - t, 1)), "Actor feet do not follow the same road")
				if road < 2: require(p.y < Maps.point(i, road + 1, t, 0).y, "Roads overlap")
		account.campaign_completed.append(IDS[n])

func _vigil_and_tide() -> void:
	var game = fixture("elf_vigil")
	require(game.purchase_guard(0, 0) and game.purchase_guard(1, 1) and game.purchase_trap(0, 1, 2), "Vigil fixture cannot place normal defences")
	game.campaign_state.settle(game)
	require(game.campaign_state.elf.flames == 0, "A wrong road, enemy guard or turret can tend a sacred flame")
	game.purchase_guard(0, 1)
	game.campaign_state.settle(game)
	require(game.campaign_state.elf.flames == 1, "A living guard on the marked site does not keep its flame")
	game.wave = 2
	game.campaign_state.settle(game)
	require(game.campaign_state.elf.flames == 2 and not game.campaign_state.victory(999, 2) and game.campaign_state.victory(0, 3), "Early victory skips the final vigil")
	game.free()
	game = fixture("elf_drowned_village")
	var routes := [2, 1, 0, 1]
	for wave in range(1, 5):
		game.wave = wave
		for road in 3:
			require(is_equal_approx(game._campaign_speed_factor(road), 0.62 if road == routes[wave - 1] else 1.0), "Flood lane or slow factor differs from public briefing")
	game.wave = 1
	game.phase = "ATTACK"
	for side in 2: game._spawn(side, 2, 0, 0.02)
	game._simulate(0.05)
	for unit in game.units:
		require(is_equal_approx(float(unit["position"]) - 0.02, float(unit["speed"]) * 0.62 * 0.05), "Flood is only painted or applies to just one army")
	game.free()

func _riddles() -> void:
	var game = fixture("elf_birdless_wood")
	var trial = game.campaign_state.elf
	for puzzle in 2:
		var answers: Array = []
		for road in 3:
			if trial.rune_accepted(road, puzzle): answers.append(road + 1)
		require(answers == ([3] if puzzle == 0 else [1]), "Plaque clues have no unique deducible solution")
	# Buy a wrong saboteur before a correct one. Even if both arrive, the rite
	# evaluates only the first messenger; gold or other scouts are not answers.
	game.purchase_unit(0, 0, 2)
	game.purchase_unit(0, 2, 2)
	game.phase = "ATTACK"
	game.launch_wave()
	for unit in game.units: unit["position"] = 0.59
	game._simulate(0.05)
	require(trial.attempt == trial.RuneResult.WRONG_ROAD, "A later saboteur overrides a wrong answer or the riddle does not read the road")
	game._end_wave()
	require(trial.runes_solved == 0 and not game.campaign_state.victory(9000, 2), "Bad guess or stolen gold opens the ritual")
	game.purchase_unit(0, 2, 2)
	game.phase = "ATTACK"
	game.launch_wave()
	for unit in game.units: unit["position"] = 0.55
	game._simulate(0.01)
	require(trial.attempt == trial.RuneResult.UNTESTED, "The stone accepts a messenger who has not reached it")
	for unit in game.units:
		if bool(unit.get("elf_ritual_messenger", false)): unit["position"] = 0.56
	game._simulate(0.01)
	game._end_wave()
	require(trial.runes_solved == 1 and not game.campaign_state.victory(0, 2), "First solved circle resets or completes both")
	game.purchase_unit(0, 0, 2)
	game.phase = "ATTACK"
	game.launch_wave()
	for unit in game.units:
		if bool(unit.get("elf_ritual_messenger", false)): unit["position"] = 0.56
	game._simulate(0.01)
	game._end_wave()
	require(game.campaign_won and trial.runes_solved == 2, "Two actual correct arrivals do not win")
	game.free()

func _wedding() -> void:
	for decoys in range(3):
		var game = fixture("elf_dead_wedding")
		for side in 2:
			require(not game.purchase_unit(side, 1, 2) and not game.purchase_guard(side, 1) and not game.purchase_trap(side, 1, 0), "Ordinary attacks can violate the middle-road truce")
		if decoys >= 1:
			game.purchase_unit(0, 0, 2)
			game.purchase_unit(0, 0, 0)
		if decoys >= 2: game.purchase_unit(0, 2, 0)
		game.phase = "ATTACK"
		game.launch_wave()
		require(game.traps[1].size() == 3 - decoys and game.campaign_state.elf.decoys == decoys, "Flank decoys do not weaken the actual central ambush")
		for unit in game.units:
			if int(unit["lane"]) == 1: require(bool(unit.get("campaign_refugee", false)), "A non-escort actor marched down the truce road")
		for _step in 1200:
			game._simulate(0.05)
			if game.units.is_empty() or game.campaign_state.lost + game.campaign_state.rescued > 0: break
		if decoys == 0: require(game.campaign_state.lost == 1 and game.campaign_state.rescued == 0, "An idle free wave carries the bride")
		if decoys == 2: require(game.campaign_state.rescued == 1, "Two tactical decoys fail a live crossing")
		game.campaign_state.settle(game)
		require(game.traps[1].is_empty(), "Last wave's traps leak into the next promised lull")
		game.free()

func _noon() -> void:
	var game = fixture("elf_noon")
	var sun = game.campaign_state.elf
	var speeds := [0.020, 0.014, 0.032]
	var sacks := [90, 125, 62]
	for phase in range(3):
		game.wave = phase + 1
		game.phase = "ATTACK"
		game.launch_wave()
		var boss: Dictionary = game.units.back()
		require(boss["lane"] == phase and is_equal_approx(boss["speed"], speeds[phase]) and boss["capacity"] == sacks[phase], "Sun's phase changes colour only")
		var attackers: Array[Dictionary] = []
		for lane in 3:
			game._spawn(0, lane, 1, 0.55)
			attackers.append(game.units.back())
		sun.tick(game, 1.0, false)
		for lane in 3:
			require(is_equal_approx(attackers[lane]["max_health"] - attackers[lane]["health"], 3.0 if phase == 1 and lane == 1 else 0.0), "Solar warning does not match the damage boundary")
		if phase == 1:
			boss["health"] = 222.0
			game.campaign_state.settle(game)
	require(game.units.back().has("health"), "Sun fixture failed")
	var carried_hp: float = 0.0
	for unit in game.units:
		if unit.get("campaign_boss", false): carried_hp = unit["health"]
	require(is_equal_approx(carried_hp, 222.0), "Next phase heals the Noonwraith")
	game.free()

func _roots_and_endings() -> void:
	for choice in ["", "carry_name", "leave_name"]:
		var game = fixture("elf_white_grove", {"elf_wedding": choice})
		require(game.guard_count(1) == (1 if choice == "leave_name" else 2), "Leaving a blank page fails to dislodge the guardian on lane 2")
		game.purchase_unit(0, 0, 1)
		game.phase = "ATTACK"
		game.launch_wave()
		var speed_ok := false
		for u in game.units:
			if int(u["side"]) == 0 and int(u["kind"]) == 1:
				speed_ok = is_equal_approx(u["speed"], float(game.raider_stats(1, 2, false, 0)["speed"]) * (1.20 if choice == "carry_name" else 1.0))
		require(speed_ok, "Named route does not make the paid carrier travel faster")
		game.units.clear()
		for role in [0, -1, 1, 1]:
			game._spawn(0, 0, role, 0.0001)
			var u: Dictionary = game.units.back()
			u["returning"] = true
			u["carried"] = 60
			game._simulate(0.05)
		require(game.campaign_delivered == 240 and game.campaign_state.elf.roots_delivered == 120 and game.campaign_state.victory(0, 1), "Free scouts or fast recruits count as released memories")
		game.free()
	for choice in ["give_years", "keep_ward"]:
		var game = fixture("elf_eternity", {"dwarf_refugees": "open"})
		require(game.campaign_state.boss_health == 335 and game.guard_count(0) == 0, "Old dwarf choices leak into the elven Root Warden")
		game.account = Profile.new(path + "-" + choice)
		game.account_finished_waves = 3
		game.account_battle_seconds = 60.0
		game._finish_campaign(true)
		require(game.campaign_choice_pending and not game.account.campaign_completed.has("elf_eternity"), "Ending can save before the player consents")
		game._choose_campaign_ending(choice)
		var xp: int = game.account.total_xp
		var other: String = "keep_ward" if choice == "give_years" else "give_years"
		game.account.claim_campaign("elf_eternity", 3, 60.0, 1, "elf_eternity", other)
		var loaded = Profile.new(path + "-" + choice)
		require(loaded.campaign_choices.get("elf_eternity") == choice and loaded.total_xp == xp, "Canonical elf decision did not survive replay or restart")
		game.free()
		game = fixture("elf_vigil", loaded.campaign_choices)
		require(game.gold[0] == (1770 if choice == "give_years" else 1650) and game.guard_count(0) == (1 if choice == "keep_ward" else 0), "Final choice is cosmetic, replay does not inherit it")
		game.free()

func _menu_and_voice() -> void:
	for lang in ["pl", "en"]:
		root.size = Vector2i(720, 1280)
		var game = load("res://main.tscn").instantiate()
		game.presentation = Prefs.new(path + "-settings")
		game.presentation.language = lang
		game.presentation.campaign_voices = true
		game.account = Profile.new(path + "-copy")
		root.add_child(game)
		for child in game.get_children():
			if child is Timer: child.stop()
		await process_frame
		game._open_campaign()
		var browser = game.campaign_overlay.find_child("CampaignBrowser", true, false)
		game.account.total_xp = 0
		browser.show_stories()
		require(browser.find_child("ChooseCampaign2", true, false).disabled, "Elf book is not gated by player level")
		game.account.total_xp = Profile.xp_for_level(5)
		game.account.campaign_completed = PackedStringArray(["elf_vigil", "elf_drowned_village"])
		browser.show_stories()
		var cover: Button = browser.find_child("ChooseCampaign2", true, false)
		require(not cover.disabled, "Live Elf cover cannot select the unlocked book")
		cover.pressed.emit()
		var riddle: int = Story.index_for_id("elf_birdless_wood")
		require(browser.chapter == riddle and browser.find_children("SelectChapter*", "Button", true, false).size() == 7, "Continue or chapter chooser goes to the wrong trial")
		browser.find_child("CampaignMission%d" % riddle, true, false).pressed.emit()
		var panel = game.campaign_overlay
		require(panel.dialogue_voice.stream is AudioStreamMP3 and panel.dialogue_voice.stream.get_length() > 0.0, "Missing first voiced elven scene in " + lang)
		panel.skip_dialogue.pressed.emit()
		require(panel.text_label.text.contains(Story.localized(Story.MISSIONS[riddle]["briefing"])), "Skip hides the only riddle instructions")
		panel.advance.pressed.emit()
		require(game.campaign_index == riddle and game.phase == "PREP" and game.selected_race == 2, "Actual book button does not enter elf preparation")
		for dims in [Vector2i(540, 960), Vector2i(1280, 720)]:
			root.size = dims
			game.size = Vector2(dims)
			for _frame in 5: await process_frame
			var objective: Label = game.battle_shell.campaign_objective
			require(objective.visible and objective.text.contains("1: nie na 3" if lang == "pl" else "1: not on 3") and objective.get_global_rect().end.y <= game.battlefield_frame.get_global_rect().position.y + 1, "Live riddle clues are absent or overlap the map when rotated")
		game.queue_free()
		await process_frame
