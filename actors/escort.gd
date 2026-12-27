extends Node3D
## May carries the evacuation register. Pilot is a four-legged salvage winch.
const D = preload("res://world/deco.gd")
var runner := Node3D.new()
var machine := Node3D.new()
var child := Rig.new()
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
	runner.add_child(child)
	child.build(4,false,true)
	child.scale = Vector3(.74,.77,.74)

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

func idle(dt: float,helped: bool) -> void:
	child.pose(dt,0.,false,false,-1)
	phase += dt
	machine.position.y = .028*absf(cos(phase))
	beacon.material_override = D.material("neon" if helped else "bulb")
