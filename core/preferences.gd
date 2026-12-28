extends Node

var language := "en"
var subs := "en"
var music := .68
var effects := .86
var ambience := .8
var capacity := 4
var seat_id := 0
var difficulty := 1
var duration := 1
var friendly := false
var tags := true
var invert := false
var guide := true
var reflect := true
var default_bindings := true
var brightness := 94
var resolution := 100
var smoothing := 0
var glow := true
var shadows := true
var vsync := true
var captions := true
const GRAPHICS := ["brightness","resolution","smoothing","glow","shadows","vsync","captions","reflect","guide","tags"]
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
		seat_id = int(data.get_value("net","seat",0))
		sensitivity = clampf(data.get_value("play","sensitivity",sensitivity),0.0005,0.008)
		fov = clampf(data.get_value("play","fov",fov),60,100)
		volume = clampf(data.get_value("play","volume",volume),0,1)
		fullscreen = data.get_value("play","fullscreen",false)
		address = data.get_value("net","ip",address)
		restore_languages(data)
		capacity = clampi(data.get_value("net","capacity",4),2,4)
		invert = data.get_value("play","invert",false)
		for opt: String in ["music","ambience","effects"]: set(opt,clampf(data.get_value("play",opt,get(opt)),0.,1.))
		brightness = clampi(data.get_value("video","brightness",94),55,135)
		resolution = clampi(data.get_value("video","resolution",100),50,100)
		smoothing = clampi(data.get_value("video","smoothing",0),0,2)
		for key: String in GRAPHICS.slice(3): set(key,bool(data.get_value("video",key,true)))
	TranslationServer.set_locale(language)
	apply()
	if seat_id<=0:
		seat_id = randi_range(1,2147483646)
		save()

func restore_languages(data: ConfigFile) -> void:
	# S1 wrote both Russian defaults automatically when assigning the
	# network seat. An unmarked ru/ru pair is indistinguishable from that
	# default. Preserve mixed languages and every choice made in S2.1.
	var legacy_pair: bool=data.get_value("play","language","")=="ru" and data.get_value("play","subs","")=="ru"
	if legacy_pair and not data.has_section_key("play","locale_version"):
		language="en"
		subs="en"
		return
	language="ru" if data.get_value("play","language","en")=="ru" else "en"
	subs="ru" if data.get_value("play","subs",language)=="ru" else "en"

const VIDEO := ["Яркость","Масштаб 3D","Сглаживание","Свечение","Тени","Отражения SSR","Верт. синхронизация","Полный экран"]
const VIDEO_KEYS := ["brightness","resolution","smoothing","glow","shadows","reflect","vsync","fullscreen"]

func video_value(index: int) -> String:
	match index:
		0: return "%d %%"%brightness
		1: return "%d %%"%resolution
		2: return [tr("Выкл."),"MSAA ×2","MSAA ×4"][smoothing]
	if index==5 and RenderingServer.get_current_rendering_method()!="forward_plus": return "—"
	return tr("Вкл." if get(VIDEO_KEYS[index]) else "Выкл.")

func adjust_video(index: int,step: int) -> void:
	if index<0 or index>=VIDEO.size() or step==0: return
	if index==5 and RenderingServer.get_current_rendering_method()!="forward_plus": return
	match index:
		0: brightness=clampi(brightness+step*5,55,135)
		1: resolution=clampi(resolution+step*5,50,100)
		2: smoothing=posmod(smoothing+step,3)
		_: set(VIDEO_KEYS[index],not get(VIDEO_KEYS[index]))
	save()

func apply() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))
	if DisplayServer.get_name() != "headless":
		var viewport := get_viewport()
		viewport.msaa_3d = smoothing as Viewport.MSAA
		viewport.scaling_3d_scale = resolution*.01
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		var mode:=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if mode!=DisplayServer.window_get_mode(): DisplayServer.window_set_mode(mode)

func save() -> void:
	var data := ConfigFile.new()
	data.set_value("net","seat",seat_id)
	data.set_value("play","locale_version",1)
	for key: String in ["sensitivity","volume","fov","fullscreen","language","subs","music","effects","ambience","invert"]:
		data.set_value("play",key,get(key))
	for key: String in GRAPHICS: data.set_value("video",key,get(key))
	data.set_value("net","ip",address)
	data.set_value("net","capacity",capacity)
	if data.save(FILE) != OK:
		push_warning(tr("Не удалось сохранить настройки"))
	apply()

func subtitle(key: String) -> String:
	if subs=="ru": return key
	var english := TranslationServer.get_translation_object("en")
	var line := String(english.get_message(key)) if english else ""
	return line if line!="" else key
