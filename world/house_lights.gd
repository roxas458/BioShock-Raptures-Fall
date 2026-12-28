extends Node3D
## A fixture is mounted above an existing route, never added to the collision
## shell. The plate, moving parts, sound and pool of light share one transform.
const D:=preload("res://world/deco.gd")
const AX:=Vector3(PI/2,0,0)
enum { CLOCK, FAN, RECORD, SWITCHBOARD, THEATRE, PRESSURE, SIGNAL, PROJECTOR }
# FloorPlan.PLACES order: centre, facing, mechanism, inscription, enamel,
# point source, suspension height. Tunnels hang from the side conduits.
const STATIONS:=[
	[Vector3(0,7.23,31.43),0.,CLOCK,"ORPHEUS   •   NIGHT DESK","wine","station",10.],
	[Vector3(-35.6,3.54,16.3),PI,FAN,"MASON   /   LAUNDRY","sea","valve",10.],
	[Vector3(39.1,4.36,20.6),PI,RECORD,"LAST DANCE   •   1 AM","wine","station",10.],
	[Vector3(-6.3,4.13,-9.6),0.,CLOCK,"KING ST.   •   ARCADE","jade","hullcreak",10.],
	[Vector3(-32.8,3.98,-35.82),0.,THEATRE,"SURGERY   •   06","sea","porcelain",10.],
	[Vector3(32.1,3.87,-35.5),0.,PRESSURE,"COLD STORE   /   B","sea","valve",10.],
	[Vector3(0,3.4,-49),PI/2,FAN,"STEAM BATH","iron","valve",6.4],
	[Vector3(-24,3.92,-72.6),0.,SIGNAL,"WEST   •   QUAY","sea","hullcreak",7.6],
	[Vector3(24,3.92,-91.4),PI,SIGNAL,"EAST   •   ST. HELEN","wine","hullcreak",7.6],
	[Vector3(4.,3.66,-81),PI/2,CLOCK,"TRANSFER   •   06 / 07","iron","hullcreak",6.6],
	[Vector3(-29,4.1,-117.8),0.,PRESSURE,"BOILER   •   3","wine","valve",10.],
	[Vector3(24,4.2,-112),0.,CLOCK,"MUTUAL CREDIT   •   TELLERS","sea","station",10.],
	[Vector3(-19,3.96,-157),0.,SIGNAL,"BERTH 9   •   KEEP CLEAR","iron","hullcreak",10.],
	[Vector3(31.5,4.48,-162.4),PI,RECORD,"ATLANTIC   •   LIVE","rose","station",10.],
	[Vector3(-67.4,3.96,15.1),0.,SWITCHBOARD,"LAST COLLECTION   •   5 PM","sea","station",10.],
	[Vector3(68,4.47,20.5),PI,PROJECTOR,"REX   /   TONIGHT AT 8","wine","station",10.],
	[Vector3(-43,3.54,-87.5),0.,THEATRE,"BRIGHTON   •   FIRST AID","jade","porcelain",8.6],
	[Vector3(41.8,4.37,-71),0.,SWITCHBOARD,"BELL   •   TRUNK CALLS","iron","station",10.],
	[Vector3(-71.6,4.16,-115.3),0.,SWITCHBOARD,"WATCH   /   DISPATCH","sea","station",10.],
	[Vector3(-72,4.65,-153.4),0.,PROJECTOR,"COURIER   •   LATE EDITION","wine","valve",10.],
	[Vector3(-60.5,4.09,53.84),PI,FAN,"FINCH'S   •   FRESH AIR","jade","porcelain",10.]]
const RANGE_SQ:=38.*38.
const ACOUSTIC_RADIUS:=24.
const SINGLETS:=["hullcreak","valve","station","porcelain"]
var fixtures: Array[Node3D]=[]
var spinners: Array[Node3D]=[]
var panels: Array[Node3D]=[]
var lights: Array[OmniLight3D]=[]
var sources: Array[AudioStreamPlayer3D]=[]
var sound_ids: Array[int]=[-1,-1]
var due: Array[float]=[0.,0.]
var next_check:=-1.
var last_eye:=Vector3.INF
var active: Array[int]=[]
var rng:=RandomNumberGenerator.new()

