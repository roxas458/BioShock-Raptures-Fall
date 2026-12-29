class_name Resident
extends CharacterBody3D

const VIEW := preload("res://actors/viewmodel.tscn")
enum Life { ALIVE, DOWN, DEAD }
const RETURN_SECONDS:=4.
enum InputFlag { RUN=1, DUCK=2, TRIGGER=4, AIM=8, POWER=16 }
var uid := 1
var local := false
var slot := 0
var tag: Label3D
var hp := 100
var eve := 100.0
var life := Life.ALIVE
var timer := 0.0
var invulnerable := 0.0
var bag := Arsenal.new()
var gear := Depot.new()
var store := 0
var team := MatchRules.Team.WATCH
var drift := 0.
var inspection := false
var shown_shot := 0
var backoff := 0.
var shot_count := 0
var last_round: Array = []
var weapon := 1
var ability := 0
var reload_time := 0.
var delay := 0.
var buffered_weapon:=-1
var power_delay := 0.
var holding := -1
var pitch := 0.0

var lean := 0.0
var last_input := 0.
var move := Vector2.ZERO
var buttons := 0
var jump := false
var capsule := CapsuleShape3D.new()
@onready var volume := CollisionShape3D.new()
var rig: Rig
var camera: Camera3D
var view: Viewmodel
var stride := 0.0
var flash := 0.0
var hit_mark := 0.0
var speed := 0.0
var target: Vector3
var yaw_goal := 0.0
var recoil := 0.0

# The client sends controls, never a position. Frame numbers are local to
# one connection. Only the guest keeps displacements still in flight.
const LEAD_LIMIT:=30
var input_frame:=0
var held_frames:=0
var steps: Array[Vector3]=[]
var correction:=Vector3.ZERO
var missing_ticks:=0
var eye_height:=1.63
var last_eye:=Vector3.INF
var eye_step:=Vector3.ZERO

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1|4|8|32
	capsule.radius = .34
	capsule.height = 1.83
	volume.shape = capsule
	add_child(volume)
	volume.position.y = .915
	floor_snap_length = .42
	floor_constant_speed = true
	if local:
		camera = Camera3D.new()
		camera.fov = Prefs.fov
		camera.near = .014
		camera.far = 245.
		add_child(camera)
		camera.current = true
		camera.position.y = 1.63
		view = VIEW.instantiate()
		camera.add_child(view)
	else:
		rig = Rig.new()
		add_child(rig)
		rig.build(slot,false)
		tag=Deco.sign_text(rig,Vector3.UP*2.08,"0%d" % (slot+1),.18,"neon")
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.visible=Prefs.tags

func eye() -> Vector3:
	return position+Vector3.UP*(1.63-lean*.55)

func direction() -> Vector3:
	return Basis.from_euler(Vector3(pitch,rotation.y,0))*Vector3.FORWARD

func aim(yaw: float, vertical: float) -> void:
	rotation.y = wrapf(yaw,-PI,PI)
	pitch = clampf(vertical,-1.47,1.47)
	if camera and not inspection: camera.rotation.x=pitch+recoil

func can_aim() -> bool:
	return life==Life.ALIVE and weapon>0 and reload_time<=0. and holding<0 and not inspection and not (view and view.focus_power) and not (buttons&InputFlag.POWER)

func set_aim(enabled: bool) -> void:
	if enabled and can_aim(): buttons |= InputFlag.AIM
	else: buttons &= ~InputFlag.AIM

func sight_frame() -> Basis:
	return Basis.from_euler(Vector3(pitch+recoil,rotation.y+drift,0.))

func switch_to(id: int) -> void:
	if id==weapon or id<0 or id>4: return
	set_aim(false)
	weapon = id
	buffered_weapon=-1
	reload_time = 0
	delay = maxf(delay,.2)

func start_reload() -> void:
	if weapon>0 and reload_time<=0 and bag.supplies[weapon+1]>0 and bag.ammo[weapon]<Arsenal.CLIP[weapon]:
		buffered_weapon=-1
		reload_time = reload_interval()

func tube_fed() -> bool:
	return weapon==3 and is_inside_tree() and get_parent().watch!=null

