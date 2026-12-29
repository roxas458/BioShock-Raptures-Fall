class_name Viewmodel
extends Node3D

const D = preload("res://world/deco.gd")
const AXIS := Vector3(PI/2,0,0)
var right: Node3D
var left: Node3D
var gun: Node3D
const REACH := [0.,.391,.62,.795,.871]
var muzzle: OmniLight3D
var tip: Node3D
var selected := -1
var power := -1
var focus_power := false
var recoil := 0.0
var casting := 0.0
var gait := 0.0
var swap := 0.0
var precision := 0.
var drum: Node3D
var pump: Node3D
var shell: Node3D
var support: MeshInstance3D
var load_pose:=0.
var part_set: Node3D
var parts:=-1
var fitted:=-1

func fittings(mask: int) -> void:
	if fitted==selected and mask==parts: return
	fitted=selected
	parts=mask
	if is_instance_valid(part_set): part_set.queue_free()
	if selected<1: return
	tip.position.z=-REACH[selected]-(.081 if mask&4 else .012)
	if mask==0: return
	part_set=mount(gun,selected,mask)
	for part: MeshInstance3D in part_set.get_children():
		part.layers=5
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func mount(root: Node3D,id: int,mask: int) -> Node3D:
	var kit:=D.pivot(root)
	var reach: float=REACH[id]
	for k in (mask&3):
		D.disc(kit,Vector3(0,.083,-reach+.085+.028*k),.039,.014,"brass",AXIS)
	if mask&4:
		D.disc(kit,Vector3(0,.083,-reach-.027),.045,.082,"iron",AXIS)
		for k in 4:
			D.disc(kit,Vector3(0,.083,-reach-k*.021),.048,.009,"steel",AXIS)
		D.disc(kit,Vector3(0,.083,-reach-.069),.032,.005,"coal",AXIS)
	if mask&8:
		D.disc(kit,Vector3(0,.075,.05),.031,.016,"brass",AXIS)
		for j in 6:
			D.box(kit,Vector3(.022*sin(j*TAU/6),.075+.022*cos(j*TAU/6),.06),Vector3(.005,.005,.006),"coal")
	return kit

# Build one shared, batched display model per weapon. Each actor keeps
# independent drum, muzzle and attachment transforms. The static meshes
# and MultiMesh buffers are shared, even between first and third person.
static var patterns: Dictionary={}
static func weapon_mesh(root: Node3D,id: int) -> Node3D:
	if patterns.has(id):
		var instance: Node3D=patterns[id].instantiate()
		root.add_child(instance)
		return instance
	var model:=assemble(root,id)
	var moving: Array[Node3D]=[]
	for label in ["Cylinder","Forearm","Shell"]:
		var part:=model.get_node_or_null(label) as Node3D
		if part:
			model.remove_child(part)
			moving.append(part)
	D.batch(model)
	for part in moving:
		model.add_child(part)
		D.batch(part)
	for node in model.find_children("*","",true,false): node.owner=model
	var scene:=PackedScene.new()
	if scene.pack(model)==OK: patterns[id]=scene
	return model

