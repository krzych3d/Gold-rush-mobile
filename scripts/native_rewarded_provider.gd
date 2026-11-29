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
var availability := "starting"

func _ready() -> void:
	_connect_native()

func _connect_native() -> void:
	if not OS.has_feature("android"):
		availability = "not_android"
	elif not Config.enabled(test_mode()):
		availability = "not_configured"
	elif not Engine.has_singleton("VaultWarsAds"):
		availability = "bridge_missing"
	elif _bind_bridge(Engine.get_singleton("VaultWarsAds")):
		availability = "ready"
	else:
		availability = "bridge_missing"

func _bind_bridge(candidate: Object) -> bool:
	if not is_instance_valid(candidate):
		return false
	var signals := [["ad_loaded", _loaded], ["ad_shown", _shown], ["reward_earned", _earned], ["ad_closed", _closed], ["ad_failed", _failed], ["privacy_closed", _privacy_closed]]
	for pair in signals:
		if not candidate.has_signal(pair[0]):
			return false
	# Android methods are dispatched dynamically by JNISingleton on Godot 4.2.
	# Object.has_method() cannot be used to decide whether those methods exist.
	for pair in signals:
		if not candidate.is_connected(pair[0], pair[1]):
			candidate.connect(pair[0], pair[1])
	native = candidate
	return true

func supported() -> bool:
	if not is_instance_valid(native) and availability in ["starting", "bridge_missing"]:
		_connect_native()
	return is_instance_valid(native)
func test_mode() -> bool:
	return Config.runtime_test_mode()
func load_ad(token: String) -> void:
	if native != null:
		native.load_rewarded(token, Config.unit_id(test_mode()))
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
