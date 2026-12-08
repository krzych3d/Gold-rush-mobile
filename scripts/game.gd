extends Control

## Presentation notifications; the simulation has already committed the outcome
## before emitting battle_concluded. Neither listener may decide who won.
signal battle_finale_started
signal battle_concluded(outcome: String, is_campaign: bool)
const L10n = preload("res://scripts/localization.gd")
const Pose = preload("res://scripts/unit_animation.gd")
const Skins = preload("res://scripts/unit_skins.gd")
const CosmeticLoadout = preload("res://scripts/cosmetic_loadout.gd")
const WardrobeScreen = preload("res://scripts/wardrobe_screen.gd")
const LocalizedCard = preload("res://scripts/localized_card.gd")

const AnimationGallery = preload("res://scripts/animation_gallery.gd")
const OrnateHUD = preload("res://scripts/ornate_hud.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const BattlePresentation = preload("res://scripts/battle_presentation.gd")
const Battlefields = preload("res://scripts/battlefields.gd")
const AccountWallet = preload("res://scripts/account_wallet.gd")
const BATTLE_SCENERY = preload("res://assets/ui/lobby/epic_vault_menu.png")
var battle_shell: Control
const CinematicOutcome = preload("res://scripts/cinematic_outcome.gd")
const MatchMusic = preload("res://scripts/match_music.gd")
const StoryVoice = preload("res://scripts/story_voice.gd")
const FinaleCue = preload("res://scripts/battle_finale_cue.gd")
const FinaleReveal = preload("res://scripts/battle_finale_reveal.gd")
const FINALE_RISK_GOLD := 175
const LobbyScreen = preload("res://scripts/lobby_screen.gd")
const QuickDuel = preload("res://scripts/quick_duel_difficulty.gd")
const MobileSettings = preload("res://scripts/mobile_settings.gd")
const AccountProgress = preload("res://scripts/account_progress.gd")
const Catalog = preload("res://scripts/game_catalog.gd")
const Rules = preload("res://scripts/balance_rules.gd")
const TutorialCoach = preload("res://scripts/tutorial_coach.gd")
const WaveLedger = preload("res://scripts/wave_ledger.gd")
const WaveSummaryPanel = preload("res://scripts/wave_summary_panel.gd")
const StoryCampaign = preload("res://scripts/story_campaign.gd")
const CampaignMaps = preload("res://scripts/campaign_maps.gd")
const CampaignRuntime = preload("res://scripts/campaign_runtime.gd")
var campaign_state
var campaign_choice_pending := false
var campaign_won := false
var campaign_unsaved_choice := ""
var campaign_map_art := false
var campaign_path_speed: Array[float] = [1.0, 1.0, 1.0]
var campaign_index := -1
var campaign_delivered := 0
var campaign_overlay: Control
const CAMPAIGN_MENU_META := "vault_wars_open_campaign"
const CAMPAIGN_LAUNCH_META := "vault_wars_launch_chapter"
var tutorial_mode := false
var tutorial_coach
var tutorial_session: Control
const VAULT_TIER_ART = [
	preload("res://assets/epic/story/vault_tier_1.tres"),
	preload("res://assets/epic/story/vault_tier_2.tres"),
	preload("res://assets/epic/story/vault_tier_3.tres"),
	preload("res://assets/epic/story/vault_tier_4.tres"),
	preload("res://assets/epic/story/vault_tier_5.tres")
]
const MAX_WAVES := 999
const RACE_NAMES := ["DWARVES", "GOBLINS", "ELVES", "VOIDBORN"]
const RACE_ART_PREFIX := ["dwarf", "goblin", "elf", ""]
const RACE_DESCRIPTIONS := ["Krasnoludy: 24% odsetek i +25% PŻ najeźdźców", "Gobliny: 18% odsetek, +20% tempa i +5% pojemności", "Elfy: 18% odsetek, +10% PŻ i +5% pojemności", "Voidborn: 18% odsetek, +5% tempa i +8% pojemności"]
const RACE_COLORS := [Color("d7a85c"), Color("78c978"), Color("a6dfff"), Color("ba8aff")]
const PREP_TIME := 30.0
const ATTACK_TIME := 60.0
const SIM_STEP := 0.05 # 20Hz gameplay, independent from visual interpolation.
const COSTS = Rules.COSTS
const LOOTS = Rules.LOOTS
const HP = Rules.HP
const SPEED = Rules.SPEED
const TRAP_COSTS = Rules.TRAP_COSTS
const GUARD_COST = Rules.GUARD_COST
const GUARD_HP = Rules.GUARD_HP
const ABILITY_COST = Rules.ABILITY_COST
const RAID_COST = Rules.RAID_COST
const BANK_BASE_COST = Rules.BANK_BASE_COST
const BANK_STEP_COST = Rules.BANK_STEP_COST
const TRAP_DAMAGE = Rules.TRAP_DAMAGE
const TRAP_CHARGES = Rules.TRAP_CHARGES

var presentation = MobileSettings.new()
var account = AccountProgress.new()
var wardrobe = CosmeticLoadout.new()
var reward_ads
var wardrobe_overlay: Control
var skin_atlases: Dictionary = {}
var modern_atlases: Dictionary = {}
var account_match_id := ""
var account_battle_seconds := 0.0
var account_compressed_seconds := 0.0
var battle_speed := 1
var account_finished_waves := 0
var account_wave_active := false
var account_reward: Dictionary = {}
var pending_account_reward: Dictionary = {}
const PENDING_REWARD_META := "vault_wars_pending_reward_visual"
var codex_overlay: Control
var settings_overlay: Control
var wave_ledger = WaveLedger.new()
var last_wave_summary: Dictionary = {}
var duel_end_pressure := 0
var wave_summary_overlay: Control

var selected_race := 0
var bot_race := 1
var quick_mode_at_start := "standard"
var quick_tier_at_start := 1
var bot_bank_level := 0
var bot_raid_boost := 0
var bot_ability_used := false
# Public history from the previous wave; the bot never reads queued player orders.
var previous_raids: Array = [[0, 0, 0], [0, 0, 0]]
var previous_kinds: Array = [[0, 0, 0], [0, 0, 0]]
var wave := 1
var phase := "SELECT"
var remaining := PREP_TIME
var gold := [1000, 1000]
var interest_last := [0, 0]
var bank_level := 0
var invest_button: Button
var raid_button: Button
var raid_boost := 0
var victory_reason := ""
var lane := 1
var orders: Array = [[], []]
var traps: Array = [[], []]
var units: Array = []
var guards: Array = []
var guard_button: Button
var ability_button: Button
var ability_used := false
const ABILITY_NAMES := ["IRON WALL", "GOBLIN FRENZY", "MOON BLESSING", "SHADOW STEP"]
var rng := RandomNumberGenerator.new()
var message := "Build your army with coins. Protect your vault!"
var message_key := "Build your army with coins. Protect your vault!"
var message_arguments: Array = []
var hud: Label
var timer_label: Label
var info: Label
var arena: Control
var controls: Array[Button] = []
var visual_time := 0.0
var wave_launch_fx := preload("res://scripts/wave_launch_fx.gd").new()
var goblin_walk_prototype: Texture2D
# Optional separate, foot-aligned 192px PNG strips: idle/walk/attack/hit/carry/deposit/death.
var goblin_action_strips: Dictionary = {}
# 10 imported epic RGBA atlases are now present; trigger a fresh Android build.
# Optional 8x6 high-quality special action sheets. Base art remains playable
# until the validated ZIP has actually been imported into the repository.
var special_animation_atlases: Dictionary = {}
# Voidborn has four independent animated unit roles (guard, runner, carrier, mage).
# Dedicated high-detail variants are loaded after the validated sprite-pack import.
var void_animation_atlases: Dictionary = {}
const GOBLIN_ACTIONS := ["idle", "walk", "attack", "hit", "death", "deposit", "carry"]
const GOBLIN_ACTION_FPS := [5.0, 11.0, 12.0, 12.0, 12.0, 12.0, 11.0]
var menu_music: AudioStreamPlayer # Single score player across the lobby, chronicles and battles.
var battle_score_started := false
var quick_play_score_active := false
var performance_label: Label
var performance_elapsed := 0.0
var render_elapsed := 0.0
var visual_step_elapsed := 0.0 # Since last simulation tick.
# Only rebuild localized card textures/layouts when actual card contents change.
var last_localized_card_signature := ""
var last_epic_lane_skin := -1
var refresh_cost_ms := 0.0
var draw_cost_ms := 0.0
var ui_elapsed := 0.0
var title_label: Label
var race_button: Button
var selection_layer: Control
var faction_cards: Array[PanelContainer] = []
var camera_offset := Vector2.ZERO
var camera_zoom := 1.0
var overview_mode := true
var expanded_map := false
var last_icon_race := -1
var last_icon_skin := ""
var last_ornate_lane := -1
var ornate_ui = OrnateHUD.new()
var original_png_ui := false
var last_original_raid_skin := ""
var gameplay_panel: VBoxContainer
var command_frame: PanelContainer
var battlefield_frame: PanelContainer
var main_menu_button: Button
var map_mode_button: Button
var menu_confirmation: Control
var result_overlay: Control
var finale_cue: PanelContainer
var finale_announced := false
var finale_reveal: Control
var finale_layer: CanvasLayer
var finale_result_panel: Control
var finale_result_process := Node.PROCESS_MODE_INHERIT
var finale_story_voice: StoryVoice
var finale_story_voice_was_paused := false
var main_menu_overlay: Control
var help_overlay: Control
var map_toggle_button: Button
var camera_controls_row: HBoxContainer
# True 2:1 diamond projection: world X/Y become screen diagonal axes.
const ISO_X := Vector2(1.0, 0.0)
const ISO_Y := Vector2(0.0, 1.0)
const WORLD_HALF_LENGTH := 1050.0
var dragging_map := false
var drag_distance := 0.0
var camera_hint: Label
var touch_points: Dictionary = {}
var last_pinch_distance := 0.0
var terrain_details: Array = []
var hit_sparks: Array = []
var trap_bursts: Array = [] # Capped, render-only spike/snare activation events.
var turret_bolts: Array = []
const TRAP_ATLAS: Texture2D = preload("res://assets/epic/story/defenses.webp")
const TRAP_CELL := 384
var trap_card_cache: Dictionary = {}
var unit_card_cache: Dictionary = {}
var ability_card_cache: Dictionary = {}
const ABILITY_ART: Texture2D = preload("res://assets/epic/story/abilities.webp")
const BOWL_ART: Texture2D = preload("res://assets/epic/story/gate_bowl.svg")
const PRINT_ART: Texture2D = preload("res://assets/epic/story/gate_print.svg")
const MEMORY_STONE_ART: Texture2D = preload("res://assets/epic/story/memory_stone.png")
const TRAINING_ART: Texture2D = preload("res://assets/epic/story/training_monument.tres")
var fallen_actors: Array = []
var deposit_actors: Array = []
var pine_texture: Texture2D = preload("res://assets/world/enchanted_pine.svg")
var crystal_texture: Texture2D = preload("res://assets/world/arcane_crystal.svg")
var dwarf_texture: Texture2D = preload("res://assets/world/dwarf_guard.svg")
var goblin_texture: Texture2D = preload("res://assets/world/goblin_raider.svg")
var vault_texture: Texture2D = preload("res://assets/world/royal_vault.svg")
var bridge_texture: Texture2D = preload("res://assets/world/ancient_bridge.svg")
var road_texture: Texture2D = preload("res://assets/world/stone_path.svg")
var elf_texture: Texture2D = preload("res://assets/world/elf_ranger.svg")
var void_texture: Texture2D = preload("res://assets/world/void_assassin.svg")
var waterfall_texture: Texture2D = preload("res://assets/world/waterfall.svg")
var ground_texture: Texture2D = preload("res://assets/world/enchanted_ground.svg")
var valley_texture: Texture2D = preload("res://assets/world/epic_valley.svg")
var epic_battlefield_texture: Texture2D # Loaded by _set_battlefield() before building the arena.
var sprite_dwarf_defender: Texture2D = preload("res://assets/epic/units/dwarf_defender.png")
var sprite_dwarf_carrier: Texture2D = preload("res://assets/epic/units/dwarf_carrier.png")
var sprite_elf_ranger: Texture2D = preload("res://assets/epic/units/elf_ranger.png")
var sprite_arcane_mage: Texture2D = preload("res://assets/epic/units/arcane_mage.png")
var sprite_goblin_raider: Texture2D = preload("res://assets/epic/units/goblin_raider.png")
var sprite_goblin_saboteur: Texture2D = preload("res://assets/epic/units/goblin_saboteur.png")
var sprite_shadow_wolf: Texture2D = preload("res://assets/epic/units/shadow_wolf.png")
var atlas_arcane_mage: Texture2D = preload("res://assets/epic/animations/arcane_mage_sheet.png")
var atlas_dwarf_carrier: Texture2D = preload("res://assets/epic/animations/dwarf_carrier_sheet.png")
var atlas_dwarf_defender: Texture2D = preload("res://assets/epic/animations/dwarf_defender_sheet.png")
var atlas_elf_ranger: Texture2D = preload("res://assets/epic/animations/elf_ranger_sheet.png")
var atlas_goblin_raider: Texture2D = preload("res://assets/epic/animations/goblin_raider_sheet.png")
var atlas_goblin_saboteur: Texture2D = preload("res://assets/epic/animations/goblin_saboteur_sheet.png")
var atlas_shadow_wolf: Texture2D = preload("res://assets/epic/animations/shadow_wolf_sheet.png")
var cliff_texture: Texture2D = preload("res://assets/world/mossy_cliff.svg")
var grove_texture: Texture2D = preload("res://assets/world/moonlit_grove.svg")
var shrine_texture: Texture2D = preload("res://assets/world/ancient_shrine.svg")
var banner_texture: Texture2D = preload("res://assets/world/war_banner.svg")

func _ready() -> void:
	if tutorial_mode:
		# A lesson never consumes scene handoffs, migrates inventory or settles real rewards.
		_set_battlefield(Battlefields.IDS[0], false)
	else:
		if reward_ads == null:
			reward_ads = get_node_or_null("/root/RewardedAds")
		if is_instance_valid(reward_ads):
			reward_ads.bind_duel_account(account, wardrobe.selected)
		if get_tree().has_meta(PENDING_REWARD_META):
			var pending = get_tree().get_meta(PENDING_REWARD_META)
			if pending is Dictionary and int(pending.get("after_xp", -1)) == account.total_xp:
				pending_account_reward = pending.duplicate(true)
			get_tree().remove_meta(PENDING_REWARD_META)
		if OS.has_feature("android"):
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
		var map_wallet = _wallet()
		if map_wallet != null:
			map_wallet.migrate_battlefields(presentation.battlefield)
		if not _set_battlefield(presentation.battlefield, false):
			_set_battlefield(Battlefields.IDS[0], false)
	L10n.set_language(presentation.language)
	_set_message(message_key)
	rng.randomize()
	# Android Back is routed through our overlays rather than quitting the app.
	get_tree().quit_on_go_back = false
	# Optional test atlas: keep the shipping animation when the file is absent.
	if ResourceLoader.exists("res://assets/epic/animations/Obraz ChatGPT 2 lis 2026, 22_37_21.png"):
		goblin_walk_prototype = load("res://assets/epic/animations/Obraz ChatGPT 2 lis 2026, 22_37_21.png") as Texture2D
	for action in GOBLIN_ACTIONS:
		var path: String = "res://assets/epic/animations/goblin_raider_%s.png" % action
		if ResourceLoader.exists(path):
			var strip := load(path) as Texture2D
			if strip != null and strip.get_height() == 192 and strip.get_width() >= 192 and strip.get_width() % 192 == 0:
				goblin_action_strips[action] = strip
	for name in ["goblin_raider", "shadow_wolf", "arcane_mage", "dwarf_defender", "dwarf_carrier", "elf_ranger", "goblin_saboteur"]:
		var special_path: String = "res://assets/epic/animations/%s_special_sheet.png" % name
		if ResourceLoader.exists(special_path):
			var special_tex := load(special_path) as Texture2D
			if special_tex != null and special_tex.get_size() == Vector2(1024, 768):
				special_animation_atlases[name] = special_tex
	for name in ["void_sentinel", "void_stalker", "void_collector", "void_weaver"]:
		var void_path: String = Skins.base_path(name)
		if ResourceLoader.exists(void_path):
			var void_tex := load(void_path) as Texture2D
			if void_tex != null and void_tex.get_size() == Vector2(1024, 768):
				void_animation_atlases[name] = void_tex
	menu_music = AudioStreamPlayer.new()
	menu_music.name = "MatchScore"
	add_child(menu_music)
	# Continue/retry and the return to a chronicle open deferred; don't play
	# a fragment of the lobby track while the new scene is being built.
	var launch_chapter := int(get_tree().get_meta(CAMPAIGN_LAUNCH_META, -1))
	if not tutorial_mode and not get_tree().has_meta(CAMPAIGN_MENU_META) and not StoryCampaign.unlocked(account, launch_chapter):
		_restore_lobby_score()
	original_png_ui = ornate_ui.has_original_art()
	# Functional native Godot HUD. The full-screen concept painting is a style
	# reference only: every control below is a real button with a real handler.
	var backdrop := ColorRect.new()
	backdrop.color = Color("070e1d")
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 2)
	add_child(root)

	var header_frame := PanelContainer.new()
	ornate_ui.panel(header_frame, "hud_bar", 42, 14)
	root.add_child(header_frame)
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 0)
	header_frame.add_child(header)
	var title := Label.new()
	title_label = title
	title.text = "VAULT WARS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(title, 29, Color("ffdc95"))
	var title_plaque := PanelContainer.new()
	title_plaque.name = "IllustratedTitle"
	title_plaque.custom_minimum_size.y = 68
	ornate_ui.panel(title_plaque, "crest", 125, 13)
	header.add_child(title_plaque)
	title_plaque.add_child(title)
	if original_png_ui:
		ornate_ui.original_panel(title_plaque, "title")
		title.text = "" # Title is engraved in the genuine PNG
		title_plaque.custom_minimum_size.y = 82
	var banner := HBoxContainer.new()
	var gold_plaque := PanelContainer.new()
	gold_plaque.name = "ResourceArtwork"
	ornate_ui.panel(gold_plaque, "hud_bar", 45, 12)
	header.add_child(gold_plaque)
	gold_plaque.add_child(banner)
	if original_png_ui:
		ornate_ui.original_panel(gold_plaque, "gold_bar")
		gold_plaque.custom_minimum_size.y = 37
	hud = Label.new()
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(hud, 18, Color("f8d47e"))
	banner.add_child(hud)
	timer_label = Label.new()
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(timer_label, 16, Color("d1eaff"))
	var phase_plaque := PanelContainer.new()
	phase_plaque.name = "PhaseArtwork"
	ornate_ui.panel(phase_plaque, "status_bar", 47, 11)
	header.add_child(phase_plaque)
	phase_plaque.add_child(timer_label)
	if original_png_ui:
		ornate_ui.original_panel(phase_plaque, "phase_bar")
		phase_plaque.custom_minimum_size.y = 34
	performance_label = Label.new()
	performance_label.visible = presentation.show_fps
	performance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(performance_label, 11, Color("87b2c9"))
	performance_label.modulate.a = 0.70
	var title_actions := HBoxContainer.new()
	title_actions.add_theme_constant_override("separation", 5)
	header.add_child(title_actions)
	performance_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_actions.add_child(performance_label)
	main_menu_button = Button.new()
	main_menu_button.name = "MainMenuToggle"
	main_menu_button.text = "☰ MENU"
	main_menu_button.custom_minimum_size = Vector2(110, 36)
	ornate_ui.button(main_menu_button, "lane_blue", "lane_selected", true)
	title_actions.add_child(main_menu_button)
	main_menu_button.pressed.connect(_request_main_menu)
	map_mode_button = Button.new()
	map_mode_button.name = "MapViewToggle"
	map_mode_button.text = "⛶ MAP"
	map_mode_button.custom_minimum_size = Vector2(100, 36)
	ornate_ui.button(map_mode_button, "lane_blue", "lane_selected", true)
	title_actions.add_child(map_mode_button)
	map_mode_button.pressed.connect(_toggle_map_expanded)

	battlefield_frame = PanelContainer.new()
	_apply_epic_panel(battlefield_frame, Color("071728"), Color("98713d"), 3)
	battlefield_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Keep the map panel close to its original 2400:1060 landscape ratio.
	battlefield_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	battlefield_frame.custom_minimum_size.y = 328
	root.add_child(battlefield_frame)
	arena = Control.new()
	arena.custom_minimum_size = Vector2(0, 322)
	arena.clip_contents = true
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.draw.connect(_draw_arena)
	arena.mouse_filter = Control.MOUSE_FILTER_STOP
	arena.gui_input.connect(_arena_input)
	arena.resized.connect(_on_arena_resized)
	battlefield_frame.add_child(arena)

	# Preserved camera functionality; mobile keeps the entire map in view.
	camera_hint = Label.new()
	camera_hint.visible = false
	root.add_child(camera_hint)
	var camera_controls := HBoxContainer.new()
	camera_controls_row = camera_controls
	camera_controls.visible = false
	root.add_child(camera_controls)
	for label in ["−", "FIT MAP", "+", "EXPAND"]:
		var control := Button.new()
		control.text = label
		control.custom_minimum_size.y = 34
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(control, true)
		camera_controls.add_child(control)
		if label == "−":
			control.pressed.connect(_change_zoom.bind(-0.15))
		elif label == "+":
			control.pressed.connect(_change_zoom.bind(0.15))
		elif label == "EXPAND":
			map_toggle_button = control
			control.pressed.connect(_toggle_map_expanded)
		else:
			control.pressed.connect(_center_camera)

	command_frame = PanelContainer.new()
	command_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_apply_epic_panel(command_frame, Color("10192e"), Color("bc884a"), 2)
	root.add_child(command_frame)
	gameplay_panel = VBoxContainer.new()
	gameplay_panel.add_theme_constant_override("separation", 2)
	gameplay_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	command_frame.add_child(gameplay_panel)
	info = Label.new()
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.y = 25
	_style_label(info, 14, Color("f3d598"))
	var message_plaque := PanelContainer.new()
	message_plaque.name = "MessageArtwork"
	message_plaque.custom_minimum_size.y = 36
	ornate_ui.panel(message_plaque, "status_bar", 40, 12)
	gameplay_panel.add_child(message_plaque)
	message_plaque.add_child(info)
	if original_png_ui:
		ornate_ui.original_panel(message_plaque, "message_bar")
	race_button = Button.new()
	race_button.visible = false
	gameplay_panel.add_child(race_button)
	race_button.disabled = true

	var lane_row := HBoxContainer.new()
	lane_row.add_theme_constant_override("separation", 2)
	gameplay_panel.add_child(lane_row)
	for index in 3:
		var lane_button := Button.new()
		lane_button.text = L10n.t("LANE %d") % (index + 1)
		lane_button.custom_minimum_size.y = 50
		lane_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lane_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lane_button.focus_mode = Control.FOCUS_NONE
		_style_button(lane_button, true)
		ornate_ui.button(lane_button, "lane_blue", "lane_selected", true)
		lane_row.add_child(lane_button)
		controls.append(lane_button)
		lane_button.pressed.connect(_select_lane.bind(index))

	var unit_row := HBoxContainer.new()
	unit_row.add_theme_constant_override("separation", 2)
	unit_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gameplay_panel.add_child(unit_row)
	for index in 3:
		var unit_key: String = _character_key(0, index)
		var unit_button := _epic_card([L10n.t("RUNNER"), L10n.t("CARRIER"), L10n.t("SABOTEUR")][index],
			COSTS[index], _preview_frame(_character_atlas(unit_key)), LocalizedCard.CARD_HEIGHT)
		unit_row.add_child(unit_button)
		controls.append(unit_button)
		unit_button.pressed.connect(_buy_unit.bind(index))

	var trap_row := HBoxContainer.new()
	trap_row.add_theme_constant_override("separation", 2)
	trap_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gameplay_panel.add_child(trap_row)
	for index in 3:
		var trap_button := _epic_card([L10n.t("SPIKES"), L10n.t("SNARE"), L10n.t("TURRET")][index],
			TRAP_COSTS[index], _trap_card_texture(selected_race, index), LocalizedCard.CARD_HEIGHT)
		trap_row.add_child(trap_button)
		controls.append(trap_button)
		trap_button.pressed.connect(_buy_trap.bind(index))

	var support_row := HBoxContainer.new()
	support_row.name = "BattleSupportRow"
	support_row.add_theme_constant_override("separation", 4)
	gameplay_panel.add_child(support_row)
	guard_button = Button.new()
	guard_button.text = "⚔  HIRE DEFENDER  ·  %d GOLD" % GUARD_COST
	guard_button.custom_minimum_size.y = LocalizedCard.BANNER_HEIGHT
	guard_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(guard_button, true)
	ornate_ui.button(guard_button, "banner_blue", "banner_gold")
	support_row.add_child(guard_button)
	guard_button.pressed.connect(_buy_guard)
	ability_button = Button.new()
	ability_button.custom_minimum_size.y = LocalizedCard.BANNER_HEIGHT
	ability_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(ability_button, false)
	ornate_ui.button(ability_button, "banner_purple", "banner_gold")
	support_row.add_child(ability_button)
	ability_button.pressed.connect(_use_race_ability)

	var economy_row := HBoxContainer.new()
	economy_row.add_theme_constant_override("separation", 2)
	economy_row.name = "BattleEconomyRow"
	economy_row.custom_minimum_size.y = LocalizedCard.BANNER_HEIGHT
	gameplay_panel.add_child(economy_row)
	invest_button = Button.new()
	invest_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	invest_button.custom_minimum_size.y = 52
	invest_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_button(invest_button, true)
	ornate_ui.button(invest_button, "banner_blue", "banner_gold")
	economy_row.add_child(invest_button)
	invest_button.pressed.connect(_upgrade_bank)
	raid_button = Button.new()
	raid_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raid_button.custom_minimum_size.y = 52
	raid_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_style_button(raid_button, true)
	ornate_ui.button(raid_button, "banner_blue", "banner_gold")
	economy_row.add_child(raid_button)
	raid_button.pressed.connect(_buy_raid_boost)

	var start := Button.new()
	start.text = "⚔  UNLEASH THE RAID  ⚔"
	start.custom_minimum_size.y = 64
	start.size_flags_vertical = Control.SIZE_EXPAND_FILL
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(start, false)
	ornate_ui.button(start, "banner_purple", "banner_gold")
	gameplay_panel.add_child(start)
	controls.append(start)
	start.pressed.connect(_start_pressed)
	var clock := Timer.new()
	clock.wait_time = SIM_STEP
	clock.timeout.connect(_on_match_clock)
	add_child(clock)
	clock.start()
	_generate_terrain_details()
	if original_png_ui:
		_install_original_png_buttons()
	_refresh()
	_apply_presentation()
	battle_shell = BattlePresentation.new()
	battle_shell.game = self
	battle_shell.legacy_root = root
	add_child(battle_shell)
	finale_cue = FinaleCue.new()
	battle_shell.mount_finale_cue(finale_cue)
	if not tutorial_mode:
		if get_tree().has_meta(CAMPAIGN_LAUNCH_META):
			var next: int = int(get_tree().get_meta(CAMPAIGN_LAUNCH_META))
			get_tree().remove_meta(CAMPAIGN_LAUNCH_META)
			if StoryCampaign.unlocked(account, next):
				call_deferred("_start_campaign", next)
			else: _show_main_menu()
		else: _show_main_menu()
		if get_tree().has_meta(CAMPAIGN_MENU_META):
			get_tree().remove_meta(CAMPAIGN_MENU_META)
			call_deferred("_open_campaign")

