extends RefCounted
## Per-battle state. No campaign modifiers ever enter balance_rules.gd.
const ElfTrial = preload("res://scripts/elf_trial.gd")
const FieldDispatch = preload("res://scripts/campaign_field_dispatch.gd")
var elf: ElfTrial
var mission: Dictionary
var index := -1
var spent := 0
var rescued := 0
var lost := 0
var boss_health := 0.0
var boss_max := 0.0
var boss_defeated := false
var boss_enraged := false
var wave_damage := 0.0
var choices: Dictionary = {}
var convergence = null
var artifact_state := "vault"
var rebirths := 0
var next_ancestors: Array = []
var ancestors_spawned := 0
var battle_seconds := 0.0
var witness_mask := 0
var clock_rewound := false

func lane_open(path: int, wave: int = 1) -> bool:
	if bool(mission.get("vanishing_roads", false)) and path < clampi(wave - 1, 0, 2): return false
	return path in mission.get("lanes", [0, 1, 2])

func close_lost_roads(game) -> void:
	if not bool(mission.get("vanishing_roads", false)): return
	# Evacuate both sides' fixed defences as the bank goes under. Nothing
	# fights or remains visible on a road that the game says no longer exists.
	for i in range(game.guards.size() - 1, -1, -1):
		if not lane_open(int(game.guards[i]["lane"]), game.wave): game.guards.remove_at(i)
	for side in 2:
		for i in range(game.traps[side].size() - 1, -1, -1):
			if not lane_open(int(game.traps[side][i]["lane"]), game.wave): game.traps[side].remove_at(i)

func witness_count() -> int:
	var count := 0
	for path in 3:
		if (witness_mask & (1 << path)) != 0: count += 1
	return count

func needs_witness(path: int) -> bool:
	return (witness_mask & (1 << path)) == 0

func _init(mission_index: int, data: Dictionary, saved_choices: Dictionary = {}) -> void:
	index = mission_index
	mission = data
	choices = saved_choices.duplicate()
	if rule() == "convergence":
		convergence = preload("res://scripts/convergence_rules.gd").new(saved_choices)
	if str(data.get("id", "")).begins_with("elf_"): elf = ElfTrial.new(data, choices)
	boss_max = float(data.get("boss_hp", 0))
	if str(data.get("id", "")) == "dwarf_throne":
		boss_max += 80.0 if choices.get("dwarf_refugees", "") == "open" else -60.0 if choices.get("dwarf_refugees", "") == "hidden" else 0.0
	if bool(data.get("vanishing_roads", false)) and choices.get("void_keepsake", "") == "names":
		boss_max = maxf(1, boss_max - 100)
	boss_health = boss_max

func rule() -> String:
	return str(mission.get("rule", ""))

func boss_lane(wave: int) -> int:
	if bool(mission.get("elf_wedding", false)): return 1
	return clampi(wave - 1, 0, 2) if bool(mission.get("vanishing_roads", false)) else (wave - 1) % 3

func danger_lane(wave: int) -> int:
	if bool(mission.get("vanishing_roads", false)): return -1
	if rule() in ["siege", "collapse"] and wave >= 2:
		return (wave - 2) % 3
	return -1

func enemy_multiplier() -> float:
	return 1.0 + minf(0.8, float(spent / 100) * 0.08) if rule() == "debt" else 1.0

func record_spending(amount: int) -> void:
	spent += maxi(0, amount)

func artifact_lane(wave: int = 1) -> int:
	var start := clampi(int(mission.get("artifact_lane", 1)), 0, 2)
	return posmod(start + wave - 1, 3) if bool(mission.get("rotate_artifact", false)) else start

func take_artifact(unit: Dictionary, wave: int = 1) -> void:
	if rule() == "heist" and artifact_state == "vault" and int(unit["side"]) == 0 and int(unit["lane"]) == artifact_lane(wave) and int(unit["kind"]) >= 0:
		unit["campaign_artifact"] = true
		artifact_state = "carried"

func try_rebirth(actor: Dictionary, wave: int, guard: bool = false) -> bool:
	if rule() != "undying" or int(actor.get("campaign_rebirth_wave", -1)) == wave:
		return false
	actor["campaign_rebirth_wave"] = wave
	actor["campaign_rising"] = 2.0
	actor["max_health"] = maxf(1.0, float(actor["max_health"]) * 0.60)
	actor["health"] = actor["max_health"]
	actor["hit_time"] = 0.0
	actor["attack_time"] = 0.0
	for event in ["hit", "attack"]:
		actor.erase(event + "_pose_age")
		actor.erase(event + "_pose_duration")
	if guard:
		actor["cooldown"] = maxf(2.0, float(actor.get("cooldown", 0.0)))
		actor["shield"] = 0.0
	else:
		actor["speed"] = float(actor["speed"]) * 0.80
		actor["capacity"] = maxi(1, int(float(actor["capacity"]) * 0.70))
		actor["stunned"] = maxf(2.0, float(actor.get("stunned", 0.0)))
		actor["blocked"] = false
	rebirths += 1
	return true

