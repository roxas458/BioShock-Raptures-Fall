extends RefCounted
## Neighbours can be helped or betrayed. These cases share one bit set across
## save files and ENet snapshots. Each terminal blocks the opposing choice.
const POINTS := [
	Vector3(-31,0,10),
	Vector3(-68,0,9),
	Vector3(63,0,14),
	Vector3(76,0,27),
	Vector3(57,0,-6),
	Vector3(-47,0,-34),
	Vector3(-51,0,-74),
	Vector3(-48,0,-79),
	Vector3(-42,0,-79),
	Vector3(-32,0,-45),
	Vector3(-32,0,-45),
	Vector3(39,0,-70),
	Vector3(-12,0,-117),
	Vector3(31,4,-125),
	Vector3(16,4,-122),
	Vector3(45,4,-123)
]
const WHO := [
	3,
	9,
	14,
	14,
	9,
	15,
	15,
	15,
	15,
	15,
	15,
	16,
	16,
	16,
	16,
	16
]
const LABEL := [
	"MAIL",
	"SALTER",
	"ROW B",
	"BURN",
	"REWARD",
	"NIGHT",
	"ICE",
	"FOOD",
	"BLOOD",
	"BED 3",
	"BED 3",
	"LINE 9",
	"EARTH",
	"FUSE",
	"PIER",
	"RADIO"
]
const NAME := [
	"Конверт без обратного адреса",
	"Карточка миссис Солтер",
	"Билетёрша Элси",
	"Сжечь адрес миссис Солтер",
	"Выдать адрес за 50 $",
	"Ночной санитар",
	"Ледник «Брайтона»",
	"Вынуть пайки, оставить кровь",
	"Вынуть кровь, оставить пайки",
	"Кровать у окна",
	"Кровать у окна",
	"Оборванный абонент",
	"Заземлить решётку ключом",
	"Монтёр Дэн",
	"Обесточить посты причала",
	"Обесточить посты студии"
]
const WORDS := [
	"Восемь лет я слал жене половину жалованья. Нашёл все переводы под матрасом. Узнайте на почте, кому я платил.",
	"Получено лично. Подпись стоит вверх ногами. Поверх марки отпечаталась перфорация с киноплёнки. «Рекс», ряд Б.",
	"Он ломал ей пальцы. Мы сделали вдовье пособие на его же деньги. Сожгите карточку за экраном или сдайте нас в кассе. За донос платят.",
	"Она сидит в третьем ряду. Видите, как машет? Это вам. Ребята на рынке уберут стрелков, пока вы идёте обратно.",
	"Деньги выданы. Конверт передан мужу. На обороте ведомости Элси дописала карандашом, что завтра на смену не выйдет.",
	"В холодильнике купален есть место для одной коробки. В первой кровь для родильного, во второй наш паёк. Главврач велел спасать паёк.",
	"Компрессор сгорел. Остался лёд до утра. В синем ящике кровь. В жёлтом пайки. Выньте то, чем придётся пожертвовать.",
	"С кухни звонят, что к утру уйдут все повара. Слышите за стенкой? Мальчик. Впервые за месяц. Я оставил вам бинты.",
	"Печка опять горит. Половина койки теперь стоит одну миску. Кто может ходить, ест стоя. Повар велел передать вам по порции.",
	"Мне всё казалось, что это соседская дверь скрипит. Сходил за маслом. Пока шёл, понял, что мы оба слышим, как он дышит.",
	"Сестра закрыла окно простынёй. Ужинает одна. Я принёс ей бульон, а она спрашивает, кто теперь скажет матери.",
	"Алло? Я из линейной бригады. Заперли на верхотуре в банке. Можно дать питание с насосной, но под напряжением решётка у воды.",
	"Спасибо. Сейчас попробую дверь. Слышал, что охрана потеряла доступ? Если дойдёте до балкона банка, расскажу, как обойти посты.",
	"Могу вывести из сети одну ветвь. На причале ещё есть люди. В студии сидят ваши. Предохранители на разных концах балкона.",
	"Посты причала погасли. Вы стоите на проводе, который мы заложили в сорок восьмом. У меня до сих пор расписка за медь.",
	"Студия отключена. Там мой брат вчера пел рекламу зубного порошка. Надеюсь, у вас до сих пор нужен кто-то с хорошим голосом."
]

const SPEAKERS := ["Мистер Солтер","Элси","Санитар Джим","Монтёр Дэн"]
const REQUIRE := [-1,0,1,2,2,-1,5,6,6,7,8,-1,11,12,13,13]
const EXCLUDE := {3:4,4:3,7:8,8:7,14:15,15:14}
const D := preload("res://world/deco.gd")
const FIRST_MESSAGE := 12

