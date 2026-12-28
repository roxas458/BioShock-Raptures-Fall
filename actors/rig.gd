class_name Rig
extends Node3D
## Sixteen-bone weighted skin, with independent attachments for headwear and tools.
const D = preload("res://world/deco.gd")
const Portrait := preload("res://actors/portrait.gd")
const SUIT = preload("res://assets/people/watch.res")
const DRESS = preload("res://assets/people/evening.res")
const JACKET = preload("res://assets/people/street.res")
const PARENT := [-1,0,1,2,0,4,5,0,7,8,1,10,11,1,13,14]
const REST := [Vector3(0,.955,0),Vector3(0,1.123,0),Vector3(0,1.51,0),Vector3(0,1.63,0),
	Vector3(-.108,.943,0),Vector3(-.108,.5,-.016),Vector3(-.108,.12,0),
	Vector3(.108,.943,0),Vector3(.108,.5,-.016),Vector3(.108,.12,0),
	Vector3(-.261,1.404,0),Vector3(-.261,1.1,.01),Vector3(-.261,.799,-.018),
	Vector3(.261,1.404,0),Vector3(.261,1.1,.01),Vector3(.261,.799,-.018)]
const SKIN := ["bd8260","976548","e1ad87","b58365","ad7658","76503e","c39675","945d45"]
const SUITS := ["667883","465669","5a605b","4f595e","6c4a3e","61534a","4b6262","4f4647","695a4c","884942","b5b79e","50423f","97836e","595757","7f4e3e"]
var bones := Skeleton3D.new()
var coils: Node3D
var gun: Node3D
var grip: Node3D
var gun_id := -2
var step := 0.
var kick := 0.0
var hostile := false
var kind := 0
var civilian := false
var breath := 0.
var hit := 0.
var fall := 0.
var speaking := false
var weight := 0.
var pointing := 0.
var turn := 0.
var age := 0.
var identity := 0
var actor := 0
var neck: Node3D
var muzzle: Node3D
var field:=preload("res://actors/field_pose.gd").new()
var lean := 0.
var stance := 0.
var knee := 0.
var swing := 0.
var blink := 0.
var lips: Node3D
var eyes: Array[Node3D] = []

func attach(id: int) -> Node3D:
	var joint := BoneAttachment3D.new()
	bones.add_child(joint)
	joint.bone_idx = id
	return joint

# Generate the rest meshes during the loading card so an ambush or a
# joining officer never causes a new sculpt in a combat frame.
static func prepare_cast() -> void:
	if DisplayServer.get_name()=="headless": return
	for profile in 19:
		var hostile_profile := profile>=4
		var outfit: ArrayMesh = JACKET if hostile_profile and (profile-4)/3 in [1,3] else SUIT
		Portrait.character(outfit,profile,profile%8,hostile_profile,false)

