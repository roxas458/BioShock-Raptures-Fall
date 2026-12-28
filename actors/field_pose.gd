extends RefCounted
## Remote body pose. Targets are local to the skeleton so slopes, network
## interpolation and changing character scale never pull the hands apart.
const D := preload("res://world/deco.gd")
const RANGE := Viewmodel.REACH
var precision := 0.
var drum: Node3D
var pump: Node3D
var shell: Node3D
var loading_pose:=0.
var flare: Node3D
var casting := 0.
var flash := 0.
var extras: Node3D
var fitted := -1
var drum_home := Vector3.ZERO

func equip(r: Node3D,id: int) -> void:
	if r.gun:
		r.gun.visible=false
		r.gun.queue_free()
	r.gun=null
	r.muzzle=null
	drum=null
	pump=null
	shell=null
	loading_pose=0.
	flare=null
	extras=null
	fitted=-1
	r.gun_id=id
	if id<0: return
	r.gun=Viewmodel.weapon_mesh(r if id>0 else r.grip,id)
	if id==0:
		r.gun.position=Vector3(-.018,-.133,-.061)
		r.gun.rotation.x=-.67
		return
	drum=r.gun.get_node_or_null("Cylinder")
	pump=r.gun.get_node_or_null("Forearm")
	shell=r.gun.get_node_or_null("Shell")
	if drum:
		drum_home=drum.position
	r.muzzle=D.pivot(r.gun,Vector3(0,.083,-RANGE[id]-.012))
	flare=D.pivot(r.muzzle)
	for i in 5:
		var ray:=D.pivot(flare,Vector3.ZERO)
		ray.rotation.z=i*TAU/5.
		D.draw(ray,Vector3(0,.027,-.085),Vector3(.028,.22,.036),"flame","cone",Vector3(-1.16,0,0))
	D.ball(flare,Vector3(0,0,-.055),Vector3(.105,.105,.23),"bulb")
	D.batch(flare)
	flare.visible=false

func fittings(r: Node3D,id: int,mask: int) -> void:
	if not r.muzzle or fitted==mask: return
	fitted=mask
	r.muzzle.position.z=-RANGE[id]-(.081 if mask&4 else .012)
	if is_instance_valid(extras): extras.queue_free()
	if mask:
		extras=Viewmodel.mount(r.gun,id,mask)
		D.batch(extras)

func fire() -> void:
	flash=.084
	if flare:
		flare.visible=true
		flare.rotation.z+=1.38

static func reach(s: Skeleton3D,chest: Transform3D,arm: int,to: Vector3,pole: Vector3,hand: Quaternion) -> void:
	var shoulder:=chest*s.get_bone_rest(arm).origin
	var fore:=s.get_bone_rest(arm+1).origin
	var wrist:=s.get_bone_rest(arm+2).origin
	var direction:=shoulder.direction_to(to)
	var distance:=clampf(shoulder.distance_to(to),.08,fore.length()+wrist.length()-.001)
	var projection:=(fore.length_squared()-wrist.length_squared()+distance*distance)/(2.*distance)
	var elbow:=direction*projection+pole.slide(direction).normalized()*sqrt(maxf(0.,fore.length_squared()-projection*projection))
	var upper:=Quaternion(fore.normalized(),elbow.normalized())
	var lower:=Quaternion(wrist.normalized(),(direction*distance-elbow).normalized())
	s.set_bone_pose_rotation(arm,chest.basis.get_rotation_quaternion().inverse()*upper)
	s.set_bone_pose_rotation(arm+1,upper.inverse()*lower)
	s.set_bone_pose_rotation(arm+2,lower.inverse()*hand)

func pose(r: Node3D,dt: float,angle: float,aim: bool,remaining: float,down: bool) -> void:
	precision=move_toward(precision,1. if aim else 0.,dt*6.)
	casting=move_toward(casting,0.,dt*2.35)
	flash=maxf(0.,flash-dt)
	if not r.gun: return
	r.gun.visible=not down
	if r.gun_id<=0 or down: return
	flare.visible=flash>0.
	flare.scale=Vector3.ONE*(.45+flash*6.4)
	var chest: Transform3D=r.bones.get_bone_global_pose(1)
	var pistol: bool=r.gun_id==1
	var reload:=sin(PI*clampf(remaining,0.,1.))
	var fetch:=smoothstep(.18,.45,remaining)*(1.-smoothstep(.51,.81,remaining))
	if pump:
		loading_pose=move_toward(loading_pose,1. if remaining>0. else 0.,dt*8.)
		reload=loading_pose
		fetch=smoothstep(.66,.93,remaining)*(1.-smoothstep(.93,1.,remaining))
		Viewmodel.cycle_tube(pump,shell,remaining,sin(PI*smoothstep(.1,.82,r.kick)))
	var cast:=sin(PI*casting)
	var k: float=r.kick*r.kick*Arsenal.KICK[r.gun_id]
	var tilt: float=clampf(angle,-1.23,1.23)-.26*(1.-precision)*(1.-r.kick)-.48*reload-.5*cast+2.25*k
	var forward:=Basis(Vector3.RIGHT,tilt)
	var roll:=.84*reload-.072*(1.-precision)
	var basis:=forward*Basis(Vector3.UP,.23*reload)*Basis(Vector3.BACK,roll)
	var base:=chest*Vector3(.098-.061*precision,.268+.113*precision,.0)
	var pos:=base+forward*Vector3(.013*r.weight,.012*sin(r.step*2.)*r.swing,-(.44 if pistol else .245)+k+.065*reload)
	r.gun.transform=Transform3D(basis,pos)
	var orientation:=basis.get_rotation_quaternion()
	var right:=pos+basis*Vector3(.048,-.061,.09)
	var left:=pos+basis*(Vector3(-.064,-.09,.028) if pistol else Vector3(-.055,-.052,-.212))
	var socket:=Vector3(-.122,.01,-.113) if pistol else Vector3(-.098,-.087,-.216)
	if pump:
		left=pos+basis*Vector3(-.048,-.057,-.327+pump.position.z)
		socket=Vector3(-.061,-.075,-.094)+Vector3(-.054,0.,.068)*remaining
	left=left.lerp(pos+basis*socket,reload)
	left=left.lerp(chest*Vector3(-.2,-.067,-.204),fetch)
	left=left.lerp(chest.origin+Basis(Vector3.RIGHT,angle)*Vector3(-.164,.286,-.539),cast)
	reach(r.bones,chest,13,right,Vector3(.56,-1.,.34),orientation*Quaternion.from_euler(Vector3(1.05,0.,-.18)))
	reach(r.bones,chest,10,left,Vector3(-.62,-1.,.28),orientation*Quaternion.from_euler(Vector3(1.37,.17,.41)))
	if drum:
		if pistol:
			drum.position=drum_home+Vector3.LEFT*.135*reload
			drum.rotation.z=TAU*remaining+.81*r.kick
		else:
			drum.position=drum_home+Vector3(-.04,-.24,.02)*fetch
			drum.visible=fetch<.84

