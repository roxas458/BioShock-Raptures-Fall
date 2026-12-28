extends Node3D
## Buildings are part of the continuous navigation mesh. Removable fixtures
## live outside the baked shell so an opened portal has a real route.
const D=preload("res://world/deco.gd")
const S=preload("res://game/defence.gd")
const GOLDEN="ffc270"
var walls: Array[StaticBody3D]=[]
var drums: Array[StaticBody3D]=[]
var lamps: Array[OmniLight3D]=[]
var arcs: Array[Node3D]=[]
var rollers: Array[Node3D]=[]
var hazards: Array[Node3D]=[]
var stack: Node3D
var exit_light: Node3D
var water: MeshInstance3D
var motor: AudioStreamPlayer3D
var emergency: Node3D
var prev := -1
var pharmacy:=preload("res://finch/dispensary.gd").new()
var garden:=preload("res://finch/conservatory.gd").new()
var districts:=preload("res://world/house_lights.gd").new()
var club:=preload("res://world/supper_club.gd").new()

func build(l: Node) -> void:
	add_child(garden)
	add_child(pharmacy)
	add_child(districts)
	add_child(club)
	l.section(Vector3(-73,0,-121),[18])
	l.window(Vector3(-90,0,-121),PI/2,36.,10.)
	l.window(Vector3(-72,0,-103),PI,36.,10.)
	l.partition(-90,-54,-139,false,[[-84,4,"SERVICE"],[-69,6,"PRESS HALL"],[-59,4,"RECEIVING"]],"brick")
	l.block(Vector3(-72,3.8,-132),Vector3(36,.4,14),"parquet")
	for x in [-82,-62]: l.stair(x,-115,-1.,4.8)
	for r in [[-90,-84.4],[-79.6,-64.4],[-59.6,-54]]: l.guard(Vector3(r[0],4,-125),Vector3(r[1],4,-125))
	l.props.marquee(Vector3(-72,6.43,-138.68),0.,"R Y A N    S E C U R I T Y",10.3,"bulb")
	l.props.marquee(Vector3(-72,3.41,-124.74),0.,"PRECINCT    04",7.36,"neon")
	l.props.relief(Vector3(-72,4.27,-103.42),PI,9.)
	l.partition(-90,-60,-111,false,[[-78,6,"PARADE"],[-66,4,"DUTY"]],"stucco",0.,3.84)
	l.partition(-139,-125,-76,true,[[-132,5,"ARCHIVE"]],"paper",4.)
	l.strip(-72,-117,4.8,14.)
	l.strip(-68,-132,4.4,11.,4.)
	l.settee(Vector3(-86,0,-106),PI)
	l.settee(Vector3(-86,0,-115),0)
	l.settee(Vector3(-73,4,-137),0)
	l.chandelier(Vector3(-72,10,-116),1.85)
	l.desk(Vector3(-72,0,-119),5.2,"wood")
	l.desk(Vector3(-82,4,-131),5.7,"wood")
	l.props.chair(Vector3(-81,4,-132.4),.2)
	l.props.baggage(Vector3(-85,0,-120),-.16)
	l.poster(Vector3(-72,2.1,-110.67),0,1.96,2)
	l.poster(Vector3(-87,2.1,-111.4),PI,2.02,6)
	l.props.scatter(Vector3(-71,0,-113),22)
	l.props.linen(Vector3(-64,4,-137),.09,"sea")
	for x in [-87,-77,-67,-57]:
		l.glow(Vector3(x,7.56,-132),GOLDEN,4.,9.)
		l.glow(Vector3(x,2.96,-134),"7dccdd",2.63,8.)
		l.glow(Vector3(x,4.2,-114),GOLDEN,3.83,10.)
		l.props.shelves(Vector3(x,0,-138.4),0.,4.3)
		l.props.shelves(Vector3(x,4,-138.2),0.,4.1)
		l.props.palm(Vector3(x,0,-104.53),1.16)
	for i in 7:
		var n:=D.pivot(l.scenery,Vector3(-87+i*1.21,4,-126.44),PI)
		D.box(n,Vector3.UP*1.16,Vector3(1.13,2.32,.7),"patina")
		D.box(n,Vector3(0,1.18,.36),Vector3(1.04,2.21,.04),"iron")
		D.sign_text(n,Vector3(0,1.74,.395),"0%d"%(i+1),.213)
		for j in 4: D.box(n,Vector3(0,.27+j*.071,.397),Vector3(.63,.032,.02),"ink")
		D.rod(n,Vector3(.34,.89,.41),Vector3(.34,1.31,.41),.043,"brass")
	l.block(Vector3(-83.37,5.16,-126.44),Vector3(8.43,2.32,.77),"")
	# Low cable route under the archive. Duck to cross the suspended conduits.
	l.partition(-139,-125,-80,true,[[-131,4,""]],"patina",0.,3.6)
	l.block(Vector3(-80,2.54,-131),Vector3(3.42,1.97,4.01),"iron")
	for j in 7:
		D.disc(l.scenery,Vector3(-81.42+j*.47,1.69,-131),.18,4.16,"brass",Vector3(PI*.5,0,0))
	D.sign_text(l.scenery,Vector3(-78.23,1.99,-131),"DUCT    •    CTRL",.18,"neon",PI*.5)
	for x in [-83,-71,-59]:
		l.glow(Vector3(x,2.97,-128),GOLDEN,2.4,7.)
		l.column(l.scenery,Vector3(x,0,-124.83),3.7,1.38)
	l.section(Vector3(-72,0,-155),[19])
	l.window(Vector3(-90,0,-155.5),PI/2,33.,10.)
	l.window(Vector3(-72,0,-172),0.,36.,10.)
	l.partition(-90,-64,-155,false,[[-84,4,"COPY"],[-74,6,"COURIER"]],"brick",0.,6.)
	l.props.marquee(Vector3(-72,7.76,-171.3),0.,"THE   EVENING   COURIER",15.2,"bulb")
	l.props.marquee(Vector3(-62,4.2,-139.53),PI,"KING    STREET",7.8,"neon")
	l.props.marquee(Vector3(-85,3.7,-139.53),PI,"NO    ADMITTANCE",6.4,"alarm")
	for x in [-87,-77,-66,-57]:
		for z in [-144,-152,-167]:
			l.glow(Vector3(x,4.4,z),GOLDEN if z==-167 else "72cdd4",4.,10.,z==-152)
		for j in 3:
			var a:=Vector3(x+j*.54,8.5,-155.5)
			D.disc(l.scenery,a,.153,33.,"steel",Vector3(PI*.5,0,0))
			for z in [-10,0,10]: D.disc(l.scenery,a+Vector3.BACK*z,.175,.094,"brass",Vector3(PI*.5,0,0))
	for x in [-83,-74,-65]:
		var desk:=Vector3(x,0,-148)
		l.desk(desk,4.5,"wood")
		l.props.chair(desk+Vector3.FORWARD*1.36,.18,x==-74)
		for j in 7:
			D.box(l.scenery,desk+Vector3(-1.28+.5*j,1.12+j*.006,0),Vector3(.65,.018,.48),"ivory",Vector3(0,j*.22,0))
		l.props.scatter(desk+Vector3.BACK*2.,16)
	l.wet(-84,-146,9.,11.,.11)
	l.leak(Vector3(-86,0,-146))
	for x in [-78,-69]: printing_press(l,Vector3(x,0,-161))
	for j in 7:
		var n := D.pivot(l.scenery,Vector3(-88,0,-162-j*1.43))
		D.disc(n,Vector3.UP*1.28,.66,2.52,"ivory")
		D.disc(n,Vector3.UP*2.56,.21,.03,"ink")
		D.disc(n,Vector3.UP*1.34,.672,.24,"rose")
	l.block(Vector3(-88,1.2,-166.29),Vector3(1.27,2.5,9.9),"")
	l.poster(Vector3(-66,2.74,-154.68),0,2.8,5)
	l.poster(Vector3(-67,2.74,-155.34),PI,2.66,1)
	l.props.baggage(Vector3(-57,0,-155),.12)
	l.strip(-61,-151,4.3,17.)
	l.glow(Vector3(-72,5.77,-169),GOLDEN,5.64,14.)
	l.vendor(Vector3(-58,0,-141))
	l.props.marquee(Vector3(0,6.36,27.94),0.,"R Y A N    S E C U R I T Y",7.3,"neon")

