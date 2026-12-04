extends RefCounted
## Persistent cosmetic currency. Never read by the battle simulator.
signal changed
const Skins = preload("res://scripts/unit_skins.gd")
const AD_REWARD := 50
const DUEL_WIN_REWARD := 10
const DUEL_LOSS_REWARD := 5
const MAX_BALANCE := 1000000000
const HISTORY_LIMIT := 256
const INVENTORY_POLICY := 1
const BATTLEFIELD_POLICY := 1
const QUICK_PLAY_PRICES := {"void": 120}
var config_path := "user://account_wallet.cfg"
var balance := 0
var rewarded_matches := PackedStringArray()
var duel_rewards: Dictionary = {}
var owned_skins := PackedStringArray()
var inventory_policy := 0
var owned_battlefields := PackedStringArray()
var battlefield_policy := 0
var primary_valid := false
var load_failed := false

func _init(path: String = "user://account_wallet.cfg") -> void:
	config_path = path
	primary_valid = _load_file(path)
	if not primary_valid:
		var recovered: bool = _load_file(path + ".bak")
		load_failed = not recovered and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"))

func _load_file(path: String) -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value("wallet", "version", 0) != 1:
		return false
	var amount = config.get_value("wallet", "balance", -1)
	var claims = config.get_value("wallet", "rewarded_matches", PackedStringArray())
	var duel_claims = config.get_value("wallet", "duel_rewards", {})
	var skins = config.get_value("wallet", "owned_skins", PackedStringArray())
	var policy = config.get_value("wallet", "inventory_policy", 0)
	var battlefields = config.get_value("wallet", "owned_battlefields", PackedStringArray())
	var board_policy = config.get_value("wallet", "battlefield_policy", 0)
	if not policy is int or policy < 0 or policy > INVENTORY_POLICY: return false
	if not board_policy is int or board_policy < 0 or board_policy > BATTLEFIELD_POLICY:
		return false
	if not battlefields is PackedStringArray or battlefields.size() > 64:
		return false
	if not amount is int or amount < 0 or amount > MAX_BALANCE:
		return false
	if not claims is PackedStringArray or claims.size() > HISTORY_LIMIT or not skins is PackedStringArray or skins.size() > 64:
		return false
	if not duel_claims is Dictionary or duel_claims.size() > HISTORY_LIMIT:
		return false
	for id in duel_claims:
		if not id is String or not valid_match_id(id) or not valid_duel_reward(duel_claims[id]):
			return false
	for id in claims:
		if not valid_match_id(id): return false
	for id in skins:
		if id.length() > 100 or id.is_empty(): return false
	for id in battlefields:
		if id.is_empty() or id.length() > 64: return false
	balance = amount
	rewarded_matches = claims
	duel_rewards = duel_claims
	owned_skins = skins
	inventory_policy = policy
	owned_battlefields = battlefields
	battlefield_policy = board_policy
	return true

static func valid_match_id(id: String) -> bool:
	return id.length() == 32 and id.is_valid_hex_number(false)

static func valid_duel_reward(amount: Variant) -> bool:
	return amount is int and amount in [DUEL_WIN_REWARD, DUEL_LOSS_REWARD]

func owns(id: String) -> bool:
	return id in owned_skins

func migrate_inventory(account, old_selection: Dictionary = {}) -> bool:
	if inventory_policy >= INVENTORY_POLICY:
		return true
	if account == null or account.load_failed or load_failed:
		return false
	var previous := owned_skins.duplicate()
	for id in Skins.legacy_unlocks(account, old_selection):
		if not owns(id):
			owned_skins.append(id)
	inventory_policy = INVENTORY_POLICY
	if owned_skins.size() > 64 or not _save():
		inventory_policy = 0
		owned_skins = previous
		return false
	changed.emit()
	return true

static func battlefield_price(id: String) -> int:
	return int(QUICK_PLAY_PRICES.get(id, 0))

func owns_battlefield(id: String) -> bool:
	return id in owned_battlefields

