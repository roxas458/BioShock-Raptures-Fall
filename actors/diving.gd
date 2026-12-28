extends Node3D
const D=preload("res://world/deco.gd")
const AX=Vector3(PI/2,0,0)
var ports: Array[MeshInstance3D]=[]
var bit: Node3D
var child: Rig
var visor: OmniLight3D
var rotor: Node3D
var time:=0.
var escaped:=0.
var escape:=Vector3.INF
var last_state:=-1
var insects: Node3D
var frost: Node3D

# Move on the floor, independently of the guardian's turns. Don't swing a
# passenger through cover just because the suit pivoted on the other side.
var side_goal:=Vector3.INF
var sample_at:=0.
var search:=0.
var reach:=0.
var winding:=0.
var faceglass:=ShaderMaterial.new()
var warding:=0.
var caution:=false

func track_child(f: Splicer,dt: float) -> void:
	var game:=f.get_parent()
	if not child.top_level:
		var rest:=child.global_transform
		child.top_level=true
		child.global_transform=rest
	if caution!=(f.warning>0.):
		caution=f.warning>0.
		sample_at=0.
	if time>=sample_at or side_goal==Vector3.INF:
		sample_at=time+.125
		var waist:=f.global_position+Vector3.UP*.8
		var choices:=[Vector3(1.34,0,-.58),Vector3(-1.28,0,-.34),Vector3(.32,0,1.26),Vector3(.72,0,-.07)]
		if caution: choices.push_front(Vector3(.99,0,1.12))
		for offset: Vector3 in choices:
			var dest:=f.to_global(offset)
			var ground: Dictionary=game.ray(dest+Vector3.UP*.76,dest-Vector3.UP*.87,1)
			if ground.is_empty() or ground.normal.y<.64: continue
			if not game.ray(waist,ground.position+Vector3.UP*.83,1|8|32).is_empty(): continue
			side_goal=ground.position
			break
	if side_goal==Vector3.INF: side_goal=f.global_position
	var previous:=child.global_position
	var destination:=previous.move_toward(side_goal,dt*2.85)
	var delta:=destination-previous
	if delta.length_squared()>.00001:
		var spot: Dictionary=game.ray(destination+Vector3.UP*.43,destination-Vector3.UP*.56,1)
		if not spot.is_empty() and spot.normal.y>.65 and game.ray(previous+Vector3.UP*.63,destination+Vector3.UP*.63,1|8|32).is_empty():
			child.global_position=spot.position
	if child.global_position.distance_squared_to(side_goal)>12.25:
		# Recover from a server correction, not part of ordinary walking.
		child.global_position=side_goal
	var speed:=minf(2.85,previous.distance_to(child.global_position)/maxf(dt,.001))
	var stop:=speed<.13 and f.speed<.18
	var settle:=smoothstep(1.72,2.38,fmod(time,9.3))*(1.-smoothstep(4.3,4.87,fmod(time,9.3)))
	search=move_toward(search,settle if stop and not caution else 0.,dt*2.31)
	var face:=atan2(-delta.x,-delta.z) if speed>.13 else f.rotation.y+.18*sin(time*1.41)
	child.rotation.y=lerp_angle(child.rotation.y,face,minf(1.,dt*7.))
	child.pose(dt,speed*1.41,search>.52,false,-1,-.15-.36*search)
	child.rotate_joint(1,-.04-.67*search,-.16*search,-.08*search)
	child.rotate_joint(3,-.17-.26*search+.1*sin(time*1.6),-.54*(1.-search)+.19*sin(time),.033*sin(time*2.5))
	child.rotate_joint(10,.47+.092*sin(time*1.8)+.53*search,0.,-.18)
	child.rotate_joint(11,.99-.87*search,0.,-.21)
	child.rotate_joint(13,.31+.82*search-.23*child.swing*sin(child.step),0.,.26)
	child.rotate_joint(14,.29+.3*search,0.,-.19)

