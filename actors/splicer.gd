class_name Splicer
extends CharacterBody3D

enum Mind { LISTEN, PURSUE, STRIKE, STUN, FALL }
enum Kind { THUGGISH, LEADHEAD, SPIDER, HOUDINI, KEEL, NITRO, BRUISER, DRONE, RIGGER, BULWARK, WELDER, ORDERLY }
const HEALTH := [81,70,62,104,880,100,176,77,650,189,145,111]
const SPEED := [2.26,1.95,3.8,2.4,2.68,2.32,2.88,4.2,2.04,2.54,2.28,3.01]
const DIST := [1.73,14.,1.98,10.5,2.36,17.,1.98,12.5,22.,2.15,12.,1.8]
const GAP := [1.55,1.61,1.28,2.16,1.46,3.8,1.72,1.25,1.84,2.21,2.64,1.41]
const HARM := [12,7,10,14,25,15,19,6,16,21,24,12]
var kind := 0
var team := MatchRules.Team.MOB
var guarding := false
var warning := 0.
var stroke:=0.
var freezing := 0.
var swarm := 0.
var vulnerable := 0.
var seek_id := 0
var brain := preload("res://actors/tactics.gd").new()
const Sidearm=preload("res://actors/revolver.gd")
var revolver: Sidearm
var special_model: Node3D
var survivor := false
var outfit: RefCounted
var deflect_until := 0.
var voice_rest := 0.

func braced() -> bool:
	return kind==Kind.BULWARK and hp>0 and vulnerable<=0. and stun<=.10 and freezing<=0. and swarm<=0.

func deflects(dir: Vector3,point: Vector3,ap: bool) -> bool:
	if not braced() or ap: return false
	var above:=point.y-position.y
	return above>.45 and above<1.50 and dir.dot(global_basis.z)>.53

func call_out(s: Node,cue: String) -> void:
	if voice_rest>0.: return
	s.fx(cue,position+Vector3.UP*1.41)
	voice_rest=3.2+.63*(eid%6)


func heavy() -> bool:
	return kind in [Kind.KEEL,Kind.RIGGER]

func angered(s: Node) -> void:
	if not guarding: return
	guarding=false
	warning=0.
	cooldown=1.42
	s.fx("steamcry",position)
	s.notify(0,"Защитник заметил угрозу")

func neutral() -> bool:
	return guarding and hp>0

var eid := 0
var hp := 0
var limit := 0
var shield := false
var ruptured := false
var mind := Mind.LISTEN
var rig := Rig.new()
var agent := NavigationAgent3D.new()
var cooldown := 1.
var nav_delay := 0.
var special := 3.
var stun := 0.
var burn := 0.
var tick := 0.
var source := 0
var tomb := 0.0
var marked := 0.
var speed := 0.
var target: Vector3
var yaw_goal := 0.
var focused := false
var detail := false
var anchor := Vector3.ZERO
var memory := Vector3.ZERO
var sense := 0.
var wander := 0.
var wound := 0.
var armour := 0.
var pace := 0.
var alert_sent := false
const NOISE := ["drag","safeties","hooks","steam","wheels","latch","cry","siren","pressure","clank","sputter","locker"]

func alert(point: Vector3) -> void:
	focused = true
	sense = 7.
	memory = point

var effect: OmniLight3D
var flame_mesh: Node3D
var shove := Vector3.ZERO

func _ready() -> void:
	collision_layer = 4
	survivor=get_parent().watch!=null
	collision_mask = 1|2|4|(32 if survivor else 0)
	if survivor:
		if kind==Kind.LEADHEAD: revolver=Sidearm.new()
		if heavy():
			team=MatchRules.Team.SALVAGE
			guarding=true
		elif kind==7: team=MatchRules.Team.MACHINES
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.74 if kind==Kind.SPIDER else 1.92
	shape.radius = .35
	if heavy():
		shape.height = 2.31 if survivor else 2.03
		shape.radius = .49
	if kind==7:
		shape.radius=.39
		shape.height=1.77
	col.shape = shape
	col.position.y = shape.height*.5
	add_child(col)
	add_child(rig)
	rig.build([0,1,2,3,4,1,0,1,4,0,0,1][kind],true,false,eid)
	if survivor and DisplayServer.get_name()!="headless":
		special_model=preload("res://actors/diving.gd").new()
		add_child(special_model)
		special_model.build(self)
		if not heavy() and kind!=Kind.DRONE:
			outfit=preload("res://actors/raider.gd").new()
			outfit.build(self)
	add_child(agent)
	agent.path_desired_distance = .43
	agent.target_desired_distance = .6
	agent.radius = .38
	agent.path_height_offset = 0.
	special = 1.6+fmod(eid*.61,2.)
	limit = HEALTH[kind]
	hp = limit
	# Follow the door route during defence even before a window of sight opens.
	effect = Deco.lamp(self,Vector3.UP*1.1,"ff550a",0,2.7)
	flame_mesh = Deco.pivot(rig)
	for j in 5:
		var a := j*TAU/5.0
		Deco.draw(flame_mesh,Vector3(.32*cos(a),1,.25*sin(a)),Vector3(.14,.66+j*.06,.15),"flame","cone")
	flame_mesh.visible = false

