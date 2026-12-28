extends Node
## Four separate game processes. The third guest launches only once cargo is in flight.
const Stock:=preload("res://line9/stock.gd")
const SPOTS:=[Vector3(-1.26,.05,2.81),Vector3(-.48,.05,2.07),Vector3(.48,.05,2.07),Vector3(.38,.05,3.04)]
@onready var app: Node=$RapturesFall
var role:=OS.get_cmdline_user_args()[0]
var host:=role=="host"
var answers:={}
var endings:={}
var reports:={}
const LYRE:=Defence.Lyre
var listeners:={}
var seats:={}
var kits_before:={}
var in_club:=false
var started:=false
var served:=false
var settled:=false
var ordered:=false
var heard:=false
var sent_treatment:=false
var treated:=false
const PHARMACY:=preload("res://finch/dispensary.gd").PICKUP
var sent_order:=-1
var ended:=false
var in_garden:=false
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

@rpc("any_peer","call_remote","reliable")
func heard_ending() -> void:
	if host: endings[multiplayer.get_remote_sender_id()]=true

@rpc("any_peer","call_remote","reliable")
func saw_treatment() -> void:
	if host: reports[multiplayer.get_remote_sender_id()]=true

@rpc("any_peer","call_remote","reliable")
func heard_roll() -> void:
	if host: listeners[multiplayer.get_remote_sender_id()]=true

@rpc("any_peer","call_remote","reliable")
func outcome(choice: int) -> void:
	if host: seats[multiplayer.get_remote_sender_id()]=choice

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

func garden(g: Session) -> void:
	var me:=g.me
	var job:=g.watch.site.finch
	# Different remote clients operate the gramophone and the freight desk.
	# Wait for the authoritative movement and broadcast before pressing E.
	if me.slot in [1,2] and job.stage<=2 and job.stage!=sent_order:
		var side:=job.stage<2
		var point:=Defence.Finch.DISC if side else Defence.Finch.CARRIER
		if me.slot==(1 if side else 2) and me.position.distance_to(point)<2.6 and g.watch.time>=job.waiting_until+.18:
			aim(me,point+Vector3(0,1.24,-.25))
			if g.focus(me).get("op")!="finch": return
			g.command("use")
			g.command("use")
			sent_order=job.stage
	if job.stage!=Defence.Finch.Stage.HIDDEN or job.heard!=11 or g.watch.radio!=29: return
	if find_slot(g,2).bag.money!=42 or find_slot(g,1).bag.money!=82: return
	if not ended:
		ended=true
		print("FINCH slot=",me.slot," voices=",job.heard," paid by slot 2")
		if not host: heard_ending.rpc_id(1)
	if host and endings.size()==3:
		# Delivery itself is covered in features(). Here four clients compete
		# for the same counter. A repeated use must not drain a second ration.
		g.watch.packages=3
		for p: Resident in g.players.values():
			p.position=Vector3(PHARMACY.x+(p.slot-1.5)*.84,.05,PHARMACY.z+1.6)
			p.velocity=Vector3.ZERO
			p.hp=30

func pharmacy(g: Session) -> void:
	var p:=g.me
	if not sent_treatment and p.position.distance_to(PHARMACY)<2.9:
		aim(p,PHARMACY)
		if g.focus(p).get("op")!="pharmacy": return
		g.command("use")
		g.command("use")
		sent_treatment=true
	if g.watch.site.treated!=15: return
	for member: Resident in g.players.values():
		if member.hp!=65: return
	if not treated:
		treated=true
		# Mrs Dean's reward and the earlier handoff are already in the bags.
		for member: Resident in g.players.values():
			kits_before[member.slot]=member.bag.supplies[0]
		print("PHARMACY slot=",p.slot," four independent doses, HP 65")
		if not host: saw_treatment.rpc_id(1)
	if host and reports.size()==3:
		in_club=true
		for member: Resident in g.players.values():
			member.position=LYRE.PIANO+Vector3((member.slot-1.5)*.81,.05,-2.36)
			member.velocity=Vector3.ZERO

