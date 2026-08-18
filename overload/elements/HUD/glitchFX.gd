class_name CameraGlitchFX
extends ColorRect


@onready var shader_material := material as ShaderMaterial


func set_history_texture(texture: Texture2D) -> void:
	shader_material.set_shader_parameter(
		"history_texture",
		texture
	)


func set_rollback_texture(texture: Texture2D) -> void:
	shader_material.set_shader_parameter(
		"rollback_texture",
		texture
	)


# ====================================================
# EFFECTS
# ====================================================

func set_persistence(amount: float) -> void:
	shader_material.set_shader_parameter(
		"persistence_amount",
		clampf(amount, 0.0, 1.0)
	)


func set_melt(amount: float) -> void:
	shader_material.set_shader_parameter(
		"melt_amount",
		clampf(amount, 0.0, 1.0)
	)


func set_rollback(amount: float) -> void:
	shader_material.set_shader_parameter(
		"rollback_amount",
		clampf(amount, 0.0, 1.0)
	)


func set_channel_shift(amount: float) -> void:
	shader_material.set_shader_parameter(
		"channel_shift_amount",
		clampf(amount, 0.0, 1.0)
	)


func set_noise(amount: float) -> void:
	shader_material.set_shader_parameter(
		"noise_amount",
		clampf(amount, 0.0, 1.0)
	)