func printing_press(l: Node,pos: Vector3) -> void:
	var n:=D.pivot(l.scenery,pos)
	l.block(pos+Vector3.UP*1.58,Vector3(5.2,3.16,5.6),"")
	D.box(n,Vector3.UP*.43,Vector3(5.31,.86,5.7),"patina")
	for side in [-1,1]:
		var x=side*2.41
		for z in [-2.49,2.49]:
			D.box(n,Vector3(x,2.08,z),Vector3(.46,4.16,.52),"iron")
			for y in [.7,2.1,3.78]: D.box(n,Vector3(x,y,z),Vector3(.52,.12,.58),"brass")
		D.box(n,Vector3(x,4.,0),Vector3(.53,.44,5.4),"patina")
		for i in 9:
			D.disc(n,Vector3(x,2.15+.81*sin(i*TAU/9.),.81*cos(i*TAU/9.)),.086,.32,"gilt",Vector3(0,0,PI/2))
	for j in 4:
		var p := Vector3(0,1.52+1.51*(j/2),1.29*(1-2*(j%2)))
		D.disc(n,p,.73,4.81,"steel" if j%2 else "ivory",Vector3(0,0,PI/2))
		if l.sim: continue
		var drum:=D.pivot(self,p+pos)
		for stripe in 4:
			var a:=stripe*PI/2
			D.box(drum,Vector3(0,.737*cos(a),.737*sin(a)),Vector3(4.53,.022,.062),"ink",Vector3(a,0,0))
		for side in [-1,1]:
			D.disc(drum,Vector3.RIGHT*2.44*side,.61,.35,"brass",Vector3(0,0,PI*.5))
			D.rod(drum,Vector3(2.64*side,0,0),Vector3(2.64*side,.53,0),.09,"iron")
		D.batch(drum)
		rollers.append(drum)
	D.sign_text(n,Vector3(0,.53,2.87),"ROTARY    NO.  3",.26,"bulb")