func _allied_guard(game, path: int) -> void:
	game.guards.append({"side": 0, "lane": path, "position": 0.19, "health": game.GUARD_HP, "max_health": game.GUARD_HP, "shield": 0.0, "cooldown": 0.0})

func prepare(game) -> void:
	if convergence != null: convergence.prepare(game)
	if elf != null: elf.prepare(game)
	game.gold[0] -= int(mission.get("entry_tithe", 0))
	if str(mission.get("id", "")) == "void_old_uniform":
		match str(choices.get("goblin_last_thread", "")):
			"rikk_pays": _allied_guard(game, 1)
			"break_ledger": game.gold[1] -= 120
	if bool(mission.get("vanishing_roads", false)) and choices.get("void_keepsake", "") == "doors":
		for path in [1, 2]: _allied_guard(game, path)
	if mission.has("lanes"): game.lane = int(mission["lanes"][0])
	if rule() == "treasury":
		game.gold[1] = int(mission["target"])
		# A finite, marked treasury: no purchases/interest or returning enemy loot
		# may consume or replenish the coins the objective asks the player to steal.
		for path in 3:
			game.guards.append({"side": 1, "lane": path, "position": 0.19, "health": 75.0, "max_health": 75.0, "shield": 0.0, "cooldown": 0.0})
	if str(mission.get("id", "")) == "dwarf_throne" and choices.get("dwarf_refugees", "") == "open":
		for path in 3:
			game.guards.append({"side": 0, "lane": path, "position": 0.19, "health": game.GUARD_HP, "max_health": game.GUARD_HP, "shield": 0.0, "cooldown": 0.0})

	FieldDispatch.attach(game, self, FieldDispatch)

func begin_wave(game) -> void:
	if elf != null: elf.begin_wave(game)
	# Only the normal marching army changes; an escorted civilian keeps their own stats.
	if bool(mission.get("fragile_raiders", false)) or bool(mission.get("changed_tools", false)):
		for unit in game.units:
			if int(unit["side"]) != 0: continue
			if bool(mission.get("fragile_raiders", false)):
				unit["max_health"] = float(unit["max_health"]) * 0.88
				unit["health"] = unit["max_health"]
			if int(unit["kind"]) == 1 and bool(mission.get("changed_tools", false)):
				unit["capacity"] = maxi(1, int(float(unit["capacity"]) * 0.75))
	if bool(mission.get("ancestors", false)):
		var returning: Array = next_ancestors.duplicate(true)
		next_ancestors.clear()
		for entry in returning:
			game._spawn(1, int(entry["lane"]), int(entry["kind"]), -0.10 - float(ancestors_spawned % 4) * 0.04)
			var revenant: Dictionary = game.units.back()
			revenant["campaign_ancestor"] = true
			revenant["health"] = float(revenant["health"]) * 0.65
			revenant["max_health"] = revenant["health"]
			revenant["speed"] = float(revenant["speed"]) * 0.85
			ancestors_spawned += 1
	if rule() == "treasury":
		for enemy in game.units:
			if int(enemy["side"]) == 1: enemy["capacity"] = 0
	if rule() == "escort":
		var path: int = boss_lane(game.wave)
		game._spawn(0, path, 1, 0.96)
		var refugee: Dictionary = game.units.back()
		refugee["campaign_refugee"] = true
		refugee["returning"] = true
		refugee["health"] = 110.0
		refugee["max_health"] = 110.0
		refugee["speed"] = 0.024
		refugee["capacity"] = 0
		refugee["stunned"] = 10.0
		# The final decision lives on when this crossing is played again; no
		# other faction's escort and no first playthrough receive these effects.
		if str(mission.get("id", "")) == "void_ferry":
			match str(choices.get("void_last_witness", "")):
				"keep_listening": refugee["stunned"] = 6.0
				"bring_witness":
					refugee["max_health"] = 135.0
					refugee["health"] = refugee["max_health"]
		# The threatened road is marked during PREP, before the group sets out.
		# These ritual snares also trigger on escorted returning units.
		if elf != null and bool(mission.get("elf_wedding", false)):
			elf.wedding_ambush(game, refugee)
		else:
			for slot in 3:
				game.traps[1].append({"lane": path, "kind": 1 if slot == 1 else 0, "slot": slot, "charges": game.Rules.free_units(game.wave) + 2, "cooldown": 0.0, "fire_time": 0.0, "campaign_ritual": true})
	if boss_max > 0.0 and not boss_defeated:
		game._spawn(1, boss_lane(game.wave), 1, 0.02)
		var boss: Dictionary = game.units.back()
		boss["campaign_boss"] = true
		boss["health"] = boss_health
		boss["max_health"] = boss_max
		boss["capacity"] = 90
		boss["speed"] = 0.020
		boss["boss_base_speed"] = 0.020
		if elf != null and bool(mission.get("elf_sun", false)): elf.solar_boss(boss, game.wave)
	if mission.has("rewind_at") and not clock_rewound:
		for unit in game.units: unit["gate_start"] = float(unit["position"])

