extends RefCounted
## Pure, seed-independent seal puzzle. Role indices match the live recruitment cards.
## A seal is earned on a surviving carrier's return, never on clicking a card.
const RUNNER := 0
const CARRIER := 1
const SABOTEUR := 2
const ROLES := [["Zwiadowca", "Runner"], ["Tragarz", "Carrier"], ["Sabotażysta", "Saboteur"]]
var _choices: Dictionary
var _routes := PackedInt32Array([-1, -1, -1])
var _seal_mask := 0
var _prepared := false

func _init(saved_choices: Dictionary = {}) -> void:
	_choices = saved_choices.duplicate()
	# The quay was built at the public gate, or in Borin's tunnels.
	_routes[CARRIER] = 0 if _choices.get("dwarf_refugees", "") == "hidden" else 1
	var other: Array = [0, 1, 2]
	other.erase(_routes[CARRIER])
	# Released years light the first open shore. A ward keeps the last lit instead.
	var late: bool = _choices.get("elf_eternity", "") == "keep_ward"
	_routes[RUNNER] = int(other[1 if late else 0])
	_routes[SABOTEUR] = int(other[0 if late else 1])

func lane_for(kind: int) -> int:
	return _routes[kind] if kind >= RUNNER and kind <= SABOTEUR else -1

func needs(kind: int) -> bool:
	return kind >= RUNNER and kind <= SABOTEUR and (_seal_mask & (1 << kind)) == 0

func count() -> int:
	return int(not needs(RUNNER)) + int(not needs(CARRIER)) + int(not needs(SABOTEUR))

func won() -> bool:
	return _seal_mask == 7

func prepare(game) -> void:
	if _prepared: return
	_prepared = true
	match str(_choices.get("goblin_last_thread", "")):
		"rikk_pays":
			# The map survives, not Rikk. An ordinary ally watches its marked road.
			game.guards.append({"side": 0, "lane": lane_for(SABOTEUR), "position": 0.19,
				"health": game.GUARD_HP, "max_health": game.GUARD_HP, "shield": 0.0, "cooldown": 0.0})
		"break_ledger":
			# No map or guard; a working goblin workshop funds one extra saboteur.
			game.gold[0] += 110

func returned(unit: Dictionary) -> void:
	var kind := int(unit.get("kind", -1))
	if int(unit.get("side", -1)) != 0 or int(unit.get("carried", 0)) <= 0 or not needs(kind): return
	if int(unit.get("lane", -1)) == lane_for(kind):
		_seal_mask |= 1 << kind

func guide(pl: bool) -> String:
	var quay := str(lane_for(CARRIER) + 1)
	var late: bool = _choices.get("elf_eternity", "") == "keep_ward"
	# These two clues determine a unique permutation without exposing a solution key.
	if pl:
		return "Tragarz niesie blat na linię %s, gdzie jest nabrzeże. Z dwóch pozostałych linii zwiadowca wybiera tę o %s numerze. Sabotażysta ma klucz do ostatniej. Wyślij ich w dowolnej kolejności; każdy musi wrócić z co najmniej jedną monetą." % [quay, "wyższym" if late else "niższym"]
	return "The carrier takes the tabletop to the quay on lane %s. Of the two other lanes, the runner takes the %s number. The saboteur has the key to the remaining lane. Send them in any order; each must return with at least one coin." % [quay, "higher" if late else "lower"]

func hud(pl: bool) -> String:
	var quay := lane_for(CARRIER) + 1
	var late: bool = _choices.get("elf_eternity", "") == "keep_ward"
	var flags := PackedStringArray()
	for k in 3: flags.append("" if needs(k) else "✓")
	var relative := ("wyższa" if late else "niższa") if pl else ("higher" if late else "lower")
	# Keep the quay number legible even after its carrier returned: the other
	# two routes are computed relative to it, not to the unfinished seals.
	if pl: return "Pieczęcie %d/3 • tragarz %d%s / zwiad: %s%s / sab.: reszta%s" % [count(), quay, flags[CARRIER], relative, flags[RUNNER], flags[SABOTEUR]]
	return "Seals %d/3 • carrier %d%s / runner: %s%s / sab.: other%s" % [count(), quay, flags[CARRIER], relative, flags[RUNNER], flags[SABOTEUR]]
