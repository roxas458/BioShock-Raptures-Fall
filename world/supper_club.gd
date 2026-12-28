extends Node3D
## The Lyre's pneumatic player uses the shift clock. An arriving guest hears
## the current bar, including when restoring a checkpoint during a performance.
const D:=preload("res://world/deco.gd")
const L:=preload("res://game/lyre.gd")
const ROLL:=preload("res://world/lyre_roll.gd").CUES
const WALTZ:=preload("res://assets/score/lyre.ogg")
const AX:=Vector3(PI*.5,0,0)
const HORIZONTAL:=Vector3(0,0,PI*.5)
const DARK_KEYS:=[1,3,6,8,10]
var speaker: AudioStreamPlayer3D
var keys: Array[MultiMesh]=[]
var index: Array[Vector2i]=[]
var rests: Array[Transform3D]=[]
var raised: Array[int]=[]
var reel: Node3D
var call_light: Node3D
var serving: Node3D
var supper: Node3D
var footlight: OmniLight3D
var heard_wave:=-1
var last_time:=-1.

func install(l: Node) -> void:
	l.feature(L.PIANO+Vector3(0,1.31,-.66),"lyre",L.OFFERS[0],0)
	l.feature(L.TABLE+Vector3(-.25,1.24,0),"lyre",L.OFFERS[1],1)
	l.feature(L.BELL+Vector3(0,1.29,-.23),"lyre",L.OFFERS[2],2)
	if l.sim: return
	var stage:=D.Layout.new()
	add_child(stage)
	stage.position=Vector3(39.49,0.,28.19)
	stage.rotation.y=PI
	backdrop(stage)
	var upright:=D.pivot(stage,stage.to_local(L.PIANO))
	instrument(upright)
	service(stage)
	D.batch(stage)
	var cabinet:=D.pivot(self,L.PIANO,PI)
	keyboard(cabinet)
	reel=D.pivot(cabinet,Vector3(0,1.56,.63))
	D.disc(reel,Vector3.ZERO,.058,.88,"wood",HORIZONTAL)
	for j in 6:
		var a:=TAU*j/6.
		D.box(reel,Vector3(0,.058*cos(a),.058*sin(a)),Vector3(.84,.006,.012),"brass",Vector3(a,0,0))
	D.batch(reel)
	footlight=D.lamp(cabinet,Vector3(.15,2.1,1.57),"ffb66d",1.14,4.1)
	speaker=AudioStreamPlayer3D.new()
	cabinet.add_child(speaker)
	speaker.stream=WALTZ
	speaker.position=Vector3(0,1.46,.46)
	speaker.unit_size=8.5
	speaker.max_distance=33.
	speaker.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED

