extends Brass

const PAUSE := ["ПРОДОЛЖИТЬ","В ГЛАВНОЕ МЕНЮ"]
const SHINE := Color("fff0b0")
const AGED := Color("be8747")
const CHEST := preload("res://assets/art/walnut.png")
var game: Node
var center := Vector2(800,450)

func gear(c: Vector2,r: float,fill: Color=INK) -> void:
	var points := PackedVector2Array()
	for i in 48:
		points.append(c+Vector2.RIGHT.rotated(i*TAU/48)*(r+(5 if i%2==0 else -2)))
	draw_colored_polygon(points,BRONZE)
	points.append(points[0])
	draw_polyline(points,GOLD,1.3,true)
	draw_circle(c,r-2,Color("422a18"))
	draw_circle(c,r-4,fill)
	draw_arc(c,r-3,0,TAU,56,GOLD,2.,true)
	draw_arc(c,r-7,0,TAU,56,BRONZE,1.,true)
	draw_arc(c,r-4,PI*.98,PI*1.72,24,SHINE,1.7,true)

func gauge(c: Vector2, frac: float,count: int,color: Color,icon: String) -> void:
	var bar := Rect2(c+Vector2(7,-14),Vector2(182,29))
	draw_rect(bar.grow(3),Color("bd100e0c"))
	draw_rect(bar,Color("ae0e0e0e"))
	draw_rect(bar,BRONZE,false,2)
	draw_rect(bar.grow(-2),IVORY,false,1)
	var fill := bar.grow(-4)
	fill.position.x += 18
	fill.size.x = 156*clampf(frac,0,1)
	draw_rect(fill,color.darkened(.24))
	draw_rect(Rect2(fill.position+Vector2.DOWN*3,Vector2(fill.size.x,11)),color)
	draw_rect(Rect2(fill.position+Vector2.DOWN*3,Vector2(fill.size.x,3)),Color(1,.95,.85,.23))
	draw_rect(Rect2(bar.end-Vector2(4,27),Vector2(7,25)),GOLD)
	gear(c,32,Color("362319"))
	lettering(str(count),c.x-4,c.y+11,31)
	lettering(icon,c.x+13,c.y+6,18,SHINE)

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

func radio(line: String) -> void:
	var rows := wrap_words(tr(line),748,23)
	draw_rect(Rect2(398,819-rows.size()*29,804,rows.size()*29+17),Color("0507068a"))
	for i in rows.size(): lettering(rows[i],800,822+(1-rows.size()+i)*29,23,MILK)
	plaque(Rect2(1382,702,151,108),Color("432f1f"))
	for n in 9:
		draw_line(Vector2(1394,722+n*8),Vector2(1424,722+n*8),GOLD,3,true)
	var recording: bool = game.tape_time>0
	var who: String = "Полевой архив" if recording else game.story.speaker()
	if not recording and game.story.extra_time>0: who = Chapter.EXTRA_WHO[game.story.extra]

	if who==Chapter.DISPATCH:
		draw_texture_rect_region(POSTER,Rect2(1436,712,87,87),Rect2(105,83,717,717))
	else:
		var middle := Vector2(1480,755)
		gear(middle,34,Color("19373b") if who!=Chapter.FOREMAN else Color("621b18"))
		lettering("0%d" % (game.tape_id+1) if recording else ("K" if who==Chapter.FOREMAN else ("R" if who==Chapter.CAPTAIN else "M")),1480,767,37,LIT,.5,true)
	draw_rect(Rect2(1436,712,87,87),GOLD,false,2)
	lettering(who,1534,847,26,GOLD,1)
	var channel := "Охрана Райана" if who==Chapter.CAPTAIN else "Радио «Меридиан»"
	if who==Chapter.FOREMAN: channel = "Люди Фонтейна"
	if recording: channel = "Полевая запись"
	elif game.story.extra_time>0: channel = "Служебная частота"
	lettering(channel,1534,872,18,IVORY,1)

