extends Node3D
## May carries the evacuation register. Pilot is a four-legged salvage winch.
const D = preload("res://world/deco.gd")
var runner := Node3D.new()
var machine := Node3D.new()
var legs: Array[Node3D] = []
var struts: Array[Node3D] = []
var beacon: MeshInstance3D
var phase := 0.
var previous := 0.

func _ready() -> void:
	add_child(runner)
	add_child(machine)
	runner.position = Vector3(-1.33,0,0)
	machine.position = Vector3(.89,0,-.8)
	runner.rotation.y = PI
	machine.rotation.y = PI
	courier()
	pilot()

func courier() -> void:
	var n := runner
	D.contact(n,Vector3.ZERO,Vector2(1.34,1))
	for s in [-1,1]:
		var leg := D.pivot(n,Vector3(s*.089,.64,0))
		legs.append(leg)
		D.rod(leg,Vector3.ZERO,Vector3(0,-.41,0),.079,"sea")
		D.rod(leg,Vector3(0,-.36,0),Vector3(0,-.566,0),.083,"leather")
		D.ball(leg,Vector3(0,-.565,-.033),Vector3(.171,.15,.28),"leather")
		D.disc(leg,Vector3(0,-.384,0),.09,.038,"brass")
		D.rod(n,Vector3(s*.17,1.04,0),Vector3(.25*s,.74,.01),.076,"ochre")
		D.rod(n,Vector3(s*.25,.74,0),Vector3(.143*s,.88,-.214),.072,"ochre")
		D.ball(n,Vector3(.131*s,.88,-.21),Vector3.ONE*.142,"glove")
	D.ball(n,Vector3(0,.808,0),Vector3(.448,.693,.361),"ochre")
	D.disc(n,Vector3(0,.698,0),.221,.067,"leather")
	D.box(n,Vector3(0,.841,-.215),Vector3(.251,.314,.087),"ivory",Vector3(.09,0,0))
	for j in 3: D.box(n,Vector3(0,.93-j*.053,-.27),Vector3(.184,.014,.025),"sea")
	D.box(n,Vector3(0,.87,.19),Vector3(.334,.46,.164),"leather")
	D.box(n,Vector3(0,.99,.283),Vector3(.37,.2,.043),"wine")
	D.box(n,Vector3(0,.908,.308),Vector3(.067,.07,.031),"gold")
	D.ball(n,Vector3(0,1.06,0),Vector3(.47,.19,.433),"jade")
	var h := D.pivot(n,Vector3(0,1.23,-.025))
	D.ball(h,Vector3(0,-.058,.064),Vector3(.379,.444,.344),"hair")
	D.ball(h,Vector3(0,-.04,-.048),Vector3(.304,.344,.302),"palm")
	D.rod(h,Vector3(.075,.143,.025),Vector3(.087,.183,.017),.029,"brass")
	D.box(h,Vector3(0,.111,-.189),Vector3(.145,.065,.022),"sea")
	D.box(h,Vector3(0,.11,-.207),Vector3(.086,.042,.016),"bulb")
	D.ball(h,Vector3(0,.096,.018),Vector3(.411,.232,.428),"ochre")
	D.ball(h,Vector3(0,.066,-.11),Vector3(.401,.068,.361),"ochre")
	D.ball(h,Vector3(0,-.079,-.198),Vector3(.042,.051,.041),"palm")
	for s in [-1,1]:
		D.ball(h,Vector3(s*.141,-.021,.001),Vector3(.066,.237,.19),"hair")
		D.ball(h,Vector3(s*.062,-.035,-.19),Vector3(.036,.039,.019),"ink")
		D.rod(h,Vector3(s*.093,.005,-.186),Vector3(s*.039,.011,-.189),.01,"hair")
	D.rod(h,Vector3(-.042,-.126,-.181),Vector3(.042,-.126,-.181),.006,"wine")

func pilot() -> void:
	var n := machine
	D.contact(n,Vector3.ZERO,Vector2(2.4,2.1))
	D.box(n,Vector3(0,1.01,0),Vector3(.94,.68,1.29),"iron")
	D.box(n,Vector3(0,1.11,0),Vector3(.995,.34,1.32),"ochre")
	for s in [-1,1]:
		for z in [-.46,.46]:
			var leg := D.pivot(n,Vector3(.42*s,.93,z))
			struts.append(leg)
			var knee := Vector3(.26*s,-.376,signf(z)*.195)
			var heel := Vector3(.196*s,-.803,signf(z)*.184)
			D.rod(leg,Vector3.ZERO,knee,.171,"iron")
			D.rod(leg,knee,heel,.12,"brass")
			D.ball(leg,knee,Vector3.ONE*.356,"sea")
			D.rod(leg,knee,knee+Vector3.RIGHT*s*.19,.112,"gilt")
			D.box(leg,heel,Vector3(.32,.23,.47),"iron")
			D.box(leg,heel+Vector3.DOWN*.058,Vector3(.33,.062,.48),"coal")
		D.box(n,Vector3(.521*s,1.224,0),Vector3(.11,.23,1.16),"sea")
		D.sign_text(n,Vector3(.58*s,1.23,0),"PILOT • 04",.108,"bulb",s*PI/2)
		D.rod(n,Vector3(.36*s,1.27,.4),Vector3(.36*s,2.07,-.16),.074,"brass")
		D.rod(n,Vector3(.36*s,2.07,-.16),Vector3(.36*s,1.26,-.32),.072,"iron")
		D.disc(n,Vector3(.26*s,1.47,.37),.19,.47,"brass",Vector3(PI/2,0,0))
	D.rod(n,Vector3(-.43,2.07,-.16),Vector3(.43,2.07,-.16),.115,"jade")
	D.box(n,Vector3(0,1.78,-.43),Vector3(.659,.41,.42),"sea")
	D.box(n,Vector3(0,1.78,-.65),Vector3(.575,.29,.047),"brass")
	beacon = D.box(n,Vector3(0,1.78,-.692),Vector3(.472,.202,.059),"neon")
	for x in [-.157,0.,.157]: D.box(n,Vector3(x,1.78,-.728),Vector3(.022,.201,.023),"iron")
	for j in 6:
		D.box(n,Vector3(0,.87+j*.062,.674),Vector3(.77,.023,.056),"coal")
	D.lamp(n,Vector3(0,1.83,-.93),"7af1de",1.3,3.)

func follow(story: Chapter,dt: float) -> void:
	var distance := story.escort
	position.z = 12.31-distance
	var walking := absf(distance-previous)>.0001
	previous = distance
	phase += dt*(7.6 if walking else 1.7)
	runner.rotation.y = lerp_angle(runner.rotation.y,PI if distance<=0. or story.rescued else 0.,minf(1.,dt*5.5))
	machine.rotation.y = runner.rotation.y
	runner.position.y = .022*absf(sin(phase))
	machine.position.y = .028*absf(cos(phase))
	for j in 2: legs[j].rotation.x = (.43 if walking else .025)*sin(phase+j*PI)
	for j in 4: struts[j].rotation.x = (.235 if walking else .018)*sin(phase+j%2*PI)
	beacon.material_override = D.material("alarm" if story.blocked else "neon")
