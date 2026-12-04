extends SceneTree
## Tests production taps plus atomic, backwards-compatible persistence.
const Wallet = preload("res://scripts/account_wallet.gd")
const Settings = preload("res://scripts/mobile_settings.gd")
const Service = preload("res://scripts/rewarded_ads.gd")
const Provider = preload("res://ci/fixtures/fake_rewarded_provider.gd")
const Account = preload("res://scripts/account_progress.gd")
const Drain = preload("res://ci/drain_game_audio.gd")
const PRICE := 120
const RIFT := "void"
var prefix := "user://qa-map-purchase-" + Crypto.new().generate_random_bytes(6).hex_encode()
var paths: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func require(result: bool, message: String) -> bool:
	if not result:
		push_error(message)
		quit(1)
	return result

func path_for(suffix: String) -> String:
	var path := prefix + "-" + suffix + ".cfg"
	paths.append(path)
	return path

func settle(count: int = 4) -> void:
	for _frame in count:
		await process_frame

func tap(control: Control) -> void:
	if not require(is_instance_valid(control), "Expected a visible touch target"):
		return
	var point := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event, true)
	await settle(2)

func make_service(wallet):
	var service := Service.new()
	service.wallet = wallet
	service.provider = Provider.new()
	root.add_child(service)
	return service

func make_game(state, service):
	var game = load("res://main.tscn").instantiate()
	game.presentation = state
	game.presentation.music_enabled = false
	game.presentation.campaign_voices = false
	game.account = Account.new(path_for("account"))
	game.reward_ads = service
	root.add_child(game)
	await settle()
	return game

func _run() -> void:
	if not require(Wallet.battlefield_price(RIFT) == PRICE and Wallet.battlefield_price("standard") == 0
		and Wallet.battlefield_price("dwarves") == 0 and Wallet.battlefield_price("goblins") == 0
		and Wallet.battlefield_price("elves") == 0, "Only the fifth map costs 120 shards"):
		return
	root.size = Vector2i(720, 1280)
	var wallet_path := path_for("fresh-wallet")
	var prefs_path := path_for("prefs")
	var state := Settings.new(prefs_path)
	state.language = "pl"
	var wallet := Wallet.new(wallet_path)
	wallet.balance = PRICE - 1
	if not require(wallet._save() and wallet.buy_battlefield("standard") == "locked"
		and wallet.buy_battlefield("invalid") == "locked" and wallet.buy_battlefield(RIFT) == "insufficient"
		and wallet.balance == PRICE - 1 and not wallet.owns_battlefield(RIFT), "Free boards and insufficient purchases cannot debit"):
		return
	var service = make_service(wallet)
	var game = await make_game(state, service)
	var previous_art: Texture2D = game.epic_battlefield_texture
	if not require(not game._set_battlefield(RIFT) and game.presentation.battlefield == "standard"
		and game.epic_battlefield_texture == previous_art, "Locked board can be selected outside the picker"):
		return
	await tap(game.main_menu_overlay.find_child("StartGame", true, false) as Button)
	var screen = game.selection_layer
	await tap(screen.find_child("BattlefieldSelection", true, false) as Button)
	await tap(screen.find_child("PreviousBattlefield", true, false) as Button)
	if not require(screen.battlefield_position.text == "5 / 5" and screen.battlefield_title.text == "Szczelina Pustki"
		and screen.battlefield_confirm.text.contains(str(PRICE)) and screen.battlefield_status.text.contains("brakuje 1")
		and screen.battlefield_confirm.disabled and screen.battlefield_preview.texture != previous_art,
		"Locked #5 should still preview and explain the exact shortfall in Polish"):
		return
	await tap(screen.battlefield_confirm)
	if not require(not is_instance_valid(screen.battlefield_purchase_overlay)
		and wallet.balance == PRICE - 1 and game.presentation.battlefield == "standard",
		"Tapping the unaffordable title starts a transaction"):
		return
	wallet.balance = PRICE
	wallet.changed.emit()
	await tap(screen.battlefield_confirm)
	var cancel := screen.find_child("CancelBattlefieldPurchase", true, false) as Button
	var buy := screen.find_child("ConfirmBattlefieldPurchase", true, false) as Button
	if not require(is_instance_valid(cancel) and is_instance_valid(buy) and cancel.has_focus()
		and buy.text.contains(str(PRICE)) and not screen.battlefield_panel.visible
		and wallet.balance == PRICE and not wallet.owns_battlefield(RIFT), "First unlock tap debits or fails to open distinct consent"):
		return
	for dims in [Vector2i(540, 960), Vector2i(960, 540), Vector2i(1280, 720), Vector2i(720, 1280)]:
		root.size = dims
		game.size = Vector2(dims)
		await settle()
		var rect: Rect2 = screen.battlefield_purchase_panel.get_global_rect()
		if not require(Rect2(Vector2.ZERO, Vector2(dims)).grow(2).encloses(rect)
			and rect.encloses(buy.get_global_rect()) and rect.encloses(cancel.get_global_rect())
			and buy.size.y >= 54 and cancel.size.y >= 54, "Purchase confirmation is clipped or too small at " + str(dims)):
			return
	await tap(cancel)
	if not require(not is_instance_valid(screen.battlefield_purchase_overlay) and screen.battlefield_panel.visible
		and wallet.balance == PRICE and not wallet.owns_battlefield(RIFT), "Cancel incorrectly changes the wallet"):
		return
	await tap(screen.battlefield_confirm)
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await settle()
	if not require(is_instance_valid(screen.battlefield_dialog) and not is_instance_valid(screen.battlefield_purchase_overlay),
		"Android Back should return only to the map preview"):
		return
	await tap(screen.battlefield_confirm)
	wallet.config_path = prefix + "-missing-parent/fail.cfg"
	await tap(screen.find_child("ConfirmBattlefieldPurchase", true, false) as Button)
	wallet.config_path = wallet_path
	if not require(wallet.balance == PRICE and not wallet.owns_battlefield(RIFT)
		and game.presentation.battlefield == "standard" and screen.battlefield_status.text.contains("Nie pobrano"),
		"Failed durable wallet write changed the balance, ownership or picked a locked map"):
		return
	game._change_language("en")
	await settle()
	await tap(screen.find_child("BattlefieldSelection", true, false) as Button)
	await tap(screen.find_child("PreviousBattlefield", true, false) as Button)
	if not require(screen.battlefield_title.text == "Void rift" and screen.battlefield_status.text.contains("120 memory shards")
		and screen.battlefield_confirm.text == "Unlock • 120", "English title, price or action disagrees with Polish"):
		return
	await tap(screen.battlefield_confirm)
	await tap(screen.find_child("ConfirmBattlefieldPurchase", true, false) as Button)
	var persisted := Wallet.new(wallet_path)
	if not require(game.presentation.battlefield == RIFT and Settings.new(prefs_path).battlefield == RIFT
		and game.epic_battlefield_texture.resource_path.ends_with("battlefield_void.png")
		and persisted.balance == 0 and persisted.owns_battlefield(RIFT)
		and persisted.buy_battlefield(RIFT) == "already_owned" and persisted.balance == 0,
		"Exact-money purchase, first match selection, restart or idempotence failed"):
		return
	await tap(screen.find_child("BattlefieldSelection", true, false) as Button)
	if not require(screen.battlefield_status.text == "Permanently unlocked" and screen.battlefield_confirm.text == "Use this map"
		and not screen.battlefield_confirm.disabled, "Owned map still asks for shards"):
		return
	await tap(screen.battlefield_confirm)
	await tap(screen.find_child("ConfirmFaction", true, false) as Button)
	if not require(game.phase == "PREP" and game.selected_race == 0 and game.epic_battlefield_texture.resource_path.ends_with("battlefield_void.png"),
		"Rift cannot be used permanently by a normal level-one player"):
		return
	await Drain.free_game(self, game)
	service.queue_free()
	await settle()
	if not await _legacy_and_campaign():
		return
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	print("Battlefield purchase PASSED: price, PL/EN and touch, cancel / Back, rotation, atomic save failure, ownership, restart, legacy and campaign")
	quit(0)

