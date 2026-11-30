extends BaseActArena
## Act 1: Square of Eternal Noon — baked illusion (PASTEL sakura/raylights) vs charred ruins (DARK seamless radial fog + DecorDarkLayer).

var _sakura_emitters: Array[CPUParticles2D] = []
var _fog_particles: CPUParticles2D = null
var _fog_fade_tween: Tween = null

@onready var _decor_pastel_houses: Node2D = get_node_or_null("DecorPastelHouses") as Node2D
@onready var _decor_dark_layer: Node2D = get_node_or_null("DecorDarkLayer") as Node2D
@onready var _pastel_atmosphere: Node2D = get_node_or_null("PastelAtmosphere") as Node2D
@onready var _dark_fog_layer: CanvasLayer = get_node_or_null("DarkFogLayer") as CanvasLayer


func _init() -> void:
	act_index = 1


func _ready() -> void:
	super._ready()
	if _pastel_atmosphere != null:
		for child: Node in _pastel_atmosphere.get_children():
			if child is CPUParticles2D:
				_sakura_emitters.append(child as CPUParticles2D)
	_setup_seamless_dark_fog()
	_sync_act1_atmosphere(GameState.current_phase, true)
	call_deferred("_trigger_act1_immunity_tutorial")


func _trigger_act1_immunity_tutorial() -> void:
	if bool(GameState.shown_tutorials.get("phase_immunity", false)):
		return
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or GameState.is_player_dying:
		return
	if TutorialPopup.is_open():
		await TutorialPopup.tutorial_closed
		if not is_inside_tree() or GameState.is_player_dying:
			return
	if bool(GameState.shown_tutorials.get("phase_immunity", false)):
		return
	await TutorialPopup.show_tutorial("phase_immunity")


func _setup_seamless_dark_fog() -> void:
	if _dark_fog_layer == null:
		return
	_dark_fog_layer.layer = 1
	for child: Node in _dark_fog_layer.get_children():
		child.queue_free()

	var fog_grad := Gradient.new()
	fog_grad.offsets = PackedFloat32Array([0.0, 1.0])
	fog_grad.colors = PackedColorArray([
		Color(0.65, 0.6, 0.8, 0.14),
		Color(0.65, 0.6, 0.8, 0.0),
	])
	var fog_tex := GradientTexture2D.new()
	fog_tex.gradient = fog_grad
	fog_tex.fill = GradientTexture2D.FILL_RADIAL
	fog_tex.fill_from = Vector2(0.5, 0.5)
	fog_tex.fill_to = Vector2(0.5, 0.0)
	fog_tex.width = 64
	fog_tex.height = 64

	var fade_ramp := Gradient.new()
	fade_ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	fade_ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.0),
	])

	var fog := CPUParticles2D.new()
	fog.name = "FogParticles"
	fog.position = Vector2(240.0, 135.0)
	fog.texture = fog_tex
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fog.emission_rect_extents = Vector2(260.0, 150.0)
	fog.direction = Vector2(-1.0, -0.15)
	fog.spread = 30.0
	fog.gravity = Vector2(-6.0, -2.0)
	fog.initial_velocity_min = 4.0
	fog.initial_velocity_max = 12.0
	fog.lifetime = 5.0
	fog.preprocess = 2.5
	fog.randomness = 0.4
	fog.amount = 18
	fog.scale_amount_min = 1.5
	fog.scale_amount_max = 3.0
	fog.color_ramp = fade_ramp
	fog.emitting = false
	_dark_fog_layer.add_child(fog)
	_fog_particles = fog


func _on_phase_changed(new_phase: GameState.Phase) -> void:
	super._on_phase_changed(new_phase)
	_sync_act1_atmosphere(new_phase, false)


func _sync_act1_atmosphere(phase: GameState.Phase, instant: bool = false) -> void:
	var is_dark: bool = (phase == GameState.Phase.DARK)
	if _decor_pastel_houses != null:
		_decor_pastel_houses.visible = not is_dark
	if _decor_dark_layer != null:
		_decor_dark_layer.visible = is_dark
	if _pastel_atmosphere != null:
		_pastel_atmosphere.visible = not is_dark
	for emitter: CPUParticles2D in _sakura_emitters:
		if is_instance_valid(emitter):
			emitter.emitting = not is_dark

	if _fog_fade_tween != null and _fog_fade_tween.is_valid():
		_fog_fade_tween.kill()
		_fog_fade_tween = null

	if _dark_fog_layer == null or _fog_particles == null:
		return

	if instant:
		_dark_fog_layer.visible = is_dark
		_fog_particles.emitting = is_dark
		_fog_particles.modulate.a = 1.0 if is_dark else 0.0
		return

	if is_dark:
		_dark_fog_layer.visible = true
		_fog_particles.emitting = true
		_fog_fade_tween = create_tween()
		_fog_fade_tween.tween_property(_fog_particles, "modulate:a", 1.0, 0.35)
	else:
		_fog_particles.emitting = false
		_fog_fade_tween = create_tween()
		_fog_fade_tween.tween_property(_fog_particles, "modulate:a", 0.0, 0.30)
		_fog_fade_tween.tween_callback(func() -> void:
			if is_instance_valid(_dark_fog_layer) and GameState.current_phase != GameState.Phase.DARK:
				_dark_fog_layer.visible = false
		)
