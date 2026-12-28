class_name Effects
extends Node3D

var impacts: Array[Node3D]=[]

func show_fx(cue: String,a: Vector3,b: Vector3) -> void:
	if cue=="dent":
		if DisplayServer.get_name()=="headless" or b.length_squared()<.9: return
		if impacts.size()>=64: impacts.pop_front().queue_free()
		var hole:=Deco.disc(self,a+b*.005,.027,.009,"coal")
		hole.quaternion=Quaternion(Vector3.UP,b.normalized())
		impacts.append(hole)
		return
	Events.sound.emit({"blink":"lift","frost":"shards","swarm":"lift"}.get(cue,cue),a)
	if DisplayServer.get_name()=="headless": return
	if cue not in ["frost","swarm","shock","flame","blast","blink","smg","shotgun","rifle","revolver"]: return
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
	elif cue in ["frost","swarm"]:
		var ice:=cue=="frost"
		for j in 17:
			var dir:=Vector3(randf_range(-1,1),randf_range(-.75,1.),randf_range(-1,1))
			var fleck:=Deco.draw(hub,b,Vector3(.059,.51,.053) if ice else Vector3(.09,.046,.054),"arc" if ice else "ochre","cone" if ice else "ball",dir)
			var spread:=fleck.create_tween().set_parallel()
			spread.tween_property(fleck,"position",b+dir*1.62,.45)
			spread.tween_property(fleck,"scale",Vector3.ONE*.006,.55)
		Deco.lamp(hub,b,"83d7ff" if ice else "de9835",3.1,3.8)
		life=.58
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