func hurt(amount: int,killer: int) -> void:
	if hp<=0 or shield or amount<=0: return
	if survivor:
		if guarding: angered(get_parent())
		if heavy() and vulnerable<=0.: amount=maxi(1,roundi(amount*.76))
		if kind==6 and freezing<=0. and amount<28: amount=roundi(amount*.76)
	hp -= amount
	wound = 1.
	if not heavy(): stun = maxf(stun,.087 if survivor else .21)
	if not survivor and kind==Kind.KEEL and not ruptured and hp<=limit/2:
		hp = limit/2
		shield = true
		armour = 6.
		burn = 0.
		stun = 0.
	marked = 1.9
	if hp<=0:
		stroke=0.
		mind = Mind.FALL
		collision_layer = 0
		collision_mask = 0
		if survivor:
			if kind in [Kind.WELDER,Kind.BULWARK]: get_parent().fx("clank",position)
			elif kind in [Kind.BRUISER,Kind.ORDERLY,Kind.NITRO]: call_out(get_parent(),"cry")
		Events.enemy_defeated.emit(killer,kind)

func think(dt: float,session: Node) -> void:
	if hp<=0:
		if survivor and tomb<.87:
			if tomb==0.:
				collision_mask=1|32
				velocity=(velocity+shove*1.46).limit_length(6.7)
			velocity.y-=dt*18.
			move_and_slide()
			if is_on_floor():
				velocity.x=move_toward(velocity.x,0.,dt*11.)
				velocity.z=move_toward(velocity.z,0.,dt*11.)
		tomb += dt
		return
	if survivor:
		brain.step(self,session,dt)
		return
	wound = maxf(0.,wound-dt*3.4)
	if armour>0.:
		armour -= dt
		if armour<=0:
			shield = false
			ruptured = true
			session.fx("blast",position+Vector3.UP)
	cooldown -= dt
	sense -= dt
	wander += dt
	nav_delay -= dt
	special -= dt
	stun = maxf(0,stun-dt*(4. if kind==Kind.KEEL else 1.))
	if burn>0:
		burn -= dt
		tick -= dt
		if tick<=0:
			tick = .46
			hurt(11,source)
			if hp<=0: return
	var prey: Resident
	var best := INF
	var visible_target := false
	var origin := position+Vector3.UP*1.34
	for p: Resident in session.players.values():
		if p.life!=Resident.Life.ALIVE: continue
		var distance := position.distance_to(p.position)
		var stealth := p.lean>.75 and not detail and kind!=Kind.KEEL and sense<=0.
		var facing := -transform.basis.z.dot(origin.direction_to(p.eye()))
		var vision := 28.
		if stealth: vision = 3.6 if facing<.28 else 11.
		elif not detail and sense<=0. and facing<-.22: vision = 9.
		var seen: bool = distance<vision and session.ray(origin,p.eye(),1).is_empty()
		var score := distance+(0 if seen else 32)
		if score<best:
			best = score
			prey = p
			visible_target = seen
	if visible_target:
		alert(prey.position)
		if not alert_sent:
			session.fx(NOISE[kind],origin)
			cooldown = maxf(.77,cooldown)
			alert_sent = true
	elif not detail and kind!=4 and sense<=0:
		focused = false
		alert_sent = false
	var heading := Vector3.ZERO
	mind = Mind.LISTEN
	if stun>0:
		mind = Mind.STUN
	elif prey and focused:
		var goal: Vector3 = prey.position if visible_target or detail or kind==4 else memory
		var delta := goal-position
		delta.y = 0
		var dist := delta.length()
		if dist>.1: rotation.y = atan2(-delta.x,-delta.z)
		if visible_target and dist<=DIST[kind] and absf(position.y-prey.position.y)<2.8:
			if kind in [1,3,4] and cooldown>.56:
				var side := delta.normalized().cross(Vector3.UP)*signf(sin(wander*1.6+eid))
				if session.ray(origin,origin+side*1.76,1).is_empty(): heading = side*.58
			mind = Mind.STRIKE
			if cooldown<=0:
				cooldown = GAP[kind]*(.77 if ruptured else 1.)
				session.attack(self,prey,origin)
		else:
			mind = Mind.PURSUE
			if nav_delay<=0:
				nav_delay = .27
				agent.target_position = goal
			if not visible_target or dist>2.7:
				if not agent.is_navigation_finished(): goal = agent.get_next_path_position()
			heading = goal-position
			heading.y = 0
			heading = heading.normalized()
		if visible_target and special<=0:
			if kind==Kind.KEEL and dist>4. and dist<14:
				special = 4.
				shove = delta.normalized()*9.
				session.fx("blast",origin)
			if kind==Kind.SPIDER and dist>2.2 and dist<8 and is_on_floor():
				velocity.y = 5.3
				shove = delta.normalized()*5.4
				special = 3.3
			if kind==Kind.HOUDINI:
				special = 5.1
				var map := get_world_3d().navigation_map
				var aim := NavigationServer3D.map_get_closest_point(map,prey.position+delta.normalized().rotated(Vector3.UP,1.81)*4)
				if aim.distance_to(position)<12 and session.ray(prey.eye(),aim+Vector3.UP,1).is_empty():
					session.fx("blink",origin,aim+Vector3.UP)
					position = aim+Vector3.UP*.1
	elif prey and best<70:
		var step_to := anchor+Vector3(sin(wander*.46+eid)*2.1,0,cos(wander*.39+eid)*1.6)
		if nav_delay<=0:
			nav_delay = .83
			agent.target_position = step_to
		if not agent.is_navigation_finished():
			heading = position.direction_to(agent.get_next_path_position())*.44
			if heading.length()>.1: rotation.y = lerp_angle(rotation.y,atan2(-heading.x,-heading.z),dt*4.)
	velocity.x = heading.x*SPEED[kind]+shove.x
	velocity.z = heading.z*SPEED[kind]+shove.z
	shove = shove.move_toward(Vector3.ZERO,dt*10)
	velocity.y -= dt*18
	move_and_slide()
	speed = Vector2(velocity.x,velocity.z).length()
	pace += speed*dt
	if pace>2.2:
		pace = 0.
		session.fx("step",position)

