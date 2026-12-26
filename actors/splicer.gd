class_name Splicer
extends CharacterBody3D

enum Mind { LISTEN, PURSUE, STRIKE, STUN, FALL }
enum Kind { THUGGISH, LEADHEAD, SPIDER, HOUDINI, KEEL }
const HEALTH := [81,70,62,104,880]
const SPEED := [2.26,1.95,3.8,2.4,2.68]
const DIST := [1.73,14.,1.98,10.5,12.]
const GAP := [1.55,1.61,1.28,2.16,1.14]
const HARM := [12,7,10,14,13]
var kind := 0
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
var effect: OmniLight3D
var flame_mesh: Node3D
var shove := Vector3.ZERO

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1|2|4
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.74 if kind==Kind.SPIDER else 1.92
	shape.radius = .35
	if kind==Kind.KEEL:
		shape.height = 2.46
		shape.radius = .49
	col.shape = shape
	col.position.y = shape.height*.5
	add_child(col)
	add_child(rig)
	rig.build(kind,true)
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
	if hp<=0 or shield: return
	hp -= amount
	if kind==Kind.KEEL and not ruptured and hp<=limit/2:
		hp = limit/2
		shield = true
		burn = 0.
		stun = 0.
	marked = 1.9
	if hp<=0:
		mind = Mind.FALL
		collision_layer = 0
		collision_mask = 0
		Events.enemy_defeated.emit(killer,kind)

func think(dt: float,session: Node) -> void:
	if hp<=0:
		tomb += dt
		return
	cooldown -= dt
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
		var seen: bool = distance<28.0 and session.ray(origin,p.eye(),1).is_empty()
		var score := distance+(0 if seen else 32)
		if score<best:
			best = score
			prey = p
			visible_target = seen
	if visible_target and not focused:
		session.fx("cry",position)
		focused = true
	var heading := Vector3.ZERO
	mind = Mind.LISTEN
	if stun>0:
		mind = Mind.STUN
	elif prey and focused:
		var delta := prey.position-position
		delta.y = 0
		var dist := delta.length()
		if dist>.1: rotation.y = atan2(-delta.x,-delta.z)
		if visible_target and dist<=DIST[kind]:
			mind = Mind.STRIKE
			if cooldown<=0:
				cooldown = GAP[kind]*(.77 if ruptured else 1.)
				session.attack(self,prey,origin)
		else:
			mind = Mind.PURSUE
			if nav_delay<=0:
				nav_delay = .27
				agent.target_position = prey.position
			var goal := prey.position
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
	velocity.x = heading.x*SPEED[kind]+shove.x
	velocity.z = heading.z*SPEED[kind]+shove.z
	shove = shove.move_toward(Vector3.ZERO,dt*10)
	velocity.y -= dt*18
	move_and_slide()
	speed = Vector2(velocity.x,velocity.z).length()

func visual(dt: float,client: bool) -> void:
	if client:
		position = position.lerp(target,minf(1,dt*17)) if position.distance_to(target)<4 else target
		rotation.y = lerp_angle(rotation.y,yaw_goal,minf(1,dt*18))
	marked = maxf(0,marked-dt)
	if mind==Mind.FALL:
		rig.rotation.x = -minf(1.51,tomb*3.6)
		rig.position.y = minf(.22,tomb)-maxf(0,tomb-1.6)
		effect.light_energy = 0
		flame_mesh.visible = false
		return
	rig.pose(dt,speed,false,false,[0,1,-1,-1,2][kind])
	effect.light_energy = 2.7 if shield or burn>0 or stun>0 else 0.
	effect.light_color = Color("69caff") if shield or stun>0 else Color("ff6514")
	flame_mesh.visible = burn>0
	if kind==Kind.KEEL: rig.coils.visible = shield
	flame_mesh.rotation.y += dt*4
	rig.rotation.z = sin(stun*51)*.084 if stun>0 else 0.

func report() -> Array:
	return [kind,position,rotation.y,hp,mind,speed,tomb,stun,burn,marked,limit,shield,ruptured]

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
	if hp<=0: collision_layer = 0
