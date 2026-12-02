extends SceneTree
## Actual deterministic combat plus terminal-gate and old-save coverage.
## --standalone is for isolated content development; CI must use normal mode.
const Chapter = preload("res://scripts/convergence_chapter.gd")
const Rules = preload("res://scripts/convergence_rules.gd")
const Story = preload("res://scripts/story_campaign.gd")
const Runtime = preload("res://scripts/campaign_runtime.gd")
const Game = preload("res://scripts/game.gd")
const Maps = preload("res://scripts/campaign_maps.gd")
const Profile = preload("res://scripts/account_progress.gd")
var failures := PackedStringArray()
var files := PackedStringArray()
var completed_battles := 0
var test_id := Crypto.new().generate_random_bytes(6).hex_encode()

class StandaloneState:
	extends "res://scripts/campaign_runtime.gd"
	var probe
	func _init(i: int, data: Dictionary, choices: Dictionary):
		super(i, data, choices)
		probe = preload("res://scripts/convergence_rules.gd").new(choices)
	func prepare(game) -> void: probe.prepare(game)
	func returned(unit: Dictionary) -> void: probe.returned(unit)
	func victory(_gold: int, _wave: int) -> bool: return probe.won()

class Board:
	extends RefCounted
	const GUARD_HP := 140.0
	var guards := []
	var gold := [1900, 950]

func expect(ok: bool, why: String) -> void:
	if not ok:
		failures.append(why)
		push_error(why)

func _initialize() -> void:
	call_deferred("run")

func path_for(label: String) -> String:
	var path := "user://qa-convergence-" + test_id + "-" + label + ".cfg"
	files.append(path)
	return path

func gate(standalone: bool) -> void:
	var account = Profile.new(path_for("gate"))
	var index: int = Story.index_for_id(Chapter.ID)
	if not standalone:
		expect(index >= 0, "Finale is missing from the actual story registry")
		if index < 0: return
		expect(Story.indices_for_race(4) == [index], "Bonus finale is not a separate fifth volume")
		expect(Story.next_chapter_index(index) == -1, "The final chapter loops or points into a racial story")
		for book in 4:
			expect(Story.indices_for_race(book).size() == 7, "Bonus finale is inflating one race's campaign")
	for mask in 16:
		account.campaign_completed.clear()
		# Duped/non-terminal missions must never count as a completed book.
		account.campaign_completed.append_array(["dwarf_mountain", "dwarf_mountain"])
		for f in 4:
			if mask & (1 << f): account.campaign_completed.append(Chapter.BOOK_FINALS[f])
		var expected := mask == 15
		expect(Chapter.available(account.campaign_completed) == expected, "Wrong four-book gate for mask %d" % mask)
		if not standalone: expect(Story.unlocked(account, index) == expected, "Real gate uses level/XP/shop instead of the four endings")

