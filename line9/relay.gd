extends RefCounted
## Position of each cabinet and rotation of its local +Z front. Independent of story stages.
const Terminal:=preload("res://line9/terminal.gd")
const Stock:=preload("res://line9/stock.gd")
const KEY:="line9:v1"
const SITES:=[
	[Vector3(-6.14,4,28.2),0.], # Orpheus, reception balcony
	[Vector3(-39.38,0,15.9),PI*.5], # Mason
	[Vector3(36.4,0,28.4),PI], # Lyre
	[Vector3(-8.1,0,3.4),PI], # King Street
	[Vector3(-31.5,0,-59.4),0.], # St Helen
	[Vector3(32.4,0,-59.4),0.], # Research
	[Vector3(-33,0,-103.6),PI], # Pumps
	[Vector3(35,0,-103.6),PI], # Mutual
	[Vector3(-5,0,-139.6),PI], # Quay
]
const FACE:=.61
var devices: Array[Node3D]=[]
var frames: Array[Transform3D]=[]

func install(level: Node3D) -> void:
	for site: Array in SITES:
		var frame:=Transform3D(Basis(Vector3.UP,site[1]),site[0])
		frames.append(frame)
		# Be part of the static shell before baking, including headless hosts.
		var block:=Deco.collider(level.shell,frame*Vector3(0,1.18,.108),Vector3(1.61,2.36,.74))
		block.rotation.y=site[1]
		if level.sim: continue
		var device:=Terminal.new()
		level.add_child(device)
		device.transform=frame
		device.build()
		devices.append(device)

func render(level: Node3D,observer: Vector3,now: float) -> void:
	var all: Dictionary=level.taken.get(KEY,{})
	for i in devices.size():
		var n:=devices[i]
		var distance:=observer.distance_squared_to(n.position)
		if n.visible!=(distance<1600.): n.visible=distance<1600.
		if n.visible: n.refresh(all.get(i,{}),now,distance<400.)

func record_for(s: Node,index: int) -> Dictionary:
	return s.level.taken.get(KEY,{}).get(index,{})

func offline(s: Node) -> bool:
	return s.watch!=null and (s.watch.site.blackout or s.watch.site.fault)

func focus(s: Node,p: Resident) -> Dictionary:
	var origin:=p.eye()
	var facing:=p.direction()
	for i in frames.size():
		var frame:=frames[i]
		if origin.distance_squared_to(frame.origin)>22.: continue
		var local:=frame.inverse()*origin
		var ray_dir:=frame.basis.transposed()*facing
		if local.z<FACE or ray_dir.z>-.2: continue
		var t:=(FACE-local.z)/ray_dir.z
		if t>3.1: continue
		var hit:=local+ray_dir*t
		if absf(hit.x)>.81 or hit.y<.27 or hit.y>2.65: continue
		var spot:=frame*hit
		if not s.ray(origin,spot,1|4|8).is_empty(): continue
		var side:=Stock.AMMO if hit.x>=0. else Stock.FIRST_AID
		var record:=record_for(s,i)
		var result:=prompt(record,s.story.alive_time,p.weapon,side)
		if offline(s) and Stock.phase(record,s.story.alive_time)==Stock.Phase.FOR_SALE:
			result={"op":"neighbour","title":tr("Сеть торговли недоступна")}
		result.merge({"line9":i,"side":side,"p":spot,"id":-1})
		return result
	return {}

