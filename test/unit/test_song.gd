extends GutTest

func before_each():
	gut.p("ran setup", 2)

func after_each():
	gut.p("ran teardown", 2)

func before_all():
	gut.p("ran run setup", 2)

func after_all():
	gut.p("ran run teardown", 2)


func test_convert_to_json():
	var song := Song.new()
	song.bpm = 123
	song.add_column(song.get_length())
	
	var correct_json = '{"bpm":123,"data":[[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]],"format":1}'
	var computed_json = song.convert_to_json()
	
	assert_eq(correct_json, computed_json)


func test_convert_from_dict():
	var dict = {"bpm":123,"data":[[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]],"format":1}
	var song := Song.new().from(dict)
	
	assert_eq(123, song.bpm)
	assert_eq(16, song.get_length())
	assert_eq(1, song.format)


func test_boombox_convert_project_array():
	var temp_file := FileAccess.create_temp(FileAccess.READ_WRITE, "", ".mdj", true)
	temp_file.store_string("[[4,11,11,11,11,11,11,19,20,27,28,0,0,0,0],[0,0,0,11,12,11,12,19,20,27,28,0,0,0,0],[0,0,0,0,0,11,12,19,20,27,28,0,0,0,0],[0,3,0,3,0,0,0,19,20,27,28,0,0,0,0]]")
	
	var correct_data := [[4,11,11,11,11,11,11,19,20,27,28,0,0,0,0],[0,0,0,11,12,11,12,19,20,27,28,0,0,0,0],[0,0,0,0,0,11,12,19,20,27,28,0,0,0,0],[0,3,0,3,0,0,0,19,20,27,28,0,0,0,0]]
	var song = BoomBox.convert_project(temp_file.get_path())
	
	DirAccess.remove_absolute(temp_file.get_path_absolute())
	
	assert_eq_deep(correct_data, song.data)
