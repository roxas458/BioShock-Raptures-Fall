extends Node

@onready var app := $RapturesFall
var args := OS.get_cmdline_user_args()

func capture(label: String) -> void:
	for frame in 4:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := OS.get_environment("CAPTURE_DIR").path_join(label+".png")
	print("CAPTURE ",out," ",img.save_png(out))

func _ready() -> void:
	if "en" in args:
		Prefs.language = "en"
		TranslationServer.set_locale("en")
	if args.has("saves"):
		await saves()
	elif args.has("operation"):
		await operation()
	elif args.has("districts"):
		await gallery()
	elif args.has("menu"):
		await capture("menu")
		Audio.shutdown()
	elif args.has("host") or args.has("client"):
		await network()
	elif args.has("mechanics"):
		await mechanics()
	elif args.has("solo"):
		await journey()
	elif args.has("vista"):
		app.start("solo","")
		var game: Session = app.screen
		game.automated = true
		game.story.talk = 0.
		var p := game.me
		for shot: Array in [[-.65,17.4,1.21,.13,"room"],[-3.4,15.2,1.58,.18,"bay"],[-3.45,17.9,1.58,.05,"bay2"],[-.9,-10.2,-.33,.16,"north"],[13.3,7.,-1.6,.09,"east"]]:
			p.position = Vector3(shot[0],.045,shot[1])
			p.aim(shot[2],shot[3])
			await capture(shot[4])
		Audio.shutdown()
	elif args.has("capture"):
		await scenes()

func gallery() -> void:
	await capture("menu")
	app.screen.goto("video")
	await capture("video")
	app.screen.page = "main"
	app.start("solo","")
	var g: Session = app.screen
	g.story.opening = 20.
	await capture("opening")
	g.automated = true
	var p := g.me
	await capture("entry")
	await capture("entry2")
	p.position = Vector3(-2.87,.06,17.42)
	p.aim(1.37,.13)
	await capture("apartment")
	p.position = Vector3(0,.1,3.8)
	p.aim(.12,.15)
	g.story.advance(Chapter.Stage.RADIO)
	await capture("ballroom")
	g.journal = true
	await capture("dossier")
	g.journal = false
	g.story.stage = Chapter.Stage.WON
	g.continue_campaign()
	p.position = Vector3(.16,.06,15.86)
	p.aim(.05,-.13)
	await capture("courier")
	p.position = Vector3(.82,.06,9.78)
	p.aim(.12,.22)
	await capture("tunnel")
	p.position = Vector3(-2.47,.08,16.9)
	p.aim(1.38,.13)
	await capture("ocean")
	g.story.advance(Chapter.Stage.BRAKE)
	g.level.update_location(g.story)
	g.story.alive_time += 8.6
	p.position = Vector3(.26,.06,-4.42)
	p.aim(0,.15)
	await capture("station")
	g.story.stage = Chapter.Stage.WON
	g.continue_campaign()
	p.aim(0,.113)
	await capture("gardens")
	p.position = Vector3(-2.88,.08,12.79)
	p.aim(-.08,-.166)
	g.play_record(1)
	await capture("tape")
	g.story.stage = Chapter.Stage.WON
	g.continue_campaign()
	p.aim(0,.07)
	await capture("harbor")
	p.position = Vector3(1,.06,-.73)
	g.story.control(g,Chapter.Stage.CONTACT)
	g.foes.values()[0].rotation.y = PI
	await capture("keel")
	g.open_shop()
	g.menu_index = 6
	await capture("store")
	g.close_panel()
	g.story.complete(27)
	g.story.ending = 1
	await capture("outcome")
	Audio.shutdown()

func scenes() -> void:
	await capture("menu")
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	var p := g.me
	p.invulnerable = 80
	await capture("flat")
	g.story.interact(g,"door",0)
	p.position = Vector3(0,.1,3.8)
	p.aim(0,.043)
	await capture("hall")
	p.position = Vector3(0,.1,-5.7)
	p.aim(.08,-.09)
	await capture("radio")
	p.position = Vector3(13.5,.1,-1.8)
	p.aim(PI,0.)
	await capture("vendor")
	g.use(p)
	await capture("shop")
	g.close_panel()
	p.position = Vector3(-2.87,.1,16.9)
	p.aim(0,-.7)
	await capture("loot")
	Audio.shutdown()

var errors := 0

