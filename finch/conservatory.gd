extends Node3D
const Job=preload("res://finch/manifest.gd")
const A=preload("res://finch/architecture.gd")
const D=preload("res://world/deco.gd")
var record: Node3D
var second: Node3D
var minute: Node3D
var hour: Node3D
var pendulum: Node3D
var player: AudioStreamPlayer3D
var flag: Label3D
var cage: Node3D
var previous:=-1
var next_sec:=-1

func build(l: Node) -> void:
	# Two independent approaches. The flooded machine room below the balcony
	# has a clear outside lane. The dry raised route spans the full atrium.
	l.section(Vector3(-56,0,56),[20])
	l.window(Vector3(-82,0,56),PI*.5,24.,10.)
	l.window(Vector3(-30,0,56),-PI*.5,24.,10.)
	l.window(Vector3(-56,0,68),PI,52.,10.)
	A.tile(l,Vector3(-56,0,56),Vector2(51.5,23.5))
	l.block(Vector3(-56,3.8,64.5),Vector3(38,.4,7.),"parquet")
	for x in [-71,-41]:
		l.stair(x,51,1.,4.4)
	for limits in [[-75,-73.2],[-68.8,-43.2],[-38.8,-37]]:
		l.guard(Vector3(limits[0],4,61),Vector3(limits[1],4,61))
	for x in [-75,-37]: l.guard(Vector3(x,4,61),Vector3(x,4,68))
	for x in [-68.5,-59.,-53.,-43.5]:
		l.column(l.scenery,Vector3(x,0,61.4),3.61,1.26)
		l.block(Vector3(x,1.82,61.4),Vector3(.88,3.6,.88),"")
	l.partition(-75,-37,61.4,false,[[-71,3.8,""],[-63,6,"FILTERS"],[-48,6,"SERVICE"],[-41,3.8,""]],"patina",0.,3.59)
	l.wet(-61.,52.,3.7,4.3,.028)
	l.wet(-56,64.72,22.,5.42,.156)
	l.leak(Vector3(-60,0,65.38))
	l.block(Vector3(-56,1.02,65.41),Vector3(4.54,2.1,2.43),"patina")
	var volume:=CollisionShape3D.new()
	var shell:=CylinderShape3D.new()
	shell.radius=2.84
	shell.height=5.44
	volume.shape=shell
	l.shell.add_child(volume)
	volume.position=Vector3(-56,2.72,54.32)
	for x in [-65.8,-46.2]:
		A.box_garden(l,Vector3(x,0,54.3),PI/2.,5.)
		A.box_garden(l,Vector3(x,0,45.57))
	for x in [-78,-34]:
		A.box_garden(l,Vector3(x,0,57.46),PI/2.)
		l.settee(Vector3(x,0,64.6),PI)
	for pos: Vector3 in [Job.DISC,Job.MIKE,Job.CARRIER]:
		l.block(pos+Vector3.UP*.481,Vector3(1.82,.964,1.01),"wood")
		D.box(l.scenery,pos+Vector3.UP*.961,Vector3(1.91,.068,1.09),"gilt")
		for y in [.11,.24,.8]: D.box(l.scenery,pos+Vector3.UP*y,Vector3(1.86,.044,1.05),"brass")
	for i in Job.POINTS.size():
		l.feature(Job.POINTS[i]+Vector3(0,1.24,-.25),"finch",Job.OFFERS[i],i)
	l.props.case_at(Vector3(-56,0,63.26),5)
	l.props.case_at(Vector3(-73,4,66.71),1)
	l.props.case_at(Vector3(-35.6,0,61.35),3)
	if l.sim: return
	var n: Node3D=l.scenery
	for x in [-73,-63,-49,-39]:
		var upper:=D.pivot(n,Vector3(x,0,44.43))
		for y in [1.4,4.11,4.32,7.61,7.89]:
			D.box(upper,Vector3.UP*y,Vector3(6.14,.087,.15),"gilt")
		for i in range(-2,3):
			var base:=Vector3(i*1.14,4.38,.13)
			D.box(upper,base+Vector3.UP*1.55,Vector3(1.04,3.1,.122),"patina")
			for side in [-1,1]:
				D.rod(upper,base+Vector3(.45*side,.17,.1),base+Vector3(.45*side,2.61,.1),.027,"brass")
				D.rod(upper,base+Vector3(.45*side,2.61,.1),base+Vector3(0,3.01,.1),.027,"brass")
	l.props.scatter(Vector3(-60,0,49),16)
	l.props.scatter(Vector3(-45,0,54),14)
	l.props.chair(Vector3(-50,0,45.91),.22,true)
	l.props.baggage(Vector3(-48.72,0,45.41),.17)
	l.leak(Vector3(-61.1,0,51.58))
	for x in [-71,-41]:
		A.arch(n,Vector3(x,0,50.35),6.3,4.,PI)
		l.props.marquee(Vector3(x,4.66,49.94),PI,"BROADCAST" if x==-71 else "PRIVATE FREIGHT",5.2,"neon")
		l.glow(Vector3(x,6.83,56.86),"76d1ca",2.5,9.)
	for x in [-63,-49]:
		l.glow(Vector3(x,6.86,63.14),l.WARM,3.5,8.)
		l.glow(Vector3(x,2.56,65.12),"53af9b",2.2,7.)
		l.props.baggage(Vector3(x+2.,4.,66.77),-.53)
		l.props.scatter(Vector3(x,4.,62.88),12)
		l.props.chair(Vector3(x-1.42,4,63.18),.47,x==-49)
	for x in [-79.,-70.,-63.,-49.,-42.,-33.]:
		l.glow(Vector3(x,4.38,47.32),l.WARM,2.2,9.,x==-63.)
		l.props.palm(Vector3(x+1.1,0,66.78),1.53)
		for j in 3:
			var a:=Vector3(x+j*.33,8.49+.34*j,44.)
			D.rod(n,a,a+Vector3.BACK*24.,.125,"patina")
			for z in [4.,12.,20.]:
				var collar: Vector3=a+Vector3.BACK*z
				D.rod(n,collar,collar+Vector3.BACK*.13,.165,"brass")
	for v in [Vector3(-79.77,0,51.57),Vector3(-32.68,0,51.38),Vector3(-58.14,0,45.05),Vector3(-53.83,0,45.05)]:
		l.props.palm(v,1.35)
	for x in [-76,-36]:
		l.chandelier(Vector3(x,10,53),1.76)
		l.props.scatter(Vector3(x,0,53.),17)
		l.props.baggage(Vector3(x-1,0,59.),.38)
	for x in [-70.,-42.]:
		l.poster(Vector3(x,2.61,44.36),0,1.9,1 if x==-70. else 4)
	l.props.marquee(Vector3(-56,3.89,44.5),0,"F I N C H ' S    •    W I N T E R   G A R D E N",13.1,"bulb")
	l.props.marquee(Vector3(-56,3.21,60.9),PI,"P U M P   R O O M",7.3,"alarm")
	l.props.relief(Vector3(-56,1.72,44.47),0,6.73)
	for i in 3:
		var x: float=-57.63+1.63*i
		D.disc(n,Vector3(x,2.11,65.4),.6,.31,"iron")
		D.rod(n,Vector3(x,2.09,65.4),Vector3(x,3.76,65.4),.246,"brass")
		D.disc(n,Vector3(x,1.38,64.14),.48,.21,"gilt",Vector3(PI/2,0,0))
		D.disc(n,Vector3(x,1.38,64.),.36,.1,"iron",Vector3(PI/2,0,0))
		for j in 6: D.box(n,Vector3(x,1.38,63.914),Vector3(.046,.69,.048),"steel",Vector3(0,0,j*PI/6))
	kiosk(l)
	gramophone(n)
	controls(n)