func reload_interval() -> float:
	var duration: float=Arsenal.RELOAD[weapon]*(.75 if gear.upgrades[weapon]&8 else 1.)
	return duration/Arsenal.CLIP[weapon] if tube_fed() else duration

# Only the host moves shells from reserve. The timer doubles as the phase of
# the current insertion in a checkpoint or snapshot. Carry over frame overrun.
func advance_reload(dt: float) -> void:
	if reload_time<=0. or weapon==0: return
	var tube:=tube_fed()
	var interval:=reload_interval()
	reload_time=minf(interval,reload_time)-dt
	while reload_time<=0.00001:
		var count:=mini(Arsenal.CLIP[weapon]-bag.ammo[weapon],bag.supplies[weapon+1])
		var amount:=mini(count,1) if tube else count
		bag.ammo[weapon]+=amount
		bag.supplies[weapon+1]-=amount
		if tube and amount>0: get_parent().fx("shell",eye())
		if count<=amount:
			reload_time=0.
			break
		reload_time+=interval

func simulate(dt: float) -> void:
	invulnerable = maxf(0,invulnerable-dt)
	delay = maxf(0,delay-dt)
	power_delay = maxf(0,power_delay-dt)
	if not local:
		recoil=maxf(0.,recoil-dt*.42)
		drift=move_toward(drift,0.,dt*.17)
	last_input += dt
	if last_input>.5 or life!=Life.ALIVE:
		move = Vector2.ZERO
		buttons = 0
	if life!=Life.ALIVE:
		timer = maxf(0,timer-dt)
		reload_time = 0
	elif power_delay<=0 and holding<0:
		eve = minf(100,eve+dt*2.7*(1+int(bag.supplies[7])))
	advance_reload(dt)
	if not local and input_frame>0: held_frames=mini(held_frames+1,LEAD_LIMIT)
	walk_body(dt)

func walk_body(dt: float) -> void:
	var duck := (buttons & InputFlag.DUCK)!=0 or life!=Life.ALIVE
	lean = move_toward(lean,1.0 if duck else 0.,dt*6.6)
	if not is_equal_approx(capsule.height,1.83-lean*.55):
		capsule.height = 1.83-lean*.55
		volume.position.y = capsule.height*.5
	var wet: bool = get_parent().level.underwater(position)
	var walk := 2.26 if duck else (5.65 if buttons&InputFlag.RUN else 3.47)
	if wet: walk *= .63
	var desired := transform.basis*Vector3(move.x,0,move.y)*walk
	velocity.x = move_toward(velocity.x,desired.x,dt*30)
	velocity.z = move_toward(velocity.z,desired.z,dt*30)
	if is_on_floor():
		velocity.y = 6.3 if jump and not duck else 0.
	else: velocity.y -= dt*18.0
	jump = false
	move_and_slide()
	speed = Vector2(velocity.x,velocity.z).length() if is_on_floor() else 0.

func predict(dt: float) -> void:
	input_frame+=1
	if life!=Life.ALIVE: return
	# Don't keep walking away from the last known world on a broken link.
	missing_ticks+=1
	if missing_ticks>LEAD_LIMIT:
		speed=0.
		velocity=Vector3.ZERO
		steps.clear()
		correction=Vector3.ZERO
		jump=false
		return
	var origin:=position
	walk_body(dt)
	steps.append(position-origin)
	if steps.size()>LEAD_LIMIT: steps.pop_front()
	# Corrections are not inputs and must never be replayed as steps.
	if not correction.is_zero_approx():
		var adjust:=correction*minf(1.,dt*16.) if correction.length_squared()>.0001 else correction
		var before:=position
		if move_and_collide(adjust): correction=Vector3.ZERO
		else: correction-=position-before

func reconcile(row: Array,first: bool) -> void:
	var warp: bool=first or life!=row[8] or target.distance_squared_to(position)>9. or missing_ticks>LEAD_LIMIT
	missing_ticks=0
	if warp:
		last_eye=Vector3.INF
		eye_step=Vector3.ZERO
		steps.clear()
		correction=Vector3.ZERO
		position=target
		velocity=Vector3.ZERO
		jump=false
		return
	if life!=Life.ALIVE or row.size()<24: return
	var unconfirmed:=clampi(input_frame-int(row[23]),0,steps.size())
	while steps.size()>unconfirmed: steps.pop_front()
	var expected:=target
	for displacement in steps: expected+=displacement
	correction=expected-position

