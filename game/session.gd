class_name Session
extends Node3D

const PLAYER := preload("res://actors/resident.tscn")
const FOE := preload("res://actors/splicer.tscn")
const PROPS := preload("res://world/props.gd")
const DISTRICT := preload("res://world/meridian.tscn")
const HEADS_UP := preload("res://ui/hud.tscn")
const OFFSET := [Vector3.ZERO,Vector3(1.13,0,0),Vector3(-1.13,0,0),Vector3(0,0,1.15)]
var mode := "solo"
var level: Meridian
var posts := preload("res://game/watch_posts.gd").new()
var players := {}
var waiting := {}
var foes := {}
var me: Resident
var uid := 1
var next_enemy := 1
var story := Chapter.new()
var watch: Survival
var archive := false
var counter := 0
var live_wire: AudioStreamPlayer
var transmission := -1
var participant := 0
var assignments := {}
var team := MatchRules.Team.WATCH
var combat := Combat.new(self)
var effects := Effects.new()
var hud: Control
var net_timer := 0.
var ping := 0
var paused := false
var video_open: bool:
	get: return hud.options.visible and hud.options.page=="video"
var lens:=ShaderMaterial.new()
var shop := false
var menu_index := 0
var info_key := ""
var info_arg: Variant
var info: String:
	get:
		if info_arg==null: return Prefs.hint(info_key)
		return tr(info_key) % (tr(info_arg) if info_arg is String else info_arg)
var tape_id := -1
var tape_time := 0.
var recorder := AudioStreamPlayer.new()
var last_speaker := -100
var danger := 0.
var saved_game: Array = []
const RECORD := preload("res://game/record.gd")
var info_time := 0.
var automated := false:
	set(value):
		automated = value
		if value and mode!="client": story.opening = 0.
var journal := false
var tips:=false
var crouched:=false
var picker:=preload("res://game/loadout.gd").new()
var newest_reel:=-1
var opening_seen := false
var ambience_timer := 20.
const INTRO_SECONDS := 23.2
var sent_frames := 0
var stream := Replication.new()
var latest := 0
var performance:=preload("res://core/frame_report.gd").new()
var fx_count := 0
var shots := 0
var last_dialogue := -1
var next_listen := 0.
var heard := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	uid = multiplayer.get_unique_id()
	if not archive:
		watch = Survival.new()
		watch.begin()
		live_wire=AudioStreamPlayer.new()
		live_wire.process_mode=Node.PROCESS_MODE_PAUSABLE
		add_child(live_wire)
		if mode=="client": watch.air=0.
	if not saved_game.is_empty():
		story.unpack(saved_game[1])
		if watch:
			watch.unpack(saved_game[8])
			assignments=saved_game[9]
			watch.ready_bits=0
	elif mode!="client" and not watch:
		story.begin()
		story.opening = INTRO_SECONDS
	Rig.prepare_cast()
	level = DISTRICT.instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	add_child(posts)
	level.update_location(story)
	recorder.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(recorder)
	add_child(effects)
	var shade := ColorRect.new()
	shade.size = Vector2(1600,900)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.shader = preload("res://ui/vignette.gdshader")
	lens.set_shader_parameter("shade",clampf((110-Prefs.brightness)*.004,0,.28))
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
		arrive.rpc_id(1,Prefs.seat_id,Prefs.officer)
	else:
		var officer: int=saved_game[2][0] if not saved_game.is_empty() else Prefs.officer
		join_player(uid,officer if watch else 0)
		if not saved_game.is_empty():
			RECORD.restore(self,saved_game)
			saved_game = []
			show_info("Игра загружена")
		if mode=="host": show_info("Сеанс открыт   •   UDP %d",Events.PORT)

func join_player(id: int,slot: int) -> Resident:
	var p: Resident = PLAYER.instantiate()
	p.uid = id
	p.slot = slot
	p.local = id==uid
	p.name = "P"+str(id)
	players[id] = p
	p.position = story.checkpoint+OFFSET[slot]
	p.bag.money += mini(story.stage,15)*2
	if watch and mode!="client": watch.loadout(p)
	add_child(p)
	if mode=="host" and not watch and not waiting.has(slot):
		for issued: int in Chapter.ISSUE:
			if issued<=story.stage: story.issue(p,issued)
	if p.local: me = p
	elif mode=="host" and waiting.has(slot):
		RECORD.restore_resident(p,waiting[slot])
		# Wave recovery is recorded by clear_wave, including absent officers.
		# A reconnect alone must not grant free health or cancel a countdown.
		waiting.erase(slot)
	return p

func free_officer(seat: int,preferred: int) -> int:
	# Slot is the officer identity everywhere (rig, callsign, stats, saves).
	# The network peer id, never a particular uniform, determines authority.
	var available:=[0,1,2,3]
	for p: Resident in players.values(): available.erase(p.slot)
	if available.is_empty(): return -1
	if watch and seat>0 and assignments.get(seat,-1) in available: return assignments[seat]
	if watch and preferred in available and not waiting.has(preferred): return preferred
	for slot: int in available:
		if not waiting.has(slot): return slot
	return preferred if preferred in available else available[0]

