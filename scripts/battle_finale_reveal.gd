extends Control
## A short visual handoff after the outcome is already final. It neither ends
## the match nor owns XP, loot, ads, campaign choices or a gameplay clock.
signal completed

const Epic = preload("res://scripts/epic_theme.gd")
const L10n = preload("res://scripts/localization.gd")
const MobileLayout = preload("res://scripts/mobile_layout.gd")
const DURATION := 1.45
const GOLD := Color("ffd584")
const EMBER := Color("ff9f87")
const SILVER := Color("c7dcfb")

var outcome := "draw"
var story := false
var reason := ""
var battery := false
var elapsed := 0.0

var _resolved := false
var _tint := SILVER
var _safe := Rect2()
var _sigil := Vector2.ZERO
var _unit := 1.0
var _heading: Label
var _reason: Label
var _skip: Button

func _ready() -> void:
	name = "BattleFinaleReveal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tint = GOLD if outcome == "win" else EMBER if outcome == "loss" else SILVER
	_heading = Label.new()
	_heading.name = "FinaleRevealTitle"
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.text = _title()
	add_child(_heading)
	_reason = Label.new()
	_reason.name = "FinaleRevealReason"
	_reason.text = reason
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reason.add_theme_color_override("font_color", Color("f0e5df"))
	add_child(_reason)
	_skip = Button.new()
	_skip.name = "SkipFinaleReveal"
	_skip.text = _bilingual("POMIŃ", "SKIP")
	_skip.pressed.connect(dismiss)
	add_child(_skip)
	Epic.button(_skip, false, 18)
	resized.connect(_layout)
	_layout()

func _bilingual(pl: String, en: String) -> String:
	return pl if L10n.language == "pl" else en

func _title() -> String:
	if story:
		return _bilingual("MISJA UKOŃCZONA", "MISSION COMPLETE") if outcome == "win" else _bilingual("MISJA NIEUDANA", "MISSION FAILED")
	match outcome:
		"win": return _bilingual("ZWYCIĘSTWO", "VICTORY")
		"loss": return _bilingual("PORAŻKA", "DEFEAT")
	return _bilingual("REMIS", "DRAW")

func _layout() -> void:
	_safe = MobileLayout.safe_rect(self)
	if _safe.size.x < 1.0 or _safe.size.y < 1.0: return
	_unit = clampf(minf(_safe.size.x / 680.0, _safe.size.y / 540.0), 0.48, 1.24)
	_sigil = _safe.position + Vector2(_safe.size.x * 0.5, _safe.size.y * 0.44) - Vector2(0, 47.0 * _unit)
	var text_width := minf(720.0, _safe.size.x - 26.0)
	var label_left := _sigil.x - text_width * 0.5
	var title_size := roundi(51.0 * _unit)
	while title_size > 18 and Epic.DISPLAY_FONT.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > text_width - 12:
		title_size -= 1
	Epic.heading(_heading, title_size)
	_heading.add_theme_color_override("font_color", _tint)
	_heading.position = Vector2(label_left, _sigil.y + 84.0 * _unit)
	_heading.size = Vector2(text_width, 62.0 * _unit)
	_reason.add_theme_font_size_override("font_size", maxi(14, roundi(21.0 * _unit)))
	_reason.size = Vector2(text_width, 48.0 * _unit)
	_skip.size = Vector2(minf(180.0, _safe.size.x - 32.0), 54.0)
	_skip.position = _safe.end - _skip.size - Vector2(16, 16)
	# Cinzel's measured line height may exceed the nominal box. Use its
	# actual rect so Polish headings never run into the reason when rotated.
	_reason.position = Vector2(label_left, _heading.get_rect().end.y + 7.0 * _unit)
	var lift := maxf(0.0, _reason.get_rect().end.y + 8.0 - _skip.position.y)
	_sigil.y -= lift
	_heading.position.y -= lift
	_reason.position.y -= lift
	queue_redraw()

func _process(delta: float) -> void:
	if _resolved: return
	elapsed += maxf(0.0, delta)
	if elapsed >= DURATION:
		dismiss()
		return
	queue_redraw()

