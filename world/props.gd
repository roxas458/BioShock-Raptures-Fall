extends RefCounted

const D = preload("res://world/deco.gd")
const CASES := [
	[[-4,18.86,0],[4.15,11.38,1],[9,9.24,2],[-12.6,4.81,3],[-9.15,-.63,2],[9.78,-10.64,1],[-14,-.38,4],[-20.65,-7.11,5],[19.65,-7.8,0]],
	[[2.84,18.55,3],[-2.9,10.22,5],[2.76,3.8,0],[-13,-10.66,4],[-5.37,-3.02,2],[10.78,-10.67,1],[13.2,-3.61,5]],
	[[8,15.95,1],[-9.23,11.39,4],[2.35,6.52,3],[-8.23,1.9,5],[8.95,1.85,0],[-9.64,-8.34,2],[9.5,-8.5,4]],
	[[-10.6,18.2,0],[10,18.23,4],[-3.61,5.07,5],[12.33,1.68,1],[-12.7,-5.64,3],[11.3,-9.6,5],[.86,-10.5,2]]]
const NAMES := ["Дорожный чемодан","Медицинская сумка","Барный шкафчик","Кейс электрика","Полевой паёк","Ящик охраны"]
const REWARDS := [
	"Наличные и патроны к револьверу","Аптечка и инъекция ЕВЫ","Тоник и наличные",
	"Две инъекции ЕВЫ","Консервы и бинт","Картечь и винтовочные патроны"]
const PAY := [28,5,17,8,7,10]
var scene: Node3D
var level: Node3D
var rng := RandomNumberGenerator.new()

func arrange(district: Node3D) -> void:
	level = district
	scene = district.scenery
	rng.seed = 827+district.zone
	for row: Array in CASES[district.zone]:
		case_at(Vector3(row[0],0,row[1]),row[2])
	# All dimensions leave a clear line between doors and objectives.
	match district.zone:
		0: apartments()
		1: platform()
		2: garden()
		3: warehouse()

func case_at(p: Vector3,id: int) -> void:
	var angle := rng.randf_range(-.3,.3)
	var n := D.pivot(scene,p,angle)
	var color: String = ["leather","ivory","wood","sea","jade","iron"][id]
	var lid := D.pivot(level,p,angle)
	var hinge := D.pivot(lid,Vector3(0,.39,-.27))
	D.contact(n,Vector3.ZERO,Vector2(1.81,1.2))
	D.box(n,Vector3(0,.207,0),Vector3(.92,.369,.56),color)
	D.box(n,Vector3(0,.397,0),Vector3(.86,.011,.51),"ink")
	for i in [-1,1]:
		var x: float = i*.31
		D.box(n,Vector3(x,.23,0),Vector3(.074,.36,.579),"brass")
		D.box(n,Vector3(x,.366,.302),Vector3(.12,.127,.046),"gilt")
		D.box(n,Vector3(x,.379,.334),Vector3(.05,.088,.015),"bulb")
		D.box(hinge,Vector3(x,.068,.271),Vector3(.075,.132,.583),"brass")
		D.disc(n,Vector3(x*.66,.41,.026),.089,.059,"bulb")
	D.box(hinge,Vector3(0,.07,.27),Vector3(.93,.108,.572),color)
	D.rod(hinge,Vector3(-.14,.171,.27),Vector3(.14,.171,.27),.018,"leather")
	for i in [-1,1]:
		D.rod(hinge,Vector3(.135*i,.171,.27),Vector3(.135*i,.11,.27),.017,"brass")
	D.box(n,Vector3(0,.227,.284),Vector3(.46,.19,.021),"ink")
	D.sign_text(n,Vector3(0,.23,.297),["CASH","AID","TONIC","EVE","FOOD","AMMO"][id],.086)
	level.feature(p+Vector3.UP*.43,"case",NAMES[id],id)
	level.things.back()["hinge"] = hinge