func kiosk(l: Node) -> void:
	var n:=D.pivot(l.scenery,Vector3(-56,0,54.32),PI)
	for band in [[.23,2.98,.46,"iron"],[.52,2.92,.17,"brass"],[.87,2.76,.61,"patina"],[1.23,2.87,.13,"gilt"],[1.33,2.68,.06,"neon"],[5.12,2.72,.38,"iron"],[5.36,2.79,.086,"brass"]]:
		D.disc(n,Vector3.UP*band[0],band[1],band[2],band[3])
	for i in 32:
		var r:=D.pivot(n,Vector3.ZERO,i*TAU/32.)
		var stem:=Vector3(0,1.31,2.56)
		D.rod(r,stem,stem+Vector3.UP*3.93,.038 if i%4 else .106,"brass")
		D.ball(r,stem+Vector3.UP*3.55,Vector3.ONE*.157,"bulb")
		var last:=Vector3(0,5.4,2.56)
		for j in range(1,8):
			var angle:=j*PI/14.
			var end:=Vector3(0,5.4+1.81*sin(angle),2.56*cos(angle))
			D.rod(r,last,end,.047,"gilt")
			last=end
		if i%4==0:
			var centre:=r.to_global(Vector3(0,1.336,1.42))
			l.props.palm(centre,1.4)
	D.disc(n,Vector3.UP*8.46,.133,3.08,"brass")
	for r in [1.01,.71,.46]:
		D.disc(n,Vector3.UP*(7.51-r*.53),r,.187,"brass")
	for i in 2:
		var face:=D.pivot(n,Vector3.ZERO,i*PI)
		D.disc(face,Vector3(0,4.55,2.63),1.78,.31,"gilt",Vector3(PI/2.,0,0))
		D.disc(face,Vector3(0,4.55,2.82),1.63,.085,"sea",Vector3(PI/2.,0,0))
		for j in 60:
			var a:=TAU*j/60.
			var pos:=Vector3(sin(a)*1.44,4.55+cos(a)*1.44,2.89)
			D.box(face,pos,Vector3(.048,.25 if not j%5 else .089,.072),"bulb" if not j%5 else "brass",Vector3(0,0,-a))
		var board:=D.pivot(face,Vector3(0,2.61,2.84))
		D.box(board,Vector3.ZERO,Vector3(4.72,.83,.17),"patina")
		for side in [-1,1]: D.box(board,Vector3(0,.39*side,.087),Vector3(4.83,.05,.083),"gilt")
		D.sign_text(board,Vector3(0,0,.123),"F I N C H ’ S",.533,"bulb")
		D.lamp(face,Vector3(0,3.9,3.94),A.WARM,2.45,6.7)
		var axle:=D.pivot(self,face.to_global(Vector3(0,4.55,3.02)),PI if not i else 0.)
		var m:=D.pivot(axle)
		var h:=D.pivot(axle)
		D.box(m,Vector3(0,.573,0),Vector3(.059,1.4,.05),"white")
		D.box(h,Vector3(0,.385,.042),Vector3(.115,1.03,.059),"brass")
		D.ball(axle,Vector3(0,0,.103),Vector3.ONE*.214,"bulb")
		if not i:
			minute=m
			hour=h
		else:
			m.rotation.z=-1.38
			h.rotation.z=2.61
	D.lamp(n,Vector3(0,3.19,0),"75edbb",4.4,8.)
	pendulum=D.pivot(self,Vector3(-56,6.49,54.3))
	D.rod(pendulum,Vector3.ZERO,Vector3.DOWN*3.44,.048,"gilt")
	D.ball(pendulum,Vector3.DOWN*3.44,Vector3(.87,.86,.54),"brass")

