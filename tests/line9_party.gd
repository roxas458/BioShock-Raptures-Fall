extends Node
## Four separate game processes. The third guest launches only once cargo is in flight.
const Stock:=preload("res://line9/stock.gd")
const SPOTS:=[Vector3(-1.26,.05,2.81),Vector3(-.48,.05,2.07),Vector3(.48,.05,2.07),Vector3(.38,.05,3.04)]
@onready var app: Node=$RapturesFall
var role:=OS.get_cmdline_user_args()[0]
var host:=role=="host"
var answers:={}
var done:=false
var deadline:=0
var issued:=false
var assisted:=false
var collected:=false
var handed:=false
var seen:=false
var confirmed:=false
var late_requested:=false

@rpc("any_peer","call_remote","reliable")
func receipt() -> void:
	if host: answers[multiplayer.get_remote_sender_id()]=true

@rpc("authority","call_remote","reliable")
func complete() -> void:
	done=true

func find_slot(g: Session,index: int) -> Resident:
	for p: Resident in g.players.values():
		if p.slot==index: return p
	return null

func aim(p: Resident,to: Vector3) -> void:
	var direction:=p.eye().direction_to(to)
	p.aim(atan2(-direction.x,-direction.z),asin(direction.y))

func tick(g: Session) -> void:
	var me:=g.me
	if not me: return
	var link:=g.level.line9
	var frame: Transform3D=link.frames[0]
	var record:=link.record_for(g,0)
	var phase:=Stock.phase(record,g.story.alive_time)
	if host:
		for p: Resident in g.players.values():
			if p.has_meta("placed"): continue
			p.position=frame*SPOTS[p.slot]
			p.velocity=Vector3.ZERO
			p.set_meta("placed",true)
		if not late_requested and phase==Stock.Phase.IN_TRANSIT:
			late_requested=true
			print("SHIPMENT IN FLIGHT")
	if me.position.distance_to(frame*SPOTS[me.slot])>.22: return
	if not seen and phase==Stock.Phase.IN_TRANSIT:
		seen=true
		print("RECEIVED ORDER slot=",me.slot," count=",record.contents[2]," boost=",record.boost)
	if not issued and me.slot==1 and g.players.size()==3 and phase==Stock.Phase.FREE:
		aim(me,frame*Vector3(.337,1.31,.61))
		g.command("use")
		issued=true
	if g.players.size()!=4: return
	if me.slot==2 and phase==Stock.Phase.IN_TRANSIT and not assisted:
		aim(me,frame*Vector3(.337,1.31,.61))
		g.command("cast")
		assisted=true
	if phase==Stock.Phase.DELIVERED and not collected:
		aim(me,frame*Vector3(.337,1.31,.61))
		g.command("use")
		g.command("use")
		collected=true
	if phase!=Stock.Phase.RECHARGING: return
	var donor:=find_slot(g,1)
	var receiver:=find_slot(g,2)
	if me.slot==1 and not handed:
		aim(me,receiver.eye()-Vector3.UP*.3)
		var event:=InputEventKey.new()
		event.physical_keycode=KEY_K
		event.pressed=true
		g._input(event)
		handed=true
	var total:=0
	var shares:=0
	for p: Resident in g.players.values():
		total+=int(p.bag.supplies[2])
		if p.bag.supplies[2]==30: shares+=1
	var ok: bool=seen and record.boost==2 and record.sender==1 and total==108 and shares==3 and donor.bag.supplies[0]==1 and receiver.bag.supplies[0]==3
	if ok and not confirmed:
		confirmed=true
		print("CONFIRMED slot=",me.slot," stock=",total," kit=1/3, ENet RTT=",g.ping,"ms")
		if not host: receipt.rpc_id(1)
	if host and ok and answers.size()==3 and not done:
		complete.rpc()
		done=true

func _ready() -> void:
	app.immediate=true
	Prefs.capacity=4
	TranslationServer.set_locale("ru" if host else "en")
	await get_tree().process_frame
	if host:
		app.start("host","")
		app.screen.automated=true
		app.screen.story.incursions=-1
		print("READY FOR GUESTS")
	else:
		# The relay lives entirely on loopback. The release executable keeps its normal port.
		var peer:=ENetMultiplayerPeer.new()
		if peer.create_client("127.0.0.1",24559)!=OK:
			get_tree().quit(2)
			return
		app.peer=peer
		app.connecting=true
		app.connect_deadline=Time.get_ticks_msec()+30000
		multiplayer.server_relay=false
		multiplayer.multiplayer_peer=peer
	deadline=Time.get_ticks_msec()+47000
	while Time.get_ticks_msec()<deadline and not done:
		await get_tree().physics_frame
		if app.screen is Session:
			app.screen.automated=true
			tick(app.screen)
	if not done or not confirmed:
		print("FAIL ",role," orders ",issued," boost ",assisted," collected ",collected," handoff ",handed," receipts ",answers.size())
		if app.screen is Session:
			var g: Session=app.screen
			print("ORDER ",g.level.line9.record_for(g,0))
			for p: Resident in g.players.values(): print(p.slot," ",p.position," ",p.bag.supplies)
		get_tree().quit(1)
		return
	print("PASS ",role," observed in-flight shipment, remote boost, competing claims and medical handoff")
	await get_tree().create_timer(1.3 if host else .45).timeout
	app.home("")
	await get_tree().process_frame
	get_tree().quit()