func target_marker(p: Resident) -> void:
	var target: Vector3 = game.story.objective()
	if target==Vector3.INF or target.distance_to(p.position)<2.86: return
	var v := p.camera.to_local(target)
	var dest := p.camera.unproject_position(target) if v.z<-.01 else Vector2(1470 if v.x>=0 else 130,440)
	var xy := dest.clamp(Vector2(98,204),Vector2(1502,594))+Vector2.UP*62
	var side := 1 if dest.x>1502 else (-1 if dest.x<98 else 0)
	if v.z>=0: side = 1 if v.x>=0 else -1
	diamond(xy,13,Color("140c099d"))
	diamond(xy,10,LIT)
	diamond(xy,6,INK)
	if side!=0: lettering("›" if side==1 else "‹",xy.x+side*17,xy.y+9,30,LIT)
	lettering(tr("%d м") % ceili(p.position.distance_to(target)),xy.x,xy.y+32,17)

func _draw() -> void:
	var p: Resident = game.me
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
	if game.journal:
		dossier(chapter)
		return
	if p.flash>0:
		draw_rect(Rect2(0,0,1600,900),Color(.55,.02,.01,p.flash*.42))
	if p.life!=Resident.Life.ALIVE:
		draw_rect(Rect2(0,0,1600,900),Color(.14,0,.01,.58))
		var hurt := p.life==Resident.Life.DOWN
		lettering("ВЫ РАНЕНЫ" if hurt else "ВЫ ПОГИБЛИ",800,376,61,LIT,.5,true)
		flourish(800,416,239)
		lettering("Позовите товарища. Чтобы поднять вас, ему нужно нажать E." if hurt else "Возвращение к контрольной точке",800,482,30)
		lettering(str(ceili(p.timer)),800,563,52,GOLD)
		return
	gauge(Vector2(99,80),p.hp/100.,p.bag.supplies[0],Color("c6402c"),"+")
	gauge(Vector2(76,132),p.eve/100.,p.bag.supplies[1],Color("2879bb"),"V")
	lettering(tr(Arsenal.POWER[p.ability])+"    ·    Q",57,196,21,IVORY,0)
	lettering(chapter.goal(),1542,74,25,IVORY,1)
	draw_line(Vector2(1270,93),Vector2(1534,93),BRONZE,1.5,true)
	diamond(Vector2(1540,93),5)
	if chapter.stage==Chapter.Stage.DEFEND:
		var wave := tr("Перерыв   •   %d с") % ceili(chapter.rest) if chapter.rest>0 else tr("Волна %d / 3    •    Врагов %d") % [chapter.wave,chapter.remaining]
		lettering(wave,1540,129,24,GOLD,1)
	if chapter.zone==1 and chapter.assisting:
		var step := "Мэй в безопасности" if chapter.rescued else ("Устраните угрозу рядом с Мэй" if chapter.blocked else "Сопровождайте Мэй к архиву")
		lettering(step,1540,129,21,GOLD,1)
	if chapter.stage==Chapter.Stage.DRAIN:
		lettering(tr("До осушения   •   %d с") % ceili(chapter.drain),1540,129,24,GOLD,1)
	if chapter.stage==Chapter.Stage.CHOICE:
		lettering("Решение принимает командир отряда" if game.mode=="client" else "Слева — затопить шлюз. Справа — выпустить буксир.",1540,129,21,GOLD,1)
	if game.info_time>0: lettering(game.info,1541,176,23,SHINE,1)
	if game.mode=="solo": lettering(tr(Chapter.NAMES[chapter.zone]).to_upper(),1542,36,17,GOLD,1)
	if game.mode!="solo":
		var ping := tr("Хост") if game.mode=="host" else tr("%d мс") % game.ping
		lettering("%s   •   %d / 4" % [ping,game.players.size()],1541,36,17,GOLD,1)
		var row := 0
		for other: Resident in game.players.values():
			if other==p: continue
			var state := str(other.hp)+" HP" if other.life==Resident.Life.ALIVE else tr("Нужна помощь" if other.life==Resident.Life.DOWN else "Погиб")
			lettering("0%d    %s" % [other.slot+1,state],56,243+row*27,19,IVORY if other.hp>0 else Color.CORAL,0)
			row += 1
	var w := p.weapon
	gear(Vector2(88,809),39,Color("87562b"))
	token(Vector2(88,809),-1 if w==0 else w+1,28.)
	var rounds := "%d – %d" % [p.bag.ammo[w],p.bag.supplies[w+1]] if w>0 else "∞"
	lettering(rounds if p.reload_time<=0 else "Перезарядка",142,807,33,IVORY,0)
	lettering(Arsenal.AMMO[w],142,838,21,IVORY,0)
	if w>0 and p.bag.ammo[w]==0 and p.reload_time<=0: lettering("R    Перезарядить",800,570,21,LIT)
	money(p,67,704)
	target_marker(p)
	var gap: float = 7+p.recoil*97+Arsenal.SPREAD[w]*39
	draw_circle(center,1.8,IVORY)
	for i in 4:
		var dir := Vector2.RIGHT.rotated(i*PI*.5+(.785 if p.hit_mark>0 else 0.))
		draw_line(center+dir*gap,center+dir*(gap+8),Color.BLACK,3,true)
		draw_line(center+dir*gap,center+dir*(gap+8),Color.CORAL if p.hit_mark>0 else IVORY,1.65,true)
	for f: Splicer in game.foes.values():
		if f.kind==Splicer.Kind.KEEL and f.hp>0:
			lettering("Оскар Киль   •   Щит" if f.shield else Chapter.FOREMAN,800,65,26,LIT)
			draw_rect(Rect2(630,81,340,9),INK)
			draw_rect(Rect2(630,81,340.*f.hp/f.limit,9),Color("5af4ed" if f.shield else "c13423"))
			draw_rect(Rect2(630,81,340,9),GOLD,false,1)
			continue
		if f.hp<=0 or f.marked<=0 or p.camera.is_position_behind(f.position): continue
		var point := p.camera.unproject_position(f.position+Vector3.UP*2.15)
		draw_rect(Rect2(point.x-36,point.y,72,5),INK)
		draw_rect(Rect2(point.x-36,point.y,72.*f.hp/Splicer.HEALTH[f.kind],5),Color("da4d32"))
	var item: Dictionary = game.focus(p)
	if not item.is_empty():
		lettering(item.title,838,384,29,GOLD,0)
		var action: String = {"escort":"Предложить помощь","case":"Обыскать","door":"Открыть","take":"Взять","shop":"Купить","radio":"Ответить","revive":"Помочь","fuse":"Включить","siren":"Активировать","control":"Действие","tape":"Прослушать"}[item.op]
		if item.op=="control" and chapter.stage==Chapter.Stage.CHOICE:
			action = "Выполнить приказ" if item.id==chapter.stage else "Спасти семерых"
			if game.mode=="client": action = "Решает командир"
		lettering("[ E ]   "+tr(action),840,416,21,IVORY,0)
	if game.tape_time>0: radio(Chapter.TAPES[game.tape_id])
	elif Prefs.captions and chapter.extra_time>0: radio(Chapter.EXTRA[chapter.extra])
	elif Prefs.captions and chapter.talk>0:
		if chapter.dialogue in Chapter.ANSWERS and chapter.talk<2.8:
			lettering(tr("Вы    •    %s") % tr(Chapter.ANSWERS[chapter.dialogue]),800,822,22,MILK)
		else: radio(Chapter.LINES[chapter.dialogue])
	if chapter.alive_time<3. and chapter.stage==Chapter.Stage.FLAT:
		lettering("Tab    Досье отряда",800,64,23,LIT)
	if chapter.stage==Chapter.Stage.FLAT and chapter.alive_time<15:
		lettering("WASD    движение       E    действие       ЛКМ    атака       ПКМ    плазмид",800,876,19,IVORY)

