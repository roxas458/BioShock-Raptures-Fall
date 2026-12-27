extends Node3D
## Brass pressure gauge, twin order buttons, a descending canister and a hinged catch.
const D:=preload("res://world/deco.gd")
const Stock:=preload("res://line9/stock.gd")
const FACE:=Vector3(PI*.5,0,0)
const GLOW:=["bulb","alarm","neon","coal","arc"]
var needle: Node3D
var carriage: Node3D
var hatch: Node3D
var pilot: MeshInstance3D
var stripe: MeshInstance3D
var lamp: OmniLight3D
var board: Label3D
var last_phase:=-1
var last_text:=""

func build() -> void:
	var frame:=D.pivot(self)
	D.box(frame,Vector3(0,1.14,0),Vector3(1.48,2.25,.42),"patina")
	D.box(frame,Vector3(0,1.17,.23),Vector3(1.37,2.12,.071),"gilt")
	D.box(frame,Vector3(0,1.17,.272),Vector3(1.316,2.066,.045),"sea")
	for level in 3:
		D.box(frame,Vector3(0,.044+.08*level,.018),Vector3(1.68-.094*level,.084,.625-.048*level),"brass" if level==1 else "iron")
		D.box(frame,Vector3(0,2.21+.068*level,.035),Vector3(1.62-.16*level,.068,.547),"brass" if level==1 else "iron")
	for j in 2:
		var side:=j*2.-1.
		D.disc(frame,Vector3(side*.588,2.52,-.092),.093,4.92,"gilt")
		for height: float in [2.55,3.8,4.84]:
			D.disc(frame,Vector3(side*.588,height,-.092),.125,.129,"iron")
			D.disc(frame,Vector3(side*.588,height+.041,-.092),.132,.026,"brass")
		for k in 3:
			var px:=(.7+k*.042)*side
			D.disc(frame,Vector3(px,1.18,.167),.028,1.91-.17*k,"brass" if k!=1 else "steel")
		var x:=side*.337
		D.box(frame,Vector3(x,1.316,.325),Vector3(.621,.338,.064),"brass")
		D.box(frame,Vector3(x,1.316,.361),Vector3(.575,.293,.034),"wine" if j==0 else "ink")
		D.sign_text(frame,Vector3(x,1.39,.385),"FIRST AID" if j==0 else "AMMO",.079,"white")
		for k in 2:
			D.disc(frame,Vector3(x,1.231,.391+k*.027),.075-.017*k,.046,"gilt" if k==0 else ("alarm" if j==0 else "neon"),FACE)
		for y: float in [.295,1.073,1.574,2.126]:
			D.ball(frame,Vector3(side*.588,y,.30),Vector3(.052,.052,.025),"brass")
		for k in 4:
			D.box(frame,Vector3((.46+k*.028)*side,1.63+.065*k,.333),Vector3(.235-.04*k,.035,.038),"brass")
	D.disc(frame,Vector3(0,2.37,.185),.326,.187,"brass",FACE)
	D.disc(frame,Vector3(0,2.37,.294),.282,.052,"wine",FACE)
	D.sign_text(frame,Vector3(0,2.401,.333),"9",.31,"bulb")
	D.box(frame,Vector3(0,2.125,.334),Vector3(1.026,.155,.047),"ink")
	D.sign_text(frame,Vector3(0,2.13,.371),"A I R   P O S T",.107)
	# Dial graduation follows the actual delivery clock on the host.
	var dial:=D.pivot(frame,Vector3(0,1.786,.297))
	for i in 3:
		D.disc(dial,Vector3(0,0,.026*i),.26-i*.022,.051,["brass","coal","ivory"][i],FACE)
	for j in 21:
		var a:=lerpf(-2.2,2.2,j/20.)
		var dir:=Vector3(sin(a),cos(a),0)
		D.rod(dial,dir*(.142 if j%5==0 else .166)+Vector3.BACK*.081,dir*.198+Vector3.BACK*.081,.005,"rose" if j>=16 else "ink")
	D.disc(dial,Vector3.BACK*.106,.034,.022,"iron",FACE)
	D.box(frame,Vector3(0,.782,.312),Vector3(1.095,.504,.077),"brass")
	D.box(frame,Vector3(0,.782,.358),Vector3(1.026,.436,.041),"ink")
	D.box(frame,Vector3(0,.554,.408),Vector3(1.1,.063,.323),"brass")
	for j in 11:
		D.box(frame,Vector3(.061*(j-5),.38,.321),Vector3(.023,.132,.043),"iron")
	D.batch(frame)
	needle=D.pivot(self,Vector3(0,1.786,.396))
	D.box(needle,Vector3.UP*.075,Vector3(.014,.184,.01),"rose")
	pilot=D.ball(self,Vector3(.49,1.93,.36),Vector3(.111,.111,.072),"bulb")
	board=D.sign_text(self,Vector3(0,1.02,.428),"",.063,"white")
	carriage=D.pivot(self,Vector3(0,.743,.441))
	var axle:=Vector3(0,0,PI*.5)
	D.disc(carriage,Vector3.ZERO,.121,.81,"ivory",axle)
	stripe=D.disc(carriage,Vector3.ZERO,.123,.23,"wine",axle)
	for side: int in [-1,1]:
		D.disc(carriage,Vector3.RIGHT*.362*side,.138,.093,"brass",axle)
		D.disc(carriage,Vector3.RIGHT*.291*side,.127,.027,"leather",axle)
	hatch=D.pivot(self,Vector3(0,.93,.493))
	D.box(hatch,Vector3(0,-.17,0),Vector3(.998,.34,.039),"patina")
	for j in 4: D.box(hatch,Vector3(0,-.069-j*.067,.026),Vector3(.788,.018,.012),"brass")
	lamp=D.lamp(self,Vector3(.08,1.66,1.09),"ffb867",1.33,2.82)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=12.
	lamp.distance_fade_length=6.
	lamp.light_specular=.47
	refresh({},0.,false)

func refresh(record: Dictionary,now: float,audible: bool) -> void:
	var phase:=Stock.phase(record,now)
	var busy:=phase==Stock.Phase.IN_TRANSIT
	var full:=phase==Stock.Phase.DELIVERED
	var rest:=phase==Stock.Phase.RECHARGING
	if phase!=last_phase:
		if full and last_phase==Stock.Phase.IN_TRANSIT and audible: Audio.play("bell",global_position+Vector3.UP)
		last_phase=phase
		pilot.material_override=D.material(GLOW[phase])
		lamp.light_color=Color("74efdc" if full else ("ea6a38" if busy else "ffc980"))
	var progress:=1.-clampf((record.eta-now)/Stock.TRAVEL,0.,1.) if busy else float(full)
	needle.rotation.z=lerpf(2.2,-2.2,progress)
	lamp.light_energy=(1.03+.29*sin(now*7.)) if busy else (.33 if rest else 1.3)
	carriage.visible=full
	if full:
		carriage.position.y=.743+.081*(1.-smoothstep(0.,.26,now-record.eta))
		stripe.material_override=D.material("wine" if record.side==0 else "sea")
	hatch.rotation.x=-1.52*smoothstep(.0,.32,now-record.eta) if full else 0.
	var label:="COMPLIMENTARY"
	if full: label="COLLECT"
	elif busy: label="IN TRANSIT   %02d" % ceili(record.eta-now)
	elif rest: label="COOLING   %02d" % ceili(record.next-now)
	elif phase==Stock.Phase.FOR_SALE: label="$ %02d" % Stock.FEE
	if label!=last_text:
		last_text=label
		board.text=label
