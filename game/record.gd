extends RefCounted
const SLOT := "user://survival-04.sav"
const TEAM := "user://survival-04-team.sav"
const FORMAT := "RF-S1"

static func write(s: Node,path:=SLOT) -> bool:
	if s.mode not in ["solo","host"] or s.story.opening>0 or s.me.life!=Resident.Life.ALIVE or s.story.stage==Chapter.Stage.WON: return false
	if s.watch and (s.watch.phase!=Survival.Phase.PREP or s.watch.site.hazards.size()>0): return false
	var enemies := []
	for f: Splicer in s.foes.values():
		if f.hp>0: enemies.append([f.report(),f.detail,f.cooldown,f.special,f.anchor,f.sense,f.memory])
	var cargo := []
	for b: RigidBody3D in s.level.crates: cargo.append(b.transform)
	var guests: Dictionary = s.waiting.duplicate(true)
	for p: Resident in s.players.values():
		if p!=s.me: guests[p.slot] = p.report()
	var state := [FORMAT,s.story.pack(),s.me.report(),s.level.opened,s.level.taken,enemies,cargo,guests]
	if s.watch:
		state.append(s.watch.pack())
		state.append(s.assignments)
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
	if not data is Array or data.size() not in [8,10] or data[0]!=FORMAT: return []
	if data.size()==10 and (not data[8] is Array or data[8].size()!=27 or data[8][1]!=Survival.Phase.PREP or not data[9] is Dictionary): return []
	if not data[1] is Array or data[1].size()!=40 or data[1][0]<0 or data[1][0]>=Chapter.Stage.WON: return []
	if not data[1][10] is Array or data[1][10].size()!=5 or data[1][11] not in [-1,0,1,2,3,4]: return []
	if not data[2] is Array or data[2].size()!=20 or data[2][0] not in [0,1,2,3] or data[2][14].size()!=8: return []
	if not data[3] is Array or data[3].size()!=1 or not data[4] is Dictionary: return []
	if not data[5] is Array or not data[6] is Array or data[6].size()!=Meridian.CRATES.size(): return []
	if not data[7] is Dictionary or data[7].size()>3: return []
	for slot: Variant in data[7]:
		if slot==data[2][0] or slot not in [0,1,2,3] or not data[7][slot] is Array or data[7][slot].size()!=20 or data[7][slot][0]!=slot: return []
	return data

static func restore_resident(p: Resident,row: Array) -> void:
	p.receive(row,true)
	p.holding = -1
	p.invulnerable = 1.5
	p.flash = 0.

static func restore(s: Node,data: Array) -> void:
	restore_resident(s.me,data[2])
	if s.mode=="host":
		s.waiting = data[7]
		# A reopened ballot belongs to the new roster, including returning guests.
		s.story.votes.fill(-1)
		s.story.countdown = 0.
	s.level.opened = data[3]
	s.level.taken = data[4]
	for record: Array in data[5]:
		var fields: Array = record[0]
		var f: Splicer = s.spawn(fields[0],fields[1])
		f.receive(fields,true)
		f.rotation.y = fields[2]
		f.detail = record[1]
		f.cooldown = record[2]
		f.special = record[3]
		f.anchor = record[4]
		f.sense = record[5]
		f.memory = record[6]
		f.source = s.uid
	for i in data[6].size(): s.level.crates[i].transform = data[6][i]
