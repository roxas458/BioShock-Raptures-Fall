extends Node

@onready var app := $RapturesFall
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL  ",label)
	else: print("PASS  ",label)

func key(code: Key) -> InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	return e

func mouse(button: MouseButton, down:=true) -> InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.pressed=down
	e.button_index=button
	return e

func _ready() -> void:
	await get_tree().process_frame
	app.immediate=true
	var menu=app.screen
	var index: int=menu.MAIN.find("Выбор персонажа")
	check(index>=0,"Crew selection in the original menu")
	if index>=0:
		menu.activate(index)
		menu.activate(2)
	check(mouse(MOUSE_BUTTON_RIGHT).is_action_pressed("switch_mode") and key(KEY_Z).is_action_pressed("aim") and Prefs.toggle_aim,"Classic mode switch and toggle zoom")
	check(key(KEY_Q).is_action_pressed("next_ammo") and mouse(MOUSE_BUTTON_MIDDLE).is_action_pressed("alt_ammo") and key(KEY_B).is_action_pressed("prev_ammo"),"Q, MMB and B select ammunition")
	check(key(KEY_C).is_action_pressed("duck") and key(KEY_SHIFT).is_action_pressed("picker") and key(KEY_F5).is_action_pressed("power5"),"Classic crouch, weapon menu and plasmids")
	check(Prefs.VIDEO.has("Разрешение экрана") and Prefs.VIDEO.has("Лимит кадров"),"Display resolution and FPS cap available from both menus")
	app.start("solo","")
	var g: Session=app.screen
	g.automated=true
	for i in 45: await get_tree().physics_frame
	check(g.me.slot==2,"Selected officer controls the actual resident slot")
	var eve:=g.me.eve
	g._input(key(KEY_Z))
	g.inputs()
	for i in 16: await get_tree().physics_frame
	check(g.me.eve==eve and g.me.view.precision>.99,"Zoom without consuming EVE")
	g._input(mouse(MOUSE_BUTTON_RIGHT))
	check(g.me.view.focus_power and g.me.eve==eve and not g.aim_wanted,"Switch to plasmid cancels zoom without casting")
	g._input(key(KEY_Q))
	check(g.me.eve==eve,"Q never spends EVE")
	g._input(mouse(MOUSE_BUTTON_LEFT))
	check(g.me.eve<eve and g.me.view.focus_power,"Left click applies active plasmid")
	g._input(mouse(MOUSE_BUTTON_RIGHT))
	check(not g.me.view.focus_power,"Return to gun")
	check("Настройки" in g.hud.PAUSE,"All settings accessible from pause")
	var origin:=g.me.position
	var map:=g.get_world_3d().navigation_map
	var deadline:=Time.get_ticks_msec()+5000
	while Time.get_ticks_msec()<deadline:
		if NavigationServer3D.map_get_iteration_id(map)>0 and NavigationServer3D.map_get_closest_point_owner(map,origin).is_valid(): break
		await get_tree().physics_frame
	check(NavigationServer3D.map_get_closest_point_owner(map,origin).is_valid(),"Navigation region published")
	g.watch.roll.seed=314159
	var exposed:=0
	var used:=0
	var near:=0
	var lanes:={}
	for j in 35:
		var pos:=g.watch.spawn_point(g,g.me)
		if pos==Vector3.INF: continue
		used+=1
		if pos.distance_to(origin)<14.: near+=1
		if g.ray(g.me.eye(),pos+Vector3.UP*1.5,1).is_empty(): exposed+=1
		lanes[roundi(atan2(pos.x-origin.x,pos.z-origin.z)*3)]=1
	print("ENTRIES ",used," exposed ",exposed," near ",near," sectors ",lanes.size())
	check(exposed==0 and near==0,"All hotel arrivals screened by architecture and outside the safety radius")
	check(used>=25 and lanes.size()>=2,"Patrol has more than one reliable approach")
	# Cover simultaneous observers, including a guest in slot zero.
	var guest:=g.join_player(19,0)
	var other:=g.join_player(20,1)
	g.assignments[781]=3
	check(g.free_officer(781,0)==3 and g.free_officer(999,2)==3,"Reserved seat and fallback do not duplicate active officers")
	var last:=g.join_player(21,3)
	check(g.free_officer(880,0)==-1,"No fifth officer slot")
	g.watch.site.doors=7
	var districts:=0
	var revealed:=0
	for sector in FloorPlan.FOOTPRINT.size():
		var area: Rect2=FloorPlan.FOOTPRINT[sector]
		var at:=area.get_center()
		g.me.position=NavigationServer3D.map_get_closest_point(map,Vector3(at.x,0,at.y))
		guest.position=NavigationServer3D.map_get_closest_point(map,g.me.position+Vector3(10,0,-6))
		other.position=NavigationServer3D.map_get_closest_point(map,g.me.position+Vector3(-11,0,1))
		last.position=NavigationServer3D.map_get_closest_point(map,g.me.position+Vector3(0,0,17))
		var ok:=false
		for trial in 5:
			var pos:=g.watch.spawn_point(g,g.me)
			if pos==Vector3.INF: continue
			ok=true
			for person: Resident in g.players.values():
				if person.position.distance_to(pos)<14. or g.ray(person.eye(),pos+Vector3.UP*1.5,1).is_empty(): revealed+=1
		if ok: districts+=1
		else: print("No covered path in ",sector)
	print("DISTRICTS ",districts," revealed ",revealed)
	check(revealed==0 and districts==FloorPlan.FOOTPRINT.size(),"All districts have concealed approaches with four observers")
	g.me.position=origin
	var save:=preload("res://game/record.gd")
	check(save.write(g,save.TEAM) and save.read(save.TEAM)[7].has(0),"Save with an officer in slot zero and a different host")
	for guest_id in [19,20,21]:
		g.players[guest_id].queue_free()
		g.players.erase(guest_id)
	test_inputs(g)
	test_options(g)
	g._input(key(KEY_F8))
	var record:=save.read()
	check(not record.is_empty() and record[2][0]==2,"F8 saves the selected officer")
	g.me.hp=31
	g._input(key(KEY_F9))
	for i in 3: await get_tree().process_frame
	check(app.screen is Session and app.screen.me.slot==2 and app.screen.me.hp!=31 and app.screen.me.gear.reserves[2]==18,"F9 restores role, health and ammunition")
	app.home("")
	await get_tree().process_frame
	get_tree().quit(failures)

