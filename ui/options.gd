extends Brass
## One controller for the shore and Esc. Only the owning screen dispatches input.
const OPTIONS := ["Язык и субтитры","Графика","Звук","Управление","Кооператив","Назад"]
const TABS := ["language","video","audio","control","net"]
const SETTINGS := {
	"language":["Язык интерфейса","Язык субтитров","Показывать субтитры"],
	"video":Prefs.VIDEO,
	"audio":["Громкость","Музыка","Окружение","Звуковые эффекты"],
	"control":["Чувствительность","Инверсия мыши","Прицеливание","Угол обзора","Метка цели","Чувствительность прицела","Качание камеры","Вид прицела","Назначение клавиш"],
	"net":["Мест в отряде","Метки союзников"]}
const TOGGLES := {"Показывать субтитры":"captions","Инверсия мыши":"invert","Метка цели":"guide","Метки союзников":"tags"}
const SOUND := {"Громкость":"volume","Музыка":"music","Окружение":"ambience","Звуковые эффекты":"effects"}
const KEYS:=preload("res://core/bindings.gd")
const TOP:=196
const STEP:=55
var game: Node
var page:="settings"
var selected:=0
var note:=""
var group:=0
var capturing:=""
var confirm_reset:=false
const KEEP:=Rect2(490,492,300,63)
const REVERT:=Rect2(810,492,300,63)

func previewing() -> bool:
	return page=="video" and not Prefs.display.previous.is_empty()

func _process(_delta: float) -> void:
	if previewing():
		if not is_visible_in_tree() or Time.get_ticks_msec()>=Prefs.display.deadline:
			Prefs.confirm_display(false)
		queue_redraw()

func _exit_tree() -> void:
	if previewing(): Prefs.confirm_display(false)

func row_height(count: int) -> int:
	return mini(STEP,500/count)

func preview_input(e: InputEvent) -> void:
	var step:=0
	if e is InputEventKey:
		match e.keycode:
			KEY_ENTER,KEY_KP_ENTER: Prefs.confirm_display(true)
			KEY_ESCAPE: Prefs.confirm_display(false)
			KEY_LEFT,KEY_RIGHT: step=1 if e.keycode==KEY_RIGHT else -1
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if KEEP.has_point(e.position): Prefs.confirm_display(true)
			elif REVERT.has_point(e.position): Prefs.confirm_display(false)
			elif Rect2(495,360,122,85).has_point(e.position): step=-1
			elif Rect2(983,360,122,85).has_point(e.position): step=1
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			step=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
	if step: Prefs.adjust_video(selected,step)
	queue_redraw()

func draw_preview() -> void:
	draw_rect(Rect2(0,0,1600,900),Color("010509c0"))
	plaque(Rect2(440,275,720,328),Color("071113fe"))
	lettering("Сохранить режим экрана?",800,344,34,LIT,.5,true)
	lettering("‹",550,414,41,GOLD)
	lettering("›",1050,414,41,GOLD)
	lettering(Prefs.display.label()+"    •    "+tr(Prefs.display.MODES[Prefs.display.mode]),800,410,24,IVORY)
	var left:=maxi(0,ceili((Prefs.display.deadline-Time.get_ticks_msec())/1000.))
	lettering(tr("Возврат через %d с")%left,800,456,21,GOLD)
	for rect: Rect2 in [KEEP,REVERT]:
		if rect.has_point(get_local_mouse_position()): draw_rect(rect,Color("67421d"))
		draw_rect(rect,BRONZE,false,1.3)
		lettering("Enter    Сохранить" if rect==KEEP else "Esc    Вернуть",rect.get_center().x,532,23,LIT)

func goto(key: String) -> void:
	page=key
	selected=0
	note=""
	confirm_reset=false
	capturing=""
	if page in ["guide","bindings"]: group=0
	queue_redraw()

func rows() -> Array:
	if page=="settings": return OPTIONS
	if page in ["guide","bindings"]:
		return ["Раздел"]+KEYS.NAMES.slice(KEYS.OFFSETS[group],KEYS.OFFSETS[group+1])+["Сбросить все назначения","Назад"]
	return SETTINGS[page]+["Назад"]

