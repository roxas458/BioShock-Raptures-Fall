extends RefCounted
## The OS compositor keeps the desktop mode in fullscreen. Set the 3D target
## separately so lettering and small HUD details remain native at any size.
const SIZES:=[Vector2i(640,360),Vector2i(800,450),Vector2i(960,540),Vector2i(1024,576),
	Vector2i(1152,648),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1440,810),
	Vector2i(1536,864),Vector2i(1600,900),Vector2i(1760,990),Vector2i(1920,1080),
	Vector2i(2048,1152),Vector2i(2304,1296),Vector2i(2560,1440),Vector2i(3200,1800),
	Vector2i(3840,2160),Vector2i(5120,2880),Vector2i(7680,4320)]
const MODES:=["В окне","Полный экран","Эксклюзивный"]
const WINDOW_MODES:=[DisplayServer.WINDOW_MODE_WINDOWED,DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
const CAPS:=[0,30,45,60,75,90,120,144,165,180,240,360]
var window: Window
var mode:=0
var size:=Vector2i.ZERO
var previous:={}
var deadline:=0

static func graphical() -> bool:
	return DisplayServer.get_name()!="headless"

static func desktop() -> Vector2i:
	if not graphical(): return Vector2i(1920,1080)
	var bounds:=DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	# Letterboxed 16:9 canvas, including ultrawide and 16:10 desktops.
	var width:=mini(bounds.x,roundi(bounds.y*16./9.))
	return Vector2i(width,mini(bounds.y,roundi(width*9./16.)))

func sizes() -> Array:
	var limit:=desktop()
	var list:=SIZES.filter(func(v: Vector2i): return v.x<limit.x-2 and v.y<limit.y)
	list.append(limit)
	return list

func restore(data: ConfigFile) -> void:
	mode=clampi(data.get_value("video","mode",int(data.get_value("play","fullscreen",false))),0,2)
	var saved: Variant=data.get_value("video","size",Vector2i.ZERO)
	if saved is Vector2i and saved in sizes(): size=saved
	elif mode: size=desktop()
	elif graphical(): size=DisplayServer.window_get_size()
	else: size=Vector2i(1280,720)
	if size.x>desktop().x or size.y>desktop().y: size=sizes()[-2] if sizes().size()>1 else desktop()
	if mode or size==saved: apply_window()

func persist(data: ConfigFile) -> void:
	# A network disconnect or unrelated preference write must not accept a preview.
	data.set_value("video","mode",previous.get("mode",mode))
	data.set_value("video","size",previous.get("size",size))

func label() -> String:
	return "%d × %d"%[size.x,size.y]

func preview(change_mode: bool,step: int) -> void:
	if previous.is_empty():
		previous={"mode":mode,"size":size}
		if graphical():
			previous.position=DisplayServer.window_get_position()
			if mode==0: previous.size=DisplayServer.window_get_size()
	if change_mode: mode=posmod(mode+step,MODES.size())
	else:
		var list:=sizes()
		var i:=list.find(size)
		if i<0:
			i=0
			while i<list.size()-1 and list[i].x<size.x: i+=1
			if step>0: i-=1
		size=list[posmod(i+step,list.size())]
	deadline=Time.get_ticks_msec()+15000
	apply_window()

func finish(accept: bool) -> void:
	if previous.is_empty(): return
	if not accept:
		mode=previous.mode
		size=previous.size
		apply_window()
		if graphical() and mode==0: DisplayServer.window_set_position(previous.position)
	previous.clear()
	deadline=0

func apply_window() -> void:
	if not graphical(): return
	var screen:=DisplayServer.window_get_current_screen()
	var target: DisplayServer.WindowMode=WINDOW_MODES[mode]
	if DisplayServer.window_get_mode()!=target: window.mode=target as Window.Mode
	if not mode:
		var usable:=DisplayServer.screen_get_usable_rect(screen)
		window.size=size
		var upper:=usable.position.y+maxi(0,DisplayServer.window_get_position().y-DisplayServer.window_get_position_with_decorations().y)
		var pos:=usable.get_center()-size/2
		pos.y=maxi(pos.y,upper)
		DisplayServer.window_set_position(pos)

func render_scale(percent: int) -> float:
	var factor:=1.
	if mode and graphical():
		var physical:=mini(window.size.y,roundi(window.size.x*9./16.))
		factor=minf(1.,float(size.y)/maxi(1,physical))
	return clampf(percent*.01*factor,.1,1.)
