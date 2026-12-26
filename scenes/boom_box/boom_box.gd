## The audio and song manager
extends Node

const MAX_UNDO_SIZE := 30

var song: Song

var is_playing := false
var undo_stack: Array[Song] = []
var redo_stack: Array[Song] = []
var opened_file: String = ""

@onready var audio_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var preview_player: AudioStreamPlayer = $PreviewStreamPlayer

signal play_started
signal play_ended
signal column_play_started(column_no: int)
signal column_play_ended(column_no: int)

signal song_loaded(is_undo: bool)

signal history_changed


func _ready() -> void:
	play_started.connect(_on_play_started)
	play_ended.connect(_on_play_ended)


func assemble_song_stream(from: int, to: int) -> void:
	var midi_stream := audio_player.stream as AudioStreamMidiSequencer
	midi_stream.bpm = song.bpm
	midi_stream.soundfont_path = Options.get_soundfont_path()
	midi_stream.clear_scheduled_midi_files()
	
	var column_no := -1
	for j in range(from, to):
		column_no += 1
		for instrument in 4:
			var sample: int = song.data[instrument][j]
			if sample == 0:
				continue
			var sample_path := "res://playback/samples/sample_%s_%s.mid" % [instrument, sample]
			midi_stream.schedule_midi_file_at_beat(sample_path, 4 * column_no)
	audio_player.stream = midi_stream


func _process(delta: float) -> void:
	if not is_playing:
		return
	
	var seconds := audio_player.get_playback_position() + AudioServer.get_time_since_last_mix()
	var beat := seconds * song.bpm / 60.0
	var column_no := mini(_column_no_end - 1, _column_no_start + floori(beat / 4))
	
	if _playing_column_no != column_no:
		column_play_ended.emit(_playing_column_no)
		column_play_started.emit(column_no)
		_playing_column_no = column_no


var _playing_column_no := 0
var _column_no_start := 0
var _column_no_end := 0
func play(from := 0, to := song.get_trimmed_length()) -> void:
	audio_player.stop()
	assemble_song_stream(from, to)
	audio_player.play()
	
	is_playing = true
	_playing_column_no = from
	_column_no_start = from
	_column_no_end = to
	
	column_play_started.emit(from)
	play_started.emit()


func stop() -> void:
	is_playing = false
	play_ended.emit()
	audio_player.stop()


func play_column(p_column_no: int) -> void:
	play(p_column_no, p_column_no + 1)


func play_from_column(p_column_no: int) -> void:
	play(p_column_no)


func play_preview_sample(instrument: int, sample: int) -> void:
	if sample == 0:
		preview_player.stop()
		return
	
	var midi_stream := audio_player.stream as AudioStreamMidiSequencer
	midi_stream.bpm = song.bpm
	midi_stream.soundfont_path = Options.get_soundfont_path()
	midi_stream.clear_scheduled_midi_files()
	var sample_path := "res://playback/samples/sample_%s_%s.mid" % [instrument, sample]
	midi_stream.schedule_midi_file_at_beat(sample_path, 0)
	
	preview_player.play()


func save_song(filename: String) -> Error:
	opened_file = filename
	return ProjectFileStore.save_project(song, filename)


func load_song_from_filename(file_name: String) -> void:
	var loaded_song := ProjectFileStore.get_project(file_name)
	if loaded_song == null:
		return
	load_song(loaded_song)
	opened_file = file_name


func new_song() -> void:
	load_song(Song.new())
	opened_file = ""


func load_song(p_song: Song) -> void:
	undo_stack.clear()
	redo_stack.clear()
	history_changed.emit()
	_load_song(p_song, false)


func _load_song(p_song: Song, is_undo: bool) -> void:
	if song != null:
		song.disconnect_all()
	
	p_song.about_to_change.connect(
		func():
			undo_stack.append(p_song.duplicate())
			if undo_stack.size() > MAX_UNDO_SIZE:
				undo_stack.pop_front()
			redo_stack.clear()
			history_changed.emit()
	)
	
	song = p_song
	song_loaded.emit(is_undo)


func undo() -> void:
	if not can_undo():
		return
	
	redo_stack.append(song)
	_load_song(undo_stack.pop_back(), true)
	history_changed.emit()


func redo() -> void:
	if not can_redo():
		return
	
	undo_stack.append(song)
	_load_song(redo_stack.pop_back(), true)
	history_changed.emit()


func can_undo() -> bool:
	return not undo_stack.is_empty()


func can_redo() -> bool:
	return not redo_stack.is_empty()


func _on_play_started() -> void:
	preview_player.stop()


func _on_play_ended() -> void:
	# HACK
	for i in song.get_length():
		column_play_ended.emit(i)


func _on_audio_stream_player_finished() -> void:
	stop()


# TEMP and HACK-y
func export_to_wav(path: String) -> Error:
	assemble_song_stream(0, song.get_trimmed_length())
	var midi_stream := audio_player.stream as AudioStreamMidiSequencer
	
	var ret: Array[Error] = []
	var frames := 0
	
	var task_id = WorkerThreadPool.add_task(
		func(): ret.append(midi_stream.save_to_wav(path)),
		true,
		"Save to wav"
	)
	
	while not WorkerThreadPool.is_task_completed(task_id):
		frames += 1
		await get_tree().process_frame
	
	WorkerThreadPool.wait_for_task_completion(task_id)
	print("Export: waited for %s frames" % frames)
	
	return ret[0] if not ret.is_empty() else Error.FAILED
