extends SceneTree
const Profile = preload("res://scripts/account_progress.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
const Skins = preload("res://scripts/unit_skins.gd")
const Loadout = preload("res://scripts/cosmetic_loadout.gd")
var failures: Array[String] = []
var prefix := "user://qa-auto-save-" + Crypto.new().generate_random_bytes(6).hex_encode()
func _initialize() -> void: call_deferred("run")
func require(value: bool, reason: String) -> void:
	if not value:
		failures.append(reason)
		push_error(reason)
func run() -> void:
	var account = Profile.new(prefix + "account")
	require(not account.has_method("recovery_code") and not account.has_method("restore_recovery_code"), "A shareable recovery code can still unlock races")
	account.claim_campaign("dwarf_bells", 3, 80, 3)
	account.claim_campaign("dwarf_sons", 4, 90, 2, "dwarf_refugees", "open")
	var wallet = Wallet.new(prefix + "wallet")
	wallet.balance = int(Skins.data("royal_ash")["price"])
	wallet.buy_skin("royal_ash", account)
	var wardrobe = Loadout.new(prefix + "wardrobe")
	wardrobe.equip(0, "royal_ash", account, wallet)
	var restored = Profile.new(prefix + "account")
	var restored_wallet = Wallet.new(prefix + "wallet")
	var restored_wardrobe = Loadout.new(prefix + "wardrobe")
	require(restored.total_xp == account.total_xp and restored.campaign_stars == account.campaign_stars and restored.campaign_choices == account.campaign_choices, "Automatic account reload loses XP, stars or decisions")
	require(restored_wallet.balance == 0 and restored_wallet.owns("royal_ash") and restored_wardrobe.equipped(0, restored, restored_wallet) == "royal_ash", "Automatic reload loses a purchased costume or wallet")
	var game = load("res://main.tscn").instantiate()
	game.account = restored
	root.add_child(game)
	game._show_settings()
	for _frame in 5: await process_frame
	require(game.settings_overlay.find_child("AutomaticProgressStorage", true, false) != null, "Settings do not explain automatic saving")
	for obsolete in ["CopyRecoveryCode", "RestoreAccountCode", "RestoreAccountProgress", "AccountRecoveryCode"]:
		require(game.settings_overlay.find_child(obsolete, true, false) == null, "Settings still expose transferable progress codes")
	game._change_language("en")
	for _frame in 5: await process_frame
	require(game.settings_overlay.find_child("AutomaticProgressStorage", true, false) != null, "Automatic-saving UI is missing in English")
	await preload("res://ci/drain_game_audio.gd").free_game(self, game)
	for key in ["account", "wallet", "wardrobe"]:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(prefix + key + suffix): DirAccess.remove_absolute(prefix + key + suffix)
	print("Progress storage PASSED: automatic reload of XP, campaign, choices, purchased cosmetics and wallet; transferable codes removed in PL/EN" if failures.is_empty() else "Progress storage FAILED")
	quit(0 if failures.is_empty() else 1)
