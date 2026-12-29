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

# Static dressing is authored with the same helpers as dynamic actors. Store
# local transforms until batch() instead of entering thousands of disposable
# MeshInstance3Ds into the renderer. Real pivots can still move before batching.
class Layout extends Node3D:
	var pieces: Array = []

static func pivot(root: Node3D,p:=Vector3.ZERO, yaw:=0.0) -> Node3D:
	var n := Layout.new() if root is Layout else Node3D.new()
	if n is Layout: n.pieces = root.pieces
	root.add_child(n)
	n.position = p
	n.rotation.y = yaw
	return n

static func draw(root: Node3D,p: Vector3,d: Vector3,col: String,kind: String,ang:=Vector3.ZERO,orient:=Quaternion.IDENTITY) -> MeshInstance3D:
	var key := kind+":"+col
	if not models.has(key):
		var geo: PrimitiveMesh
		match kind:
			"box": geo = BoxMesh.new()
			"tube","cone":
				var c := CylinderMesh.new()
				c.radial_segments = 16
				c.rings = 0
				c.height = 1
				if kind=="cone": c.top_radius = .001
				geo = c
			_:
				var s := SphereMesh.new()
				s.radial_segments = 16
				s.rings = 8
				geo = s
		geo.material = material(col)
		# Only our normalized shapes can share a mesh across materials. Custom
		# props (especially cylinders and spheres) can have a different topology.
		geo.set_meta(&"deco_shape",kind)
		models[key] = geo
	var basis := Basis.from_euler(ang) if orient==Quaternion.IDENTITY else Basis(orient)
	var placement := Transform3D(basis.scaled_local(d),p)
	if root is Layout:
		root.pieces.append([root,placement,models[key]])
		return null
	var n := MeshInstance3D.new()
	n.mesh = models[key]
	n.transform = placement
	root.add_child(n)
	return n

static func box(root: Node3D,p: Vector3,d: Vector3,col: String,ang:=Vector3.ZERO) -> MeshInstance3D:
	return draw(root,p,d,col,"box",ang)

static func ball(root: Node3D,p: Vector3,d: Vector3,col: String) -> MeshInstance3D:
	return draw(root,p,d,col,"ball")

static func disc(root: Node3D,p: Vector3,r: float,h: float,col: String,ang:=Vector3.ZERO) -> MeshInstance3D:
	return draw(root,p,Vector3(2*r,h,2*r),col,"tube",ang)

static func rod(root: Node3D,a: Vector3,b: Vector3,r: float,col: String) -> MeshInstance3D:
	return draw(root,(a+b)*.5,Vector3(2*r,a.distance_to(b),2*r),col,"tube",Vector3.ZERO,Quaternion(Vector3.UP,(b-a).normalized()))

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
	if shadows: light.add_to_group("shadow_lamps")
	light.shadow_enabled = shadows and Prefs.shadows
	light.shadow_bias = .06
	light.light_cull_mask = 1
	return light

# Bound the submission footprint. A single spoon in a shadow cube should
# never drag every table, light fitting and pipe on both floors into six passes.
# Normalized fittings with the same finish differ only by tint. Batch within
# one spatial cell or animated pivot, never across independently moving bones.
static var finishes := {}
static var flat_boxes := {}

static func orthogonal_faces(frame: Basis) -> bool:
	for i in 3:
		var axis:=frame[i].normalized().abs()
		if not axis.is_equal_approx(Vector3.RIGHT) and not axis.is_equal_approx(Vector3.UP) and not axis.is_equal_approx(Vector3.BACK):
			return false
	return true