func _show_main_menu() -> void:
	if main_menu_overlay != null:
		main_menu_overlay.show()
		return
	main_menu_overlay = LobbyScreen.new()
	main_menu_overlay.name = "VaultWarsMainMenu"
	main_menu_overlay.game = self
	main_menu_overlay.mode = "home"
	main_menu_overlay.z_index = 90
	add_child(main_menu_overlay)

func _play_match_score(track: AudioStreamOggVorbis, volume: float) -> void:
	if not is_instance_valid(menu_music):
		return
	menu_music.volume_db = volume
	if menu_music.stream != track:
		menu_music.stop()
		menu_music.stream = track
	# Browsing, briefing and waves can share one loop without seeking back.
	if track != null and not menu_music.playing:
		menu_music.play()
		menu_music.stream_paused = not presentation.music_enabled

func _stop_match_score() -> void:
	if is_instance_valid(menu_music):
		menu_music.stop()
		menu_music.stream = null

func _exit_tree() -> void:
	_stop_match_score()

func _enter_quick_play_score() -> void:
	if quick_play_score_active or campaign_index >= 0 or tutorial_mode or not is_instance_valid(menu_music):
		return
	quick_play_score_active = true
	# Switch at the Quick Play action, not the first raid.
	_play_match_score(MatchMusic.battle(), MatchMusic.PREP_DB)

func _restore_lobby_score() -> void:
	quick_play_score_active = false
	_play_match_score(MatchMusic.menu(), MatchMusic.MENU_DB)

func _set_campaign_score(book: int, gain_db: float = MatchMusic.CAMPAIGN_PREP_DB) -> void:
	_play_match_score(MatchMusic.campaign(book), gain_db)

func _start_battle_score() -> void:
	if not is_instance_valid(menu_music):
		return
	if campaign_index < 0:
		_enter_quick_play_score()
		menu_music.volume_db = MatchMusic.BATTLE_DB
	else:
		_set_campaign_score(StoryCampaign.book_for(campaign_index), MatchMusic.BATTLE_DB)
	battle_score_started = true

func _open_campaign() -> void:
	if phase != "SELECT" or is_instance_valid(campaign_overlay) or tutorial_mode:
		return
	_hide_lobby()
	_present_campaign("menu")

func _present_campaign(mode: String, won: bool = false) -> void:
	if is_instance_valid(campaign_overlay):
		return
	var panel = StoryCampaign.new()
	panel.game = self
	panel.mode = mode
	panel.index = maxi(0, campaign_index)
	panel.won = won
	panel.reward = account_reward
	panel.z_index = 125
	campaign_overlay = panel
	add_child(panel)
	if mode == "result":
		_hold_finale_panel(panel, panel.dialogue_voice)

func _close_campaign_overlay(return_to_lobby: bool = true) -> void:
	if not is_instance_valid(campaign_overlay):
		return
	var was_menu: bool = campaign_overlay.mode == "menu"
	var panel: Control = campaign_overlay
	campaign_overlay = null
	remove_child(panel)
	panel.queue_free()
	if was_menu and return_to_lobby:
		_restore_lobby_score()
		_restore_lobby()

func _start_campaign(index: int) -> void:
	if phase != "SELECT" or not StoryCampaign.unlocked(account, index):
		return
	_close_campaign_overlay(false)
	var mission: Dictionary = StoryCampaign.chapter_data(account, index)
	campaign_index = index
	_set_campaign_score(StoryCampaign.book_for(index))
	account.remember_campaign(str(mission["id"]))
	campaign_delivered = 0
	campaign_state = CampaignRuntime.new(index, mission, account.campaign_choices)
	campaign_choice_pending = false
	campaign_won = false
	campaign_unsaved_choice = ""
	_choose_faction(int(mission["race"]))
	bot_race = int(mission["enemy"])
	_prewarm_skin(bot_race, Skins.campaign_skin(index, 1))
	if index == 6:
		_skin_atlas("dwarf_defender", "restless")
	gold = [int(mission["gold"]), 950]
	campaign_state.prepare(self)
	# The campaign board is a temporary override, not a saved map preference.
	var original_art: Texture2D = CampaignMaps.texture(index)
	campaign_map_art = original_art != null
	epic_battlefield_texture = original_art if campaign_map_art else Battlefields.texture(str(mission["map"]))
	if campaign_map_art:
		for path in 3:
			campaign_path_speed[path] = 2.0 * WORLD_HALF_LENGTH / CampaignMaps.road_length(index, path)
	if is_instance_valid(battle_shell):
		battle_shell._layout()
	_fit_map()
	_set_message("Protect your vault!")
	_present_campaign("intro")
	_refresh()

func _campaign_hud() -> String:
	if campaign_index < 0:
		return ""
	var data: Dictionary = StoryCampaign.MISSIONS[campaign_index]
	if campaign_state != null:
		var status: String = StoryCampaign.copy("Fala %d/%d", "Wave %d/%d") % [wave, int(data["waves"])]
		if campaign_state.convergence != null:
			return status + " • " + campaign_state.convergence.hud(L10n.language == "pl")
		if campaign_state.elf != null:
			var hints: String = campaign_state.elf.goal_hud(self)
			if not hints.is_empty(): return status + hints
		match campaign_state.rule():
			"witnesses":
				var missing := PackedStringArray()
				for path in 3:
					if campaign_state.needs_witness(path): missing.append(str(path + 1))
				return status + StoryCampaign.copy(" • Odciski %d/3 • brakuje: %s", " • Prints %d/3 • missing: %s") % [campaign_state.witness_count(), ", ".join(missing) if not missing.is_empty() else "✓"]
			"treasury":
				return status + StoryCampaign.copy(" • Skarbiec %d/%d • czas %.0f s", " • Treasury %d/%d • time %.0f s") % [campaign_delivered, int(data["target"]), campaign_state.battle_seconds]
			"heist":
				var state: String = StoryCampaign.copy("W KOMORZE", "IN THE CHAMBER") if campaign_state.artifact_state == "vault" else StoryCampaign.copy("W DRODZE", "IN TRANSIT") if campaign_state.artifact_state == "carried" else StoryCampaign.copy("DOSTARCZONY", "DELIVERED")
				var artifact: String = StoryCampaign.localized(data.get("artifact_name", ["Kamień", "Stone"]))
				return status + StoryCampaign.copy(" • %s %d/1 • alejka %d • %s", " • %s %d/1 • lane %d • %s") % [artifact, 1 if campaign_state.artifact_state == "delivered" else 0, campaign_state.artifact_lane(wave) + 1, state]
			"undying":
				return status + StoryCampaign.copy(" • Powroty: %d • powracający mają 60%% PŻ", " • Returns: %d • risen bodies have 60%% HP") % campaign_state.rebirths
			"escort":
				if bool(data.get("elf_wedding", false)):
					var noise: int = campaign_state.elf.lure_count(self) if phase == "PREP" else campaign_state.elf.decoys
					return status + StoryCampaign.copy(" • Orszaki %d/%d • przynęty: %d/2 • rozejm: linia 2", " • Processions %d/%d • decoys: %d/2 • truce: lane 2") % [campaign_state.rescued, int(data["target"]), noise]
				return status + StoryCampaign.copy(" • Ocaleni %d/%d • eskorta: %d", " • Saved %d/%d • escort lane: %d") % [campaign_state.rescued, int(data["target"]), campaign_state.boss_lane(wave) + 1]
			"debt":
				return status + StoryCampaign.copy(" • Tylko linia 2 • Pamięć %d/%d • wróg +%d%% PŻ", " • Only lane 2 • Memory %d/%d • enemy +%d%% HP") % [campaign_delivered, int(data["target"]), roundi((campaign_state.enemy_multiplier() - 1.0) * 100)]
			"boss", "siege", "collapse":
				var boss: String = StoryCampaign.copy(" • Boss %.0f/%.0f • linia %d", " • Boss %.0f/%.0f • lane %d") % [campaign_state.boss_health, campaign_state.boss_max, campaign_state.boss_lane(wave) + 1]
				if int(data["target"]) > 0:
					boss += StoryCampaign.copy(" • Pamięć %d/%d", " • Memory %d/%d") % [campaign_delivered, int(data["target"])]
				if campaign_state.danger_lane(wave) >= 0:
					boss += StoryCampaign.copy(" • Zagrożenie: %d", " • Danger: %d") % [campaign_state.danger_lane(wave) + 1]
				if bool(data.get("ancestors", false)):
					boss += StoryCampaign.copy(" • Powróci %d/4", " • %d/4 will return") % campaign_state.next_ancestors.size()
				if bool(data.get("elf_sun", false)):
					boss += [StoryCampaign.copy(" • Świt", " • Dawn"), StoryCampaign.copy(" • Południe: żar na linii 2", " • Noon: heat on lane 2"), StoryCampaign.copy(" • Zmierzch", " • Dusk")][campaign_state.elf.solar_phase(wave)]
				if data.has("rewind_at"):
					boss += StoryCampaign.copy(" • Czas cofnięty", " • Time rewound") if campaign_state.clock_rewound else StoryCampaign.copy(" • Cofnięcie po 8 s", " • Rewind at 8 s")
				if bool(data.get("vanishing_roads", false)):
					boss += StoryCampaign.copy(" • Otwarte: ", " • Open: ") + ("1,2,3" if wave == 1 else "2,3" if wave == 2 else "3")
				return status + boss
	if int(data["target"]) > 0:
		return StoryCampaign.copy("Pamięć %d/%d • fala %d/%d • szczelina: %d", "Memory %d/%d • wave %d/%d • fissure: %d") % [
			campaign_delivered, int(data["target"]), wave, int(data["waves"]), StoryCampaign.hazard_lane(campaign_index, wave) + 1]
	return StoryCampaign.copy("Obrona Vargheim • fala %d/%d", "Defend Vargheim • wave %d/%d") % [wave, int(data["waves"])]

func _finish_campaign(won: bool) -> void:
	if campaign_index < 0 or phase == "END":
		return
	phase = "END"
	remaining = 0.0
	_stop_match_score()
	campaign_won = won
	account_reward = {}
	if won:
		var mission: Dictionary = StoryCampaign.chapter_data(account, campaign_index)
		campaign_choice_pending = not str(mission.get("decision", "")).is_empty() and not account.campaign_choices.has(str(mission.get("decision", "")))
		if not campaign_choice_pending:
			_save_campaign_victory()
	var outcome := "win" if won else "loss"
	var detail := StoryCampaign.copy("Cel rozdziału osiągnięty.", "The chapter objective is complete.")
	if not won:
		detail = StoryCampaign.copy("Twój skarbiec jest pusty.", "Your vault is empty.") if gold[0] <= 0 else StoryCampaign.copy("Cel rozdziału nie został osiągnięty.", "The chapter objective was not met.")
	_start_finale_reveal(outcome, detail, true)
	if is_instance_valid(menu_music) and presentation.music_enabled:
		_play_match_score(MatchMusic.result(won), MatchMusic.RESULT_DB)
	battle_concluded.emit(outcome, true)
	_present_campaign("result", won)

func _save_campaign_victory(choice: String = "") -> void:
	campaign_unsaved_choice = choice
	var mission: Dictionary = StoryCampaign.chapter_data(account, campaign_index)
	var key: String = str(mission.get("decision", ""))
	var value: String = str(account.campaign_choices.get(key, choice))
	account_reward = account.claim_campaign(str(mission["id"]), account_finished_waves + (1 if account_wave_active else 0), account_battle_seconds,
		campaign_state.stars(self) if campaign_state != null else 1, key, value)

func _choose_campaign_ending(choice: String) -> void:
	if not campaign_choice_pending or not campaign_won:
		return
	var valid := false
	for option in StoryCampaign.chapter_data(account, campaign_index).get("choices", []):
		if option["id"] == choice:
			valid = true
	if not valid:
		return
	_save_campaign_victory(choice)
	if account_reward.get("status", "") != "save_failed":
		campaign_choice_pending = false
	_close_campaign_overlay()
	_present_campaign("result", true)

func _retry_campaign_save() -> void:
	if not campaign_won:
		return
	_save_campaign_victory(campaign_unsaved_choice)
	_close_campaign_overlay()
	_present_campaign("result", true)

func _spend_gold(side: int, amount: int) -> void:
	gold[side] -= amount
	if side == 0 and campaign_state != null and campaign_index >= 0:
		campaign_state.record_spending(amount)

func _continue_campaign() -> void:
	if not campaign_won or campaign_choice_pending or account_reward.get("status") == "save_failed": return
	var next: int = StoryCampaign.next_chapter_index(campaign_index)
	if next >= 0 and StoryCampaign.unlocked(account, next):
		get_tree().set_meta(CAMPAIGN_LAUNCH_META, next)
		get_tree().reload_current_scene()
	else: _return_to_campaign()

func _retry_campaign() -> void:
	if campaign_index < 0 or phase != "END": return
	get_tree().set_meta(CAMPAIGN_LAUNCH_META, campaign_index)
	get_tree().reload_current_scene()

func _return_to_campaign() -> void:
	if campaign_index >= 0:
		get_tree().set_meta("vault_wars_chronicle_race", StoryCampaign.book_for(campaign_index))
	get_tree().set_meta(CAMPAIGN_MENU_META, true)
	get_tree().reload_current_scene()

func _open_race_selection() -> void:
	_enter_quick_play_score()
	if main_menu_overlay != null:
		main_menu_overlay.queue_free()
		main_menu_overlay = null
	if help_overlay != null:
		help_overlay.queue_free()
		help_overlay = null
	_show_race_selection()

func _back_from_race_selection() -> void:
	if selection_layer != null:
		selection_layer.queue_free()
		selection_layer = null
	_restore_lobby_score()
	_show_main_menu()

func _hide_lobby() -> void:
	for screen in [main_menu_overlay, selection_layer, help_overlay]:
		if is_instance_valid(screen):
			screen.hide()

func _restore_lobby() -> void:
	if help_overlay != null:
		help_overlay.show()
	elif selection_layer != null:
		selection_layer.show()
	elif main_menu_overlay != null:
		main_menu_overlay.show()

func _show_codex(entry_id: String = "runner") -> void:
	if codex_overlay != null:
		return
	_hide_lobby()
	codex_overlay = LobbyScreen.new()
	codex_overlay.name = "GameCodex"
	codex_overlay.game = self
	codex_overlay.mode = "codex"
	codex_overlay.focus_entry = entry_id
	codex_overlay.z_index = 96
	add_child(codex_overlay)

func _close_codex() -> void:
	if codex_overlay != null:
		codex_overlay.queue_free()
		codex_overlay = null
	_restore_lobby()

func _show_settings() -> void:
	if settings_overlay != null:
		return
	_hide_lobby()
	settings_overlay = LobbyScreen.new()
	settings_overlay.name = "MobileSettings"
	settings_overlay.game = self
	settings_overlay.mode = "settings"
	settings_overlay.z_index = 96
	add_child(settings_overlay)

func _close_settings() -> void:
	if settings_overlay != null:
		settings_overlay.queue_free()
		settings_overlay = null
	_restore_lobby()

func _open_wardrobe() -> void:
	if phase != "SELECT" or is_instance_valid(wardrobe_overlay):
		return
	_hide_lobby()
	wardrobe_overlay = WardrobeScreen.new()
	wardrobe_overlay.name = "Wardrobe"
	wardrobe_overlay.game = self
	wardrobe_overlay.race = selected_race
	wardrobe_overlay.z_index = 97
	add_child(wardrobe_overlay)

func _close_wardrobe() -> void:
	if is_instance_valid(wardrobe_overlay):
		wardrobe_overlay.queue_free()
	wardrobe_overlay = null
	_restore_lobby()

func _change_language(code: String) -> void:
	if code not in L10n.LANGUAGES or code == presentation.language:
		return
	presentation.language = code
	presentation.save()
	L10n.set_language(code)
	_set_message(message_key, message_arguments)
	for screen in [main_menu_overlay, selection_layer, codex_overlay, settings_overlay, help_overlay]:
		if is_instance_valid(screen):
			screen.rebuild_language()
	if is_instance_valid(wardrobe_overlay):
		wardrobe_overlay.rebuild_language()
	if is_instance_valid(tutorial_session):
		tutorial_session.rebuild_language()
	_refresh()

func _set_message(key: String, arguments: Array = []) -> void:
	message_key = key
	message_arguments = arguments
	var localized_arguments: Array = []
	for argument in arguments:
		localized_arguments.append(L10n.t(argument) if argument is String else argument)
	message = L10n.t(key) if arguments.is_empty() else L10n.t(key) % localized_arguments

func _apply_presentation(persist: bool = false) -> void:
	presentation.apply_frame_limit()
	if is_instance_valid(performance_label):
		performance_label.visible = presentation.show_fps
	if is_instance_valid(menu_music):
		menu_music.stream_paused = not presentation.music_enabled
	if is_instance_valid(result_overlay):
		result_overlay.set_music_enabled(presentation.music_enabled)
	if presentation.reduced_motion and is_instance_valid(finale_reveal):
		finale_reveal.dismiss()
	# Hidden previews are paused too, so returning from settings preserves comfort.
	for screen in [main_menu_overlay, selection_layer]:
		if is_instance_valid(screen):
			var preview = screen.live_preview
			if is_instance_valid(preview):
				preview.playing = not presentation.reduced_motion
	if persist:
		presentation.save()

