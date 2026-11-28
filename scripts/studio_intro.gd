extends Control
## Cold-launch entry only. Reloading main.tscn after a duel never replays this.
const Brand = preload("res://scripts/studio_branding.gd")
const Preferences = preload("res://scripts/mobile_settings.gd")
var preferences = Preferences.new()
var hold_seconds := 2.8
var elapsed := 0.0
var skip_requested := false
var finishing := false
var load_failed := false
var load_requested := false
var main_scene: PackedScene
var column: VBoxContainer
var emblem: TextureRect
var heading: Label
var author: Label
var status: Label
var progress: ProgressBar
var skip: Button

func _ready() -> void:
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)
	get_tree().quit_on_go_back = false
	_build()
	resized.connect(_layout)
	_layout()
	_request_load()

func _text(pl: String, en: String) -> String:
	return pl if preferences.language == "pl" else en

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)
	return label

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("08090d")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 24
	center.offset_right = -24
	center.offset_top = 8
	center.offset_bottom = -84
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	emblem = TextureRect.new()
	emblem.name = "StudioEmblem"
	emblem.texture = Brand.EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(emblem)
	heading = _label("DRAGONFORGE", 44, Color("ffd5c1"))
	heading.name = "StudioName"
	heading.add_theme_font_override("font", Brand.FONT)
	var suffix := _label("S T U D I O", 20, Color("ee7753"))
	suffix.add_theme_font_override("font", Brand.FONT)
	author = _label(Brand.credit(preferences.language), 22, Color("e7dedb"))
	author.name = "CreatorCredit"
	progress = ProgressBar.new()
	progress.name = "StartupLoadProgress"
	progress.custom_minimum_size.y = 4
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color("251517")
	progress.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("bd402b")
	progress.add_theme_stylebox_override("fill", fill)
	column.add_child(progress)
	status = _label(_text("Ładowanie świata…", "Loading the world…"), 17, Color("b7a4a0"))
	status.name = "StudioLoadingStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	skip.pressed.connect(func():
		if load_failed: _request_load()
		else: request_skip())
	add_child(skip)
	if not preferences.reduced_motion: column.modulate.a = 0.0

func _layout() -> void:
	if column == null: return
	column.custom_minimum_size.x = maxf(240, minf(size.x - 48, 560))
	emblem.custom_minimum_size.y = minf(maxf(64, size.y - 280), minf(300, minf(size.y * 0.38, size.x * 0.65)))
	heading.add_theme_font_size_override("font_size", clampi(int(size.x / 12.5), 22, 30 if size.y < 480 else 44))
	skip.position = Vector2(maxf(16, size.x * 0.5 - 160), size.y - 72)
	skip.size = Vector2(minf(320, size.x - 32), 54)

func _request_load() -> void:
	load_failed = false
	skip.disabled = false
	skip.text = _text("DOTKNIJ, ABY POMINĄĆ", "TAP TO SKIP")
	status.text = _text("Ładowanie świata…", "Loading the world…")
	load_requested = ResourceLoader.load_threaded_request(Brand.MAIN_SCENE, "PackedScene") == OK
	if not load_requested:
		_loading_failed()

func _exit_tree() -> void:
	# Finish an outstanding load before Godot tears its resource loaders down.
	# This also makes early application exit safe while the splash is visible.
	if load_requested and main_scene == null:
		var state := ResourceLoader.load_threaded_get_status(Brand.MAIN_SCENE)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(Brand.MAIN_SCENE)

func _loading_failed() -> void:
	load_failed = true
	status.text = _text("Nie udało się wczytać gry.", "The game could not be loaded.")
	skip.text = _text("SPRÓBUJ PONOWNIE", "TRY AGAIN")
	skip.disabled = false

func request_skip() -> void:
	if finishing or load_failed: return
	skip_requested = true
	skip.disabled = true
	skip.text = _text("ŁADOWANIE…", "LOADING…")
	if main_scene != null: _finish()

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		request_skip()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
		request_skip()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: request_skip()

func _process(delta: float) -> void:
	if finishing: return
	elapsed += delta
	if not preferences.reduced_motion:
		column.modulate.a = minf(1.0, elapsed / 0.35)
	if load_failed: return
	if main_scene == null:
		var loading: Array = []
		var state := ResourceLoader.load_threaded_get_status(Brand.MAIN_SCENE, loading)
		if not loading.is_empty(): progress.value = float(loading[0]) * 100.0
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			main_scene = ResourceLoader.load_threaded_get(Brand.MAIN_SCENE) as PackedScene
			if main_scene == null:
				_loading_failed()
				return
			progress.value = 100
			status.text = _text("Vault Wars • Testament Umarłych Bogów", "Vault Wars • Testament of the Dead Gods")
		elif state in [ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
			_loading_failed()
	if main_scene != null and (skip_requested or elapsed >= hold_seconds): _finish()

func _finish() -> void:
	if finishing: return
	finishing = true
	set_process(false)
	if preferences.reduced_motion:
		call_deferred("_open_game")
	else:
		var fade := create_tween()
		fade.tween_property(column, "modulate:a", 0.0, 0.18)
		fade.finished.connect(_open_game)

func _open_game() -> void:
	if get_tree().change_scene_to_packed(main_scene) != OK:
		finishing = false
		column.modulate.a = 1.0
		_loading_failed()
		set_process(true)
