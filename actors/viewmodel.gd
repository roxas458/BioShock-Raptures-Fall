class_name Viewmodel
extends Node3D

const D = preload("res://world/deco.gd")
const AXIS := Vector3(PI/2,0,0)
var right: Node3D
var left: Node3D
var gun: Node3D
var spark: MeshInstance3D
var muzzle: OmniLight3D
var fingers: Array[Node3D] = []
var selected := -1
var power := -1
var recoil := 0.0
var casting := 0.0
var gait := 0.0
var swap := 0.0

static func weapon_mesh(root: Node3D,id: int) -> Node3D:
	var g := D.pivot(root)
	if id==0:
		D.box(g,Vector3(0,.081,0),Vector3(.047,.69,.052),"steel")
		D.box(g,Vector3(0,.18,0),Vector3(.052,.31,.021),"rose")
		D.box(g,Vector3(0,.388,0),Vector3(.078,.08,.102),"iron")
		D.disc(g,Vector3(0,.364,0),.04,.061,"brass",Vector3(0,0,PI/2))
		D.box(g,Vector3(0,.49,.032),Vector3(.069,.184,.073),"steel",Vector3(.19,0,0))
		D.box(g,Vector3(0,.57,-.021),Vector3(.081,.059,.188),"iron")
		D.box(g,Vector3(0,.457,-.062),Vector3(.072,.048,.125),"steel")
		for i in 8: D.box(g,Vector3(0,.425+i*.004,-.11+i*.012),Vector3(.076,.053,.006),"iron")
		g.rotation.z = -.21
		g.rotation.x = -.35
		return g
	D.box(g,Vector3(0,-.036,0),Vector3(.061,.244,.079),"iron",Vector3(-.27,0,0))
	D.box(g,Vector3(0,-.053,0),Vector3(.067,.181,.074),"wood",Vector3(-.27,0,0))
	D.box(g,Vector3(0,.063,-.063),Vector3(.071,.077,.171),"iron")
	D.disc(g,Vector3(0,.075,.025),.038,.017,"steel",AXIS)
	D.disc(g,Vector3(0,.075,.036),.029,.009,"iron",AXIS)
	D.box(g,Vector3(0,.093,.042),Vector3(.015,.052,.015),"brass",Vector3(.29,0,0))
	D.box(g,Vector3(0,.113,-.066),Vector3(.048,.019,.212),"steel")
	D.box(g,Vector3(0,.133,.003),Vector3(.044,.018,.032),"brass")
	for s in [-1,1]:
		D.box(g,Vector3(s*.015,.144,.001),Vector3(.008,.015,.029),"steel")
	for i in [-1,1]:
		D.box(g,Vector3(i*.037,.064,-.074),Vector3(.014,.007,.172),"brass")
		D.disc(g,Vector3(i*.033,-.06,.005),.014,.01,"gold",Vector3(0,0,PI/2))
	var end: float = [0,.391,.62,.795,.871][id]
	for j in (2 if id==3 else 1):
		var x := (j*2-1)*.032 if id==3 else 0.
		D.disc(g,Vector3(x,.083,-end*.55),.034,end*.91,"steel",AXIS)
		for z in [-end,-.198,-.23,-end+.052]:
			D.disc(g,Vector3(x,.083,z),.037,.018,"brass" if z!=-end else "iron",AXIS)
	D.box(g,Vector3(0,.125,-end+.025),Vector3(.009,.028,.06),"brass")
	if id==1:
		D.disc(g,Vector3(0,.059,-.111),.065,.128,"steel",AXIS)
		for i in 7:
			var a := i*TAU/7
			D.disc(g,Vector3(.053*cos(a),.059+.053*sin(a),-.107),.014,.092,"iron",AXIS)
		for z in [-.162,-.056]: D.disc(g,Vector3(0,.059,z),.066,.007,"brass",AXIS)
		D.disc(g,Vector3(0,.045,-.265),.016,.181,"iron",AXIS)
	elif id==2:
		D.disc(g,Vector3(0,.019,-.24),.146,.108,"iron",AXIS)
		D.disc(g,Vector3(0,.019,-.231),.117,.132,"brass",AXIS)
		D.disc(g,Vector3(0,.019,-.231),.098,.136,"coal",AXIS)
		for i in 10: D.disc(g,Vector3(0,.083,-.32-.02*i),.044,.009,"iron",AXIS)
	else:
		D.box(g,Vector3(0,.014,-.23),Vector3(.091,.108,.54),"wood")
		D.box(g,Vector3(0,.023,.123),Vector3(.081,.117,.258),"wood",Vector3(.24,0,0))
		for i in 8: D.box(g,Vector3(0,.018,-.275-i*.026),Vector3(.098,.096,.008),"leather")
		if id==4:
			D.disc(g,Vector3(0,.176,-.141),.044,.349,"iron",AXIS)
			for z in [.023,-.291,-.059]:
				D.disc(g,Vector3(0,.176,z),.054,.031,"brass",AXIS)
			D.disc(g,Vector3(0,.176,.041),.045,.017,"sea",AXIS)
			D.rod(g,Vector3(.04,.081,.015),Vector3(.114,.1,.041),.015,"steel")
			D.ball(g,Vector3(.115,.101,.041),Vector3.ONE*.047,"brass")
	return g