func _process(delta: float) -> void:
	if is_instance_valid(tutorial_session) or is_instance_valid(campaign_overlay) or is_instance_valid(wave_summary_overlay):
		return
	if phase == "SELECT" or phase == "END":
		return
	visual_time += delta
	visual_step_elapsed = minf(visual_step_elapsed + delta, SIM_STEP)
	render_elapsed += delta
	var redraw_interval: float = 1.0 / presentation.battlefield_fps()
	if render_elapsed >= redraw_interval:
		# Preserve fractional time for stable pacing on 30/45 FPS screens.
		render_elapsed = fmod(render_elapsed, redraw_interval)
		arena.queue_redraw()
	presentation.observe_fps(delta, Engine.get_frames_per_second())

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not tutorial_mode:
		_navigate_back()

func _show_how_to_play() -> void:
	if help_overlay != null:
		return
	_hide_lobby()
	help_overlay = LobbyScreen.new()
	help_overlay.name = "HowToPlayOverlay"
	help_overlay.game = self
	help_overlay.mode = "tutorial"
	help_overlay.z_index = 95
	add_child(help_overlay)

func _close_how_to_play() -> void:
	if help_overlay != null:
		help_overlay.queue_free()
		help_overlay = null
	_restore_lobby()

func _start_tutorial(chapter: int = 0) -> void:
	if is_instance_valid(tutorial_session):
		return
	_hide_lobby()
	tutorial_session = TutorialCoach.new()
	tutorial_session.name = "GuidedTutorial"
	tutorial_session.host = self
	tutorial_session.chapter_index = chapter
	tutorial_session.z_index = 130
	add_child(tutorial_session)

func _close_tutorial() -> void:
	if not is_instance_valid(tutorial_session):
		return
	var session: Control = tutorial_session
	session.closing = true
	session.simulation_running = false
	session.restore_host_controls()
	tutorial_session = null
	remove_child(session)
	session.queue_free()
	if help_overlay == null:
		_show_how_to_play()
	_restore_lobby()

func _tutorial_allows(action: String) -> bool:
	if is_instance_valid(tutorial_session):
		return false
	return not tutorial_mode or not is_instance_valid(tutorial_coach) or tutorial_coach.allows(action)

func _show_race_selection() -> void:
	if selection_layer != null:
		return
	phase = "SELECT"
	selection_layer = LobbyScreen.new()
	selection_layer.name = "RaceSelection"
	selection_layer.game = self
	selection_layer.mode = "race"
	selection_layer.z_index = 91
	add_child(selection_layer)

func _open_animation_gallery() -> void:
	# Add to the top-level scene, above the faction selection overlay.
	# The gallery can be closed without changing race or resetting a match.
	if get_node_or_null("AnimationStudio") != null:
		return
	_hide_lobby()
	var studio := AnimationGallery.new()
	studio.game = self
	studio.name = "AnimationStudio"
	studio.z_index = 98
	studio.tree_exited.connect(_restore_lobby)
	add_child(studio)

func _preview_faction(index: int) -> void:
	if selection_layer != null:
		selection_layer.select_race(index)
	elif account.race_unlocked(index):
		selected_race = index

func _confirm_faction() -> void:
	_choose_faction(selection_layer.focus_race if is_instance_valid(selection_layer) else selected_race)

func _set_battlefield(id: String, persist: bool = true) -> bool:
	var chosen: String = Battlefields.IDS[Battlefields.index(id)]
	if AccountWallet.battlefield_price(chosen) > 0:
		var map_wallet = _wallet()
		if map_wallet == null or not map_wallet.owns_battlefield(chosen):
			return false
	presentation.battlefield = chosen
	epic_battlefield_texture = Battlefields.texture(chosen)
	if persist:
		presentation.save()
	if is_instance_valid(arena):
		arena.queue_redraw()
	return true

func _choose_faction(index: int) -> void:
	if not account.race_unlocked(index):
		return
	_enter_quick_play_score()
	selected_race = index
	_prewarm_skin(index, _card_skin(index))
	bot_race = rng.randi_range(0, 3)
	quick_mode_at_start = presentation.quick_difficulty
	quick_tier_at_start = QuickDuel.chosen_tier(quick_mode_at_start, account.adaptive_rank)
	account_match_id = Crypto.new().generate_random_bytes(16).hex_encode()
	account_battle_seconds = 0.0
	account_compressed_seconds = 0.0
	battle_speed = 1
	account_finished_waves = 0
	account_wave_active = false
	account_reward = {}
	pending_account_reward = {}
	finale_announced = false
	wave_ledger.reset_match()
	last_wave_summary.clear()
	duel_end_pressure = 0
	_dismiss_finale_reveal()
	if is_instance_valid(finale_cue): finale_cue.clear()
	phase = "PREP"
	remaining = PREP_TIME
	_set_message(RACE_DESCRIPTIONS[index])
	_refresh_unit_icons()
	if selection_layer != null:
		selection_layer.queue_free()
		selection_layer = null
	if main_menu_overlay != null:
		main_menu_overlay.queue_free()
		main_menu_overlay = null
	for overlay in [codex_overlay, settings_overlay, help_overlay]:
		if is_instance_valid(overlay):
			overlay.queue_free()
	codex_overlay = null
	settings_overlay = null
	help_overlay = null
	_refresh()

func _change_race() -> void:
	if campaign_index >= 0 or phase != "PREP" or wave != 1:
		return
	for _step in RACE_NAMES.size():
		selected_race = (selected_race + 1) % RACE_NAMES.size()
		if account.race_unlocked(selected_race):
			break
	_set_message("Playing as %s", [RACE_NAMES[selected_race]])
	_refresh()

func _select_lane(index: int) -> void:
	if not _campaign_lane_open(index): return
	if not _tutorial_allows("lane:%d" % index):
		return
	lane = index
	_set_message("Selected lane %d", [(lane + 1)])
	_refresh()

func _use_race_ability() -> void:
	if not activate_ability(0):
		return
	_set_message("%s ACTIVATED", [ABILITY_NAMES[selected_race]])
	_refresh()

func side_race(side: int) -> int:
	return selected_race if side == 0 else bot_race

func side_training(side: int) -> int:
	return raid_boost if side == 0 else bot_raid_boost

func side_bank(side: int) -> int:
	return bank_level if side == 0 else bot_bank_level

func side_ability(side: int) -> bool:
	return ability_used if side == 0 else bot_ability_used

func _campaign_silence(side: int) -> bool:
	return side == 0 and campaign_index >= 0 and campaign_state != null and bool(campaign_state.mission.get("silent_ability", false))

func activate_ability(side: int, reserve: int = 0) -> bool:
	if _campaign_silence(side): return false
	if not _tutorial_allows("ability"):
		return false
	if phase != "PREP" or side_ability(side) or gold[side] < ABILITY_COST + reserve:
		return false
	if side_race(side) == 0 and guard_count(side) == 0:
		return false
	_spend_gold(side, ABILITY_COST)
	if side == 0:
		ability_used = true
	else:
		bot_ability_used = true
	if side_race(side) == 0:
		for guard in guards:
			if int(guard["side"]) == side:
				guard["shield"] = Rules.IRON_SHIELD
	_check_vaults()
	return true

func strategy_ability(side: int, reserve: int) -> bool:
	# Speed alone has no economic value on an undefended one-trip route.
	var useful := false
	match side_race(side):
		0:
			useful = guard_count(side) >= 2
		1:
			useful = guard_count(1 - side) > 0
			for trap in traps[1 - side]:
				if int(trap["kind"]) == 2:
					useful = true
		2:
			var cargo: float = float(Rules.free_units(wave) * 3 * int(raider_stats(-1, 2, false, 0)["capacity"]))
			for order in orders[side]:
				cargo += float(raider_stats(int(order["kind"]), 2, false, 0)["capacity"])
			useful = cargo * 0.35 >= 100.0
		3:
			useful = not traps[1 - side].is_empty()
	return activate_ability(side, reserve) if useful else false

func guard_count(side: int, path: int = -1) -> int:
	var count := 0
	for guard in guards:
		if int(guard["side"]) == side and (path == -1 or int(guard["lane"]) == path):
			count += 1
	return count

func purchase_bank(side: int, reserve: int = 0) -> bool:
	if not _tutorial_allows("bank"):
		return false
	var cost: int = BANK_BASE_COST + side_bank(side) * BANK_STEP_COST
	if phase != "PREP" or side_bank(side) >= 5 or gold[side] < cost + reserve:
		return false
	_spend_gold(side, cost)
	if side == 0:
		bank_level += 1
	else:
		bot_bank_level += 1
	_check_vaults()
	return true

func purchase_training(side: int, reserve: int = 0) -> bool:
	if not _tutorial_allows("training"):
		return false
	var cost: int = Rules.training_cost(side_training(side))
	if phase != "PREP" or side_training(side) >= 3 or gold[side] < cost + reserve:
		return false
	_spend_gold(side, cost)
	if side == 0:
		raid_boost += 1
	else:
		bot_raid_boost += 1
	_check_vaults()
	return true

func _upgrade_bank() -> void:
	if not purchase_bank(0):
		return
	_set_message("BANK LEVEL %d! The vault is upgraded; +4%% interest per wave.", [bank_level])
	arena.queue_redraw()
	_refresh()

func _buy_raid_boost() -> void:
	if not purchase_training(0):
		return
	_set_message("Raid training %d/3: faster, stronger thieves.", [raid_boost])
	_refresh()

func _buy_guard() -> void:
	if phase != "PREP":
		return
	if not purchase_guard(0, lane):
		_set_message("Need %d vault gold; max 3 defenders per lane.", [GUARD_COST])
		_refresh()
		return
	_set_message("Defender assigned to lane %d", [(lane + 1)])
	_refresh()

func _campaign_lane_open(path: int) -> bool:
	return campaign_index < 0 or campaign_state == null or campaign_state.lane_open(path, wave)

func purchase_guard(side: int, path: int, reserve: int = 0) -> bool:
	if not _campaign_lane_open(path): return false
	if not _tutorial_allows("guard"):
		return false
	var count: int = guard_count(side, path)
	if phase != "PREP" or gold[side] < GUARD_COST + reserve or count >= 3:
		return false
	var slot := 0
	while slot < 3:
		var occupied := false
		for guard in guards:
			if int(guard["side"]) == side and int(guard["lane"]) == path and is_equal_approx(float(guard["position"]), 0.19 + float(slot) * 0.11):
				occupied = true
		if not occupied:
			break
		slot += 1
	_spend_gold(side, GUARD_COST)
	guards.append({"side": side, "lane": path, "position": 0.19 + float(slot) * 0.11,
		"health": GUARD_HP, "max_health": GUARD_HP, "shield": 0.0, "cooldown": 0.0})
	_check_vaults()
	return true

func _damage_guard(guard: Dictionary, amount: float) -> void:
	var absorbed: float = minf(float(guard.get("shield", 0.0)), amount)
	guard["shield"] = float(guard.get("shield", 0.0)) - absorbed
	guard["health"] = float(guard["health"]) - (amount - absorbed)

func _campaign_rebirth(actor: Dictionary, guard: bool = false) -> bool:
	return campaign_index >= 0 and campaign_state != null and side_race(int(actor["side"])) == 1 and campaign_state.try_rebirth(actor, wave, guard)

func _guard_combat(dt: float) -> void:
	for unit in units:
		unit["blocked"] = false
	for guard in guards.duplicate():
		if float(guard["health"]) <= 0.0:
			if _campaign_rebirth(guard, true):
				continue
			# Defenders use the same non-looping defeat animation as raiders.
			var fallen_guard: Dictionary = guard.duplicate()
			fallen_guard["kind"] = 0
			fallen_guard["guard"] = true
			_record_fallen(fallen_guard)
			guards.erase(guard)
			continue
		if float(guard.get("campaign_rising", 0.0)) > 0.0:
			guard["cooldown"] = maxf(0.0, float(guard.get("cooldown", 0.0)) - dt)
			continue
		guard["cooldown"] = maxf(0.0, float(guard["cooldown"]) - dt)
		guard["attack_time"] = maxf(0.0, float(guard.get("attack_time", 0.0)) - dt)
		guard["hit_time"] = maxf(0.0, float(guard.get("hit_time", 0.0)) - dt)
		var target: Dictionary = {}
		var nearest := 135.0 / (2.0 * WORLD_HALF_LENGTH)
		for unit in units:
			if int(unit["side"]) == int(guard["side"]) or int(unit["lane"]) != int(guard["lane"]) or float(unit["health"]) <= 0.0 or float(unit.get("campaign_rising", 0.0)) > 0.0:
				continue
			var distance: float = absf(1.0 - float(unit["position"]) - float(guard["position"]))
			if distance < nearest:
				nearest = distance
				target = unit
		if not target.is_empty() and float(guard["cooldown"]) <= 0.0:
			target["health"] -= 26.0
			Pose.trigger(target, "hit", 0.24)
			Pose.trigger(guard, "attack", 0.38)
			hit_sparks.append({"p": _point(int(target["lane"]), clampf(float(target["position"]), 0.0, 1.0), int(target["side"])), "life": 0.5, "friendly": int(guard["side"]) == 0})
			guard["cooldown"] = 0.9
			if float(target["health"]) <= 0.0:
				if not _campaign_rebirth(target):
					_record_fallen(target)
					if int(target["carried"]) > 0:
						gold[int(guard["side"])] += int(target["carried"])
					units.erase(target)
		for unit in units:
			if int(unit["side"]) == int(guard["side"]) or int(unit["lane"]) != int(guard["lane"]):
				continue
			if absf(1.0 - float(unit["position"]) - float(guard["position"])) < 48.0 / (2.0 * WORLD_HALF_LENGTH):
				unit["blocked"] = true
				if float(unit.get("strike_cooldown", 0.0)) <= 0.0 and float(unit.get("stunned", 0.0)) <= 0.0 and float(guard["health"]) > 0.0:
					# Carriers can break a guard; fast runners need another route.
					var damage: float = 10.0 if int(unit["kind"]) == -1 else 22.0 if int(unit["kind"]) == 1 else 14.0
					_damage_guard(guard, damage * 0.65)
					Pose.trigger(guard, "hit", 0.28)
					Pose.trigger(unit, "attack", 0.45)
					unit["strike_cooldown"] = 0.45 if bool(unit.get("frenzy", false)) else 0.65

func _record_fallen(data: Dictionary) -> void:
	if campaign_index >= 0 and campaign_state != null:
		campaign_state.fallen(data)
	wave_ledger.record_fallen(int(data["side"]), bool(data.get("guard", false)))
	fallen_actors.append({"side": int(data["side"]), "kind": int(data["kind"]), "lane": int(data["lane"]), "position": float(data["position"]), "age": 0.0, "returning": bool(data.get("returning", false)), "guard": bool(data.get("guard", false)), "appearance": _actor_appearance(data, bool(data.get("guard", false)))})
	if fallen_actors.size() > 30:
		fallen_actors.pop_front()

func _draw_health_bar(p: Vector2, health: float, max_health: float, friendly: bool, width: float = 34.0, height: float = 122.0) -> void:
	var ratio: float = clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
	var top_left := p + Vector2(-width * 0.5, -height)
	var pixel: float = 1.0 / maxf(camera_zoom, 0.01)
	arena.draw_rect(Rect2(top_left - Vector2.ONE * pixel, Vector2(width + 2 * pixel, 6 * pixel)), Color("08111c", 0.86))
	arena.draw_rect(Rect2(top_left, Vector2(width, 4 * pixel)), Color("542f37", 0.78))
	arena.draw_rect(Rect2(top_left, Vector2(width * ratio, 4 * pixel)), Color("55e98b") if friendly else Color("ff6976"))

func _buy_unit(kind: int) -> void:
	if phase != "PREP":
		return
	if not purchase_unit(0, lane, kind):
		_set_message("Not enough gold or unit limit reached.")
		_refresh()
		return
	_set_message("Thief queued on lane %d", [(lane + 1)])
	_refresh()

func purchase_unit(side: int, path: int, kind: int, reserve: int = 0) -> bool:
	if not _campaign_lane_open(path): return false
	if not _tutorial_allows("unit:%d" % kind):
		return false
	var lane_count := 0
	for order in orders[side]:
		if order["lane"] == path:
			lane_count += 1
	var cost: int = recruit_price(side, kind)
	if phase != "PREP" or gold[side] < cost + reserve or orders[side].size() >= 6 or lane_count >= 4:
		return false
	_spend_gold(side, cost)
	_check_vaults()
	orders[side].append({"kind": kind, "lane": path})
	return true

func recruit_price(side: int, kind: int) -> int:
	var count := 0
	for order in orders[side]:
		if int(order["kind"]) == kind:
			count += 1
	return Rules.recruit_cost(kind, count)

func _buy_trap(kind: int) -> void:
	if phase != "PREP":
		return
	if not purchase_trap(0, lane, kind):
		_set_message("Not enough gold or trap limit reached.")
		_refresh()
		return
	_set_message("Trap built on lane %d", [(lane + 1)])
	_refresh()

func purchase_trap(side: int, path: int, kind: int, reserve: int = 0) -> bool:
	if not _campaign_lane_open(path): return false
	if not _tutorial_allows("trap:%d" % kind):
		return false
	var lane_count := 0
	var occupied: Array = []
	for trap in traps[side]:
		if trap["lane"] == path:
			lane_count += 1
			occupied.append(int(trap.get("slot", 0)))
	if phase != "PREP" or gold[side] < TRAP_COSTS[kind] + reserve or lane_count >= 5:
		return false
	var slot := 0
	while occupied.has(slot):
		slot += 1
	_spend_gold(side, TRAP_COSTS[kind])
	_check_vaults()
	var charges: int = TRAP_CHARGES[kind]
	if side == 0 and kind == 1 and campaign_index >= 0 and campaign_state != null and bool(campaign_state.mission.get("changed_tools", false)):
		charges += 1
	traps[side].append({"lane": path, "kind": kind, "charges": charges,
		"slot": slot, "cooldown": 0.0, "fire_time": 0.0})
	return true

func _bot_prepare() -> void:
	if campaign_index >= 0:
		if campaign_state != null and campaign_state.rule() == "treasury": return
		prepare_strategy(1, "adaptive")
		return
	if tutorial_mode: return
	match quick_tier_at_start:
		0: _prepare_training_bot()
		2: _prepare_veteran_bot()
		_: prepare_strategy(1, "adaptive")

func _prepare_training_bot() -> void:
	# Fight back, but announce a readable rotation and commit fewer paid orders.
	# Same money, costs, unit stats and free waves as the player.
	var path := (wave - 1) % 3
	if lane_defense(1, path) < 2.0:
		purchase_trap(1, path, 0, 450)
	purchase_unit(1, path, 1 if wave % 3 == 0 else 0, 425)

func _prepare_veteran_bot() -> void:
	# Use the same strongest defensive strategies available in Balance Lab,
	# informed only by raids that have already happened.
	var previous: Array = previous_kinds[0]
	var heavy: bool = int(previous[1]) > maxi(int(previous[0]), int(previous[2]))
	prepare_strategy(1, "turrets" if heavy else "guards")

func lane_defense(side: int, path: int) -> float:
	var strength := 0.0
	for guard in guards:
		if int(guard["side"]) == side and int(guard["lane"]) == path and float(guard["health"]) > 0.0:
			strength += float(guard["health"]) / GUARD_HP * 2.0
	for trap in traps[side]:
		if int(trap["lane"]) == path:
			strength += 2.5 if int(trap["kind"]) == 2 else float(trap["charges"]) * 0.35
	return strength

func weakest_lane(side: int) -> int:
	var best: int = int(campaign_state.mission["lanes"][0]) if campaign_index >= 0 and campaign_state != null and campaign_state.mission.has("lanes") else rng.randi_range(0, 2)
	for path in 3:
		if not _campaign_lane_open(path): continue
		if not _campaign_lane_open(best) or lane_defense(side, path) < lane_defense(side, best):
			best = path
	return best

func prepare_strategy(side: int, strategy: String) -> void:
	# Also used by the tournament, with exactly the same purchase limits/prices.
	var reserve := 300
	var target: int = weakest_lane(1 - side)
	var defend: int = weakest_lane(side)
	if strategy == "save":
		return
	if strategy == "bank":
		purchase_bank(side, reserve)
		return
	if strategy == "training":
		purchase_training(side, reserve)
		strategy_ability(side, reserve)
		return
	if strategy in ["rush", "carriers", "saboteurs"]:
		var kind: int = {"rush": 0, "carriers": 1, "saboteurs": 2}[strategy]
		for _n in 4:
			purchase_unit(side, target, kind, reserve)
		if wave >= 3:
			strategy_ability(side, reserve)
		return
	if strategy in ["turrets", "spikes"]:
		for _n in 3:
			purchase_trap(side, weakest_lane(side), 2 if strategy == "turrets" else 0, reserve)
		if wave >= 3:
			strategy_ability(side, reserve)
		return
	if strategy == "guards":
		for _n in 3:
			purchase_guard(side, weakest_lane(side), reserve)
		if wave >= 3:
			strategy_ability(side, reserve)
		return
	if strategy == "mixed":
		if lane_defense(side, defend) < 3.0:
			purchase_guard(side, defend, reserve + 150)
			purchase_trap(side, defend, 1, reserve + 150)
		var raider_kind := 1
		for trap in traps[1 - side]:
			if int(trap["lane"]) == target:
				raider_kind = 2
		purchase_unit(side, target, raider_kind, reserve)
		purchase_unit(side, target, 0, reserve)
		if wave >= 3:
			strategy_ability(side, reserve)
		return
	# Adapt to the previous raid, not to unlaunched purchases.
	if wave == 1:
		for path in 3:
			purchase_trap(side, path, 0, reserve + 250)
	var greatest_threat := -INF
	for path in 3:
		if not _campaign_lane_open(path): continue
		var threat: float = float(previous_raids[1 - side][path]) * 1.5 - lane_defense(side, path)
		if threat > greatest_threat:
			greatest_threat = threat
			defend = path
	if lane_defense(side, defend) < 3.5:
		# Snares punish haste; guards punish sabotage; towers punish carriers.
		var enemy_kind: int = previous_kinds[1 - side].find(previous_kinds[1 - side].max())
		if enemy_kind == 2:
			purchase_guard(side, defend, reserve + 150)
		else:
			purchase_trap(side, defend, 0 if enemy_kind == 0 else 2, reserve + 150)
	if side_training(side) < mini(3, wave) and gold[side] > 750:
		purchase_training(side, reserve + 150)
	if gold[side] > Rules.INTEREST_PRINCIPAL + 250:
		purchase_bank(side, Rules.INTEREST_PRINCIPAL)
	var kind := 0
	for trap in traps[1 - side]:
		if int(trap["lane"]) == target:
			kind = 2
	if kind == 0 and guard_count(1 - side, target) > 0:
		kind = 1
	purchase_unit(side, target, kind, reserve + 150)
	purchase_unit(side, target, 1 if kind == 2 else 0, reserve)
	if wave >= 3:
		strategy_ability(side, reserve + 100)

