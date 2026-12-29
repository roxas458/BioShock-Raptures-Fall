extends "res://ui/options.gd"

const SKY := preload("res://assets/art/title.png")
const RECORD := preload("res://game/record.gd")
var host:=false
var roster: Control
const MATCH:=["Начать смену","Число волн","Сложность","Огонь по своим","Выбор персонажа","Назад"]
var ip := LineEdit.new()
var elapsed := 0.0
var has_save := FileAccess.file_exists(RECORD.SLOT)
const MAIN := ["Новая игра","Загрузить игру","Создать игру","Подключиться","Выбор персонажа","Авторы","Схема управления","Настройки","Выход"]
var slots := ["Назад"]

func _ready() -> void:
	page="main"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.ambience("waves")
	if FileAccess.file_exists(RECORD.TEAM): slots.push_front("Продолжить с отрядом")
	if has_save: slots.push_front("Продолжить")
	var shore := TextureRect.new()
	shore.texture = SKY
	shore.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shore.size = size
	shore.show_behind_parent = true
	shore.mouse_filter = MOUSE_FILTER_IGNORE
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://ui/shore.gdshader")
	shore.material = grade
	add_child(shore)
	add_child(ip)
	ip.visible = false
	ip.position = Vector2(158,385)
	ip.size = Vector2(469,58)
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
	super._process(dt)
	elapsed += dt
	queue_redraw()

func rows() -> Array:
	match page:
		"main": return MAIN
		"load": return slots
		"credits": return ["Назад"]
		"match": return MATCH
		"roster": return ScriptBook.NAMES.slice(10,14)+["Назад"]
		"join": return ["Войти","Назад"]
		"wait": return ["Назад"]
	return super.rows()

func start_y() -> int:
	match page:
		"main": return 541
		"join","wait": return 530
		"guide","credits": return 798
		"load": return 336
	return 249

func value(label: String) -> String:
	match label:
		"Выбор персонажа": return tr(ScriptBook.NAMES[10+Prefs.officer])
		"Число волн": return str(MatchRules.LENGTHS[Prefs.duration]) if Prefs.duration!=3 else tr("Без конца")
		"Сложность": return tr(MatchRules.LEVELS[Prefs.difficulty])
		"Огонь по своим": return tr("Вкл." if Prefs.friendly else "Выкл.")
	return super.value(label)

func _draw() -> void:
	for j in 57:
		var b := Vector2(fposmod(j*417.26+sin(elapsed*.21+j)*21.,1600.),900.-fposmod(elapsed*(5+j%6)+j*92.62,900.))
		draw_circle(b,.53+j%3*.42,Color(1.,.58,.26,.45) if b.x<370 and b.y>405 else Color(.86,.95,.99,.23))
	if page=="roster": return
	if page in TABS or page in ["settings","guide","bindings"]:
		super._draw()
		return
	if page=="main":
		for i in MAIN.size():
			marquee(MAIN[i],800,541+i*37,35,Color("e7b448") if selected==i else Color("fffada"))
		marquee(tr("Версия %s")%ProjectSettings.get_setting("application/config/version"),1322,775,22,MILK)
		if note!="": lettering(note,800,875,21,LIT)
		return
	else:
		draw_rect(Rect2(0,0,1600,900),Color(0,0,0,.37))
		plaque(Rect2(77,71,714,765),Color("0a1416eb"))
		var title: String = {"match":"Выживание","credits":"Авторы","load":"Загрузить игру","join":"Подключиться","wait":"Подключение…"}[page]
		lettering(tr(title).to_upper(),142,165,42,GOLD,0,true)
		draw_line(Vector2(142,194),Vector2(716,194),BRONZE,1.)
		if page=="credits":
			marquee("Rapture’s Fall",431,303,56,LIT)
			lettering("ОБОРОНА КИНГ-СТРИТ",431,364,27,MILK,.5,true)
			lettering("roxas458    /    Godot Engine 4.7.2",431,467,27,GOLD)
			lettering("MakeHuman    •    Poly Haven",431,530,23)
			lettering("Jost    •    Poiret One",431,573,23)
			lettering("THIRD_PARTY.md    /    Godot-Licenses.txt",431,677,20,GOLD)
		if page=="match":
			lettering("RYAN SECURITY    /    KING STREET    /    1959",146,602,18,GOLD,0)
			lettering("Отряд по сети" if host else "Одиночная смена",146,653,23,IVORY,0)
			lettering(Prefs.key("ready")+"    "+tr("Подтвердите готовность на посту"),146,707,21,IVORY,0)
			lettering("Эвакуация после последней волны" if Prefs.duration!=3 else "Продержитесь как можно дольше",146,747,21,IVORY,0)
		if page=="load":
			if slots.size()==1: lettering("Здесь появятся сохранения ночной смены.",146,257,22,IVORY,0)
			else:
				for i in slots.size()-1:
					var path: String = RECORD.SLOT if slots[i]=="Продолжить" else RECORD.TEAM
					var stamp := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path),true)
					lettering(stamp.left(16)+" UTC",717,336+57*i,17,GOLD,1)
			lettering(Prefs.key("save")+"    "+tr("Сохранить игру"),146,736,20,GOLD,0)
		if page=="join": lettering("IP-адрес хоста",158,344,23,IVORY,0)
	var choices := rows()
	for i in choices.size():
		var y := start_y()+i*57
		var active := selected==i
		var x := 156
		if active:
			diamond(Vector2(x-30,y-10),8,LIT)
			draw_line(Vector2(x-58,y-10),Vector2(x-39,y-10),GOLD,1.6,true)
		lettering(choices[i],x,y,25,LIT if active else IVORY,0,false)
		var caption := value(choices[i])
		if not caption.is_empty(): lettering("‹   "+caption+"   ›" if active else caption,713,y,23,GOLD if active else IVORY,1)
	if note!="": lettering(note,101,879,20,IVORY,0)

