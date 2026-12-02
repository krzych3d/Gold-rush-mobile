extends HBoxContainer
## Saved locale is a selected value, not a disabled option. A separate focus
## ring can move between controls without suggesting the language changed.
const L10n = preload("res://scripts/localization.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const NATIVE_NAMES := {"pl": "Polski", "en": "English"}
const GOLD_INK := Color("271a12")
const QUIET_INK := Color("efe3ce")

var selected_code := "en"
var choices: Dictionary = {}

func configure(locale: String, select_language: Callable, full_names: bool = false) -> void:
	selected_code = locale if locale in L10n.LANGUAGES else "en"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL if full_names else Control.SIZE_SHRINK_END
	add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for code in L10n.LANGUAGES:
		var button := Button.new()
		button.name = "Language" + code.to_upper()
		button.text = NATIVE_NAMES[code] if full_names else code.to_upper()
		button.tooltip_text = NATIVE_NAMES[code]
		button.custom_minimum_size = Vector2(110 if full_names else 76, 58)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if full_names else Control.SIZE_SHRINK_END
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(code == selected_code)
		_style_choice(button, code == selected_code)
		choices[code] = button
		# Changing locale rebuilds this row. Do not remove the pressed control
		# from the tree while Godot is still handling its release event.
		button.pressed.connect(select_language.bind(code), CONNECT_DEFERRED)
		add_child(button)

func has_choice_focus() -> bool:
	return get_viewport().gui_get_focus_owner() in choices.values()

func focus_selected() -> void:
	if is_visible_in_tree() and choices.has(selected_code):
		(choices[selected_code] as Button).grab_focus()

func _style_choice(button: Button, selected: bool) -> void:
	button.add_theme_stylebox_override("normal", _pill(Color("211a2d"), Color("80698a"), 1))
	button.add_theme_stylebox_override("hover", _pill(Color("32263e"), Color("ab8eb6"), 1))
	button.add_theme_stylebox_override("pressed", _pill(Color("e3bd78"), Color("fff0ba"), 2))
	button.add_theme_stylebox_override("hover_pressed", _pill(Color("f0ce8b"), Color("fff4cf"), 2))
	var focus := _pill(Color.TRANSPARENT, Color("a5ddff"), 2)
	focus.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_font_override("font", Epic.DISPLAY_FONT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", QUIET_INK)
	button.add_theme_color_override("font_hover_color", QUIET_INK)
	button.add_theme_color_override("font_focus_color", GOLD_INK if selected else QUIET_INK)
	button.add_theme_color_override("font_pressed_color", GOLD_INK)
	button.add_theme_color_override("font_hover_pressed_color", GOLD_INK)

func _pill(fill: Color, edge: Color, weight: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(weight)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(8)
	return style