func build(index: int, enemy: bool, bystander:=false, serial:=0) -> void:
	hostile = enemy
	civilian = bystander
	kind = index
	actor = 9+index%6 if civilian else (index+4 if hostile else index)
	identity = 4+index*3+serial%3 if enemy else (20+index if civilian else index)
	age = 1. if civilian and index in [1,5,7] else 0.
	var shape: int = ([0,3,7,5,3,4,1,7][index%8] if civilian else identity%8)
	coils = Node3D.new()
	if DisplayServer.get_name()=="headless" and not OS.has_environment("CHECK_SKINS"):
		add_child(coils)
		add_child(bones)
		return
	D.contact(self,Vector3.ZERO,Vector2(1.13,.91))
	add_child(bones)
	for i in REST.size():
		bones.add_bone("joint_%02d"%i)
		var parent: int = PARENT[i]
		var offset: Vector3 = REST[i]
		if parent>=0:
			bones.set_bone_parent(i,parent)
			offset -= REST[parent]
		bones.set_bone_rest(i,Transform3D(Basis.IDENTITY,offset))
	bones.reset_bone_poses()
	var body := MeshInstance3D.new()
	bones.add_child(body)
	var little:=civilian and index==8
	var formal := civilian and index in [0,4,8]
	var clothes: ArrayMesh = DRESS if formal else (JACKET if civilian or (enemy and index in [1,3]) else SUIT)
	body.mesh = Portrait.character(clothes,identity,shape,enemy or (civilian and index in [2,3,6]),formal and not little)
	body.skeleton = NodePath("..")
	body.scale = Vector3.ONE
	body.skin = bones.create_skin_from_rest_transforms()
	var shade: String = SUITS[actor]
	if enemy and serial%3!=0: shade = SUITS[4+(identity+serial%3)%10]
	if little: shade="c44550"
	elif civilian: shade = ["89424e","c7cab4","6b4f39","284051","1f6965","5b5248","736b47"][index%7]
	var coat := D.fabric("denim_fabric_04",shade)
	var face := StandardMaterial3D.new()
	face.vertex_color_use_as_albedo = true
	face.albedo_color = Color(SKIN[identity%8] if enemy else ("e2b79a" if formal else SKIN[actor%8]))
	face.roughness = .66
	var layers := {"face":face,"coat":coat,"pants":D.fabric("denim_fabric_04","373736"),
		"leather":D.fabric("fabric_leather_01","512f20"),"shirt":D.material("ivory"),
		"band":D.material("wine" if enemy else ("ivory" if civilian else "blue"))}
	if little:
		face.albedo_color=Color("dfbea3")
		layers.leather=D.material("bc9179")
		layers.pants=layers.leather
	for j in clothes.get_surface_count():
		body.set_surface_override_material(j,layers[clothes.surface_get_name(j)])
	var chest := attach(1)
	lips = D.ball(attach(3),Vector3(0,-.002,-.129),Vector3(.049,.003,.013),"411918")
	var belt := attach(0)
	for s in [-1,1]:
		D.ball(chest,Vector3(.201*s,.28,0),Vector3(.155,.146,.17),shade)
	var metal := "steel" if hostile else "gilt"
	for s in [-1,1]:
		if little: continue
		if formal:
			for bead in 7:
				var t := bead/6.
				D.ball(chest,Vector3(s*.096*t,.219+.157*t*t,-.197+.063*t*t),Vector3.ONE*.016,"ivory")
			continue
		D.box(chest,Vector3(.066*s,.26,-.148),Vector3(.071,.23,.019),shade,Vector3(-.125,0,-.45*s))
		D.box(chest,Vector3(s*.121,.186,-.134),Vector3(.097,.066,.023),shade,Vector3(0,-s*.44,0))
		D.box(chest,Vector3(s*.121,.212,-.145),Vector3(.103,.018,.02),metal,Vector3(0,-s*.44,0))
		D.box(belt,Vector3(s*.139,.118,-.103),Vector3(.089,.117,.052),"leather",Vector3(0,-s*.68,0))
		for y in range(3):
			D.ball(chest,Vector3(.047*s,.012+y*.073,-.147),Vector3.ONE*.016,metal)
	D.box(belt,Vector3(0,.081,-.149),Vector3(.089,.058,.022),metal)
	if little: pass
	elif formal:
		D.disc(chest,Vector3(0,.199,-.184),.022,.012,"brass",Vector3(PI/2,0,0))
		D.ball(chest,Vector3(.109,.246,-.15),Vector3(.083,.064,.051),"rose" if index==0 else "sea")
		scale = Vector3(.94,.944,.94)
	else:
		D.box(chest,Vector3(0,.272,-.163),Vector3(.035,.18,.018),"wine" if enemy else "coal",Vector3(-.12,0,0))
	if not civilian:
		D.rod(chest,Vector3(-.173,.324,-.105),Vector3(.108,-.028,-.149),.024,"leather")
		D.disc(chest,Vector3(.134,.258,-.139),.033,.012,metal,Vector3(PI/2,-.37,0))
	neck = attach(3)
	Portrait.crest(neck,shape,formal,civilian and index in [1,5],age>0.)
	for s in [-1,1]:
		var eye := D.pivot(neck,Vector3(.036*s,.067,-.112))
		eye.rotation.y = -.19*s
		eyes.append(eye)
		D.ball(eye,Vector3.ZERO,Vector3(.035,.011,.016),"baae99")
		D.ball(eye,Vector3(-s*.0006,.0005,-.007),Vector3(.0127,.0107,.0038),"433424" if shape%2 else "344444")
		D.ball(eye,Vector3(-s*.0006,.0005,-.0089),Vector3(.006,.006,.0018),"151211")
		D.ball(eye,Vector3(.0019,.0028,-.0095),Vector3.ONE*.00165,"ivory")
	if formal:
		for s in [-1,1]:
			D.ball(neck,Vector3(.087*s,.033,-.026),Vector3(.011,.013,.012),"gold")
			D.ball(neck,Vector3(.087*s,.019,-.026),Vector3(.013,.021,.013),"ivory")
		D.ball(neck,Vector3(.009,.058,.103),Vector3(.148,.126,.118),Portrait.COLOURS[shape])
	elif not civilian and not enemy:
		D.disc(neck,Vector3(0,.159,-.026),.124,.069,"coal")
		D.ball(neck,Vector3(0,.122,-.126),Vector3(.204,.018,.143),"ink")
		D.disc(neck,Vector3(0,.123,-.026),.121,.012,"brass")
		D.box(neck,Vector3(0,.155,-.15),Vector3(.027,.027,.009),"gold",Vector3(0,0,PI/4))
	elif enemy and index in [1,3] or civilian and index in [2,3]:
		D.disc(neck,Vector3(0,.173,-.021),.112,.117,"leather" if index!=3 else "ink")
		D.disc(neck,Vector3(0,.126,-.021),.172,.019,"coal")
		D.disc(neck,Vector3(0,.15,-.021),.114,.029,"wine")
	if civilian and index==1:
		for s in [-1,1]:
			D.rod(chest,Vector3(.062*s,.362,-.091),Vector3(.137*s,.172,-.126),.009,"ink")
			D.disc(chest,Vector3(.138*s,.16,-.138),.019,.018,"steel",Vector3(PI*.5,0,0))
	if enemy:
		if index==3:
			for s in [-1,1]:
				D.disc(chest,Vector3(s*.105,.126,.185),.063,.415,"wine")
				D.disc(chest,Vector3(s*.105,.34,.185),.045,.081,"brass")
				D.rod(chest,Vector3(s*.11,.38,.185),Vector3(s*.229,.295,.021),.016,"iron")
				D.rod(chest,Vector3(s*.23,.293,.022),Vector3(s*.153,.176,-.116),.015,"iron")
			D.ball(attach(15),Vector3(0,-.104,-.041),Vector3.ONE*.076,"flame")
		if index==0:
			for i in 3:
				D.rod(chest,Vector3(-.17,.23-i*.023,-.113),Vector3(.036,.087-i*.023,-.155),.012,"rose")
		if index in [0,3,4]: respirator(index)
		if index==4:
			scale = Vector3(1.25,1.11,1.2)
			for s in [-1,1]:
				D.disc(chest,Vector3(s*.13,.097,.231),.092,.64,"iron")
				for j in 5: D.disc(coils,Vector3(s*.13,.23-.071*j,.231),.098,.023,"arc")
				D.ball(attach(10 if s<0 else 13),Vector3.ZERO,Vector3(.264,.21,.275),"iron")
		elif index==2: scale = Vector3(.94,.952,.94)
	if not enemy and not civilian: field.uniform(neck,chest,belt,index)
	D.batch(chest)
	D.batch(belt)
	chest.add_child(coils)
	grip = attach(15)
	if enemy and index==2:
		for id in [12,15]:
			var hand := attach(id)
			for i in 3: D.rod(hand,Vector3(-.024+i*.023,-.1,-.07),Vector3(-.024+i*.023,-.27,-.17),.01,"steel")
	breath = identity*.9+serial*.17

