extends BoneAttachment3D

@export var lifetime : float = 5.0
@export var frames: SpriteFrames

func _ready() -> void:
	%AnimatedSprite3D.sprite_frames = frames
	%AnimatedSprite3D.play()

func _physics_process(delta):
	lifetime -= delta
	if lifetime < 0.0:
		queue_free()
