extends PanelContainer
## Fixed HUD overlay: it does not participate in the HUD or board layout.
## All caller state comes from the live simulation; this node owns no timer.
const Epic = preload("res://scripts/epic_theme.gd")
const L10n = preload("res://scripts/localization.gd")
const COUNTDOWN_SECONDS := 8

var _kind := ""
var _caption: Label
var _detail: Label
var _entry: Tween

func _ready() -> void:
	name = "BattleFinaleCue"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_caption = Label.new()
	_caption.name = "FinaleCueCaption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Epic.heading(_caption, 20)
	# Keep the strip one line tall even if a future locale has longer copy.
	_caption.clip_text = true
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_caption)
	_detail = Label.new()
	_detail.name = "FinaleCueDetail"
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail.add_theme_font_size_override("font_size", 17)
	_detail.add_theme_color_override("font_color", Color("f6eadb"))
	row.add_child(_detail)
	hide()

func _bilingual(pl: String, en: String) -> String:
	return pl if L10n.language == "pl" else en

func update_cue(kind: String, detail: String, reduced_motion: bool) -> void:
	if kind.is_empty():
		clear()
		return
	var started := kind != _kind
	if started:
		_kind = kind
		var tint := Color("f3cf83")
		if kind == "danger": tint = Color("ffc5a4")
		if kind == "pressure": tint = Color("e6c6ff")
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("131326", 0.96)
		frame.border_color = tint
		frame.set_border_width_all(1)
		frame.border_width_left = 4
		frame.set_corner_radius_all(7)
		frame.content_margin_left = 12.0
		frame.content_margin_right = 12.0
		frame.content_margin_top = 4.0
		frame.content_margin_bottom = 4.0
		add_theme_stylebox_override("panel", frame)
		_caption.add_theme_color_override("font_color", tint)
	var title := _bilingual("◆ OSTATNIA FALA", "◆ FINAL WAVE")
	match kind:
		"danger": title = _bilingual("◆ SKARBIEC ZAGROŻONY", "◆ VAULT AT RISK")
		"pressure": title = _bilingual("◆ PRESJA SKARBCÓW", "◆ VAULT PRESSURE")
	if _caption.text != title: _caption.text = title
	if _detail.text != detail: _detail.text = detail
	if reduced_motion:
		if _entry != null: _entry.kill()
		modulate.a = 1.0
	if not visible:
		show()
		if not reduced_motion:
			modulate.a = 0.55
			_entry = create_tween()
			_entry.tween_property(self, "modulate:a", 1.0, 0.2)

func clear() -> void:
	if _kind.is_empty(): return
	_kind = ""
	if _entry != null:
		_entry.kill()
		_entry = null
	modulate.a = 1.0
	hide()
