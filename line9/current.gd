extends MeshInstance3D
## A short-lived, view-facing discharge. Its physical width shrinks near the eye.
const LIGHTNING:=preload("res://line9/current.gdshader")
const DURATION:=.235
var ribbon:=ImmediateMesh.new()
var surface:=ShaderMaterial.new()
var emitter: Node3D
var fallback: Vector3
var end: Vector3
var age:=0.
var previous:=-1
var noise:=RandomNumberGenerator.new()

func start(at: Vector3,hit: Vector3,hand: Node3D) -> void:
	fallback=at+Vector3.DOWN*.16
	emitter=hand
	end=hit
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.shader=LIGHTNING
	mesh=ribbon
	_process(0.)

func _process(dt: float) -> void:
	age+=dt
	if age>DURATION:
		visible=false
		set_process(false)
		return
	var camera:=get_viewport().get_camera_3d()
	if camera==null: return
	var step:=int(age*55.)
	if step==previous: return
	previous=step
	var eye:=camera.global_position
	var source:=fallback
	if is_instance_valid(emitter):
		if not emitter.visible:
			visible=false
			return
		source=emitter.to_global(Vector3(.041,.20,-.026))
	visible=true
	ribbon.clear_surfaces()
	if source.distance_squared_to(end)<.0004: return
	surface.set_shader_parameter("opacity",1.-smoothstep(.148,DURATION,age))
	# Keep discharge variation separate from the gameplay RNG.
	noise.seed=1093+int(age*24.)*409
	var across:=camera.global_basis.x
	var up:=camera.global_basis.y
	var length:=source.distance_to(end)
	var count:=clampi(ceili(length*6.),11,32)
	var envelope:=clampf(length*.05,.03,.19)
	var main:=PackedVector3Array([source])
	for i in range(1,count):
		var t:=float(i)/count
		var wander:=across*noise.randf_range(-1.,1.)+up*noise.randf_range(-1.,1.)
		var point:=source.lerp(end,t)
		var offset:=minf(envelope,eye.distance_to(point)*.059)*sin(PI*t)
		main.append(point+wander*offset)
	main.append(end)
	draw_strip(main,eye,across,1.,false)
	for j in 3:
		var pos:=main[(j+1)*count/4]
		var fork:=PackedVector3Array([pos])
		var sign_x:=1. if j==1 else -1.
		for i in 5:
			pos+=(end-pos)*.068+envelope*(across*sign_x*noise.randf_range(.12,.59)+up*noise.randf_range(-.54,.48))
			fork.append(pos)
		draw_strip(fork,eye,across,.58,true)

func draw_strip(points: PackedVector3Array,eye: Vector3,across: Vector3,strength: float,fade: bool) -> void:
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,surface)
	var last:=across
	for i in points.size():
		var p:=points[i]
		var tangent:=points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
		var normal:=tangent.cross(eye-p).normalized()
		if normal.is_zero_approx(): normal=last
		if normal.dot(last)<0.: normal=-normal
		last=normal
		var distance:=eye.distance_to(p)
		var width:=minf(.072,distance*.023)*strength
		var visibility:=strength*smoothstep(.04,.21,distance)
		if fade: visibility*=1.-float(i)/(points.size()-1)
		ribbon.surface_set_uv(Vector2(0.,visibility))
		ribbon.surface_add_vertex(p-normal*width)
		ribbon.surface_set_uv(Vector2(1.,visibility))
		ribbon.surface_add_vertex(p+normal*width)
	ribbon.surface_end()