func pause_screen() -> void:
	draw_rect(Rect2(0,0,1600,900),Color(.01,.03,.04,.68))
	plaque(Rect2(465,211,670,493))
	lettering("ПАУЗА" if game.mode=="solo" else "СЕТЕВАЯ ИГРА",800,310,47,LIT,.5,true)
	flourish(800,346,146)
	lettering("F    аптечка      V    ЕВА      R    перезарядка      E    действие",800,407,21)
	lettering("1 – 5    оружие       Z   X   C    плазмиды       ПКМ    применить",800,444,21)
	lettering("F2    ENGLISH" if Prefs.language=="ru" else "F2    РУССКИЙ",800,482,19,GOLD)
	for i in 2: choice(PAUSE[i],537+67*i,game.menu_index==i)
	if game.mode!="solo": lettering("В сетевой игре время продолжает идти",800,665,20,GOLD)
	else: lettering("F5    Сохранить игру",800,665,20,GOLD)

func finale(ch: Chapter) -> void:
	draw_rect(Rect2(0,0,1600,900),Color(.01,.03,.04,.76))
	lettering(tr(Chapter.NAMES[ch.zone]).to_upper(),800,230,34,GOLD,.5,true)
	flourish(800,268,247)
	lettering(Chapter.RESULTS[ch.result()],800,368,59,IVORY,.5,true)
	var lines := wrap_words(tr(Chapter.LINES[ch.result_line]),953,26)
	for i in lines.size(): lettering(lines[i],800,445+33*i,26)
	lettering(tr("Побеждено противников    %d      •      Время    %02d мин %02d с") % [ch.kills,int(ch.alive_time/60),int(ch.alive_time)%60],800,566,23,GOLD)
	if ch.zone==3:
		if ch.rescued: lettering(Chapter.EXTRA[9],800,612,22,MILK)
		choice("В ГЛАВНОЕ МЕНЮ",686,true)
	elif game.mode=="client": lettering("Ожидание командира отряда",800,686,29,LIT)
	else: choice(tr(Chapter.NAMES[ch.zone+1]).to_upper(),686,true)
	if ch.zone<3: lettering("Esc    В главное меню",800,746,21)

