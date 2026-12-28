extends RefCounted
## The host runs perception at 5–8 Hz. Physics and attacks still advance each tick.
var decision := 0.
var wander := 0.
var drive := Vector3.ZERO
var last := Vector3.INF
var stuck := 0.
var dodge := 0.
var hide := 0.
var cover := Vector3.INF
var guard_time := 0.
const WARNING_SECONDS:=1.75
var warn_cooldown:=0.
var board := -1
var target := 0
var sight := false
var charging_target := 0
var doses := 2
var strike_target:=0
var strike_axis:=Vector3.ZERO
var ignored_roll:=-1
var listening:=false
# Time from commitment to rest, not an additional cooldown.
const STROKES:={Splicer.Kind.THUGGISH:.55,Splicer.Kind.SPIDER:.43,Splicer.Kind.BRUISER:.73,Splicer.Kind.BULWARK:.65}
const CONTACT:=.39

func commit_melee(f: Splicer,p: Resident,line: Vector3) -> void:
	strike_target=p.uid
	strike_axis=line
	f.stroke=1.
	f.cooldown=Splicer.GAP[f.kind]

func advance_melee(f: Splicer,s: Node,dt: float) -> void:
	if f.stroke<=0.: return
	if f.stun>0. or f.freezing>0. or f.swarm>0. or f.hp<=0:
		strike_target=0
		f.stroke=0.
		return
	var before:=f.stroke
	f.stroke=maxf(0.,before-dt/float(STROKES[f.kind]))
	if before<=CONTACT or f.stroke>CONTACT: return
	# Commit to one player and one direction. Moving away, slipping
	# behind cover or interrupting the wind-up prevents damage.
	var victim: Resident=s.players.get(strike_target)
	strike_target=0
	if f.kind==Splicer.Kind.BULWARK: f.vulnerable=1.16
	if not victim or victim.life!=Resident.Life.ALIVE: return
	var delta:=victim.position-f.position
	if absf(delta.y)>1.42: return
	delta.y=0.
	if delta.length()>Splicer.DIST[f.kind]+.09 or delta.normalized().dot(strike_axis)<.64: return
	s.attack(f,victim,f.position+Vector3.UP*1.35)


func aid(f: Splicer,s: Node) -> void:
	if f.kind!=Splicer.Kind.ORDERLY or doses<=0 or f.special>0. or f.stun>0. or f.swarm>0. or f.freezing>0.: return
	var patient: Splicer
	var deficit:=0
	var from:=f.position+Vector3.UP*1.25
	for ally: Splicer in s.foes.values():
		if ally==f or ally.team!=f.team or ally.hp<=0 or ally.heavy() or ally.kind in [Splicer.Kind.ORDERLY,Splicer.Kind.DRONE]: continue
		if ally.hp*4>=ally.limit*3 or ally.limit-ally.hp<=deficit or ally.position.distance_squared_to(f.position)>56.25: continue
		if not s.ray(from,ally.position+Vector3.UP*1.1,1|8|32).is_empty(): continue
		deficit=ally.limit-ally.hp
		patient=ally
	if patient:
		doses-=1
		patient.hp=mini(patient.limit,patient.hp+46)
		f.special=7.1
		f.cooldown=maxf(.96,f.cooldown)
		f.vulnerable=.92
		s.fx("suture",from,patient.position+Vector3.UP*1.1,-f.eid)

# A welder must keep the original target in range for the whole wind-up.
# Breaking line of sight, freezing or stunning it wastes the charge.
func charge(f: Splicer,s: Node,p: Resident) -> void:
	if charging_target==0: return
	var from:=f.position+Vector3.UP*1.35
	if not p or p.uid!=charging_target or p.life!=Resident.Life.ALIVE or f.stun>0. or f.freezing>0. or f.swarm>0. or p.position.distance_squared_to(f.position)>144. or not s.ray(from,p.eye(),1|8|32).is_empty():
		f.vulnerable=0.
		f.cooldown=1.86
		charging_target=0
	elif f.vulnerable<=0.:
		s.attack(f,p,from)
		f.cooldown=Splicer.GAP[f.kind]
		charging_target=0