func _start_pressed() -> void:
	if phase == "END":
		get_tree().reload_current_scene()
	elif phase == "PREP":
		_begin_attack()

func _begin_attack() -> void:
	if is_instance_valid(campaign_overlay) or is_instance_valid(tutorial_session):
		return
	if tutorial_mode:
		if _tutorial_allows("attack") and phase == "PREP":
			tutorial_coach.launch_demo()
			_refresh()
		return
	if phase != "PREP":
		return
	_bot_prepare()
	if phase == "END":
		return
	phase = "ATTACK"
	account_wave_active = true
	remaining = ATTACK_TIME
	launch_wave()
	wave_launch_fx.begin(self)
	_start_battle_score()
	_set_message("Attack phase! Steal gold and return home.")
	_refresh()

func launch_wave() -> void:
	wave_ledger.begin_wave(wave, gold)
	units.clear()
	previous_raids = [[0, 0, 0], [0, 0, 0]]
	previous_kinds = [[0, 0, 0], [0, 0, 0]]
	for side in 2:
		for path in 3:
			if not _campaign_lane_open(path): continue
			for n in Rules.free_units(wave):
				_spawn(side, path, -1, -float(n) * 0.07)
		for index in orders[side].size():
			var order: Dictionary = orders[side][index]
			_spawn(side, order["lane"], order["kind"], -float(index) * 0.035)
			previous_raids[side][int(order["lane"])] += 1
			previous_kinds[side][int(order["kind"])] += 1

	if campaign_index >= 0 and campaign_state != null:
		campaign_state.begin_wave(self)
	if campaign_index == 0 and wave >= 2:
		# The returning royal guard reinforces a different lane each wave.
		for n in range(wave - 1):
			_spawn(1, (wave - 1) % 3, 0, -0.12 - float(n) * 0.08)

func raider_stats(kind: int, race: int, with_ability: bool, training: int) -> Dictionary:
	return Rules.raider_stats(kind, race, with_ability, training)

func interest_rate(race: int, level: int) -> float:
	return Rules.interest_rate(race, level)

func _spawn(side: int, path: int, kind: int, offset: float) -> void:
	var stats: Dictionary = raider_stats(kind, side_race(side), side_ability(side), side_training(side))
	var unit_health: float = stats["health"]
	if side == 1 and campaign_index >= 0 and campaign_state != null:
		unit_health *= campaign_state.enemy_multiplier()
	var unit_speed: float = stats["speed"]
	var unit_capacity: int = stats["capacity"]
	units.append({"side": side, "lane": path, "kind": kind, "position": offset, "previous_position": offset, "returning": false, "steal_timer": 0.0, "health": unit_health, "max_health": unit_health, "speed": unit_speed, "capacity": unit_capacity, "carried": 0, "stunned": 0.0, "disarmed": false, "frenzy": side_ability(side) and side_race(side) == 1, "shadow_evasion": side_ability(side) and side_race(side) == 3, "triggered": [], "action": "walk", "action_time": 0.0, "hit_time": 0.0, "attack_time": 0.0})

func can_change_battle_speed() -> bool:
	return not tutorial_mode and not is_instance_valid(tutorial_session) and phase in ["PREP", "ATTACK"]

func toggle_battle_speed() -> void:
	if not can_change_battle_speed() or _match_clock_paused():
		return
	battle_speed = 2 if battle_speed == 1 else 1
	if is_instance_valid(battle_shell):
		battle_shell.sync()

func _match_clock_paused() -> bool:
	return (is_instance_valid(campaign_overlay) or (campaign_index >= 0 and is_instance_valid(menu_confirmation))
		or is_instance_valid(wave_summary_overlay) or tutorial_mode or is_instance_valid(tutorial_session)
		or (is_instance_valid(help_overlay) and help_overlay.visible))

func _on_match_clock() -> void:
	if _match_clock_paused():
		return
	# Keep the real timer at 20 Hz. Both simulated steps still use exactly
	# SIM_STEP; there is no global time scale or multiplied unit stat.
	if battle_speed != 2 or phase != "ATTACK" or not can_change_battle_speed():
		_tick()
		return
	for unit in units:
		unit["speed_batch_start"] = float(unit["position"])
	var current_wave := wave
	_tick()
	# Mid-wave campaign scenes pause the second step just like the normal timer.
	if phase == "ATTACK" and wave == current_wave and not _match_clock_paused():
		var previous_seconds := account_battle_seconds
		_tick()
		# Optional ad eligibility counts actual time, not the extra simulated step.
		account_compressed_seconds += account_battle_seconds - previous_seconds
	# Interpolate over the full batch rather than skipping the first half of
	# each visible movement. No position used by gameplay is overwritten.
	for unit in units:
		if unit.has("speed_batch_start"):
			unit["previous_position"] = unit["speed_batch_start"]
			unit.erase("speed_batch_start")

func _tick() -> void:
	if _match_clock_paused():
		return
	performance_elapsed += SIM_STEP
	if performance_elapsed >= 1.0:
		performance_elapsed = 0.0
		# TIME_PROCESS is whole process-frame CPU time, not pure script time.
		performance_label.text = "FPS %d | CPU %.0f ms | UI %.1f ms | DRAW %.1f ms | UNITS %d" % [
			Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			refresh_cost_ms, draw_cost_ms, units.size() + guards.size()]
	if phase == "SELECT":
		return
	if phase == "END":
		return
	if _check_vaults():
		_refresh()
		return
	remaining -= SIM_STEP
	if phase == "PREP":
		if remaining <= 0.0:
			_begin_attack()
	else:
		visual_step_elapsed = 0.0
		_simulate(SIM_STEP)
		if _check_vaults():
			_refresh()
			return
		if remaining <= 0.0 or units.is_empty():
			_end_wave()
	# Buttons and rich text are expensive to layout on older Android devices.
	# Update the clock and affordability 5×/sec rather than 20×/sec.
	ui_elapsed += SIM_STEP
	if ui_elapsed >= 0.2 or phase == "END":
		ui_elapsed = 0.0
		_refresh()

func _simulate(dt: float) -> void:
	if campaign_index >= 0 and campaign_state != null:
		campaign_state.tick(self, dt)
	if phase == "ATTACK" and not account_match_id.is_empty():
		account_battle_seconds += maxf(0, dt)
	for side_traps in traps:
		for trap in side_traps:
			trap["cooldown"] = maxf(0.0, float(trap.get("cooldown", 0.0)) - dt)
			trap["fire_time"] = maxf(0.0, float(trap.get("fire_time", 0.0)) - dt)
	for bolt in turret_bolts.duplicate():
		bolt["age"] = float(bolt["age"]) + dt
		if float(bolt["age"]) >= 0.36:
			turret_bolts.erase(bolt)
	for deposit in deposit_actors.duplicate():
		deposit["age"] = float(deposit["age"]) + dt
		if float(deposit["age"]) >= 0.75:
			deposit_actors.erase(deposit)
	for fallen in fallen_actors.duplicate():
		fallen["age"] = float(fallen["age"]) + dt
		if float(fallen["age"]) >= 0.8:
			fallen_actors.erase(fallen)
	for spark in hit_sparks.duplicate():
		spark["life"] = float(spark["life"]) - dt
		if float(spark["life"]) <= 0.0:
			hit_sparks.erase(spark)
	for index in range(trap_bursts.size() - 1, -1, -1):
		var burst: Dictionary = trap_bursts[index]
		burst["age"] = float(burst["age"]) + dt
		if float(burst["age"]) >= 0.46:
			trap_bursts.remove_at(index)
	# Visual snapshots do not affect gameplay, damage or movement speeds.
	for unit in units:
		unit["previous_position"] = float(unit["position"])
		Pose.advance(unit, dt)
	for guard in guards:
		Pose.advance(guard, dt)
	_guard_combat(dt)
	# Target threats rather than the array's first free unit. Heavy transports
	# draw armor-piercing fire; otherwise shoot the raider nearest the vault.
	var turret_targets: Array = [{}, {}, {}, {}, {}, {}]
	for target in units:
		if (bool(target["returning"]) and not bool(target.get("campaign_refugee", false))) or float(target["position"]) < 0.35 or float(target["position"]) >= 0.85 or float(target["health"]) <= 0.0 or float(target.get("campaign_rising", 0.0)) > 0.0:
			continue
		var key: int = (1 - int(target["side"])) * 3 + int(target["lane"])
		var current: Dictionary = turret_targets[key]
		var priority: float = (2.0 if int(target["kind"]) == 1 else 0.0) + float(target["position"])
		var current_priority: float = -1.0 if current.is_empty() else (2.0 if int(current["kind"]) == 1 else 0.0) + float(current["position"])
		if priority > current_priority:
			turret_targets[key] = target
	for unit in units.duplicate():
		unit["action_time"] = float(unit.get("action_time", 0.0)) + dt
		unit["hit_time"] = maxf(0.0, float(unit.get("hit_time", 0.0)) - dt)
		unit["attack_time"] = maxf(0.0, float(unit.get("attack_time", 0.0)) - dt)
		unit["strike_cooldown"] = maxf(0.0, float(unit.get("strike_cooldown", 0.0)) - dt)
		if float(unit.get("steal_timer", 0.0)) > 0.0:
			unit["steal_timer"] = maxf(0.0, float(unit["steal_timer"]) - dt)
			continue
		if unit["stunned"] > 0.0:
			unit["stunned"] -= dt
			continue
		var defender: int = 1 - unit["side"]
		if (not unit["returning"] or bool(unit.get("campaign_refugee", false))) and unit["position"] >= 0.35 and unit["position"] < 0.85:
			for trap in traps[defender].duplicate():
				if trap["lane"] != unit["lane"] or trap["charges"] <= 0:
					continue
				if int(trap["kind"]) != 2 and (unit["triggered"].has(trap) or float(unit["position"]) < 0.48 + float(trap.get("slot", 0)) * 0.085):
					continue
				# One sabotage per trip, including a tower. A pure tower wall now
				# has an affordable counter, while mixed defenses consume sabotage.
				if int(unit["kind"]) == 2 and not bool(unit["disarmed"]):
					unit["disarmed"] = true
					trap["charges"] = 0
					traps[defender].erase(trap)
					Pose.trigger(unit, "attack", 0.45)
					break
				if trap["kind"] == 2:
					# Each tower is its own animated structure with an individual
					# reload timer, rather than invisible continuous DPS.
					if unit == turret_targets[defender * 3 + int(unit["lane"])] and float(trap.get("cooldown", 0.0)) <= 0.0:
						trap["cooldown"] = 0.6
						if bool(unit.get("shadow_evasion", false)):
							# Evade an actual shot, not a tower waiting to reload.
							unit["shadow_evasion"] = false
							continue
						unit["health"] -= TRAP_DAMAGE[2] * (2.0 if int(unit["kind"]) == 1 else 1.0)
						Pose.trigger(unit, "hit", 0.2)
						trap["fire_time"] = 0.28
						var muzzle: Vector2 = _trap_position(trap, defender) + Vector2(0, -65)
						var hit_at: Vector2 = _point(int(unit["lane"]), float(unit["position"]), int(unit["side"])) + Vector2(0, -70)
						turret_bolts.append({"from": muzzle, "to": hit_at, "age": 0.0, "friendly": defender == 0})
						if turret_bolts.size() > 45:
							turret_bolts.pop_front()
				elif not unit["triggered"].has(trap):
					unit["triggered"].append(trap)
					if bool(unit.get("shadow_evasion", false)):
						unit["shadow_evasion"] = false
						break
					# Real activation is visualized even when this spends the last charge.
					_spawn_trap_burst(trap, defender)
					unit["health"] -= TRAP_DAMAGE[int(trap["kind"])]
					Pose.trigger(unit, "hit", 0.28)
					if trap["kind"] == 1:
						unit["stunned"] = 2.5
					trap["charges"] -= 1
					if trap["charges"] <= 0:
						traps[defender].erase(trap)
					break
		if unit["health"] <= 0:
			if _campaign_rebirth(unit):
				continue
			_record_fallen(unit)
			if unit["carried"] > 0:
				gold[defender] += unit["carried"]
			units.erase(unit)
			continue
		if not unit["returning"]:
			if not bool(unit.get("blocked", false)):
				unit["position"] += unit["speed"] * dt * _campaign_speed_factor(int(unit["lane"]))
			if unit["position"] >= 1.0:
				var amount: int = mini(unit["capacity"], gold[defender])
				gold[defender] -= amount
				# Inform the battle HUD immediately; the cosmetic flash never alters gold.
				if amount > 0 and is_instance_valid(battle_shell) and not tutorial_mode:
					battle_shell.flash_vault(defender, amount)
				unit["carried"] = amount
				unit["steal_timer"] = 0.65
				unit["action_time"] = 0.0
				unit["returning"] = true
				if campaign_index >= 0 and campaign_state != null:
					campaign_state.take_artifact(unit, wave)
				# Reset pose phase exactly on direction reversal; return uses mirrored frames.
				unit["action_time"] = 0.0
		else:
			if not bool(unit.get("blocked", false)):
				unit["position"] -= unit["speed"] * dt * _campaign_speed_factor(int(unit["lane"]))
			if unit["position"] <= 0.0:
				wave_ledger.record_delivery(int(unit["side"]), int(unit["carried"]), int(unit["lane"]))
				if campaign_index >= 0 and int(unit["side"]) == 0:
					campaign_delivered += int(unit["carried"])
				if campaign_index >= 0 and campaign_state != null:
					campaign_state.returned(unit)
				gold[unit["side"]] += unit["carried"]
				# Gold arrives at its owner before a purely visual flight to the HUD.
				if int(unit["carried"]) > 0 and is_instance_valid(battle_shell) and not tutorial_mode:
					battle_shell.queue_gold_flight(int(unit["side"]), int(unit["lane"]), int(unit["carried"]))
				deposit_actors.append({"side": int(unit["side"]), "lane": int(unit["lane"]), "kind": int(unit["kind"]), "age": 0.0, "amount": int(unit["carried"]), "appearance": _actor_appearance(unit)})
				units.erase(unit)
	# Resolve both sides' actions before checking the result, removing the
	# side-zero advantage when the last coins are stolen on the same tick.
	_check_vaults()

func _check_vaults(ending_pressure: int = 0) -> bool:
	if tutorial_mode:
		return false
	if phase == "END" or phase == "SELECT":
		return phase == "END"
	if campaign_index >= 0:
		if gold[0] <= 0:
			_finish_campaign(false)
			return true
		# The enemy is a supernatural source, not the mission objective.
		if campaign_state != null and campaign_state.rule() == "treasury":
			if campaign_state.victory(campaign_delivered, wave):
				_finish_campaign(true)
				return true
		elif gold[1] <= 0:
			gold[1] = 600
		return false
	if gold[0] > 0 and gold[1] > 0:
		return false
	var rewarded_waves: int = account_finished_waves + (1 if account_wave_active else 0)
	var won: bool = gold[1] <= 0 and gold[0] > 0
	var drawn: bool = gold[1] <= 0 and gold[0] <= 0
	duel_end_pressure = ending_pressure
	# Protect the write even against a re-entrant account.changed listener.
	phase = "END"
	remaining = 0.0
	_stop_match_score()
	var shards := 0
	if is_inside_tree() and is_instance_valid(reward_ads) and not drawn:
		shards = AccountProgress.Wallet.DUEL_WIN_REWARD if won else AccountProgress.Wallet.DUEL_LOSS_REWARD
	var adaptive_gold: int = maxi(gold[0], gold[1]) if quick_mode_at_start == "adaptive" and not drawn else -1
	account_reward = account.claim_match(account_match_id, won, rewarded_waves, account_battle_seconds, shards, adaptive_gold)
	if shards > 0 and account_reward.get("status") == "saved":
		reward_ads.settle_duel_payouts()
	if drawn:
		_set_message("DRAW! BOTH VAULTS ARE EMPTY")
	elif won:
		_set_message("VICTORY! ENEMY VAULT DESTROYED")
	else:
		_set_message("DEFEAT! YOUR VAULT IS EMPTY")
	victory_reason = message
	var outcome := "win" if won else "draw" if drawn else "loss"
	var detail := StoryCampaign.copy("Skarbiec wroga upadł.", "The enemy vault has fallen.") if won else StoryCampaign.copy("Twój skarbiec jest pusty.", "Your vault is empty.")
	if drawn: detail = StoryCampaign.copy("Oba skarbce są puste.", "Both vaults are empty.")
	if duel_end_pressure > 0: detail = _duel_pressure_reason()
	_start_finale_reveal(outcome, detail, false)
	battle_concluded.emit(outcome, false)
	call_deferred("_show_cinematic_result", account_match_id)
	return true

func _sync_finale_cue() -> void:
	if not is_instance_valid(finale_cue): return
	if phase not in ["PREP", "ATTACK"] or tutorial_mode or is_instance_valid(tutorial_session):
		finale_cue.clear()
		return
	if is_instance_valid(campaign_overlay) or is_instance_valid(wave_summary_overlay):
		return # These pages suspend the combat clock and can have their own voice.
	var pressure := Rules.vault_pressure(wave) if campaign_index < 0 else 0
	var risk := maxi(FINALE_RISK_GOLD, pressure + 40)
	var player_danger: bool = gold[0] > 0 and gold[0] <= risk
	var enemy_danger: bool = campaign_index < 0 and gold[1] > 0 and gold[1] <= risk
	var campaign_last: bool = campaign_index >= 0 and wave >= int(StoryCampaign.MISSIONS[campaign_index]["waves"])
	var kind := ""
	var detail := ""
	if campaign_last:
		kind = "last"
		detail = StoryCampaign.copy("SPRAWDŹ CEL", "CHECK OBJECTIVE")
	elif player_danger or enemy_danger:
		kind = "danger"
		if player_danger and enemy_danger:
			detail = StoryCampaign.copy("OBA SKARBCE", "BOTH VAULTS")
		else:
			detail = StoryCampaign.copy("TWÓJ SKARBIEC", "YOUR VAULT") if player_danger else StoryCampaign.copy("SKARBIEC WROGA", "ENEMY VAULT")
	elif pressure > 0:
		kind = "pressure"
		detail = StoryCampaign.copy("−%d ZŁOTA PO FALI", "−%d GOLD AFTER WAVE") % pressure
	# Quick Play never claims to have a fixed last wave. When a vault is low,
	# the live attack clock still gives an accurate warning of settlement.
	if kind in ["last", "danger"] and phase == "ATTACK" and remaining > 0.0 and remaining <= FinaleCue.COUNTDOWN_SECONDS:
		detail = StoryCampaign.copy("%d s DO KOŃCA FALI", "%d s LEFT THIS WAVE") % ceili(remaining)
	finale_cue.update_cue(kind, detail, presentation.reduced_motion)
	if not kind.is_empty() and phase == "ATTACK" and not finale_announced:
		finale_announced = true
		battle_finale_started.emit()

func _start_finale_reveal(outcome: String, detail: String, story: bool) -> void:
	if is_instance_valid(finale_cue): finale_cue.clear()
	# In an ordinary duel combat may finish behind the leave confirmation.
	_dismiss_menu_confirmation()
	if presentation.reduced_motion or tutorial_mode or is_instance_valid(tutorial_session) or not is_inside_tree() or not is_instance_valid(battle_shell):
		return
	finale_layer = CanvasLayer.new()
	finale_layer.name = "BattleFinaleLayer"
	# The existing account XP visuals use canvas layer 120.
	finale_layer.layer = 150
	add_child(finale_layer)
	finale_reveal = FinaleReveal.new()
	finale_reveal.outcome = outcome
	finale_reveal.reason = detail
	finale_reveal.story = story
	finale_reveal.battery = presentation.effective_quality == "battery"
	finale_reveal.completed.connect(_dismiss_finale_reveal)
	finale_layer.add_child(finale_reveal)

func _hold_finale_panel(panel: Control, voice: StoryVoice = null) -> void:
	if not is_instance_valid(finale_reveal): return
	# Keep the real result in its normal scene and freeze its visual clock
	# under the short overlay. The initial reward and choice stay single-use.
	finale_result_panel = panel
	finale_result_process = panel.process_mode
	if is_instance_valid(voice):
		finale_story_voice = voice
		finale_story_voice_was_paused = voice.stream_paused
		voice.pause_for_reveal(true)
	finale_result_panel.process_mode = Node.PROCESS_MODE_DISABLED

func _dismiss_finale_reveal() -> void:
	if is_instance_valid(finale_result_panel):
		finale_result_panel.process_mode = finale_result_process
	if is_instance_valid(finale_story_voice):
		finale_story_voice.pause_for_reveal(finale_story_voice_was_paused)
	finale_story_voice = null
	finale_result_panel = null
	if is_instance_valid(finale_reveal): finale_reveal.hide()
	if is_instance_valid(finale_layer):
		remove_child(finale_layer)
		finale_layer.queue_free()
	finale_reveal = null
	finale_layer = null

func _duel_pressure_reason() -> String:
	return StoryCampaign.copy("Presja skarbców: −%d złota po fali.", "Vault pressure: −%d gold after the wave.") % duel_end_pressure