# Woven braid on the dress, scalloped shirt-front, buttons and a back bow.
func piping() -> void:
	var apron:=child.attach(1)
	for side in [-1,1]:
		var last:=Vector3(0,.202,-.16)
		for j in 9:
			var next:=Vector3(side*(.01+.016*j),.203+.00163*j*j,-.162+.00067*j*j)
			D.rod(apron,last,next,.0061,"ivory")
			last=next
		D.ball(apron,Vector3(.072*side,.019,.157),Vector3(.144,.136,.083),"rose")
		D.box(apron,Vector3(.069*side,-.096,.167),Vector3(.076,.224,.015),"wine",Vector3(.16,0,side*.26))
	for i in 4: D.ball(apron,Vector3(0,.05+.043*i,-.168),Vector3.ONE*.022,"ivory")
	D.batch(apron)

# A separate breech, steam lines and hydraulic saddle for the rivet variant.
func riveter() -> void:
	D.box(bit,Vector3(-.031,-.206,-.15),Vector3(.176,.37,.09),"patina")
	D.disc(bit,Vector3(0,-.611,0),.117,.244,"steel")
	for h in [.18,.27,.39,.62]:
		D.disc(bit,Vector3(-.113,-h,.058),.044,.097,"brass")
	for side in [-1,1]:
		D.rod(bit,Vector3(.124*side,-.06,.06),Vector3(.121*side,-.67,.019),.023,"brass")
		D.disc(bit,Vector3(.102*side,-.54,-.068),.042,.297,"steel")
	for i in 6:
		D.box(bit,Vector3(0,-.466-i*.032,-.114),Vector3(.153,.017,.041),"iron")
	D.disc(bit,Vector3.DOWN*.771,.132,.093,"brass")
	D.disc(bit,Vector3.DOWN*.813,.114,.061,"ink")
	D.disc(bit,Vector3.DOWN*.853,.048,.036,"flame")

func build(f: Splicer) -> void:
	var r:=f.rig
	if f.heavy(): suit(r,f.kind==4)
	elif f.kind==7:
		r.visible=false
		rotor=D.pivot(self,Vector3.UP*1.35)
		D.ball(rotor,Vector3.ZERO,Vector3(.68,.46,.74),"patina")
		D.disc(rotor,Vector3(0,.01,-.33),.16,.19,"brass",AX)
		D.ball(rotor,Vector3(0,.01,-.438),Vector3(.26,.26,.081),"alarm")
		D.disc(rotor,Vector3.UP*.28,.061,.24,"steel")
		bit=D.pivot(rotor,Vector3.UP*.4)
		for j in 3:
			var n:=D.pivot(bit,Vector3.ZERO,j*TAU/3.)
			D.box(n,Vector3(.37,0,0),Vector3(.76,.028,.102),"brass",Vector3(.18,0,0))
		for k in [-1,1]:
			D.disc(rotor,Vector3(k*.24,-.18,-.21),.056,.61,"iron",AX)
		D.contact(self,Vector3.ZERO,Vector2(.94,.94))
	elif f.kind==5:
		var hand:=r.attach(15)
		for j in 3:
			D.disc(hand,Vector3(.051*(j-1),-.14,0),.029,.274,"red")
			D.disc(hand,Vector3(.051*(j-1),-.14,0),.033,.087,"coal")
		D.ball(hand,Vector3(0,.03,0),Vector3.ONE*.065,"flame")
	elif f.kind==6:
		r.scale=Vector3(1.25,1.06,1.25)
		var chest:=r.attach(1)
		for j in 5: D.box(chest,Vector3(0,.295-j*.069,-.145),Vector3(.425,.072,.16),"patina")
		for side in [-1,1]: D.ball(chest,Vector3(.239*side,.283,0),Vector3(.22,.235,.31),"iron")

