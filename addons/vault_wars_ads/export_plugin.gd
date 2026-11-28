@tool
extends EditorExportPlugin
const Config = preload("res://scripts/rewarded_ads_config.gd")
func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
	add_file(Config.CONFIG, FileAccess.get_file_as_bytes(Config.CONFIG), false)
func _get_name() -> String:
	return "VaultWarsRewardedAds"
func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid
func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
	var variant: String = "debug" if debug else "release"
	var libraries := PackedStringArray(["res://addons/vault_wars_ads/bin/progress-%s.aar" % variant])
	if Config.enabled(debug): libraries.append("res://addons/vault_wars_ads/bin/rewarded_ads-%s.aar" % variant)
	return libraries
func _get_android_dependencies(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
	if not Config.enabled(debug): return PackedStringArray()
	return PackedStringArray(["com.google.android.gms:play-services-ads:24.9.0", "com.google.android.ump:user-messaging-platform:4.0.0"])
func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, debug: bool) -> String:
	if not Config.enabled(debug): return ""
	return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/><meta-data android:name="com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT" android:value="true"/>' % Config.app_id(debug)
