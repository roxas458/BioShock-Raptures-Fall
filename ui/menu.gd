extends Brass

const SKY := preload("res://assets/art/title.png")
const ITEMS := ["ОДИНОЧНАЯ ИГРА","СОЗДАТЬ ИГРУ","ПОДКЛЮЧИТЬСЯ","ВЫБОР ГЛАВЫ","УПРАВЛЕНИЕ","НАСТРОЙКИ","ВЫХОД"]
const OPTIONS := ["Чувствительность","Угол обзора","Громкость","Полный экран","Язык","ГРАФИКА И СУБТИТРЫ","НАЗАД"]
const VIDEO := ["Яркость","Масштаб 3D","Сглаживание","Свечение","Тени","Верт. синхронизация","Субтитры","НАЗАД"]
const GUIDE := [
	["W A S D   /   Shift","Ходьба   /   бег"],["Пробел   /   Ctrl","Прыжок   /   присесть"],
	["ЛКМ   /   R","Атака   /   перезарядка"],["1 – 5   /   колесо","Смена оружия"],
	["ПКМ   /   Q","Плазмид   /   сменить"],["Z   X   C","Ток   /   огонь   /   телекинез"],
	["F   /   V","Аптечка   /   инъекция ЕВЫ"],["E","Действие   /   поднять товарища"],
	["СКМ","Прицеливание"],["Tab   /   F2","Досье   /   смена языка"],["Esc","Пауза   /   закрыть окно"]]
const CONTINUE := Rect2(48,731,298,58)
var has_save := FileAccess.file_exists(preload("res://game/record.gd").SLOT)
const TOGGLE := Rect2(48,813,254,58)
var page := "main"
var selected := 0
var ip := LineEdit.new()
var note := ""
var elapsed := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.ambience("waves")
	add_child(ip)
	ip.visible = false
	ip.position = Vector2(595,423)
	ip.size = Vector2(410,58)
	ip.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.max_length = 45
	ip.text = Prefs.address
	ip.add_theme_font_override("font", FONT)
	ip.add_theme_font_size_override("font_size",30)
	ip.add_theme_color_override("font_color",IVORY)
	var panel := StyleBoxFlat.new()
	panel.bg_color = INK
	panel.set_border_width_all(2)
	panel.border_color = GOLD
	ip.add_theme_stylebox_override("normal",panel)
	ip.add_theme_stylebox_override("focus",panel)
	ip.text_submitted.connect(func(_s:String)->void: activate(0))

func _process(dt: float) -> void:
	elapsed += dt
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(SKY,Rect2(0,0,1600,900),false)
	for i in 45:
		var a := fmod(elapsed*.12 + sin(i*453.1)*.44+.5,1)
		var pos := Vector2(140 + sin(i*i*54.3)*73 + a*110,620-a*265)
		var glow := Color(1,.46,.08,sin(a*PI)*.88)
		draw_line(pos,pos+Vector2(1,-2),glow,1.7,true)
		draw_circle(pos,3,glow*.23)
	if page == "main":
		for i in ITEMS.size():
			var caption: String = ITEMS[i]
			if i==3: caption = tr("ВЫБОР ГЛАВЫ")+"   ·   "+["I","II","III","IV"][Prefs.start_zone]
			choice(caption,495+i*46,i==selected,33)
		if has_save:
			plaque(CONTINUE,Color("071217da"))
			lettering("F9",86,768,20,GOLD)
			lettering("ЗАГРУЗИТЬ ИГРУ",217,768,22,IVORY,.5,true)
		plaque(TOGGLE,Color("071217c9"))
		lettering("F2",86,850,20,GOLD)
		lettering("ENGLISH" if Prefs.language=="ru" else "РУССКИЙ",190,850,23,IVORY,.5,true)
		flourish(800,816,97)
		lettering(str(ProjectSettings.get_setting("application/config/version"))+"   /   ALPHA",1534,850,18,IVORY,1)
		if note: lettering(note,800,863,24)
		return
	draw_rect(Rect2(0,0,1600,900),Color(0,.01,.03,.56))
	plaque(Rect2(434,135,732,640))
	lettering({"join":"ПОДКЛЮЧЕНИЕ","settings":"НАСТРОЙКИ","guide":"УПРАВЛЕНИЕ","wait":"ПОИСК СЕАНСА","chapters":"ВЫБОР ГЛАВЫ","video":"ГРАФИКА И СУБТИТРЫ"}[page],800,226,43,LIT,.5,true)
	flourish(800,260,226)
	match page:
		"chapters":
			for i in 4:
				choice(tr(Chapter.NAMES[i]).to_upper(),338+i*70,i==selected,31)
			choice("НАЗАД",618,selected==4)
			lettering("Стартовая глава для одиночной игры и хоста",800,705,21,GOLD)
		"guide":
			for i in GUIDE.size():
				lettering(GUIDE[i][0],765,310+34*i,24,GOLD,1)
				lettering(GUIDE[i][1],815,310+34*i,24,IVORY,0)
			choice("НАЗАД",722,true)
		"join","wait":
			lettering(tr("IP-адрес хоста     /     UDP %d") % Events.PORT,800,378,26)
			lettering(note,800,537,22,GOLD)
			if page=="join":
				choice("ВОЙТИ",628,selected==0)
				choice("НАЗАД",696,selected==1)
			else:
				lettering(Prefs.address,800,460,30)
				choice("ОТМЕНА",628,true)
		"video":
			var values := [str(Prefs.brightness)+" %",str(Prefs.resolution)+" %",[tr("Выкл."),"MSAA ×2","MSAA ×4"][Prefs.smoothing]]
			for key: String in Prefs.GRAPHICS.slice(3):
				values.append(tr("Вкл." if Prefs.get(key) else "Выкл."))
			for i in values.size():
				var col := LIT if selected==i else IVORY
				lettering(VIDEO[i],521,313+i*56,26,col,0)
				lettering("‹     "+values[i]+"     ›",978,313+i*56,27,col)
			choice("НАЗАД",705,selected==7)
		"settings":
			var values := [str(roundi(Prefs.sensitivity*10000)),str(roundi(Prefs.fov))+"°", str(roundi(Prefs.volume*100))+" %",tr("Вкл." if Prefs.fullscreen else "Выкл."),"РУССКИЙ" if Prefs.language=="ru" else "ENGLISH"]
			for i in 5:
				var col := LIT if selected==i else IVORY
				lettering(OPTIONS[i],521,315+i*57,28,col,0)
				lettering("‹     "+values[i]+"     ›",978,315+i*57,30,col)
			choice(OPTIONS[5],600,selected==5,28)
			choice("НАЗАД",657,selected==6)
			lettering("Меняйте значения мышью или стрелками",800,725,21,GOLD)

