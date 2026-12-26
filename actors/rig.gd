class_name Rig
extends Node3D

const D = preload("res://world/deco.gd")
const COATS := ["jade","blue","rose","ivory"]
const ENEMY := ["leather","wine","jade","ink"]
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var torso: Node3D
var gun: Node3D
var gun_id := -1
var step := 0.
var kick := 0.0
var hostile := false
var kind := 0

func build(index: int, enemy: bool) -> void:
	hostile = enemy
	D.contact(self,Vector3.ZERO,Vector2(1.6,1.2))
	kind = index
	var suit: String = ENEMY[index] if enemy else COATS[index]
	var cloth := "coal" if index!=2 else "leather"
	torso = D.pivot(self,Vector3(0,.88,0))
	for side: int in [-1,1]:
		var leg := D.pivot(self,Vector3(side*.125,.91,0))
		legs.append(leg)
		D.rod(leg,Vector3.ZERO,Vector3(0,-.43,-.025),.113,cloth)
		D.rod(leg,Vector3(0,-.4,-.025),Vector3(0,-.82,0),.089,cloth)
		D.ball(leg,Vector3(0,-.82,-.056),Vector3(.216,.171,.36),"hair")
		var arm := D.pivot(torso,Vector3(side*.267,.506,0))
		arms.append(arm)
		D.ball(arm,Vector3.ZERO,Vector3(.222,.242,.234),suit)
		D.rod(arm,Vector3.ZERO,Vector3(0,-.346,0),.092,suit)
		D.rod(arm,Vector3(0,-.346,0),Vector3(-side*.087,-.53,-.216),.079,suit)
		D.ball(arm,Vector3(-side*.087,-.53,-.216),Vector3(.143,.15,.166),"glove")
	D.ball(torso,Vector3(0,.322,0),Vector3(.58,.866,.386),suit)
	D.disc(torso,Vector3(0,.155,0),.234,.091,"leather")
	D.box(torso,Vector3(0,.132,-.235),Vector3(.133,.091,.029),"gold")
	for side: int in [-1,1]:
		D.box(torso,Vector3(side*.078,.49,-.173),Vector3(.074,.36,.039),"ivory",Vector3(0,0,-side*.39))
		for y in [.23,.34,.45]:
			D.ball(torso,Vector3(side*.088,y,-.185),Vector3.ONE*.037,"gold")
	var head := D.pivot(torso,Vector3(0,.773,-.023))
	D.disc(head,Vector3(0,-.14,0),.095,.152,"skin")
	D.ball(head,Vector3.ZERO,Vector3(.32,.43,.36),"skin")
	D.ball(head,Vector3(0,.09,.04),Vector3(.349,.29,.357),"hair")
	D.ball(head,Vector3(0,-.043,-.172),Vector3(.056,.085,.064),"palm")
	if enemy:
		D.ball(head,Vector3(0,.01,-.109),Vector3(.356,.247,.239),"ivory" if index!=3 else "brass")
		D.draw(head,Vector3(0,-.058,-.225),Vector3(.101,.215,.11),"gold","cone",Vector3(-2.39,0,0))
		for side: int in [-1,1]:
			D.box(head,Vector3(side*.143,.12,-.141),Vector3(.084,.219,.056),"brass",Vector3(.17,0,-side*.52))
		if index==3:
			D.disc(head,Vector3(0,.29,0),.167,.25,"coal")
			D.disc(head,Vector3(0,.174,0),.27,.024,"gold")
		if index==2: scale = Vector3(.84,.9,.84)
	for side: int in [-1,1]:
		D.ball(head,Vector3(side*.072,.012,-.218 if enemy else -.161),Vector3(.091,.054,.03),"ink")
		if enemy: D.ball(head,Vector3(side*.072,.012,-.235),Vector3(.043,.024,.016),"alarm")
	if enemy and index==2:
		for arm in arms:
			D.rod(arm,Vector3(0,-.53,-.193),Vector3(0,-.81,-.33),.028,"steel")

func pose(dt: float, speed: float, crouched: bool, injured: bool, weapon: int, pitch:=0.) -> void:
	step += dt*speed*3.55
	kick = maxf(0,kick-dt*4)
	var stride := sin(step)*clampf(speed*.18,0,.62)
	if weapon!=gun_id:
		if gun: gun.queue_free()
		gun_id = weapon
		if weapon>=0:
			gun = Viewmodel.weapon_mesh(arms[1],weapon)
			gun.position = Vector3(-.092,-.54,-.22)
			gun.rotation.x = -1.08
			gun.scale = Vector3.ONE*1.27
	var crouch := crouched or injured
	torso.position.y = (.51 if crouch else .88)+.033*absf(stride)
	torso.rotation.x = -1.28 if injured else (-.32 if hostile or crouch else 0.)
	legs[0].rotation.x = stride+(.89 if crouch else 0.)
	legs[1].rotation.x = -stride+(.98 if crouch else 0.)
	var aim := weapon>0 or hostile and kind==3
	arms[0].rotation.x = 1.04+pitch if aim else .22-stride
	arms[1].rotation.x = (1.13+pitch+kick*.25) if aim else (.32+stride+kick*1.86)
	arms[0].rotation.z = .23 if aim else -.1
	arms[1].rotation.z = -.14 if aim else .1
