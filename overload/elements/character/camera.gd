extends Camera3D

@onready var flash: SpotLight3D = $flash

@export var max_focus_distance := 20.0
@export var focus_width := 10.0
@export var focus_speed := 10


var current_focus := 10.0

func _ready() -> void:
	var target_distance := 10.0

	var target := (
		self.global_position
		- self.global_basis.z * target_distance
	)

	flash.look_at(target, self.global_basis.y)