func cabinet(l: Node,pos: Vector3,op: String,id: int,title: String,label_text: String,col: String) -> void:
	l.feature(pos+Vector3.UP*1.35,op,title,id)
	l.block(pos+Vector3.UP*.51,Vector3(.88,1.02,.68),"")
	if l.sim: return
	var n:=D.pivot(l.scenery,pos)
	D.contact(n,Vector3.ZERO,Vector2(1.74,1.27))
	D.box(n,Vector3.UP*.51,Vector3(.88,1.02,.68),"patina")
	D.box(n,Vector3.UP*1.09,Vector3(1.,.11,.76),"gilt")
	D.box(n,Vector3(0,.64,.354),Vector3(.77,.39,.03),"ink")
	for i in 5: D.box(n,Vector3(0,.5+i*.065,.38),Vector3(.63,.021,.033),"brass")
	D.sign_text(n,Vector3(0,1.25,.4),label_text,.126,col)
	D.sign_text(n,Vector3(0,1.25,-.4),label_text,.126,col,PI)
	if op in ["forge","genes","panel","generator"]:
		D.box(n,Vector3(0,1.66,0),Vector3(.87,1.1,.53),"iron")
		D.box(n,Vector3(0,1.7,.28),Vector3(.78,.7,.08),"brass")
		D.box(n,Vector3(0,1.7,.33),Vector3(.73,.65,.06),"ink")
		# Armories have a stepped brass grille. The gene bank carries
		# five graduated glass ampoules with brass crimp caps.
		for i in 5:
			var x: float=(i-2)*.13
			var h:=.24+.093*(2-absf(i-2)) if op=="forge" else .36+.14*sin(i*1.4)
			D.disc(n,Vector3(x,1.71,.364),.044,h,col)
			for side in [-1,1]:
				D.box(n,Vector3(x,1.71+side*(h*.5+.016),.371),Vector3(.101,.032,.085),"brass")
				if i==0: D.box(n,Vector3(.392*side,1.71,0.),Vector3(.035,.86,.682),"brass")
			if op=="genes":
				for tick in 3: D.box(n,Vector3(x-.021,1.696+.035*tick,.408),Vector3(.032,.009,.009),"ink")
		D.disc(n,Vector3.UP*2.21,.39,.06,"gold")
		D.lamp(n,Vector3(0,1.89,.63),"68e3ce" if col=="neon" else GOLDEN,1.32,3.8)
	elif op=="wire":
		for x in [-.19,.19]:
			D.disc(n,Vector3(x,1.22,0),.145,.11,"brass")
			D.disc(n,Vector3(x,1.32,0),.069,.12,"ink")
	else:
		for i in 6: D.box(n,Vector3(0,1.15+.014*i,0),Vector3(.5,.015,.41),"ivory",Vector3(0,i*.056,0))

