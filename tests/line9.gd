extends Node

const Hand:=preload("res://line9/hand.gd")
const Stock:=preload("res://line9/stock.gd")
@onready var app: Node=$RapturesFall
var failures:=0

func expect(ok: bool,reason: String) -> void:
	if not ok:
		failures+=1
		print("FAIL ",reason)
	else: print("PASS ",reason)

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func face(p: Resident,target: Vector3) -> void:
	var direction:=p.eye().direction_to(target)
	p.aim(atan2(-direction.x,-direction.z),asin(direction.y))

func hand_checks(g: Session) -> void:
	var p:=g.me
	var other:=g.join_player(312,1)
	other.position=p.position+Vector3.FORWARD*2.
	await ticks(4)
	face(p,other.eye()-Vector3.UP*.4)
	expect(Hand.partner(g,p)==other,"Choose a living teammate in the sight")
	var shot: int=p.bag.ammo[1]
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_J
	key.pressed=true
	Hand.key(g,key)
	g.command("handoff",312*4+2)
	expect(p.bag.supplies[2]==30 and other.bag.supplies[2]==42 and p.bag.ammo[1]==shot,"Only one six-round handoff, magazine untouched")
	await ticks(26)
	g.command("handoff",319*4)
	expect(other.bag.supplies[0]==2,"No unintended recipient after target moves")
	await ticks(26)
	g.command("handoff",312*4)
	expect(other.bag.supplies[0]==3 and p.bag.supplies[0]==1,"Give a kit without consuming it")
	await ticks(26)
	g.command("handoff",312*4+1)
	expect(other.bag.supplies[1]==3 and p.bag.supplies[1]==1,"Give EVE")
	var wall:=StaticBody3D.new()
	g.add_child(wall)
	wall.position=p.position+Vector3.FORWARD
	Deco.collider(wall,Vector3.UP,Vector3(1.,2.,.25))
	await ticks(26)
	g.command("handoff",312*4)
	expect(Hand.partner(g,p)==null and other.bag.supplies[0]==3,"Cannot pass through a wall")
	wall.queue_free()
	await ticks(2)
	other.life=Resident.Life.DOWN
	other.timer=9.
	expect(Hand.partner(g,p)==null and g.focus(p).get("op")=="revive","Keep revive priority")
	g.depart(312)
	await ticks(2)

func terminal_check() -> void:
	var model:=preload("res://line9/terminal.gd").new()
	add_child(model)
	model.build()
	var record:={}
	var bag:=Arsenal.new()
	Stock.order(record,0.,bag,0,1,1,0)
	model.refresh(record,5.,false)
	expect(not model.carriage.visible and model.board.text.ends_with("07"),"In-transit pressure dial and closed tray")
	model.refresh(record,13.,false)
	expect(model.carriage.visible and model.hatch.rotation.x< -1.45,"Canister and open catch")
	Stock.collect(record,13.,bag)
	model.refresh(record,14.,false)
	expect(not model.carriage.visible and model.board.text.ends_with("44"),"Empty tray and cooldown")
	model.queue_free()

func route_checks(g: Session) -> void:
	var link:=g.level.line9
	var p:=g.me
	var map:=p.get_world_3d().navigation_map
	var start:=NavigationServer3D.map_get_closest_point(map,p.position)
	var reachable:=0
	for i in link.frames.size():
		var frame: Transform3D=link.frames[i]
		var floor:=frame*Vector3(0,0,2.14)
		var walk:=NavigationServer3D.map_get_closest_point(map,floor)
		var path:=NavigationServer3D.map_get_path(map,start,walk,true)
		var ok:=walk.distance_to(floor)<.76 and path.size()>0 and path[-1].distance_to(walk)<.58
		p.position=walk
		p.velocity=Vector3.ZERO
		for side in 2:
			face(p,frame*Vector3(-.337+.674*side,1.31,.61))
			var item:=g.focus(p)
			if item.get("line9",-1)!=i or item.get("side",-1)!=side: print("SIDE ",i," ",side," ",item)
			ok=ok and item.get("line9",-1)==i and item.get("side",-1)==side
		if not ok: print("SITE ",i," floor ",floor," walk ",walk, " path ",path.size()," last ",path[-1] if path.size() else null," sight ",g.focus(p))
		else: reachable+=1
	expect(reachable==9,"Both ports reachable at all nine stations (%d/9)"%reachable)
	var home: Transform3D=link.frames[0]
	p.position=home*Vector3(0,.01,2.14)
	p.velocity=Vector3.ZERO
	face(p,home*Vector3(-.337,1.31,.61))
	p.bag=Arsenal.new()
	p.ability=0
	p.eve=100.
	g.command("use")
	var record:=link.record_for(g,0)
	expect(Stock.phase(record,g.story.alive_time)==Stock.Phase.IN_TRANSIT,"Free aid order in transit")
	if record.is_empty(): return
	g.command("use")
	expect(p.bag.money==42 and p.bag.supplies[0]==2,"No second charge or early claim")
	var foe:=g.spawn(0,home*Vector3(1.7,.1,2.7))
	g.command("cast")
	expect(foe.stun>=2. and record.boost==0 and p.eve==78.,"Electro Bolt charges once and steam stuns a nearby attacker")
	foe.queue_free()
	g.foes.erase(foe.eid)
	const Save:=preload("res://game/record.gd")
	expect(Save.write(g,"user://post.sav"),"Save during delivery")
	var state:=Save.read("user://post.sav")
	g.level.taken={}
	if state.is_empty():
		expect(false,"Read delivery save")
		return
	Save.restore(g,state)
	record=link.record_for(g,0)
	expect(record.get("boost",-1)==0 and record.get("eta",0.)>g.story.alive_time,"ETA and cargo survive round trip")
	await ticks(70)
	g.command("use")
	expect(p.bag.supplies[0]==3 and p.bag.supplies[1]==3 and record.contents.max()==0,"Claim kit and EVE after delivery")
	var inspection:=link.intent(g,p,g.focus(p))
	g.watch.time+=46.
	g.story.alive_time=g.watch.time
	g.combat.act(p,"use",inspection)
	expect(p.bag.money==42 and record.contents.max()==0,"Late inspection never spends money")
	face(p,home*Vector3(.337,1.31,.61))
	p.weapon=3
	g.watch.site.blackout=true
	g.command("use")
	expect(p.bag.money==42 and record.contents.max()==0,"No paid order during power failure")
	g.watch.site.blackout=false
	g.watch.time+=1.
	g.story.alive_time=g.watch.time
	g.command("use")
	g.command("use")
	expect(p.bag.money==10 and record.contents[4]==8,"Pay once for selected ammo")
	p.weapon=1
	g.watch.time+=12.1
	g.story.alive_time=g.watch.time
	g.command("use")
	expect(p.bag.supplies[4]==8 and p.bag.money==10,"Weapon change cannot reroll the shipment")
	TranslationServer.set_locale("en")
	expect(g.focus(p).get("title","").begins_with("Restoring pressure"),"Localized pressure display")
	TranslationServer.set_locale("ru")

func _ready() -> void:
	terminal_check()
	app.immediate=true
	await ticks(1)
	app.start("solo","")
	var g: Session=app.screen
	g.automated=true
	await ticks(30)
	await hand_checks(g)
	await route_checks(g)
	app.home("")
	await ticks(5)
	get_tree().quit(failures)
