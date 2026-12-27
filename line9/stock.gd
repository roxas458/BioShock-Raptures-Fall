extends RefCounted
## Pure inventory and shipment rules. No globals, scene nodes or transport.
## A goods index is the reserve pocket in Arsenal, never a magazine.
const BAG := preload("res://game/arsenal.gd")
const FIRST_AID := 0
const AMMO := 1
const TRAVEL := 12.0
const REST := 45.0
const FEE := 32
const CHARGE := 22.0
const HAND := [1,1,6,15,4,4]
const EMPTY := -1
enum Phase { FREE, IN_TRANSIT, DELIVERED, RECHARGING, FOR_SALE }

static func move_stock(src: Array,dst: Array,good: int,limit: int) -> int:
	if good<0 or good>=HAND.size() or good>=src.size() or good>=dst.size(): return 0
	var count := mini(limit,mini(src[good],BAG.CAP[good]-dst[good]))
	if count<=0: return 0
	src[good]-=count
	dst[good]+=count
	return count

static func hand_over(giver: Arsenal,recipient: Arsenal,good: int) -> int:
	if giver==recipient or good<0 or good>=HAND.size(): return 0
	return move_stock(giver.supplies,recipient.supplies,good,HAND[good])

static func phase(record: Dictionary,now: float) -> Phase:
	if record.is_empty(): return Phase.FREE
	if now<record.eta: return Phase.IN_TRANSIT
	if record.contents.max()>0: return Phase.DELIVERED
	return Phase.RECHARGING if now<record.next else Phase.FOR_SALE

static func order(record: Dictionary,now: float,bag: Arsenal,side: int,weapon: int,crew: int,slot: int) -> bool:
	var status:=phase(record,now)
	if status not in [Phase.FREE,Phase.FOR_SALE] or side not in [FIRST_AID,AMMO]: return false
	if side==AMMO and weapon not in [1,2,3,4]: return false
	var fee:=FEE if status==Phase.FOR_SALE else 0
	if bag.money<fee: return false
	var units:=clampi(crew,1,4) if fee==0 else 1
	var goods:=[0,0,0,0,0,0]
	if side==FIRST_AID:
		goods[0]=units
		goods[1]=units
	else:
		goods[weapon+1]=BAG.AMOUNT[weapon+1]*units
	bag.money-=fee
	record.merge({"contents":goods,"side":side,"weapon":weapon,"sender":slot,
		"eta":now+TRAVEL,"next":0.0,"boost":EMPTY,"closed":0.0},true)
	return true

static func accelerate(record: Dictionary,now: float,slot: int) -> bool:
	if phase(record,now)!=Phase.IN_TRANSIT or record.boost!=EMPTY or record.eta-now<=1.0: return false
	record.eta=now+1.0
	record.boost=slot
	return true

static func collect(record: Dictionary,now: float,bag: Arsenal) -> int:
	if phase(record,now)!=Phase.DELIVERED: return 0
	var moved:=0
	var cargo: Array=record.contents
	for i in HAND.size():
		moved+=move_stock(cargo,bag.supplies,i,BAG.AMOUNT[i])
	if moved>0 and cargo.max()==0:
		record.next=now+REST
		record.closed=now
	return moved
