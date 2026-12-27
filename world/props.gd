extends RefCounted

const D = preload("res://world/deco.gd")
const NAMES := ["Дорожный чемодан","Медицинская сумка","Барный шкафчик","Кейс электрика","Полевой паёк","Ящик охраны"]
const REWARDS := [
	"Наличные и патроны к револьверу","Аптечка и инъекция ЕВЫ","Тоник и наличные",
	"Две инъекции ЕВЫ","Консервы и бинт","Картечь и винтовочные патроны"]
const PAY := [28,5,17,8,7,10]
var scene: Node3D
var level: Node3D
var rng := RandomNumberGenerator.new()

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
		n.position.y += .34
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

func palm(p: Vector3,scale_factor:=1.) -> void:
	var n := D.pivot(scene,p)
	n.scale = Vector3.ONE*scale_factor
	D.contact(scene,p,Vector2.ONE*1.73*scale_factor)
	D.disc(n,Vector3.UP*.38,.41,.76,"jade")
	for h in [.09,.17,.67,.76]: D.disc(n,Vector3.UP*h,.44,.049,"brass")
	D.disc(n,Vector3.UP*.79,.39,.066,"leather")
	for i in 12:
		var s := D.pivot(n,Vector3.UP*.8,i*2.39)
		var rise := 1.49-i%4*.28
		var b := Vector3(.35,rise,.0)
		D.rod(s,Vector3.ZERO,b,.018,"ochre")
		var last := b
		for j in 4:
			var end := b+Vector3((j+1)*.19,(j+1)*(.18-j*.051),0)
			var leaf := D.ball(s,(last+end)*.5,Vector3(.32,.048,.12+.113*sin(j*1.24)),"2d6549" if i%2 else "577349")
			leaf.rotation.z = atan2(end.y-last.y,.19)
			last = end

func relief(p: Vector3,yaw: float,w: float) -> void:
	var n := D.pivot(scene,p,yaw)
	D.box(n,Vector3.UP*w*.25,Vector3(w,.5*w,.12),"sea")
	for side in [-1,1]:
		for i in 9:
			var a := i*PI/18.
			var tip := Vector3(.45*w*cos(a)*side,.45*w*sin(a),.078)
			var dir := Vector3(-sin(a),side*cos(a),0)
			D.rod(n,Vector3(0,0,.078),tip,.019,"gilt")
			D.rod(n,tip,tip+dir*(.083*w),.034,"brass")
	for j in 7:
		var h := .33-.054*absi(3-j)
		var x := (j-3)*.06*w
		D.box(n,Vector3(x,h*.5*w,.12),Vector3(.057*w,h*w,.11),"patina")
		D.box(n,Vector3(x,h*.5*w,.19),Vector3(.009*w,h*w,.031),"bulb" if j%2 else "trim")
	for h in [0.,.5*w]:
		D.box(n,Vector3(0,h,.073),Vector3(w,.087,.19),"brass")

func baggage(p: Vector3,yaw: float) -> void:
	var n := D.pivot(scene,p,yaw)
	D.contact(n,Vector3.ZERO,Vector2(2.18,1.52))
	for x in [-.63,.63]:
		for z in [-.34,.34]:
			D.disc(n,Vector3(x,.13,z),.13,.076,"iron",Vector3(PI*.5,0,0))
		D.disc(n,Vector3(x,.94,0),.033,1.46,"gold")
		D.rod(n,Vector3(x,1.67,0),Vector3(x*.61,1.95,0),.033,"gold")
	D.rod(n,Vector3(-.4,1.95,0),Vector3(.4,1.95,0),.035,"brass")
	D.box(n,Vector3.UP*.28,Vector3(1.59,.12,.87),"gilt")
	for i in 3:
		var b := D.pivot(n,Vector3(.079*sin(i*2.),.503+i*.32,0),i*.19-.13)
		D.box(b,Vector3.ZERO,Vector3(1.07-i*.11,.31,.59),["hide","sea","wine"][i])
		for j in [-1,1]:
			D.box(b,Vector3(j*.29,0,0),Vector3(.052,.32,.6),"brass")
			D.box(b,Vector3(j*.09,0,.33),Vector3(.041,.045,.089),"gold")
		D.box(b,Vector3(0,0,.38),Vector3(.216,.04,.034),"leather")

func linen(p: Vector3,yaw: float,colour: String) -> void:
	var n := D.pivot(scene,p,yaw)
	for x in [-1.17,1.17]:
		D.rod(n,Vector3(x,0,0),Vector3(x,2.24,0),.028,"steel")
		D.box(n,Vector3(x,.12,0),Vector3(.064,.091,.65),"iron")
		D.ball(n,Vector3(x,2.26,0),Vector3.ONE*.111,"gold")
	D.rod(n,Vector3(-1.17,2.19,0),Vector3(1.17,2.19,0),.03,"iron")
	for j in 13:
		var x := (j-6)*.17
		var rot := Vector3(0,.52 if j%2 else -.52,0)
		D.box(n,Vector3(x,1.27,0),Vector3(.201,1.76,.033),colour,rot)
		D.box(n,Vector3(x,.59,0),Vector3(.204,.064,.043),"trim",rot)