func _legacy_and_campaign() -> bool:
	var prefs_path := path_for("legacy-prefs")
	var wallet_path := path_for("legacy-wallet")
	var state := Settings.new(prefs_path)
	state.battlefield = RIFT
	state.save()
	var old := ConfigFile.new()
	old.set_value("wallet", "version", 1)
	old.set_value("wallet", "balance", 35)
	old.set_value("wallet", "owned_skins", PackedStringArray(["iron_oath"]))
	if not require(old.save(wallet_path) == OK, "Could not prepare old wallet"):
		return false
	var service = make_service(Wallet.new(wallet_path))
	var game = await make_game(Settings.new(prefs_path), service)
	var persisted := Wallet.new(wallet_path)
	if not require(game.presentation.battlefield == RIFT and persisted.owns_battlefield(RIFT)
		and persisted.owns("iron_oath") and persisted.balance == 35, "Legacy saved Rift selection was not grandfathered, or changed balance/cosmetics"):
		return false
	await Drain.free_game(self, game)
	service.queue_free()
	await settle()

	# A fresh settings write made after migration cannot bypass the lock. A
	# story battle that references the same board remains independently playable.
	var fresh := Wallet.new(path_for("campaign-wallet"))
	if not require(fresh.migrate_battlefields("standard") and fresh.migrate_battlefields(RIFT) and not fresh.owns_battlefield(RIFT),
		"Board migration can be replayed to grandfather arbitrary later selections"):
		return false
	service = make_service(fresh)
	game = await make_game(Settings.new(prefs_path), service)
	if not require(game.presentation.battlefield == "standard" and not game._set_battlefield(RIFT),
		"Unowned preference did not fall back without changing its wallet"):
		return false
	game.account.campaign_completed.append("dwarf_bells")
	game._start_campaign(1)
	var valid: bool = (game.campaign_index == 1 and game.campaign_state != null and game.presentation.battlefield == "standard"
		and not fresh.owns_battlefield(RIFT) and fresh.balance == 0)
	await Drain.free_game(self, game)
	service.queue_free()
	await settle()
	return require(valid, "Campaign mountain mission is paywalled or writes the Quick Play selection")
