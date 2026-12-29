class_name Meridian
extends Node3D

const EXTERIOR := preload("res://world/abyss.gd")
const POSTER := preload("res://assets/art/bills.png")
const WARM := "ffbc6d"
const COOL := "65efed"
const D = preload("res://world/deco.gd")
const CRATES := [Vector3(3,.51,33)+Vector3.UP*4,Vector3(-32,.51,20),Vector3(-29,.51,-8),
	Vector3(14,.51,-18),Vector3(42,.51,-32),Vector3(-26,.51,-70),Vector3(27,.51,-95),
	Vector3(-16,.51,-125),Vector3(7,.51,-115),Vector3(24,.51,-157)]
var shell := StaticBody3D.new()
var scenery: Node3D
var dressing_layer: Node3D
var props := preload("res://world/props.gd").new()
var things: Array[Dictionary] = []
var crates: Array[RigidBody3D] = []
var opened := [false]
var taken := {}
var line9:=preload("res://line9/relay.gd").new()
var rng := RandomNumberGenerator.new()
var lamps: Array[OmniLight3D] = []
var clock := 0.
var residents := {}
var calls: Array[Node3D] = []
var contacts := {}
var cart: Node3D
var train: Node3D
var escape := StaticBody3D.new()
var may: Node3D
var water := ShaderMaterial.new()
var sections: Array[Node3D] = []
var beacons := []
var speakers := []
var stage := 0
var collector := false
var transport := Node3D.new()
var sim := false
var post: Node3D

func _ready() -> void:
	sim = DisplayServer.get_name()=="headless"
	if get_parent().watch:
		post=preload("res://world/outpost.gd").new()
		add_child(post)
	rng.seed = 31121958
	props.rng.seed = 31
	props.level = self
	water.shader = preload("res://world/puddle.gdshader")
	add_child(shell)
	environment()
	hotel()
	housing()
	lyre()
	bazaar()
	health()
	transit()
	factory()
	quay()
	extensions()
	if post: post.build(self)
	dressing()
	for j in STATIONS.size(): resuscitator(j)
	if post:
		post.fixtures(self)
		post.garden.build(self)
		post.pharmacy.build(self)
		if not sim: post.districts.build()
	else: call_boxes()
	D.batch(scenery,22. if not sim else 0.)
	if not post:
		actors()
		Chapter.LOCAL_CASES.dress(self)
	boxes(CRATES)
	line9.install(self)
	if post:
		resuscitator(STATIONS.size())
		# Keep legacy save indices stable by appending new interactions last.
		post.club.install(self)
	FloorPlan.navigation(self,shell)
	if not sim:
		train = preload("res://world/freight.gd").new()
		may = preload("res://actors/escort.gd").new()
		add_child(train)
		train.position = Vector3(0,-2.14,-73.)
		add_child(may)
		may.position = Vector3(47,0,35)
		may.visible=not post
		for lamp: OmniLight3D in find_children("*","OmniLight3D",true,false):
			if post and lamp.position.y>3.5 and lamp.get_parent()!=post.emergency: post.lamps.append(lamp)
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 28.
			lamp.distance_fade_shadow = 16.
			lamp.distance_fade_length = 9.

func section(centre: Vector3,indices: Array) -> void:
	if not sections.is_empty(): D.batch(scenery,22. if not sim else 0.)
	scenery = D.Layout.new()
	add_child(scenery)
	props.scene = scenery
	sections.append(scenery)
	scenery.set_meta("centre",centre)
	for i: int in indices:
		var r: Rect2 = FloorPlan.FOOTPRINT[i]
		var at := Vector3(r.get_center().x,0,r.get_center().y)
		var floor_type: String = ["onyx","parquet","parquet","onyx","tiles","tiles","plate","plate","plate","plate","plate","onyx","plate","parquet","parquet","parquet","tiles","plate","onyx","plate","tiles"][i]
		block(at+Vector3.DOWN*.22,Vector3(r.size.x,.44,r.size.y),floor_type)
		if i not in [7,8,9]:
			D.box(scenery,at+Vector3.UP*10.15,Vector3(r.size.x,.3,r.size.y),"patina" if i>=7 else "wood")
			occlude(at+Vector3.UP*10.15,Vector3(r.size.x,.3,r.size.y))
			for x in range(int(r.position.x)+4,int(r.end.x),8):
				D.box(scenery,Vector3(x,9.81,at.z),Vector3(.34,.44,r.size.y),"brass")
			for z in range(int(r.position.y)+3,int(r.end.y),8):
				D.box(scenery,Vector3(at.x,9.78,z),Vector3(r.size.x,.44,.28),"wood")

var env:=Environment.new()

func apply_video() -> void:
	var plus:=RenderingServer.get_current_rendering_method()=="forward_plus"
	env.tonemap_exposure=Prefs.brightness*.0107
	env.ssao_enabled=Prefs.occlusion and plus
	env.ssr_enabled=Prefs.reflect and plus
	env.glow_enabled=Prefs.glow
	for light: Light3D in get_tree().get_nodes_in_group("shadow_lamps"):
		light.shadow_enabled=Prefs.shadows

func environment() -> void:
	var w := WorldEnvironment.new()
	apply_video()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08262f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("708e8a")
	# OpenGL crushes dark materials at the default Forward+ contrast.
	# Lift its shadow floor without adding lights or another render pass.
	var compatibility:=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	env.ambient_light_energy = .54 if compatibility else .29
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("132321")
	env.adjustment_enabled = true
	env.adjustment_saturation = .69
	env.adjustment_contrast = 1. if compatibility else 1.055
	env.ssao_radius = .72
	env.ssao_intensity = 1.39
	env.fog_density = .021
	env.fog_sky_affect = .4
	env.glow_intensity = .77
	env.glow_bloom = .037
	env.glow_hdr_threshold = 1.21
	w.environment = env
	add_child(w)
	var abyss := EXTERIOR.new()
	abyss.meridian = false
	add_child(abyss)

# Only solid masonry can occlude. A glass panel has a physics shape too.
func occlude(at: Vector3,d: Vector3) -> void:
	if sim or d.x<.08 or d.y<.08 or d.z<.08: return
	var shape := BoxOccluder3D.new()
	shape.size = d-Vector3.ONE*.025
	var obstacle := OccluderInstance3D.new()
	obstacle.occluder = shape
	obstacle.position = at
	scenery.add_child(obstacle)

func block(p: Vector3,d: Vector3,col: String) -> void:
	if col!="":
		D.box(scenery,p,d,col)
		if d.x*d.z>36.: occlude(p,d)
	D.collider(shell,p,d)


func column(root: Node3D,p: Vector3,h: float,s:=1.) -> void:
	var n := D.pivot(root,p)
	D.box(n,Vector3(0,h*.5,0),Vector3(.52*s,h,.54*s),"iron")
	for i in [-1,0,1]:
		D.box(n,Vector3(i*.145*s,h*.5,0),Vector3(.052*s,h,.59*s),"gilt")
	for y in [.18,.47,h-.47,h-.18]:
		D.box(n,Vector3(0,y,0),Vector3(.69*s,.26,.7*s),"wood")
		D.box(n,Vector3(0,y+.116,0),Vector3(.73*s,.043,.74*s),"gold")
	for sign_i in [-1,1]:
		D.box(n,Vector3(0,h*.58,sign_i*.32*s),Vector3(.18*s,.92,.16*s),"bulb")
		for y in [-.48,.48]:
			D.box(n,Vector3(0,h*.58+y,sign_i*.32*s),Vector3(.27*s,.12,.19*s),"brass")

func window(p: Vector3,yaw: float,w: float,h: float) -> void:
	var n := D.pivot(scenery,p,yaw)
	var size := Vector3(.26,h,w) if absf(sin(yaw))>.5 else Vector3(w,h,.26)
	block(p+Vector3.UP*h*.5,size,"")
	for height in [.25,.55,h-.25,h-.52]:
		D.box(n,Vector3(0,height,0),Vector3(w,.45,.52),"iron")
		D.box(n,Vector3(0,height+.2,.27),Vector3(w,.038,.06),"brass")
	var bays := ceili(w/3.7)
	for i in bays+1:
		var x := (float(i)/bays-.5)*w
		column(n,Vector3(x,0,0),h,.94)
		for s in [-1,1]:
			D.rod(n,Vector3(x,h-2,0),Vector3(x+s*1.14,h-.5,0),.074,"brass")
			D.rod(n,Vector3(x,h-1.4,0),Vector3(x+s*.73,h-.5,0),.083,"iron")
	D.rod(n,Vector3(-w*.5,1.16,.33),Vector3(w*.5,1.16,.33),.047,"brass")
	for i in range(-1,2):
		D.lamp(n,Vector3(w*i*.32,2.4,.74),COOL,.79,5.5)
	particles(n,Vector3(0,.5,-.15),w)
	if not sim:
		var floor_y:=4. if p.z==44. else 0.
		var bounce:=PlaneMesh.new()
		bounce.size=Vector2(w,7.6)
		var material:=ShaderMaterial.new()
		material.shader=preload("res://world/tide.gdshader")
		material.set_shader_parameter("bays",float(bays))
		bounce.material=material
		var caustic:=MeshInstance3D.new()
		caustic.mesh=bounce
		caustic.position=Vector3(0,floor_y+.031,3.8)
		n.add_child(caustic)
		# The upper hotel floor masks the base of its two-storey window.
		if floor_y>0.:
			D.rod(n,Vector3(-w*.5,5.08,.33),Vector3(w*.5,5.08,.33),.047,"brass")
			D.box(n,Vector3(0,4.14,.08),Vector3(w,.28,.5),"iron")
			D.box(n,Vector3(0,4.28,.08),Vector3(w,.045,.53),"brass")

var bubbles: QuadMesh
func particles(n: Node3D,p: Vector3,w: float) -> void:
	if sim: return
	if not bubbles:
		bubbles = QuadMesh.new()
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://world/window_air.gdshader")
		bubbles.material = surface
	var air := MultiMesh.new()
	air.transform_format = MultiMesh.TRANSFORM_3D
	air.use_custom_data = true
	air.mesh = bubbles
	air.instance_count = int(w*5)
	air.custom_aabb = AABB(Vector3(-.48*w-.1,-.3,-.24),Vector3(.96*w+1.4,9.4,.48))
	var r := RandomNumberGenerator.new()
	r.seed = hash(n.global_position)
	for i in air.instance_count:
		var at := Vector3(r.randf_range(-.48*w,.48*w),r.randf_range(-.18,.18),r.randf_range(-.15,.15))
		air.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
		air.set_instance_custom_data(i,Color(r.randf(),r.randf_range(.32,.95),r.randf_range(.008,.033),r.randf()))
	var curtain := MultiMeshInstance3D.new()
	curtain.multimesh = air
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(curtain)
	curtain.position = p

func poster(p: Vector3,yaw: float,w:=1.52,design:=2) -> void:
	var n := D.pivot(scenery,p,yaw)
	D.box(n,Vector3.ZERO,Vector3(w+.16,w*1.5+.16,.095),"brass")
	D.box(n,Vector3(0,0,.053),Vector3(w+.072,w*1.5+.072,.013),"ink")
	var paper := Sprite3D.new()
	n.add_child(paper)
	paper.position.z = .065
	paper.texture = POSTER if design<4 else preload("res://assets/art/ads.png")
	design = design%4
	paper.transparent = false
	paper.double_sided = false
	paper.region_enabled = true
	paper.region_rect = Rect2((design%2)*512,(design/2)*768,512,768)
	paper.modulate = Color(.8,.71,.58)
	paper.pixel_size = w/512
	var top := w*.75+.18
	D.box(n,Vector3(0,top,.16),Vector3(w*.58,.091,.31),"iron")
	D.box(n,Vector3(0,top-.041,.27),Vector3(w*.52,.056,.084),"bulb")
	D.lamp(n,Vector3(0,top-.15,.67),WARM,.66,2.4)

