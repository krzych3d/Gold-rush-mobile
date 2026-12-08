extends RefCounted
## Device-local account progression; battle stats never depend on account level.
signal changed
const QuickDuel = preload("res://scripts/quick_duel_difficulty.gd")
const Wallet = preload("res://scripts/account_wallet.gd")
const MAX_LEVEL := 20
const UNLOCK_LEVELS := [1, 1, 5, 10]
const MATCH_WIN_XP := 50
const MATCH_LOSS_XP := 25
const WAVE_XP := 20
const MAX_REWARDED_WAVES := 20
const HISTORY_LIMIT := 64
const PENDING_SHARD_LIMIT := 1024
var config_path := "user://account_progress.cfg"
var total_xp := 0
var claimed_matches := PackedStringArray()
var pending_duel_shards: Dictionary = {}
var campaign_completed := PackedStringArray()
var campaign_stars: Dictionary = {}
var campaign_choices: Dictionary = {}
var campaign_last_mission := ""
var adaptive_rank := 1
var adaptive_signal := 0
var primary_valid := false
var load_failed := false

func _init(path: String = "user://account_progress.cfg") -> void:
	config_path = path
	if path.is_empty(): return
	primary_valid = _load_file(config_path)
	if not primary_valid:
		var restored: bool = _load_file(config_path + ".bak")
		# Preserve unreadable saves instead of silently replacing progress with zero.
		load_failed = not restored and (FileAccess.file_exists(config_path) or FileAccess.file_exists(config_path + ".bak"))

static func xp_for_level(value: int) -> int:
	var steps: int = clampi(value, 1, MAX_LEVEL) - 1
	return steps * 100 + 25 * steps * (steps - 1)

func level() -> int:
	return level_for_xp(total_xp)

static func level_for_xp(amount: int) -> int:
	var current := 1
	while current < MAX_LEVEL and amount >= xp_for_level(current + 1):
		current += 1
	return current

func xp_in_level() -> int:
	return total_xp - xp_for_level(level())

func xp_needed() -> int:
	return 0 if level() == MAX_LEVEL else xp_for_level(level() + 1) - xp_for_level(level())

func race_unlocked(race: int) -> bool:
	return race >= 0 and race < UNLOCK_LEVELS.size() and level() >= UNLOCK_LEVELS[race]

func _load_file(path: String) -> bool:
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value("account", "version", 0) != 1:
		return false
	var value = config.get_value("account", "total_xp", -1)
	var history = config.get_value("account", "claimed_matches", PackedStringArray())
	if not value is int or value < 0 or value > xp_for_level(MAX_LEVEL):
		return false
	if not history is PackedStringArray or history.size() > HISTORY_LIMIT:
		return false
	for match_id in history:
		if match_id.is_empty() or match_id.length() > 128:
			return false
	var payouts = config.get_value("account", "pending_duel_shards", {})
	if not payouts is Dictionary or payouts.size() > PENDING_SHARD_LIMIT:
		return false
	for match_id in payouts:
		if not match_id is String or not Wallet.valid_match_id(match_id) or not Wallet.valid_duel_reward(payouts[match_id]):
			return false
	var completed = config.get_value("account", "campaign_completed", PackedStringArray())
	if not completed is PackedStringArray or completed.size() > 256:
		return false
	for mission_id in completed:
		if mission_id.is_empty() or mission_id.length() > 100:
			return false
	var ratings = config.get_value("account", "campaign_stars", {})
	var decisions = config.get_value("account", "campaign_choices", {})
	if not ratings is Dictionary or not decisions is Dictionary or ratings.size() > 256 or decisions.size() > 256:
		return false
	for key in ratings:
		if not key is String or key.length() > 100 or not ratings[key] is int or ratings[key] < 1 or ratings[key] > 3:
			return false
	for key in decisions:
		if not key is String or key.length() > 100 or not decisions[key] is String or decisions[key].length() > 100:
			return false
	var last = config.get_value("account", "campaign_last_mission", "")
	if not last is String or last.length() > 100: return false
	campaign_last_mission = last
	var rank = config.get_value("quick_duel", "rank", 1)
	var evidence = config.get_value("quick_duel", "signal", 0)
	adaptive_rank = clampi(rank, 0, 2) if rank is int else 1
	adaptive_signal = clampi(evidence, -1, 1) if evidence is int else 0
	total_xp = value
	claimed_matches = history
	pending_duel_shards = payouts
	campaign_completed = completed
	campaign_stars = ratings
	campaign_choices = decisions
	return true

