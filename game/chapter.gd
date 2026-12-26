class_name Chapter
extends RefCounted

enum Stage { FLAT, GALLERY, RADIO, SERVICE, SHELTER, DEFEND, EVAC, WON,
	WAYBILL=10, BRAKE, SIGNAL, DEPART, VALVE, INTAKE, RECORD, DRAIN, DOCK,
	CONTACT, DUEL, RELAY, FINISH, CHOICE }
const FIRST := [Stage.FLAT,Stage.WAYBILL,Stage.VALVE,Stage.CONTACT]
const NAMES := ["I    Нулевая минута","II    Пустой состав","III    Зимний сад","IV    Последний буксир"]
const RESULTS := ["ШЛЮЗ ОТКРЫТ","СОСТАВ ОСТАНОВЛЕН","ДОК НА СВЯЗИ","ПРИКАЗ ВЫПОЛНЕН","СЕМЕРО НА БОРТУ"]
const GOALS := [
	"Выйдите из квартиры в галерею","Пройдите в зал «Меридиан»",
	"Ответьте на звонок под вывеской «1959»","Включите резерв в левой щитовой",
	"Запустите шлюз в убежище справа","Защитите убежище от налётчиков",
	"Откройте шлюз для жителей","Глава завершена","","",
	"Найдите накладную в стеклянном переходе","Остановите поезд на западном посту",
	"Измените маршрут на восточном посту","Пройдите к выходу в Зимний сад",
	"Закройте вентиль в западной оранжерее","Откройте восточный водозабор",
	"Изучите журнал в лаборатории","Удержите лабораторию до откачки воды",
	"Откройте проход к причалу","Вызовите буксир с пульта причала",
	"Обезвредьте Оскара Киля","Отключите питание брони Киля",
	"Победите Киля и его охрану","Выберите судьбу шлюза у двух пультов"]
const TARGETS := {
	Stage.WAYBILL:Vector3(-2.87,1.4,6),Stage.BRAKE:Vector3(-14.35,1.4,-7),
	Stage.SIGNAL:Vector3(14.35,1.4,-7),Stage.DEPART:Vector3(0,1.4,-10.65),
	Stage.VALVE:Vector3(-10.2,1.4,6),Stage.INTAKE:Vector3(10.2,1.4,-3),
	Stage.RECORD:Vector3(0,1.4,-10.25),Stage.DOCK:Vector3(0,1.4,-10.25),
	Stage.CONTACT:Vector3(0,1.4,7),Stage.RELAY:Vector3(-14.35,1.4,-1),
	Stage.CHOICE:Vector3(-6.5,1.4,-9.6),Stage.CHOICE+1:Vector3(6.5,1.4,-9.6)}
