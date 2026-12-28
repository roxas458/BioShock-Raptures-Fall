class_name Survival
extends RefCounted
## Only the authority advances the director. The same compact state is used for
## snapshots, joining a match in progress and saving it between sessions.
enum Phase { PREP, FIGHT, EXIT, REPORT }
enum Threat { RAID, RIFLES, FIRE, PACK, MACHINES, BREACH }
const TYPES := ["Налёт","Стрелки","Запальная смесь","Стая","Автоматика","Авария шлюза"]
const POOLS := [[0,0,1,2,3,5,6],[1,1,0,5,1,2],[5,0,5,3,1],[2,2,0,6,2],[7,7,0,1,6],[0,2,1,5,3]]
const ALERT := [
	"Март 1959-го. Взрыв на Кинг-стрит оборвал линию управления. Четвёртый пост, приём. В отеле сорок жильцов и один выход к причалу.",
	"Охрана, держите лестницы. Бандиты поднимаются из прачечной. Не стреляйте по окнам.",
	"В «Лире» выбили стекло над кассой. За красными шторами стрелки. Разойдитесь, не стойте у дверей.",
	"С насосной пропал ящик запалов. Если под ногами загорится красное кольцо, бегите.",
	"Я слышу их над стойкой. Один спрыгнул прямо на рояль. Боже, сколько там ещё?",
	"Пропуска аннулированы. Дежурная автоматика теперь видит в нас нарушителей.",
	"Кто-то снял пломбу с магистрали. Водолазы приняли нас за мародёров. Бейте по визору после выпада.",
	"Уцелевшим постам. Катер примет смену у девятого причала. Всем собраться на площадке с зелёными огнями.",
	"Питание пропало. У генератора треснул изолятор. Верните свет, пока работают аккумуляторы.",
	"Вода идёт в нижний вестибюль. Под током окажется весь разлив. Смотрите под ноги.",
	"Сеть торговых автоматов встала. В кассе отеля можно заменить реле.",
	"Из клуба передают, что вторая группа прорвалась через заслон. Будет тяжело.",
	"Фельдшер просит забрать пакет из больницы и доставить на пост отеля. Обещает поделиться запасами.",
	"Спасибо, дозы хватило на троих. Первый уже сел и просит счёт. Я сказала, что гостиница платит.",
	"Не называйте адрес в эфире. Если нашумите у станка, сюда сбегутся все, кто слушает линию.",
	"Слышали вальс? Раньше это был знак, что кухня открыта. На четвёртом столике четыре ужина. Можете забрать. А если позвоните у бара, я отнесу их тем, кто всё ещё прячется на кухне.",
	"Забрали? Хорошо. Я скажу им, что у вас сегодня двойная смена. Йона всегда оставлял мне хлеб. Можно я возьму хоть крошки со скатерти?",
	"Мне с кухни машут белой салфеткой. Там двое санитаров. Говорят, если кто из вас упадёт, они помогут. Спрашивают, по-прежнему ли Йона берёт за вальс десять центов."
]
const WIRE := [
	"Смена, у меня на столе вечерний выпуск. Гарри опять умер. Вчера в полдень.",
	"В типографии остался открытый микрофон. Пока валы стоят, они слышат каждый ваш шаг.",
	"Я звонила его сестре. Она всё знает. Перед сном ставит у его двери две чашки.",
	"Сверьте их с печатной формой. Оттиск должен совпасть до последнего знака.",
	"Уже разносят. Мне только что позвонил человек и попросил исправить в некрологе одну букву.",
	"Я думала, он обидится. А он смеётся. Говорит, хоть в газете дадут пожить ещё один день."
]
const EXIT_POINT := Vector3(-14,0,-165)
const CLINIC := Vector3(-39,0,-45)
const DESK := Vector3(0,4,30)
const FIRST := "Всем в отель. G — готовность"
const MAX_ACTIVE := 20
var rules := MatchRules.new()
var site := Defence.new()
var phase := Phase.PREP
var wave := 0
var timer := -1.
var ready_bits := 0
var kind := 0
var roster: Array = []
var next := 0.
var wave_time := 0.
var left := 0
var radio := 0
var air := 10.
var transmission := 1
var stats := [[0,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0]]
var seats := 0
var win := false
var hold := 0.
var packages := 0
var last_bonus := 0
var bosses := 0
var time := 0.
var route := 0
var event := 0
var actor := 0
var roll := RandomNumberGenerator.new()
var tag := 0