func backdrop(n: Node3D) -> void:
	# A continuous run of cloth with varying pleat depth and a scalloped hem.
	var cloth:=MeshInstance3D.new()
	n.add_child(cloth)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PLEATS:=160
	const ROWS:=9
	for j in ROWS+1:
		var v:=float(j)/ROWS
		for i in PLEATS+1:
			var u:=float(i)/PLEATS
			var x:=(u-.5)*9.94
			var pleat:=sin(u*TAU*19.+.35*v+sin(u*19.))
			var folds:=(.152+.056*v)*pleat+.046*sin(8.*u*TAU)
			st.set_uv(Vector2(u*4.,v*2.7))
			st.add_vertex(Vector3(x,.028+6.6*v+.041*absf(pleat)*(1.-v),folds))
			if i==0 or j==0: continue
			var k:=i+j*(PLEATS+1)
			for vertex in [k-PLEATS-2,k-1,k,k-PLEATS-2,k,k-PLEATS-1]: st.add_index(vertex)
	st.generate_normals()
	cloth.mesh=st.commit()
	var velvet:=D.material("rug").duplicate() as StandardMaterial3D
	velvet.albedo_color=Color("922637")
	velvet.uv1_triplanar=false
	velvet.uv1_world_triplanar=false
	velvet.uv1_scale=Vector3.ONE
	velvet.cull_mode=BaseMaterial3D.CULL_DISABLED
	cloth.material_override=velvet
	# Keep the fabric separate from instanced wood and metal.
	cloth.reparent(self)
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		var arch:=D.pivot(n,Vector3(4.86*side,0.,.31))
		D.box(arch,Vector3(0,3.38,0),Vector3(.38,6.76,.39),"ink")
		for x in [-.135,0.,.135]:
			D.box(arch,Vector3(x,3.4,.221),Vector3(.052,6.7,.056),"gilt")
		for y in [.27,2.3,4.54,6.42]:
			D.box(arch,Vector3(0,y,0),Vector3(.59,.19,.63),"brass")
		D.disc(arch,Vector3(0,3.41,.28),.122,1.93,"bulb")
		for i in 16:
			var x:=float(i)/16.
			var a:=Vector3(4.84*x,6.51-.88*sin(PI*x),.42)
			var b:=Vector3(4.84*(x+.0625),6.51-.88*sin(PI*(x+.0625)),.42)
			a.x*=side
			b.x*=side
			D.rod(n,a,b,.032,"gilt")
			D.ball(n,a,Vector3.ONE*.091,"bulb")
		for j in 4:
			var length:=2.17-j*.28
			var elbow:=Vector3(side*(2.43+length),4.47-.21*j,.54)
			D.rod(n,Vector3(side*2.43,4.47-.21*j,.54),elbow,.046,"gilt")
			D.rod(n,elbow,elbow+Vector3(.11*side,.22,0.),.046,"brass")
	for j in 3:
		var size:=Vector3(5.1-.28*j,.87+.28*j,.13)
		D.box(n,Vector3(0,4.19,.425+.014*j),size,"gilt")
		D.box(n,Vector3(0,4.19,.491+.014*j),size-Vector3(.084,.084,.013),"ink")
	D.sign_text(n,Vector3(0,4.29,.612),"THE   LYRE",.506,"bulb")
	D.sign_text(n,Vector3(0,3.827,.62),"S U P P E R    C L U B",.126,"ivory")
	for i in range(-6,7):
		var length:=.77-absf(i)*.068
		D.box(n,Vector3(.127*i,4.89+length*.5,.414),Vector3(.084,length,.1),"brass")
		D.box(n,Vector3(.127*i,4.89+length*.46,.478),Vector3(.024,length*.92,.012),"bulb")
	for y in [2.83,2.92]:
		D.rod(n,Vector3(-1.07,y,.412),Vector3(1.07,y,.412),.015,"trim")
	D.lamp(n,Vector3(0,4.27,1.38),"ff9245",1.85,4.)

