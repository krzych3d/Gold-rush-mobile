extends SceneTree
## Real 20Hz battles with deterministic seeds; no simulated victory injection.
const Game = preload("res://scripts/game.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
const Maps = preload("res://scripts/campaign_maps.gd")
var results: Array = []
var failed := false

func _initialize() -> void:
	call_deferred("run")

func play(chapter: int, policy: String, seed_value: int) -> Dictionary:
	var game = Game.new()
	var data: Dictionary = Story.MISSIONS[chapter]
	game.campaign_index = chapter
	game.campaign_state = Runtime.new(chapter, data, {"dwarf_refugees": "open"})
	game.campaign_map_art = true
	for path in 3:
		game.campaign_path_speed[path] = 2.0 * game.WORLD_HALF_LENGTH / Maps.road_length(chapter, path)
	game.account = game.AccountProgress.new("user://campaign-playthrough.cfg")
	game.account_match_id = "qa-campaign-playthrough"
	game.selected_race = int(data["race"])
	game.bot_race = int(data["enemy"])
	game.phase = "PREP"
	game.gold = [int(data["gold"]), 950]
	game.rng.seed = seed_value
	game.campaign_state.prepare(game)
	while game.phase != "END" and game.wave <= int(data["waves"]):
		if policy in ["seal_teams", "seal_convoy"]:
			var seal = game.campaign_state.convergence
			for r in 3:
				if seal.needs(r): game.purchase_unit(0, seal.lane_for(r), r, 300)
			for r in 3:
				if seal.needs(r):
					var support: int = r if policy == "seal_teams" else 2 if r == 1 else 1
					game.purchase_unit(0, seal.lane_for(r), support, 300)
		elif policy == "boss_strike":
			var path: int = game.campaign_state.boss_lane(game.wave)
			game.purchase_trap(0, path, 1, 300)
			for _n in 2: game.purchase_guard(0, path, 300)
			for _n in 3: game.purchase_unit(0, path, 2, 300)
		elif policy in ["vigil_garrison", "vigil_towers"]:
			var path: int = game.campaign_state.elf.vigil_lane(game.wave)
			game.purchase_guard(0, path, 380)
			game.purchase_trap(0, path, 2, 370)
			if policy == "vigil_garrison":
				game.purchase_guard(0, path, 350)
				game.purchase_trap(0, path, 0, 350)
			else:
				game.purchase_trap(0, path, 2, 350)
				game.purchase_trap(0, path, 1, 350)
		elif policy in ["rune_convoy", "rune_cover"]:
			# Deduce from plaque truth masks, as the live HUD asks the player to.
			for path in 3:
				if not game.campaign_state.elf.rune_accepted(path, game.campaign_state.elf.runes_solved): continue
				game.purchase_unit(0, path, 2, 330)
				game.purchase_unit(0, path, 1 if policy == "rune_convoy" else 2, 330)
				if policy == "rune_cover": game.purchase_guard(0, path, 400)
				break
		elif policy in ["wedding_reeds", "wedding_advance"]:
			for path in [0, 2]:
				game.purchase_unit(0, path, 2 if policy == "wedding_reeds" else 0, 300)
				if policy == "wedding_reeds": game.purchase_guard(0, path, 450)
			if policy == "wedding_advance": game.purchase_training(0, 450)
		elif policy in ["root_caravan", "root_feint"]:
			var path: int = 0 if policy == "root_caravan" else game.weakest_lane(1)
			game.activate_ability(0, 650)
			for _n in (3 if policy == "root_caravan" else 2): game.purchase_unit(0, path, 1, 300)
			game.purchase_unit(0, path, 2, 360)
			if policy == "root_feint": game.purchase_unit(0, (path + 1) % 3, 1, 360)
		elif policy in ["three_couriers", "three_escorts"]:
			for path in 3:
				if game.campaign_state.needs_witness(path):
					game.purchase_unit(0, path, 0 if policy == "three_couriers" else 2, 300)
					game.purchase_unit(0, path, 1, 300)
		elif policy in ["heist_convoy", "heist_rush"]:
			var path: int = game.campaign_state.artifact_lane(game.wave)
			for _n in 2:
				game.purchase_unit(0, path, 2 if policy == "heist_convoy" else 0, 300)
			for _n in 2:
				game.purchase_unit(0, path, 1, 300)
		elif policy in ["escort_saboteurs", "escort_convoy"]:
			# Read the same announced route a player sees in the PREP HUD.
			var path: int = game.campaign_state.boss_lane(game.wave)
			for _n in (3 if policy == "escort_saboteurs" else 2):
				game.purchase_unit(0, path, 2, 300)
			for _n in 2:
				game.purchase_unit(0, path, 1 if policy == "escort_convoy" else 0, 300)
		elif policy != "wait":
			game.prepare_strategy(0, policy)
		game._bot_prepare()
		if game.phase == "END": break
		game.phase = "ATTACK"
		game.account_wave_active = true
		game.launch_wave()
		for _step in 1200:
			game._simulate(0.05)
			if game.phase == "END" or game.units.is_empty(): break
		if game.phase != "END": game._end_wave()
	var result := {"chapter": chapter + 1, "policy": policy, "seed": seed_value, "won": game.campaign_won, "wave": game.wave,
		"gold": game.gold[0], "delivered": game.campaign_delivered, "rescued": game.campaign_state.rescued,
		"boss_hp": game.campaign_state.boss_health, "spent": game.campaign_state.spent}
	if game.campaign_state.rule() in ["heist", "undying"]:
		result["artifact"] = game.campaign_state.artifact_state
		result["rebirths"] = game.campaign_state.rebirths
	game.free()
	return result

func run() -> void:
	for chapter in Story.MISSIONS.size():
		for seed_value in [13, 1701, 971]:
			var wins := 0
			var policies: Array = ["save", "rush", "turrets", "guards", "mixed", "adaptive"]
			var data: Dictionary = Story.MISSIONS[chapter]
			match str(data.get("rule", "")):
				"elf_vigil": policies.append_array(["vigil_garrison", "vigil_towers", "wait"])
				"elf_runes": policies.append_array(["rune_convoy", "rune_cover", "wait"])
				"elf_roots": policies.append_array(["root_caravan", "root_feint", "wait"])
			if bool(data.get("elf_wedding", false)): policies.append_array(["wedding_reeds", "wedding_advance", "wait"])
			if str(data.get("id", "")) == "elf_eternity": policies.append("boss_strike")
			if str(Story.MISSIONS[chapter].get("rule", "")) == "witnesses": policies.append_array(["three_couriers", "three_escorts", "wait"])
			if str(Story.MISSIONS[chapter].get("rule", "")) == "convergence": policies.append_array(["seal_teams", "seal_convoy"])
			if str(Story.MISSIONS[chapter].get("rule", "")) == "boss" or bool(Story.MISSIONS[chapter].get("vanishing_roads", false)): policies.append("boss_strike")
			if str(Story.MISSIONS[chapter].get("rule", "")) == "escort": policies.append_array(["escort_saboteurs", "escort_convoy"])
			if str(Story.MISSIONS[chapter].get("rule", "")) == "heist": policies.append_array(["heist_convoy", "heist_rush", "wait"])
			for policy in policies:
				var result: Dictionary = play(chapter, policy, seed_value)
				results.append(result)
				if result["won"]: wins += 1
				if policy == "wait" and result["won"]:
					failed = true
					push_error("A paid-raider objective can be completed by idle free waves")
			print("Chapter %d seed %d: %d/%d strategies succeeded" % [chapter + 1, seed_value, wins, policies.size()])
			if wins < 2:
				failed = true
				push_error("Fewer than two viable strategies: chapter %d seed %d" % [chapter + 1, seed_value])
	var path := "user://campaign-playthrough.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--report="): path = argument.trim_prefix("--report=")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"battles": results, "passed": not failed}, "\t"))
	file.close()
	for suffix in ["", ".bak", ".pending"]:
		DirAccess.remove_absolute("user://campaign-playthrough.cfg" + suffix)
	if not failed: print("Campaign playthrough PASSED: all %d chapters, three seeds, at least two viable strategies per chapter/seed" % Story.MISSIONS.size())
	quit(1 if failed else 0)