func chandelier(p: Vector3,scale_factor: float) -> void:
	var n := D.pivot(scenery,p)
	n.scale = Vector3.ONE*scale_factor
	D.disc(n,Vector3(0,-.37,0),.06,1.15,"gold")
	for i in 3:
		var rad := 1.13-.28*i
		var y := -.97-.34*i
		D.disc(n,Vector3(0,y,0),rad,.28,"bulb")
		for offset in [-.135,.135]:
			D.disc(n,Vector3(0,y+offset,0),rad+.04,.07,"brass")
		for j in 20:
			var a := j*TAU/20
			var x := rad*sin(a)
			var z := rad*cos(a)
			D.disc(n,Vector3(x,y,z),.044,.44,"trim")
			if i==0 and j%2==0:
				D.rod(n,Vector3(x,y,z),Vector3(0,-.25,0),.026,"gilt")
				D.ball(n,Vector3(x,y-.31,z),Vector3(.105,.32,.105),"bulb")
	D.lamp(n,Vector3(0,-2.1,0),"ffac53",2.98,8.35,scale_factor>1)

func table(p: Vector3) -> void:
	D.contact(scenery,p,Vector2(2.84,2.84))
	var n := D.pivot(scenery,p)
	block(p+Vector3.UP*.5,Vector3(1.7,1,1.7),"")
	for pair: Array in [[.08,.55,.13,"iron"],[.17,.36,.13,"gold"],[.53,.14,.78,"trim"],[.94,.97,.17,"wood"],[1.035,.99,.035,"gold"],[1.06,.96,.04,"ivory"]]:
		D.disc(n,Vector3(0,pair[0],0),pair[1],pair[2],pair[3])
	for j in range(5):
		var a := j*TAU/5.0
		var stem := Vector3(.61*sin(a),1.09,.61*cos(a))
		D.disc(n,stem,.19,.021,"white")
		var glass := stem*.68+Vector3.UP*.35
		D.disc(n,glass+Vector3.UP*.075,.013,.15,"gold")
		D.disc(n,glass+Vector3.UP*.17,.052,.11,"brass")
	D.disc(n,Vector3(0,1.26,0),.095,.36,"jade")
	D.disc(n,Vector3(0,1.36,0),.05,.44,"gold")

func settee(p: Vector3,yaw: float) -> void:
	var n := D.pivot(scenery,p,yaw)
	block(p+Vector3.UP*.52,Vector3(.99,1.04,3) if absf(sin(yaw))>.5 else Vector3(3,1.04,.99),"")
	D.contact(n,Vector3.ZERO,Vector2(4.6,2.21))
	D.box(n,Vector3(0,.34,0),Vector3(3,.33,1),"wood")
	D.box(n,Vector3(0,.46,0),Vector3(3.04,.056,1.03),"gold")
	D.box(n,Vector3(0,.85,-.37),Vector3(3,.91,.26),"wine")
	for i in [-1,0,1]:
		D.ball(n,Vector3(i*.91,.57,.07),Vector3(1.2,.35,1.07),"rose")
		D.ball(n,Vector3(i*.91,.94,-.25),Vector3(1.2,1.09,.43),"rose")
		D.ball(n,Vector3(i*.91,.94,-.028),Vector3.ONE*.062,"gold")
	for i in [-1,1]:
		D.rod(n,Vector3(i*1.41,.84,.39),Vector3(i*1.41,.84,-.38),.2,"wine")
		D.disc(n,Vector3(i*1.41,.84,.4),.15,.05,"brass",Vector3(PI/2,0,0))

func vendor(base: Vector3) -> void:
	var n := D.pivot(scenery,base,PI)
	block(base+Vector3.UP*1.38,Vector3(1.84,2.76,.94),"")
	D.box(n,Vector3(0,1.38,0),Vector3(1.8,2.76,.86),"iron")
	D.box(n,Vector3(0,1.37,.46),Vector3(1.62,2.46,.11),"wine")
	D.box(n,Vector3(0,1.61,.52),Vector3(1.37,1.61,.1),"brass")
	D.box(n,Vector3(0,1.61,.59),Vector3(1.23,1.49,.08),"sea")
	D.box(n,Vector3(0,.43,.58),Vector3(1.31,.43,.05),"ink")
	for i in 6:
		D.box(n,Vector3(0,1+i*.23,.66),Vector3(.96,.038,.06),"bulb")
	for j in 17:
		var a := PI/16*j
		D.ball(n,Vector3(.81*cos(a),2.52+.81*sin(a),.34),Vector3.ONE*.12,"bulb")
	D.disc(n,Vector3(0,2.53,.39),.72,.47,"brass",Vector3(PI/2,0,0))
	D.disc(n,Vector3(0,2.53,.65),.61,.07,"wine",Vector3(PI/2,0,0))
	D.sign_text(n,Vector3(0,2.56,.72),"$",.78)
	D.lamp(n,Vector3(0,2.4,1.27),WARM,2.03,4.52)
	feature(base+Vector3(0,1.47,-.77),"shop","Торговый автомат")

# Conservative 8m spatial index, expanded by the full interaction radius.
var by_cell := {}
func nearby(where: Vector3) -> Array:
	return by_cell.get(Vector2i(floori(where.x/8.),floori(where.z/8.)),[])

func feature(p: Vector3,op: String,title: String,id: int=-1,obj: Node3D=null) -> void:
	for x in range(floori((p.x-3.1)/8.),floori((p.x+3.1)/8.)+1):
		for z in range(floori((p.z-3.1)/8.),floori((p.z+3.1)/8.)+1):
			var key := Vector2i(x,z)
			if not by_cell.has(key): by_cell[key] = []
			by_cell[key].append(things.size())
	things.append({"p":p,"op":op,"title":title,"id":id,"obj":obj})

func boxes(points: Array) -> void:
	for p: Vector3 in points:
		var b := RigidBody3D.new()
		b.mass = 3
		b.collision_layer = 8
		b.collision_mask = 15
		b.freeze = not multiplayer.is_server()
		b.continuous_cd = true
		add_child(b)
		b.position = p
		crates.append(b)
		D.collider(b,Vector3.ZERO,Vector3.ONE*.7)
		D.box(b,Vector3.ZERO,Vector3.ONE*.67,"wood")
		for i in [-1,1]:
			D.box(b,Vector3(0,i*.264,0),Vector3(.7,.058,.7),"gilt")
			D.box(b,Vector3(i*.264,0,0),Vector3(.047,.69,.69),"iron")
		D.box(b,Vector3.ZERO,Vector3(.064,.8,.69),"trim",Vector3(0,0,.785))


# Walls are specified by their span, with passable portals in world coordinates.
func partition(a: float,b: float,fixed: float,side: bool,gaps: Array,finish: String,base:=0.,top:=10.) -> void:
	var start := a
	var turn := PI*.5 if side else 0.
	for gate: Array in gaps+[[b,0,""]]:
		var edge: float = gate[0]-gate[1]*.5
		if start<edge:
			var length := edge-start
			var h := top-base
			var mid := Vector3(fixed,base,(start+edge)/2.) if side else Vector3((start+edge)/2.,base,fixed)
			block(mid+Vector3.UP*h*.5,Vector3(.4,h,length) if side else Vector3(length,h,.4),"")
			occlude(mid+Vector3.UP*h*.5,Vector3(.4,h,length) if side else Vector3(length,h,.4))
			var n := D.pivot(scenery,mid,turn)
			D.box(n,Vector3.UP*h*.5,Vector3(length,h,.4),finish)
			D.box(n,Vector3.UP*.64,Vector3(length,1.26,.46),"wood" if finish in ["paper","stucco"] else "patina")
			for y in [.13,1.25,h-.22,h-.52]:
				D.box(n,Vector3.UP*y,Vector3(length,.063,.52),"gilt")
			for i in range(1,ceili(length/5.6)):
				var x := length*(float(i)/ceili(length/5.6)-.5)
				D.box(n,Vector3(x,h*.5,0),Vector3(.24,h,.52),"iron")
				D.box(n,Vector3(x,h*.5,0),Vector3(.038,h,.55),"brass")
		if gate[1]>0:
			var pos := Vector3(fixed,base,gate[0]) if side else Vector3(gate[0],base,fixed)
			var n := D.pivot(scenery,pos,turn)
			var w: float = gate[1]
			var lintel := minf(4.5,top-base-1.1)
			for s in [-1,1]:
				column(n,Vector3(s*w*.5,0,0),lintel,1.12)
				D.box(n,Vector3(s*(w*.5-.53),lintel-.44,0),Vector3(.16,1.45,.49),"gilt",Vector3(0,0,s*.785))
				if gate[2]!="": props.marquee(pos+Vector3.UP*(lintel-.2)+Vector3.BACK.rotated(Vector3.UP,turn)*s*.35,turn if s==1 else turn+PI,gate[2],maxf(w-.27,4.2),"bulb")
			D.box(n,Vector3.UP*((top-base+lintel)*.5),Vector3(w,top-base-lintel,.44),finish)
			occlude(pos+Vector3.UP*((top-base+lintel)*.5),Vector3(.44,top-base-lintel,w) if side else Vector3(w,top-base-lintel,.44))
			D.box(n,Vector3.UP*lintel,Vector3(w,.21,.53),"brass")
			D.lamp(n,Vector3.UP*3.4,WARM,2.4,6.)
		start = gate[0]+gate[1]*.5

func strip(x: float,z: float,w: float,d: float,y:=0.) -> void:
	D.box(scenery,Vector3(x,y+.009,z),Vector3(w,.024,d),"rug")
	for s in [-1,1]:
		for t in [.071,.157]:
			D.box(scenery,Vector3(x+(w*.5-t)*s,y+.024,z),Vector3(.024,.006,d),"trim")

func guard(a: Vector3,b: Vector3) -> void:
	for y in [.17,.93,1.06]:
		D.rod(scenery,a+Vector3.UP*y,b+Vector3.UP*y,.041,"brass")
	var span := ceili((b-a).length()/.52)
	for i in span+1:
		var p := a.lerp(b,float(i)/span)
		D.rod(scenery,p,p+Vector3.UP*1.07,.028 if i%4 else .06,"iron")
		if i%4==0: D.ball(scenery,p+Vector3.UP*1.07,Vector3.ONE*.15,"gilt")
	var size := (b-a).abs()
	if size.y<.01: block((a+b)*.5+Vector3.UP*.525,Vector3(size.x+.1,1.05,size.z+.1),"")

func stair(x: float,z: float,dir: float,w: float) -> void:
	var centre := Vector3(x,2.,z+dir*5.)
	var pitch := -dir*atan(.4)
	var box := D.collider(shell,centre+Vector3.DOWN.rotated(Vector3.RIGHT,pitch)*.165,Vector3(w,.33,sqrt(116.)))
	box.rotation.x = pitch
	for i in 24:
		var y := (i+.5)/6.
		var at := Vector3(x,y-.11,z+dir*(i+.5)*10./24.)
		D.box(scenery,at,Vector3(w,.226,.44),"onyx")
		D.box(scenery,at+Vector3(0,.1,-dir*.212),Vector3(w,.023,.04),"brass")
		D.box(scenery,at+Vector3.UP*.112,Vector3(w*.67,.02,.435),"rug")
	for s in [-1,1]:
		var offset: float = x+s*(w*.5-.07)
		guard(Vector3(offset,0,z),Vector3(offset,4,z+10.*dir))
		var rail := D.collider(shell,Vector3(offset,2.48,centre.z),Vector3(.10,.98,9.95))
		rail.rotation.x = pitch
		D.box(scenery,Vector3(offset,1.79,centre.z),Vector3(.18,.33,10.85),"wood",Vector3(pitch,0,0))

func vault(x: float,z: float,y: float,r: float,yaw:=0.) -> void:
	var n := D.pivot(scenery,Vector3(x,0,z),yaw)
	for j in 17:
		var angle := PI*j/16.
		var pos := Vector3(cos(angle)*r,y+sin(angle)*r,0)
		D.box(n,pos,Vector3(.29,r*.212,.36),"patina",Vector3(0,0,angle))
		D.box(n,pos,Vector3(.071,r*.22,.43),"gilt",Vector3(0,0,angle))
	for s in [-1,1]: column(n,Vector3(r*s,0,0),y,1.1)

func desk(p: Vector3,w: float,finish: String) -> void:
	block(p+Vector3.UP*.51,Vector3(w,1.02,1.12),finish)
	for y in [.14,.86,1.049]:
		D.box(scenery,p+Vector3.UP*y,Vector3(w+.14,.077,1.23),"gilt" if y<1. else "wood")
	for i in ceili(w):
		D.box(scenery,p+Vector3((i+.5)*w/ceili(w)-w*.5,.53,0),Vector3(.04,.77,1.15),"brass")