func chair(p: Vector3,yaw: float,fallen:=false) -> void:
	var n := D.pivot(scene,p,yaw)
	D.contact(scene,p,Vector2(1.33,1.34))
	if fallen:
		n.rotation.z = PI*.45
		n.position.y = .34
	for s in [-1,1]:
		for z in [-.23,.23]:
			var h := .55 if z>0 else 1.18
			D.box(n,Vector3(.243*s,h*.5,z),Vector3(.06,h,.06),"wood")
			D.box(n,Vector3(.243*s,.094,z),Vector3(.071,.058,.068),"brass")
	D.box(n,Vector3(0,.51,0),Vector3(.58,.1,.56),"wood")
	D.box(n,Vector3(0,.59,0),Vector3(.51,.09,.54),"wine")
	D.box(n,Vector3(0,1.11,-.23),Vector3(.58,.19,.07),"wood")
	for i in 5: D.box(n,Vector3((i-2)*.082,.844,-.23),Vector3(.029,.48,.035),"gilt")

func sconce(p: Vector3) -> void:
	var n := D.pivot(scene,p)
	D.contact(n,Vector3.ZERO,Vector2(.94,.94))
	D.disc(n,Vector3.UP*.051,.281,.11,"brass")
	D.disc(n,Vector3.UP*.86,.037,1.68,"brass")
	for j in 4: D.disc(n,Vector3.UP*(.16+j*.07),.134-j*.024,.076,"wood")
	for j in 12:
		var y := 1.52+j*.041
		D.disc(n,Vector3.UP*y,.391-j*.015,.045,"bulb" if j not in [0,11] else "brass")
	for k in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP,k*PI/6)
		D.rod(n,d*.395+Vector3.UP*1.52,d*.233+Vector3.UP*1.99,.01,"brass")
	D.lamp(n,Vector3.UP*1.42,"ff9d39",1.58,4.41)

func shelves(p: Vector3,yaw: float,w: float,drinks:=false) -> void:
	var n := D.pivot(scene,p,yaw)
	var size := Vector3(.69,2.4,w) if absf(sin(yaw))>.5 else Vector3(w,2.4,.69)
	level.block(p+Vector3.UP*1.2,size,"")
	D.box(n,Vector3(0,1.45,-.28),Vector3(w,2.9,.12),"wood")
	for i in [-1,1]:
		D.box(n,Vector3(i*(w/2.-.081),1.48,0),Vector3(.16,2.96,.68),"wood")
		D.box(n,Vector3(i*(w/2.-.081),1.48,.35),Vector3(.041,2.98,.058),"gold")
	for j in 6:
		var y := .12+j*.544
		D.box(n,Vector3.UP*y,Vector3(w,.079,.644),"wood")
		D.box(n,Vector3(0,y,.33),Vector3(w,.019,.027),"gilt")
		if j==5: break
		var x := -.5*w+.33
		while x<w*.5-.31:
			var color: String = ["jade","wine","sea","leather","wood","iron"][rng.randi_range(0,5)]
			if drinks:
				D.disc(n,Vector3(x,y+.194,.11),.075,.306,color)
				D.disc(n,Vector3(x,y+.37,.11),.029,.17,color)
				D.disc(n,Vector3(x,y+.186,.11),.077,.12,"ivory")
				D.disc(n,Vector3(x,y+.445,.11),.035,.056,"brass")
				x += rng.randf_range(.18,.37)
			else:
				var h := rng.randf_range(.27,.44)
				D.box(n,Vector3(x,y+.039+.5*h,.018),Vector3(.112,h,.43),color)
				for k in [.09,.248]: D.box(n,Vector3(x,y+k,.238),Vector3(.101,.014,.026),"gilt")
				x += .12
	D.box(n,Vector3.UP*2.961,Vector3(w+.17,.103,.75),"gilt")
	D.lamp(n,Vector3(0,2.36,.63),"ffa445",1.,3.)

func scatter(p: Vector3,amount: int) -> void:
	for i in amount:
		var at := p+Vector3(rng.randf_range(-1.6,1.6),.036+.0004*i,rng.randf_range(-1,1))
		var n := D.pivot(scene,at,i*2.38)
		if i%4==0:
			D.rod(n,Vector3(0,.064,0),Vector3(.326,.064,0),.064,"jade")
			D.rod(n,Vector3(.32,.064,0),Vector3(.483,.064,0),.027,"jade")
			D.rod(n,Vector3(.081,.064,0),Vector3(.23,.064,0),.066,"ivory")
		else:
			D.box(n,Vector3.ZERO,Vector3(.261,.004,.364),"ivory")
			for j in 7: D.box(n,Vector3(0,.003,j*.034-.133),Vector3(.18,.003,.022 if j==0 else .006),"leather")

