extends RefCounted
## Transient selection on the local machine. Issue a single ordinary command on release.
var active:=false
var choice:=0

func open(g: Session) -> void:
	g.release_controls()
	choice=5+g.me.ability if g.me.view.focus_power else g.me.weapon
	active=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	g.hud.queue_redraw()

func close(g: Session,accept:=false) -> void:
	if not active: return
	active=false
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if accept and g.me.life==Resident.Life.ALIVE:
		g.command("power" if choice>=5 else "weapon",choice%5)
	g.hud.queue_redraw()

func available(g: Session,id: int) -> bool:
	if id<0 or id>=10: return false
	if not g.watch: return id<8
	return g.me.gear.has_gun(id) if id<5 else g.me.gear.has_gene(id-5)

static func cell(id: int) -> Rect2:
	return Rect2(348+465*(id/5),286+(id%5)*71,439,64)

func handle(g: Session,e: InputEvent,action: String) -> void:
	if action=="picker":
		if not e.is_pressed(): close(g,true)
		return
	if e.is_action_pressed("ui_cancel"):
		close(g)
		return
	var candidate:=-1
	if e is InputEventMouse:
		for id in 10:
			if cell(id).has_point(e.position): candidate=id
	if e.is_pressed():
		if action in ["next_weapon","prev_weapon"]:
			for step in range(1,11):
				candidate=posmod(choice+step*(1 if action=="next_weapon" else -1),10)
				if available(g,candidate): break
		elif action.begins_with("power"): candidate=4+int(action.right(1))
		elif action.begins_with("weapon"): candidate=int(action.right(1))-1
		elif action=="switch_mode": candidate=g.me.weapon if choice>=5 else 5+g.me.ability
	if available(g,candidate) and choice!=candidate:
		choice=candidate
		Audio.play("tick")
		g.hud.queue_redraw()
