extends Meridian
## Fixed floor plans for the rest of the line, in local station coordinates.
const S = Chapter.Stage
var indicators := {}
var rotors := {}
var flood: Node3D
var lock_lamps: Array[OmniLight3D] = []
var train: Node3D
var team: Node3D
var last_step := -1

func _ready() -> void:
	rng.seed = 31121958+zone
	add_child(scenery)
	add_child(shell)
	plan.rooms.clear()
	environment()
	match zone:
		1: station()
		2: conservatory()
		3: dry_dock()
	preload("res://world/props.gd").new().arrange(self)
	plan.navigation(self)
	D.batch(scenery)

func slab(r: Rect2,h: float,roof:=true) -> void:
	plan.rooms.append(r)
	var p := Vector3(r.get_center().x,0,r.get_center().y)
	var d := Vector3(r.size.x,.32,r.size.y)
	block(p+Vector3.DOWN*.16,d,"tile")
	if roof: block(p+Vector3.UP*(h+.16),d,"wood")
	for s in [-1,1]:
		var edge: Vector3 = p+Vector3.RIGHT*(r.size.x*.5-.28)*s
		D.box(scenery,edge+Vector3.DOWN*1.1,Vector3(.68,2.2,r.size.y),"iron")
		D.box(scenery,edge+Vector3.DOWN*.32,Vector3(.78,.15,r.size.y),"brass")

func inlay(p: Vector3,length: float,w: float,side:=false) -> void:
	var n := D.pivot(scenery,p,PI/2 if side else 0.)
	D.box(n,Vector3.UP*.011,Vector3(w,.018,length),"rug")
	for s in [-1,1]:
		for dx in [.07,.19]:
			D.box(n,Vector3((w*.5-dx)*s,.023,0),Vector3(.032,.009,length),"brass")

func arch(z: float,rad: float,y: float,span: int) -> void:
	for j in span:
		var a := PI*j/span
		var b := PI*(j+1)/span
		var ray := Vector3(cos(a),sin(a),0)
		var other := Vector3(cos(b),sin(b),0)
		var mid := Vector3(0,y,z)
		D.rod(scenery,mid+ray*rad,mid+other*rad,.158,"iron")
		D.rod(scenery,mid+ray*(rad-.16),mid+other*(rad-.16),.048,"brass")

func desk(id: int,title: String,yaw:=0.,wheel:=false) -> void:
	var target: Vector3 = Chapter.TARGETS[id]
	var base := target-Vector3.UP*1.4+Vector3.FORWARD.rotated(Vector3.UP,yaw)*.54
	var n := D.pivot(scenery,base,yaw)
	feature(target,"control",title,id)
	block(base+Vector3.UP*1.1,Vector3(.77,2.2,1.56) if absf(sin(yaw))>.5 else Vector3(1.56,2.2,.77),"")
	D.contact(n,Vector3.ZERO,Vector2(3.1,1.83))
	D.box(n,Vector3(0,1.06,0),Vector3(1.51,2.12,.71),"iron")
	D.box(n,Vector3(0,1.29,.333),Vector3(1.32,1.44,.14),"brass")
	D.box(n,Vector3(0,1.28,.39),Vector3(1.19,1.32,.081),"sea")
	for x in [-.73,.73]:
		D.rod(n,Vector3(x,.21,.33),Vector3(x,2.11,.33),.054,"brass")
	for j in 8:
		D.box(n,Vector3(-.48+.134*j,.31,.359),Vector3(.055,.34,.049),"coal")
	var pivot := D.pivot(self,base+Vector3.UP*1.33,yaw)
	var handle := D.pivot(pivot,Vector3(0,0,.57))
	rotors[id] = handle
	if wheel:
		D.disc(handle,Vector3(0,0,-.071),.13,.22,"brass",Vector3(PI/2,0,0))
		for j in 20:
			var a := Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/20)*.456
			var b := a.rotated(Vector3.BACK,TAU/20)
			D.rod(handle,a,b,.052,"red")
			if j%4==0: D.rod(handle,Vector3.ZERO,a,.033,"gold")
	else:
		for i in [-1,1]:
			D.box(n,Vector3(.24*i,1.31,.45),Vector3(.09,.92,.11),"ink")
			D.rod(handle,Vector3(.24*i,-.37,-.084),Vector3(.24*i,.23,.17),.043,"brass")
		D.rod(handle,Vector3(-.38,.24,.17),Vector3(.38,.24,.17),.088,"red")
	D.box(n,Vector3(0,2.28,0),Vector3(2.44,.46,.39),"ink")
	for h in [2.07,2.49]: D.box(n,Vector3(0,h,0),Vector3(2.49,.031,.43),"brass")
	D.sign_text(n,Vector3(0,2.28,.204),title,.18)
	var light := D.pivot(self,base+Vector3.UP*2.7,yaw)
	D.disc(light,Vector3(0,-.14,0),.21,.09,"gilt")
	indicators[id] = D.ball(light,Vector3.ZERO,Vector3(.28,.29,.28),"alarm")
	D.lamp(n,Vector3(0,2.8,.74),WARM,1.15,3.6)