func scan(f: Splicer,s: Node) -> void:
	var origin:=f.position+Vector3.UP*1.35
	var priority:=INF
	var selected: Resident
	var had_sight:=sight
	sight=false
	f.focused=false
	for p: Resident in s.players.values():
		if p.life!=Resident.Life.ALIVE: continue
		var distance:=p.position.distance_to(f.position)
		var visible=distance<31. and s.ray(origin,p.eye(),1|8|32).is_empty()
		var weight:=distance+(.0 if visible else 26.)- (3.3 if p.uid==target else 0.)
		if p.uid==f.seek_id: weight-=2.2
		if f.kind in [2,3] and p.hp<40: weight-=4.
		# A neutral suit protects the passage. Don't let an old chase target
		# distract it from a different officer standing right in front of it.
		if f.guarding: weight=distance if visible else distance+40.
		if weight<priority:
			priority=weight
			selected=p
			sight=visible
		if not f.guarding and (visible or distance<12.): f.focused=true
	if not selected:
		target=0
		return
	target=selected.uid
	if sight:
		f.alert(selected.position)
		if not had_sight and not f.guarding:
			if selected.position.distance_squared_to(f.position)<289.:
				if f.kind in [0,6]: f.call_out(s,"rasp")
				elif f.kind in [1,11]: f.call_out(s,"cough")
				elif f.kind in [3,10]: f.call_out(s,"sputter")
				elif f.kind==2: f.call_out(s,"shriek")
			for ally: Splicer in s.foes.values():
				if ally!=f and ally.hp>0 and not ally.guarding and ally.position.distance_squared_to(f.position)<64.:
					ally.alert(selected.position)
	elif f.sense<=0. or selected.speed>4.5: f.memory=selected.position
	if f.guarding or not sight: return
	if f.wound>.1 and dodge<=-1.6 and f.kind in [1,2,3,5]:
		dodge=.39
	if f.kind in [1,3,5] and f.hp*2<f.limit and hide< -2. and f.cooldown>.4:
		find_cover(f,selected,s)

func protect(f: Splicer,s: Node,p: Resident,dt: float) -> void:
	warn_cooldown=maxf(0.,warn_cooldown-dt)
	# Briefly crossing the line gives a warning. Stepping back cancels
	# the countdown. A direct hit still provokes an immediate response.
	if not p or not sight or p.life!=Resident.Life.ALIVE or f.position.distance_squared_to(p.position)>=23.04:
		f.warning=0.
		return
	if f.warning<=0. and warn_cooldown<=0.:
		s.fx("bellows",f.position+Vector3.UP)
		s.notify(p.uid,"Отступите от Сестрички")
		warn_cooldown=3.5
	f.warning+=dt
	if f.warning>=WARNING_SECONDS: f.angered(s)

func find_cover(f: Splicer,p: Resident,s: Node) -> void:
	var nav=s.get_world_3d().navigation_map
	var away:=p.position.direction_to(f.position)
	for turn in [.91,-.91,1.56,-1.56,.0]:
		var aim:=NavigationServer3D.map_get_closest_point(nav,f.position+away.rotated(Vector3.UP,turn)*4.7)
		var test:=aim+Vector3.UP*1.3
		if aim.distance_to(f.position)>5.5 or s.watch.site.locked(aim): continue
		if s.ray(f.position+Vector3.UP*1.3,test,1).is_empty() and not s.ray(test,p.eye(),1).is_empty():
			cover=aim
			hide=1.96
			return
	hide=0.

