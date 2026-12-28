extends Node

@onready var app := $RapturesFall
var args := OS.get_cmdline_user_args()

func capture(label: String) -> void:
	for frame in (1 if "press" in args and app.screen is Session and label!="vendor" else 2):
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := OS.get_environment("CAPTURE_DIR").path_join(label+".png")
	print("CAPTURE ",out," ",img.save_png(out))

var errors := 0

func check(ok: bool,detail: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL  ",detail)
	else: print("PASS  ",detail)

func point(p: Resident,to: Vector3) -> void:
	var direction := (to-p.eye()).normalized()
	p.aim(atan2(-direction.x,-direction.z),asin(direction.y))

func member(g: Session,index: int) -> Resident:
	for player: Resident in g.players.values():
		if player.slot==index: return player
	return null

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
	check(p.position.y>4.65,"Jump")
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
	check(p.bag.ammo[4]==0 and p.bag.supplies[5]==0,"Empty rifle at start")
	g.story.issue(p,Chapter.Stage.WARD)
	check(p.bag.ammo[4]==8 and p.bag.supplies[5]==0,"Rifle ammunition issued and loaded")
	p.bag.supplies = [3,3,36,90,20,24,0,0]
	p.bag.ammo = [0,6,30,5,8]
	for w in 5:
		g.command("weapon",w)
		await ticks(48)
		var foe := g.spawn(0,Vector3(0,4.1,35.24))
		foe.stun = 8
		await ticks(3)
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
	var f := g.spawn(1,Vector3(0,4.2,33.7))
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
	point(p,Vector3(0,5.8,31))
	await ticks(40)
	g.command("cast")
	await ticks(4)
	check(p.holding<0 and box.gravity_scale==1 and box.linear_velocity.length()>2,"Telekinesis throw")
	g.command("inject")
	check(p.bag.supplies[1]==2 and p.eve>90,"EVE injection")
	p.damage(73,true)
	g.command("signal")
	var first_signal: Array = g.signals[p.slot]
	g.command("signal")
	check(g.signals[p.slot]==first_signal and first_signal[0].distance_to(p.eye())<=38.01,"Squad signal range and cooldown")
	g.command("med")
	check(p.hp==87 and p.bag.supplies[0]==2,"First aid kit")
	var coins := p.bag.money
	g.command("buy",0)
	check(p.bag.money==coins,"Out-of-range purchase rejected")
	p.position = Vector3(-18,.1,40.22)
	point(p,Vector3(-18,1.42,41.23))
	await ticks(5)
	g.command("use")
	g.hud.panel_input(click_at(395,160))
	check(g.shop and p.bag.money==coins-20 and p.bag.supplies[0]==3,"Vendor interaction and transaction")
	g.hud.panel_input(click_at(841,780))
	check(not g.shop,"Close machine with pointer")
	p.damage(120,true)
	check(p.life==Resident.Life.DEAD,"Death")
	await ticks(254)
	check(p.life==Resident.Life.ALIVE and p.position.distance_to(FloorPlan.START)<.2,"Checkpoint respawn")
	g.command("power",0)
	await ticks(14)
	check(p.view.focus_power and p.view.left.visible and not p.view.right.visible,"Raised left hand")
	g.command("weapon",1)
	await ticks(14)
	check(not p.view.focus_power and p.view.right.visible and not p.view.left.visible,"Grip after weapon switch")
	for pos: Vector3 in Meridian.STATIONS:
		p.position = pos+Vector3(0,.1,2.74)
		point(p,pos+Vector3(0,1.46,1.))
		await ticks(2)
		g.command("use")
		check(g.story.checkpoint.distance_to(p.position)<.2,"Resuscitator sets checkpoint")
		p.invulnerable = 0.
		p.damage(150,true)
		await ticks(251)
		check(p.life==Resident.Life.ALIVE and p.position.distance_to(pos+Vector3.BACK*2.74)<.24,"Station respawn")
	g.story.checkpoint = FloorPlan.START
	for type_id in 4:
		p.position = FloorPlan.START
		p.hp = 100
		p.invulnerable = 0
		var attacker := g.spawn(type_id,Vector3(0,4.1,32.8))
		var initial := attacker.position
		await ticks(164)
		check(p.hp<100 and attacker.focused,"Enemy type %d detects and attacks" % type_id)
		if type_id==0 or type_id==2:
			check(attacker.position.distance_to(initial)>1.5,"Melee enemy navigates to target")
		attacker.hurt(999,1)
	var lookout := g.spawn(1,Vector3(0,4.1,29.3))
	lookout.rotation.y = 0.
	p.lean = 1.
	p.buttons = Resident.InputFlag.DUCK
	lookout.think(.01,g)
	check(not lookout.focused,"Crouched patrol can sneak past a turned back")
	lookout.alert(p.position)
	check(lookout.focused and lookout.memory==p.position,"Gunshot overcomes stealth")
	lookout.hurt(999,1)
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


func _ready() -> void:
	app.immediate = true
	app.archive = not "survival" in args
	await ticks(1)
	if "en" in args:
		Prefs.language = "en"
		Prefs.subs = "en"
		TranslationServer.set_locale("en")
	if "consequences" in args:
		await consequences()
	elif "investigation" in args:
		await investigation()
	elif "persistence" in args:
		await persistence()
	elif "host" in args or "client" in args:
		await network()
	elif "mechanics" in args:
		await mechanics()
	elif "solo" in args:
		await journey()
	elif "gallery" in args:
		await gallery()
	else:
		await trial()

func gallery() -> void:
	var plates := "plates" in args
	var press := "press" in args
	if not plates:
		await capture("menu")
		app.screen.goto("settings")
		await capture("settings")
		app.screen.goto("language")
		await capture("language")
		app.screen.goto("video")
		await capture("video")
		app.screen.goto("load")
		await capture("load")
		var t := preload("res://ui/transit.gd").open(app,0,"solo")
		await capture("transit")
		t.queue_free()
		t = preload("res://ui/transit.gd").open(app,4,"save")
		await capture("save")
		t.queue_free()
		if "menu" in args:
			await ticks(3)
			Audio.shutdown()
			return
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	await ticks(3)
	var p := g.me
	var selects := "short" in args
	g.story.opening = 3.2
	if not plates: await capture("opening")
	g.story.opening = 0.
	var at_step := {"post":6,"rex":11,"baths":21,"bell":29,"foyer":1,"stairs":2,"bay":2,"market":14,"lyre":8,"hospital":16,"lab":17,"tunnel":21,"ocean":31,"factory":35,"vault":36,"flood":44,"radio":53}
	for view: Array in [[-68,0,20,0.,.04,"post"],[68,0,15,0.,.12,"rex"],[-42,0,-79,0.,.03,"baths"],[42,0,-66,0.,.04,"bell"],[0,4,36,0,-.077,"shift"],[0,4,32.1,0.,-.09,"dora"],[0,4,27.1,0.,-.14,"foyer"],
		[4,0,10,PI+.44,.18,"stairs"],[-50,0,30,1.42,.13,"bay"],[-34,0,-7,-2.,0.,"market"],
		[39,0,10,3.14,.08,"lyre"],[-31,0,-34,.59,.08,"hospital"],[31,0,-39,-2.62,.06,"lab"],
		[-24,0,-66,0,.15,"tunnel"],[2,0,-81,-.65,.17,"ocean"],[-29,0,-112,.55,.09,"factory"],
		[29,0,-109,.12,.19,"vault"],[-19,0,-143,.4,.06,"flood"],[30,0,-160,-.6,.02,"radio"]]:
		if "postonly" in args and view[5]!="post": continue
		if "new" in args and view[5] not in ["post","rex","baths","bell"]: continue
		if press and view[5] not in ["post","rex","baths","bell","shift","dora","foyer","market","lyre","tunnel","flood"]: continue
		if selects and view[5] not in ["shift","dora","tunnel","foes","stairs"]: continue
		p.position = Vector3(view[0],view[1]+.05,view[2])
		p.aim(view[3],view[4])
		g.story.incursions = -1
		g.story.stage = at_step.get(view[5],0)
		g.story.choices.fill(-1)
		for event: int in Chapter.BALLOTS:
			if event<g.story.stage: g.story.choices[Chapter.BALLOTS[event]] = 1
		if view[5]=="dora":
			g.story.interact(g,p,0)
			p.view.rotation.x = -.74
		else:
			g.story.talk = 0.
			p.view.rotation.x = 0.
		if view[5]=="shift": p.view.swap = 0.
		await ticks(4)
		if plates:
			g.hud.hide()
			p.view.position.y = -4.
		await capture(view[5])
	if plates:
		app.home("")
		await ticks(2)
		Audio.shutdown()
		return
	p.position = Vector3(-35.92,.1,-36.22)
	p.aim(.32,-.085)
	g.story.stage = 16
	g.story.choices = [1,-1,-1,-1,-1]
	g.command("power",0)
	if press:
		Prefs.guide = false
		p.view.raised = 1.
	await ticks(3 if press else 12)
	await capture("hand")
	for ability_id in [1,2]:
		g.command("power",ability_id)
		await ticks(3)
		await capture("fire" if ability_id==1 else "tele")
	g.command("weapon",1)
	if press: p.view.raised = 0.
	await ticks(3 if press else 12)
	await capture("gun")
	p.position = Vector3(-34,.09,-37.41)
	p.aim(0.,-.19)
	await ticks(3)
	await capture("station")
	if press:
		g.open_shop()
		await capture("vendor")
		g.close_panel()
		g.journal = true
		await capture("journal")
		g.journal = false
		p.position = Vector3(38,.1,17)
		p.aim(PI,0.)
		g.story.stage = 9
		g.spawn(1,Vector3(37,.12,20))
		g.spawn(0,Vector3(40,.12,21))
		await ticks(5)
		await capture("foes")
		app.home("")
		await ticks(3)
		Audio.shutdown()
		return
	g.journal = true
	await capture("journal")
	g.hud.dossier_page = 1
	await capture("work")
	g.journal = false
	g.story.ballot = 0
	g.story.stage = 9
	p.position = Vector3(-40,.1,-46)
	p.aim(.81,-.02)
	await ticks(3)
	await capture("vote")
	g.story.ballot = -1
	g.story.stage = 5
	p.position = Vector3(38,.1,17)
	p.aim(PI,0.)
	g.spawn(1,Vector3(37,.12,20))
	g.spawn(0,Vector3(40,.12,21))
	await ticks(4)
	await capture("foes")
	g.open_shop()
	await capture("vendor")
	g.close_panel()
	g.story.stage = 56
	g.story.choices = [1,1,1,1,0]
	g.story.outcome = 2
	g.story.hidden = true
	await capture("end")
	app.home("")
	await ticks(2)
	Audio.shutdown()

func trial() -> void:
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	await ticks(9)
	var nav := g.get_world_3d().navigation_map
	await ticks(60)
	print("NAV ",NavigationServer3D.map_get_iteration_id(nav))
	var pos := FloorPlan.START
	for dest: Vector3 in Chapter.TARGETS+Chapter.PAIR.values():
		var at := NavigationServer3D.map_get_closest_point(nav,dest)
		var walk := NavigationServer3D.map_get_path(nav,pos,at,true)
		var ok := walk.size()>0 and walk[-1].distance_to(at)<.66 and at.distance_to(dest)<1.45
		check(ok,"nav %s to %s -> %s count %d end %s" % [pos,dest,at,walk.size(),walk[-1] if walk.size() else null])
		pos = at
	app.home("")
	await ticks(3)
	get_tree().quit(errors)

func journey(g: Session=null) -> void:
	if not g:
		app.start("solo","")
		g = app.screen
	g.automated = true
	var p := g.me
	var story := g.story
	var nav := g.get_world_3d().navigation_map
	var stage := -1
	var route := PackedVector3Array()
	var idx := 0
	var moment := 0
	var last := Vector3.ZERO
	var idle := 0
	var deaths := 0
	var distance := 0.
	var old := p.position
	var option := 1 if "alternative" in args else 0
	var proof := args.has("proof")
	var target_votes := [1,1,1,1,0] if proof else [option,option,option,option,option]
	var detours := [[1,0],[8,1],[8,2],[9,6],[16,3],[17,9],[31,7],[35,4],[35,5],[42,-1],[42,10],[43,11],[43,8]] if proof else []
	var expected := 2 if proof else option
	if args.has("silence"):
		target_votes = [0,1,0,1,1]
		expected = 3
	if args.has("witnesses"):
		target_votes = [1,1,1,1,0]
		expected = 4
		detours = [[2,100],[6,101],[10,102],[10,103],[16,105],[21,106],[21,107],[25,109],[29,111],[35,112],[37,113],[37,114],[42,-1]]
	var next := 0
	await ticks(60)
	for frame in 360000:
		await get_tree().physics_frame
		p.buttons = 0
		p.move = Vector2.ZERO
		p.last_input = 0.
		if story.stage!=stage:
			check(story.stage==stage+1,"Route %d @ %.1fs / %s / kills %d" % [story.stage,story.alive_time,p.position,story.kills])
			stage = story.stage
			moment = frame
			route.clear()
			if stage==Chapter.Stage.WON: break
		if frame-moment>(8200 if g.mode=="solo" and not proof else 28500):
			check(false,"Timed out %d at %s goal %s next %s" % [stage,p.position,story.objective(p.position),route[idx] if idx<route.size() else null])
			break
		if p.position.distance_to(old)<1.: distance += p.position.distance_to(old)
		old = p.position
		if p.life!=Resident.Life.ALIVE:
			if p.timer>3.984: deaths += 1
			route.clear()
			continue
		if story.ballot>=0:
			if frame%5==0 and story.votes[p.slot]<0: g.command("vote",target_votes[story.ballot])
			continue
		if p.hp<48: g.command("med")
		var nearest: Splicer
		var dist := 24.
		for foe: Splicer in g.foes.values():
			if foe.hp<=0 or foe.shield: continue
			var far := foe.position.distance_to(p.position)
			if far<dist and g.ray(p.eye(),foe.position+Vector3.UP*1.42,1).is_empty():
				dist = far
				nearest = foe
		if nearest:
			var weapon := 0
			for i in [4,1,3,2]:
				if p.bag.ammo[i] or p.bag.supplies[i+1]:
					weapon = i
					break
			if weapon!=p.weapon: g.command("weapon",weapon)
			point(p,nearest.position+Vector3.UP*(1.71 if weapon else 1.09))
			if p.delay<=0: g.command("fire")
			if dist<9. and p.eve>28. and p.power_delay<=0: g.command("cast")
			if dist>1.8 and weapon==0: p.move = Vector2.UP
			route.clear()
			continue
		var dest := story.objective(p.position)
		if stage==4: dest = story.cart_position()+Vector3.UP
		if next<detours.size() and stage==detours[next][0]:
			var clue: int = detours[next][1]
			if clue>=100:
				var entry := clue-100
				if story.errands & (1<<entry):
					check(true,"Visited neighbour %d @ %.1fs"%[entry,story.alive_time])
					route.clear()
					next += 1
					continue
				dest = Chapter.LOCAL_CASES.POINTS[entry]+Vector3.UP*1.16
				point(p,dest)
				var active := g.focus(p)
				if active.get("op","")=="neighbour" and active.id==entry:
					if entry==12: g.command("weapon",0)
					if story.talk<=0 and story.dispatch_timer<=0: g.command("use")
					continue
			else:
				var door := clue==-1
				var complete := story.hidden if door else not story.pending(clue)
				if complete:
					check(door or story.jobs[clue/3]>clue%3,"Walked to optional clue %d @ %.1fs"%[clue,story.alive_time])
					route.clear()
					next += 1
					continue
				dest = Vector3(-31.47,1.4,-146) if door else Chapter.DUTIES[clue]+Vector3.UP*1.29
				point(p,dest)
				var active := g.focus(p)
				if (door and active.get("op","")=="cache") or (active.get("op","")=="duty" and active.id==clue):
					if clue in Chapter.POWERS:
						g.command("power",Chapter.POWERS[clue])
						g.command("cast")
						g.command("power",0)
					else: g.command("use")
					continue
		elif stage not in [26,49] and ScriptBook.KINDS[stage] not in ["escort","walk","fight","boss"]:
			var item_id := stage
			if stage in Chapter.PAIR and dest.distance_to(Chapter.PAIR[stage])<2.: item_id += 100
			if stage==10: item_id += 100*Chapter.ORDER[story.puzzle]
			if stage==29 or (stage==22 and option): item_id += 100
			var item := g.level.things.filter(func(t:Dictionary)->bool: return t.op=="story" and t.id==item_id)
			if item.size(): dest = item[0].p
			point(p,dest)
			if g.focus(p).get("id",-1)==item_id and g.focus(p).get("op","")=="story":
				if g.mode!="solo" and stage<4 and p.slot!=stage: continue
				if stage in [10,22,29] and p.slot!=0: continue
				if story.talk<=0 and frame%10==0:
					if item_id==22:
						g.command("power",1)
						g.command("cast")
						g.command("power",0)
					else: g.command("use")
					route.clear()
				continue
		if stage in [14,33,50] and story.engage and not g.story.group_alive(g): continue
		var target := Vector3(dest.x,4 if dest.y>3 else 0,dest.z)
		if p.position.distance_to(target)<(1.82 if stage==4 else .61): continue
		if route.is_empty() or last.distance_to(target)>1.4 or idx>=route.size() or frame%75==0:
			route = NavigationServer3D.map_get_path(nav,p.position,target,true)
			idx = 0
			last = target
		while idx<route.size() and Vector2(route[idx].x-p.position.x,route[idx].z-p.position.z).length()<.39: idx += 1
		var go := route[idx] if idx<route.size() else target
		if go.y>0.48 and go.y<4.2:
			if go.z<-105. and go.z>-120.: go.x = 20. if go.x<30. else 40.
			if go.z>14. and go.z<27.: go.x = signf(go.x)*10.
		point(p,go+Vector3.UP*1.6)
		p.move = Vector2.UP
		if p.speed<.22:
			idle += 1
			if idle>35:
				p.move.x = 1 if idle%145<72 else -1
				if idle%44==0: g.command("jump")
				if idle%250==0: print("Stuck ",p.position," next ",go)
		else: idle = 0
	check(story.stage==Chapter.Stage.WON and story.choices==target_votes and story.thawed==(option==0),"Continuous run with five votes and selected bath route")
	if proof: check(next==detours.size() and story.outcome==2 and story.hidden and story.disarmed,"Continuous witness route with all four investigations")
	if not proof: check(story.outcome==expected and next==detours.size(),"Expected ending %d and all requested detours"%expected)
	if g.mode=="host": check(story.helpers==15,"All four officers initiated story actions")
	print("RUNTIME ",story.alive_time," distance ",distance," deaths ",deaths," roles ",story.helpers)
	if g.mode=="host": await ticks(120)
	app.home("")
	await ticks(3)
	get_tree().quit(errors)

const RECORD = preload("res://game/record.gd")
func click_at(x: float, y: float) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(x,y)
	return e

func menu_checks(menu: Node) -> void:
	var mouse := InputEventMouseMotion.new()
	for i in 8:
		mouse.position = Vector2(800,538+39*i)
		menu._input(mouse)
		check(menu.selected==i, "Pointer target %d" % i)
	menu._input(click_at(800,577))
	check(menu.page=="load" and menu.rows().back()=="Назад","Load list with Back command")
	menu.back()
	menu._input(click_at(800,694))
	check(menu.page=="credits","Credits")
	menu.back()
	menu._input(click_at(800,733))
	check(menu.page=="guide","Control reference")
	menu.back()
	check(menu.page=="main","Back to main menu from reference")
	menu._input(click_at(800,772))
	check(menu.page=="settings","Settings")
	for i in menu.TABS.size():
		menu.activate(i)
		check(menu.page==menu.TABS[i],"Options panel %s"%menu.page)
		menu.back()
	menu.back()
	menu._input(click_at(800,655))
	check(menu.page=="join" and menu.ip.visible,"Join by IP")
	menu.back()

func persistence() -> void:
	var menu: Node = app.screen
	menu_checks(menu)
	var initial := [Prefs.language,Prefs.subs]
	Prefs.language = "ru"
	TranslationServer.set_locale("ru")
	Prefs.subs = "ru"
	menu.goto("language")
	menu.activate(0)
	var first: String = Chapter.PROLOGUE[0]
	check(tr(first)!=first and Prefs.subtitle(first)==first,"English interface / Russian captions")
	menu.activate(1)
	menu.activate(0)
	check(tr(first)==first and Prefs.subtitle(first)!=first,"Russian interface / English captions")
	Prefs.language = initial[0]
	Prefs.subs = initial[1]
	Prefs.save()
	TranslationServer.set_locale(Prefs.language)
	app.start("solo","")
	var g: Session = app.screen
	var path := "user://test-%d.sav" % OS.get_process_id()
	await ticks(3)
	check(g.story.opening>0 and not RECORD.write(g,path),"Prologue and save guard")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_SPACE
	g._input(key)
	await ticks(4)
	key.keycode = KEY_F2
	g._input(key)
	check(g.story.opening==0 and Prefs.language==initial[0],"Skip opening and reject language shortcut")
	var ch := g.story
	var p := g.me
	ch.stage = Chapter.Stage.COLLECTOR
	ch.choices = [0,0,1,0,-1]
	ch.archives = 13
	ch.disabled = 35
	ch.errands = 7
	ch.mistakes = 259
	ch.jobs = [1,2,2,3]
	ch.rescued = true
	ch.hidden = true
	ch.departure = ch.alive_time
	ch.talk = 1.6
	ch.dialogue = 20
	g.level.opened[0] = true
	g.level.taken[5] = true
	p.hp = 63
	p.bag.money = 31
	p.bag.supplies[6] = 1
	p.switch_to(4)
	p.aim(.54,.18)
	var boss := g.spawn(4,Vector3(32,.1,-153))
	boss.hp = 280
	boss.ruptured = true
	boss.armour = 4.
	boss.shield = true
	var where := p.position
	var t := g.level.crates[3].transform
	check(RECORD.write(g,path) and RECORD.write(g,path),"Save and overwrite")
	app.home("")
	await ticks(6)
	var data := RECORD.read(path)
	check(not data.is_empty(),"Read file after world unload")
	if data.size():
		app.enter("solo",data)
		var loaded: Session = app.screen
		var resumed := loaded.me
		check(resumed.hp==63 and resumed.position==where and resumed.bag.money==31 and resumed.bag.supplies[6]==1 and resumed.weapon==4 and is_equal_approx(resumed.pitch,.18),"Player, pose and inventory restored")
		var s := loaded.story
		check(s.disabled==35 and s.errands==7 and s.mistakes==259,"Local decisions, post circuits and wrong calls restored")
		check(s.choices==[0,0,1,0,-1] and s.archives==13 and s.jobs==[1,2,2,3] and s.rescued and s.hidden and s.stage==Chapter.Stage.COLLECTOR and s.dialogue==20 and s.talk>1.5 and s.departure>0,"Plot, speech, optional branches and boat restored")
		check(loaded.level.opened[0] and loaded.level.taken.has(5) and loaded.level.crates[3].transform==t,"Opened passage, looted item and movable crate restored")
		await ticks(5)
		var f: Splicer = loaded.foes.values()[0]
		check(f.kind==4 and f.hp==280 and f.shield and f.armour>3.7 and f.ruptured,"Mid-fight armour timer restored")
		app.home("")
		await ticks(5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_tree().quit(errors)

func network() -> void:
	var host := args.has("host")
	Prefs.capacity = 4
	Prefs.language = "ru" if host else "en"
	TranslationServer.set_locale(Prefs.language)
	await get_tree().process_frame
	var mode := "resume_host" if "restore" in args else "host"
	app.start(mode if host else "client","127.0.0.1")
	if host and app.screen is Session: print("READY FOR GUESTS")
	var g: Session
	var deadline := Time.get_ticks_msec()+45000
	while Time.get_ticks_msec()<deadline:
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
	if "store" in args or "restore" in args:
		if host and "store" in args:
			for i in 4:
				member(g,i).bag.money = 12+23*i
				member(g,i).hp = 96-i*6
				member(g,i).weapon = i+1
			g.story.choices = [0,-1,-1,-1,-1]
			g.story.stage = 10
			g.story.jobs = [3,0,1,2]
			g.story.archives = 12
			g.story.puzzle = 2
			g.story.errands = 7
			g.story.disabled = 1
			g.level.taken[6] = true
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = KEY_F5
			g._input(key)
			check(not RECORD.read(RECORD.TEAM).is_empty(),"Host F5 wrote a separate party save")
		await ticks(86)
		check(p.bag.money==12+23*p.slot and p.hp==96-p.slot*6 and p.weapon==p.slot+1,"Slot inventory, health and weapon")
		check(g.story.stage==10 and g.story.choices==[0,-1,-1,-1,-1] and g.story.jobs==[3,0,1,2] and g.story.archives==12 and g.level.taken.has(6),"Shared party story and loot")
		check(g.story.puzzle==2 and g.story.errands==7 and g.story.disabled==1,"Network save carries splices, residents and lens state")
		await ticks(48 if host else 18)
		app.home("")
		await ticks(3)
		get_tree().quit(errors)
		return
	if "convoy" in args:
		await journey(g)
		return
	if host:
		var injured := member(g,3)
		injured.damage(120,false)
		var enemy := g.spawn(0,Vector3(0,4.1,33))
		enemy.stun = 6.
		g.level.opened[0] = true
		g.story.hidden = true
	var down_seen := false
	var revived := false
	var treated := false
	var seen_enemy := false
	var said := false
	var loadout_seen := false
	var signal_seen := false
	var observed_ending := false
	var start := g.story.alive_time
	for tick in 1180:
		await get_tree().physics_frame
		if not is_instance_valid(g) or not member(g,3): break
		p.last_input = 0
		var gunner := member(g,2)
		if gunner and gunner.ability==1 and gunner.weapon==3: loadout_seen = true
		if member(g,3).life==Resident.Life.DOWN: down_seen = true
		if member(g,3).hp==52: revived = true
		if not g.foes.is_empty(): seen_enemy = true
		if p.slot==1 and tick==21: g.command("signal")
		if g.signals.has(1) and g.signals[1][0].is_finite(): signal_seen = true
		if p.slot==2 and tick==26: g.command("use")
		if member(g,3).hp==100 and revived: treated = true
		if p.slot==2 and tick==72:
			point(p,member(g,3).eye()-Vector3.UP*.36)
			g.command("treat")
		if p.slot==2 and tick==50:
			g.command("power",1)
			g.command("cast")
			g.command("weapon",3)
		if p.slot==1 and tick>58 and g.story.stage==0:
			if p.position.z>32.2: p.move = Vector2.UP
			else:
				p.move = Vector2.ZERO
				point(p,Vector3(0,5.49,30))
				if tick%5==0: g.command("use")
		if host and tick>12 and tick<96 and p.delay<=0:
			for foe: Splicer in g.foes.values():
				if foe.hp>0:
					point(p,foe.position+Vector3.UP*1.35)
					g.command("fire")
					break
		if g.story.stage==1 and g.story.last_slot==1 and g.story.talk>0: said = true
		# Isolate voting from the full route test. Four peers split 1:3, 2:2, then 3:1.
		if host and tick in [240,328,420,514,604]:
			var itm := [240,328,420,514,604].find(tick)
			g.story.stage = [9,19,40,47,53][itm]
			g.story.dialogue = g.story.stage
			g.story.talk = 0.
			g.story.ballot = itm
		if g.story.ballot>=0 and g.story.votes[p.slot]==-1 and tick%4==0:
			g.command("vote",int(p.slot>g.story.ballot))
		if host and tick==709 and member(g,3):
			g.story.stage = 55
			g.story.talk = 0.
			g.story.reply = -1
			g.story.incursions = -1
			member(g,3).position = Chapter.TARGETS[55]+Vector3(0,.1,1.9)
		if p.slot==3 and g.story.stage==55 and p.position.z<-160 and g.story.talk<=0:
			point(p,Chapter.TARGETS[55]+Vector3.UP*1.19)
			g.command("use")
		if g.story.stage==55 and g.story.dialogue==55 and g.story.talk>0:
			observed_ending = true
			if host: g.story.talk = minf(g.story.talk,.4)
		if g.story.stage==56: break
	if not is_instance_valid(g):
		check(false,"Host disconnected")
	else:
		check(down_seen and revived,"Injury replicated, remote E revives a player")
		check(treated,"Ally treated with a teammate’s medical kit")
		check(said and g.story.helpers&2 and g.level.opened[0] and g.story.hidden,"Remote movement, dialogue, secret exit and common plot")
		check(signal_seen and not g.signals.has(1),"Squad marker arrived from remote slot and expired")
		check(loadout_seen,"Remote weapon and plasmid")
		check(seen_enemy and g.story.kills>0 and g.shots>0,"Damage, kill, replicated attack effects")
		check(g.story.choices==[1,0,0,0,0] and g.story.departure>start,"Majority, tie and synchronized boat departure")
		check(observed_ending and g.story.stage==56 and g.story.last_slot==3 and g.story.outcome==0,"Remote final action and common ending")
		await ticks(48 if host else 18)
		app.home("")
	await ticks(3)
	get_tree().quit(errors)

func investigation() -> void:
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	var p := g.me
	var story := g.story
	var nav := g.get_world_3d().navigation_map
	await ticks(55)
	for i in Chapter.DUTIES.size():
		var at: Vector3 = Chapter.DUTIES[i]
		var route := NavigationServer3D.map_get_path(nav,FloorPlan.START,at,true)
		check(route.size()>1 and route[-1].distance_to(at)<1.76,"Route to personal clue %d"%i)
		var aim := at+Vector3.UP*1.29
		var reached := false
		for dir in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
			var test: Vector3 = at+dir*1.64
			if test.distance_to(NavigationServer3D.map_get_closest_point(nav,test))>.48: continue
			p.position = test+Vector3.UP*.1
			p.velocity = Vector3.ZERO
			await ticks(3)
			point(p,aim)
			if g.focus(p).get("op","")=="duty" and g.focus(p).id==i:
				reached = true
				break
		check(reached,"Focus %s"%ScriptBook.OBJECTS[i])
		if not reached: break
		if i==1:
			p.bag.money = 4
			g.command("use")
			check(story.pending(i),"Do not take coat without payment")
			p.bag.money = 19
		if i==10:
			g.command("use")
			check(story.pending(i),"Film needs the open maintenance route")
			p.position = Vector3(-29,.1,-146)
			point(p,Vector3(-30.47,1.4,-146))
			g.command("use")
			await ticks(4)
			check(story.hidden and g.level.opened[0],"Maintenance exit opened with E")
			p.position = at+Vector3.UP*.1+Vector3.BACK*1.7
			point(p,aim)
		if i in Chapter.POWERS:
			g.command("use")
			check(story.pending(i),"Physical response requires a power")
			await ticks(50)
			g.command("power",Chapter.POWERS[i])
			g.command("cast")
		else: g.command("use")
		check(not story.pending(i) and story.dispatch==i,"Personal clue %d resolved"%i)
		if i==1: check(p.bag.money==1,"Paid exactly once")
		if i==5: check(p.bag.supplies[0]==3,"Clinic reward")
		if i==7: check(g.foes.size()==2,"East line ambush")
		if errors>0: break
	story.stage = 49
	story.choices = [1,1,1,1,0]
	story.advance(g)
	check(story.disarmed,"Forgery proof prevents Ben attacking")
	story.stage = 55
	story.advance(g)
	check(story.outcome==2,"All four cases unlock the witness ending")
	app.home("")
	await ticks(4)
	get_tree().quit(errors)

func consequences() -> void:
	app.start("solo","")
	var g: Session = app.screen
	g.automated = true
	var p := g.me
	var story := g.story
	var nav := g.get_world_3d().navigation_map
	story.incursions = -1
	await ticks(55)
	check(g.level.pools.size()==7,"Every rendered pool has a gameplay volume")
	for pool in g.level.pools:
		var centre := pool.get_center()
		centre.y = .08
		check(g.level.underwater(centre) and not g.level.underwater(centre+Vector3.UP),"Wet floor and dry upper volume")
	check(not g.level.underwater(Vector3(-32,.1,-86)),"Walkway remains dry in the baths")
	var lines := 0
	for i in Chapter.Stage.WON:
		for part: Array in story.lines(i):
			check(part[0] in range(ScriptBook.NAMES.size()) and not part[1].is_empty(),"Speaker & line %d"%lines)
			lines += 1
	for i in Chapter.TAPES.size():
		var audio: AudioStream = load("res://assets/nina/reel%d.ogg"%i)
		check(absf(audio.get_length()-14.)<.1,"Diary %d stream duration"%i)
	for chain in [[0,1,2,3],[0,1,2,4],[5,6,7,9],[5,6,8,10],[11,12,13,14],[11,12,13,15]]:
		story.errands = 0
		story.disabled = 0
		story.stage = 2 if chain[0]==0 else (16 if chain[0]==5 else 36)
		for id: int in chain:
			story.dispatch_timer = 0.
			var at: Vector3 = Chapter.LOCAL_CASES.POINTS[id]
			var route := NavigationServer3D.map_get_path(nav,FloorPlan.START,at,true)
			check(route.size()>1 and route[-1].distance_to(at)<1.76,"Path to resident %d"%id)
			var reached := false
			for i in 12:
				var pos := at+Vector3.BACK.rotated(Vector3.UP,i*TAU/12.)*1.7
				if pos.distance_to(NavigationServer3D.map_get_closest_point(nav,pos))>.45: continue
				p.position = pos+Vector3.UP*.1
				p.velocity = Vector3.ZERO
				await ticks(3)
				point(p,at+Vector3.UP*1.16)
				if g.focus(p).get("op","")=="neighbour" and g.focus(p).id==id:
					reached = true
					break
			if id==12:
				p.weapon = 1
				g.command("use")
				check(story.dispatch!=12+id,"Lineman requires insulated wrench")
				p.weapon = 0
			var money := p.bag.money
			if id==8: p.hp = 34
			if reached: g.command("use")
			check(reached and story.dispatch==12+id and story.errands & (1<<id),"Reached and interacted with resident %d"%id)
			if id in Chapter.LOCAL_CASES.EXCLUDE:
				check(not Chapter.LOCAL_CASES.pending(story,Chapter.LOCAL_CASES.EXCLUDE[id]),"Exclude opposing action")
			Chapter.LOCAL_CASES.use(g,p,id)
			if id==4: check(p.bag.money-money==50,"Bounty granted once")
			if id==8: check(p.hp==76,"Team meal")
			if id==14: check(story.disabled==28,"Pier guns offline")
			if id==15: check(story.disabled==35,"Radio guns offline")
			if not reached: break
	var restored := Chapter.new()
	restored.unpack(story.pack().duplicate(true))
	check(restored.errands==story.errands and restored.disabled==story.disabled,"Cases and disabled guns survive snapshots")
	story.disabled = 0
	story.stage = 39
	check(g.posts.policy(story)==1,"Death of Ryan interrupts local security")
	story.stage = 41
	story.choices[2] = 1
	p.hp = 100
	p.invulnerable = 0.
	p.position = Vector3(14,.1,-112)
	g.posts.think(g,.5)
	check(g.posts.aim[0]==p.uid and p.hp==100,"Warning before first shot")
	g.posts.think(g,1.8)
	check(p.hp<100,"Patient clearance makes officers targets")
	story.choices[2] = 0
	var foe := g.spawn(1,Vector3(14,.1,-113))
	var hp := foe.hp
	g.posts.think(g,2.)
	g.posts.think(g,2.)
	check(foe.hp<hp,"Badge clearance protects the officers")
	foe.position.x += 8
	p.weapon = 1
	point(p,g.posts.POINTS[0])
	g.command("fire")
	check((story.disabled & 1)!=0,"Shooting a lens disables its gun")
	story.stage = 10
	story.talk = 0.
	story.control_time = 1.
	story.interact(g,p,10)
	check(story.puzzle==0 and story.mistakes==1,"Reject incorrect splice")
	for r: int in Chapter.ORDER:
		story.control_time = .5
		story.interact(g,p,10+r*100)
		story.interact(g,p,10+r*100)
	check(story.stage==11 and story.mistakes==1,"Simultaneous duplicate splices are harmless")
	story.stage = 29
	story.talk = 0.
	var before := g.foes.size()
	story.interact(g,p,29)
	story.interact(g,p,229)
	check(g.foes.size()==before+2 and story.stage==29,"One patrol for repeated wrong lines")
	story.interact(g,p,129)
	check(story.stage==30,"Breath identifies live call")
	var endings := {}
	for mask in 128:
		story.hidden = bool(mask & 32)
		story.disarmed = bool(mask & 64)
		story.jobs.fill(3 if story.disarmed else 0)
		for i in 5: story.choices[i] = (mask>>i)&1
		if story.disarmed and story.choices[3]!=1: continue
		var ending := story.ending()
		story.outcome = ending
		endings[ending] = story.epilogue().size()
	check(endings.size()==5 and endings.values().count(3)==5,"Five outcomes with matching epilogues")
	app.home("")
	await ticks(4)
	get_tree().quit(errors)
