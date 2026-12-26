class_name Session
extends Node3D

const PLAYER := preload("res://actors/resident.tscn")
const FOE := preload("res://actors/splicer.tscn")
const DISTRICT := preload("res://world/meridian.tscn")
const HEADS_UP := preload("res://ui/hud.tscn")
const OFFSET := [Vector3.ZERO,Vector3(1.13,0,0),Vector3(-1.13,0,0),Vector3(0,0,1.15)]
var mode := "solo"
var level: Meridian
var players := {}
var foes := {}
var me: Resident
var uid := 1
var next_enemy := 1
var story := Chapter.new()
var combat := Combat.new(self)
var effects := Effects.new()
var hud: Control
var net_timer := 0.
var ping := 0
var paused := false
var shop := false
var menu_index := 0
var info := ""
var info_time := 0.
var automated := false
var sent_frames := 0
var stream := Replication.new()
var latest := 0
var fx_count := 0
var shots := 0
var last_dialogue := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	uid = multiplayer.get_unique_id()
	level = DISTRICT.instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	add_child(effects)
	var shade := ColorRect.new()
	shade.size = Vector2(1600,900)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lens := ShaderMaterial.new()
	lens.shader = preload("res://ui/vignette.gdshader")
	shade.material = lens
	add_child(shade)
	hud = HEADS_UP.instantiate()
	hud.game = self
	add_child(hud)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.ambience("hull")
	Events.notice.connect(show_info)
	Events.enemy_defeated.connect(reward)
	if mode=="host":
		multiplayer.peer_disconnected.connect(depart)
	if mode=="client":
		arrive.rpc_id(1)
	else:
		join_player(uid,0)
		if mode=="host": show_info("Сеанс открыт   •   UDP %d" % Events.PORT)

func join_player(id: int,slot: int) -> Resident:
	var p: Resident = PLAYER.instantiate()
	p.uid = id
	p.slot = slot
	p.local = id==uid
	p.name = "P"+str(id)
	players[id] = p
	p.position = story.checkpoint+OFFSET[slot]
	add_child(p)
	if p.local: me = p
	return p

@rpc("any_peer","call_remote","reliable")
func arrive() -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or players.has(id) or players.size()>=4: return
	var free_slots := [1,2,3]
	for p: Resident in players.values(): free_slots.erase(p.slot)
	join_player(id,free_slots[0])
	notify(0,"Житель 0%d подключился" % (free_slots[0]+1))

func depart(id: int) -> void:
	if not players.has(id): return
	var p: Resident = players[id]
	combat.drop(p,false)
	players.erase(id)
	p.queue_free()
	if mode=="host": notify.call_deferred(0,"Житель 0%d покинул сеанс" % (p.slot+1))

func spawn(kind: int,at: Vector3,id:=-1) -> Splicer:
	var f: Splicer = FOE.instantiate()
	f.kind = kind
	if id<0:
		id = next_enemy
		next_enemy += 1
	f.eid = id
	f.name = "E"+str(id)
	f.position = at
	f.focused = story.stage==Chapter.Stage.DEFEND
	add_child(f)
	foes[id] = f
	return f