static func assemble(root: Node3D,id: int) -> Node3D:
	var g := D.pivot(root)
	if id==0:
		D.box(g,Vector3(0,.081,0),Vector3(.047,.69,.052),"steel")
		D.box(g,Vector3(0,.18,.021),Vector3(.035,.31,.011),"rose")
		for i in 12:
			D.box(g,Vector3(0,-.157+i*.018,0),Vector3(.051,.012,.059),"leather")
		for i in [-1,1]:
			D.disc(g,Vector3(0,.18,i*.028),.012,.025,"brass",AXIS)
		for side in [-1,1]:
			D.rod(g,Vector3(side*.04,.35,.06),Vector3(side*.04,.41,.06),.007,"steel")
		D.box(g,Vector3(0,.388,0),Vector3(.078,.08,.102),"iron")
		D.disc(g,Vector3(0,.364,0),.04,.061,"brass",Vector3(0,0,PI/2))
		D.box(g,Vector3(0,.49,.032),Vector3(.069,.184,.073),"steel",Vector3(.19,0,0))
		D.box(g,Vector3(0,.57,-.021),Vector3(.081,.059,.188),"iron")
		D.box(g,Vector3(0,.457,-.062),Vector3(.072,.048,.125),"steel")
		for i in 8: D.box(g,Vector3(0,.425+i*.004,-.11+i*.012),Vector3(.076,.053,.006),"iron")
		g.rotation.z = -.21
		g.rotation.x = -.35
		return g
	var trim := "steel" if id==1 else "brass"
	D.box(g,Vector3(0,-.036,0),Vector3(.061,.244,.079),"iron",Vector3(-.27,0,0))
	D.box(g,Vector3(0,-.053,0),Vector3(.067,.181,.074),"wood",Vector3(-.27,0,0))
	D.box(g,Vector3(0,.063,-.063),Vector3(.071,.077,.171),"iron")
	D.disc(g,Vector3(0,.075,.025),.038,.017,"steel",AXIS)
	D.disc(g,Vector3(0,.075,.036),.029,.009,"iron",AXIS)
	D.box(g,Vector3(0,.093,.042),Vector3(.015,.052,.015),trim,Vector3(.29,0,0))
	D.box(g,Vector3(0,.113,-.066),Vector3(.048,.019,.212),"steel")
	D.rod(g,Vector3(0,.075,.051),Vector3(0,.101,.082),.014,"iron")
	D.box(g,Vector3(0,.107,.079),Vector3(.026,.013,.024),trim,Vector3(.31,0,0))
	for i in 6:
		D.box(g,Vector3(0,.115+i*.001,.07+i*.004),Vector3(.028,.003,.0019),"coal")
	for i in 2:
		var s := 1. if i else -1.
		D.rod(g,Vector3(.026*s,.064,.043),Vector3(.019*s,.109,.043),.0032,"steel")
		D.rod(g,Vector3(.019*s,.109,.043),Vector3(.012*s,.113,.043),.0031,"steel")
		D.disc(g,Vector3(.025*s,.061,.041),.0055,.009,trim,AXIS)
		D.box(g,Vector3(.024*s,.061,.046),Vector3(.006,.0017,.001),"coal",Vector3(0,0,s*.64))
		D.rod(g,Vector3(.037*s,.113,.004),Vector3(.037*s,.113,-.106),.005,"iron")
		for k in 6:
			D.box(g,Vector3(.036*s,.09,-.008*k),Vector3(.005,.023,.003),trim,Vector3(-.25,0,0))
	D.box(g,Vector3(0,.133,.003),Vector3(.044,.018,.032),trim)
	for s in [-1,1]:
		D.box(g,Vector3(s*.015,.144,.001),Vector3(.008,.015,.029),"steel")
	for i in [-1,1]:
		D.box(g,Vector3(i*.037,.064,-.074),Vector3(.014,.007,.172),trim)
		D.disc(g,Vector3(i*.033,-.06,.005),.014,.01,"steel",Vector3(0,0,PI/2))
	var end: float = [0,.391,.62,.795,.871][id]
	D.disc(g,Vector3(0,.083,-end*.55),.034,end*.91,"steel",AXIS)
	for z in [-end,-.198,-.23,-end+.052]:
		D.disc(g,Vector3(0,.083,z),.037,.018,trim if z!=-end else "iron",AXIS)
	D.box(g,Vector3(0,.125,-end+.025),Vector3(.009,.028,.06),trim)
	D.ball(g,Vector3(0,.139,-end+.051),Vector3.ONE*.008,"bulb")
	for j in [-1,1]:
		D.ball(g,Vector3(.015*j,.149,.019),Vector3.ONE*.007,"ivory")
		D.box(g,Vector3(.033*j,.079,-end*.694),Vector3(.004,.004,end*.42),trim)
		D.box(g,Vector3(.033*j,.094,-end*.694),Vector3(.005,.004,end*.42),"iron")
	for j in 8:
		D.disc(g,Vector3(0,.086,-end+.063+.007*j),.035,.002,"iron",AXIS)
	if id==1:
		var last := Vector3(0,.035,-.146)
		for j in range(1,17):
			var a := PI*j/16.
			var end_point := Vector3(0,.035-.072*sin(a),-.09-.056*cos(a))
			D.rod(g,last,end_point,.006,"iron")
			last = end_point
		D.rod(g,Vector3(0,.021,-.088),Vector3(0,-.013,-.064),.009,"steel")
		var cylinder := D.pivot(g,Vector3(0,.059,-.111))
		cylinder.name = "Cylinder"
		D.disc(cylinder,Vector3.ZERO,.063,.128,"steel",AXIS)
		for i in 6:
			var a := i*TAU/6
			var axis := Vector3(.054*cos(a),.054*sin(a),0)
			D.disc(cylinder,axis,.014,.101,"iron",AXIS)
			D.disc(cylinder,axis*.79+Vector3.BACK*.066,.017,.007,trim,AXIS)
			D.disc(cylinder,axis*.79+Vector3.BACK*.07,.008,.003,"steel",AXIS)
		for j in 24:
			var axis := Vector3.RIGHT.rotated(Vector3.BACK,j*PI/12)
			D.rod(cylinder,axis*.063+Vector3.BACK*.034,axis*.063+Vector3.BACK*.044,.0011,trim)
		for z in [-.055,.052]: D.disc(cylinder,Vector3(0,0,z),.066,.006,trim,AXIS)
		D.disc(g,Vector3(0,.045,-.265),.016,.181,"iron",AXIS)
	elif id==2:
		var magazine:=D.pivot(g)
		magazine.name="Cylinder"
		D.disc(magazine,Vector3(0,.019,-.24),.146,.108,"iron",AXIS)
		D.disc(magazine,Vector3(0,.019,-.231),.117,.132,"brass",AXIS)
		D.disc(magazine,Vector3(0,.019,-.231),.098,.136,"coal",AXIS)
		for i in 10: D.disc(g,Vector3(0,.083,-.32-.02*i),.044,.009,"iron",AXIS)
		for i in 18:
			var a := TAU*i/18
			D.disc(magazine,Vector3(.112*cos(a),.019+.112*sin(a),-.161),.006,.012,"steel",AXIS)
		D.rod(g,Vector3(-.034,.095,.006),Vector3(-.103,.104,.006),.008,"steel")
		D.ball(g,Vector3(-.107,.104,.006),Vector3.ONE*.024,"brass")
	else:
		var stock:=D.pivot(g,Vector3(0,.023,.123))
		stock.rotation.x=.24
		D.box(stock,Vector3.ZERO,Vector3(.081,.117,.258),"wood")
		D.box(stock,Vector3(0,0,.131),Vector3(.084,.121,.016),"hide")
		D.box(stock,Vector3(0,.059,-.023),Vector3(.027,.004,.184),"iron")
		for side in [-1,1]:
			D.disc(stock,Vector3(0,.062,.047*side-.023),.007,.003,"gilt")
			D.box(stock,Vector3(0,0,.089+.011*side),Vector3(.083,.119,.006),"brass")
			D.box(stock,Vector3(side*.041,0.,.099),Vector3(.004,.03,.044),"leather")
		if id==3: shotgun_parts(g)
		if id==4:
			D.box(g,Vector3(0,.014,-.23),Vector3(.091,.108,.54),"wood")
			for i in 8: D.box(g,Vector3(0,.018,-.275-i*.026),Vector3(.098,.096,.008),"leather")
			D.disc(g,Vector3(0,.176,-.141),.044,.349,"iron",AXIS)
			for z in [.023,-.291,-.059]:
				D.disc(g,Vector3(0,.176,z),.054,.031,"brass",AXIS)
			D.disc(g,Vector3(0,.176,.041),.045,.017,"sea",AXIS)
			D.rod(g,Vector3(.0,.214,-.089),Vector3(.0,.245,-.089),.024,"steel")
			for i in 8:
				D.disc(g,Vector3(0,.176,-.079-i*.006),.047,.003,"steel",AXIS)
			D.rod(g,Vector3(.03,.176,.051),Vector3(-.03,.176,.051),.001,"coal")
			D.rod(g,Vector3(0,.215,.051),Vector3(0,.137,.051),.001,"coal")
			D.rod(g,Vector3(.04,.081,.015),Vector3(.114,.1,.041),.015,"steel")
			D.ball(g,Vector3(.115,.101,.041),Vector3.ONE*.047,"brass")
	return g

