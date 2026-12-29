extends Brass

const PAUSE := ["ПРОДОЛЖИТЬ","Настройки","В ГЛАВНОЕ МЕНЮ"]
var options: Control
const SHINE := Color("fff0b0")
const AGED := Color("be8747")
const CHEST := preload("res://assets/art/walnut.png")
var game: Node
var center := Vector2(800,450)

# Each child keeps a native CanvasItem command list at the current display
# resolution. The main surface still tracks world-space markers every frame.
enum Surface { MAIN, VITALS, EQUIPMENT, RETICLE, RADIO }
var surface:=Surface.MAIN
var panels: Array[Control]=[]
var last_values: Array=[]

func _ready() -> void:
	if surface!=Surface.MAIN: return
	options=preload("res://ui/options.gd").new()
	options.game=game
	options.hide()
	add_child(options)
	panels.append(self)
	for id in [Surface.VITALS,Surface.EQUIPMENT,Surface.RETICLE,Surface.RADIO]:
		var child: Control=get_script().new()
		child.name=Surface.keys()[id].to_pascal_case()
		child.surface=id
		child.game=game
		child.show_behind_parent=id!=Surface.RADIO
		child.hide()
		panels.append(child)
		add_child(child)

func refresh(values: Array) -> void:
	if not visible: show()
	if last_values!=values:
		last_values=values
		queue_redraw()

func instruments(p: Resident) -> void:
	var playing: bool=p!=null and p.life==Resident.Life.ALIVE and game.story.stage!=Chapter.Stage.WON and game.story.opening<=0 and not (game.paused or game.shop or game.journal or game.picker.active)
	if not playing:
		for i in range(1,panels.size()): panels[i].hide()
		return
	var w:=p.weapon
	panels[Surface.VITALS].refresh([p.flash,p.eve,p.hp,p.bag.supplies[1],p.bag.supplies[0]])
	panels[Surface.EQUIPMENT].refresh([w,p.view.focus_power,p.holding>=0,p.ability,p.bag.ammo[w],p.bag.supplies[w+1],p.reload_time>0,p.gear.charges,p.gear.ammo_kind,Prefs.language,Prefs.key("reload")])
	if p.inspection: panels[Surface.RETICLE].hide()
	else: panels[Surface.RETICLE].refresh([w,p.view.focus_power,p.recoil,p.hit_mark>0,p.view.precision,Combat.spread(p,game.watch!=null),p.camera.fov,p.holding>=0,Prefs.sight])

# Reuse the two-tone brass ring across the HUD and shop. The teeth form a
# single triangle list, followed by the same antialiased edge strokes.
static var rings: Dictionary={}

func make_ring(r: float) -> Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(Vector2.RIGHT.rotated(i*TAU/48)*(r+(5 if i%2==0 else -2)))
	var faces:=PackedVector2Array()
	var colors:=PackedColorArray()
	var edges:=PackedVector2Array()
	for k in 48:
		var color:=Color("9d815e")
		if k%2==0:
			color=Color("f9d79c") if k>=24 else Color("c0a789")
			edges.append(points[k])
			edges.append(points[k+1])
		faces.append(points[k])
		faces.append(points[k-1])
		faces.append(Vector2.ZERO)
		for i in 3: colors.append(color)
	var mesh:=ArrayMesh.new()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=faces
	arrays[Mesh.ARRAY_COLOR]=colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	points.append(points[0])
	return [mesh,edges,points]