func tape(x: float,z: float) -> void:
	var p := Vector3(x,0,z)
	block(p+Vector3.UP*.49,Vector3(1.54,.98,.79),"wood")
	D.box(scenery,p+Vector3.UP,Vector3(1.65,.074,.85),"brass")
	var n := D.pivot(scenery,p+Vector3.UP*1.33)
	D.box(n,Vector3.ZERO,Vector3(.91,.59,.33),"iron")
	for i in [-1,1]:
		D.disc(n,Vector3(.205*i,.051,.19),.192,.076,"brass",Vector3(PI/2,0,0))
		for j in 5:
			var angle := TAU*j/5
			D.disc(n,Vector3(.205*i+.122*cos(angle),.05+.122*sin(angle),.231),.042,.011,"ink",Vector3(PI/2,0,0))
	D.box(n,Vector3(0,-.198,.193),Vector3(.48,.044,.05),"neon")
	D.sign_text(n,Vector3(0,-.61,.405),"ARCHIVE  •  0%d" % zone,.164,"neon")
	D.lamp(n,Vector3(0,.63,.36),COOL,1.2,2.7)
	feature(n.position+Vector3.BACK*.25,"tape","Полевая запись",zone-1)

func station() -> void:
	slab(Rect2(-4,-2,8,22),8,false)
	slab(Rect2(-16,-12,32,10),6)
	block(Vector3(0,8.07,9),Vector3(8,.14,22),"")
	wall(-4,4,20,false,8)
	window(Vector3(0,0,-12),0,32,6)
	for s in [-1,1]:
		window(Vector3(s*4,0,9),-s*PI/2,22,4)
		# Safety collision for the transparent upper half of the vaulted roof.
		block(Vector3(s*4,6,9),Vector3(.21,4,22),"")
		wall(-12,-2,s*16,true,6)
		wall(mini(4*s,16*s),maxi(4*s,16*s),-2,false,6)
		chandelier(Vector3(s*10,6,-7),.87)
		settee(Vector3(s*8,0,-10.97),PI)
		poster(Vector3(11.9*s,2.5,-2.21),PI,1.62,0 if s<0 else 1)
		D.lamp(scenery,Vector3(s*2.7,3.2,9),COOL,1.6,6)
		for y in [.47,.78]:
			D.rod(scenery,Vector3(s*5.4,y,-2),Vector3(s*5.4,y,20),.16,"iron")
		for j in 29:
			D.box(scenery,Vector3(5.41*s,.41,-2+j*.76),Vector3(2.36,.15,.23),"gilt")
	for j in 7: arch(-2+j*22./6.,4,4,16)
	for j in range(1,8):
		var dir := Vector3(cos(PI*j/8),sin(PI*j/8),0)*4
		D.rod(scenery,Vector3(0,4,-2)+dir,Vector3(0,4,20)+dir,.082,"brass")
	portal(Vector3(0,0,-2),0,"СТАНЦИЯ  07",-1,7.86,6.)
	D.box(scenery,Vector3(0,6.99,-2),Vector3(8,2,.26),"iron")
	D.sign_text(scenery,Vector3(0,5.1,-1.77),"ЛИНИЯ   «ЛАЗУРЬ»",.53,"neon")
	inlay(Vector3(0,0,9.1),21.78,2.6)
	inlay(Vector3(0,0,-7.),28,2.47,true)
	chandelier(Vector3(0,6,-7),1.)
	desk(S.WAYBILL,"НАКЛАДНАЯ",PI/2)
	desk(S.BRAKE,"ТОРМОЗ",PI/2)
	desk(S.SIGNAL,"СТРЕЛКА",-PI/2)
	desk(S.DEPART,"ЗИМНИЙ САД")
	tape(2.74,11.38)
	if DisplayServer.get_name()!="headless":
		train = preload("res://world/freight.gd").new()
		add_child(train)
	D.lamp(scenery,Vector3(-.25,2.8,14.4),"ffc67c",2.32,5.25)
	team = preload("res://actors/escort.gd").new()
	add_child(team)
	team.follow(Chapter.new(),0.)
	feature(Vector3(-1.33,1.,12.31),"escort","Мэй и Лоцман")
	vendor(Vector3(7,0,-3.04))
	supplies([[Vector3(-2.9,.17,14),0],[Vector3(2.8,.17,2),1],[Vector3(-10,.17,-5),5],[Vector3(7,.17,-8.7),6]])
	boxes([Vector3(-2.33,1,.1),Vector3(4.6,1,-6),Vector3(-5,1,-8.7)])

