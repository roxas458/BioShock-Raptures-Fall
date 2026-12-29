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

func wait_for_navigation(map: RID) -> void:
	# With --fixed-fps, 26 ticks can now finish before the navigation
	# worker has published the baked region to the map.
	var deadline:=Time.get_ticks_msec()+3000
	while Time.get_ticks_msec()<deadline:
		if NavigationServer3D.map_get_iteration_id(map)>0 and NavigationServer3D.map_get_closest_point_owner(map,FloorPlan.START).is_valid(): return
		await ticks(1)
	check(false,"Navigation region published within three seconds")


func _ready() -> void:
	await ticks(2)
	app.immediate=true
	Prefs.difficulty=0
	Prefs.duration=0
	if "party" in args:
		await party(int(args[-1]))
		get_tree().quit(errors)
		return
	app.start("solo","")
	var g: Session=app.screen
	g.automated=true
	await ticks(5)
	if "capture" in args: await pictures(g)
	elif "plates" in args:
		g.hud.visible=false
		g.me.view.process_mode=Node.PROCESS_MODE_DISABLED
		g.me.view.scale=Vector3.ONE*.0001
		await frame_at(g,Vector3(-48.4,0,45.98),Vector3(-56,2.43,53.35),"finch")
		await frame_at(g,Vector3(-78,0,-113.6),Vector3(-70,3.82,-128),"precinct")
		await frame_at(g,Vector3(-57.4,0,-157.6),Vector3(-73,2.38,-163.4),"press")
	elif "adversaries" in args: await adversaries(g)
	elif "reel" in args: await reel(g)
	elif "district" in args: await district_frames(g)
	elif "skins" in args: await skins(g)
	elif "smooth" in args: await smooth(g)
	elif "upgrades" in args: await upgrades(g)
	elif "timing" in args: await timing(g)
	elif "reloads" in args: await reloads(g)
	elif "gunner" in args: await gunner(g)
	elif "squad" in args: await squad(g)
	elif "models" in args: await model_frames(g)
	elif "suits" in args: await guardian_frames(g)
	elif "guarding" in args: await guarding(g)
	elif "grounding" in args: await grounding(g)
	elif "tour" in args: await tour(g)
	elif "patrol" in args: await patrol(g)
	elif "garden" in args: await garden_checks(g)
	elif "lyre" in args: await lyre_checks(g)
	elif "features" in args: await features(g)
	if errors>0: get_tree().quit(1)
	else:
		app.home("")
		await ticks(3)
		await Audio.shutdown()

func smooth(g: Session) -> void:
	g.set_physics_process(false)
	var p:=g.me
	g.performance.menu.record(43210)
	press(g,KEY_F10)
	var report:="user://FrameReport.txt"
	var data:=FileAccess.get_file_as_string(report) if FileAccess.file_exists(report) else ""
	check(data.contains("Gameplay") and data.contains("Esc") and data.contains("43.21") and data.contains("3D scale") and not data.contains(Prefs.address),"Local frame report splits play and menus and omits the connection address")
	var frames:=preload("res://core/frame_report.gd").SampleWindow.new()
	for i in 495: frames.record(16000)
	frames.record(237000)
	check(frames.count==480 and frames.summary().contains("237.0"),"Frame window is bounded and retains a single long stall")
	g.info_time=0.
	# A single fitting must not drag all the curved props on the other
	# storey into a light's shadow pass. Keep every authored transform.
	var layout:=Deco.Layout.new()
	add_child(layout)
	for y in [1.,6.]:
		for x in [1.,18.]:
			for i in 12:
				Deco.ball(layout,Vector3(x,y,i*.12),Vector3.ONE*.15,"gold")
	Deco.batch(layout,22.)
	var total:=0
	var largest:=0
	for node: MultiMeshInstance3D in layout.find_children("*","MultiMeshInstance3D",true,false):
		total+=node.multimesh.instance_count
		largest=maxi(largest,node.multimesh.instance_count)
	check(total==48 and largest==12,"Split curved fittings across floors and rooms without dropping instances")
	layout.queue_free()
	var meters:=g.hud.get_node_or_null("Vitals")
	var ammo:=g.hud.get_node_or_null("Equipment")
	check(meters!=null and ammo!=null,"Independent health and weapon redraws")
	if meters and ammo:
		var counts:=[0,0]
		meters.draw.connect(func(): counts[0]+=1)
		ammo.draw.connect(func(): counts[1]+=1)
		for i in 12:
			g.hud.queue_redraw()
			await ticks(1)
		check(counts==[0,0],"Stationary HUD reuses both display lists")
		p.hp-=1
		g.hud.queue_redraw()
		await ticks(2)
		check(counts==[1,0],"Damage updates health only")
		p.bag.ammo[1]-=1
		g.hud.queue_redraw()
		await ticks(2)
		check(counts==[1,1],"Firing updates ammo only")
		g.paused=true
		g.hud.queue_redraw()
		await ticks(2)
		check(not meters.visible and not ammo.visible,"Esc hides cached widgets")
		g.paused=false
		g.hud.queue_redraw()
		await ticks(2)
		check(meters.visible and ammo.visible,"Resume restores both widgets")
		g.watch.air=3.
		g.watch.radio=0
		g.hud.queue_redraw()
		await ticks(2)
		var radio:=g.hud.get_node("Radio")
		check(radio.visible,"Radio appears with live traffic")
		g.watch.air=0.
		g.hud.queue_redraw()
		await ticks(2)
		check(not radio.visible,"An expired transmission leaves no stale subtitles")
	# No snapshots for the first 100 ms of a walk.
	g.mode="client"
	g.net_timer=99.
	p.move=Vector2.UP
	p.aim(0.,0.)
	var start:=p.position
	p.target=start
	var hp:=p.hp
	var bullets: int=p.bag.ammo[1]
	p.reload_time=.3
	for i in 6: g._physics_process(1./60.)
	check(p.position.z<start.z-.09,"Guest moves before the round trip")
	check(p.hp==hp and p.bag.ammo[1]==bullets and p.reload_time==.3,"Only the host can advance combat and inventory")
	var actor:=g.join_player(31,1)
	actor.input_frame=2
	actor.held_frames=2
	var pending:=p.position
	actor.position=start+Vector3.FORWARD*(.5+1.+1.5)/60.
	var ack:=actor.report(true)
	check(ack.size()==24 and ack[23]==3 and actor.report().size()==20,"Held commands are acknowledged without changing save files")
	p.receive(ack,false)
	check(p.steps.size()==3 and p.position==pending and absf(p.correction.z)<.001,"A delayed snapshot accounts for the remaining local walk")
	press(g,KEY_ESCAPE)
	g.inputs()
	check(g.paused and not get_tree().paused and p.move==Vector2.ZERO,"Esc releases motion without pausing a connected game")
	for i in 12: g._physics_process(1./60.)
	actor.position=p.position+Vector3.RIGHT*.12
	actor.input_frame=p.input_frame
	actor.held_frames=1
	p.receive(actor.report(true),false)
	for i in 16: g._physics_process(1./60.)
	check(p.position.distance_to(p.target)<.01,"Stopped guest settles onto the host position")
	press(g,KEY_ESCAPE)
	var barrier:=StaticBody3D.new()
	add_child(barrier)
	barrier.position=p.position+Vector3(0,1,-1.2)
	Deco.collider(barrier,Vector3.ZERO,Vector3(5,2,.2))
	await ticks(1)
	p.move=Vector2.UP
	for i in 48:
		if i%10==0:
			actor.position=p.position
			actor.input_frame=p.input_frame
			p.receive(actor.report(true),false)
		g._physics_process(1./60.)
	check(p.position.z>barrier.position.z+.41 and p.position.z<barrier.position.z+.50,"Prediction stops against solid walls")
	actor.position=barrier.position+Vector3(0,-1,-.25)
	actor.input_frame=p.input_frame
	p.receive(actor.report(true),false)
	for i in 40: g._physics_process(1./60.)
	check(p.position.z>barrier.position.z+.41 and p.steps.is_empty(),"Correction cannot cross a wall and prediction stops on a stalled link")
	barrier.queue_free()
	actor.position=start
	actor.life=Resident.Life.DEAD
	p.receive(actor.report(true),false)
	actor.revive(true,Vector3(-29,.04,-16.))
	p.receive(actor.report(true),false)
	check(p.life==Resident.Life.ALIVE and p.position==actor.position and p.velocity==Vector3.ZERO and p.steps.is_empty(),"Vita return clears old movement immediately")
	p.move=Vector2.ZERO
	g.mode="solo"
	p.visual(1./60.,false)
	var eye:=p.camera.global_position
	p.position.x+=.08
	p.visual(1./60.,false)
	p.aim(.75,.35)
	p.present_eye(.5)
	check(absf(p.camera.global_position.x-eye.x-.04)<.001 and is_equal_approx(p.camera.rotation.x,.35),"Intermediate render frames smooth travel but never delay mouse pitch")
	p.position.x+=8.
	p.visual(1./60.,false)
	p.present_eye(.5)
	check(absf(p.camera.global_position.x-p.position.x)<.001,"Teleports skip eye interpolation")

func pictures(g: Session) -> void:
	var p:=g.me
	g.watch.air=0.
	var f:=g.spawn(4,Vector3(.0,4.07,32.8))
	f.rotation.y=PI
	f.brain.decision=10.
	p.position=Vector3(-.38,4.02,35.65)
	point(p,Vector3(-.57,5.1,32.8))
	await ticks(3)
	await capture("pair")
	f.angered(g)
	await ticks(5)
	await capture("alert")

const SAVE=preload("res://game/record.gd")
var route:=PackedVector3Array()
var idx:=0
var idle:=0
var walked:=0.

