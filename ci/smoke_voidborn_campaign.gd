extends SceneTree
## Tests gameplay, persistence and the same campaign buttons Android players use.
const Game = preload("res://scripts/game.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Maps = preload("res://scripts/campaign_maps.gd")
const Prefs = preload("res://scripts/mobile_settings.gd")
const IDS := ["void_bowl", "void_ferry", "void_three_witnesses", "void_thresholds", "void_borrowed_minute", "void_old_uniform", "void_last_shore"]
var path := "user://qa-void-" + Crypto.new().generate_random_bytes(6).hex_encode() + ".cfg"
var failures := PackedStringArray()

func require(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func fixture(id: String, choices: Dictionary = {}):
	var i: int = Story.index_for_id(id)
	var mission: Dictionary = Story.MISSIONS[i]
	var game = Game.new()
	game.account = Profile.new(path)
	game.account_match_id = "qa-void-fixture"
	game.campaign_index = i
	game.campaign_state = Runtime.new(i, mission, choices)
	game.selected_race = int(mission["race"])
	game.bot_race = int(mission["enemy"])
	game.phase = "PREP"
	game.gold = [int(mission["gold"]), 950]
	game.campaign_state.prepare(game)
	return game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	_registry_and_routes()
	_witnesses()
	_rewind()
	_costs_and_cross_campaign()
	_disappearing_roads()
	_ending_and_replay()
	await _menu_and_voice()
	# Let the audio mixer release the last stopped MP3 before ending the SceneTree.
	await create_timer(0.20).timeout
	for suffix in ["", ".bak", ".pending", "-settings", "-choice", "-choice.bak", "-choice.pending"]:
		DirAccess.remove_absolute(path + suffix)
	if failures.is_empty():
		print("Voidborn campaign PASSED: 7 gated chapters; both languages and recorded voices; real escrow, courier seals, wounds, rewind and shrinking roads; both cross-book choices, both ending legacies, Android menu to battle.")
	quit(0 if failures.is_empty() else 1)

func _registry_and_routes() -> void:
	var all_chapters := Story.indices_for_race(3)
	var account = Profile.new(path)
	require(all_chapters.size() == IDS.size() and not Story.unlocked(account, all_chapters[0]), "A fresh account bypasses the Voidborn unlock")
	# Older saves with two books completed do not involuntarily transfer their story progress.
	account.total_xp = Profile.xp_for_level(10) - 1
	require(not Story.unlocked(account, all_chapters[0]), "Voidborn book is available a level too early")
	account.total_xp = Profile.xp_for_level(10)
	for n in IDS.size():
		var i: int = Story.index_for_id(IDS[n])
		require(i == all_chapters[n] and Story.chapter_number(i) == n + 1 and Story.MISSIONS[i]["requires"] == (IDS[n - 1] if n > 0 else ""), "A gate is missing, renumbered, or out of sequence")
		require(Story.unlocked(account, i) and (n == 6 or not Story.unlocked(account, all_chapters[n + 1])), "Gate prerequisite can be bypassed")
		require(Story.next_chapter_index(i) == (-1 if n == 6 else all_chapters[n + 1]), "Continue leads to a different book")
		require(Maps.texture(i) != null, "Missing illustrated board for " + IDS[n])
		for step in range(11):
			var t: float = step / 10.0
			for road in 3:
				var p: Vector2 = Maps.point(i, road, t, 0)
				require(p.is_equal_approx(Maps.point(i, road, 1.0 - t, 1)), "Off-road or one-sided map")
				if road < 2: require(p.y < Maps.point(i, road + 1, t, 0).y, "Voidborn roads cross")
		account.campaign_completed.append(IDS[n])

func _homecoming(game, side: int, road: int, kind: int, cargo: int) -> void:
	game._spawn(side, road, kind, 0.0001)
	var unit: Dictionary = game.units.back()
	unit["returning"] = true
	unit["carried"] = cargo
	game._simulate(0.05)

func _witnesses() -> void:
	var game = fixture("void_three_witnesses")
	var gold: int = game.gold[0]
	require(not game.activate_ability(0) and game.gold[0] == gold, "Gate of Voice permits or charges for a silenced ability")
	game.phase = "ATTACK"
	_homecoming(game, 0, 0, -1, 25)
	_homecoming(game, 1, 1, 2, 25)
	_homecoming(game, 0, 2, 1, 0)
	require(game.campaign_state.witness_count() == 0, "Empty, enemy or free returns forge witnesses")
	_homecoming(game, 0, 1, 1, 20)
	_homecoming(game, 0, 1, 0, 25)
	_homecoming(game, 0, 0, 2, 5)
	require(game.campaign_state.witness_count() == 2 and game.campaign_state.needs_witness(2) and not game.campaign_state.victory(999, 4), "Duplicate returns or total loot are mistaken for three independent witnesses")
	_homecoming(game, 0, 2, 1, 15)
	require(game.campaign_state.witness_count() == 3 and game.campaign_state.victory(0, 1) and "3/3" in game._campaign_hud(), "Third paid courier does not complete the objective")
	game.free()

func _rewind() -> void:
	var game = fixture("void_borrowed_minute")
	game.phase = "ATTACK"
	game.launch_wave()
	var first: Dictionary = game.units[0]
	var second: Dictionary = game.units[1]
	var enemy: Dictionary = game.units.back()
	var start: float = first["position"]
	var enemy_start: float = enemy["position"]
	first["position"] = 0.55
	first["health"] = 9.0
	enemy["position"] = 0.46
	second["position"] = 0.42
	second["returning"] = true
	second["carried"] = 33
	var before: int = game.units.size()
	game.campaign_state.tick(game, 7.99)
	require(is_equal_approx(first["position"], 0.55) and not game.campaign_state.clock_rewound, "Clock rewinds before eight seconds")
	game.campaign_state.tick(game, 0.02)
	require(game.campaign_state.clock_rewound and is_equal_approx(first["position"], start) and is_equal_approx(enemy["position"], enemy_start), "Clock does not rewind both outbound armies")
	require(first["health"] == 9.0 and game.units.size() == before and is_equal_approx(second["position"], 0.42) and second["carried"] == 33, "Rewind restores wounds, invents soldiers or steals cargo")
	first["position"] = 0.72
	game.campaign_state.tick(game, 9.0)
	require(is_equal_approx(first["position"], 0.72), "Clock rewinds more than once")
	game.free()

func _costs_and_cross_campaign() -> void:
	var game = fixture("void_bowl")
	require(game.gold[0] == 1320, "Gate of Wealth failed to levy the stated 180 coins")
	game.free()
	game = fixture("void_ferry")
	game.phase = "ATTACK"
	game.launch_wave()
	require(is_equal_approx(game.units[0]["max_health"], float(game.raider_stats(-1, 3, false, 0)["health"]) * 0.88) and game.units.back()["max_health"] == 110.0, "Gate of Flesh wounded the wrong unit or ignored the price")
	game.free()
	game = fixture("void_thresholds")
	require(game.gold[1] == 160 and game.purchase_trap(0, 0, 1), "Finite treasury or snare purchase unavailable")
	require(game.traps[0][0]["charges"] == game.TRAP_CHARGES[1] + 1, "Gate of Memories did not change the stated trap property")
	game.purchase_unit(0, 0, 1)
	game.phase = "ATTACK"
	game.launch_wave()
	var cut := false
	for u in game.units:
		if int(u["side"]) == 0 and int(u["kind"]) == 1: cut = int(u["capacity"]) == int(float(game.raider_stats(1, 3, false, 0)["capacity"]) * 0.75)
	require(cut, "Carrier retains its ordinary sack size")
	game.free()
	for value in ["", "rikk_pays", "break_ledger"]:
		game = fixture("void_old_uniform", {"goblin_last_thread": value})
		require(game.guard_count(0) == (1 if value == "rikk_pays" else 0) and game.gold[1] == (830 if value == "break_ledger" else 950), "Goblin legacy not applied to the old company, or assumed without a save")
		require(game.bot_race == 3 and not game.purchase_guard(0, 0) and game.purchase_guard(0, 1), "Former army or its single lane is cosmetic")
		game.free()

func _disappearing_roads() -> void:
	for choice in ["doors", "names", ""]:
		var game = fixture("void_last_shore", {"void_keepsake": choice})
		require(game.guard_count(0) == (2 if choice == "doors" else 0) and game.campaign_state.boss_health == (240 if choice == "names" else 340), "Gate IV decision has no distinct physical consequence")
		game.purchase_trap(0, 0, 1)
		game.purchase_trap(1, 0, 1)
		game.purchase_guard(0, 0)
		game.purchase_guard(1, 0)
		for n in range(1, 6):
			game.wave = n
			game.campaign_state.close_lost_roads(game)
			var first := mini(n - 1, 2)
			for guard in game.guards: require(int(guard["lane"]) >= first, "A sentry stays behind on a submerged road")
			for side in 2:
				for trap in game.traps[side]: require(int(trap["lane"]) >= first, "A trap floats on a submerged road")
			require(game.campaign_state.boss_lane(n) == first, "Collector enters a road that no longer exists")
			for road in 3:
				require(game._campaign_lane_open(road) == (road >= first), "Wrong road disappears")
				if road < first:
					var was: int = game.gold[0]
					require(not game.purchase_unit(0, road, 0) and not game.purchase_trap(0, road, 1) and not game.purchase_guard(0, road) and game.gold[0] == was, "Player loses coins or can deploy on a vanished road")
			game.phase = "ATTACK"
			game.launch_wave()
			for unit in game.units: require(int(unit["lane"]) >= first, "A unit spawns on a vanished road")
			require(game.campaign_state.victory(95,n) == false, "Skipping the Collector falsely wins the ending")
			game.phase = "PREP"
		game.free()

func _ending_and_replay() -> void:
	var game = fixture("void_last_shore", {"void_keepsake": "doors"})
	game.account = Profile.new(path + "-choice")
	game.account_finished_waves = 3
	game.account_battle_seconds = 60.0
	game._finish_campaign(true)
	require(game.campaign_choice_pending and not game.account.campaign_completed.has("void_last_shore"), "Victory commits before deciding who crosses")
	game._choose_campaign_ending("invalid")
	require(game.campaign_choice_pending, "Invalid final answer ends the book")
	game._choose_campaign_ending("keep_listening")
	var old_xp: int = game.account.total_xp
	game.account.claim_campaign("void_last_shore", 3, 60.0, 1, "void_last_witness", "bring_witness")
	var restored = Profile.new(path + "-choice")
	require(restored.campaign_choices.get("void_last_witness", "") == "keep_listening" and restored.total_xp == old_xp, "Replay overwrites the ending or grants repeat XP")
	game.free()
	for value in ["keep_listening", "bring_witness", ""]:
		game = fixture("void_ferry", {"void_last_witness": value})
		game.phase = "ATTACK"
		game.launch_wave()
		var family: Dictionary = game.units.back()
		require(family["campaign_refugee"] and family["stunned"] == (6.0 if value == "keep_listening" else 10.0) and family["max_health"] == (135.0 if value == "bring_witness" else 110.0), "Final choice is only a line of prose; crossing did not remember")
		game.free()

func _menu_and_voice() -> void:
	for lang in ["pl", "en"]:
		root.size = Vector2i(720, 1280)
		var game = load("res://main.tscn").instantiate()
		game.account = Profile.new(path)
		game.presentation = Prefs.new(path + "-settings")
		game.presentation.language = lang
		game.presentation.campaign_voices = true
		root.add_child(game)
		for child in game.get_children():
			if child is Timer: child.stop()
		game._open_campaign()
		var browser = game.campaign_overlay.find_child("CampaignBrowser", true, false)
		game.account.total_xp = 0
		browser.show_stories()
		require(browser.find_child("ChooseCampaign3", true, false).disabled, "Low-level player can start the Voidborn book from the menu")
		game.account.total_xp = Profile.xp_for_level(10)
		browser.show_stories()
		var choose: Button = browser.find_child("ChooseCampaign3", true, false)
		require(not choose.disabled, "Voidborn cover stays locked at level ten")
		choose.pressed.emit()
		require(browser.find_children("SelectChapter*", "Button", true, false).size() == 7, "Seven gates not selectable on the real campaign screen")
		var first: int = Story.index_for_id("void_bowl")
		browser.select_chapter(first + 1)
		require(browser.find_child("CampaignMission%d" % (first + 1), true, false).disabled, "Menu allows skipping the first chapter")
		browser.select_chapter(first)
		browser.find_child("CampaignMission%d" % first, true, false).pressed.emit()
		await process_frame
		var panel = game.campaign_overlay
		require(game.phase == "PREP" and game.selected_race == 3 and game.campaign_index == first and game.gold[0] == 1320 and game.campaign_map_art, "Actual menu launches the wrong army, painting or gold")
		require(panel.dialogue_voice.stream is AudioStreamMP3 and panel.dialogue_voice.stream.get_length() > 0.0, "Voidborn recap missing a playable " + lang + " recording")
		panel.skip_dialogue.pressed.emit()
		require(panel.page == panel.pages_text.size() - 1 and panel.text_label.text.contains(Story.localized(Story.MISSIONS[first]["briefing"])), "Skip hides the playing rules")
		panel.advance.pressed.emit()
		require(game.campaign_overlay == null and game.phase == "PREP" and game.purchase_unit(0, 1, 0), "Voidborn player cannot leave the intro and hire a raider")
		game.queue_free()
		await process_frame
