extends RefCounted
## Finch's Winter Garden. Only the server changes the manifest.
enum Stage { UNHEARD, SIDE_B, CHOOSE, LIVE, REGISTERED, HIDDEN }
const DISC:=Vector3(-56,0,50.4)
const MIKE:=Vector3(-63,4,63.85)
const CARRIER:=Vector3(-49,4,63.85)
const POINTS:=[DISC,DISC,MIKE,CARRIER]
const OFFERS:=["Пластинка миссис Дин","Перевернуть пластинку","Передать фамилии   •   18 с","Вывоз без имён   •   40 $"]
const LINES:=[
	"Тихо. Слышите канарейку? Она каждый раз кашляет в одном и том же месте. У Финча в саду крутится пластинка.",
	"На обороте — двенадцать фамилий. Порт даст им места, если прочтём в эфир. Только ведь и наши слушают.",
	"Их приняли на борт. Уже отдали концы. А у меня на столе лежит приказ на арест. Все двенадцать, в том же порядке.",
	"Сорок долларов за пустую клетку. Так и записали. А двенадцать человек теперь плывут домой. Кто-то даже поёт."]
const NOTES:=[
	"Миссис Дин оставила ключи в доме «Мейсон». За прачечной в зимнем саду Финча до сих пор поёт её канарейка.",
	"Переверните пластинку под часами в саду Финча. В канавке у самой этикетки процарапаны буквы.",
	"На галерее два пути. Назовите жильцов в эфире и прикрывайте микрофон 18 секунд. Или заплатите грузчику 40 $ за тайный вывоз.",
	"Удерживайте площадку у микрофона наверху. Дежурные могут сменять друг друга. Если отойдёте, запись остановится.",
	"Порт получил список. За двенадцать спасённых охране выдали премию. Теперь за пассажирами послали другой катер.",
	"В манифесте одна пустая клетка. Двенадцать соседей вышли у родных. К утру на стойке оставили посылку для дежурных."]
const AIR_TIME:=18.
const REQUEST_BASE:=2000
var stage:=Stage.UNHEARD
var elapsed:=0.
var heard:=0
var waiting_until:=0.

func pack() -> Array:
	return [stage,elapsed,heard,waiting_until]

func unpack(data: Array) -> void:
	stage=data[0]
	elapsed=data[1]
	heard=data[2]
	waiting_until=data[3]

func available(id: int) -> bool:
	return (id==0 and stage==Stage.UNHEARD) or (id==1 and stage==Stage.SIDE_B) or (id in [2,3] and stage==Stage.CHOOSE)

func broadcast(w: Survival,index: int) -> void:
	heard|=1<<index
	waiting_until=w.time+9.9
	w.speak(26+index,10.)

func operate(s: Node,p: Resident,id: int) -> void:
	var w: Survival=s.watch
	if s.mode=="client" or p.life!=Resident.Life.ALIVE or w.phase==Survival.Phase.REPORT or not available(id): return
	if w.time<waiting_until and w.air>0 and w.radio in [26,27]:
		s.notify(p.uid,"Дослушайте запись Нины")
		return
	match id:
		0:
			stage=Stage.SIDE_B
			broadcast(w,0)
		1:
			stage=Stage.CHOOSE
			broadcast(w,1)
			s.notify(0,"Сад Финча   •   Поднимитесь на галерею")
		2:
			stage=Stage.LIVE
			# The open microphone attracts one patrol, once. During preparation
			# they join the next wave. Never create an endless defence event.
			if w.phase!=Survival.Phase.EXIT: w.roster.append_array([1,0,2])
			s.notify(0,"В эфире   •   Прикройте микрофон")
			s.fx("siren",MIKE)
		3:
			if not w.site.spend(s,p,40): return
			stage=Stage.HIDDEN
			for member: Resident in s.players.values():
				member.bag.add(0)
				member.bag.add(1)
				member.hp=mini(100,member.hp+25)
			s.notify(0,"Помощь жильцов   •   Аптечка, ЕВА и лечение")
			broadcast(w,3)
	s.fx("latch",p.eye())

func update(s: Node,dt: float) -> void:
	if stage!=Stage.LIVE or s.mode=="client": return
	for p: Resident in s.players.values():
		if p.life!=Resident.Life.ALIVE or absf(p.position.y-MIKE.y)>.75 or p.position.distance_squared_to(MIKE)>20.25: continue
		if not s.ray(p.eye(),MIKE+Vector3.UP*1.48,1).is_empty(): continue
		elapsed=minf(AIR_TIME,elapsed+dt)
		if elapsed>=AIR_TIME:
			stage=Stage.REGISTERED
			for mate: Resident in s.players.values():
				mate.bag.money+=35
				s.watch.stats[mate.slot][2]+=35
			s.notify(0,"Премия порта   •   По 35 $ каждому")
			s.fx("coin",MIKE)
			broadcast(s.watch,2)
		return # Simultaneous guards do not speed the record up.