# Rigid gear is batched per joint, never across bones. Portholes and drill
# remain independent so their materials and angles can follow the fight.
func suit(r: Rig,ram: bool) -> void:
	var body:=r.attach(1)
	r.scale=Vector3(1.43,1.14,1.48)
	D.ball(body,Vector3(0,.068,.04),Vector3(.79,.96,.72),"hide")
	D.ball(body,Vector3(0,.175,-.06),Vector3(.864,.78,.743),"patina")
	D.disc(body,Vector3(0,-.057,0),.391,.095,"iron")
	D.disc(body,Vector3(0,-.016,0),.397,.017,"steel")
	for j in 17:
		var a:=TAU*j/17.
		D.ball(body,Vector3(.395*sin(a),-.063,.395*cos(a)),Vector3.ONE*.027,"gilt")
	D.box(body,Vector3(0,-.08,-.403),Vector3(.135,.095,.023),"brass")
	D.box(body,Vector3(0,-.08,-.421),Vector3(.098,.053,.024),"iron")
	var helmet:=D.pivot(body,Vector3(0,.5,-.221))
	D.ball(helmet,Vector3.ZERO,Vector3(.697,.732,.765),"iron" if ram else "patina")
	for j in 4:
		D.disc(helmet,Vector3(0,-.154-j*.034,.024),.374+j*.007,.029,"steel" if j==1 else ("gilt" if j==3 else "iron"))
	for side in [-1,1]:
		var shoulder:=r.attach(10 if side<0 else 13)
		var upper:=D.pivot(shoulder,Vector3(side*.131,0,0))
		D.ball(upper,Vector3(.048*side,-.053,0),Vector3(.453,.54,.508),"hide")
		D.ball(upper,Vector3(.056*side,.06,0),Vector3(.491,.38,.536),"patina")
		D.disc(upper,Vector3(side*.056,-.014,0),.26,.051,"steel")
		D.disc(upper,Vector3(.063*side,.019,0),.251,.027,"brass")
		for j in 5: D.disc(upper,Vector3(.044*side,-.097-j*.061,0),.182-j*.009,.046,"iron" if j%2==0 else "hide")
		for j in 11:
			var a:=j*TAU/11.
			D.ball(upper,Vector3(side*.056+.259*sin(a),-.014,.259*cos(a)),Vector3.ONE*.029,"brass")
		var sleeve:=r.attach(11 if side<0 else 14)
		D.ball(sleeve,Vector3(.071*side,0.,0),Vector3(.341,.275,.322),"patina")
		D.ball(sleeve,Vector3(.075*side,-.122,0),Vector3(.302,.484,.369),"hide")
		for j in 4: D.disc(sleeve,Vector3(.056*side,-.198-j*.034,0),.156,.027,"steel" if j in [0,3] else "iron")
		D.ball(sleeve,Vector3(.047*side,-.37,0),Vector3(.231,.34,.233),"hide")
		for j in 4:
			D.ball(sleeve,Vector3(.015*side,-.477,.051*j-.083),Vector3(.098,.184,.073),"iron")
		var leg:=r.attach(4 if side<0 else 7)
		D.ball(leg,Vector3(.023*side,-.18,0),Vector3(.334,.708,.377),"hide")
		for j in 5:
			D.disc(leg,Vector3(.015*side,-.102-.067*j,0),.17-j*.005,.052,"hide" if j!=2 else "iron")
		var shin:=r.attach(5 if side<0 else 8)
		D.ball(shin,Vector3(0,-.19,0),Vector3(.323,.59,.357),"hide")
		D.ball(shin,Vector3(0,-.005,-.107),Vector3(.276,.291,.205),"patina")
		for j in 4: D.disc(shin,Vector3(0,-.126-.06*j,0),.159,.042,"steel" if not j else "iron")
		var boot:=r.attach(6 if side<0 else 9)
		D.ball(boot,Vector3(0,.032,-.054),Vector3(.364,.287,.516),"iron")
		D.ball(boot,Vector3(0,-.004,-.189),Vector3(.352,.218,.36),"patina")
		D.ball(boot,Vector3(0,-.072,-.084),Vector3(.393,.122,.592),"iron")
		D.disc(boot,Vector3(0,.114,0),.177,.049,"steel")
		for node in [shoulder,sleeve,leg,shin,boot]: D.batch(node)
		D.disc(body,Vector3(.183*side,.324,.349),.152,.966,"patina")
		D.ball(body,Vector3(.183*side,.812,.349),Vector3(.305,.264,.307),"iron")
		for y in [-.103,.24,.709]: D.disc(body,Vector3(.183*side,y,.349),.166,.049,"steel")
		var path:=Curve3D.new()
		path.add_point(Vector3(.19*side,.824,.34),Vector3.ZERO,Vector3(.039*side,.284,0))
		path.add_point(Vector3(.516*side,.48,.074),Vector3(.024*side,.37,.11),Vector3(-.021*side,-.14,-.12))
		path.add_point(Vector3(.273*side,.316,-.32),Vector3(.142*side,.017,.024))
		for j in 32:
			var d:=path.get_baked_length()/32.
			D.rod(body,path.sample_baked(j*d),path.sample_baked((j+1)*d),.042 if j%2 else .037,"coal" if j%2 else "iron")
		D.disc(helmet,Vector3(.368*side,.027,0),.089,.172,"gilt",Vector3(0,0,PI/2))
		D.disc(helmet,Vector3(.451*side,.027,0),.064,.042,"iron",Vector3(0,0,PI/2))
	# Three protective rails, with a brass collar and a cross brace.
	for ring in [-1,0,1]:
		for j in 23:
			var a:float=TAU*j/23.
			var b:float=TAU*(j+1)/23.
			var rot:=Basis(Vector3.UP,ring*.91) if ring else Basis(Vector3.FORWARD,PI*.5)
			D.rod(helmet,rot*Vector3(0,.435*sin(a),.455*cos(a)),rot*Vector3(0,.435*sin(b),.455*cos(b)),.014,"steel")
	var mounts: Array[Node3D]=[]
	var points: Array=[Vector2(0,.91),Vector2(.6,.58),Vector2(-.6,.58),Vector2(0,.34),Vector2(-.41,-.184),Vector2(.41,-.184),Vector2(1.09,.22),Vector2(-1.09,.22)]
	if not ram: points=[Vector2(0,.49),Vector2(.45,-.08),Vector2(-.45,-.08)]
	for angle: Vector2 in points:
		var n:=D.pivot(helmet,Vector3.ZERO,angle.x)
		n.rotation.x=angle.y
		D.disc(n,Vector3.FORWARD*.36,.086,.084,"iron",AX)
		D.disc(n,Vector3.FORWARD*.401,.078,.018,"gilt",AX)
		D.disc(n,Vector3.FORWARD*.413,.069,.018,"coal",AX)
		mounts.append(n)
	# Cast rings and studs surround the lenses, with an outer guard
	# that follows the helmet rather than swinging with the drill.
	for side in [-1,1]:
		var last:=Vector3(.171*side,-.344,-.282)
		for j in 17:
			var a:=lerpf(-1.04,1.31,j/16.)
			var tip:=Vector3(.171*side,.426*sin(a),-.461*cos(a))
			D.rod(helmet,last,tip,.011,"steel")
			if j%4==0: D.ball(helmet,tip,Vector3.ONE*.038,"brass")
			last=tip
		var plug:=Vector3(.28*side,.017,-.266)
		D.rod(body,plug,Vector3(.274*side,.244,-.33),.034,"gilt")
		for i in 6:
			D.disc(body,plug+Vector3.UP*(.023*i),.046,.012,"steel")
	for n in mounts:
		for j in 8:
			var a:=j*PI*.25
			D.ball(n,Vector3(.078*sin(a),.078*cos(a),-.411),Vector3.ONE*.009,"steel")
	D.batch(body)
	faceglass.shader=preload("res://actors/porthole.gdshader")
	for n in mounts: ports.append(D.ball(n,Vector3.FORWARD*.42,Vector3(.124,.124,.063),"bulb"))
	visor=D.lamp(helmet,Vector3(0,.078,-.601),"f5dd42",.41,1.1)
	visor.light_specular=0.
	var hand:=r.attach(15)
	bit=D.pivot(hand,Vector3(.054,-.082,0))
	if ram:
		D.disc(bit,Vector3.UP*.021,.186,.23,"iron")
		D.disc(bit,Vector3.DOWN*.054,.203,.053,"brass")
		D.draw(bit,Vector3.DOWN*.491,Vector3(.36,.88,.36),"iron","cone",Vector3(PI,0,0))
		D.batch(bit)
		var blade:=SurfaceTool.new()
		blade.begin(Mesh.PRIMITIVE_TRIANGLES)
		blade.set_material(D.material("steel"))
		for j in 193:
			var u:=j/192.
			var a:=u*TAU*4.25
			var radius:=(1.-u)*.173
			for k in 3:
				var breadth: float=[-.018,.064*(1.-u)+.01,-.018][k]
				blade.add_vertex(Vector3(cos(a)*(radius+breadth),-.1-u*.807-k*.027,sin(a)*(radius+breadth)))
			if j:
				for k in 2:
					var v:=j*3+k
					for i in [v-3,v-2,v,v,v-2,v+1]: blade.add_index(i)
		blade.generate_normals()
		var spiral:=MeshInstance3D.new()
		spiral.mesh=blade.commit()
		bit.add_child(spiral)
	else:
		D.box(bit,Vector3.DOWN*.144,Vector3(.23,.36,.25),"steel")
		D.disc(bit,Vector3.DOWN*.42,.083,.73,"iron")
		for j in 4: D.disc(bit,Vector3.DOWN*(.36+j*.1),.093,.035,"brass")
		for j in 7: D.disc(bit,Vector3(.11,-.19,.048*j-.11),.027,.276,"gilt")
		riveter()
		D.batch(bit)
	sister()
	piping()