func instrument(n: Node3D) -> void:
	D.contact(n,Vector3.ZERO,Vector2(5.71,2.67))
	D.box(n,Vector3(0,.94,-.074),Vector3(3.43,1.76,.986),"wood")
	D.box(n,Vector3(0,1.33,.435),Vector3(3.34,.871,.224),"ink")
	D.box(n,Vector3(0,.42,.427),Vector3(3.35,.67,.087),"ink")
	for row in [[.1,1.24],[.751,1.51],[1.74,1.17],[1.824,1.25]]:
		D.box(n,Vector3(0,row[0],0),Vector3(3.59,.091,row[1]),"wood")
		D.box(n,Vector3(0,row[0]-.023,row[1]*.5),Vector3(3.6,.019,.019),"gilt")
	for side in [-1,1]:
		var edge: float=side*1.651
		D.box(n,Vector3(edge,1.286,.56),Vector3(.156,.84,.14),"wood")
		D.disc(n,Vector3(edge,.419,.659),.076,.64,"brass")
		for y in [.134,.229,.637,.702]: D.disc(n,Vector3(edge,y,.646),.102,.046,"gilt")
		D.box(n,Vector3(edge,.848,.57),Vector3(.152,.163,.479),"wood")
		for j in 3:
			var len:=.93-.16*j
			D.box(n,Vector3(side*(.551+len*.5),1.27+.093*j,.568),Vector3(len,.031,.023),"brass")
			D.box(n,Vector3(side*(.551+len),1.27+.093*j+.094,.568),Vector3(.031,.21,.023),"brass")
		for j in 8:
			var len:=.38-.027*absf(j-3.)
			D.box(n,Vector3(side*(.362+j*.143),.425,.481),Vector3(.024,len,.019),"gilt")
		# Frosted opal lamps on turned bases.
		var lamp:=D.pivot(n,Vector3(side*1.351,1.882,.145))
		D.disc(lamp,Vector3.ZERO,.151,.041,"iron")
		D.disc(lamp,Vector3.UP*.135,.031,.24,"gilt")
		D.disc(lamp,Vector3.UP*.241,.103,.071,"brass")
		D.ball(lamp,Vector3.UP*.406,Vector3(.29,.375,.29),"bulb")
		D.disc(lamp,Vector3.UP*.59,.061,.033,"gilt")
		for i in 6:
			var a:=i*PI/3.
			D.disc(lamp,Vector3(.146*sin(a),.414,.146*cos(a)),.007,.304,"brass")
	for i in [-1,0,1]: D.box(n,Vector3(.128*i,.112,.741),Vector3(.063,.036,.248),"brass",Vector3(-.16,0,0))
	D.box(n,Vector3(0,1.355,.566),Vector3(1.066,.638,.055),"gilt")
	D.box(n,Vector3(0,1.355,.601),Vector3(.939,.566,.041),"coal")
	D.box(n,Vector3(0,1.35,.635),Vector3(.787,.4,.011),"ivory")
	for i in 44:
		D.box(n,Vector3(.018*(i-21.5),1.33+.14*sin(i*.73),.649),Vector3(.009,.051+.036*sin(i*1.71),.008),"ink")
	D.disc(n,Vector3(0,1.137,.638),.057,.88,"gold",HORIZONTAL)
	D.sign_text(n,Vector3(0,1.003,.678),"B E L L    &    S O N S",.06,"bulb")
	D.sign_text(n,Vector3(0,.55,.49),"W A L T Z    •    10 ¢",.073,"ivory")
	# The club's last microphone and a cable fallen across the boards.
	var mic:=D.pivot(n,Vector3(-2.2,0.,-.11))
	D.disc(mic,Vector3.UP*.047,.274,.087,"iron")
	D.disc(mic,Vector3.UP*.848,.022,1.67,"steel")
	D.disc(mic,Vector3.UP*.953,.042,.127,"brass")
	D.box(mic,Vector3.UP*1.768,Vector3(.172,.277,.128),"steel")
	for i in 7: D.box(mic,Vector3(0,1.675+i*.031,.067),Vector3(.156,.014,.006),"ink")
	D.box(mic,Vector3(0,1.764,.07),Vector3(.016,.262,.011),"brass")
	for side in [-1,1]:
		D.rod(mic,Vector3.UP*1.48,Vector3(.118*side,1.592,0),.018,"gilt")
		D.rod(mic,Vector3(.118*side,1.592,0),Vector3(.118*side,1.771,0),.018,"gilt")
		D.disc(mic,Vector3(.101*side,1.768,0),.037,.065,"steel",HORIZONTAL)
	for i in 26:
		var a:=Vector3(.211*i,.024,.552*sin(.47*i))
		var b:=Vector3(.211*(i+1),.024,.552*sin(.47*(i+1)))
		D.rod(mic,a,b,.013,"ink")