const WAVES := [[0,0,1,0],[2,1,0,2,1,0],[3,0,1,2,1,0,3,2]]
const ANSWERS := {
	2:"Слышу вас. Кто ещё остался внизу?",
	3:"Щитовая слева. Держитесь подальше от воды.",
	4:"Открываю. Отведите детей за колонну.",
	5:"Я у двери. Дайте знать, когда можно будет открыть.",
	7:"Все к выходу. Идём вместе.",
	10:"У пустого поезда по накладной восемь тонн груза. Проверим.",
	14:"Капитан, мы обещали вывести этих людей.",
	16:"Подпись Киля. И печать «Фонтейн Футуристикс»…",
	19:"Киль, отойдите от пульта. Это ваш последний шанс."
}
const LINES := [
	"Резерву охраны Эндрю Райана. Это капитан Уорд. Отбой отменяется. Сдать оружие успеете в новом году.",
	"В «Кашмире» взрыв! У нападавших красные повязки. Охрана, держите «Меридиан»!",
	"Я Нина Вейл, диспетчер. Снимите трубку под вывеской «1959». Здесь дети.",
	"Я за третьим шлюзом с детьми. Замок обесточен. В щитовой слева есть резервный рубильник.",
	"Есть ток! Через зал, к убежищу. Запустите насосы с пульта шлюза.",
	"Вода уходит, но насосы слышны на весь квартал. Удержите дверь, пока давление не сравняется!",
	"Тише… Все на месте? Наберите припасов. Там ещё кто-то идёт.",
	"Давление в норме! Откройте шлюз, я выведу детей на платформу.",
	"Нас семеро. Последний поезд ушёл пустым. Почему тогда дрожат стёкла?",
	"Не давайте им зайти с фланга. Я вижу огонь за стеклом!",
	"Уорд на связи. На линии объявился Киль, бывший бригадир Фрэнка Фонтейна. Проверьте весовую ведомость.",
	"Я сама выписала тот состав. Пустой. Кто вписал восемь тонн? Тормозите его с западного поста!",
	"Вагоны набиты оружием. Переведите стрелку на тупик. Людей Киля держите подальше от пульта.",
	"Вы слышали стук в последнем вагоне? Я вывела оттуда лаборанта. Он просит открыть Зимний сад.",
	"Охрана Райана, слушать приказ. В саду затоплен док. Осушить его и задраить морской шлюз. Никого не выпускать.",
	"Киль пустил воду по трубам для полива. Откройте водозабор, пока не лопнули стёкла!",
	"В журнале есть платёжки за декабрь. Но ведь Фонтейна похоронили ещё в сентябре…",
	"Живой он или мёртвый, его люди здесь. Насосы запущены. Слышите? Это они ломятся в лабораторию.",
	"Вода сошла. Я вывела детей к буксиру. За штурвалом Киль, и он требует мой код запуска.",
	"Нина, не отдавайте код. Группа, вызовите буксир с причала. Приказ прежний. Закрыть шлюз.",
	"Семь человек, семь пропусков. Забирайте детей. Мне нужен всего один ящик из восьмого вагона.",
	"Киль подключил броню к крану! Выбейте реле на западе. Можно дать разряд прямо по контактам.",
	"Генератор встал! За Килем идут ещё двое. Я отцеплю буксир, прикройте меня!",
	"Слева затопление по приказу Уорда, справа выпуск буксира. Если откроете шлюз, за нами уйдёт катер Киля.",
	"Стрелка застыла. Оружие осталось в тупике. У лаборанта в кармане ключ от Зимнего сада.",
	"На катере у причала — люди Фонтейна. Под брезентом один ящик. На нём ваш служебный номер.",
	"Катер лёг на дно. В рапорте Уорд написал «потерь нет». Нина ещё семь раз вызывала вас из запертого дока.",
	"Семеро добрались до сухого тоннеля. Катер тоже ускользнул. Наутро ваша фамилия появилась в списке предателей."]
const CAPTAIN := "Капитан Уорд"
const DISPATCH := "Нина Вейл"
const FOREMAN := "Оскар Киль"
const TAPES := [
	"Дежурный весовщик Ли. По табелю поезд пустой. Слушайте, как поют рельсы. Так звучит только гружёный состав.",
	"Лаборант Клара Ортис. В каждой ампуле морская вода. Киль заменил лекарство. Кто-то должен сообщить охране.",
	"Механик Тед Бёрн. Броню запитали от лебёдки. Выдернете западное реле — оба встанут. Спрячу это в будке."]
const PROLOGUE := [
	"В сентябре объявили о смерти Фрэнка Фонтейна. Его заводы перешли к Эндрю Райану. Люди остались прежними.",
	"Вы служите в резерве охраны Райана. За час до полуночи кто-то расписался вашим номером за восемь тонн «праздничного груза».",
	"Диспетчер Нина Вейл оставила вам записку. «Не сдавайте жетон капитану. Встретимся в зале под часами».",
	"Теперь ваш жетон лежит на столе. Рядом с ним второй. С тем же номером."]
const BRIEFS := [
	"Ведомость подписана вашим номером. Уорд велит перекрыть пути к доку. Нина просит забрать семерых за третьим шлюзом.",
	"На линии остался один состав. У весовщика есть запись его отправления. Ищите чемоданы с латунными замками.",
	"Вместо лекарств в сад поступает морская вода. Осушите док. Узнайте, кто распорядился подменить ампулы.",
	"В ящике Киля оттиски служебных жетонов. Капитан требует уничтожить док вместе с уликами. Решение за командиром."]
