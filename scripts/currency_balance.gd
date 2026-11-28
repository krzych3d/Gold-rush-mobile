extends HBoxContainer
const Skins = preload("res://scripts/unit_skins.gd")
const Epic = preload("res://scripts/epic_theme.gd")
var service
var amount: Label
var retry: Button
func _ready() -> void:
	amount = Label.new()
	amount.name = "MemoryShardBalance"
	amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	amount.add_theme_color_override("font_color", Color("e6d8ff"))
	amount.add_theme_font_size_override("font_size", 19)
	add_child(amount)
	retry = Button.new()
	retry.name = "RetryShardSave"
	retry.text = Skins.text(["ZAPISZ NAGRODĘ", "SAVE REWARD"])
	retry.custom_minimum_size.y = 56
	Epic.button(retry, false, 16)
	retry.pressed.connect(service.retry_pending)
	add_child(retry)
	service.wallet.changed.connect(_refresh)
	service.changed.connect(_refresh)
	_refresh()
func _refresh() -> void:
	amount.text = Skins.text(["◆ Odłamki pamięci: %d", "◆ Memory shards: %d"]) % service.wallet.balance
	retry.visible = service.state == "pending_save"