func glow(p: Vector3,hue:=WARM,energy:=3.6,r:=10.,unstable:=false) -> void:
	var light := D.lamp(scenery,p,hue,energy*.91,r*.9,unstable)
	if unstable: lamps.append(light)
	var n := D.pivot(scenery,p+Vector3.UP*.45)
	D.disc(n,Vector3.ZERO,.38,.27,"bulb" if hue==WARM else "neon")
	for y in [-.15,.151]: D.disc(n,Vector3.UP*y,.418,.065,"iron")
	D.rod(n,Vector3.UP*.16,Vector3.UP*(10.-p.y),.034,"iron")

func hotel() -> void:
	section(Vector3(0,0,23),[0])
	window(Vector3(0,0,44),PI,46.,10.)
	partition(4,44,-23,true,[[15,6,"HOMES"],[34,5,"LAUNDRY"]],"paper")
	partition(4,44,23,true,[[14,7,"LYRE CLUB"],[35,6,"BOX OFFICE"]],"paper")
	partition(-23,23,4,false,[[0,9,"GRAND ARCADE"]],"stucco")
	block(Vector3(0,3.8,35),Vector3(46,.4,18),"parquet")
	strip(0,35,5.,18.,4.)
	strip(0,16,6.,24.)
	# Four armbands and a cup still at the check-in desk.
	for x in [-2.4,2.33]:
		D.disc(scenery,Vector3(x,5.104,28.96),.167,.025,"ivory")
		D.disc(scenery,Vector3(x,5.17,28.96),.089,.115,"white")
		D.disc(scenery,Vector3(x,5.232,28.96),.076,.007,"leather")
		D.rod(scenery,Vector3(x+.079,5.17,28.96),Vector3(x+.133,5.21,28.96),.015,"brass")
	props.baggage(Vector3(4.12,4,34),-.33)
	props.baggage(Vector3(-5.3,0,14),.54)
	props.scatter(Vector3(-2.2,4,31.4),13)
	for s in [-1,1]:
		props.palm(Vector3(3.84*s,4,29.3),1.1)
		props.palm(Vector3(7.46*s,4,37.8),1.42)
		settee(Vector3(6.7*s,4,33.38),-.5*PI*s)
		props.sconce(Vector3(5.5*s,4,32.15))
		props.relief(Vector3(s*18.6,4.23,4.4),0.,7.53)
		props.relief(Vector3(22.64*s,4.75,14),-s*PI/2,8.52)
		for z in [12,22]:
			props.palm(Vector3(s*14.19,0,z),1.45)
			props.sconce(Vector3(s*16.,0,z+1))
		for y in [4.1,4.43,8.9,9.3]:
			D.box(scenery,Vector3(s*13.7,y,4.4),Vector3(18.36,.1,.17),"brass")
		D.lamp(scenery,Vector3(18.1*s,5.1,6.09),WARM,4.4,8.)
		D.lamp(scenery,Vector3(10.2*s,4.6,7.24),WARM,4.1,8.)
		D.lamp(scenery,Vector3(4.9*s,5.6,34.),WARM,2.8,7.7)
		# Scalloped balcony and a pair of fluted pylons around reception.
		for j in 5:
			var x: float = s*(4.42+j*.23)
			var h := 5.94-j*.19
			D.box(scenery,Vector3(x,4.+h*.5,27.54),Vector3(.22,h,.59),"patina")
			D.box(scenery,Vector3(x,4.+h*.5,27.85),Vector3(.032,h,.083),"brass")
			D.box(scenery,Vector3(x,3.8+h,27.89),Vector3(.117,.18,.065),"bulb")
		block(Vector3(s*4.86,6.89,27.54),Vector3(1.11,5.69,.61),"")
		D.box(scenery,Vector3(s*4.86,6.26,27.92),Vector3(.13,2.42,.09),"bulb")
		D.lamp(scenery,Vector3(s*4.86,6.21,28.64),WARM,2.48,5.)
	for h in [3.62,3.81,3.98]:
		D.box(scenery,Vector3(0,h,25.9),Vector3(14.86,.087,.21),"brass")
	props.marquee(Vector3(0,8.35,27.78),0.,"C O N C I E R G E",8.84,"bulb")
	for s in [-1,1]:
		stair(10*s,16,1,5.)
		guard(Vector3(s*12.58,4,26),Vector3(s*22.9,4,26))
		partition(31,44,14*s,true,[[35,3.8,"SUITES"]],"paper",4.)
		table(Vector3(18*s,4,39))
		settee(Vector3(s*18,4,41),PI)
		settee(Vector3(s*6,4,40),PI)
		poster(Vector3(13.71*s,6.42,39),-s*PI/2,2.31,1 if s==1 else 2)
		props.sconce(Vector3(s*4,4,39))
		props.shelves(Vector3(13.1*s,4,42),-s*PI/2,2.8,true)
		chandelier(Vector3(s*10,10,31),1.27)
		for j in [9,20,27,42]:
			column(scenery,Vector3(17*s,0,j),10.,2.)
			if j!=42: block(Vector3(17*s,2,j),Vector3(1.,4,1.),"")
		settee(Vector3(11*s,0,9),0)
		poster(Vector3(11*s,3.76,4.29),0,3.65,5 if s==1 else 4)
		glow(Vector3(12*s,4.5,11))
		glow(Vector3(10*s,2.9,35),COOL,1.8,12.)
		props.shelves(Vector3(5*s,0,31),0,7.)
		for z in [29,37]:
			table(Vector3(12*s,0,z))
	guard(Vector3(-7.4,4,26),Vector3(7.4,4,26))
	desk(Vector3(0,4,28.66),6.,"wood")
	props.sconce(Vector3(-2,4,30))
	D.lamp(scenery,Vector3(.9,6.18,31.51),WARM,2.61,6.,true)
	desk(Vector3(0,0,7.77),4.8,"patina")
	chandelier(Vector3(0,10,18),1.8)
	glow(Vector3(0,3.4,11))
	props.marquee(Vector3(0,6.1,4.4),0,"H O T E L    O R P H E U S",12.5,"bulb")
	var face := D.pivot(scenery,Vector3(0,8.07,4.59))
	D.disc(face,Vector3.ZERO,1.26,.15,"brass",Vector3(PI/2,0,0))
	D.disc(face,Vector3.BACK*.1,1.19,.1,"ink",Vector3(PI/2,0,0))
	for j in 12:
		var a := TAU*j/12.
		D.box(face,Vector3(sin(a),cos(a),.16),Vector3(.066,.22,.036),"bulb",Vector3(0,0,-a))
	D.rod(face,Vector3.BACK*.21,Vector3(-.44,.78,.21),.032,"gold")
	D.rod(face,Vector3.BACK*.22,Vector3(-.04,.64,.22),.05,"gold")
	for i in 4:
		var x := -1.5+i*1.
		D.box(scenery,Vector3(x,5.1,28.9),Vector3(.34,.026,.29),"ink")
		D.box(scenery,Vector3(x,5.12,28.9),Vector3(.034,.009,.29),"gilt")
	vendor(Vector3(-18,0,42))

func housing() -> void:
	section(Vector3(-39,0,23),[1])
	partition(4,44,-54,true,[[12,5,"MAIL"],[33,4,"PARCELS"]],"brick")
	partition(-54,-23,44,false,[[-35,5,"FINCH’S"]] if post else [],"ruin")
	partition(4,44,-40,true,[[11,5,"WASH HOUSE"],[22,4,"16"],[32,4,"17"],[40,4,"18"]],"paper")
	for z in [17,27,37]: partition(-54,-40,z,false,[[-50,3,""]],"stucco",0.,5.)
	partition(16,44,-31,true,[[23,5,""],[36,6,""]],"ruin")
	for i in 3:
		var pos := Vector3(-46,0,21+i*10)
		block(pos+Vector3(-3,.35,1),Vector3(2.2,.7,3.1),"wood")
		D.box(scenery,pos+Vector3(-3,.78,1),Vector3(2.18,.21,3.08),"cloth")
		D.ball(scenery,pos+Vector3(-3,.947,-.13),Vector3(1.7,.32,.71),"ivory")
		props.sconce(pos+Vector3(-1,0,-.8))
		props.shelves(pos+Vector3(4.9,0,-1.69),-PI/2,2.35)
		props.scatter(pos+Vector3(0,0,1.92),9)
		glow(pos+Vector3(0,3,1),WARM,2.3,8.,i==0)
		poster(pos+Vector3(1.5,2.49,-3.69),0,1.6,i)
	for x in [-50,-47,-44]:
		block(Vector3(x,1,6),Vector3(2.5,2,1.6),"patina")
		for r in [.74,.61,.43]: D.disc(scenery,Vector3(x,1,6.98-r*.19),r,.11,"steel" if r>.7 else "ink",Vector3(PI/2,0,0))
	for x in [-36,-27]:
		for z in [12,26,38]: glow(Vector3(x,3.6,z),WARM,2.86,9.)
	glow(Vector3(-45,3,11),COOL)
	props.scatter(Vector3(-45,0,14),14)
	for q in range(3):
		props.linen(Vector3(-45.8,0,25.5+q*7.),.19,"cloth" if q%2 else "wine")
		props.chair(Vector3(-43.8,0,22.72+q*9.),.44,q==1)
		props.sconce(Vector3(-51.5,0,20.84+q*10.))
	for z in [20,30,40]: settee(Vector3(-29,0,z),PI/2)
	wet(-47,10,11,8,.068)

func lyre() -> void:
	section(Vector3(38,0,23),[2])
	partition(4,44,54,true,[[14,5,"REX"],[35,4,"CUTTING ROOM"]],"paper")
	partition(23,54,44,false,[],"paper")
	partition(23,54,29,false,[[31,6,"DRESSING ROOMS"],[48,5,"BAR"]],"stucco")
	partition(29,44,39,true,[[36,4,""]],"ruin")
	props.shelves(Vector3(32,0,43.25),PI,11.,true)
	desk(Vector3(32,0,40),10.,"wood")
	for i in range(6): props.chair(Vector3(28+i*1.55,0,38.52),PI,i==0)
	poster(Vector3(38.7,3.67,40),-PI/2,2.6,5)
	poster(Vector3(25.71,4.51,28.66),PI,3.62,5)
	poster(Vector3(49.68,6.28,28.66),PI,3.07,0)
	for x in [26.8,50.4]:
		for z in [10.,21.6]:
			props.palm(Vector3(x,0,z),1.21)
			props.sconce(Vector3(x-1.42,0,z))
		settee(Vector3(x,0,16.3),PI*.5 if x<35. else -PI*.5)
	for j in 36:
		var pos := Vector3(34.+.261*j,6.9+.197*sin(PI*j/35.),28.33)
		D.ball(scenery,pos,Vector3.ONE*.135,"bulb")
	D.lamp(scenery,Vector3(39.1,5.6,26.99),"ff6b45",7.31,9.2)
	props.marquee(Vector3(38.7,8.,28.37),PI,"C L O S E D   S I N C E   1 9 5 9",12.05,"bulb")
	glow(Vector3(33,3,39),WARM)
	glow(Vector3(46,3,35),COOL)
	if not post: props.marquee(Vector3(40,5,28.45),PI,"T H E    L Y R E",11.,"alarm")
	for x in [32,45]:
		chandelier(Vector3(x,10,16),1.43)
		for z in [9,16,23]:
			table(Vector3(x,0,z))
			for j in [-1,1]: props.chair(Vector3(x,0,z+1.4*j),PI if j>0 else 0,z==16 and j>0)
			glow(Vector3(x,3.33,z),WARM,2.27,8.)
	strip(38,17,5.6,24.)
	if post:
		block(Defence.Lyre.PIANO+Vector3.UP*.92,Vector3(3.55,1.84,1.21),"")
	else:
		var piano := Vector3(40.5,0,26.31)
		block(piano+Vector3.UP*.67,Vector3(3.55,1.34,1.21),"ink")
		for i in 36:
			D.box(scenery,piano+Vector3(-1.57+i*.089,.86,-.71),Vector3(.084,.093,.3),"ivory")
			if i%7 not in [2,6]: D.box(scenery,piano+Vector3(-1.525+i*.089,.93,-.643),Vector3(.039,.071,.19),"ink")
		for j in 14:
			D.disc(scenery,Vector3(35+j*.69,3.3,28.39),.37,6.6,"wine")
	D.lamp(scenery,Vector3(41,2.94,22),"ed754f",4.4,6.,true)
	props.scatter(Vector3(34,0,15),20)
	vendor(Vector3(50,0,42))