var from_page:="main"

func goto(key: String) -> void:
	if key=="roster": from_page=page
	if roster:
		remove_child(roster)
		roster.queue_free()
		roster=null
	super.goto(key)
	if key=="roster":
		roster=preload("res://ui/roster.gd").new()
		add_child(roster)
		selected=Prefs.officer
		roster.preview(selected)
	ip.visible=key=="join"
	if ip.visible:
		ip.grab_focus()
		ip.select_all()

func back() -> void:
	if page=="wait": Events.leave.emit("")
	elif page=="roster":
		goto(from_page)
		selected=4
	else: super.back()

func activate(index: int, step:=1) -> void:
	if page in TABS or page in ["settings","bindings","guide"]:
		super.activate(index,step)
		return
	Audio.play("action")
	var key: String = rows()[index]
	if key=="Назад":
		back()
		return
	if page=="roster":
		Prefs.officer=index
		Prefs.save()
		back()
		note=tr("Боец смены   •   %s")%tr(ScriptBook.NAMES[10+index])
		return
	if key=="Выбор персонажа":
		goto("roster")
		return
	if page in ["main","load"]:
		match key:
			"Авторы": goto("credits")
			"Загрузить игру": goto("load")
			"Схема управления": goto("guide")
			"Новая игра":
				host=false
				goto("match")
			"Продолжить": Events.play.emit("resume","")
			"Продолжить с отрядом": Events.play.emit("resume_host","")
			"Создать игру":
				host=true
				goto("match")
			"Подключиться": goto("join")
			"Настройки": goto("settings")
			"Выход": Audio.shutdown()
	elif page=="match":
		match index:
			0: Events.play.emit("host" if host else "solo","")
			1: Prefs.duration=posmod(Prefs.duration+step,4)
			2: Prefs.difficulty=posmod(Prefs.difficulty+step,3)
			3: Prefs.friendly=not Prefs.friendly
	elif page=="join":
		if ip.text.strip_edges().is_valid_ip_address():
			Prefs.address = ip.text.strip_edges()
			Prefs.save()
			goto("wait")
			Events.play.emit("client",Prefs.address)
		else: note = "Укажите IP-адрес, например 192.168.1.5"


func _input(e: InputEvent) -> void:
	if page in TABS or page in ["settings","guide","bindings"]:
		options_input(e)
		return
	if page=="main" and has_save and e is InputEventKey and e.is_pressed() and Prefs.bindings.action_for(e)=="load_game":
		Events.play.emit("resume","")
		return
	var old := selected
	if page=="roster" and e is InputEventMouse:
		selected=old
		if Rect2(157,243,583,320).has_point(e.position): selected=floori((e.position.y-243.)/80.)
		elif Rect2(251,685,396,62).has_point(e.position): selected=4
		else: return
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: activate(selected)
	elif e is InputEventMouse:
		var top := start_y()-(33 if page=="main" else 38)
		var step := 37 if page=="main" else 57
		if not Rect2(536 if page=="main" else 85,top,528 if page=="main" else 652,rows().size()*step).has_point(e.position): return
		selected = floori((e.position.y-top)/step)
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			activate(selected,-1 if e.position.x>494 and e.position.x<623 else 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: back()
			KEY_DOWN,KEY_UP:
				if ip.has_focus(): ip.release_focus()
				selected = posmod(selected+(1 if e.keycode==KEY_DOWN else -1),rows().size())
			KEY_ENTER,KEY_KP_ENTER:
				if not ip.has_focus(): activate(selected)
			KEY_LEFT,KEY_RIGHT:
				if page=="match" and value(rows()[selected])!="": activate(selected,1 if e.keycode==KEY_RIGHT else -1)
	if roster and old!=selected: roster.preview(selected)
	if old!=selected: Audio.play("tick")
