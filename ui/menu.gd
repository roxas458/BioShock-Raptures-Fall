extends Brass

const SKY := preload("res://assets/art/title.png")
const ITEMS := ["ОДИНОЧНАЯ ИГРА","СОЗДАТЬ ИГРУ","ПОДКЛЮЧИТЬСЯ","УПРАВЛЕНИЕ","НАСТРОЙКИ","ВЫХОД"]
const OPTIONS := ["Чувствительность","Угол обзора","Громкость","Полный экран","НАЗАД"]
const GUIDE := [
	["W A S D   /   Shift","Ходьба   /   бег"],["Пробел   /   Ctrl","Прыжок   /   присесть"],
	["ЛКМ   /   R","Атака   /   перезарядка"],["1 – 5   /   колесо","Смена оружия"],
	["ПКМ   /   Q","Плазмид   /   сменить"],["Z   X   C","Ток   /   огонь   /   телекинез"],
	["F   /   V","Аптечка   /   инъекция ЕВЫ"],["E","Действие   /   поднять товарища"],
	["Esc","Пауза   /   закрыть окно"]]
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
			choice(ITEMS[i],517+i*52,i==selected,36)
		flourish(800,816,97)
		lettering("0.1.0   /   ALPHA",1534,850,18,IVORY,1)
		if note: lettering(note,800,863,24)
		return
	draw_rect(Rect2(0,0,1600,900),Color(0,.01,.03,.56))
	plaque(Rect2(434,135,732,640))
	lettering({"join":"ПОДКЛЮЧЕНИЕ","settings":"НАСТРОЙКИ","guide":"УПРАВЛЕНИЕ","wait":"ПОИСК СЕАНСА"}[page],800,226,43,LIT,.5,true)
	flourish(800,260,226)
	match page:
		"guide":
			for i in GUIDE.size():
				lettering(GUIDE[i][0],765,318+40*i,24,GOLD,1)
				lettering(GUIDE[i][1],815,318+40*i,24,IVORY,0)
			choice("НАЗАД",722,true)
		"join","wait":
			lettering("IP-адрес хоста     /     UDP %d" % Events.PORT,800,378,26)
			lettering(note,800,537,22,GOLD)
			if page=="join":
				choice("ВОЙТИ",628,selected==0)
				choice("НАЗАД",696,selected==1)
			else:
				lettering(Prefs.address,800,460,30)
				choice("ОТМЕНА",628,true)
		"settings":
			var values := [str(roundi(Prefs.sensitivity*10000)),str(roundi(Prefs.fov))+"°", str(roundi(Prefs.volume*100))+" %","Вкл." if Prefs.fullscreen else "Выкл."]
			for i in 4:
				var col := LIT if selected==i else IVORY
				lettering(OPTIONS[i],521,350+i*74,28,col,0)
				lettering("‹     "+values[i]+"     ›",978,350+i*74,30,col)
			choice("НАЗАД",646,selected==4)
			lettering("Меняйте значения мышью или стрелками",800,725,21,GOLD)

func goto(key: String) -> void:
	if page=="settings": Prefs.save()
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
				3: goto("guide")
				4: goto("settings")
				5: Audio.shutdown()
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
				4: goto("main")
			Prefs.apply()
		_: goto("main")

func _input(e: InputEvent) -> void:
	var layout: Array = {"main":[517,52,6],"guide":[722,48,1],"settings":[350,74,5],"join":[628,68,2],"wait":[628,48,1]}[page]
	var old := selected
	if e is InputEventMouse:
		var i := roundi((e.position.y+12-layout[0])/layout[1])
		if absf(e.position.x-800)>300 or i<0 or i>=layout[2] or absf(e.position.y+12-layout[0]-i*layout[1])>25:
			return
		selected = i
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			activate(i,1 if e.position.x>978 else -1)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if page=="wait": Events.leave.emit("")
				else: goto("main")
			KEY_DOWN,KEY_UP:
				ip.release_focus()
				selected = posmod(selected+(1 if e.keycode==KEY_DOWN else -1),layout[2])
			KEY_ENTER,KEY_KP_ENTER:
				if not ip.has_focus(): activate(selected)
			KEY_LEFT,KEY_RIGHT:
				if page=="settings": activate(selected,1 if e.keycode==KEY_RIGHT else -1)
	if old!=selected: Audio.play("tick")