func service(n: Node3D) -> void:
	var a:=D.pivot(n,n.to_local(L.TABLE))
	var desk:=D.pivot(n,n.to_local(L.BELL))
	D.box(desk,Vector3(0,1.39,-.248),Vector3(1.75,.531,.079),"brass")
	D.box(desk,Vector3(0,1.39,-.198),Vector3(1.69,.485,.053),"sea")
	D.sign_text(desk,Vector3(0,1.471,-.141),"KITCHEN",.161,"ivory")
	D.sign_text(desk,Vector3(0,1.249,-.137),"RING   FOR   SERVICE",.082,"bulb")
	D.disc(desk,Vector3(0,1.121,.329),.224,.073,"iron")
	D.ball(desk,Vector3(0,1.168,.329),Vector3(.375,.236,.375),"gilt")
	D.disc(desk,Vector3(0,1.3,.329),.031,.109,"brass")
	D.disc(desk,Vector3(0,1.364,.329),.071,.029,"steel")
	D.disc(a,Vector3(0,1.48,0),.018,.73,"brass")
	D.box(a,Vector3(0,1.858,0),Vector3(.265,.302,.265),"ink")
	for h in [1.70,2.016]:
		D.box(a,Vector3(0,h,0),Vector3(.292,.028,.292),"gilt")
	for i in 4:
		var yaw:=i*PI*.5
		D.sign_text(a,Vector3(.141*sin(yaw),1.858,.141*cos(yaw)),"4",.217,"bulb",yaw)
	# The cloches disappear once. The empty place settings stay.
	supper=D.pivot(self,L.TABLE)
	for i in [1,2,3,4]:
		var angle: float=i*TAU/5.
		var at:=Vector3(.61*sin(angle),1.103,.61*cos(angle))
		D.ball(supper,at,Vector3(.333,.245,.333),"steel")
		D.disc(supper,at,.174,.022,"gilt")
		D.ball(supper,at+Vector3.UP*.135,Vector3.ONE*.064,"brass")
	D.batch(supper)
	serving=D.pivot(self,L.TABLE)
	call_light=D.pivot(self,L.BELL)
	for part in [serving,call_light]:
		D.lamp(part,Vector3(0,1.89,-.42),"ffd88d",1.3,2.4)
		D.disc(part,Vector3(0,1.151,0),.048,.154,"bulb")
		part.visible=false

func keyboard(n: Node3D) -> void:
	for dark in [false,true]:
		var mesh:=BoxMesh.new()
		mesh.size=Vector3.ONE
		mesh.material=D.material("ink" if dark else "white")
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=25 if dark else 36
		var draw:=MultiMeshInstance3D.new()
		draw.multimesh=mm
		n.add_child(draw)
		keys.append(mm)
	var counts:=[0,0]
	for note in range(36,97):
		var dark:=int(note%12 in DARK_KEYS)
		var x: float=(counts[0]-17.5-.5*dark)*.087
		var size:=Vector3(.042,.063,.17) if dark else Vector3(.084,.059,.316)
		var rest:=Transform3D(Basis.IDENTITY.scaled(size),Vector3(x,.836+.063*dark,.689-.071*dark))
		rests.append(rest)
		index.append(Vector2i(dark,counts[dark]))
		keys[dark].set_instance_transform(counts[dark],rest)
		counts[dark]+=1

func pulse(t: float) -> void:
	for id in raised:
		var pair:=index[id]
		keys[pair.x].set_instance_transform(pair.y,rests[id])
	raised.clear()
	if t<0.: return
	for entry: Array in ROLL:
		var age: float=t-entry[0]*.01
		if age<0.: break
		if age>.196: continue
		var dip: float=(1.-smoothstep(.082,.196,age))*smoothstep(0.,.019,age)
		for j in range(1,entry.size()):
			var id: int=entry[j]-36
			var pair:=index[id]
			var key:=rests[id]
			key.origin.y-=.036*dip
			key.basis=Basis(Vector3.RIGHT,.095*dip)*key.basis
			keys[pair.x].set_instance_transform(pair.y,key)
			raised.append(id)

func refresh(w: Survival,eye: Camera3D) -> void:
	if not eye: return
	var roll:=w.site.lyre
	var distance:=eye.global_position.distance_squared_to(L.PIANO)
	visible=distance<48.*48.
	var audible:=distance<33.*33. and roll.playing(w)
	var t:=w.time-roll.song_start
	if not audible:
		if speaker.playing: speaker.stop()
		heard_wave=-1
	elif heard_wave!=roll.song_wave:
		heard_wave=roll.song_wave
		speaker.play(t)
	if not visible: return
	speaker.volume_db=linear_to_db(maxf(.0001,Prefs.music*1.65))
	var served:=roll.meal==L.Meal.SERVED
	supper.visible=roll.meal<=L.Meal.SERVED
	serving.visible=served
	call_light.visible=served
	var show_roll:=audible and distance<17.*17.
	if not show_roll and last_time<0.: return
	if show_roll and is_equal_approx(t,last_time): return
	last_time=t if show_roll else -1.
	reel.rotation.x=t*3.1 if show_roll else 0.
	pulse(last_time)
	var light_level:=.56 if not raised.is_empty() else 0.
	footlight.light_energy=1.19+light_level if show_roll else .99
