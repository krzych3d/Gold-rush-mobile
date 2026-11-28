extends Node
## Thin Godot4.2 native bridge. Desktop never substitutes a simulated advert.
signal loaded(token: String)
signal shown(token: String)
signal earned(token: String)
signal closed(token: String)
signal failed(token: String, stage: String)
signal privacy_closed(success: bool)
const Config = preload("res://scripts/rewarded_ads_config.gd")
var native

func _ready() -> void:
	if OS.has_feature("android") and Config.enabled(OS.is_debug_build()) and Engine.has_singleton("VaultWarsAds"):
		native = Engine.get_singleton("VaultWarsAds")
		for method in ["load_rewarded", "show_rewarded", "cancel_loading", "show_privacy_options"]:
			if not native.has_method(method):
				native = null
				return
		for pair in [["ad_loaded", _loaded], ["ad_shown", _shown], ["reward_earned", _earned], ["ad_closed", _closed], ["ad_failed", _failed], ["privacy_closed", _privacy_closed]]:
			native.connect(pair[0], pair[1])

func supported() -> bool:
	return native != null
func test_mode() -> bool:
	return OS.is_debug_build()
func load_ad(token: String) -> void:
	if native != null:
		native.load_rewarded(token, Config.unit_id(OS.is_debug_build()))
func show_ad(token: String) -> void:
	if native != null: native.show_rewarded(token)
func cancel(token: String) -> void:
	if native != null: native.cancel_loading(token)
func privacy() -> void:
	if native != null: native.show_privacy_options()

# Android callbacks may originate outside the render thread. Defer UI/state work.
func _loaded(token: String) -> void: call_deferred("emit_signal", "loaded", token)
func _shown(token: String) -> void: call_deferred("emit_signal", "shown", token)
func _earned(token: String) -> void: call_deferred("emit_signal", "earned", token)
func _closed(token: String) -> void: call_deferred("emit_signal", "closed", token)
func _failed(token: String, stage: String) -> void: call_deferred("emit_signal", "failed", token, stage)
func _privacy_closed(success: bool) -> void: call_deferred("emit_signal", "privacy_closed", success)