const EXTRA := [
	"Выдайте мне ордер на этот поезд. В графе «получатель» мой номер. Я ничего не заказывал.",
	"Капитан Уорд, на новой накладной стоит ваша подпись. Приём? Капитан?",
	"Привет, я Мэй. Лоцман знает дорогу. Побудьте рядом, пока я не доберусь до архива!",
	"Лоцман закрыл меня щитом. Разберитесь с красными повязками, иначе он не пойдёт.",
	"Спасибо! Я нашла копировальную форму. Кто-то штамповал ваши жетоны. Я отнесу её Нине.",
	"Вода уже на полу. Видите оранжевые огни? Это два вентиля, по одному с каждой стороны сада.",
	"Откачка идёт. Киль велел нам смыть все следы. Я сохранила одну ампулу.",
	"Запись из рубки. Уорд продал Килю оттиски жетонов в обмен на места в катере. Мой отец тоже был охранником.",
	"Командир, док держится на последней переборке. Слева рычаг затопления. Справа буксир с детьми.",
	"Мэй передала форму в эфир. Теперь весь квартал знает, кто подписал накладную."]
const EXTRA_WHO := ["Вы","Вы","Мэй","Мэй","Мэй","Нина Вейл","Клара Ортис","Мэй","Нина Вейл","Нина Вейл"]
var opening := 0.
var escort := 0.
var assisting := false
var rescued := false
var blocked := false
var extra := -1
var extra_time := 0.
var extra_seen := 0
var archives := 0
var zone := 0
var ending := 0
var drain := 0.
var result_line := 8

func begin(index: int) -> void:
	zone = index
	checkpoint = FloorPlan.START
	advance(FIRST[index])

func speaker() -> String:
	if dialogue in [0,1,10,14,19]: return CAPTAIN
	if dialogue==20: return FOREMAN
	return DISPATCH

func result() -> int:
	return zone+ending

func goal() -> String:
	return GOALS[stage]

var stage := Stage.FLAT
var dialogue := 0
var talk := 7.
var alive_time := 0.
var wave := 0
var rest := 0.
var remaining := 0
var queued: Array = []
var next_spawn := 0.
var kills := 0
var checkpoint := FloorPlan.START

func remark(i: int,duration:=6.4) -> void:
	if extra_seen & (1<<i): return
	extra_seen |= 1<<i
	extra = i
	extra_time = duration

func say(line: int,duration:=6.6) -> void:
	dialogue = line
	extra_time = 0.
	talk = duration+(2.8 if line in ANSWERS else 0.)

func advance(step: Stage) -> void:
	stage = step
	say(stage)
	Events.story_changed.emit(stage)

func objective() -> Vector3:
	if stage==Stage.CHOICE: return Vector3(0,1.4,-9.6)
	if stage in TARGETS: return TARGETS[stage]
	match stage:
		Stage.FLAT: return Vector3(0,1.6,10)
		Stage.GALLERY: return Vector3(0,1.8,3.8)
		Stage.RADIO: return Vector3(0,1.66,-8.7)
		Stage.SERVICE: return Vector3(-20.48,1.68,-4)
		Stage.SHELTER,Stage.EVAC: return Vector3(20.48,1.68,-4)
	return Vector3.INF

func unlock(s: Node,i: int) -> void:
	s.level.opened[i] = true
	s.fx("gate",FloorPlan.DOORS[i]+Vector3.UP)

func interact(s: Node,op: String,id: int) -> bool:
	if op=="escort" and zone==1 and not assisting:
		assisting = true
		remark(2)
		s.fx("wheels",Vector3(1,1,11))
		return true
	if op=="control": return control(s,id)
	match op:
		"door":
			if id==0 and stage==Stage.FLAT:
				unlock(s,0)
				s.level.exploded = true
				s.fx("blast",Vector3(0,2,6))
				s.fx("siren",Vector3(0,2,8))
				advance(Stage.GALLERY)
				s.spawn(0,Vector3(-3,.1,6))
				return true
		"radio":
			if stage==Stage.RADIO:
				advance(Stage.SERVICE)
				checkpoint = Vector3(0,.1,2.1)
				unlock(s,1)
				s.spawn(2,Vector3(-14,.1,-4))
				s.spawn(0,Vector3(-19,.1,-5))
				return true
		"fuse":
			if stage==Stage.SERVICE:
				advance(Stage.SHELTER)
				s.fx("shock",Vector3(-20,1,-4))
				unlock(s,2)
				s.spawn(3,Vector3(4,.1,-5))
				return true
		"siren":
			if stage==Stage.SHELTER:
				checkpoint = Vector3(17,.1,-3)
				advance(Stage.DEFEND)
				s.fx("gate",checkpoint)
				rest = 7.
				return true
			if stage==Stage.EVAC:
				s.fx("gate",checkpoint)
				advance(Stage.WON)
				say(8,10)
				return true
	return false