func hand(side: int) -> Node3D:
	var n := D.pivot(self)
	var wrist := Vector3(.058*side,-.073,.089)
	D.rod(n,wrist,Vector3(side*.233,-.26,.448),.092,"sea")
	D.rod(n,wrist,Vector3(side*.083,-.099,.137),.095,"ivory")
	D.rod(n,wrist+Vector3(0,-.022,.031),wrist+Vector3(0,-.034,.046),.098,"brass")
	D.ball(n,Vector3(.027*side,-.035,.037),Vector3(.138,.141,.161),"glove")
	for j in 4:
		if side==1:
			D.rod(n,Vector3(.049,.003-j*.03,-.034),Vector3(-.042,.006-j*.03,-.041),.019,"palm")
			D.ball(n,Vector3(-.044,.007-j*.03,-.036),Vector3(.036,.038,.058),"skin")
		else:
			var bone := D.pivot(n,Vector3(-.004-j*.025,.004,.008))
			bone.rotation.z = (j-1)*.19
			fingers.append(bone)
			D.rod(bone,Vector3.ZERO,Vector3(0,.081,-.025),.016,"palm")
			D.ball(bone,Vector3(0,.081,-.025),Vector3.ONE*.033,"palm")
			D.rod(bone,Vector3(0,.081,-.025),Vector3(.015,.106,.007),.014,"skin")
			D.ball(bone,Vector3(.015,.106,.007),Vector3.ONE*.029,"skin")
	D.rod(n,Vector3(-.033*side,-.033,.046),Vector3(-.061*side,.018,-.015),.023,"palm")
	D.ball(n,Vector3(-.061*side,.018,-.015),Vector3.ONE*.046,"palm")
	return n

func _ready() -> void:
	right = hand(1)
	left = hand(-1)
	left.rotation.y = .59
	muzzle = D.lamp(self,Vector3(.19,.035,-.66),"ffaf59",0,3.8)
	scale = Vector3.ONE*.37

func motion(dt: float,id: int,ability: int,speed: float,loading: float,hold: bool) -> void:
	if selected!=id:
		selected = id
		if gun: gun.queue_free()
		gun = weapon_mesh(right,id)
		swap = .38
	if power!=ability:
		power = ability
		if spark: spark.queue_free()
		spark = D.ball(left,Vector3(-.026,.061,.062),Vector3.ONE*.049,Arsenal.GLOW[power])
	recoil = maxf(0,recoil-dt*5.7)
	casting = maxf(0,casting-dt*2.7)
	swap = maxf(0,swap-dt*1.4)
	gait += dt*(1.8+speed*2.86)
	var cycle := .0 if loading<=0 else sin(PI*loading/Arsenal.RELOAD[id])
	var sway := minf(speed*.005,.03)
	var kick := sin(recoil*2.12)
	right.position = Vector3(.285+sin(gait)*sway-.098*cycle,-.253+cos(gait*2)*sway*.56-.14*cycle-swap,-.49+kick*.061)
	right.rotation = Vector3(.13*kick-.35*cycle-swap,.31,-.91*cycle)
	if id==0: right.rotation += Vector3(-kick*1.12,kick*.69,kick*.47)
	var cast := sin(casting*2.36) if not hold else .72
	left.position = Vector3(-.284+cycle*.5,-.5+cast*.247+cycle*.18+sin(gait)*.009,-.38-.12*cast-.12*cycle)
	left.rotation.z = -.29+cycle*.85
	left.visible = hold or cast>.05 or cycle>.05
	spark.visible = cast>.05
	for f in fingers: f.rotation.x = .55*cast-.21
	spark.scale = Vector3.ONE*(.044+.005*sin(gait*3)+cast*.052)
	muzzle.light_energy = (4.5 if id>0 and recoil>.56 else 0.)
