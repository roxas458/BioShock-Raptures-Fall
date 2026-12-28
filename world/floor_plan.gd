class_name FloorPlan
extends RefCounted

const START := Vector3(0,4.08,37)
# The same X/Z rectangles feed the map in the field journal and the physical floors.
const FOOTPRINT := [
	Rect2(-23,4,46,40),Rect2(-54,4,31,40),Rect2(23,4,31,40),Rect2(-54,-24,108,28),
	Rect2(-54,-60,42,36),Rect2(12,-60,42,36),Rect2(-12,-54,24,10),
	Rect2(-30,-103,12,43),Rect2(18,-103,12,43),Rect2(-18,-86,36,10),
	Rect2(-54,-139,58,36),Rect2(4,-139,50,36),Rect2(-54,-172,58,33),Rect2(4,-172,50,33),
	Rect2(-82,-24,28,68),Rect2(54,-24,28,68),Rect2(-54,-103,24,43),Rect2(30,-103,24,43),
	Rect2(-90,-139,36,36),Rect2(-90,-172,36,33),Rect2(-82,44,52,24)]
const PLACES := ["Отель «Орфей»","Дом «Мейсон»","Клуб «Лира»","Кинг-стрит","Святая Елена","Лаборатория",
	"Дезинфекция","Западная линия","Восточная линия","Пересадка","Насосная","Банк «Мьючуэл»","Старый порт","Радиостанция",
	"Почтовое отделение","Кинотеатр «Рекс»","Купальни «Брайтон»","Станция «Белл»","Четвёртый участок","Вечерний курьер","Зимний сад Финча"]
static func area(p: Vector3) -> int:
	for i in FOOTPRINT.size():
		if FOOTPRINT[i].has_point(Vector2(p.x,p.z)): return i
	return 0

static func navigation(root: Node3D,shell: StaticBody3D) -> void:
	var nav := NavigationMesh.new()
	nav.agent_radius = .5
	nav.agent_height = 1.95
	nav.agent_max_climb = .3
	nav.agent_max_slope = 36.
	nav.cell_size = .25
	nav.cell_height = .15
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var geometry := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav,geometry,shell)
	NavigationServer3D.bake_from_source_geometry_data(nav,geometry)
	var region := NavigationRegion3D.new()
	print("MESH ",nav.get_polygon_count()," source ",geometry.get_vertices().size())
	region.navigation_mesh = nav
	root.add_child(region)