func gramophone(n: Node3D) -> void:
	var origin:=Job.DISC+Vector3.UP
	var head:=D.pivot(n,origin)
	D.box(head,Vector3.UP*.111,Vector3(1.21,.222,.81),"wood")
	D.disc(head,Vector3.UP*.256,.365,.061,"brass")
	record=D.pivot(self,origin+Vector3.UP*.294)
	D.disc(record,Vector3.ZERO,.349,.03,"ink")
	D.disc(record,Vector3.UP*.019,.117,.012,"rose")
	D.disc(record,Vector3.UP*.026,.024,.021,"gilt")
	D.box(record,Vector3(.16,.019,0),Vector3(.206,.004,.03),"ivory")
	second=D.pivot(self,origin+Vector3.UP*.319)
	D.disc(second,Vector3.ZERO,.095,.006,"neon")
	D.rod(head,Vector3(.471,.209,.198),Vector3(.471,.392,.198),.045,"brass")
	D.rod(head,Vector3(.471,.392,.198),Vector3(.227,.343,-.12),.019,"steel")
	D.ball(head,Vector3(.227,.34,-.12),Vector3(.074,.067,.067),"brass")
	var neck:=Vector3(-.498,.201,.23)
	for i in 9:
		var a:=float(i)/8.
		var r:=.049+.248*a*a
		var point:=Vector3(-.498-a*.262,.29+.57*sin(a*1.51),.23-a*a*.571)
		D.rod(head,neck,point,r,"brass" if i%3 else "gilt")
		neck=point
	for j in 22:
		var start:=TAU*j/22.
		var end:=TAU*(j+1)/22.
		D.rod(head,neck+Vector3(.282*sin(start),.282*cos(start),-.071),neck+Vector3(.282*sin(end),.282*cos(end),-.071),.017,"gold")
	for j in 5:
		D.disc(head,neck+Vector3.FORWARD*(.035+.007*j),.264-.045*j,.054,"leather" if j==0 else "coal" if j==1 else "ink",Vector3(PI/2,0,0))
	D.lamp(head,Vector3(-.91,.73,-.81),"ffc381",.48,2.43)
	D.sign_text(head,Vector3(0,-.39,-.534),"MRS.  DEAN   •   17",.131,"ivory",PI)
	player=AudioStreamPlayer3D.new()
	add_child(player)
	player.stream=preload("res://assets/nina/canary.ogg")
	player.position=origin+neck
	player.max_distance=24.
	player.unit_size=5.

