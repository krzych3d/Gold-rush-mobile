extends HBoxContainer
const Skins = preload("res://scripts/unit_skins.gd")
const Epic = preload("res://scripts/epic_theme.gd")
const SHARD_ICON = preload("res://assets/world/arcane_crystal.svg")
var service
var compact := false
var amount: Label
var retry: Button

func _ready() -> void:
	var value_parent: Container = self
	if compact:
		add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.texture = SHARD_ICON
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(31, 39)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = Color(1.0, 0.76, 1.18)
		add_child(icon)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		add_child(text)
		var caption := Label.new()
		caption.text = Skins.text(["Odłamki pamięci", "Memory shards"])
		caption.add_theme_color_override("font_color", Color("dfc396"))
		caption.add_theme_font_size_override("font_size", 14)
		text.add_child(caption)
		value_parent = text
	amount = Label.new()
	amount.name = "MemoryShardBalance"
	amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	amount.add_theme_color_override("font_color", Color("fff0ff") if compact else Color("e6d8ff"))
	amount.add_theme_font_size_override("font_size", 22 if compact else 19)
	value_parent.add_child(amount)
	retry = Button.new()
	retry.name = "RetryShardSave"
	retry.text = Skins.text(["ZAPISZ NAGRODĘ", "SAVE REWARD"])
	retry.custom_minimum_size = Vector2(164, 48) if compact else Vector2(0, 56)
	if compact:
		retry.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Epic.button(retry, false, 16)
	retry.pressed.connect(service.retry_pending)
	add_child(retry)
	service.wallet.changed.connect(_refresh)
	service.changed.connect(_refresh)
	_refresh()

func _refresh() -> void:
	var balance: int = service.wallet.balance
	amount.text = str(balance) if compact else Skins.text(["◆ Odłamki pamięci: %d", "◆ Memory shards: %d"]) % balance
	retry.visible = service.state == "pending_save"
