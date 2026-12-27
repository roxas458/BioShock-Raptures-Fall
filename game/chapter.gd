class_name Chapter
extends RefCounted
## One continuous night. IDs, clocks, decisions and routes are owned by the host.
const B = preload("res://game/script_book.gd")
enum Stage { DORA, EDDIE, FLAT, SON, CART, CLUB, BILLS, WARD, TANK, AIR, LAB, FROST,
	TRANSFER, PUMPS, CREW, BANK, OFFICE, SHELTER, QUAY, BARGE, STUDIO, COLLECTOR, LIN, MIC, WINDOW, WON }
const PROLOGUE := B.PROLOGUE
const TAPES := B.TAPES
const TARGETS := [
	Vector3(0,4,30), Vector3(0,0,9), Vector3(-47,0,32), Vector3(-45,0,12), Vector3(-21,0,-12),
	Vector3(42,0,23), Vector3(-40,0,-17), Vector3(-42,0,-48), Vector3(45,0,-54), Vector3(-42,0,-48),
	Vector3(34,0,-36), Vector3(-24,0,-94), Vector3(0,0,-81), Vector3(-43,0,-118), Vector3(-20,0,-128),
	Vector3(41,0,-130), Vector3(20,4,-125), Vector3(-45,0,-146), Vector3(-14,0,-163),
	Vector3(-40,0,-158), Vector3(17,0,-150), Vector3(30,0,-154), Vector3(46,0,-147),
	Vector3(31,0,-163), Vector3(43,0,-169)]
const PAIR := {6:Vector3(32,0,-13),11:Vector3(24,0,-68)}
const PEOPLE := {0:0,1:2,3:6,5:3,7:1,9:1,10:4,12:3,18:0,19:2,20:3,22:4}
const BALLOTS := {9:0,19:1,23:2}
const CART_ROUTE := [Vector3(-42,0,11),Vector3(-36,0,11),Vector3(-36,0,-5),Vector3(-21,0,-5),Vector3(-21,0,-12)]
const CHECKS := {1:Vector3(0,.1,15),3:Vector3(-37,.1,17),5:Vector3(33,.1,9),7:Vector3(-25,.1,-30),
	10:Vector3(24,.1,-33),12:Vector3(0,.1,-81),13:Vector3(-24,.1,-108),
	16:Vector3(11,.1,-115),18:Vector3(-19,.1,-146),20:Vector3(14,.1,-146)}
var stage := 0
var checkpoint := FloorPlan.START
var opening := 0.
var dialogue := -1
var talk := 0.
var line := 0
var alive_time := 0.
var kills := 0
var archives := 0
var evidence := 0
var choices := [-1,-1,-1]
var ballot := -1
var votes := [-1,-1,-1,-1]
var countdown := 0.
var escort := 0.
var blocked := false
var assisting := false
var rescued := false
var hidden := false
var contact := 0
var incursions := 0
var roll := 0
var reply := -1
var outcome := 0
var last_slot := 0
var collected := 0
var helpers := 0
var control_time := 0.
var departure := -1.

func begin() -> void:
	roll = randi_range(0,65535)

func goal() -> String:
	if stage==Stage.WON: return ""
	if stage==Stage.CART:
		if blocked: return "Защитите тележку от налётчиков"
		return "Держитесь рядом с тележкой"
	return B.GOALS[stage]

func objective(from:=Vector3.ZERO) -> Vector3:
	if stage==Stage.WON or ballot>=0: return Vector3.INF
	if stage==Stage.CART: return cart_position()+Vector3.UP
	var aim: Vector3 = TARGETS[stage]
	if PAIR.has(stage):
		var other: Vector3 = PAIR[stage]
		if evidence==1 or (evidence==0 and from.distance_squared_to(other)<from.distance_squared_to(aim)): aim = other
	return aim+Vector3.UP*1.35

func cart_position() -> Vector3:
	var d := escort
	for i in range(CART_ROUTE.size()-1):
		var distance: float = CART_ROUTE[i].distance_to(CART_ROUTE[i+1])
		if d<distance: return CART_ROUTE[i].lerp(CART_ROUTE[i+1],d/distance)
		d -= distance
	return CART_ROUTE.back()

func current() -> Array:
	if reply>=0: return B.REPLIES[reply]
	return B.SCENES[dialogue][line] if dialogue>=0 else [0,""]

func sentence() -> void:
	talk = clampf(2.+String(current()[1]).length()*.053,4.2,10.)

func scene(s: Node,id: int) -> void:
	dialogue = id
	line = 0
	reply = -1
	sentence()
	if not BALLOTS.has(id) and id!=Stage.WINDOW: advance(s)

