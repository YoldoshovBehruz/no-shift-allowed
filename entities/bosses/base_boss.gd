class_name BaseBoss
extends BaseEnemy
## Base class for all 3 bosses. Handles HUD HP bar signals, Phase 2 transition (<50% HP),
## shared sprite animation/squash-stretch motion, and a 1.4s multi-explosion death sequence.

signal boss_hp_changed(current_hp: float, max_hp: float)
signal boss_defeated

const DEATH_DURATION: float = 1.4
const DEATH_EXPLOSION_INTERVAL: float = 0.18
const DEATH_FLASH_INTERVAL: float = 0.07
const DEATH_SHRINK_START: float = 1.05
const SQUASH_MIN: float = 0.94
const SQUASH_MAX: float = 1.06

const FX_SMOKE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Smoke/Smoke/SpriteSheet.png")
const FX_MAGIC_ORANGE_TEX: Texture2D = preload("res://assets/Ninja Adventure - Asset Pack/FX/Magic/Circle/SpriteSheetOrange.png")

@export var boss_name: String = "BOSS"
@export var boss_name_key: String = ""

var is_phase_two: bool = false
var _boss_ended_emitted: bool = false

var _base_sprite_scale: Vector2 = Vector2.ONE
var _bob_time: float = 0.0
var _squash_pulse: float = 0.0

var _death_elapsed: float = 0.0
var _death_explosion_timer: float = 0.0
var _death_flash_timer: float = 0.0
var _death_flash_white: bool = true
var _death_explosion_index: int = 0
var _death_origin_pos: Vector2 = Vector2.ZERO
var _death_base_scale: Vector2 = Vector2.ONE
var _death_finished: bool = false

var _shake_timer: float = 0.0
var _shake_duration: float = 0.14
var _shake_amplitude: float = 0.0
var _active_shake_camera: Camera2D = null


func _on_enemy_ready() -> void:
	knockback_immune = true
	add_to_group("bosses")
	_on_boss_ready()
	var display_key: String = boss_name_key if not boss_name_key.is_empty() else boss_name
	GameState.boss_started.emit(display_key, max_hp)
	GameState.boss_hp_updated.emit(health_component.current_hp, max_hp)


func _on_boss_ready() -> void:
	pass


func _enter_phase_two() -> void:
	pass


func _on_death_started() -> void:
	pass


func configure_boss_sprite(tex: Texture2D, hframes_count: int, vframes_count: int, sprite_scale: Vector2) -> void:
	## Configures initial boss sprite sheet, pixel-art nearest filtering, and base scale.
	set_sprite_sheet(tex, hframes_count, vframes_count)
	_base_sprite_scale = sprite_scale
	if _sprite != null:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if sprite_texture == null:
			_sprite.scale = _base_sprite_scale


func set_boss_anim(tex: Texture2D, hframes_count: int, vframes_count: int = 1, fps: float = 7.0, delta: float = 0.0) -> void:
	## Switches sprite sheet cleanly when animation state changes and advances frame strip at given FPS.
	if _sprite == null or tex == null or sprite_texture != null:
		return
	if _sprite.texture != tex or _sprite.hframes != hframes_count or _sprite.vframes != vframes_count:
		_sprite.frame = 0
		_sprite.frame_coords = Vector2i.ZERO
		_anim_timer = 0.0
		_sprite.texture = tex
		_sprite.hframes = maxi(1, hframes_count)
		_sprite.vframes = maxi(1, vframes_count)
		_sprite.visible = true
		if _fallback_poly != null:
			_fallback_poly.visible = false
	update_strip_anim(delta, fps)