func begin() -> void:
	rules.configure()
	roll.randomize()
	tag = roll.randi() & 0x7fffffff

func loadout(p: Resident) -> void:
	seats |= 1<<p.slot
	p.bag.money = 82+mini(wave,6)*17
	p.bag.ammo = [0,6,0,0,0]
	p.bag.supplies = [2,2,36,0,0,0,0,0]
	p.gear.adam = 16+mini(wave,8)*4

func pack() -> Array:
	return [rules.pack(),phase,wave,timer,ready_bits,kind,roster,next,wave_time,left,radio,air,transmission,
		stats,seats,win,hold,packages,last_bonus,bosses,time,route,event,actor,site.pack(),roll.state,tag]

func unpack(d: Array) -> void:
	rules.unpack(d[0])
	phase=d[1]
	wave=d[2]
	timer=d[3]
	ready_bits=d[4]
	kind=d[5]
	roster=d[6]
	next=d[7]
	wave_time=d[8]
	left=d[9]
	radio=d[10]
	air=d[11]
	transmission=d[12]
	stats=d[13]
	seats=d[14]
	win=d[15]
	hold=d[16]
	packages=d[17]
	last_bonus=d[18]
	bosses=d[19]
	time=d[20]
	route=d[21]
	event=d[22]
	actor=d[23]
	site.unpack(d[24])
	roll.state=d[25]
	tag=d[26]

func speak(index: int,seconds:=8.) -> void:
	radio = index
	air = seconds
	transmission += 1

func ready(p: Resident) -> void:
	if phase==Phase.PREP and p.life==Resident.Life.ALIVE: ready_bits ^= 1<<p.slot

func everyone(s: Node) -> bool:
	var has_officer:=false
	for p: Resident in s.players.values():
		if p.out_until_clear(): continue
		if p.life!=Resident.Life.ALIVE or not ready_bits & (1<<p.slot): return false
		has_officer=true
	return has_officer

func start_wave(s: Node) -> void:
	phase = Phase.FIGHT
	wave += 1
	next = .35
	wave_time = 0.
	timer = 0.
	ready_bits = 0
	last_bonus = 0
	var n: int = s.players.size()
	var boss := wave%3==0 or wave==rules.total
	var previous := kind
	if wave==1: kind = Threat.RAID
	elif boss: kind = Threat.BREACH
	else:
		kind = roll.randi_range(0,4)
		if kind==previous: kind = (kind+1)%5
	var count := rules.wave_size(wave,n)
	if boss:
		roster.append(4 if wave%6==3 else 8)
		if wave>=9: roster.append(8 if wave%6==3 else 4)
		count = ceili(count*.63)
	for i in count:
		var kinds: Array = [0,0,1,2] if wave==1 else POOLS[kind]
		roster.append(kinds[roll.randi_range(0,kinds.size()-1)])
	# Bring specialists in behind scouts, not all at the end of the queue.
	if wave>=2:
		roster.insert(2,Splicer.Kind.BULWARK if wave%2==0 else Splicer.Kind.WELDER)
	if wave>=3:
		roster.insert(4,Splicer.Kind.ORDERLY)
	if wave>=4 or (wave>=2 and n>=3):
		roster.insert(6,Splicer.Kind.WELDER if wave%2==0 else Splicer.Kind.BULWARK)
	if wave>=4 and wave%2==0: roster.append_array([6,6])
	event = 0
	if not boss and wave>=2:
		event = roll.randi_range(1,4)
		if event==4: roster.append_array([6,3])
	site.blackout = event==1
	site.flood = event==2
	site.fault = event==3
	speak(1+kind,6.)
	left = roster.size()
	s.fx("siren",s.story.checkpoint)