func bazaar() -> void:
	section(Vector3(0,0,-12),[3])
	partition(-54,-23,4,false,[[-36,7,"CANTEEN"]],"brick")
	partition(23,54,4,false,[[32,6,"STAGE DOOR"],[48,4,"DINING"]],"paper")
	partition(-24,4,-54,true,[[-10,7,"POST OFFICE"]],"brick")
	partition(-24,4,54,true,[[-10,7,"REX CINEMA"]],"wine")
	for s in [-1,1]:
		var x: float = 30*s
		for j in 3:
			var q: float = s*(23.8+11.*j)
			poster(Vector3(q,6.96,-23.55),0.,3.17,[7,6,5,0,4,6][j+(0 if s>0 else 3)])
			D.lamp(scenery,Vector3(q,6.,-20.),WARM,4.2,8.)
			if j!=1:
				props.chair(Vector3(q,0,-12.58),.97,j==2)
				props.palm(Vector3(q+3.*s,0,-15),.9)
		props.relief(Vector3(16.33*s,5.21,-13.6),PI*.5*s,8.9)
		props.baggage(Vector3(28.*s,0,-8.),s*.65)
		poster(Vector3(16.32*s,2.77,-9.6),PI*.5*s,2.62,7 if s>0 else 6)
		for z in [-8.7,-1.]:
			settee(Vector3(s*19.74,0,z),s*PI*.5)
			props.sconce(Vector3(s*21.2,0,z-1.2))
		partition(-24,4,16*s,true,[[-15,7,"ARCADE"],[-4,5,""]],"stucco")
		for j in 3:
			if post and s<0: continue # This is now the hospital approach.
			var u: float = s*(24+j*11)
			desk(Vector3(u,0,-20.4),7.3,"wood")
			props.shelves(Vector3(u,0,-22.46),0,7.44,true)
			props.marquee(Vector3(u,3.54,-21.8),0,["VESPER & CO","COFFEE","CASHIER","CHEMIST","FOOD","SILK"][j+(0 if s<0 else 3)],7.1,"bulb" if s<0 else "neon")
			for k in 6:
				D.box(scenery,Vector3(u-3.1+k*1.24,2.96,-20.8),Vector3(1.24,.11,2.23),"ivory" if k%2 else "wine",Vector3(.18,0,0))
			glow(Vector3(u,3.88,-16),WARM,4.4,11.)
			glow(Vector3(u,4.,-4),WARM,3.47,11.,s<0 and j==1)
		for j in 3:
			var z: float = -18+j*8
			vault(x*.37,z,4.,4.7)
			table(Vector3(5*s,0,z))
		table(Vector3(45*s,0,-5))
		settee(Vector3(45*s,0,-2.5),PI)
		poster(Vector3(15.7*s,3.,-9.77),-s*PI/2,2.3,1 if s==1 else 2)
		props.scatter(Vector3(23*s,0,-9),21)
	strip(0,-10,5.,28.)
	for z in [-6,-17]: chandelier(Vector3(0,10,z),1.82)
	for x in [-9,9]: glow(Vector3(x,3.6,-11),WARM,4.,12.)
	window(Vector3(0,0,-24),0,24.,10.)
	props.marquee(Vector3(0,5.17,-23.22),0,"K I N G   S T R E E T",14.1,"neon")
	desk(Vector3(-25,0,-12),4.3,"wood")
	vendor(Vector3(12,0,2))

func health() -> void:
	section(Vector3(0,0,-42),[4,5,6])
	if post: preload("res://finch/architecture.gd").ward(self)
	for s in [-1,1]:
		var lab: bool = s>0
		var m := "patina" if lab else "tiles"
		var lo := 12 if lab else -54
		var hi := 54 if lab else -12
		partition(lo,hi,-24,false,[[lo+8,5,"LABS" if lab else "TRIAGE"],[lo+26,6,"RESEARCH" if lab else "ST. HELEN"]],m)
		partition(lo,hi,-60,false,[[24,9,"AZURE LINE"],[44,6,"BELL"]] if lab else [[-44,6,"BRIGHTON"],[-24,9,"AZURE LINE"]],m)
		window(Vector3(54*s,0,-42),-s*PI/2,36.,10.)
		partition(-60,-24,12*s,true,[[-49,9.5,"SANITARY LINK"]],m)
		partition(lo,hi,-41,false,[[lo+9,6,"LAB B" if lab else "WARD 06"],[lo+30,8,""]],"ruin",0.,5.8)
		for i in 4:
			var x: float = s*(17+i*9.8)
			for z in [-55,-33]:
				glow(Vector3(x,3.5,z),COOL if i%2 else WARM,2.03 if post and not lab and z==-33 else 3.93,11.,i==1)
				if z==-33 and i%2: props.scatter(Vector3(x,0,z),13)
			var pos := Vector3(x,0,-44)
			if lab:
				desk(pos,4.2,"plate")
				for k in 7:
					var f := pos+Vector3(-1.41+k*.47,1.14,0)
					D.disc(scenery,f+Vector3.UP*.2,.125,.4,"jade" if k%2 else "sea")
					D.disc(scenery,f+Vector3.UP*.45,.09,.13,"steel")
					D.disc(scenery,f+Vector3.UP*.19,.129,.15,"white")
				var unit := Vector3(x,0,-29)
				block(unit+Vector3.UP*2.,Vector3(2.,4.,2.),"")
				D.disc(scenery,unit+Vector3.UP*2.,1.,4.,"sea")
				for j in 8:
					D.disc(scenery,unit+Vector3.UP*(.2+j*.51),1.019,.067,"steel")
					D.disc(scenery,unit+Vector3.UP*(.3+j*.51),1.004,.042,"neon")
				D.rod(scenery,unit+Vector3.UP*4.,unit+Vector3.UP*10.,.21,"patina")
			else:
				for z in [-46,-30]:
					props.linen(Vector3(x-1.53,0,z),PI*.5,"cloth" if i%2 else "ivory")
					props.chair(Vector3(x+2.,0,z+1.9),.475,i==1)
					var bed := Vector3(x,0,z)
					block(bed+Vector3.UP*.41,Vector3(1.5,.82,2.72),"")
					D.box(scenery,bed+Vector3.UP*.66,Vector3(1.5,.11,2.72),"steel")
					D.box(scenery,bed+Vector3.UP*.78,Vector3(1.47,.15,2.69),"ivory")
					D.box(scenery,bed+Vector3(0,.84,.42),Vector3(1.49,.12,1.86),"cloth")
					D.ball(scenery,bed+Vector3(0,.88,-.97),Vector3(1.19,.24,.68),"white")
					for a in [-1,1]:
						for b in [-1,1]: D.disc(scenery,bed+Vector3(a*.71,.58,b*1.3),.038,1.16,"steel")
						D.rod(scenery,bed+Vector3(-.72,1.16,a*1.3),bed+Vector3(.72,1.16,a*1.3),.05,"steel")
					D.disc(scenery,bed+Vector3(1.14,1.1,.56),.028,2.19,"steel")
					D.box(scenery,bed+Vector3(.96,1.9,.56),Vector3(.23,.36,.13),"ivory")
		props.shelves(Vector3(s*39,0,-59.),0,8.)
		for x in [37.,15.4,51.61]:
			poster(Vector3(x*s,3.,-40.64),0,2.76,6 if x>20 else 7)
			D.lamp(scenery,Vector3(x*s,3.86,-38.7),COOL if lab else WARM,1.84,6.3,x==37.)
		for x in [29.,48.]:
			props.sconce(Vector3(x*s,0,-51.))
		vendor(Vector3(s*31,0,-26))
		glow(Vector3(32*s,4,-42),COOL,4.,13.)
		for z in [-37,-52]:
			glow(Vector3(17*s,3.4,z),WARM,3.,10.)
			poster(Vector3(s*12.32,2.9,z if z==-37 else -57.1),s*PI/2,2.,3)
	for z in [-54,-44]: window(Vector3(0,0,z),0 if z==-54 else PI,24.,10.)
	for x in [-7,0,7]: vault(x,-49,4.,4.8,PI/2)
	wet(0,-49,24,9.7,.12)
	wet(-33,-39,41.,8.,.094)
	# Torn-open treatment bay. The broken examination lamp still works.
	leak(Vector3(-31,0,-37.4))
	for x in [-41.25,-31.,-17.]:
		D.disc(scenery,Vector3(x,4.38,-40.46),.12,8.7,"patina")
		for height in [.49,.65,2.3,4.17,4.42,5.77]:
			D.disc(scenery,Vector3(x,height,-40.46),.148,.051,"brass")
		D.box(scenery,Vector3(x,.22,-40.54),Vector3(.57,.46,.39),"iron")
	props.chair(Vector3(-38.,0,-36.7),.61,true)
	props.scatter(Vector3(-38.3,0,-36.4),11)
	D.rod(scenery,Vector3(-39.4,.15,-37.6),Vector3(-39,.57,-39.2),.044,"steel")
	D.disc(scenery,Vector3(-39.4,.19,-37.6),.24,.11,"brass",Vector3(.24,0,.95))
	D.ball(scenery,Vector3(-39.56,.29,-37.57),Vector3(.135,.145,.145),"bulb")
	D.lamp(scenery,Vector3(-39.64,.52,-37.47),"ffd08c",1.7,5.5,true)
	D.lamp(scenery,Vector3(0,4,-49),COOL,4.,14.)

func tube(x: float,z: float,length: float,side:=false) -> void:
	var turn := PI/2 if side else 0.
	var n := D.pivot(scenery,Vector3(x,0,z),turn)
	var w := 5. if side else 6.
	for i in ceili(length/5.)+1:
		var t := length*(float(i)/ceili(length/5.)-.5)
		vault(x+t if side else x,z if side else z+t,2.82,w-.29,turn)
		if i%2==0:
			D.lamp(n,Vector3(w-.87,2.63,t),COOL,3.81,10.)
			D.lamp(n,Vector3(1.-w,2.63,t),WARM,3.66,11.)
	for j in [-1,1]:
		for y in [.18,.43,.98,2.76]:
			D.box(n,Vector3(j*(w-.24),y,0),Vector3(.21,.072,length),"brass" if y>.8 else "iron")
		D.box(n,Vector3(2.4*j,.035,0),Vector3(.072,.033,length),"bulb")
		D.box(n,Vector3(j*1.9,.026,0),Vector3(.1,.021,length),"trim")
		D.rod(n,Vector3(j*2.7,w+1.6,-length*.5),Vector3(j*2.7,w+1.6,length*.5),.11,"patina")
	if side:
		for q in [-5.,5.]: block(Vector3(x,2.,z+q),Vector3(length,4.,.23),"")
	else:
		var a := x-signf(x)*6.
		partition(-103,-60,x+signf(x)*6.,true,[[-95,5,""],[-70,5,""]],"patina")
		for seg in [[-94.5,17.],[-68.,16.]]: block(Vector3(a,2,seg[0]),Vector3(.21,4.,seg[1]),"")
		strip(x,z,3.6,length)
		particles(n,Vector3(2,0,0),11.)

func transit() -> void:
	section(Vector3(0,0,-81),[7,8,9])
	tube(-24,-81.5,43.)
	tube(24,-81.5,43.)
	tube(0,-81,36.,true)
	for s in [-1,1]:
		settee(Vector3(4*s,0,-84),0)
		props.marquee(Vector3(24*s,4.3,-86),0,"WEST  •  07" if s<0 else "EAST  •  06",7.,"neon")
		props.scatter(Vector3(22*s,0,-75),12)
		glow(Vector3(24*s,3,-101),WARM,3.,9.,s>0)
	D.lamp(scenery,Vector3(0,3,-80),WARM,3.8,10.)
	wet(24,-94,11.,16.,.2)