static func planar_box(model: BoxMesh,frame: Basis) -> BoxMesh:
	var source:=model.material as StandardMaterial3D
	if not source or not model.has_meta(&"deco_shape") or not source.uv1_triplanar: return model
	# Bevels, tilted walls and curves must retain the full three-way blend.
	if source.uv1_world_triplanar and not orthogonal_faces(frame): return model
	if flat_boxes.has(model): return flat_boxes[model]
	var flat:=ShaderMaterial.new()
	if source.normal_enabled and source.roughness_texture and source.uv1_world_triplanar:
		flat.shader=preload("res://world/planar.gdshader")
		flat.set_shader_parameter("relief",source.normal_texture)
		flat.set_shader_parameter("finish",source.roughness_texture)
		flat.set_shader_parameter("strength",source.normal_scale)
	elif source.albedo_texture and not source.normal_enabled:
		flat.shader=preload("res://world/veneer.gdshader")
		flat.set_shader_parameter("in_world",source.uv1_world_triplanar)
	else: return model
	flat.set_shader_parameter("tint",source.albedo_color)
	flat.set_shader_parameter("paint",source.albedo_texture)
	flat.set_shader_parameter("frequency",source.uv1_scale.x)
	flat.set_shader_parameter("metal",source.metallic)
	flat.set_shader_parameter("rough",source.roughness)
	var box:=model.duplicate() as BoxMesh
	box.material=flat
	flat_boxes[model]=box
	return box

static func palette(model: PrimitiveMesh) -> PrimitiveMesh:
	if not model.has_meta(&"deco_shape"): return model
	var material_3d := model.material as StandardMaterial3D
	if not material_3d or material_3d.emission_enabled: return model
	var key: String=model.get_meta(&"deco_shape")
	if material_3d.metallic>0.:
		if not is_equal_approx(material_3d.metallic,.57) or not is_equal_approx(material_3d.roughness,.32): return model
		key+="-metal"
		if material_3d.albedo_texture:
			key+=str(material_3d.albedo_texture.get_instance_id())
	elif material_3d.albedo_texture or not is_equal_approx(material_3d.roughness,.71):
		return model
	if not finishes.has(key):
		var copy: PrimitiveMesh = model.duplicate()
		var base: StandardMaterial3D = material_3d.duplicate()
		base.albedo_color = Color.WHITE
		base.vertex_color_use_as_albedo = true
		copy.material = base
		finishes[key] = copy
	return finishes[key]

static func collect(groups: Dictionary,cell: float,xform: Transform3D,source: Mesh) -> void:
	var grid := Vector3i.ZERO
	if cell>0.:
		# Shadow cubes cull an entire MultiMesh at a time. Keep cheap boxes
		# together, but don't submit a floor's worth of curved fittings
		# to all six faces of a light on the floor above it.
		var curved:=source is SphereMesh or source is CylinderMesh
		var span:=minf(cell,9.) if curved else cell
		var floor_id:=floori(xform.origin.y/4.) if curved else 0
		grid = Vector3i(floori(xform.origin.x/span),floor_id,floori(xform.origin.z/span))
	if not groups.has(grid): groups[grid] = {}
	var local: Dictionary = groups[grid]
	var model := palette(source) if source is PrimitiveMesh else source
	var tinted:=model!=source
	if cell>0. and model is BoxMesh: model=planar_box(model,xform.basis)
	if not local.has(model): local[model] = []
	local[model].append([xform,source,tinted])

static func batch(root: Node3D, cell:=0.) -> void:
	var groups := {}
	var inverse := root.global_transform.affine_inverse()
	if root is Layout:
		for piece: Array in root.pieces:
			var parent: Node3D = piece[0]
			collect(groups,cell,inverse*parent.global_transform*piece[1],piece[2])
		root.pieces.clear()
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		collect(groups,cell,inverse*mesh.global_transform,mesh.mesh)
		mesh.free()
	for local: Dictionary in groups.values():
		for model: Mesh in local:
			var list: Array = local[model]
			var tinted: bool=list[0][2]
			if list.size()==1:
				var single := MeshInstance3D.new()
				single.mesh = list[0][1] if tinted else model
				single.transform = list[0][0]
				root.add_child(single)
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = model
			mm.use_colors = tinted
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i,list[i][0])
				if tinted:
					var rgb: Color = list[i][1].material.albedo_color
					mm.set_instance_color(i,rgb.srgb_to_linear() if RenderingServer.get_current_rendering_method()!="gl_compatibility" else rgb)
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
