extends Node3D
## Eight pressure cars slide past the station, then branch onto the siding.
const D = preload("res://world/deco.gd")
var cars := Node3D.new()
var local_time := 0.
var previous := -1
var from_x := -29.

func _ready() -> void:
	position = Vector3(0,-.18,-16.24)
	var line := D.pivot(self)
	for z in [-.74,.74]:
		D.rod(line,Vector3(-42,-1.27,z),Vector3(42,-1.27,z),.14,"iron")
		D.rod(line,Vector3(-42,-1.48,z),Vector3(42,-1.48,z),.078,"neon")
	for i in 39:
		D.box(line,Vector3(-38+i*2,-1.57,0),Vector3(.32,.23,2.52),"iron")
		if i%6==0:
			D.rod(line,Vector3(-38+i*2,-24.,0),Vector3(-38+i*2,-1.77,0),.61,"iron")
	D.batch(line)
	add_child(cars)
	for i in 8:
		var n := D.pivot(cars,Vector3(-7.4*i,0,0))
		D.rod(n,Vector3(-3.3,.32,0),Vector3(3.3,.32,0),1.31,"sea")
		D.rod(n,Vector3(-4.37,.13,0),Vector3(-3.26,.13,0),.73,"iron")
		for x in [-3.24,3.24,-3.02,3.02]:
			D.rod(n,Vector3(x-.049,.32,0),Vector3(x+.049,.32,0),1.36,"brass")
		for y in [-.61,-.39,.18,1.08]:
			D.box(n,Vector3(0,y,1.13),Vector3(6.54,.063,.17),"gilt")
		for j in 5:
			var at := Vector3((j-2)*1.13,.702,1.22)
			D.disc(n,at,.426,.25,"brass",Vector3(PI/2,0,0))
			D.disc(n,at+Vector3.BACK*.13,.346,.042,"bulb" if (j+i)%3!=0 else "ink",Vector3(PI/2,0,0))
			for k in 2:
				D.box(n,at+Vector3.BACK*.17,Vector3(.027,.673,.045),"iron",Vector3(0,0,PI*.5*k))
		D.box(n,Vector3(0,-.19,1.252),Vector3(5.89,.5,.136),"wine")
		D.sign_text(n,Vector3(0,-.18,1.334),"AZURE   •   0%d"%(i+1),.264)
		D.box(n,Vector3(0,-1.,0),Vector3(5.94,.39,1.43),"iron")
		if i==0:
			D.ball(n,Vector3(3.32,.32,0),Vector3(3.6,2.61,2.61),"iron")
			for z in [-.54,.54]:
				D.rod(n,Vector3(4.5,.41,z),Vector3(5.,.41,z),.251,"bulb")
			D.lamp(n,Vector3(4.34,.62,1.47),"ffd471",3.,7.)
		for x in [-2.26,2.26]:
			D.disc(n,Vector3(x,-.81,.87),.45,.35,"iron",Vector3(PI/2,0,0))
			D.disc(n,Vector3(x,-.81,1.06),.32,.07,"brass",Vector3(PI/2,0,0))
	D.batch(cars)
	cars.position.x = from_x
	D.lamp(self,Vector3(0,3.46,3.4),"3bdcde",5.,19.)

func move(stage: int,stamp: float) -> void:
	if stage!=previous:
		previous = stage
		local_time = stamp
		from_x = cars.position.x
	var dt := stamp-local_time
	match stage:
		Chapter.Stage.BRAKE:
			cars.position.x = minf(21.,from_x+dt*5.2)
		Chapter.Stage.SIGNAL:
			cars.position.x = lerpf(from_x,maxf(from_x+3.4,8.),smoothstep(0.,2.55,dt))
		Chapter.Stage.DEPART:
			cars.position.x = lerpf(from_x,23.,smoothstep(0.,3.55,dt))
