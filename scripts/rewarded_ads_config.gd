extends RefCounted
## Debug builds always use official Google demo ads. No live ad clicks in QA.
const TEST_APP_ID := "ca-app-pub-3940256099942544~3347511713"
const TEST_UNIT_ID := "ca-app-pub-3940256099942544/5224354917"
const CONFIG := "res://config/rewarded_ads.cfg"
static func _read(key: String) -> String:
	var config := ConfigFile.new()
	if config.load(CONFIG) != OK: return ""
	return str(config.get_value("admob", key, ""))
static func _valid(value: String, separator: String) -> bool:
	var expression := RegEx.new()
	expression.compile("^ca-app-pub-[0-9]{16}" + separator + "[0-9]{10}$")
	return expression.search(value) != null
static func enabled(debug: bool) -> bool:
	if debug: return true
	var config := ConfigFile.new()
	if config.load(CONFIG) != OK: return false
	return publisher_enabled(config)
static func publisher_enabled(config: ConfigFile) -> bool:
	# Production must opt in explicitly; identifiers alone never activate it.
	if config.get_value("admob", "enable_live_ads", false) != true: return false
	var app := str(config.get_value("admob", "app_id", ""))
	var unit := str(config.get_value("admob", "rewarded_unit_id", ""))
	return _valid(app, "~") and _valid(unit, "/") and app.get_slice("~", 0) == unit.get_slice("/", 0)
static func app_id(debug: bool) -> String:
	return TEST_APP_ID if debug else _read("app_id")
static func unit_id(debug: bool) -> String:
	return TEST_UNIT_ID if debug else _read("rewarded_unit_id")

static func runtime_test_mode() -> bool:
	if OS.is_debug_build():
		return true
	var config := ConfigFile.new()
	return config.load(CONFIG) == OK and config.get_value("runtime", "preview_test_ads", false) == true
