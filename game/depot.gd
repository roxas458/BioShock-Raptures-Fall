class_name Depot
extends RefCounted
## Eight positions on the existing vendor. Each station validates its own stock.
enum Counter { SUPPLIES, FORGE, GENES }
const ARMS := ["Пистолет-пулемёт","Дробовик","Винтовка","Нарезка ствола","Компенсатор","Облегчённый затвор","Бронебойные ×18","Зажигательные ×18"]
const PARTS := [55,72,95,48,35,42,30,30]
const NOTES := [
	"Автомат и полный магазин. Клавиша {weapon3}.",
	"Пять патронов в трубке. Для ближней обороны. Клавиша {weapon4}.",
	"Полный магазин и оптика. Прицеливание — {aim}. Клавиша {weapon5}.",
	"Урон оружия в руках растёт на 18 % за ступень. Две ступени на каждый ствол.",
	"Снижает отдачу и разброс выбранного оружия на 35 %.",
	"Выбранное оружие перезаряжается на четверть быстрее.",
	"Повышенный урон по броне и роботам. Один заряд за выстрел. Смена патронов — {next_ammo}.",
	"Поджигают цель. Один заряд за выстрел. Смена патронов — {next_ammo}."]
const GENETICS := ["Испепеление","Телекинез","Зимняя стужа","Рой насекомых","Сильный разряд","Проводник","Глубокое дыхание","Запасная жизнь"]
const COST := [12,12,22,25,18,18,25,36]
const GENES_INFO := [
	"{power2}   Поджигает врагов и бочки с горючим. Разрушает лёд.",
	"{power3}   Поднимите ящик и бросьте повторным нажатием {fire}.",
	"{power4}   Лёд останавливает цель. Ключ разбивает его с тройным уроном.",
	"{power5}   Рой отвлекает группу и жалит несколько секунд. Бесполезен против машин.",
	"Увеличивает урон от электричества на 50 %. Вода проводит ток только в пределах одного разлива.",
	"Возвращает 6 ЕВЫ за поверженного противника.",
	"Каждая аптечка восстанавливает ещё 25 здоровья.",
	"Один раз возвращает вас в строй, даже если весь отряд пал."]
const PRODUCTS := [Arsenal.GOODS,ARMS,GENETICS]
const PRICES := [Arsenal.PRICE,PARTS,COST]
const DETAILS := [Arsenal.DETAILS,NOTES,GENES_INFO]
var weapons := 3
var powers := 1
var adam := 16
var perks := 0
var upgrades := [0,0,0,0,0]
var ammo_kind := 0
var reserves:=[0,0,0]
var charges: int:
	get: return reserves[ammo_kind]
	set(value): reserves[ammo_kind]=value

func cycle(step: int) -> bool:
	for i in [1,2]:
		var id:=posmod(ammo_kind+step*i,3)
		if id==0 or reserves[id]>0:
			ammo_kind=id
			return true
	return false
# Personal one-use return, retained across waves and reconnects.
var vita:=1

func returns_left() -> int:
	return vita+int(bool(perks&8))

func spend_return() -> bool:
	if vita>0: vita-=1
	elif perks&8: perks &= ~8
	else: return false
	return true

func pack() -> Array:
	return [weapons,powers,adam,perks,upgrades,ammo_kind,charges,vita,reserves.duplicate()]

func unpack(a: Array) -> void:
	weapons=a[0]
	powers=a[1]
	adam=a[2]
	perks=a[3]
	upgrades=a[4]
	# S2.3 saved a single batch. Keep both types on newer checkpoints.
	ammo_kind=clampi(a[5],0,2)
	reserves=a[8].duplicate() if a.size()>8 and a[8] is Array and a[8].size()==3 else [0,0,0]
	if ammo_kind: charges=a[6]
	vita=clampi(a[7],0,1) if a.size()>7 else 1

func has_gun(w: int) -> bool:
	return w>=0 and w<5 and weapons & (1<<w)!=0

func has_gene(g: int) -> bool:
	return g>=0 and g<5 and powers & (1<<g)!=0

func next(start: int,step: int,gene:=false) -> int:
	for i in range(1,6):
		var id := posmod(start+step*i,5)
		if has_gene(id) if gene else has_gun(id): return id
	return 0

func stock(p: Resident,page: int,id: int) -> Vector2i:
	if page==Counter.SUPPLIES: return Vector2i(p.bag.supplies[id],Arsenal.CAP[id])
	if page==Counter.GENES:
		return Vector2i(int(has_gene(id+1) if id<4 else bool(perks & (1<<(id-4)))),1)
	if id<3: return Vector2i(int(has_gun(id+2)),1)
	var parts: int = upgrades[p.weapon]
	if id==3: return Vector2i(parts&3,2)
	if id<=5: return Vector2i(int(bool(parts & (1<<(id-2)))),1)
	return Vector2i(reserves[id-5],18)

func buy(p: Resident,page: int,id: int) -> String:
	if id<0 or id>=8 or page<0 or page>=3: return ""
	if page==Counter.SUPPLIES: return p.bag.buy(id)
	if page==Counter.FORGE and id in [3,4,5] and p.weapon==0: return "Сначала возьмите огнестрельное оружие"
	if p.reload_time>0: return "Дождитесь перезарядки"
	var price: int = PRICES[page][id]
	var status := stock(p,page,id)
	if status.x>=status.y: return "Нет места"
	if page==Counter.GENES:
		if adam<price: return "Недостаточно АДАМа"
		adam -= price
		if id<4: powers |= 1<<(id+1)
		else: perks |= 1<<(id-4)
	else:
		if p.bag.money<price: return "Недостаточно денег"
		p.bag.money -= price
		if id<3:
			weapons |= 1<<(id+2)
			p.bag.ammo[id+2] = Arsenal.CLIP[id+2]
			p.switch_to(id+2)
		elif id==3: upgrades[p.weapon] += 1
		elif id<=5: upgrades[p.weapon] |= 1<<(id-2)
		else:
			ammo_kind = id-5
			charges = 18
	return "Покупка  •  %s"