func marquee(p: Vector3,yaw: float,title: String,width: float,col: String) -> void:
	var n := D.pivot(scene,p,yaw)
	D.box(n,Vector3.ZERO,Vector3(width,.91,.14),"ink")
	for i in [-1,1]:
		D.box(n,Vector3(0,i*.421,.076),Vector3(width+.18,.042,.041),"brass")
		for j in 3:
			var x: float = i*(width*.5-.17-.145*j)
			D.box(n,Vector3(x,0,.083),Vector3(.03,.61-.144*j,.041),col)
	D.sign_text(n,Vector3(0,.051,.081),title,.352,col)
	D.lamp(n,Vector3(0,0,.61),"e74357" if col=="alarm" else "28d4d7",1.1,3.4)

func apartments() -> void:
	# The duplicated service tags on the table and the ballroom clock.
	for x in [-2.57,-2.36]:
		var tag := D.pivot(scene,Vector3(x,1.116,12.81))
		D.disc(tag,Vector3.ZERO,.106,.019,"brass")
		D.disc(tag,Vector3.UP*.012,.086,.011,"iron")
		D.sign_text(tag,Vector3.UP*.025,"041",.043).rotation.x = -PI/2
	D.box(scene,Vector3(-2.41,1.094,12.87),Vector3(.462,.01,.321),"ivory")
	var clock := D.pivot(scene,Vector3(0,5.25,-9.98))
	for j in 3:
		D.disc(clock,Vector3(0,0,j*.06),1.03-j*.076,.103,["brass","ink","sea"][j],Vector3(PI/2,0,0))
	for j in 12:
		var direction := Vector3.RIGHT.rotated(Vector3.BACK,j*PI/6)
		D.rod(clock,direction*.688+Vector3.BACK*.184,direction*.8+Vector3.BACK*.184,.029,"bulb")
	D.rod(clock,Vector3.BACK*.198,Vector3(-.12,.684,.198),.029,"bulb")
	D.rod(clock,Vector3.BACK*.204,Vector3(.0,.48,.204),.045,"brass")
	for s in [-1,1]:
		for i in 4:
			D.box(clock,Vector3(s*(1.22+i*.25),0,0),Vector3(.12,1.56-i*.37,.12),"brass")
	shelves(Vector3(4.44,0,16.56),-PI/2,1.6)
	shelves(Vector3(-2,0,19.5),PI,2.61,true)
	sconce(Vector3(4.14,0,12.37))
	sconce(Vector3(-4.22,0,10.9))
	chair(Vector3(-2.87,0,13.89),PI)
	chair(Vector3(-1.71,0,11.89),-1.11)
	# Headboard, stitched padding and the two bedposts.
	D.box(scene,Vector3(2.71,1.,19.72),Vector3(3.12,1.75,.19),"wood")
	D.box(scene,Vector3(2.71,1.24,19.61),Vector3(2.86,1.04,.14),"wine")
	for i in 9:
		for j in 3: D.ball(scene,Vector3(1.45+i*.31,.99+j*.26,19.527),Vector3.ONE*.064,"brass")
	for x in [1.15,4.27]:
		D.disc(scene,Vector3(x,1,19.59),.082,2,"wood")
		D.ball(scene,Vector3(x,2.03,19.59),Vector3.ONE*.21,"brass")
	for x in [-12,12]:
		level.poster(Vector3(x,2.48,9.72),PI,1.76,1 if x<0 else 0)
		marquee(Vector3(x*.67,3.35,9.68),PI,"AZURE LINE" if x<0 else "SHELTER",4.1,"neon")
		sconce(Vector3(x*.85,0,4.65))
	scatter(Vector3(3.53,0,7.56),11)
	scatter(Vector3(-2,0,-6),13)
	for s in [-1,1]:
		chair(Vector3(s*5.88,0,-1.7),0,s==1)
		chair(Vector3(s*7.24,0,-7.61),-s*PI/2)
		chair(Vector3(s*4.29,0,-7.66),s*PI/2,s==-1)
		shelves(Vector3(s*10.36,0,1.34),-s*PI/2,3.4,true)
		marquee(Vector3(s*10.55,3.79,1.34),-s*PI/2,"MIDNIGHT BAR",4.7,"alarm")
		level.poster(Vector3(s*10.77,3.29,-8.32),-s*PI/2,2.01,2 if s>0 else 3)
	# Upper service balconies, diegetic depth above the ballroom doors.
	for side in [-1,1]:
		var n := D.pivot(scene,Vector3(9.68*side,4.65,-4),-side*PI/2)
		for y in [-.18,.01,.16,1.17]:
			D.box(n,Vector3(0,y,.49),Vector3(11.57,.097,1.77 if y<.17 else .096),"brass" if y>0 else "wood")
		D.box(n,Vector3(0,1.14,1.32),Vector3(11.5,.094,.084),"brass")
		for j in 39:
			D.rod(n,Vector3(-5.71+j*.3,.16,1.32),Vector3(-5.71+j*.3,1.14,1.32),.025,"gilt")
			if j%4==1:
				D.ball(n,Vector3(-5.71+j*.3,1.21,1.32),Vector3.ONE*.102,"bulb")