func update_boss_motion_visuals(delta: float, move_vec: Vector2, look_dir_x: float = 0.0, is_moving: bool = false) -> void:
	## Applies procedural squash & stretch (0.94..1.06), subtle step bounce, and horizontal facing flip.
	if is_dying or _sprite == null or not _sprite.visible:
		return

	_bob_time += delta * (8.5 if is_moving else 4.2)
	_squash_pulse = maxf(0.0, _squash_pulse - delta * 3.5)

	var amp: float = 0.052 if is_moving else 0.03
	var wave: float = sin(_bob_time)
	var sx_mult: float = clampf(1.0 + wave * amp + _squash_pulse * 0.045, SQUASH_MIN, SQUASH_MAX)
	var sy_mult: float = clampf(1.0 - wave * amp - _squash_pulse * 0.045, SQUASH_MIN, SQUASH_MAX)
	_sprite.scale = Vector2(_base_sprite_scale.x * sx_mult, _base_sprite_scale.y * sy_mult)
	_sprite.position.y = -absf(wave) * (2.2 if is_moving else 0.8)

	if absf(move_vec.x) > 4.0:
		_sprite.flip_h = move_vec.x < 0.0
	elif absf(look_dir_x) > 4.0:
		_sprite.flip_h = look_dir_x < 0.0


func trigger_action_squash() -> void:
	## Triggers a brief squash & stretch impulse on attacks, dashes, or teleports.
	_squash_pulse = 1.0


func _apply_phase_color() -> void:
	if is_dying or _is_dying:
		return
	super._apply_phase_color()


func _on_game_phase_changed(new_phase: GameState.Phase) -> void:
	if is_dying or _is_dying:
		return
	super._on_game_phase_changed(new_phase)


func _on_disguise_stripped_changed(is_stripped: bool) -> void:
	if is_dying or _is_dying:
		return
	super._on_disguise_stripped_changed(is_stripped)


func _on_hp_changed(current: float, maximum: float) -> void:
	super._on_hp_changed(current, maximum)
	boss_hp_changed.emit(current, maximum)
	GameState.boss_hp_updated.emit(current, maximum)

	if not is_phase_two and current > 0.0 and current < maximum * 0.5:
		is_phase_two = true
		_enter_phase_two()


func _get_immune_hint_y_offset() -> float:
	return -38.0


func _on_died() -> void:
	if is_dying or _is_dying:
		return

	is_dying = true
	_is_dying = true
	_immune_hit_streak = 0
	if is_in_group("enemies"):
		remove_from_group("enemies")
	if is_in_group("bosses"):
		remove_from_group("bosses")
	if _base_emote_sprite != null and is_instance_valid(_base_emote_sprite):
		_base_emote_sprite.visible = false
	velocity = Vector2.ZERO
	GameState.record_enemy_defeated()
	GameState.request_camera_shake(8.0)
	AudioManager.play_sfx("boss_death", 1.0, 2.0)

	collision_layer = 0
	collision_mask = 0
	var body_col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_col != null:
		body_col.set_deferred("disabled", true)

	var hurtbox: Area2D = get_node_or_null("Hurtbox") as Area2D
	if hurtbox != null:
		hurtbox.collision_layer = 0
		hurtbox.collision_mask = 0
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
		var hurt_col: CollisionShape2D = hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if hurt_col != null:
			hurt_col.set_deferred("disabled", true)

	if health_component != null:
		health_component.cancel_flash()

	BulletPool.clear_all_enemy_bullets()
	_on_death_started()

	_death_elapsed = 0.0
	_death_explosion_timer = 0.0
	_death_flash_timer = 0.0
	_death_flash_white = true
	_death_explosion_index = 0
	_death_finished = false
	_death_origin_pos = global_position
	_death_base_scale = scale

	if _sprite != null:
		_sprite.position = Vector2.ZERO
		_sprite.scale = _base_sprite_scale
		_sprite.modulate = Color.WHITE
	if _fallback_poly != null:
		_fallback_poly.modulate = Color.WHITE
	modulate = Color(2.6, 2.6, 2.6, 1.0)