func back() -> void:
	if page in TABS:
		var old:=TABS.find(page)
		goto("settings")
		selected=old
	elif page=="bindings":
		goto("control")
		selected=SETTINGS.control.size()-1
	elif game:
		hide()
		game.menu_index=1
		game.hud.queue_redraw()
	else: goto("main")

func binding_at(i: int) -> String:
	return KEYS.DEFAULTS.keys()[KEYS.OFFSETS[group]+i-1]

func value(label: String) -> String:
	if label in Prefs.VIDEO: return Prefs.video_value(Prefs.VIDEO.find(label))
	if label in TOGGLES: return tr("Вкл." if Prefs.get(TOGGLES[label]) else "Выкл.")
	if label in SOUND: return "%d %%"%roundi(Prefs.get(SOUND[label])*100)
	match label:
		"Язык интерфейса": return "English" if Prefs.language=="en" else "Русский"
		"Язык субтитров": return "English" if Prefs.subs=="en" else "Русский"
		"Чувствительность": return "%.1f"%(Prefs.sensitivity*1000.)
		"Прицеливание": return tr("Переключение" if Prefs.toggle_aim else "Удержание")
		"Чувствительность прицела": return "%d %%"%Prefs.aim_speed
		"Качание камеры": return "%d %%"%Prefs.bob
		"Вид прицела": return tr(["Кольцо","Точка","Перекрестие"][Prefs.sight])
		"Угол обзора": return "%d°"%int(Prefs.fov)
		"Мест в отряде": return str(Prefs.capacity)
	return ""

func activate(index: int, step:=1) -> void:
	var items:=rows()
	note=""
	Audio.play("action")
	if index==items.size()-1:
		back()
		return
	if page=="settings":
		goto(TABS[index])
		return
	if page in ["bindings","guide"]:
		if index==0: group=posmod(group+step,KEYS.GROUPS.size())
		elif index==items.size()-2:
			if not confirm_reset:
				confirm_reset=true
				note=tr("Нажмите ещё раз для сброса")
				return
			Prefs.bindings.reset()
			Prefs.save()
			confirm_reset=false
		else: capturing=binding_at(index)
		return
	var label: String=items[index]
	if page=="video":
		Prefs.adjust_video(index,step)
	elif label in TOGGLES: Prefs.set(TOGGLES[label],not Prefs.get(TOGGLES[label]))
	elif label in SOUND: Prefs.set(SOUND[label],clampf(Prefs.get(SOUND[label])+step*.05,0.,1.))
	else:
		match label:
			"Язык интерфейса":
				Prefs.language="en" if Prefs.language=="ru" else "ru"
				TranslationServer.set_locale(Prefs.language)
			"Язык субтитров": Prefs.subs="en" if Prefs.subs=="ru" else "ru"
			"Чувствительность": Prefs.sensitivity=clampf(Prefs.sensitivity+step*.0002,.0005,.008)
			"Чувствительность прицела": Prefs.aim_speed=clampi(Prefs.aim_speed+step*5,10,150)
			"Качание камеры": Prefs.bob=clampi(Prefs.bob+step*10,0,100)
			"Вид прицела": Prefs.sight=posmod(Prefs.sight+step,3)
			"Угол обзора": Prefs.fov=clampf(Prefs.fov+step*2,60,100)
			"Мест в отряде":
				var minimum:=maxi(2,game.players.size()) if game and game.mode=="host" else 2
				Prefs.capacity=minimum+posmod(Prefs.capacity-minimum+step,5-minimum)
			"Прицеливание": Prefs.toggle_aim=not Prefs.toggle_aim
			"Назначение клавиш":
				goto("bindings")
				return
	if page!="video": Prefs.save()
	if game: game.apply_preferences(page)
	elif page=="audio": Audio.menu_mix()

