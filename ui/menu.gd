extends Brass

const SKY := preload("res://assets/art/title.png")
const RECORD := preload("res://game/record.gd")
const OPTIONS := ["Язык и субтитры","Графика","Звук","Управление","Кооператив","Назад"]
const TABS := ["language","video","audio","control","net"]
var host := false
const SETTINGS := {
	"match":["Начать смену","Число волн","Сложность","Огонь по своим"],
	"language":["Язык интерфейса","Язык субтитров","Показывать субтитры"],
	"video":["Яркость","Масштаб 3D","Сглаживание","Свечение","Тени","Отражения SSR","Верт. синхронизация","Полный экран"],
	"audio":["Громкость","Музыка","Окружение","Звуковые эффекты"],
	"control":["Чувствительность","Инверсия мыши","Угол обзора","Метка цели","Схема управления"],
	"net":["Мест в отряде","Метки союзников"]}
const TOGGLES := {"Показывать субтитры":"captions","Тени":"shadows","Отражения SSR":"reflect","Свечение":"glow",
	"Верт. синхронизация":"vsync","Полный экран":"fullscreen","Инверсия мыши":"invert","Метка цели":"guide","Метки союзников":"tags"}
const SOUND := {"Громкость":"volume","Музыка":"music","Окружение":"ambience","Звуковые эффекты":"effects"}
const GUIDE := [
	["W A S D   /   Shift","Ходьба   /   бег"],["Пробел   /   Ctrl","Прыжок   /   присесть"],
	["ЛКМ   /   R","Атака   /   перезарядка"],["1 – 5   /   колесо","Смена оружия"],
	["ПКМ   /   Q","Плазмид   /   сменить"],["Z   X   C","Ток   /   огонь   /   телекинез"],
	["F   /   V","Аптечка   /   инъекция ЕВЫ"],["E","Действие   /   поднять товарища"],
	["СКМ","Прицеливание"],["T","Перевязать товарища"],["Tab","Карта и записи"],["G","Готовность к волне"],["B","Поставить метку"],["Esc","Пауза   /   закрыть окно"]]
var selected := 0
var page := "main"
var ip := LineEdit.new()
var note := ""
var elapsed := 0.0
var has_save := FileAccess.file_exists(RECORD.SLOT)
const MAIN := ["Новая игра","Загрузить игру","Создать игру","Подключиться","Авторы","Схема управления","Настройки","Выход"]
var slots := ["Назад"]
var guide_from := "main"

func _ready() -> void:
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
	elapsed += dt
	queue_redraw()

func rows() -> Array:
	match page:
		"main": return MAIN
		"load": return slots
		"credits": return ["Назад"]
		"settings": return OPTIONS
		"join": return ["Войти","Назад"]
		"wait","guide": return ["Назад"]
	return SETTINGS[page]+["Назад"]

func start_y() -> int:
	match page:
		"main": return 552
		"join","wait": return 530
		"guide","credits": return 798
		"load": return 336
	return 249

func value(label: String) -> String:
	if label in TOGGLES: return tr("Вкл." if Prefs.get(TOGGLES[label]) else "Выкл.")
	if label in SOUND: return "%d %%"%roundi(Prefs.get(SOUND[label])*100)
	match label:
		"Число волн": return str(MatchRules.LENGTHS[Prefs.duration]) if Prefs.duration!=3 else tr("Без конца")
		"Сложность": return tr(MatchRules.LEVELS[Prefs.difficulty])
		"Огонь по своим": return tr("Вкл." if Prefs.friendly else "Выкл.")
		"Язык интерфейса": return "English" if Prefs.language=="en" else "Русский"
		"Язык субтитров": return "English" if Prefs.subs=="en" else "Русский"
		"Яркость": return "%d %%"%Prefs.brightness
		"Масштаб 3D": return "%d %%"%Prefs.resolution
		"Сглаживание": return [tr("Выкл."),"MSAA ×2","MSAA ×4"][Prefs.smoothing]
		"Чувствительность": return "%.1f"%(Prefs.sensitivity*1000.)
		"Угол обзора": return "%d°"%int(Prefs.fov)
		"Мест в отряде": return str(Prefs.capacity)
	return ""

