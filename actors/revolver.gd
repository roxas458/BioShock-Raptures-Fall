extends RefCounted
## Leadheads follow a target briefly, then commit to one sight line.
## Only the authority traces the shot. Clients animate the replicated aim.
const SIGHT_TIME:=.68
const LOCK_TIME:=.36
const REFILL_TIME:=2.42
const CAPACITY:=6
const HEIGHT:=1.42
var rounds:=CAPACITY
var ready_in:=0.
var aim_time:=0.
var target:=0
var point:=Vector3.ZERO
var sight_bead: MeshInstance3D

func pack() -> Array:
	return [aim_time,ready_in,point,rounds]

func receive(data: Array) -> void:
	aim_time=data[0]
	ready_in=data[1]
	point=data[2]
	rounds=data[3]

func sight_in(f: Splicer,s: Node,p: Resident) -> void:
	if rounds<=0 or ready_in>0. or aim_time>0.: return
	aim_time=SIGHT_TIME
	target=p.uid
	point=p.eye()-Vector3.UP*.09
	s.fx("hammer",f.position+Vector3.UP*HEIGHT)

func cancel(f: Splicer) -> void:
	aim_time=0.
	target=0
	f.cooldown=maxf(f.cooldown,.54)

func advance(f: Splicer,s: Node,dt: float) -> void:
	if ready_in>0.:
		ready_in=maxf(0.,ready_in-dt)
		if ready_in<=0.: rounds=CAPACITY
		return
	if aim_time<=0.: return
	if f.stun>0. or f.swarm>0. or f.freezing>0. or f.hp<=0:
		cancel(f)
		return
	var from:=f.position+Vector3.UP*HEIGHT
	if aim_time>LOCK_TIME:
		var p: Resident=s.players.get(target)
		if not p or p.life!=Resident.Life.ALIVE or not s.ray(from,p.eye(),1|8|32).is_empty():
			cancel(f)
			return
		point=p.eye()-Vector3.UP*.09
	aim_time=maxf(0.,aim_time-dt)
	if aim_time>0.: return
	target=0
	rounds-=1
	# The swing and recovery together retain the original rate of fire.
	f.cooldown=Splicer.GAP[f.kind]-SIGHT_TIME
	var end:=from+from.direction_to(point)*24.
	var contact: Dictionary=s.ray(from,end,1|2|8|32)
	if not contact.is_empty(): end=contact.position
	s.fx("revolver",from,end,-f.eid,0 if not contact.is_empty() else -1)
	var body: Node=contact.get("collider")
	if body is Resident and body.life==Resident.Life.ALIVE:
		s.enemy_hit(f,body,roundi(Splicer.HARM[f.kind]*s.watch.rules.threat(s.watch.wave)))
	elif body is StaticBody3D and not body.has_meta("board") and not body.has_meta("fuel"):
		s.fx("dent",end,contact.normal)
	if rounds==0:
		ready_in=REFILL_TIME
		f.cooldown=REFILL_TIME
		s.fx("action",from)

func pose(f: Splicer,dt: float) -> void:
	var lining_up:=aim_time>0. and f.hp>0
	var line: Vector3=point-(f.position+Vector3.UP*HEIGHT)
	var angle:=atan2(line.y,Vector2(line.x,line.z).length()) if lining_up else 0.
	f.rig.pose(dt,f.speed,false,false,1,angle,lining_up,ready_in/REFILL_TIME)
	if not f.rig.muzzle: return
	if not is_instance_valid(sight_bead):
		sight_bead=Deco.ball(f.rig.muzzle,Vector3(0,.044,-.006),Vector3.ONE*.033,"bulb")
		sight_bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight_bead.visible=lining_up and aim_time<=LOCK_TIME
	if sight_bead.visible: sight_bead.scale=Vector3.ONE*(.033+.042*(1.-aim_time/LOCK_TIME))