func factory() -> void:
	section(Vector3(-23,0,-121),[10])
	partition(-54,4,-103,false,[[-44,6,"BRIGHTON"],[-24,9,"PUMP WORKS"]],"brick")
	if post: partition(-139,-103,-54,true,[[-109,5,"PRECINCT  4"]],"brick")
	else: window(Vector3(-54,0,-121),PI/2,36.,10.)
	partition(-139,-103,4,true,[[-131,7,"VAULTS"],[-112,7,"OFFICES"]],"brick")
	partition(-54,4,-139,false,[[-45,6,"REFUGE"],[-14,8,"OLD QUAY"]],"ruin")
	partition(-54,-11,-123,false,[[-44,5,"SHIFT LOG"],[-20,7,"BOILER  3"]],"patina",0.,5.8)
	for i in range(5):
		var x := -49+i*11.
		for z in [-114,-134]:
			var a := Vector3(x,0,z)
			block(a+Vector3.UP*2.3,Vector3(4.,4.6,4.),"")
			D.disc(scenery,a+Vector3.UP*2.5,2.,5.,"patina")
			D.ball(scenery,a+Vector3.UP*5.,Vector3(4.,2.,4.),"iron")
			D.disc(scenery,a+Vector3.UP*7.,.64,6.,"patina")
			for y in [1.,2.,4.,4.71]:
				D.disc(scenery,a+Vector3.UP*y,2.074,.12,"brass")
			for j in 6:
				D.disc(scenery,a+Vector3(1.33-j*.5,2.,1.98),.096,3.4,"steel")
			glow(a+Vector3(3.1,3.8,3.4),WARM,4.68,12.,i==2)
		for j in range(3): D.rod(scenery,Vector3(x+j*.6,7.7,-139),Vector3(x+j*.6,7.7,-103),.24,"patina")
	wet(-23,-115,53,19,.13)
	for x in [-34,-13]:
		poster(Vector3(x,3.14,-122.58),0,2.82,6)
		D.lamp(scenery,Vector3(x,3.33,-120.3),WARM,3.44,6.3)
	for x in [-42,-19,-5]:
		props.scatter(Vector3(x,0,-128),8)
		glow(Vector3(x,4.7,-127),COOL,3.,12.)
	leak(Vector3(-29,0,-117))
	section(Vector3(29,0,-120),[11])
	partition(4,54,-103,false,[[24,9,"MUTUAL CREDIT"],[44,6,"BELL"]],"onyx")
	partition(4,54,-139,false,[[13,6,"PORT AUTHORITY"],[44,6,"BROADCAST"]],"wood")
	window(Vector3(54,0,-121),-PI/2,36.,10.)
	block(Vector3(26,3.81,-129),Vector3(44,.38,20),"parquet")
	stair(20,-109,-1.,6.)
	stair(40,-109,-1.,6.)
	for pair in [[4,17],[23,37],[43,48]]:
		guard(Vector3(pair[0],4,-119),Vector3(pair[1],4,-119))
	guard(Vector3(48,4,-119),Vector3(48,4,-139))
	partition(-139,-119,31,true,[[-130,5,"DIRECTOR"]],"paper",4.)
	desk(Vector3(20,4,-126.7),6.,"wood")
	settee(Vector3(20,4,-134),0)
	poster(Vector3(20,6.67,-138.68),0,2.85,0)
	for i in range(5):
		var x := 9+i*9.
		props.shelves(Vector3(x,0,-138.3),0,6.8)
		props.shelves(Vector3(x,4,-137.84),0,6.8)
		glow(Vector3(x,2.58,-132),WARM,2.74,9.)
		glow(Vector3(x,2.6,-122),COOL,1.87,8.)
		glow(Vector3(x,7.42,-128),WARM,3.9,13.)
		glow(Vector3(x,4.25,-109),WARM,4.86,12.)
	desk(Vector3(40,0,-131.6),7.2,"iron")
	strip(20,-129,5.21,19.,4.)
	chandelier(Vector3(30,10,-112),1.61)
	for x in [13.,44.]:
		props.palm(Vector3(x,0,-109),1.47)
		props.baggage(Vector3(x-1.6,0,-107),.29)
		props.sconce(Vector3(x-3.1,0,-128.))
		props.palm(Vector3(x,4,-125),1.21)
	for x in [10.,30.,39.]:
		props.chair(Vector3(x,4,-131.),1.99,x<11.)
	props.relief(Vector3(30.,4.47,-138.51),0.,8.21)
	props.scatter(Vector3(36,0,-129),24)
	vendor(Vector3(10,0,-105))

func quay() -> void:
	section(Vector3(-25,0,-155),[12])
	partition(-172,-139,4,true,[[-158,6,"ON AIR"],[-145,4,""]],"brick")
	partition(-172,-139,-31,true,[[-159,7,"BERTH  9"],[-146,4,"MAINTENANCE"]],"ruin")
	partition(-54,-31,-152,false,[[-44,6,"PONTOON"]],"patina")
	if post: partition(-172,-139,-54,true,[[-164,5,"COURIER"],[-145,5,"NEWSROOM"]],"patina")
	else: window(Vector3(-54,0,-155.5),PI/2,33.,10.)
	window(Vector3(-25,0,-172),0,58.,10.)
	shell.add_child(escape)
	escape.position = Vector3(-31,0,-146)
	D.collider(escape,Vector3.UP*2,Vector3(.54,4.,4.))
	D.box(escape,Vector3.UP*2,Vector3(.54,4.,4.),"patina")
	D.sign_text(escape,Vector3(-.29,1.6,0),"13",.33,"bulb",-PI/2)
	feature(Vector3(-31.47,1.4,-146),"cache","Скрытый проход")
	feature(Vector3(-30.47,1.4,-146),"cache","Скрытый проход")
	for j in 5:
		var x := -48+j*11
		glow(Vector3(x,4.6,-148),"97cfb1",3.42,11.,j==1)
		glow(Vector3(x,3.45,-162),WARM,4.59,14.)
		for i in 3:
			var at := Vector3(x+i*1.62,.68,-155.)
			block(at,Vector3(1.57,1.36,1.52),"wood")
			for h in [-.48,.46]: D.box(scenery,at+Vector3.UP*h,Vector3(1.62,.08,1.58),"steel")
	for x in [-28,-23,-18,-13,-8]:
		D.disc(scenery,Vector3(x,6.75,-160),.19,22.,"patina",Vector3(PI/2,0,0))
		for z in [-167,-158,-153]:
			D.disc(scenery,Vector3(x,6.75,z),.24,.15,"steel",Vector3(PI/2,0,0))
	for x in [-29.7,-26.4,-21.6]:
		D.box(scenery,Vector3(x,.64,-153.),Vector3(2.1,.27,.99),"wood",Vector3(.36,x,.21))
	leak(Vector3(-19,0,-157))
	leak(Vector3(-46,0,-164))
	wet(-25,-156,57,31,.38)
	add_child(transport)
	transport.position = Vector3(-31,0,-182)
	D.ball(transport,Vector3.ZERO,Vector3(27.,6.,6.),"iron")
	for j in 14:
		D.disc(transport,Vector3(-9.+j*1.3,.28,2.88),.36,.21,"bulb",Vector3(PI/2,0,0))
		D.disc(transport,Vector3(-9.+j*1.3,.28,2.76),.47,.19,"brass",Vector3(PI/2,0,0))
	D.box(transport,Vector3(2,2.3,0),Vector3(5,3.51,3.79),"patina")
	D.rod(transport,Vector3(3,3,0),Vector3(3,6,0),.24,"steel")
	D.ball(transport,Vector3(3,6,0),Vector3.ONE*.52,"alarm")
	D.lamp(transport,Vector3(2,5,5),COOL,12.,22.)
	D.batch(transport)
	section(Vector3(30,0,-155),[13])
	window(Vector3(29,0,-172),0,50.,10.)
	window(Vector3(54,0,-155.5),-PI/2,33.,10.)
	partition(4,54,-151,false,[[17,6,"STUDIO A"],[32,8,"RADIO"],[46,4,"LIBRARY"]],"paper",0.,6.)
	for x in [11,23,39,50]:
		for z in [-145,-160]:
			glow(Vector3(x,4,z),WARM,4.26,12.)
			if z==-160: column(scenery,Vector3(x,0,z),10.,2.)
		settee(Vector3(x,0,-167),PI)
	for x in [12,47]:
		desk(Vector3(x,0,-156),7.,"wood")
		props.shelves(Vector3(x,0,-152.),0,6.2)
		props.scatter(Vector3(x,0,-159),19)
	for j in 6:
		D.rod(scenery,Vector3(30,9.8,-160),Vector3(16+j*5.7,9.,-171),.038,"steel")
	chandelier(Vector3(31,10,-158),1.74)
	strip(31,-161,8.,20.)
	props.baggage(Vector3(26.,0,-158.77),-.217)
	for x in [24.7,36.75]:
		props.sconce(Vector3(x,0,-163.))
		props.chair(Vector3(x,0,-165.83),.2,x<30.)
		props.palm(Vector3(x,0,-169.),1.28)
	for x in [14.,43.]:
		poster(Vector3(x,3.07,-150.63),0.,2.74,5 if x<20 else 7)
		props.relief(Vector3(x,6.1,-151.3),PI,7.56)
	props.marquee(Vector3(32,5.,-151.62),PI,"A T L A N T I C     R A D I O",12.,"alarm")
	glow(Vector3(31,3,-165),WARM,3.72,9.)
	vendor(Vector3(8,0,-141))

# Register after the loose items so existing save and replication indices stay stable.
const STATIONS := [Vector3(-34,0,-39.62),Vector3(-19,0,-170.53)]
const HOTEL_VITA:=Vector3(10.65,4,36.73)
const VITA_EXIT:=Vector3(0,.1,2.74)

static func station_point(id: int) -> Vector3:
	return HOTEL_VITA if id==STATIONS.size() else STATIONS[id]

static func return_point(checkpoint: Vector3,slot: int) -> Vector3:
	var at:=HOTEL_VITA+VITA_EXIT if checkpoint.is_equal_approx(FloorPlan.START) else checkpoint
	return at+Session.OFFSET[slot]

func resuscitator(index: int) -> void:
	var p:=station_point(index)
	block(p+Vector3.UP*1.52,Vector3(1.86,3.04,1.86),"")
	feature(p+Vector3(0,1.49,1.),"station","Вита-камера",index)
	if sim: return
	var n := D.pivot(post if index==STATIONS.size() else scenery,p)
	# Ribbed bronze pressure seals, porcelain insulators and a luminous drain.
	for pair: Array in [[.09,1.21,.17,"iron"],[.205,1.13,.09,"steel"],[.29,1.08,.12,"brass"],
			[.39,1.02,.10,"iron"],[.43,.93,.12,"gilt"],[.49,.77,.024,"neon"],
			[.51,.24,.051,"patina"],[.54,.18,.04,"ink"],[2.97,.94,.18,"brass"],
			[3.09,1.07,.15,"patina"],[3.17,1.1,.048,"gilt"],[3.24,.96,.08,"iron"],[3.31,.84,.09,"steel"]]:
		D.disc(n,Vector3.UP*pair[0],pair[1],pair[2],pair[3])
	for j in 28:
		var dir := Vector3.BACK.rotated(Vector3.UP,j*TAU/28.)
		D.rod(n,Vector3.UP*.503+dir*.26,Vector3.UP*.503+dir*.81,.009,"iron")
		D.disc(n,Vector3.UP*.261+dir*1.075,.033,.036,"steel")
	for side: int in [-1,1]:
		var lead := Vector3(.84*side,0,.33)
		D.disc(n,lead+Vector3.UP*1.66,.132,2.77,"gilt")
		D.disc(n,lead+Vector3.UP*.75,.162,.71,"iron")
		D.disc(n,lead+Vector3.UP*.83+Vector3.BACK*.13,.12,.08,"brass",Vector3(PI/2,0,0))
		D.disc(n,lead+Vector3.UP*.83+Vector3.BACK*.18,.086,.04,"neon",Vector3(PI/2,0,0))
		D.disc(n,Vector3(side*.55,1.71,-.58),.054,2.46,"bulb")
		D.disc(n,Vector3(side*.44,2.78,-.32),.077,1.73,"steel")
		var last := Vector3(0,1.14,.91)
		for j in 16:
			var a := side*1.86*(j+1)/16.
			var end := Vector3(sin(a)*.91,1.14+.59*absf(a),cos(a)*.91)
			D.rod(n,last,end,.066,"gilt")
			last = end
		for i in 6:
			D.disc(n,lead+Vector3.UP*(2.44+i*.07),.16,.025,"steel")
	D.disc(n,Vector3(0,.78,.91),.067,.81,"brass")
	D.disc(n,Vector3(0,2.03,.91),.012,1.78,"steel")
	D.sign_text(n,Vector3(0,3.57,.79),"VITA  •  RESPIRATORY",.17,"bulb")
	for j in 3:
		var pipe_height:=6.53-p.y
		D.disc(n,Vector3((j-1)*.49,3.245+pipe_height*.5,-.08),.14,pipe_height,"patina")
	if index==STATIONS.size(): D.batch(n)
	D.lamp(n,Vector3(0,.77,.22),"40ffd7",1.14,3.84)
	D.lamp(n,Vector3(.34,2.57,.09),"ffe59f",1.4,3.7)
	D.lamp(n,Vector3(-.84,1.04,1.26),"74dfbd",1.05,4.)
	var hull := CylinderMesh.new()
	hull.top_radius = .879
	hull.bottom_radius = .879
	hull.height = 2.45
	hull.radial_segments = 56
	var lens := ShaderMaterial.new()
	lens.shader = preload("res://world/glass.gdshader")
	lens.set_shader_parameter("wear",preload("res://assets/art/metal.png"))
	hull.material = lens
	var pane := MeshInstance3D.new()
	pane.mesh = hull
	pane.visibility_range_end = 42.
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	pane.position = p+Vector3.UP*1.703