static func shotgun_parts(g: Node3D) -> void:
	# Barrel over a five-shell magazine tube. The action and the incoming
	# shell each have their own pivot on both copies of the weapon.
	D.box(g,Vector3(0,.044,-.093),Vector3(.1,.132,.219),"steel")
	D.box(g,Vector3(-.051,.045,-.109),Vector3(.004,.064,.136),"ink")
	D.box(g,Vector3(-.054,.043,-.102),Vector3(.005,.046,.099),"brass")
	D.disc(g,Vector3(0,.009,-.446),.03,.538,"iron",AXIS)
	D.disc(g,Vector3(0,.009,-.701),.035,.035,"brass",AXIS)
	D.box(g,Vector3(0,.044,-.67),Vector3(.054,.104,.021),"steel")
	var slide:=D.pivot(g)
	slide.name="Forearm"
	D.disc(slide,Vector3(0,.007,-.412),.056,.224,"wood",AXIS)
	for i in 10: D.disc(slide,Vector3(0,.007,-.327-i*.019),.057,.008,"hide",AXIS)
	for z in [-.52,-.30]: D.disc(slide,Vector3(0,.007,z),.059,.017,"gilt",AXIS)
	var round_mesh:=D.pivot(g)
	round_mesh.name="Shell"
	D.disc(round_mesh,Vector3.ZERO,.022,.107,"red",AXIS)
	D.disc(round_mesh,Vector3.BACK*.041,.023,.031,"brass",AXIS)
	D.disc(round_mesh,Vector3.BACK*.058,.025,.006,"gold",AXIS)
	D.disc(round_mesh,Vector3.BACK*.061,.01,.002,"iron",AXIS)
	D.disc(round_mesh,Vector3.BACK*.063,.007,.002,"brass",AXIS)
	round_mesh.visible=false

