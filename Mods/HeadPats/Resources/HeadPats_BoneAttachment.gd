extends BoneAttachment3D

@export var default_frames: SpriteFrames

var lifetime : float = 5.0

func set_parameters(
	countdown: float,
	frames: SpriteFrames,
	fps: float,
	sprite_position_offset: Vector3,
	sprite_scale: float,
	always_in_front: bool,
) -> void:
	lifetime = countdown
	var sprite: AnimatedSprite3D = %AnimatedSprite3D
	sprite.sprite_frames = frames if frames else default_frames
	sprite.sprite_frames.set_animation_speed(&"default", fps)
	sprite.position = sprite_position_offset
	sprite.scale = Vector3.ONE * sprite_scale
	sprite.no_depth_test = always_in_front

func _ready() -> void:
	%AnimatedSprite3D.play()

func _physics_process(delta):
	lifetime -= delta
	if lifetime < 0.0:
		queue_free()