func planter(p: Vector3) -> void:
	var n := D.pivot(scenery,p)
	block(p+Vector3.UP*.45,Vector3(2.59,.9,4.6),"")
	D.box(n,Vector3.UP*.43,Vector3(2.59,.86,4.6),"sea")
	for y in [.16,.7,.87]: D.box(n,Vector3.UP*y,Vector3(2.66,.08,4.68),"brass")
	D.box(n,Vector3.UP*.93,Vector3(2.48,.08,4.49),"leather")
	for j in 9:
		var origin := Vector3(rng.randf_range(-.92,.92),.94,rng.randf_range(-1.85,1.85))
		var h := rng.randf_range(.66,2.9)
		var stem := origin+Vector3(rng.randf_range(-.35,.35),h,rng.randf_range(-.37,.37))
		D.rod(n,origin,stem,.039,"jade")
		for k in 6:
			var leaf := D.pivot(n,origin.lerp(stem,.13*k+.17),k*2.4+j)
			var frond := D.ball(leaf,Vector3(.32,.23,0),Vector3(1.01,.087,.33),"green" if k%2 else "jade")
			frond.rotation.z = .59
			D.rod(leaf,Vector3.ZERO,Vector3(.65,.46,0),.014,"trim")
		if j%2==0:
			for k in 6:
				var petal := D.pivot(n,stem,TAU*k/6)
				D.ball(petal,Vector3(.115,0,0),Vector3(.27,.12,.17),"rose" if j%4 else "ivory")
			D.ball(n,stem+Vector3.UP*.05,Vector3.ONE*.15,"bulb")
	D.lamp(n,Vector3.UP*2.1,"94db69",1.3,4.)

