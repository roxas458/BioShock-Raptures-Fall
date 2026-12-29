extends Node
## Measure the real viewport with the same six camera transforms each run.
const PATH := [
	[Vector3(0,4.005,37),0.,"hotel"],[Vector3(0,4.005,35),PI,"glass"],
	[Vector3(-29,.04,-16),0.,"clinic"],[Vector3(-24,.04,-74),1.31,"tunnel"],
	[Vector3(20,4.05,-125),.78,"quay"],[Vector3(-32,.04,-156),1.05,"docks"]]

func _ready() -> void:
	var app := $RapturesFall
	await get_tree().process_frame
	app.immediate = true
	var port:=get_viewport()
	port.disable_3d=true
	var t := Time.get_ticks_usec()
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	g.watch.air=0.
	print("START ms ",(Time.get_ticks_usec()-t)/1000.)
	# Let the loose crates settle before sampling the lobby.
	for j in 125: await get_tree().physics_frame
	port.disable_3d=false
	print("SETTINGS ",RenderingServer.get_video_adapter_name()," / ",get_viewport().size," / ",Prefs.resolution,"% lighting ",Prefs.shadows," reflections ",Prefs.reflect," glow ",Prefs.glow)
	for r: Array in PATH:
		g.me.position=r[0]
		g.me.velocity=Vector3.ZERO
		g.me.aim(r[1],-.08)
		for j in 4: await RenderingServer.frame_post_draw
		var samples := PackedFloat64Array()
		var shadows:=PackedInt32Array()
		var visible_triangles:=PackedInt32Array()
		var calls:=PackedInt32Array()
		for j in 8:
			t = Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			samples.append((Time.get_ticks_usec()-t)*.001)
			shadows.append(port.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			visible_triangles.append(port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		samples.sort()
		shadows.sort()
		visible_triangles.sort()
		calls.sort()
		print("CAMERA ",r[2]," calls ",calls[4]," visible ",visible_triangles[4]," shadow ",shadows[4]," median ms ",snappedf(samples[4],.01)," worst ",snappedf(samples[-1],.01))
		if OS.has_environment("CAPTURE_DIR"):
			port.get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR").path_join(r[2]+".png"))
	app.home("")
	await get_tree().process_frame
	await Audio.shutdown()
