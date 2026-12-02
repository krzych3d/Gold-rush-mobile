extends RefCounted
## Rules for Night Without Dawn. State lives in a battle, not in the account.
const L10n = preload("res://scripts/localization.gd")
const RUNE_POSITION := 0.56
const ROOT_GUARD_HP := 85.0
const MIDDAY_FROM := 0.40
const MIDDAY_DRAIN := 3.0
enum RuneResult {UNTESTED, ACCEPTED, WRONG_ROAD, MISSED}

var data: Dictionary
var choices: Dictionary
var flames := 0
var runes_solved := 0
var attempt := RuneResult.UNTESTED
var last_attempt := RuneResult.UNTESTED
var roots_delivered := 0
var decoys := 0

func _init(mission: Dictionary, saved_choices: Dictionary) -> void:
	data = mission
	choices = saved_choices

func copy(pl: String, en: String) -> String:
	return pl if L10n.language == "pl" else en

func prepare(game) -> void:
	if data["id"] == "elf_vigil":
		match str(choices.get("elf_eternity", "")):
			"give_years": game.gold[0] += 120
			"keep_ward": _guard(game, 0, vigil_lane(1), 115.0)
	if data["rule"] == "elf_roots":
		for lane in [1, 2]:
			if lane == 1 and choices.get("elf_wedding") == "leave_name": continue
			_guard(game, 1, lane, ROOT_GUARD_HP)

func _guard(game, side: int, road: int, hp: float) -> void:
	game.guards.append({"side": side, "lane": road, "position": 0.19, "health": hp, "max_health": hp, "shield": 0.0, "cooldown": 0.0})

func vigil_lane(wave: int) -> int:
	var lanes: Array = data.get("vigil_lanes", [])
	return int(lanes[wave - 1]) if wave >= 1 and wave <= lanes.size() else -1

func flood_lane(wave: int) -> int:
	var lanes: Array = data.get("elf_tide", [])
	return int(lanes[wave - 1]) if wave >= 1 and wave <= lanes.size() else -1

func begin_wave(game) -> void:
	if data["rule"] == "elf_runes":
		attempt = RuneResult.UNTESTED
		# Paid units spawn in order of recruitment. Free waves have kind -1;
		# a late recruit on another road cannot replace this messenger.
		for unit in game.units:
			if int(unit["side"]) == 0 and int(unit["kind"]) == 2:
				unit["elf_ritual_messenger"] = true
				break
	if data["rule"] == "elf_roots" and choices.get("elf_wedding") == "carry_name":
		for unit in game.units:
			if int(unit["side"]) == 0 and int(unit["kind"]) == 1:
				unit["speed"] = float(unit["speed"]) * 1.20

func lure_count(game) -> int:
	var sides := 0
	for order in game.orders[0]:
		var road: int = int(order["lane"])
		if road in [0, 2]: sides |= 1 << road
	return (1 if (sides & 1) != 0 else 0) + (1 if (sides & 4) != 0 else 0)

func wedding_ambush(game, refugee: Dictionary) -> void:
	decoys = lure_count(game)
	# Fewer spirits hear the procession when both flanks draw their attention.
	# Two independent flanks are not the same as two troops on one flank.
	var traps := [0, 1, 0] if decoys == 0 else [0, 1] if decoys == 1 else [1]
	refugee["stunned"] = 6.0
	for slot in traps.size():
		game.traps[1].append({"lane": 1, "kind": traps[slot], "slot": slot, "charges": 1, "cooldown": 0.0,
			"fire_time": 0.0, "campaign_ritual": true, "elf_procession_ambush": true})

func solar_phase(wave: int) -> int:
	return posmod(wave - 1, 3)

func solar_boss(boss: Dictionary, wave: int) -> void:
	var phase: int = solar_phase(wave)
	boss["speed"] = [0.020, 0.014, 0.032][phase]
	boss["boss_base_speed"] = boss["speed"]
	boss["capacity"] = [90, 125, 62][phase]

func rune_accepted(road: int, puzzle: int) -> bool:
	var riddles: Array = data.get("runes", [])
	if road < 0 or road > 2 or puzzle < 0 or puzzle >= riddles.size(): return false
	var true_count := 0
	for truth_mask in riddles[puzzle]["roads"]:
		if (int(truth_mask) & (1 << road)) != 0: true_count += 1
	return true_count == 1

