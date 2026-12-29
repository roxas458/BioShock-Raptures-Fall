extends SceneTree
## Use a real window. A DisplayServer resize alone can leave Godot drawing
## at the old viewport size, stretching the reticle and moving hit targets.
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL  ",label)
	else: print("PASS  ",label)

func settle() -> void:
	for i in 4: await RenderingServer.frame_post_draw

func run() -> void:
	var prefs:=root.get_node("Prefs")
	var app: Node=load("res://main.tscn").instantiate()
	root.add_child(app)
	var menu: Node=app.screen
	menu.goto("video")
	await settle()
	var size:=root.size
	var original: int=prefs.fps_limit
	menu.selected=8
	menu.activate(8,-1)
	await settle()
	check(root.size!=size and root.size==prefs.display.size and root.size==DisplayServer.window_get_size(),"Window, viewport and resolution label agree")
	check((root.get_final_transform()*Vector2(800,450)).distance_to(Vector2(root.size)*.5)<2.,"Reticle stays centred after resize")
	prefs.display.deadline=Time.get_ticks_msec()-1
	await settle()
	check(root.size==size and not menu.previewing(),"Timed rollback restores the original window")
	menu.activate(9)
	check(Engine.max_fps==prefs.fps_limit and Engine.max_fps!=original,"Frame cap applied")
	menu.activate(9,-1)
	menu.activate(12)
	var plus:=RenderingServer.get_current_rendering_method()=="forward_plus"
	check((root.screen_space_aa==Viewport.SCREEN_SPACE_AA_FXAA)==plus,"FXAA respects renderer support")
	menu.activate(12)
	print("DISPLAY TEST ",failures)
	await root.get_node("Audio").shutdown()
	quit(failures)
