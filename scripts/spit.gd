extends Node2D
## Cuspe do zumbi cuspidor: projétil verde em arco até a posição da
## Luna no momento do disparo. Dano ao encostar nela; impacto no chão.

var velocity := Vector2.ZERO
var damage := 8
var life := 2.2
var _done := false
var _frame_timer := 0.0
var _sprite: Sprite2D

const GRAVITY := 620.0
const FLIGHT_TIME := 0.85


func _ready() -> void:
	add_to_group("spit")
	z_index = 7
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/efeitos/zumbis/zumbi_fx_cuspe_voo_00.png")
	_sprite.scale = Vector2.ONE * 0.42
	add_child(_sprite)


func launch(target: Vector2, p_damage: int) -> void:
	damage = p_damage
	# Arco balístico simples: chega ao alvo em FLIGHT_TIME.
	var delta := target - global_position
	velocity = Vector2(delta.x / FLIGHT_TIME,
		delta.y / FLIGHT_TIME - 0.5 * GRAVITY * FLIGHT_TIME)


func _physics_process(delta: float) -> void:
	if _done:
		return
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	velocity.y += GRAVITY * delta
	global_position += velocity * delta
	rotation = velocity.angle()
	_frame_timer -= delta
	if _frame_timer <= 0.0:
		_frame_timer = 0.12
		var current := _sprite.texture.resource_path
		_sprite.texture = load("res://assets/efeitos/zumbis/zumbi_fx_cuspe_voo_%s.png"
			% ("01" if current.ends_with("_00.png") else "00"))
	var player := get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) and not player.get("dead"):
		var center: Vector2 = player.global_position + Vector2(0, -92)
		if global_position.distance_to(center) <= 42.0:
			_done = true
			player.take_damage(damage, global_position - velocity.normalized() * 10.0)
			_impact()
			return
	if global_position.y >= 642.0:
		_done = true
		global_position.y = 640.0
		_impact()


func _impact() -> void:
	Audio.play("zumbi_cuspidor_cuspe_impacto", global_position)
	rotation = 0.0
	_sprite.texture = load("res://assets/efeitos/zumbis/zumbi_fx_cuspe_impacto_01.png")
	_sprite.scale = Vector2.ONE * 0.4
	_sprite.position = Vector2(0, -60)
	get_tree().create_timer(0.35).timeout.connect(queue_free)
