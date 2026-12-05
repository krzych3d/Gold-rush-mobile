extends RefCounted
## Quick Play only. Local, explainable baseline before testing any ML model.
const MODES := ["standard", "adaptive", "training", "veteran"]
const TITLES := [["Standard", "Standard"], ["Adaptacyjny", "Adaptive"],
	["Trening", "Training"], ["Weteran", "Veteran"]]
const TIERS := [["Trening", "Training"], ["Standard", "Standard"], ["Weteran", "Veteran"]]

static func chosen_tier(mode: String, rank: int) -> int:
	match mode:
		"training": return 0
		"veteran": return 2
		"adaptive": return clampi(rank, 0, 2)
		_: return 1

static func observe(rank: int, signal_count: int, victory: bool, waves: int, survivor_gold: int) -> Vector2i:
	rank = clampi(rank, 0, 2)
	signal_count = clampi(signal_count, -1, 1)
	# Ignore early quits and don't treat a narrow finish like a blowout.
	if waves < 2:
		return Vector2i(rank, signal_count)
	if survivor_gold < 300:
		return Vector2i(rank, 0)
	var direction: int = 1 if victory else -1
	if signal_count == direction:
		return Vector2i(clampi(rank + direction, 0, 2), 0)
	return Vector2i(rank, direction)
