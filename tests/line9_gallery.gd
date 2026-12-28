extends Node

@onready var app: Node=$RapturesFall

func shot(label: String) -> void:
	for frame in 3: await RenderingServer.frame_post_draw
	var frame_image:=get_viewport().get_texture().get_image()
	var target:=OS.get_environment("CAPTURE_DIR").path_join(label+".jpg")
	if frame_image.save_jpg(target,.93)!=OK:
		print("FAIL write ",target)
		get_tree().quit(1)
	print("SHOT ",label," ",frame_image.get_size())

func _ready() -> void:
	await get_tree().process_frame
	app.immediate=true
	app.start("solo","")
	var g: Session=app.screen
	g.automated=true
	g.story.incursions=-1
	var p:=g.me
	var frame: Transform3D=g.level.line9.frames[0]
	p.position=frame*Vector3(1.47,.05,3.54)
	var dir:=p.eye().direction_to(frame*Vector3(0,1.35,.61))
	p.aim(atan2(-dir.x,-dir.z),asin(dir.y))
	await shot("01-counter")
	p.position=frame*Vector3(-.25,.04,2.52)
	dir=p.eye().direction_to(frame*Vector3(-.337,1.31,.61))
	p.aim(atan2(-dir.x,-dir.z),asin(dir.y))
	await shot("02-aid")
	g.command("use")
	var record:=g.level.line9.record_for(g,0)
	if record.is_empty():
		print("FAIL select left port")
		get_tree().quit(1)
		return
	g.watch.time=record.eta-4.
	g.story.alive_time=g.watch.time
	g.info_time=0.
	await shot("03-travel")
	g.command("cast")
	for frame_id in 5: await RenderingServer.frame_post_draw
	await shot("04-steam")
	g.watch.time=record.eta+1.
	for frame_id in 13: await RenderingServer.frame_post_draw
	g.story.alive_time=g.watch.time
	g.info_time=0.
	await shot("05-arrival")
	print("PASS Line 9 in-game captures")
	get_tree().quit()
