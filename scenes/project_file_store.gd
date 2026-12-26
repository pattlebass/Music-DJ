extends Node

const PROJECTS_DIR = "user://saves/Projects/"


func list() -> PackedStringArray:
	return Utils.list_files_in_directory(PROJECTS_DIR, ["mdj"])


func get_project(filename: String) -> Song:
	var file := FileAccess.open(PROJECTS_DIR.path_join(filename), FileAccess.READ)
	var parser := JSON.new()
	
	var err := parser.parse(file.get_as_text())
	if err:
		var msg := "Error opening project (%s)" % error_string(err)
		Utils.toast(msg)
		printerr(msg)
		return null
	
	var song := convert_project(parser.data)
	return song


func save_project(song: Song, filename: String) -> Error:
	var file := FileAccess.open(PROJECTS_DIR.path_join(filename), FileAccess.WRITE)
	if file == null:
		var err := FileAccess.get_open_error()
		var msg := "Error saving project (%s)" % error_string(err)
		Utils.toast(msg)
		printerr(msg)
		return err
	file.store_string(song.convert_to_json())
	return Error.OK


func import(path: String) -> void:
	pass


func convert_project(data: Variant) -> Song:
	if data is Array:
		return Song.from({"data": data})
	
	if data is Dictionary:
		if data.format == 1:
			return Song.from(data)
	
	return null
