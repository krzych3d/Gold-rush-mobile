extends SceneTree
const Wallet = preload("res://scripts/account_wallet.gd")
const Service = preload("res://scripts/rewarded_ads.gd")
const Provider = preload("res://ci/fixtures/fake_rewarded_provider.gd")
const RejectWallet = preload("res://ci/fixtures/reject_wallet_save.gd")
const Profile = preload("res://scripts/account_progress.gd")
const Loadout = preload("res://scripts/cosmetic_loadout.gd")
const Skins = preload("res://scripts/unit_skins.gd")
const Config = preload("res://scripts/rewarded_ads_config.gd")
const Native = preload("res://scripts/native_rewarded_provider.gd")
var failures: Array[String] = []
var prefix := "user://qa-ads-" + Crypto.new().generate_random_bytes(6).hex_encode()
var paths: Array[String] = []

class AndroidSignalBridge extends RefCounted:
	signal ad_loaded(token: String)
	signal ad_shown(token: String)
	signal reward_earned(token: String)
	signal ad_closed(token: String)
	signal ad_failed(token: String, stage: String)
	signal privacy_closed(success: bool)

func _initialize() -> void: call_deferred("run")
func require(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
func file_path(label: String) -> String:
	var path := prefix + label
	paths.append(path)
	return path
func match_id(number: int) -> String: return "%032x" % number
func make_service(label: String, reject: bool = false):
	var service = Service.new()
	service.wallet = RejectWallet.new(file_path(label)) if reject else Wallet.new(file_path(label))
	service.provider = Provider.new()
	root.add_child(service)
	return service
func authorize(service, number: int) -> void:
	require(service.register_result(match_id(number), true, 1, 20, "saved"), "Completed duel cannot authorize a reward")
func complete(service) -> void:
	service.provider.loaded.emit(service.current_token)
	service.provider.earned.emit(service.current_token)
	service.provider.closed.emit(service.current_token)
func settle() -> void:
	for _frame in 8: await process_frame

func run() -> void:
	_wallet()
	await _native_signals()
	await _duel_payouts()
	await _callbacks()
	await _player_journey()
	for path in paths:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	print("Rewarded ads PASSED: opt-in duel-only offers, native callback contract, duplicate/late callbacks, cancel/offline/skip/timeout, atomic wallet/purchases, save retry, PL/EN and phone layouts" if failures.is_empty() else "Rewarded ads FAILED: %d" % failures.size())
	quit(0 if failures.is_empty() else 1)

func _native_signals() -> void:
	var provider = Native.new()
	var bridge := AndroidSignalBridge.new()
	var received: Array[String] = []
	provider.earned.connect(func(token: String) -> void: received.append(token))
	require(not bridge.has_method("load_rewarded") and provider._bind_bridge(bridge) and provider.supported(), "Android bridge wrongly requires reflective access to its Java methods")
	provider._bind_bridge(bridge)
	bridge.reward_earned.emit("reward")
	await process_frame
	require(received.size() == 1, "Android signal binding drops or duplicates earned rewards")
	provider.free()

func _duel_payouts() -> void:
	var profile_path := file_path("duel-profile")
	var wallet_path := file_path("duel-wallet")
	var account = Profile.new(profile_path)
	var service = make_service("duel-unused")
	service.wallet = RejectWallet.new(wallet_path)
	var win := match_id(120)
	var loss := match_id(121)
	require(account.claim_match(win, true, 1, 20.0, 10)["status"] == "saved", "A completed win lacks its pending shard grant")
	require(account.claim_match(loss, false, 1, 20.0, 5)["status"] == "saved", "A completed defeat lacks its pending shard grant")
	service.bind_duel_account(account)
	require(service.wallet.balance == 0 and service.pending_duel_payout(win) == 10 and service.has_unsaved_rewards(), "A failed wallet write consumes the pending grant")
	account = Profile.new(profile_path)
	service.wallet = Wallet.new(wallet_path)
	service.bind_duel_account(account)
	require(service.wallet.balance == 15 and service.duel_payout(loss) == 5 and not service.has_unsaved_rewards(), "Pending duel shards are lost when restarting")
	service.bind_duel_account(Profile.new(profile_path))
	require(service.wallet.balance == 15 and account.claim_match(win, true, 1, 20.0, 10)["status"] == "already_claimed", "A replayed save doubles a finished duel")
	authorize(service, 120)
	service.request_reward(win)
	complete(service)
	require(Wallet.new(wallet_path).balance == 65, "An optional ad cannot add 50 shards independently of the duel award")
	service.queue_free()
	await process_frame

func _wallet() -> void:
	var path: String = file_path("wallet")
	var wallet = Wallet.new(path)
	var account = Profile.new(file_path("profile"))
	require(wallet.balance == 0 and not wallet.load_failed, "Old accounts lack an empty usable wallet")
	require(wallet.claim_ad_reward("campaign:dwarf_bells") == "ineligible", "Non-duel identifiers can earn ad currency")
	require(wallet.claim_ad_reward(match_id(1)) == "saved" and wallet.balance == 50, "Confirmed reward is not saved")
	wallet = Wallet.new(path)
	require(wallet.claim_ad_reward(match_id(1)) == "already_claimed" and wallet.balance == 50, "Relaunch duplicates an earned reward")
	wallet.claim_ad_reward(match_id(2))
	var damaged := FileAccess.open(path, FileAccess.WRITE)
	damaged.store_string("broken primary")
	damaged.close()
	wallet = Wallet.new(path)
	require(wallet.balance == 50 and not wallet.load_failed, "Wallet backup recovery fails")
	require(wallet.claim_ad_reward(match_id(3)) == "saved" and Wallet.new(path).balance == 100, "Recovered wallet cannot save")
	var ash_price: int = int(Skins.data("royal_ash")["price"])
	wallet.balance = ash_price - 1
	require(wallet.buy_skin("royal_ash", account) == "insufficient" and not wallet.owns("royal_ash"), "Purchase can overdraft currency")
	wallet.balance = ash_price
	require(wallet.buy_skin("royal_ash", account) == "saved" and wallet.balance == 0 and wallet.owns("royal_ash"), "Purchase does not atomically debit and unlock")
	wallet = Wallet.new(path)
	require(wallet.balance == 0 and wallet.owns("royal_ash") and wallet.buy_skin("royal_ash", account) == "already_owned", "Restart/double tap loses purchase or charges twice")
	var loadout = Loadout.new(file_path("loadout"))
	require(loadout.equip(0, "royal_ash", account) == "locked" and loadout.equip(0, "royal_ash", account, wallet) == "saved", "Paid costume bypasses ownership or cannot be equipped")
	require(Skins.available("classic", 0, account) and not Skins.available("royal_oath", 0, account, wallet) and not Skins.available("restless", 0, account, wallet) and wallet.buy_skin("restless", account) == "locked", "Default, shard purchase and book reward paths overlap")
	var rejected = RejectWallet.new(file_path("rejected"))
	rejected.balance = 400
	require(rejected.buy_skin("royal_ash", account) == "save_failed" and rejected.balance == 400 and not rejected.owns("royal_ash"), "Failed purchase charges or unlocks an item")
	require(rejected.claim_ad_reward(match_id(4)) == "save_failed" and rejected.balance == 400 and rejected.rewarded_matches.is_empty(), "Failed reward save loses receipt eligibility or invents currency")
	var corrupted: String = file_path("corrupt")
	damaged = FileAccess.open(corrupted, FileAccess.WRITE)
	damaged.store_string("bad wallet")
	damaged.close()
	var blocked = Wallet.new(corrupted)
	require(blocked.load_failed and not blocked.can_reward(match_id(5)) and FileAccess.get_file_as_string(corrupted) == "bad wallet", "Unreadable wallet silently overwrites saved currency")
	wallet.balance = Wallet.MAX_BALANCE - 49
	require(not wallet.can_reward(match_id(99)), "Wallet overflow is possible")
	require(Config.app_id(true) == Config.TEST_APP_ID and Config.unit_id(true) == Config.TEST_UNIT_ID and Config.enabled(true), "Debug APK can use live publisher ads")
	require(not Config.enabled(false), "Release enables live advertisements without approval")
	var publisher := ConfigFile.new()
	publisher.set_value("admob", "app_id", "ca-app-pub-0000000000000001~0000000001")
	publisher.set_value("admob", "rewarded_unit_id", "ca-app-pub-0000000000000001/0000000002")
	require(not Config.publisher_enabled(publisher), "IDs alone cannot enable live advertisements")
	publisher.set_value("admob", "enable_live_ads", true)
	require(Config.publisher_enabled(publisher), "A correctly enabled publisher configuration is rejected")
	publisher.set_value("admob", "rewarded_unit_id", "ca-app-pub-0000000000000002/0000000002")
	require(not Config.publisher_enabled(publisher), "Mismatched publisher IDs activate advertisements")
	publisher.set_value("admob", "rewarded_unit_id", "ca-app-pub-0000000000000001/short")
	require(not Config.publisher_enabled(publisher), "Malformed unit ID activates advertisements")

func _callbacks() -> void:
	var service = make_service("service")
	require(not service.register_result(match_id(1), false, 4, 80, "saved") and not service.register_result(match_id(1), true, 0, 80, "saved") and not service.register_result(match_id(1), true, 1, 0, "saved") and not service.register_result(match_id(1), true, 1, 80, "save_failed"), "Campaign/tutorial/aborted/unpersisted battles authorize an ad")
	require(not service.request_reward(match_id(1)) and service.provider.load_count == 0, "Ads load without a finished-duel offer")
	authorize(service, 1)
	require(service.provider.load_count == 0 and service.wallet.balance == 0, "Result offer automatically loads ads or grants currency")
	require(service.request_reward(match_id(1)) and not service.request_reward(match_id(1)), "Ad tap fails or allows overlapping requests")
	var token: String = service.current_token
	service.provider.earned.emit(token)
	require(service.wallet.balance == 0, "Reward callback before an authorized show grants currency")
	complete(service)
	service.provider.earned.emit(token)
	require(service.wallet.balance == 50 and not service.request_reward(match_id(1)), "Completed ad duplicates reward or permits a second claim")
	authorize(service, 2)
	service.request_reward(match_id(2))
	service.provider.loaded.emit(service.current_token)
	service.provider.closed.emit(service.current_token)
	require(service.wallet.balance == 50 and service.state == "skipped", "Skipping an ad grants currency")
	var late: String = service.current_token
	service.leave_result(match_id(2))
	service.provider.earned.emit(late)
	require(service.wallet.balance == 100, "Legitimate delayed native reward is dropped after scene departure")
	authorize(service, 3)
	service.request_reward(match_id(3))
	service.leave_result(match_id(3))
	var shows: int = service.provider.show_count
	service.provider.loaded.emit(service.current_token)
	service.provider.earned.emit(service.current_token)
	require(service.provider.show_count == shows and service.wallet.balance == 100, "Leaving a loading result later displays an unsolicited ad")
	authorize(service, 4)
	service.request_reward(match_id(4))
	service._process(91.0)
	require(service.state == "unavailable" and service.wallet.balance == 100 and service.provider.cancel_count >= 1, "Timeout invents currency or leaves result blocked")
	service.request_reward(match_id(4))
	service.provider.failed.emit(service.current_token, "load")
	require(service.state == "unavailable" and service.wallet.balance == 100, "Offline/load failure pays a reward")
	authorize(service, 5)
	service.request_reward(match_id(5))
	var failed_show: String = service.current_token
	service.provider.loaded.emit(failed_show)
	service.provider.failed.emit(failed_show, "show")
	service.provider.earned.emit(failed_show)
	require(service.state == "unavailable" and service.wallet.balance == 100, "A show failure followed by a stale callback pays a reward")
	service.show_privacy_options()
	require(service.provider.privacy_count == 1 and not service.privacy_busy, "Privacy entry point does not complete independently of ads")
	service.queue_free()
	await process_frame
	service = make_service("late-active")
	authorize(service, 20)
	service.request_reward(match_id(20))
	service.provider.loaded.emit(service.current_token)
	var delayed: String = service.current_token
	service.provider.closed.emit(delayed)
	service.leave_result(match_id(20))
	authorize(service, 21)
	service.request_reward(match_id(21))
	service.provider.earned.emit(delayed)
	require(service.state == "loading" and service.wallet.balance == 50, "A late reward cancels a different duel's authorized request")
	complete(service)
	require(service.wallet.balance == 100, "Late and current legitimate rewards are conflated")
	service.queue_free()
	await process_frame
	service = make_service("retry", true)
	authorize(service, 8)
	service.request_reward(match_id(8))
	complete(service)
	require(service.state == "pending_save" and service.wallet.balance == 0, "Confirmed but failed reward write is not retained")
	var loads: int = service.provider.load_count
	service.request_reward(match_id(8))
	require(service.provider.load_count == loads, "Saving an earned reward requires watching another ad")
	service.leave_result(match_id(8))
	authorize(service, 9)
	service.wallet.reject = false
	service.retry_pending()
	service.retry_pending()
	require(service.wallet.balance == 50 and service.state == "idle", "Save retry duplicates currency or consumes a different battle's offer")
	service.request_reward(match_id(9))
	complete(service)
	require(service.wallet.balance == 100, "A later completed duel cannot earn its own reward")
	service.queue_free()
	await process_frame

func _player_journey() -> void:
	var service = make_service("ui")
	var game = load("res://main.tscn").instantiate()
	game.reward_ads = service
	game.account = Profile.new(file_path("ui-profile"))
	game.wardrobe = Loadout.new(file_path("ui-loadout"))
	game.presentation.language = "pl"
	root.size = Vector2i(720, 1440)
	root.add_child(game)
	for child in game.get_children():
		if child is Timer: child.stop()
	game._choose_faction(0)
	game._begin_attack()
	game.account_battle_seconds = 20.0
	game.gold[1] = 0
	game._check_vaults()
	await settle()
	var panel = game.result_overlay.find_child("DuelRewardedAd", true, false)
	require(panel != null and not panel.watch.disabled and service.provider.load_count == 0, "Ordinary result lacks a voluntary untouched ad offer")
	require(service.wallet.balance == 10 and panel.duel_earned.text.begins_with("+10"), "The actual victory screen does not display and award 10 shards")
	var gold: Array = game.gold.duplicate()
	var xp: int = game.account.total_xp
	panel.watch.pressed.emit()
	complete(service)
	require(service.wallet.balance == 60 and panel.watch.disabled and game.gold == gold and game.account.total_xp == xp, "Ad button changes battle gold/XP or fails to update the saved wallet")
	for language in ["pl", "en"]:
		game._change_language(language)
		# Results retain their own scene language; verify the actual ad panel copy.
		panel._refresh()
		for dimensions in [Vector2i(540, 960), Vector2i(720, 1440), Vector2i(1280, 720)]:
			root.size = dimensions
			game.size = Vector2(dimensions)
			await settle()
			require(panel.watch.get_global_rect().position.x >= -0.1 and panel.watch.get_global_rect().end.x <= dimensions.x + 0.1 and panel.watch.size.y >= 56, "Rewarded ad action overflows a phone layout")
			require(game.result_overlay.find_child("MainMenu", true, false) != null, "Result navigation requires watching an ad")
			var navigation: Control = game.result_overlay.find_child("ResultNavigation", true, false)
			require(navigation.get_global_rect().position.y >= 0 and navigation.get_global_rect().end.y <= dimensions.y + 0.1, "Optional advertising pushes result navigation off screen")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game.result_overlay)
	game.result_overlay = null
	await settle()
	game._choose_faction(1)
	game.gold = [950, 950]
	game._begin_attack()
	game.account_battle_seconds = 10.0
	game.gold[0] = 0
	game._check_vaults()
	await settle()
	panel = game.result_overlay.find_child("DuelRewardedAd", true, false)
	require(panel != null and not panel.watch.visible and service.wallet.balance == 65 and panel.duel_earned.text.begins_with("+5"), "A short completed defeat lacks its 5 ad-independent shards")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game.result_overlay)
	game.result_overlay = null
	await settle()
	game.campaign_index = 0
	game.phase = "END"
	game._show_cinematic_result()
	require(game.result_overlay == null and service.provider.load_count == 1, "Campaign can expose or load the ordinary rewarded-ad result")
	game.campaign_index = -1
	game.tutorial_mode = true
	game._show_cinematic_result()
	require(game.result_overlay == null, "Tutorial offers a rewarded ad")
	game.tutorial_mode = false
	game.phase = "SELECT"
	game._show_main_menu()
	game._open_wardrobe()
	service.wallet.balance = int(Skins.data("royal_ash")["price"])
	game.wardrobe_overlay._select_race(0)
	game.wardrobe_overlay._select_skin("royal_ash")
	game.wardrobe_overlay.equip_button.pressed.emit()
	require(service.wallet.balance == 0 and service.wallet.owns("royal_ash") and game._equipped_skin(0) == "royal_ash", "Real costume purchase/equip action loses currency or ownership")
	game.wardrobe_overlay._equip()
	require(service.wallet.balance == 0, "Repeated equip action charges again")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	service.queue_free()
	await process_frame
