extends Node

var bed := AudioStreamPlayer.new()
var bank := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bed)
	Events.sound.connect(play)

const FIELD := ["log0","pressure","siren","breach","latch","locker","wheels","tug"]

func clip(cue: String) -> AudioStream:
	if not bank.has(cue):
		var pattern := "res://assets/sound/%s.ogg" if cue in FIELD else "res://assets/audio/%s.wav"
		bank[cue] = load(pattern % cue)
	return bank[cue]

func ambience(cue: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var sound := clip(cue) as AudioStreamWAV
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(sound.get_length()*sound.mix_rate)
	bed.stream = sound
	bed.volume_db = -18.0
	bed.play()

func play(cue: String, at: Vector3 = Vector3.INF) -> void:
	if get_child_count()>28 or DisplayServer.get_name()=="headless":
		return
	var db := -5.0
	match cue:
		"step": db = -16.0
		"pressure","tug","siren": db = -8.
		"wheels","breach","latch","locker": db = -12.
		"tick","action": db = -13.0
		"cry","coin","pain": db = -9.0
	if at == Vector3.INF:
		var s := AudioStreamPlayer.new()
		s.stream = clip(cue)
		s.volume_db = db
		add_child(s)
		s.finished.connect(s.queue_free)
		s.play()
	else:
		var s := AudioStreamPlayer3D.new()
		s.stream = clip(cue)
		s.volume_db = db
		s.unit_size = 4
		s.max_distance = 36
		s.pitch_scale = randf_range(.9,1.08)
		add_child(s)
		s.position = at
		s.finished.connect(s.queue_free)
		s.play()

func _exit_tree() -> void:
	bed.stop()
	bed.stream = null

func shutdown() -> void:
	for track in get_children():
		track.stop()
		track.stream = null
	bank.clear()
	# Let the mixer retire outstanding playback handles before the main loop exits.
	await get_tree().create_timer(.12,true,false,true).timeout
	get_tree().quit()