func goto(key: String) -> void:
	if page in ["settings","video"]: Prefs.save()
	page = key
	note = ""
	selected = 0
	ip.visible = page=="join"
	if ip.visible:
		ip.grab_focus()
		ip.select_all()

func activate(index: int, step:=1) -> void:
	Audio.play("action")
	match page:
		"main":
			match index:
				0: Events.play.emit("solo","")
				1: Events.play.emit("host","")
				2: goto("join")
				3:
					goto("chapters")
					selected = Prefs.start_zone
				4: goto("guide")
				5: goto("settings")
				6: Audio.shutdown()
		"chapters":
			if index<4: Prefs.start_zone = index
			goto("main")
		"join":
			if index==1:
				goto("main")
			elif ip.text.strip_edges().is_valid_ip_address():
				Prefs.address = ip.text.strip_edges()
				Prefs.save()
				goto("wait")
				Events.play.emit("client",Prefs.address)
			else:
				note = "Укажите IP-адрес, например 192.168.1.5"
		"wait": Events.leave.emit("")
		"settings":
			match index:
				0: Prefs.sensitivity = clampf(Prefs.sensitivity+step*.0002,.0005,.008)
				1: Prefs.fov = clampf(Prefs.fov+step*2,60,100)
				2: Prefs.volume = clampf(Prefs.volume+step*.05,0,1)
				3: Prefs.fullscreen = not Prefs.fullscreen
				4: Prefs.switch_language()
				5: goto("video")
				6: goto("main")
			Prefs.apply()
		"video":
			match index:
				0: Prefs.brightness = clampi(Prefs.brightness+step*5,55,135)
				1: Prefs.resolution = clampi(Prefs.resolution+step*5,50,100)
				2: Prefs.smoothing = posmod(Prefs.smoothing+step,3)
				7: goto("settings")
				_:
					var key: String = Prefs.GRAPHICS[index]
					Prefs.set(key,not Prefs.get(key))
			Prefs.apply()
		_: goto("main")

func _input(e: InputEvent) -> void:
	var layout: Array = {"main":[495,46,7],"chapters":[338,70,5],"guide":[722,48,1],"settings":[315,57,7],"video":[313,56,8],"join":[628,68,2],"wait":[628,48,1]}[page]
	var old := selected
	if has_save and page=="main":
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F9) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and CONTINUE.has_point(e.position)):
			Events.play.emit("resume","")
			return
	if page=="main" and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and TOGGLE.has_point(e.position):
		Prefs.switch_language()
		Audio.play("action")
		return
	if e is InputEventMouse:
		var i := roundi((e.position.y+12-layout[0])/layout[1])
		if absf(e.position.x-800)>300 or i<0 or i>=layout[2] or absf(e.position.y+12-layout[0]-i*layout[1])>25:
			return
		selected = i
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			activate(i,1 if e.position.x>978 else -1)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F2: Prefs.switch_language()
			KEY_ESCAPE:
				if page=="wait": Events.leave.emit("")
				elif page=="video": goto("settings")
				else: goto("main")
			KEY_DOWN,KEY_UP:
				ip.release_focus()
				selected = posmod(selected+(1 if e.keycode==KEY_DOWN else -1),layout[2])
			KEY_ENTER,KEY_KP_ENTER:
				if not ip.has_focus(): activate(selected)
			KEY_LEFT,KEY_RIGHT:
				if page in ["settings","video"]: activate(selected,1 if e.keycode==KEY_RIGHT else -1)
	if old!=selected: Audio.play("tick")
