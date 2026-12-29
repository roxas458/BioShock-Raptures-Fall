extends Brass

const COVER := preload("res://assets/art/transit.png")
const PLATES := ["foyer","bay","lyre","market","hospital","lab","hospital","tunnel","tunnel","ocean","factory","vault","flood","radio","post","rex","baths","bell","precinct","press","finch"]
const METAL := preload("res://assets/art/metal.png")
var place := 0
var state := "load"
var plate: Texture2D
var time := 0.

static func open(parent: Node, district: int, kind: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "Transit"
	layer.layer = 15
	layer.process_mode = PROCESS_MODE_ALWAYS
	var panel = load("res://ui/transit.gd").new()
	panel.place = clampi(district,0,PLATES.size()-1)
	panel.state = kind
	parent.add_child(layer)
	layer.add_child(panel)
	return layer

func _ready() -> void:
	plate = load("res://assets/places/%s.png"%PLATES[place])
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.texture = plate
	picture.position = Vector2(456,256)
	picture.size = Vector2(688,381)
	var film := ShaderMaterial.new()
	film.shader = preload("res://ui/print.gdshader")
	film.set_shader_parameter("grain",METAL)
	picture.material = film
	add_child(picture)

func _process(dt: float) -> void:
	time += dt
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(COVER,Rect2(0,0,1600,900),false)
	var status := "Сохранение" if state=="save" else ("Подключение" if state=="client" else "Загрузка")
	marquee(tr(status)+".".repeat(1+floori(time*4)%3),800,125,23,GOLD)
	marquee("ОБОРОНА КИНГ-СТРИТ" if state=="client" else FloorPlan.PLACES[place],800,196,57,Color("f7c36e"))
	var lines: Array
	match state:
		"save": lines = ["Идёт запись смены на диск.","Пожалуйста, не закрывайте игру."]
		"client": lines = ["Ожидание данных от хоста.","Ваша смена уже в пути."]
		_: lines = ["Чтобы свериться с картой и записями,",Prefs.hint("нажмите {journal}.")]
	for j in 2: lettering(lines[j],800,717+j*31,26,Color("f4c778"))