func prompt(record: Dictionary,now: float,weapon: int,side: int) -> Dictionary:
	var status:=Stock.phase(record,now)
	match status:
		Stock.Phase.IN_TRANSIT:
			return {"op":"neighbour","title":tr("Капсула в пути   •   %d с")%ceili(record.eta-now)}
		Stock.Phase.RECHARGING:
			return {"op":"neighbour","title":tr("Набор давления   •   %d с")%ceili(record.next-now)}
		Stock.Phase.DELIVERED:
			var cargo: Array=record.contents
			var title:=tr("Аптечки ×%d   •   ЕВА ×%d")%[cargo[0],cargo[1]]
			if record.side==Stock.AMMO:
				title=tr(Arsenal.AMMO[record.weapon])+" ×"+str(cargo[record.weapon+1])
			return {"op":"take","title":title}
	var offer:=tr("Аптечка и ЕВА")
	if side==Stock.AMMO:
		if weapon==0: return {"op":"neighbour","title":tr("Сначала выберите оружие")}
		offer=tr(Arsenal.AMMO[weapon])
	var free:=status==Stock.Phase.FREE
	return {"op":"take" if free else "shop","title":offer+("   •   "+tr("За счёт участка") if free else "   •   $%d"%Stock.FEE)}

# A delayed inspection must not become a purchase after the dial changes.
# Include the displayed tariff, terminal and requested goods in the use command.
func intent(s: Node,p: Resident,item: Dictionary) -> int:
	var status:=Stock.phase(record_for(s,item.line9),s.story.alive_time)
	var product:=0
	if status in [Stock.Phase.FREE,Stock.Phase.FOR_SALE] and item.side==Stock.AMMO:
		product=p.weapon+1
	return (int(item.line9)+1)*100+int(status)*10+product

func use(s: Node,p: Resident,item: Dictionary,order: int) -> void:
	if s.mode=="client" or p.life!=Resident.Life.ALIVE or s.story.ballot>=0: return
	if order!=intent(s,p,item):
		s.notify(p.uid,"Состояние аппарата изменилось")
		return
	var index: int=item.line9
	var record:=record_for(s,index)
	var now: float=s.story.alive_time
	var status:=Stock.phase(record,now)
	if status==Stock.Phase.FOR_SALE and offline(s):
		s.notify(p.uid,"Сеть торговли недоступна")
		return
	if now<float(p.get_meta("next_airpost",0.0)): return
	p.set_meta("next_airpost",now+.42)
	match status:
		Stock.Phase.IN_TRANSIT:
			s.notify(p.uid,"Ускорение   •   Электрошок по щитку")
		Stock.Phase.RECHARGING:
			s.notify(p.uid,"Ждите восстановления давления")
		Stock.Phase.DELIVERED:
			if Stock.collect(record,now,p.bag)==0:
				s.notify(p.uid,"Нет места")
				return
			s.fx("latch",item.p)
			s.notify(p.uid,"Припасы получены")
		_:
			if item.side==Stock.AMMO and p.weapon==0:
				s.notify(p.uid,"Сначала выберите оружие")
				return
			if not Stock.order(record,now,p.bag,item.side,p.weapon,s.players.size(),p.slot):
				s.notify(p.uid,"Недостаточно денег")
				return
			if not s.level.taken.has(KEY): s.level.taken[KEY]={}
			s.level.taken[KEY][index]=record
			s.fx("pressure",item.p)
			s.notify(p.uid,"Подача через 12 с   •   Ускорить электрошоком")

# Called from the existing paid Electro Bolt cast. No second EVE debit.
func surge(s: Node,p: Resident,item: Dictionary) -> bool:
	if s.mode=="client" or not item.has("line9"): return false
	var record:=record_for(s,item.line9)
	if not Stock.accelerate(record,s.story.alive_time,p.slot): return false
	var outlet: Vector3=frames[item.line9]*Vector3(0,1.35,.76)
	s.fx("steam",outlet)
	for f: Splicer in s.foes.values():
		if f.hp<=0 or f.kind in [4,8]: continue
		var centre:=f.position+Vector3.UP*1.1
		var distance:=outlet.distance_to(centre)
		if distance>15. or not s.ray(outlet,centre,1).is_empty(): continue
		f.alert(outlet)
		if distance<5.4:
			f.stun=maxf(f.stun,2.25)
			f.shove+=outlet.direction_to(centre)*5.
	s.notify(p.uid,"Сброс пара   •   Заберите капсулу")
	return true
