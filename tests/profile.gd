extends Node
## Measure the real viewport with the same six camera transforms each run.
const PATH := [[0,4,36,0], [0,4,35,180], [-42,0,-40,15], [-24,0,-74,75], [20,4,-125,45], [-32,0,-156,60]]

func _ready() -> void:
	var app := $RapturesFall
	await get_tree().process_frame
	app.immediate = true
	var t := Time.get_ticks_usec()
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	g.story.incursions = -1
	print("START ms ",(Time.get_ticks_usec()-t)/1000.)
	print("SETTINGS ",RenderingServer.get_video_adapter_name()," / ",get_viewport().size," / ",Prefs.resolution,"% lighting ",Prefs.shadows," reflections ",Prefs.reflect," glow ",Prefs.glow)
	for r: Array in PATH:
		g.me.position = Vector3(r[0],r[1]+.05,r[2])
		g.me.aim(deg_to_rad(r[3]),-.09)
		for j in 3: await RenderingServer.frame_post_draw
		var samples := PackedFloat64Array()
		for j in 5:
			t = Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			samples.append((Time.get_ticks_usec()-t)*.001)
		samples.sort()
		print("CAMERA ",r," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," median ms ",snappedf(samples[2],.01)," worst ",snappedf(samples[4],.01))
	await Audio.shutdown()
