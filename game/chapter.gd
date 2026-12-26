class_name Chapter
extends RefCounted

enum Stage { FLAT, GALLERY, RADIO, SERVICE, SHELTER, DEFEND, EVAC, WON }
const GOALS := [
	"Выйдите из квартиры в галерею","Пройдите в зал «Меридиан»",
	"Ответьте на звонок под вывеской «1959»","Включите резерв в левой щитовой",
	"Запустите шлюз в убежище справа","Защитите убежище от налётчиков",
	"Откройте шлюз для жителей","Глава завершена"]
const WAVES := [[0,0,1,0],[2,1,0,2,1,0],[3,0,1,2,1,0,3,2]]
const ANSWERS := {
	2:"Слышу вас. Кто ещё остался внизу?",
	3:"Щитовая слева. Держитесь подальше от воды.",
	4:"Открываю. Отведите детей за колонну.",
	5:"Я у двери. Дайте знать, когда можно будет открыть.",
	7:"Все к выходу. Идём вместе."
}
const LINES := [
	"Говорит Нина Вейл. До полуночи минута! Кто ещё дома, спускайтесь в «Меридиан».",
	"Что за грохот?.. В «Кашмире» взрыв! На линии выстрелы. Кто в галерее, отзовитесь!",
	"Видите пульт под поздравлением? Снимите трубку. Мне нужен кто-то в зале.",
	"Я за третьим шлюзом с детьми. Замок обесточен. В щитовой слева есть резервный рубильник.",
	"Есть ток! Через зал, к убежищу. Запустите насосы с пульта шлюза.",
	"Вода уходит, но насосы слышны на весь квартал. Удержите дверь, пока давление не сравняется!",
	"Тише… Все на месте? Наберите припасов. Там ещё кто-то идёт.",
	"Давление в норме! Откройте шлюз, я выведу детей на платформу.",
	"Нас семеро. Последний поезд ушёл пустым. Придётся идти вдоль путей.",
	"Не давайте им зайти с фланга. Я вижу огонь за стеклом!"]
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

func say(line: int,duration:=6.6) -> void:
	dialogue = line
	talk = duration+(2.8 if line in ANSWERS else 0.)

func advance(step: Stage) -> void:
	stage = step
	say(stage)
	Events.story_changed.emit(stage)

func objective() -> Vector3:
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
	match op:
		"door":
			if id==0 and stage==Stage.FLAT:
				unlock(s,0)
				s.level.exploded = true
				s.fx("blast",Vector3(0,2,6))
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

func pack() -> Array:
	return [stage,dialogue,talk,alive_time,wave,rest,remaining,kills,checkpoint]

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