func update(dt: float,s: Node) -> void:
	if stage==Stage.WON: return
	alive_time += dt
	talk = maxf(0,talk-dt)
	extra_time = maxf(0,extra_time-dt)
	if zone==1 and assisting and not rescued: escort_tick(dt,s)
	if talk<=0 and extra_time<=0:
		match stage:
			Stage.FLAT: remark(0)
			Stage.SERVICE: remark(1)
			Stage.VALVE: remark(5)
			Stage.DRAIN: remark(6)
			Stage.CONTACT:
				if rescued: remark(7)
			Stage.CHOICE: remark(8)
	if zone>0:
		patrol(dt,s)
		return
	if stage==Stage.GALLERY:
		for p: Resident in s.players.values():
			if p.position.z<3.96:
				advance(Stage.RADIO)
				s.spawn(1,Vector3(-5,.1,-5))
				s.spawn(0,Vector3(7,.1,-2))
				break
	if stage!=Stage.DEFEND: return
	var live := 0
	for foe: Splicer in s.foes.values():
		if foe.hp>0: live += 1
	remaining = live+queued.size()
	if rest>0:
		rest = maxf(0,rest-dt)
		if rest>0: return
		queued = WAVES[wave].duplicate()
		for i in (s.players.size()-1)*(wave+2): queued.append(i%4)
		wave += 1
		remaining = live+queued.size()
		if wave==3: say(9)
		next_spawn = 0.
		s.fx("blast",Vector3(5,2,-4))
	if queued.size()>0:
		next_spawn -= dt
		if next_spawn<=0:
			var idx := (wave*2+queued.size())%FloorPlan.DEFENCE.size()
			s.spawn(queued.pop_front(),FloorPlan.DEFENCE[idx])
			next_spawn = maxf(.52,1.61-wave*.22-s.players.size()*.081)
	elif live==0:
		if wave==WAVES.size():
			advance(Stage.EVAC)
			say(7)
		else:
			say(6)
			rest = 11.
			for p: Resident in s.players.values():
				p.bag.money += 18
				p.bag.add(2)
				p.bag.add(3)

func escort_tick(dt: float,s: Node) -> void:
	var at := Vector3(-1.33,0,12.31-escort)
	var nearby := false
	for p: Resident in s.players.values():
		if p.life==Resident.Life.ALIVE and p.position.distance_to(at)<5.4: nearby = true
	blocked = false
	for f: Splicer in s.foes.values():
		if f.hp>0 and f.position.distance_to(at)<5.3:
			blocked = true
			if extra_time<=0: remark(3)
			return
	if nearby:
		escort = minf(20.3,escort+dt*2.35)
		if escort>=20.3:
			rescued = true
			remark(4,8.)
			s.fx("coin",at)
			for p: Resident in s.players.values():
				p.bag.money += 35
				p.bag.add(0)
				p.bag.add(1)

func complete(line: int) -> void:
	result_line = line
	advance(Stage.WON)
	say(line)

func deploy(s: Node,units: Array,posts: Array) -> void:
	var size: int = units.size()+s.players.size()-1
	for i in size:
		var spawn_at: Vector3 = posts[i%posts.size()]
		var unit: Splicer = s.spawn(units[i%units.size()],spawn_at+Vector3.RIGHT*(i/posts.size())*.99)
		unit.focused = true

