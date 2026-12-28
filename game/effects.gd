class_name Effects
extends Node3D

var impacts: Array[Node3D]=[]

var sparks: MultiMesh
var rotation_seed:=0.
func scatter(at: Vector3,axis: Vector3,hub: Node3D) -> void:
	# Share the metal flecks across all impacts. The spin is cosmetic and
	# never consumes the random sequence used for combat.
	if not sparks:
		var chip:=BoxMesh.new()
		chip.size=Vector3.ONE
		chip.material=Deco.material("bulb")
		sparks=MultiMesh.new()
		sparks.mesh=chip
		sparks.transform_format=MultiMesh.TRANSFORM_3D
		sparks.instance_count=8
		for i in 8:
			var a:=i*2.39996323
			var dir:=Vector3(cos(a),sin(a),-.4-.18*(i%4)).normalized()
			var basis:=Basis(Quaternion(Vector3.UP,dir))
			var size:=Vector3(.007,.073+.026*(i%4),.007)
			sparks.set_instance_transform(i,Transform3D(basis.scaled_local(size),dir*(.082+.032*(i%4))))
	var spray:=MultiMeshInstance3D.new()
	spray.multimesh=sparks
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hub.add_child(spray)
	rotation_seed=wrapf(rotation_seed+1.93,0.,TAU)
	spray.transform=Transform3D(Basis(Quaternion(Vector3.BACK,axis))*Basis(Vector3.BACK,rotation_seed),at)

func show_fx(cue: String,a: Vector3,b: Vector3,hand: Node3D=null,barrel: Node3D=null,contact:=true) -> void:
	if cue=="dent":
		if DisplayServer.get_name()=="headless" or b.length_squared()<.9: return
		if impacts.size()>=64: impacts.pop_front().queue_free()
		var hole:=Deco.disc(self,a+b*.005,.027,.009,"coal")
		hole.quaternion=Quaternion(Vector3.UP,b.normalized())
		impacts.append(hole)
		return
	Events.sound.emit({"suture":"steam","blink":"lift","frost":"shards","swarm":"lift"}.get(cue,cue),a)
	if DisplayServer.get_name()=="headless": return
	if cue not in ["suture","frost","swarm","shock","flame","blast","blink","smg","shotgun","rifle","revolver"]: return
	var hub := Deco.pivot(self)
	var life := .11
	if cue=="suture":
		for j in 7:
			var drop:=Deco.ball(hub,a,Vector3.ONE*.065,"neon")
			var dash:=drop.create_tween()
			dash.tween_interval(j*.041)
			dash.tween_property(drop,"position",b,.24)
			dash.tween_property(drop,"scale",Vector3.ONE*.01,.12)
		Deco.lamp(hub,b,"6cf29a",2.4,2.1)
		life=.62
	elif cue=="shock":
		var discharge:=preload("res://line9/current.gd").new()
		hub.add_child(discharge)
		discharge.start(a,b,hand)
		Deco.lamp(hub,b,"5cadff",3.,3.8)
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
		var tip:=barrel.global_position if barrel else a+dir*.67+Vector3(.1,-.12,.05)
		var first_person:=barrel and barrel.has_meta("first_person")
		if (b-tip).dot(dir)>.02:
			var ray:=Deco.rod(hub,tip,b,.0014 if first_person else .004,"bulb")
			ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if barrel: hub.create_tween().tween_method(follow_barrel.bind(ray,weakref(barrel),b),0.,1.,.072)
		# The local view already owns a light at the muzzle.
		if not first_person: Deco.lamp(hub,tip,"ffbd5b",2.5,3.8)
		if barrel and cue!="revolver":
			var brass:=Deco.disc(self,tip+barrel.global_basis.z*(.51 if cue=="smg" else .71),.011,.052,"brass")
			brass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if first_person: brass.scale*=.37
			var scatter:=brass.create_tween()
			var end_point:=brass.position+barrel.global_basis.x*(.52+.09*cos(rotation_seed))
			scatter.tween_property(brass,"position",brass.position.lerp(end_point,.42)+Vector3.UP*.24,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			scatter.tween_property(brass,"position",end_point+Vector3.DOWN*1.1,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			scatter.parallel().tween_property(brass,"rotation",Vector3(2.,3.,7.),.42)
			scatter.tween_callback(brass.queue_free)
		if contact and dir.length_squared()>.99: scatter(b,dir,hub)
		life = .072
	var end := hub.create_tween()
	end.tween_interval(life)
	end.tween_callback(hub.queue_free)


# Keep the luminous streak attached during recoil. Switching weapons may
# remove the muzzle before the visual's last frame.
func follow_barrel(t: float,streak: Node3D,source: WeakRef,point: Vector3) -> void:
	var barrel: Node3D=source.get_ref()
	if not barrel or not is_instance_valid(streak): return
	var origin:=barrel.global_position
	var delta:=point-origin
	if delta.length_squared()<.001: return
	var width:=(.0028 if barrel.has_meta("first_person") else .008)*(1.-.86*t)
	var basis:=Basis(Quaternion(Vector3.UP,delta.normalized()))
	streak.global_transform=Transform3D(basis.scaled_local(Vector3(width,delta.length(),width)),(origin+point)*.5)
