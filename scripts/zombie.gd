extends CharacterBody2D
## Zumbi comum — patrulha, percebe a Luna (pausa de alerta), persegue com
## os braços estendidos e ataca com as garras. Reage ao dano com flash,
## recuo e breve pausa. Hurtbox cobre o corpo inteiro desenhado,
## incluindo a cabeça, para a bala acertar onde o jogador mira.
## Ao morrer solta essência e, se a pistola já foi desbloqueada,
## 60% de chance de caixa de munição (+12).

const SPEED_PATROL := 45.0
const SPEED_CHASE := 105.0
const DETECT_RANGE := 350.0
const ATTACK_RANGE := 82.0
const ATTACK_COOLDOWN := 1.1
const ATTACK_WINDUP := 0.28
const ATTACK_DAMAGE := 10
const GRAVITY := 2000.0
const ALERT_TIME := 0.35
const STAGGER_TIME := 0.22

signal died

var health := 30
var spawn_x := 0.0
var patrol_dir := 1
var attack_timer := 0.0
var attack_windup_timer := -1.0
var flash_timer := 0.0
var stagger_timer := 0.0
var stun_timer := 0.0
var _stars: CPUParticles2D
var alert_timer := 0.0
var aggro := false
var dead := false
var player: Node2D = null
var speed_factor := 1.0
var bob_time := 0.0
var hurtbox: Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

const EssenceScript := preload("res://scripts/essence.gd")
const AmmoDropScript := preload("res://scripts/ammo_drop.gd")
const AMMO_DROP_CHANCE := 0.6
const AMMO_DROP_AMOUNT := 12
var drop_roll_override := -1.0  # testes: >=0 força o sorteio do drop


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	spawn_x = global_position.x
	player = get_tree().get_first_node_in_group("player")
	# Cada zumbi anda num ritmo próprio (menos robótico).
	speed_factor = randf_range(0.85, 1.2)
	bob_time = randf() * TAU
	_build_hurtbox()
	_build_stars()
	_build_sprite_frames()
	sprite.speed_scale = speed_factor
	sprite.play("walk")


func _build_hurtbox() -> void:
	# Área de dano separada do corpo físico: cobre do topo da cabeça
	# (sprite exibido tem ~176px de altura) até os pés e a largura do
	# corpo com os braços estendidos. Antes a cápsula física tinha só
	# 96px e a magia passava por cima da cabeça sem acertar.
	hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 32
	hurtbox.collision_mask = 0
	hurtbox.add_to_group("enemy_hurtbox")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(88, 178)
	shape.shape = rect
	shape.position = Vector2(2, -89)
	hurtbox.add_child(shape)
	add_child(hurtbox)


func _build_stars() -> void:
	# Estrelas do atordoamento (parry da Luna), por código.
	_stars = CPUParticles2D.new()
	_stars.position = Vector2(0, -196)
	_stars.z_index = 6
	_stars.amount = 12
	_stars.lifetime = 0.7
	_stars.direction = Vector2(0, -1)
	_stars.spread = 180.0
	_stars.initial_velocity_min = 25.0
	_stars.initial_velocity_max = 65.0
	_stars.gravity = Vector2.ZERO
	_stars.scale_amount_min = 2.0
	_stars.scale_amount_max = 4.0
	_stars.color = Color(1.0, 0.9, 0.35)
	_stars.emitting = false
	add_child(_stars)


