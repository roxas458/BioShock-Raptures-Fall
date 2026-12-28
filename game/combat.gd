class_name Combat
extends RefCounted

const STATS = preload("res://game/arsenal.gd")
var session: Node
var launched := {}

func _init(owner: Node) -> void:
	session = owner

func act(p: Resident,action: String,value: int) -> void:
	if p.life!=Resident.Life.ALIVE or session.story.stage==Chapter.Stage.WON: return
	match action:
		"handoff": preload("res://line9/hand.gd").exchange(session,p,value)
		"signal": session.signal_target(p)
		"ready":
			if session.watch: session.watch.ready(p)
		"vote":
			if not session.watch: session.story.vote(session,p,value)
		"weapon":
			if not session.watch or p.gear.has_gun(value): p.switch_to(value)
		"jump": p.jump = true
		"reload":
			if p.reload_time<=0:
				p.start_reload()
				if p.reload_time>0: session.fx("action",p.eye())
		"power":
			if p.gear.has_gene(value) if session.watch else (value>=0 and value<3):
				drop(p,false)
				p.ability = value
		"inject":
			if p.bag.supplies[1]>0 and p.eve<99.99:
				p.eve = minf(100,p.eve+70)
				p.bag.supplies[1] -= 1
				session.fx("action",p.eye())
		"med":
			if p.bag.supplies[0]>0 and p.hp<100:
				p.hp = mini(100,p.hp+(85 if p.gear.perks & 4 else 60))
				p.bag.supplies[0] -= 1
				session.fx("action",p.eye())
		"cast": cast(p)
		"fire": shoot(p)
		"treat": session.treat(p)
		"use": session.use(p,value)
		"buy": session.buy(p,value)

func shoot(p: Resident) -> void:
	if p.delay>0 or p.reload_time>0: return
	for alert: Splicer in session.foes.values():
		if alert.position.distance_to(p.position)<(6. if p.weapon==0 else 21.): alert.alert(p.position)
	var w := p.weapon
	if w>0:
		if p.bag.ammo[w]<=0:
			p.start_reload()
			if p.reload_time>0: session.fx("action",p.eye())
			else: session.notify(p.uid,"Нет патронов")
			p.delay = .38
			return
		p.bag.ammo[w] -= 1
	p.delay = STATS.DELAY[w]
	var start := p.eye()
	var cone: float = STATS.SPREAD[w]*(1.4 if p.speed>5 else 1.)
	var tune: int = p.gear.upgrades[w]
	var ammo := 0
	var mask := 1|4|8|16
	var axis := p.direction()
	if session.watch:
		mask |= 32
		if session.watch.rules.friendly: mask |= 2
		if w>0:
			axis=Basis.from_euler(Vector3(p.pitch+p.recoil,p.rotation.y+p.drift,0))*Vector3.FORWARD
			if p.gear.charges>0:
				ammo=p.gear.ammo_kind
				p.gear.charges-=1
			if tune & 4: cone*=.65
			if p.buttons & Resident.InputFlag.AIM: cone*=.56 if w==3 else .36
			if p.buttons & Resident.InputFlag.DUCK: cone*=.81
	var length := 2.46 if w==0 else 57.
	var impact := false
	var finish := start+axis*length
	var mark := false
	for i in (8 if w==3 else 1):
		var dir := (axis+Vector3(randf_range(-cone,cone),randf_range(-cone,cone),randf_range(-cone,cone))).normalized()
		var query:=PhysicsRayQueryParameters3D.create(start,start+dir*length,mask,[p.get_rid()])
		var result: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(query)
		if result.is_empty(): continue
		finish = result.position
		var victim: Node3D = result.collider
		if victim is Splicer:
			if victim.deflects(dir,finish,ammo==1):
				if victim.deflect_until<=0.:
					session.fx("clank",finish)
					victim.deflect_until=.41
				continue
			impact = true
			var head:=1.68 if victim.heavy() else (1.41 if victim.kind==7 else 1.5)
			var mult:=2. if finish.y-victim.position.y>head else 1.
			mult*=1.+.18*(tune & 3)
			if ammo==1 and (victim.heavy() or victim.kind in [6,7,Splicer.Kind.BULWARK]): mult*=1.72
			if ammo==2 and victim.kind!=7:
				victim.freezing=0.
				victim.burn=2.5
				victim.source=p.uid
			if victim.freezing>0 and w==0:
				mult*=3.
				victim.freezing=0.
				session.fx("frost",finish,finish)
			if victim.vulnerable>0.: mult*=1.55
			session.deal_damage(victim,roundi(STATS.DAMAGE[w]*mult),p.team,p.uid)
			victim.shove += dir*(.31 if victim.heavy() else (3.4 if w==0 else 1.3))
		elif victim is Resident:
			session.deal_damage(victim,STATS.DAMAGE[w],p.team,p.uid)
		elif victim.has_meta("fuel") and session.watch:
			session.watch.site.explode(session,victim.get_meta("fuel"),p.uid)
		elif victim.has_meta("post"):
			session.posts.break_lens(session,victim.get_meta("post"))
			impact = true
		elif victim is RigidBody3D:
			victim.apply_central_impulse(dir*6.8)
		elif not mark and session.watch and w>0 and victim is StaticBody3D:
			session.fx("dent",finish,result.normal)
			mark=true
	p.shot_count+=1
	session.fx(STATS.SFX[w],start,finish,p.uid,1 if impact else 0,p.shot_count)

