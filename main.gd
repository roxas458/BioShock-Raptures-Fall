extends Node

const TRANSIT = preload("res://ui/transit.gd")
var immediate := DisplayServer.get_name()=="headless"
var ticket: CanvasLayer
var screen: Node
var connecting := false
var archive := false
var connect_port:=Events.PORT
var connect_deadline := 0
var peer: ENetMultiplayerPeer

func _ready() -> void:
	get_tree().auto_accept_quit = false
	Events.play.connect(start,CONNECT_DEFERRED)
	Events.leave.connect(home,CONNECT_DEFERRED)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(func()->void: Events.leave.emit("Хост завершил сеанс"))
	home("")

func switch(path: String) -> void:
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	screen = load(path).instantiate()

func home(message: String) -> void:
	if ticket:
		ticket.queue_free()
		ticket = null
	connecting = false
	get_tree().paused = false
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	switch("res://ui/menu.tscn")
	screen.note = message
	add_child(screen)

func start(mode: String, address: String) -> void:
	if mode=="quickload":
		if ticket or not screen is Session or screen.mode!="solo" or screen.saving: return
		var slot:=preload("res://game/record.gd")
		var snapshot: Array=slot.read(slot.SLOT)
		if snapshot.size()!=(8 if archive else 10):
			screen.show_info("Не удалось прочитать сохранение")
			return
		home("")
		enter("solo",snapshot)
		return
	if connecting or ticket or screen is Node3D: return
	var data := []
	if mode in ["resume","resume_host"]:
		const SAVE = preload("res://game/record.gd")
		data = SAVE.read(SAVE.SLOT if mode=="resume" else SAVE.TEAM)
		if data.is_empty() or (not archive and data.size()!=10):
			home("Не удалось прочитать сохранение")
			return
		if mode=="resume":
			enter("solo",data)
			return
		mode = "host"
	if mode=="solo":
		enter(mode)
		return
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(Events.PORT,3) if mode=="host" else peer.create_client(address,connect_port)
	if result!=OK:
		home(tr("Не удалось открыть UDP %d. Код %d") % [Events.PORT,result])
		return
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer
	if mode=="host":
		enter(mode,data)
	else:
		connecting = true
		connect_deadline = Time.get_ticks_msec()+15000

func _process(_dt: float) -> void:
	if connecting and Time.get_ticks_msec()>=connect_deadline: failed()

func failed() -> void:
	if connecting: home(tr("Нет ответа от хоста. Проверьте адрес и порт UDP %d") % Events.PORT)

func connected() -> void:
	if connecting: enter("client")

func enter(mode: String,data: Array=[]) -> void:
	connecting = false
	var cover: CanvasLayer
	if not immediate:
		screen.set_process_input(false)
		screen.ip.release_focus()
		var district := FloorPlan.area(data[2][1]) if not data.is_empty() else 0
		cover = TRANSIT.open(self,district,mode)
		ticket = cover
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		if not is_instance_valid(cover) or ticket!=cover: return
	switch("res://game/session.tscn")
	screen.saved_game = data
	screen.mode = mode
	screen.archive = archive
	add_child(screen)
	if cover:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(cover) or ticket!=cover: return
		var deadline := Time.get_ticks_msec()+20000
		while mode=="client" and not screen.me:
			if Time.get_ticks_msec()>=deadline:
				home(tr("Нет ответа от хоста. Проверьте адрес и порт UDP %d") % Events.PORT)
				return
			await get_tree().process_frame
			if not is_instance_valid(cover) or ticket!=cover: return
		var fade := cover.create_tween()
		fade.tween_property(cover.get_child(0),"modulate:a",0.,.38)
		fade.tween_callback(cover.queue_free)
		ticket = null

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		Audio.shutdown()