func _show_cinematic_result(match_id_at_finish: String = "") -> void:
	if phase != "END" or result_overlay != null or not is_inside_tree() or campaign_index >= 0 or tutorial_mode:
		return
	if not match_id_at_finish.is_empty() and match_id_at_finish != account_match_id:
		return
	_stop_match_score()
	result_overlay = CinematicOutcome.new()
	result_overlay.reduced_motion = presentation.reduced_motion
	result_overlay.effect_count = 8 if presentation.effective_quality == "battery" else 46
	result_overlay.music_enabled = presentation.music_enabled
	result_overlay.account = account
	result_overlay.account_reward = account_reward
	if is_instance_valid(reward_ads):
		var offer: bool = reward_ads.register_result(account_match_id, true, account_finished_waves + (1 if account_wave_active else 0), maxf(0.0, account_battle_seconds - account_compressed_seconds), str(account_reward.get("status", "")))
		if offer or reward_ads.duel_payout(account_match_id) > 0 or reward_ads.pending_duel_payout(account_match_id) > 0:
			result_overlay.ad_service = reward_ads
			result_overlay.ad_match_id = account_match_id
			result_overlay.ad_offer = offer
	add_child(result_overlay)
	result_overlay.play_again_requested.connect(_restart_match)
	result_overlay.main_menu_requested.connect(_return_to_main_menu)
	var result_detail: String = _duel_pressure_reason() if duel_end_pressure > 0 else victory_reason
	if quick_mode_at_start == "adaptive" and account.adaptive_rank != quick_tier_at_start:
		var titles: Array = QuickDuel.TIERS[account.adaptive_rank]
		result_detail += "\n" + StoryCampaign.copy("Następny bot: %s", "Next bot: %s") % StoryCampaign.copy(titles[0], titles[1])
	result_overlay.present(gold[1] <= 0 and gold[0] > 0,
		gold[0] <= 0 and gold[1] <= 0, result_detail,
		wave, gold[0], gold[1], wave_ledger.match_deliveries())
	# Sound is allowed during the reveal, while the result and XP tween wait.
	if is_instance_valid(finale_reveal):
		result_overlay.score_player.process_mode = Node.PROCESS_MODE_ALWAYS
		_hold_finale_panel(result_overlay)

func _restart_match() -> void:
	if is_instance_valid(reward_ads): reward_ads.leave_result(account_match_id)
	_stage_reward_visual_for_menu()
	get_tree().reload_current_scene()

func _return_to_main_menu() -> void:
	# A fresh scene opens the existing four-race selection screen.
	if is_instance_valid(reward_ads): reward_ads.leave_result(account_match_id)
	_stage_reward_visual_for_menu()
	get_tree().reload_current_scene()

func _stage_reward_visual_for_menu() -> void:
	if is_instance_valid(result_overlay):
		var badge = result_overlay.find_child("OutcomeAccountProgress", true, false)
		var remaining: Dictionary = _remaining_account_reward(badge)
		if not remaining.is_empty():
			get_tree().set_meta(PENDING_REWARD_META, remaining)

func _remaining_account_reward(badge) -> Dictionary:
	if badge == null or badge.visual_done:
		return {}
	var remaining: Dictionary = badge.reward.duplicate(true)
	remaining["before_xp"] = badge.displayed_xp
	remaining["before_level"] = account.level_for_xp(badge.displayed_xp)
	remaining["gained"] = account.total_xp - badge.displayed_xp
	return remaining if int(remaining["gained"]) > 0 else {}

func _clear_pending_account_reward() -> void:
	pending_account_reward = {}

func _show_wave_summary() -> void:
	if last_wave_summary.is_empty() or tutorial_mode or phase != "PREP" or is_instance_valid(wave_summary_overlay):
		return
	wave_summary_overlay = WaveSummaryPanel.new()
	wave_summary_overlay.summary = last_wave_summary.duplicate(true)
	add_child(wave_summary_overlay)
	wave_summary_overlay.dismissed.connect(_close_wave_summary)

func _close_wave_summary() -> void:
	if is_instance_valid(wave_summary_overlay):
		wave_summary_overlay.queue_free()
	wave_summary_overlay = null

func _request_main_menu() -> void:
	if phase == "SELECT":
		return
	if phase == "END":
		_return_to_main_menu()
		return
	if menu_confirmation != null:
		return
	menu_confirmation = ColorRect.new()
	menu_confirmation.name = "LeaveMatchConfirmation"
	menu_confirmation.color = Color(0.02, 0.02, 0.08, 0.90)
	menu_confirmation.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_confirmation.z_index = 110
	add_child(menu_confirmation)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_confirmation.add_child(center)
	var frame := PanelContainer.new()
	var skin := Epic.panel(22)
	frame.add_theme_stylebox_override("panel", skin)
	center.add_child(frame)
	var choices := VBoxContainer.new()
	choices.custom_minimum_size.x = 460
	choices.add_theme_constant_override("separation", 15)
	frame.add_child(choices)
	var warning := Label.new()
	warning.text = L10n.t("LEAVE THE BATTLE?")
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(warning, 29, Color("ffe2a2"))
	choices.add_child(warning)
	var detail := Label.new()
	detail.text = L10n.t("Current match progress will be lost.")
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(detail, 18, Color("ddd0ed"))
	choices.add_child(detail)
	var stay := Button.new()
	stay.name = "StayInBattle"
	stay.text = L10n.t("CONTINUE BATTLE")
	stay.custom_minimum_size.y = 65
	Epic.button(stay)
	choices.add_child(stay)
	stay.pressed.connect(_dismiss_menu_confirmation)
	var leave := Button.new()
	leave.name = "ConfirmMainMenu"
	leave.text = L10n.t("RETURN TO MAIN MENU")
	leave.custom_minimum_size.y = 65
	Epic.button(leave, true)
	choices.add_child(leave)
	leave.pressed.connect(_return_to_main_menu)

func _dismiss_menu_confirmation() -> void:
	if menu_confirmation != null:
		menu_confirmation.queue_free()
		menu_confirmation = null

func _unhandled_key_input(event: InputEvent) -> void:
	if not tutorial_mode and event.is_action_pressed("ui_cancel"):
		_navigate_back()
		get_viewport().set_input_as_handled()

func _navigate_back() -> void:
	if is_instance_valid(finale_reveal):
		finale_reveal.dismiss()
		return
	if is_instance_valid(wardrobe_overlay):
		_close_wardrobe()
		return
	if is_instance_valid(campaign_overlay):
		if campaign_overlay.mode == "menu":
			var browser = campaign_overlay.find_child("CampaignBrowser", true, false)
			if browser != null and browser.race >= 0: browser.show_stories()
			else: _close_campaign_overlay()
		elif campaign_overlay.mode == "result" and not campaign_choice_pending:
			_return_to_campaign()
		return
	if is_instance_valid(wave_summary_overlay):
		_close_wave_summary()
		return
	if is_instance_valid(tutorial_session):
		_close_tutorial()
		return
	if tutorial_mode and is_instance_valid(tutorial_coach):
		tutorial_coach.exit_to_lessons()
		return
	var studio := get_node_or_null("AnimationStudio")
	if studio != null:
		studio.queue_free()
	elif codex_overlay != null:
		_close_codex()
	elif settings_overlay != null:
		_close_settings()
	elif help_overlay != null:
		_close_how_to_play()
	elif selection_layer != null:
		if not selection_layer.close_battlefield_picker(true):
			_back_from_race_selection()
	elif is_instance_valid(main_menu_overlay) and main_menu_overlay.close_home_more():
		return
	elif is_instance_valid(battle_shell) and battle_shell.landscape and battle_shell.drawer_open and phase in ["PREP", "ATTACK"]:
		battle_shell.set_drawer_open(false)
	elif menu_confirmation != null:
		_dismiss_menu_confirmation()
	else:
		_request_main_menu()

func _end_wave() -> void:
	if phase != "ATTACK":
		return
	account_finished_waves += 1
	account_wave_active = false
	if campaign_index >= 0 and campaign_state != null:
		campaign_state.settle(self)
	for unit in units:
		if unit["carried"] > 0:
			gold[1 - unit["side"]] += unit["carried"]
	units.clear()
	orders[0].clear()
	orders[1].clear()
	if _check_vaults():
		return
	# Only the first 1000 coins earn interest: wealth cannot grow exponentially.
	var gold_before_interest: Array = gold.duplicate()
	for side in 2:
		var payout: int = 0 if side == 1 and campaign_index >= 0 and campaign_state != null and campaign_state.rule() == "treasury" else Rules.interest_payout(gold[side], side_race(side), side_bank(side))
		interest_last[side] = payout
		gold[side] += payout
	for guard in guards:
		guard["shield"] = 0.0
	# Public, symmetric late pressure ends permanent camping without a score win.
	var pressure: int = Rules.vault_pressure(wave)
	for side in 2:
		gold[side] = maxi(0, gold[side] - pressure)
	if _check_vaults(pressure):
		return
	last_wave_summary = wave_ledger.finish(gold_before_interest, interest_last, pressure, gold)
	if campaign_index >= 0:
		var mission: Dictionary = StoryCampaign.chapter_data(account, campaign_index)
		var target: int = int(mission["target"])
		var final_wave: bool = wave >= int(mission["waves"])
		var reached: bool = campaign_state.victory(campaign_delivered, wave) if campaign_state != null else (target > 0 and campaign_delivered >= target) or (target == 0 and final_wave)
		if reached:
			_finish_campaign(true)
			return
		if final_wave or (campaign_state != null and campaign_state.impossible(wave)):
			_finish_campaign(false)
			return
	wave += 1
	if campaign_index >= 0 and campaign_state != null: campaign_state.close_lost_roads(self)
	if not _campaign_lane_open(lane):
		for path in 3:
			if _campaign_lane_open(path):
				lane = path
				break
	ability_used = false
	bot_ability_used = false
	phase = "PREP"
	if is_instance_valid(menu_music):
		if campaign_index >= 0:
			menu_music.volume_db = MatchMusic.CAMPAIGN_PREP_DB
		elif quick_play_score_active:
			menu_music.volume_db = MatchMusic.PREP_DB
	remaining = PREP_TIME
	_set_message("INTEREST +%d GOLD! Protect savings or invest in your army.", [interest_last[0]])
	if wave >= Rules.PRESSURE_START:
		_set_message("Odsetki +%d. Presja skarbców po tej fali: -%d dla obu stron.", [interest_last[0], Rules.vault_pressure(wave)])
	if campaign_index >= 0 and wave == 2:
		_present_campaign("mid")
	elif presentation.wave_summary_auto and not last_wave_summary.is_empty() and not tutorial_mode:
		call_deferred("_show_wave_summary")

func _refresh() -> void:
	var refresh_started: int = Time.get_ticks_usec() if presentation.show_fps else 0
	race_button.text = L10n.t("RACE: %s") % L10n.t(RACE_NAMES[selected_race])
	race_button.disabled = true
	hud.text = "✦ YOUR GOLD %d   ◆   ENEMY %d ✦" % [gold[0], gold[1]]
	timer_label.text = "WAVE %d   |   %s   |   %02d s   |   INTEREST %d%%" % [
		wave, "PREPARE" if phase == "PREP" else "BATTLE" if phase == "ATTACK" else phase,
		int(maxf(0.0, ceilf(remaining))), roundi(interest_rate(selected_race, bank_level) * 100.0)]
	var active_friendly: int = 0
	for unit in units:
		if int(unit["side"]) == 0:
			active_friendly += 1
	var displayed_units: int = active_friendly if phase == "ATTACK" else orders[0].size()
	info.text = L10n.t("◆ LANE %d  •  %s  •  UNITS %d  •  TRAPS %d") % [
		lane + 1, message, displayed_units, traps[0].size()]
	_refresh_unit_icons()
	var queued_in_lane: int = 0
	var traps_in_lane: int = 0
	var guards_in_lane: int = 0
	for order in orders[0]:
		if int(order["lane"]) == lane:
			queued_in_lane += 1
	for trap in traps[0]:
		if int(trap["lane"]) == lane:
			traps_in_lane += 1
	for guard in guards:
		if int(guard["side"]) == 0 and int(guard["lane"]) == lane:
			guards_in_lane += 1
	for i in 3:
		var available_unit: bool = phase == "PREP" and gold[0] >= recruit_price(0, i) and orders[0].size() < 6 and queued_in_lane < 4
		var unit_card := controls[3 + i]
		unit_card.disabled = not available_unit
		unit_card.modulate = Color.WHITE
		var price := unit_card.get_node_or_null("Price") as Label
		if price != null:
			price.text = str(recruit_price(0, i))
		var available_trap: bool = phase == "PREP" and gold[0] >= TRAP_COSTS[i] and traps_in_lane < 5
		var trap_card := controls[6 + i]
		trap_card.disabled = not available_trap
		trap_card.modulate = Color.WHITE
	guard_button.disabled = phase != "PREP" or gold[0] < GUARD_COST or guards_in_lane >= 3
	ability_button.disabled = _campaign_silence(0) or phase != "PREP" or ability_used or gold[0] < ABILITY_COST or (selected_race == 0 and guard_count(0) == 0)
	ability_button.text = L10n.t("✦ %s  •  120 GOLD") % L10n.t(ABILITY_NAMES[selected_race]) if not ability_used else L10n.t("✓ %s ACTIVE") % L10n.t(ABILITY_NAMES[selected_race])
	if original_png_ui and _race_has_illustrated_asset("ability"):
		ability_button.text = ""
	invest_button.disabled = phase != "PREP" or bank_level >= 5 or gold[0] < 180 + bank_level * 110
	raid_button.disabled = phase != "PREP" or raid_boost >= 3 or gold[0] < Rules.training_cost(raid_boost)
	invest_button.text = L10n.t("🏛 BANK LV%d  •  %d") % [bank_level, 180 + bank_level * 110] if bank_level < 5 else L10n.t("🏛 BANK LV5 • MAX")
	raid_button.text = L10n.t("⚔ TRENING %d  •  %d") % [raid_boost, Rules.training_cost(raid_boost)] if raid_boost < 3 else L10n.t("⚔ RAID MAX")
	if original_png_ui:
		var bank_text := invest_button.get_node_or_null("OriginalDynamicText") as Label
		var raid_text := raid_button.get_node_or_null("OriginalDynamicText") as Label
		if bank_text != null:
			bank_text.text = invest_button.text
		if raid_text != null:
			raid_text.text = raid_button.text
		invest_button.text = ""
		raid_button.text = ""
	controls[9].disabled = phase == "ATTACK"
	controls[9].text = L10n.t("↻  PLAY AGAIN") if phase == "END" else "⚔  UNLEASH THE RAID  ⚔" if phase == "PREP" else "⚔  BATTLE IN PROGRESS  ⚔"
	if original_png_ui:
		_update_original_raid_skin()
	for i in 3:
		controls[i].text = ("◆  " if i == lane else "") + L10n.t("LANE %d") % (i + 1)
		controls[i].disabled = not _campaign_lane_open(i)
		controls[i].modulate = Color.WHITE
	# Epic.button allocates several StyleBoxTextures and recalculates fonts.
	# The selected lane is the only time these three skins actually change.
	if last_epic_lane_skin != lane:
		last_epic_lane_skin = lane
		for lane_index in 3:
			Epic.button(controls[lane_index], lane_index == lane, 18)
	_refresh_localized_cards()
	if is_instance_valid(battle_shell):
		battle_shell.sync()
	_sync_finale_cue()
	if tutorial_mode and is_instance_valid(tutorial_coach):
		tutorial_coach.sync_controls()
	arena.queue_redraw()
	if presentation.show_fps:
		refresh_cost_ms = float(Time.get_ticks_usec() - refresh_started) / 1000.0

func _refresh_localized_cards() -> void:
	if not original_png_ui:
		return
	# Availability can change with wallet, lane capacity or the first defender
	# without changing any price. Refresh this cheap tint even on a cache hit.
	for card in controls.slice(3, 9) + [guard_button, ability_button, invest_button, raid_button]:
		var surface = card.get_node_or_null("LocalizedSurface")
		if surface != null:
			surface.sync_availability(card.disabled)
	var signature: String = str([
		selected_race, _card_skin(selected_race), L10n.language, phase, bank_level, raid_boost, ability_used,
		recruit_price(0, 0), recruit_price(0, 1), recruit_price(0, 2)
	])
	if signature == last_localized_card_signature:
		return
	last_localized_card_signature = signature
	for index in 6:
		var item: String = ["runner", "carrier", "saboteur", "spikes", "snare", "turret"][index]
		var title: String = ["RUNNER", "CARRIER", "SABOTEUR", "SPIKES", "SNARE", "TURRET"][index]
		var card: Button = controls[3 + index]
		if index >= 3:
			LocalizedCard.apply(card, _trap_card_texture(selected_race, index - 3), L10n.t(title), "✦ %d" % TRAP_COSTS[index - 3], false, true)
		else:
			LocalizedCard.apply(card, _unit_card_texture(selected_race, index), L10n.t(title), "✦ %d" % recruit_price(0, index), false, true, _unit_card_tint(selected_race, index))
	LocalizedCard.apply(guard_button, _unit_card_texture(selected_race, 0, true), L10n.t("DEFENDER"), "✦ %d" % GUARD_COST, true, true, _unit_card_tint(selected_race, 0, true))
	LocalizedCard.apply(ability_button, _ability_card_texture(selected_race), L10n.t(ABILITY_NAMES[selected_race]), L10n.t("AKTYWNA") if ability_used else "✦ %d" % ABILITY_COST, true, true)
	LocalizedCard.apply(invest_button, VAULT_TIER_ART[clampi(bank_level, 0, 4)], L10n.t("SKARBIEC %d/5") % bank_level, "MAX" if bank_level >= 5 else "✦ %d" % (BANK_BASE_COST + bank_level * BANK_STEP_COST), true, true)
	LocalizedCard.apply(raid_button, TRAINING_ART, L10n.t("TRENING %d/3") % raid_boost, "MAX" if raid_boost >= 3 else "✦ %d" % Rules.training_cost(raid_boost), true, true)

func _battlefield_world_size() -> Vector2:
	return CampaignMaps.SIZE if campaign_map_art else Vector2(2400.0, 1060.0)

func _campaign_speed_factor(path: int) -> float:
	var factor: float = campaign_path_speed[path] if campaign_map_art else 1.0
	if campaign_index >= 0 and campaign_state != null and campaign_state.rule() == "siege" and path == campaign_state.danger_lane(wave):
		factor *= 0.55
	if campaign_index >= 0 and campaign_state != null and campaign_state.elf != null and path == campaign_state.elf.flood_lane(wave):
		factor *= 0.62
	return factor * StoryCampaign.speed_factor(campaign_index, wave, path)

func _point(path: int, progress: float, side: int) -> Vector2:
	if campaign_map_art:
		return CampaignMaps.point(campaign_index, path, progress, side)
	var t: float = progress if side == 0 else 1.0 - progress
	var x: float = lerpf(-WORLD_HALF_LENGTH, WORLD_HALF_LENGTH, t)
	var lane_y: float = -200.0 + float(path) * 245.0
	return Vector2(x, lane_y)

func _iso_project(world: Vector2) -> Vector2:
	return ISO_X * world.x + ISO_Y * world.y

func _iso_unproject(screen: Vector2) -> Vector2:
	return screen

func _iso_transform() -> Transform2D:
	return Transform2D(ISO_X * camera_zoom, ISO_Y * camera_zoom, arena.size * 0.5 + camera_offset)

func _sprite_transform(p: Vector2, rotation: float = 0.0) -> Transform2D:
	# Billboard sprites stay upright while their feet occupy isometric ground.
	var c := cos(rotation) * camera_zoom
	var s := sin(rotation) * camera_zoom
	return Transform2D(Vector2(c, s), Vector2(-s, c), arena.size * 0.5 + camera_offset + _iso_project(p) * camera_zoom)

func _draw_iso_sprite(texture: Texture2D, p: Vector2, size: Vector2, tint: Color = Color.WHITE) -> void:
	arena.draw_set_transform_matrix(_sprite_transform(p))
	arena.draw_texture_rect(texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, tint)
	arena.draw_set_transform_matrix(_iso_transform())

func _style_label(label: Label, font_size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("101827"))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 3)
	if font_size >= 25:
		Epic.heading(label, font_size)

func _apply_epic_panel(panel: PanelContainer, bg: Color, outline: Color, margin: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)

func _preview_frame(sheet: Texture2D) -> Texture2D:
	if sheet == null:
		return null
	var preview := AtlasTexture.new()
	preview.atlas = sheet
	preview.region = Rect2(15, 6, 100, 116)
	return preview

func _epic_card(caption: String, price: int, art: Texture2D, minimum_height: float) -> Button:
	var button := Button.new()
	button.name = caption
	button.custom_minimum_size.y = minimum_height
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	_style_button(button, false)
	var frame_name: String = "card_hero" if caption in [L10n.t("RUNNER"), L10n.t("CARRIER"), L10n.t("SABOTEUR")] else "card_trap"
	ornate_ui.button(button, frame_name, frame_name)
	var glow := TextureRect.new()
	glow.name = "ArtGlow"
	glow.texture = ornate_ui.image("portrait_aura")
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	button.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.offset_left = 12
	glow.offset_right = -12
	glow.offset_top = 8
	glow.offset_bottom = -37
	var portrait := TextureRect.new()
	portrait.name = "Artwork"
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = art
	# Multiply the intentionally dark Voidborn sheet by a neutral brightness
	# boost in the command cards, not on battlefield sprites.
	portrait.modulate = Color(1.7, 1.7, 1.7)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.offset_left = 3
	portrait.offset_right = -3
	portrait.offset_top = 3
	portrait.offset_bottom = -32
	var label := Label.new()
	label.name = "Caption"
	label.text = L10n.t(caption)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(label, 17, Color("fff0c7"))
	button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_left = 4
	label.offset_right = -83
	label.offset_top = -36
	label.offset_bottom = -4
	var price_text := Label.new()
	price_text.name = "Price"
	price_text.text = str(price)
	price_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(price_text, 17, Color("ffe7aa"))
	button.add_child(price_text)
	price_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	price_text.offset_left = -58
	price_text.offset_right = -7
	price_text.offset_top = -37
	price_text.offset_bottom = -4
	var coin := TextureRect.new()
	coin.name = "GoldCoin"
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.texture = ornate_ui.image("coin")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(coin)
	coin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	coin.offset_left = -88
	coin.offset_right = -59
	coin.offset_top = -35
	coin.offset_bottom = -5
	return button

