extends RefCounted
## Local solo snapshot. No object deserialization. Save to a sibling before replacing the slot.
const SLOT := "user://patrol-02.sav"
const FORMAT := "RF-02-1"

static func write(s: Node,path:=SLOT) -> bool:
	if s.mode!="solo" or s.story.opening>0 or s.me.life!=Resident.Life.ALIVE or s.story.stage==Chapter.Stage.WON: return false
	var enemies := []
	for f: Splicer in s.foes.values():
		if f.hp>0: enemies.append([f.report(),f.focused,f.cooldown,f.special])
	var cargo := []
	for b: RigidBody3D in s.level.crates: cargo.append(b.transform)
	var state := [FORMAT,s.story.pack(),s.story.queued,s.story.next_spawn,s.story.extra_seen,s.me.report(),
		s.level.opened,s.level.taken,enemies,cargo]
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_var(state,false)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

static func read(path:=SLOT) -> Array:
	if not FileAccess.file_exists(path): return []
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>1048576: return []
	var data: Variant = file.get_var(false)
	file.close()
	if not data is Array or data.size()!=10 or data[0]!=FORMAT: return []
	if not data[1] is Array or data[1].size()!=21 or data[1][9] not in [0,1,2,3]: return []
	if not data[5] is Array or data[5].size()!=18 or data[5][14].size()!=8: return []
	if not data[8] is Array or not data[9] is Array: return []
	if data[9].size()!=[6,3,3,4][data[1][9]]: return []
	return data

static func restore(s: Node,data: Array) -> void:
	s.story.queued = data[2]
	s.story.next_spawn = data[3]
	s.story.extra_seen = data[4]
	s.me.receive(data[5],true)
	s.me.holding = -1
	s.me.invulnerable = 1.5
	s.me.flash = 0.
	s.level.opened = data[6]
	s.level.exploded = data[6][0]
	s.level.taken = data[7]
	for i in s.level.doors.size():
		if data[6][i]: s.level.doors[i].position.y = 3.36
	for record: Array in data[8]:
		var fields: Array = record[0]
		var f: Splicer = s.spawn(fields[0],fields[1])
		f.receive(fields,true)
		f.rotation.y = fields[2]
		f.focused = record[1]
		f.cooldown = record[2]
		f.special = record[3]
		f.source = s.uid
	for i in data[9].size(): s.level.crates[i].transform = data[9][i]