func register_station(p: Resident,id: int) -> void:
	var spawn:=station_point(id)+VITA_EXIT
	var game: Session = get_parent()
	if game.story.checkpoint.is_equal_approx(spawn):
		game.notify(p.uid,"Смена уже зарегистрирована")
		return
	game.story.checkpoint = spawn
	game.notify(0,"Точка возвращения отряда обновлена")
	game.fx("pressure",spawn)

var pools: Array[AABB] = []
func wet(x: float,z: float,w: float,d: float,h: float) -> void:
	# One footprint for the water surface, movement and electrical splash.
	pools.append(AABB(Vector3(x-w*.5,-.35,z-d*.5),Vector3(w,h+.53,d)))
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,d)
	plane.material = water
	surface.mesh = plane
	surface.position = Vector3(x,h,z)
	scenery.add_child(surface)

func underwater(p: Vector3) -> bool:
	return pool_id(p)>=0

func pool_id(p: Vector3) -> int:
	if p.y>.56: return -1
	if post and get_parent().watch.site.flood and Defence.FLOOD_ZONE.has_point(p): return pools.size()
	for i in pools.size():
		if pools[i].has_point(p): return i
	return -1

func leak(p: Vector3) -> void:
	if sim: return
	var drop := CPUParticles3D.new()
	scenery.add_child(drop)
	drop.position = p+Vector3.UP*7.7
	drop.amount = 140
	drop.gravity = Vector3(0,-14,0)
	drop.direction = Vector3.DOWN
	drop.spread = 11
	drop.initial_velocity_min = 4.
	drop.initial_velocity_max = 6.
	drop.lifetime = .81
	drop.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drop.emission_sphere_radius = .14
	var streak := BoxMesh.new()
	streak.size = Vector3(.012,.29,.012)
	streak.material = D.material("steel")
	drop.mesh = streak
	D.disc(scenery,p+Vector3.UP*8.83,.21,2.38,"patina")
	D.lamp(scenery,p+Vector3.UP*3.1,COOL,1.14,4.)
	speakers.append(p)

func dressing() -> void:
	section(Vector3(0,0,-58),[])
	# Medicine cabinets and supplies are spread across all districts.
	dressing_layer=scenery
	# Distributed caches remain unique even after the 64th world interaction.
	for i in CACHE.size():
		var pair: Array = CACHE[i]
		var y := 4. if i in [0,1,2,32,33] else 0.
		props.case_at(Vector3(pair[0],y,pair[1]),(i*5+i/6)%6)
	for i in FILES.size():
		var p: Vector3 = FILES[i]
		var n := D.pivot(scenery,p)
		D.box(n,Vector3.UP*.43,Vector3(1.11,.86,.81),"wood")
		D.box(n,Vector3.UP*.94,Vector3(.68,.16,.41),"iron")
		for x in [-.16,.16]:
			D.disc(n,Vector3(x,1.05,0),.141,.053,"gilt")
			D.disc(n,Vector3(x,1.083,0),.04,.046,"ink")
		D.sign_text(n,Vector3(0,.71,.421),"REEL  %02d"%(i+1),.124,"neon")
		D.lamp(n,Vector3.UP*1.52,COOL,1.58,3.8)
		feature(p+Vector3.UP,"tape","Звуковая запись",i)
	for at in [Vector3(-7,0,9),Vector3(-22,0,-18),Vector3(26,0,15),Vector3(-27,0,-50),Vector3(21,0,-46),
			Vector3(13,0,-113),Vector3(-47,0,-132),Vector3(16,0,-164),Vector3(31,0,-146)]:
		for j in 17:
			var size := rng.randf_range(.04,.31)
			D.box(scenery,at+Vector3(rng.randfn(0,1.14),.064,rng.randfn(0,.73)),Vector3(size,.073,size*1.43),"ruin" if j%2 else "patina",Vector3(.15,j*.63,.21))
		props.chair(at,1.41,true)
	for j in 19:
		var x := 10.3*sin(j*3.22)
		var z := -31.4-j*5.7
		var place := Vector3(x,0,z)
		if z < -60. and z> -103.: continue
		if z > -60. and (z < -54. or z > -44.): continue
		props.scatter(place,7)
	feature(Vector3(46,1.12,35),"help","Мэй и Лоцман")

const FILES := [Vector3(-48,0,41),Vector3(35,0,34),Vector3(-49,0,-57),Vector3(46,0,-38),
	Vector3(-6,0,-116),Vector3(43,4,-127),Vector3(-49,0,-144),Vector3(8,0,-169)]
const CACHE := [[7,41],[-19,34],[21,37],[-20,39],[15,31],[-9,42],[-51,23],[-28,42],[-45,7],[-34,28],
	[29,11],[39,42],[48,27],[31,34],[-50,-8],[-32,-11],[13,-20],[38,-14],[-8,-1],[49,-2],[-49,-47],
	[-20,-51],[-39,-38],[-34,-57],[47,-56],[14,-36],[31,-54],[27,-78],[-28,-92],[-28,-62],[-47,-126],
	[-14,-120],[9,-134],[34,-123],[37,-116],[15,-132],[49,-123],[-5,-147],[-49,-167],[-26,-143],
	[6,-154],[23,-146],[48,-163],[34,-168]]

func actors() -> void:
	for i in Chapter.TARGETS.size():
		if ScriptBook.KINDS[i] in ["walk","fight","boss","escort"]: continue
		var place: Vector3 = Chapter.TARGETS[i]
		if i in [19,34]:
			feature(place+Vector3.UP*1.49,"story",ScriptBook.TITLES[i],i)
			continue
		if i in [10,29]:
			for j in 3: point(i+j*100,place+Vector3.RIGHT*(j-1)*4.)
		else:
			point(i,place)
			if i in Chapter.PAIR: point(i+100,Chapter.PAIR[i])
	point(122,Chapter.BYPASS)
	if not sim:
		for id in [0,4]:
			var guide := Rig.new()
			add_child(guide)
			guide.build(id,false,true)
			guide.visible = false
			escorts[id] = guide
		for n in sections:
			if n.get_meta("centre").z> -103.: continue
			for lamp: Light3D in n.find_children("*","Light3D",true,false):
				if lamp.position.y>3.9: blackout.append(lamp)
	cart=Node3D.new()
	add_child(cart)
	for x in [-.54,.54]:
		for z in [-.42,.42]:
			D.disc(cart,Vector3(x,.24,z),.24,.105,"iron",Vector3(0,0,PI/2))
	D.box(cart,Vector3.UP*.53,Vector3(1.25,.25,1.02),"wood")
	for x in [-.34,0.,.34]:
		D.disc(cart,Vector3(x,1.11,0),.16,.94,"steel")
		D.disc(cart,Vector3(x,1.63,0),.081,.16,"brass")
	D.sign_text(cart,Vector3(0,.56,.52),"DARKROOM",.14,"neon")
	D.batch(cart)

func point(i: int,pos: Vector3) -> void:
	var n := D.pivot(self,pos)
	var id := i%100
	var is_person := Chapter.PEOPLE.has(id)
	var y := 1.49 if is_person else 1.19
	var name_tag: String = ScriptBook.TITLES[id]
	if id==10: name_tag = Chapter.REELS[i/100]
	if id==29: name_tag = Chapter.WIRES[i/100]
	if i==122: name_tag = "Тёплый обвод"
	feature(pos+Vector3.UP*y,"story",name_tag,i)
	if is_person:
		var rig := Rig.new()
		n.add_child(rig)
		rig.build(Chapter.PEOPLE[id],false,true)
		n.rotation.y = PI
		residents[i] = rig
		D.lamp(n,Vector3(1,2.1,-1.2),WARM,1.61,4.2)
	elif id==53:
		D.disc(n,Vector3.UP*.081,.45,.16,"iron")
		D.disc(n,Vector3.UP*.83,.036,1.6,"steel")
		D.ball(n,Vector3.UP*1.69,Vector3(.24,.38,.21),"steel")
		for j in 7: D.disc(n,Vector3.UP*(1.59+j*.033),.123,.013,"iron")
		D.sign_text(n,Vector3.UP*1.32,"ON AIR",.14,"alarm")
	else:
		D.box(n,Vector3.UP*.52,Vector3(1.52,1.04,.89),"wood")
		D.box(n,Vector3.UP*1.05,Vector3(1.63,.081,.95),"gilt")
		if ScriptBook.KINDS[id]=="phone" or i==122:
			D.box(n,Vector3.UP*1.24,Vector3(.61,.32,.418),"iron")
			D.disc(n,Vector3(0,1.427,0),.137,.05,"brass")
			D.rod(n,Vector3(-.25,1.49,-.13),Vector3(.25,1.49,-.13),.067,"leather")
		elif ScriptBook.KINDS[id] in ["vial","thaw"]:
			for x in [-.33,.33]:
				D.disc(n,Vector3(x,1.43,0),.14,.69,"steel")
				D.disc(n,Vector3(x,1.85,0),.068,.17,"brass")
				D.disc(n,Vector3(x,1.48,0),.149,.122,"neon")
		elif id in [10,29]:
			var lamp := D.ball(n,Vector3(0,1.36,0),Vector3.ONE*.15,"bulb")
			if id==10: booth_lamps.append(lamp)
			else: signal_lights.append(lamp)
			for side in [-1,1]:
				D.disc(n,Vector3(.38*side,1.23,0),.24,.183,"iron")
				D.disc(n,Vector3(.38*side,1.34,0),.23,.022,"brass")
				D.disc(n,Vector3(.38*side,1.36,0),.064,.093,"ink")
			D.sign_text(n,Vector3(0,.82,.46),["BELL","STEPS","WHISTLE"][i/100] if id==10 else ["A","B","C"][i/100],.13)
		else:
			D.box(n,Vector3.UP*1.127,Vector3(.74,.067,.66),"leather",Vector3(0,.32,0))
			for j in range(7):
				D.box(n,Vector3(.025*j,1.17+.007*j,0),Vector3(.4,.006,.56),"white",Vector3(0,j*.044,0))
		D.lamp(n,Vector3.UP*1.94,WARM,1.8,4.1)
		if id not in [10,29]: D.batch(n)
	beacons.append([i,n])