func _set_premium_card_overlay(button_node: Button, show_legacy_art: bool) -> void:
	for name in ["ArtGlow", "Artwork", "Caption", "Price", "GoldCoin"]:
		var child := button_node.get_node_or_null(name) as CanvasItem
		if child != null:
			child.visible = show_legacy_art

func _original_economy_label(button_node: Button) -> Label:
	# Covers old baked LV0 lettering in the image so it never overlaps the
	# live bank/raid level and price.
	var mask := ColorRect.new()
	mask.name = "DynamicPriceMask"
	mask.color = Color("091529", 0.97)
	mask.anchor_left = 0.40
	mask.anchor_right = 0.985
	mask.anchor_top = 0.16
	mask.anchor_bottom = 0.86
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button_node.add_child(mask)
	var overlay := Label.new()
	overlay.name = "OriginalDynamicText"
	overlay.anchor_left = 0.41
	overlay.anchor_right = 0.97
	overlay.anchor_top = 0.19
	overlay.anchor_bottom = 0.83
	overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_label(overlay, 18, Color("ffe7a7"))
	button_node.add_child(overlay)
	return overlay

func _race_art_name(name: String) -> String:
	# Voidborn uses the previously imported original cards. The other three
	# races use the exact generated high-detail cards in the optional PNG pack.
	if selected_race == 3:
		return "ability_void" if name == "ability" else name
	return RACE_ART_PREFIX[selected_race] + "_" + name

func _race_has_illustrated_asset(name: String) -> bool:
	return ornate_ui.original_texture(_race_art_name(name)) != null

func _install_original_png_buttons() -> void:
	# One consistent, fully clickable, premium UI system for all four factions.
	# Faction art changes with selected_race; Godot buttons remain wired to
	# game logic, real prices, and touch hitboxes.
	_original_economy_label(invest_button)
	_original_economy_label(raid_button)
	_update_original_faction_art()
	_update_original_raid_skin(true)

func _update_original_faction_art() -> void:
	_update_original_character_art()
	_update_original_ability_skin()
	for i in 3:
		var trap_name: String = ["spikes", "snare", "turret"][i]
		var premium_name: String = _race_art_name(trap_name)
		ornate_ui.original_button(controls[6 + i],
			premium_name if ornate_ui.original_texture(premium_name) != null else trap_name)
		_set_premium_card_overlay(controls[6 + i], false)
	var defender_key: String = _race_art_name("defender")
	ornate_ui.original_button(guard_button,
		defender_key if ornate_ui.original_texture(defender_key) != null else "defender")
	guard_button.text = ""
	for node_info in [[invest_button, "bank"], [raid_button, "raid"]]:
		var node: Button = node_info[0] as Button
		var name: String = node_info[1]
		var proposed: String = _race_art_name(name)
		ornate_ui.original_button(node,
			proposed if ornate_ui.original_texture(proposed) != null else name)
	invest_button.text = ""
	raid_button.text = ""

func _update_original_character_art() -> void:
	for i in 3:
		var card_name: String = ["runner", "carrier", "saboteur"][i]
		var premium_name: String = _race_art_name(card_name)
		var button_node: Button = controls[3 + i]
		if ornate_ui.original_texture(premium_name) != null:
			ornate_ui.original_button(button_node, premium_name)
			_set_premium_card_overlay(button_node, false)
		else:
			# Only until the next PNG package is imported. Never show a
			# Voidborn illustration for a goblin, dwarf or elf.
			ornate_ui.button(button_node, "card_hero", "card_hero")
			_set_premium_card_overlay(button_node, true)

func _update_original_ability_skin() -> void:
	var premium_name: String = _race_art_name("ability")
	if ornate_ui.original_texture(premium_name) != null:
		ornate_ui.original_button(ability_button, premium_name)
		ability_button.text = ""
	else:
		ornate_ui.button(ability_button, "banner_purple", "banner_gold")

func _update_original_raid_skin(force: bool = false) -> void:
	if is_instance_valid(battle_shell):
		return
	var name: String = "attack_again" if phase == "END" else "attack_prep" if phase == "PREP" else "attack_busy"
	if name != last_original_raid_skin or force:
		last_original_raid_skin = name
		ornate_ui.original_button(controls[9], name)
	controls[9].text = ""

func _refresh_unit_icons() -> void:
	var skin: String = _card_skin(selected_race)
	if last_icon_race == selected_race and last_icon_skin == skin:
		return
	last_icon_race = selected_race
	last_icon_skin = skin
	if original_png_ui:
		_update_original_faction_art()
	for kind in 3:
		if controls.size() <= kind + 3:
			return
		var icon_rect := controls[kind + 3].get_node_or_null("Artwork") as TextureRect
		if icon_rect != null:
			icon_rect.texture = _preview_frame(_skin_atlas(_character_key(0, kind), skin))
			icon_rect.modulate = _unit_card_tint(selected_race, kind)
	for kind in 3:
		if controls.size() > 6 + kind:
			var trap_icon := controls[6 + kind].get_node_or_null("Artwork") as TextureRect
			if trap_icon != null:
				trap_icon.texture = _trap_card_texture(selected_race, kind)