func spawn_point(s: Node,target: Resident) -> Vector3:
	var nav: RID = s.get_world_3d().navigation_map
	var fallback := Vector3.INF
	var best := -INF
	# Restrict path queries to a handful of plausible, walkable approaches.
	for attempt in 14:
		var dir := roll.randf_range(0,TAU)
		var aim := target.position+Vector3(sin(dir),0,cos(dir))*roll.randf_range(11.,29.)
		var pos := NavigationServer3D.map_get_closest_point(nav,aim)
		var dist := pos.distance_to(target.position)
		if dist<6. or dist>36. or site.locked(pos): continue
		var seen := false
		var clear := true
		for p: Resident in s.players.values():
			if p.life!=Resident.Life.ALIVE: continue
			if pos.distance_squared_to(p.position)<36.: clear=false
			if p.direction().dot(p.eye().direction_to(pos+Vector3.UP))>.42 and s.ray(p.eye(),pos+Vector3.UP,1).is_empty(): seen=true
		for f: Splicer in s.foes.values():
			if f.hp>0 and pos.distance_squared_to(f.position)<2.: clear=false
		if not clear: continue
		var path := NavigationServer3D.map_get_path(nav,pos,target.position,true)
		if path.is_empty() or path[-1].distance_to(target.position)>2.5: continue
		var cost := 0.
		for i in range(1,path.size()): cost += path[i-1].distance_to(path[i])
		var score := dist*.2-cost*.15-(10. if seen else 0.)
		if score>best:
			fallback=pos
			best=score
		if not seen and cost<43.: break
	return fallback

func add_enemy(s: Node,role: int,p: Resident) -> bool:
	var pos := spawn_point(s,p)
	if pos==Vector3.INF: return false
	var f: Splicer = s.spawn(role,pos+Vector3.UP*.13)
	f.limit = rules.vitality(role,wave,s.players.size())
	f.hp = f.limit
	f.detail = true
	f.alert(p.position)
	f.cooldown = 1.65 if f.heavy() else 1.12
	f.seek_id = p.uid
	s.fx("bellows" if f.heavy() else Splicer.NOISE[role],pos+Vector3.UP)
	return true

func payment(s: Node,uid: int,role: int) -> void:
	if role in [4,8]: bosses+=1
	for p: Resident in s.players.values():
		if p.uid==uid: stats[p.slot][0] += 1
		var pay := 52 if role in [4,8] else ((9 if role>=9 else 5) if p.uid==uid else 2)
		stats[p.slot][2] += pay
		p.bag.money += pay
		p.gear.adam += 22 if role in [4,8] else (2 if role in [3,6,7,9,10,11] else 1)
		if p.uid==uid and p.gear.perks & 2: p.eve = minf(p.eve+6.,100.)

func clear_wave(s: Node) -> void:
	site.blackout=false
	site.flood=false
	site.fault=false
	event=0
	ready_bits=0
	last_bonus=26+mini(30,wave*4)
	for p: Resident in s.players.values():
		p.bag.money+=last_bonus
		stats[p.slot][2]+=last_bonus
		p.gear.adam+=7
		p.recover_after_wave(s.story.checkpoint)
		p.bag.add(2)
		if p.life==Resident.Life.ALIVE: p.hp=mini(100,p.hp+15)
	# Resolve a successful defence for absent players at the same instant.
	# Restore just their saved state, without adding an actor to the scene.
	for slot: int in s.waiting:
		var absent:=Resident.new()
		absent.slot=slot
		absent.receive(s.waiting[slot],true)
		if absent.life!=Resident.Life.ALIVE:
			absent.recover_after_wave(s.story.checkpoint)
			s.waiting[slot]=absent.report()
		absent.free()
	s.notify(0,"Смена получила по %d $",last_bonus)
	s.fx("coin",s.story.checkpoint)
	if wave==rules.total:
		phase=Phase.EXIT
		timer=180.
		next=10.
		speak(7,11.)
		s.fx("tug",EXIT_POINT)
	else:
		phase=Phase.PREP
		site.treated=0
		timer=62.
		if packages==0:
			packages=1
			speak(12)

func end(s: Node,success: bool) -> void:
	win=success
	phase=Phase.REPORT
	s.story.stage=Chapter.Stage.WON
	s.shop=false
	s.paused=false
	s.menu_index=0
	air=0.

