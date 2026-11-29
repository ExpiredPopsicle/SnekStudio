extends Mod_Base

@export var headpats_scene : PackedScene
@export var redeem_name : String = "Give me headpats"
@export var countdown : float = 5.0

# legacy defaults, kept here to not break for folks who already use the mod
var sprite_position_offset := Vector3(0.0, 0.2, 0.22)
var sprite_scale := 0.025

var first_frame_path : String = "":
	set(path):
		if first_frame_path == path:
			return
		first_frame_path = path
		frames = null
		if not FileAccess.file_exists(path):
			return
		var frame_paths := [path]
		var parts := numbered_path_to_parts(path)
		var filelist := get_files_in_directory(path.get_base_dir())
		parts["number"] += 1
		while number_fits_digits(parts["number"], parts["digits"]):
			var new_path := numbered_path_from_parts(parts)
			if new_path in filelist:
				frame_paths.append(new_path)
			else:
				break
			parts["number"] += 1
		
		frames = SpriteFrames.new()
		frames.set_animation_loop_mode(&"default", SpriteFrames.LOOP_LINEAR)
		frames.set_animation_speed(&"default", fps)
		for p in frame_paths:
			var image := Image.load_from_file(p)
			frames.add_frame(&"default", ImageTexture.create_from_image(image))

var fps: float = 20.0:
	set(value):
		if fps == value or is_nan(value) or value <= 0.0:
			return
		fps = value
		if frames:
			frames.set_animation_speed(&"default", value)

var headpats_node: Node
var frames: SpriteFrames

func handle_channel_point_redeem(_redeemer_username, _redeemer_display_name, redeem_title, _user_input):
	if redeem_title == redeem_name:
		var skel = get_skeleton()
		if skel:
			headpats_node = headpats_scene.instantiate()
			headpats_node.set_parameters(countdown, frames, sprite_position_offset, sprite_scale)
			skel.add_child(headpats_node)
			add_autodelete_object(headpats_node)

func _ready():
	add_tracked_setting("redeem_name", "Redeem name", {"is_redeem" : true})
	add_tracked_setting(
		"countdown", "Seconds active",
		{"min" : 0.0,
		 "max" : 3600.0})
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
	add_tracked_setting("fps", "Frames per second", {"min": 0.1, "max": 120.0})
	add_tracked_setting("sprite_position_offset", "Position offset")
	add_tracked_setting("sprite_scale", "Scale", {"min": 0.001, "max": 10.0, "step": 0.001})

func numbered_path_to_parts(path: String) -> Dictionary:
	# safeguard to not overflow an int64
	const MAX_DIGITS: int = 18
	var basename := path.get_basename()
	var digits := 0
	for i in MAX_DIGITS:
		if not basename[- 1 - i].is_valid_int():
			break
		digits += 1
	return {
		"basename" : basename.substr(0, basename.length() - digits),
		"ext" : path.get_extension(),
		"digits" : digits,
		"number" : int(basename.substr(basename.length() - digits)),
	}

func numbered_path_from_parts(parts: Dictionary) -> String:
	var number_str := String.num_int64(parts["number"]).pad_zeros(parts["digits"])
	return "%s%s.%s" % [parts["basename"], number_str, parts["ext"]]

func number_fits_digits(num: int, digits: int) -> bool:
	return String.num_int64(num).length() <= digits
