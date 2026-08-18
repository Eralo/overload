extends Control


# ====================================================
# VIEWPORTS
# ====================================================

@onready var game_view: SubViewport = $GameView
@onready var screen_fx_view: SubViewport = $ScreenFXView
@onready var history_view: SubViewport = $HistoryView
@onready var rollback_view: SubViewport = $RollbackView
@onready var glitch_view: SubViewport = $GlitchView


# ====================================================
# INPUT TEXTURES
# ====================================================

@onready var screen_input: TextureRect = $ScreenFXView/Input
@onready var history_input: TextureRect = $HistoryView/Input
@onready var rollback_input: TextureRect = $RollbackView/Input
@onready var glitch_input: TextureRect = $GlitchView/Input


# ====================================================
# OUTPUT / GLITCH
# ====================================================

@onready var glitch_fx: CameraGlitchFX = $GlitchView/GlitchFx
@onready var out: TextureRect = $Out


# ====================================================
# HISTORY
# ====================================================

# Ce n'est volontairement PAS 60 fps.
# On veut une image légèrement ancienne.
@export var history_refresh_rate := 12.0

var history_timer := 0.0
var history_enabled := true


# ====================================================


func _ready() -> void:
	# Les SubViewports doivent d'abord avoir leur vraie taille.
	_sync_viewport_sizes()

	get_viewport().size_changed.connect(_sync_viewport_sizes)


	# ------------------------------------------------
	# Modes de rendu
	# ------------------------------------------------

	game_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen_fx_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	glitch_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	history_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	rollback_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


	# ------------------------------------------------
	# Pipeline principal
	# ------------------------------------------------

	# Jeu 3D -> effets caméra.
	screen_input.texture = game_view.get_texture()

	# Image après CameraFX -> historique.
	history_input.texture = screen_fx_view.get_texture()

	# Même source pour les snapshots rollback.
	rollback_input.texture = screen_fx_view.get_texture()

	# Image actuelle -> shader glitch.
	glitch_input.texture = screen_fx_view.get_texture()

	# Résultat final -> écran.
	out.texture = glitch_view.get_texture()


	# ------------------------------------------------
	# Textures temporelles du shader glitch
	# ------------------------------------------------

	glitch_fx.set_history_texture(
		history_view.get_texture()
	)

	glitch_fx.set_rollback_texture(
		rollback_view.get_texture()
	)


	# Attend que le premier vrai rendu existe.
	await RenderingServer.frame_post_draw

	capture_history()
	capture_rollback()

func _process(delta: float) -> void:
	if not history_enabled:
		return

	history_timer += delta

	var delay := 1.0 / maxf(history_refresh_rate, 1.0)

	if history_timer >= delay:
		history_timer -= delay
		capture_history()
		
func _sync_viewport_sizes() -> void:
	var viewport_size := Vector2i(
		get_viewport().get_visible_rect().size
	)

	game_view.size = viewport_size
	screen_fx_view.size = viewport_size
	history_view.size = viewport_size
	rollback_view.size = viewport_size
	glitch_view.size = viewport_size
	
	
func capture_history() -> void:
	history_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func capture_rollback() -> void:
	rollback_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _input(event: InputEvent) -> void:
	game_view.push_input(event, false)