func _style_button(button: Button, is_lane: bool) -> void:
	button.add_theme_font_size_override("font_size", 17 if is_lane else 19)
	button.add_theme_color_override("font_color", Color("fff0d4"))
	button.add_theme_color_override("font_hover_color", Color("fff8db"))
	button.add_theme_color_override("font_pressed_color", Color("ffffff"))
	button.add_theme_color_override("font_disabled_color", Color("a2a2aa"))
	button.add_theme_color_override("font_focus_color", Color("ffffff"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("152842") if is_lane else Color("2e1938")
		if state == "hover":
			style.bg_color = Color("395979") if is_lane else Color("593057")
		elif state == "pressed":
			style.bg_color = Color("86572b")
		elif state == "disabled":
			style.bg_color = Color("24344b")
		elif state == "focus":
			style.bg_color = Color("1c3450")
		style.border_color = Color("f8ca75") if state != "disabled" else Color("a48c68")
		style.set_border_width_all(2)
		style.set_corner_radius_all(9)
		style.content_margin_left = 4
		style.content_margin_right = 4
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		if state == "hover" or state == "focus":
			style.shadow_size = 4
			style.shadow_color = Color("ffbb55", 0.27)
		button.add_theme_stylebox_override(state, style)

func _on_arena_resized() -> void:
	if overview_mode:
		call_deferred("_fit_map")

func _fit_map() -> void:
	if is_instance_valid(battle_shell):
		battle_shell.fit_camera()
		return
	# Fixed camera: fit the complete painted map, including both castles.
	var world_size: Vector2 = _battlefield_world_size()
	camera_zoom = maxf(0.01, minf(arena.size.x / world_size.x, arena.size.y / world_size.y))
	camera_offset = Vector2.ZERO
	overview_mode = true
	arena.queue_redraw()

func _center_camera() -> void:
	_fit_map()

func _toggle_map_expanded() -> void:
	if is_instance_valid(battle_shell):
		battle_shell.toggle_view()
		return
	expanded_map = not expanded_map
	command_frame.visible = not expanded_map
	battlefield_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL if expanded_map else Control.SIZE_SHRINK_CENTER
	map_mode_button.text = "▤ CONTROLS" if expanded_map else "⛶ MAP"
	# Keep the entire world visible in tactical overview.
	call_deferred("_fit_map")

func _change_zoom(delta: float) -> void:
	camera_zoom = clampf(camera_zoom + delta, 0.12, 2.25)
	overview_mode = false
	arena.queue_redraw()

func _arena_input(event: InputEvent) -> void:
	if is_instance_valid(battle_shell):
		battle_shell.handle_input(event)
		return
	# Single static overview; tapping a road selects a lane.
	if event is InputEventScreenTouch and not event.pressed:
		_select_lane(_nearest_lane(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_lane(_nearest_lane(event.position))

func _nearest_lane(screen_position: Vector2) -> int:
	var world: Vector2 = _iso_unproject((screen_position - arena.size * 0.5 - camera_offset) / camera_zoom)
	var best_lane := 0
	var best_distance := INF
	for path in 3:
		for step in 41:
			var d: float = world.distance_squared_to(_point(path, float(step) / 40.0, 0))
			if d < best_distance:
				best_distance = d
				best_lane = path
	return best_lane

func _generate_terrain_details() -> void:
	# Deterministic decoration generated once, not on every animation frame.
	terrain_details.clear()
	var seeded := RandomNumberGenerator.new()
	seeded.seed = 24681357
	for i in 60:
		var p := Vector2(seeded.randf_range(-1200.0, 1200.0), seeded.randf_range(-820.0, 820.0))
		var closest: float = INF
		for path in 3:
			for step in 21:
				closest = minf(closest, p.distance_to(_point(path, float(step) / 20.0, 0)))
		if closest < 260.0:
			continue
		terrain_details.append({"p": p, "seed": float(i), "type": i % 23, "scale": seeded.randf_range(0.38, 0.76)})
	terrain_details.sort_custom(func(a, b): return _iso_project(a["p"]).y < _iso_project(b["p"]).y)

func _in_camera(p: Vector2, margin: float = 100.0) -> bool:
	var projected: Vector2 = _iso_project(p) * camera_zoom + camera_offset
	return absf(projected.x) < arena.size.x * 0.5 + margin * camera_zoom and absf(projected.y) < arena.size.y * 0.5 + margin * camera_zoom

func _character_key(side: int, kind: int, is_guard: bool = false) -> String:
	# One authoritative map for battle, gold deposit, death and Animation Studio.
	# Do not reuse a wolf as Voidborn or a generic mage as a Voidborn saboteur.
	return _character_key_for_race(side_race(side), kind, is_guard)

func _character_key_for_race(race: int, kind: int, is_guard: bool = false) -> String:
	var role: int = clampi(kind, 0, 2)
	match race:
		0:
			return "dwarf_defender" if is_guard or role == 0 else "dwarf_carrier" if role == 1 else "arcane_mage"
		1:
			return "goblin_defender" if is_guard else ["goblin_raider", "goblin_carrier", "goblin_saboteur"][role]
		2:
			return "elf_defender" if is_guard else ["elf_ranger", "elf_carrier", "elf_saboteur"][role]
		3:
			if is_guard:
				return "void_sentinel"
			return ["void_stalker", "void_collector", "void_weaver"][role]
	return "goblin_raider"

func _character_atlas(key: String) -> Texture2D:
	var modern: String = Skins.base_path(key)
	if not modern.is_empty() and ResourceLoader.exists(modern):
		if not modern_atlases.has(key): modern_atlases[key] = load(modern) as Texture2D
		return modern_atlases[key]
	match key:
		"dwarf_defender": return atlas_dwarf_defender
		"dwarf_carrier": return atlas_dwarf_carrier
		"elf_ranger": return atlas_elf_ranger
		"arcane_mage": return atlas_arcane_mage
		"goblin_raider": return atlas_goblin_raider
		"goblin_saboteur": return atlas_goblin_saboteur
		"shadow_wolf": return atlas_shadow_wolf
		# Explicit fallbacks keep the game bootable before external PNG upload.
		"void_sentinel": return void_animation_atlases.get(key, atlas_dwarf_defender)
		"void_stalker": return void_animation_atlases.get(key, atlas_goblin_saboteur)
		"void_collector": return void_animation_atlases.get(key, atlas_dwarf_carrier)
		"void_weaver": return void_animation_atlases.get(key, atlas_arcane_mage)
	return atlas_goblin_raider

func _travel_facing(side: int, returning: bool) -> float:
	# Side 0 attacks towards screen right; side 1 attacks towards screen left.
	# The actual return journey always reverses that direction.
	return -1.0 if ((side == 1) != returning) else 1.0

func _directional_sprite_transform(p: Vector2, facing: float, tilt: float = 0.0) -> Transform2D:
	# Construct a negative-X basis explicitly. No sprite mirror is inferred
	# from Transform2D rotation/scale decomposition and no static images are rotated.
	var direction: float = -1.0 if facing < 0.0 else 1.0
	var c: float = cos(tilt)
	var sn: float = sin(tilt)
	var zoom: float = camera_zoom
	var origin := arena.size * 0.5 + camera_offset + _iso_project(p) * zoom
	return Transform2D(Vector2(c * zoom * direction, sn * zoom * direction), Vector2(-sn * zoom, c * zoom), origin)

static func _trap_sprite_region(race: int, kind: int, frame: int) -> Rect2:
	return Rect2(Vector2(clampi(kind, 0, 2) * TRAP_CELL,
		clampi(race, 0, 3) * TRAP_CELL), Vector2(TRAP_CELL, TRAP_CELL))

func _ability_card_texture(race: int) -> Texture2D:
	if not ability_card_cache.has(race):
		var crop := AtlasTexture.new()
		crop.atlas = ABILITY_ART
		crop.region = Rect2((race % 2) * 512, (race / 2) * 512, 512, 512)
		crop.filter_clip = true
		ability_card_cache[race] = crop
	return ability_card_cache[race]

func _unit_card_texture(race: int, kind: int, is_guard: bool = false) -> Texture2D:
	var key: String = _character_key_for_race(race, kind, is_guard)
	var skin: String = _card_skin(race)
	var cache_key: String = key + ":" + skin
	if not unit_card_cache.has(cache_key):
		var crop := AtlasTexture.new()
		crop.atlas = _skin_atlas(key, skin)
		# Precomputed alpha bounds of the first authored pose, with 2px padding.
		# Only the purchase/guide crop changes; battle animation cells stay 128px.
		crop.region = preload("res://scripts/card_art_bounds.gd").UNITS.get(key, Rect2(0, 0, 128, 128))
		if not Skins.path(skin, key).is_empty():
			var image: Image = crop.atlas.get_image()
			if image.is_compressed():
				image.decompress()
			var bounds: Rect2i = image.get_region(Rect2i(0, 0, 128, 128)).get_used_rect()
			crop.region = Rect2(bounds).grow(2.0).intersection(Rect2(0, 0, 128, 128))
		crop.filter_clip = true
		unit_card_cache[cache_key] = crop
	return unit_card_cache[cache_key]

func _card_skin(race: int) -> String:
	if tutorial_mode:
		return "classic"
	if campaign_index >= 0 and race == selected_race:
		return Skins.campaign_skin(campaign_index, 0)
	return _equipped_skin(race)

func _wallet():
	return reward_ads.wallet if not tutorial_mode and is_instance_valid(reward_ads) else null

func _equipped_skin(race: int) -> String:
	return wardrobe.equipped(race, account, _wallet())

func _unit_card_tint(race: int, kind: int, is_guard: bool = false) -> Color:
	return Skins.tint(_card_skin(race), _character_key_for_race(race, kind, is_guard))

func _skin_atlas(key: String, skin: String) -> Texture2D:
	var path: String = Skins.path(skin, key)
	if path.is_empty():
		return _character_atlas(key)
	if not skin_atlases.has(path):
		skin_atlases[path] = load(path) as Texture2D
	return skin_atlases[path]

func _prewarm_skin(race: int, skin: String) -> void:
	for role in 3:
		_skin_atlas(_character_key_for_race(race, role), skin)
	_skin_atlas(_character_key_for_race(race, 0, true), skin)

func _actor_appearance(actor: Dictionary, is_guard: bool = false) -> Dictionary:
	# Called by presentation only. The actor's race and combat fields stay intact.
	var side: int = int(actor["side"])
	var key: String = _character_key(side, int(actor.get("kind", 0)), is_guard)
	var skin: String = "classic" if tutorial_mode or side != 0 else _equipped_skin(side_race(side))
	if campaign_index >= 0:
		skin = Skins.campaign_skin(campaign_index, side, int(actor.get("campaign_rebirth_wave", -1)) >= 0)
		if bool(actor.get("campaign_ancestor", false)): skin = "restless"
		if campaign_index == 6 and bool(actor.get("campaign_boss", false)):
			# The Echo is Thorgar's memory, although its combat rules are Voidborn.
			key = "dwarf_defender"
			skin = "restless"
	return {"key": key, "skin": skin}

func _trap_card_texture(race: int, kind: int) -> Texture2D:
	var key: int = race * 3 + kind
	if not trap_card_cache.has(key):
		var crop := AtlasTexture.new()
		crop.atlas = TRAP_ATLAS
		# Illustrate the full deployed spike silhouette, open snare and tower.
		crop.region = _trap_sprite_region(race, kind, 2 if kind == 0 else 0)
		crop.filter_clip = true
		trap_card_cache[key] = crop
	return trap_card_cache[key]

static func _trap_animation_frame(kind: int, fire_time: float, cooldown: float) -> int:
	if kind == 2:
		if fire_time > 0.17:
			return 2
		if fire_time > 0.0:
			return 3
		return 1 if cooldown > 0.0 and cooldown <= 0.17 else 0
	if fire_time <= 0.0:
		return 0
	if fire_time > 0.37:
		return 1
	if fire_time > 0.17:
		return 2
	return 3

func _draw_trap_sprite(p: Vector2, race: int, kind: int, frame: int, opacity: float = 1.0, remaining_fire: float = 0.0) -> void:
	# Art is already shaded. One atlas quad per object, no runtime SVG or shader.
	var extent: float = 182.0 if kind == 2 else 146.0
	# The illustration has fixed feet; its trigger recovery is continuous.
	var stretch: float = 1.0 if presentation.reduced_motion else Pose.recoil(remaining_fire, 0.28 if kind == 2 else 0.46, 0.91 if kind == 2 else 0.85, 1.06 if kind == 2 else 1.12)
	var rect := Rect2(p + Vector2(-extent * 0.5, -extent * 0.84 * stretch), Vector2(extent, extent * stretch))
	arena.draw_texture_rect_region(TRAP_ATLAS, rect, _trap_sprite_region(race, kind, frame), Color(1, 1, 1, opacity), false, true)

static func _trap_impulse(remaining: float) -> float:
	if remaining <= 0.0:
		return 0.0
	var elapsed: float = 0.46 - remaining
	# Fast 0.09s rise / snap, then a visible but brief release.
	return clampf(elapsed / 0.09, 0.0, 1.0) * clampf(remaining / 0.22, 0.0, 1.0)

func _spawn_trap_burst(trap: Dictionary, side: int) -> void:
	# Called only after a genuine trap hit. Storing an independent impact means
	# even a trap consumed by its last charge still visibly activates.
	var kind: int = int(trap["kind"])
	if kind < 0 or kind > 1:
		return
	trap["fire_time"] = 0.46
	trap_bursts.append({"p": _trap_position(trap, side), "kind": kind, "age": 0.0, "side": side, "exhausted": int(trap["charges"]) <= 1})
	while trap_bursts.size() > (8 if presentation.effective_quality == "battery" else 14):
		trap_bursts.pop_front()

func _trap_position(trap: Dictionary, owner: int) -> Vector2:
	var slot: int = int(trap.get("slot", 0))
	return _point(int(trap["lane"]), 0.48 + float(slot % 5) * 0.085, 1 - owner)

func _render_unit_position(unit: Dictionary, interpolation: float) -> float:
	var current_position: float = float(unit["position"])
	return lerpf(float(unit.get("previous_position", current_position)),
		current_position, clampf(interpolation, 0.0, 1.0))

func _unit_art_size() -> Vector2:
	# Square source cells keep their anatomy. Enlarge gently with the map rather
	# than suddenly shrinking when a unit dies, deposits or the phone rotates.
	var logical_height: float = clampf(64.0 * sqrt(maxf(camera_zoom, 0.01) / 0.30), 58.0, 86.0)
	return Vector2.ONE * logical_height / maxf(camera_zoom, 0.01)

func _unit_art_rect(art_size: Vector2, bob: float = 0.0) -> Rect2:
	return Rect2(Vector2(-art_size.x * 0.5, -art_size.y * 0.88 + bob), art_size)

func _incoming_threats() -> Array[int]:
	# A tactical warning, not a modifier to AI, damage, or pathfinding.
	var counts: Array[int] = [0, 0, 0]
	if phase != "ATTACK":
		return counts
	for unit in units:
		if int(unit["side"]) != 1 or bool(unit.get("returning", false)):
			continue
		if float(unit["position"]) < 0.62 or float(unit.get("health", 0.0)) <= 0.0:
			continue
		var target_lane: int = int(unit["lane"])
		if target_lane >= 0 and target_lane < 3:
			counts[target_lane] += 1
	return counts

func _draw_arena() -> void:
	var draw_started: int = Time.get_ticks_usec() if presentation.show_fps else 0
	var center := arena.size * 0.5
	var w: float = arena.size.x * 0.85
	var h: float = arena.size.y * 0.68
	# Fill the tall phone viewport with a dimmed scenic continuation.
	# The crisp, fully visible battlefield is drawn above in world coordinates.
	arena.draw_rect(Rect2(Vector2.ZERO, arena.size), Color("071421"))
	# The full-resolution second scenic layer is optional on slow GPUs.
	# In Standard duels the portrait continuation must not reintroduce
	# the unmatched castles from the old generic scenic layer.
	var standard_duel: bool = campaign_index < 0 and not tutorial_mode and presentation.battlefield == "standard"
	if is_instance_valid(battle_shell) and battle_shell.overview and presentation.effective_quality != "battery":
		var scenery: Texture2D = epic_battlefield_texture if campaign_map_art or standard_duel else BATTLE_SCENERY
		arena.draw_texture_rect(scenery, Rect2(Vector2.ZERO, arena.size), false, Color(0.23, 0.24, 0.32))
	# The focused view fills the viewport; overview keeps both vaults in view.
	arena.draw_set_transform_matrix(_iso_transform())
	center = Vector2.ZERO
	# The battlefield is now one high-detail painting. Never draw the old
	# geometric river, bridges, trees, roads or duplicate castles over it.
	var world_size: Vector2 = _battlefield_world_size()
	var board_tint: Color = campaign_state.elf.board_tint(wave) if campaign_index >= 0 and campaign_state != null and campaign_state.elf != null else Color.WHITE
	arena.draw_texture_rect(epic_battlefield_texture, Rect2(-world_size * 0.5, world_size), false, board_tint)
	_draw_campaign_marks()
	var fissure: int = StoryCampaign.hazard_lane(campaign_index, wave)
	if fissure >= 0:
		var points := PackedVector2Array()
		for step in range(25):
			points.append(_point(fissure, lerpf(0.10, 0.90, float(step) / 24.0), 0))
		var pulse: float = 0.8 if presentation.reduced_motion else 0.7 + 0.15 * sin(visual_time * 2.0)
		arena.draw_polyline(points, Color(0.65, 0.22, 1.0, 0.28 * pulse), 54.0, true)
		arena.draw_polyline(points, Color(0.82, 0.52, 1.0, pulse), 7.0, true)
	wave_launch_fx.paint(self)
	# Mobile: use a few inexpensive ambient highlights instead of dozens of
	# per-frame animated primitives across the entire battlefield.
	for i in (0 if campaign_map_art else presentation.ambient_count()):
		var water_y: float = -380.0 + float(i) * 150.0
		var water_pos := Vector2(0.0 if standard_duel else sin(water_y * 0.008) * 36.0, water_y)
		var shimmer: float = 0.14 + 0.10 * sin(visual_time * 1.5 + float(i))
		arena.draw_line(water_pos - Vector2(9, 0), water_pos + Vector2(9, 0), Color(0.64, 0.96, 1.0, shimmer), 2.0)
	for side in 2:
		var fort := _point(1, 0, side)
		var base_color := Color("4f86bf") if side == 0 else Color("ad5265")
		# Fortresses are already painted into the background. Add pulsing
		# vault aura only, keeping the castle illustration unobstructed.
		var aura := Color("8ad7ff") if side == 0 else Color("ff8a73")
		var aura_alpha: float = 0.10 + 0.06 * sin(visual_time * 2.0 + float(side))
		arena.draw_arc(fort + Vector2(0, -35), 56.0, 0.0, TAU, 40, Color(aura.r, aura.g, aura.b, aura_alpha), 4.0)
		if side == 0 and bank_level > 0:
			# These five genuinely different architectural drawings replace
			# the static LV0 castle as the player upgrades the vault.
			var bank_art: Texture2D = VAULT_TIER_ART[clampi(bank_level - 1, 0, 4)]
			var bank_pulse: float = 0.82 + 0.10 * sin(visual_time * 2.5)
			arena.draw_circle(fort + Vector2(0, -67), 108.0, Color("5ce2ff", 0.18 * bank_pulse))
			arena.draw_texture_rect(bank_art,
				Rect2(fort + Vector2(-105, -208), Vector2(210, 210)),
				false, Color(1, 1, 1, 0.98))
			for crystal in bank_level:
				var angle: float = float(crystal) * TAU / float(bank_level) + visual_time * 0.25
				var shard: Vector2 = fort + Vector2(cos(angle) * 93.0, -93.0 + sin(angle) * 30.0)
				arena.draw_circle(shard, 5.0, Color("bff9ff", bank_pulse))
		for trap in traps[side]:
			var p: Vector2 = _trap_position(trap, side)
			var trap_kind: int = int(trap["kind"])
			var fire_time: float = float(trap.get("fire_time", 0.0))
			var cooldown: float = float(trap.get("cooldown", 0.0))
			var frame: int = _trap_animation_frame(trap_kind, fire_time, cooldown if phase == "ATTACK" else 0.0)
			if presentation.reduced_motion:
				frame = 2 if fire_time > 0.0 else 0
			_draw_trap_sprite(p, side_race(side), trap_kind, frame, 1.0, maxf(0.0, fire_time - minf(visual_step_elapsed, SIM_STEP)))

	# Residual impact is independent of trap lifespan (last charge/consumption).
	for burst in trap_bursts:
		var age: float = float(burst["age"])
		var progress: float = clampf(age / 0.46, 0.0, 1.0)
		var strength: float = 1.0 - progress
		var origin: Vector2 = burst["p"] + Vector2(0, -20)
		var burst_kind: int = int(burst["kind"])
		var race: int = side_race(int(burst["side"]))
		var tint: Color = RACE_COLORS[race]
		if bool(burst.get("exhausted", false)):
			# The consumed mechanism remains visible through the last animation.
			_draw_trap_sprite(burst["p"], race, burst_kind, _trap_animation_frame(burst_kind, 0.46 - age, 0.0), strength, maxf(0.0, 0.46 - age - minf(visual_step_elapsed, SIM_STEP)))
		arena.draw_arc(origin, 16.0 + 35.0 * progress, 0.0, TAU, 16, Color(tint.r, tint.g, tint.b, strength * 0.82), 3.5)
		var rays: int = 3 if presentation.effective_quality == "battery" else 5
		for ray in rays:
			var angle: float = TAU * float(ray) / float(rays) + (0.0 if presentation.reduced_motion else visual_time * 0.65)
			var edge: Vector2 = Vector2(cos(angle), sin(angle) * 0.45)
			arena.draw_line(origin + edge * 12.0, origin + edge * (20.0 + 21.0 * progress), Color(tint.r, tint.g, tint.b, strength), 2.7)
	# Animated turret bolts move between the tower and the target.
	for bolt in turret_bolts:
		var t: float = clampf(float(bolt["age"]) / 0.36, 0.0, 1.0)
		var a: Vector2 = bolt["from"]
		var b: Vector2 = bolt["to"]
		var projectile: Vector2 = a.lerp(b, t) + Vector2(0, -38.0 * sin(t * PI))
		var tail: Vector2 = a.lerp(b, maxf(0.0, t - 0.13)) + Vector2(0, -38.0 * sin(maxf(0.0, t - 0.13) * PI))
		var shot_color: Color = Color("92eaff", 1.0 - 0.45 * t) if bool(bolt["friendly"]) else Color("ff8ab5", 1.0 - 0.45 * t)
		arena.draw_line(tail, projectile, shot_color, 5.0)
		arena.draw_circle(projectile, 6.0, shot_color)
		arena.draw_circle(projectile, 2.5, Color("ffffff", 0.92))
	# Draw combatants in depth order, including foot shadows and hit feedback.
	var actors: Array = []
	for guard in guards:
		actors.append({"p": _point(int(guard["lane"]), float(guard["position"]), int(guard["side"])), "data": guard, "guard": true, "side": int(guard["side"])})
	var draw_alpha: float = clampf(visual_step_elapsed / SIM_STEP, 0.0, 1.0)
	for unit in units:
		if float(unit["position"]) < -0.035:
			continue # Units enter the battlefield gradually instead of stacking at the castle.
		var render_position: float = _render_unit_position(unit, draw_alpha)
		actors.append({"p": _point(int(unit["lane"]), clampf(render_position, -0.035, 1.0), int(unit["side"])), "data": unit, "guard": false, "side": int(unit["side"])})
	actors.sort_custom(func(a, b): return _iso_project(a["p"]).y < _iso_project(b["p"]).y)
	for actor in actors:
		var p: Vector2 = actor["p"]
		if not _in_camera(p, 100.0):
			continue
		var data: Dictionary = actor["data"]
		var friendly: bool = int(actor["side"]) == 0
		var kind: int = 0 if actor["guard"] else int(data["kind"])
		var appearance: Dictionary = _actor_appearance(data, bool(actor["guard"]))
		var character_key: String = appearance["key"]
		var skin: String = appearance["skin"]
		var atlas: Texture2D = _skin_atlas(character_key, skin)
		var custom_sheet: bool = not Skins.path(skin, character_key).is_empty()
		var render_delta: float = minf(visual_step_elapsed, SIM_STEP)
		var animation_row: int = Pose.row(data, bool(actor["guard"]), phase == "ATTACK", render_delta)
		var frame_offset: float = float(int(data["lane"]) * 3 + int(actor["side"]) * 5 + kind)
		var animation_frame: int = Pose.frame(data, animation_row, bool(actor["guard"]), render_delta, frame_offset, 8, 10.0, visual_time)
		# Blend motion between authored poses. These effects never touch combat.
		var moving: bool = not bool(actor["guard"]) and phase == "ATTACK" and animation_row == 1 and float(data.get("stunned", 0.0)) <= 0.0 and not bool(data.get("blocked", false))
		var pace: float = 12.5 if kind == 0 else 7.5 if kind == 1 else 10.0
		var walk_phase: float = visual_time * (pace if moving else 2.4) + _render_unit_position(data, draw_alpha) * 21.0
		var stride: float = sin(walk_phase)
		var lift: float = 0.0
		var bob: float = 0.0
		var squash_y: float = 1.0
		var art_size: Vector2 = _unit_art_size()
		if bool(data.get("campaign_boss", false)):
			art_size *= 1.35
		var scale_factor: float = art_size.y / 112.0
		var tilt: float = 0.0
		var facing: float = _travel_facing(int(actor["side"]), not bool(actor["guard"]) and bool(data.get("returning", false)))
		var staggered: bool = not actor["guard"] and float(data.get("stunned", 0.0)) > 0.0
		if not presentation.reduced_motion:
			if moving:
				lift = 3.2 * absf(stride)
				bob = -lift
				squash_y = 1.0 + 0.018 * cos(walk_phase * 2.0)
			elif animation_row == 0:
				bob = -0.9 * sin(visual_time * 2.3 + frame_offset)
			if staggered:
				tilt = 0.075 * sin(visual_time * 9.0)
				bob = 1.5
			elif animation_row == 2:
				var attack_progress: float = clampf(1.0 - float(data.get("attack_time", 0.0)) / 0.45, 0.0, 1.0)
				tilt = 0.065 * sin(attack_progress * TAU)
				bob = -2.0 * sin(attack_progress * PI)
			elif animation_row == 3:
				tilt = -0.055 * sin(visual_time * 16.0)
		var shadow_scale: float = 1.0 - lift * 0.024
		arena.draw_set_transform_matrix(_sprite_transform(p + Vector2(0, 2)).scaled_local(Vector2(1, 0.32)))
		arena.draw_circle(Vector2.ZERO, 26.0 * scale_factor * shadow_scale, Color("030713", 0.42))
		arena.draw_arc(Vector2.ZERO, 26.0 * scale_factor, 0, TAU, 24, Color("64eab8", 0.82) if friendly else Color("ff667b", 0.82), 2.5 / camera_zoom)
		arena.draw_set_transform_matrix(_iso_transform())
		if moving and stride > 0.82 and goblin_walk_prototype == null and not presentation.reduced_motion and presentation.effective_quality != "battery":
			var dust: float = (stride - 0.82) / 0.18
			arena.draw_circle(p + Vector2(-facing * 15.0, 5.0), 3.0 + dust * 4.0, Color(0.85, 0.77, 0.58, dust * 0.28))
		var animation_transform := _directional_sprite_transform(p, facing, tilt)
		arena.draw_set_transform_matrix(animation_transform.scaled_local(Vector2(1.0, squash_y)))
		# A genuine special sprite replaces the basic pose only for actions it
		# visually depicts. All other states keep the upgraded six-row atlas.
		var special_sheet: Texture2D = null
		var special_row: int = -1
		if not custom_sheet and special_animation_atlases.has(character_key):
			special_sheet = special_animation_atlases[character_key]
			special_row = Pose.special_row(character_key, animation_row, moving, int(data.get("carried", 0)) > 0)
		# Voidborn uses its own six-row atlases, never the mage/wolf specials.
		var goblin_action: String = GOBLIN_ACTIONS[animation_row]
		if character_key == "goblin_raider" and animation_row == 1 and bool(data.get("returning", false)) and int(data.get("carried", 0)) > 0:
			goblin_action = "carry"
		if special_sheet != null and special_row >= 0:
			var special_frame: int = Pose.frame(data, animation_row, bool(actor["guard"]), render_delta, frame_offset, 8, 12.0, visual_time)
			Skins.draw_frame(arena, special_sheet, _unit_art_rect(art_size, bob),
				Rect2(Vector2(float(special_frame * 128), float(special_row * 128)), Vector2(128, 128)), skin, character_key, presentation, visual_time)
		elif not custom_sheet and character_key == "goblin_raider" and goblin_action_strips.has(goblin_action):
			var strip: Texture2D = goblin_action_strips[goblin_action]
			var count: int = strip.get_width() / 192
			var strip_frame: int = Pose.frame(data, animation_row, bool(actor["guard"]), render_delta, frame_offset, count, GOBLIN_ACTION_FPS[animation_row], visual_time)
			Skins.draw_frame(arena, strip, _unit_art_rect(art_size, bob), Rect2(Vector2(float(strip_frame * 192), 0.0), Vector2(192, 192)), skin, character_key, presentation, visual_time)
		elif not custom_sheet and goblin_walk_prototype != null and not special_animation_atlases.has("goblin_raider") and character_key == "goblin_raider" and (animation_row == 1 or (actor["guard"] and animation_row == 0)):
			var walk_frame: int = int(floor(float(data.get("action_time", visual_time)) * 11.0 + frame_offset)) % 12 if animation_row == 1 else 0
			Skins.draw_frame(arena, goblin_walk_prototype, _unit_art_rect(art_size, bob), Rect2(Vector2(float(walk_frame * 192), 0.0), Vector2(192, 192)), skin, character_key, presentation, visual_time)
		else:
			Skins.draw_frame(arena, atlas, _unit_art_rect(art_size, bob), Rect2(Vector2(float(animation_frame * 128), float(animation_row * 128)), Vector2(128, 128)), skin, character_key, presentation, visual_time)
		arena.draw_set_transform_matrix(_iso_transform())
		if actor["guard"]:
			arena.draw_arc(p + Vector2(0, 6), 22.0, 0.0, TAU, 24, Color("e6c47b", 0.55) if friendly else Color("ee6678", 0.55), 2.5)
		_draw_health_bar(p + Vector2(0, bob), float(data["health"]), float(data["max_health"]), friendly, (52.0 if actor["guard"] else 46.0) * scale_factor, art_size.y * 0.88 + 8.0 / camera_zoom)
		if float(data.get("campaign_rising", 0.0)) > 0.0:
			arena.draw_arc(p + Vector2(0, 6), 36.0, 0, TAU, 24, Color("89efdc", 0.85), 3.0 / camera_zoom)
		if bool(data.get("campaign_artifact", false)):
			var badge := Vector2(28, 28) / camera_zoom
			arena.draw_texture_rect(_campaign_artifact_texture(), Rect2(p + Vector2(-badge.x * 0.5, -art_size.y * 0.88 - badge.y - 8.0 / camera_zoom), badge), false)
		if bool(data.get("campaign_boss", false)) or bool(data.get("campaign_refugee", false)):
			arena.draw_arc(p + Vector2(0, 4), 40.0, 0, TAU, 24, Color("ffd781") if bool(data.get("campaign_boss", false)) else Color("8bfff1"), 4.0)
		if actor["guard"] and float(data.get("shield", 0.0)) > 0.0:
			var shield_width: float = 52.0 * scale_factor * float(data["shield"]) / Rules.IRON_SHIELD
			var shield_top := p + Vector2(-26.0 * scale_factor, bob - art_size.y * 0.88 - 12.0 / camera_zoom)
			arena.draw_rect(Rect2(shield_top, Vector2(shield_width, 3.0 / camera_zoom)), Color("9ae6ff"))
		# All seven character sheets now have their own attack visual language.
		if phase == "ATTACK" and animation_row == 2:
			arena.draw_set_transform_matrix(_sprite_transform(p).scaled_local(Vector2.ONE * scale_factor))
			_draw_attack_effect(Vector2.ZERO, character_key, facing, friendly, float(data.get("attack_time", 0.0)), skin)
		if not actor["guard"] and int(data.get("carried", 0)) > 0:
			arena.draw_set_transform_matrix(_sprite_transform(p).scaled_local(Vector2.ONE * scale_factor))
			_draw_carried_gold(Vector2.ZERO, facing, int(data["carried"]))
		arena.draw_set_transform_matrix(_iso_transform())
	# Deposit gold at the home vault with a dedicated eight-frame coin-release action.
	for deposit in deposit_actors:
		var dp: Vector2 = _point(int(deposit["lane"]), 0.0, int(deposit["side"]))
		if not _in_camera(dp, 100.0):
			continue
		var deposit_appearance: Dictionary = deposit.get("appearance", _actor_appearance(deposit))
		var deposit_key: String = deposit_appearance["key"]
		var deposit_skin: String = deposit_appearance["skin"]
		var da: Texture2D = _skin_atlas(deposit_key, deposit_skin)
		# Deposit occurs at the HOME vault, after the actor has turned around.
		var dtf := _directional_sprite_transform(dp, _travel_facing(int(deposit["side"]), true))
		arena.draw_set_transform_matrix(dtf)
		var deposit_age: float = float(deposit["age"]) + minf(visual_step_elapsed, SIM_STEP)
		var deposit_frame: int = Pose.once(deposit_age, 0.75)
		if Skins.path(deposit_skin, deposit_key).is_empty() and deposit_key == "goblin_raider" and goblin_action_strips.has("deposit"):
			var deposit_strip: Texture2D = goblin_action_strips["deposit"]
			var deposit_count: int = deposit_strip.get_width() / 192
			var df: int = mini(deposit_count - 1, int(deposit_age / 0.75 * deposit_count))
			Skins.draw_frame(arena, deposit_strip, _unit_art_rect(_unit_art_size()), Rect2(Vector2(float(df * 192), 0), Vector2(192, 192)), deposit_skin, deposit_key, presentation, visual_time)
		else:
			Skins.draw_frame(arena, da, _unit_art_rect(_unit_art_size()), Rect2(Vector2(float(deposit_frame * 128), 640.0), Vector2(128, 128)), deposit_skin, deposit_key, presentation, visual_time)
		arena.draw_set_transform_matrix(_iso_transform())
		arena.draw_set_transform_matrix(_sprite_transform(dp).scaled_local(Vector2.ONE * (_unit_art_size().y / 112.0)))
		_draw_deposit_effect(Vector2.ZERO, float(deposit["age"]), int(deposit["amount"]))
		arena.draw_set_transform_matrix(_iso_transform())
	# Play the defeat row once before removing fallen units from the screen.
	for fallen in fallen_actors:
		var death_p: Vector2 = _point(int(fallen["lane"]), float(fallen["position"]), int(fallen["side"]))
		if not _in_camera(death_p, 100.0):
			continue
		var death_appearance: Dictionary = fallen.get("appearance", _actor_appearance(fallen, bool(fallen.get("guard", false))))
		var death_key: String = death_appearance["key"]
		var death_skin: String = death_appearance["skin"]
		var death_atlas: Texture2D = _skin_atlas(death_key, death_skin)
		var death_age: float = float(fallen["age"]) + minf(visual_step_elapsed, SIM_STEP)
		var death_frame: int = Pose.once(death_age, 0.8)
		var dying: float = clampf(death_age / 0.8, 0.0, 1.0)
		var death_tilt: float = 0.0 if presentation.reduced_motion else 0.12 * sin(dying * PI * 0.5)
		var death_fade: float = 1.0 - smoothstep(0.70, 1.0, dying)
		var fallen_transform := _directional_sprite_transform(death_p, _travel_facing(int(fallen["side"]), bool(fallen.get("returning", false))), death_tilt)
		arena.draw_set_transform_matrix(fallen_transform)
		if Skins.path(death_skin, death_key).is_empty() and death_key == "goblin_raider" and goblin_action_strips.has("death"):
			var death_strip: Texture2D = goblin_action_strips["death"]
			var death_count: int = death_strip.get_width() / 192
			var f: int = mini(death_count - 1, int(death_age / 0.8 * death_count))
			Skins.draw_frame(arena, death_strip, _unit_art_rect(_unit_art_size()), Rect2(Vector2(float(f * 192), 0), Vector2(192, 192)), death_skin, death_key, presentation, visual_time, death_fade)
		else:
			Skins.draw_frame(arena, death_atlas, _unit_art_rect(_unit_art_size()), Rect2(Vector2(float(death_frame * 128), 512.0), Vector2(128, 128)), death_skin, death_key, presentation, visual_time, death_fade)
		arena.draw_set_transform_matrix(_iso_transform())
	for spark in hit_sparks:
		var p: Vector2 = spark["p"]
		var life: float = float(spark["life"]) / 0.5
		var color := Color("ffdd8c") if spark["friendly"] else Color("ff748f")
		arena.draw_circle(p + Vector2(0, -29), 23.0 * (1.0 - life), Color(color.r, color.g, color.b, life * 0.2))
		var spark_count: int = 3 if presentation.effective_quality == "battery" or presentation.reduced_motion else 6
		for k in spark_count:
			var angle: float = TAU * float(k) / float(spark_count) + visual_time
			var direction := Vector2(cos(angle), sin(angle))
			arena.draw_line(p + Vector2(0, -29) + direction * 7.0, p + Vector2(0, -29) + direction * (10.0 + (1.0 - life) * 23.0), Color(color.r, color.g, color.b, life), 2.5)
	for i in presentation.ambient_count():
		var gx := center.x + sin(float(i) * 5.12 + visual_time * 0.7) * w * 0.65
		var gy := center.y + cos(float(i) * 4.73 + visual_time * 0.4) * h * 0.48
		arena.draw_circle(Vector2(gx, gy), 2.2, Color("ffdf7a", 0.6))
	arena.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Fixed-size, screen-space danger badges remain legible on compact phones.
	# Mark only enemies approaching our vault; returning raiders no longer count.
	if phase == "ATTACK" and not tutorial_mode:
		var threatened_lanes: Array[int] = _incoming_threats()
		for path in 3:
			if threatened_lanes[path] <= 0:
				continue
			var alert: Vector2 = _sprite_transform(_point(path, 0.085, 0)).origin
			var pulse: float = 0.75 if presentation.reduced_motion else 0.68 + 0.24 * sin(visual_time * 5.0 + float(path))
			arena.draw_circle(alert, 15.5, Color("491e28", 0.87))
			arena.draw_arc(alert, 17.0, 0.0, TAU, 20, Color("ff8265", pulse), 2.5)
			arena.draw_string(arena.get_theme_default_font(), alert + Vector2(-9, 5), str(threatened_lanes[path]), HORIZONTAL_ALIGNMENT_CENTER, 18, 14, Color.WHITE)
	if presentation.show_fps:
		draw_cost_ms = float(Time.get_ticks_usec() - draw_started) / 1000.0
	# No minimap: the entire battlefield is always visible.

func _draw_attack_effect(p: Vector2, character_key: String, facing: float, friendly: bool, remaining_attack: float, skin: String = "classic") -> void:
	# Lightweight world-space effects; sprite anatomy comes from the actual atlas frames.
	var progress: float = clampf(1.0 - remaining_attack / 0.45, 0.0, 1.0)
	var energy: float = sin(progress * PI)
	if energy <= 0.03:
		return
	var tip := p + Vector2(facing * 19.0, -48.0)
	var faction_color := Color("81dfff", 0.72 * energy) if friendly else Color("ff8b6e", 0.72 * energy)
	var spectral_color := Color("8affed", 0.75 * energy)
	if character_key in ["arcane_mage", "void_weaver", "elf_saboteur"]:
		var spell_color: Color = spectral_color if Skins.spectral(skin) else Color("ffcf79", 0.7 * energy) if skin in ["royal_oath", "mintbound"] else Color("c49bff", 0.7 * energy)
		arena.draw_arc(tip, 14.0 + 17.0 * progress, 0.0, TAU, 20, spell_color, 2.6)
		for i in 4:
			var theta: float = progress * TAU + float(i) * TAU / 4.0
			arena.draw_circle(tip + Vector2(cos(theta), sin(theta)) * 24.0, 3.0, faction_color)
	elif character_key == "elf_ranger":
		var arrow_base := p + Vector2(facing * 6.0, -52.0)
		var arrow_head := arrow_base + Vector2(facing * (15.0 + 42.0 * progress), -6.0)
		arena.draw_line(arrow_base, arrow_head, Color("c9f4b0", energy), 3.0)
		arena.draw_line(arrow_head, arrow_head + Vector2(-facing * 10.0, -5.0), Color("c9f4b0", energy), 2.0)
		arena.draw_line(arrow_head, arrow_head + Vector2(-facing * 10.0, 5.0), Color("c9f4b0", energy), 2.0)
	elif character_key == "shadow_wolf":
		for i in 3:
			var origin := tip + Vector2(0, float(i - 1) * 12.0)
			arena.draw_arc(origin, 16.0, -0.8 + progress, 1.5 + progress, 12, Color("d2baff", 0.78 * energy), 2.5)
	elif character_key == "goblin_saboteur" or character_key == "void_stalker":
		for i in 5:
			var drift: float = float(i) * 1.7 + progress * 3.0
			arena.draw_circle(tip + Vector2(cos(drift) * 14.0, sin(drift) * 12.0), 3.0 + float(i % 2), Color("9dff80", 0.64 * energy))
	elif character_key in ["dwarf_defender", "void_sentinel", "elf_defender"]:
		arena.draw_arc(tip, 20.0, -1.5 + progress, 0.6 + progress * 2.0, 18, spectral_color if Skins.spectral(skin) else Color("ffd48c", 0.85 * energy), 4.0)
	elif character_key == "dwarf_carrier" or character_key == "void_collector":
		arena.draw_arc(tip, 18.0, -0.5 + progress, 1.1 + progress * 1.8, 16, Color("f7c76a", 0.7 * energy), 3.0)
	else:
		arena.draw_arc(tip, 18.0, -1.2 + progress, 1.2 + progress * 1.7, 17, faction_color, 3.3)

func _draw_carried_gold(p: Vector2, facing: float, amount: int) -> void:
	# Visible payload travels with the carrier, rather than drawing a deposit pose.
	var coin_p := p + Vector2(-facing * 15.0, -69.0)
	var glimmer: float = 0.45 + 0.35 * sin(visual_time * 7.0 + p.x)
	arena.draw_circle(coin_p, 6.0 + minf(float(amount) / 100.0, 3.0), Color("ecae43", 0.9))
	arena.draw_arc(coin_p, 4.5, 0.0, TAU, 12, Color("fff2bc", glimmer), 1.8)

func _draw_deposit_effect(p: Vector2, age: float, amount: int) -> void:
	var t: float = clampf(age / 0.75, 0.0, 1.0)
	var alpha: float = 1.0 - t
	for i in 5:
		var angle: float = TAU * float(i) / 5.0 + t * 1.5
		var spread: float = 8.0 + 32.0 * t
		var location := p + Vector2(cos(angle) * spread, -64.0 - t * 26.0 + sin(angle) * 10.0)
		arena.draw_circle(location, 2.8 + minf(float(amount) / 180.0, 2.0), Color("ffd56a", alpha))

func _campaign_artifact_texture() -> Texture2D:
	return BOWL_ART if campaign_state != null and str(campaign_state.mission.get("id", "")) == "void_bowl" else MEMORY_STONE_ART

func _draw_campaign_marks() -> void:
	if campaign_index < 0 or campaign_state == null:
		return
	if campaign_state.elf != null: _draw_elf_marks()
	if campaign_state.rule() == "witnesses":
		# Three small, fixed-cost stamps by the landing stages. A delivered
		# print turns jade; the HUD also lists missing lanes for colourblind play.
		var size_px := Vector2(26, 28) / camera_zoom
		for road in 3:
			var landing := _point(road, 0.18, 0) - Vector2(size_px.x * 0.5, size_px.y * 1.15)
			var ink := Color(0.52, 0.50, 0.55, 0.85) if campaign_state.needs_witness(road) else Color.WHITE
			arena.draw_texture_rect(PRINT_ART, Rect2(landing, size_px), false, ink)
	if bool(campaign_state.mission.get("vanishing_roads", false)):
		for path in 2:
			if campaign_state.lane_open(path, wave): continue
			var erased := PackedVector2Array()
			for step in 13: erased.append(_point(path, float(step) / 12.0, 0))
			arena.draw_polyline(erased, Color(0.06, 0.02, 0.12, 0.85), 70.0, true)
	var warning: int = campaign_state.danger_lane(wave)
	var heist: bool = campaign_state.rule() == "heist"
	var marked: int = campaign_state.artifact_lane(wave) if heist else campaign_state.boss_lane(wave)
	var escort: bool = campaign_state.rule() == "escort"
	for path in 3:
		if path != warning and (path != marked or (not escort and not heist and campaign_state.boss_max <= 0.0)):
			continue
		var points := PackedVector2Array()
		for step in 25:
			points.append(_point(path, float(step) / 24.0, 0))
		var color := Color("ffa477", 0.38) if path == warning else Color("92fff0", 0.24) if escort or heist else Color("ffd781", 0.25)
		arena.draw_polyline(points, color, 10.0 if path != warning else 44.0, true)
		if heist and campaign_state.artifact_state == "vault":
			var marker: Vector2 = _point(path, 0.96, 0)
			var item_size := Vector2(36, 36) / camera_zoom
			arena.draw_texture_rect(_campaign_artifact_texture(), Rect2(marker - item_size * Vector2(0.5, 1.0), item_size), false)
		if path == warning and campaign_state.rule() == "collapse":
			for step in range(2, 23, 3):
				var p: Vector2 = points[step]
				arena.draw_line(p + Vector2(-12, -18), p + Vector2(12, 18), Color("261322", 0.80), 8.0, true)

func _draw_elf_marks() -> void:
	var trial = campaign_state.elf
	var mission: Dictionary = campaign_state.mission
	var road: int = trial.vigil_lane(wave)
	if road >= 0:
		var fire_at := _point(road, 0.28, 0)
		var pulse: float = 1.0 if presentation.reduced_motion else 0.86 + 0.14 * sin(visual_time * 4.0)
		arena.draw_circle(fire_at, 30, Color(0.94, 0.47, 0.13, 0.22 * pulse))
		arena.draw_arc(fire_at, 22, 0, TAU, 22, Color(1.0, 0.78, 0.32, 0.86), 3.0, true)
		arena.draw_colored_polygon(PackedVector2Array([fire_at + Vector2(0, -21), fire_at + Vector2(10, -5), fire_at + Vector2(0, 9), fire_at + Vector2(-10, -5)]), Color(1.0, 0.79, 0.38, pulse))
	if campaign_state.rule() == "elf_runes":
		# The three stones look identical: art never spoils the answer.
		for path in 3:
			var mark := _point(path, trial.RUNE_POSITION, 0)
			arena.draw_colored_polygon(PackedVector2Array([mark + Vector2(0, -23), mark + Vector2(17, 0), mark + Vector2(0, 14), mark + Vector2(-17, 0)]), Color("29495c"))
			arena.draw_arc(mark - Vector2(0, 4), 14, 0, TAU, 17, Color("c9e6d3"), 2.0, true)
	road = trial.flood_lane(wave)
	if road >= 0:
		var water := PackedVector2Array()
		for step in 13: water.append(_point(road, float(step) / 12.0, 0))
		arena.draw_polyline(water, Color(0.12, 0.49, 0.89, 0.41), 89.0, true)
		arena.draw_polyline(water, Color(0.58, 0.84, 0.99, 0.64), 5.0, true)
	elif bool(mission.get("elf_wedding", false)) or (bool(mission.get("elf_sun", false)) and trial.solar_phase(wave) == 1 and not campaign_state.boss_defeated):
		var vows := PackedVector2Array()
		var start: float = trial.MIDDAY_FROM if bool(mission.get("elf_sun", false)) else 0.0
		for step in 13: vows.append(_point(1, lerpf(start, 1.0, float(step) / 12.0), 0))
		var color := Color(0.98, 0.55, 0.24, 0.32) if start > 0 else Color(0.58, 0.96, 0.83, 0.26)
		arena.draw_polyline(vows, color, 48.0, true)

func _draw_minimap() -> void:
	# Fixed screen-space overview, independent from the scrolling battlefield.
	var origin := Vector2(arena.size.x - 132.0, 16.0)
	var rect := Rect2(origin, Vector2(116, 102))
	arena.draw_rect(rect.grow(4), Color("081522", 0.82))
	arena.draw_rect(rect, Color("2b5548", 0.95))
	for path in 3:
		var points := PackedVector2Array()
		for step in 25:
			var world := _point(path, float(step) / 24.0, 0)
			points.append(origin + Vector2(58, 51) + _iso_project(world) / 23.0)
		arena.draw_polyline(points, Color("cfb88a"), 3.0, true)
	arena.draw_circle(origin + Vector2(10, 51), 5, Color("7ab6ff"))
	arena.draw_circle(origin + Vector2(106, 51), 5, Color("ff7b9b"))
	var viewport_center: Vector2 = _iso_unproject(-camera_offset / camera_zoom)
	var camera_marker := origin + Vector2(58, 51) + _iso_project(viewport_center) / 23.0
	camera_marker.x = clampf(camera_marker.x, origin.x + 5.0, origin.x + 111.0)
	camera_marker.y = clampf(camera_marker.y, origin.y + 5.0, origin.y + 97.0)
	arena.draw_rect(Rect2(camera_marker - Vector2(6, 6), Vector2(12, 12)), Color("f9f5dc"), false, 2.0)

func _draw_rock(p: Vector2, seed: float) -> void:
	var size: float = 9.0 + fposmod(seed * 7.1, 13.0)
	arena.draw_circle(p + Vector2(5, 8), size, Color("0b2627", 0.3))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-size, 5), p + Vector2(-size * 0.6, -size * 0.65), p + Vector2(size * 0.35, -size), p + Vector2(size, 0), p + Vector2(size * 0.5, size * 0.55)]), Color("536b66"))
	arena.draw_line(p + Vector2(-size * 0.6, -size * 0.65), p + Vector2(size * 0.35, -size), Color("a1b3a1", 0.65), 2.0)