func rotate_joint(i: int,x:=0.,y:=0.,z:=0.) -> void:
	bones.set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(x,y,z)))

func pose(dt: float, speed: float, crouched: bool, injured: bool, weapon: int, pitch:=0.,aim:=false,loading:=0.) -> void:
	if not grip: return
	if weapon!=gun_id: field.equip(self,weapon)
	breath += dt
	step += dt*minf(13.,speed*3.93)
	kick = maxf(0,kick-dt*3.9)
	hit = maxf(0,hit-dt*3.4)
	swing = move_toward(swing,minf(speed*.24,.76),dt*4.)
	knee = move_toward(knee,1. if crouched or injured else 0.,dt*6.)
	stance = move_toward(stance,1. if not injured and (weapon>0 or hostile and kind==3) else 0.,dt*4.)
	var stride := sin(step)*swing
	weight = lerpf(weight,swing*cos(step),minf(1.,dt*13.))
	pointing = move_toward(pointing,1. if speaking else 0.,dt*3.1)
	turn = lerpf(turn,sin(1.7*breath)*sin(.78*breath),minf(1.,dt*4.))
	var slump := smoothstep(.02,.53,fall)
	var roll := smoothstep(.34,1.02,fall)
	var flinch := sin(hit*PI)
	var cycle := sin(breath*2.9)
	var gesture := (.5+.23*cycle+.26*sin(breath*4.9))*pointing
	var syllable := absf(sin(breath*12.7)*cos(breath*3.14))*pointing
	lips.scale.y = .0024+.007*syllable
	lips.position.y = -.002-.002*syllable
	var plant:=maxf(smoothstep(.0,.44,stance),.84 if hostile else 0.)*(1.-swing)*(1.-slump)*(1.-knee*.77)
	var height := .955-.019*plant-.292*knee-.045*absf(stride)+cycle*.004-.42*slump-.36*roll
	bones.set_bone_pose_position(0,Vector3(.032*weight,height-.027*flinch,.24*slump+.28*roll))
	rotate_joint(0,-1.47*roll,.16*stride,.063*weight+roll*(.09+.13*(identity%3)))
	rotate_joint(1,(-.28 if hostile and kind==2 else (-.17 if hostile else -.024))-.115*age-.31*knee-.094*plant+.22*flinch+kick*.104-.35*slump+.41*roll+.016*cycle,-.29*stride-.04*stance+.33*flinch+.087*kick-.24*gesture,.15*flinch+.04*weight)
	rotate_joint(2,.1*knee+pitch*.35+.09*gesture,-.17*stride-.18*plant)
	rotate_joint(3,.096*plant+pitch*.45-.23*flinch+.035*cycle-.12*slump,.16*turn*(1.-stance)-.19*flinch+.12*gesture,-.102*gesture+.039*turn-.097*plant)
	for i in 2:
		var s := -1. if i==0 else 1.
		var leg := 4+i*3
		var arm := 10+i*3
		var swing_leg := maxf(0.,cos(step)*s)*swing
		rotate_joint(leg,stride*s+.14*swing+.46*swing_leg+.91*knee+1.01*slump-.62*roll+plant*(.183-.125*s),s*.13*plant,s*(.126*slump+.121*plant))
		rotate_joint(leg+1,-.073-.99*swing_leg-1.69*knee-1.94*slump+1.47*roll-.33*plant)
		rotate_joint(leg+2,-.18*stride*s-.09*swing+.39*swing_leg+.79*knee+.69*slump+plant*(.147+.125*s),0.,-.12*s*plant)
		var reach := (1.16 if i else .99)+pitch*.55+kick*.21
		var drive := -.76*stride*s+.11+(kick*1.76 if i else 0.)+gesture*(1. if i else .24)
		if injured: drive=.56 if i else -.21
		if civilian: drive += .038*cycle+.065*((actor+i)%3)
		if hostile and kind==2: drive += .21-.43*weight*s
		rotate_joint(arm,lerpf(drive,reach,stance)+slump*.48-roll*.57,-s*.07,-s*.33*stance+s*(.041+.23*slump+.12*gesture))
		rotate_joint(arm+1,.18+.21*swing+.48*gesture+.33*stance+.31*flinch,0.,-s*.24*stance)
		rotate_joint(arm+2,-.08*stance-.39*gesture,.23*gesture*s,.38*gesture)
		eyes[i].scale.y = .04+.96*smoothstep(.018,.087,absf(fmod(breath,3.8+.21*(identity%5))-.115))*(1.-.91*slump)*(1.-flinch*.62)
	field.pose(self,dt,pitch,aim,loading,injured or fall>.02)