func walk(g: Session,goal: Vector3,frame: int) -> void:
	var p:=g.me
	if frame%70==0 or idx>=route.size():
		route=NavigationServer3D.map_get_path(p.get_world_3d().navigation_map,p.position,goal,true)
		idx=0
	while idx<route.size() and Vector2(route[idx].x-p.position.x,route[idx].z-p.position.z).length()<.39: idx+=1
	var go:=route[idx] if idx<route.size() else goal
	if go.y>.48 and go.y<4.2:
		if go.z< -105. and go.z> -120.: go.x=20. if go.x<30. else 40.
		if go.z>14. and go.z<27.: go.x=signf(go.x)*10.
	point(p,go+Vector3.UP*1.6)
	p.move=Vector2.UP
	p.buttons=Resident.InputFlag.RUN
	if p.speed<.22:
		idle+=1
		if idle>35:
			p.move.x=1 if idle%145<72 else -1
			if idle%44==0: g.command("jump")
			if idle%250==0: print("Stuck ",p.position," next ",go)
	else: idle=0
	walked+=p.speed/60.

func defend(g: Session,frame: int) -> void:
	var p:=g.me
	p.last_input=0
	p.move=Vector2.ZERO
	p.buttons=Resident.InputFlag.AIM
	if p.life!=Resident.Life.ALIVE: return
	if p.hp<50 and p.bag.supplies[0]>0: g.command("med")
	if p.eve<23 and p.bag.supplies[1]>0: g.command("inject")
	var enemy: Splicer
	var best:=INF
	for f: Splicer in g.foes.values():
		if f.hp<=0 or f.guarding: continue
		var distance:=f.position.distance_to(p.position)
		if distance>=best: continue
		if g.ray(p.eye(),f.position+Vector3.UP*1.47,1|32|8).is_empty():
			enemy=f
			best=distance
	if not enemy:
		if p.bag.ammo[p.weapon]==0: g.command("reload")
		return
	point(p,enemy.position+Vector3.UP*(1.9 if enemy.heavy() else (1.3 if enemy.kind==7 else 1.595)))
	if best<9 and p.power_delay<=0. and p.eve>=22: g.command("cast")
	if p.weapon==1 and p.bag.ammo[1]+p.bag.supplies[2]==0:
		g.command("weapon",0)
	if p.delay<=0. and p.reload_time<=0 and (p.weapon or best<2.4) and frame%3==0: g.command("fire")

func patrol(g: Session) -> void:
	var p:=g.me
	var w:=g.watch
	# Fix both the director and weapon spread, which use different RNGs.
	seed(831043)
	w.roll.seed=831043
	# Walk from reception to the nearest workbench and spend the starting wage.
	for k in 150:
		point(p,Defence.FORGES[0]+Vector3.UP*1.35)
		if g.focus(p).get("op")=="forge": break
		p.last_input=0
		p.move=Vector2.UP
		await ticks(1)
	p.move=Vector2.ZERO
	g.command("use")
	g.command("buy",3)
	check(g.shop and p.gear.upgrades[1]==1 and p.bag.money==34,"Patrol buys a barrel upgrade before defending")
	g.close_panel()
	# The desk is cover. Return to the entrance for a clear lane of fire.
	for k in 80:
		if p.position.distance_to(FloorPlan.START)<.31: break
		p.last_input=0
		point(p,FloorPlan.START+Vector3.UP*1.6)
		p.move=Vector2.UP
		await ticks(1)
	p.move=Vector2.ZERO
	var stage:=-1
	var frame_exit:=0
	for frame in 24000:
		await ticks(1)
		if stage!=w.phase:
			stage=w.phase
			print("SHIFT ",stage," wave ",w.wave," elapsed ",roundi(w.time)," kills ",g.story.kills," HP ",p.hp," ammo ",p.bag.ammo[1]+p.bag.supplies[2])
		if stage==Survival.Phase.REPORT: break
		if stage==Survival.Phase.PREP:
			g.command("ready")
		elif stage==Survival.Phase.EXIT:
			p.last_input=0
			if p.position.distance_to(w.EXIT_POINT)>3.:
				walk(g,w.EXIT_POINT,frame_exit)
				if p.hp<44 and p.bag.supplies[0]>0: g.command("med")
				frame_exit+=1
			else: defend(g,frame)
		else:
			defend(g,frame)
			if frame%1200==1199:
				print("PROGRESS ",w.wave," remaining ",w.left," spawn queue ",w.roster.size()," p ",p.position)
				for f: Splicer in g.foes.values():
					if f.hp>0: print("  active ",f.kind," ",f.position," HP ",f.hp," stuck ",f.brain.stuck," target ",f.memory)
	print("RUN ",w.stats," distance ",walked," seconds ",w.time)
	check(w.win and w.wave==3 and walked>150. and g.story.kills>15,"Solo patrol, three fights, physical evacuation and debrief")

func access(g: Session,op: String,id: int,offset:=Vector3(0,0,1.9)) -> bool:
	var p:=g.me
	for item: Dictionary in g.level.things:
		if item.op!=op or item.id!=id: continue
		p.position=Vector3(item.p.x,4.05 if item.p.y>3 else .05,item.p.z)+offset
		p.velocity=Vector3.ZERO
		point(p,item.p)
		await ticks(4)
		var focus:=g.focus(p)
		if focus.get("op","")!=op or focus.id!=id: print("FOCUS ",op," ",id," ",focus," ",p.position)
		if focus.get("op","")!=op or focus.id!=id: return false
		g.command("use")
		await ticks(2)
		return true
	return false

func features(g: Session) -> void:
	var w:=g.watch
	var p:=g.me
	var site:=w.site
	var path:="user://survival-test.sav"
	g.command("weapon",4)
	g.command("power",3)
	check(p.weapon==1 and p.ability==0,"Host rejects unowned gun and gene")
	check(await access(g,"forge",0,Vector3(1.81,0,0)) and g.shop and g.counter==1,"Armory reachable using E")
	g.command("buy",0)
	g.command("buy",0)
	check(p.gear.has_gun(2) and p.weapon==2 and p.bag.money==27,"Single purchase and duplicate rejection")
	g.close_panel()
	check(await access(g,"genes",0,Vector3(-1.81,0,0)) and g.shop and g.counter==2,"Gene station reachable using E")
	g.command("buy",0)
	g.command("buy",2)
	check(p.gear.powers==3 and p.gear.adam==4,"ADAM and insufficient funds")
	g.close_panel()
	p.bag.money=1600
	p.gear.adam=500
	for i in range(1,8): p.gear.buy(p,2,i)
	for i in range(1,8): p.gear.buy(p,1,i)
	check(p.gear.weapons==31 and p.gear.powers==31 and p.gear.upgrades[4]==13 and p.gear.charges==18 and p.gear.perks==15,"Weapons, perks, ammo and attachments")
	for j in 3:
		var pos: Vector3=Defence.GATES[j]+Vector3.UP*1.24
		check(not g.ray(pos+Vector3.RIGHT,pos+Vector3.LEFT,1).is_empty(),"Gate %d blocks passage"%j)
		check(await access(g,"gate",j,Vector3(1.45,0,0)) and g.ray(pos+Vector3.RIGHT,pos+Vector3.LEFT,1).is_empty(),"Gate %d opens"%j)
	check(await access(g,"board",0) and site.boards[0]==150,"Rebuild barrier")
	check(await access(g,"panel",0) and site.hacked,"Camera circuit")
	check(await access(g,"trap",0) and site.armed==1,"Arm discharge plate")
	for i in [6,7]: check(await access(g,"file",i) and site.papers&(1<<i),"Document %d"%i)
	check(await access(g,"wire",0) and site.reels==1,"Press recording")
	check(await access(g,"press",0) and site.alarm and not site.printed,"Wrong plate sets alarm")
	check(await access(g,"press",1) and site.printed,"Publish correction")
	w.packages=1
	check(not site.available(g,"pharmacy",0),"Shutter closed before delivery")
	check(await access(g,"parcel",0) and w.packages==2,"Medical parcel")
	check(await access(g,"desk",-1) and w.packages==3,"Deliver parcel")
	p.hp=100
	p.eve=100.
	check(await access(g,"pharmacy",0) and site.treated==0,"A healthy resident keeps their dose")
	p.hp=44
	p.eve=15.
	g.command("use")
	g.command("use")
	check(p.hp==79 and p.eve==55. and site.treated==1,"The pharmacy treats each slot only once")
	var posted:=Survival.new()
	posted.unpack(bytes_to_var(var_to_bytes(w.pack())))
	check(posted.site.treated==1 and posted.packages==3,"Late clients see an open pharmacy and a used dose")
	var spare:=g.join_player(278,1)
	spare.position=p.position+Vector3.RIGHT*.93
	spare.hp=86
	spare.eve=75.
	point(spare,preload("res://finch/dispensary.gd").PICKUP)
	g.use(spare)
	check(spare.hp==100 and spare.eve==100. and site.treated==3,"Second resident has an independent capped dose")
	g.players.erase(278)
	spare.queue_free()
	p.hp=100
	p.eve=100.
	site.blackout=true
	check(await access(g,"generator",0) and not site.blackout,"Restore power")
	site.flood=true
	check(g.level.pool_id(Vector3(0,.1,14))>=0 and g.level.pool_id(Vector3(0,.1,2))<0,"Flood conductivity is local")
	w.site.flood=false
	check(SAVE.write(g,path),"Save at prep")
	var data:=SAVE.read(path)
	check(data.size()==10 and data[8][24]==site.pack() and data[2][18]==p.gear.pack(),"Round trip defensive state and gear")
	var nav:=p.get_world_3d().navigation_map
	for at: Vector3 in [Defence.PAPERS[6],Defence.PAPERS[7],Vector3(-67,0,-118),w.EXIT_POINT]:
		var steps:=NavigationServer3D.map_get_path(nav,FloorPlan.START,at,true)
		check(steps.size()>1 and steps[-1].distance_to(at)<2.2,"Nav path "+str(at))
	p.position=Vector3(0,4.05,36)
	var foe:=g.spawn(6,Vector3(0,4.05,34.2))
	await ticks(3)
	point(p,foe.position+Vector3.UP*1.21)
	g.command("power",3)
	g.command("cast")
	check(foe.freezing>2.,"Freeze enemy")
	g.command("weapon",0)
	var before:=foe.hp
	p.delay=0.
	g.command("fire")
	check(before-foe.hp>=129 and foe.freezing==0,"Shatter ice with wrench")
	foe.hurt(999,1)
	var boss:=g.spawn(4,Vector3(0,4.03,30.8))
	await ticks(16)
	check(boss.guarding,"Guardian tolerates distance")
	boss.hurt(5,1)
	check(not boss.guarding and boss.hp<boss.limit,"Guardian defends on damage")
	var target:=g.spawn(0,Vector3(0,4.05,33.8))
	await ticks(3)
	g.command("power",4)
	p.power_delay=0.
	point(p,target.position+Vector3.UP)
	g.command("cast")
	check(target.swarm>0.,"Swarm applied")
	g.command("power",1)
	p.position=Vector3(3,.1,15.2)
	await ticks(3)
	p.power_delay=0.
	p.eve=99.
	point(p,Defence.FUEL[0]+Vector3.UP)
	g.command("cast")
	check(site.fuel&1,"Ignite fuel")
	w.roster.clear()
	g.command("ready")
	await ticks(3)
	check(site.treated==3,"Readiness cannot refresh a dose taken during prep")
	check(w.phase==Survival.Phase.FIGHT and not SAVE.write(g,path),"No save in combat")
	p.invulnerable=0.
	p.damage(1000,true)
	await ticks(3)
	check(p.life==Resident.Life.DEAD and p.timer>3. and w.phase==Survival.Phase.FIGHT,"First death starts reconstruction")
	await ticks(243)
	check(p.life==Resident.Life.ALIVE and p.gear.vita==0 and p.gear.perks&8 and p.invulnerable>0.,"Free return precedes optional perk")
	p.invulnerable=0.
	p.damage(1000,true)
	await ticks(248)
	check(not p.gear.perks&8 and p.hp>0 and w.phase==Survival.Phase.FIGHT,"Extra life consumed")
	p.invulnerable=0.
	p.damage(1000,true)
	await ticks(3)
	check(w.phase==Survival.Phase.REPORT and not w.win,"Team wipe")