func storefront(p: Resident) -> void:
	draw_rect(Rect2(0,0,1600,900),Color(0,0,0,.38))
	plaque(Rect2(36,99,515,697),Color("16181b"))
	for side in [0,1]:
		for i in 3:
			draw_line(Vector2(58+i*6+side*453,118),Vector2(58+i*6+side*453,777),GOLD,3,true)
	var index: int = mini(game.menu_index,7)
	for i in 8:
		var y := 155+i*83
		var on: bool = i==game.menu_index
		var box := Rect2(93,y-33,405,66)
		slot_frame(box,on)
		gear(Vector2(126,y),25,Color("76472c"))
		if i<Arsenal.GOODS.size():
			var c := IVORY if p.bag.money>=Arsenal.PRICE[i] else Color("aa9987")
			token(Vector2(126,y),i,19.)
			lettering(Arsenal.GOODS[i],163,y+7,20,c,0)
			lettering(str(Arsenal.PRICE[i]),479,y+8,25,c,1)
	gear(Vector2(855,264),154,Color("533119"))
	for j in 21:
		var pos := Vector2(855,264)+Vector2.RIGHT.rotated(-PI*j/20)*175
		draw_circle(pos,15,Color("5afeb124"))
		draw_circle(pos,11,Color("ffcd52"))
		draw_circle(pos,8,Color("fff0bd"))
	lettering("$",855,243,92,LIT)
	plaque(Rect2(554,257,610,478),Color("201816"))
	plaque(Rect2(580,291,558,134),Color("393224"))
	gear(Vector2(664,359),48,Color("78492a"))
	token(Vector2(664,359),index,39.)
	lettering("У ВАС ЕСТЬ",929,347,22)
	lettering("%d / %d" % [p.bag.supplies[index],Arsenal.CAP[index]],929,390,34,LIT)
	draw_rect(Rect2(580,443,558,264),Color("0b0e0d"))
	var rows := wrap_words(tr(Arsenal.DETAILS[index]),494,25)
	for i in rows.size(): lettering(rows[i],606,488+i*33,25,IVORY,0)
	if game.info_time>0: lettering(game.info,860,643,22,LIT)
	lettering("Enter   /   Щелчок мышью     •     Купить",860,687,19,GOLD)
	plaque(Rect2(671,740,379,62),Color("25170e"))
	choice("ЗАКРЫТЬ",783,game.menu_index==8,28,860)
	money(p,1333,376)

