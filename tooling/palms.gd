extends SceneTree

func _init() -> void:
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tooling/palms.json"))
	for id in ["charge","grip"]:
		var shape := ArrayMesh.new()
		var base := pose(model[id])
		base[Mesh.ARRAY_INDEX] = PackedInt32Array(model[id][2])
		base[Mesh.ARRAY_COLOR] = PackedFloat32Array(model.color).to_byte_array().to_color_array()
		base[Mesh.ARRAY_TEX_UV] = PackedFloat32Array(model.uv).to_byte_array().to_vector2_array()
		var poses: Array[Array] = []
		if id=="charge":
			shape.add_blend_shape("Release")
			shape.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
			poses.append(pose(model.release))
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,poses)
		if ResourceSaver.save(shape,"res://assets/people/%s.res"%id,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit(0)

func pose(data: Array) -> Array:
	var result := []
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX] = PackedFloat32Array(data[0]).to_byte_array().to_vector3_array()
	result[Mesh.ARRAY_NORMAL] = PackedFloat32Array(data[1]).to_byte_array().to_vector3_array()
	return result
