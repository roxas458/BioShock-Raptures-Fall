class_name MatchRules
extends RefCounted
## Rules are snapshotted for the round. A guest's preferences never affect the host.
enum Team { WATCH, MOB, MACHINES, SALVAGE }
const LENGTHS := [3,6,10,0]
const LEVELS := ["Патруль","Осада","Блокада"]
const SPAWNS := [FloorPlan.START, Vector3(-35,.1,-38),Vector3(-19,.1,-168)]
var difficulty := 1
var total := 6
var friendly := false

func configure() -> void:
	difficulty = Prefs.difficulty
	total = LENGTHS[Prefs.duration]
	friendly = Prefs.friendly

func pack() -> Array:
	return [difficulty,total,friendly]

func unpack(data: Array) -> void:
	difficulty = data[0]
	total = data[1]
	friendly = data[2]

func wave_size(wave: int, n: int) -> int:
	return mini(68,5+wave*2+difficulty*3+(n-1)*(4+wave/3))

func threat(wave: int) -> float:
	return [.72,1.,1.26][difficulty]*(1.+minf(.48,(wave-1)*.028))

func vitality(kind: int,wave: int,n: int) -> int:
	var armour: int = [118,103,94,133,654,117,209,85,579,189,145,111][kind]
	var boss := kind in [4,8]
	return roundi(armour*[.89,1.,1.1][difficulty]*(1.+minf(.38,wave*.022))*(1.+(n-1)*(.49 if boss else .055)))

func damage(team: int,victim: int,amount: int) -> int:
	if team==victim:
		return roundi(amount*.35) if friendly and team==Team.WATCH else 0
	return maxi(0,amount)
