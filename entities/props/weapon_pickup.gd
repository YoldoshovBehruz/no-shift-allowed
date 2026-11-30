class_name WeaponPickup
extends Area2D
## Interactive "Камертон Сдвига" weapon pickup placed on the Act 0 starting trail.

signal picked_up

const BASE_WEAPON_Y: float = -10.0
const BOB_AMPLITUDE: float = 2.5
const BOB_SPEED: float = 4.0

var _anim_time: float = 0.0
var _is_collected: bool = false

@onready var _shadow: Sprite2D = $Shadow
@onready var _halo: Sprite2D = $Halo
@onready var _weapon_sprite: Sprite2D = $WeaponSprite
@onready var _sparkles: CPUParticles2D = $Sparkles
@onready var _hint_label: Label = $HintLabel


func _ready() -> void:
	z_index = 4
	_shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sparkles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hint_label.text = GameState.tc("weapon_pickup_hint")

	area_entered.connect(_on_area_entered)
	GameState.language_changed.connect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	if is_instance_valid(_hint_label):
		_hint_label.text = GameState.tc("weapon_pickup_hint")


func _process(delta: float) -> void:
	if _is_collected:
		return
	_anim_time += delta
	var bob: float = sin(_anim_time * BOB_SPEED)
	_weapon_sprite.position.y = BASE_WEAPON_Y + bob * BOB_AMPLITUDE
	_shadow.modulate.a = lerpf(0.45, 0.6, 0.5 - 0.5 * bob)

	_halo.rotation += 2.2 * delta
	_halo.frame = int(_anim_time * 8.0) % 4
	var glow: float = 0.5 + 0.5 * sin(_anim_time * 3.5)
	_halo.modulate = Color(0.55, 1.15, 1.35, lerpf(0.42, 0.78, glow))
	_weapon_sprite.modulate = Color(
		lerpf(0.95, 1.25, glow),
		lerpf(1.05, 1.32, glow),
		lerpf(1.1, 1.4, glow),
		1.0
	)


func _on_area_entered(area: Area2D) -> void:
	if _is_collected or area == null:
		return
	var parent_node: Node = area.get_parent()
	if parent_node == null or not parent_node.is_in_group("player"):
		return

	_is_collected = true
	set_deferred("monitoring", false)
	GameState.grant_weapon()
	AudioManager.play_sfx("weapon_pickup", 1.0, 1.0)
	_spawn_pickup_flash()
	picked_up.emit()
	queue_free()


func _spawn_pickup_flash() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var ring := Line2D.new()
	ring.width = 2.0
	ring.default_color = Color(0.55, 0.95, 1.0, 0.95)
	ring.closed = true
	ring.global_position = global_position + Vector2(0.0, BASE_WEAPON_Y)
	ring.z_index = 12
	ring.z_as_relative = false
	var pts := PackedVector2Array()
	for i: int in range(18):
		var a: float = (TAU / 18.0) * float(i)
		pts.append(Vector2(cos(a), sin(a)) * 8.0)
	ring.points = pts
	parent_node.add_child(ring)

	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(4.2, 4.2), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.28)
	tween.chain().tween_callback(ring.queue_free)