func enter_party(id: int) -> Session:
	app.connect_port=Events.PORT+id if "loss" in args else Events.PORT
	# Follow the public Host game / Join game path. The direct LAN test
	# uses only an IPv4 address assigned to this test machine.
	if id==0:
		app.screen.activate(app.screen.MAIN.find("Создать игру"))
		app.screen.activate(0)
	else:
		var address:="127.0.0.1"
		if "lan" in args:
			for adapter: String in IP.get_local_addresses():
				if adapter.contains(":") or adapter.begins_with("127."): continue
				if adapter.is_valid_ip_address():
					address=adapter
					break
			print("Direct ENet via ", "loopback" if address=="127.0.0.1" else "local IPv4 adapter")
		app.screen.activate(app.screen.MAIN.find("Подключиться"))
		app.screen.ip.text=address
		app.screen.ip.text_submitted.emit(address)
	var until:=Time.get_ticks_msec()+40000
	while Time.get_ticks_msec()<until:
		await ticks(1)
		if app.screen is Session:
			app.screen.automated=true
			if app.screen.me: return app.screen
	return null

func party(id: int) -> void:
	Prefs.capacity=4
	# The host is Ruth. The fourth connection, not the host, gets slot zero.
	Prefs.officer=[3,1,2,0][id]
	Prefs.seat_id=406500+id
	Prefs.language="ru" if id==0 else "en"
	TranslationServer.set_locale(Prefs.language)
	var g:=await enter_party(id)
	check(g!=null,"Connected %d"%id)
	if not g: return
	check(g.me.slot==Prefs.officer,"Chosen officer in network session %d"%id)
	if id==0:
		g.watch.roll.seed=79021
		print("READY FOR GUESTS")
	var fell:=false
	if id==2:
		var before:=g.latest
		var initial:=Prefs.brightness
		press(g,KEY_ESCAPE)
		press(g,KEY_DOWN)
		press(g,KEY_ENTER)
		press(g,KEY_DOWN)
		press(g,KEY_ENTER)
		press(g,KEY_RIGHT)
		for i in 18:
			await ticks(1)
			if member(g,1) and member(g,1).life==Resident.Life.DOWN: fell=true
		check(g.video_open and not get_tree().paused and g.latest>before and Prefs.brightness==initial+5,"Live graphics leave client snapshots running")
		press(g,KEY_LEFT)
		press(g,KEY_ESCAPE)
		press(g,KEY_ESCAPE)
		press(g,KEY_ESCAPE)
		var before_walk:=g.me.position
		g.me.move=Vector2.UP
		await ticks(6)
		check(g.me.position.z<before_walk.z-.06 and g.me.steps.size()>0,"Guest walks on resume with packets in flight")
		press(g,KEY_ESCAPE)
		g.inputs()
		for i in 38:
			await ticks(1)
			if member(g,1) and member(g,1).life==Resident.Life.DOWN: fell=true
		check(g.me.move==Vector2.ZERO and g.me.position.distance_to(g.me.target)<.1,"Esc stops the guest at the shared position")
		press(g,KEY_ESCAPE)
	if id==3: check(g.watch.wave>0 and g.watch.site.boards[0]>0,"Late join receives wave and barricade")
	var start:=Time.get_ticks_msec()
	var seen:=false
	var recovered:=false
	var rejoined:=false
	var ready_wave:=-1
	var max_roster:=0
	var max_foes:=0
	var ping_sum:=0
	var pings:=0
	var evac:=false
	var server_id:=0
	var early:=false
	var other:=0
	var saw_fire:=false
	var saw_special:=false
	for frame in 20000:
		await ticks(1)
		if Time.get_ticks_msec()>start+200000 or not is_instance_valid(g): break
		var p:=g.me
		var w:=g.watch
		var n:=g.players.size()
		for remote: Resident in g.players.values():
			if remote!=p and remote.shown_shot>0 and remote.shot_count>0 and remote.rig.kick>0.: saw_fire=true
		for f: Splicer in g.foes.values():
			if f.kind>=Splicer.Kind.BULWARK: saw_special=true
		max_foes=maxi(max_foes,g.foes.size())
		max_roster=maxi(max_roster,n)
		if frame%60==0 and g.ping>0:
			ping_sum+=g.ping
			pings+=1
		if frame%720==0: print("PROGRESS ",id," n ",n," wave ",w.wave," left ",w.left," ms ",g.ping," HP ",p.hp," t ",roundi(w.time))
		if w.phase==Survival.Phase.REPORT:
			seen=true
			print("NET RESULT ",id," ",w.stats," kills ",g.story.kills," max active ",max_foes," frames ",g.latest," mean RTT ",ping_sum/maxi(1,pings))
			check(w.win and w.wave==3 and w.seats==15 and w.stats[3][1]>=1 and g.story.kills>15,"Shared evacuation and stats")
			break
		if w.wave==0:
			if id==0 and n>=3 and not fell:
				fell=true
				check(await access(g,"board",0) and w.site.boards[0]==150,"Paid barricade synchronizes")
				p.position=FloorPlan.START
				p.velocity=Vector3.ZERO
				await ticks(8)
				var friend:=member(g,1)
				friend.invulnerable=0.
				w.rules.friendly=false
				g.deal_damage(friend,45,p.team,p.uid)
				check(friend.hp==100,"Friendly fire off")
				w.rules.friendly=true
				g.deal_damage(friend,40,p.team,p.uid)
				check(friend.hp==86,"Friendly fire on")
				w.rules.friendly=false
				friend.damage(200,false)
				await ticks(46)
				g.command("use")
				check(friend.life==Resident.Life.ALIVE and friend.gear.vita==1,"Rescue keeps personal return")
				# Exercise the authoritative timer and its network snapshots.
				p.invulnerable=0.
				p.damage(500,false)
				p.timer=.05
				await ticks(255)
				check(p.life==Resident.Life.ALIVE and p.gear.vita==0 and p.position.distance_to(Meridian.return_point(g.story.checkpoint,3))<.25,"Host recovered in hotel chamber")
				p.position=FloorPlan.START
				server_id=g.assignments.get(406502,-1)
			if id!=0 and member(g,1) and member(g,1).life==Resident.Life.DOWN: fell=true
			if w.stats[3][1]>0 and n>=3 and ready_wave<0:
				if id==2:
					for attempt in 5:
						var aim:=Defence.FORGES[0]+Vector3.UP*1.35
						point(p,aim)
						if p.position.distance_to(Defence.FORGES[0])>2.65:
							p.move=Vector2.UP
							await ticks(25)
							p.move=Vector2.ZERO
							await ticks(24)
						point(p,aim)
						await ticks(15)
						print("STORE ",p.slot," ",p.position," ",g.focus(p).get("op","none")," ",p.bag.money)
						if not g.shop: g.command("use")
						await ticks(36)
						if g.shop:
							g.command("buy",0)
							await ticks(42)
							g.close_panel()
						if p.gear.has_gun(2): break
					check(p.gear.has_gun(2),"Remote armory purchase")
				g.command("ready")
				ready_wave=0
			continue
		if w.wave==1 and not early:
			early=true
			if id==0: print("LATE GUEST MAY JOIN")
			if id in [1,2]:
				check(fell and w.stats[3][1]==1,"Down and revival replicated")
				check(member(g,3).gear.vita==0 and p.gear.vita==1,"Spent return replicated separately for each player")
		if id==2 and not rejoined and w.wave>=1 and max_roster==4:
			var slot:=p.slot
			var money:=p.bag.money
			g.set_physics_process(false)
			app.peer.get_peer(1).peer_disconnect()
			await ticks(33)
			app.home("")
			await ticks(50)
			Prefs.officer=0 # Reconnect keeps the original slot, even if the preferred officer changed.
			g=await enter_party(id)
			if not g:
				check(false,"Reconnected")
				return
			rejoined=true
			check(g.me.slot==slot and g.me.gear.has_gun(2) and g.me.bag.money>=money,"Rejoin same slot and inventory")
			continue
		if id==0 and max_roster==4:
			if n<4: other=1
			if n==4 and other>0: recovered=member(g,server_id)!=null and member(g,server_id).gear.has_gun(2)
		if w.phase==Survival.Phase.PREP and ready_wave!=w.wave and n==4:
			ready_wave=w.wave
			g.command("ready")
		elif w.phase==Survival.Phase.FIGHT:
			defend(g,frame)
		elif w.phase==Survival.Phase.EXIT and id==0 and not evac:
			# Physical traversal is exercised separately by patrol(). Isolate
			# the four-party hold and authoritative outcome here.
			evac=true
			for member_p: Resident in g.players.values():
				member_p.position=w.EXIT_POINT+Session.OFFSET[member_p.slot]
				member_p.velocity=Vector3.ZERO
		if p.life==Resident.Life.ALIVE and g.patient(p) and frame%20==0: g.command("use")
	if id==0: check(recovered,"Host observed disconnect and resume after late join")
	if id==2: check(rejoined,"Rejoin occurred")
	check(saw_fire and saw_special,"Remote shot animation and specialist enemy replicated")
	check(seen and max_roster==4 and max_foes>0,"Roster, live combat and final report")
	if id==0: await ticks(120)