func profiles() -> void:
	var unions := {}
	var possibilities := {}
	for mask in 64:
		var choices := {"dwarf_refugees": "hidden" if mask & 1 else "open",
			"elf_eternity": "keep_ward" if mask & 2 else "give_years",
			"goblin_last_thread": "rikk_pays" if mask & 4 else "break_ledger",
			"void_keepsake": "names" if mask & 8 else "doors",
			"void_last_witness": "keep_listening" if mask & 16 else "bring_witness",
			"dwarf_oath": "restore" if mask & 32 else "release"}
		var spec: Dictionary = Chapter.resolve(choices)
		var options := PackedStringArray()
		for o in spec["choices"]:
			options.append(o["id"])
			unions[o["id"]] = true
			for key in ["label", "detail", "ending"]:
				expect(o[key].size() == 2 and not str(o[key][0]).is_empty() and not str(o[key][1]).is_empty(), "Missing translated ending")
		expect(options.size() == 2 and options[0] != options[1], "World offered unreachable or duplicate final decisions")
		possibilities[",".join(options)] = true
		var r = Rules.new(choices)
		var ordered := [r.lane_for(0), r.lane_for(1), r.lane_for(2)]
		ordered.sort()
		expect(ordered == [0, 1, 2], "Two correct specialists were sent to the same lane")
		expect(r.lane_for(1) == (0 if mask & 1 else 1), "Dwarven quay not carried forward")
		expect((r.lane_for(0) > r.lane_for(2)) == bool(mask & 2), "Elven choice did not change the remaining lanes")
		var justice: bool = bool(mask & 16) or (bool(mask & 8) and bool(mask & 32))
		var covenant: bool = bool(mask & 4) or (not bool(mask & 16) and not bool(mask & 8))
		expect(options.has("justice") == justice and options.has("covenant") == covenant, "An ending ignores who can witness or relieve the watch")
		var board := Board.new()
		r.prepare(board)
		r.prepare(board)
		expect(board.guards.size() == (1 if mask & 4 else 0), "Map did not yield exactly one defender")
		if not board.guards.is_empty(): expect(board.guards[0]["lane"] == r.lane_for(2), "Map defender was placed on the wrong approach")
		expect(board.gold[0] == (1900 if mask & 4 else 2010), "The workshop's 110 gold was duplicated or not given")
		# Invalid roles, an enemy, empty/friendly scouts, wrong lane and duplicates.
		for role in [-2, -1, 3]:
			r.returned({"side": 0, "kind": role, "lane": r.lane_for(0), "carried": 15})
		for role in 3:
			r.returned({"side": 1, "kind": role, "lane": r.lane_for(role), "carried": 15})
			r.returned({"side": 0, "kind": role, "lane": r.lane_for(role), "carried": 0})
			r.returned({"side": 0, "kind": role, "lane": (r.lane_for(role) + 1) % 3, "carried": 99})
		expect(r.count() == 0 and not r.won(), "An enemy, free, empty or misrouted return forged a seal")
		for role in [2, 1, 1, 0]:
			r.returned({"side": 0, "kind": role, "lane": r.lane_for(role), "carried": 1})
			if role != 0: expect(not r.won(), "Duplicate seal forged victory")
		expect(r.won() and r.count() == 3 and "3/3" in r.hud(true) and "3/3" in r.hud(false), "Three returns didn't open both HUDs")
	expect(unions.size() == 4 and possibilities.size() == 4, "Not all four endpoints and all four alternative pairs are reachable")
	expect(Chapter.MISSIONS[0]["choices"].size() == 4, "Resolving a save changed the static voice bank")
	var inherited: Dictionary = Chapter.resolve({Chapter.DECISION: "justice"})
	var recognised := false
	for option in inherited["choices"]:
		if option["id"] == "justice": recognised = true
	expect(recognised and Chapter.resolve({})["choices"].size() == 2, "Incomplete old history cannot view its recorded ending")