func sister() -> void:
	child=Rig.new()
	add_child(child)
	child.build(8,false,true)
	child.scale=Vector3(.695,.673,.695)
	child.position=Vector3(1.36,0,-.56)
	child.bones.set_bone_pose_scale(3,Vector3(1.43,1.34,1.42))
	var dress:=child.attach(0)
	D.disc(dress,Vector3.UP*.066,.19,.075,"wine")
	D.disc(dress,Vector3.UP*.037,.194,.015,"ivory")
	for side in [-1,1]:
		D.ball(dress,Vector3(.071*side,.074,.164),Vector3(.167,.107,.099),"rose")
		D.ball(child.neck,Vector3(.121*side,.025,.073),Vector3(.134,.162,.126),"3a231b")
		D.draw(child.neck,Vector3(.106*side,.148,.019),Vector3(.121,.06,.054),"wine","ball",Vector3(0,0,.51*side))
		var collar:=child.attach(1)
		D.draw(collar,Vector3(.072*side,.326,-.137),Vector3(.147,.104,.045),"ivory","ball",Vector3(0,0,.21*side))
		var sleeve:=child.attach(10 if side<0 else 13)
		D.ball(sleeve,Vector3(0,-.057,0),Vector3(.185,.222,.189),"822b34")
		D.disc(sleeve,Vector3.DOWN*.134,.077,.022,"ivory")
		var foot:=child.attach(6 if side<0 else 9)
		D.ball(foot,Vector3(0,-.058,-.064),Vector3(.118,.108,.237),"bf967a")
		for j in 5:
			D.ball(foot,Vector3((j-2)*.021*side,-.08,-.18+.007*j),Vector3(.034-j*.002,.047,.061-j*.004),"bf967a")
		D.batch(foot)
	for e in child.eyes:
		var iris:=D.ball(e,Vector3(0,0,-.015),Vector3(.03,.022,.01),"bulb")
		var glow:=D.material("bulb").duplicate() as StandardMaterial3D
		glow.albedo_color=Color("ffbb3c")
		glow.emission=Color("ff8b18")
		glow.emission_energy_multiplier=3.1
		iris.material_override=glow
	var hand_l:=child.attach(12)
	D.disc(hand_l,Vector3.DOWN*.037,.048,.495,"brass")
	D.disc(hand_l,Vector3.DOWN*.07,.05,.22,"alarm")
	D.disc(hand_l,Vector3.UP*.223,.051,.041,"iron")
	D.rod(hand_l,Vector3.DOWN*.257,Vector3.DOWN*.59,.008,"steel")

