class_name Defence
extends RefCounted
## Physical installations. Their meshes and sensors are built from these same positions.
const FORGES := [Vector3(-3.3,4,36),Vector3(-29,0,-13),Vector3(32,0,-51),Vector3(-63,4,-128),Vector3(-21,0,-142)]
const GENES := [Vector3(3.3,4,36),Vector3(-21,0,-44),Vector3(26,0,-113),Vector3(-68,0,-117)]
const GATES := [Vector3(-54,0,-109),Vector3(-54,0,-145),Vector3(-54,0,-164)]
const BOARDS := [Vector3(-10,4,27),Vector3(10,4,27),Vector3(0,0,4),Vector3(-69,0,-139),Vector3(24,0,-103)]
const WIDTH := [4.8,4.8,8.6,5.8,8.4]
const FUEL := [Vector3(3,0,12),Vector3(-10,0,-13),Vector3(26,0,-36),Vector3(-34,0,-51),Vector3(24,0,-85),Vector3(-18,0,-150),Vector3(-75,0,-151)]
const TRAPS := [Vector3(0,0,14),Vector3(13,0,-9),Vector3(-24,0,-80),Vector3(-14,0,-140)]
const GENERATOR := Vector3(-12,0,31)
const FLOOD_ZONE := AABB(Vector3(-16,-.3,6),Vector3(32,.82,18))
const PANELS := [Vector3(-6,4,36),Vector3(17,0,-113),Vector3(-64,4,-133)]
const PAPERS := [Vector3(0,4,30),Vector3(-48,0,31),Vector3(37,0,28),Vector3(-44,0,-52),
	Vector3(36,0,-41),Vector3(-31,0,-146),Vector3(-66,4,-131),Vector3(-84,0,-166)]
const TITLES := ["Приказ № 18","Ключи миссис Дин","Стол у сцены","Ночная ведомость","Список добровольцев","Карта грузчиков","Последняя смена","Поправка в газету"]
const WORDS := [
	"Ночной патруль, после взрыва у Кинг-стрит связь с управлением прервана. Стойка отеля становится постом. Продержитесь до прибытия катера. После сверки жильцов списки сжечь.",
	"Мара, подержите у себя ключи. Квартирантов увели, а у них канарейка. Она поёт, когда в трубах идёт горячая вода. Соседи теперь думают, что скоро дадут.",
	"Йона, я знаю, что вы играли, пока мы уходили через кухню. Нынче за вашим столиком ужин на четверых. Хозяйке скажите, что я расплатился ещё до войны.",
	"У нас остались две чистые иглы. Одна для раненых с жетоном, другая для тех, кого они ранили. Стерилизую обе в кофейнике доктора Вена.",
	"За сдачу крови платят вперёд. Вчера в графе отказа насчитала пять отпечатков одного пальца. Спросила Льва. Он молча выдал мне направление на анализ памяти.",
	"Ход № 13 открывается с обеих сторон. Если служащий спросит, кого мы провезли ночью, скажи, что это были декорации. За декорации уже уплачено.",
	"Мы ушли в убежище. Восемь наших фамилий утром попали в некрологи, а вечером мы получили жалованье. На двери комнаты выбита семёрка. На квитанции стоит R.",
	"Отпечатайте поправку. Сэм спит этажом выше. Его сестра до сих пор оставляет вторую чашку у двери. В кассе велели молчать, иначе с неё спишут всё пособие."]
const REELS := [Vector3(-60,0,-110),Vector3(-61,0,-145),Vector3(-85,0,-157),Vector3(-73,0,-166),Vector3(-64,0,-159),Vector3(-62,0,-132)]
const Finch=preload("res://finch/manifest.gd")
var finch:=Finch.new()
const Lyre=preload("res://game/lyre.gd")
var lyre:=Lyre.new()
var doors := 0
var boards := [0,0,0,0,0]
var fuel := 0
var armed := 0
var hacked := false
var blackout := false
var flood := false
var fault := false
var papers := 0
var reels := 0
var printed := false
var alarm := false
var last_hostile := Vector3.INF
var hazards := []
var upkeep := 0.
var trace := 0.
# Bit per duty slot. A reconnect keeps the same ration.
var treated:=0

