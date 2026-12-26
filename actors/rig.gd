class_name Rig
extends Node3D

const D = preload("res://world/deco.gd")
const COATS := ["jade","blue","rose","ivory"]
const ENEMY := ["leather","wine","jade","ink","iron"]
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var torso: Node3D
var gun: Node3D
var gun_id := -1
var step := 0.
var kick := 0.0
var coils: Node3D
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
		D.box(leg,Vector3(0,-.879,-.047),Vector3(.201,.055,.327),"ink")
		D.disc(leg,Vector3(0,-.691,0),.107,.142,"leather")
		D.disc(leg,Vector3(0,-.64,0),.111,.029,"gilt")
		D.ball(leg,Vector3(0,-.424,-.032),Vector3(.222,.222,.227),cloth)
		var arm := D.pivot(torso,Vector3(side*.267,.506,0))
		arms.append(arm)
		D.ball(arm,Vector3.ZERO,Vector3(.222,.242,.234),suit)
		D.rod(arm,Vector3.ZERO,Vector3(0,-.346,0),.092,suit)
		D.disc(arm,Vector3(0,-.188,0),.102,.106,"red" if enemy else "blue")
		for y in [-.136,-.24]:
			D.disc(arm,Vector3(0,y,0),.103,.013,"ink" if enemy else "brass")
		D.rod(arm,Vector3(0,-.346,0),Vector3(-side*.087,-.53,-.216),.079,suit)
		D.ball(arm,Vector3(-side*.087,-.53,-.216),Vector3(.143,.15,.166),"glove")
		for j in 3:
			D.rod(arm,Vector3(-side*.066,-.493,-.151-j*.021),Vector3(-side*.066,-.51,-.17-j*.021),.082,"leather" if j!=1 else "brass")
		D.ball(arm,Vector3(0,-.345,0),Vector3.ONE*.18,suit)
	D.ball(torso,Vector3(0,.322,0),Vector3(.58,.866,.386),suit)
	D.disc(torso,Vector3(0,.155,0),.234,.091,"leather")
	D.box(torso,Vector3(0,.132,-.235),Vector3(.133,.091,.029),"gold")
	for side: int in [-1,1]:
		D.box(torso,Vector3(side*.078,.49,-.173),Vector3(.074,.36,.039),"ivory",Vector3(0,0,-side*.39))
		for y in [.23,.34,.45]:
			D.ball(torso,Vector3(side*.088,y,-.185),Vector3.ONE*.037,"gold")
	D.ball(torso,Vector3(0,.479,0),Vector3(.58,.42,.421),suit)
	D.box(torso,Vector3(0,.49,-.191),Vector3(.044,.276,.046),"wine" if hostile else "sea")
	for side: int in [-1,1]:
		D.box(torso,Vector3(side*.148,.161,-.19),Vector3(.144,.162,.083),"leather")
		D.box(torso,Vector3(side*.148,.201,-.232),Vector3(.149,.061,.028),"brass")
		D.box(torso,Vector3(side*.125,.54,-.185),Vector3(.105,.286,.043),suit,Vector3(0,0,-.51*side))
		D.rod(torso,Vector3(.11*side,.601,.164),Vector3(.191*side,.182,.164),.045,"leather")
	D.box(torso,Vector3(0,.411,.182),Vector3(.296,.321,.094),"leather")
	D.box(torso,Vector3(0,.449,.231),Vector3(.31,.099,.037), "red" if hostile else "brass")
	var head := D.pivot(torso,Vector3(0,.773,-.023))
	D.disc(head,Vector3(0,-.14,0),.095,.152,"skin")
	D.ball(head,Vector3.ZERO,Vector3(.32,.43,.36),"skin")
	D.ball(head,Vector3(0,.09,.04),Vector3(.349,.29,.357),"hair")
	D.ball(head,Vector3(0,-.043,-.172),Vector3(.056,.085,.064),"palm")
	for side: int in [-1,1]:
		D.ball(head,Vector3(side*.154,-.041,.006),Vector3(.065,.106,.066),"skin")
		D.ball(head,Vector3(side*.122,.043,.01),Vector3(.11,.18,.216),"hair")
		D.rod(head,Vector3(side*.035,.039,-.175),Vector3(side*.117,.059,-.15),.015,"hair")
	D.rod(head,Vector3(-.046,-.108,-.141),Vector3(.046,-.108,-.141),.009,"wine")
	if not enemy:
		D.disc(head,Vector3(0,.147,.024),.204,.146,"sea")
		D.ball(head,Vector3(0,.081,-.143),Vector3(.381,.077,.289),"ink")
		D.box(head,Vector3(0,.148,-.197),Vector3(.085,.075,.025),"brass",Vector3(0,0,.785))
		D.disc(torso,Vector3(.147,.451,-.211),.055,.026,"brass",Vector3(PI/2,0,0))
	else:
		D.ball(head,Vector3(0,.01,-.109),Vector3(.356,.247,.239),"ivory" if index!=3 else "brass")
		D.draw(head,Vector3(0,-.058,-.225),Vector3(.101,.215,.11),"gold","cone",Vector3(-2.39,0,0))
		for side: int in [-1,1]:
			D.box(head,Vector3(side*.143,.12,-.141),Vector3(.084,.219,.056),"brass",Vector3(.17,0,-side*.52))
		if index==0:
			D.disc(head,Vector3(0,.182,.014),.215,.127,"wine")
			for side in [-1,1]:
				D.box(torso,Vector3(.19*side,.383,-.177),Vector3(.07,.422,.056),"leather")
		if index==1:
			D.disc(head,Vector3(0,.162,.042),.201,.174,"leather")
			D.disc(head,Vector3(0,.096,.014),.262,.036,"leather")
			D.disc(head,Vector3(0,.141,.04),.204,.038,"brass")
			for j in 7:
				D.disc(torso,Vector3(-.19+j*.059,.272+j*.045,-.22),.021,.12,"gold",Vector3(0,0,.59))
		if index==4:
			scale = Vector3.ONE*1.27
			coils = D.pivot(torso)
			for side in [-1,1]:
				D.ball(arms[(side+1)/2],Vector3.ZERO,Vector3(.32,.33,.41),"brass")
				D.disc(torso,Vector3(side*.16,.41,.26),.125,.82,"steel")
				D.rod(torso,Vector3(side*.16,.73,.26),Vector3(side*.22,.52,-.16),.052,"gold")
				D.disc(head,Vector3(side*.11,-.088,-.21),.08,.12,"brass",Vector3(PI/2,0,0))
				for j in 6:
					D.disc(coils,Vector3(side*.16,.19+j*.117,.26),.145,.044,"arc")
					D.box(coils,Vector3(side*.13,.5-j*.051,-.201),Vector3(.19,.023,.052),"arc",Vector3(0,0,side*.4))
			D.disc(head,Vector3(0,.17,0),.212,.077,"brass")
			D.ball(head,Vector3(0,.17,0),Vector3(.39,.25,.42),"iron")
		if index==3:
			D.disc(head,Vector3(0,.29,0),.167,.25,"coal")
			D.disc(head,Vector3(0,.174,0),.27,.024,"gold")
		if index==2: scale = Vector3(.84,.9,.84)
	for side: int in [-1,1]:
		D.ball(head,Vector3(side*.072,.012,-.218 if enemy else -.161),Vector3(.091,.054,.03),"ink")
		if enemy: D.ball(head,Vector3(side*.072,.012,-.235),Vector3(.043,.024,.016),"alarm")
	if enemy and index==2:
		for arm in arms:
			for j in 3:
				D.rod(arm,Vector3(-.11+.035*j,-.5,-.206),Vector3(-.114+.04*j,-.84,-.36),.022,"steel")
			D.box(arm,Vector3(-.12,-.542,-.21),Vector3(.159,.102,.136),"brass")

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
