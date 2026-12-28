extends Node

var bed := AudioStreamPlayer.new()
var bank := {}
var layers: Array[AudioStreamPlayer] = []
var intensity := 0.
var blend := 0.
var duck := 1.

func start_layers() -> void:
	if DisplayServer.get_name()=="headless" or not layers.is_empty(): return
	for id in ["tide","rush","harbour"]:
		var track := AudioStreamPlayer.new()
		track.stream = load("res://assets/score/"+id+".ogg")
		(track.stream as AudioStreamOggVorbis).loop = true
		track.volume_db = -80.
		add_child(track)
		track.play()
		layers.append(track)

func score(dt: float,danger: bool,talking: bool,z: float) -> void:
	if layers.is_empty(): return
	intensity = move_toward(intensity,1. if danger else 0.,dt*(.85 if danger else .24))
	duck = move_toward(duck,.44 if talking else 1.,dt*1.7)
	blend = move_toward(blend,1. if z< -50. else .34,dt*.46)
	var mix := Prefs.music*duck*.56
	layers[0].volume_db = linear_to_db(maxf(.0001,mix*(1.-intensity)))
	layers[1].volume_db = linear_to_db(maxf(.0001,mix*1.18*intensity))
	layers[2].volume_db = linear_to_db(maxf(.0001,Prefs.ambience*blend*.71))
	bed.volume_db = -12.+linear_to_db(maxf(.0001,Prefs.ambience))

func menu_mix() -> void:
	if DisplayServer.get_name()=="headless": return
	start_layers()
	layers[0].volume_db = linear_to_db(maxf(.0001,Prefs.music*.52))
	layers[1].volume_db = -80.
	layers[2].volume_db = -80.
	bed.volume_db = -12.+linear_to_db(maxf(.0001,Prefs.ambience))
	intensity = 0.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bed)
	Events.sound.connect(play)

const FIELD := ["bell","whistle","cough","drag","safeties","hooks","steam","log0","pressure","siren","breach","latch","locker","wheels","tug","bellows","steamcry","shards","clank","rasp","shriek","sputter","whine","hullcreak","station","valve","porcelain"]

func clip(cue: String) -> AudioStream:
	if not bank.has(cue):
		var pattern := "res://assets/sound/%s.ogg" if cue in FIELD or cue in ["shell","hammer"] else "res://assets/audio/%s.wav"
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
	start_layers()
	if cue=="waves": menu_mix()

func play(cue: String, at: Vector3 = Vector3.INF) -> void:
	if get_child_count()>28 or DisplayServer.get_name()=="headless":
		return
	var db := -5.0
	match cue:
		"shell": db = -5.
		"hammer": db = -1.
		"step": db = -16.0
		"pressure","tug","siren","steamcry","shards": db = -8.
		"wheels","breach","latch","locker": db = -12.
		"tick","action": db = -13.0
		"whistle","bell": db = -11.0
		"cough": db = -3.0
		"rasp","sputter": db = -8.
		"shriek": db = -10.
		"clank","whine": db = -6.
		"cry","coin","pain": db = -9.0
	db += linear_to_db(maxf(.0001,Prefs.effects))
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