func gear(c: Vector2,r: float,fill: Color=INK) -> void:
	if not rings.has(r): rings[r]=make_ring(r)
	var ring: Array=rings[r]
	draw_set_transform(c)
	draw_mesh(ring[0],null)
	draw_multiline(ring[1],Color("291b12"),1.3,true)
	draw_polyline(ring[2],Color("eed7b2"),1.05,true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(c,r-2,Color("422a18"))
	draw_circle(c,r-4,fill)
	draw_arc(c,r-3,0,TAU,56,GOLD,2.,true)
	draw_arc(c,r-7,0,TAU,56,BRONZE,1.,true)
	draw_arc(c,r-4,PI*.98,PI*1.72,24,SHINE,1.7,true)

func money(p: Resident,x: float,y: float) -> void:
	plaque(Rect2(x-8,y-7,123,46),Color("271e13"))
	var digits := "%04d" % mini(p.bag.money,9999)
	for j in 4:
		draw_rect(Rect2(x+25+j*22,y,21,32),Color("ddc59c"))
		draw_string(FONT,Vector2(x+29+j*22,y+25),digits[j],HORIZONTAL_ALIGNMENT_LEFT,-1,25,INK)
		draw_line(Vector2(x+25+j*22,y+16),Vector2(x+46+j*22,y+16),Color("55594432"))
	lettering("$",x+10,y+24,24,LIT)

func wrap_words(s: String,width: float,px: int) -> Array[String]:
	var rows: Array[String] = []
	var row := ""
	for word: String in s.split(" "):
		if FONT.get_string_size(row+" "+word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
			rows.append(row)
			row = ""
		row += (" " if row!="" else "")+word
	rows.append(row)
	return rows

const B = preload("res://game/script_book.gd")
const MAP = preload("res://world/districts.gd")
var dossier_page := 0

const PORTRAITS := preload("res://assets/art/faces.png")
const VENDOR := preload("res://assets/art/vend.png")
const METAL := preload("res://assets/art/metal.png")
const ETCH := Color("ceb491")
var last_stage := -1
var goal_until := 0.
var cash := -1
var cash_until := 0.

func meter(pos: Vector2,fraction: float,count: int,tone: Color,med: bool) -> void:
	var start := pos+Vector2(17,-15)
	draw_circle(start+Vector2(134,15),15.8,INK)
	draw_rect(Rect2(start-Vector2(2,1),Vector2(136,35)),Color("100a09cf"))
	for j in 30:
		var t := j/29.
		var profile := .18+.65*sin(PI*t)+.21*exp(-pow((t-.35)*12.,2))
		var brass := ETCH*(.41+.38*sin(t*PI)+.57*cos(t*PI*3.1))
		var ink := Color("161518e5") if j>1 and j<28 else brass
		draw_rect(Rect2(start+Vector2(0,j),Vector2(136,1.1)),ink)
		if j>2 and j<28:
			draw_rect(Rect2(start+Vector2(19,j),Vector2(114*clampf(fraction,0.,1.),1.1)),tone*profile)
		for x in [15.,132.]:
			draw_rect(Rect2(start+Vector2(x,j),Vector2(5.,1.1)),brass)
		draw_rect(Rect2(start+Vector2(137,j),Vector2(6.*sin(t*PI),1.1)),Color("b1bac8")*profile)
	draw_texture_rect(METAL,Rect2(start,Vector2(137,30)),false,Color(1,.93,.84,.13))
	draw_line(start+Vector2(16,3),start+Vector2(135,3),Color("fff5d79c"),1.,true)
	draw_line(start+Vector2(20,25),start+Vector2(131,25),Color("0000038a"),2.,true)
	draw_line(start+Vector2(23,9),start+Vector2(128,9),Color("fffce429"),3.,true)
	gear(pos,31,Color("3a281c"))
	draw_texture_rect(METAL,Rect2(pos-Vector2(19,19),Vector2(38,38)),false,Color(1.,.92,.8,.14))
	draw_rect(Rect2(pos+Vector2(14,-12),Vector2(17,24)),Color("3a281c"))
	lettering(str(count),pos.x-2,pos.y+12,35,Color("ffebbf"))
	var mark := pos+Vector2(21,1)
	if med:
		draw_rect(Rect2(mark-Vector2(8,3),Vector2(16,6)),MILK)
		draw_rect(Rect2(mark-Vector2(3,8),Vector2(6,16)),MILK)
	else:
		draw_set_transform(mark,-.69)
		draw_rect(Rect2(-3,-7,6,12),MILK)
		draw_rect(Rect2(-5,3,10,2),IVORY)
		draw_line(Vector2(0,-7),Vector2(0,-13),MILK,1.6,true)
		draw_line(Vector2(0,6),Vector2(0,10),MILK,2.1,true)
		draw_set_transform(Vector2.ZERO,0.)

func radio(speaker: String,message: String) -> void:
	panels[Surface.RADIO].refresh([speaker,message,Prefs.subs,Prefs.captions])

func draw_radio(speaker: String,message: String) -> void:
	var nameplate := Prefs.subtitle(speaker)
	var id := B.NAMES.find(speaker)
	if id<0: id = 9
	var x := 1511
	var y := 750
	var wide := id==9
	if wide:
		plaque(Rect2(x-91,y-33,164,72),Color("423a26"))
		for i in 12:
			draw_rect(Rect2(x-84,y-25+i*5,42,3),Color("110d07"))
			draw_rect(Rect2(x-84,y-22+i*5,42,1),ETCH)
		x -= 3
	else:
		draw_line(Vector2(x+34,y-35),Vector2(x+36,y-94),BRONZE,2,true)
		draw_circle(Vector2(x+36,y-94),2.5,GOLD)
		draw_arc(Vector2(x,y-38),29,PI,TAU,32,ETCH,4,true)
	plaque(Rect2(x-32,y-47,64,96),Color("302719"))
	draw_texture_rect(METAL,Rect2(x-34,y-50,68,101),false,Color(.86,.64,.31,.36))
	var cell := PORTRAITS.get_width()/4.
	var face := Rect2((id%4+.11)*cell,(id/4+.035)*cell,cell*.78,cell*.93)
	draw_texture_rect_region(PORTRAITS,Rect2(x-27,y-38,54,78),face,Color("ecdfc8"))
	draw_rect(Rect2(x-28,y-39,56,80),Color("17150f"),false,2.)
	lettering(nameplate.to_upper(),1554,829,18,Color("d4be91"),1,false,true)
	if not Prefs.captions: return
	var rows := wrap_words(nameplate+": "+Prefs.subtitle(message),807,24)
	for i in rows.size(): lettering(rows[i],800,728+(i-(rows.size()-1)*.5)*27,24,Color("fff4d1"),.5,false,true)

func equipment(p: Resident) -> void:
	var w := p.weapon
	var power := p.view.focus_power or p.holding>=0
	var c := Vector2(133,804) if power else Vector2(92,769)
	var ink := Color("ddd6c9")
	var half := 15. if power else 34.
	draw_rect(Rect2(c.x+12,c.y-half,186,half*2),Color("0000006c"))
	for edge in [-half,half]:
		draw_line(c+Vector2(18,edge),c+Vector2(62,edge),ETCH,1.5,true)
	gear(c,31 if power else 36,Color("573825"))
	if power:
		token(c,8,24)
		lettering(Arsenal.POWER[p.ability],c.x+44,c.y+8,24,ink,0)
		return
	token(c,w+1 if w else -1,27.)
	var rounds := "%d - %d" % [p.bag.ammo[w],p.bag.supplies[w+1]] if w>0 else "∞"
	lettering(rounds if p.reload_time<=0 else "Перезарядка",149,767,32,ink,0)
	lettering(Arsenal.AMMO[w],149,797,23,ink,0)
	if game.watch and p.gear.charges>0 and w>0:
		lettering(tr("Бронебойные" if p.gear.ammo_kind==1 else "Зажигательные")+"   ×%d"%p.gear.charges,149,830,18,LIT,0)
	if w>0 and p.bag.ammo[w]==0 and p.reload_time<=0:
		lettering(Prefs.key("reload")+"    "+tr("Перезарядить") if p.bag.supplies[w+1]>0 else "Нет патронов",800,514,21,LIT)

func reticle(p: Resident) -> void:
	var power: bool=p.view.focus_power or p.holding>=0
	var scoped:=p.weapon==4 and p.view.precision>.85 and not power
	var ink:=Color("ff7256") if p.hit_mark>0. else Color("fff3dcdd")
	if scoped:
		# Canvas units match the keep-aspect viewport, independent of 3D scale.
		draw_arc(center,742.,0.,TAU,160,Color("020408fa"),684.,true)
		for rim in [397.,402.]: draw_arc(center,rim,0.,TAU,144,Color("927149"),2.,true)
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var normal: Vector2=axis.orthogonal()
			for sign_i in [-1,1]:
				var direction: Vector2=axis*sign_i
				draw_line(center+direction*8.,center+direction*398.,Color("16120ffe"),2.6,true)
				draw_line(center+direction*8.,center+direction*398.,Color("cabf9977"),.9,true)
				for i in range(1,8):
					var tick: Vector2=center+direction*(i*35.)
					var d:=normal*(8. if i%2==0 else 4.)
					draw_line(tick-d,tick+d,Color("34230fd9"),2.,true)
	var dot_radius:=1.6 if p.view.precision>.9 else 2.
	draw_circle(center,dot_radius+1.25,Color("110b09e0"))
	draw_circle(center,dot_radius,ink)
	if (scoped or Prefs.sight==1) and p.hit_mark<=0.: return
	var projection:=450./tan(deg_to_rad(p.camera.fov*.5))
	var cone:=Combat.spread(p,game.watch!=null)*projection
	var r:=39. if power else maxf(lerpf(13.,6.,p.view.precision),cone)+p.recoil*90.
	if p.hit_mark>0.: r=maxf(12.,r)
	if not scoped and Prefs.sight==0:
		draw_arc(center,r+1.3,0,TAU,64,Color("06050577"),1.8,true)
		draw_arc(center,r,0,TAU,64,Color(ink,.55),1.,true)
	for i in 4:
		var dir:=Vector2.RIGHT.rotated(i*PI*.5+(.785 if p.hit_mark>0 else 0.))
		draw_line(center+dir*(r-2),center+dir*(r+5),Color.BLACK,3.,true)
		draw_line(center+dir*(r-2),center+dir*(r+5),ink,1.5,true)

func ballot(ch: Chapter) -> void:
	plaque(Rect2(407,583,786,255),Color("0a1416eb"))
	lettering("ГОЛОС СМЕНЫ",800,627,28,GOLD,.5,true)
	for j in 2:
		var y := 673+j*41
		var active: bool = ch.votes[game.me.slot]==j
		lettering("G" if j==0 else "H",476,y,23,GOLD)
		lettering(B.OPTIONS[ch.ballot*2+j],522,y,24,LIT if active else MILK,0)
		lettering(str(ch.votes.count(j)),1111,y,24,GOLD)
		if active: diamond(Vector2(446,y-7),6)
	lettering("При равенстве голосов действует первый вариант",800,766,20,IVORY)
	if ch.countdown>0: lettering(tr("До решения  %d с")%ceili(ch.countdown),800,805,21,GOLD)
	else: lettering("Каждый голосует. Отсчёт начнётся с первого голоса.",800,805,19,GOLD)

const SIGNAL_INK := [Color("92e1d6"),Color("b1d6ff"),Color("f1c893"),Color("e1aceb")]
func signal_marker(p: Resident, point: Vector3, slot: int, remaining: float, down: bool) -> void:
	var local := p.camera.to_local(point)
	var dist := local.length()
	if remaining<=0. or dist<1.6: return
	var behind := local.z>=-.05
	var pos := Vector2(1510 if local.x>=0 else 90,430) if behind else p.camera.unproject_position(point)
	var anchor := pos.clamp(Vector2(102,282),Vector2(1498,665))
	if anchor.distance_to(center)<55: anchor.y = center.y+72.
	var color: Color = Color("fb8f6c") if down else SIGNAL_INK[slot]
	color.a = clampf(remaining*2.,0.,1.)
	draw_circle(anchor,14,Color(.04,.03,.02,.71*color.a))
	draw_arc(anchor,14,0,TAU,32,color,1.35,true)
	if down:
		draw_rect(Rect2(anchor-Vector2(8,2.4),Vector2(16,4.8)),color)
		draw_rect(Rect2(anchor-Vector2(2.4,8),Vector2(4.8,16)),color)
		lettering(tr("%d с")%ceili(remaining),anchor.x,anchor.y-21,18,color)
	else: lettering("0%d"%(slot+1),anchor.x,anchor.y+6,15,color)
	if behind or pos.x<102 or pos.x>1498:
		lettering("›" if local.x>=0 else "‹",anchor.x+signf(local.x)*23,anchor.y+9,29,color)
	lettering(tr("%d м")%ceili(dist),anchor.x,anchor.y+34,16,color)

func target_marker(p: Resident) -> void:
	var target: Vector3 = game.watch.objective(p.position) if game.watch else game.story.objective(p.position)
	if target==Vector3.INF or target.distance_to(p.eye())<3.12: return
	var v := p.camera.to_local(target)
	var dest := p.camera.unproject_position(target) if v.z<-.01 else Vector2(1470 if v.x>=0 else 130,440)
	var xy := dest.clamp(Vector2(98,204),Vector2(1502,594))+Vector2.UP*62
	if xy.distance_to(center)<108.: xy.y = center.y-107.
	var side := 1 if dest.x>1502 else (-1 if dest.x<98 else 0)
	if v.z>=0: side = 1 if v.x>=0 else -1
	diamond(xy,13,Color("140c099d"))
	diamond(xy,10,LIT)
	diamond(xy,6,INK)
	if side!=0: lettering("›" if side==1 else "‹",xy.x+side*17,xy.y+9,30,LIT)
	lettering(tr("%d м") % ceili(p.position.distance_to(target)),xy.x,xy.y+32,17)

func _draw() -> void:
	var p: Resident = game.me
	if surface!=Surface.MAIN:
		if not p or last_values.is_empty(): return
		match surface:
			Surface.VITALS:
				if p.flash>0: draw_rect(Rect2(0,0,1600,900),Color(.55,.02,.01,p.flash*.42))
				meter(Vector2(92,134),p.eve/100.,p.bag.supplies[1],Color("264d90"),false)
				meter(Vector2(112,93),p.hp/100.,p.bag.supplies[0],Color("a03b24"),true)
			Surface.EQUIPMENT: equipment(p)
			Surface.RETICLE: reticle(p)
			Surface.RADIO: draw_radio(last_values[0],last_values[1])
		return
	instruments(p)
	if Prefs.show_fps: lettering("%d FPS"%Engine.get_frames_per_second(),800,29,17,IVORY)
	if not p:
		lettering("ПОДКЛЮЧЕНИЕ…",800,460,35,GOLD,.5,true)
		return
	var chapter: Chapter = game.story
	if chapter.stage==Chapter.Stage.WON:
		finale(chapter)
		return
	if game.shop:
		storefront(p)
		return
	if game.paused:
		pause_screen()
		return
	if chapter.opening>0:
		prologue(chapter.opening)
		return
	if game.picker.active:
		loadout(p)
		return
	if game.journal:
		if game.tips: show_tips()
		else: dossier(chapter)
		return
	if p.life!=Resident.Life.ALIVE:
		if p.flash>0: draw_rect(Rect2(0,0,1600,900),Color(.55,.02,.01,p.flash*.42))
		draw_rect(Rect2(0,0,1600,900),Color(.14,0,.01,.58))
		var hurt := p.life==Resident.Life.DOWN
		lettering("ВЫ РАНЕНЫ" if hurt else "ВЫ ПОГИБЛИ",800,376,61,LIT,.5,true)
		flourish(800,416,239)
		if game.watch and not hurt:
			if p.gear.returns_left()>0:
				lettering("Возрождение в Вита-камере",800,482,30)
				lettering(str(ceili(p.timer)),800,563,52,GOLD)
			else: lettering("Ожидайте окончания волны",800,482,30)
			return
		lettering("Позовите товарища, чтобы он помог вам подняться." if hurt else "Возвращение к контрольной точке",800,482,30)
		lettering(str(ceili(p.timer)),800,563,52,GOLD)
		return
	if game.watch: shift(p,game.watch)
	elif chapter.stage!=last_stage and chapter.talk<=0:
		goal_until = chapter.alive_time+6.
		last_stage = chapter.stage
	if not game.watch and chapter.alive_time<goal_until and chapter.talk<=0:
		var goal := tr(chapter.goal())
		if chapter.stage in Chapter.PAIR: goal += "   %d / 2"%int(chapter.evidence>0)
		lettering(goal,1519,94,21,IVORY,1)
	if cash!=p.bag.money:
		if cash!=-1: cash_until = chapter.alive_time+3.
		cash = p.bag.money
	if not game.watch and chapter.alive_time<cash_until: money(p,1382,211)
	if game.info_time>0: lettering(game.info,1486,175,20,IVORY,1)
	if game.mode!="solo":
		var ping := tr("Хост") if game.mode=="host" else tr("%d мс") % game.ping
		lettering("%s   •   %d / 4" % [ping,game.players.size()],1550,117,16,GOLD,1)
		var row := 0
		for other: Resident in game.players.values():
			if other==p: continue
			if other.life==Resident.Life.DOWN:
				signal_marker(p,other.position+Vector3.UP*.88,other.slot,other.timer,true)
			var state := str(other.hp)+" HP" if other.life==Resident.Life.ALIVE else tr("Нужна помощь" if other.life==Resident.Life.DOWN else "Погиб")
			lettering(tr(B.NAMES[10+other.slot])+"    "+state,66,206+row*27,18,IVORY if other.hp>0 else Color.CORAL,0)
			row += 1
	for slot: int in game.signals:
		var marker: Array = game.signals[slot]
		signal_marker(p,marker[0],slot,marker[1]-chapter.alive_time,false)
	if Prefs.guide and chapter.talk<=0: target_marker(p)
	var strip:=56.
	for f: Splicer in game.foes.values():
		if game.watch and f.heavy() and f.hp>0 and f.position.distance_to(p.position)<33.:
			var title:=tr("Бурильщик" if f.kind==4 else "Клепальщик")
			var tint:=LIT if f.guarding else (Color("78e8fa") if f.vulnerable>0. else Color("da5a39"))
			if f.guarding: title+="   ·   "+tr("Держите дистанцию")
			elif f.vulnerable>0.: title+="   ·   "+tr("Уязвим")
			lettering(title,800,strip,21,tint)
			draw_rect(Rect2(630,strip+12,340,6),INK)
			draw_rect(Rect2(630,strip+12,340.*f.hp/f.limit,6),tint)
			strip+=48.
		elif not game.watch and f.kind==4 and f.hp>0 and f.position.distance_to(p.position)<35:
			lettering("Броня под давлением" if f.shield else "Бен Бек",800,56,22,LIT)
			draw_rect(Rect2(630,71,340,6),INK)
			draw_rect(Rect2(630,71,340.*f.hp/f.limit,6),Color("5af4ed" if f.shield else "c13423"))
	var item: Dictionary = game.focus(p)
	if not item.is_empty() and chapter.ballot<0 and (item.op!="story" or chapter.talk<=0):
		var action: String = {"lyre":"Завести","pharmacy":"Получить помощь","finch":"Осмотреть","gate":"Открыть","trap":"Взвести","press":"Печатать","panel":"Взломать",
			"board":"Укрепить","generator":"Починить","forge":"Улучшить","genes":"Купить","wire":"Прослушать",
			"file":"Прочесть","parcel":"Взять","desk":"Обслужить","neighbour":"Осмотреть","station":"Привязать смену","duty":"Осмотреть","help":"Отдать аптечку","cache":"Открыть","case":"Обыскать","take":"Взять","shop":"Купить","revive":"Помочь","story":"Осмотреть","tape":"Прослушать"}[item.op]
		if item.op=="finch": action=["Прослушать","Осмотреть","Передать","Оплатить"][item.id]
		if item.op=="lyre" and item.id>0: action="Взять" if item.id==1 else "Передать"
		if item.op=="neighbour" and item.id in [2,5,13]: action = "Поговорить"
		if item.op=="story" and item.id in Chapter.PEOPLE: action = "Поговорить"
		if item.op=="duty" and item.id%3==0: action = "Взять трубку"
		var special: bool = item.op=="duty" and item.id in Chapter.HINT
		var hint: String = Prefs.hint(Chapter.HINT[item.id]) if special else tr(action)
		lettering(item.title,912,329,25,Color("ecc17b"))
		if special: lettering(hint,912,363,20,IVORY)
		else:
			var x := 912.-FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x*.5
			var cap:=Prefs.key("hack" if item.op=="panel" else "use")
			var width:=maxf(24.,FONT.get_string_size(cap,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+10.)
			var rect:=Rect2(x-width,343,width,23)
			draw_rect(rect,Color("614627"))
			draw_rect(rect,ETCH,false,1.8)
			lettering(cap,x-width*.5,361,18,IVORY)
			lettering(hint,x+10,361,20,IVORY,0)
	elif game.mode!="solo" and p.bag.supplies[0]>0 and game.patient(p):
		lettering(Prefs.key("treat")+"    "+tr("Перевязать товарища"),800,564,22,GOLD)
	if game.watch and game.watch.air>0:
		var id: int=game.watch.radio
		if id>=30: radio(Defence.TITLES[id-30],Defence.WORDS[id-30])
		elif id>=26: radio(B.NAMES[0],Defence.Finch.LINES[id-26])
		elif id>=20: radio(B.NAMES[0],Survival.WIRE[id-20])
		else: radio("Пост № 4",Survival.ALERT[id])
	elif chapter.ballot>=0:
		panels[Surface.RADIO].hide()
		ballot(chapter)
	elif game.tape_time>0 and chapter.talk<=0 and chapter.dispatch_timer<=0:
		var idx: int=game.tape_id
		if idx>=26: radio(B.NAMES[0],Defence.Finch.LINES[idx-26])
		elif idx>=20: radio(B.NAMES[0],Survival.WIRE[idx-20])
		else: radio(B.NAMES[0],Chapter.TAPES[idx])
	elif chapter.talk>0:
		var part := chapter.current()
		radio(B.NAMES[part[0]],part[1])
	elif chapter.dispatch_timer>0:
		var id := chapter.dispatch
		if id>=12: radio(Chapter.LOCAL_CASES.speaker(id-12),Chapter.LOCAL_CASES.WORDS[id-12])
		else: radio(B.NAMES[10+id/3] if id%3 else B.WORK[id/3],B.TESTIMONY[id])
	else: panels[Surface.RADIO].hide()

func loadout(p: Resident) -> void:
	draw_rect(Rect2(0,0,1600,900),Color("02080999"))
	plaque(Rect2(312,149,976,592),Color("0a1416f5"))
	lettering("Выбор снаряжения",800,213,38,LIT,.5,true)
	flourish(800,233,193)
	for i in 10:
		var area: Rect2=game.picker.cell(i)
		var center_pos:=area.get_center()
		var power:=i>=5
		var id:=i%5
		var unlocked: bool=game.picker.available(game,i)
		var active: bool=game.picker.choice==i
		var label: String=Arsenal.POWER[id] if power else Arsenal.NAMES[id]
		var tone:=LIT if active else (IVORY if unlocked else Color("697373"))
		if active: draw_rect(area,Color("94602467"))
		draw_rect(area,GOLD if active else Color("503e2c"),false,1.3)
		var y:=center_pos.y+8
		lettering(Prefs.key(("power" if power else "weapon")+str(id+1)),area.position.x+29,y,18,tone)
		lettering(label,area.position.x+62,y,22,tone,0)
		if unlocked:
			var count: String=str(Arsenal.COST[id]) if power else ("%d / %d"%[p.bag.ammo[id],p.bag.supplies[id+1]] if id else "∞")
			lettering(count,area.end.x-17,y,20,Color("94c9ee") if power else GOLD,1)
	lettering("Оружие",568,271,23,GOLD)
	lettering("Плазмиды   /   ЕВА",1034,271,23,GOLD)
	lettering(Prefs.hint("Отпустите {picker}, чтобы выбрать   •   Esc отменить"),800,692,21,IVORY)

func show_tips() -> void:
	draw_rect(Rect2(0,0,1600,900),Color("02080999"))
	plaque(Rect2(315,169,970,552),Color("0a1416f5"))
	lettering("Подсказки",800,242,40,LIT,.5,true)
	flourish(800,266,155)
	var lines: Array=["{switch_mode}    Смена оружия и плазмида","{fire}    Выстрел или применение выбранного плазмида","{reload}    Перезарядка оружия или инъекция ЕВЫ","{picker}    Выбор снаряжения","{journal}    Карта и записи"]
	if game.watch:
		if game.watch.phase==Survival.Phase.PREP: lines.push_front("{ready}    Подтвердить готовность к волне")
		else: lines.push_front("{signal}    Отметить опасность для отряда")
	for i in lines.size(): lettering(Prefs.hint(lines[i]),800,324+53*i,24,LIT if i==0 else IVORY)
	lettering("Esc",800,666,21,GOLD)

func pause_screen() -> void:
	if options.visible: return
	draw_rect(Rect2(0,0,1600,900),Color(.01,.03,.04,.68))
	plaque(Rect2(465,159,670,572))
	lettering("ПАУЗА" if game.mode=="solo" else "СЕТЕВАЯ ИГРА",800,240,47,LIT,.5,true)
	flourish(800,272,146)
	lettering(tr("%s    аптечка      %s    перезарядка / ЕВА      %s    действие")%[Prefs.key("med"),Prefs.key("reload"),Prefs.key("use")],800,326,20)
	lettering(tr("%s    огонь      %s    прицел      %s    смена режима")%[Prefs.key("fire"),Prefs.key("aim"),Prefs.key("switch_mode")],800,363,21)
	lettering(tr("%s    карта      %s    готовность      %s    метка")%[Prefs.key("journal"),Prefs.key("ready"),Prefs.key("signal")],800,400,19,GOLD)
	if game.watch and game.me:
		var available: int=game.me.gear.returns_left()
		lettering(tr("Вита-камера   •   Возрождений осталось %d")%available,800,442,22,IVORY)
	for i in PAUSE.size(): choice(tr(PAUSE[i]).to_upper(),504+58*i,game.menu_index==i)
	if game.mode=="host": lettering(Prefs.key("save")+"    "+tr("Сохранить смену   •   Время идёт"),800,688,20,GOLD)
	elif game.mode=="client": lettering("В сетевой игре время продолжает идти",800,688,20,GOLD)
	else: lettering(Prefs.key("save")+"    "+tr("Сохранить игру"),800,688,20,GOLD)

func finale(ch: Chapter) -> void:
	draw_rect(Rect2(0,0,1600,900),Color(.01,.03,.04,.84))
	if game.watch:
		report(game.watch)
		return
	lettering("1960   ·   ВОСТОРГ",800,121,25,GOLD,.5,true)
	lettering(B.ENDING[ch.outcome],800,226,60,IVORY,.5,true)
	flourish(800,268,274)
	var y := 334
	for paragraph: String in ch.epilogue():
		var lines := wrap_words(tr(paragraph),1019,24)
		for j in lines.size(): lettering(lines[j],800,y+j*31,24)
		y += 31*lines.size()+28
	choice("В ГЛАВНОЕ МЕНЮ",686,true)

func storefront(p: Resident) -> void:
	draw_rect(Rect2(0,0,1600,900),Color(0,0,0,.42))
	# Keep the world visible outside the cast-metal housing and lamp surround.
	var dst := Rect2(-52,35,1245,820)
	draw_texture_rect_region(VENDOR,Rect2(-52,77,616,748),Rect2(0,52,760,934))
	draw_texture_rect_region(VENDOR,Rect2(551,266,607,569),Rect2(744,288,749,711))
	var rim := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 65:
		var a := PI+PI*i/64
		var point := Vector2(1076,299)+Vector2(cos(a)*338,sin(a)*298)
		uv.append(point/Vector2(1536,1024))
		rim.append(dst.position+dst.size*uv[-1])
	draw_polygon(rim,PackedColorArray([Color.WHITE]),uv,VENDOR)
	var index: int = mini(game.menu_index,7)
	var page: int=game.counter
	var balance:=p.gear.adam if page==2 else p.bag.money
	for i in 9:
		var y := 160+i*69
		var on: bool = i==game.menu_index and i<8
		var box := Rect2(99,y-30,411,60)
		slot_frame(box,on)
		gear(Vector2(145,y),25,Color("674332"))
		if i<8:
			var owned:=p.gear.stock(p,page,i)
			var c := MILK if balance>=Depot.PRICES[page][i] and owned.x<owned.y else Color("aa9987")
			token(Vector2(145,y),icon(page,i),22.)
			lettering(Depot.PRODUCTS[page][i],181,y+7,18,c,0)
			lettering(str(Depot.PRICES[page][i]),481,y+8,24,c,1)
	draw_texture_rect(METAL,Rect2(584,330,522,99),false,Color("706443"))
	draw_rect(Rect2(584,330,522,99),BRONZE,false,1.5)
	token(Vector2(657,380),icon(page,index),46.)
	var owned:=p.gear.stock(p,page,index)
	lettering("У ВАС ЕСТЬ",937,371,22)
	lettering("%d / %d" % [owned.x,owned.y],937,407,34,MILK)
	var rows := wrap_words(Prefs.hint(Depot.DETAILS[page][index]),494,24)
	for i in rows.size(): lettering(rows[i],596,464+i*30,24,MILK,0)
	if game.info_time>0: lettering(game.info,845,623,21,LIT)
	lettering("Enter   /   Щелчок мышью     •     Купить",845,677,18,GOLD)
	marquee("ЗАКРЫТЬ",838,791,30,LIT if game.menu_index==8 else MILK)
	if page==2:
		plaque(Rect2(1300,337,215,66),INK)
		lettering(tr("АДАМ   %d")%balance,1407,380,27,LIT)
	else: money(p,1371,362)
	if page==1: lettering(Arsenal.NAMES[p.weapon],1390,449,23,IVORY)

func icon(page: int,index: int) -> int:
	if page==1: return [3,4,5,6,6,6,2,4][index]
	if page==2: return 8 if index<4 else 1
	return index

func panel_input(e: InputEvent) -> void:
	var accept := false
	var won: bool = game.story.stage==Chapter.Stage.WON
	var count := 1 if won else (9 if game.shop else PAUSE.size())
	var prev: int = game.menu_index
	if e is InputEventMouse:
		var pos: Vector2 = e.position
		var idx := -1
		if won:
			if Rect2(579,634,442,74).has_point(pos): idx = 0
		elif game.shop:
			if Rect2(99,126,411,552).has_point(pos): idx = int((pos.y-126)/69)
			elif Rect2(627,755,424,53).has_point(pos): idx = 8
		elif Rect2(545,465,510,174).has_point(pos): idx = int((pos.y-465)/58)
		if idx<0: return
		game.menu_index = idx
		accept = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_UP: game.menu_index = posmod(prev-1,count)
		if e.keycode==KEY_DOWN: game.menu_index = posmod(prev+1,count)
		accept = e.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if prev!=game.menu_index: Audio.play("tick")
	if accept:
		if won or (game.paused and game.menu_index==2): Events.leave.emit("")
		elif game.paused and game.menu_index==1:
			options.goto("settings")
			options.show()
			game.menu_index=0
		elif game.shop and game.menu_index<8: game.command("buy",game.menu_index)
		else: game.close_panel()
	queue_redraw()

# Enamel medallions shared by the vending machine and ammunition counter.
func token(point: Vector2,id: int,r: float) -> void:
	draw_set_transform(point,0,Vector2.ONE*r/24.)
	draw_circle(Vector2.ZERO,24,Color("3c2215"))
	draw_circle(Vector2.ZERO,21.5,Color("e4b464") if id>1 else Color("f6dcaa"))
	draw_arc(Vector2.ZERO,20.,0,TAU,48,BRONZE,2,true)
	draw_arc(Vector2.ZERO,22.,-PI,-.5,31,IVORY,2,true)
	if id<0:
		draw_line(Vector2(-10,11),Vector2(7,-7),INK,6,true)
		draw_arc(Vector2(7,-7),7,-.64,5.28,24,INK,4,true)
		draw_circle(Vector2(-10,11),4,INK)
		draw_circle(Vector2(-10,11),1.6,GOLD)
	elif id==8:
		draw_circle(Vector2(0,3),9,INK)
		draw_line(Vector2(-4,7),Vector2(2,16),INK,6,true)
		for i in 4:
			draw_line(Vector2(-6+i*4,2),Vector2(-10+i*6,-15+absf(i-1.6)*3),INK,3,true)
		draw_line(Vector2(-6,5),Vector2(-14,-3),INK,4,true)
	elif id==6 or id==7:
		if id==6:
			draw_colored_polygon(PackedVector2Array([Vector2(-13,-12),Vector2(13,-12),Vector2(10,6),Vector2(0,15),Vector2(-10,6)]),INK)
			diamond(Vector2.ZERO,9,SHINE)
		else:
			draw_polyline(PackedVector2Array([Vector2(5,-16),Vector2(-7,1),Vector2(7,-1),Vector2(-4,16)]),INK,5,true)
	elif id==0:
		var red := Color("b02c17")
		draw_rect(Rect2(-4,-13,8,26),red)
		draw_rect(Rect2(-13,-4,26,8),red)
	elif id==1:
		draw_set_transform(point,-.44,Vector2.ONE*r/24.)
		draw_rect(Rect2(-6,-11,12,20),INK)
		draw_rect(Rect2(-4,-9,8,15),Color("2c75af"))
		draw_line(Vector2(-2,-8),Vector2(-2,3),MILK,1.4,true)
		draw_rect(Rect2(-7,-12,14,4),Color("475059"))
		draw_line(Vector2(0,8),Vector2(0,16),INK,2,true)
	else:
		var count := 2 if id in [3,4] else 1
		var h := 11. if id==3 else 15.
		for j in count:
			var x := 0. if count==1 else (-6. if j==0 else 6.)
			draw_rect(Rect2(x-5,-h*.5,10,1.34*h),INK)
			draw_rect(Rect2(x-3.5,-h*.5+2,7,h),Color("a53424") if id==4 else Color("a96d30"))
			draw_rect(Rect2(x-6,h*.68,12,2.4),INK)
			var tip := PackedVector2Array([Vector2(x-4.5,-h*.53),Vector2(x-2,-h+.5),Vector2(x,-h-1),Vector2(x+2,-h+.5),Vector2(x+4.5,-h*.53)])
			draw_colored_polygon(tip,INK)
			draw_line(Vector2(x-2,-h*.38),Vector2(x-2,h*.46),SHINE,1.3,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func slot_frame(rect: Rect2,on: bool) -> void:
	var shape := StyleBoxFlat.new()
	shape.set_corner_radius_all(31)
	shape.set_border_width_all(3)
	shape.border_color = LIT if on else AGED
	shape.bg_color = Color("7a4918") if on else Color("28190e")
	shape.shadow_size = 12 if on else 4
	shape.shadow_color = Color("ffac2aca") if on else Color("030403c5")
	shape.border_blend = false
	draw_style_box(shape,rect)
	draw_texture_rect(CHEST,rect.grow_individual(-39,-6,-26,-6),false,Color(1,.93,.7,.52))
	if on:
		draw_line(rect.position+Vector2(27,4),rect.position+Vector2(rect.size.x-29,4),SHINE,3,true)
	for x in [65,rect.size.x-63]:
		for y in [-4,rect.size.y-6]:
			draw_rect(Rect2(rect.position+Vector2(x,y),Vector2(7,11)),GOLD)
			draw_rect(Rect2(rect.position+Vector2(x+2,y),Vector2(2,11)),SHINE)

func prologue(remaining: float) -> void:
	var played: float = game.INTRO_SECONDS-remaining
	var t := minf(3.999,4.*played/game.INTRO_SECONDS)
	var index := floori(t)
	var alpha := minf(1.,minf(t-index,1.-t+index)*9.)
	draw_rect(Rect2(0,0,1600,900),Color(.001,.012,.013,.21+.79*maxf(0,1.-played*.82)))
	draw_rect(Rect2(0,0,1600,106),Color("060d0e"))
	draw_rect(Rect2(0,688,1600,212),Color("060d0e"))
	lettering("1960   ·   ВОСТОРГ   ·   КИНГ-СТРИТ",800,68,31,IVORY,.5,true)
	flourish(800,688,364)
	var lines := wrap_words(Prefs.subtitle(Chapter.PROLOGUE[index]),1076,28)
	for i in lines.size(): lettering(lines[i],800,751+36*i,28,Color(MILK,alpha),.5,false,true)
	for i in 4: diamond(Vector2(752+32*i,857),5,LIT if i==index else BRONZE)
	if game.mode!="client": lettering("Пробел    Пропустить",1534,860,20,GOLD,1)

func dossier(ch: Chapter) -> void:
	draw_rect(Rect2(0,0,1600,900),Color("030608bb"))
	plaque(Rect2(144,54,1312,778),Color("0b191bfa"))
	lettering("МАРТ 1959   ·   ЧЕТВЁРТЫЙ ПОСТ" if game.watch else B.CHAPTERS[mini(ch.stage/7,7)],240,132,39,LIT,0,true)
	lettering(Prefs.key("journal")+"     /     ←   →",1366,129,20,GOLD,1)
	draw_line(Vector2(237,159),Vector2(1363,159),BRONZE,1.)
	if game.watch and dossier_page>0:
		archive_notes(ch,game.watch)
		return
	if dossier_page==0:
		var p: Resident = game.me
		lettering(B.NAMES[10+p.slot],241,223,31,GOLD,0)
		money(p,693,193)
		if game.watch: briefing(p,game.watch)
		else:
			var desc := wrap_words(tr(B.BIO[p.slot]),630,22)
			for j in desc.size(): lettering(desc[j],241,266+j*30,22,MILK,0)
			lettering("ТЕКУЩАЯ ЗАДАЧА",241,409,23,GOLD,0,true)
			var goals := wrap_words(tr(ch.goal()),621,23)
			for j in goals.size(): lettering(goals[j],241,450+j*29,23,MILK,0)
			var start := maxi(0,ch.choices.size()-ch.choices.count(-1)-3)
			for j in range(start,start+3):
				if ch.choices[j]>=0: lettering("✓   "+tr(B.OPTIONS[2*j+ch.choices[j]]),242,535+(j-start)*36,22,GOLD,0)
		lettering(tr("Тайники   %d / %d")%[ch.collected,Meridian.CACHE.size()],242,673,21,IVORY,0)
		lettering("Дела смены и записи    →",242,766,22,GOLD,0)
		var origin := Vector2(1153,638)
		for i in FloorPlan.FOOTPRINT.size():
			var r: Rect2 = FloorPlan.FOOTPRINT[i]
			var rect := Rect2(origin+r.position*2.52,r.size*2.52)
			draw_rect(rect,Color("215054" if i==FloorPlan.area(p.position) else "112e32"))
			draw_rect(rect,BRONZE,false,1.)
			if i in [6,7,8,9]: continue
			lettering(MAP.MAP_NAMES[i],rect.get_center().x,rect.get_center().y+6,14,IVORY)
		for unit: Resident in game.players.values():
			var point := origin+Vector2(unit.position.x,unit.position.z)*2.52
			draw_circle(point,5.,MILK if unit.local else Color.SKY_BLUE)
			draw_line(point,point+Vector2(-sin(unit.rotation.y),-cos(unit.rotation.y))*14.,MILK,1.8,true)
		for slot: int in game.signals:
			var spot: Vector3 = game.signals[slot][0]
			var loc := origin+Vector2(spot.x,spot.z)*2.52
			draw_arc(loc,9.,0.,TAU,24,SIGNAL_INK[slot],2.,true)
			lettering(str(slot+1),loc.x,loc.y+4,13,SIGNAL_INK[slot])
		var aim: Vector3 = game.watch.objective(p.position) if game.watch else ch.objective(p.position)
		if aim!=Vector3.INF:
			var nav := p.get_world_3d().navigation_map
			if NavigationServer3D.map_get_iteration_id(nav)>0:
				var path := NavigationServer3D.map_get_path(nav,p.position,aim,true)
				var line := PackedVector2Array()
				for step in path: line.append(origin+Vector2(step.x,step.z)*2.52)
				if line.size()>1: draw_polyline(line,Color(LIT,.74),1.7,true)
			diamond(origin+Vector2(aim.x,aim.z)*2.52,9,LIT)
		if game.watch:
			for i in 3:
				for place: Vector3 in [Defence.FORGES,Defence.GENES,Defence.GATES][i]:
					diamond(origin+Vector2(place.x,place.z)*2.52,5,[Color("79f6dc"),Color("fa8c73"),IVORY][i])
			lettering("Мастерская",242,714,19,Color("79f6dc"),0)
			lettering("Генетика",431,714,19,Color("fa8c73"),0)
			lettering("Гермодверь",625,714,19,IVORY,0)
			lettering("Вы и отряд    •    Цель отмечена золотом",1150,795,18,IVORY)
			return
		for i in Chapter.DUTIES.size():
			if ch.pending(i):
				var call: Vector3 = Chapter.DUTIES[i]
				diamond(origin+Vector2(call.x,call.z)*2.52,6,Color("79f6dc"))
		for i in Chapter.LOCAL_CASES.POINTS.size():
			if Chapter.LOCAL_CASES.pending(ch,i):
				var call: Vector3 = Chapter.LOCAL_CASES.POINTS[i]
				diamond(origin+Vector2(call.x,call.z)*2.52,6,Color("79f6dc"))
		lettering("Бирюзовые метки   ·   Дела и просьбы",243,714,19,Color("79f6dc"),0)
		lettering("Вы и отряд    •    Цель отмечена золотом",1150,795,18,IVORY)
	elif dossier_page==1:
		lettering("ЛИЧНЫЕ ДЕЛА",244,216,25,GOLD,0,true)
		for j in 4:
			var y := 281+111*j
			var done: int = ch.jobs[j]
			lettering(tr(B.NAMES[10+j])+"   /   "+tr(B.WORK[j]),245,y,23,GOLD,0)
			lettering("%d / 3"%done,1344,y,23,IVORY,1)
			var clue: String = B.CLOSE[j] if done>=3 else B.ORDER[3*j+done]
			lettering(clue,245,y+38,21,MILK,0)
		lettering("Сохраните ведомость. Четыре дела помогут остановить Бена." if ch.jobs.count(3)==4 else "Четыре дела связывает подпись начальника Бека.",800,753,20,GOLD)
	elif dossier_page<=5:
		var officer := dossier_page-2
		lettering(tr(B.NAMES[10+officer])+"   /   "+tr(B.WORK[officer]),245,218,25,GOLD,0)
		for j in 3:
			var id := officer*3+j
			var y := 279+151*j
			lettering("0%d"%(j+1),244,y,23,GOLD,0)
			if ch.jobs[officer]<=j:
				lettering(B.ORDER[id] if ch.jobs[officer]==j else "Запись не найдена",309,y,21,IVORY,0)
			else:
				var rows := wrap_words(Prefs.subtitle(B.TESTIMONY[id]),977,22)
				for k in rows.size(): lettering(rows[k],310,y+k*29,22,MILK,0,false,true)
		lettering("←     %d / 4     →"%(officer+1),800,790,19,GOLD)
	elif dossier_page<=7:
		for j in 4:
			var id := 4*(dossier_page-6)+j
			var y := 233+139*j
			lettering("0%d"%(id+1),244,y,23,GOLD,0)
			var line := tr(B.TAPES[id]) if ch.archives & (1<<id) else tr("Запись не найдена")
			var rows := wrap_words(line,968,22)
			for k in rows.size(): lettering(rows[k],327,y+k*29,22,IVORY,0)
		lettering("←     %d / 2     →"%(dossier_page-5),800,790,19,GOLD)
	else:
		var idx := clampi(dossier_page-8,0,maxi(0,ch.stage-1))
		lettering(B.GOALS[idx],243,231,25,GOLD,0)
		var y := 307
		for part: Array in ch.lines(idx):
			lettering(Prefs.subtitle(B.NAMES[part[0]]),245,y,20,GOLD,0,false,true)
			var rows := wrap_words(Prefs.subtitle(part[1]),894,22)
			for j in rows.size(): lettering(rows[j],468,y+29*j,22,IVORY,0,false,true)
			y += 47+rows.size()*29
		lettering("←    %d / %d    →"%[idx+1,ch.stage],800,776,21,GOLD)

func shift(p: Resident,w: Survival) -> void:
	var total:=str(w.rules.total) if w.rules.total else "∞"
	var wave:=w.wave+1 if w.phase==Survival.Phase.PREP else w.wave
	lettering(tr("Волна %d / %s")%[wave,total],1550,50,24,LIT,1)
	var status: String
	if w.phase==Survival.Phase.PREP:
		var n:=0
		var eligible:=0
		for unit: Resident in game.players.values():
			if unit.out_until_clear(): continue
			eligible+=1
			n+=int(bool(w.ready_bits & (1<<unit.slot)))
		status=Prefs.key("ready")+"    "+tr("Снять готовность" if w.ready_bits & (1<<p.slot) else "Готов к волне")
		status+="    %d / %d"%[n,eligible]
		if w.timer>0.: status+="    ·    %d"%ceili(w.timer)
	elif w.phase==Survival.Phase.EXIT:
		status=tr("Причал № 9    ·    %d с")%ceili(w.timer)
		if w.hold>0: status+="    %d / 3"%floori(w.hold)
	else:
		status=tr(Survival.TYPES[w.kind])+"    ·    "+tr("Осталось %d")%w.left
		if w.site.blackout: status=tr("Нет питания")+"    ·    "+status
		elif w.site.fault: status=tr("Сбой торговли")+"    ·    "+status
		elif w.site.flood: status=tr("Затопление")+"    ·    "+status
	lettering(status,1550,86,20,IVORY,1)
	if w.site.finch.stage==Defence.Finch.Stage.LIVE:
		lettering(tr("У микрофона    ·    %d / 18 с")%floori(w.site.finch.elapsed),1550,116,20,LIT,1)
	if w.phase==Survival.Phase.PREP or game.story.alive_time<cash_until:
		money(p,1407,211)
		lettering(tr("АДАМ   %d")%p.gear.adam,1550,290,19,GOLD,1)

func report(w: Survival) -> void:
	lettering("МАРТ 1959   ·   ЧЕТВЁРТЫЙ ПОСТ",800,114,25,GOLD,.5,true)
	lettering("СМЕНА ЭВАКУИРОВАНА" if w.win else "СВЯЗЬ ПОТЕРЯНА",800,209,59,IVORY,.5,true)
	flourish(800,248,274)
	lettering(tr(MatchRules.LEVELS[w.rules.difficulty])+"   ·   "+tr("Волна %d")%w.wave+"   ·   %02d:%02d   ·   "%[floori(w.time/60.),int(w.time)%60]+tr("Защитники   %d")%w.bosses,800,305,23,LIT)
	for j in 4: lettering(["Победы","Помощь","Доход, $","Падения"][j],660+j*185,380,21,GOLD)
	for i in 4:
		if not w.seats & (1<<i): continue
		lettering(B.NAMES[10+i],353,426+i*49,24,SIGNAL_INK[i],0)
		for j in 4: lettering(str(w.stats[i][j]),660+j*185,426+i*49,23,IVORY)
	choice("В ГЛАВНОЕ МЕНЮ",686,true)

func briefing(p: Resident,w: Survival) -> void:
	var prompt: String
	if w.phase==Survival.Phase.EXIT: prompt="На девятом причале соберитесь вместе и удерживайте площадку три секунды."
	elif w.site.blackout: prompt="Верните питание у генератора на нижнем этаже гостиницы."
	elif w.site.fault: prompt="Замените реле на стойке гостиницы. Тогда автоматы заработают."
	elif w.phase==Survival.Phase.FIGHT: prompt="Держите проходы. Жёлтые огни означают, что защитник ещё не видит в вас угрозу."
	elif w.packages==1: prompt="По просьбе фельдшера заберите лекарства из больницы."
	elif w.packages==2: prompt="Доставьте лекарства на стойку отеля"
	else: prompt="Осмотрите отель. Купите оружие или плазмид. Когда смена соберётся, каждый нажимает {ready}."
	var lines:=wrap_words(Prefs.hint(prompt),612,23)
	for i in lines.size(): lettering(lines[i],242,275+i*30,23,MILK,0)
	lettering("ВЕЧЕРНИЙ ВЫПУСК",242,404,24,GOLD,0,true)
	var copy:=wrap_words(tr("С выхода к типографии сняли оцепление. Найдите письмо у станка и запись в архиве участка, чтобы исправить тираж." if not w.site.printed else "Исправленный выпуск разошёлся по городу."),612,22)
	for i in copy.size(): lettering(copy[i],242,446+i*29,22,IVORY,0)
	lettering(tr("АДАМ   %d")%p.gear.adam+"     ·     "+tr("Оружие   %d / 5")%String.num_uint64(p.gear.weapons,2).count("1"),242,580,22,LIT,0)
	if game.mode!="client": lettering(Prefs.hint("{save}    Сохранить в перерыве между волнами"),242,627,20,GOLD,0)

func archive_notes(ch: Chapter,w: Survival) -> void:
	var group: int=(dossier_page-1)/2
	var known: int=[ch.archives,w.site.papers,w.site.reels,w.site.finch.heard][group]
	var text: Array=[B.TAPES,Defence.WORDS,Survival.WIRE,Defence.Finch.LINES][group]
	lettering(["Дневники Нины","Бумаги с постов","Линия типографии","Зимний сад Финча"][group],243,216,25,GOLD,0)
	if group==3:
		var hint:=wrap_words(Prefs.subtitle(Defence.Finch.NOTES[w.site.finch.stage]),1100,20)
		for k in hint.size(): lettering(hint[k],244,717+24*k,20,GOLD,0,false,true)
	for j in 4:
		var i:=4*((dossier_page-1)%2)+j
		if i>=text.size(): break
		var y:=273+122*j
		lettering("%02d"%(i+1),244,y,23,GOLD,0)
		var rows:=wrap_words(Prefs.subtitle(text[i]) if known & (1<<i) else tr("Запись не найдена"),987,22)
		for k in rows.size(): lettering(rows[k],327,y+k*28,22,IVORY,0,false,true)
	lettering("←     %d / 7     →"%dossier_page,800,790,19,GOLD)
