extends SceneTree
func _init() -> void:
	var outfits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tooling/suit.json"))
	for title: String in outfits:
		if bake(outfits[title],title)!=OK:
			quit(1)
			return
	quit(0)

func bake(parts: Dictionary,title: String) -> Error:
	var m := ArrayMesh.new()
	for id: String in parts:
		var s: Array = parts[id]
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = PackedFloat32Array(s[0]).to_byte_array().to_vector3_array()
		data[Mesh.ARRAY_INDEX] = PackedInt32Array(s[1])
		data[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(s[2])
		data[Mesh.ARRAY_BONES] = PackedInt32Array(s[3])
		data[Mesh.ARRAY_COLOR] = PackedFloat32Array(s[4]).to_byte_array().to_color_array()
		data[Mesh.ARRAY_TEX_UV] = PackedFloat32Array(s[5]).to_byte_array().to_vector2_array()
		data[Mesh.ARRAY_NORMAL] = PackedFloat32Array(s[6]).to_byte_array().to_vector3_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		m.surface_set_name(m.get_surface_count()-1,id)
	return ResourceSaver.save(m,"res://assets/people/%s.res"%title,ResourceSaver.FLAG_COMPRESS)