func tick(game, dt: float) -> void:
	if elf != null: elf.tick(game, dt, boss_defeated)
	battle_seconds += maxf(0, dt)
	if not clock_rewound and mission.has("rewind_at") and battle_seconds >= float(mission["rewind_at"]):
		clock_rewound = true
		for unit in game.units:
			if bool(unit["returning"]) or not unit.has("gate_start"): continue
			unit["position"] = float(unit["gate_start"])
			unit["previous_position"] = unit["position"]
			unit["blocked"] = false
	if rule() == "undying":
		for actor in game.units + game.guards:
			if actor.has("campaign_rising"):
				actor["campaign_rising"] = maxf(0.0, float(actor["campaign_rising"]) - dt)
	var danger: int = danger_lane(game.wave)
	for unit in game.units:
		if bool(unit.get("campaign_boss", false)):
			boss_health = maxf(0.0, float(unit["health"]))
			if boss_health <= boss_max * 0.5:
				boss_enraged = true
				unit["speed"] = float(unit["boss_base_speed"]) * 1.35
		if rule() == "collapse" and int(unit["lane"]) == danger and float(unit["position"]) >= 0.0:
			unit["health"] = float(unit["health"]) - 5.0 * dt
	if rule() == "collapse":
		for guard in game.guards:
			if int(guard["lane"]) == danger:
				guard["health"] = float(guard["health"]) - 5.0 * dt

func fallen(unit: Dictionary) -> void:
	if bool(mission.get("ancestors", false)) and int(unit.get("side", 0)) == 1 and not bool(unit.get("campaign_boss", false)) and not bool(unit.get("campaign_ancestor", false)) and next_ancestors.size() < 4:
		next_ancestors.append({"lane": int(unit["lane"]), "kind": clampi(int(unit.get("kind", 0)), 0, 2)})
	if bool(unit.get("campaign_artifact", false)):
		artifact_state = "vault"
	if bool(unit.get("campaign_boss", false)) and not boss_defeated:
		boss_health = 0.0
		boss_defeated = true
	if bool(unit.get("campaign_refugee", false)):
		lost += 1

func returned(unit: Dictionary) -> void:
	if convergence != null: convergence.returned(unit)
	if elf != null: elf.returned(unit)
	if rule() == "witnesses" and int(unit["side"]) == 0 and int(unit.get("kind", -1)) >= 0 and int(unit.get("carried", 0)) > 0:
		witness_mask |= 1 << clampi(int(unit["lane"]), 0, 2)
	if bool(unit.get("campaign_artifact", false)) and int(unit["side"]) == 0:
		artifact_state = "delivered"
	if bool(unit.get("campaign_refugee", false)):
		rescued += 1
	if bool(unit.get("campaign_boss", false)):
		boss_health = maxf(0.0, float(unit["health"]))

func settle(game) -> void:
	if elf != null: elf.settle(game)
	# Save surviving boss wounds before the simulator removes timed-out units.
	for unit in game.units:
		if bool(unit.get("campaign_artifact", false)):
			artifact_state = "vault"
		if bool(unit.get("campaign_boss", false)):
			boss_health = maxf(0.0, float(unit["health"]))
		if bool(unit.get("campaign_refugee", false)):
			lost += 1

func victory(delivered: int, wave: int) -> bool:
	if convergence != null: return convergence.won()
	match rule():
		"elf_vigil": return elf.flames >= int(mission["target"]) and wave >= int(mission["waves"])
		"elf_runes": return elf.runes_solved >= int(mission["target"])
		"elf_roots": return elf.roots_delivered >= int(mission["target"])
		"witnesses": return witness_count() == 3
		"treasury": return delivered >= int(mission["target"])
		"heist": return artifact_state == "delivered"
		"escort": return rescued >= int(mission["target"])
		"boss": return boss_defeated
		"siege", "collapse": return boss_defeated and delivered >= int(mission["target"])
	var target: int = int(mission["target"])
	return delivered >= target if target > 0 else wave >= int(mission["waves"])

func impossible(wave: int) -> bool:
	if rule() == "elf_runes": return elf.runes_solved + int(mission["waves"]) - wave < int(mission["target"])
	return rule() == "escort" and rescued + int(mission["waves"]) - wave < int(mission["target"])

func stars(game) -> int:
	var rating := 1
	if int(game.gold[0]) >= int(mission["gold"]) / 2:
		rating += 1
	var optional: bool = game.wave < int(mission["waves"]) if int(mission["target"]) > 0 or boss_max > 0 else int(game.gold[0]) >= 1000
	if rule() == "elf_vigil":
		optional = elf.flames == int(mission["waves"])
	elif rule() == "escort":
		optional = lost == 0
	elif rule() == "debt":
		optional = spent <= 600
	if optional:
		rating += 1
	return rating
