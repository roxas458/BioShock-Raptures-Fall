extends SceneTree
const Stock:=preload("res://line9/stock.gd")
const Bag:=preload("res://game/arsenal.gd")
var failures:=0
func expect(ok: bool,reason: String) -> void:
	if not ok:
		print("FAIL ",reason)
		failures+=1

func _init() -> void:
	for good in 6:
		for available in [0,1,3,9,24,76]:
			for space in [0,1,4,12,25]:
				var src:=Bag.new()
				var dst:=Bag.new()
				src.supplies[good]=mini(available,Bag.CAP[good])
				dst.supplies[good]=maxi(0,Bag.CAP[good]-space)
				var total: int=src.supplies[good]+dst.supplies[good]
				var count:=Stock.hand_over(src,dst,good)
				expect(count==mini(Stock.HAND[good],mini(available,space)),"count at boundary")
				expect(src.supplies[good]>=0 and dst.supplies[good]<=Bag.CAP[good],"range")
				expect(src.supplies[good]+dst.supplies[good]==total,"no duplication")
	var a:=Bag.new()
	var b:=Bag.new()
	expect(Stock.hand_over(a,a,0)==0 and Stock.hand_over(a,b,6)==0,"no self trade or armour")
	for crew in 4:
		for gun in range(1,5):
			var record:={}
			a.supplies[gun+1]=0
			expect(Stock.order(record,2.,a,Stock.AMMO,gun,crew+1,0),"free order")
			expect(not Stock.order(record,2.,b,0,gun,4,1),"simultaneous order")
			expect(Stock.collect(record,3.,a)==0,"locked tube")
			expect(Stock.accelerate(record,5.,1) and not Stock.accelerate(record,5.,0),"one surge")
			for i in crew+1:
				expect(Stock.collect(record,6.,a)==Bag.AMOUNT[gun+1],"matching parcel")
			expect(Stock.collect(record,6.,a)==0,"no extra parcel")
			expect(not Stock.order(record,50.,a,0,1,4,0),"recharge")
			b.money=Stock.FEE-1
			expect(not Stock.order(record,51.,b,0,1,4,0) and b.money==Stock.FEE-1,"reject purchase")
			b.money=Stock.FEE
			expect(Stock.order(record,51.,b,0,1,4,0) and b.money==0,"charge once")
			expect(not Stock.order(record,51.,a,1,1,4,0),"no double billing")
			a.supplies[0]=9
			a.supplies[1]=8
			expect(Stock.collect(record,63.,a)==1 and record.contents[0]==1,"leave excess in tray")
			expect(Stock.collect(record,63.,a)==0 and Stock.collect(record,63.,b)==1,"share excess")
			b.supplies[0]=0
	if failures==0: print("PASS Line 9 inventory limits, conservation, simultaneous use, partial delivery, four weapons, 1-4 officers")
	quit(failures)