func fixtures(l: Node) -> void:
	for i in S.FORGES.size(): cabinet(l,S.FORGES[i],"forge",i,"Оружейная мастерская","ARMORY","bulb")
	for i in S.GENES.size(): cabinet(l,S.GENES[i],"genes",i,"Генетическая станция","ADAM","neon")
	for i in S.PANELS.size(): cabinet(l,S.PANELS[i],"panel",i,"Взлом сети   •   40 $","CAMERA","alarm")
	for i in S.REELS.size(): cabinet(l,S.REELS[i],"wire",i,"Запись узла связи","NEWS  %d"%(i+1),"neon")
	for i in S.PAPERS.size():
		if i in [0,5]: continue
		cabinet(l,S.PAPERS[i],"file",i,S.TITLES[i],"NOTICE","bulb")
	l.feature(Vector3(0,5.25,29.52),"file",S.TITLES[0],0)
	l.feature(Vector3(-32.8,1.24,-145),"file",S.TITLES[5],5)
	D.sign_text(l.scenery,Vector3(-33.,1.26,-145),"MANIFEST",.143,"bulb",PI*.5)
	cabinet(l,S.GENERATOR,"generator",0,"Пуск генератора","POWER","bulb")
	cabinet(l,Survival.CLINIC,"parcel",0,"Лекарства для поста","MEDICAL","neon")
	l.feature(Vector3(1.77,5.33,29.48),"desk","Дежурный пульт")
	D.box(l.scenery,Vector3(1.77,5.26,28.96),Vector3(.81,.37,.45),"iron")
	D.sign_text(l.scenery,Vector3(1.77,5.26,29.21),"DISPATCH",.104,"neon")
	for i in 3:
		cabinet(l,Vector3(-80+i*4,0,-169),"press",i,"Печатная форма   "+["3-R","7-R","7-L"][i],["3-R","7-R","7-L"][i],"bulb")
	for i in S.GATES.size():
		var p: Vector3=S.GATES[i]
		var body:=wall(p,Vector3(.46,4.52,5.),-1)
		for side in [-1,1]:
			l.feature(p+Vector3(.42*side,1.41,0),"gate","Открыть шлюз   •   30 $",i)
			var n:=D.pivot(body,Vector3(.27*side,0,0),side*PI/2.)
			for j in 9: D.box(n,Vector3(j*.53-2.12,2.25,0),Vector3(.512,4.49,.031),"patina")
			for y in [.24,1.15,3.13,4.19]: D.box(n,Vector3(0,y,.07),Vector3(4.97,.106,.08),"gilt")
			for sign_x in [-1,1]:
				for j in 3:
					D.box(n,Vector3(sign_x*(1.918+.17*j),2.185,.08),Vector3(.058,1.63-.3*j,.078),"gilt")
				for j in 2:
					D.box(n,Vector3(sign_x*.566,3.588+.174*j,.058),Vector3(1.19,.067,.067),"gilt",Vector3(0,0,-.28*sign_x))
			D.sign_text(n,Vector3(0,2.22,.16),"SECURITY    $30",.36,"bulb")
			D.disc(n,Vector3(0,1.44,.15),.14,.11,"alarm",Vector3(PI/2,0,0))
		D.batch(body)
	for i in S.BOARDS.size():
		var p: Vector3=S.BOARDS[i]
		var w: float=S.WIDTH[i]
		var body:=wall(p,Vector3(w,1.92,.34),i)
		for j in 5:
			D.box(body,Vector3(0,.23+j*.369,0),Vector3(w,.321,.28),"wood" if j%2==0 else "patina")
			for x in [-1,1]: D.box(body,Vector3(x*w*.38,.24+j*.369,0),Vector3(.11,.29,.315),"brass")
		D.batch(body)
		for side in [-1,1]:
			l.feature(p+Vector3(0,1.24,.32*side),"board","Баррикада   •   12 $",i)
			D.sign_text(l.scenery,p+Vector3(0,.055,.65*side),"DEFENCE     +     E",.17,"bulb",0 if side==1 else PI).rotation.x=-PI/2.*side
			for r in range(7):
				D.box(l.scenery,p+Vector3((r-3)*w*.133,.029,side*.26),Vector3(.32,.048,.125),"ochre")
		body.visible=false
		body.collision_layer=0
	for i in S.FUEL.size():
		var n:=StaticBody3D.new()
		n.set_meta("fuel",i)
		n.collision_layer=32
		add_child(n)
		n.position=S.FUEL[i]
		D.collider(n,Vector3.UP*.65,Vector3(.81,1.3,.81))
		D.disc(n,Vector3.UP*.65,.43,1.3,"rose")
		for h in [.06,.42,.89,1.27]: D.disc(n,Vector3.UP*h,.45,.06,"steel")
		for j in 4:
			var a:=j*PI*.5
			D.sign_text(n,Vector3(.44*sin(a),.65,.44*cos(a)),"FUEL",.122,"bulb",a)
		D.disc(n,Vector3(.218,1.322,0),.078,.074,"steel")
		D.batch(n)
		drums.append(n)
	for i in S.TRAPS.size():
		var p: Vector3=S.TRAPS[i]
		l.feature(p+Vector3.UP*.21,"trap","Разрядник   •   10 $",i)
		D.disc(l.scenery,p+Vector3.UP*.05,.74,.1,"iron")
		D.disc(l.scenery,p+Vector3.UP*.113,.61,.045,"brass")
		D.sign_text(l.scenery,p+Vector3.UP*.148,"DC   240 V",.13,"bulb").rotation.x=-PI/2
		var n:=D.pivot(self,p)
		for j in 12:
			D.ball(n,Vector3(.56*sin(j*TAU/12),.18,.56*cos(j*TAU/12)),Vector3.ONE*.15,"arc")
		D.batch(n)
		arcs.append(n)
	if l.sim: return
	stack=D.pivot(self,Vector3(-72,0,-166.8))
	for i in 18: D.box(stack,Vector3.UP*(.023+.042*i),Vector3(.84,.043,.71),"ivory",Vector3(0,.04*sin(i),0))
	D.sign_text(stack,Vector3.UP*.78,"CORRECTION",.09,"ink").rotation.x=-PI*.5
	D.batch(stack)
	emergency=D.pivot(self)
	for x in [-12,12]:
		for z in [15,30]:
			D.lamp(emergency,Vector3(x,5,z),"f62417",4.4,11.)
	water=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(32,18)
	plane.material=l.water
	water.mesh=plane
	add_child(water)
	water.position=Vector3(0,.27,15)
	exit_light=D.pivot(self,Survival.EXIT_POINT)
	for i in 28:
		var a:=TAU*i/28.
		D.disc(exit_light,Vector3(sin(a)*5.8,.46,cos(a)*5.8),.13,.14,"neon")
	D.sign_text(exit_light,Vector3(0,3,-4),"BERTH   9    •    BOARDING",.47,"neon")
	D.lamp(exit_light,Vector3.UP*2,"4cefd1",6.,9.)
	D.batch(exit_light)
	motor=AudioStreamPlayer3D.new()
	motor.stream=preload("res://assets/sound/press.ogg")
	motor.unit_size=8.
	motor.max_distance=38.
	add_child(motor)
	motor.position=Vector3(-73,2,-160)

