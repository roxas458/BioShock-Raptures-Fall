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
var officer:=0
var toggle_aim:=true
var bindings:=preload("res://core/bindings.gd").new()
var brightness := 94
var resolution := 100
var smoothing := 0
var glow := true
var shadows := true
var vsync := true
var captions := true
const GRAPHICS := ["brightness","resolution","smoothing","glow","shadows","vsync","captions","reflect","guide","tags"]
const FILE := "user://settings.cfg"
var sensitivity := 0.0026
var volume := 0.75
var display:=preload("res://core/display.gd").new()
var fullscreen: bool:
	get: return display.mode!=0
var fps_limit:=0
var show_fps:=false
var occlusion:=true
var fxaa:=false
var aim_speed:=100
var bob:=100
var sight:=0
const EXTRA:=["fps_limit","show_fps","occlusion","fxaa","aim_speed","bob","sight"]
var address := "127.0.0.1"
var fov := 77.0

func _ready() -> void:
	var data := ConfigFile.new()
	if data.load(FILE) == OK:
		officer=clampi(data.get_value("play","officer",0),0,3)
		toggle_aim=data.get_value("play","toggle_aim",true)
		seat_id = int(data.get_value("net","seat",0))
		sensitivity = clampf(data.get_value("play","sensitivity",sensitivity),0.0005,0.008)
		fov = clampf(data.get_value("play","fov",fov),60,100)
		volume = clampf(data.get_value("play","volume",volume),0,1)
		address = data.get_value("net","ip",address)
		restore_languages(data)
		capacity = clampi(data.get_value("net","capacity",4),2,4)
		invert = data.get_value("play","invert",false)
		for opt: String in ["music","ambience","effects"]: set(opt,clampf(data.get_value("play",opt,get(opt)),0.,1.))
		brightness = clampi(data.get_value("video","brightness",94),55,135)
		resolution = clampi(data.get_value("video","resolution",100),50,100)
		smoothing = clampi(data.get_value("video","smoothing",0),0,2)
		for key: String in GRAPHICS.slice(3): set(key,bool(data.get_value("video",key,true)))
		for key: String in ["show_fps","occlusion","fxaa"]: set(key,bool(data.get_value("video",key,get(key))))
		fps_limit=int(data.get_value("video","fps_limit",0))
		if fps_limit not in display.CAPS: fps_limit=0
		aim_speed=clampi(data.get_value("video","aim_speed",100),10,150)
		bob=clampi(data.get_value("video","bob",100),0,100)
		sight=clampi(data.get_value("video","sight",0),0,2)
	display.window=get_window()
	display.restore(data)
	if display.graphical(): display.window.size_changed.connect(resized)
	bindings.restore(data)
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

const VIDEO := ["Яркость","Масштаб 3D","Сглаживание","Свечение","Тени","Отражения SSR","Верт. синхронизация","Режим экрана","Разрешение экрана","Лимит кадров","Счётчик FPS","Затенение SSAO","Сглаживание FXAA"]
const VIDEO_KEYS := ["brightness","resolution","smoothing","glow","shadows","reflect","vsync","mode","size","fps_limit","show_fps","occlusion","fxaa"]

func video_value(index: int) -> String:
	match index:
		0: return "%d %%"%brightness
		1: return "%d %%"%resolution
		2: return [tr("Выкл."),"MSAA ×2","MSAA ×4"][smoothing]
		7: return tr(display.MODES[display.mode])
		8: return display.label()
		9: return str(fps_limit) if fps_limit else tr("Без лимита")
	if index in [5,11,12] and RenderingServer.get_current_rendering_method()!="forward_plus": return "—"
	return tr("Вкл." if get(VIDEO_KEYS[index]) else "Выкл.")

func adjust_video(index: int,step: int) -> void:
	if index<0 or index>=VIDEO.size() or step==0: return
	if index in [5,11,12] and RenderingServer.get_current_rendering_method()!="forward_plus": return
	match index:
		0: brightness=clampi(brightness+step*5,55,135)
		1: resolution=clampi(resolution+step*5,50,100)
		2: smoothing=posmod(smoothing+step,3)
		7,8:
			display.preview(index==7,step)
			apply()
			return
		9: fps_limit=display.CAPS[posmod(display.CAPS.find(fps_limit)+step,display.CAPS.size())]
		_: set(VIDEO_KEYS[index],not get(VIDEO_KEYS[index]))
	save()

func resized() -> void:
	if not display.mode and display.previous.is_empty() and display.window.mode==Window.MODE_WINDOWED:
		display.size=display.window.size
	get_viewport().scaling_3d_scale=display.render_scale(resolution)

func confirm_display(accept: bool) -> void:
	if display.previous.is_empty(): return
	display.finish(accept)
	if accept: save()
	else: apply()

func apply() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.00001)))
	if DisplayServer.get_name() != "headless":
		var viewport := get_viewport()
		viewport.msaa_3d = smoothing as Viewport.MSAA
		viewport.scaling_3d_scale = display.render_scale(resolution)
		viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if fxaa and RenderingServer.get_current_rendering_method()=="forward_plus" else Viewport.SCREEN_SPACE_AA_DISABLED
		Engine.max_fps=fps_limit
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func save() -> void:
	var data := ConfigFile.new()
	data.set_value("net","seat",seat_id)
	data.set_value("play","locale_version",1)
	for a: String in bindings.codes: data.set_value("bindings",a,bindings.codes[a])
	for key: String in ["officer","toggle_aim","sensitivity","volume","fov","language","subs","music","effects","ambience","invert"]:
		data.set_value("play",key,get(key))
	display.persist(data)
	for key: String in GRAPHICS+EXTRA: data.set_value("video",key,get(key))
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


func key(action: String) -> String:
	return bindings.label(action)

func hint(source: String) -> String:
	# Expand after translation so a guest sees the local keys for host messages.
	var text:=tr(source)
	if "{" in text:
		for a: String in bindings.codes:
			var token:="{"+a+"}"
			if token in text: text=text.replace(token,key(a))
	return text