func respirator(index: int) -> void:
	D.ball(neck,Vector3(0,.009,-.092),Vector3(.159,.102,.107),"hide")
	D.disc(neck,Vector3(0,.001,-.15),.041,.039,"iron",Vector3(PI/2,0,0))
	for j in 5: D.box(neck,Vector3(0,.021-.009*j,-.171),Vector3(.048,.003,.005),"steel")
	for s in [-1,1]:
		D.rod(neck,Vector3(s*.027,.021,-.131),Vector3(s*.091,.052,-.013),.012,"leather")
		if index in [0,4]:
			D.disc(neck,Vector3(.037*s,.067,-.124),.033,.021,"brass",Vector3(PI/2,0,0))
			D.disc(neck,Vector3(.037*s,.067,-.137),.026,.009,"ink",Vector3(PI/2,0,0))


# Blend the strike over the current walk instead of replacing its foot phase.
func melee(remaining: float,role: int) -> void:
	if not grip: return
	var t:=1.-remaining
	var wind:=smoothstep(0.,.39,t)*(1.-smoothstep(.41,.61,t))
	var swing_out:=smoothstep(.39,.61,t)*(1.-smoothstep(.66,1.,t))
	var weight_shift:=wind+swing_out
	var power:=1.29 if role==Splicer.Kind.BRUISER else 1.
	var claw:=role==Splicer.Kind.SPIDER
	var bash:=role==Splicer.Kind.BULWARK
	var load_up:=power*wind
	var step_in:=power*swing_out
	var hips:=bones.get_bone_pose_position(0)
	hips.y-=.088*load_up+.039*step_in
	hips.z+=.072*load_up-.192*step_in
	bones.set_bone_pose_position(0,hips)
	var twist:=(.38*load_up-.48*step_in)*(-1. if bash else 1.)
	tilt(1,Vector3(.155*load_up-.3*step_in,twist,-.14*load_up+.11*step_in))
	tilt(2,Vector3(.13*step_in,-twist*.62,0))
	tilt(4,Vector3(.28*load_up+.31*step_in,0.,-.06*wind))
	tilt(5,Vector3(-.44*load_up-.53*step_in,0.,0.))
	tilt(7,Vector3(.26*load_up-.13*step_in,0.,.06*wind))
	tilt(8,Vector3(-.51*load_up,0.,0.))
	# The shield already has a left-hand IK target. Claws strike in
	# a paired arc, while the wrench sweeps down from the right shoulder.
	if not bash:
		tilt(10,Vector3(.73*wind+(1.45 if claw else -.15)*swing_out,.16*wind,-.33*wind))
		tilt(11,Vector3(.65*wind-.16*swing_out,0.,0.))
	var lift:=(.53 if bash else (1.63 if claw else 1.99))*wind+(1.18 if bash else 1.31)*swing_out
	tilt(13,Vector3(lift,.15*wind-.28*swing_out,.62*wind-.19*swing_out))
	tilt(14,Vector3(.74*wind-.15*swing_out,.09*weight_shift,.28*wind))
	tilt(15,Vector3(.32*wind-.42*swing_out,0.,-.26*weight_shift))

func tilt(id: int,angles: Vector3) -> void:
	bones.set_bone_pose_rotation(id,bones.get_bone_pose_rotation(id)*Quaternion.from_euler(angles))
