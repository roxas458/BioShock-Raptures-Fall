class_name Effects
extends Node3D

func show_fx(cue: String,a: Vector3,b: Vector3) -> void:
	Events.sound.emit("lift" if cue=="blink" else cue,a)
	if DisplayServer.get_name()=="headless": return
	if cue not in ["shock","flame","blast","blink","smg","shotgun","rifle","revolver"]: return
	var hub := Deco.pivot(self)
	var life := .11
	if cue=="shock":
		var old := a+Vector3.DOWN*.18
		for i in range(1,11):
			var dest := a.lerp(b,i*.1)+Vector3(randf_range(-.16,.16),randf_range(-.21,.21),0)
			Deco.rod(hub,old,dest,.022,"arc")
			old = dest
		Deco.lamp(hub,b,"5cadff",4.,4.)
		life = .24
	elif cue in ["flame","blast","blink"]:
		var origin := a if cue=="blast" else b
		var m := "psy" if cue=="blink" else "flame"
		for i in 17:
			var dir := Vector3(randf_range(-1,1),randf_range(-.45,1.53),randf_range(-1,1))
			var mote := Deco.ball(hub,origin+dir*.21,Vector3.ONE*randf_range(.13,.41),m if i%3!=0 else "bulb")
			var tween := mote.create_tween().set_parallel()
			tween.tween_property(mote,"position",origin+dir*1.6,.41)
			tween.tween_property(mote,"scale",Vector3.ONE*.008,.43)
		Deco.lamp(hub,origin,"ac4ddf" if cue=="blink" else "ff5522",6.,6.)
		life = .45
	elif cue in ["smg","shotgun","rifle","revolver"]:
		var dir := (b-a).normalized()
		Deco.rod(hub,a+dir*.67+Vector3(.1,-.12,.05),b,.008,"bulb")
		Deco.lamp(hub,a+dir*.52,"ffbd5b",2.5,3.8)
		for j in 6:
			var offset := Vector3(randf_range(-.22,.22),randf_range(-.22,.22),randf_range(-.22,.22))
			Deco.rod(hub,b,b+offset,.01,"bulb")
		life = .072
	var end := hub.create_tween()
	end.tween_interval(life)
	end.tween_callback(hub.queue_free)
