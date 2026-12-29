extends Brass

const ROLES:=["Прачечная отеля","Мастерская больницы","Оркестр клуба «Лира»","Банк «Мьючуэл»"]
const COLOUR:=[Color("70c2b9"),Color("e7b666"),Color("e68664"),Color("95bada")]
var officer:=0
var model: Rig
var stage: SubViewport
var time:=0.
var active:=0

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	stage=SubViewport.new()
	stage.size=Vector2i(584,666)
	stage.transparent_bg=true
	stage.own_world_3d=true
	stage.msaa_3d=Viewport.MSAA_2X
	stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.fov=28.
	camera.look_at_from_position(Vector3(.0,1.58,-2.),Vector3(0,1.445,0))
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("acc8d1")
	env.ambient_light_energy=.55
	camera.environment=env
	for lamp in [[Vector3(-1,2.2,-1.2),Color("ffddae"),1.95],[Vector3(1.2,2.,.65),Color("83e8ed"),2.6]]:
		var light:=DirectionalLight3D.new()
		stage.add_child(light)
		light.light_color=lamp[1]
		light.light_energy=lamp[2]
		light.look_at_from_position(lamp[0],Vector3(0,1.4,0))
	var photo:=TextureRect.new()
	photo.texture=stage.get_texture()
	photo.mouse_filter=MOUSE_FILTER_IGNORE
	photo.position=Vector2(855,156)
	photo.size=Vector2(584,666)
	add_child(photo)

func preview(index: int) -> void:
	active=index
	if index<4 and (not model or officer!=index):
		officer=index
		if stage:
			if model:
				stage.remove_child(model)
				model.queue_free()
			model=Rig.new()
			stage.add_child(model)
			model.build(index,false)
			model.pose(.3,0,false,false,-1)
			model.rotation.y=.28
	queue_redraw()

func _process(dt: float) -> void:
	if not model: return
	time+=dt
	model.rotation.y=.21+sin(time*.61)*.27
	model.pose(dt,0.,false,false,-1)

func _draw() -> void:
	draw_rect(Rect2(0,0,1600,900),Color("02080ab0"))
	plaque(Rect2(121,79,655,743),Color("091819f7"))
	lettering("RYAN SECURITY     /     KING STREET",449,134,19,GOLD)
	flourish(449,162,165)
	lettering(tr("Выбор персонажа").to_upper(),449,220,43,MILK,.5,true)
	for j in 4:
		var y:=279+80*j
		if active==j:
			draw_rect(Rect2(157,y-31,583,67),Color("83511a63"))
			diamond(Vector2(160,y+1),8,LIT)
		lettering("0%d"%(j+1),208,y+9,26,COLOUR[j])
		lettering(ScriptBook.NAMES[10+j],257,y+8,29,LIT if j==active else IVORY,0)
		if Prefs.officer==j: lettering("Выбран",704,y+6,19,GOLD,1)
		draw_line(Vector2(178,y+40),Vector2(719,y+40),Color("93613c85"))
	var line:=""
	var y:=599
	for word in tr(ScriptBook.BIO[officer]).split(" "):
		if FONT.get_string_size(line+" "+word,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>536.:
			lettering(line,181,y,22,IVORY,0)
			y+=28
			line=""
		line+=(" " if line!="" else "")+word
	lettering(line,181,y,22,IVORY,0)
	choice(tr("Назад").to_upper(),727,active==4,30,449.)
	lettering("Enter    Выбрать     •     Esc    Назад",449,785,19,GOLD)
	plaque(Rect2(843,79,608,743),Color("0a1f21f6"))
	lettering(tr(ROLES[officer]).to_upper(),1147,137,28,LIT,.5,true)
	flourish(1147,161,142)
	for i in 37:
		var v:=Vector2.UP.rotated((i-18)*PI/36.)
		draw_line(Vector2(1147,540)+v*98.,Vector2(1147,540)+v*272.,Color("b78d5838"),1.8,true)
	for radius in [233.,240.,267.]:
		draw_arc(Vector2(1147,540),radius,0.,TAU,104,Color("c1905040"),1.6,true)
	lettering("Занятого бойца заменит свободный. При возвращении вы сохраните роль.",800,873,20,GOLD)