func _draw_flowers(p: Vector2, seed: float) -> void:
	for k in 5:
		var offset := Vector2(sin(seed + float(k) * 4.3) * 15.0, cos(seed + float(k) * 2.1) * 10.0)
		arena.draw_line(p + offset, p + offset + Vector2(0, -7), Color("548d59"), 2.0)
		arena.draw_circle(p + offset + Vector2(0, -8), 3.0, Color("f5d28b") if k % 2 == 0 else Color("b7a0e6"))

func _draw_ruin(p: Vector2, seed: int) -> void:
	var stone := Color("68716d") if seed % 2 == 0 else Color("77776b")
	arena.draw_circle(p + Vector2(12, 18), 61, Color("0c2325", 0.3))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -36), p + Vector2(64, 0), p + Vector2(0, 32), p + Vector2(-64, 0)]), Color("444e4a"))
	arena.draw_arc(p, 44, 0.0, TAU, 32, Color("8d8875"), 6.0)
	for k in 4:
		var a: float = float(k) * TAU / 4.0 + 0.4
		var pillar := p + Vector2(cos(a) * 38.0, sin(a) * 22.0)
		arena.draw_rect(Rect2(pillar + Vector2(-9, -31), Vector2(18, 34)), stone.darkened(0.35))
		arena.draw_rect(Rect2(pillar + Vector2(-9, -36), Vector2(18, 10)), stone.lightened(0.28))
	arena.draw_arc(p, 27, visual_time * 0.25, visual_time * 0.25 + PI * 1.5, 24, Color("6ce8d4", 0.65), 3.0)
	arena.draw_circle(p, 6.0 + sin(visual_time * 2.0 + float(seed)) * 2.0, Color("a6fff0"))

func _draw_tree(p: Vector2, seed: float) -> void:
	var size: float = 85.0 + fposmod(seed * 11.0, 45.0)
	_draw_iso_sprite(pine_texture, p, Vector2(size * 0.72, size))

func _draw_tree_parts(p: Vector2, size: float, seed: float) -> void:
	# Broadleaf crowns are layered and shaded, with visible trunks and depth.
	var sway: float = sin(visual_time * 0.85 + seed) * 2.2
	var crown := p + Vector2(sway, -size * 1.8)
	_draw_tree_canopy(p, crown, size, seed)

func _draw_tree_canopy(p: Vector2, crown: Vector2, size: float, seed: float) -> void:
	arena.draw_circle(p + Vector2(13, 12), size * 1.15, Color("0d2625", 0.42))
	arena.draw_line(p + Vector2(0, 4), crown + Vector2(0, 10), Color("59452f"), 9.0)
	var deep := Color("173b34") if int(seed) % 3 == 0 else Color("234a39")
	var mid := Color("366a4b") if int(seed) % 3 == 0 else Color("477853")
	arena.draw_circle(crown + Vector2(-size * 0.55, 5), size * 0.88, deep)
	arena.draw_circle(crown + Vector2(size * 0.58, 3), size * 0.85, deep)
	arena.draw_circle(crown + Vector2(0, -size * 0.35), size * 1.12, mid)
	arena.draw_circle(crown + Vector2(-size * 0.4, -size * 0.7), size * 0.65, Color("5e9160", 0.72))
	arena.draw_circle(crown + Vector2(size * 0.3, -size * 0.8), size * 0.42, Color("8caf71", 0.38))

func _draw_crystal(p: Vector2, seed: float) -> void:
	var pulse: float = 1.0 + sin(visual_time * 2.0 + seed) * 0.07
	arena.draw_circle(p + Vector2(0, -24), 32.0 * pulse, Color("6de7ff", 0.10))
	_draw_iso_sprite(crystal_texture, p, Vector2(54, 70) * pulse)

func _draw_fort(p: Vector2, color: Color, side: int) -> void:
	var glow := Color("f9d786") if side == 0 else Color("e88af1")
	# Render detailed fantasy vault artwork in the battlefield world.
	arena.draw_circle(p + Vector2(0, -70), 83, Color(glow.r, glow.g, glow.b, 0.10))
	_draw_iso_sprite(vault_texture, p + Vector2(0, 48), Vector2(250, 250), Color("ffffff") if side == 0 else Color("ffc0bd"))

func _draw_fort_body(p: Vector2, color: Color, glow: Color) -> void:
	# Tall isometric keep with shaded side walls, roof planes and battlements.
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-77, 18), p + Vector2(0, 55), p + Vector2(77, 18), p + Vector2(0, -20)]), Color("102b30", 0.65))
	var foundation := PackedVector2Array([p + Vector2(0, -8), p + Vector2(62, 20), p + Vector2(0, 48), p + Vector2(-62, 20)])
	arena.draw_colored_polygon(foundation, color.darkened(0.48))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-52, -13), p + Vector2(0, 9), p + Vector2(0, 40), p + Vector2(-52, 17)]), color.darkened(0.34))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 9), p + Vector2(52, -13), p + Vector2(52, 17), p + Vector2(0, 40)]), color.darkened(0.57))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -94), p + Vector2(42, -74), p + Vector2(42, -9), p + Vector2(0, 12)]), color.darkened(0.42))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-42, -74), p + Vector2(0, -94), p + Vector2(0, 12), p + Vector2(-42, -9)]), color.lightened(0.12))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -124), p + Vector2(48, -93), p + Vector2(0, -69), p + Vector2(-48, -93)]), color.darkened(0.55))
	arena.draw_line(p + Vector2(0, -124), p + Vector2(-48, -93), glow, 3.0)
	arena.draw_line(p + Vector2(0, -124), p + Vector2(48, -93), glow.darkened(0.3), 3.0)
	for side in [-1, 1]:
		var x: float = float(side) * 33.0
		arena.draw_colored_polygon(PackedVector2Array([p + Vector2(x - 10, -81), p + Vector2(x + 10, -81), p + Vector2(x + 10, -100), p + Vector2(x - 10, -100)]), color.lightened(0.25))
		arena.draw_rect(Rect2(p + Vector2(x - 5, -65), Vector2(10, 20)), Color("162735"))
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -4), p + Vector2(0, -11), p + Vector2(12, -4), p + Vector2(12, 19), p + Vector2(0, 26), p + Vector2(-12, 19)]), Color("0c1a2b"))
	arena.draw_circle(p + Vector2(0, -79), 16.0 + sin(visual_time * 2.0) * 2.0, Color(glow.r, glow.g, glow.b, 0.25))
	arena.draw_circle(p + Vector2(0, -79), 7, glow)
	arena.draw_circle(p + Vector2(0, -79), 2, Color.WHITE)
	arena.draw_line(p + Vector2(-47, -13), p + Vector2(-47, 15), glow.darkened(0.35), 2.0)

func _draw_character(p: Vector2, color: Color, unit: Dictionary) -> void:
	var friendly: bool = unit["side"] == 0
	var faction: int = selected_race if friendly else bot_race
	var radius: float = 15.0 if unit["kind"] == 1 else 12.0
	var moving: float = sin(visual_time * 10.0 + float(unit["position"]) * 13.0)
	var cloak := color.darkened(0.48)
	arena.draw_circle(p + Vector2(0, 14), radius + 5.0, Color("0a1421", 0.5))
	# Two walking feet and a trailing cloak, distinct from circular placeholder units.
	arena.draw_line(p + Vector2(-5, 5), p + Vector2(-7 + moving * 3.0, 15), Color("292637"), 5.0)
	arena.draw_line(p + Vector2(5, 5), p + Vector2(7 - moving * 3.0, 15), Color("292637"), 5.0)
	arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-radius, -7), p + Vector2(radius, -7), p + Vector2(radius + 4, 11), p + Vector2(-radius - 4, 11)]), cloak)
	arena.draw_rect(Rect2(p + Vector2(-radius + 3, -5), Vector2(radius * 2.0 - 6, 14)), color)
	arena.draw_line(p + Vector2(-radius + 3, 2), p + Vector2(radius - 3, 2), Color("e7bd73"), 3.0)
	arena.draw_circle(p + Vector2(0, -12), radius * 0.83, Color("f1c7a5") if faction != 3 else Color("2c2545"))
	match faction:
		0:
			# Dwarf: steel helm, heavy golden beard and hammer.
			arena.draw_rect(Rect2(p + Vector2(-radius, -21), Vector2(radius * 2.0, 7)), Color("aebdcc"))
			arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -8), p + Vector2(0, 5), p + Vector2(8, -8)]), Color("dc9749"))
			arena.draw_line(p + Vector2(radius + 4, -3), p + Vector2(radius + 8, -24), Color("b9a78b"), 3.0)
			arena.draw_rect(Rect2(p + Vector2(radius + 1, -27), Vector2(15, 8)), Color("c7d3df"))
		1:
			# Goblin: green face, long pointed ears, curved dagger.
			arena.draw_circle(p + Vector2(0, -12), radius * 0.8, Color("88bc69"))
			arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -15), p + Vector2(-radius - 10, -23), p + Vector2(-radius + 3, -7)]), Color("80b56b"))
			arena.draw_colored_polygon(PackedVector2Array([p + Vector2(8, -15), p + Vector2(radius + 10, -23), p + Vector2(radius - 3, -7)]), Color("80b56b"))
			arena.draw_line(p + Vector2(radius + 2, 3), p + Vector2(radius + 13, -13), Color("c8dce1"), 3.0)
		2:
			# Elf: silver circlet, pointed ears, glowing moon staff.
			arena.draw_line(p + Vector2(-radius + 3, -14), p + Vector2(-radius - 9, -23), Color("ccecff"), 4.0)
			arena.draw_line(p + Vector2(radius - 3, -14), p + Vector2(radius + 9, -23), Color("ccecff"), 4.0)
			arena.draw_arc(p + Vector2(0, -16), radius * 0.8, PI, TAU, 12, Color("e8f5ff"), 3.0)
			arena.draw_line(p + Vector2(radius + 7, -23), p + Vector2(radius + 7, 10), Color("e0f0ff"), 3.0)
			arena.draw_circle(p + Vector2(radius + 7, -25), 5.0 + sin(visual_time * 4.0) * 1.0, Color("93eaff"))
		3:
			# Voidborn: faceless hood, violet eyes and twin astral blades.
			arena.draw_colored_polygon(PackedVector2Array([p + Vector2(-radius, -13), p + Vector2(0, -radius - 23), p + Vector2(radius, -13)]), Color("302446"))
			arena.draw_line(p + Vector2(-5, -12), p + Vector2(-2, -12), Color("d69aff"), 2.0)
			arena.draw_line(p + Vector2(2, -12), p + Vector2(5, -12), Color("d69aff"), 2.0)
			arena.draw_line(p + Vector2(-radius, 4), p + Vector2(-radius - 12, -15), Color("b887ff"), 4.0)
			arena.draw_line(p + Vector2(radius, 4), p + Vector2(radius + 12, -15), Color("b887ff"), 4.0)
			arena.draw_arc(p, radius + 7.0, visual_time, visual_time + PI * 0.8, 12, Color("b66aff", 0.65), 2.0)
	if faction != 3:
		arena.draw_circle(p + Vector2(-4, -12), 1.8, Color("182234"))
		arena.draw_circle(p + Vector2(4, -12), 1.8, Color("182234"))
	if unit["carried"] > 0:
		arena.draw_circle(p + Vector2(13, -22), 8, Color("f6b83f"))
		arena.draw_circle(p + Vector2(11, -25), 3, Color("fff3b1"))
	if unit["stunned"] > 0.0:
		for i in 3:
			var a := visual_time * 4.0 + float(i) * TAU / 3.0
			arena.draw_circle(p + Vector2(cos(a) * 18.0, -24 + sin(a) * 7.0), 3, Color("fff09a"))
