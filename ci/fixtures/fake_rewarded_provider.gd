extends Node
## Test-only native-callback substitute; excluded from exported APK resources.
signal loaded(token: String)
signal shown(token: String)
signal earned(token: String)
signal closed(token: String)
signal failed(token: String, stage: String)
signal privacy_closed(success: bool)
var available := true
var load_count := 0
var show_count := 0
var cancel_count := 0
var privacy_count := 0
var token := ""
func supported() -> bool: return available
func test_mode() -> bool: return true
func load_ad(value: String) -> void:
	load_count += 1
	token = value
func show_ad(value: String) -> void:
	show_count += 1
	shown.emit(value)
func cancel(_value: String) -> void: cancel_count += 1
func privacy() -> void:
	privacy_count += 1
	privacy_closed.emit(true)