func dismiss() -> void:
	if _resolved: return
	_resolved = true
	set_process(false)
	completed.emit()

func _paint(alpha: float) -> Color:
	return Color(_tint, alpha)

func _draw() -> void:
	var reach := smoothstep(0.0, 0.52, elapsed)
	# Keep contrast stable and avoid white flashes even on a bright battlefield.
	draw_rect(Rect2(Vector2.ZERO, size), Color("080b17", 0.965 + 0.02 * reach))
	if _safe.size.x < 1.0: return
	for ring in (2 if battery else 5):
		draw_circle(_sigil, (153.0 - 20.0 * ring) * _unit, _paint((0.022 + 0.012 * ring) * reach))
	var radius := (62.0 + 14.0 * reach) * _unit
	draw_circle(_sigil, radius - 5.0 * _unit, Color("141626", 0.98))
	var start := -PI * 0.5
	var edge := start + TAU * smoothstep(0.0, 0.48, elapsed)
	draw_arc(_sigil, radius, start, edge, 48, _paint(0.9), 2.4 * _unit, true)
	draw_arc(_sigil, radius - 10.0 * _unit, -edge, -start, 48, _paint(0.48), 1.1 * _unit, true)
	var flourish := minf(_safe.size.x * 0.31, 228.0 * _unit) * reach
	for side in [-1, 1]:
		var inner := _sigil + Vector2(side * (radius + 18.0 * _unit), 0)
		var outer := _sigil + Vector2(side * (radius + 18.0 * _unit + flourish * 0.55), 0)
		draw_line(inner, outer, _paint(0.58), 1.4 * _unit, true)
		_diamond(outer, 4.8 * _unit, _paint(0.9))
	var mark_scale := _unit * (0.78 + 0.22 * reach)
	match outcome:
		"win":
			_stroke([Vector2(-30, 2), Vector2(-17, 26), Vector2(17, 26), Vector2(30, 2)], mark_scale, _paint(0.84))
			_stroke([Vector2(-32, -10), Vector2(-14, 3), Vector2(0, -26), Vector2(14, 3), Vector2(32, -10)], mark_scale, _paint(0.95))
			_diamond(_sigil + Vector2(0, -38) * mark_scale, 5.0 * mark_scale, _paint(reach))
		"loss":
			_stroke([Vector2(-3, -36), Vector2(-30, -10), Vector2(-30, 17), Vector2(-5, 37)], mark_scale, _paint(0.9))
			_stroke([Vector2(7, -34), Vector2(30, -10), Vector2(30, 16), Vector2(6, 34)], mark_scale, _paint(0.9))
			_stroke([Vector2(4, -26), Vector2(-9, -5), Vector2(9, -4), Vector2(-3, 25)], mark_scale, _paint(0.84))
		_:
			_stroke([Vector2(-32, -12), Vector2(32, -12)], mark_scale, _paint(0.92))
			_stroke([Vector2(-32, 12), Vector2(32, 12)], mark_scale, _paint(0.92))
			for side in [-1, 1]:
				_diamond(_sigil + Vector2(side * 40, 0) * mark_scale, 5.0 * mark_scale, _paint(reach))
	# Deterministic motes rather than particles or a shader on the result screen.
	var scattering := smoothstep(0.04, 0.75, elapsed)
	for n in (6 if battery else 14):
		var angle := TAU * n / (6.0 if battery else 14.0) + 0.74
		var distance := (radius + (28.0 + 8.0 * (n % 3)) * _unit * scattering)
		var light := _sigil + Vector2.from_angle(angle) * distance
		_diamond(light, (1.3 + float(n % 3)) * _unit, _paint(scattering * (0.7 - 0.33 * reach)))

func _diamond(origin: Vector2, width: float, tint: Color) -> void:
	draw_colored_polygon(PackedVector2Array([origin - Vector2(0, width), origin + Vector2(width, 0),
		origin + Vector2(0, width), origin - Vector2(width, 0)]), tint)

func _stroke(points: Array[Vector2], scale: float, tint: Color) -> void:
	var line := PackedVector2Array()
	for point in points: line.append(_sigil + point * scale)
	draw_polyline(line, tint, 3.2 * scale, true)