func _draw() -> void:
	for j in 57:
		var b := Vector2(fposmod(j*417.26+sin(elapsed*.21+j)*21.,1600.),900.-fposmod(elapsed*(5+j%6)+j*92.62,900.))
		draw_circle(b,.53+j%3*.42,Color(1.,.58,.26,.45) if b.x<370 and b.y>405 else Color(.86,.95,.99,.23))
	if page=="main":
		for i in MAIN.size():
			marquee(MAIN[i],800,552+i*39,36,Color("e7b448") if selected==i else Color("fffada"))
		marquee(tr("Версия %s")%ProjectSettings.get_setting("application/config/version"),1322,775,22,MILK)
		if note!="": lettering(note,800,875,21,LIT)
		return
	else:
		draw_rect(Rect2(0,0,1600,900),Color(0,0,0,.37))
		plaque(Rect2(77,71,714,765),Color("0a1416eb"))
		var title: String = {"match":"Выживание","credits":"Авторы","load":"Загрузить игру","guide":"Схема управления","join":"Подключиться","wait":"Подключение…","settings":"Настройки"}.get(page,OPTIONS[maxi(0,TABS.find(page))])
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
			lettering("G    Подтвердите готовность на посту",146,707,21,IVORY,0)
			lettering("Эвакуация после последней волны" if Prefs.duration!=3 else "Продержитесь как можно дольше",146,747,21,IVORY,0)
		if page=="load":
			if slots.size()==1: lettering("Здесь появятся сохранения ночной смены.",146,257,22,IVORY,0)
			else:
				for i in slots.size()-1:
					var path: String = RECORD.SLOT if slots[i]=="Продолжить" else RECORD.TEAM
					var stamp := Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path),true)
					lettering(stamp.left(16)+" UTC",717,336+57*i,17,GOLD,1)
			lettering("F5    Сохранить игру",146,736,20,GOLD,0)
		if page=="join": lettering("IP-адрес хоста",158,344,23,IVORY,0)
		if page=="guide":
			for j in GUIDE.size():
				lettering(GUIDE[j][0],144,239+j*38,20,GOLD,0)
				lettering(GUIDE[j][1],718,239+j*38,20,IVORY,1)
		if page=="net": lettering("ENet    /    UDP 24558",143,731,21,GOLD,0)
		if page=="video": lettering("SSR доступно в режиме Vulkan",143,772,19,GOLD,0)
		if page=="settings": lettering("RYAN SECURITY     /     NIGHT WATCH",143,756,17,BRONZE,0)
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

func goto(key: String) -> void:
	note = ""
	if key=="guide": guide_from = page
	page = key
	selected = 0
	ip.visible = key=="join"
	if ip.visible:
		ip.grab_focus()
		ip.select_all()

func back() -> void:
	if page=="wait": Events.leave.emit("")
	elif page=="guide": goto(guide_from)
	elif page in TABS: goto("settings")
	else: goto("main")

func activate(index: int, step:=1) -> void:
	Audio.play("action")
	var key: String = rows()[index]
	if key=="Назад":
		back()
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
	elif page=="settings": goto(TABS[index])
	else:
		if key in TOGGLES: Prefs.set(TOGGLES[key],not Prefs.get(TOGGLES[key]))
		elif key in SOUND: Prefs.set(SOUND[key],clampf(Prefs.get(SOUND[key])+step*.05,0.,1.))
		else:
			match key:
				"Язык интерфейса":
					Prefs.language = "en" if Prefs.language=="ru" else "ru"
					TranslationServer.set_locale(Prefs.language)
				"Язык субтитров": Prefs.subs = "en" if Prefs.subs=="ru" else "ru"
				"Яркость": Prefs.brightness = clampi(Prefs.brightness+step*5,55,135)
				"Масштаб 3D": Prefs.resolution = clampi(Prefs.resolution+step*5,50,100)
				"Сглаживание": Prefs.smoothing = posmod(Prefs.smoothing+step,3)
				"Чувствительность": Prefs.sensitivity = clampf(Prefs.sensitivity+step*.0002,.0005,.008)
				"Угол обзора": Prefs.fov = clampf(Prefs.fov+step*2,60,100)
				"Мест в отряде": Prefs.capacity = 2+posmod(Prefs.capacity-2+step,3)
				"Схема управления": goto("guide")
		Prefs.save()
		Audio.menu_mix()

func _input(e: InputEvent) -> void:
	var old := selected
	if e is InputEventMouse:
		var top := start_y()-(33 if page=="main" else 38)
		var step := 39 if page=="main" else 57
		if not Rect2(536 if page=="main" else 85,top,528 if page=="main" else 652,rows().size()*step).has_point(e.position): return
		selected = floori((e.position.y-top)/step)
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			activate(selected,-1 if e.position.x>494 and e.position.x<623 else 1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE: back()
			KEY_F9:
				if page=="main" and has_save: Events.play.emit("resume","")
			KEY_DOWN,KEY_UP:
				if ip.has_focus(): ip.release_focus()
				selected = posmod(selected+(1 if e.keycode==KEY_DOWN else -1),rows().size())
			KEY_ENTER,KEY_KP_ENTER:
				if not ip.has_focus(): activate(selected)
			KEY_LEFT,KEY_RIGHT:
				if (page in TABS or page=="match") and value(rows()[selected])!="": activate(selected,1 if e.keycode==KEY_RIGHT else -1)
	if old!=selected: Audio.play("tick")
