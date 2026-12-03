extends SceneTree
## Verify the real mobile wardrobe/duel path, not only the data dictionaries.
const Festival = preload("res://scripts/wardrobe_festival.gd")
const Skins = preload("res://scripts/unit_skins.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Loadout = preload("res://scripts/cosmetic_loadout.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
const Ads = preload("res://scripts/rewarded_ads.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const IDS := ["brew_brigade", "bog_court", "morel_masquerade", "lantern_legion"]
var sandbox := "user://qa-festival-" + Crypto.new().generate_random_bytes(5).hex_encode()
var failures := 0
var game

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func settle() -> void:
	for _i in 5: await process_frame

func tap(button: Button, scroll: ScrollContainer = null) -> void:
	if not is_instance_valid(button):
		check(false, "Missing real wardrobe action")
		return
	if scroll != null:
		scroll.ensure_control_visible(button)
		await settle()
	var point: Vector2 = button.get_global_rect().get_center()
	check(button.is_visible_in_tree() and not button.disabled and Rect2(Vector2.ZERO, game.size).has_point(point), "The requested control is not tappable: " + str(button.name))
	if is_instance_valid(scroll):
		check(scroll.get_global_rect().has_point(point), "A costume control remains outside its scroll area")
	for down in [true, false]:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.position = point
		input.pressed = down
		root.push_input(input, true)
	await settle()

func _run() -> void:
	root.size = Vector2i(540, 960)
	game = load("res://main.tscn").instantiate()
	game.account = Profile.new(sandbox + "-account")
	game.account.total_xp = Profile.xp_for_level(10)
	game.wardrobe = Loadout.new(sandbox + "-loadout")
	game.presentation = Settings.new(sandbox + "-presentation")
	game.presentation.language = "pl"
	game.presentation.reduced_motion = true
	game.presentation.music_enabled = false
	var service = Ads.new()
	service.wallet = Wallet.new(sandbox + "-wallet")
	service.wallet.balance = 4 * Festival.PRICE
	game.add_child(service)
	game.reward_ads = service
	root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	await settle()
	var original_gold: Array = game.gold.duplicate()
	await tap(game.main_menu_overlay.find_child("OpenMore", true, false))
	await tap(game.main_menu_overlay.find_child("OpenWardrobe", true, false))
	var panel = game.wardrobe_overlay
	if not is_instance_valid(panel):
		check(false, "The Book of Costumes did not open")
		quit(1)
		return
	var distinct_paths := {}
	for race in 4:
		var dimensions := Vector2i(540, 960) if race < 2 else Vector2i(1280, 720)
		root.size = dimensions
		game.size = Vector2(dimensions)
		await settle()
		await tap(panel.find_child("SkinRace%d" % race, true, false))
		var id: String = IDS[race]
		var info: Dictionary = Skins.data(id, race)
		check(not info.has("mission") and info.get("price", 0) == Festival.PRICE and not Skins.available(id, race, game.account, service.wallet), "A festival look is free or attached to the wrong reward: " + id)
		var scroll: ScrollContainer = panel.find_child("WardrobeScroll", true, false)
		await tap(panel.find_child("Skin_" + id, true, false), scroll)
		check(panel.skin == id and panel.preview.skin == id and panel.title.text == info["name"][0], "Selection, title and preview disagree: " + id)
		check(panel.equip_button.text.contains(str(Festival.PRICE)), "The purchase doesn't display its shard price: " + id)
		var roles: OptionButton = panel.find_child("SkinRole", true, false)
		for role in 4:
			roles.select(role)
			roles.item_selected.emit(role)
			var key: String = game._character_key_for_race(race, mini(role, 2), role == 3)
			var active_atlas: Texture2D = panel.preview.atlas
			var path: String = Festival.path(id, key)
			distinct_paths[path] = true
			check(active_atlas.resource_path == path and active_atlas.get_size() == Vector2(1024, 768) and active_atlas != game._character_atlas(key) and Skins.tint(id, key) == Color.WHITE, "The new gear aliases original art, uses a tint or loses a role: " + key)
			for action in 6:
				panel.preview.set_action(action)
				var steps := {}
				for frame in 8:
					panel.preview.elapsed = float(frame) / (5.0 if action == 0 else 10.0) + 0.001
					panel.preview._update_pose()
					steps[panel.preview.frame] = true
				check(steps.size() == 8 and panel.preview.row == action, "Preview lost a pose in " + key)
		await tap(panel.equip_button, scroll)
		check(service.wallet.owns(id) and service.wallet.balance == Festival.PRICE * (3 - race), "Exactly one shard purchase was not recorded: " + id)
		check(Loadout.new(sandbox + "-loadout").equipped(race, game.account, service.wallet) == id, "The look failed to survive reloading the wardrobe: " + id)
		game.selected_race = race
		for role in 4:
			var kind := mini(role, 2)
			var guard := role == 3
			var appearance: Dictionary = game._actor_appearance({"side": 0, "kind": kind}, guard)
			var image: AtlasTexture = game._unit_card_texture(race, kind, guard)
			check(appearance["skin"] == id and game._skin_atlas(appearance["key"], id) == image.atlas and image.atlas.resource_path == Festival.path(id, appearance["key"]), "The duel and its actual purchase cards don't use the gear: " + id)
			game._spawn(0, 1, kind, 0.3)
			var fallen: Dictionary = game.units.back().duplicate()
			fallen["guard"] = guard
			game._record_fallen(fallen)
			check(game.fallen_actors.back()["appearance"]["skin"] == id, "The original fall discards the costume: " + id)
		game.units.clear()
		game.fallen_actors.clear()
	check(distinct_paths.size() == 15 and not distinct_paths.has(""), "Unexpected model count across the four races")
	check(Skins.base_path("void_stalker").ends_with("regalia_stalker.png"), "Standard violet Voidborn art was replaced")
	check(game.gold == original_gold and game.account.campaign_completed.is_empty(), "Costumes changed match gold or campaign progression")
	game._change_language("en")
	await settle()
	check(panel.title.text == Skins.data("lantern_legion", 3)["name"][1], "English wardrobe lost the selected outfit")
	game.queue_free()
	await settle()
	for suffix in ["-account", "-loadout", "-presentation", "-wallet"]:
		for ending in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(sandbox + suffix + ending): DirAccess.remove_absolute(sandbox + suffix + ending)
	if failures == 0: print("Festival wardrobe PASSED: actual menu taps, four shard purchases/reloads, 15 fitted atlases, all six action rows, PL/EN and battle/cards/falls")
	quit(0 if failures == 0 else 1)
