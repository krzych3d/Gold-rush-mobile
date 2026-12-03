extends SceneTree
const Game = preload("res://scripts/game.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
const Profile = preload("res://scripts/account_progress.gd")
const TouchScroll = preload("res://scripts/touch_scroll.gd")
var failures: Array[String] = []
var prefix := "user://qa-flow-" + Crypto.new().generate_random_bytes(5).hex_encode()
var taps := 0
func _initialize() -> void: call_deferred("run")
func require(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
func settle() -> void:
	for _frame in 8: await process_frame
func run() -> void:
	var profile = Profile.new(prefix)
	require(profile.remember_campaign("dwarf_bells") and Profile.new(prefix).campaign_last_mission == "dwarf_bells", "Continue chapter hint does not persist")
	require(Story.next_chapter_index(0) == 1 and Story.next_chapter_index(6) == -1 and Story.continue_index(profile) == 0, "Continue crosses a campaign boundary or skips prerequisites")
	var game = load("res://main.tscn").instantiate()
	game.account = profile
	game.presentation.language = "pl"
	root.size = Vector2i(720, 1280)
	root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	game._open_campaign()
	await settle()
	var browser = game.campaign_overlay.find_child("CampaignBrowser", true, false)
	require(browser != null and browser.find_child("ChooseCampaign0", true, false) != null and browser.find_child("ContinueStory", true, false) != null, "Campaign hub has no story choice or continue action")
	browser.find_child("ChooseCampaign0", true, false).pressed.emit()
	await settle()
	require(browser.race == 0 and not browser.find_child("CampaignMission0", true, false).disabled, "Dwarven story does not open its first chapter")
	browser.select_chapter(1)
	await settle()
	require(browser.find_child("CampaignMission1", true, false).disabled, "Chapter preview bypasses its prerequisite")
	for dimensions in [Vector2i(540, 960), Vector2i(720, 1280), Vector2i(1280, 720)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		await settle()
		var actions = browser.find_child("ChapterActions", true, false)
		require(actions.get_global_rect().end.x <= dimensions.x + 1 and actions.get_global_rect().end.y <= dimensions.y + 1, "Pinned chapter actions overflow a phone layout")
	game._navigate_back()
	await settle()
	require(game.campaign_overlay != null and browser.race == -1, "Android Back skips the story-selection level")
	game._navigate_back()
	require(game.campaign_overlay == null and game.main_menu_overlay.visible, "Android Back cannot leave the campaign hub")
	game.hide()
	await _touch_scroll()
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	await _continuity()
	_rules()
	for suffix in ["", ".bak", ".pending"]:
		if FileAccess.file_exists(prefix + suffix): DirAccess.remove_absolute(prefix + suffix)
	print("Campaign flow PASSED: hierarchy, locked previews, continue hint, phone layouts, real touch drag/click separation, single-lane routing, bounded next-wave undead and finite treasury" if failures.is_empty() else "Campaign flow FAILED")
	quit(0 if failures.is_empty() else 1)

func _continuity() -> void:
	# Exercise a real main-scene reload and its persisted account, not a mocked
	# navigation callback. Restore any existing test profile byte for byte.
	var originals := {}
	for suffix in ["", ".bak", ".pending"]:
		var path: String = "user://account_progress.cfg" + suffix
		if FileAccess.file_exists(path):
			originals[path] = FileAccess.get_file_as_bytes(path)
			DirAccess.remove_absolute(path)
	var game = load("res://main.tscn").instantiate()
	game.account = Profile.new()
	root.add_child(game)
	current_scene = game
	for child in game.get_children():
		if child is Timer: child.stop()
	game._start_campaign(0)
	game._close_campaign_overlay()
	game.account_finished_waves = 3
	game.account_battle_seconds = 45.0
	game._finish_campaign(true)
	var xp: int = game.account.total_xp
	var result = game.campaign_overlay
	for _page in result.pages_text.size(): result.advance.pressed.emit()
	await settle()
	game = current_scene
	for child in game.get_children():
		if child is Timer: child.stop()
	require(game.campaign_index == 1 and game.phase == "PREP" and game.campaign_overlay != null and game.campaign_overlay.mode == "intro", "Next chapter returns to a menu or fails to load its actual briefing")
	require(game.account.total_xp == xp and xp > 0 and "dwarf_bells" in game.account.campaign_completed, "Next chapter loses persisted completion or duplicates XP")
	game._close_campaign_overlay()
	game._finish_campaign(false)
	result = game.campaign_overlay
	for _page in result.pages_text.size(): result.advance.pressed.emit()
	await settle()
	game = current_scene
	for child in game.get_children():
		if child is Timer: child.stop()
	require(game.campaign_index == 1 and game.phase == "PREP" and game.account.total_xp == xp, "Try again does not restart the same chapter safely")
	game._return_to_campaign()
	await settle()
	game = current_scene
	var browser = game.campaign_overlay.find_child("CampaignBrowser", true, false)
	require(browser.race == 0 and browser.chapter == 1, "Returning to chapters forgets the selected story and next mission")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	for suffix in ["", ".bak", ".pending"]:
		var path: String = "user://account_progress.cfg" + suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
		if originals.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(originals[path])
			file.close()

func _touch_scroll() -> void:
	var scroll = TouchScroll.new()
	scroll.position = Vector2(30, 100)
	scroll.size = Vector2(400, 240)
	root.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	for i in 24:
		var button := Button.new()
		button.text = "Chapter %d" % i
		button.custom_minimum_size.y = 64
		button.pressed.connect(func(): taps += 1)
		content.add_child(button)
	await settle()
	var start: Vector2 = scroll.get_global_transform_with_canvas() * Vector2(80, 40)
	var touch := InputEventScreenTouch.new()
	touch.index = 7
	touch.position = start
	touch.pressed = true
	_feed_touch(touch)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = start - Vector2(0, 150)
	drag.relative = Vector2(0, -150)
	root.push_input(drag)
	await process_frame
	touch = touch.duplicate()
	touch.position = drag.position
	touch.pressed = false
	_feed_touch(touch)
	await settle()
	require(scroll.scroll_vertical >= 100 and taps == 0 and not content.get_child(0).disabled, "Dragging over chapter buttons cannot scroll safely or leaves buttons disabled")
	# A subsequent ordinary tap must still activate its real button exactly once.
	var target: Control = content.get_child(4)
	var point: Vector2 = target.get_global_transform_with_canvas() * (target.size * 0.5)
	touch = InputEventScreenTouch.new()
	touch.index = 7
	touch.position = point
	touch.pressed = true
	_feed_touch(touch)
	await process_frame
	touch = touch.duplicate()
	touch.pressed = false
	_feed_touch(touch)
	await settle()
	require(taps == 1, "Tap no longer activates a chapter after a drag gesture")
	scroll.queue_free()
	await process_frame

func _rules() -> void:
	var game = Game.new()
	game.account = Profile.new(prefix)
	game.campaign_index = 2
	game.campaign_state = Runtime.new(2, Story.MISSIONS[2])
	game.gold = [1500, 950]
	game.phase = "PREP"
	require(not game.purchase_unit(0, 0, 0) and not game.purchase_guard(1, 2) and not game.purchase_trap(0, 2, 0) and game.gold == [1500, 950], "Closed lanes accept orders or consume gold")
	require(game.purchase_unit(0, 1, 0), "The only open lane cannot recruit")
	game.phase = "ATTACK"
	game.launch_wave()
	for actor in game.units: require(actor["lane"] == 1, "A free wave leaks into a collapsed side lane")
	game.free()
	game = Game.new()
	game.campaign_index = 3
	game.campaign_state = Runtime.new(3, Story.MISSIONS[3])
	for i in 10: game.campaign_state.fallen({"side": 1, "kind": 0, "lane": i % 3})
	require(game.campaign_state.next_ancestors.size() == 4, "The next-wave undead queue is unbounded")
	game.wave = 2
	game.campaign_state.begin_wave(game)
	for actor in game.units:
		if actor.get("campaign_ancestor", false): game.campaign_state.fallen(actor)
	require(game.campaign_state.ancestors_spawned == 4 and game.campaign_state.next_ancestors.is_empty(), "Risen enemies generate an impossible recursive horde")
	game.free()
	game = Game.new()
	var heist: int = Story.index_for_id("goblin_names")
	game.campaign_index = heist
	game.campaign_state = Runtime.new(heist, Story.MISSIONS[heist])
	game.gold = [1500, 950]
	game.campaign_state.prepare(game)
	game._bot_prepare()
	require(game.gold[1] == 180 and game.orders[1].is_empty(), "Auction AI spends marked treasury coins")
	game.phase = "ATTACK"
	game.launch_wave()
	for actor in game.units:
		if int(actor["side"]) == 1: require(actor["capacity"] == 0, "Auction guards can replenish the treasury with player loot")
	game.gold[1] = 0
	game._check_vaults()
	require(game.gold[1] == 0 and game.phase == "ATTACK", "Emptying a finite treasury refills it or wins before delivery")
	game.gold[1] = 130
	game._spawn(0, 1, 1, 0.5)
	game.units.back()["carried"] = 50
	game._end_wave()
	require(game.gold[1] == 180 and game.units.is_empty() and game.wave == 2, "Timed-out cargo is lost or duplicates marked treasury coins during real wave settlement")
	game.free()

func _feed_touch(touch: InputEventScreenTouch) -> void:
	# Headless push_input bypasses the platform emulation step. Deliver the
	# paired emulated mouse event Android sends to native BaseButtons.
	root.push_input(touch)
	var mouse := InputEventMouseButton.new()
	mouse.device = -1
	mouse.position = touch.position
	mouse.global_position = touch.position
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if touch.pressed else 0
	mouse.pressed = touch.pressed
	root.push_input(mouse)