func frame_at(g: Session,at: Vector3,to: Vector3,label: String) -> void:
	g.me.position=at+Vector3.UP*.04
	g.me.velocity=Vector3.ZERO
	point(g.me,to)
	await ticks(3)
	await capture(label)

func tour(g: Session) -> void:
	g.watch.air=0.
	await frame_at(g,Vector3(-29.5,0,-15.34),Vector3(-33,2.13,-23.9),"clinic")
	await frame_at(g,Vector3(-48.4,0,45.98),Vector3(-56,2.43,53.35),"garden")
	await frame_at(g,Vector3(-55.45,0,48.36),Vector3(-56,1.31,50.4),"needle")
	g.command("use")
	await frame_at(g,Vector3(-67.4,4,62.24),Vector3(-56,3.8,53.9),"bridge")
	await frame_at(g,Vector3(-65.04,4,61.91),Vector3(-62.85,5.1,64.22),"mike")
	await frame_at(g,Vector3(-78,0,-113.6),Vector3(-70,3.82,-128),"precinct")
	await frame_at(g,Vector3(-57.4,0,-157.6),Vector3(-73,2.38,-163.4),"press")
	check(g.level.dressing_layer.is_visible_in_tree() and not g.level.scenery.is_visible_in_tree(),"Supplies still visible from the press, distant garden culled")
	g.watch.air=0.
	await frame_at(g,Vector3(-40.66,0,-19.05),Vector3(-40.84,1.92,-23.28),"shutter")
	g.watch.packages=1
	check(await access(g,"parcel",0) and await access(g,"desk",-1) and g.watch.packages==3,"Pharmacy opened by handing over supplies")
	g.watch.time+=2.
	await frame_at(g,Vector3(-41.69,0,-20.71),Vector3(-41.26,1.54,-23.31),"pharmacy")
	check(g.level.post.pharmacy.inside.visible and g.level.post.pharmacy.grille.scale.y<.14,"Counter opens in the rendered scene")
	print("PASS  District captures")

func lyre_checks(g: Session) -> void:
	const L:=Defence.Lyre
	await ticks(26)
	g.set_physics_process(false)
	var w:=g.watch
	var p:=g.me
	var job:=w.site.lyre
	var nav:=p.get_world_3d().navigation_map
	await wait_for_navigation(nav)
	for goal: Vector3 in [L.LISTEN,L.TABLE+Vector3.LEFT*1.97,L.BELL+Vector3.FORWARD*1.93]:
		var path:=NavigationServer3D.map_get_path(nav,p.position,goal,true)
		print("Walk from ",p.position," to ",goal," steps ",path.size()," endpoint ",path[-1] if path.size() else null)
		check(not path.is_empty() and path[-1].distance_to(goal)<.56 and path[0].distance_to(p.position)<.56,"Walkable route from hotel to %s"%goal)
	var waltz:=load("res://assets/score/lyre.ogg") as AudioStream
	check(waltz!=null and absf(waltz.get_length()-L.ROLL_SECONDS)<.1,"The final bar matches the kitchen timer")
	check(not job.available(w,1) and not job.available(w,2),"The kitchen waits for the last bar")
	check(await access(g,"lyre",0,Vector3(0,0,-1.7)) and job.playing(w),"Start the pneumatic piano from the floor")
	var at:=w.time
	w.time+=8.
	check(not job.available(w,0) and job.song_wave==w.wave,"One roll per wave, even with repeated use")
	check(SAVE.write(g,"user://lyre.sav"),"Checkpoint during performance")
	var snap:=SAVE.read("user://lyre.sav")
	var copy:=Survival.new()
	copy.unpack(snap[8])
	check(copy.site.lyre.playing(copy) and is_equal_approx(copy.time-copy.site.lyre.song_start,8.),"Restore the bar, not just the piano switch")
	copy.site.unpack(w.site.pack().slice(0,17))
	check(copy.site.lyre.available(w,0) and copy.site.lyre.meal==L.Meal.SEALED,"S2.1 saves have a fresh supper club")
	p.position=Vector3(38,.04,13)
	var thief:=g.spawn(Splicer.Kind.THUGGISH,Vector3(40.5,.04,17.4))
	thief.brain.step(thief,g,.016)
	check(thief.brain.listening and thief.agent.target_position.distance_to(L.LISTEN)<2.1,"A nearby attacker diverts to the stage")
	thief.hurt(1,p.uid)
	thief.brain.step(thief,g,.016)
	check(not thief.brain.listening and thief.brain.ignored_roll==w.wave,"Even a glancing hit breaks the distraction")
	var guard:=g.spawn(Splicer.Kind.DRONE,Vector3(41.,1.,15.))
	check(not guard.brain.hears_roll(guard,g,p),"The music cannot hack security")
	var scout:=g.spawn(Splicer.Kind.SPIDER,Vector3(40.,.04,18.))
	scout.brain.step(scout,g,.016)
	w.time=at+10.3
	scout.brain.decision=0.
	scout.brain.step(scout,g,.016)
	check(not scout.brain.listening and job.playing(w),"The ambush window ends before the music")
	w.time=at+24.1
	w.air=0.
	job.update(g)
	check(job.meal==L.Meal.SERVED and w.radio==15 and not job.available(w,0),"Table four opens once after the last chord")
	var split:=job.pack()
	var mate:=g.join_player(192,2)
	mate.position=L.BELL+Vector3(0,.05,-1.95)
	point(mate,L.BELL+Vector3(0,1.29,-.23))
	g.combat.act(mate,"use",L.ORDER+1)
	check(g.focus(mate).get("id")==2 and job.meal==L.Meal.SERVED,"An old order for table four cannot ring the bell")
	p.hp=40
	mate.hp=90
	var stock:=int(mate.bag.supplies[0])
	check(await access(g,"lyre",1,Vector3(-1.72,0.,0.)) and job.meal==L.Meal.PATROL,"Take dinner for the patrol")
	g.combat.act(mate,"use",L.ORDER+2)
	check(w.radio==16 and p.hp==75 and mate.hp==100 and mate.bag.supplies[0]==stock+1 and not mate.kitchen_aid(),"One shared meal, capped healing, no second reward")
	job.unpack(split)
	check(await access(g,"lyre",2,Vector3(0,0,-1.7)) and w.radio==17 and job.meal==L.Meal.KITCHEN,"Leave the meal with the kitchen instead")
	mate.invulnerable=0.
	mate.damage(300,false)
	check(mate.life==Resident.Life.DOWN and mate.timer==22.,"Six more seconds to reach the wounded")
	mate.revive(false)
	check(mate.invulnerable==5.,"Two extra seconds of protection")
	w.wave+=1
	w.time+=2.
	check(await access(g,"lyre",0,Vector3(0,0,-1.7)) and job.playing(w),"A new wave allows a new distraction")
	w.time+=25.
	job.update(g)
	copy.unpack(bytes_to_var(var_to_bytes(w.pack())))
	check(copy.site.lyre.meal==L.Meal.KITCHEN and not copy.site.lyre.available(copy,1),"Late arrivals inherit the choice across waves")

func garden_checks(g: Session) -> void:
	await ticks(26)
	var w:=g.watch
	var p:=g.me
	var f:=w.site.finch
	var map:=p.get_world_3d().navigation_map
	await wait_for_navigation(map)
	var disc:=Vector3(-56,0,48.2)
	for pair in [[Vector3(-35,0,41),disc],[Vector3(-78,0,41),disc],[disc,Vector3(-63,4,62.63)],[disc,Vector3(-49,4,62.63)],[disc,Vector3(-56,0,63.26)],[Vector3(-28,0,-14),Vector3(-28,0,-28)],[Vector3(-46,0,-14),Vector3(-46,0,-28)]]:
		var path:=NavigationServer3D.map_get_path(map,pair[0],pair[1],true)
		print("Route ",pair," count ",path.size()," bounds ",path[0] if path.size() else null," end ",path[-1] if path.size() else null)
		check(path.size()>0 and path[-1].distance_to(pair[1])<.56 and path[0].distance_to(pair[0])<.56,"Walkable %s -> %s"%pair)
	check(FloorPlan.area(disc)==20 and FloorPlan.area(Vector3(-35,0,41))==1,"Garden map position")
	var approach:=Vector3(0,0,-1.62)
	check(await access(g,"finch",0,approach) and w.radio==26 and f.heard==1,"Side A starts the new recording")
	g.command("use")
	check(f.stage==1,"Double activation does not cut short the voice")
	await ticks(604)
	check(await access(g,"finch",1,approach) and w.radio==27 and f.stage==2,"Turn over the record")
	await ticks(602)
	var split:=w.pack().duplicate(true)
	var wallet:=p.bag.money
	p.bag.money=39
	check(await access(g,"finch",3,approach) and p.bag.money==39 and f.stage==2,"Fare is checked before smuggling")
	p.bag.money=wallet
	g.combat.act(p,"use",2002)
	check(f.stage==2 and p.bag.money==wallet,"Wrong or delayed intent cannot purchase freight")
	g.command("use")
	g.command("use")
	check(f.stage==5 and p.bag.money==wallet-40 and f.heard==11 and w.radio==29 and p.bag.supplies[0]==3,"Unlisted passage once, shared medical aid")
	w.unpack(split)
	p.bag.money=wallet
	check(await access(g,"finch",2,approach) and f.stage==3 and w.roster.size()==3,"Read the manifest and alert a patrol")
	await ticks(64)
	p.position=Defence.Finch.MIKE-Vector3.UP*4
	await ticks(5)
	var before:=f.elapsed
	await ticks(60)
	check(is_equal_approx(f.elapsed,before) and before>1.,"No radio progress through the gallery floor")
	var peer:=g.join_player(231,1)
	peer.position=Defence.Finch.MIKE+Vector3(1,.05,-1.74)
	p.position=Defence.Finch.MIKE+Vector3(-1,.05,-1.74)
	await ticks(60)
	check(absf(f.elapsed-before-1.)<.051,"Two guards do not double the clock")
	p.position=disc
	check(SAVE.write(g,"user://finch.sav"),"Mid-broadcast checkpoint")
	var snap:=SAVE.read("user://finch.sav")
	var restored:=Survival.new()
	restored.unpack(snap[8])
	check(restored.site.finch.stage==3 and is_equal_approx(restored.site.finch.elapsed,f.elapsed),"Radio clock, outcome and log survive F5")
	var older:=w.site.pack().slice(0,16)
	restored.site.treated=15
	restored.site.unpack(older)
	check(restored.site.treated==0 and restored.site.finch.stage==3,"Finch saves without rations remain readable")
	var old:=w.site.pack().duplicate(true)
	old.resize(15)
	restored.site.unpack(old)
	check(restored.site.finch.stage==0,"Old S1 post data loads with no prior record")
	await ticks(980)
	check(f.stage==4 and f.heard==7 and w.radio==28 and p.bag.money==wallet+35 and peer.bag.money==117,"Relief guard completes broadcast, both players paid once")
	var late:=Survival.new()
	late.unpack(bytes_to_var(var_to_bytes(w.pack())))
	check(late.site.finch.stage==4 and late.radio==28 and late.site.finch.heard==7,"Late join snapshot retains only the played ending")
	w.site.treated=15
	w.wave=1
	w.clear_wave(g)
	check(w.site.treated==0,"A new preparation period replenishes the pharmacy")
	for i in 4:
		var file: AudioStream=load("res://assets/nina/finch%d.ogg"%i)
		check(file and absf(file.get_length()-10.)<.04,"Decodable ten-second voice cue %d"%i)
	g.depart(231)

