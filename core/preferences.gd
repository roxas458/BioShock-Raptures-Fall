extends Node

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
	apply()

func apply() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func save() -> void:
	var data := ConfigFile.new()
	for key: String in ["sensitivity","volume","fov","fullscreen"]:
		data.set_value("play",key,get(key))
	data.set_value("net","ip",address)
	if data.save(FILE) != OK:
		push_warning("Не удалось сохранить настройки")
	apply()