func check(ok: bool,detail: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL  ",detail)
	else: print("PASS  ",detail)

func point(p: Resident,to: Vector3) -> void:
	var direction := (to-p.eye()).normalized()
	p.aim(atan2(-direction.x,-direction.z),asin(direction.y))

func journey() -> void:
	await get_tree().process_frame
	app.screen.activate(0)
	await get_tree().process_frame
	var g: Session = app.screen
	g.automated = true
	var p := g.me
	var story := g.story
	var stage := -1
	var max_wave := 0
	var route := [Vector3(0,0,11.86),Vector3(0,0,3.57),Vector3(0,0,-6.79),Vector3(0,0,-4),Vector3(-18.56,0,-4),Vector3(18.61,0,-4)]
	var waypoint := 0
	var shots := 0
	for frame in 8700:
		await get_tree().physics_frame
		p.last_input = 0
		p.move = Vector2.ZERO
		if stage!=story.stage:
			stage = story.stage
			print("Stage ",stage," t=",snappedf(story.alive_time,.01)," at ",p.position)
		max_wave = maxi(max_wave,story.wave)
		if stage==Chapter.Stage.WON: break
		if frame%900==899:
			print("Trace ",p.position," wave ",story.wave," remaining ",story.remaining," route ",waypoint)
			for foe: Splicer in g.foes.values(): print(foe.position," ",foe.hp," ",foe.mind)
		if p.life!=Resident.Life.ALIVE: continue
		if p.hp<44: g.command("med")
		if p.weapon!=4: g.command("weapon",4)
		var best := INF
		var victim: Splicer
		for foe: Splicer in g.foes.values():
			if foe.hp<1: continue
			var at := foe.position+Vector3.UP*1.35
			if at.distance_to(p.eye())<best and g.ray(p.eye(),at,9).is_empty():
				victim = foe
				best = at.distance_to(p.eye())
		if victim and p.delay<=0 and p.reload_time<=0:
			point(p,victim.position+Vector3.UP*1.46)
			g.command("fire")
			shots += 1
			continue
		if not victim and p.bag.ammo[4]<5: g.command("reload")
		if waypoint<route.size():
			var delta: Vector3 = route[waypoint]-p.position
			delta.y = 0
			if delta.length()>.23:
				point(p,route[waypoint]+Vector3.UP*1.63)
				p.move = Vector2.UP*minf(1,delta.length())
			elif waypoint in [1,3]: waypoint += 1
			else:
				point(p,story.objective())
				g.command("use")
				if story.stage!=stage: waypoint += 1
		elif stage==Chapter.Stage.EVAC:
			point(p,story.objective())
			g.command("use")
	check(story.stage==Chapter.Stage.WON,"Continuous walk from flat to airlock, using host input and real collision")
	check(max_wave==3 and story.kills>=24,"Three waves and story encounters, kills=%d shots=%d" % [story.kills,shots])
	check(p.bag.money>42,"Kill and intermission rewards")
	app.home("")
	await get_tree().process_frame
	get_tree().quit(errors)

func member(g: Session,index: int) -> Resident:
	for player: Resident in g.players.values():
		if player.slot==index: return player
	return null

func network() -> void:
	var host := args.has("host")
	TranslationServer.set_locale("ru" if host else "en")
	await get_tree().process_frame
	app.start("host" if host else "client","127.0.0.1")
	var g: Session
	for tick in 900:
		await get_tree().physics_frame
		if app.screen is Session:
			g = app.screen
			g.automated = true
			if g.players.size()==4 and g.me: break
	check(g!=null and g.players.size()==4,"ENet roster = host + 3 clients")
	if errors>0:
		get_tree().quit(errors)
		return
	var p := g.me
	print("Slot ",p.slot," peer ",p.uid)
	# Clients drive their own input. Host imposes an injury and an enemy encounter.
	if host:
		var injured := member(g,3)
		injured.damage(120,false)
		g.spawn(0,Vector3(0,.1,12.6))
	var down_seen := false
	var fired := false
	var pickup := false
	var revived := false
	var open := false
	var seen_enemy := false
	for tick in 314:
		await get_tree().physics_frame
		if not member(g,3): break
		p.last_input = 0
		if member(g,3).life==Resident.Life.DOWN: down_seen = true
		if member(g,3).hp==52: revived = true
		if g.level.taken!=0: pickup = true
		if g.foes.size()>0: seen_enemy = true
		if g.level.opened[0]: open = true
		if p.slot==2 and tick==18: g.command("use")
		if p.slot==2 and tick==46:
			g.command("power",1)
			g.command("cast")
			g.command("weapon",3)
		if p.slot==1:
			if p.position.z>12.11 and tick>37:
				p.move = Vector2.UP
			else:
				p.move = Vector2.ZERO
				if tick>50 and not open:
					point(p,Vector3(0,1.42,10))
					g.command("use")
				elif open and not pickup:
					point(p,Vector3(2.4,.17,11.27))
					g.command("use")
		if host and tick>13 and tick<105 and p.delay<=0:
			for foe: Splicer in g.foes.values():
				if foe.hp>0:
					point(p,foe.position+Vector3.UP*1.35)
					g.command("fire")
					fired = true
					break
	check(down_seen and revived,"Injury replicated, remote E revives a player")
	check(open and g.story.stage==Chapter.Stage.GALLERY,"Client movement, door and shared plot")
	check(pickup and member(g,1).bag.supplies[1]==4 and member(g,0).bag.supplies[1]==3,"One pickup, independent inventories")
	check(member(g,2).ability==1 and member(g,2).weapon==3 and member(g,2).eve<95,"Remote weapon and plasmid energy")
	check(seen_enemy and g.story.kills>0 and g.shots>0,"Damage, kill, replicated attack effects")
	# Isolate the shelter phase after the assertion window for slower peers.
	if host:
		await ticks(55)
		member(g,2).position = Vector3(13.5,.1,-1.62)
		g.level.opened = [true,true,true]
		g.story.advance(Chapter.Stage.SHELTER)
		g.story.interact(g,"siren",-1)
		g.story.rest = .82
	var purchased := false
	var request_sent := false
	for tick in 330:
		await get_tree().physics_frame
		if p.slot==2 and p.position.x>13 and not request_sent:
			point(p,Vector3(13.5,1.42,.25))
			if not g.shop: g.command("use")
			else:
				g.command("buy",0)
				g.close_panel()
				request_sent = true
		if member(g,2) and member(g,2).bag.money==22 and member(g,2).bag.supplies[0]==4:
			purchased = true
		if g.story.wave==1 and g.foes.size()>=3 and purchased: break
	check(g.story.wave==1 and g.story.remaining>=8,"Replicated shelter wave with four-player scaling")
	check(purchased,"Host validates remote purchase and replicates inventory")
	if host:
		await ticks(55)
		g.story.stage = Chapter.Stage.WON
		g.continue_campaign()
		g.notify(0,"Собрано   •   %s","Аптечка")
	for t in 290:
		await get_tree().physics_frame
		if g.story.zone==1 and g.info_key=="Собрано   •   %s": break
	check(g.story.zone==1 and g.level.crates.size()==3 and g.foes.is_empty(),"Replicated transition into Azure Line")
	check(g.info==("Собрано   •   Аптечка" if host else "Picked up   •   First aid kit"),"Per-peer notification language")
	if host:
		await ticks(22)
		member(g,1).position = Vector3(-1.25,.04,14.4)
	for t in 300:
		await get_tree().physics_frame
		if p.slot==1 and p.position.z<15 and not g.story.assisting:
			point(p,Vector3(-1.33,1.,12.31))
			g.command("use")
		if g.story.escort>.3: break
	check(g.story.assisting and g.story.escort>.21,"Remote escort interaction and movement")
	if host:
		await ticks(32)
		g.story.complete(24)
		g.continue_campaign()
		g.story.control(g,Chapter.Stage.VALVE)
	for t in 300:
		await get_tree().physics_frame
		if g.story.zone==2 and g.foes.size()==6: break
	check(g.story.stage==Chapter.Stage.INTAKE and g.foes.size()==6,"Greenhouse transition and scaled ambush")
	if host:
		await ticks(35)
		g.story.complete(25)
		g.continue_campaign()
		g.story.control(g,Chapter.Stage.CONTACT)
		for f: Splicer in g.foes.values():
			if f.kind==Splicer.Kind.KEEL: f.hurt(9999,1)
	var shield := false
	for t in 300:
		await get_tree().physics_frame
		for f: Splicer in g.foes.values():
			if f.kind==Splicer.Kind.KEEL and f.limit==1690 and f.shield: shield = true
		if g.story.stage==Chapter.Stage.RELAY and shield: break
	check(shield and g.story.zone==3,"Keel boss shield and four-player health")
	if host:
		await ticks(35)
		g.story.control(g,Chapter.Stage.RELAY)
		for f: Splicer in g.foes.values(): f.hurt(9999,1)
		await ticks(15)
		g.story.control(g,Chapter.Stage.CHOICE+1)
	for t in 270:
		await get_tree().physics_frame
		if g.story.stage==Chapter.Stage.WON and g.story.zone==3: break
	check(g.story.result()==4 and g.story.stage==Chapter.Stage.WON,"Shared tug ending")
	if host:
		check(fired and g.sent_frames>60,"Host produced snapshots")
		for tick in 400:
			await get_tree().physics_frame
			if g.players.size()==1: break
		check(g.players.size()==1,"All disconnects removed")
		print("Remaining players ",g.players.size())
	else:
		check(g.latest>60,"Received snapshots, RTT %d ms" % g.ping)
		await get_tree().create_timer(.6).timeout
	app.home("")
	await get_tree().create_timer(.27).timeout
	get_tree().quit(errors)

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func mechanics() -> void:
	await ticks(1)
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	var p := g.me
	await ticks(35)
	p.last_input = 0
	p.buttons = Resident.InputFlag.DUCK
	await ticks(15)
	check(p.lean>.98 and p.capsule.height<1.32,"Crouch lowers collider")
	p.buttons = 0
	await ticks(20)
	g.command("jump")
	await ticks(13)
	check(p.position.y>.65,"Jump")
	await ticks(47)
	check(p.is_on_floor(),"Gravity / collision")
	var host_time := g.story.alive_time
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	g._input(esc)
	await ticks(6)
	check(g.paused and is_equal_approx(g.story.alive_time,host_time),"Pause freezes solo")
	g._input(esc)
	for w in 5:
		g.command("weapon",w)
		await ticks(48)
		var foe := g.spawn(0,Vector3(0,.1,15.07))
		foe.stun = 8
		await ticks(7)
		point(p,foe.position+Vector3.UP*1.25)
		var before: int = p.bag.ammo[w]
		g.command("fire")
		var wounds := foe.hp
		g.command("fire")
		check(wounds<Splicer.HEALTH[0] and foe.hp==wounds and p.bag.ammo[w]==before-(1 if w else 0),"Weapon %d damage, ammo and cooldown" % w)
		foe.hurt(999,1)
		if w:
			var reserve: int = p.bag.supplies[w+1]
			g.command("reload")
			await ticks(115)
			check(p.bag.ammo[w]==before and p.bag.supplies[w+1]==reserve-1,"Reload conserves rounds")
	await ticks(42)
	var f := g.spawn(1,Vector3(0,.2,13.7))
	await ticks(3)
	point(p,f.position+Vector3.UP*1.12)
	g.command("cast")
	check(f.stun>1 and p.eve<90,"Electro Bolt stun and EVE cost")
	await ticks(48)
	g.command("power",1)
	g.command("cast")
	check(f.burn>2,"Incinerate applied")
	await ticks(90)
	check(f.hp<=0,"Damage over time")
	var box := g.level.crates[0]
	var last := box.position
	point(p,last)
	g.command("power",2)
	g.command("cast")
	await ticks(18)
	check(p.holding==0 and box.position.distance_to(last)>.35,"Telekinesis lifts a rigid body")
	point(p,Vector3(0,1.8,11))
	await ticks(40)
	g.command("cast")
	await ticks(4)
	check(p.holding<0 and box.gravity_scale==1 and box.linear_velocity.length()>2,"Telekinesis throw")
	g.command("inject")
	check(p.bag.supplies[1]==2 and p.eve>90,"EVE injection")
	p.damage(73,true)
	g.command("med")
	check(p.hp==87 and p.bag.supplies[0]==2,"First aid kit")
	var coins := p.bag.money
	g.command("buy",0)
	check(p.bag.money==coins,"Out-of-range purchase rejected")
	p.position = Vector3(13.5,.1,-1.62)
	point(p,Vector3(13.5,1.42,.25))
	await ticks(5)
	g.command("use")
	g.command("buy",0)
	check(g.shop and p.bag.money==coins-20 and p.bag.supplies[0]==3,"Vendor interaction and transaction")
	g.close_panel()
	p.damage(120,true)
	check(p.life==Resident.Life.DEAD,"Death")
	await ticks(254)
	check(p.life==Resident.Life.ALIVE and p.position.distance_to(FloorPlan.START)<.2,"Checkpoint respawn")
	for type_id in 4:
		p.position = FloorPlan.START
		p.hp = 100
		p.invulnerable = 0
		var attacker := g.spawn(type_id,Vector3(0,.1,12.76))
		var initial := attacker.position
		await ticks(164)
		check(p.hp<100 and attacker.focused,"Enemy type %d detects and attacks" % type_id)
		if type_id==0 or type_id==2:
			check(attacker.position.distance_to(initial)>1.5,"Melee enemy navigates to target")
		attacker.hurt(999,1)
	var bulk := PackedByteArray()
	var r := RandomNumberGenerator.new()
	r.seed = 987
	for i in 4096: bulk.append(r.randi_range(0,255))
	var stream := Replication.new()
	var parts := Replication.encode([bulk])
	var result := []
	for i in range(parts.size()-1,-1,-1):
		result = stream.accept(2,i,parts.size(),parts[i])
	check(parts.size()>1 and result==[bulk] and stream.accept(1,0,1,parts[0]).is_empty(),"Reordered and stale packet handling")
	app.home("")
	await ticks(3)
	get_tree().quit(errors)

func operation() -> void:
	await ticks(1)
	var S = Chapter.Stage
	app.start("solo","")
	var g: Session = app.screen
	await ticks(7)
	check(g.story.opening>0 and not g.me.view.visible,"Opening scene runs in first person")
	var skip := InputEventKey.new()
	skip.keycode = KEY_SPACE
	skip.pressed = true
	g._input(skip)
	await ticks(3)
	check(g.story.opening==0 and g.me.view.visible and g.story.stage==S.FLAT,"Skip hands control back")
	g.automated = true
	var p := g.me
	var case_idx := g.level.things.find_custom(func(t: Dictionary)->bool: return t.op=="case")
	p.position = Vector3(-3.77,.04,17.33)
	await ticks(4)
	point(p,g.level.things[case_idx].p)
	var before := p.bag.money
	g.command("use")
	g.command("use")
	await ticks(32)
	check(p.bag.money==before+28 and not g.available(case_idx) and g.level.things[case_idx].hinge.rotation.x < -1.5,"One-time search and animated lid")
	TranslationServer.set_locale("en")
	g.notify(g.uid,"Собрано   •   %s","Аптечка")
	check(g.info=="Picked up   •   First aid kit","Localized template and argument")
	TranslationServer.set_locale("ru")
	check(g.info=="Собрано   •   Аптечка","Language can change while a message is visible")
	for tag: Label3D in g.level.find_children("*","Label3D",true,false):
		if "ГАЛЕРЕЯ" in tag.text: check(false,"English engraving")
	var room := g.level
	p.bag.money = 200
	p.bag.buy(6)
	p.bag.buy(7)
	p.damage(40,true)
	check(p.bag.supplies[6]==1 and p.bag.money==50 and p.hp==70,"Vendor vest and capacitor")
	p.eve = 30.
	await ticks(60)
	check(p.eve>=35.,"Capacitor regeneration")
	g.story.stage = S.WON
	g.continue_campaign()
	check(room!=g.level and g.story.zone==1 and p.bag.supplies[6]==1,"Carry upgrades and replace district")
	await ticks(4)
	# Each row is an XZ waypoint followed by the expected interactive control.
	var paths := [
		[[0,14.18,-2],[0,6,S.WAYBILL],[0,-7],[-12.25,-7,S.BRAKE],[12.25,-7,S.SIGNAL],[0,-7],[0,-8.43,S.DEPART]],
		[[0,7.8],[-8.3,7.8],[-8.23,6,S.VALVE],[-8.23,7.8],[0,7.8],[0,-.8],[8.46,-.8],[8.46,-3,S.INTAKE],[8.46,-.8],[0,-.8],[0,-8.2,S.RECORD],[0,-8.2,S.DOCK]],
		[[0,9.,S.CONTACT],[-2,8.5],[-2,5],[-2,-1],[-12.35,-1,S.RELAY],[-10.4,-5.2],[-7.,-5.2],[-6.5,-7.41,S.CHOICE]]]
	for route: Array in paths:
		var zone := g.story.zone
		var point_id := 0
		var checkpoint := 0
		var previous_stage := -1
		var best_distance := INF
		var guard_seen := false
		for t in 10800:
			await get_tree().physics_frame
			p.last_input = 0.
			p.move = Vector2.ZERO
			if g.story.stage!=previous_stage:
				previous_stage = g.story.stage
				print("District ",zone," stage ",previous_stage," time ",snappedf(g.story.alive_time,.1)," at ",p.position)
			if g.story.stage==S.WON: break
			if p.life!=Resident.Life.ALIVE: continue
			if p.hp<51: g.command("med")
			if p.weapon!=4: g.command("weapon",4)
			var victim: Splicer
			best_distance = INF
			for f: Splicer in g.foes.values():
				if f.hp<=0: continue
				if f.shield:
					guard_seen = true
					continue
				var distance := p.position.distance_to(f.position)
				if distance<best_distance and g.ray(p.eye(),f.position+Vector3.UP*1.52,9).is_empty():
					best_distance = distance
					victim = f
			if victim:
				point(p,victim.position+Vector3.UP*(2.1 if victim.kind==Splicer.Kind.KEEL else 1.49))
				if p.delay<=0 and p.reload_time<=0: g.command("fire")
				if p.bag.ammo[4]==0: g.command("reload")
				continue
			if p.bag.ammo[4]<5: g.command("reload")
			if point_id>=route.size(): continue
			var step: Array = route[point_id]
			if step.size()==3 and step[2]!=-2 and step[2]!=g.story.stage: continue
			var dest := Vector3(step[0],0,step[1])
			var delta := dest-p.position
			delta.y = 0.
			if delta.length()>.24:
				point(p,dest+Vector3.UP*1.62)
				p.move = Vector2.UP*minf(delta.length(),1.)
			elif step.size()==2: point_id += 1
			elif step[2]==-2:
				point(p,Vector3(-1.33,1.,12.31))
				g.command("use")
				if g.story.assisting: point_id += 1
			else:
				point(p,Chapter.TARGETS[step[2]])
				var current := g.story.stage
				if step[2]==S.DEPART and not g.story.rescued: continue
				g.command("use")
				if current!=g.story.stage: point_id += 1
			if checkpoint!=point_id:
				checkpoint = point_id
				print("Reached waypoint ",point_id)
			if t%900==899: print("Trace ",p.position," target ",step," facing ",g.focus(p).get("op","")," hp ",p.hp," escort ",g.story.escort)
		check(g.story.stage==S.WON,"Continuous district %d with real traversal, interactions and combat" % (zone+1))
		check(g.story.rescued,"Side mission completed and carried across maps")
		if g.story.stage!=S.WON:
			print("Stuck ",point_id," ",p.position," ",g.story.stage," ",p.hp," ",g.story.escort," ",p.bag.ammo," ",p.bag.supplies)
			break
		if zone==3:
			check(guard_seen and g.story.ending==0 and g.story.result_line==26,"Shield phase and order ending")
			g.story.advance(S.CHOICE)
			p.position = Vector3(6.5,.04,-7.48)
			await ticks(4)
			point(p,Chapter.TARGETS[S.CHOICE+1])
			g.command("use")
			check(g.story.stage==S.WON and g.story.ending==1 and g.story.result_line==27,"Alternate lever and rescue ending")
		else:
			g.continue_campaign()
			await ticks(5)
	app.home("")
	await ticks(4)
	get_tree().quit(errors)

func saves() -> void:
	await ticks(2)
	Prefs.start_zone = 3
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	await ticks(4)
	g.story.control(g,Chapter.Stage.CONTACT)
	for f: Splicer in g.foes.values():
		if f.kind==Splicer.Kind.KEEL: f.hurt(1000,1)
	await ticks(3)
	g.story.rescued = true
	g.me.bag.money = 178
	g.me.bag.buy(6)
	g.level.taken = 23
	var path := "user://patrol-test-02.sav"
	check(g.RECORD.write(g,path) and g.RECORD.write(g,path),"Solo save and overwrite")
	var data := g.RECORD.read(path)
	check(not data.is_empty(),"Read and validate snapshot")
	app.home("")
	await ticks(3)
	app.enter("solo",data)
	g = app.screen
	g.automated = true
	await ticks(4)
	var guarded := false
	for f: Splicer in g.foes.values():
		if f.shield: guarded = true
	check(g.story.stage==Chapter.Stage.RELAY and guarded and g.story.rescued,"Restore shield, mission and escort flag")
	check(g.me.bag.supplies[6]==1 and g.me.bag.money==93 and g.level.taken==23,"Restore upgrades, currency and claimed loot")
	app.home("")
	await ticks(3)
	get_tree().quit(errors)
