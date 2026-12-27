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
		"vote": session.story.vote(session,p,value)
		"weapon": p.switch_to(value)
		"jump": p.jump = true
		"reload":
			if p.reload_time<=0:
				p.start_reload()
				if p.reload_time>0: session.fx("action",p.eye())
		"power":
			if value>=0 and value<3:
				drop(p,false)
				p.ability = value
		"inject":
			if p.bag.supplies[1]>0 and p.eve<99.99:
				p.eve = minf(100,p.eve+70)
				p.bag.supplies[1] -= 1
				session.fx("action",p.eye())
		"med":
			if p.bag.supplies[0]>0 and p.hp<100:
				p.hp = mini(100,p.hp+60)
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
	var length := 2.46 if w==0 else 57.
	var impact := false
	var finish := start+p.direction()*length
	for i in (8 if w==3 else 1):
		var dir := (p.direction()+Vector3(randf_range(-cone,cone),randf_range(-cone,cone),randf_range(-cone,cone))).normalized()
		var result: Dictionary = session.ray(start,start+dir*length,1|4|8|16)
		if result.is_empty(): continue
		finish = result.position
		var victim: Node3D = result.collider
		if victim is Splicer:
			impact = true
			var mult := 2 if finish.y-victim.position.y>(1.65 if victim.kind==Splicer.Kind.KEEL else 1.5) else 1
			victim.hurt(STATS.DAMAGE[w]*mult,p.uid)
			victim.shove += dir*1.3
		elif victim.has_meta("post"):
			session.posts.break_lens(session,victim.get_meta("post"))
			impact = true
		elif victim is RigidBody3D:
			victim.apply_central_impulse(dir*6.8)
	session.fx(STATS.SFX[w],start,finish,p.uid,1 if impact else 0)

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
	var hit: Dictionary = session.ray(begin,end,1|4|8)
	if not hit.is_empty(): end = hit.position
	var cue: String = ["shock","flame","lift"][p.ability]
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
		var water: bool = p.ability==0 and session.level.underwater(end)
		var radius := 7.8 if water else (2.96 if p.ability==1 else 1.65)
		if water: session.fx("shock",end,end+Vector3.UP)
		for foe: Splicer in session.foes.values():
			var center := foe.position+Vector3.UP*1.12
			if center.distance_to(end)>radius or not session.ray(center,end-p.direction()*.09,1).is_empty(): continue
			if p.ability==0:
				foe.stun = 2.52
				foe.hurt(26,p.uid)
			else:
				foe.burn = 3.14
				foe.source = p.uid
				foe.hurt(21,p.uid)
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
				foe.hurt(123,entry[0])
				session.fx("pipe",b.position)
				entry[2] = 0
				break
		if entry[2]<=0: launched.erase(b)