# Shift supplies come out of the story, even when the party splits up.
const ISSUE := {Stage.CART:[2,4],Stage.WARD:[5,3],Stage.TRANSFER:[2,1],Stage.BANK:[4,3],Stage.STUDIO:[5,2]}
func issue(p: Resident,id: int) -> void:
	for supply: int in ISSUE[id]: p.bag.add(supply)
	for i in range(1,5):
		if p.bag.ammo[i] or p.bag.supplies[i+1]<=0 or (p.weapon==i and p.reload_time>0): continue
		var amount := mini(Arsenal.CLIP[i],p.bag.supplies[i+1])
		p.bag.ammo[i] = amount
		p.bag.supplies[i+1] -= amount

func advance(s: Node) -> void:
	stage += 1
	evidence = 0
	control_time = 0.
	if CHECKS.has(stage): checkpoint = CHECKS[stage]
	if ISSUE.has(stage):
		for officer: Resident in s.players.values(): issue(officer,stage)
		for slot: int in s.waiting:
			var row: Array = s.waiting[slot]
			for item: int in ISSUE[stage]:
				row[14][item] = mini(Arsenal.CAP[item],row[14][item]+Arsenal.AMOUNT[item])
		s.notify(0,"Смена получила припасы")
	if stage==Stage.CART:
		s.fx("wheels",cart_position())
		assisting = true
	if stage==Stage.CREW:
		incursion(s,Vector3(-21,0,-125),[1,2,0,1],true)
	if stage==Stage.COLLECTOR:
		var boss: Splicer = s.spawn(4,Vector3(34,.1,-153))
		boss.limit = 440+200*s.players.size()
		boss.hp = boss.limit
		boss.focused = true
		if choices[1]==1: incursion(s,Vector3(36,0,-155),[0,1],true)
	if stage==Stage.LIN: s.fx("tug",Vector3(36,1,-166))
	if stage==Stage.WON:
		outcome = 2 if evidence_ready() else choices[2]
		s.fx("radio",TARGETS[24])
	Events.story_changed.emit(stage)

func vote(s: Node,p: Resident,value: int) -> void:
	if ballot<0 or value not in [0,1] or p.life!=Resident.Life.ALIVE: return
	votes[p.slot] = value
	if countdown<=0.: countdown = 30.
	s.notify(p.uid,"Ваш голос учтён")

func decide(s: Node,dt: float) -> void:
	if countdown<=0: return
	countdown -= dt
	var yes := 0
	var no := 0
	for p: Resident in s.players.values():
		if votes[p.slot]==0: yes += 1
		if votes[p.slot]==1: no += 1
	if yes+no<s.players.size() and countdown>0.: return
	if yes+no==0:
		countdown = 0.
		return
	var option := 0 if yes>=no else 1
	choices[ballot] = option
	reply = 2*ballot+option
	sentence()
	if ballot==0:
		for p: Resident in s.players.values():
			if option==0 or rescued: p.bag.add(0)
			if option==1 or rescued: p.bag.add(1)
	if ballot==1:
		s.fx("tug",TARGETS[19])
		if option==0: departure = alive_time
	ballot = -1
	countdown = 0.
	votes.fill(-1)
	advance(s)

func interact(s: Node,p: Resident,idx: int) -> void:
	if stage==Stage.WON or stage!=idx%100 or ballot>=0: return
	if talk>0:
		s.notify(p.uid,"Дождитесь конца разговора")
		return
	last_slot = p.slot
	helpers |= 1<<p.slot
	if PAIR.has(stage):
		evidence |= 2 if idx>=100 else 1
		if evidence!=3:
			s.notify(0,"Найдена первая улика. Осталась ещё одна.")
			s.fx("locker",p.eye())
			return
	s.fx("radio" if PEOPLE.has(stage) else "action",p.eye())
	scene(s,stage)

func group_alive(s: Node) -> bool:
	for f: Splicer in s.foes.values():
		if f.hp>0 and (f.detail or f.kind==4): return true
	return false

func incursion(s: Node,spot: Vector3,types: Array,detail:=false) -> void:
	var nav: RID = s.get_world_3d().navigation_map
	var amount := types.size()+mini(2,s.players.size()-1)
	for i in amount:
		var a := i*2.39+roll*.37
		var point := spot+Vector3(sin(a),0,cos(a))*(2.+i*.72)
		var dest := NavigationServer3D.map_get_closest_point(nav,point)
		if dest.distance_to(spot)>10.: dest = spot
		var f: Splicer = s.spawn(types[(i+roll)%types.size()],dest+Vector3.UP*.1)
		f.detail = detail
		f.focused = detail
		f.anchor = dest

# Sight lines and the order in which the patrol explores determine which groups meet them.
const STREET := [
	[-42,20,2,[0,1]],[-28,-4,4,[0,2]],[32,14,5,[1,0]],[3,-13,5,[0,1,1]],
	[-38,-33,6,[2,0,1]],[35,-43,7,[3,1,0]],[2,-49,8,[0,2]],
	[-24,-69,10,[1,0]],[24,-95,10,[3,2]],[-42,-113,11,[2,1,3]],
	[28,-116,13,[1,0,2]],[-28,-153,16,[3,0,1]],[4,-156,17,[0,1,2]],
	[37,-151,19,[3,1,2]]]