func ray(a: Vector3,b: Vector3,mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func reward(id: int,kind: int) -> void:
	if not players.has(id): return
	story.kills += 1
	var amount := 5+kind*2
	players[id].bag.money += amount
	notify(id,"Награда   +%d $" % amount)

func attack(foe: Splicer,p: Resident,from: Vector3) -> void:
	var cue: String = ["pipe","revolver","pipe","flame"][foe.kind]
	fx(cue,from,p.eye(),-foe.eid)
	if p.invulnerable<=0:
		p.damage(Splicer.HARM[foe.kind],players.size()==1)
		fx("pain",p.position+Vector3.UP)

func available(i: int) -> bool:
	var item: Dictionary = level.things[i]
	match item.op:
		"take": return (level.taken & (1<<i))==0
		"door": return not level.opened[item.id]
		"radio": return story.stage==Chapter.Stage.RADIO
		"fuse": return story.stage==Chapter.Stage.SERVICE
		"siren": return story.stage in [Chapter.Stage.SHELTER,Chapter.Stage.EVAC]
	return true

func focus(p: Resident) -> Dictionary:
	var best := 0.0
	var result := {}
	for friend: Resident in players.values():
		if friend==p or friend.life!=Resident.Life.DOWN: continue
		var pt := friend.position+Vector3.UP*.74
		if pt.distance_to(p.eye())<2.8 and ray(p.eye(),pt,1).is_empty():
			return {"op":"revive","title":"Поднять жителя 0%d" % (friend.slot+1),"id":friend.uid}
	for i in level.things.size():
		if not available(i): continue
		var item: Dictionary = level.things[i]
		var line: Vector3 = item.p-p.eye()
		var dist := line.length()
		if dist>3.1: continue
		var score := line.normalized().dot(p.direction())+.16*(1.-dist/3.1)
		if score<.63 and not (item.op=="take" and dist<1.91): continue
		score = maxf(score,.26)
		if score<=best: continue
		if not ray(p.eye(),p.eye()+line.normalized()*(dist-.41),1).is_empty(): continue
		best = score
		result = item.duplicate()
		result["index"] = i
	return result

func use(p: Resident) -> void:
	var item := focus(p)
	if item.is_empty(): return
	match item.op:
		"revive":
			players[item.id].revive(false)
			notify(0,"Житель вернулся в строй")
			fx("action",p.eye())
		"take":
			if item.id==6: p.bag.money += 25
			elif not p.bag.add(item.id):
				notify(p.uid,"Нет места")
				return
			level.taken |= 1<<item.index
			fx("coin",item.p)
			notify(p.uid,"Собрано   •   "+item.title)
		"shop":
			if p.uid==uid: open_shop()
			else: open_shop.rpc_id(p.uid)
		_:
			if not story.interact(self,item.op,item.id):
				notify(p.uid,"Заперто   •   "+Chapter.GOALS[story.stage])

func buy(p: Resident,index: int) -> void:
	if focus(p).get("op","")!="shop": return
	var old := p.bag.money
	var msg := p.bag.buy(index)
	if old!=p.bag.money: fx("coin",p.eye())
	notify(p.uid,msg)

@rpc("authority","call_remote","reliable")
func open_shop() -> void:
	if not me or me.life!=Resident.Life.ALIVE: return
	shop = true
	paused = false
	menu_index = 0
	info_time = 0.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_info(msg: String) -> void:
	info = msg
	info_time = 2.64

func notify(id: int,msg: String) -> void:
	if id==uid or id==0: Events.notice.emit(msg)
	if mode=="host":
		if id==0:
			for other: int in players:
				if other!=uid and other in multiplayer.get_peers(): remote_notice.rpc_id(other,msg)
		elif id!=uid: remote_notice.rpc_id(id,msg)

@rpc("authority","call_remote","reliable")
func remote_notice(msg: String) -> void:
	Events.notice.emit(msg)

func fx(cue: String,a: Vector3,b:=Vector3.ZERO,actor:=0,hit:=0) -> void:
	play_fx(cue,a,b,actor,hit)
	if mode=="host": play_fx.rpc(cue,a,b,actor,hit)

@rpc("authority","call_remote","unreliable",1)
func play_fx(cue: String,a: Vector3,b: Vector3,actor: int,hit: int) -> void:
	fx_count += 1
	effects.show_fx(cue,a,b)
	if actor<0 and foes.has(-actor): foes[-actor].rig.kick = 1.
	if players.has(actor):
		var p: Resident = players[actor]
		if p.rig: p.rig.kick = 1.
		if cue in Arsenal.SFX:
			shots += 1
			if p.local:
				p.view.recoil = 1.
				p.recoil = minf(.13,p.recoil+Arsenal.KICK[p.weapon])
				if hit: p.hit_mark = .2
		elif p.local: p.view.casting = 1.

func command(action: String,value:=-1) -> void:
	if me==null: return
	if mode=="client":
		request.rpc_id(1,action,value,me.rotation.y,me.pitch)
	else:
		combat.act(me,action,value)

@rpc("any_peer","call_remote","reliable")
func request(action: String,value: int,yaw: float,pitch: float) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if mode!="host" or not players.has(sender) or not is_finite(yaw) or not is_finite(pitch): return
	var p: Resident = players[sender]
	p.aim(yaw,pitch)
	combat.act(p,action,value)

@rpc("any_peer","call_remote","unreliable_ordered",2)
func steer(move: Vector2,flags: int,yaw: float,pitch: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or not players.has(id) or not move.is_finite() or not is_finite(yaw) or not is_finite(pitch): return
	var p: Resident = players[id]
	p.last_input = 0
	p.move = move.limit_length(1.)
	p.buttons = flags&7
	p.aim(yaw,pitch)

func broadcast() -> void:
	var residents := {}
	var enemies := {}
	var boxes := []
	for p: Resident in players.values(): residents[p.uid] = p.report()
	for f: Splicer in foes.values(): enemies[f.eid] = f.report()
	for b: RigidBody3D in level.crates: boxes.append(b.transform)
	sent_frames += 1
	# A complete checkpoint per packet also serves late joiners. Discard old ticks on receipt.
	var packets := Replication.encode([residents,enemies,boxes,story.pack(),level.opened,level.taken])
	for dest: int in players:
		if dest==uid: continue
		for i in packets.size():
			snapshot.rpc_id(dest,sent_frames,i,packets.size(),packets[i])

@rpc("authority","call_remote","unreliable",3)
func snapshot(frame: int,index: int,count: int,packet: PackedByteArray) -> void:
	if mode!="client": return
	var rows := stream.accept(frame,index,count,packet)
	if rows.is_empty(): return
	latest = frame
	var residents: Dictionary = rows[0]
	var enemies: Dictionary = rows[1]
	var boxes: Array = rows[2]
	var chapter: Array = rows[3]
	var doors: Array = rows[4]
	var taken: int = rows[5]
	story.unpack(chapter)
	level.opened = doors
	level.taken = taken
	level.exploded = doors[0]
	for id: int in players.keys():
		if not residents.has(id): depart(id)
	for id: int in residents:
		var first := not players.has(id)
		if first: join_player(id,residents[id][0])
		players[id].receive(residents[id],first)
	for id: int in foes.keys():
		if not enemies.has(id):
			foes[id].queue_free()
			foes.erase(id)
	for id: int in enemies:
		var first := not foes.has(id)
		if first: spawn(enemies[id][0],enemies[id][1],id)
		foes[id].receive(enemies[id],first)
	for i in boxes.size(): level.crates[i].transform = boxes[i]

func inputs() -> void:
	me.last_input = 0
	me.buttons = 0
	me.move = Vector2.ZERO
	if paused or shop or story.stage==Chapter.Stage.WON: return
	me.move = Input.get_vector("west","east","north","south")
	if Input.is_action_pressed("run"): me.buttons |= Resident.InputFlag.RUN
	if Input.is_action_pressed("duck"): me.buttons |= Resident.InputFlag.DUCK
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and me.weapon==2: me.buttons |= Resident.InputFlag.TRIGGER

func _physics_process(dt: float) -> void:
	if get_tree().paused: return
	if me and not automated: inputs()
	if story.stage!=Chapter.Stage.WON and mode!="client":
		for p: Resident in players.values():
			p.simulate(dt)
			if p.life==Resident.Life.DOWN and (p.timer<=0 or players.size()==1):
				p.life = Resident.Life.DEAD
				p.timer = 4
			if p.life==Resident.Life.DEAD and p.timer<=0:
				p.revive(true,story.checkpoint+OFFSET[p.slot])
			if p.buttons&Resident.InputFlag.TRIGGER and p.weapon==2: combat.act(p,"fire",-1)
		combat.physics(dt)
		for f: Splicer in foes.values():
			f.think(dt,self)
			if f.tomb>2.43:
				f.queue_free()
				foes.erase(f.eid)
		story.update(dt,self)
	net_timer -= dt
	if mode!="solo" and net_timer<=0:
		net_timer = 1./30.
		if mode=="host" and players.size()>1: broadcast()
		if mode=="client" and me:
			steer.rpc_id(1,me.move,me.buttons,me.rotation.y,me.pitch)
			var connection := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1)
			if connection: ping = roundi(connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	if me:
		if last_dialogue!=story.dialogue:
			last_dialogue = story.dialogue
			if story.talk>0: Audio.play("radio")
		if shop and me.life!=Resident.Life.ALIVE: close_panel()
		if story.stage==Chapter.Stage.WON:
			shop = false
			paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for p: Resident in players.values(): p.visual(dt,mode=="client")
		for f: Splicer in foes.values(): f.visual(dt,mode=="client")
	info_time = maxf(0.,info_time-dt)
	hud.queue_redraw()

func close_panel() -> void:
	shop = false
	paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_index = 0

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if shop or paused: close_panel()
		elif story.stage==Chapter.Stage.WON or not me: Events.leave.emit("")
		else:
			paused = true
			menu_index = 0
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().paused = mode=="solo"
			hud.queue_redraw()
		return
	if shop or paused or story.stage==Chapter.Stage.WON:
		hud.panel_input(e)
		return
	if not me or me.life!=Resident.Life.ALIVE: return
	if e is InputEventMouseMotion:
		me.aim(me.rotation.y-e.relative.x*Prefs.sensitivity,me.pitch-e.relative.y*Prefs.sensitivity)
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT: command("fire")
			MOUSE_BUTTON_RIGHT: command("cast")
			MOUSE_BUTTON_WHEEL_UP: command("weapon",posmod(me.weapon-1,5))
			MOUSE_BUTTON_WHEEL_DOWN: command("weapon",(me.weapon+1)%5)
	elif e is InputEventKey and e.pressed and not e.echo:
		for key: String in ["use","reload","med","inject","jump"]:
			if e.is_action_pressed(key): command(key)
		if e.is_action_pressed("next_power"): command("power",(me.ability+1)%3)
		for i in 5:
			if e.is_action_pressed("weapon"+str(i+1)): command("weapon",i)
		for i in 3:
			if e.is_action_pressed("power"+str(i+1)): command("power",i)