static func valid() -> bool:
	if STATIONS.size()!=FloorPlan.PLACES.size(): return false
	for i in STATIONS.size():
		if FloorPlan.area(STATIONS[i][0])!=i or not STATIONS[i][5] in SINGLETS: return false
	return true

func build() -> void:
	rng.seed=417
	for id in STATIONS.size():
		var entry: Array=STATIONS[id]
		var n:=D.pivot(self,entry[0],entry[1])
		fixtures.append(n)
		n.visible=false
		var frame:=D.pivot(n)
		var rot:=D.pivot(n)
		var power:=D.pivot(n)
		spinners.append(rot)
		panels.append(power)
		var finish: String=entry[4]
		var lamp: String="bulb" if finish=="wine" or id in [0,3,11,14,20] else "neon"
		var height: float=entry[6]-n.position.y
		var spread:=1.52 if entry[2] in [SWITCHBOARD,PROJECTOR,PRESSURE] else 1.18
		for s in [-1,1]:
			var x: float=s*(2.7 if id in [6,7,8,9] else spread)
			D.rod(frame,Vector3(x,height,0),Vector3(spread*s,.16,0),.035,"iron")
			D.disc(frame,Vector3(x,height,0),.128,.14,"brass")
			D.disc(frame,Vector3(spread*s,.27,0),.077,.25,"gilt")
			D.rod(frame,Vector3(spread*s,.27,0),Vector3(0,.27,0),.061,"iron")
			# Brass wing tips with a stepped outline; the unlit back remains legible.
			for i in 3:
				var x1:=spread+.19*(3-i)
				D.box(frame,Vector3(.5*s*x1,.12-.15*i,0),Vector3(x1,.105,.15),"brass")
				D.box(frame,Vector3(.5*s*x1,.12-.15*i,.085),Vector3(x1-.028,.052,.028),finish)
			D.rod(frame,Vector3(spread*s,.135,0),Vector3(s*(spread-.27),-.71,0),.036,"gilt")
		D.box(frame,Vector3(0,-.8,0),Vector3(3.83,.49,.26),"gilt")
		D.box(frame,Vector3(0,-.8,0),Vector3(3.76,.424,.29),finish)
		# Stepped sockets and enamel inlays use the same material batches
		# as the plate. A matched pair on the reverse faces the return route.
		for side in [-1,1]:
			for j in 3:
				var x: float=side*(1.847+.087*j)
				var h:=.62-.112*j
				D.box(frame,Vector3(x,-.8,0),Vector3(.059,h,.306),"gilt")
				D.box(frame,Vector3(x,-.8,0),Vector3(.036,h-.083,.318),finish)
		for j in 2:
			D.box(frame,Vector3(0,-1.085-j*.052,0),Vector3(3.43-.42*j,.026,.148),"gilt")
		for s in [-1,1]:
			D.sign_text(frame,Vector3(0,-.808,s*.152),entry[3],.168,"ivory",PI if s<0 else 0.)
			D.disc(power,Vector3(1.776*s,-.80,0),.05,.32,lamp,AX)
		match entry[2]:
			CLOCK: dial(frame,rot,power,lamp,false)
			FAN: fan(frame,rot,power)
			RECORD: record(frame,rot,power,lamp)
			SWITCHBOARD: exchange(frame,rot,power,finish,lamp)
			THEATRE: surgery(frame,rot,power,lamp)
			PRESSURE: dial(frame,rot,power,lamp,true)
			SIGNAL: signal_frame(frame,rot,power,finish)
			PROJECTOR: reels(frame,rot,power,lamp)
		D.batch(frame)
		D.batch(power)
		if entry[2]==PROJECTOR:
			for disk in rot.get_children(): D.batch(disk)
		else: D.batch(rot)
		var light:=D.lamp(power,Vector3(0,-1.23,.37),"ffbd7d" if lamp=="bulb" else "6ad8ce",1.17,5.3)
		lights.append(light)
	for cue in SINGLETS: Audio.clip(cue)
	for i in 2:
		var player:=AudioStreamPlayer3D.new()
		player.max_distance=ACOUSTIC_RADIUS
		player.unit_size=6.8
		player.attenuation_filter_cutoff_hz=4700.
		add_child(player)
		sources.append(player)