func visual(dt: float,client: bool) -> void:
	if client:
		position = position.lerp(target,minf(1,dt*17)) if position.distance_to(target)<4 else target
		rotation.y = lerp_angle(rotation.y,yaw_goal,minf(1,dt*18))
	marked = maxf(0,marked-dt)
	if special_model: special_model.animate(self,dt)
	rig.hit = wound
	if mind==Mind.FALL:
		rig.fall = tomb
		rig.pose(dt,0.,false,false,-1)
		if outfit: outfit.animate(self,dt)
		rig.position.y = -maxf(0,tomb-2.)
		effect.light_energy = 0
		flame_mesh.visible = false
		return
	if revolver: revolver.pose(self,dt)
	else: rig.pose(dt,speed,false,false,[0,1,-1,-1,-1 if survivor else 2,-1,0,-1,-1,0,-1,-1][kind],0.,mind==Mind.STRIKE)
	if stroke>0.: rig.melee(stroke,kind)
	if special_model and heavy(): special_model.brace(self)
	if outfit: outfit.animate(self,dt)
	effect.light_energy = 2.7 if shield or burn>0 or stun>0 or freezing>0 or swarm>0 else 0.
	effect.light_color = Color("69caff") if shield or stun>0 or freezing>0 else Color("ecc433" if swarm>0 else "ff6514")
	flame_mesh.visible = burn>0
	if kind==Kind.KEEL: rig.coils.visible = shield
	flame_mesh.rotation.y += dt*4
	rig.rotation.z = sin(stun*51)*.084 if stun>0 else 0.

func report() -> Array:
	var row: Array=[kind,position,rotation.y,hp,mind,speed,tomb,stun,burn,marked,limit,shield,ruptured,wound,focused,armour,guarding,freezing,swarm,vulnerable]
	if warning>0. or stroke>0. or revolver: row.append(warning)
	if stroke>0. or revolver: row.append(stroke)
	if revolver: row.append(revolver.pack())
	return row

func receive(row: Array,first: bool) -> void:
	target = row[1]
	if first: position = target
	yaw_goal = row[2]
	hp = row[3]
	mind = row[4]
	speed = row[5]
	tomb = row[6]
	stun = row[7]
	burn = row[8]
	marked = row[9]
	limit = row[10]
	shield = row[11]
	ruptured = row[12]
	wound = row[13]
	focused = row[14]
	armour = row[15]
	warning=row[20] if row.size()>20 else 0.
	stroke=row[21] if row.size()>21 else 0.
	if revolver and row.size()>22: revolver.receive(row[22])
	if row.size()>=20:
		guarding=row[16]
		freezing=row[17]
		swarm=row[18]
		vulnerable=row[19]
	if hp<=0: collision_layer = 0
