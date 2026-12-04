extends RefCounted
## Compact report shared by the optional wave summary and completed duel.
## Values are successful deliveries, not attempted thefts or end-of-wave interest.
const L10n = preload("res://scripts/localization.gd")
const Epic = preload("res://scripts/epic_theme.gd")

static func copy(pl: String, en: String) -> String:
	return pl if L10n.language == "pl" else en

static func mount(parent: VBoxContainer, lanes: Array, whole_duel: bool) -> void:
	var panel := PanelContainer.new()
	panel.name = "LaneDebrief"
	panel.add_theme_stylebox_override("panel", Epic.panel(10))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)
	var title := _label(copy("Szlaki łupów • cała bitwa", "Loot routes • whole battle") if whole_duel
		else copy("Szlaki łupów • ta fala", "Loot routes • this wave"), Color("f5d68c"), 19)
	content.add_child(title)
	var grid := GridContainer.new()
	grid.name = "LaneDebriefValues"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	content.add_child(grid)
	for column in [copy("Linia", "Lane"), copy("Ty", "You"), copy("Wróg", "Enemy")]:
		grid.add_child(_label(column, Color("d9e1ed"), 16))
	for path in 3:
		var lane := _label(str(path + 1), Color("e4d8eb"), 17)
		lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(lane)
		for side in 2:
			var value: int = lanes[side][path]
			var count := _label(str(value), Color("9cf2bd") if side == 0 else Color("ffc2a6"), 17)
			count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(count)
	var note := _label(takeaway(lanes), Color("c9ddeb"), 16)
	note.name = "LaneDebriefTakeaway"
	content.add_child(note)

static func _label(value: String, ink: Color, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	return label

static func strongest_lane(values: Array) -> int:
	# A tie must not manufacture a single winning route.
	var best := 0
	var strongest := -1
	for path in 3:
		var amount := int(values[path])
		if amount > best:
			best = amount
			strongest = path
		elif amount == best:
			strongest = -1
	return strongest

static func takeaway(lanes: Array) -> String:
	var risk := strongest_lane(lanes[1])
	if risk >= 0:
		return copy("Wróg wyniósł najwięcej złota linią %d (%d).",
			"The enemy brought home the most gold via lane %d (%d).") % [risk + 1, lanes[1][risk]]
	var route := strongest_lane(lanes[0])
	if route >= 0:
		return copy("Najwięcej złota dostarczyła ci linia %d (%d).",
			"Lane %d brought you the most gold (%d).") % [route + 1, lanes[0][route]]
	if lanes[0] == [0, 0, 0] and lanes[1] == [0, 0, 0]:
		return copy("Żadna ze stron nie doniosła łupu do skarbca.", "Neither side brought loot back to its vault.")
	return copy("Liczy się tylko złoto dostarczone do skarbca.", "Only gold brought back to a vault counts.")