func migrate_battlefields(saved_selection: String) -> bool:
	if battlefield_policy >= BATTLEFIELD_POLICY:
		return true
	if load_failed:
		return false
	var previous := owned_battlefields.duplicate()
	# Previously free maps have no unlock history. Keep a saved paid-map choice
	# without charging, but do not grant it to a new/default profile.
	if battlefield_price(saved_selection) > 0 and not owns_battlefield(saved_selection):
		owned_battlefields.append(saved_selection)
	battlefield_policy = BATTLEFIELD_POLICY
	if owned_battlefields.size() > 64 or not _save():
		battlefield_policy = 0
		owned_battlefields = previous
		return false
	changed.emit()
	return true

func buy_battlefield(id: String) -> String:
	var price := battlefield_price(id)
	if price <= 0:
		return "locked"
	if owns_battlefield(id):
		return "already_owned"
	if load_failed or owned_battlefields.size() >= 64:
		return "save_failed"
	if balance < price:
		return "insufficient"
	var before := balance
	var previous := owned_battlefields.duplicate()
	balance -= price
	owned_battlefields.append(id)
	# Ownership and debit must survive the same atomic write.
	if not _save():
		balance = before
		owned_battlefields = previous
		return "save_failed"
	changed.emit()
	return "saved"

func can_reward(match_id: String) -> bool:
	return not load_failed and valid_match_id(match_id) and match_id not in rewarded_matches and balance <= MAX_BALANCE - AD_REWARD

func claim_ad_reward(match_id: String) -> String:
	# Only RewardedAds calls this after an authorized native reward callback.
	if match_id in rewarded_matches:
		return "already_claimed"
	if not can_reward(match_id):
		return "ineligible"
	var before: int = balance
	var history: PackedStringArray = rewarded_matches.duplicate()
	balance += AD_REWARD
	rewarded_matches.append(match_id)
	while rewarded_matches.size() > HISTORY_LIMIT: rewarded_matches.remove_at(0)
	if not _save():
		balance = before
		rewarded_matches = history
		return "save_failed"
	changed.emit()
	return "saved"

func claim_duel_reward(match_id: String, amount: int) -> String:
	if not valid_match_id(match_id) or not valid_duel_reward(amount):
		return "ineligible"
	if duel_rewards.has(match_id):
		return "already_claimed"
	if load_failed:
		return "save_failed"
	if balance > MAX_BALANCE - amount:
		return "wallet_full"
	var before := balance
	var history := duel_rewards.duplicate()
	balance += amount
	duel_rewards[match_id] = amount
	while duel_rewards.size() > HISTORY_LIMIT:
		duel_rewards.erase(duel_rewards.keys()[0])
	if not _save():
		balance = before
		duel_rewards = history
		return "save_failed"
	changed.emit()
	return "saved"

func buy_skin(id: String, account) -> String:
	if owns(id):
		return "already_owned"
	var data: Dictionary = Skins.data(id)
	var price: int = int(data.get("price", 0))
	if data["id"] != id or price <= 0 or not account.race_unlocked(int(data["races"][0])):
		return "locked"
	if balance < price:
		return "insufficient"
	var before: int = balance
	var previous: PackedStringArray = owned_skins.duplicate()
	balance -= price
	owned_skins.append(id)
	# The debit and ownership share one atomic write; a failed purchase is free.
	if not _save():
		balance = before
		owned_skins = previous
		return "save_failed"
	changed.emit()
	return "saved"

func _save() -> bool:
	if load_failed:
		return false
	var config := ConfigFile.new()
	config.set_value("wallet", "version", 1)
	config.set_value("wallet", "balance", balance)
	config.set_value("wallet", "rewarded_matches", rewarded_matches)
	config.set_value("wallet", "duel_rewards", duel_rewards)
	config.set_value("wallet", "owned_skins", owned_skins)
	config.set_value("wallet", "inventory_policy", inventory_policy)
	config.set_value("wallet", "owned_battlefields", owned_battlefields)
	config.set_value("wallet", "battlefield_policy", battlefield_policy)
	var pending: String = config_path + ".pending"
	if config.save(pending) != OK:
		return false
	if primary_valid and FileAccess.file_exists(config_path):
		if DirAccess.copy_absolute(config_path, config_path + ".bak") != OK:
			DirAccess.remove_absolute(pending)
			return false
	if DirAccess.rename_absolute(pending, config_path) != OK:
		DirAccess.remove_absolute(pending)
		return false
	primary_valid = true
	return true
