extends RefCounted
## "Table for four" is part of the current shift. The piano is a repeatable
## distraction, but the kitchen ticket can only be settled once by the crew.
enum Meal { SEALED, SERVED, PATROL, KITCHEN }
const PIANO:=Vector3(40.5,0.,26.31)
const LISTEN:=Vector3(40.5,0.,24.12)
const TABLE:=Vector3(45.,0.,23.)
const BELL:=Vector3(35.9,0.,40.)
const ROLL_SECONDS:=24.
const ATTENTION:=10.
const ORDER:=2200
const OFFERS:=["Механическое пианино","Ужин для отряда   •   +35 здоровья","Ужин для кухни   •   Помощь при ранении"]
var song_wave:=-1
var song_start:=-1.
var meal:=Meal.SEALED

func pack() -> Array:
	return [song_wave,song_start,meal]

func unpack(row: Array) -> void:
	song_wave=row[0]
	song_start=row[1]
	meal=row[2]

func playing(w: Survival) -> bool:
	return song_start>=0. and w.time-song_start<ROLL_SECONDS and w.phase!=Survival.Phase.REPORT

func available(w: Survival,id: int) -> bool:
	if w.phase==Survival.Phase.REPORT: return false
	if id==0: return song_wave!=w.wave and not playing(w)
	return id in [1,2] and meal==Meal.SERVED

func operate(s: Node,p: Resident,id: int) -> void:
	var w: Survival=s.watch
	if s.mode=="client" or p.life!=Resident.Life.ALIVE or not available(w,id): return
	match id:
		0:
			song_wave=w.wave
			song_start=w.time
			s.fx("latch",PIANO+Vector3.UP)
			s.notify(0,"«Лира»   •   Музыка отвлечёт тех, кто рядом")
		1:
			meal=Meal.PATROL
			for mate: Resident in s.players.values():
				if mate.life==Resident.Life.ALIVE: mate.hp=mini(100,mate.hp+35)
				mate.bag.add(0)
			s.fx("action",TABLE+Vector3.UP)
			s.notify(0,"Ужин отряда   •   Лечение и аптечка")
			w.speak(16,10.)
		2:
			meal=Meal.KITCHEN
			s.fx("bell",BELL+Vector3.UP)
			s.notify(0,"Помощь кухни   •   +6 с на спасение и +2 с защиты")
			w.speak(17,10.)

func update(s: Node) -> void:
	if meal!=Meal.SEALED or song_start<0. or playing(s.watch): return
	meal=Meal.SERVED
	s.notify(0,"«Лира»   •   Ужин на столике № 4 или звонок у бара")
	# Don't cut off an important warning or an audio diary on the last chord.
	if s.watch.air<=0.: s.watch.speak(15,13.)