func apply_stun(duration: float) -> void:
	if dead:
		return
	stun_timer = maxf(stun_timer, duration)
	attack_windup_timer = -1.0
	velocity.x = 0.0
	sprite.modulate = Color(0.85, 0.9, 1.15)


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 9.0)
	frames.set_animation_loop("walk", true)
	for i in 8:
		frames.add_frame("walk", load("res://assets/sprites/zumbi_walk_%d.png" % i))
	frames.add_animation("attack")
	frames.set_animation_speed("attack", 11.0)
	frames.set_animation_loop("attack", false)
	for i in 4:
		frames.add_frame("attack", load("res://assets/sprites/zumbi_attack_%d.png" % i))
	sprite.sprite_frames = frames


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_timer -= delta
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 980.0)
	else:
		velocity.y = 0.0

	# Atordoado (parry): parado, com estrelas, sem atacar.
	if _stars:
		_stars.emitting = stun_timer > 0.0
	if stun_timer > 0.0:
		stun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if stun_timer <= 0.0 and flash_timer <= 0.0:
			sprite.modulate = Color.WHITE
		move_and_slide()
		return

	# Recuo ao tomar dano: pausa breve sendo empurrado para trás.
	if stagger_timer > 0.0:
		stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		return

	var move_dir := 0.0
	var speed := SPEED_PATROL * speed_factor
	var attacking := false
	if is_instance_valid(player):
		var dist := global_position.distance_to(player.global_position)
		var dx: float = player.global_position.x - global_position.x
		if not aggro and dist <= DETECT_RANGE:
			# Percebeu a Luna: para, olha para ela e só então persegue.
			aggro = true
			alert_timer = ALERT_TIME
			_face(signf(dx))
			sprite.modulate = Color(1.6, 1.4, 0.7)
		if alert_timer > 0.0:
			alert_timer -= delta
			if alert_timer <= 0.0 and flash_timer <= 0.0:
				sprite.modulate = Color.WHITE
		elif aggro and dist <= ATTACK_RANGE and absf(player.global_position.y - global_position.y) < 100.0:
			attacking = true
			_face(signf(dx))
			if attack_timer <= 0.0 and attack_windup_timer < 0.0:
				attack_timer = ATTACK_COOLDOWN
				attack_windup_timer = ATTACK_WINDUP
				sprite.play("attack")
		elif aggro:
			move_dir = signf(dx)
			speed = SPEED_CHASE * speed_factor
		else:
			move_dir = _patrol()
	else:
		move_dir = _patrol()

	# O golpe só acerta no fim do movimento de ataque, se a Luna
	# ainda estiver ao alcance (dá chance de escapar com dash/pulo).
	if attack_windup_timer >= 0.0:
		attack_windup_timer -= delta
		if attack_windup_timer < 0.0 and is_instance_valid(player):
			var dist := global_position.distance_to(player.global_position)
			if dist <= ATTACK_RANGE + 26.0 and absf(player.global_position.y - global_position.y) < 110.0:
				if player.has_method("take_damage"):
					player.take_damage(ATTACK_DAMAGE, global_position, self)

	if move_dir != 0.0:
		_face(move_dir)
		velocity.x = move_dir * speed
		if sprite.animation != "walk" or not sprite.is_playing():
			sprite.play("walk")
		# Balanço do corpo ao andar, no ritmo dos passos.
		bob_time += delta * 9.0 * speed_factor
		sprite.position.y = -88.0 + sin(bob_time) * 3.0
		sprite.rotation = sin(bob_time * 0.5) * 0.035
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		if not attacking and attack_windup_timer < 0.0:
			# Parado de alerta: respiração pesada, leve balanço.
			bob_time += delta * 2.4
			sprite.position.y = -88.0 + sin(bob_time) * 1.6
			sprite.rotation = sin(bob_time * 0.5) * 0.02
	move_and_slide()


func _patrol() -> float:
	if global_position.x > spawn_x + 90.0:
		patrol_dir = -1
	elif global_position.x < spawn_x - 90.0:
		patrol_dir = 1
	return float(patrol_dir)


func _face(dir: float) -> void:
	if dir != 0.0:
		sprite.flip_h = dir < 0.0


func take_damage(amount: int, direction: Vector2) -> void:
	if dead:
		return
	health -= amount
	aggro = true
	flash_timer = 0.16
	stagger_timer = STAGGER_TIME
	sprite.modulate = Color(2.5, 0.6, 0.6)
	velocity.x = direction.x * 260.0
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	died.emit()
	collision_layer = 0
	collision_mask = 0
	if hurtbox:
		hurtbox.collision_layer = 0
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	sprite.modulate = Color(0.7, 0.7, 0.7, 0.9)
	var essence := Area2D.new()
	essence.set_script(EssenceScript)
	essence.global_position = global_position + Vector2(0, -60)
	get_parent().add_child(essence)
	# Munição só dropa depois que a pistola foi desbloqueada.
	if is_instance_valid(player) and player.get("has_pistol"):
		var roll := drop_roll_override if drop_roll_override >= 0.0 else randf()
		if roll < AMMO_DROP_CHANCE:
			var drop := Node2D.new()
			drop.set_script(AmmoDropScript)
			drop.amount = AMMO_DROP_AMOUNT
			drop.global_position = global_position + Vector2(26, -34)
			get_parent().add_child(drop)
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", -PI / 2.0 * (1.0 if sprite.flip_h else -1.0), 0.45)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.7)
	tween.tween_callback(queue_free)
