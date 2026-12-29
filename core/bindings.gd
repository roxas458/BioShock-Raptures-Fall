extends RefCounted

# Physical keys are positive, mouse buttons negative. Keep actions unique:
# a conflicting assignment trades places rather than silently losing a bind.
const DEFAULTS:={
	"north":KEY_W,"south":KEY_S,"west":KEY_A,"east":KEY_D,
	"run":KEY_CTRL,"jump":KEY_SPACE,"duck":KEY_C,
	"fire":-MOUSE_BUTTON_LEFT,"switch_mode":-MOUSE_BUTTON_RIGHT,"aim":KEY_Z,"reload":KEY_R,
	"next_ammo":KEY_Q,"alt_ammo":-MOUSE_BUTTON_MIDDLE,"prev_ammo":KEY_B,
	"next_weapon":-MOUSE_BUTTON_WHEEL_UP,"prev_weapon":-MOUSE_BUTTON_WHEEL_DOWN,"picker":KEY_SHIFT,
	"weapon1":KEY_1,"weapon2":KEY_2,"weapon3":KEY_3,"weapon4":KEY_4,"weapon5":KEY_5,
	"power1":KEY_F1,"power2":KEY_F2,"power3":KEY_F3,"power4":KEY_F4,"power5":KEY_F5,
	"use":KEY_E,"med":KEY_F,"hack":KEY_V,"journal":KEY_M,"alt_map":KEY_QUOTELEFT,
	"hints":KEY_H,"listen":KEY_T,"save":KEY_F8,"load_game":KEY_F9,
	"inspect":KEY_F7,"report":KEY_F10,"ready":KEY_G,"signal":KEY_Y,"treat":KEY_X,"give_med":KEY_K,"give_eve":KEY_L,"give_ammo":KEY_J
}
const GROUPS:=["Передвижение","Бой","Оружие и плазмиды","Действия","Отряд"]
const NAMES:=[
	"Вперёд","Назад","Влево","Вправо","Бег","Прыжок","Присесть",
	"Выстрел / плазмид","Сменить режим","Прицеливание","Перезарядка / ЕВА",
	"Следующие патроны","Смена патронов (доп.)","Предыдущие патроны",
	"Следующий слот","Предыдущий слот","Выбор снаряжения",
	"Разводной ключ","Револьвер","Пистолет-пулемёт","Дробовик","Винтовка",
	"Электрошок","Испепеление","Телекинез","Зимняя стужа","Рой насекомых",
	"Действие","Аптечка","Взломать","Карта и записи","Карта (доп.)","Подсказки","Последняя запись","Сохранить игру","Загрузить игру",
	"Осмотреть бойца","Отчёт о кадрах","Готовность к волне","Поставить метку","Перевязать товарища","Передать аптечку","Передать ЕВУ","Передать патроны"
]
const OFFSETS:=[0,7,17,27,36,44]
const HOLD:=["north","south","west","east","run","aim","fire","picker","inspect"]
const MOUSE:=["","ЛКМ","ПКМ","СКМ","Колесо вверх","Колесо вниз","Колесо влево","Колесо вправо","Мышь 4","Мышь 5"]
var codes:=DEFAULTS.duplicate()

func label(action: String) -> String:
	var code: int=codes[action]
	if code<0: return TranslationServer.translate(MOUSE[-code])
	return OS.get_keycode_string(code)

static func code_for(e: InputEvent) -> int:
	if e is InputEventKey: return e.physical_keycode if e.physical_keycode else e.keycode
	if e is InputEventMouseButton: return -e.button_index
	return 0

func action_for(e: InputEvent) -> String:
	var name: Variant=codes.find_key(code_for(e))
	return name if name!=null else ""

static func valid(action: String,code: int) -> bool:
	if code>=0: return code not in [0,KEY_ESCAPE,KEY_UNKNOWN] and not OS.get_keycode_string(code).is_empty()
	return -code<MOUSE.size() and not (action in HOLD and -code in [4,5,6,7])

func bind(action: String,code: int) -> bool:
	if not codes.has(action) or not valid(action,code): return false
	var other: Variant=codes.find_key(code)
	if other!=null:
		if not valid(other,codes[action]): return false
		codes[other]=codes[action]
	codes[action]=code
	install()
	return true

func restore(data: ConfigFile) -> void:
	var seen:={}
	var loaded:={}
	for a: String in DEFAULTS:
		var code:=int(data.get_value("bindings",a,DEFAULTS[a]))
		if seen.has(code) or not valid(a,code):
			reset()
			return
		seen[code]=true
		loaded[a]=code
	codes=loaded
	install()

func reset() -> void:
	codes=DEFAULTS.duplicate()
	install()

func install() -> void:
	for a: String in codes:
		if not InputMap.has_action(a): InputMap.add_action(a)
		else:
			if Input.is_action_pressed(a): Input.action_release(a)
			InputMap.action_erase_events(a)
		var code: int=codes[a]
		if code<0:
			var mouse:=InputEventMouseButton.new()
			mouse.button_index=-code as MouseButton
			InputMap.action_add_event(a,mouse)
		else:
			var key:=InputEventKey.new()
			key.physical_keycode=code as Key
			InputMap.action_add_event(a,key)