func test_inputs(g: Session) -> void:
	var p:=g.me
	p.bag.money=150
	p.gear.buy(p,Depot.Counter.FORGE,6)
	p.gear.buy(p,Depot.Counter.FORGE,7)
	g._input(key(KEY_Q))
	check(p.gear.ammo_kind==0 and p.gear.reserves==[0,18,18],"Changing to standard rounds retains both special batches")
	g._input(mouse(MOUSE_BUTTON_MIDDLE))
	check(p.gear.ammo_kind==1 and p.gear.charges==18,"Middle click cycles available ammo")
	g._input(key(KEY_B))
	check(p.gear.ammo_kind==0,"B goes back to standard")
	var old:=p.gear.pack().slice(0,8)
	old[5]=2
	old[6]=11
	var legacy:=Depot.new()
	legacy.unpack(old)
	check(legacy.reserves==[0,0,11] and legacy.charges==11,"Old checkpoint upgrades without losing or inventing rounds")
	g._input(key(KEY_C))
	g.inputs()
	check(bool(p.buttons&Resident.InputFlag.DUCK),"C stays crouched after release")
	g._input(key(KEY_C))
	g._input(key(KEY_M))
	check(g.journal and not g.tips,"M opens the district map")
	g._input(key(KEY_QUOTELEFT))
	check(not g.journal,"Alternate map key closes it")
	g._input(key(KEY_H))
	check(g.tips and g.journal,"H shows hints")
	g._input(key(KEY_ESCAPE))
	p.gear.powers=31
	g._input(key(KEY_SHIFT))
	g._input(key(KEY_F4))
	check(g.picker.active and g.picker.choice==8 and p.ability==0,"Shift previews without applying")
	var release:=key(KEY_SHIFT)
	release.pressed=false
	g._input(release)
	check(not g.picker.active and p.ability==3 and p.view.focus_power,"Shift release commits plasmid")
	g._input(mouse(MOUSE_BUTTON_WHEEL_UP))
	check(p.ability==4,"Wheel up advances within the active category")
	p.eve=20.
	p.bag.supplies[1]=1
	g._input(key(KEY_R))
	check(p.eve==90. and p.bag.supplies[1]==0,"R injects EVE in plasmid mode")
	g._input(key(KEY_2))
	p.bag.ammo[1]=2
	g._input(key(KEY_R))
	check(not p.view.focus_power and p.reload_time>0,"R reloads in weapon mode")
	g.watch.site.reels=4
	var serial:=g.watch.transmission
	g._input(key(KEY_T))
	check(g.tape_id==22 and g.watch.transmission==serial,"Local replay leaves team radio alone")

func test_options(g: Session) -> void:
	for code in [KEY_ESCAPE,KEY_DOWN,KEY_ENTER,KEY_DOWN,KEY_ENTER]: g._input(key(code))
	var o=g.hud.options
	check(g.paused and o.visible and o.page=="video","Open video settings in game")
	var before: Vector2i=Prefs.display.size
	o.selected=8
	g._input(key(KEY_LEFT))
	check(Prefs.display.size!=before and o.previewing(),"Resolution preview while paused")
	Prefs.display.deadline=Time.get_ticks_msec()-1
	o._process(0.)
	check(not o.previewing() and Prefs.display.size==before,"Unconfirmed video change rolls back")
	g._input(key(KEY_RIGHT))
	g._input(key(KEY_ENTER))
	var cfg:=ConfigFile.new()
	check(cfg.load(Prefs.FILE)==OK and cfg.get_value("video","size")==Prefs.display.size and Prefs.display.size!=before,"Confirmed video mode persists")
	g._input(key(KEY_LEFT))
	g._input(key(KEY_ENTER))
	o.goto("control")
	o.activate(o.rows().size()-2)
	o.activate(0)
	o.selected=3
	o.activate(3)
	g._input(mouse(MOUSE_BUTTON_RIGHT))
	check(Prefs.bindings.codes.aim==-2 and Prefs.bindings.codes.switch_mode==KEY_Z,"Assigning an occupied button swaps actions")
	Prefs.bindings.reset()
	cfg.load(Prefs.FILE)
	Prefs.bindings.restore(cfg)
	check(Prefs.bindings.codes.aim==-2 and Prefs.hint("{switch_mode}")=="Z","Bindings and prompts survive reload")
	o.activate(o.rows().size()-2)
	o.activate(o.rows().size()-2)
	check(Prefs.bindings.codes==Prefs.bindings.DEFAULTS,"Restore original layout")
	for i in 4: g._input(key(KEY_ESCAPE))
	check(not g.paused and not g.aim_wanted and not g.trigger_held,"Leave settings without firing")