func dial(n: Node3D,rot: Node3D,power: Node3D,hue: String,pressure: bool) -> void:
	for shape in [[.88,.28,"iron"],[.825,.31,"gilt"],[.762,.34,"ink"],[.696,.365,"ivory"]]:
		D.disc(n,Vector3.UP*.15,shape[0],shape[1],shape[2],AX)
	rot.position=Vector3(0,.15,.218)
	for i in 60:
		var a:=i*TAU/60.
		var v:=Vector3(sin(a),cos(a),0)
		var thick:=i%5==0
		D.box(n,rot.position+v*.602,Vector3(.032 if thick else .009,.119 if thick else .052,.014),"wine" if pressure and i>13 and i<23 else "ink",Vector3(0,0,-a))
		if thick: D.disc(power,rot.position+v*.789,.025,.02,hue,AX)
	D.rod(rot,Vector3.DOWN*.15,Vector3.UP*.554,.023,"rose")
	D.disc(rot,Vector3.ZERO,.063,.071,"brass",AX)
	D.sign_text(n,Vector3(0,-.154,.20),"P S I" if pressure else "ORPHEUS",.073,"ink")
	if not pressure:
		# Raised quarter-hour indices. Keep them behind both moving hands.
		for i in 4:
			var a:=i*PI*.5
			for sign_x in [-1,1]:
				var offset:=Vector3(.028*sign_x,.467,.19).rotated(Vector3.FORWARD,a)
				D.box(n,Vector3.UP*.15+offset,Vector3(.02,.104,.01),"ink",Vector3(0,0,-a))
	if pressure:
		for s in [-1,1]:
			D.disc(n,Vector3(s*1.17,0,.15),.17,1.04,"patina")
			for y in [-.45,-.18,.18,.45]: D.disc(n,Vector3(s*1.17,y,.15),.183,.052,"brass")
	else: D.rod(n,Vector3(0,.15,.196),Vector3(-.382,.295,.196),.032,"ink")

func fan(n: Node3D,rot: Node3D,power: Node3D) -> void:
	D.disc(n,Vector3.UP*.146,.82,.26,"patina",AX)
	D.disc(n,Vector3.UP*.146,.747,.272,"ink",AX)
	rot.position=Vector3(0,.146,.196)
	for j in 6:
		var blade:=D.pivot(rot)
		blade.rotation.z=j*PI/3
		D.box(blade,Vector3(0,.377,0),Vector3(.216,.582,.033),"steel",Vector3(.06,.206,.28))
	for j in 13:
		var y: float=(j-6)*.11
		var x:=sqrt(.74*.74-y*y)
		D.rod(n,Vector3(-x,.146+y,.27),Vector3(x,.146+y,.27),.014,"iron")
	D.disc(n,Vector3(0,.146,.255),.171,.143,"gilt",AX)
	D.disc(power,Vector3(0,.146,.334),.079,.024,"neon",AX)

func record(n: Node3D,rot: Node3D,power: Node3D,hue: String) -> void:
	rot.position=Vector3.UP*.19
	D.disc(n,rot.position,.837,.24,"gilt",AX)
	D.disc(rot,Vector3.BACK*.125,.792,.09,"ink",AX)
	for i in 7: D.disc(rot,Vector3.BACK*(.17+.002*i),.742-.053*i,.003,"coal" if i%2 else "ink",AX)
	D.disc(rot,Vector3.BACK*.21,.289,.052,"rose",AX)
	D.disc(rot,Vector3.BACK*.244,.073,.02,"gold",AX)
	D.box(rot,Vector3(.036,.16,.246),Vector3(.241,.037,.018),"ivory")
	for s in [-1,1]:
		for i in 5: D.box(power,Vector3(s*(.988+.133*i),.344-.059*i,.14),Vector3(.049,.97-.125*i,.061),hue)
	D.rod(n,Vector3(.976,.58,.32),Vector3(.508,-.138,.32),.041,"brass")
	D.box(n,Vector3(.508,-.138,.29),Vector3(.184,.088,.15),"ivory",Vector3(0,0,.35))