func platform() -> void:
	sconce(Vector3(3.15,0,-3.01))
	sconce(Vector3(-3.15,0,-3.01))
	marquee(Vector3(-7.52,3.07,-2.36),PI,"WEST • BRAKE",5.2,"alarm")
	marquee(Vector3(7.52,3.97,-2.36),PI,"EAST • SWITCH",5.2,"neon")
	scatter(Vector3(-8.1,0,-5),10)
	for s in [-1,1]: level.poster(Vector3(s*1.63,2.53,19.74),PI,1.62,0 if s==1 else 1)
	# Weights, platform clocks and a suspended line diagram.
	for s in [-1,1]:
		var n := D.pivot(scene,Vector3(s*5.51,3.66,-11.4))
		D.disc(n,Vector3.ZERO,.96,.26,"brass",Vector3(PI/2,0,0))
		D.disc(n,Vector3.FORWARD*-.139,.87,.047,"ink",Vector3(PI/2,0,0))
		for j in 12:
			var d := Vector3.RIGHT.rotated(Vector3.BACK,j*PI/6)
			D.rod(n,d*.66+Vector3.BACK*.18,d*.804+Vector3.BACK*.18,.026,"bulb")
		for to in [Vector3(.11,.69,.19),Vector3(.04,.5,.19)]:
			D.rod(n,Vector3.BACK*.19,to,.035,"gold")

func garden() -> void:
	marquee(Vector3(0,3.6,19.68),PI,"PURE AIR",4.6,"neon")
	shelves(Vector3(2.58,0,19.41),PI,2.71,true)
	scatter(Vector3(-6,0,-7.9),8)
	for s in [-1,1]:
		for z in [8,0]:
			var n := D.pivot(scene,Vector3(11.26*s,0,z),-s*PI/2)
			D.box(n,Vector3.UP*.47,Vector3(2.86,.94,.71),"iron")
			D.box(n,Vector3.UP*.96,Vector3(2.92,.1,.81),"white")
			level.block(n.position+Vector3.UP*.46,Vector3(.71,.92,2.86),"")
			for j in 6:
				D.disc(n,Vector3(j*.21-.76,1.17,0),.063,.31,"arc" if j==2 else "jade")
				D.disc(n,Vector3(j*.21-.76,1.34,0),.053,.052,"brass")

func warehouse() -> void:
	for s in [-1,1]:
		marquee(Vector3(6.5*s,4.07,-10.17),0,"SEAL" if s<0 else "DEPART",4.1,"alarm" if s<0 else "neon")
		for j in 6:
			var p := Vector3(15.1*s,1.44,7.9+j*1.78)
			D.box(scene,p,Vector3(1.55,2.88,1.62),"iron")
			level.block(p,Vector3(1.55,2.88,1.62),"")
			for y in [1.,-.97]:
				D.box(scene,p+Vector3(0,y,0),Vector3(1.61,.12,1.69),"gilt")
			D.sign_text(scene,p+Vector3(-.79*s,0,0),"0%d"%(j+1),.43,"bulb",-s*PI/2)
	scatter(Vector3(-11,0,2),9)