func controls(n: Node3D) -> void:
	var mic:=D.pivot(n,Job.MIKE+Vector3.UP,PI)
	D.sign_text(mic,Vector3(0,-.39,.53),"H A R B O R    R A D I O",.115,"bulb")
	D.disc(mic,Vector3.UP*.043,.235,.093,"iron")
	D.disc(mic,Vector3.UP*.277,.048,.522,"gilt")
	D.box(mic,Vector3.UP*.704,Vector3(.288,.458,.177),"steel")
	for i in 9: D.box(mic,Vector3(0,.537+i*.041,.091),Vector3(.263,.026,.021),"ink")
	for i in [-1,1]:
		D.rod(mic,Vector3(i*.171,.404,0),Vector3(i*.171,.729,0),.026,"brass")
		D.disc(mic,Vector3(i*.171,.711,0),.054,.107,"brass",Vector3(0,0,PI/2.))
	D.box(mic,Vector3(0,.404,0),Vector3(.377,.046,.066),"brass")
	D.box(mic,Vector3(.53,.163,.143),Vector3(.63,.289,.342),"rose")
	flag=D.sign_text(mic,Vector3(.53,.177,.324),"OFF AIR",.115,"bulb")
	D.lamp(mic,Vector3(0,1.,.86),A.WARM,1.25,4.)
	var pos:=Job.CARRIER+Vector3.UP
	D.sign_text(n,pos+Vector3(0,-.39,-.53),"F R E I G H T    •    $40",.119,"bulb",PI)
	cage=D.pivot(self,pos)
	D.disc(cage,Vector3.UP*.083,.397,.167,"patina")
	D.disc(cage,Vector3.UP*.183,.407,.031,"gilt")
	for i in 20:
		var dir:=Vector3(sin(i*PI*.1),0,cos(i*PI*.1))
		D.rod(cage,dir*.37+Vector3.UP*.18,dir*.37+Vector3.UP*.79,.01,"brass")
		D.rod(cage,dir*.37+Vector3.UP*.79,dir*.069+Vector3.UP*1.06,.013,"brass")
	D.rod(cage,Vector3(-.36,.44,0),Vector3(.36,.44,0),.025,"wood")
	D.disc(cage,Vector3.UP*1.086,.1,.041,"brass")
	D.batch(cage)

func refresh(w: Survival,camera: Camera3D) -> void:
	if not camera: return
	var distance:=camera.global_position.distance_squared_to(Vector3(-56,3,54))
	visible=distance<2209.
	var f:=w.site.finch
	var audible:=distance<1024. and f.stage<Job.Stage.CHOOSE
	if audible:
		player.volume_db=linear_to_db(maxf(.0001,Prefs.ambience*.79))
		if not player.playing: player.play(fmod(w.time,8.))
	elif player.playing: player.stop()
	if not visible: return
	minute.rotation.z=-1.38-w.time*TAU/3600.
	hour.rotation.z=2.61-w.time*TAU/43200.
	pendulum.rotation.z=sin(w.time*PI)*.21
	if f.stage<Job.Stage.CHOOSE: record.rotation.y=-w.time*8.168
	if previous!=f.stage or (f.stage==Job.Stage.LIVE and next_sec!=floori(f.elapsed)):
		previous=f.stage
		next_sec=floori(f.elapsed)
		second.visible=f.stage>=Job.Stage.CHOOSE
		cage.visible=f.stage!=Job.Stage.HIDDEN
		flag.text="ON AIR  %02d"%(18-next_sec) if f.stage==Job.Stage.LIVE else ("SENT" if f.stage==Job.Stage.REGISTERED else "OFF AIR")