func hears_roll(f: Splicer,s: Node,p: Resident) -> bool:
	var track=s.watch.site.lyre
	if ignored_roll==track.song_wave or not track.playing(s.watch): return false
	if s.watch.time-track.song_start>=Defence.Lyre.ATTENTION: return false
	if f.kind not in [Splicer.Kind.THUGGISH,Splicer.Kind.SPIDER,Splicer.Kind.LEADHEAD,Splicer.Kind.BRUISER]: return false
	if f.position.distance_squared_to(Defence.Lyre.PIANO)>625.: return false
	if f.wound>0. or (sight and p and p.position.distance_squared_to(f.position)<10.24):
		ignored_roll=track.song_wave
		return false
	return f.stroke<=0. and (not f.revolver or f.revolver.aim_time<=0.)

func approach_stage(f: Splicer,dt: float) -> Vector3:
	var spot:=Defence.Lyre.LISTEN+Vector3((f.eid%5-2)*.74,0.,-(f.eid%3)*.65)
	var delta:=spot-f.position
	delta.y=0.
	var gaze:=Defence.Lyre.PIANO-f.position
	var heading:=Vector3.ZERO
	if delta.length_squared()>.69:
		if f.nav_delay<=0.:
			f.agent.target_position=spot
			f.nav_delay=.55
		if not f.agent.is_navigation_finished(): delta=f.agent.get_next_path_position()-f.position
		delta.y=0.
		heading=delta.normalized()*.76
		gaze=delta
	if gaze.length_squared()>.001:
		f.rotation.y=lerp_angle(f.rotation.y,atan2(-gaze.x,-gaze.z),minf(1.,dt*6.))
	return heading

func steer(f: Splicer,s: Node,p: Resident,dist: float,line: Vector3) -> Vector3:
	var ranged:=f.kind in [1,3,5,7,8,Splicer.Kind.WELDER]
	var origin:=f.position+Vector3.UP*1.29
	var side:=line.cross(Vector3.UP).normalized()*(1. if f.eid%2 else -1.)
	var destination:=f.memory
	if hide>0.: destination=cover
	elif dodge>0. and sight and s.ray(origin,origin+side*2.,1).is_empty(): return side*1.43
	elif sight and ranged and dist<4.2 and not f.heavy() and s.ray(origin,origin-line*2.7,1).is_empty(): return -line*.81
	elif sight and dist<=Splicer.DIST[f.kind] and absf(p.position.y-f.position.y)<2.6:
		if ranged and f.cooldown>.49 and s.ray(origin,origin+side*1.9,1).is_empty(): return side*.52
		return Vector3.ZERO
	elif sight and dist<3.1 and absf(p.position.y-f.position.y)<1.4: return line
	elif sight and dist>5. and dist<16. and f.kind in [0,2,6]:
		var flank:=p.position+side*minf(3.6,dist*.32)
		if s.ray(p.eye(),flank+Vector3.UP,1).is_empty(): destination=flank
	if f.nav_delay<=0.:
		f.agent.target_position=destination
		f.nav_delay=.38+.05*(f.eid%4)
	var path:=f.agent.get_next_path_position() if not f.agent.is_navigation_finished() else destination
	var delta:=path-f.position
	delta.y=0.
	if delta.length_squared()<.02 and not sight:
		f.sense=0.
		f.nav_delay=0.
	return delta.normalized()

