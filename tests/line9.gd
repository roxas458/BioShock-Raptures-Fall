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
	expect(p.bag.supplies[2]==12 and other.bag.supplies[2]==24 and p.bag.ammo[1]==shot,"Only one six-round handoff, magazine untouched")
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

func _ready() -> void:
	terminal_check()
	app.immediate=true
	await ticks(1)
	app.start("solo","")
	var g: Session=app.screen
	g.automated=true
	await ticks(30)
	await hand_checks(g)
	app.home("")
	await ticks(5)
	get_tree().quit(failures)