func _save() -> bool:
	if config_path.is_empty() or load_failed:
		return false
	var config := ConfigFile.new()
	config.set_value("account", "version", 1)
	config.set_value("account", "total_xp", total_xp)
	config.set_value("account", "claimed_matches", claimed_matches)
	config.set_value("account", "pending_duel_shards", pending_duel_shards)
	config.set_value("account", "campaign_completed", campaign_completed)
	config.set_value("account", "campaign_stars", campaign_stars)
	config.set_value("account", "campaign_choices", campaign_choices)
	config.set_value("account", "campaign_last_mission", campaign_last_mission)
	config.set_value("quick_duel", "rank", adaptive_rank)
	config.set_value("quick_duel", "signal", adaptive_signal)
	var temporary: String = config_path + ".pending"
	if config.save(temporary) != OK:
		return false
	if primary_valid and FileAccess.file_exists(config_path):
		if DirAccess.copy_absolute(config_path, config_path + ".bak") != OK:
			DirAccess.remove_absolute(temporary)
			return false
	# Rename on the same filesystem prevents a partially written primary save.
	if DirAccess.rename_absolute(temporary, config_path) != OK:
		DirAccess.remove_absolute(temporary)
		return false
	primary_valid = true
	return true

func remember_campaign(mission_id: String) -> bool:
	if mission_id.is_empty() or mission_id.length() > 100: return false
	var previous: String = campaign_last_mission
	campaign_last_mission = mission_id
	if not _save():
		campaign_last_mission = previous
		return false
	return true

func claim_match(match_id: String, victory: bool, finished_waves: int, battle_seconds: float, shards: int = 0, adaptive_gold: int = -1) -> Dictionary:
	var before: int = level()
	var result := {"gained": 0, "before_level": before, "level": before, "before_xp": total_xp, "after_xp": total_xp, "unlocked": [], "status": "ineligible"}
	if match_id.is_empty() or match_id.length() > 128 or finished_waves < 1 or battle_seconds <= 0.0:
		return result
	if shards != 0 and (not Wallet.valid_match_id(match_id) or not Wallet.valid_duel_reward(shards)):
		return result
	if claimed_matches.has(match_id):
		result["status"] = "already_claimed"
		return result
	if shards > 0 and pending_duel_shards.size() >= PENDING_SHARD_LIMIT:
		result["status"] = "save_failed"
		return result
	var old_xp: int = total_xp
	var old_history: PackedStringArray = claimed_matches.duplicate()
	var old_adaptive := Vector2i(adaptive_rank, adaptive_signal)
	if adaptive_gold >= 0:
		var next := QuickDuel.observe(adaptive_rank, adaptive_signal, victory, finished_waves, adaptive_gold)
		adaptive_rank = next.x
		adaptive_signal = next.y
	var earned: int = (MATCH_WIN_XP if victory else MATCH_LOSS_XP) + WAVE_XP * clampi(finished_waves, 0, MAX_REWARDED_WAVES)
	total_xp = mini(xp_for_level(MAX_LEVEL), total_xp + earned)
	claimed_matches.append(match_id)
	if shards > 0:
		pending_duel_shards[match_id] = shards
	while claimed_matches.size() > HISTORY_LIMIT:
		claimed_matches.remove_at(0)
	if not _save():
		total_xp = old_xp
		claimed_matches = old_history
		adaptive_rank = old_adaptive.x
		adaptive_signal = old_adaptive.y
		if shards > 0:
			pending_duel_shards.erase(match_id)
		result["status"] = "save_failed"
		return result
	result["status"] = "saved"
	result["gained"] = total_xp - old_xp
	result["earned"] = earned
	result["level"] = level()
	result["before_xp"] = old_xp
	result["after_xp"] = total_xp
	result["match_id"] = match_id
	for race in UNLOCK_LEVELS.size():
		if UNLOCK_LEVELS[race] > before and UNLOCK_LEVELS[race] <= level():
			result["unlocked"].append(race)
	changed.emit()
	return result


func claim_campaign(mission_id: String, finished_waves: int, battle_seconds: float, rating: int = 1, decision_key: String = "", decision_value: String = "") -> Dictionary:
	# Completion and XP share the same atomic account save. Replays grant no XP.
	if mission_id.is_empty() or mission_id.length() > 100 or campaign_completed.size() >= 256:
		return {"status": "ineligible", "gained": 0}
	if decision_key.length() > 100 or decision_value.length() > 100 or decision_key.is_empty() != decision_value.is_empty():
		return {"status": "ineligible", "gained": 0}
	var old_stars: Dictionary = campaign_stars.duplicate()
	var old_choices: Dictionary = campaign_choices.duplicate()
	campaign_stars[mission_id] = maxi(int(campaign_stars.get(mission_id, 1)), clampi(rating, 1, 3))
	# First decisions are canon; replays cannot rewrite later chapters.
	if not decision_key.is_empty() and not campaign_choices.has(decision_key):
		campaign_choices[decision_key] = decision_value
	if campaign_completed.has(mission_id):
		if not _save():
			campaign_stars = old_stars
			campaign_choices = old_choices
			return {"status": "save_failed", "gained": 0}
		return {"status": "already_completed", "gained": 0}
	campaign_completed.append(mission_id)
	var reward: Dictionary = claim_match("campaign:" + mission_id, true, finished_waves, battle_seconds)
	if reward.get("status") != "saved":
		campaign_completed.remove_at(campaign_completed.size() - 1)
		campaign_stars = old_stars
		campaign_choices = old_choices
	return reward