func cast(p: Resident) -> void:
	if p.holding>=0:
		drop(p,true)
		return
	if p.power_delay>0: return
	if p.eve<STATS.COST[p.ability]:
		session.notify(p.uid,"Мало ЕВЫ   •   V для инъекции")
		return
	var begin := p.eye()
	var end := begin+p.direction()*(13 if p.ability==1 else 20)
	var hit: Dictionary = session.ray(begin,end,1|4|8|32)
	if not hit.is_empty(): end = hit.position
	var cue: String = ["shock","flame","lift","frost","swarm"][p.ability]
	if p.ability==2:
		if hit.is_empty() or not (hit.collider is RigidBody3D):
			session.notify(p.uid,"Наведитесь на ящик и нажмите ПКМ")
			return
		var b: RigidBody3D = hit.collider
		for other: Resident in session.players.values():
			if other.holding>=0 and session.level.crates[other.holding]==b: return
		p.holding = session.level.crates.find(b)
		launched.erase(b)
		b.gravity_scale = 0
		b.sleeping = false
		session.notify(p.uid,"ПКМ   •   Бросить ящик")
	else:
		var focused: Dictionary = session.focus(p)
		if p.ability==0 and session.level.line9.surge(session,p,focused):
			end=focused.p
		elif focused.get("op","")=="duty" and Chapter.POWERS.has(focused.id):
			end = focused.p
			session.story.duty(session,p,focused.id,p.ability)
		elif focused.get("op","")=="story" and focused.id==Chapter.Stage.FROST:
			end = focused.p
			session.story.interact(session,p,focused.id,p.ability)
		if p.ability==1 and session.watch and not hit.is_empty() and hit.collider.has_meta("fuel"):
			session.watch.site.explode(session,hit.collider.get_meta("fuel"),p.uid)
		var pool: int = session.level.pool_id(end) if p.ability==0 else -1
		var radius: float = [1.65,2.96,0.,2.15,4.35][p.ability]
		if pool>=0: session.fx("shock",end,end+Vector3.UP)
		for foe: Splicer in session.foes.values():
			if foe.hp<=0: continue
			var center := foe.position+Vector3.UP*1.12
			var wet: bool = pool>=0 and pool==session.level.pool_id(foe.position)
			if center.distance_to(end)>(7.8 if wet else radius) or not session.ray(center,end-p.direction()*.09,1).is_empty(): continue
			var damage:=0
			match p.ability:
				0:
					foe.stun = 2.52
					damage=52 if foe.kind==7 else 26
					if p.gear.perks&1: damage+=damage/2
				1:
					foe.freezing=0.
					foe.burn = 3.14
					damage=21
				3:
					foe.burn=0.
					foe.freezing=1.04 if foe.heavy() else 4.1
					damage=15
				4:
					if foe.kind==7: continue
					foe.swarm=2. if foe.heavy() else 4.35
					damage=9
			foe.source=p.uid
			session.deal_damage(foe,damage,p.team,p.uid)
		for b: RigidBody3D in session.level.crates:
			if b.position.distance_to(end)<3.15:
				b.apply_central_impulse((b.position-end+Vector3.UP).normalized()*10.)
	p.eve -= STATS.COST[p.ability]
	p.power_delay = .71
	session.fx(cue,begin,end,p.uid)

func drop(p: Resident,throw_it: bool) -> void:
	if p.holding<0: return
	var b: RigidBody3D = session.level.crates[p.holding]
	p.holding = -1
	b.gravity_scale = 1
	b.linear_velocity = p.direction()*19. if throw_it else Vector3.ZERO
	if throw_it:
		launched[b] = [p.uid,b.position,1.3]
		session.fx("lift",p.eye(),b.position,p.uid)

func physics(dt: float) -> void:
	for p: Resident in session.players.values():
		if p.holding<0: continue
		if p.life!=Resident.Life.ALIVE or p.eve<=0:
			drop(p,false)
			continue
		p.eve = maxf(0,p.eve-dt*3)
		var b: RigidBody3D = session.level.crates[p.holding]
		var target := p.eye()+p.direction()*2.57
		b.linear_velocity = ((target-b.position)*9.4).limit_length(18.)
		b.angular_velocity = Vector3(.3,.57,.17)
	for b: RigidBody3D in launched.keys():
		var entry: Array = launched[b]
		entry[2] -= dt
		for foe: Splicer in session.foes.values():
			if foe.hp<=0: continue
			var center := foe.position+Vector3.UP*1.18
			if center.distance_to(b.position)<1.17 and session.ray(b.position,center,1).is_empty():
				session.deal_damage(foe,123,MatchRules.Team.WATCH,entry[0])
				session.fx("pipe",b.position)
				entry[2] = 0
				break
		if entry[2]<=0: launched.erase(b)