static func uniform(head: Node3D,chest: Node3D,belt: Node3D,slot: int) -> void:
	var colour: String=["sea","wine","ochre","blue"][slot%4]
	var cap:=D.pivot(head)
	D.ball(cap,Vector3(0,.191,-.042),Vector3(.286,.082,.281),"coal")
	D.disc(cap,Vector3(0,.142,-.027),.125,.024,colour)
	for side in [-1,1]:
		D.rod(cap,Vector3(side*.1,.14,-.111),Vector3(0,.128,-.18),.004,"brass")
		D.disc(cap,Vector3(side*.102,.137,-.111),.011,.012,"gilt",Vector3(PI/2,0,0))
		D.box(chest,Vector3(side*.163,.35,-.021),Vector3(.145,.033,.105),"coal",Vector3(0,0,-side*.16))
		for j in slot+1:
			D.box(chest,Vector3(side*(.122+j*.021),.372-j*.003,-.021),Vector3(.011,.009,.099),"gilt")
		D.rod(chest,Vector3(side*.164,.31,.069),Vector3(side*.089,-.082,.141),.022,"hide")
		D.box(belt,Vector3(side*.194,.08,.037),Vector3(.059,.134,.119),"hide")
		D.box(belt,Vector3(side*.197,.139,.037),Vector3(.07,.025,.126),"leather")
		if slot==2:
			for i in 12:
				var p:=Vector3(.037*side,.064,-.124)
				var a:=i*TAU/12
				D.rod(cap,p+Vector3(.028*sin(a),.024*cos(a),0),p+Vector3(.028*sin(a+PI/6),.024*cos(a+PI/6),0),.002,"brass")
			D.rod(cap,Vector3(side*.064,.069,-.119),Vector3(side*.093,.056,-.021),.002,"brass")
	if slot==2: D.rod(cap,Vector3(-.013,.071,-.125),Vector3(.013,.071,-.125),.002,"brass")
	if slot==1:
		for side in [-1,1]:
			D.disc(cap,Vector3(.107*side,.039,0),.053,.052,"hide",Vector3(0,0,PI/2))
			D.disc(cap,Vector3(.134*side,.039,0),.037,.021,"brass",Vector3(0,0,PI/2))
		D.rod(cap,Vector3(.133,.025,-.009),Vector3(.069,-.008,-.15),.005,"iron")
		D.ball(cap,Vector3(.067,-.008,-.15),Vector3(.051,.021,.022),"coal")
	D.batch(cap)
	# Patrol gear seen when following another player.
	D.box(chest,Vector3(.0,.118,.165),Vector3(.26,.253,.107),"hide")
	D.box(chest,Vector3(.0,.161,.223),Vector3(.274,.119,.022),"leather")
	D.box(chest,Vector3(0,.124,.24),Vector3(.187,.065,.016),colour)
	for i in slot+1:
		D.box(chest,Vector3((i-.5*slot)*.035,.124,.252),Vector3(.015,.048,.009),"ivory")
	if slot==0:
		for j in 6:
			D.disc(belt,Vector3(.035*j-.09,.076,.167),.014,.09,"brass")
			D.disc(belt,Vector3(.035*j-.09,.069,.167),.017,.041,"hide")
	elif slot==1:
		D.rod(chest,Vector3(.103,.201,.188),Vector3(.103,.539,.188),.006,"steel")
		for i in 4: D.box(chest,Vector3(0,.033+.011*i,.223),Vector3(.14,.005,.01),"ink")
	elif slot==2:
		D.box(belt,Vector3(.0,.057,.155),Vector3(.23,.129,.065),"ivory")
		for size in [Vector3(.076,.023,.009),Vector3(.023,.076,.009)]: D.box(belt,Vector3(.0,.057,.19),size,"rose")
	else:
		D.disc(belt,Vector3(0,.06,.17),.062,.312,"patina",Vector3(0,0,PI/2))
		for side in [-1,1]: D.disc(belt,Vector3(.093*side,.06,.17),.068,.022,"brass",Vector3(0,0,PI/2))
