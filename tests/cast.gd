extends Node3D
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0,1.42,-3.15)
	cam.look_at(Vector3(0,1.14,0))
	cam.fov = 39.
	Deco.lamp(self,Vector3(-1,2.1,-1.7),"ffdcad",5.,6.)
	Deco.lamp(self,Vector3(1,2.3,.5),"7ec9db",6.,7.)
	Deco.box(self,Vector3(0,-.1,0),Vector3(8,.2,9),"parquet")
	for i in 4:
		var r := Rig.new()
		add_child(r)
		r.position.x = 1.41-.92*i
		r.build([0,2,1,4][i],i>1,i==0)
		for j in 17: r.pose(.015,1.5 if i==2 else 0.,false,false,[-1,1,1,2][i])
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR").path_join("models.png"))
	cam.position = Vector3(1.41,1.59,-.60)
	cam.look_at(Vector3(1.41,1.59,0))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("CAPTURE_DIR").path_join("portrait.png"))
	get_tree().quit()