func exchange(n: Node3D,rot: Node3D,power: Node3D,finish: String,hue: String) -> void:
	D.box(n,Vector3(0,.046,0),Vector3(2.84,1.15,.42),"wood")
	D.box(n,Vector3(0,.046,.202),Vector3(2.66,1.07,.074),finish)
	for j in 11:
		var x: float=(j-5)*.242
		for y in [-.277,.026,.338]:
			D.disc(n,Vector3(x,y,.242),.091,.077,"brass",AX)
			D.disc(power if (j+roundi(y*14))%4==0 else n,Vector3(x,y,.28),.061,.045,hue if (j+roundi(y*14))%4==0 else "coal",AX)
		if j%4==0:
			D.rod(n,Vector3(x,.026,.303),Vector3(x+.124,-.414,.45),.013,"ink")
			D.rod(n,Vector3(x+.124,-.414,.45),Vector3(x+.242,-.277,.303),.013,"ink")
	D.box(rot,Vector3(0,.338,.331),Vector3(.177,.159,.05),"alarm")

func surgery(n: Node3D,rot: Node3D,power: Node3D,hue: String) -> void:
	for s in [-1,1]:
		D.rod(n,Vector3(0,.32,0),Vector3(1.59*s,.82,.42),.047,"steel")
		D.disc(n,Vector3(1.59*s,.53,.42),.047,.58,"brass")
		var shade:=D.pivot(n,Vector3(1.59*s,.24,.42))
		shade.rotation.z=-s*.32
		D.disc(shade,Vector3.ZERO,.523,.228,"patina")
		D.disc(shade,Vector3.DOWN*.12,.481,.083,"gilt")
		var bulbs:=D.pivot(power,shade.position)
		bulbs.rotation.z=shade.rotation.z
		for i in 7: D.ball(bulbs,Vector3(.3*sin(i*TAU/7.),-.178,.3*cos(i*TAU/7.)),Vector3(.17,.142,.17),"bulb")
	D.disc(n,Vector3.UP*.135,.72,.26,"iron",AX)
	D.disc(n,Vector3.UP*.135,.659,.32,"ivory",AX)
	for s in [Vector3(.256,.948,.052),Vector3(.948,.256,.052)]: D.box(n,Vector3(0,.135,.18),s,"rose")
	D.disc(rot,Vector3(0,.135,.239),.092,.047,hue,AX)

func signal_frame(n: Node3D,rot: Node3D,power: Node3D,finish: String) -> void:
	D.box(n,Vector3(0,.062,.032),Vector3(2.37,1.19,.44),"brass")
	D.box(n,Vector3(0,.062,.057),Vector3(2.28,1.09,.446),finish)
	for j in 3:
		var p:=Vector3(.712*(j-1),.072,.281)
		D.disc(n,p,.327,.17,"iron",AX)
		D.disc(n,p+Vector3.BACK*.079,.268,.044,"ink",AX)
		D.disc(power if j!=1 else rot,p+Vector3.BACK*.112,.224,.029,["alarm","bulb","neon"][j],AX)
		D.box(n,p+Vector3(0,.312,.138),Vector3(.619,.078,.426),"iron")

