extends Mod_Base

@export var headpats_scene : PackedScene
@export var redeem_name : String = "Give me headpats"
@export var countdown : float = 5.0

@onready var audio_player: AudioStreamPlayer = %AudioStreamPlayer

var first_frame_path : String = "":
	set(path):
		if first_frame_path == path: return
		first_frame_path = path
		on_frame_path_changed()

var fps: float = 20.0
# settings with legacy defaults, kept here to not break for folks who already use the mod
var sprite_position_offset := Vector3(0.0, 0.2, 0.22)
var sprite_scale := 0.025
var always_in_front := false

var sound_path: String = "":
	set(path):
		if sound_path == path: return
		sound_path = path
		on_sound_path_changed()

var sound_volume_db: float = -10.0:
	set(value):
		sound_volume_db = value
		if audio_player:
			audio_player.volume_db = value

var frames: SpriteFrames
var frames_load_errors: PackedStringArray = []
var sound_load_error: String = ""

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, redeem_title, _user_input):
	if redeem_title == redeem_name:
		var skel = get_skeleton()
		if skel:
			var new_node = headpats_scene.instantiate()
			new_node.set_parameters(
				countdown, frames, fps, sprite_position_offset, sprite_scale, always_in_front
			)
			skel.add_child(new_node)
			add_autodelete_object(new_node)
			audio_player.play()

func _ready():
	add_tracked_setting("redeem_name", "Redeem name", {"is_redeem" : true})
	add_tracked_setting("countdown", "Seconds active", {"min" : 0.0, "max" : 3600.0})
	
	add_tracked_setting(
		"first_frame_path",
		"Image (first frame)",
		{
			"is_fileaccess" : true,
			"file_filters" : [
				"*.bmp,*.jpg,*.jpeg,*.png,*.tga,*.webp;"
					+ "Image Files;"
					+ "image/bmp,image/jpeg,image/png,image/x-targa,image/x-tga,image/webp",
			],
		}
	)
	var first_frame_path_desc := Label.new()
	first_frame_path_desc.text = (
		"If the file name ends in a number (e.g. pat00.png), "
			+ "files with subsequent numbers (e.g. pat01.png, pat02.png, ...) "
			+ "will also be loaded to form an animation."
	)
	first_frame_path_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	get_settings_window().add_child(first_frame_path_desc)
	
	add_tracked_setting("fps", "Frames per second", {"min": 0.1, "max": 120.0})
	add_tracked_setting("sprite_position_offset", "Position offset")
	add_tracked_setting("sprite_scale", "Scale", {"min": 0.001, "max": 10.0, "step": 0.001})
	add_tracked_setting("always_in_front", "Always in front")
	
	add_tracked_setting(
		"sound_path",
		"Sound effect",
		{
			"is_fileaccess" : true,
			"file_filters" : [
				"*.oga,*.ogg,*.mp3,*.wav,*.wave;"
					+ "Audio Files;"
					+ "audio/ogg,audio/vorbis,audio/mpeg,audio/wav,audio/wave,audio/x-wav",
			],
		}
	)
	var box := HBoxContainer.new()
	var sound_play_button := Button.new()
	sound_play_button.text = "Test"
	sound_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_play_button.pressed.connect(audio_player.play)
	box.add_child(sound_play_button)
	var sound_stop_button := Button.new()
	sound_stop_button.text = "Stop"
	sound_stop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_stop_button.pressed.connect(audio_player.stop)
	box.add_child(sound_stop_button)
	get_settings_window().add_child(box)
	
	add_tracked_setting(
		"sound_volume_db",
		"Sound effect volume (dB)",
		{"min": -30.0, "max": 10.0, "step": 1.0}
	)
	
	on_sound_path_changed()
	audio_player.volume_db = sound_volume_db

func check_configuration() -> PackedStringArray:
	var errors := frames_load_errors.duplicate()
	if not sound_load_error.is_empty():
		errors.append(sound_load_error)
	return errors

func on_frame_path_changed() -> void:
	frames = null
	frames_load_errors.clear()
	if first_frame_path.is_empty():
		return
	if not FileAccess.file_exists(first_frame_path):
		frames_load_errors.append("Missing image file %s" % first_frame_path)
		return
	var frame_paths := [first_frame_path]
	var parts := numbered_path_to_parts(first_frame_path)
	var filelist := get_files_in_directory(first_frame_path.get_base_dir())
	parts["number"] += 1
	while uint_fits_digits(parts["number"], parts["digits"]):
		var new_path := numbered_path_from_parts(parts)
		if new_path in filelist:
			frame_paths.append(new_path)
		else:
			break
		parts["number"] += 1
	
	frames = SpriteFrames.new()
	frames.set_animation_loop_mode(&"default", SpriteFrames.LOOP_LINEAR)
	for p in frame_paths:
		var image := Image.load_from_file(p)
		if not image:
			frames_load_errors.append("Failed to load image from %s" % p)
			continue
		frames.add_frame(&"default", ImageTexture.create_from_image(image))

func on_sound_path_changed() -> void:
	sound_load_error = ""
	if not audio_player:
		return
	audio_player.stream = null
	if sound_path.is_empty():
		return
	if not FileAccess.file_exists(sound_path):
		sound_load_error = "Missing sound file %s" % sound_path
		return
	
	var stream
	# *sigh* why do we have to do this
	match sound_path.get_extension().to_lower():
		"oga", "ogg":
			stream = AudioStreamOggVorbis.load_from_file(sound_path)
		"mp3":
			stream = AudioStreamMP3.load_from_file(sound_path)
		"wav", "wave":
			stream = AudioStreamWAV.load_from_file(sound_path)

	if !stream:
		sound_load_error = "Failed to load sound from %s" % sound_path
		return
	audio_player.stream = stream

func numbered_path_to_parts(path: String) -> Dictionary:
	var basename := path.get_basename()
	# max 18 digits to avoid overflowing an int64
	var found := RegEx.create_from_string("[0-9]{0,18}$").search(basename)
	return {
		"basename" : basename.substr(0, found.get_start()),
		"ext" : path.get_extension(),
		"digits" : found.get_string().length(),
		"number" : int(found.get_string()),
	}

func numbered_path_from_parts(parts: Dictionary) -> String:
	var number_str := String.num_int64(parts["number"]).pad_zeros(parts["digits"])
	return "%s%s.%s" % [parts["basename"], number_str, parts["ext"]]

func uint_fits_digits(num: int, digits: int) -> bool:
	return num < (10 ** digits)
