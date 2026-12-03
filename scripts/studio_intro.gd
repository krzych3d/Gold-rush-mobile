extends Control
## Cold launch only. A single opaque canvas covers both asset loading and the
## real menu's initialization; replay still reloads main.tscn directly.
const Brand = preload("res://scripts/studio_branding.gd")
const Preferences = preload("res://scripts/mobile_settings.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
const ENGINE_LOGO = preload("res://assets/branding/godot_engine_small_dark.svg")

var preferences = Preferences.new()
var skip_requested := false
var finishing := false
var load_failed := false
var load_requested := false
var main_scene: PackedScene
var pending_game: Node
var surface: Control
var background: ColorRect
var center: CenterContainer
var column: VBoxContainer
var loading_card: VBoxContainer
var emblem: TextureRect
var heading: Label
var loading_title: Label
var author: Label
var status: Label
var progress: ProgressBar
var skip: Button
var engine_logo: TextureRect

func _ready() -> void:
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
	get_tree().quit_on_go_back = false
	_build()
	surface.resized.connect(_layout)
	_layout()
	_request_load()

func _text(pl: String, en: String) -> String:
	return pl if preferences.language == "pl" else en

func _label(parent: Control, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _build() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ColdLaunchCanvas"
	layer.layer = 200
	add_child(layer)
	surface = Control.new()
	surface.name = "StartupLoadingSurface"
	layer.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_STOP
	surface.gui_input.connect(_gui_input)
	background = ColorRect.new()
	background.name = "StartupOpaqueBackground"
	background.color = Color("08090d") # Same color as the native Godot splash.
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	center = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	emblem = TextureRect.new()
	emblem.name = "StudioEmblem"
	emblem.texture = Brand.EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(emblem)

	loading_card = VBoxContainer.new()
	loading_card.name = "VaultWarsLoading"
	loading_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(loading_card)
	loading_title = _label(loading_card, "VAULT WARS", 44, Color("f5d894"))
	loading_title.add_theme_font_override("font", Brand.FONT)
	_label(loading_card, "◆       ✦       ◆", 16, Color("b76d42"))
	loading_card.hide()

	# Keep the crest and both credits on the shared surface during skip
	# and menu setup; only the secondary Vault Wars title changes.
	heading = _label(column, Brand.STUDIO, 34, Color("ffd2a9"))
	heading.name = "StudioName"
	heading.add_theme_font_override("font", Brand.FONT)
	author = _label(column, Brand.credit(preferences.language), 22, Color("f2e7dd"))
	author.name = "CreatorCredit"

	progress = ProgressBar.new()
	progress.name = "StartupLoadProgress"
	progress.custom_minimum_size.y = 5
	progress.step = 0.0
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("2c1f23")
	progress.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("da9861")
	progress.add_theme_stylebox_override("fill", fill)
	column.add_child(progress)
	status = _label(column, _text("Ładowanie świata…", "Loading the world…"), 18, Color("e7dedb"))
	status.name = "StudioLoadingStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	engine_logo = TextureRect.new()
	engine_logo.name = "GodotEngineLogo"
	engine_logo.texture = ENGINE_LOGO
	engine_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	engine_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	engine_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(engine_logo)
	_label(column, "Logo: Andrea Calabró · CC BY 4.0", 11, Color("b8a9ab"))

	skip = Button.new()
	skip.name = "SkipStudioIntro"
	skip.text = _text("DOTKNIJ, ABY POMINĄĆ", "TAP TO SKIP")
	skip.add_theme_font_override("font", Brand.FONT)
	skip.add_theme_font_size_override("font_size", 17)
	skip.add_theme_color_override("font_color", Color("f6c4ab"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("171015")
	normal.border_color = Color("873e31")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	for variation in ["normal", "hover", "pressed", "focus"]:
		skip.add_theme_stylebox_override(variation, normal)
	skip.pressed.connect(func() -> void:
		if load_failed: _request_load()
		else: request_skip())
	surface.add_child(skip)

func _layout() -> void:
	if not is_instance_valid(surface) or column == null: return
	var safe := MobileLayout.safe_rect(surface)
	if safe.size.x < 1.0 or safe.size.y < 1.0: return
	var compact: bool = safe.size.y < 500.0
	column.custom_minimum_size.x = minf(500.0, safe.size.x - 32.0)
	if loading_card.visible:
		emblem.custom_minimum_size.y = clampf(minf(safe.size.y * (0.20 if compact else 0.21), safe.size.x * 0.34), 52.0, 156.0)
	else:
		emblem.custom_minimum_size.y = clampf(minf(safe.size.y * (0.23 if compact else 0.32), safe.size.x * 0.54), 46.0, 250.0)
	var studio_size := clampi(int(safe.size.x / 15.0), 17, 26 if compact else 34)
	if loading_card.visible:
		studio_size = mini(studio_size, 29)
	heading.add_theme_font_size_override("font_size", studio_size)
	loading_title.add_theme_font_size_override("font_size", clampi(int(safe.size.x / 11.0), 22, 38 if compact else 49))
	author.add_theme_font_size_override("font_size", 19 if compact else 23)
	engine_logo.custom_minimum_size.y = 28 if compact else 42
	skip.size = Vector2(minf(320, safe.size.x - 32), 52)
	skip.position = Vector2(safe.get_center().x - skip.size.x * 0.5, safe.end.y - 62)
	# Anchored offsets recover the requested safe rectangle after child
	# minimum sizes change, including when a large landscape view shrinks.
	center.offset_left = safe.position.x + 16.0
	center.offset_top = safe.position.y + 6.0
	center.offset_right = safe.end.x - surface.size.x - 16.0
	center.offset_bottom = safe.end.y - surface.size.y - (70.0 if skip.visible else 6.0)

func _request_load() -> void:
	load_failed = false
	progress.value = 0.0
	if skip_requested:
		_show_loading()
	else:
		skip.show()
		skip.text = _text("DOTKNIJ, ABY POMINĄĆ", "TAP TO SKIP")
	status.text = _text("Ładowanie świata…", "Loading the world…")
	load_requested = ResourceLoader.load_threaded_request(Brand.MAIN_SCENE, "PackedScene") == OK
	if not load_requested:
		_loading_failed()

func _exit_tree() -> void:
	# If launch is cancelled, never leave a second scene mounted beside us.
	if is_instance_valid(pending_game):
		pending_game.queue_free()
	# Finish an outstanding threaded read before engine resources shut down.
	if load_requested:
		var state := ResourceLoader.load_threaded_get_status(Brand.MAIN_SCENE)
		if state != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(Brand.MAIN_SCENE)

func _loading_failed() -> void:
	finishing = false
	load_failed = true
	load_requested = false
	main_scene = null
	_show_loading()
	status.text = _text("Nie udało się wczytać gry.", "The game could not be loaded.")
	skip.text = _text("SPRÓBUJ PONOWNIE", "TRY AGAIN")
	skip.show()
	_layout()
	set_process(true)

func _show_loading() -> void:
	loading_card.show()
	skip.hide()
	_layout()

func request_skip() -> void:
	if finishing or load_failed or skip_requested: return
	skip_requested = true
	_show_loading()

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		request_skip()
		surface.accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
		if load_failed and event.keycode in [KEY_ENTER, KEY_SPACE]:
			_request_load()
		else:
			request_skip()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		request_skip()

func _process(_delta: float) -> void:
	if finishing or load_failed or not load_requested: return
	var loading: Array = []
	var state := ResourceLoader.load_threaded_get_status(Brand.MAIN_SCENE, loading)
	if not loading.is_empty():
		progress.value = clampf(float(loading[0]), 0.0, 1.0) * 100.0
	if state == ResourceLoader.THREAD_LOAD_LOADED:
		main_scene = ResourceLoader.load_threaded_get(Brand.MAIN_SCENE) as PackedScene
		load_requested = false
		if main_scene == null or not main_scene.can_instantiate():
			_loading_failed()
			return
		progress.value = 100.0 # The resources are loaded. The menu is not ready yet.
		_finish()
	elif state in [ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
		if state == ResourceLoader.THREAD_LOAD_FAILED:
			ResourceLoader.load_threaded_get(Brand.MAIN_SCENE)
		_loading_failed()

func _finish() -> void:
	if finishing: return
	finishing = true
	_show_loading()
	status.text = _text("Przygotowuję menu…", "Preparing the menu…")
	# Let the new message reach the screen before synchronous scene creation.
	_mount_after_frame()

func _visible_frame() -> void:
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func _mount_after_frame() -> void:
	await _visible_frame()
	if is_inside_tree() and not is_queued_for_deletion():
		call_deferred("_mount_game")

func _mount_game() -> void:
	if not finishing or is_queued_for_deletion() or not is_inside_tree(): return
	pending_game = main_scene.instantiate()
	if not is_instance_valid(pending_game):
		_loading_failed()
		return
	var initial_mode := pending_game.process_mode
	# _ready() establishes the menu under the opaque CanvasLayer but hidden
	# game input and combat timers cannot consume events until the handoff.
	pending_game.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(pending_game)
	_commit_after_frame(initial_mode)

func _commit_after_frame(initial_mode: ProcessMode) -> void:
	await _visible_frame()
	if is_inside_tree() and not is_queued_for_deletion():
		call_deferred("_commit_game", initial_mode)

func _commit_game(initial_mode: ProcessMode) -> void:
	if not is_inside_tree() or not is_instance_valid(pending_game) or is_queued_for_deletion(): return
	var ready_game := pending_game
	pending_game = null
	get_tree().current_scene = ready_game
	ready_game.process_mode = initial_mode
	surface.hide()
	queue_free()