func guardian_frames(g: Session) -> void:
	g.watch.air=0.
	var p:=g.me
	# Keep the players still for inspection. The animation uses the same rig and
	# scene lights as a live wave, including the state transmitted to clients.
	var f:=g.spawn(4,Vector3(-29.21,.08,-20.4))
	f.rotation.y=PI
	f.brain.decision=10.
	p.position=Vector3(-29.91,.04,-16.29)
	point(p,Vector3(-29.85,1.18,-20.5))
	await ticks(5)
	await capture("watch")
	f.special_model.time=2.62
	await ticks(16)
	await capture("kneel")
	f.brain.decision=0.
	await ticks(13)
	check(f.guarding and f.warning>0. and f.special_model.last_state==3,"Visual warning before charge")
	await capture("warning")
	f.angered(g)
	await ticks(6)
	await capture("defend")
	f.vulnerable=2.46
	await ticks(6)
	await capture("charge")
	f.queue_free()
	g.foes.erase(f.eid)
	await ticks(2)
	f=g.spawn(8,Vector3(-29.21,.08,-20.4))
	f.rotation.y=PI
	f.brain.decision=10.
	await ticks(5)
	await capture("riveter")
	print("PASS  Guardian state captures")

func grounding(g: Session) -> void:
	# Exercise the real attachments against the physics floor of Finch's west
	# staircase. Only the guardian's path is prescribed. No mock floor queries.
	await ticks(6)
	OS.set_environment("CHECK_SKINS","1")
	var f:=g.spawn(4,Vector3(-71,0,50.4))
	f.rotation.y=PI
	var suit:=preload("res://actors/diving.gd").new()
	f.add_child(suit)
	suit.build(f)
	f.speed=2.
	var error:=0.
	var step:=0.
	for i in 389:
		var z:=50.4+i/30.
		f.position=Vector3(-71,clampf((z-51.)*.4,0.,4.),z)
		var prev:=suit.child.global_position
		suit.animate(f,1./60.)
		suit.brace(f)
		var at:=suit.child.global_position
		step=maxf(step,prev.distance_to(at))
		error=maxf(error,absf(at.y-clampf((at.z-51.)*.4,0.,4.)))
	print("STAIRS max floor error ",error," largest step ",step," final ",suit.child.global_position)
	check(suit.child.global_position.y>3.97 and error<.09,"Sister reaches the gallery and stays on the ramp")
	check(step<.115,"No snap while ascending with guardian")
	f.speed=0.
	suit.time=2.8
	for i in 47: suit.animate(f,1./60.)
	check(suit.search>.9,"Kneels only after stopping")
	f.guarding=false
	var start:=suit.child.global_position
	for i in 42: suit.animate(f,1./60.)
	check(suit.last_state==1 and suit.child.global_position.distance_to(start)>.6,"Retreat once the guardian engages")
	f.vulnerable=2.4
	suit.animate(f,1./60.)
	check(suit.last_state==2 and suit.faceglass.get_shader_parameter("surge")==1.,"Exposed visor feedback")
	OS.unset_environment("CHECK_SKINS")

func guarding(g: Session) -> void:
	var p:=g.me
	var b:=g.spawn(4,Vector3(-29.21,.08,-20.4))
	var other:=g.join_player(197,1)
	p.position=Vector3(-29,.04,-14.5)
	b.seek_id=p.uid
	other.position=Vector3(-29.38,.04,-16.39)
	await ticks(29)
	check(b.guarding and b.warning>0. and b.brain.target==197,"Closest player gets a warning instead of the old target")
	var copy:=g.spawn(4,Vector3(-52,.06,47))
	var msg:=b.report()
	copy.receive(msg,true)
	check(copy.guarding and copy.warning==b.warning,"Guard warning reaches remote copy")
	copy.receive(msg.slice(0,20),true)
	check(copy.guarding and copy.warning==0.,"Older snapshots clear an active warning")
	g.foes.erase(copy.eid)
	copy.queue_free()
	other.position=Vector3(-31,.05,-14.3)
	await ticks(27)
	check(b.guarding and b.warning==0.,"Backing out prevents an attack")
	other.position=Vector3(-29.38,.04,-16.39)
	await ticks(81)
	check(b.guarding and b.warning>0.,"A new approach has its full grace period")
	await ticks(42)
	check(not b.guarding and b.warning==0.,"Ignoring the warning triggers defence")

func model_frames(g: Session) -> void:
	g.watch.air=0.
	var p:=g.me
	var crew: Array[Resident]=[]
	for i in 3:
		var mate:=g.join_player(192+i,i+1)
		crew.append(mate)
		mate.position=Vector3(-30.8+1.12*i,.05,-20.4)
		mate.weapon=[2,1,3][i]
		mate.bag.ammo[mate.weapon]=4
		mate.bag.supplies[mate.weapon+1]=12
		point(mate,Vector3(-24,1.48,-11))
		mate.buttons=Resident.InputFlag.AIM
		mate.last_input=0.
	crew[0].gear.upgrades[2]=6
	crew[1].position.z+=.28
	crew[2].buttons|=Resident.InputFlag.DUCK
	await ticks(6)
	await frame_at(g,Vector3(-29.5,0,-16.46),Vector3(-29.6,1.12,-20.4),"officers")
	g.combat.act(crew[1],"fire",-1)
	g.combat.act(crew[0],"fire",-1)
	await capture("fire")
	check(crew[1].shot_count==1 and crew[1].rig.muzzle!=null,"Firing animations from both barrels")
	crew[1].start_reload()
	crew[0].start_reload()
	crew[2].last_input=0.
	crew[2].buttons=Resident.InputFlag.DUCK
	await ticks(17)
	await frame_at(g,Vector3(-28.13,0,-18.72),Vector3(-29.59,1.29,-20.4),"reload")
	await frame_at(g,Vector3(-29.1,0,-23.9),Vector3(-29.54,1.36,-20.4),"uniform")
	var key:=InputEventKey.new()
	key.keycode=KEY_F7
	key.pressed=true
	Input.parse_input_event(key)
	await frame_at(g,Vector3(-29.5,0,-15.16),Vector3(-30,1.24,-20.1),"third")
	check(p.inspection and p.rig.visible and not p.view.visible,"F7 body view")
	key.pressed=false
	Input.parse_input_event(key)
	await ticks(3)
	check(not p.inspection and p.view.visible,"Release restores first person")

func adversaries(g: Session) -> void:
	g.watch.air=0.
	var enemies: Array[Splicer]=[]
	for i in 3:
		var f:=g.spawn(9+i,Vector3(-30.8+1.26*i,.05,-20.4))
		f.brain.decision=10.
		f.rotation.y=PI+.14*(i-1)
		f.cooldown=10.
		enemies.append(f)
	await ticks(6)
	await frame_at(g,Vector3(-29.5,0,-16.46),Vector3(-29.6,1.12,-20.4),"raiders")
	enemies[1].vulnerable=1.28
	enemies[2].vulnerable=.96
	enemies[2].position.z-=.64
	await ticks(6)
	await frame_at(g,Vector3(-28.45,0,-17.4),Vector3(-29.78,1.22,-20.4),"spark")
	check(enemies[1].outfit.glow.visible and enemies[0].outfit.raise>.98,"Welder telegraph, guard up")
	enemies[0].vulnerable=1.1
	await ticks(9)
	await frame_at(g,Vector3(-31.5,0,-18.54),Vector3(-30.26,1.11,-20.4),"open")
	check(enemies[0].outfit.raise<.1,"Dropped shield after bash")
	print("PASS  Encounter captures")