func conservatory() -> void:
	slab(Rect2(-12,-12,24,32),8.)
	wall(-12,12,20,false,8)
	window(Vector3(0,0,-12),0,24,8)
	for s in [-1,1]:
		window(Vector3(12*s,0,4),-s*PI/2,32,8)
		for z in [-5.,4.,13.]:
			planter(Vector3(s*5.6,0,z))
			column(scenery,Vector3(s*5.6,0,z),8,1.)
			chandelier(Vector3(s*5.6,8,z),.87)
			D.rod(scenery,Vector3(s*11.91,5.8,z),Vector3(s*5.6,7.77,z),.122,"brass")
			D.rod(scenery,Vector3(0,7.62,z),Vector3(s*5.6,7.62,z),.171,"brass")
		settee(Vector3(8.8*s,0,18.86),PI)
		poster(Vector3(5.3*s,2.52,19.74),PI,1.62,3)
		for j in 3:
			var mid := Vector3(s*(4.4+j*1.62),0,-10.24)
			block(mid+Vector3.UP*1.44,Vector3(1.41,2.88,1.3),"")
			D.disc(scenery,mid+Vector3.UP*1.5,.58,2.95,"jade")
			for y in [.14,2.8,1.24]: D.disc(scenery,mid+Vector3.UP*y,.645,.13,"brass")
			D.rod(scenery,mid+Vector3.UP*2.75,mid+Vector3.UP*8,.14,"iron")
			D.box(scenery,mid+Vector3(0,1.97,.56),Vector3(.12,.79,.07),"neon")
	for z in [-6,4,14]:
		arch(z,5.4,2.54,16)
		D.lamp(scenery,Vector3(0,4.2,z),"ffcf87",2.5,8.)
	desk(S.VALVE,"ПОДАЧА",PI/2,true)
	desk(S.INTAKE,"ВОДОЗАБОР",-PI/2,true)
	desk(S.RECORD,"ЛАБОРАТОРИЯ")
	feature(Chapter.TARGETS[S.DOCK],"control","Открыть док",S.DOCK)
	vendor(Vector3(-3,0,18.9))
	tape(-2.6,10.54)
	D.box(scenery,Vector3(0,4.74,-10.8),Vector3(7.5,1.22,.34),"sea")
	D.sign_text(scenery,Vector3(0,4.7,-10.6),"З И М Н И Й   С А Д",.59,"neon")
	flood = D.pivot(self)
	var water := D.box(flood,Vector3(0,0,4),Vector3(23.62,.054,31.72),"jade")
	var mat := D.material("jade").duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.07,.39,.39,.43)
	mat.roughness = .13
	water.material_override = mat
	supplies([[Vector3(2,.17,12),0],[Vector3(-9,.17,1),1],[Vector3(2,.17,-2),3],[Vector3(9,.17,8),4],[Vector3(-8.6,.17,-7),6]])
	boxes([Vector3(-2,1,5),Vector3(8.2,1,1),Vector3(-2.6,1,-6)])

