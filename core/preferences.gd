extends Node

var language := "ru"
var start_zone := 0
var brightness := 85
var resolution := 100
var smoothing := 1
var glow := true
var shadows := true
var vsync := true
var captions := true
const GRAPHICS := ["brightness","resolution","smoothing","glow","shadows","vsync","captions"]
const FILE := "user://settings.cfg"
const KEYS := {
	"north":KEY_W, "south":KEY_S, "west":KEY_A, "east":KEY_D,
	"run":KEY_SHIFT, "jump":KEY_SPACE, "duck":KEY_CTRL,
	"use":KEY_E, "med":KEY_F, "inject":KEY_V, "reload":KEY_R, "next_power":KEY_Q,
	"power1":KEY_Z, "power2":KEY_X, "power3":KEY_C,
	"weapon1":KEY_1, "weapon2":KEY_2, "weapon3":KEY_3, "weapon4":KEY_4, "weapon5":KEY_5,
}
var sensitivity := 0.0026
var volume := 0.75
var fullscreen := false
var address := "127.0.0.1"
var fov := 77.0

func _ready() -> void:
	for action: String in KEYS:
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		InputMap.add_action(action)
		InputMap.action_add_event(action, event)
	var data := ConfigFile.new()
	if data.load(FILE) == OK:
		sensitivity = clampf(data.get_value("play","sensitivity",sensitivity),0.0005,0.008)
		fov = clampf(data.get_value("play","fov",fov),60,100)
		volume = clampf(data.get_value("play","volume",volume),0,1)
		fullscreen = data.get_value("play","fullscreen",false)
		address = data.get_value("net","ip",address)
		if data.get_value("play","language","ru")=="en": language = "en"
		brightness = clampi(data.get_value("video","brightness",85),55,135)
		resolution = clampi(data.get_value("video","resolution",100),50,100)
		smoothing = clampi(data.get_value("video","smoothing",1),0,2)
		for key: String in GRAPHICS.slice(3): set(key,bool(data.get_value("video",key,true)))
	TranslationServer.set_locale(language)
	apply()

func apply() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))
	if DisplayServer.get_name() != "headless":
		var viewport := get_viewport()
		viewport.msaa_3d = smoothing as Viewport.MSAA
		viewport.scaling_3d_scale = resolution*.01
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func save() -> void:
	var data := ConfigFile.new()
	for key: String in ["sensitivity","volume","fov","fullscreen","language"]:
		data.set_value("play",key,get(key))
	for key: String in GRAPHICS: data.set_value("video",key,get(key))
	data.set_value("net","ip",address)
	if data.save(FILE) != OK:
		push_warning(tr("Не удалось сохранить настройки"))
	apply()

func switch_language() -> void:
	language = "en" if language=="ru" else "ru"
	TranslationServer.set_locale(language)
	save()