func patrol(s: Node) -> void:
	for i in STREET.size():
		if incursions & (1<<i): continue
		var row: Array = STREET[i]
		if stage<row[2]: continue
		var point := Vector3(row[0],0,row[1])
		for p: Resident in s.players.values():
			if p.life==Resident.Life.ALIVE and p.position.distance_to(point)<17.:
				incursions |= 1<<i
				incursion(s,point,row[3])
				break

func update(dt: float,s: Node) -> void:
	alive_time += dt
	if talk<=0 and ballot<0: dispatch_timer = maxf(0.,dispatch_timer-dt)
	control_time += dt
	contact -= 1
	if contact<=0:
		contact = 16
		patrol(s)
	if ballot>=0: decide(s,dt)
	elif talk>0:
		talk = maxf(0.,talk-dt)
		if talk<=0.:
			if reply>=0:
				reply = -1
				dialogue = -1
			elif line+1<B.SCENES[dialogue].size():
				line += 1
				sentence()
			elif BALLOTS.has(dialogue):
				ballot = BALLOTS[dialogue]
				votes.fill(-1)
				countdown = 0.
			elif dialogue==Stage.WINDOW: advance(s)
			else: dialogue = -1
	if stage==Stage.CART:
		var pos := cart_position()
		var close := false
		blocked = false
		for f: Splicer in s.foes.values():
			if f.hp>0 and f.position.distance_to(pos)<6: blocked = true
		for p: Resident in s.players.values():
			if p.life==Resident.Life.ALIVE and p.position.distance_to(pos)<5: close = true
		if close and not blocked:
			escort = minf(44.,escort+dt*1.9)
			if escort>=44. and talk<=0: scene(s,stage)
	if stage in [Stage.CREW,Stage.COLLECTOR] and talk<=0 and not group_alive(s): scene(s,stage)

func pack() -> Array:
	return [stage,checkpoint,opening,dialogue,talk,line,alive_time,kills,archives,evidence,choices,ballot,
		votes,countdown,escort,blocked,assisting,rescued,hidden,incursions,roll,reply,outcome,last_slot,
		collected,helpers,control_time,departure,jobs,dispatch,dispatch_timer]

func unpack(a: Array) -> void:
	stage = a[0]
	checkpoint = a[1]
	opening = a[2]
	dialogue = a[3]
	talk = a[4]
	line = a[5]
	alive_time = a[6]
	kills = a[7]
	archives = a[8]
	evidence = a[9]
	choices = a[10]
	ballot = a[11]
	votes = a[12]
	countdown = a[13]
	escort = a[14]
	blocked = a[15]
	assisting = a[16]
	rescued = a[17]
	hidden = a[18]
	incursions = a[19]
	roll = a[20]
	reply = a[21]
	outcome = a[22]
	last_slot = a[23]
	collected = a[24]
	helpers = a[25]
	control_time = a[26]
	departure = a[27]
	jobs = a[28]
	dispatch = a[29]
	dispatch_timer = a[30]

# Each officer's private call has three shared steps. A single player can
# investigate any of them. The case history stays available in the journal.
const DUTIES := [
	Vector3(-20,4,40),Vector3(46,0,-18.95),Vector3(-43,0,42),
	Vector3(-38,0,-30),Vector3(-51,0,-120),Vector3(2,0,-52),
	Vector3(26,0,34),Vector3(28,0,-87),Vector3(50,0,-149),
	Vector3(40,0,-31),Vector3(-34,0,-146),Vector3(38,4,-135)]
const POWERS := {4:0,7:1}
const HINT := {4:"Подайте ток   ·   Z и ПКМ",7:"Растопите лёд   ·   X и ПКМ"}
var jobs := [0,0,0,0]
var dispatch := -1
var dispatch_timer := 0.

func pending(id: int) -> bool:
	return stage<Stage.MIC and id>=0 and id<DUTIES.size() and jobs[id/3]==id%3

func evidence_ready() -> bool:
	return jobs.count(3)==4 and choices[1]==1 and choices[2]==0

func duty(s: Node,p: Resident,id: int,power:=-1) -> void:
	if not pending(id): return
	if POWERS.has(id) and power!=POWERS[id]:
		s.notify(p.uid,HINT[id])
		return
	if id==1:
		if p.bag.money<18:
			s.notify(p.uid,"Не хватает денег. Найдите 18 $ для залога.")
			return
		p.bag.money -= 18
	if id==10 and not hidden:
		s.notify(p.uid,"Плёнка за дверью. Откройте проход № 13.")
		return
	jobs[id/3] += 1
	dispatch = id
	dispatch_timer = maxf(8.,B.TESTIMONY[id].length()*.065)
	s.fx("radio" if id%3==0 else "latch",DUTIES[id]+Vector3.UP)
	if id==5:
		for officer: Resident in s.players.values():
			officer.bag.add(0)
			officer.bag.add(1)
	if id==7: incursion(s,Vector3(23,0,-95),[0,2])
	s.notify(0,"Личные дела   ·   Tab + →")
