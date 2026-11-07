extends Node

const SOUNDFONT_DIR = "user://soundfonts/"


signal list_changed


func import_soundfont(file: String) -> Error:
	var new_filename := SOUNDFONT_DIR.path_join(file.get_file())
	
	if FileAccess.file_exists(new_filename):
		return Error.ERR_ALREADY_EXISTS
	
	var err := DirAccess.copy_absolute(file, new_filename)
	if err == Error.OK:
		list_changed.emit()
	return err


func remove_soundfont(file: String) -> Error:
	var err := DirAccess.remove_absolute(file)
	if err == Error.OK:
		list_changed.emit()
	return err


func get_custom_soundfont_list() -> PackedStringArray:
	var files := DirAccess.get_files_at(SOUNDFONT_DIR)
	
	for i in files.size():
		files[i] = SOUNDFONT_DIR + files[i]
	
	return files