func reels(n: Node3D,rot: Node3D,power: Node3D,hue: String) -> void:
	D.box(n,Vector3(.0,-.174,0),Vector3(2.11,.754,.41),"patina")
	for s in [-1,1]:
		var p:=Vector3(s*.667,.367,.247)
		D.disc(n,p,.629,.127,"iron",AX)
		D.disc(n,p+Vector3.BACK*.072,.568,.032,"ink",AX)
		var disk:=D.pivot(rot,p)
		D.disc(disk,Vector3.BACK*.125,.16,.113,"gilt",AX)
		for i in 6:
			var a:=i*TAU/6.
			D.rod(disk,Vector3.BACK*.106,Vector3(.55*cos(a),.55*sin(a),.106),.047,"steel")
	D.disc(power,Vector3(.0,-.251,.239),.192,.15,hue,AX)

func select_near(eye: Vector3,t: float) -> void:
	active.clear()
	var closest: Array[int]=[]
	for i in fixtures.size():
		var distance:=eye.distance_squared_to(fixtures[i].position)
		fixtures[i].visible=distance<RANGE_SQ
		if not fixtures[i].visible: continue
		active.append(i)
		if distance<ACOUSTIC_RADIUS*ACOUSTIC_RADIUS:
			if closest.is_empty() or distance<eye.distance_squared_to(fixtures[closest[0]].position): closest.push_front(i)
			else: closest.append(i)
	if closest.size()>1:
		var second:=closest[1]
		for i in closest:
			if i!=closest[0] and eye.distance_squared_to(fixtures[i].position)<eye.distance_squared_to(fixtures[second].position): second=i
		closest.resize(2)
		closest[1]=second
	for j in 2:
		if sound_ids[j] in closest:
			closest.erase(sound_ids[j])
		else:
			sources[j].stop()
			sound_ids[j]=-1
	for id in closest:
		var channel:=sound_ids.find(-1)
		sound_ids[channel]=id
		due[channel]=t+.13
		sources[channel].position=fixtures[id].position
	last_eye=eye
	next_check=t+.21

func refresh(w: Survival,eye: Camera3D) -> void:
	if not eye or not is_instance_valid(eye): return
	var t:=w.time
	if t>=next_check or eye.global_position.distance_squared_to(last_eye)>25.: select_near(eye.global_position,t)
	for id in active:
		var rot:=spinners[id]
		var mode: int=STATIONS[id][2]
		var power:=not w.site.blackout
		var flicker:=sin(t*3.1+id*.43)+sin(t*7.9+id*.77)>1.94
		panels[id].visible=power and not flicker
		lights[id].light_energy=1.36+.14*sin(t*3.5+id)
		if not power:
			if mode in [THEATRE,SIGNAL,SWITCHBOARD]: rot.visible=false
			continue
		match mode:
			CLOCK: rot.rotation.z=-floor(t+id*13.)*TAU/60.
			PRESSURE: rot.rotation.z=-1.24+.24*sin(t*2.7)+.031*sin(t*28.)
			FAN: rot.rotation.z=t*(3.25+id*.119)
			RECORD: rot.rotation.z=-t*3.49
			SWITCHBOARD:
				rot.visible=not flicker
				rot.position.x=(int(t*1.6+id)%11-5)*.242
			SIGNAL: rot.visible=fmod(t+id,2.1)<1.
			THEATRE: rot.visible=not flicker
			PROJECTOR:
				for disk in rot.get_children(): disk.rotation.z=t*2.84
	for j in 2:
		var i:=sound_ids[j]
		if i<0: continue
		var speaker:=sources[j]
		var cue: String=STATIONS[i][5]
		var electric:=cue in ["valve","station"]
		if electric and w.site.blackout:
			if speaker.playing: speaker.stop()
			continue
		var level:=.48 if cue=="porcelain" else (.36 if cue=="station" else .21)
		speaker.volume_db=linear_to_db(maxf(.0001,Prefs.ambience*level*(.51 if w.air>0 else 1.)))
		if t<due[j] or speaker.playing or Prefs.ambience<=0.: continue
		speaker.stream=Audio.clip(cue)
		speaker.pitch_scale=rng.randf_range(.85,1.06)
		speaker.play()
		due[j]=t+speaker.stream.get_length()/speaker.pitch_scale+rng.randf_range(3.,11.)