func animate(f: Splicer,dt: float) -> void:
	time+=dt
	if f.swarm>0 and not insects:
		insects=D.pivot(self,Vector3.UP*1.32)
		for j in 17:
			D.ball(insects,Vector3(.51*sin(j*2.7),.48*cos(j*2.31),.47*cos(j*2.7)),Vector3(.059,.034,.04),"ochre")
	if insects:
		insects.visible=f.swarm>0
		insects.rotation.y=time*6.3
	if f.freezing>0 and not frost:
		frost=D.pivot(self)
		for k in 8:
			var a:=k*TAU/8.
			D.draw(frost,Vector3(.26*sin(a),.49,.22*cos(a)),Vector3(.226,1.19+.44*sin(3.*a),.204),"89cded","cone",Vector3(.16*cos(a),0,-.17*sin(a)))
	if frost: frost.visible=f.freezing>0
	if rotor:
		bit.rotation.y+=dt*31.
		rotor.position.y=1.34+.096*sin(time*4.)-minf(1.19,f.tomb*3.4)
		rotor.rotation.z=.13*sin(time*2.7)+minf(f.tomb,1.65)
	if not child: return
	var state:=(3 if f.warning>0. else 0) if f.guarding else (2 if f.vulnerable>0. else 1)
	if last_state!=state:
		last_state=state
		visor.light_color=Color(["ffe62f","ff3219","70dbff","ff800d"][state])
		faceglass.set_shader_parameter("tint",visor.light_color)
		faceglass.set_shader_parameter("caution",state==3)
		faceglass.set_shader_parameter("surge",1. if state==2 else .0)
		for lens in ports: lens.material_override=faceglass
	warding=move_toward(warding,1. if f.warning>0. else 0.,dt*3.4)
	if f.kind==4:
		winding=move_toward(winding,1.8 if f.guarding else (31. if f.vulnerable>1.82 else 14.),dt*47.)
		bit.rotation.y+=dt*winding
	if f.guarding:
		track_child(f,dt)
	else:
		if escape==Vector3.INF:
			# Detach from the attacker's movement and run away on level ground.
			var start:=child.global_position
			var way:=f.global_basis.z
			var hit: Dictionary=f.get_parent().ray(start+Vector3.UP,start+Vector3.UP+way*5.7,1|32)
			var dist:=5.6 if hit.is_empty() else maxf(0.,start.distance_to(hit.position)-.72)
			escape=start+dist*way
			child.top_level=true
			child.global_position=start
			child.rotation.y=atan2(-way.x,-way.z)
			child.scale=Vector3(.695,.673,.695)
		escaped+=dt
		var walking:=Vector2(child.global_position.x-escape.x,child.global_position.z-escape.z).length()>.12
		if walking:
			var dest:=child.global_position.move_toward(escape,dt*3.1)
			var floor_hit: Dictionary=f.get_parent().ray(dest+Vector3.UP*.5,dest-Vector3.UP*.6,1)
			if not floor_hit.is_empty(): child.global_position=floor_hit.position
			else: escape=child.global_position
		child.pose(dt,3.1 if walking else 0.,not walking,false,-1)
		child.visible=escaped<2.8
	if f.hp<=0: visor.light_energy=0.