func damage(amount: int,solo: bool) -> void:
	if life!=Life.ALIVE or invulnerable>0: return
	hp = maxi(0,hp-roundi(amount*.75 if bag.supplies[6] else amount))
	flash = .58
	if hp==0 and get_parent().watch: get_parent().watch.stats[slot][3]+=1
	if hp==0:
		buffered_weapon=-1
		life = Life.DEAD if solo else Life.DOWN
		timer = RETURN_SECONDS if solo else (22. if kitchen_aid() else 16.)

func kitchen_aid() -> bool:
	# Standalone saved residents are also restored without a scene tree.
	if not is_inside_tree() or not get_parent().watch: return false
	return get_parent().watch.site.lyre.meal==Defence.Lyre.Meal.KITCHEN

func revive(respawn: bool,at:=Vector3.ZERO) -> void:
	last_eye=Vector3.INF
	eye_step=Vector3.ZERO
	if respawn:
		position = at
		velocity = Vector3.ZERO
		reload_time=0.
		lean=0.
		flash=0.
		recoil=0.
		drift=0.
		if rig: rig.fall=0.
		hp = 100
		eve = 80
		bag.supplies[2] = maxi(bag.supplies[2],18)
		bag.ammo[1] = 6
		aim(0,0)
	else: hp = 52
	invulnerable = 5. if kitchen_aid() else 3.
	life = Life.ALIVE
	timer = 0

func out_until_clear() -> bool:
	return life==Life.DEAD and gear.returns_left()==0

func recover_after_wave(checkpoint: Vector3) -> void:
	# Leave a pending Vita-Chamber countdown intact.
	if life==Life.DOWN or out_until_clear():
		revive(true,Meridian.return_point(checkpoint,slot))

func inspect_body(enabled: bool) -> void:
	if not local or enabled==inspection: return
	inspection=enabled
	last_eye=Vector3.INF
	eye_step=Vector3.ZERO
	if inspection and not rig:
		rig=Rig.new()
		add_child(rig)
		rig.build(slot,false)
	if rig: rig.visible=inspection
	camera.position=Vector3.UP*(1.63-lean*.55)
	view.visible=not inspection and life==Life.ALIVE

func show_shot(serial: int) -> void:
	if serial<=shown_shot: return
	shown_shot=serial
	if rig:
		rig.kick=1.
		rig.field.fire()

# Interpolate only the eye between fixed ticks. Aim, collision queries and
# the host's shot origin never wait for the next presentation frame.
func present_eye(fraction: float) -> void:
	if eye_step==Vector3.ZERO: return
	camera.position=Vector3.UP*eye_height-(basis.transposed()*eye_step)*(1.-fraction)

