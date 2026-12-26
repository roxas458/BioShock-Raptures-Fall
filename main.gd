extends Node

var screen: Node
var connecting := false
var timeout := 0.0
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
	if connecting or screen is Node3D: return
	if mode=="resume":
		var data := preload("res://game/record.gd").read()
		if data.is_empty():
			home("Не удалось прочитать сохранение")
			return
		enter("solo",data)
		return
	if mode=="solo":
		enter(mode)
		return
	peer = ENetMultiplayerPeer.new()
	var result := peer.create_server(Events.PORT,3) if mode=="host" else peer.create_client(address,Events.PORT)
	if result!=OK:
		home(tr("Не удалось открыть UDP %d. Код %d") % [Events.PORT,result])
		return
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = peer
	if mode=="host":
		enter(mode)
	else:
		connecting = true
		timeout = 9

func _process(dt: float) -> void:
	if connecting:
		timeout -= dt
		if timeout<=0: failed()

func failed() -> void:
	if connecting: home(tr("Нет ответа от хоста. Проверьте адрес и порт UDP %d") % Events.PORT)

func connected() -> void:
	if connecting: enter("client")

func enter(mode: String,data: Array=[]) -> void:
	connecting = false
	switch("res://game/session.tscn")
	screen.saved_game = data
	screen.mode = mode
	screen.chapter_start = Prefs.start_zone
	add_child(screen)

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		Audio.shutdown()
