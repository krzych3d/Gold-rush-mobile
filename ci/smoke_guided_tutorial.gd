extends SceneTree
const Lessons = preload("res://scripts/tutorial_lessons.gd")
const L10n = preload("res://scripts/localization.gd")
var game
var checks := 0
var visited := 0
var clicked := 0
const ACCOUNT := "user://qa-guided-tutorial-account.cfg"
const SETTINGS := "user://qa-guided-tutorial-settings.cfg"
const WARDROBE := "user://qa-guided-tutorial-wardrobe.cfg"
const WALLET := "user://qa-guided-tutorial-wallet.cfg"
const MATCH := "00112233445566778899aabbccddeeff"

func _initialize() -> void:
	call_deferred("run")

func require(ok: bool, reason: String) -> bool:
	checks += 1
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func frames(count: int = 3) -> void:
	for _index in count:
		await process_frame

func tap(control: Control) -> void:
	var point: Vector2 = control.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = point
	press.pressed = true
	root.push_input(press, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = point
	release.pressed = false
	root.push_input(release, true)
	await frames()

func english(text: String) -> bool:
	for letter in "ąćęłńóśźżĄĆĘŁŃÓŚŹŻ":
		if text.contains(letter):
			return false
	return true

func save_snapshot() -> Dictionary:
	var snapshot := {}
	for path in [ACCOUNT, SETTINGS, WARDROBE, WALLET]:
		for suffix in ["", ".bak", ".pending"]:
			var file: String = path + suffix
			snapshot[file] = FileAccess.get_sha256(file) if FileAccess.file_exists(file) else "<missing>"
	return snapshot

func run() -> void:
	root.size = Vector2i(720, 1280)
	for arg in OS.get_cmdline_user_args():
		var dimensions := arg.split("x")
		if dimensions.size() == 2:
			root.size = Vector2i(int(dimensions[0]), int(dimensions[1]))
	game = load("res://main.tscn").instantiate()
	game.account = game.AccountProgress.new(ACCOUNT)
	game.presentation = game.MobileSettings.new(SETTINGS)
	game.presentation.language = "pl"
	game.wardrobe = game.CosmeticLoadout.new(WARDROBE)
	var service = root.get_node("RewardedAds")
	service.wallet = service.Wallet.new(WALLET)
	root.add_child(game)
	await frames()
	var tutorial := game.main_menu_overlay.find_child("OpenTutorial", true, false) as Button
	if not require(is_instance_valid(tutorial) and tutorial.is_visible_in_tree(), "Main menu has no visible tutorial entry"):
		return
	await tap(tutorial)
	if not require(is_instance_valid(game.help_overlay) and game.help_overlay.find_children("TutorialChapter*", "Button", true, false).size() == 15, "Hub does not expose every item and all four faction lessons"):
		return
	await tap(game.help_overlay.find_child("BeginFromHowTo", true, false))
	var coach = game.tutorial_session
	coach.set_process(false) # Feed the real simulator fixed steps without wall-clock waiting.
	var board = coach.sandbox
	if not require(board != game and board.tutorial_mode and board.account_match_id.is_empty() and board.units.size() == 1, "Tutorial does not start with one actor in an isolated game"):
		return
	var before_position: float = board.units[0]["position"]
	var before_gold: Array = board.gold.duplicate()
	for _index in 1000:
		board._tick()
		game._tick()
	if not require(board.remaining == 0 and board.wave == 1 and board.units[0]["position"] == before_position and board.gold == before_gold, "Waiting starts a countdown, changes money or moves a unit"):
		return
	if not require(not board.purchase_unit(0, 1, 2) and not board.activate_ability(0), "An unrelated purchase bypasses the highlighted action"):
		return
	board._select_lane(0)
	board._begin_attack()
	if not require(board.lane == 1 and board.units.size() == 1 and board.phase == "PREP", "An unrelated lane or attack bypasses the guide"):
		return
	# Complete every lesson through actual GUI mouse input, in both languages.
	for language in ["pl", "en"]:
		game._change_language(language)
		for chapter in coach.chapters.size():
			if language == "pl":
				await tap(coach.find_child("TutorialLessons", true, false))
				if not require(game.tutorial_session == null and game.help_overlay.is_visible_in_tree(), "Lessons button cannot return to the hub"):
					return
				var hub: Control = game.help_overlay
				var topic: int = 0 if chapter < 4 else 1 if chapter < 8 else 2 if chapter < 11 else 3
				await tap(hub.find_child("TutorialTopic%d" % topic, true, false))
				for index in 15:
					var lesson := hub.find_child("TutorialChapter%d" % index, true, false) as Button
					var expected := 0 if index < 4 else 1 if index < 8 else 2 if index < 11 else 3
					if not require(lesson.is_visible_in_tree() == (topic == expected), "Topic displays incorrect lessons"):
						return
				await tap(hub.find_child("TutorialChapter%d" % chapter, true, false))
				if not require(is_instance_valid(game.tutorial_session) and game.tutorial_session.chapter_index == chapter, "Expected lesson is not reachable with a real click: %s" % chapter):
					return
				coach = game.tutorial_session
				coach.set_process(false)
				board = coach.sandbox
			else:
				coach.start_chapter(chapter)
			await frames()
			while not coach.completed:
				visited += 1
				var old_step: int = coach.step_index
				var data: Dictionary = coach.current_step()
				var action: String = data["action"]
				if not require(not coach.heading.text.is_empty() and not coach.body.text.is_empty() and not coach.step_hint.text.is_empty() and coach.progress_meter.value == old_step + 1, "A hint or actual step progress is missing"):
					return
				if language == "en" and not require(english(coach.heading.text + coach.body.text + coach.step_hint.text + board.timer_label.text), "Tutorial has untranslated English instructions"):
					return
				if action == "observe":
					if not require(coach.next_button.disabled and not coach.next_button.visible and coach.pause_button.visible, "An example can be skipped or cannot be paused before showing the effect"):
						return
					if chapter == 0 and str(data["goal"]) == "pickup":
						await tap(coach.pause_button)
						var paused_position: float = board.units[0]["position"]
						for _index in 50:
							coach.simulate_step()
						if not require(board.units[0]["position"] == paused_position and coach.paused, "Pause does not freeze the demonstration"):
							return
						await tap(coach.pause_button)
					for _tick in 1800:
						coach.simulate_step()
						if coach.step_done:
							break
					if not require(coach.step_done, "Example cannot finish: %s/%s; units=%s traps=%s" % [coach.chapters[chapter]["id"], data["goal"], board.units, board.traps]):
						return
					if not require(not coach.next_button.disabled and coach.next_button.visible and not coach.pause_button.visible, "Next is not offered after an observed outcome"):
						return
					await tap(coach.next_button)
				elif action == "next":
					await tap(coach.next_button)
				else:
					if not require(not coach.next_button.visible and not coach.pause_button.visible, "Passive actions compete with the highlighted control"):
						return
					var button: Control = coach._control(action)
					coach._reveal_target()
					await frames()
					var point: Vector2 = button.get_global_rect().get_center()
					if not require(not button.disabled and button.is_visible_in_tree() and coach.focus_rect.has_point(point) and not coach.panel.get_global_rect().has_point(point), "Required control is disabled, hidden or covered: %s/%s; button=%s focus=%s panel=%s" % [coach.chapters[chapter]["id"], action, button.get_global_rect(), coach.focus_rect, coach.panel.get_global_rect()]):
						return
					clicked += 1
					await tap(button)
				if not require(coach.completed or coach.step_index == old_step + 1, "Real GUI click did not advance exactly one step: %s/%s" % [coach.chapters[chapter]["id"], action]):
					return
			if not require(game.account.total_xp == 0 and not game.account.race_unlocked(2) and not game.account.race_unlocked(3), "Training changes XP or unlocks real factions"):
				return
			print("Tutorial lesson PASSED: %s/%s" % [language, coach.chapters[chapter]["id"]])
			if language == "pl" and chapter == 0:
				await tap(coach.next_button)
				if not require(coach.chapter_index == 1 and coach.step_index == 0, "Next lesson does not continue training"):
					return
	# Rapid repeated signals must not double-charge or skip a step.
	coach.start_chapter(1)
	board.controls[3].pressed.emit()
	board.controls[3].pressed.emit()
	await frames()
	if not require(board.orders[0].size() == 1 and board.gold[0] == 1000 - board.COSTS[0] and coach.step_index == 1, "A double tap buys twice or skips an instruction"):
		return
	await tap(coach.replay_button)
	if not require(coach.step_index == 0 and board.gold[0] == 1000 and board.orders[0].is_empty(), "Repeat does not restart the current lesson cleanly"):
		return
	# Rotation and short phones must keep the caption separate from the action.
	for dimensions in [Vector2i(540, 960), Vector2i(720, 1280), Vector2i(720, 1560), Vector2i(1080, 1920), Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1560, 720)]:
		root.size = dimensions
		game.size = Vector2(dimensions)
		await frames(5)
		for chapter in [0, 7, 8, 9]:
			coach.start_chapter(chapter)
			await frames(5)
			coach._reveal_target()
			await frames()
			var p: Rect2 = coach.panel.get_global_rect()
			if not require(p.end.x <= game.size.x + 1 and p.end.y <= game.size.y + 1 and not p.intersects(coach.mount_rect) and p.encloses(coach.step_hint.get_global_rect()), "Instruction panel or action hint clips or covers the training board at " + str(dimensions)):
				return
			if chapter > 0:
				var target: Control = coach._control(str(coach.current_step()["action"]))
				var center: Vector2 = target.get_global_rect().get_center()
				if not require(coach.focus_rect.has_point(center) and coach.mount_rect.has_point(center), "Auto-scroll does not reveal a required control at " + str(dimensions)):
					return
				await tap(target)
				if not require(coach.step_index == 1, "Tapping the highlighted control did not work after rotating to " + str(dimensions)):
					return
	# Even an otherwise eligible empty vault cannot award XP or create a result.
	board.account_match_id = "00112233445566778899aabbccddeeff"
	board.account_battle_seconds = 100.0
	board.account_finished_waves = 8
	board.gold = [1000, 0]
	if not require(not board._check_vaults() and board.result_overlay == null and game.account.total_xp == 0 and not FileAccess.file_exists(ACCOUNT), "Tutorial can farm match rewards or writes account progress"):
		return
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape, true)
	await frames()
	if not require(game.tutorial_session == null and is_instance_valid(game.help_overlay) and game.help_overlay.visible, "One Back input must return to the lesson list without closing it"):
		return
	game._close_how_to_play()
	game._choose_faction(1)
	game._buy_unit(0)
	var real_gold: Array = game.gold.duplicate()
	var real_orders: Array = game.orders.duplicate(true)
	var remaining: float = game.remaining
	# Stage an earned but unsettled reward AFTER host initialization. Before
	# the fix the sandbox bound the global service, consuming this payout.
	var service_receipt: Dictionary = game.account.claim_match(MATCH, true, 1, 21.0, 10)
	game.account.remember_campaign("qa-existing-mission")
	game.wardrobe.equip(1, "classic", game.account, service.wallet)
	game.presentation.save()
	var files_before := save_snapshot()
	var pending_visual := {"after_xp": game.account.total_xp, "mark": "host-only"}
	set_meta(game.PENDING_REWARD_META, pending_visual)
	if not require(service_receipt.get("status", "") == "saved" and game.account.pending_duel_shards.has(MATCH), "Save regression fixture did not seed its pending reward"):
		return
	game._show_how_to_play()
	game._start_tutorial(14)
	await frames()
	coach = game.tutorial_session
	coach.set_process(false)
	board = coach.sandbox
	if not require(board.account != game.account and board.presentation != game.presentation and board.wardrobe != game.wardrobe and board.reward_ads == null and service.duel_account == game.account, "Tutorial is still connected to real progress, settings, cosmetics or rewards"):
		return
	if not require(not board.account.remember_campaign("must-not-save") and not board.wardrobe._save() and board._wallet() == null, "Tutorial profiles unexpectedly support saving"):
		return
	board.presentation.save()
	coach.start_chapter(0)
	await tap(coach.next_button)
	for route in [0, 1, 2]:
		coach._reveal_target()
		await frames()
		await tap(board.controls[route])
	await tap(coach.next_button)
	await tap(board.controls[9])
	if not require(coach.current_step()["goal"] == "pickup", "Failed to reach the replay-recovery example"):
		return
	board.units.clear()
	for _tick in 1000:
		coach.simulate_step()
	if not require(coach.demo_failed and not coach.step_done and not coach.next_button.visible and coach.replay_button.visible, "A failed example hangs or can be falsely passed"):
		return
	await tap(coach.replay_button)
	if not require(coach.step_index == 0 and not coach.demo_failed and board.units.size() == 1, "Repeat does not recover the failed example"):
		return
	for _index in 200:
		game._tick()
	if not require(game.phase == "PREP" and game.remaining == remaining and game.gold == real_gold and game.orders == real_orders and not game.purchase_training(0), "Opening a faction lesson changes or spends from the real match"):
		return
	game._close_tutorial()
	game.help_overlay.find_child("PlayAfterTutorial", true, false).pressed.emit()
	game._tick()
	if not require(game.remaining < remaining and not game.controls[4].disabled and game.selection_layer == null and game.gold == real_gold and game.orders == real_orders, "The original match and controls do not resume after exit, or the hub opens a new faction selection"):
		return
	if not require(save_snapshot() == files_before and game.account.pending_duel_shards.get(MATCH, 0) == 10 and service.duel_payout(MATCH) == 0 and get_meta(game.PENDING_REWARD_META, {}) == pending_visual, "Tutorial modified a save/backup, settled a reward, or consumed the host reward handoff"):
		return
	remove_meta(game.PENDING_REWARD_META)
	for path in [ACCOUNT, SETTINGS, WARDROBE, WALLET]:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	print("Guided tutorial PASSED: 15 clickable lessons in four topics and PL/EN; %d steps, %d real clicks, no countdown, action gating, outcomes, pause/repeat, seven sizes, unlocked previews and isolated XP/match state" % [visited, clicked])
	quit(0)