func visual(dt: float,client: bool) -> void:
	if client and (not local or life!=Life.ALIVE):
		position = position.lerp(target,minf(1,dt*18)) if position.distance_to(target)<3 else target
		if not local: rotation.y = lerp_angle(rotation.y,yaw_goal,minf(dt*18,1))
	flash = maxf(0,flash-dt)
	hit_mark = maxf(0,hit_mark-dt)
	stride += speed*dt
	if stride>2.21:
		stride = 0
		Events.sound.emit("step",position)
	if rig and rig.visible:
		var duration:=reload_interval()
		var remaining:=reload_time/duration if duration>0. else 0.
		rig.hit=clampf(flash*1.72,0.,1.)
		var fallen:=1.04 if life==Life.DEAD else (.29 if life==Life.DOWN else 0.)
		rig.fall=move_toward(rig.fall,fallen,dt*1.75)
		rig.pose(dt,speed,lean>.5,life!=Life.ALIVE,-1 if buttons&InputFlag.POWER else weapon,pitch,bool(buttons&InputFlag.AIM),remaining)
		rig.field.fittings(rig,weapon,gear.upgrades[weapon])
	if camera:
		var target_zoom:=can_aim() and bool(buttons&InputFlag.AIM)
		if weapon!=view.selected or inspection: view.precision=0.
		view.precision = move_toward(view.precision,1. if target_zoom else 0.,dt*5.8)
		camera.fov = Prefs.fov*lerpf(1.,.51 if weapon==4 else .75,view.precision)
		recoil = maxf(0,recoil-dt*.42)
		var y := 1.63-lean*.55+sin(stride*2.84)*minf(.033,speed*.005)*Prefs.bob*.01*(1.-view.precision)
		eye_height=lerpf(eye_height,.47 if life!=Life.ALIVE else y,minf(1,16*dt))
		camera.position=Vector3.UP*eye_height
		var here:=position+camera.position
		eye_step=here-last_eye if not inspection and here.distance_squared_to(last_eye)<.16 else Vector3.ZERO
		last_eye=here
		camera.rotation.x = pitch+recoil
		camera.rotation.z = lerpf(camera.rotation.z,.26 if life!=Life.ALIVE else 0.,minf(1,dt*6))
		if inspection:
			var offset:=Vector3(.68,.27,2.44)
			var to:=eye()+global_basis*offset
			var obstruction: Dictionary=get_parent().ray(eye(),to,1|8|32)
			var room:=1. if obstruction.is_empty() else clampf((eye().distance_to(obstruction.position)-.21)/offset.length(),0.,1.)
			rig.visible=room>.29
			camera.position=Vector3.UP*y+(offset*room if rig.visible else Vector3.ZERO)
			if rig.visible:
				camera.look_at(eye()+direction()*8.)
				view.visible=false
				return
		view.visible = life==Life.ALIVE
		var wall: Dictionary=get_parent().ray(eye(),eye()+direction()*1.04,1|8)
		var lower: float=1.-clampf(eye().distance_to(wall.position)-.05,0.,1.) if not wall.is_empty() else 0.
		backoff=move_toward(backoff,lower,dt*9.)
		drift=move_toward(drift,0.,dt*.17)
		camera.rotation.y=drift
		var load_phase:=clampf(reload_time/reload_interval(),0.,1.) if weapon>0 and reload_time>0. else 0.
		view.motion(dt,weapon,ability,speed,load_phase*Arsenal.RELOAD[weapon],holding>=0)
		view.fittings(gear.upgrades[weapon])
		if weapon==4 and view.precision>.85: view.visible=false
		if backoff>.01:
			view.right.position.z+=backoff*.29
			view.right.rotation.x-=backoff*1.12
			view.right.position.y-=backoff*.13

func report(network:=false) -> Array:
	var row: Array=[slot,position,rotation.y,pitch,speed,lean,hp,eve,life,timer,weapon,ability,reload_time,bag.ammo,bag.supplies,bag.money,holding,delay,gear.pack(),power_delay]
	# Only snapshots carry these transient fields. Checkpoints retain their 20 entries.
	if network:
		row.append_array([buttons&(InputFlag.AIM|InputFlag.POWER),shot_count])
		if not last_round.is_empty() and delay>0.: row.append(last_round)
		if input_frame>0 and not local:
			if row.size()==22: row.append([])
			# One sample normally drives two physics ticks. Include host
			# ticks already spent holding it between packets.
			row.append(input_frame+maxi(held_frames-1,0))
	return row

func receive(row: Array,first: bool) -> void:
	target = row[1]
	yaw_goal = row[2]
	if local: reconcile(row,first)
	if first or not local or (life!=Life.ALIVE and row[8]==Life.ALIVE):
		pitch = row[3]
		if first or local: rotation.y = yaw_goal
	if first: position = target
	if not local or steps.is_empty() or row[8]!=Life.ALIVE:
		speed = row[4]
		lean = row[5]
	if hp>row[6]: flash = .58
	hp = row[6]
	eve = row[7]
	life = row[8]
	timer = row[9]
	weapon = row[10]
	ability = row[11]
	reload_time = row[12]
	bag.ammo = row[13]
	bag.supplies = row[14]
	bag.money = row[15]
	holding = row[16]
	delay = row[17]
	if row.size()>=20:
		gear.unpack(row[18])
		power_delay=row[19]
	if row.size()>=22:
		if not local: buttons=row[20]
		shot_count=row[21]
		if first: shown_shot=shot_count
		elif shot_count>shown_shot:
			if row.size()>22 and not row[22].is_empty():
				var shot: Array=row[22]
				get_parent().play_fx(shot[0],shot[1],shot[2],uid,shot[3],shot_count)
			else: show_shot(shot_count)