func options_input(e: InputEvent) -> void:
	if not (e is InputEventMouse or e is InputEventKey): return
	if e is InputEventKey and (e.echo or not e.pressed): return
	if e is InputEventMouseButton and not e.pressed: return
	if previewing():
		preview_input(e)
		return
	if capturing!="":
		if e is InputEventMouseMotion: return
		if e is InputEventKey and e.keycode==KEY_ESCAPE:
			capturing=""
			note=""
		else:
			var code:=KEYS.code_for(e)
			var other: Variant=Prefs.bindings.codes.find_key(code)
			if Prefs.bindings.bind(capturing,code):
				Prefs.save()
				note=tr("Клавиши поменялись местами") if other!=null and other!=capturing else ""
				capturing=""
				Audio.play("action")
			else: note=tr("Эта кнопка не подходит")
		queue_redraw()
		return
	var old:=selected
	var items:=rows()
	var step:=0
	if e is InputEventMouse:
		var pos: Vector2=e.position
		var height:=row_height(items.size())
		if Rect2(105,TOP,625,items.size()*height).has_point(pos):
			selected=floori((pos.y-TOP)/height)
		else: return
		if e is InputEventMouseButton:
			if e.button_index==MOUSE_BUTTON_LEFT: step=-1 if pos.x>451 and pos.x<540 else 1
			elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				var direction:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
				if page in ["guide","bindings"]:
					selected=0
					step=direction
				elif value(items[selected])!="": step=-direction
	elif e is InputEventKey:
		match e.keycode:
			KEY_ESCAPE: back()
			KEY_DOWN,KEY_UP: selected=posmod(selected+(1 if e.keycode==KEY_DOWN else -1),items.size())
			KEY_ENTER,KEY_KP_ENTER: step=1
			KEY_LEFT,KEY_RIGHT:
				if page in ["guide","bindings"]: selected=0
				if (page in ["guide","bindings"] or value(items[selected])!=""): step=1 if e.keycode==KEY_RIGHT else -1
	if old!=selected:
		confirm_reset=false
		note=""
		Audio.play("tick")
	if step: activate(selected,step)
	queue_redraw()

func _draw() -> void:
	if not game: draw_rect(Rect2(0,0,1600,900),Color(0,0,0,.37))
	var binding:=page in ["guide","bindings"]
	var items:=rows()
	var title: String="Назначение клавиш" if binding else ("Настройки" if page=="settings" else OPTIONS[TABS.find(page)])
	plaque(Rect2(77,71,692,765),Color("0a1416f5"))
	lettering(tr(title).to_upper(),423,150,40,LIT,.5,true)
	flourish(423,177,142)
	var height:=row_height(items.size())
	for i in items.size():
		var y:=TOP+height*i+height/2+8
		var active:=selected==i
		var label: String=items[i]
		var text: String=""
		var arrow:=false
		if binding:
			if i==0:
				text=tr(KEYS.GROUPS[group])
				arrow=true
			elif i<items.size()-2:
				text="…" if active and capturing!="" else Prefs.key(binding_at(i))
		else:
			text=value(label)
			arrow=text!=""
		if active:
			draw_rect(Rect2(106,y-height/2-7,626,height-3),Color("8b59214a"))
			diamond(Vector2(111,y-8),5.)
		lettering(label,137,y,21 if height<42 else 24,LIT if active else IVORY,0)
		if arrow:
			lettering("‹",485,y,27,GOLD)
			lettering("›",711,y,27,GOLD)
		if text!="": lettering(text,598 if arrow else 690,y,21,GOLD if active else IVORY,.5 if arrow else 1.)
	var hint:=tr("←  →    Изменить      Esc    Назад")
	if page=="settings": hint="RYAN SECURITY    /    NIGHT WATCH"
	elif binding:
		hint=tr("Нажмите клавишу или кнопку мыши   •   Esc отменить") if capturing!="" else tr("←  →    Раздел       Enter    Назначить       Esc    Назад")
	elif page=="net":
		hint=tr("Лимит следующего сеанса хоста") if game and game.mode!="host" else "ENet    /    UDP 24558"
	if page=="video" and RenderingServer.get_current_rendering_method()!="forward_plus":
		lettering("SSR, SSAO и FXAA доступны в режиме Vulkan",423,717,18,GOLD)
	if not note.is_empty(): lettering(note,423,727,18,LIT)
	lettering(hint,423,762,20,GOLD)
	if previewing(): draw_preview()
	if game and game.mode!="solo": lettering("В сетевой игре время продолжает идти",423,798,18,IVORY)
