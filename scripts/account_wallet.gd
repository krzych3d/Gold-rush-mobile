extends RefCounted
## Persistent cosmetic currency. Never read by the battle simulator.
signal changed
const Skins = preload("res://scripts/unit_skins.gd")
const AD_REWARD := 50
const MAX_BALANCE := 1000000000
const HISTORY_LIMIT := 256
var config_path := "user://account_wallet.cfg"
var balance := 0
var rewarded_matches := PackedStringArray()
var owned_skins := PackedStringArray()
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
	var skins = config.get_value("wallet", "owned_skins", PackedStringArray())
	if not amount is int or amount < 0 or amount > MAX_BALANCE:
		return false
	if not claims is PackedStringArray or claims.size() > HISTORY_LIMIT or not skins is PackedStringArray or skins.size() > 64:
		return false
	for id in claims:
		if not valid_match_id(id): return false
	for id in skins:
		if id.length() > 100 or id.is_empty(): return false
	balance = amount
	rewarded_matches = claims
	owned_skins = skins
	return true

static func valid_match_id(id: String) -> bool:
	return id.length() == 32 and id.is_valid_hex_number(false)

func owns(id: String) -> bool:
	return id in owned_skins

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
	config.set_value("wallet", "owned_skins", owned_skins)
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
