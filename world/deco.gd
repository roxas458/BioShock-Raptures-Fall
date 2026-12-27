class_name Deco
extends RefCounted

# A small mesh and material library shared by the set, actors and weapon rigs.
const COLORS := {
	"ochre":"d18924","gold":"e8ac55","trim":"b68a50","brass":"efaf58","steel":"8f9a9d","iron":"39454a",
	"ink":"11171b","coal":"1f2227","sea":"16464b","jade":"247a6d","rose":"892c30","wine":"501d27",
	"ivory":"dbbf91","white":"f2e4bc","red":"de3c32","blue":"3488ba","green":"5bad87",
	"bulb":"ffcf8b","neon":"78c7be","alarm":"ff3631","arc":"55bcff","flame":"ff6823","psy":"d086ff",
	"skin":"ad6947","glove":"512e21","palm":"d18d60","leather":"40281d","hair":"2b1d1b",
	"tile":"ffffff","damask":"faf5ed","wood":"f3ddd1","rug":"ffffff","gilt":"e2ad5c"
}
const TEX := {"tile":"marble","damask":"damask","wood":"walnut","rug":"velvet","gilt":"metal","steel":"metal","iron":"metal","brass":"metal"}
const LUM := ["bulb","neon","alarm","arc","flame","psy"]
static var library := {}
static var models := {}

const SURFACE := {
	"stucco":"blue_plaster_weathered","tiles":"dirty_tiles","patina":"green_metal_rust",
	"parquet":"herringbone_parquet","paper":"decrepit_wallpaper","brick":"dark_brick_wall",
	"plate":"metal_plate_02","onyx":"marble_tiles","ruin":"damaged_plaster",
	"cloth":"denim_fabric_04","hide":"fabric_leather_01"}
static func fabric(id: String,tint: String) -> StandardMaterial3D:
	var key := id+tint
	if library.has(key): return library[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint)
	if DisplayServer.get_name()!="headless":
		var path := "res://assets/surfaces/"+id
		m.albedo_texture = load(path+"_color.jpg")
		m.normal_enabled = true
		m.normal_texture = load(path+"_normal.jpg")
		m.normal_scale = .68
		m.roughness_texture = load(path+"_rough.jpg")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE*2.25
	library[key] = m
	return m