func control(s: Node,id: int) -> bool:
	if id!=stage and not (stage==Stage.CHOICE and id==stage+1): return false
	if not id in TARGETS: return false
	s.fx("gate",TARGETS[id])
	match stage:
		Stage.WAYBILL:
			advance(Stage.BRAKE)
			s.fx("log0",TARGETS[id])
			deploy(s,[1,0,2],[Vector3(-6,.1,-7),Vector3(1,.1,-9),Vector3(6,.1,-7)])
		Stage.BRAKE:
			checkpoint = Vector3(0,.1,-4)
			advance(Stage.SIGNAL)
			deploy(s,[3,0,1],[Vector3(10,.1,-7),Vector3(0,.1,1),Vector3(5,.1,-9)])
		Stage.SIGNAL:
			advance(Stage.DEPART)
			s.fx("blast",Vector3(3,3,-11))
			deploy(s,[2,0],[Vector3(-3,.1,-8),Vector3(-9,.1,-7)])
		Stage.DEPART: complete(24)
		Stage.VALVE:
			advance(Stage.INTAKE)
			s.fx("breach",TARGETS[id])
			deploy(s,[2,1,2],[Vector3(-1,.1,-8),Vector3(9,.1,8),Vector3(8,.1,-4)])
		Stage.INTAKE:
			advance(Stage.RECORD)
			checkpoint = Vector3(0,.1,1)
			deploy(s,[3,0,1],[Vector3(-8,.1,-8),Vector3(0,.1,7),Vector3(-10,.1,6)])
		Stage.RECORD:
			advance(Stage.DRAIN)
			drain = 24.
			deploy(s,[0,3,1],[Vector3(-9,.1,5),Vector3(7,.1,5),Vector3(0,.1,11)])
		Stage.DOCK: complete(25)
		Stage.CONTACT:
			advance(Stage.DUEL)
			s.fx("tug",TARGETS[id])
			checkpoint = Vector3(0,.1,13)
			var boss: Splicer = s.spawn(Splicer.Kind.KEEL,Vector3(0,.1,-6))
			boss.limit += 270*(s.players.size()-1)
			boss.hp = boss.limit
			boss.focused = true
			deploy(s,[1,2],[Vector3(-10,.1,-4),Vector3(9,.1,-2)])
		Stage.RELAY:
			for f: Splicer in s.foes.values():
				if f.kind==Splicer.Kind.KEEL:
					f.shield = false
					f.stun = 2.
					f.ruptured = true
			s.fx("shock",TARGETS[id])
			advance(Stage.FINISH)
			deploy(s,[2,1],[Vector3(-1,.1,-5),Vector3(12,.1,-2)])
		Stage.CHOICE:
			ending = id-Stage.CHOICE
			s.fx("tug" if ending==1 else "breach",TARGETS[id])
			complete(26+ending)
		_: return false
	return true

func patrol(dt: float,s: Node) -> void:
	if stage==Stage.DRAIN:
		var before := drain
		drain = maxf(0.,drain-dt)
		if before>13 and drain<=13:
			deploy(s,[2,1,0,2],[Vector3(-9,.1,1),Vector3(0,.1,9),Vector3(9,.1,1),Vector3(-2,.1,16)])
		if drain<=0: advance(Stage.DOCK)
	if stage in [Stage.DUEL,Stage.FINISH]:
		var survivors := 0
		for f: Splicer in s.foes.values():
			if f.hp>0: survivors += 1
			if f.kind==Splicer.Kind.KEEL and f.shield:
				advance(Stage.RELAY)
				s.fx("shock",f.position+Vector3.UP)
				return
		if stage==Stage.FINISH and survivors==0: advance(Stage.CHOICE)

func pack() -> Array:
	return [stage,dialogue,talk,alive_time,wave,rest,remaining,kills,checkpoint,zone,ending,drain,result_line,
		opening,escort,assisting,rescued,blocked,extra,extra_time,archives]

func unpack(data: Array) -> void:
	stage = data[0]
	dialogue = data[1]
	talk = data[2]
	alive_time = data[3]
	wave = data[4]
	rest = data[5]
	remaining = data[6]
	kills = data[7]
	checkpoint = data[8]
	zone = data[9]
	ending = data[10]
	drain = data[11]
	result_line = data[12]
	opening = data[13]
	escort = data[14]
	assisting = data[15]
	rescued = data[16]
	blocked = data[17]
	extra = data[18]
	extra_time = data[19]
	archives = data[20]
