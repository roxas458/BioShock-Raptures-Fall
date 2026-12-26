extends SceneTree

# Extract notices from exactly the engine used for the export.
func _init() -> void:
	var file := FileAccess.open("res://build/Godot-Licenses.txt",FileAccess.WRITE)
	if not file:
		printerr("Export to build/ before writing license notices")
		quit(1)
		return
	file.store_line(Engine.get_license_text())
	for component: Dictionary in Engine.get_copyright_info():
		file.store_line(component.name)
		for part: Dictionary in component.parts:
			for line: String in part.copyright: file.store_line(line)
			file.store_line(part.license)
		file.store_line("")
	var texts := Engine.get_license_info()
	for key: String in texts:
		file.store_line(key)
		file.store_line(texts[key])
	file.close()
	quit()