func squad(g: Session) -> void:
	g.set_physics_process(false)
	var p:=g.me
	var w:=g.watch
	check(preload("res://world/house_lights.gd").valid(),"All 21 landmarks lie within the named district")
	var clips_ok:=true
	for cue in ["clank","rasp","shriek","sputter","whine","hullcreak","station","valve","porcelain"]:
		clips_ok=clips_ok and Audio.clip(cue) is AudioStreamOggVorbis and Audio.clip(cue).get_length()>1.
	check(clips_ok and Audio.clip("hull") is AudioStreamWAV,"Independent combat, ambience and base hull recordings")
	var mate:=g.join_player(192,2)
	p.buttons=Resident.InputFlag.AIM
	p.shot_count=10
	mate.receive(p.report(true),true)
	check(mate.shown_shot==10 and mate.rig.kick==0. and mate.buttons&Resident.InputFlag.AIM and p.report().size()==20,"Late join snapshots don't replay old shots or extend saves")
	p.shot_count+=1
	mate.receive(p.report(true),false)
	check(mate.rig.kick>0. and mate.shown_shot==11,"Lost unreliable fire event recovered from snapshot")
	mate.rig.kick=.2
	mate.show_shot(11)
	check(is_equal_approx(mate.rig.kick,.2),"Duplicate fire event doesn't restart recoil")
	for v in 12:
		check(w.rules.vitality(v,3,4)>w.rules.vitality(v,3,1) and Splicer.NOISE[v]!="","Enemy %d scales with squad and has a cue"%v)
	for wave in 4:
		w.roster.clear()
		w.start_wave(g)
		var present:=w.roster.has(Splicer.Kind.BULWARK)
		var arc:=w.roster.has(Splicer.Kind.WELDER)
		var nurse:=w.roster.has(Splicer.Kind.ORDERLY)
		check([w.left>=11,present,arc and nurse,arc and nurse and present][wave],"Wave %d composition"%(wave+1))
	var guard:=g.spawn(Splicer.Kind.BULWARK,Vector3(-29,.04,-20.4))
	guard.rotation.y=PI
	p.position=Vector3(-29,.04,-16.)
	p.invulnerable=0.
	mate.position=Vector3(-21,.04,-16.)
	await ticks(3)
	point(p,guard.position+Vector3.UP)
	p.weapon=1
	p.delay=0.
	g.combat.act(p,"fire",-1)
	check(guard.hp==guard.limit and guard.deflect_until>0. and p.shot_count==12,"Steel deflects a frontal shot, still spends a round")
	g.combat.act(p,"fire",-1)
	check(p.shot_count==12,"Cooldown cannot produce a phantom muzzle flash")
	check(not guard.deflects(Vector3.RIGHT,guard.position+Vector3.UP,false) and not guard.deflects(Vector3.FORWARD,guard.position+Vector3.UP*1.63,false),"Flanks and head bypass shield")
	p.delay=0.
	p.gear.ammo_kind=1
	p.gear.charges=1
	g.combat.act(p,"fire",-1)
	check(guard.hp<guard.limit,"AP ammunition penetrates plate")
	guard.stun=0.
	guard.vulnerable=1.
	check(not guard.braced(),"Shield opens after a bash")
	var arc:=g.spawn(Splicer.Kind.WELDER,Vector3(-30.4,.04,-20.4))
	arc.cooldown=0.
	arc.brain.step(arc,g,.016)
	check(arc.brain.charging_target==p.uid and arc.vulnerable>1. and p.hp==100,"Arc gives warning before damage")
	arc.freezing=.5
	arc.brain.step(arc,g,.016)
	check(arc.brain.charging_target==0 and p.hp==100,"Freeze cancels charge")
	arc.freezing=0.
	arc.cooldown=0.
	arc.brain.step(arc,g,.016)
	p.position=Vector3(-29,.04,1.)
	arc.brain.step(arc,g,.016)
	check(arc.brain.charging_target==0 and p.hp==100,"Breaking range cancels charge")
	p.position=Vector3(-29,.04,-16.)
	arc.cooldown=0.
	arc.brain.step(arc,g,.016)
	for i in 83: arc.brain.step(arc,g,.016)
	check(p.hp<100 and arc.brain.charging_target==0 and arc.cooldown>2.,"Continuous exposure discharges once")
	var aid:=g.spawn(Splicer.Kind.ORDERLY,Vector3(-28,.04,-20.4))
	var hp:=guard.hp
	aid.special=0.
	aid.brain.aid(aid,g)
	check(guard.hp==hp+46 and aid.brain.doses==1,"Orderly heals a wounded ally within sight")
	guard.hp=60
	aid.brain.aid(aid,g)
	check(guard.hp==60,"Healing has a cooldown")
	aid.special=0.
	aid.brain.aid(aid,g)
	aid.special=0.
	aid.brain.aid(aid,g)
	check(guard.hp==106 and aid.brain.doses==0,"Only two doses per orderly")

func district_frames(g: Session) -> void:
	var fixtures=g.level.post.districts
	var w:=g.watch
	w.air=0.
	var p:=g.me
	await frame_at(g,FloorPlan.START,Vector3(0,6.45,30.4),"desk")
	var valid:=true
	for i in fixtures.STATIONS.size():
		var marker: Node3D=fixtures.fixtures[i]
		var at:=marker.global_position+marker.global_basis.z*5.
		p.position=at-Vector3.UP*1.63
		p.camera.position=Vector3.UP*1.63
		fixtures.refresh(w,p.camera)
		w.time+=.29
		fixtures.refresh(w,p.camera)
		valid=valid and marker.visible and i in fixtures.sound_ids and fixtures.active.size()<10
		w.site.blackout=true
		fixtures.refresh(w,p.camera)
		valid=valid and not fixtures.panels[i].visible
		w.site.blackout=false
	check(valid,"All 21 mechanisms activate locally, respond to blackout and have spatial sound")
	p.velocity=Vector3.ZERO
	await frame_at(g,Vector3(-32.,0,-29.),Vector3(-32.8,2.7,-35.82),"surgery")
	await frame_at(g,Vector3(-23.3,0,-66.),Vector3(-24,2.64,-72.6),"transit")
	await frame_at(g,Vector3(42.4,0,-64.),Vector3(41.8,3.2,-71.),"exchange")
	await frame_at(g,Vector3(-29,0,-111.),Vector3(-29,2.8,-117.8),"pressure")
	await frame_at(g,Vector3(-6,0,-2.43),Vector3(-6.3,2.87,-9.6),"market")
	check(fixtures.sources.size()==2,"Spatial ambience capped at two channels")

# Use --write-movie --fixed-fps 24. A controlled in-engine demonstration,
# independent of the four-process network test above.
func reel(g: Session) -> void:
	Prefs.music=0.
	g.watch.air=0.
	g.watch.timer=60.
	var p:=g.me
	g.hud.visible=false
	p.view.scale=Vector3.ONE*.0001
	p.position=Vector3(-28.5,.04,-16.53)
	var partner:=g.join_player(192,2)
	partner.position=Vector3(-32.8,.06,-20.71)
	partner.weapon=2
	partner.bag.ammo[2]=6
	partner.bag.supplies[3]=30
	for i in 225:
		var u:=smoothstep(0.,222.,float(i))
		var look:=Vector3(-30.8+1.3*u,1.04+.29*u,-19.8)
		point(p,look)
		p.last_input=0.
		partner.last_input=0.
		partner.buttons=Resident.InputFlag.AIM
		partner.move=Vector2.UP if i<49 else Vector2.ZERO
		point(partner,Vector3(-19,1.64,-15.86))
		if i in [68,76,84,92,100,108,205,213,221]: g.combat.act(partner,"fire",-1)
		if i==115: partner.start_reload()
		if i>171: partner.buttons|=Resident.InputFlag.DUCK
		await ticks(1)
	check(partner.shot_count==9 and partner.bag.ammo[2]==27,"Walk, aim, fire a drum empty, reload and fire from a crouch")
	g.depart(192)
	p.position=Vector3(-29,.04,-16.76)
	point(p,Vector3(-29.6,1.18,-20.4))
	for j in 3:
		var f:=g.spawn(9+j,Vector3(-30.85+j*1.41,.03,-21.03))
		f.rotation.y=PI+.23*(j-1)
		f.cooldown=.63+j*.19
		f.brain.decision=.22
	await ticks(151)

func skins(g: Session) -> void:
	g.set_physics_process(false)
	var first:=g.join_player(197,1)
	var next:=g.join_player(198,2)
	first.life=Resident.Life.DOWN
	first.visual(.44,false)
	check(not first.rig.gun.visible and first.rig.fall>.2,"Downed guard lowers weapon and kneels")
	first.life=Resident.Life.ALIVE
	first.visual(.44,false)
	check(first.rig.gun.visible and first.rig.fall==0.,"Revived guard returns to stance")
	var parts:=0
	var meshes:=0
	for id in 5:
		first.weapon=id
		next.weapon=id
		first.gear.upgrades[id]=7 if id else 0
		first.buttons=Resident.InputFlag.AIM
		first.pitch=.36
		first.visual(.23,false)
		next.visual(.23,false)
		var a:=first.rig
		var b:=next.rig
		var same:=a.gun!=b.gun and a.gun.get_child_count()==b.gun.get_child_count()+int(id>0)
		var group:=a.gun.find_children("*","MultiMeshInstance3D",true,false)
		var other:=b.gun.find_children("*","MultiMeshInstance3D",true,false)
		check(same and not group.is_empty() and group[0].multimesh==other[0].multimesh,"Independent poses share geometry for weapon %d"%id)
		var merged:=0
		for node: MultiMeshInstance3D in other: merged+=node.multimesh.instance_count
		parts+=merged
		meshes+=other.size()
		if id:
			check(a.muzzle.position.z<b.muzzle.position.z and a.gun.transform.is_finite(),"Remote barrel upgrades follow the equipped weapon")
			for angle in [-1.47,-.37,.0,1.47]:
				first.pitch=angle
				first.visual(.03,false)
				for index in [10,11,12,13,14,15]:
					if not a.bones.get_bone_global_pose(index).is_finite(): check(false,"Invalid wrist IK")
			if id<=2:
				first.reload_time=Arsenal.RELOAD[id]*.5
				first.visual(.025,false)
				check(not a.field.drum.position.is_equal_approx(b.field.drum.position),"Reload doesn't move another player's drum")
				first.reload_time=0.
		await ticks(1)
	print("DISPLAY GROUPS ",parts," instances in ",meshes," MultiMeshes across 5 weapons")
	check(parts>meshes*2,"Batching reduces geometry submissions")