func club(g: Session) -> void:
	var w:=g.watch
	var scene:=w.site.lyre
	var p:=g.me
	if p.slot==1 and not started and p.position.distance_to(LYRE.PIANO)<2.9:
		aim(p,LYRE.PIANO+Vector3(0,1.31,-.66))
		if g.focus(p).get("op")!="lyre": return
		g.command("use")
		g.command("use")
		started=true
	if not heard and scene.playing(w):
		heard=true
		if not host: heard_roll.rpc_id(1)
	if host and not served and listeners.size()==3:
		served=true
		# Skip the rest of the waltz once every client has seen the start.
		w.time+=LYRE.ROLL_SECONDS+.1
		for member: Resident in g.players.values():
			if member.slot==1: member.position=LYRE.TABLE+Vector3(-1.97,.05,0)
			if member.slot==2: member.position=LYRE.BELL+Vector3(0,.05,-1.93)
			member.velocity=Vector3.ZERO
	if scene.meal==LYRE.Meal.SERVED and p.slot in [1,2] and not ordered:
		var target:=LYRE.TABLE+Vector3(-.25,1.24,0) if p.slot==1 else LYRE.BELL+Vector3(0,1.29,-.23)
		aim(p,target)
		var focus:=g.focus(p)
		if focus.get("op")!="lyre" or focus.id!=p.slot: return
		g.command("use")
		g.command("use")
		ordered=true
		print("ORDERED slot=",p.slot)
	if scene.meal<LYRE.Meal.PATROL or not heard: return
	var meal:=scene.meal==LYRE.Meal.PATROL
	if w.radio!=(16 if meal else 17): return
	for member: Resident in g.players.values():
		if member.hp!=(100 if meal else 65): return
		if member.bag.supplies[0]!=kits_before[member.slot]+int(meal): return
		if member.kitchen_aid()==meal: return
	if not settled:
		settled=true
		print("LYRE slot=",p.slot," shared outcome=",scene.meal)
		if not host: outcome.rpc_id(1,scene.meal)
	if host and seats.size()==3 and seats.values().all(func(v): return v==scene.meal):
		complete.rpc()
		done=true

func tick(g: Session) -> void:
	var me:=g.me
	if not me: return
	if in_club or (treated and (me.position.distance_to(LYRE.PIANO)<3.2 or g.watch.site.lyre.song_wave>=0)):
		in_club=true
		club(g)
		return
	if g.watch.packages==3:
		pharmacy(g)
		return
	if in_garden or (confirmed and me.position.z>44.):
		in_garden=true
		garden(g)
		return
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
		if p.bag.supplies[2]==48: shares+=1
	var ok: bool=seen and record.boost==2 and record.sender==1 and total==180 and shares==3 and donor.bag.supplies[0]==1 and receiver.bag.supplies[0]==3
	if ok and not confirmed:
		confirmed=true
		print("CONFIRMED slot=",me.slot," stock=",total," kit=1/3, ENet RTT=",g.ping,"ms")
		if not host: receipt.rpc_id(1)
	if host and ok and answers.size()==3 and not in_garden:
		in_garden=true
		for p: Resident in g.players.values():
			p.position=[Vector3(-52,.05,47),Vector3(-56,.05,48.34),Vector3(-49,4.05,62.12),Vector3(-51,4.05,63.14)][p.slot]
			p.velocity=Vector3.ZERO

func _ready() -> void:
	app.immediate=true
	Prefs.capacity=4
	Prefs.seat_id={"host":6120,"client1":6121,"client2":6122,"relief":6123}[role]
	TranslationServer.set_locale("ru" if host else "en")
	await get_tree().process_frame
	if host:
		app.start("host","")
		app.screen.automated=true
		app.screen.story.incursions=-1
		print("READY FOR GUESTS")
	else:
		# The relay lives entirely on loopback. The release executable keeps its normal port.
		app.connect_port=24559
		app.start("client","127.0.0.1")
	deadline=Time.get_ticks_msec()+72000
	while Time.get_ticks_msec()<deadline and not done:
		await get_tree().physics_frame
		if app.screen is Session:
			app.screen.automated=true
			tick(app.screen)
	if not done or not confirmed or not ended or not treated or not settled:
		print("FAIL ",role," orders ",issued," boost ",assisted," collected ",collected," handoff ",handed," receipts ",answers.size())
		if app.screen is Session:
			var g: Session=app.screen
			print("ORDER ",g.level.line9.record_for(g,0)," FINCH ",g.watch.site.finch.pack()," ",sent_order," ",endings)
			print("LYRE ",g.watch.site.lyre.pack()," ",heard," ",listeners," ",seats," radio ",g.watch.radio)
			for p: Resident in g.players.values(): print(p.slot," ",p.position," ",p.bag.supplies)
		get_tree().quit(1)
		return
	print("PASS ",role," observed in-flight shipment, remote boost, competing claims, medical handoff, shared Finch ending, pharmacy treatment and one Lyre outcome")
	await get_tree().create_timer(1.3 if host else .45).timeout
	app.home("")
	await get_tree().process_frame
	get_tree().quit()