func objective(from: Vector3) -> Vector3:
	if phase==Phase.EXIT: return EXIT_POINT+Vector3.UP
	if phase==Phase.FIGHT and left<=3: return site.last_hostile
	if site.blackout: return Defence.GENERATOR+Vector3.UP
	if site.fault: return DESK+Vector3.UP
	if site.finch.stage==Defence.Finch.Stage.LIVE: return Defence.Finch.MIKE+Vector3.UP
	if from.z>44. and from.x< -30.:
		if site.finch.stage in [0,1]: return Defence.Finch.DISC+Vector3.UP
		if site.finch.stage==2:
			return (Defence.Finch.MIKE if from.x< -56. else Defence.Finch.CARRIER)+Vector3.UP
	if phase==Phase.PREP and packages==1: return CLINIC+Vector3.UP
	if packages==2: return DESK+Vector3.UP
	if phase==Phase.PREP:
		var where: Vector3 = Defence.FORGES[0]
		for pos: Vector3 in Defence.FORGES:
			if where.distance_squared_to(from)>pos.distance_squared_to(from) and not site.locked(pos): where=pos
		return where+Vector3.UP
	return Vector3.INF

func update(dt: float,s: Node) -> void:
	if phase==Phase.REPORT: return
	time+=dt
	s.story.alive_time=time
	air=maxf(0.,air-dt)
	var alive: Array[Resident]=[]
	var pending:=false
	for p: Resident in s.players.values():
		if p.position.y< -4. or not p.position.is_finite():
			p.position=s.story.checkpoint+Session.OFFSET[p.slot]
			p.velocity=Vector3.ZERO
		if p.life==Resident.Life.DEAD and p.timer<=0. and p.gear.spend_return():
			p.revive(true,Meridian.return_point(s.story.checkpoint,p.slot))
			s.fx("shock",p.position,p.eye())
			s.fx("pressure",p.eye())
			s.notify(p.uid,"Вита-камера   •   Возрождений осталось %d",p.gear.returns_left())
		if p.life==Resident.Life.ALIVE: alive.append(p)
		else:
			ready_bits &= ~(1<<p.slot)
			if p.gear.returns_left()>0: pending=true
	if alive.is_empty():
		if not pending:
			end(s,false)
			return
		# Nobody can perform a rescue. Skip bleed-out but keep the
		# reconstruction delay. Never pick an attack target from an empty list.
		for fallen: Resident in s.players.values():
			if fallen.life==Resident.Life.DOWN:
				fallen.life=Resident.Life.DEAD
				fallen.timer=Resident.RETURN_SECONDS
		if phase==Phase.EXIT:
			hold=0.
			timer-=dt
			if timer<=0.: end(s,false)
		return
	site.update(s,dt)
	if phase==Phase.PREP:
		if timer>0.: timer=maxf(0.,timer-dt)
		if everyone(s) or timer==0.: start_wave(s)
		return
	var count := 0
	site.last_hostile=Vector3.INF
	for f: Splicer in s.foes.values():
		if f.hp<=0: continue
		count+=1
		site.last_hostile=f.position+Vector3.UP
	next-=dt
	if phase==Phase.EXIT:
		timer-=dt
		var together := true
		for p: Resident in s.players.values():
			if p.life!=Resident.Life.DEAD and p.position.distance_to(EXIT_POINT)>6.: together=false
		hold=minf(3.,hold+dt) if together else 0.
		if hold>=3.: end(s,true)
		elif timer<=0: end(s,false)
		elif next<=0 and count<5:
			add_enemy(s,roll.randi_range(0,2),alive[roll.randi_range(0,alive.size()-1)])
			next=9.
		return
	var old := wave_time
	wave_time+=dt
	if old<6.5 and wave_time>=6.5 and event>0: speak(7+event)
	if next<=0 and count<mini(MAX_ACTIVE,6+wave+alive.size()*2) and not roster.is_empty():
		actor=(actor+1)%alive.size()
		if add_enemy(s,roster[0],alive[actor]):
			roster.pop_front()
			count+=1
			next=roll.randf_range(.62,1.58)*maxf(.49,1.-wave*.03)/sqrt(float(alive.size()))
		else: next=.46
	left=count+roster.size()
	if left==0: clear_wave(s)
