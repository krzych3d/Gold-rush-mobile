extends SceneTree
## The actual mobile wardrobe exposes an equal, usable roster per faction.
const Skins = preload("res://scripts/unit_skins.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Profile = preload("res://scripts/account_progress.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func require(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _settle() -> void:
	for _index in 8:
		await process_frame

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.size = Vector2i(540, 960)
	root.add_child(game)
	for child in game.get_children():
		if child is Timer:
			child.stop()
	game.main_menu_overlay.find_child("OpenMore", true, false).pressed.emit()
	await _settle()
	var wardrobe_button: Button = game.main_menu_overlay.find_child("OpenWardrobe", true, false)
	require(wardrobe_button != null and wardrobe_button.is_visible_in_tree(), "The More menu does not expose the wardrobe")
	if wardrobe_button == null:
		quit(1)
		return
	wardrobe_button.pressed.emit()
	await _settle()
	var menu = game.find_child("WardrobeScreen", true, false)
	if menu == null:
		menu = game.wardrobe_overlay
	require(menu != null, "Could not open the real Book of Costumes")
	if menu == null:
		quit(1)
		return

	var locked_profile = Profile.new("user://unused-parity-test-one.cfg")
	var progressed_profile = Profile.new("user://unused-parity-test-two.cfg")
	progressed_profile.total_xp = Profile.xp_for_level(10)
	var mission_ids: Array = Story.MISSIONS.map(func(mission): return mission["id"])
	for race in 4:
		var options := Skins.for_race(race)
		require(options.size() == 6, "Wardrobe parity broken for race %d" % race)
		var rewarded: Array = options.filter(func(option): return option.has("mission"))
		var paid: Array = options.filter(func(option): return int(option.get("price", 0)) > 0)
		require(rewarded.size() == 1 and paid.size() == 4, "Expected one book reward and four paid outfits per race")
		var prices: Array = paid.map(func(option): return int(option["price"]))
		require(prices == [100, 120, 140, 160], "Expected the same ascending price tiers in every faction")
		require(options[0]["id"] == "classic" and options[-1].has("mission") and not options[-1].has("price"),
			"Base style or campaign reward is not separated from shop prices")
		if rewarded.size() == 1:
			var chapters: Array = Story.indices_for_race(race)
			require(not chapters.is_empty() and Story.MISSIONS[chapters.back()]["id"] == rewarded[0]["mission"], "Reward must come from the race's last chapter")
		var button = menu.find_child("SkinRace%d" % race, true, false)
		require(button != null, "Faction switch missing")
		if button == null:
			continue
		button.pressed.emit()
		await _settle()
		var choices = menu.find_child("CostumeChoices", true, false)
		require(choices != null and choices.get_child_count() == 6, "Mobile wardrobe must show six options per race")
		for option in options:
			var id: String = option["id"]
			require(Skins.valid_for(id, race), "Wardrobe accidentally shows an ineligible skin: " + id)
			require(menu.find_child("Skin_" + id, true, false) != null, "Skin missing from real mobile wardrobe: " + id)
			var mission: String = option.get("mission", "")
			if not mission.is_empty():
				require(mission in mission_ids, "Skin reward references an unknown chapter: " + id)
				require(not Skins.available(id, race, progressed_profile), "Unplayed chapter grants a wardrobe reward: " + id)
				progressed_profile.campaign_completed.append(mission)
				require(Skins.available(id, race, progressed_profile), "Completed chapter fails to grant a wardrobe reward: " + id)
				progressed_profile.campaign_completed.remove_at(progressed_profile.campaign_completed.size() - 1)
			if race >= 2:
				require(not Skins.available(id, race, locked_profile), "Cosmetic unlock bypasses the race gate: " + id)
	for retained_id in ["black_sun", "forgotten"]:
		require(Skins.valid_for(retained_id, 3), "Original Voidborn cosmetic ID no longer works")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	if failures == 0:
		print("Wardrobe parity PASSED: six per faction, live mobile controls, existing IDs and campaign unlocks")
	quit(0 if failures == 0 else 1)