static func cycle_tube(slide: Node3D,round_mesh: Node3D,remaining: float,stroke: float) -> void:
	slide.position.z=.091*stroke
	round_mesh.visible=remaining>0. and remaining<.91
	var seat:=smoothstep(.0,.83,remaining)
	round_mesh.position=Vector3(-.008-.094*seat,-.009-.099*seat,-.167+.117*seat)
	round_mesh.rotation=Vector3(.29*seat,-.52*seat,0.)

func place_support(id: int,phase: float,cycle: float) -> void:
	support.visible=id>=2 and raised<.42
	if not support.visible: return
	# All anchors are local to the weapon hand, including the wall backoff.
	# Keep the forearm below the receiver as the weapon rolls onto its side.
	var seat:=Vector3(0,.011,-.394)
	var feed:=0.
	if id==3:
		seat.z+=pump.position.z
		feed=smoothstep(.0,1.,load_pose)
		var pinch:=shell.position+Vector3(-.012,-.026,.018)
		var pocket:=smoothstep(.67,.98,phase)
		pinch+=Vector3(.043,-.16,.065)*pocket
		seat=seat.lerp(pinch,feed)
		seat.y-=.13*sin(PI*feed)
	elif id==2:
		seat=Vector3(0.,.068,-.42)
		seat=seat.lerp(Vector3(-.067,-.12,-.22),cycle)
	else:
		seat.y-=.086*cycle
	support.position=seat
	support.rotation=Vector3(0.,-.16*feed,-right.rotation.z)
	support.set_blend_shape_value(0,feed)

var palm: MeshInstance3D
var veins: ShaderMaterial
var aura: OmniLight3D
var raised := 0.
const TINT := [Color("365aff"),Color("ff4d13"),Color("b636ff"),Color("7be5fc"),Color("fdbe33")]

func hand(side: int) -> Node3D:
	var pivot := D.pivot(self)
	var mesh := MeshInstance3D.new()
	pivot.add_child(mesh)
	mesh.mesh = preload("res://assets/people/grip.res") if side>0 else preload("res://assets/people/charge.res")
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://actors/skin.gdshader")
	skin.set_shader_parameter("skin_map",preload("res://assets/art/metal.png"))
	mesh.material_override = skin
	mesh.layers = 5
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if side<0:
		palm = mesh
		mesh.scale = Vector3.ONE*.253
		veins = skin
		veins.set_shader_parameter("active_hand",true)
		aura = D.lamp(pivot,Vector3(.035,.21,.076),"496eff",0.,.77)
	return pivot

func _ready() -> void:
	right = hand(1)
	left = hand(-1)
	support=MeshInstance3D.new()
	support.mesh=preload("res://assets/people/support.res")
	support.material_override=right.get_child(0).material_override
	support.layers=5
	support.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	support.visible=false
	right.add_child(support)
	muzzle = D.lamp(self,Vector3(.19,.035,-.66),"ffaf59",0,3.8)
	# A weak warm fill restricted to the view model preserves the silhouette in shadow.
	var fill := D.lamp(self,Vector3(.024,.121,-.18),"ffd7b1",.036,.54)
	fill.light_cull_mask = 4
	scale = Vector3.ONE*.37
	update_framing()

func update_framing() -> void:
	# Compensate resting framing for the chosen FOV. Aiming still uses camera zoom.
	position.z = -.2294*(tan(deg_to_rad(38.5))/tan(deg_to_rad(Prefs.fov*.5))-1.)

