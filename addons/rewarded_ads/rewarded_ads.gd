@tool
extends EditorPlugin

# Añade el plugin Android RewardedAds (bin/RewardedAds.aar) a las exportaciones de Android.
# El .aar se compila con tools/build_android_plugin.sh.

var export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	# Deben coincidir con las de plugins/rewarded_ads_android/build.gradle.
	const DEPENDENCIES := [
		"com.google.android.gms:play-services-ads:24.9.0",
		"com.google.android.ump:user-messaging-platform:4.0.0",
	]
	const APP_ID_TAG := "<meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"%s\" />"

	func _get_name() -> String:
		return "RewardedAds"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["rewarded_ads/bin/RewardedAds.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(DEPENDENCIES)

	# Sin este identificador AdMob cierra la app al abrirla.
	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, debug: bool) -> String:
		return APP_ID_TAG % AdsConfig.app_id(debug)