func brace(f: Splicer) -> void:
	if not child: return
	var r:=f.rig
	var charge:=1. if f.vulnerable>1.84 or f.kind==8 and not f.guarding else 0.
	reach=lerpf(reach,charge,.33)
	var winding_back:=smoothstep(.0,.68,f.vulnerable)*(1.-smoothstep(1.38,1.94,f.vulnerable))
	var recoil:=sin(PI*r.kick)
	var sweep:=sin(time*1.03)*.12 if f.guarding else 0.
	var heavy_step:=absf(sin(r.step))*r.swing
	r.bones.set_bone_pose_position(0,Vector3(.066*r.weight,.948-.072*heavy_step-.082*winding_back,.02))
	r.rotate_joint(1,-.162-.142*winding_back+.17*recoil+.021*sin(time*2.7),sweep-.19*recoil-.17*r.weight,.082*r.weight-.06*winding_back)
	var swing:=sin(r.step)*r.swing
	for j in 2:
		var side:=1. if j else -1.
		var leg:=4+j*3
		var arm:=10+j*3
		r.bones.set_bone_pose_position(leg,Vector3(.169*side,-.012,0.))
		r.bones.set_bone_pose_position(arm,Vector3(.296*side,.281,.003))
		r.rotate_joint(leg,swing*side*.78+.23,0.,.104*side)
		r.rotate_joint(leg+1,-.38-maxf(0.,cos(r.step)*side)*r.swing*.62)
		r.rotate_joint(leg+2,.16,side*.11,-.1*side)
		r.rotate_joint(arm,.22+(.98*warding if not j else 0.)+(.56*reach if j else -.14*reach)-swing*side*.36+.34*recoil,0.,(.44-.17*reach)*side)
		r.rotate_joint(arm+1,(.91 if j else .38)+r.kick*.24-.29*winding_back,0.,-.54*side)
