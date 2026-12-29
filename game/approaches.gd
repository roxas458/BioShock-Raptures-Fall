extends RefCounted
## Only the host chooses a staging point. A failed search leaves the attacker
## in the wave queue. A camera turn, even on a delayed client, must not reveal it.
const MIN_RANGE_SQ:=14.*14.
# Stairs below the Orpheus, tradesmen's corridor, street corners, clinic,
# rail platforms, quay and the delivery entrances to the outer districts.
const ENTRIES:=[
	Vector3(-10,0,13),Vector3(10,0,13),Vector3(-19,0,30),Vector3(19,0,30),
	Vector3(-29,0,24),Vector3(29,0,21),Vector3(-5,0,1),Vector3(6,0,1),
	Vector3(-43,0,7),Vector3(45,0,10),Vector3(-18,0,-12),Vector3(18,0,-12),
	Vector3(-35,0,-30),Vector3(41,0,-30),Vector3(-19,0,-49),Vector3(18,0,-48),
	Vector3(-24,0,-62),Vector3(24,0,-63),Vector3(-15,0,-81),Vector3(15,0,-81),
	Vector3(-24,0,-105),Vector3(24,0,-105),Vector3(-35,0,-121),Vector3(34,0,-119),
	Vector3(-10,0,-130),Vector3(11,0,-130),Vector3(-25,0,-146),Vector3(18,0,-145),
	Vector3(-38,0,-161),Vector3(21,0,-161),Vector3(-64,0,15),Vector3(64,0,7),
	Vector3(-57,0,47),Vector3(70,0,29),Vector3(-43,0,-70),Vector3(43,0,-89),
	Vector3(-60,0,-109),Vector3(-67,0,-144),Vector3(-83,0,-151)]
var previous:=Vector3.INF

static func screened(s: Node,pos: Vector3) -> bool:
	for p: Resident in s.players.values():
		if pos.distance_squared_to(p.position)<MIN_RANGE_SQ: return false
		var eye:=p.eye()
		if p.life!=Resident.Life.ALIVE: eye.y=p.position.y+.47
		# Static architecture only. Crates, doors and other actors can move.
		if s.ray(eye,pos+Vector3.UP*1.5,1).is_empty(): return false
		var side:=eye.direction_to(pos).cross(Vector3.UP).normalized()*.68
		for sample: Vector3 in [Vector3.UP*.3,Vector3.UP*2.52,Vector3.UP*1.3+side,Vector3.UP*1.3-side]:
			if s.ray(eye,pos+sample,1).is_empty(): return false
	return true

func choose(s: Node,target: Resident,site: Defence,rng: RandomNumberGenerator) -> Vector3:
	var nav: RID=s.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav)==0: return Vector3.INF
	var origin:=target.position
	var start:=rng.randi_range(0,ENTRIES.size()-1)
	var best:=INF
	var found:=Vector3.INF
	var queries:=0
	# Vary the approach to a post. The outer sweep serves moving and split squads.
	for k in ENTRIES.size()+22:
		var candidate: Vector3
		if k<ENTRIES.size():
			candidate=ENTRIES[(start+k)%ENTRIES.size()]
			if candidate.distance_squared_to(origin)>42.*42.: continue
		else:
			if best<44.: break
			var turn:=rng.randf_range(0.,TAU)
			candidate=origin+Vector3(sin(turn),0.,cos(turn))*rng.randf_range(17.,48.)
		var pos:=NavigationServer3D.map_get_closest_point(nav,candidate)
		if pos.distance_squared_to(candidate)>36. or site.locked(pos): continue
		if not screened(s,pos): continue
		var occupied:=false
		for f: Splicer in s.foes.values():
			if f.hp>0 and pos.distance_squared_to(f.position)<4.:
				occupied=true
				break
		if occupied: continue
		if queries>=5: break
		queries+=1
		var path:=NavigationServer3D.map_get_path(nav,pos,origin,true)
		if path.size()<2 or path[-1].distance_squared_to(origin)>6.25: continue
		var length:=0.
		var valid:=true
		for i in range(1,path.size()):
			if site.locked(path[i]):
				valid=false
				break
			length+=path[i-1].distance_to(path[i])
		if not valid or length>72.: continue
		var cost:=length+rng.randf_range(0.,7.)
		if previous!=Vector3.INF and previous.distance_squared_to(pos)<100.: cost+=22.
		if cost<best:
			best=cost
			found=pos
	if found!=Vector3.INF: previous=found
	return found