func press(g: Session,code: Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func upgrades(g: Session) -> void:
	var cfg:=ConfigFile.new()
	Prefs.restore_languages(cfg)
	TranslationServer.set_locale(Prefs.language)
	check(Prefs.subs=="en" and tr("Графика")=="Graphics","Fresh profile uses English UI and captions")
	cfg.set_value("play","language","ru")
	Prefs.restore_languages(cfg)
	check(Prefs.language=="ru" and Prefs.subs=="ru","Legacy single-language profile respected")
	cfg.set_value("play","subs","en")
	Prefs.restore_languages(cfg)
	check(Prefs.language=="ru" and Prefs.subs=="en","Explicit UI and caption languages are independent")
	cfg.set_value("play","subs","ru")
	Prefs.restore_languages(cfg)
	check(Prefs.language=="en" and Prefs.subs=="en","Unmarked S1 Russian defaults open in English")
	cfg.set_value("play","locale_version",1)
	Prefs.restore_languages(cfg)
	check(Prefs.language=="ru" and Prefs.subs=="ru","Deliberate Russian pair retained on next launch")
	Prefs.restore_languages(ConfigFile.new())
	var initial:=Prefs.brightness
	var exposure:=g.level.env.tonemap_exposure
	var shade: float=g.lens.get_shader_parameter("shade")
	press(g,KEY_ESCAPE)
	press(g,KEY_DOWN)
	press(g,KEY_ENTER)
	press(g,KEY_DOWN)
	press(g,KEY_ENTER)
	check(g.video_open and get_tree().paused and g.menu_index==0,"Esc to live graphics without leaving solo")
	if "snap" in args: await capture("graphics")
	press(g,KEY_RIGHT)
	check(Prefs.brightness==initial+5 and g.level.env.tonemap_exposure>exposure and g.lens.get_shader_parameter("shade")<shade,"Exposure and vignette applied together")
	check(cfg.load(Prefs.FILE)==OK and cfg.get_value("video","brightness")==initial+5 and cfg.get_value("play","locale_version")==1,"Live graphics persisted")
	var click:=InputEventMouseButton.new()
	click.position=Vector2(510,214)
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	g._input(click)
	check(Prefs.brightness==initial and is_equal_approx(g.level.env.tonemap_exposure,exposure),"Click left chevron while paused")
	press(g,KEY_DOWN)
	press(g,KEY_LEFT)
	var graphical:=DisplayServer.get_name()!="headless"
	check(Prefs.resolution==95 and (not graphical or is_equal_approx(get_viewport().scaling_3d_scale,.95)),"Render scale applied")
	press(g,KEY_RIGHT)
	press(g,KEY_DOWN)
	press(g,KEY_RIGHT)
	check(Prefs.smoothing==1 and (not graphical or get_viewport().msaa_3d==Viewport.MSAA_2X),"MSAA applied")
	press(g,KEY_LEFT)
	press(g,KEY_DOWN)
	press(g,KEY_ENTER)
	check(not g.level.env.glow_enabled,"Glow toggled while paused")
	press(g,KEY_ENTER)
	press(g,KEY_DOWN)
	var lamps:=get_tree().get_nodes_in_group("shadow_lamps")
	press(g,KEY_ENTER)
	check(not lamps.is_empty() and lamps.all(func(n): return not n.shadow_enabled),"Disable all shadow casting light fixtures")
	press(g,KEY_ENTER)
	check(lamps.all(func(n): return n.shadow_enabled),"Re-enable only eligible shadow casters")
	press(g,KEY_DOWN)
	press(g,KEY_ENTER)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		check(not g.level.env.ssr_enabled and not Prefs.reflect,"SSR disabled in Forward+")
		press(g,KEY_ENTER)
		check(g.level.env.ssr_enabled,"SSR restored in Forward+")
	else: check(Prefs.reflect and not g.level.env.ssr_enabled,"Compatibility keeps saved SSR preference")
	press(g,KEY_DOWN)
	press(g,KEY_RIGHT)
	check(not Prefs.vsync,"Vertical sync preference changed")
	press(g,KEY_LEFT)
	press(g,KEY_DOWN)
	press(g,KEY_RIGHT)
	check(Prefs.fullscreen,"Full screen preview")
	press(g,KEY_ESCAPE)
	check(not Prefs.fullscreen,"Esc restores the previous window mode")
	press(g,KEY_ESCAPE)
	check(g.paused and g.hud.options.page=="settings","Esc returns to settings from graphics")
	press(g,KEY_ESCAPE)
	check(g.paused and not g.video_open and g.menu_index==1,"Esc returns to pause")
	press(g,KEY_ESCAPE)
	check(not g.paused and not get_tree().paused,"Return to same match")
	var p:=g.me
	if "snap" in args:
		await frame_at(g,Meridian.HOTEL_VITA+Vector3.BACK*4.85,Meridian.HOTEL_VITA+Vector3.UP*1.78,"hotel-vita")
	p.invulnerable=0.
	p.damage(500,true)
	await ticks(3)
	check(p.life==Resident.Life.DEAD and p.gear.returns_left()==1,"Reconstruction pending")
	if "snap" in args:
		await capture("return")
		p.timer=.05
		await ticks(12)
	else: await ticks(244)
	check(p.life==Resident.Life.ALIVE and p.gear.vita==0 and p.position.distance_to(Meridian.return_point(g.story.checkpoint,0))<.25,"Default chamber has a clear exit in the hotel")
	const PATH:="user://two-lives.sav"
	check(SAVE.write(g,PATH),"Save after using first return")
	var data:=SAVE.read(PATH)
	p.gear.vita=1
	if not data.is_empty(): SAVE.restore_resident(p,data[2])
	check(p.gear.vita==0,"Loading does not replenish the free return")
	var legacy:=Depot.new()
	legacy.unpack(p.gear.pack().slice(0,7))
	check(legacy.vita==1,"Old seven-field loadout gets its return")
	check(await access(g,"station",0) and g.story.checkpoint.is_equal_approx(Meridian.STATIONS[0]+Meridian.VITA_EXIT),"Register clinic as shared checkpoint")
	for slot in range(1,4): g.join_player(196+slot,slot)
	await ticks(3)
	for officer: Resident in g.players.values():
		officer.invulnerable=0.
		officer.damage(500,false)
	await ticks(3)
	check(g.watch.phase==Survival.Phase.PREP and member(g,1).life==Resident.Life.DEAD and member(g,1).timer>3.,"Squad down does not fail before pending returns")
	for officer: Resident in g.players.values(): officer.timer=.03
	await ticks(10)
	check(p.life==Resident.Life.DEAD and p.gear.vita==0,"No borrowed charge from teammates")
	for slot in range(1,4):
		var friend:=member(g,slot)
		check(friend.life==Resident.Life.ALIVE and friend.gear.vita==0 and friend.position.distance_to(Meridian.return_point(g.story.checkpoint,slot))<.25,"Clear clinic exit for slot %d"%slot)
		g.watch.ready(friend)
	check(g.watch.everyone(g),"An exhausted officer cannot block the first wave")
	g.watch.ready_bits=0
	var absent:=member(g,2)
	absent.invulnerable=0.
	absent.damage(500,false)
	absent.timer=.02
	await ticks(4)
	g.waiting[absent.slot]=absent.report().duplicate(true)
	var snapshot: Array=g.waiting[absent.slot].duplicate(true)
	var reserve:=Resident.new()
	SAVE.restore_resident(reserve,snapshot)
	check(reserve.out_until_clear(),"Restoring a seat alone cannot revive it")
	g.watch.wave=1
	g.watch.clear_wave(g)
	SAVE.restore_resident(reserve,g.waiting[absent.slot])
	check(reserve.life==Resident.Life.ALIVE and reserve.gear.vita==0 and p.life==Resident.Life.ALIVE and p.gear.vita==0,"Same post-wave recovery for present and absent officers")
	reserve.free()
	for officer: Resident in g.players.values():
		officer.invulnerable=0.
		officer.damage(500,false)
	await ticks(3)
	check(g.watch.phase==Survival.Phase.REPORT and not g.watch.win,"Defeat after all lives are spent")

func gunner(g: Session) -> void:
	g.set_physics_process(false)
	var p:=g.me
	var pos:=Vector3(-29,.04,-16.)
	p.position=pos
	p.invulnerable=0.
	var f:=g.spawn(Splicer.Kind.LEADHEAD,Vector3(-29,.04,-20.4))
	f.rotation.y=PI
	f.cooldown=0.
	var gun:=f.revolver
	await ticks(3)
	f.brain.step(f,g,.016)
	check(gun.aim_time>0. and p.hp==100 and gun.rounds==6,"Drawing a bead is audible before damage")
	gun.advance(f,g,.35)
	var second:=g.spawn(Splicer.Kind.LEADHEAD,Vector3(-23,.04,-16.))
	second.receive(f.report(),true)
	second.visual(.016,true)
	check(second.revolver.aim_time==gun.aim_time and second.revolver.point==gun.point and second.revolver.sight_bead.visible,"Late join sees who the marksman is tracking")
	p.position.x+=1.2
	await ticks(2)
	gun.advance(f,g,.34)
	check(p.hp==100 and gun.rounds==5,"Sidestepping after commitment beats the shot")
	p.position=pos
	await ticks(2)
	gun.sight_in(f,g,p)
	gun.advance(f,g,.29)
	f.stun=.12
	gun.advance(f,g,.42)
	check(p.hp==100 and gun.rounds==5 and gun.aim_time==0.,"Stunning cancels the draw without wasting a round")
	f.stun=0.
	gun.sight_in(f,g,p)
	gun.advance(f,g,.35)
	var wall:=StaticBody3D.new()
	g.add_child(wall)
	Deco.collider(wall,pos+Vector3(0,1.25,-2.),Vector3(1.,2.5,.1))
	await ticks(2)
	gun.advance(f,g,.35)
	check(p.hp==100 and gun.rounds==4,"A barricade raised after commitment takes the impact")
	wall.queue_free()
	await ticks(2)
	gun.sight_in(f,g,p)
	gun.advance(f,g,.35)
	p.buttons=Resident.InputFlag.DUCK
	p.last_input=0
	for i in 12:
		p.simulate(1./60.)
		await ticks(1)
	gun.advance(f,g,.35)
	check(p.hp==100 and gun.rounds==3 and p.lean==1.,"Crouching lets a high shot pass overhead")
	for i in 3:
		gun.sight_in(f,g,p)
		gun.advance(f,g,.7)
	var health:=p.hp
	check(health<100 and gun.rounds==0 and gun.ready_in>2.,"A stationary crouching target can be acquired on the next draw")
	gun.sight_in(f,g,p)
	gun.advance(f,g,1.24)
	second.receive(f.report(),false)
	second.visual(.1,true)
	check(second.revolver.ready_in>1. and second.rig.field.drum.position.x<-.09 and p.hp==health,"Reload and open cylinder visible to a partner, no seventh shot")
	gun.advance(f,g,1.3)
	check(gun.rounds==6 and gun.ready_in==0. and p.hp==health,"The six-shot drum is available after the opening")

func reloads(g: Session) -> void:
	g.set_physics_process(false)
	var p:=g.me
	p.gear.weapons=31
	p.weapon=3
	p.bag.ammo[3]=0
	p.bag.supplies[4]=7
	var buddy:=g.join_player(192,2)
	await ticks(2)
	g.command("reload")
	var span:=p.reload_interval()
	check(is_equal_approx(span,.36) and is_equal_approx(p.reload_time,span),"Five insertions fit the existing reload interval")
	p.advance_reload(span*.9)
	g.command("fire")
	check(p.shot_count==0 and p.reload_time>0. and p.bag.ammo[3]==0,"An empty trigger cannot cancel the first shell")
	p.advance_reload(span*.11)
	check(p.bag.ammo[3]==1 and p.bag.supplies[4]==6,"The first cartridge is live before the tube fills")
	g.command("fire")
	check(p.shot_count==1 and p.reload_time==0. and p.bag.ammo[3]==0 and p.bag.supplies[4]==6,"Fire now, cancel the rest of the load")
	var after:=p.report(true)
	var count:=g.shots
	buddy.receive(after,false)
	var kick:=buddy.recoil
	check(kick>0. and buddy.rig.kick==1. and g.shots==count+1,"An omitted FX datagram gets one complete shot from the next update")
	g.play_fx("shotgun",p.eye(),p.eye()+Vector3.FORWARD,buddy.uid,1,1)
	buddy.receive(after,false)
	check(buddy.recoil==kick and g.shots==count+1,"Delayed FX and duplicate snapshots cannot replay sound or kick")
	buddy.recoil=0.
	buddy.rig.kick=0.
	buddy.receive(after,true)
	check(buddy.recoil==0. and buddy.rig.kick==0. and g.shots==count+1,"A late join never replays recent gunfire")
	p.start_reload()
	p.advance_reload(span*2.52)
	check(p.bag.ammo[3]==2 and p.bag.supplies[4]==4 and is_equal_approx(p.reload_time,span*.48),"A long frame preserves the insertion phase and reserve count")
	var saved:=p.report().duplicate(true)
	check(saved.size()==20,"Shot cosmetics do not enlarge checkpoints")
	buddy.receive(saved,true)
	buddy.advance_reload(span*.49)
	check(buddy.bag.ammo[3]==3 and buddy.bag.supplies[4]==3,"A restored officer can finish a partial load exactly once")
	p.switch_to(0)
	check(p.reload_time==0. and p.bag.ammo[3]==2,"Switching weapons keeps seated rounds")
	p.switch_to(3)
	p.gear.upgrades[3]=8
	p.bag.supplies[4]=1
	p.start_reload()
	check(is_equal_approx(p.reload_time,.27),"Fast loader affects each cartridge")
	p.advance_reload(.28)
	check(p.bag.ammo[3]==3 and p.bag.supplies[4]==0 and p.reload_time==0.,"Empty reserve stops the mechanism")
	p.bag.supplies[4]=9
	p.start_reload()
	p.advance_reload(1.)
	check(p.bag.ammo[3]==5 and p.bag.supplies[4]==7 and p.reload_time==0.,"No overfill or ammo creation")
	p.switch_to(1)
	p.bag.ammo[1]=0
	p.start_reload()
	p.advance_reload(1.)
	check(p.bag.ammo[1]==0,"The revolver still uses one complete drum")
	p.advance_reload(.33)
	check(p.bag.ammo[1]==6,"Drum seats once")
	p.view.motion(.02,3,0,0.,.9,false)
	buddy.rig.pose(.02,0.,false,false,3,0.,false,.5)
	check(p.view.shell.visible and buddy.rig.field.shell.visible and p.view.shell!=buddy.rig.field.shell,"The shell has separate first and third person transforms")
	p.view.motion(.02,3,0,0.,0.,false)
	check(not p.view.shell.visible and buddy.rig.field.shell.visible,"Independent reload animation on each patrol member")
	for frame in 10: p.view.motion(.02,3,0,0.,.9,false)
	var support:=p.view.support
	check(support.visible and support.get_blend_shape_value(0)>.98 and support.position.distance_to(p.view.shell.position)<.055,"Left hand closes around a shell")
	for frame in 10: p.view.motion(.02,3,0,0.,0.,false)
	var rest:=support.position
	p.view.recoil=.62
	p.view.motion(.02,3,0,0.,0.,false)
	check(support.get_blend_shape_value(0)<.01 and support.position.z-rest.z>.05 and is_equal_approx(support.position.z-rest.z,p.view.pump.position.z),"Support hand follows the moving forend")
	p.view.motion(.02,1,0,0.,0.,false)
	check(not support.visible,"Switching to a sidearm frees the support hand")
	p.view.focus_power=true
	for frame in 10: p.view.motion(.02,4,0,0.,0.,false)
	check(not support.visible and p.view.left.visible,"Power cast replaces the rifle grip")

func timing(g: Session) -> void:
	g.set_physics_process(false)
	var p:=g.me
	var line:=Basis.from_euler(Vector3(.81,1.3,0.))
	var even:=true
	for j in 128:
		var radial:=float(j)/128.
		var dir:=Combat.shot_direction(line,.11,radial,j*2.39996323)
		var offset:=dir/dir.dot(-line.z)+line.z
		if not dir.is_normalized() or absf(offset.length()-.11*sqrt(radial))>.00001: even=false
	check(even,"Conical spread stays round while aiming high")
	var f:=g.spawn(Splicer.Kind.THUGGISH,Vector3(-29,.04,-17.4))
	p.position=Vector3(-29,.04,-16.)
	p.aim(PI,0.)
	p.bag.ammo[1]=0
	p.bag.supplies[2]=0
	await ticks(3)
	g.command("fire")
	check(not f.focused and p.shot_count==0,"Dry trigger cannot alert a sleeping enemy")
	p.bag.ammo[1]=6
	p.delay=.11
	g.command("fire")
	check(p.buffered_weapon<0,"No early trigger queued")
	p.delay=.05
	g.command("fire")
	g.command("fire")
	g.combat.advance_trigger(p)
	check(p.buffered_weapon==1 and p.shot_count==0,"Late click cannot shorten the cooldown")
	p.delay=0.
	g.combat.advance_trigger(p)
	g.combat.advance_trigger(p)
	check(p.shot_count==1 and p.bag.ammo[1]==5 and f.focused,"Late double click fires once, with sound and ammo")
	p.delay=.03
	g.command("fire")
	p.switch_to(0)
	check(p.buffered_weapon<0,"Weapon switch cancels a buffered shot")
	p.switch_to(1)
	p.bag.supplies[2]=3
	p.delay=.02
	g.command("fire")
	g.command("reload")
	check(p.reload_time>0. and p.buffered_weapon<0,"Manual reload cancels a buffered shot")
	p.reload_time=0.
	for id in range(1,5):
		p.view.motion(.01,id,0,0.,0.,false)
		p.view.fittings(0)
		var at:=p.view.tip.position.z
		p.view.fittings(4)
		check(p.view.tip.get_parent()==p.view.gun and p.view.tip.position.z<at and p.view.tip.global_position.is_finite(),"First-person barrel extension %d"%id)
	f.rotation.y=PI
	f.cooldown=0.
	p.invulnerable=0.
	f.brain.step(f,g,.016)
	check(f.stroke==1. and p.hp==100,"Melee preview before damage")
	var clone:=g.spawn(Splicer.Kind.THUGGISH,f.position)
	clone.receive(f.report(),true)
	check(clone.stroke==1. and clone.warning==0.,"Late join receives melee phase")
	var normal:=f.report().slice(0,20)
	clone.receive(normal,false)
	check(clone.stroke==0.,"No stale melee pose on ordinary snapshots")
	var to_player:=(p.position-f.position).normalized()
	f.brain.advance_melee(f,g,.29)
	check(p.hp==100 and f.stroke>.39,"Contact waits for the swing")
	f.brain.advance_melee(f,g,.07)
	var health:=p.hp
	f.brain.advance_melee(f,g,.26)
	check(p.hp==health and health<100 and f.stroke==0.,"One hit at contact despite a long tick")
	f.brain.commit_melee(f,p,to_player)
	p.position+=Vector3.RIGHT*2.6
	f.brain.advance_melee(f,g,.45)
	check(p.hp==health,"Stepping out of reach avoids the blow")
	p.position-=Vector3.RIGHT*2.6
	f.brain.commit_melee(f,p,to_player)
	f.stun=.1
	f.brain.advance_melee(f,g,.04)
	check(p.hp==health and f.stroke==0. and f.brain.strike_target==0,"Stunning cancels the telegraphed attack")
	f.stun=0.
	f.brain.commit_melee(f,p,to_player)
	p.position=f.position-to_player*1.1
	f.brain.advance_melee(f,g,.44)
	check(p.hp==health,"Committed attack cannot track a player behind the attacker")
	for role: int in f.brain.STROKES:
		var root:=f.rig.bones
		f.rig.pose(.016,1.,false,false,0)
		var y:=root.get_bone_pose_position(0).y
		var hand:=root.get_bone_pose_rotation(13)
		f.rig.melee(.61,role)
		check(root.get_bone_pose_position(0).y<y and hand.angle_to(root.get_bone_pose_rotation(13))>.1 and root.get_bone_pose_rotation(13).is_normalized(),"Weight transfer and shoulder motion %d"%role)