func wall(p: Vector3,extent: Vector3,id: int) -> StaticBody3D:
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=p
	body.set_meta("board",id)
	body.collision_layer=1
	D.collider(body,Vector3.UP*extent.y*.5,extent)
	walls.append(body)
	return body

func sync(l: Node,w: Survival) -> void:
	var site:=w.site
	for j in walls.size():
		var present: bool=not (site.doors & (1<<j)) if j<3 else site.boards[j-3]>0
		if walls[j].visible!=present:
			walls[j].visible=present
			walls[j].collision_layer=1 if present else 0
	for j in drums.size():
		var present:=not (site.fuel & (1<<j))
		if drums[j].visible!=present:
			drums[j].visible=present
			drums[j].collision_layer=32 if present else 0
	if l.sim: return
	var eye: Camera3D=l.get_viewport().get_camera_3d()
	garden.refresh(w,eye)
	pharmacy.refresh(w,eye)
	districts.refresh(w,eye)
	club.refresh(w,eye)
	var state := int(site.blackout)+int(site.flood)*2+int(site.printed)*4+int(w.phase)*8+site.armed*32
	if prev!=state:
		prev=state
		for i in arcs.size(): arcs[i].visible=bool(site.armed & (1<<i))
		stack.visible=site.printed
		water.visible=site.flood
		emergency.visible=site.blackout
		exit_light.visible=w.phase==Survival.Phase.EXIT
		for lamp: OmniLight3D in lamps: lamp.visible=not site.blackout
	var cycle:=fmod(w.time,10.)
	if cycle<6.24:
		for i in rollers.size(): rollers[i].rotation.x=cycle*TAU*(1. if i%2 else -1.)*7./6.24
		if not motor.playing and cycle<6.15:
			motor.volume_db=linear_to_db(maxf(.0001,Prefs.ambience*.72))
			motor.play(cycle)
	elif motor.playing: motor.stop()
	while hazards.size()<site.hazards.size():
		var n:=D.pivot(self)
		for j in 20:
			D.disc(n,Vector3(sin(j*TAU/20),.0,cos(j*TAU/20)),.032,.052,"alarm")
		D.lamp(n,Vector3.UP*.31,"f7461b",2.4,4.)
		D.batch(n)
		hazards.append(n)
	for j in hazards.size():
		var n:=hazards[j]
		n.visible=j<site.hazards.size()
		if n.visible:
			var h: Array=site.hazards[j]
			n.position=h[0]+Vector3.UP*(.09+.04*sin(w.time*18))
			n.scale=Vector3(h[3],1,h[3])