func fight(standalone: bool, choices: Dictionary, policy: String, seed_value: int, tag: String, save_ending := false) -> void:
	var g = Game.new()
	var idx: int = Story.index_for_id(Chapter.ID)
	if standalone: idx = Story.index_for_id("goblin_last_thread") # same five waves; use only the shared live battlefield in this mode
	if idx < 0:
		g.free()
		return
	var cfg := path_for(tag)
	var data: Dictionary = Chapter.resolve(choices)
	g.account = Profile.new(cfg)
	g.account.campaign_completed = PackedStringArray(Chapter.BOOK_FINALS)
	g.account.campaign_choices = choices.duplicate()
	g.account_match_id = "qa-" + tag
	g.campaign_index = idx
	g.campaign_state = StandaloneState.new(idx, data, choices) if standalone else Runtime.new(idx, data, choices)
	var r = g.campaign_state.probe if standalone else g.campaign_state.get("convergence")
	if r == null:
		expect(false, "Integrated runtime lacks the convergence rule")
		g.free()
		return
	g.campaign_map_art = true
	for lane in 3: g.campaign_path_speed[lane] = 2.0 * g.WORLD_HALF_LENGTH / Maps.road_length(idx, lane)
	g.selected_race = int(data["race"])
	g.bot_race = int(data["enemy"])
	g.gold = [int(data["gold"]), 950]
	g.phase = "PREP"
	g.rng.seed = seed_value
	g.campaign_state.prepare(g)
	if not standalone: expect("0/3" in g._campaign_hud(), "Live HUD hides the route clue before buying troops")
	while g.phase != "END" and g.wave <= int(data["waves"]):
		if policy != "wait":
			# Spend on one of every required role before buying extra protection.
			for role in 3:
				if r.needs(role): g.purchase_unit(0, r.lane_for(role), role, 300)
			for role in 3:
				if r.needs(role): g.purchase_unit(0, r.lane_for(role), role if policy == "pairs" else (2 if role == 1 else 1), 300)
		g._bot_prepare()
		g.phase = "ATTACK"
		g.account_wave_active = true
		g.launch_wave()
		for tick in 1200:
			g._simulate(0.05)
			if g.phase == "END" or g.units.is_empty(): break
		if g.phase != "END": g._end_wave()
	expect(g.campaign_won == (policy != "wait"), "Live battle %s seed %d: unexpected result; seals %d/3, wave %d" % [tag, seed_value, r.count(), g.wave])
	if save_ending and not standalone and g.campaign_won:
		var wanted := str(data["choices"][0]["id"])
		expect(g.campaign_choice_pending, "A new victory skipped the final decision")
		var illegal := "mortals" if wanted == "justice" else "justice"
		g._choose_campaign_ending(illegal)
		expect(g.campaign_choice_pending and not g.account.campaign_choices.has(Chapter.DECISION), "Forged an ending this history did not earn")
		g._choose_campaign_ending(wanted)
		var restored = Profile.new(cfg)
		expect(restored.campaign_completed.has(Chapter.ID) and restored.campaign_choices.get(Chapter.DECISION, "") == wanted, "Real first clear did not persist its earned ending")
		var xp: int = restored.total_xp
		var replay: Dictionary = restored.claim_campaign(Chapter.ID, g.wave, maxf(1, g.account_battle_seconds), 3, Chapter.DECISION, illegal)
		var again = Profile.new(cfg)
		expect(replay.get("gained", -1) == 0 and again.total_xp == xp and again.campaign_choices.get(Chapter.DECISION, "") == wanted, "Replay paid XP twice or rewrote the world")
	completed_battles += 1
	g.free()

func run() -> void:
	var standalone := "--standalone" in OS.get_cmdline_user_args()
	gate(standalone)
	profiles()
	var histories := [{"dwarf_refugees": "open", "dwarf_oath": "restore", "elf_eternity": "give_years", "goblin_last_thread": "rikk_pays", "void_keepsake": "names", "void_last_witness": "keep_listening"},
		{"dwarf_refugees": "hidden", "dwarf_oath": "release", "elf_eternity": "keep_ward", "goblin_last_thread": "break_ledger", "void_keepsake": "names", "void_last_witness": "bring_witness"}]
	for h in histories.size():
		for seed_value in [13, 1701, 971]:
			for policy in ["pairs", "convoy", "wait"]:
				var tag := "%d-%d-%s" % [h, seed_value, policy]
				fight(standalone, histories[h], policy, seed_value, tag, seed_value == 13 and policy == "pairs")
	expect(completed_battles == 18, "At least one battle failed before returning a result")
	for path in files:
		for suffix in ["", ".bak", ".pending"]:
			if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)
	if failures.is_empty():
		print("Convergence finale PASSED: 16 gate masks, 64 complete histories, 4 reachable endings, 18 seeded real battles" + (" (standalone hooks)" if standalone else ", first-clear and replay persistence"))
	quit(0 if failures.is_empty() else 1)