func pack() -> Array:
	return [doors,boards,fuel,armed,hacked,blackout,flood,fault,papers,reels,printed,alarm,last_hostile,hazards,trace,finch.pack(),treated,lyre.pack()]

func unpack(data: Array) -> void:
	doors=data[0]
	boards=data[1]
	fuel=data[2]
	armed=data[3]
	hacked=data[4]
	blackout=data[5]
	flood=data[6]
	fault=data[7]
	papers=data[8]
	reels=data[9]
	printed=data[10]
	alarm=data[11]
	last_hostile=data[12]
	hazards=data[13]
	trace=data[14]
	if data.size()>15: finch.unpack(data[15])
	else: finch=Finch.new()
	treated=data[16] if data.size()>16 else 0
	if data.size()>17: lyre.unpack(data[17])
	else: lyre=Lyre.new()

func locked(pos: Vector3) -> bool:
	return doors==0 and pos.x< -54. and pos.z< -103.

func available(s: Node,op: String,id: int) -> bool:
	match op:
		"finch": return finch.available(id)
		"lyre": return lyre.available(s.watch,id)
		"gate": return not doors & (1<<id)
		"trap": return not armed & (1<<id)
		"panel": return not hacked
		"generator": return blackout
		"pharmacy": return s.watch.packages==3
		"parcel": return s.watch.packages==1
		"desk": return fault or s.watch.packages==2
		"press": return not printed
		"file": return not papers & (1<<id)
		"board","wire","forge","genes","shop","case","take","tape","cache","station": return true
	return false

func spend(s: Node,p: Resident,cost: int) -> bool:
	if p.bag.money<cost:
		s.notify(p.uid,"Недостаточно денег")
		return false
	p.bag.money -= cost
	return true

func operate(s: Node,p: Resident,op: String,id: int) -> void:
	if not available(s,op,id): return
	match op:
		"gate":
			if not spend(s,p,30): return
			doors |= 1<<id
			s.notify(0,"Открыта гермодверь")
		"board":
			if boards[id]>=150:
				s.notify(p.uid,"Баррикада цела")
				return
			for unit: Node3D in s.players.values()+s.foes.values():
				var diff: Vector3 = (unit.position-BOARDS[id]).abs()
				if diff.x<WIDTH[id]*.5+.54 and diff.z<.74 and diff.y<1.84:
					s.notify(p.uid,"Освободите проход")
					return
			if not spend(s,p,12): return
			boards[id]=150
			s.notify(0,"Проход укреплён")
		"trap":
			if not spend(s,p,10): return
			armed |= 1<<id
			s.notify(0,"Разрядник взведён")
		"generator":
			blackout=false
			p.bag.money+=18
			s.notify(0,"Питание восстановлено")
		"panel":
			if blackout:
				s.notify(p.uid,"Нет питания")
				return
			if not spend(s,p,40): return
			hacked=true
			s.notify(0,"Камеры и турели защищают отряд")
		"desk":
			if fault:
				fault=false
				p.bag.money+=15
				s.notify(0,"Сеть торговли восстановлена")
			elif s.watch.packages==2:
				s.watch.packages=3
				for mate: Resident in s.players.values():
					mate.bag.add(0)
					mate.gear.adam+=10
				s.watch.speak(13)
				s.notify(0,"Аптека Святой Елены открыта")
		"pharmacy":
			if s.mode=="client" or p.life!=Resident.Life.ALIVE or s.watch.phase==Survival.Phase.REPORT: return
			var ticket:=1<<p.slot
			if treated & ticket:
				s.notify(p.uid,"Вы уже получили помощь в этой волне")
				return
			if p.hp>=100 and p.eve>=99.99:
				s.notify(p.uid,"Здоровье и ЕВА уже полны")
				return
			treated|=ticket
			p.hp=mini(100,p.hp+35)
			p.eve=minf(100.,p.eve+40.)
			s.fx("action",p.eye())
			return
		"parcel":
			s.watch.packages=2
			s.notify(0,"Доставьте лекарства на стойку отеля")
		"file":
			papers |= 1<<id
			p.bag.money+=6
			s.watch.speak(30+id,11.)
		"wire":
			reels |= 1<<id
			s.watch.speak(20+id)
		"press":
			if not (papers & 64 and papers & 128):
				s.notify(p.uid,"Проверьте архив наверху и письмо за станком")
				return
			if id!=1:
				s.notify(0,"Тревога. В следующей волне будет подкрепление." if s.watch.phase==Survival.Phase.PREP else "Неверная форма. Сработала сигнализация.")
				wake(s,p)
				return
			printed=true
			for mate: Resident in s.players.values(): mate.gear.adam += 22
			s.watch.speak(24)
			s.notify(0,"Поправка вышла   •   +22 АДАМа")
	s.fx("latch",p.eye())