func step(f: Splicer,s: Node,dt: float) -> void:
	wander+=dt
	decision-=dt
	hide-=dt
	dodge-=dt
	f.stun=maxf(0.,f.stun-dt*(3.25 if f.heavy() else 1.))
	f.freezing=maxf(0.,f.freezing-dt)
	f.swarm=maxf(0.,f.swarm-dt)
	f.wound=maxf(0.,f.wound-dt*3.)
	f.sense-=dt
	f.cooldown-=dt
	f.special-=dt
	f.nav_delay-=dt
	f.vulnerable=maxf(0.,f.vulnerable-dt)
	f.deflect_until-=dt
	f.voice_rest-=dt
	if f.burn>0 or f.swarm>0:
		f.tick-=dt
		f.burn=maxf(0.,f.burn-dt)
		if f.tick<=0.:
			f.hurt((12 if f.burn>0 else 0)+(8 if f.swarm>0 else 0),f.source)
			f.tick=.44
			if f.hp<=0: return
	var consider:=decision<=0.
	if consider:
		scan(f,s)
		aid(f,s)
		decision=.123+.018*(f.eid%5)
		if last!=Vector3.INF and drive.length_squared()>.08 and f.position.distance_squared_to(last)<.015 and f.stun<=0. and f.freezing<=0.:
			stuck+=decision
		else: stuck=maxf(0.,stuck-decision*1.6)
		last=f.position
	var p: Resident=s.players.get(target)
	if consider or (listening and f.wound>0.):
		var attracted:=hears_roll(f,s,p)
		if attracted!=listening:
			listening=attracted
			f.nav_delay=0.
			stuck=0.
			drive=Vector3.ZERO
			board=-1
			decision=0.
	charge(f,s,p)
	advance_melee(f,s,dt)
	if f.revolver: f.revolver.advance(f,s,dt)
	var heading:=Vector3.ZERO
	f.mind=Splicer.Mind.LISTEN
	if f.guarding: protect(f,s,p,dt)
	if f.guarding:
		guard_time+=dt
		if p:
			# Approach the contested passage slowly. Stop short of the
			# warning radius so the squad can choose to give way.
			var gaze:=p.position-f.position
			if guard_time>1.3 and (not sight or gaze.length()>7.6) and stuck<.94:
				if f.nav_delay<=0.:
					f.agent.target_position=p.position
					f.nav_delay=.81
				if not f.agent.is_navigation_finished():
					gaze=f.agent.get_next_path_position()-f.position
					gaze.y=0.
					heading=gaze.normalized()*.58
			drive=heading
			f.rotation.y=lerp_angle(f.rotation.y,atan2(-gaze.x,-gaze.z),minf(1.,dt*5.))
		# A pair left in peace can withdraw once the rest of the raid is over.
		if guard_time>10. and f.warning<=0. and s.watch.roster.is_empty():
			var safe:=true
			for other: Splicer in s.foes.values():
				if other.hp>0 and not other.guarding: safe=false
			if safe:
				s.fx("gate",f.position)
				f.hp=0
				f.collision_layer=0
				f.collision_mask=0
				f.tomb=2.44
				s.notify(0,"Сестричка и защитник ушли через шлюз")
				return
	elif f.stun>0 or f.freezing>0:
		f.mind=Splicer.Mind.STUN
	elif listening:
		heading=approach_stage(f,dt)
	elif f.revolver and f.revolver.aim_time>0.:
		f.mind=Splicer.Mind.STRIKE
		var aim: Vector3=f.revolver.point-f.position
		f.rotation.y=lerp_angle(f.rotation.y,atan2(-aim.x,-aim.z),minf(1.,dt*16.))
		drive=Vector3.ZERO
	elif f.stroke>.11:
		f.mind=Splicer.Mind.STRIKE
		f.rotation.y=lerp_angle(f.rotation.y,atan2(-strike_axis.x,-strike_axis.z),minf(1.,dt*13.))
	elif p and p.life==Resident.Life.ALIVE:
		var delta:=p.position-f.position
		delta.y=0.
		var dist:=delta.length()
		var line:=delta.normalized()
		if consider:
			drive=steer(f,s,p,dist,line)
			if f.swarm>0 and not f.heavy(): drive=-line*.54
			# Repulsion is local to this floor. Do not push an agent off a stair.
			if drive.length_squared()>.05 and absf(p.position.y-f.position.y)<1.:
				for ally: Splicer in s.foes.values():
					if f==ally or ally.hp<=0: continue
					var away:=f.position-ally.position
					if away.length_squared()<1.52: drive+=away*.46
			drive=drive.limit_length(1.3)
			var block: Dictionary=s.ray(f.position+Vector3.UP,f.position+Vector3.UP+drive.normalized()*1.8,1|32)
			board=-1
			if not block.is_empty():
				if block.collider.has_meta("board"): board=block.collider.get_meta("board")
				if block.collider.has_meta("fuel") and stuck>.45: s.watch.site.explode(s,block.collider.get_meta("fuel"),s.uid)
		heading=drive
		var look:=line if sight else heading
		if look.length_squared()>.001: f.rotation.y=lerp_angle(f.rotation.y,atan2(-look.x,-look.z),minf(1.,dt*10.))
		f.mind=Splicer.Mind.PURSUE
		if board>=0 and s.watch.site.boards[board]>0:
			if f.cooldown<=0.:
				s.watch.site.boards[board]=maxi(0,s.watch.site.boards[board]-(88 if f.heavy() else 26))
				f.cooldown=1.17
				s.fx("pipe",f.position+Vector3.UP,Vector3.ZERO,-f.eid)
			stuck=0.
		elif sight and f.swarm<=0. and hide<=0. and dist<=Splicer.DIST[f.kind] and absf(f.position.y-p.position.y)<2.65:
			f.mind=Splicer.Mind.STRIKE
			if f.cooldown<=0. and charging_target==0:
				if f.revolver:
					f.revolver.sight_in(f,s,p)
					heading=Vector3.ZERO
				elif f.kind==Splicer.Kind.WELDER:
					charging_target=p.uid
					f.vulnerable=1.28
					s.fx("whine",f.position+Vector3.UP*1.34)
				elif STROKES.has(f.kind):
					commit_melee(f,p,line)
					heading=Vector3.ZERO
					if f.kind in [0,6]: f.call_out(s,"rasp")
				else:
					s.attack(f,p,f.position+Vector3.UP*1.35)
					f.cooldown=Splicer.GAP[f.kind]*(.78 if f.hp*2<f.limit and f.heavy() else 1.)
			if charging_target!=0 or (f.kind==Splicer.Kind.ORDERLY and f.vulnerable>0.): heading=Vector3.ZERO
		if sight and f.special<=0 and f.swarm<=0. and f.stroke<=0.:
			if f.kind==4 and dist>2.6 and dist<14:
				f.shove=line*11.3
				f.special=5.1
				f.vulnerable=2.48
				s.fx("wheels",f.position)
			elif f.kind==2 and dist>2.3 and dist<8 and f.is_on_floor():
				f.call_out(s,"shriek")
				f.velocity.y=5.1
				f.shove=line*5.61
				f.special=3.41
			elif f.kind==3:
				f.special=5.6
				var nav=s.get_world_3d().navigation_map
				var spot:=NavigationServer3D.map_get_closest_point(nav,p.position+line.rotated(Vector3.UP,1.8)*4.)
				if spot.distance_to(f.position)<12 and not s.watch.site.locked(spot) and s.ray(p.eye(),spot+Vector3.UP,1).is_empty():
					s.fx("blink",f.position+Vector3.UP,spot+Vector3.UP)
					f.position=spot+Vector3.UP*.1
		if stuck>1.3:
			heading=heading.rotated(Vector3.UP,1.04 if f.eid%2 else -1.)
			f.nav_delay=0.
		if stuck>4. or f.position.y< -4. or (not sight and f.position.distance_to(p.position)>72. and wander>20.):
			# Re-enter through a different unseen approach, retaining wounds and drops.
			var at=s.watch.spawn_point(s,p)
			if at!=Vector3.INF:
				f.position=at+Vector3.UP*.1
				f.velocity=Vector3.ZERO
				f.cooldown=maxf(1.,f.cooldown)
				f.alert(p.position)
			wander=0.
			stuck=0.
	var move=heading*Splicer.SPEED[f.kind]+f.shove
	f.shove=f.shove.move_toward(Vector3.ZERO,dt*13.)
	f.velocity.x=move.x
	f.velocity.z=move.z
	f.velocity.y-=dt*18.
	f.move_and_slide()
	f.speed=Vector2(f.velocity.x,f.velocity.z).length()
	f.pace+=f.speed*dt
	if f.pace>2.35:
		f.pace=0.
		if f.kind!=7: s.fx("gate" if f.heavy() else "step",f.position)