func motion(dt: float,id: int,ability: int,speed: float,loading: float,hold: bool) -> void:
	if selected!=id:
		selected = id
		if gun: gun.queue_free()
		gun = weapon_mesh(right,id)
		tip=D.pivot(gun,Vector3(0,.083,-REACH[id]-.012)) if id>0 else null
		if tip: tip.set_meta("first_person",true)
		for part: GeometryInstance3D in gun.find_children("*","GeometryInstance3D",true,false):
			part.layers = 5
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drum = gun.get_node_or_null("Cylinder") if selected==1 else null
		pump = gun.get_node_or_null("Forearm")
		shell = gun.get_node_or_null("Shell")
		load_pose=0.
		swap = .38
	if power!=ability:
		power = ability
		veins.set_shader_parameter("charge",TINT[power].srgb_to_linear())
		veins.set_shader_parameter("ability",power)
		aura.light_color = TINT[power]
	recoil = maxf(0,recoil-dt*5.7)
	casting = maxf(0,casting-dt*2.7)
	swap = maxf(0,swap-dt*1.4)
	gait += dt*(1.8+speed*2.86)
	var phase:=clampf(loading/Arsenal.RELOAD[id],0.,1.) if loading>0. and id>0 else 0.
	var cycle:=sin(PI*phase)
	var sway := minf(speed*.005,.03)*(1.-precision*.8)
	var slide:=sin(PI*smoothstep(.04,.77,cycle))
	var kick := sin(recoil*2.12)
	if id>0:
		# Each weapon settles at its own rate, with a damped return.
		var age:=1.-recoil
		var impulse:=recoil*recoil*cos(age*5.2)
		kick=impulse*(.54+.64*Arsenal.KICK[id]/.1)*(1.-precision*.21)
	right.position = Vector3(.337+sin(gait)*sway-.098*cycle,-.273+cos(gait*2)*sway*.56-.14*cycle-swap,-.548+kick*.061)
	right.rotation = Vector3(.13*kick-.35*cycle-swap,.175,-.91*cycle)
	if id==2:
		right.rotation.z+=cycle*.42
		right.position.x+=slide*.061
	elif id==3:
		load_pose=move_toward(load_pose,1. if loading>0. else 0.,dt*8.)
		var stroke:=sin(PI*smoothstep(.1,.82,recoil))
		cycle_tube(pump,shell,phase,stroke)
		right.rotation=Vector3(.127*kick+.18*load_pose-swap,.175+.22*load_pose,-1.03*load_pose+.067*cycle)
		right.position.x=.337-.137*load_pose+sin(gait)*sway
		right.position.y=-.273+.028*cycle+.048*load_pose-swap-.023*stroke
	elif id==4:
		right.rotation.z+=cycle*.72
		right.position.z+=.082*slide
	if drum:
		drum.position.x = -.089*cycle
		drum.rotation.z = TAU*cycle+kick*.96
	if id!=0:
		right.position = right.position.lerp(Vector3(0.,-.157 if id!=4 else -.176,-.61+kick*.05),precision)
		right.rotation.y = lerpf(right.rotation.y,0.,precision)
	if id==0: right.rotation += Vector3(-kick*1.12,kick*.69,kick*.47)
	var cast := sin(casting*2.36) if not hold else .72
	var present := (focus_power or hold or cast>.05) and loading<=0 and precision<.04
	raised = move_toward(raised,1. if present else 0.,dt*6.4)
	var lift := smoothstep(.0,1.,raised)
	right.position.y -= .83*lift
	right.visible = lift<.98
	place_support(id,phase,cycle)
	left.visible = lift>.01
	if left.visible:
		left.position = Vector3(-.57+.038*cast+sin(gait)*sway,-.431+.072*cast+cos(2.*gait)*sway*.5+sin(gait)*.008-.55*(1.-lift),-.674-.165*cast)
		left.rotation = Vector3(-.03-.19*cast,-.49+.28*cast,-.37+.16*cast+.02*sin(gait))
		palm.set_blend_shape_value(0,clampf(cast+.041+.032*sin(gait*1.3),0.,1.))
		veins.set_shader_parameter("pulse",cast*1.7)
		aura.light_energy = .003+.046*cast+.001*sin(gait*8.)
	if tip and recoil>.56: muzzle.global_position=tip.global_position
	muzzle.light_energy = (4.5 if id>0 and recoil>.56 else 0.)