func panel_input(e: InputEvent) -> void:
	var accept := false
	var won: bool = game.story.stage==Chapter.Stage.WON
	var count := 1 if won else (9 if game.shop else 2)
	var prev: int = game.menu_index
	if e is InputEventMouse:
		var pos: Vector2 = e.position
		var idx := -1
		if won:
			if Rect2(579,634,442,74).has_point(pos): idx = 0
		elif game.shop:
			if Rect2(93,116,405,664).has_point(pos): idx = int((pos.y-116)/83)
			elif Rect2(671,740,379,62).has_point(pos): idx = 8
		elif Rect2(545,492,510,134).has_point(pos): idx = int((pos.y-492)/67)
		if idx<0: return
		game.menu_index = idx
		accept = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_UP: game.menu_index = posmod(prev-1,count)
		if e.keycode==KEY_DOWN: game.menu_index = posmod(prev+1,count)
		accept = e.keycode in [KEY_ENTER,KEY_KP_ENTER]
	if prev!=game.menu_index: Audio.play("tick")
	if accept:
		if won and game.story.zone<3:
			game.continue_campaign()
		elif won or (game.paused and game.menu_index==1): Events.leave.emit("")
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
	lettering("31 ДЕКАБРЯ 1958   ·   ВОСТОРГ",800,68,31,IVORY,.5,true)
	flourish(800,688,364)
	var lines := wrap_words(tr(Chapter.PROLOGUE[index]),1076,28)
	for i in lines.size(): lettering(lines[i],800,751+36*i,28,Color(MILK,alpha))
	for i in 4: diamond(Vector2(752+32*i,857),5,LIT if i==index else BRONZE)
	if game.mode!="client": lettering("Пробел    Пропустить",1534,860,20,GOLD,1)

func dossier(ch: Chapter) -> void:
	draw_rect(Rect2(0,0,1600,900),Color("030608bb"))
	plaque(Rect2(232,85,1136,724),Color("0c191af9"))
	lettering("ДОСЬЕ ОТРЯДА",800,166,43,LIT,.5,true)
	flourish(800,191,368)
	lettering(tr(Chapter.NAMES[ch.zone]).to_upper(),302,248,27,IVORY,0,true)
	lettering(ch.goal(),1298,248,21,GOLD,1)
	var desc := wrap_words(tr(Chapter.BRIEFS[ch.zone]),982,24)
	for j in desc.size(): lettering(desc[j],302,300+j*30,24,MILK,0)
	lettering("ЗАПИСИ   /   СЛУЖБА БЕЗОПАСНОСТИ",302,410,24,GOLD,0,true)
	for j in 3:
		var y := 466+j*86
		lettering("0%d"%(j+1),317,y,24,GOLD,0)
		if ch.archives & (1<<j):
			var lines := wrap_words(tr(Chapter.TAPES[j]),886,21)
			for k in lines.size(): lettering(lines[k],389,y+27*k,21,MILK,0)
		else: lettering("Запись не найдена",389,y,21,Color("9e9886"),0)
	if ch.zone>=1:
		lettering("Мэй доставила оттиск жетона" if ch.rescued else "Найдите Мэй на станции",800,712,23,LIT)
	lettering("Время идёт   •   Отпустите Tab, чтобы вернуться",800,768,19,GOLD)