var last_event := -1
func update_location(story: Chapter) -> void:
	stage = story.stage
	if not sim: train.move(story.alive_time)
	if opened[0]!=(escape.position.y>1.):
		escape.position.y = 4.3 if opened[0] else 0.
	if post:
		post.sync(self,get_parent().watch)
		return
	if cart.position!=story.cart_position(): cart.position = story.cart_position()
	if story.departure>0.: transport.position.x = -31.-maxf(0.,story.alive_time-story.departure)*2.
	if sim: return
	var live := stage
	if story.talk>0 and story.dialogue>=0: live = mini(stage,story.dialogue)
	var event := stage | (live<<6) | (story.puzzle<<12)
	for v: int in story.jobs: event = (event<<2) | v
	event = (event<<16) | story.errands
	if event==last_event: return
	last_event = event
	for j in calls.size(): calls[j].visible = Chapter.LOCAL_CASES.pending(story,j)
	for j in lenses.size(): lenses[j].visible = story.pending(j)
	ice.visible = story.jobs[2]<2
	frozen_frame.visible = stage<=22
	for j in booth_lamps.size():
		booth_lamps[j].material_override = D.material("neon" if stage>10 or Chapter.ORDER.find(j)<story.puzzle else "bulb")
	for j in signal_lights.size():
		signal_lights[j].material_override = D.material("neon" if j==1 and stage>29 else "alarm")
	var power := 0 if stage<39 else (1 if stage<=40 else 2)
	if power!=previous_grid:
		previous_grid = power
		for lamp in blackout:
			lamp.visible = power!=1
			if power==2: lamp.light_color = Color("c47557")
	screen_film.set_shader_parameter("running",stage>10)
	for pair: Array in beacons:
		var i: int = pair[0]
		var n: Node3D = pair[1]
		if Chapter.PEOPLE.has(i):
			match i:
				0: n.visible = live<14
				1: n.visible = live<32
				3: n.visible = live<7
				9: n.visible = live>=7 and live<=9
				16: n.visible = live>=10 and live<=21
				20: n.visible = live>=19 and live<26
				23: n.visible = live>=21 and live<=35
				30: n.visible = live>=22 and live<43
				43: n.visible = live>=36 and live<49
				47: n.visible = live>=42 and live<=49
				48: n.visible = live>=43 and live<49
				51: n.visible = live>=49
				52: n.visible = live>=49
		elif i==17: n.visible = stage<=19

var footsteps := 0.
func _physics_process(dt: float) -> void:
	if sim: return
	clock += dt
	var camera := get_viewport().get_camera_3d()
	if not camera: return
	var observer := camera.global_position
	for n in sections:
		var centre: Vector3 = n.get_meta("centre")
		var inside := n==dressing_layer or observer.distance_squared_to(centre)<5929.
		if n.visible!=inside: n.visible = inside
	for i in taken:
		if not i is int or i<0 or i>=things.size(): continue
		var item := things[i]
		if item.has("hinge"):
			var lid: Node3D = item.hinge
			lid.rotation.x = move_toward(lid.rotation.x,-1.83,dt*4.6)
	var story: Chapter = get_parent().story
	line9.render(self,observer,story.alive_time)
	if not post: move_companion(4,Chapter.PATIENT_ROUTE,story.swimmer,stage==26,dt)
	if not post: move_companion(0,Chapter.NINA_ROUTE,story.team_route,stage==49,dt)
	for id: int in contacts:
		var unit: Rig = contacts[id]
		var to := observer-unit.position
		unit.visible = to.length_squared()<2116.
		if not unit.visible: continue
		unit.speaking = story.dispatch==12+id and story.dispatch_timer>0 and story.talk<=0
		if to.length_squared()<49.: unit.rotation.y = lerp_angle(unit.rotation.y,atan2(-to.x,-to.z),minf(dt*4.,1.))
		unit.pose(dt,0.,false,false,-1)
	for id: int in residents:
		var rig: Rig = residents[id]
		var n: Node3D = rig.get_parent()
		var delta := observer-n.global_position
		rig.visible = delta.length_squared()<2116.
		if not n.visible or not rig.visible: continue
		if delta.length_squared()<49.:
			n.rotation.y = lerp_angle(n.rotation.y,atan2(-delta.x,-delta.z),minf(dt*4.,1.))
		rig.speaking = story.talk>0 and story.current()[0]==Chapter.PEOPLE[id]
		rig.pose(dt,0.,false,false,-1)
	if not post and observer.distance_squared_to(may.position)<46.*46.: may.idle(dt,story.rescued)
	for i in lamps.size():
		if observer.distance_squared_to(lamps[i].global_position)>38.*38.: continue
		var t := fmod(clock+i*1.954,8.2)
		lamps[i].light_energy = .12 if t<.26 and sin(t*58.)>.0 else 2.8+.146*sin(clock+i)
	footsteps -= dt
	if footsteps<=0:
		footsteps = 6.8+randf()*3.7
		for id in [0,3,6,9]:
			if story.pending(id) and observer.distance_to(Chapter.DUTIES[id])<13.:
				Audio.play("radio",Chapter.DUTIES[id]+Vector3.UP)
		for pos: Vector3 in speakers:
			if observer.distance_to(pos)<22.: Audio.play("breach",pos+Vector3.UP)
		if stage==4: Audio.play("wheels",cart.position)
		for p in [Vector3(-43,2,-118),Vector3(24,2,-72),Vector3(-24,2,-81),Vector3(-40,2,12)]:
			if observer.distance_to(p)<24.: Audio.play("pressure",p)

# The amber lens is visible on the active step, even if a different player
# took the call. Completed stations go dark for everyone.
var lenses: Array[Node3D] = []
var ice: Node3D
func call_boxes() -> void:
	for i in Chapter.DUTIES.size():
		var p: Vector3 = Chapter.DUTIES[i]
		var yaw: float = [PI,0.,PI,0.,PI/2,0.,PI/2,-PI/2,PI,PI,-PI/2,0.][i]
		var n := D.pivot(scenery,p,yaw)
		feature(p+Vector3.UP*1.29,"duty",ScriptBook.OBJECTS[i],i)
		var lens := D.pivot(self,p+Vector3.UP*1.83)
		lenses.append(lens)
		D.ball(lens,Vector3.ZERO,Vector3.ONE*.15,"bulb")
		D.lamp(lens,Vector3.UP*.15,WARM,1.3,3.8)
		D.contact(n,Vector3.ZERO,Vector2(1.63,1.54))
		block(p+Vector3.UP*.46,Vector3(.68,.92,.68),"")
		D.box(n,Vector3.UP*.48,Vector3(.72,.96,.71),"wood")
		for y in [.08,.95]: D.box(n,Vector3.UP*y,Vector3(.82,.08,.78),"brass")
		D.box(n,Vector3(0,.63,.36),Vector3(.67,.27,.028),"ink")
		D.sign_text(n,Vector3(0,.63,.382),["CALL","SILK","18","CALL","DC 24V","METER","CALL","RECORD","PLAY","CALL","FILM","PRINTS"][i],.091,"neon")
		D.disc(n,Vector3.UP*1.37,.029,.84,"brass")
		D.disc(n,Vector3.UP*1.75,.081,.064,"iron")
		if i%3==0:
			D.box(n,Vector3.UP*1.28,Vector3(.38,.57,.33),"iron")
			for j in 10:
				var a := j*TAU/10.
				D.disc(n,Vector3(.134*sin(a),1.26+.134*cos(a),.18),.026,.028,"ivory",Vector3(PI/2,0,0))
			D.rod(n,Vector3(-.25,1.65,.016),Vector3(.25,1.65,.016),.058,"leather")
			for x in [-.25,.25]: D.disc(n,Vector3(x,1.57,.016),.086,.16,"ink")
			for j in 16: D.disc(n,Vector3(.254,1.47-j*.028,.02),.037,.018,"iron")
		elif i in [4,5]:
			D.box(n,Vector3.UP*1.26,Vector3(.57,.53,.42),"sea")
			for j in 2:
				D.disc(n,Vector3(0,1.26,.224+.02*j),.212-.022*j,.027,"brass" if j==0 else "white",Vector3(PI/2,0,0))
			D.rod(n,Vector3(0,1.22,.265),Vector3(.087,1.39,.265),.019,"rose")
		elif i in [7,8,10]:
			for j in 4:
				D.disc(n,Vector3.UP*(1.017+.048*j),.306,.047,"iron" if j%2 else "steel")
			D.disc(n,Vector3.UP*1.194,.296,.019,"ink")
			D.disc(n,Vector3.UP*1.205,.105,.017,"red")
			if i==7:
				ice = D.pivot(self,p)
				for k in 6:
					D.box(ice,Vector3(.22*sin(k),1.22,.22*cos(k)),Vector3(.32,.44+.13*sin(k),.28),"86b4bd",Vector3(.24,k,.21))
				D.batch(ice)
		else:
			D.box(n,Vector3.UP*1.26,Vector3(.61,.49,.5),"hide" if i==1 else "wine")
			D.box(n,Vector3.UP*1.442,Vector3(.63,.026,.53),"brass")
			D.disc(n,Vector3(0,1.302,.269),.073,.022,"gold",Vector3(PI/2,0,0))
			D.box(n,Vector3(0,1.289,.286),Vector3(.029,.086,.01),"ink")

# Four public buildings with entrances on opposite streets. The city shell and
# the journal both use the same rectangles, including the through passages.
var screen_film: ShaderMaterial
var booth_lamps: Array[Node3D] = []
var signal_lights: Array[Node3D] = []
var escorts := {}
var frozen_frame: Node3D
var blackout: Array[Light3D] = []
var previous_grid := -1

