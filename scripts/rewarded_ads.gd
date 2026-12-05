extends Node
## Survives scene changes. Only a completed ordinary duel can authorize an ad.
signal changed
signal fullscreen_changed(showing: bool)
const Wallet = preload("res://scripts/account_wallet.gd")
const Provider = preload("res://scripts/native_rewarded_provider.gd")
const MIN_BATTLE_SECONDS := 15.0
var wallet = Wallet.new()
var duel_account
var provider
var eligible_match := ""
var state := "idle"
var current_token := ""
var receipts: Dictionary = {}
var loading_seconds := 0.0
var privacy_busy := false
var privacy_status := "idle"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if provider == null: provider = Provider.new()
	add_child(provider)
	provider.loaded.connect(_on_loaded)
	provider.shown.connect(_on_shown)
	provider.earned.connect(_on_earned)
	provider.closed.connect(_on_closed)
	provider.failed.connect(_on_failed)
	provider.privacy_closed.connect(_on_privacy_closed)

func register_result(match_id: String, ordinary_duel: bool, finished_waves: int, battle_seconds: float, account_status: String) -> bool:
	if not ordinary_duel or not Wallet.valid_match_id(match_id) or finished_waves < 1 or battle_seconds < MIN_BATTLE_SECONDS or account_status != "saved":
		return false
	if state in ["loading", "showing"]:
		return false
	eligible_match = match_id
	if state != "pending_save":
		state = "claimed" if match_id in wallet.rewarded_matches else "idle"
	changed.emit()
	return true

func supported() -> bool:
	return is_instance_valid(provider) and provider.supported()

func ad_availability() -> String:
	return provider.availability if is_instance_valid(provider) and provider is Provider else "unavailable"

func bind_duel_account(account, old_selection: Dictionary = {}) -> void:
	duel_account = account
	wallet.migrate_inventory(account, old_selection)
	settle_duel_payouts()

func settle_duel_payouts() -> void:
	if duel_account == null:
		return
	for match_id in duel_account.pending_duel_shards.keys():
		var payout: int = int(duel_account.pending_duel_shards[match_id])
		if wallet.claim_duel_reward(match_id, payout) in ["saved", "already_claimed"]:
			# The wallet keeps its receipt. A restart can replay an older saved
			# journal safely until the next normal account save removes it.
			duel_account.pending_duel_shards.erase(match_id)

func duel_payout(match_id: String) -> int:
	return int(wallet.duel_rewards.get(match_id, 0))

func pending_duel_payout(match_id: String) -> int:
	return int(duel_account.pending_duel_shards.get(match_id, 0)) if duel_account != null else 0

func has_unsaved_rewards() -> bool:
	return state == "pending_save" or (duel_account != null and not duel_account.pending_duel_shards.is_empty())

func request_reward(match_id: String) -> bool:
	if state == "pending_save":
		retry_pending()
		return false
	if match_id != eligible_match or not supported() or not wallet.can_reward(match_id) or state in ["loading", "showing"] or privacy_busy:
		return false
	_prune_receipts()
	current_token = Crypto.new().generate_random_bytes(16).hex_encode()
	receipts[current_token] = {"match": match_id, "shown": false, "earned": false, "saved": false, "failed": false, "closed_at": 0}
	state = "loading"
	set_process(true)
	loading_seconds = 0.0
	changed.emit()
	provider.load_ad(current_token)
	return true

func _on_loaded(token: String) -> void:
	if token != current_token or state != "loading" or eligible_match.is_empty():
		provider.cancel(token)
		return
	if _has_pending() or not wallet.can_reward(eligible_match):
		provider.cancel(token)
		state = _settled_state()
		set_process(false)
		changed.emit()
		return
	# This particular request was authorized by an explicit result-screen tap.
	receipts[token]["shown"] = true
	state = "showing"
	set_process(false)
	fullscreen_changed.emit(true)
	changed.emit()
	provider.show_ad(token)

func _on_shown(token: String) -> void:
	if token == current_token and state == "showing": changed.emit()

func _on_earned(token: String) -> void:
	if not receipts.has(token) or not receipts[token]["shown"] or receipts[token]["earned"] or receipts[token]["failed"]:
		return
	var receipt: Dictionary = receipts[token]
	if int(receipt["closed_at"]) > 0 and Time.get_ticks_msec() - int(receipt["closed_at"]) > 120000:
		return
	receipt["earned"] = true
	_save_reward(token)

func _save_reward(token: String) -> void:
	var receipt: Dictionary = receipts[token]
	var result: String = wallet.claim_ad_reward(str(receipt["match"]))
	receipt["saved"] = result in ["saved", "already_claimed"]
	if state not in ["loading", "showing"]:
		state = _settled_state()
	changed.emit()

func _has_pending() -> bool:
	for receipt in receipts.values():
		if receipt["earned"] and not receipt["saved"]: return true
	return false

func _settled_state(fallback: String = "idle") -> String:
	if _has_pending(): return "pending_save"
	return "claimed" if eligible_match in wallet.rewarded_matches else fallback

func retry_pending() -> void:
	settle_duel_payouts()
	for token in receipts:
		if receipts[token]["earned"] and not receipts[token]["saved"]:
			_save_reward(token)
	changed.emit()

func _on_closed(token: String) -> void:
	if not receipts.has(token): return
	receipts[token]["closed_at"] = Time.get_ticks_msec()
	if token == current_token:
		state = _settled_state("skipped")
		set_process(false)
		fullscreen_changed.emit(false)
		changed.emit()

func _on_failed(token: String, _stage: String) -> void:
	if not receipts.has(token): return
	receipts[token]["failed"] = true
	receipts[token]["closed_at"] = Time.get_ticks_msec()
	if token != current_token: return
	state = _settled_state("unavailable")
	set_process(false)
	fullscreen_changed.emit(false)
	changed.emit()

func leave_result(match_id: String) -> void:
	if match_id != eligible_match: return
	eligible_match = ""
	if state == "loading":
		provider.cancel(current_token)
		if receipts.has(current_token): receipts[current_token]["closed_at"] = Time.get_ticks_msec()
		state = "idle"
		set_process(false)
	changed.emit()

func _prune_receipts() -> void:
	for token in receipts.keys():
		var receipt: Dictionary = receipts[token]
		if receipt["earned"] and not receipt["saved"]: continue
		if token != current_token and int(receipt["closed_at"]) > 0 and Time.get_ticks_msec() - int(receipt["closed_at"]) > 120000:
			receipts.erase(token)

func _process(delta: float) -> void:
	if state != "loading": return
	loading_seconds += delta
	if loading_seconds >= 90.0:
		provider.cancel(current_token)
		_on_failed(current_token, "timeout")

func show_privacy_options() -> void:
	if not supported() or state in ["loading", "showing"] or privacy_busy: return
	privacy_busy = true
	privacy_status = "loading"
	provider.privacy()
	changed.emit()

func _on_privacy_closed(success: bool) -> void:
	privacy_busy = false
	privacy_status = "updated" if success else "failed"
	changed.emit()