static func material(key: String) -> StandardMaterial3D:
	if library.has(key): return library[key]
	if key in SURFACE:
		var surface := fabric(SURFACE[key],"eee2d5").duplicate() as StandardMaterial3D
		surface.uv1_world_triplanar = true
		surface.uv1_scale = Vector3.ONE*(.216 if key in ["brick","stucco","ruin","parquet"] else .34)
		if key in ["patina","plate"]: surface.metallic = .41
		if key in ["onyx","tiles","parquet"]: surface.roughness = .44
		library[key] = surface
		return surface
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(COLORS.get(key,key))
	m.roughness = .71
	if key in ["gold","trim","brass","iron","steel","gilt"]:
		m.metallic = .57
		m.roughness = .32
	if key in TEX:
		m.albedo_texture = load("res://assets/art/"+TEX[key]+".png")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = key in ["tile","damask","wood","rug"]
		m.uv1_scale = Vector3.ONE*(.36 if m.uv1_world_triplanar else 1.0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if key=="tile": m.roughness = .24
	if key in LUM:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 1.12
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	library[key] = m
	return m

static func pivot(root: Node3D,p:=Vector3.ZERO, yaw:=0.0) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = p
	n.rotation.y = yaw
	return n

static func draw(root: Node3D,p: Vector3,d: Vector3,col: String,kind: String,ang:=Vector3.ZERO) -> MeshInstance3D:
	var key := kind+":"+col
	if not models.has(key):
		var geo: PrimitiveMesh
		match kind:
			"box": geo = BoxMesh.new()
			"tube","cone":
				var c := CylinderMesh.new()
				c.radial_segments = 16
				c.rings = 1
				c.height = 1
				if kind=="cone": c.top_radius = .001
				geo = c
			_:
				var s := SphereMesh.new()
				s.radial_segments = 16
				s.rings = 8
				geo = s
		geo.material = material(col)
		models[key] = geo
	var n := MeshInstance3D.new()
	n.mesh = models[key]
	root.add_child(n)
	n.transform = Transform3D(Basis.from_euler(ang).scaled_local(d),p)
	return n

static func box(root: Node3D,p: Vector3,d: Vector3,col: String,ang:=Vector3.ZERO) -> MeshInstance3D:
	return draw(root,p,d,col,"box",ang)

static func ball(root: Node3D,p: Vector3,d: Vector3,col: String) -> MeshInstance3D:
	return draw(root,p,d,col,"ball")

static func disc(root: Node3D,p: Vector3,r: float,h: float,col: String,ang:=Vector3.ZERO) -> MeshInstance3D:
	return draw(root,p,Vector3(2*r,h,2*r),col,"tube",ang)

static func rod(root: Node3D,a: Vector3,b: Vector3,r: float,col: String) -> MeshInstance3D:
	var n := disc(root,(a+b)*.5,r,a.distance_to(b),col)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return n

static func collider(root: CollisionObject3D,p: Vector3,d: Vector3) -> CollisionShape3D:
	var volume := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = d
	volume.shape = shape
	root.add_child(volume)
	volume.position = p
	return volume

static func sign_text(root: Node3D,p: Vector3,s: String,height: float,col:="bulb",yaw:=0.0) -> Label3D:
	var tag := Label3D.new()
	tag.font = Brass.FONT
	tag.font_size = 84
	# Rapture signage stays in English. Prompts are translated on each client.
	tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var english := TranslationServer.get_translation_object("en")
	var inscription := String(english.get_message(s)) if english else ""
	tag.text = inscription if not inscription.is_empty() else s
	tag.pixel_size = height/70.0
	tag.outline_size = 5
	tag.modulate = Color(COLORS[col])
	tag.double_sided = false
	root.add_child(tag)
	tag.position = p
	tag.rotation.y = yaw
	return tag

static func lamp(root: Node3D,p: Vector3,c: String,energy: float,r: float,shadows:=false) -> OmniLight3D:
	var light := OmniLight3D.new()
	root.add_child(light)
	light.position = p
	light.light_color = Color(c)
	light.light_energy = energy*.87
	light.omni_range = r
	light.omni_attenuation = 1.5
	light.shadow_enabled = shadows and Prefs.shadows
	light.shadow_bias = .06
	light.light_cull_mask = 1
	return light

# Convert decorative pieces into one draw per shared mesh. Collision lives separately.
static func batch(root: Node3D) -> void:
	var groups := {}
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if not groups.has(mesh.mesh): groups[mesh.mesh] = []
		groups[mesh.mesh].append(root.global_transform.affine_inverse()*mesh.global_transform)
		mesh.free()
	for model: Mesh in groups:
		var list: Array = groups[model]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = model
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i,list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		root.add_child(node)

static func contact(root: Node3D,p: Vector3,size: Vector2) -> void:
	var shadow := Sprite3D.new()
	if not library.has("contact"):
		var t := GradientTexture2D.new()
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(.5,.5)
		t.fill_to = Vector2(.5,0)
		t.gradient = Gradient.new()
		t.gradient.offsets = PackedFloat32Array([0,.53,1.0])
		t.gradient.colors = PackedColorArray([Color(0,0,0,.77),Color(0,0,0,.47),Color(0,0,0,0)])
		t.width = 64
		t.height = 64
		library["contact"] = t
	root.add_child(shadow)
	shadow.texture = library["contact"]
	shadow.pixel_size = 1./64
	shadow.scale = Vector3(size.x,size.y,1)
	shadow.rotation.x = -PI/2
	shadow.position = p+Vector3.UP*.036
