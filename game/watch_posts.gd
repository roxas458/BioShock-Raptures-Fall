extends Node3D
## The host owns targeting and fire. All peers see the same clearance and
## broken lenses via the regular story snapshot, even after a late join.
const POINTS := [Vector3(14,3,-116),Vector3(25,2.96,-142),Vector3(1,3.8,-153),
	Vector3(-22,3.9,-165),Vector3(-37,3.9,-149),Vector3(12,3.5,-166)]
const D := preload("res://world/deco.gd")
var cooldown := [0.,0.,0.,0.,0.,0.]
var aim := [0,0,0,0,0,0]
var mount: Array[Node3D] = []
var lamp: Array[MeshInstance3D] = []
var core: Array[OmniLight3D] = []
var active := -1
var hits := -1

func _ready() -> void:
	for i in POINTS.size():
		var body := StaticBody3D.new()
		body.collision_layer = 16
		body.collision_mask = 0
		add_child(body)
		body.set_meta("post",i)
		body.position = POINTS[i]
		D.collider(body,Vector3.ZERO,Vector3.ONE*.94)
		if DisplayServer.get_name()=="headless": continue
		var tower := D.pivot(body)
		D.rod(body,Vector3.UP*.1,Vector3.UP*(10.-body.position.y),.045,"iron")
		D.disc(body,Vector3.UP*.44,.2,.13,"brass")
		D.box(tower,Vector3.ZERO,Vector3(.66,.49,.79),"patina")
		D.box(tower,Vector3.UP*.24,Vector3(.76,.051,.99),"brass")
		for j in 5: D.box(tower,Vector3(0,.18-j*.08,.411),Vector3(.57,.043,.041),"steel")
		for side in [-1,1]:
			D.disc(tower,Vector3(side*.31,-.23,-.33),.069,.81,"iron",Vector3(PI*.5,0,0))
		D.disc(tower,Vector3.FORWARD*.45,.195,.16,"gilt",Vector3(PI*.5,0,0))
		D.batch(tower)
		lamp.append(D.ball(tower,Vector3.FORWARD*.53,Vector3(.29,.29,.135),"bulb"))
		core.append(D.lamp(tower,Vector3.FORWARD*.75,"ffbc6d",1.3,4.))
		mount.append(tower)

func break_lens(s: Node,i: int) -> void:
	if s.story.disabled & (1<<i): return
	s.story.disabled |= 1<<i
	s.fx("shock",POINTS[i],POINTS[i]+Vector3.DOWN*.76)
	s.notify(0,"Пост охраны отключён")

static func policy(ch: Chapter) -> int:
	if ch.stage<39: return 0
	if ch.stage<=Chapter.Stage.OFFLINE or ch.choices[2]<0: return 1
	return 2+ch.choices[2]

func state_for(s: Node) -> int:
	if not s.watch: return policy(s.story)
	if s.watch.phase!=Survival.Phase.FIGHT and s.watch.phase!=Survival.Phase.EXIT: return 0
	if s.watch.site.blackout: return 1
	return 2 if s.watch.site.hacked else 3

func display(s: Node,dt: float) -> void:
	var state := state_for(s)
	var changed: bool = active!=state or hits!=s.story.disabled
	active = state
	hits = s.story.disabled
	for i in mount.size():
		var broken := bool(hits & (1<<i))
		if changed:
			var code := 1 if broken else active
			lamp[i].material_override = D.material(["bulb","ink","neon","alarm"][code])
			core[i].visible = code!=1
			core[i].light_color = Color(["ffbd78","000000","62fbbf","ff3021"][code])
		var target := Vector3.ZERO
		if aim[i]>0 and s.players.has(aim[i]): target = s.players[aim[i]].eye()
		elif aim[i]<0 and s.foes.has(-aim[i]): target = s.foes[-aim[i]].position+Vector3.UP
		var yaw: float = sin(s.story.alive_time*.49+i)*1.3
		var tilt := -.24
		if target!=Vector3.ZERO:
			var delta: Vector3 = target-POINTS[i]
			yaw = atan2(-delta.x,-delta.z)
			tilt = asin(delta.normalized().y)
		var rotor := mount[i]
		rotor.rotation.y = lerp_angle(rotor.rotation.y,yaw,minf(1.,dt*7.))
		rotor.rotation.x = lerpf(rotor.rotation.x, -1.32 if broken else tilt,minf(dt*6.,1.))

func think(s: Node,dt: float) -> void:
	var state := state_for(s)
	if state<2 or s.story.stage==Chapter.Stage.WON: return
	var hostile := state==3
	for i in POINTS.size():
		if s.story.disabled & (1<<i):
			aim[i] = 0
			continue
		cooldown[i] -= dt
		if cooldown[i]>0.: continue
		cooldown[i] = .21
		var at: Vector3 = POINTS[i]
		var best := 15.*15.
		var end := Vector3.ZERO
		var lock_id := 0
		for victim: Node3D in (s.players.values() if hostile else s.foes.values()):
			if victim.hp<=0 or (victim is Splicer and victim.guarding): continue
			var to: Vector3 = victim.eye() if hostile else victim.position+Vector3.UP*1.28
			var d := at.distance_squared_to(to)
			if d>best or (hostile and victim.lean>.75 and d>36.): continue
			if not s.ray(at,to,1).is_empty(): continue
			lock_id = victim.uid if hostile else -victim.eid
			best = d
			end = to
		if lock_id!=aim[i]:
			aim[i] = lock_id
			if lock_id:
				cooldown[i] = 1.65
				s.fx("safeties",at)
		elif lock_id:
			s.fx("revolver",at,end)
			cooldown[i] = 1.62
			if hostile:
				var p: Resident = s.players[lock_id]
				s.deal_damage(p,5,MatchRules.Team.MACHINES,0)
			else:
				s.foes[-lock_id].hurt(19,s.uid)