func dry_dock() -> void:
	slab(Rect2(-17,-12,34,32),10.)
	wall(-17,17,20,false,10)
	for x in [-12.,0.,12.]: poster(Vector3(x,3.05,19.69),PI,2.12,1 if x!=0 else 0)
	window(Vector3(0,0,-12),0,34,10)
	for s in [-1,1]:
		window(Vector3(17*s,0,4),-s*PI/2,32,10)
		for z in [-7,3,14]:
			var foot := Vector3(s*8.6,0,z)
			block(foot+Vector3.UP*5.,Vector3(1.24,10,1.3),"")
			column(scenery,foot,10,2.1)
			D.rod(scenery,foot+Vector3.UP*6.,foot+Vector3(-s*4.,9.26,0),.28,"iron")
			D.lamp(scenery,foot+Vector3(-s*1.31,4.,0),WARM,3.,8.)
			D.box(scenery,Vector3(0,9.27,z),Vector3(17.2,.65,.76),"iron")
		for x in [2.14,3.32]:
			D.box(scenery,Vector3(s*x,.021,3.7),Vector3(.161,.035,31.),"gilt")
			D.box(scenery,Vector3(s*x,8.95,3.7),Vector3(.42,.4,31.),"brass")
		for y in [.54,1.12,8.4]:
			D.rod(scenery,Vector3(16.33*s,y,-12),Vector3(16.33*s,y,20),.24,"iron")
		for z in [-3.6,9.7]:
			var cover := Vector3(s*5.9,.71,z)
			block(cover,Vector3(3.18,1.42,1.32),"wood")
			for j in 3:
				D.box(scenery,cover+Vector3(1.3*(j-1),0,0),Vector3(.17,1.48,1.43),"brass")
		for z in [-7.3,8.,14.]:
			var drum := Vector3(13.13*s,0,z)
			block(drum+Vector3.UP*1.23,Vector3(2.3,2.46,2.3),"")
			D.disc(scenery,drum+Vector3.UP*1.23,1.17,2.46,"sea")
			for y in [.12,1.,2.34]: D.disc(scenery,drum+Vector3.UP*y,1.21,.17,"brass")
		D.rod(scenery,Vector3(2*s,5.9,-6),Vector3(2*s,9.3,-6),.072,"brass")
		lock_lamps.append(D.lamp(scenery,Vector3(s*6.5,3.2,-9.6),COOL,3.,6.))
	# A suspended tender and its brass portholes.
	var vessel := D.pivot(scenery,Vector3(0,5.93,-6))
	D.ball(vessel,Vector3.ZERO,Vector3(9.3,3.61,3.39),"iron")
	for i in 7:
		var x := (i-3)*1.08
		var z := sqrt(1.-x*x/21.62)*1.66
		D.disc(vessel,Vector3(x,0,z),.479,.38,"brass",Vector3(PI/2,0,0))
		D.disc(vessel,Vector3(x,0,z+.19),.375,.04,"bulb",Vector3(PI/2,0,0))
	D.box(vessel,Vector3(0,-1.41,1.28),Vector3(5.9,.89,.58),"sea")
	D.sign_text(vessel,Vector3(0,-1.41,1.65),"ПРИЧАЛ    0 8",.45)
	for z in [-5,6,16]: D.lamp(scenery,Vector3(0,3.52,z),WARM,2.91,8.)
	desk(S.CONTACT,"ВЫЗОВ")
	desk(S.RELAY,"РЕЛЕ КРАНА",PI/2)
	desk(S.CHOICE,"ЗАТОПИТЬ")
	desk(S.CHOICE+1,"ВЫПУСТИТЬ")
	tape(5.8,13.43)
	vendor(Vector3(-5.4,0,18.83))
	supplies([[Vector3(-3.53,.17,14),0],[Vector3(6,.17,4),1],[Vector3(-5.7,.17,-.8),5],[Vector3(10,.17,4),4],[Vector3(-12,.17,4),0],[Vector3(10,.17,-6),3]])
	boxes([Vector3(-1.44,1,10),Vector3(3,1,4),Vector3(9,1,-4),Vector3(-10,1,-2)])

func update_location(story: Chapter) -> void:
	if team: team.follow(story,1./60.)
	if train: train.move(story.stage,story.alive_time)
	if flood:
		var height := story.drain/24. if story.stage==S.DRAIN else (0. if story.stage>=S.DOCK else 1.)
		flood.position.y = height*.132-.044+.018*sin(clock*1.8)
	if story.stage==last_step: return
	last_step = story.stage
	for k: int in indicators:
		var done := k<last_step
		var active := k==last_step or (last_step==S.CHOICE and k==S.CHOICE+1) or (last_step==S.DOCK and k==S.RECORD)
		indicators[k].material_override = D.material("neon" if active else ("green" if done else "alarm"))
		rotors[k].rotation.z = PI if done else 0.
	for lamp in lock_lamps:
		lamp.light_color = Color("ff3122" if last_step==S.RELAY else COOL)