static func speaker(i: int) -> String:
	if i==0: return SPEAKERS[0]
	var who: int = WHO[i]
	return ScriptBook.NAMES[who] if who<14 else SPEAKERS[who-13]

static func pending(ch: Chapter,id: int) -> bool:
	if id<0 or id>=POINTS.size(): return false
	if id<5 and ch.stage>=14: return false
	if id>=5 and id<=10 and ch.stage<15: return false
	if id>=11 and ch.stage<27: return false
	if ch.stage>=Chapter.Stage.MIC or ch.errands & (1<<id): return false
	if EXCLUDE.has(id) and ch.errands & (1<<EXCLUDE[id]): return false
	return REQUIRE[id]<0 or (ch.errands & (1<<REQUIRE[id]))!=0

static func use(s: Node,p: Resident,id: int) -> void:
	var ch: Chapter = s.story
	if not pending(ch,id) or ch.ballot>=0: return
	if ch.dispatch_timer>0.:
		s.notify(p.uid,"Канал ещё занят")
		return
	if id==12 and p.weapon!=0:
		s.notify(p.uid,"Нужна изолированная рукоять   ·   1")
		return
	ch.errands |= 1<<id
	ch.dispatch = id+FIRST_MESSAGE
	ch.dispatch_timer = maxf(8.,WORDS[id].length()*.063)
	match id:
		4: p.bag.money += 50
		7:
			for officer: Resident in s.players.values(): officer.bag.add(0)
		8:
			for officer: Resident in s.players.values():
				if officer.life==Resident.Life.ALIVE: officer.hp = mini(100,officer.hp+42)
		12: s.fx("shock",p.eye(),POINTS[id]+Vector3.UP)
		14: ch.disabled |= 0b011100
		15: ch.disabled |= 0b100011
	s.fx("latch" if id in EXCLUDE else "radio",POINTS[id]+Vector3.UP)

# Each pair of mutually exclusive decisions has separate props that can
# be seen and pointed at by different officers. Colocated outcomes share a bed.
static func dress(world: Node3D) -> void:
	for i in POINTS.size():
		var p: Vector3 = POINTS[i]
		var position := p+Vector3.UP*1.16
		world.feature(position,"neighbour",NAME[i],i)
		if world.sim: continue
		var light := D.pivot(world,p+Vector3.UP*1.54)
		D.ball(light,Vector3.ZERO,Vector3(.094,.16,.094),"neon")
		world.calls.append(light)
		if i==10: continue
		var n := D.pivot(world,p)
		D.contact(n,Vector3.ZERO,Vector2(1.46,1.3))
		if i==9:
			D.box(n,Vector3.UP*.54,Vector3(1.12,.21,1.86),"ivory")
			D.box(n,Vector3(0,.71,-.58),Vector3(.96,.11,.5),"white")
			for x in [-.53,.53]:
				for z in [-.88,.88]: D.disc(n,Vector3(x,.48,z),.034,.96,"steel")
				D.rod(n,Vector3(x,.96,-.88),Vector3(x,.96,.88),.03,"steel")
		elif i in [2,5,13]:
			var rig := Rig.new()
			world.add_child(rig)
			rig.position = p
			rig.build({2:8,5:9,13:10}[i],false,true)
			rig.rotation.y = PI
			world.contacts[i] = rig
			light.position.y += .54
		else:
			var paint := "blue" if i==8 else ("ochre" if i==7 else "patina")
			D.box(n,Vector3.UP*.56,Vector3(.63,1.12,.45),paint)
			for y in [.11,.81,1.12]: D.box(n,Vector3.UP*y,Vector3(.69,.055,.49),"brass")
			for side in [-1,1]:
				D.box(n,Vector3(0,.94,.228*side),Vector3(.54,.137,.02),"ink")
				D.sign_text(n,Vector3(0,.94,.244*side),LABEL[i],.091,"bulb",PI if side<0 else 0.)
				for j in 4: D.box(n,Vector3(0,.22+j*.071,.23*side),Vector3(.39,.024,.021),"iron")
			if i in [12,14,15]:
				for x in [-.12,.12]:
					D.disc(n,Vector3(x,1.24,0),.044,.24,"ivory")
					D.disc(n,Vector3(x,1.36,0),.051,.045,"brass")
			else: D.box(n,Vector3.UP*1.18,Vector3(.46,.052,.29),"ivory",Vector3(0,.38,0))
		D.batch(n)
