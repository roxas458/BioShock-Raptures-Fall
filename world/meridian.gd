class_name Meridian
extends Node3D

const EXTERIOR := preload("res://world/abyss.gd")
const POSTER := preload("res://assets/art/bills.png")
const WARM := "ffbc6d"
const COOL := "65efed"
const D = preload("res://world/deco.gd")
var zone := 0
var plan := FloorPlan.new()
var scenery := Node3D.new()
var shell := StaticBody3D.new()
var doors: Array[StaticBody3D] = []
var opened := [false,false,false]
var things: Array[Dictionary] = []
var crates: Array[RigidBody3D] = []
var taken := 0
var emergency: Array[OmniLight3D] = []
var power_lamp: OmniLight3D
var exploded := false
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 31121958
	add_child(scenery)
	add_child(shell)
	environment()
	walls()
	ballroom()
	flat()
	wings()
	inventory()
	preload("res://world/props.gd").new().arrange(self)
	plan.navigation(self)
	D.batch(scenery)

func environment() -> void:
	var w := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("08262f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("769397")
	env.ambient_light_energy = .227
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = Prefs.brightness*.0107
	env.fog_enabled = true
	env.fog_light_color = Color("0d2226")
	env.fog_density = .013
	env.fog_sky_affect = .4
	env.glow_enabled = Prefs.glow
	env.glow_intensity = .7
	env.glow_bloom = .037
	env.glow_hdr_threshold = 1.4
	w.environment = env
	add_child(w)
	var abyss := EXTERIOR.new()
	abyss.meridian = zone==0
	add_child(abyss)

func block(p: Vector3,d: Vector3,col: String) -> void:
	if col!="": D.box(scenery,p,d,col)
	D.collider(shell,p,d)
	plan.obstruct(p,d)

func wall(a: float,b: float,z: float,side:=false,h:=5.0) -> void:
	var x := (a+b)*.5
	var len_m := b-a
	var n := D.pivot(scenery,Vector3(z,0,x) if side else Vector3(x,0,z),-PI/2 if side else 0.0)
	var pos := n.position + Vector3.UP*h*.5
	var dim := Vector3(.25,h,len_m) if side else Vector3(len_m,h,.25)
	block(pos,dim,"damask")
	for pair: Array in [[.15,.3,"iron"],[.38,.05,"gold"],[.85,.88,"wood"],[1.32,.08,"gilt"],[1.42,.022,"gold"],[h-.48,.16,"iron"],[h-.37,.06,"gold"],[h-.14,.27,"wood"]]:
		D.box(n,Vector3(0,pair[0],0),Vector3(len_m,pair[1],.32),pair[2])
	var count := ceili(len_m/3.6)
	for i in count:
		var mid := (i+.5)*len_m/count-len_m*.5
		var span := len_m/count-.32
		for m in [-1,1]:
			D.box(n,Vector3(mid+span*.5*m,h*.5+.02,0),Vector3(.034,h-1.08,.29),"trim")
		for y in [1.65,h-.74]:
			D.box(n,Vector3(mid,y,0),Vector3(span,.036,.29),"trim")
		column(n,Vector3(mid-span*.5-.16,0,0),h,.62)

func column(root: Node3D,p: Vector3,h: float,s:=1.) -> void:
	var n := D.pivot(root,p)
	D.box(n,Vector3(0,h*.5,0),Vector3(.52*s,h,.54*s),"iron")
	for i in [-1,0,1]:
		D.box(n,Vector3(i*.145*s,h*.5,0),Vector3(.052*s,h,.59*s),"gilt")
	for y in [.18,.47,h-.47,h-.18]:
		D.box(n,Vector3(0,y,0),Vector3(.69*s,.26,.7*s),"wood")
		D.box(n,Vector3(0,y+.116,0),Vector3(.73*s,.043,.74*s),"gold")
	for sign_i in [-1,1]:
		D.box(n,Vector3(0,h*.58,sign_i*.32*s),Vector3(.18*s,.92,.16*s),"bulb")
		for y in [-.48,.48]:
			D.box(n,Vector3(0,h*.58+y,sign_i*.32*s),Vector3(.27*s,.12,.19*s),"brass")

func window(p: Vector3,yaw: float,w: float,h: float) -> void:
	var n := D.pivot(scenery,p,yaw)
	var size := Vector3(.26,h,w) if absf(sin(yaw))>.5 else Vector3(w,h,.26)
	block(p+Vector3.UP*h*.5,size,"")
	for height in [.25,.55,h-.25,h-.52]:
		D.box(n,Vector3(0,height,0),Vector3(w,.45,.52),"iron")
		D.box(n,Vector3(0,height+.2,.27),Vector3(w,.038,.06),"brass")
	var bays := ceili(w/3.7)
	for i in bays+1:
		var x := (float(i)/bays-.5)*w
		column(n,Vector3(x,0,0),h,.94)
		for s in [-1,1]:
			D.rod(n,Vector3(x,h-2,0),Vector3(x+s*1.14,h-.5,0),.074,"brass")
			D.rod(n,Vector3(x,h-1.4,0),Vector3(x+s*.73,h-.5,0),.083,"iron")
	D.rod(n,Vector3(-w*.5,1.16,.33),Vector3(w*.5,1.16,.33),.047,"brass")
	for i in range(-1,2):
		D.lamp(n,Vector3(w*i*.32,2.4,.74),COOL,.79,5.5)
	particles(n,Vector3(0,.5,-.15),w)

func particles(n: Node3D,p: Vector3,w: float) -> void:
	if DisplayServer.get_name()=="headless": return
	var bubbles := CPUParticles3D.new()
	bubbles.amount = int(w*5)
	bubbles.lifetime = 5
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bubbles.emission_box_extents = Vector3(w*.48,.18,.15)
	bubbles.gravity = Vector3(.09,.31,0)
	bubbles.direction = Vector3.UP
	bubbles.initial_velocity_min = .32
	bubbles.initial_velocity_max = .95
	bubbles.scale_amount_min = .008
	bubbles.scale_amount_max = .033
	bubbles.mesh = D.models["ball:neon"] if D.models.has("ball:neon") else SphereMesh.new()
	bubbles.preprocess = 3
	n.add_child(bubbles)
	bubbles.position = p

func portal(p: Vector3,yaw: float,title: String,id: int,width:=3.6,h:=5.) -> void:
	var n := D.pivot(scenery,p,yaw)
	for s in [-1,1]:
		column(n,Vector3(s*width*.5,0,0),h)
		for j in 3:
			D.box(n,Vector3(s*(width*.5-.17*j),3.12+j*.14,0),Vector3(.55,.22,.52),"brass")
	D.box(n,Vector3(0,3.3+(h-3.3)*.5,0),Vector3(width,h-3.3,.33),"wood")
	D.box(n,Vector3(0,3.76,0),Vector3(width+.24,.88,.55),"iron")
	for y in [3.34,4.17]:
		D.box(n,Vector3(0,y,0),Vector3(width+.46,.064,.61),"gold")
	for side in [-1,1]:
		D.sign_text(n,Vector3(0,3.77,side*.30),title,.31,"bulb",PI if side<0 else 0.)
	if id<0: return
	var gate := StaticBody3D.new()
	add_child(gate)
	gate.position = p
	gate.rotation.y = yaw
	doors.append(gate)
	D.collider(gate,Vector3(0,1.65,0),Vector3(width,3.3,.26))
	for s in [-1,1]:
		var leaf := D.pivot(gate,Vector3(width*.25*s,0,0))
		D.box(leaf,Vector3(0,1.64,0),Vector3(width*.49,3.28,.21),"wood")
		D.box(leaf,Vector3(0,1.68,0),Vector3(width*.36,2.76,.23),"sea")
		for j in 5:
			D.box(leaf,Vector3((j-2)*.195,1.72,0),Vector3(.038,2.68-.26*absi(j-2),.265),"gilt")
		for a in [PI*.25,-PI*.25]:
			D.box(leaf,Vector3(0,1.67,0),Vector3(.66,.66,.29),"brass",Vector3(0,0,a))
			D.box(leaf,Vector3(0,1.67,0),Vector3(.5,.5,.30),"iron",Vector3(0,0,a))
		D.box(leaf,Vector3(0,1.67,0),Vector3(.16,.16,.32),"bulb",Vector3(0,0,.785))
	feature(p+Vector3.UP*1.44,"door",title,id)

func walls() -> void:
	for room: Rect2 in FloorPlan.ROOMS:
		block(Vector3(room.get_center().x,-.17,room.get_center().y),Vector3(room.size.x,.34,room.size.y),"tile")
		var h := 7.5 if room.position.y==-12 else 5.0
		block(Vector3(room.get_center().x,h+.15,room.get_center().y),Vector3(room.size.x,.3,room.size.y),"wood")
		for k in [-1,1]:
			D.box(scenery,Vector3(room.get_center().x+k*room.size.x*.37,h-.08,room.get_center().y),Vector3(.21,.21,room.size.y),"gilt")
	wall(-5,5,20)
	window(Vector3(-5,0,15),PI/2,10,5)
	wall(10,20,5,true)
	wall(-15,-1.8,10)
	wall(1.8,15,10)
	wall(-15,-2.5,4)
	wall(2.5,15,4)
	window(Vector3(15,0,7),-PI/2,6,5)
	window(Vector3(-15,0,7),PI/2,6,5)
	window(Vector3(0,0,-12),0,22,7.5)
	D.box(scenery,Vector3(0,6.25,4),Vector3(22,2.5,.4),"damask")
	for s in [-1,1]:
		wall(-12,-5.8,11*s,true,7.5)
		wall(-2.2,4,11*s,true,7.5)
		for z in [-10,2]:
			wall(mini(11*s,22*s),maxi(11*s,22*s),z)
		wall(-10,2,22*s,true)
	portal(Vector3(0,0,10),0,"ГАЛЕРЕЯ",0)
	portal(Vector3(-11,0,-4),PI/2,"ЩИТОВАЯ",1,3.6,7.5)
	portal(Vector3(11,0,-4),-PI/2,"УБЕЖИЩЕ",2,3.6,7.5)
	portal(Vector3(0,0,4),0,"М Е Р И Д И А Н",-1,5.)

func poster(p: Vector3,yaw: float,w:=1.52,design:=2) -> void:
	var n := D.pivot(scenery,p,yaw)
	D.box(n,Vector3.ZERO,Vector3(w+.16,w*1.5+.16,.095),"brass")
	D.box(n,Vector3(0,0,.053),Vector3(w+.072,w*1.5+.072,.013),"ink")
	var paper := Sprite3D.new()
	n.add_child(paper)
	paper.position.z = .065
	paper.texture = POSTER
	paper.transparent = false
	paper.double_sided = false
	paper.region_enabled = true
	paper.region_rect = Rect2((design%2)*512,(design/2)*768,512,768)
	paper.modulate = Color(.8,.71,.58)
	paper.pixel_size = w/512
	var top := w*.75+.18
	D.box(n,Vector3(0,top,.16),Vector3(w*.58,.091,.31),"iron")
	D.box(n,Vector3(0,top-.041,.27),Vector3(w*.52,.056,.084),"bulb")
	D.lamp(n,Vector3(0,top-.15,.67),WARM,.66,2.4)

func chandelier(p: Vector3,scale_factor: float) -> void:
	var n := D.pivot(scenery,p)
	n.scale = Vector3.ONE*scale_factor
	D.disc(n,Vector3(0,-.37,0),.06,1.15,"gold")
	for i in 3:
		var rad := 1.13-.28*i
		var y := -.97-.34*i
		D.disc(n,Vector3(0,y,0),rad,.28,"bulb")
		for offset in [-.135,.135]:
			D.disc(n,Vector3(0,y+offset,0),rad+.04,.07,"brass")
		for j in 20:
			var a := j*TAU/20
			var x := rad*sin(a)
			var z := rad*cos(a)
			D.disc(n,Vector3(x,y,z),.044,.44,"trim")
			if i==0 and j%2==0:
				D.rod(n,Vector3(x,y,z),Vector3(0,-.25,0),.026,"gilt")
				D.ball(n,Vector3(x,y-.31,z),Vector3(.105,.32,.105),"bulb")
	D.lamp(n,Vector3(0,-2.1,0),"ffac53",2.98,8.35,scale_factor>1 or (zone==0 and p.x==0))

func table(p: Vector3) -> void:
	D.contact(scenery,p,Vector2(2.84,2.84))
	var n := D.pivot(scenery,p)
	block(p+Vector3.UP*.5,Vector3(1.7,1,1.7),"")
	for pair: Array in [[.08,.55,.13,"iron"],[.17,.36,.13,"gold"],[.53,.14,.78,"trim"],[.94,.97,.17,"wood"],[1.035,.99,.035,"gold"],[1.06,.96,.04,"ivory"]]:
		D.disc(n,Vector3(0,pair[0],0),pair[1],pair[2],pair[3])
	for j in range(5):
		var a := j*TAU/5.0
		var stem := Vector3(.61*sin(a),1.09,.61*cos(a))
		D.disc(n,stem,.19,.021,"white")
		var glass := stem*.68+Vector3.UP*.35
		D.disc(n,glass+Vector3.UP*.075,.013,.15,"gold")
		D.disc(n,glass+Vector3.UP*.17,.052,.11,"brass")
	D.disc(n,Vector3(0,1.26,0),.095,.36,"jade")
	D.disc(n,Vector3(0,1.36,0),.05,.44,"gold")

func settee(p: Vector3,yaw: float) -> void:
	var n := D.pivot(scenery,p,yaw)
	block(p+Vector3.UP*.52,Vector3(.99,1.04,3) if absf(sin(yaw))>.5 else Vector3(3,1.04,.99),"")
	D.contact(n,Vector3.ZERO,Vector2(4.6,2.21))
	D.box(n,Vector3(0,.34,0),Vector3(3,.33,1),"wood")
	D.box(n,Vector3(0,.46,0),Vector3(3.04,.056,1.03),"gold")
	D.box(n,Vector3(0,.85,-.37),Vector3(3,.91,.26),"wine")
	for i in [-1,0,1]:
		D.ball(n,Vector3(i*.91,.57,.07),Vector3(1.2,.35,1.07),"rose")
		D.ball(n,Vector3(i*.91,.94,-.25),Vector3(1.2,1.09,.43),"rose")
		D.ball(n,Vector3(i*.91,.94,-.028),Vector3.ONE*.062,"gold")
	for i in [-1,1]:
		D.rod(n,Vector3(i*1.41,.84,.39),Vector3(i*1.41,.84,-.38),.2,"wine")
		D.disc(n,Vector3(i*1.41,.84,.4),.15,.05,"brass",Vector3(PI/2,0,0))

func flat() -> void:
	chandelier(Vector3(0,5,14),.81)
	poster(Vector3(3.45,2.5,10.22),0,1.32)
	settee(Vector3(4.21,0,14.4),-PI/2)
	settee(Vector3(-4,0,6.99),PI/2)
	table(Vector3(-2.93,0,12.49))
	D.box(scenery,Vector3(0,.009,14.6),Vector3(3.5,.017,9),"rug")
	for s in [-1,1]:
		D.box(scenery,Vector3(1.69*s,.019,14.6),Vector3(.05,.01,9),"gold")
		poster(Vector3(5.9*s,2.53,4.21),0,1.52,0 if s<0 else 3)
		chandelier(Vector3(s*7,5,7),.64)
	D.lamp(scenery,Vector3(0,3.5,6.65),WARM,2.6,6)
	block(Vector3(2.7,.3,18.42),Vector3(2.9,.56,2.49),"wood")
	D.box(scenery,Vector3(2.7,.64,18.42),Vector3(2.88,.21,2.47),"ivory")
	D.box(scenery,Vector3(2.7,.76,18),Vector3(2.9,.085,1.68),"jade")
	for i in [2,3.3]: D.ball(scenery,Vector3(i,.85,19.1),Vector3(1.27,.26,.62),"white")
	D.sign_text(scenery,Vector3(-3.4,2.1,10.19),"№  1 0 1",.33)
	D.box(scenery,Vector3(-3.36,2.94,10.19),Vector3(2.35,.49,.038),"ink")
	for y in [2.72,3.16]: D.box(scenery,Vector3(-3.36,y,10.22),Vector3(2.34,.023,.02),"gold")
	D.sign_text(scenery,Vector3(-3.36,2.94,10.23),"ОХРАНА РАЙАНА",.164)

func ballroom() -> void:
	chandelier(Vector3(0,7.5,-4),1.48)
	for s in [-1,1]:
		for z in [-7.8,-.25]:
			table(Vector3(5.92*s,0,z))
		settee(Vector3(s*9.98,0,-8),-s*PI/2)
		poster(Vector3(8.83*s,2.77,3.8),PI,1.81,2 if s>0 else 0)
		D.lamp(scenery,Vector3(8*s,3,-4),WARM,2.3,6.6)
		for i in 5:
			var base := Vector3(4.4*s,0,-9.6)
			var top := base+Vector3(rng.randf_range(-.74,.74),rng.randf_range(2.4,4.23),rng.randf_range(-.5,.5))
			D.rod(scenery,base,top,.009,"ivory")
			D.ball(scenery,top,Vector3(.61,.74,.61),["brass","rose","gold","jade","wine"][i])
	for row in [-9.63,.65]:
		for i in 32:
			var x := i*.65-10.4
			var a := Vector3(x,4.35+x*x*.018,row)
			var b := Vector3(x+.65,4.35+(x+.65)*(x+.65)*.018,row)
			D.rod(scenery,a,b,.023,"iron")
			D.ball(scenery,a,Vector3(.098,.18,.098),"bulb")
			if i%2==0:
				D.draw(scenery,a+Vector3(.3,-.24,0),Vector3(.42,.54,.06),"rose" if i%4==0 else "gold","cone",Vector3(PI,0,0))
	for i in 440:
		var pos := Vector3(rng.randf_range(-8,8),.025,rng.randf_range(-9.8,3.4))
		D.box(scenery,pos,Vector3(.052,.008,.113),["gold","rose","jade","ivory"][i%4],Vector3(0,i,0))
	for n in 4:
		var angle := n*PI/4
		for s in [-1,1]:
			D.box(scenery,Vector3(0,.01,-4)+Vector3(s*3,0,0).rotated(Vector3.UP,angle),Vector3(.057,.014,2.51),"gilt",Vector3(0,angle,0))
	D.box(scenery,Vector3(0,3.64,-9.93),Vector3(6.7,1.11,.16),"sea")
	for y in [3.1,4.18]: D.box(scenery,Vector3(0,y,-9.93),Vector3(6.9,.05,.22),"gold")
	D.sign_text(scenery,Vector3(0,3.66,-9.82),"С НОВЫМ   1 9 5 9   ГОДОМ",.42)
	# The relay beneath the banner.
	var base := Vector3(0,0,-9.15)
	block(base+Vector3.UP*.55,Vector3(2.4,1.1,1),"wood")
	D.box(scenery,base+Vector3.UP*1.1,Vector3(2.5,.073,1.04),"brass")
	D.contact(scenery,base,Vector2(4.24,2.31))
	for side in [-1,1]:
		D.box(scenery,base+Vector3(1.11*side,.56,.508),Vector3(.066,1.1,.05),"brass")
		D.box(scenery,base+Vector3(.47*side,.56,.512),Vector3(.88,.81,.047),"sea")
		D.box(scenery,base+Vector3(.47*side,.56,.549),Vector3(.27,.27,.045),"gold",Vector3(0,0,.785))
	for y in [.11,.96]: D.box(scenery,base+Vector3(0,y,.54),Vector3(2.43,.052,.09),"brass")
	var radio := D.pivot(scenery,base+Vector3.UP*1.49)
	D.box(radio,Vector3.ZERO,Vector3(1.02,.68,.59),"iron")
	for i in 8: D.box(radio,Vector3(-.39+i*.055,0,.32),Vector3(.022,.55,.051),"gilt")
	D.rod(radio,Vector3(-.44,.26,-.17),Vector3(-.62,1.01,-.17),.016,"steel")
	for x in [-.47,.47]: D.box(radio,Vector3(x,0,.318),Vector3(.05,.69,.041),"brass")
	for j in 11: D.box(radio,Vector3(.064+.034*j,.058,.341),Vector3(.009,.058 if j%2==0 else .03,.007),"iron")
	D.box(radio,Vector3(.23,.095,.31),Vector3(.41,.19,.04),"neon")
	for x in [.12,.34]: D.disc(radio,Vector3(x,-.15,.33),.081,.11,"brass",Vector3(PI/2,0,0))
	D.lamp(scenery,base+Vector3(0,2.17,.54),COOL,1.41,3.55)
	feature(Vector3(0,1.53,-8.8),"radio","Пульт связи")
	for p in [Vector3(0,2.82,9),Vector3(-10,2.77,-4),Vector3(12,2.94,-4)]:
		emergency.append(D.lamp(scenery,p,"ff3417",0,5))

func wings() -> void:
	for s in [-1,1]:
		chandelier(Vector3(s*16.5,5,-4),.84)
		D.lamp(scenery,Vector3(s*20,3,-4),COOL if s<0 else WARM,2.9,6)
		for k in 6:
			var x: float = s*(12.42+k*1.55)
			if s<0:
				var p := Vector3(x,0,-8.86)
				block(p+Vector3.UP*1.45,Vector3(1.27,2.9,1.31),"")
				D.disc(scenery,p+Vector3.UP*1.45,.65,2.9,"iron")
				for y in [.2,1.93,2.74]:
					D.disc(scenery,p+Vector3.UP*y,.69,.09,"gilt")
				D.disc(scenery,p+Vector3.UP*3.5,.16,2.29,"brass")
				D.rod(scenery,Vector3(x,4.44,-9),Vector3(x,4.44,1),.16,"iron")
			else:
				D.box(scenery,Vector3(x,1.1,-9.44),Vector3(1.38,2.2,.65),"sea")
				D.box(scenery,Vector3(x,1.8,-9.06),Vector3(.92,.13,.06),"gold")
				block(Vector3(x,1.1,-9.44),Vector3(1.38,2.2,.65),"")
	for x in [-21.4,21.4]:
		var dir := signf(x)
		var n := D.pivot(scenery,Vector3(x,0,-4),-dir*PI/2)
		block(n.position+Vector3.UP*1.35,Vector3(.95,2.7,1.81),"")
		D.box(n,Vector3(0,1.35,0),Vector3(1.8,2.7,.9),"iron")
		D.box(n,Vector3(0,1.55,.47),Vector3(1.52,1.84,.07),"brass")
		D.box(n,Vector3(0,1.55,.52),Vector3(1.38,1.71,.07),"coal")
		for i in 5:
			D.disc(n,Vector3(-.46+i*.23,2.1,.58),.061,.12,"alarm" if dir<0 else "neon",Vector3(PI*.5,0,0))
		D.box(n,Vector3(0,1.33,.63),Vector3(.22,.62,.18),"steel",Vector3(.41,0,0))
		D.rod(n,Vector3(-.4,1.61,.78),Vector3(.4,1.61,.78),.083,"red")
		D.sign_text(n,Vector3(0,3.21,.31),"РЕЗЕРВ" if dir<0 else "ШЛЮЗ  03",.38)
		feature(Vector3(x-dir*.79,1.48,-4),"fuse" if dir<0 else "siren","Рубильник" if dir<0 else "Пульт шлюза")
	power_lamp = D.lamp(scenery,Vector3(-20.1,2,-4),"ff321a",1.24,3)
	settee(Vector3(18.8,0,.96),PI)
	poster(Vector3(17,2.5,1.79),PI,1.52,1)
	poster(Vector3(-17,2.5,1.79),PI,1.52,1)
	for s in [-1,1]:
		vendor(Vector3(13.5*s,0,.99))
	for x in [15.8,18.1]:
		block(Vector3(x,.38,-7.11),Vector3(1.91,.73,1.01),"wood")
		D.box(scenery,Vector3(x,.74,-7.11),Vector3(1.99,.062,1.12),"brass")
	D.sign_text(scenery,Vector3(17,3.21,-9.76),"П У Н К Т    С Б О Р А",.4,"neon")

func vendor(base: Vector3) -> void:
	var n := D.pivot(scenery,base,PI)
	block(base+Vector3.UP*1.38,Vector3(1.84,2.76,.94),"")
	D.box(n,Vector3(0,1.38,0),Vector3(1.8,2.76,.86),"iron")
	D.box(n,Vector3(0,1.37,.46),Vector3(1.62,2.46,.11),"wine")
	D.box(n,Vector3(0,1.61,.52),Vector3(1.37,1.61,.1),"brass")
	D.box(n,Vector3(0,1.61,.59),Vector3(1.23,1.49,.08),"sea")
	D.box(n,Vector3(0,.43,.58),Vector3(1.31,.43,.05),"ink")
	for i in 6:
		D.box(n,Vector3(0,1+i*.23,.66),Vector3(.96,.038,.06),"bulb")
	for j in 17:
		var a := PI/16*j
		D.ball(n,Vector3(.81*cos(a),2.52+.81*sin(a),.34),Vector3.ONE*.12,"bulb")
	D.disc(n,Vector3(0,2.53,.39),.72,.47,"brass",Vector3(PI/2,0,0))
	D.disc(n,Vector3(0,2.53,.65),.61,.07,"wine",Vector3(PI/2,0,0))
	D.sign_text(n,Vector3(0,2.56,.72),"$",.78)
	D.lamp(n,Vector3(0,2.4,1.27),WARM,2.03,4.52)
	feature(base+Vector3(0,1.47,-.77),"shop","Торговый автомат")

func feature(p: Vector3,op: String,title: String,id: int=-1,obj: Node3D=null) -> void:
	things.append({"p":p,"op":op,"title":title,"id":id,"obj":obj})

func inventory() -> void:
	supplies([[Vector3(-2.87,.17,15.2),0],[Vector3(2.4,.17,11.27),1],[Vector3(3,.17,7.7),2],[Vector3(-1.22,.17,5.13),6],[Vector3(3.21,.17,-7.87),3],[Vector3(-3.16,.17,-6.54),0],[Vector3(9,.17,-2.36),4],[Vector3(-18,.17,-6.37),5],[Vector3(-17,.17,-2.42),1],[Vector3(15.8,.96,-7.11),0],[Vector3(18.1,.96,-7.11),1],[Vector3(15.52,.17,-2.02),4],[Vector3(19.2,.17,-5.7),6]])
	boxes([Vector3(2,1,13),Vector3(3.4,1,5),Vector3(-3.6,1,-1),Vector3(4,1,-5),Vector3(-13,1,-2),Vector3(13,1,-6)])

func supplies(rows: Array) -> void:
	for row: Array in rows:
		var id: int = row[1]
		var obj := D.pivot(self,row[0])
		D.contact(scenery,Vector3(row[0].x,row[0].y-.169,row[0].z),Vector2(.94,.77))
		feature(row[0],"take",Arsenal.GOODS[id] if id<6 else "Кошелёк  •  25 $",id,obj)
		if id==1:
			D.disc(obj,Vector3.ZERO,.09,.33,"arc")
			D.disc(obj,Vector3(0,.227,0),.044,.096,"iron")
			D.disc(obj,Vector3(0,.31,0),.006,.17,"steel")
			for mark in 5: D.box(obj,Vector3(0,.064-.032*mark,.091),Vector3(.068,.009,.011),"iron")
			for y in [.15,-.15]: D.disc(obj,Vector3(0,y,0),.1,.07,"brass")
		elif id==0:
			D.box(obj,Vector3.ZERO,Vector3(.54,.24,.38),"white")
			D.box(obj,Vector3(0,.022,0),Vector3(.559,.032,.399),"brass")
			for s in [-1,1]:
				D.box(obj,Vector3(.185*s,.024,.2),Vector3(.054,.099,.034),"steel")
				D.rod(obj,Vector3(.093*s,.02,.2),Vector3(.093*s,.02,.25),.013,"brass")
			D.rod(obj,Vector3(-.093,.02,.25),Vector3(.093,.02,.25),.016,"leather")
			for i in 2:
				D.box(obj,Vector3(0,.128,0),Vector3(.09,.016,.28),"red",Vector3(0,i*PI/2,0))
				D.box(obj,Vector3(0,0,.198),Vector3(.068,.21,.014),"red",Vector3(0,0,i*PI/2))
		else:
			D.box(obj,Vector3.ZERO,Vector3(.39,.21,.32),"leather" if id==6 else "jade")
			for i in [-1,1]: D.box(obj,Vector3(i*.13,0,0),Vector3(.032,.24,.34),"gold")
			D.sign_text(obj,Vector3(0,0,.171),"$" if id==6 else str(Arsenal.AMOUNT[id]),.115)

func boxes(points: Array) -> void:
	for p: Vector3 in points:
		var b := RigidBody3D.new()
		b.mass = 3
		b.collision_layer = 8
		b.collision_mask = 15
		b.freeze = not multiplayer.is_server()
		b.continuous_cd = true
		add_child(b)
		b.position = p
		crates.append(b)
		D.collider(b,Vector3.ZERO,Vector3.ONE*.7)
		D.box(b,Vector3.ZERO,Vector3.ONE*.67,"wood")
		for i in [-1,1]:
			D.box(b,Vector3(0,i*.264,0),Vector3(.7,.058,.7),"gilt")
			D.box(b,Vector3(i*.264,0,0),Vector3(.047,.69,.69),"iron")
		D.box(b,Vector3.ZERO,Vector3(.064,.8,.69),"trim",Vector3(0,0,.785))

func door_at(i: int) -> bool:
	return doors[i].position.y>2.42

func _physics_process(dt: float) -> void:
	clock += dt
	for i in doors.size():
		if opened[i] and doors[i].position.y<3.36:
			doors[i].position.y = minf(3.36,doors[i].position.y+dt*4.4)
	if exploded and zone==0:
		for light in emergency: light.light_energy = 1.37+1.3*sin(clock*4.3)
		if opened[2]: power_lamp.light_color = Color(COOL)
	for i in things.size():
		if things[i].has("hinge") and (taken & (1<<i)):
			var lid: Node3D = things[i].hinge
			lid.rotation.x = move_toward(lid.rotation.x,-1.83,dt*4.6)
		var obj: Node3D = things[i].obj
		if obj:
			obj.visible = not (taken & (1<<i))
			obj.rotation.y = sin(clock*1.6+i)*.22

func update_location(_story: Chapter) -> void:
	pass
