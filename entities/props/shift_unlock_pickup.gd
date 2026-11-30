class_name ShiftUnlockPickup
extends Area2D
## Glowing [ ] Seal dropped by Капитан Заставы in Act 0 Room 4/4. Unlocks phase shifting & CAPS BURST.

signal picked_up

const BASE_SEAL_Y: float = -12.0
const BOB_AMPLITUDE: float = 3.0
const BOB_SPEED: float = 4.2

var _anim_time: float = 0.0
var _is_collected: bool = false

@onready var _shadow: Sprite2D = $Shadow
@onready var _magic_ring: Sprite2D = $MagicRing
@onready var _seal_sprite: Sprite2D = $SealSprite
@onready var _sparkles: CPUParticles2D = $Sparkles
@onready var _seal_label: Label = $SealLabel


func _ready() -> void:
	z_index = 5
	_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_magic_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sparkles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_label.text = GameState.censor_text("SHIFT")

	area_entered.connect(_on_area_entered)

	scale = Vector2(0.15, 0.15)
	modulate.a = 0.0
	var spawn_tween: Tween = create_tween()
	spawn_tween.set_parallel(true)
	spawn_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tween.tween_property(self, "modulate:a", 1.0, 0.25)


func _process(delta: float) -> void:
	if _is_collected:
		return
	_anim_time += delta
	var bob: float = sin(_anim_time * BOB_SPEED)
	_seal_sprite.position.y = BASE_SEAL_Y + bob * BOB_AMPLITUDE
	_seal_label.position.y = -35.0 + bob * BOB_AMPLITUDE
	_shadow.modulate.a = lerpf(0.45, 0.62, 0.5 - 0.5 * bob)

	_magic_ring.rotation -= 2.8 * delta
	_magic_ring.frame = int(_anim_time * 9.0) % 4
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 4.5)
	_magic_ring.modulate = Color(1.35, 0.55, 1.15, 0.9).lerp(Color(0.55, 1.25, 1.45, 0.95), pulse)
	_seal_sprite.modulate = Color(1.2, 1.05, 1.4, 1.0).lerp(Color(0.85, 1.35, 1.45, 1.0), pulse)


func _on_area_entered(area: Area2D) -> void:
	if _is_collected or area == null:
		return
	var parent_node: Node = area.get_parent()
	if parent_node == null or not parent_node.is_in_group("player"):
		return

	_is_collected = true
	set_deferred("monitoring", false)
	GameState.unlock_shift_ability()
	AudioManager.play_sfx("shift_unlock", 1.0, 2.0)
	AudioManager.play_sfx("phase_switch", 1.15, 0.0)
	_spawn_unlock_burst()
	picked_up.emit()
	queue_free()


func _spawn_unlock_burst() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var ring := Line2D.new()
	ring.width = 2.5
	ring.default_color = Color(1.0, 0.85, 0.95, 1.0)
	ring.closed = true
	ring.global_position = global_position + Vector2(0.0, BASE_SEAL_Y)
	ring.z_index = 14
	ring.z_as_relative = false
	var pts := PackedVector2Array()
	for i: int in range(24):
		var a: float = (TAU / 24.0) * float(i)
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	ring.points = pts
	parent_node.add_child(ring)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(12.0, 12.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(ring.queue_free)