func extensions() -> void:
	for i in [14,15]:
		var sign_x := -1 if i==14 else 1
		var x := 68*sign_x
		section(Vector3(x,0,9),[i])
		partition(x-14,x+14,44,false,[[-78,4.2,"WEST GARDEN"]] if post and i==14 else [],"paper")
		partition(x-14,x+14,-24,false,[],"brick")
		window(Vector3(82*sign_x,0,10),-sign_x*PI/2,68,10)
		for z in [-17,-4,12,25,38]:
			for side in [-1,1]:
				glow(Vector3(x+side*7,4.6,z),WARM if i==14 or z>25 else COOL,4.3,12.)
				column(scenery,Vector3(x+side*10,0,z),10.,1.16)
	if not sim: screen_film = ShaderMaterial.new()
	# The Rex. Cutting room, aisles, old seats and a newsreel projected onto canvas.
	partition(54,82,28,false,[[59,5,"EXIT"],[76,5,"SPLICING"]],"wine")
	partition(54,82,-5,false,[[59,5,"EXIT"],[77,5,"BOX OFFICE"]],"wine")
	strip(68,11,4.6,32.)
	for s in [-1,1]:
		for z in range(6,24,3):
			var bench := Vector3(68+s*6.,0,z)
			block(bench+Vector3.UP*.43,Vector3(5.5,.85,.82),"")
			for seat in 5:
				var pos := bench+Vector3((seat-2)*1.12,0,0)
				D.box(scenery,pos+Vector3(0,.52,0),Vector3(.92,.24,.8),"wine")
				D.box(scenery,pos+Vector3(0,.88,.34),Vector3(.98,1.08,.23),"hide",Vector3(.16,0,0))
				D.box(scenery,pos+Vector3(.52,.73,0),Vector3(.11,.12,.87),"gilt")
				D.disc(scenery,pos+Vector3.UP*.216,.089,.42,"iron")
		for i in 12:
			D.disc(scenery,Vector3(68+s*(6.61+i*.38),4.3,-4.18),.33,8.5,"wine")
		poster(Vector3(68+5*s,3.,-23.7),0.,3.7,2 if s==-1 else 7)
	props.marquee(Vector3(68,9.21,-4.5),0,"R E X    •    N E W S R E E L",13.1,"bulb")
	D.box(scenery,Vector3(68,4.82,-4.49),Vector3(13.45,7.66,.25),"brass")
	D.box(scenery,Vector3(68,4.82,-4.3),Vector3(13.1,7.36,.1),"ink")
	if not sim:
		var frame := MeshInstance3D.new()
		var canvas := QuadMesh.new()
		canvas.size = Vector2(12.88,7.15)
		screen_film.shader = preload("res://world/reel.gdshader")
		screen_film.set_shader_parameter("ward",preload("res://assets/places/baths.png"))
		screen_film.set_shader_parameter("clinic",preload("res://assets/places/lab.png"))
		screen_film.set_shader_parameter("files",preload("res://assets/art/faces.png"))
		canvas.material = screen_film
		frame.mesh = canvas
		add_child(frame)
		frame.position = Vector3(68,4.82,-4.21)
		D.lamp(scenery,Vector3(68,3.,-.3),"ffe8c9",5.,13.)
	props.marquee(Vector3(68,4.4,28.32),0,"S O U N D   E D I T I N G",10.2,"alarm")
	props.baggage(Vector3(60,0,41),.17)
	props.scatter(Vector3(74,0,35),12)
	settee(Vector3(68,0,-21),0)
	vendor(Vector3(75,0,42))
	# Illuminated aisle ends, reliefs and spill from the projector.
	for side in [-1,1]:
		var inner: float = 68.+side*2.94
		for z in range(6,24,3):
			var sill := Vector3(inner,.64,z)
			D.box(scenery,sill,Vector3(.28,.62,.73),"wood")
			D.box(scenery,sill+Vector3.BACK*.372,Vector3(.176,.4,.036),"gilt")
			D.box(scenery,sill+Vector3.BACK*.397,Vector3(.064,.272,.017),"bulb")
		for i in 17:
			D.ball(scenery,Vector3(68+side*6.66,1.39+i*.421,-4.075),Vector3.ONE*.103,"bulb")
		for j in 3:
			var height := 1.53-.36*j
			var x_side: float = 68+side*(7.04+.48*j)
			D.box(scenery,Vector3(x_side,4.76,-3.62),Vector3(.29,4.14+height,.29),"brass")
			D.box(scenery,Vector3(x_side,4.76,-3.455),Vector3(.096,3.8+height,.056),"alarm")
		D.lamp(scenery,Vector3(68+side*7.7,2.81,-2.4),"e54935",4.8,8.)
		D.lamp(scenery,Vector3(inner,1.37,11.),WARM,2.2,5.24)
		for j in 4: D.box(scenery,Vector3(68+side*(8.5+j*.33),7.8,13),Vector3(.13,.135,29),"gilt")
	for z in [8,17,22]: props.scatter(Vector3(70,0,z),6)
	props.chair(Vector3(61,0,9),-.75,true)
	props.baggage(Vector3(75,0,4),-.32)
	poster(Vector3(54.32,3.2,19),PI*.5,2.8,5)
	poster(Vector3(54.32,3.2,10),PI*.5,2.8,0)
	# Sorting hall. Chutes at two heights, one for ordinary post and one for the clinic.
	section(Vector3(-68,0,10),[])
	partition(-82,-54,5,false,[[-76,5,"REGISTERED"],[-61,5,"LOCAL"]],"paper")
	partition(-82,-54,27,false,[[-73,7,"PARCELS"],[-61,4,""]],"stucco")
	props.marquee(Vector3(-68,6.32,5.34),0,"K I N G   S T .   P O S T",14.5,"bulb")
	for x in [-74,-68,-62]:
		for z in [-8,11,24,39]:
			var p := Vector3(x,0,z)
			desk(p,4.21,"wood")
			for row in 5:
				for k in 7:
					var v := p+Vector3((k-3)*.54,1.2+row*.34,0)
					D.box(scenery,v,Vector3(.53,.323,.6),"iron" if (k+row)%3 else "sea")
					D.box(scenery,v+Vector3(0,.01,.309),Vector3(.21,.041,.046),"gilt")
					if (k+row)%5==0: D.box(scenery,v+Vector3(0,-.076,.37),Vector3(.38,.057,.27),"ivory",Vector3(-.25,0,.03))
			var carrier := p+Vector3.LEFT*1.73 if x==-68 and z==11 else p
			D.rod(scenery,carrier+Vector3.UP*2.7,carrier+Vector3.UP*8.15,.137,"brass")
			if carrier!=p: D.rod(scenery,carrier+Vector3.UP*8.15,p+Vector3.UP*8.15,.137,"brass")
		D.rod(scenery,Vector3(x,8.12,-23),Vector3(x,8.12,43),.17,"iron")
	for z in [-11,21,34]: props.scatter(Vector3(-72,0,z),22)
	chandelier(Vector3(-68,10,17),1.6)
	strip(-68,16.,4.66,7.85)
	props.scatter(Vector3(-68,0,14.),25)
	props.chair(Vector3(-70,0,13),-.52,true)
	props.baggage(Vector3(-73,0,15),.62)
	props.palm(Vector3(-57,0,14),1.32)
	props.palm(Vector3(-79,0,8),1.23)
	props.relief(Vector3(-68,6.99,5.23),0,5.5)
	for x in [-74.,-68.,-62.]:
		D.lamp(scenery,Vector3(x,2.83,13.43),"ffb967",4.1,6.4)
		D.box(scenery,Vector3(x,2.93,11.03),Vector3(4.09,.11,.73),"brass")
		D.box(scenery,Vector3(x,2.86,11.33),Vector3(3.55,.09,.04),"bulb")
	D.box(scenery,Vector3(-68,1.06,11.57),Vector3(3.79,.075,.53),"wood")
	for k in 4:
		for j in (3+k):
			var v := Vector3(-69.15+k*.76+sin(j*1.41)*.034,1.123+.051*j,11.59)
			var bundle := D.pivot(scenery,v,.14*sin(j+k*3.))
			D.box(bundle,Vector3.ZERO,Vector3(.57,.051,.31),"ivory")
			D.box(bundle,Vector3(.12,0,0),Vector3(.046,.054,.32),"wine")
	props.shelves(Vector3(-67,0,-23),0,11.)
	vendor(Vector3(-58,0,42))
	# The pool now contains folding beds. A dry route stays open along each edge.
	section(Vector3(-42,0,-81),[16])
	window(Vector3(-54,0,-81.5),PI/2,43.,10.)
	props.marquee(Vector3(-42,6.4,-102.6),0,"B R I G H T O N   B A T H S",13.5,"neon")
	partition(-54,-30,-76,false,[[-50,5,""],[-36,6,"DEEP END"]],"tiles",0.,3.1)
	wet(-42,-88,15.,21.,.19)
	leak(Vector3(-45,0,-91))
	for z in [-65,-74,-83,-92,-99]:
		vault(-42,z,3.8,5.3,0.)
		glow(Vector3(-49,3.4,z),COOL,3.,11.,z==-83)
		glow(Vector3(-36,3.8,z),WARM,3.,11.)
	for x in [-45,-39]:
		for z in [-80,-85,-90]:
			var bed := Vector3(x,0,z)
			block(bed+Vector3.UP*.4,Vector3(1.63,.8,2.52),"iron")
			D.box(scenery,bed+Vector3.UP*.84,Vector3(1.63,.17,2.52),"ivory")
			D.ball(scenery,bed+Vector3(0,.93,-.9),Vector3(1.35,.27,.68),"cloth")
			D.box(scenery,bed+Vector3(0,.96,.53),Vector3(1.69,.13,1.53),"cloth")
			props.linen(bed+Vector3(-1.11,0,0),PI*.5,"cloth")
			for side in [-1,1]:
				for end in [-1,1]:
					D.disc(scenery,bed+Vector3(.8*side,.81,1.26*end),.037,.89,"steel")
					D.ball(scenery,bed+Vector3(.8*side,1.24,1.26*end),Vector3.ONE*.11,"brass")
				D.rod(scenery,bed+Vector3(-.8,1.21,1.26*side),bed+Vector3(.8,1.21,1.26*side),.034,"steel")
			var rail := bed+Vector3(.69,0,-1.)
			D.disc(scenery,rail+Vector3.UP*1.52,.021,1.83,"steel")
			D.rod(scenery,rail+Vector3.UP*2.43,rail+Vector3(-.34,2.43,0),.02,"steel")
			D.disc(scenery,rail+Vector3(-.24,2.21,0),.076,.37,"jade" if z==-85 else "wine")
			D.disc(scenery,rail+Vector3(-.24,2.11,0),.079,.088,"ivory")
	for z in [-83,-94]:
		glow(Vector3(-42.,4.27,z),COOL,5.74,9.)
		D.lamp(scenery,Vector3(-44.,2.55,z+1.6),"86c6c3",3.1,5.4)
	props.baggage(Vector3(-47,0,-96),-.46)
	props.chair(Vector3(-40,0,-82.5),-.7,true)
	props.marquee(Vector3(-42.,4.2,-102.62),0.,"V I S I T I N G     T U E S D A Y S",12.3,"alarm")
	for j in 17:
		for side in [-1,1]:
			D.ball(scenery,Vector3(-42+side*5.2,.23,-78-j),Vector3.ONE*.224,"ivory" if j%2 else "rose")
	frozen_frame = D.pivot(self,Chapter.TARGETS[22]+Vector3.UP*1.35)
	for j in 11:
		D.draw(frozen_frame,Vector3((j-5)*.117,.23,.26),Vector3(.15,.43+.38*absf(sin(j)),.151),"neon","cone",Vector3(PI,0,0))
	D.batch(frozen_frame)
	# Bell switch room. Cable trunks overhead trace the three subscribers to the bay.
	section(Vector3(42,0,-81),[17])
	window(Vector3(54,0,-81.5),-PI/2,43.,10.)
	props.marquee(Vector3(42,6.1,-102.56),0,"B E L L   •   E X C H A N G E",15.,"bulb")
	for i in 3:
		var x := 38.+i*4.
		var colour: String = ["wine","brass","sea"][i]
		D.rod(scenery,Vector3(x,7.,-60),Vector3(x,7.,-101),.138,colour)
		D.rod(scenery,Vector3(x,7.,-81),Vector3(x,1.25,-81),.122,colour)
		D.sign_text(scenery,Vector3(x,2.65,-80.73),["A","B","C"][i],.44,"bulb")
	for x in [35.,49.]:
		for z in [-74,-86,-98]:
			block(Vector3(x,1.78,z),Vector3(5.43,3.56,1.12),"patina")
			for j in 7:
				var x1: float = x+(j-3)*.73
				for y in range(6):
					var pt := Vector3(x1,.87+y*.385,z+.59)
					D.disc(scenery,pt,.094,.13,"ink",Vector3(PI/2,0,0))
					D.disc(scenery,pt+Vector3(0,0,.069),.042,.05,"bulb" if (y+j)%5 else "alarm",Vector3(PI/2,0,0))
			D.lamp(scenery,Vector3(x,2.,z+1.6),WARM,2.9,7.)
			for y in [.49,3.42]:
				D.box(scenery,Vector3(x,y,z+.59),Vector3(5.58,.13,.14),"gilt")
			for dx in [-2.57,2.57]:
				D.box(scenery,Vector3(x+dx,1.8,z+.61),Vector3(.085,3.4,.15),"brass")
			for j in 4:
				var a := Vector3(x-2.19+.73*j,.87+.385*((j+1)%5),z+.752)
				var b := Vector3(x+.73*(3-j),.87+.385*((j+3)%6),z+.752)
				var last := a
				for u in range(1,11):
					var pt := a.lerp(b,u*.1)+Vector3(0,-.89,.3)*sin(PI*u*.1)
					D.rod(scenery,last,pt,.025,["wine","leather","jade","ink"][j])
					last = pt
			props.marquee(Vector3(x,3.98,z+.42),0.,"T R U N K   "+str(100+int(-z+x)),5.37,"bulb")
	strip(42,-75.,3.2,17.)
	props.scatter(Vector3(44,0,-72),16)
	props.chair(Vector3(38,0,-71),.26,true)
	D.lamp(scenery,Vector3(42,2.26,-77.7),COOL,5.6,8.)
	for j in 3:
		var pole := 38.+j*4.
		for i in 8:
			D.disc(scenery,Vector3(pole,3.45+.48*i,-81.),.19,.084,"brass")
		D.ball(scenery,Vector3(pole,2.96,-81.),Vector3.ONE*.38,"neon" if j==1 else "bulb")
	for z in [-65,-78,-91,-101]:
		glow(Vector3(42,4.81,z),COOL if z==-91 else WARM,5.,12.)
	props.chair(Vector3(40,0,-82.6),.2,true)
	props.scatter(Vector3(47,0,-96),17)
	vendor(Vector3(37,0,-62))

func move_companion(idx: int,route: Array,t: float,active: bool,dt: float) -> void:
	var rig: Rig = escorts[idx]
	rig.visible = active
	if not active: return
	var step := mini(floori(t),route.size()-2)
	var d: Vector3 = route[step+1]-route[step]
	var pos := Chapter.companion(route,t)
	var speed := rig.position.distance_to(pos)/maxf(dt,.001)
	rig.position = pos
	rig.rotation.y = lerp_angle(rig.rotation.y,atan2(-d.x,-d.z),minf(1,dt*8.))
	rig.pose(dt,minf(2.4,speed),false,false,-1)