func _process(delta: float) -> void:
	if not is_dying or _death_finished:
		return

	_death_elapsed += delta

	if _death_elapsed < DEATH_DURATION - 0.04:
		_death_explosion_timer -= delta
		if _death_explosion_timer <= 0.0:
			_death_explosion_timer += DEATH_EXPLOSION_INTERVAL
			_spawn_death_explosion()
			_trigger_camera_shake(3.5, 0.14)

	_update_camera_shake(delta)

	var current_alpha: float = 1.0
	var jitter_mult: float = 1.0
	if _death_elapsed >= DEATH_SHRINK_START:
		var shrink_t: float = clampf(
			(_death_elapsed - DEATH_SHRINK_START) / (DEATH_DURATION - DEATH_SHRINK_START),
			0.0,
			1.0
		)
		scale = _death_base_scale.lerp(Vector2.ZERO, shrink_t * shrink_t)
		current_alpha = lerpf(1.0, 0.0, shrink_t)
		jitter_mult = 1.0 - shrink_t

	var jitter_amp: float = lerpf(2.5, 5.0, clampf(_death_elapsed / DEATH_SHRINK_START, 0.0, 1.0)) * jitter_mult
	global_position = _death_origin_pos + Vector2(
		randf_range(-jitter_amp, jitter_amp),
		randf_range(-jitter_amp, jitter_amp)
	)

	_death_flash_timer -= delta
	if _death_flash_timer <= 0.0:
		_death_flash_timer += DEATH_FLASH_INTERVAL
		_death_flash_white = not _death_flash_white

	modulate = (
		Color(2.6, 2.6, 2.6, current_alpha)
		if _death_flash_white
		else Color(2.2, 0.18, 0.28, current_alpha)
	)

	if _death_elapsed >= DEATH_DURATION:
		_finish_death_sequence()


func _spawn_death_explosion() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var use_magic: bool = (_death_explosion_index % 2 == 1)
	_death_explosion_index += 1

	var fx := Sprite2D.new()
	fx.texture = FX_MAGIC_ORANGE_TEX if use_magic else FX_SMOKE_TEX
	var frame_count: int = 4 if use_magic else 6
	fx.hframes = frame_count
	fx.vframes = 1
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.z_index = 12
	fx.z_as_relative = false
	fx.global_position = _death_origin_pos + Vector2(randf_range(-22.0, 22.0), randf_range(-20.0, 20.0))

	var base_fx_scale: float = randf_range(0.9, 1.35)
	fx.scale = Vector2(base_fx_scale, base_fx_scale)
	fx.modulate = (
		Color(1.5, 0.72, 0.35, 1.0)
		if use_magic
		else Color(1.4, 0.65, 0.55, 0.95)
	)
	parent_node.add_child(fx)

	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_method(
		func(v: float) -> void:
			if is_instance_valid(fx):
				fx.frame = clampi(int(v), 0, frame_count - 1),
		0.0,
		float(frame_count),
		0.34
	)
	tween.tween_property(fx, "scale", Vector2(base_fx_scale * 1.25, base_fx_scale * 1.25), 0.34)
	tween.tween_property(fx, "modulate:a", 0.0, 0.18).set_delay(0.16)
	tween.chain().tween_callback(fx.queue_free)


func _trigger_camera_shake(amplitude: float, _duration: float) -> void:
	GameState.request_camera_shake(clampf(amplitude * 1.4, 2.0, 8.0))


func _update_camera_shake(_delta: float) -> void:
	pass


func _reset_camera_shake() -> void:
	_shake_timer = 0.0
	_active_shake_camera = null


func _finish_death_sequence() -> void:
	if _death_finished:
		return
	_death_finished = true
	AudioManager.play_boss_victory()
	_reset_camera_shake()
	global_position = _death_origin_pos
	scale = Vector2.ZERO
	modulate.a = 0.0
	_emit_boss_ended()
	boss_defeated.emit()
	enemy_died.emit(self)
	queue_free()


func _exit_tree() -> void:
	_reset_camera_shake()
	_emit_boss_ended()


func has_live_minions(list: Array[Node2D]) -> bool:
	for minion: Node2D in list:
		if is_instance_valid(minion) and not minion.is_queued_for_deletion():
			if not minion.get("is_dying") and not minion.get("_is_dying"):
				return true
	return false


func _emit_boss_ended() -> void:
	if _boss_ended_emitted:
		return
	_boss_ended_emitted = true
	GameState.boss_ended.emit()
