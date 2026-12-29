extends RefCounted
## A request names the intended recipient. Only the host chooses a pocket and count.
const Stock:=preload("res://line9/stock.gd")
const KEYS:=[KEY_K,KEY_L,KEY_J]
const DISTANCE:=3.2

static func partner(s: Node,p: Resident) -> Resident:
	var from:=p.eye()
	var query:=PhysicsRayQueryParameters3D.create(from,from+p.direction()*DISTANCE,1|2|4|8,[p.get_rid()])
	var hit:=p.get_world_3d().direct_space_state.intersect_ray(query)
	var other:=hit.get("collider") as Resident
	if not other or other==p or other.life!=Resident.Life.ALIVE: return null
	if s.players.get(other.uid)!=other or p.position.distance_squared_to(other.position)>DISTANCE*DISTANCE: return null
	return other

static func key(s: Node,event: InputEventKey) -> bool:
	var code:=event.physical_keycode if event.physical_keycode else event.keycode
	var action:=KEYS.find(code)
	if action<0 or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return false
	offer(s,action)
	return true

static func offer(s: Node,action: int) -> void:
	var other:=partner(s,s.me)
	if other==null: s.show_info("Наведитесь на напарника в трёх шагах")
	else: s.command("handoff",other.uid*4+action)

static func exchange(s: Node,p: Resident,request: int) -> void:
	if s.mode=="client" or p.life!=Resident.Life.ALIVE or request<4 or s.story.opening>0: return
	if s.story.ballot>=0 or s.story.stage==Chapter.Stage.WON or p.holding>=0: return
	var now: float=s.story.alive_time
	if now<float(p.get_meta("next_handoff",0.0)): return
	p.set_meta("next_handoff",now+.38)
	var recipient:=partner(s,p)
	if not recipient or recipient.uid!=(request>>2):
		s.notify(p.uid,"Напарник вне досягаемости")
		return
	var good:=request&3
	if good==3: return
	if good==2:
		if p.weapon==0 or p.reload_time>0:
			s.notify(p.uid,"Возьмите оружие и закончите перезарядку")
			return
		good=p.weapon+1
	if p.bag.supplies[good]<=0:
		s.notify(p.uid,"В запасе ничего нет")
		return
	var moved:=Stock.hand_over(p.bag,recipient.bag,good)
	if moved==0:
		s.notify(p.uid,"У напарника нет места")
		return
	s.fx("latch",recipient.eye())
	var title: String=Arsenal.GOODS[good] if good<2 else Arsenal.AMMO[good-1]
	s.notify(p.uid,"Передано   •   %s",title)
	s.notify(recipient.uid,"От напарника   •   %s",title)
