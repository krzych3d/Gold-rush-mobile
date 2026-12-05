extends "res://ci/balance_tournament.gd"
## Small counter-balanced Tier check. One seed by default; not player UX data.

func run() -> void:
	game = Game.new()
	var counts: Array[float] = [0.0, 0.0, 0.0]
	var results: Array = [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
	var sessions := 0
	var seed_values := [1701]
	if "--full" in OS.get_cmdline_user_args(): seed_values.append_array([9187, 5503])
	for seed_value in seed_values:
		for player in 4:
			for rival in 4:
				for opponent in ["mixed", "adaptive", "guards"]:
					sessions += 1
					for tier in 3:
						reset(player, rival, seed_value)
						game.quick_tier_at_start = tier
						while game.phase != "END" and game.wave <= 24:
							game.prepare_strategy(0, opponent)
							game._bot_prepare()
							game.phase = "ATTACK"
							game.launch_wave()
							for _tick in 1200:
								game._simulate(0.05)
								if game.phase == "END" or game.units.is_empty(): break
							if game.phase != "END": game._end_wave()
						if game.phase != "END": timed_out += 1
						var outcome: int = 0 if game.gold[0] > game.gold[1] else 2 if game.gold[0] < game.gold[1] else 1
						results[tier][outcome] += 1
						counts[tier] += 1.0 if outcome == 2 else 0.5 if outcome == 1 else 0.0
	print("Quick difficulty: %d fights, bot points %s, player win/draw/loss %s, timeouts=%d" % [sessions * 3, str(counts), str(results), timed_out])
	var monotone: bool = counts[0] < counts[1] and counts[1] < counts[2]
	game.free()
	quit(0 if monotone and timed_out == 0 else 1)