func wake(s: Node,p: Resident) -> void:
	if alarm or s.watch.phase not in [Survival.Phase.PREP,Survival.Phase.FIGHT]: return
	alarm=true
	s.watch.roster.append_array([1,5,0])
	s.fx("siren",p.eye())

func explode(s: Node,index: int,uid: int) -> void:
	if fuel & (1<<index): return
	fuel |= 1<<index
	var pos: Vector3 = FUEL[index]+Vector3.UP*.85
	s.fx("blast",pos)
	for f: Splicer in s.foes.values():
		if f.hp>0 and f.position.distance_to(pos)<6. and s.ray(pos,f.position+Vector3.UP,1).is_empty():
			f.burn=3.
			f.source=uid
			f.hurt(115,uid)
	for p: Resident in s.players.values():
		if p.position.distance_to(pos)<4.5 and s.ray(pos,p.eye(),1).is_empty(): p.damage(26,s.players.size()==1)

func warn(pos: Vector3,delay: float,harm: int,radius: float) -> void:
	hazards.append([pos,delay,harm,radius])

func update(s: Node,dt: float) -> void:
	finch.update(s,dt)
	lyre.update(s)
	for i in range(hazards.size()-1,-1,-1):
		var h: Array = hazards[i]
		h[1]-=dt
		if h[1]>0.: continue
		var point: Vector3=h[0]+Vector3.UP*.35
		s.fx("blast",point)
		for p: Resident in s.players.values():
			if p.position.distance_to(point)<h[3] and s.ray(point,p.eye(),1).is_empty():
				p.damage(h[2],s.players.size()==1)
		hazards.remove_at(i)
	upkeep-=dt
	if upkeep>0.: return
	upkeep=.14
	if armed and not blackout:
		for j in TRAPS.size():
			if not armed & (1<<j): continue
			var centre: Vector3=TRAPS[j]+Vector3.UP
			for f: Splicer in s.foes.values():
				if f.hp<=0 or centre.distance_to(f.position)>3.4 or not s.ray(centre,f.position+Vector3.UP,1).is_empty(): continue
				armed &= ~(1<<j)
				s.fx("shock",centre,f.position+Vector3.UP)
				for nearby: Splicer in s.foes.values():
					if nearby.position.distance_to(centre)<4. and s.ray(centre,nearby.position+Vector3.UP,1).is_empty():
						nearby.stun=2.2
						nearby.hurt(120,s.uid)
				break
	if not alarm and not printed and s.watch.phase==Survival.Phase.FIGHT and fmod(s.watch.time,10.)>6.24:
		for p: Resident in s.players.values():
			if p.position.x< -54 and p.position.z< -140 and p.speed>2.6:
				trace+=.14
				if trace>.51: wake(s,p)
				return
	trace=0.