@rpc("any_peer","call_remote","reliable")
func arrive(seat: int=0,preferred: int=0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or players.has(id): return
	var picked:=free_officer(seat,preferred)
	if picked<0 or players.size()>=Prefs.capacity:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if watch:
		var returning: bool=seat>0 and assignments.get(seat)==picked
		var prior: Variant = assignments.find_key(picked)
		if prior!=null: assignments.erase(prior)
		if seat>0 and not assignments.has(seat): assignments[seat]=picked
		if waiting.has(picked) and not returning: waiting.erase(picked)
	join_player(id,picked)
	notify(0,"Боец 0%d подключился",picked+1)

func depart(id: int) -> void:
	if not players.has(id): return
	var p: Resident = players[id]
	combat.drop(p,false)
	if mode=="host": waiting[p.slot] = p.report().duplicate(true)
	story.votes[p.slot] = -1
	if watch: watch.ready_bits &= ~(1<<p.slot)
	signals.erase(p.slot)
	players.erase(id)
	p.queue_free()
	if mode=="host": notify.call_deferred(0,"Боец 0%d покинул сеанс",(p.slot+1))

func spawn(kind: int,at: Vector3,id:=-1) -> Splicer:
	var f: Splicer = FOE.instantiate()
	f.kind = kind
	if id<0:
		id = next_enemy
		next_enemy += 1
	f.eid = id
	f.name = "E"+str(id)
	f.position = at
	f.anchor = at
	add_child(f)
	foes[id] = f
	return f

func ray(a: Vector3,b: Vector3,mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func reward(id: int,kind: int) -> void:
	story.kills += 1
	if watch: watch.payment(self,id,kind)

func deal_damage(target: Node,amount: int,attacker: int,drop_id: int) -> void:
	var harm: int = watch.rules.damage(attacker,target.team,amount) if watch else amount
	if harm<=0: return
	if target is Resident: target.damage(harm,players.size()==1)
	elif target is Splicer: target.hurt(harm,drop_id)

func attack(foe: Splicer,p: Resident,from: Vector3) -> void:
	if not ray(from,p.eye(),1|8|32).is_empty(): return
	var cue: String = ["pipe","revolver","pipe","flame","blast","gate","pipe","smg","rifle","clank","shock","pipe"][foe.kind]
	var harm: int=Splicer.HARM[foe.kind]
	if watch:
		harm=roundi(harm*watch.rules.threat(watch.wave))
		if foe.kind==Splicer.Kind.NITRO or (foe.kind==Splicer.Kind.RIGGER and foe.special<=0.):
			if foe.kind==Splicer.Kind.RIGGER: foe.vulnerable=2.8
			foe.special=5.1
			watch.site.warn(p.position,1.65,harm+9,3.8)
			fx("latch",from)
			return
	fx(cue,from,p.eye(),-foe.eid)
	enemy_hit(foe,p,harm)

func enemy_hit(foe: Splicer,p: Resident,harm: int) -> void:
	if p.life==Resident.Life.ALIVE and p.invulnerable<=0:
		deal_damage(p,harm,foe.team,-foe.eid)
		fx("pain",p.position+Vector3.UP)

func available(i: int) -> bool:
	var item: Dictionary = level.things[i]
	if watch and not watch.site.available(self,item.op,item.id): return false
	match item.op:
		"story":
			if item.id%100!=story.stage or story.ballot>=0: return false
			if story.stage in Chapter.PAIR: return (story.evidence & (2 if item.id>=100 else 1))==0
		"neighbour": return Chapter.LOCAL_CASES.pending(story,item.id)
		"duty": return story.pending(item.id)
		"case","take": return not level.taken.has(i)
		"cache": return not story.hidden
		"help": return not story.rescued and story.stage<Chapter.Stage.BARGE
	return true

func focus(p: Resident) -> Dictionary:
	var best := 0.0
	var result := {}
	for friend: Resident in players.values():
		if friend==p or friend.life!=Resident.Life.DOWN: continue
		var pt := friend.position+Vector3.UP*.74
		if pt.distance_to(p.eye())<2.8 and ray(p.eye(),pt,1|32).is_empty():
			return {"op":"revive","title":tr("Поднять бойца 0%d") % (friend.slot+1),"id":friend.uid}
	var parcel:=level.line9.focus(self,p)
	if not parcel.is_empty(): return parcel
	var origin := p.eye()
	var facing := p.direction()
	for i: int in level.nearby(origin):
		var item: Dictionary = level.things[i]
		var line: Vector3 = item.p-origin
		if line.length_squared()>3.1*3.1 or not available(i): continue
		var dist := line.length()
		var score := line.normalized().dot(facing)+.16*(1.-dist/3.1)
		if score<.63 and not (item.op=="take" and dist<1.91 and p.pitch<-.29): continue
		score = maxf(score,.26)
		if score<=best: continue
		if not ray(p.eye(),p.eye()+line.normalized()*(dist-.41),1).is_empty(): continue
		best = score
		result = item.duplicate()
		result["index"] = i
	return result

func loot(p: Resident,item: Dictionary) -> void:
	var bag := p.bag
	match item.id:
		0: bag.add(2)
		1:
			bag.add(0)
			bag.add(1)
		2:
			p.eve = minf(100.,p.eve+30.)
			p.hp = mini(100,p.hp+20)
		3:
			bag.add(1)
			bag.add(1)
		4:
			p.hp = mini(100,p.hp+35)
			bag.add(0)
		5:
			bag.add(4)
			bag.add(5)
	bag.money += PROPS.PAY[item.id]
	level.taken[item.index] = true
	story.collected += 1
	notify(p.uid,"Найдено   •   %s",PROPS.REWARDS[item.id])
	fx("locker" if item.id in [3,5] else "latch",item.p)

func patient(p: Resident) -> Resident:
	for other: Resident in players.values():
		if other==p or other.life!=Resident.Life.ALIVE or other.hp==100: continue
		var centre := other.eye()-Vector3.UP*.36
		if p.eye().distance_to(centre)>2.94 or p.direction().dot(p.eye().direction_to(centre))<.72: continue
		if ray(p.eye(),centre,1).is_empty(): return other
	return null

func treat(p: Resident) -> void:
	var recipient := patient(p)
	if not recipient or p.bag.supplies[0]<=0: return
	p.bag.supplies[0] -= 1
	recipient.hp = mini(100,recipient.hp+60)
	fx("action",recipient.eye())
	notify(recipient.uid,"Товарищ перевязал вас")
	notify(p.uid,"Вы перевязали товарища")

func use(p: Resident,order:=-1) -> void:
	var item := focus(p)
	if item.is_empty(): return
	if watch and item.op=="lyre":
		if order==Defence.Lyre.ORDER+item.id: watch.site.lyre.operate(self,p,item.id)
		return
	if watch and item.op=="finch":
		if order==Defence.Finch.REQUEST_BASE+item.id: watch.site.finch.operate(self,p,item.id)
		return
	if order>=0 and not item.has("line9"): return
	if item.has("line9"):
		level.line9.use(self,p,item,order)
		return
	if watch:
		if item.op in ["shop","forge","genes"]:
			if watch.site.fault or watch.site.blackout:
				notify(p.uid,"Сеть торговли недоступна")
				return
			var page := ["shop","forge","genes"].find(item.op)
			p.store=page
			if p.uid==uid: open_shop(page)
			else: open_shop.rpc_id(p.uid,page)
			return
		if item.op not in ["station","case","revive","take","tape","cache"]:
			watch.site.operate(self,p,item.op,item.id)
			return
	match item.op:
		"station": level.register_station(p,item.id)
		"neighbour": Chapter.LOCAL_CASES.use(self,p,item.id)
		"duty": story.duty(self,p,item.id)
		"case": loot(p,item)
		"revive":
			players[item.id].revive(false)
			if watch: watch.stats[p.slot][1]+=1
			notify(0,"Боец вернулся в строй")
			fx("action",p.eye())
		"take":
			if item.id==6: p.bag.money += 25
			elif not p.bag.add(item.id):
				notify(p.uid,"Нет места")
				return
			level.taken[item.index] = true
			fx("coin",item.p)
			notify(p.uid,"Собрано   •   %s",item.title)
		"tape":
			if story.talk>0 or story.ballot>=0 or story.dispatch_timer>0. or (watch and watch.air>0):
				notify(p.uid,"Дождитесь конца разговора")
				return
			story.archives |= 1<<item.id
			if p.uid==uid: play_record(item.id)
			else: play_record.rpc_id(p.uid,item.id)
		"story": story.interact(self,p,item.id)
		"cache":
			story.hidden = true
			level.opened[0] = true
			fx("pressure",item.p)
			notify(0,"Служебный ход открыт. Жильцы смогут пройти.")
		"help":
			if p.bag.supplies[0]<=0:
				notify(p.uid,"Мэй нужна аптечка")
				return
			p.bag.supplies[0] -= 1
			story.rescued = true
			fx("wheels",item.p)
			notify(0,"Мэй проведёт людей к служебному ходу")
		"shop":
			if p.uid==uid: open_shop()
			else: open_shop.rpc_id(p.uid)

func buy(p: Resident,index: int) -> void:
	var target:=focus(p)
	if target.has("line9"): return
	var current: String = target.get("op","")
	var page := ["shop","forge","genes"].find(current)
	if page<0 or index<0 or index>=8: return
	if watch and (watch.site.fault or watch.site.blackout): return
	if page!=p.store: return
	var old := p.bag.money+p.gear.adam
	var msg := p.gear.buy(p,page,index) if watch else p.bag.buy(index)
	if old!=p.bag.money+p.gear.adam:
		fx("coin",p.eye())
		notify(p.uid,msg,Depot.PRODUCTS[page][index])
	elif not msg.is_empty():
		notify(p.uid,msg)

@rpc("authority","call_remote","reliable")
func play_record(index: int) -> void:
	if index<0 or index>=Chapter.TAPES.size(): return
	tape_id = index
	newest_reel=index
	tape_time = 14.
	if DisplayServer.get_name()!="headless":
		recorder.stream = load("res://assets/nina/reel%d.ogg" % index)
		recorder.volume_db = linear_to_db(maxf(.00001,Prefs.effects))
		recorder.play()

@rpc("authority","call_remote","reliable")
func open_shop(page:=0) -> void:
	counter=page
	if not me or me.life!=Resident.Life.ALIVE: return
	release_controls()
	hud.options.hide()
	shop = true
	paused = false
	menu_index = 0
	info_time = 0.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_info(msg: String,arg: Variant=null) -> void:
	info_key = msg
	info_arg = arg
	info_time = 2.64

func notify(id: int,msg: String,arg: Variant=null) -> void:
	if id==uid or id==0: Events.notice.emit(msg,arg)
	if mode=="host":
		if id==0:
			for other: int in players:
				if other!=uid and other in multiplayer.get_peers(): remote_notice.rpc_id(other,msg,arg)
		elif id!=uid: remote_notice.rpc_id(id,msg,arg)

@rpc("authority","call_remote","reliable")
func remote_notice(msg: String,arg: Variant) -> void:
	Events.notice.emit(msg,arg)

func fx(cue: String,a: Vector3,b:=Vector3.ZERO,actor:=0,hit:=0,serial:=0) -> void:
	play_fx(cue,a,b,actor,hit,serial)
	if mode=="host": play_fx.rpc(cue,a,b,actor,hit,serial)

@rpc("authority","call_remote","unreliable",1)
func play_fx(cue: String,a: Vector3,b: Vector3,actor: int,hit: int,serial: int) -> void:
	# Snapshot and transient effect travel on separate ENet channels. Whichever
	# arrives first owns the flash, sound, tracer, hit confirmation and recoil.
	if serial>0 and (not players.has(actor) or serial<=players[actor].shown_shot): return
	fx_count += 1
	var hand: Node3D=me.view.left if cue=="shock" and actor==uid and me and me.view else null
	var barrel: Node3D
	if actor<0 and foes.has(-actor):
		var body: Rig=foes[-actor].rig
		if foes[-actor].stroke<=0.: body.kick=1.
		body.field.fire()
		barrel=body.muzzle
	if players.has(actor):
		var p: Resident = players[actor]
		if cue in Arsenal.SFX:
			p.show_shot(serial)
			var fired:=Arsenal.SFX.find(cue)
			if p.rig and p.rig.visible and p.rig.gun_id==fired: barrel=p.rig.muzzle
			elif p.local and p.view.visible and p.view.selected==fired: barrel=p.view.tip
			shots += 1
			var kick: float=Arsenal.KICK[fired]
			if watch:
				if p.gear.upgrades[fired]&4: kick*=.65
				if p.buttons&Resident.InputFlag.AIM: kick*=.72
				# Use the confirmed shot number so every peer gets the same
				# horizontal impulse, independent of decorative effects.
				var lateral:=sin(serial*2.39996323+p.slot*1.77)*.28
				p.drift=clampf(p.drift+kick*lateral,-.054,.054)
			p.recoil = minf(.13,p.recoil+kick)
			if p.local:
				if p.weapon==fired: p.view.recoil = 1.
				if hit>0: p.hit_mark = .2
		else:
			if p.local: p.view.casting=1.
			if p.rig: p.rig.field.casting=1.
	effects.show_fx(cue,a,b,hand,barrel,hit>=0)

# One short-lived signal per patrol member, in host simulation time.
const SIGNAL_SECONDS := 8.
var signals := {}
func signal_target(p: Resident) -> void:
	var now := story.alive_time
	if signals.has(p.slot) and signals[p.slot][1]-now>SIGNAL_SECONDS-.58: return
	var target := p.eye()+p.direction()*38.
	var trace := ray(p.eye(),target,1|4|8)
	if not trace.is_empty(): target = trace.position
	var focus_item := focus(p)
	if not focus_item.is_empty() and focus_item.has("p"): target = focus_item.p
	signals[p.slot] = [target,now+SIGNAL_SECONDS]
	Audio.play("tick")

func sync_signals(data: Dictionary) -> void:
	for slot: int in data:
		if not signals.has(slot) or data[slot][1]!=signals[slot][1]:
			Audio.play("tick")
			break
	signals = data

func command(action: String,value:=-1) -> void:
	if me==null or story.opening>0: return
	if action=="weapon" and watch and not me.gear.has_gun(value): return
	if action=="power" and (not me.gear.has_gene(value) if watch else value not in [0,1,2]):
		show_info("Плазмид не куплен")
		return
	if action=="use":
		var target:=focus(me)
		if target.has("line9"): value=level.line9.intent(self,me,target)
		elif target.get("op")=="finch": value=Defence.Finch.REQUEST_BASE+target.id
		elif target.get("op")=="lyre": value=Defence.Lyre.ORDER+target.id
	if action in ["power","cast","weapon","reload"]:
		trigger_held=false
		me.buttons &= ~Resident.InputFlag.TRIGGER
		aim_wanted=false
		me.set_aim(false)
	if action in ["power","cast"]:
		me.view.focus_power=true
		me.buttons |= Resident.InputFlag.POWER
	elif action in ["weapon","fire","reload"]:
		me.view.focus_power=false
		me.buttons &= ~Resident.InputFlag.POWER
	if mode=="client":
		if action=="jump" and me.life==Resident.Life.ALIVE: me.jump=true
		request.rpc_id(1,action,value,me.rotation.y,me.pitch,bool(me.buttons&Resident.InputFlag.AIM))
	else:
		combat.act(me,action,value)

@rpc("any_peer","call_remote","reliable")
func request(action: String,value: int,yaw: float,pitch: float,aimed:=false) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if story.opening>0 or mode!="host" or not players.has(sender) or not is_finite(yaw) or not is_finite(pitch): return
	var p: Resident = players[sender]
	p.aim(yaw,pitch)
	p.set_aim(aimed)
	combat.act(p,action,value)

@rpc("any_peer","call_remote","unreliable_ordered",2)
func steer(move: Vector2,flags: int,yaw: float,pitch: float,frame: int=0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or not players.has(id) or not move.is_finite() or not is_finite(yaw) or not is_finite(pitch): return
	var p: Resident = players[id]
	p.last_input = 0
	p.input_frame=clampi(frame,0,2147483647)
	p.held_frames=0
	p.move = move.limit_length(1.)
	p.buttons = flags&31
	p.set_aim(bool(flags&Resident.InputFlag.AIM))
	p.aim(yaw,pitch)

func broadcast() -> void:
	var residents := {}
	var enemies := {}
	var boxes := []
	for p: Resident in players.values(): residents[p.uid] = p.report(true)
	for f: Splicer in foes.values(): enemies[f.eid] = f.report()
	for b: RigidBody3D in level.crates: boxes.append(b.transform)
	sent_frames += 1
	# A complete checkpoint per packet also serves late joiners. Discard old ticks on receipt.
	var packets := Replication.encode([residents,enemies,boxes,story.pack(),level.opened,level.taken,signals,posts.aim,watch.pack() if watch else []])
	for dest: int in players:
		if dest==uid: continue
		for i in packets.size():
			snapshot.rpc_id(dest,sent_frames,i,packets.size(),packets[i])

@rpc("authority","call_remote","unreliable",3)
func snapshot(frame: int,index: int,count: int,packet: PackedByteArray) -> void:
	if mode!="client": return
	var rows := stream.accept(frame,index,count,packet)
	if rows.size()!=9: return
	performance.packet()
	if watch and rows[8].size()==27: watch.unpack(rows[8])
	posts.aim = rows[7]
	sync_signals(rows[6])
	latest = frame
	var residents: Dictionary = rows[0]
	var enemies: Dictionary = rows[1]
	var boxes: Array = rows[2]
	var chapter: Array = rows[3]
	var doors: Array = rows[4]
	var taken: Dictionary = rows[5]
	story.unpack(chapter)
	level.opened = doors
	level.taken = taken
	for id: int in players.keys():
		if not residents.has(id): depart(id)
	for id: int in residents:
		var first := not players.has(id)
		if first: join_player(id,residents[id][0])
		players[id].receive(residents[id],first)
		if first and id==uid and watch and me.slot!=Prefs.officer:
			show_info("Боец смены   •   %s",ScriptBook.NAMES[10+me.slot])
	for id: int in foes.keys():
		if not enemies.has(id):
			foes[id].queue_free()
			foes.erase(id)
	for id: int in enemies:
		var first := not foes.has(id)
		if first: spawn(enemies[id][0],enemies[id][1],id)
		foes[id].receive(enemies[id],first)
	# Reassigning even an unchanged transform dirties nearby shadow maps.
	for i in boxes.size():
		if level.crates[i].transform!=boxes[i]: level.crates[i].transform=boxes[i]

func inputs() -> void:
	me.last_input = 0
	me.buttons = 0
	me.move = Vector2.ZERO
	if journal or picker.active or paused or shop or story.stage==Chapter.Stage.WON or me.life!=Resident.Life.ALIVE:
		aim_wanted=false
		trigger_held=false
		return
	me.move = Input.get_vector("west","east","north","south")
	if Input.is_action_pressed("run"): me.buttons |= Resident.InputFlag.RUN
	if crouched: me.buttons |= Resident.InputFlag.DUCK
	if me.view.focus_power: me.buttons |= Resident.InputFlag.POWER
	if not me.can_aim(): aim_wanted=false
	me.set_aim(aim_wanted)
	if trigger_held and not me.view.focus_power and me.weapon==2: me.buttons |= Resident.InputFlag.TRIGGER

func _process(_dt: float) -> void:
	performance.frame(paused)
	if me and not get_tree().paused and story.opening<=0:
		me.present_eye(Engine.get_physics_interpolation_fraction())

func _physics_process(dt: float) -> void:
	if get_tree().paused: return
	if story.opening>0:
		if mode!="client": story.opening = maxf(0.,story.opening-dt)
		if me:
			if not opening_seen: Audio.play("pressure")
			opening_seen = true
			var pan := 1.-story.opening/INTRO_SECONDS
			me.aim(1.1*(1.-smoothstep(.27,.98,pan)),-.04-.077*sin(pan*PI))
			me.camera.rotation.x = me.pitch
			me.view.visible = false
		if mode=="host" and players.size()>1:
			net_timer -= dt
			if net_timer<=0:
				broadcast()
				net_timer = .06
		hud.queue_redraw()
		return
	if opening_seen and me:
		opening_seen = false
		me.aim(0.,0.)
		me.view.visible = true
	ambience_timer -= dt
	if ambience_timer<=0.:
		ambience_timer = randf_range(24.,41.)
		Audio.play(["pressure","tug","breach"][randi()%3])
	if picker.active and (me.life!=Resident.Life.ALIVE or story.stage==Chapter.Stage.WON): picker.close(self)
	if me and me.life!=Resident.Life.ALIVE: crouched=false
	if me and me.inspection and (paused or shop or journal or watch.phase!=Survival.Phase.PREP or me.life!=Resident.Life.ALIVE):
		me.inspect_body(false)
	if me and not automated:
		var last_move:=me.move
		var last_buttons:=me.buttons
		inputs()
		if mode=="client" and (last_move!=me.move or last_buttons!=me.buttons): net_timer=0.
	if mode=="client" and me and story.stage!=Chapter.Stage.WON: me.predict(dt)
	if mode!="client":
		for slot: int in signals.keys():
			if signals[slot][1]<=story.alive_time: signals.erase(slot)
	if story.stage!=Chapter.Stage.WON and mode!="client":
		for p: Resident in players.values():
			p.simulate(dt)
			if p.buffered_weapon>=0: combat.advance_trigger(p)
			if p.life==Resident.Life.DOWN and (p.timer<=0 or players.size()==1):
				p.life = Resident.Life.DEAD
				p.timer = Resident.RETURN_SECONDS
			if p.life==Resident.Life.DEAD and p.timer<=0 and not watch:
				p.revive(true,story.checkpoint+OFFSET[p.slot])
			if p.buttons&Resident.InputFlag.TRIGGER and p.weapon==2: combat.act(p,"fire",-1)
		combat.physics(dt)
		for f: Splicer in foes.values():
			f.think(dt,self)
			if f.tomb>2.43:
				f.queue_free()
				foes.erase(f.eid)
		posts.think(self,dt)
		if watch: watch.update(dt,self)
		else: story.update(dt,self)
	net_timer -= dt
	if mode!="solo" and net_timer<=0:
		net_timer = 1./30.
		if mode=="host" and players.size()>1: broadcast()
		if mode=="client" and me and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			var connection := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1)
			if connection and connection.get_state()==ENetPacketPeer.STATE_CONNECTED:
				steer.rpc_id(1,me.move,me.buttons,me.rotation.y,me.pitch,me.input_frame)
				ping = roundi(connection.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	if me:
		if watch and transmission!=watch.transmission and watch.air>0.:
			transmission=watch.transmission
			live_wire.stop()
			if watch.radio in range(20,30): newest_reel=watch.radio
			if watch.radio in range(20,30) and DisplayServer.get_name()!="headless":
				var garden:=watch.radio>=26
				var take: String="finch%d"%(watch.radio-26) if garden else "wire%d"%(watch.radio-20)
				live_wire.stream=load("res://assets/nina/%s.ogg"%take)
				live_wire.volume_db=linear_to_db(maxf(.0001,Prefs.effects))
				live_wire.play(maxf(0.,(10. if garden else 8.)-watch.air))
			else: Audio.play("radio")
		danger = maxf(0.,danger-dt)
		for hostile: Splicer in foes.values():
			if hostile.hp>0 and not hostile.guarding and hostile.focused and hostile.position.distance_to(me.position)<20.:
				danger = 3.8
				break
		Audio.score(dt,danger>0,story.talk>0 or tape_time>0 or story.dispatch_timer>0 or (watch and watch.air>0),me.position.z)
		if DisplayServer.get_name()!="headless":
			var lower := false
			if danger<=0 and me.delay<=0. and me.view.precision<.01:
				for id: int in level.residents:
					var direction: Vector3 = Chapter.TARGETS[id]+Vector3.UP*1.53-me.eye()
					if direction.length_squared()<15.5 and me.direction().dot(direction.normalized())>.63 and level.residents[id].get_parent().visible:
						lower = true
						break
			me.view.rotation.x = move_toward(me.view.rotation.x,-.74 if lower else 0.,dt*3.4)
		# Live traffic preempts tape without losing the recording position.
		var interrupt := story.talk>0 or story.ballot>=0 or story.dispatch_timer>0. or (watch and watch.air>0.)
		if tape_time>0 and recorder.stream_paused!=interrupt: recorder.stream_paused = interrupt
		if story.stage in [Chapter.Stage.MONTAGE,Chapter.Stage.PATCH] and not interrupt:
			listen_at_desk(dt)
		if last_dialogue!=story.dialogue:
			last_dialogue = story.dialogue
			if story.talk>0: Audio.play("radio")
		if shop and me.life!=Resident.Life.ALIVE: close_panel()
		if story.stage==Chapter.Stage.WON:
			shop = false
			paused = false
			hud.options.hide()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for p: Resident in players.values(): p.visual(dt,mode=="client")
		for f: Splicer in foes.values(): f.visual(dt,mode=="client")
		posts.display(self,dt)
	level.update_location(story)
	if story.talk<=0 and story.ballot<0 and story.dispatch_timer<=0 and (not watch or watch.air<=0.): tape_time = maxf(0.,tape_time-dt)
	info_time = maxf(0.,info_time-dt)
	hud.queue_redraw()

# Local preview. A partner can listen at a different receiver at the same time.
func listen_at_desk(dt: float) -> void:
	next_listen -= dt
	var item := focus(me)
	if item.get("op","")!="story":
		heard = -1
		return
	if next_listen>0. and (item.id==heard or next_listen>2.65): return
	heard = item.id
	next_listen = 3.4
	var index := floori(heard/100.)
	var source: Vector3 = item.p
	if story.stage==Chapter.Stage.MONTAGE:
		Audio.play(["bell","step","whistle"][index],source)
		if index==1:
			for lag in [.32,.66]:
				var wait := get_tree().create_timer(lag,false)
				wait.timeout.connect(repeat_step.bind(source),CONNECT_ONE_SHOT)
	else:
		Audio.play("cough" if index==1 else "log0",source)

func repeat_step(source: Vector3) -> void:
	if is_inside_tree() and story.stage==Chapter.Stage.MONTAGE: Audio.play("step",source)

func apply_preferences(page: String) -> void:
	match page:
		"video":
			level.apply_video()
			lens.set_shader_parameter("shade",clampf((110-Prefs.brightness)*.004,0,.28))
		"control":
			me.camera.fov=Prefs.fov
			me.view.update_framing()
		"net":
			for p: Resident in players.values():
				if p.tag: p.tag.visible=Prefs.tags
		"audio":
			Audio.score(0.,danger>0.,story.talk>0.,me.position.z)
			recorder.volume_db=linear_to_db(maxf(.00001,Prefs.effects))
			if live_wire: live_wire.volume_db=recorder.volume_db
	hud.queue_redraw()

func close_panel() -> void:
	hud.options.hide()
	journal = false
	shop = false
	paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu_index = 0

var saving := false

func save_shift() -> void:
	if saving or not me or mode=="client": return
	if watch and watch.phase!=Survival.Phase.PREP:
		show_info("{save}    Сохранить в перерыве между волнами")
		return
	if paused: close_panel()
	saving = true
	var card: CanvasLayer
	if DisplayServer.get_name()!="headless" and not automated:
		card = preload("res://ui/transit.gd").open(self,FloorPlan.area(me.position),"save")
		if mode=="solo": get_tree().paused = true
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
	var path := RECORD.TEAM if mode=="host" else RECORD.SLOT
	var ok := RECORD.write(self,path)
	if card:
		await get_tree().create_timer(.58 if mode=="solo" else .22,true).timeout
		if not is_inside_tree(): return
		card.queue_free()
		if mode=="solo": get_tree().paused = false
	saving = false
	if ok: notify(0,"Смена сохранена хостом" if mode=="host" else "Игра сохранена")
	else: show_info("Сохранение недоступно")
	hud.queue_redraw()

var aim_wanted:=false
var trigger_held:=false

func release_controls() -> void:
	picker.close(self)
	aim_wanted=false
	trigger_held=false
	if me:
		me.buffered_weapon=-1
		me.buttons=0
		me.move=Vector2.ZERO
		if me.inspection: me.inspect_body(false)
		net_timer=0.

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and me:
		release_controls()
		journal=false

func replay_log() -> void:
	# Use the private tape channel. A replay must never replace a squad transmission.
	if newest_reel<0 and watch:
		for i in 10:
			if (watch.site.reels if i<6 else watch.site.finch.heard)&(1<<(i if i<6 else i-6)): newest_reel=20+i
	if newest_reel<0:
		for i in Chapter.TAPES.size():
			if story.archives&(1<<i): newest_reel=i
	if newest_reel<0:
		show_info("Записей пока нет")
	elif newest_reel<20: play_record(newest_reel)
	else:
		tape_id=newest_reel
		tape_time=10. if tape_id>=26 else 8.
		if DisplayServer.get_name()!="headless":
			var take: String="finch%d"%(tape_id-26) if tape_id>=26 else "wire%d"%(tape_id-20)
			recorder.stream=load("res://assets/nina/%s.ogg"%take)
			recorder.volume_db=linear_to_db(maxf(.00001,Prefs.effects))
			recorder.play()
			recorder.stream_paused=watch and watch.air>0.

func _input(e: InputEvent) -> void:
	if saving or (e is InputEventKey and e.echo): return
	if paused and hud.options.visible:
		hud.options.options_input(e)
		return
	var action:=Prefs.bindings.action_for(e)
	var pressed:=e.is_pressed()
	if picker.active:
		picker.handle(self,e,action)
		return
	if action=="load_game" and pressed and not shop and story.opening<=0.:
		if mode!="solo": show_info("Быстрая загрузка доступна в одиночной игре")
		else: Events.play.emit("quickload","")
		return
	if action=="report" and pressed:
		show_info("Отчёт сохранён в FrameReport.txt" if performance.save(self) else "Не удалось записать отчёт")
		return
	if action=="save" and pressed and mode!="client" and not shop and story.opening<=0:
		save_shift()
		return
	if story.opening>0 and not paused:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
			if mode!="client": story.opening = 0.
		elif e is InputEventMouseButton and e.pressed and mode!="client": story.opening = 0.
		return
	if not shop and not paused and story.stage!=Chapter.Stage.WON and pressed and action in ["journal","alt_map","hints"] and story.ballot<0:
		release_controls()
		journal=not journal or tips!=(action=="hints")
		tips=action=="hints"
		hud.dossier_page=0
		hud.queue_redraw()
		return
	if journal:
		if not tips and e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT]:
			hud.dossier_page=posmod(hud.dossier_page+(1 if e.keycode==KEY_RIGHT else -1),8 if watch else 8+story.stage)
		if e.is_action_pressed("ui_cancel"): journal=false
		return
	if e.is_action_pressed("ui_cancel"):
		if shop or paused: close_panel()
		elif story.stage==Chapter.Stage.WON or not me: Events.leave.emit("")
		else:
			release_controls()
			paused=true
			menu_index=0
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			get_tree().paused=mode=="solo"
			hud.queue_redraw()
		return
	if shop or paused or story.stage==Chapter.Stage.WON:
		hud.panel_input(e)
		return
	if not me or me.life!=Resident.Life.ALIVE: return
	if action=="inspect" and watch:
		release_controls()
		me.inspect_body(pressed and watch.phase==Survival.Phase.PREP)
		return
	if story.ballot>=0 and e is InputEventKey and pressed and e.keycode in [KEY_G,KEY_H]:
		command("vote",0 if e.keycode==KEY_G else 1)
		return
	if e is InputEventMouseMotion:
		var factor:=Prefs.sensitivity*tan(deg_to_rad(me.camera.fov*.5))/tan(deg_to_rad(Prefs.fov*.5))
		factor*=lerpf(1.,Prefs.aim_speed*.01,me.view.precision)
		me.aim(me.rotation.y-e.relative.x*factor,me.pitch-e.relative.y*factor*(-1 if Prefs.invert else 1))
		return
	if action=="aim":
		if pressed or not Prefs.toggle_aim:
			aim_wanted=(not aim_wanted if Prefs.toggle_aim else pressed) and me.can_aim()
			if aim_wanted: me.view.focus_power=false
			me.set_aim(aim_wanted)
			net_timer=0.
		return
	if action=="fire": trigger_held=pressed and not me.view.focus_power
	if not pressed or action=="": return
	match action:
		"ready":
			if watch: command("ready")
		"picker": picker.open(self)
		"switch_mode":
			if me.view.focus_power: command("weapon",me.weapon)
			else: command("power",me.ability)
		"fire": command("cast" if me.view.focus_power else "fire")
		"reload": command("inject" if me.view.focus_power else "reload")
		"duck": crouched=not crouched
		"hack":
			if focus(me).get("op")=="panel": command("use")
		"listen": replay_log()
		"use","med","jump","signal","treat": command(action)
		"next_ammo","alt_ammo","prev_ammo": command("ammo",-1 if action=="prev_ammo" else 1)
		"prev_weapon","next_weapon":
			var step:=1 if action=="next_weapon" else -1
			if me.view.focus_power: command("power",me.gear.next(me.ability,step,true) if watch else posmod(me.ability+step,3))
			else: command("weapon",me.gear.next(me.weapon,step) if watch else posmod(me.weapon+step,5))
		"give_med","give_eve","give_ammo":
			if story.ballot<0 and mode!="solo": preload("res://line9/hand.gd").offer(self,["give_med","give_eve","give_ammo"].find(action))
		_:
			if action.begins_with("weapon"): command("weapon",int(action.right(1))-1)
			elif action.begins_with("power"): command("power",int(action.right(1))-1)