func tick(game, dt: float, boss_defeated: bool) -> void:
	if data["rule"] == "elf_runes" and attempt == RuneResult.UNTESTED and runes_solved < int(data["target"]):
		for unit in game.units:
			if bool(unit.get("elf_ritual_messenger", false)) and float(unit["health"]) > 0.0 and float(unit["position"]) >= RUNE_POSITION:
				attempt = RuneResult.ACCEPTED if rune_accepted(int(unit["lane"]), runes_solved) else RuneResult.WRONG_ROAD
				break
	if bool(data.get("elf_sun", false)) and solar_phase(game.wave) == 1 and not boss_defeated:
		var sun_here := false
		for unit in game.units:
			if bool(unit.get("campaign_boss", false)) and float(unit["health"]) > 0.0:
				sun_here = true
				break
		if sun_here:
			for unit in game.units:
				if int(unit["side"]) == 0 and int(unit["lane"]) == 1 and float(unit["position"]) >= MIDDAY_FROM:
					unit["health"] = float(unit["health"]) - MIDDAY_DRAIN * dt

func returned(unit: Dictionary) -> void:
	if data["rule"] == "elf_roots" and int(unit["side"]) == 0 and int(unit["kind"]) == 1:
		roots_delivered += int(unit["carried"])

func settle(game) -> void:
	match str(data["rule"]):
		"elf_vigil":
			var lane: int = vigil_lane(game.wave)
			for guard in game.guards:
				if int(guard["side"]) == 0 and int(guard["lane"]) == lane and float(guard["health"]) > 0.0:
					flames += 1
					break
		"elf_runes":
			last_attempt = attempt if attempt != RuneResult.UNTESTED else RuneResult.MISSED
			if attempt == RuneResult.ACCEPTED: runes_solved += 1
	if bool(data.get("elf_wedding", false)):
		# The procession uses the same road again. Do not layer last wave's
		# ambush underneath the route promised by this wave's decoys.
		for n in range(game.traps[1].size() - 1, -1, -1):
			if bool(game.traps[1][n].get("elf_procession_ambush", false)): game.traps[1].remove_at(n)

func goal_hud(game) -> String:
	var wave: int = game.wave
	var goal: int = int(data["target"])
	match str(data["rule"]):
		"elf_vigil": return copy(" • Ognie %d/%d • chroń linię %d", " • Flames %d/%d • guard lane %d") % [flames, goal, vigil_lane(wave) + 1]
		"elf_runes":
			if runes_solved >= goal: return copy(" • Oba kręgi otwarte", " • Both circles open")
			var clues: Array = data["runes"][runes_solved]["inscription"]
			var status: String = ""
			var outcome := attempt if game.phase == "ATTACK" else last_attempt
			match outcome:
				RuneResult.ACCEPTED: status = " ✓" if game.phase == "ATTACK" else copy(" • poprzedni ✓", " • previous ✓")
				RuneResult.WRONG_ROAD: status = copy(" • zła droga", " • wrong road")
				RuneResult.MISSED: status = copy(" • próba nie dotarła", " • attempt fell short")
			return copy(" • Krąg %d/%d: jeden napis prawdziwy%s\n", " • Circle %d/%d: one true inscription%s\n") % [runes_solved + 1, goal, status] + copy(clues[0], clues[1])
		"elf_roots": return copy(" • Korzenie %d/%d • tylko łup tragarzy", " • Roots %d/%d • hired carriers only") % [roots_delivered, goal]
	if flood_lane(wave) >= 0:
		return copy(" • Pamięć %d/%d • woda: linia %d", " • Memory %d/%d • flood: lane %d") % [game.campaign_delivered, goal, flood_lane(wave) + 1]
	return ""

func board_tint(wave: int) -> Color:
	match str(data["id"]):
		"elf_vigil": return Color(0.76, 0.80, 0.96)
		"elf_drowned_village": return Color(0.71, 0.83, 0.96)
		"elf_birdless_wood": return Color(0.49, 0.62, 0.67)
		"elf_dead_wedding": return Color(0.76, 0.92, 0.85)
		"elf_noon": return [Color(1.00, 0.87, 0.67), Color(1.00, 0.99, 0.72), Color(0.84, 0.61, 0.86)][solar_phase(wave)]
		"elf_white_grove": return Color(0.64, 0.80, 0.66)
		"elf_eternity": return Color(0.82, 0.63, 0.73)
	return Color.WHITE
