extends CharacterBody2D
## Luna — movimentação precisa estilo Celeste + arsenal completo.
## 25 animações desarmadas por tabela + 7 armas do pacote Arsenal
## (sprites da Luna armada, arma desenhada no corpo — SEM overlay
## por código; a pistola desenhada foi rejeitada e removida).
## Teclas 1=desarmada, 2-8=armas na ordem do pacote, roda do mouse
## cicla; clique atira mirando no mouse (pose aim_* de 5 direções),
## F = soco/chute (poses armadas do pacote), R recarrega.
## Pacote Mundo (15/12/2026): climb, swim, block, parry, stun,
## interact, victory e crouch_walk armados (arma guardada no corpo)
## para as 7 armas — 168 poses, timings do animacoes.json.
## Submetralhadora não tem fire_* no pacote: usa aim_* + clarão.

signal died
signal victory_started
signal interacted(node)
signal notify(text)

const SPEED := 340.0
const WALK_SPEED := 140.0
const CROUCH_SPEED := 110.0
const BLOCK_SPEED := 90.0
const CLIMB_SPEED := 175.0
const SWIM_SPEED := 205.0
const ACCELERATION := 2600.0
const DECELERATION := 3000.0
const AIR_ACCELERATION := 1800.0
const JUMP_VELOCITY := -720.0
const JUMP_CUT_MULTIPLIER := 0.45
const GRAVITY_RISE := 1600.0
const GRAVITY_FALL := 2400.0
const MAX_FALL_SPEED := 980.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER_TIME := 0.10
const DASH_SPEED := 720.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45

const MAX_HEALTH := 100
# Arsenal: 7 armas em baús (ordem/números em weapon_data.gd).
const WeaponData := preload("res://scripts/weapon_data.gd")
const INVINCIBLE_TIME := 0.8
const PARRY_WINDOW := 0.18
const BLOCK_DAMAGE_FACTOR := 0.30  # defender reduz 70% do dano
const STUN_TIME := 1.2
const STUN_DAMAGE := 25  # dano único >= 25 atordoa (zumbi causa 10: não)
const STUN_FALL_DISTANCE := 420.0  # ou queda livre maior que 420px
const LAND_TIME := 0.35
const INTERACT_TIME := 0.80
const INTERACT_ESSENCE := 5
const VICTORY_TIME := 2.0

# Combo soco -> soco -> chute (clique esquerdo, sem mana).
const COMBO_DAMAGE := [8, 8, 14]
const COMBO_KNOCKBACK := [1.1, 1.1, 2.4]
const COMBO_RANGE := [118.0, 118.0, 138.0]
const ATTACK_DURATION := 0.50  # 30 quadros a 60fps
const ATTACK_IMPACT_TIME := 0.18
const COMBO_WINDOW := 0.55
const MELEE_HEIGHT := 118.0

# Tabela de animações do pacote da Luna feito pelo ChatGPT (15/12/2026):
# nome -> [quadros, loop, duração de cada pose em quadros de render a 60fps].
# block/crouch são one-shot e o código repete o trecho de
# sustentação (poses 2-3) enquanto a tecla estiver segurada.
const ANIMATIONS := {
	"idle": [6, true, [10.0, 10.0, 10.0, 10.0, 10.0, 10.0]],
	"walk": [8, true, [7.0, 7.0, 7.0, 7.0, 7.0, 7.0, 7.0, 7.0]],
	"run": [8, true, [4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]],
	"jump": [4, false, [4.0, 7.0, 9.0, 12.0]],
	"fall": [4, false, [5.0, 7.0, 9.0, 11.0]],
	"land": [4, false, [4.0, 5.0, 6.0, 6.0]],
	"dash": [4, false, [4.0, 5.0, 8.0, 7.0]],
	"crouch": [4, false, [4.0, 5.0, 10.0, 11.0]],
	"crouch_walk": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"climb": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"swim": [4, true, [15.0, 15.0, 15.0, 15.0]],
	"punch": [6, false, [5.0, 5.0, 3.0, 3.0, 6.0, 8.0]],
	"kick": [6, false, [5.0, 5.0, 5.0, 3.0, 5.0, 7.0]],
	"cast": [4, false, [3.0, 3.0, 3.0, 3.0]],
	"shoot": [4, false, [3.0, 3.0, 3.0, 3.0]],
	"charge": [4, false, [9.0, 9.0, 21.0, 21.0]],
	"reload": [4, false, [6.0, 7.0, 10.0, 7.0]],
	"block": [4, false, [4.0, 5.0, 10.0, 11.0]],
	"parry": [4, false, [3.0, 4.0, 4.0, 7.0]],
	"hurt": [4, false, [3.0, 8.0, 10.0, 11.0]],
	"stun": [4, true, [14.0, 14.0, 14.0, 14.0]],
	"death": [4, false, [9.0, 12.0, 15.0, 24.0]],
	"revive": [4, false, [10.0, 15.0, 17.0, 18.0]],
	"interact": [4, false, [9.0, 12.0, 15.0, 12.0]],
	"victory": [4, false, [15.0, 25.0, 50.0, 30.0]],
}

const AIM_LIMIT_RAD := 1.40  # mira até ~80° da horizontal (poses cima/baixo)
const AIM_HOLD_TIME := 0.65  # segura a pose de mira após atirar
# Direção (facing) com histerese: a mira só vira a Luna quando o
# mouse passa claramente do outro lado dela (zona morta em px em
# torno do eixo) e há um tempo mínimo entre flips. Sem isso, cruzar
# o eixo rápido alternava flip_h a cada frame e ela parecia girar
# em loop (bug reportado em 15/12/2026).
const AIM_FLIP_DEADZONE := 56.0  # px além do eixo para virar pela mira
const FLIP_MIN_INTERVAL := 0.12  # s mínimos entre flips pela mira

const BulletScript := preload("res://scripts/bullet.gd")
const CasingScript := preload("res://scripts/casing.gd")

var health := MAX_HEALTH
var max_health := MAX_HEALTH  # melhoria de vida aumenta
var essence := 0
var money := 0  # dinheiro do jogo (moeda da loja)
var bandages := 1
var kits := 0
var mag_bonus := 0  # melhoria de pente
var damage_bonus := 0  # melhoria de dano
# Armas: 0 = desarmada, 1-7 = WeaponData.ORDER. Munição por arma.
var unlocked: Array[bool] = [false, false, false, false, false, false, false, false]
var mags: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var reserves: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var current_weapon := 0
var visual_weapon := 0  # arma cujos sprites estão na tela (holster)
var has_pistol: bool:
	get: return unlocked[1]
# Compatibilidade (testes/HUD antigos): pente/reserva da arma atual
# (ou da pistola, se desarmada).
var ammo_mag: int:
	get: return mags[current_weapon if current_weapon > 0 else 1]
	set(v): mags[current_weapon if current_weapon > 0 else 1] = v
var ammo_reserve: int:
	get: return reserves[current_weapon if current_weapon > 0 else 1]
	set(v): reserves[current_weapon if current_weapon > 0 else 1] = v
var aim_override := Vector2.ZERO  # testes/vídeo: direção fixa de mira
var aim_point_override := Vector2.INF  # testes/vídeo: ponto global da mira
var facing := 1
var _flip_cooldown := 0.0
var dead := false

# Regiões da fase (main.gd confirma os mesmos valores).
var ladder_rect := Rect2(596, 520, 48, 120)  # escada ativa (Fase 1)
var water_rect := Rect2(1305, 652, 140, 208)  # água ativa (Fase 1)
# Todas as escadas/águas da fase (main.gd preenche; Fase 2 tem 3
# escadas). ladder_rect/water_rect guardam a região ativa atual.
var ladder_rects: Array = [ladder_rect]
var water_rects: Array = [water_rect]

# Estados/mecânicas (expostos para testes).
var crouching := false
var attack_crouched := false
var laser_enabled := true
var _laser: Line2D
var _laser_dot: Polygon2D
var _laser_cfg_timer := 0.0
var laser_end_global := Vector2.ZERO
var climbing := false
var in_water := false
var submerged := false
var blocking := false
var parry_window_timer := 0.0
var stun_timer := 0.0
var revive_timer := 0.0
var hurt_timer := 0.0
var land_timer := 0.0
var reload_timer := 0.0
var interact_timer := 0.0
var victory_timer := 0.0
var last_bullet: Node2D = null
var last_shot_damage := 0
var shots_fired := 0
var dry_fires := 0

var fire_timer := 0.0
var attack_timer := 0.0
var attack_elapsed := 0.0
var combo_index := 0
var combo_window_timer := 0.0
var attack_buffered := false
var attack_hit_done := true
var invincible_timer := 0.0

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var _was_on_floor := false
var _squash := 0.0
var _air_peak_y := 0.0
var _shoot_anim_timer := 0.0
var _fire_state := ""
var _dry_anim_timer := 0.0
var _equip_anim_timer := 0.0
var _equip_anim := ""
var _reload_weapon := 0
var _loaded_weapons := {}
var _aim_hold_timer := 0.0
var _parry_timer := 0.0
var _reload_pending := false
var _dry_msg_timer := 0.0
var _interact_pending := false
var _pending_chest: Node = null
var _ghost_timer := 0.0
var _water_exit_cooldown := 0.0
var _was_blocking := false
var _can_cut_jump := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _capsule: CapsuleShape2D
var _stars: CPUParticles2D


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	# Duplica a cápsula para agachar sem mexer no recurso da cena.
	_capsule = (collision_shape.shape as CapsuleShape2D).duplicate()
	collision_shape.shape = _capsule
	_build_sprite_frames()
	_build_particles()
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.play("idle")
	_air_peak_y = global_position.y


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name in ANIMATIONS:
		var spec: Array = ANIMATIONS[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, 60.0)
		frames.set_animation_loop(anim_name, bool(spec[1]))
		var holds: Array = spec[2]
		for i in int(spec[0]):
			frames.add_frame(anim_name,
				load("res://assets/sprites/luna_%s_%d.png" % [anim_name, i]),
				float(holds[i]))
	sprite.sprite_frames = frames


func weapon_key(id: int) -> String:
	return WeaponData.ORDER[id - 1] if id >= 1 and id <= 7 else ""


func weapon_stats(id: int) -> Dictionary:
	return WeaponData.STATS[weapon_key(id)] if id >= 1 else {}


func has_any_weapon() -> bool:
	for id in range(1, 8):
		if unlocked[id]:
			return true
	return false


# Complementos do Pacote Mundo: estado -> [loop, ticks60 por pose]
# (iguais nas 7 armas, conforme complementos/armas/*/animacoes.json).
const COMPLEMENT_ANIMATIONS := {
	"climb": [true, [20, 20, 20]],
	"swim": [true, [20, 20, 20]],
	"block": [false, [4, 5, 21]],
	"parry": [false, [4, 7, 7]],
	"stun": [true, [18, 19, 19]],
	"interact": [false, [12, 24, 12]],
	"victory": [false, [25, 55, 40]],
	"crouch_walk": [true, [20, 20, 20]],
}


func _ensure_weapon_frames(id: int) -> void:
	# Carrega os sprites armados da arma sob demanda (456 PNGs no
	# total; não vale travar a abertura carregando tudo).
	if id < 1 or _loaded_weapons.has(id):
		return
	_loaded_weapons[id] = true
	var key := weapon_key(id)
	var frames := sprite.sprite_frames
	for state in WeaponData.ANIMATIONS[key]:
		var spec: Array = WeaponData.ANIMATIONS[key][state]
		var anim_name: String = key + "__" + str(state)
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, 60.0)
		frames.set_animation_loop(anim_name, bool(spec[0]))
		for fr in spec[1]:
			frames.add_frame(anim_name, load(
				"res://assets/sprites/armas/%s/%s" % [key, fr[0]]),
				float(fr[1]))
	# Estados complementares (arma guardada) do Pacote Mundo.
	for state in COMPLEMENT_ANIMATIONS:
		var cspec: Array = COMPLEMENT_ANIMATIONS[state]
		var canim: String = key + "__" + str(state)
		if frames.has_animation(canim):
			continue
		frames.add_animation(canim)
		frames.set_animation_speed(canim, 60.0)
		frames.set_animation_loop(canim, bool(cspec[0]))
		for i in 3:
			frames.add_frame(canim, load(
				"res://assets/sprites/armas/%s/luna_%s_%s_%02d.png"
				% [key, key, state, i]), float(cspec[1][i]))


func _armed_anim(state: String) -> String:
	# Nome da animação armada, ou "" se o estado não tem arte armada.
	if visual_weapon < 1:
		return ""
	var key := weapon_key(visual_weapon)
	if WeaponData.ANIMATIONS[key].has(state) \
			or COMPLEMENT_ANIMATIONS.has(state):
		return key + "__" + state
	return ""


func _anim_duration(anim_name: String) -> float:
	var total := 0.0
	var frames := sprite.sprite_frames
	for i in frames.get_frame_count(anim_name):
		total += frames.get_frame_duration(anim_name, i)
	return total / 60.0


func _build_particles() -> void:
	_stars = CPUParticles2D.new()
	_stars.name = "StunStars"
	_stars.position = Vector2(0, -192)
	_stars.z_index = 6
	_stars.amount = 14
	_stars.lifetime = 0.7
	_stars.direction = Vector2(0, -1)
	_stars.spread = 180.0
	_stars.initial_velocity_min = 25.0
	_stars.initial_velocity_max = 70.0
	_stars.gravity = Vector2.ZERO
	_stars.scale_amount_min = 2.0
	_stars.scale_amount_max = 4.0
	_stars.color = Color(1.0, 0.9, 0.35)
	_stars.emitting = false
	add_child(_stars)



func _on_animation_finished() -> void:
	# Sustentação: repete só o trecho final enquanto segura a tecla.
	if (sprite.animation == "block"
			or sprite.animation.ends_with("__block")) and blocking:
		sprite.play(sprite.animation)
		sprite.frame = 2
	elif sprite.animation == "crouch" and crouching:
		sprite.play("crouch")
		sprite.frame = 2


func _control_locked() -> bool:
	return dead or revive_timer > 0.0 or stun_timer > 0.0 \
		or victory_timer > 0.0 or interact_timer > 0.0


func _mouse_global() -> Vector2:
	if aim_point_override.is_finite():
		return aim_point_override
	return get_global_mouse_position()


func _aim_offset_x() -> float:
	# Deslocamento horizontal da mira em relação ao eixo da Luna.
	if aim_override.length() > 0.01:
		return signf(aim_override.x) * 400.0
	return _mouse_global().x - global_position.x


func _request_facing(desired: int, force := false) -> void:
	# Único ponto que muda facing/flip_h. Flips pela mira respeitam
	# o tempo mínimo; movimento/dash (force) respondem na hora.
	if desired == 0 or desired == facing:
		return
	if not force and _flip_cooldown > 0.0:
		return
	facing = desired
	sprite.flip_h = facing < 0
	_flip_cooldown = FLIP_MIN_INTERVAL


func _face_toward_aim() -> void:
	# Histerese: dentro da zona morta em torno do eixo, mantém a
	# direção atual; só vira com o mouse claramente do outro lado.
	var offset := _aim_offset_x()
	if absf(offset) > AIM_FLIP_DEADZONE:
		_request_facing(1 if offset > 0.0 else -1)


func _update_facing(direction: float, locked: bool) -> void:
	# Autoridade única de direção, uma decisão por frame (antes,
	# movimento e mira brigavam e alternavam o flip a cada frame):
	# - mirando/atirando armada: a mira manda (com zona morta),
	#   mesmo andando — dá para recuar atirando sem girar;
	# - andando sem mirar: o movimento manda, resposta imediata;
	# - parada armada: vira para a mira com zona morta.
	if locked or blocking or climbing or in_water or dash_timer > 0.0:
		return
	var aiming := current_weapon > 0 and (_aim_hold_timer > 0.0
		or Input.is_action_pressed("attack"))
	if aiming:
		_face_toward_aim()
	elif direction != 0.0:
		_request_facing(1 if direction > 0.0 else -1, true)
	elif current_weapon > 0:
		_face_toward_aim()


func _physics_process(delta: float) -> void:
	_update_laser(delta)
	_update_environment(delta)
	_update_timers(delta)

	var locked := _control_locked()
	var direction := 0.0
	if not locked and not climbing:
		direction = Input.get_axis("move_left", "move_right")
	_update_facing(direction, locked)

	if is_on_floor() and not climbing and not in_water:
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer -= delta

	_handle_inputs(direction, locked)
	_update_blocking(locked)
	_update_crouch(locked)

	var fall_speed := velocity.y
	if climbing:
		_climb_move(delta)
	elif in_water and not dead:
		_swim_move(delta, direction, locked)
	elif dash_timer > 0.0:
		dash_timer -= delta
		velocity.x = float(facing) * DASH_SPEED
		velocity.y = 0.0
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.025
			_spawn_ghost()
	else:
		_normal_move(delta, direction, locked)

	move_and_slide()
	_update_audio_steps(delta, direction)
	_handle_landing(fall_speed)
	_update_animation(direction)
	_update_sprite_motion(delta)
	_update_modulate()
	_stars.emitting = stun_timer > 0.0


# ---------------- ambiente: escada e água ----------------

func _near_ladder() -> bool:
	for rect in ladder_rects:
		if absf(global_position.x - rect.get_center().x) <= 42.0 \
				and global_position.y >= rect.position.y - 8.0 \
				and global_position.y <= rect.position.y + rect.size.y + 8.0:
			ladder_rect = rect
			return true
	return false


func _update_environment(delta: float) -> void:
	_water_exit_cooldown -= delta
	var center := global_position + Vector2(0, -42)
	if not in_water and _water_exit_cooldown <= 0.0 and not climbing:
		for rect in water_rects:
			if center.x >= rect.position.x and center.x <= rect.position.x + rect.size.x \
					and global_position.y > rect.position.y + 24.0 \
					and center.y < rect.position.y + rect.size.y:
				water_rect = rect
				in_water = true
				velocity.y *= 0.35
				_cancel_attack()
				_cancel_reload()
				_spawn_splash()
				Audio.play("luna_mergulho", global_position)
				break
	elif in_water:
		if center.x < water_rect.position.x - 18.0 \
				or center.x > water_rect.position.x + water_rect.size.x + 18.0 \
				or center.y < water_rect.position.y - 52.0:
			in_water = false
			_water_exit_cooldown = 0.25
	submerged = in_water and center.y > water_rect.position.y + 30.0


func _set_climbing(value: bool) -> void:
	climbing = value
	# Na escada ela passa na frente da plataforma (sem colisão com o
	# mundo); ao sair, a colisão volta e ela pousa no topo/chão.
	collision_mask = 0 if value else 1
	if value:
		velocity = Vector2.ZERO
		_cancel_attack()
		_cancel_reload()


func _climb_move(delta: float) -> void:
	var axis := Input.get_axis("move_up", "move_down")
	if _control_locked():
		axis = 0.0
	var top := ladder_rect.position.y
	var bottom := ladder_rect.position.y + ladder_rect.size.y
	global_position.x = move_toward(global_position.x, ladder_rect.get_center().x, 260.0 * delta)
	velocity.x = 0.0
	velocity.y = axis * CLIMB_SPEED
	# Saídas: topo (pousa na plataforma) e chão.
	if axis < 0.0 and global_position.y + velocity.y * delta <= top:
		global_position.y = top
		velocity = Vector2.ZERO
		_set_climbing(false)
	elif axis > 0.0 and global_position.y + velocity.y * delta >= bottom:
		global_position.y = bottom
		velocity = Vector2.ZERO
		_set_climbing(false)


func _swim_move(delta: float, direction: float, locked: bool) -> void:
	var axis := 0.0 if locked else Input.get_axis("move_up", "move_down")
	velocity.x = move_toward(velocity.x, direction * SWIM_SPEED, 900.0 * delta)
	var target_y := axis * 215.0
	if axis == 0.0:
		# Flutua devagar até perto da superfície e fica boiando.
		var center_y := global_position.y - 42.0
		target_y = -55.0 if center_y > water_rect.position.y + 36.0 else 0.0
	velocity.y = move_toward(velocity.y, target_y, 760.0 * delta)
	velocity.y = clampf(velocity.y, -260.0, 260.0)


func _normal_move(delta: float, direction: float, locked: bool) -> void:
	var speed_cap := SPEED
	if crouching:
		speed_cap = CROUCH_SPEED
	elif blocking:
		speed_cap = BLOCK_SPEED
	elif reload_timer > 0.0:
		speed_cap = 170.0  # recarregando anda devagar
	elif Input.is_action_pressed("walk"):
		speed_cap = WALK_SPEED
	elif land_timer > 0.0:
		speed_cap = 170.0
	var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
	if attack_timer > 0.0 and is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * 0.55 * delta)
	elif direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed_cap, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)

	if not is_on_floor():
		var gravity := GRAVITY_RISE if velocity.y < 0.0 else GRAVITY_FALL
		if dead and in_water:
			gravity *= 0.25
		velocity.y = minf(velocity.y + gravity * delta, MAX_FALL_SPEED)
		_air_peak_y = minf(_air_peak_y, global_position.y)
	else:
		_air_peak_y = global_position.y

	# Pulo com coyote + buffer (preservado).
	if not locked and jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		_cancel_attack()
		land_timer = 0.0
		velocity.y = JUMP_VELOCITY
		Audio.play("luna_pulo", global_position)
		_can_cut_jump = true
		_squash = -0.18
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
	# Altura variável: soltar o botão corta o pulo.
	if Input.is_action_just_released("jump") and velocity.y < 0.0 \
			and _can_cut_jump and not in_water:
		velocity.y *= JUMP_CUT_MULTIPLIER
		_can_cut_jump = false
	if velocity.y >= 0.0:
		_can_cut_jump = false


func _handle_landing(fall_speed: float) -> void:
	if is_on_floor() and not _was_on_floor and not climbing and not in_water:
		var fall_distance := global_position.y - _air_peak_y
		if fall_speed > 260.0:
			_squash = clampf(fall_speed / 1400.0, 0.12, 0.3)
			Audio.play("luna_aterrissagem_pesada" if fall_speed > 650.0
				else "luna_aterrissagem_leve", global_position)
		if not dead and fall_distance > STUN_FALL_DISTANCE and fall_speed > 700.0:
			_apply_stun()
		elif not dead and fall_speed > 500.0:
			land_timer = LAND_TIME
			_play_state("land")
	_was_on_floor = is_on_floor()


# ---------------- inputs ----------------

func _handle_inputs(direction: float, locked: bool) -> void:
	# Pulo / escada / água: W/↑ perto da escada escala e na água sobe;
	# Espaço (jump sem move_up) pula, inclusive para sair da escada/água.
	if Input.is_action_just_pressed("jump") and not locked:
		var via_up := Input.is_action_pressed("move_up")
		if climbing:
			if not via_up:
				_set_climbing(false)
				velocity.y = -620.0
				velocity.x = direction * 220.0
		elif in_water:
			if not via_up:
				if global_position.y - 42.0 < water_rect.position.y + 70.0:
					in_water = false
					_water_exit_cooldown = 0.35
					velocity.y = -680.0
					Audio.play("luna_sair_agua", global_position)
				else:
					velocity.y = -270.0  # braçada para subir
		elif _near_ladder() and via_up:
			_set_climbing(true)
		else:
			jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		jump_buffer_timer -= get_physics_process_delta_time()
	if not locked and not climbing and not in_water and _near_ladder() \
			and Input.is_action_just_pressed("move_up"):
		jump_buffer_timer = 0.0
		_set_climbing(true)
	# Começar a descer a escada a partir da plataforma.
	if not locked and not climbing and not in_water and _near_ladder() \
			and Input.is_action_just_pressed("move_down") \
			and global_position.y < ladder_rect.position.y + ladder_rect.size.y - 4.0:
		_set_climbing(true)

	# Dash (Shift) com animação e rastro.
	if not locked and Input.is_action_just_pressed("dash") \
			and dash_cooldown_timer <= 0.0 and not climbing and not in_water \
			and not blocking:
		_cancel_attack()
		_cancel_reload()
		if direction != 0.0:
			_request_facing(1 if direction > 0.0 else -1, true)
		dash_timer = DASH_TIME
		dash_cooldown_timer = DASH_COOLDOWN
		Audio.play("luna_dash", global_position)
		_ghost_timer = 0.0
		_squash = -0.22
		_play_state("dash")

	# Trocar de arma: 1 = desarmada, 2-8 = armas (só desbloqueadas).
	if not locked:
		for n in range(1, 9):
			if Input.is_action_just_pressed("weapon_%d" % n):
				if n == 1 or unlocked[n - 1]:
					equip_weapon(n - 1)
				else:
					notify.emit("Arma não desbloqueada — procure o baú dela")
	# Clique esquerdo: desarmada = combo; armada = atirar no mouse
	# (automáticas disparam segurando; semiautomáticas, por clique).
	if not locked and not blocking and not climbing and not in_water:
		if current_weapon > 0:
			var auto: bool = weapon_stats(current_weapon)["auto"]
			if Input.is_action_just_pressed("attack") \
					or (auto and Input.is_action_pressed("attack")):
				try_fire()
		elif Input.is_action_just_pressed("attack"):
			if attack_timer > 0.0:
				attack_buffered = true
			else:
				_start_attack()
	# F = soco/chute mesmo armada (magia removida).
	if not locked and Input.is_action_just_pressed("melee_f") \
			and not blocking and not climbing and not in_water \
			and reload_timer <= 0.0:
		if attack_timer > 0.0:
			attack_buffered = true
		else:
			_start_attack()
	# Recarregar a arma atual (R).
	if not locked and Input.is_action_just_pressed("reload") \
			and not climbing and not in_water and not blocking:
		start_reload()
	# Interagir (E) com baú próximo.
	if not locked and Input.is_action_just_pressed("interact") \
			and is_on_floor() and not climbing and not in_water:
		var chest := _nearest_chest()
		if chest != null:
			interact_timer = INTERACT_TIME
			_interact_pending = true
			_pending_chest = chest
			velocity.x = 0.0
			_play_state("interact")

	# Vitória (debug, tecla V).
	if not locked and Input.is_action_just_pressed("victory_debug") \
			and is_on_floor() and not climbing and not in_water:
		play_victory()


func _unhandled_input(event: InputEvent) -> void:
	# Roda do mouse cicla desarmada + armas desbloqueadas.
	if event is InputEventMouseButton and event.pressed \
			and not _control_locked():
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_weapon(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_weapon(-1)


func cycle_weapon(step: int) -> void:
	var options := [0]
	for id in range(1, 8):
		if unlocked[id]:
			options.append(id)
	if options.size() < 2:
		return
	var idx := options.find(current_weapon)
	equip_weapon(options[(idx + step) % options.size()])


func _update_blocking(locked: bool) -> void:
	blocking = not locked and Input.is_action_pressed("block") \
		and is_on_floor() and not climbing and not in_water \
		and reload_timer <= 0.0
	if blocking and not _was_blocking:
		# Janela de parry começa ao apertar o botão direito.
		parry_window_timer = PARRY_WINDOW
		_cancel_attack()
	_was_blocking = blocking


func _update_crouch(locked: bool) -> void:
	var was_crouching := crouching
	crouching = not locked and is_on_floor() and not climbing and not in_water \
		and not blocking and (attack_timer <= 0.0 or attack_crouched) \
		and Input.is_action_pressed("crouch")
	if crouching != was_crouching and is_on_floor():
		Audio.play("luna_agachar" if crouching else "luna_levantar",
			global_position)
	# Hitbox/colisão menor agachada.
	var target_height := 48.0 if crouching else 84.0
	if absf(_capsule.height - target_height) > 0.1:
		_capsule.height = target_height
		collision_shape.position.y = -target_height / 2.0


func _nearest_chest() -> Node:
	var best: Node = null
	var best_dist := 95.0
	for chest in get_tree().get_nodes_in_group("chest"):
		if chest.has_meta("opened") and chest.get_meta("opened"):
			continue
		var dist: float = global_position.distance_to(chest.global_position)
		if dist < best_dist:
			best_dist = dist
			best = chest
	return best


# ---------------- timers ----------------

func _update_timers(delta: float) -> void:
	_flip_cooldown -= delta
	dash_cooldown_timer -= delta
	fire_timer -= delta
	_dry_msg_timer -= delta
	parry_window_timer -= delta
	hurt_timer -= delta
	stun_timer -= delta
	revive_timer -= delta
	land_timer -= delta
	victory_timer -= delta
	_parry_timer -= delta
	_shoot_anim_timer -= delta
	_dry_anim_timer -= delta
	if _equip_anim_timer > 0.0:
		_equip_anim_timer -= delta
		if _equip_anim_timer <= 0.0:
			visual_weapon = current_weapon
	_aim_hold_timer -= delta
	if invincible_timer > 0.0:
		invincible_timer -= delta
	combo_window_timer -= delta
	if combo_window_timer <= 0.0 and attack_timer <= 0.0:
		combo_index = 0
	if attack_timer > 0.0:
		attack_timer -= delta
		attack_elapsed += delta
		if not attack_hit_done and attack_elapsed >= ATTACK_IMPACT_TIME:
			attack_hit_done = true
			_apply_melee_hit()
		if attack_timer <= 0.0 and attack_buffered:
			attack_buffered = false
			_start_attack()

	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0 and _reload_pending:
			_reload_pending = false
			var mag_size: int = int(weapon_stats(_reload_weapon)["mag"]) + mag_bonus
			var need := mag_size - mags[_reload_weapon]
			var moved := mini(need, reserves[_reload_weapon])
			mags[_reload_weapon] += moved
			reserves[_reload_weapon] -= moved
			_spawn_impact(global_position + Vector2(float(facing) * 30.0, -104),
				Color(1.0, 0.85, 0.45))

	if interact_timer > 0.0:
		interact_timer -= delta
		if interact_timer <= 0.0 and _interact_pending:
			_interact_pending = false
			if is_instance_valid(_pending_chest):
				_apply_chest(_pending_chest)
				_pending_chest.set_meta("opened", true)
				interacted.emit(_pending_chest)
			_pending_chest = null


# ---------------- armas e combate ----------------

const UNARMED_ONLY := ["cast", "charge", "shoot"]


func _play_state(state: String) -> void:
	# Toca a versão armada do estado quando existe arte no pacote;
	# estados sem arte armada usam a Luna desarmada (documentado).
	if state in UNARMED_ONLY:
		sprite.play(state)
		return
	var armed := _armed_anim(state)
	sprite.play(armed if armed != "" else state)


func _aim_direction() -> Vector2:
	# Mira no mouse a partir do peito, até ~80° da horizontal: as
	# poses aim_cima/aim_baixo do pacote cobrem o vertical.
	var raw: Vector2
	if aim_override.length() > 0.01:
		raw = aim_override.normalized()
	else:
		# Origem fixa no peito: depender do facing realimentava o
		# flip quando o mouse cruzava o eixo da Luna.
		var origin := global_position + Vector2(0.0, -118.0)
		var to_mouse := _mouse_global() - origin
		if to_mouse.length() < 28.0:
			return Vector2(float(facing), 0)
		raw = to_mouse.normalized()
	var side := 1.0 if raw.x >= 0.0 else -1.0
	var ang := clampf(atan2(raw.y, absf(raw.x)),
		-AIM_LIMIT_RAD, AIM_LIMIT_RAD)
	return Vector2(side * cos(ang), sin(ang))


func _aim_state(dir: Vector2) -> String:
	# 5 direções visuais do pacote pelo ângulo da mira.
	var deg := rad_to_deg(atan2(dir.y, absf(dir.x)))
	if deg < -52.0:
		return "aim_cima"
	if deg < -18.0:
		return "aim_diagonal_cima"
	if deg <= 18.0:
		return "aim_horizontal"
	if deg <= 52.0:
		return "aim_diagonal_baixo"
	return "aim_baixo"


func _texture_point(src: Vector2) -> Vector2:
	# Ponto da textura 512x448 -> espaço local do jogador, seguindo
	# posição/escala/espelho atuais do sprite (pivô 256,400 nos pés).
	var rel := Vector2((src.x - 256.0) * sprite.scale.x,
		(src.y - 224.0) * sprite.scale.y)
	if sprite.flip_h:
		rel.x = -rel.x
	return sprite.position + rel.rotated(sprite.rotation)


func muzzle_global() -> Vector2:
	# Boca do cano da pose de mira atual (pontos_visuais do pacote).
	# flip sincronizado com a mira ANTES de calcular: sem isso o
	# clarão/bala nascia nas costas ao cruzar a direção.
	_face_toward_aim()
	sprite.flip_h = facing < 0
	var key := weapon_key(current_weapon)
	var state := _aim_state(_aim_direction())
	var pt: Vector2 = WeaponData.MUZZLE[key].get(state,
		WeaponData.MUZZLE[key]["aim_horizontal"])
	var out := global_position + _texture_point(pt)
	if crouching:
		out.y += 36.0  # pose agachada armada: cano mais baixo
	return out


func equip_weapon(which: int) -> void:
	if which > 0 and not unlocked[which]:
		return
	if current_weapon == which:
		return
	var old := current_weapon
	current_weapon = which
	_aim_hold_timer = 0.0
	_cancel_reload()
	if which > 0:
		_ensure_weapon_frames(which)
		visual_weapon = which
		_equip_anim = weapon_key(which) + "__draw"
		_equip_anim_timer = _anim_duration(_equip_anim)
		_face_toward_aim()
		Audio.play("arma_%s_sacar" % weapon_key(which), global_position)
		notify.emit("%s equipada — clique atira, R recarrega, F soco"
			% weapon_stats(which)["name"])
	else:
		# Guarda animada: sprites da arma antiga até o holster acabar.
		visual_weapon = old
		_equip_anim = weapon_key(old) + "__holster"
		_equip_anim_timer = _anim_duration(_equip_anim)
		Audio.play("arma_%s_guardar" % weapon_key(old), global_position)
		notify.emit("Desarmada — clique: soco/soco/chute")


func unlock_weapon(id: int) -> void:
	var stats := weapon_stats(id)
	if unlocked[id]:
		add_ammo(int(stats["unlock_reserve"]), true, id)
		return
	unlocked[id] = true
	_ensure_weapon_frames(id)
	mags[id] = int(stats["mag"]) + mag_bonus
	reserves[id] += int(stats["unlock_reserve"])
	current_weapon = id
	visual_weapon = id
	_cancel_reload()
	_equip_anim = weapon_key(id) + "__pickup"
	_equip_anim_timer = _anim_duration(_equip_anim)
	Audio.play("item_desbloqueio_arma", global_position)
	notify.emit("%s desbloquead%s!" % [stats["name"], stats["gender"]])


func unlock_pistol() -> void:
	unlock_weapon(1)


func highest_unlocked() -> int:
	for id in range(7, 0, -1):
		if unlocked[id]:
			return id
	return 0


func add_ammo(amount: int, announce: bool = false, weapon_id: int = -1) -> void:
	var id := weapon_id
	if id < 1:
		id = current_weapon if current_weapon > 0 else highest_unlocked()
	if id < 1:
		id = 1
	reserves[id] += amount
	if announce:
		Audio.play("item_pegar_municao", global_position)
		notify.emit("+%d munição" % amount)


func add_heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	Audio.play("item_kit_medico" if amount >= 50 else "item_bandagem",
		global_position)
	notify.emit("+%d de vida" % amount)
	_spawn_impact(global_position + Vector2(0, -110),
		Color(0.55, 1.0, 0.7))


func _apply_chest(chest: Node) -> void:
	Audio.play("item_bau_abrir", chest.global_position)
	var kind := str(chest.get_meta("kind")) if chest.has_meta("kind") else "essence"
	match kind:
		"weapon":
			unlock_weapon(int(chest.get_meta("weapon_id")))
		"pistol":
			unlock_weapon(1)
		"money":
			var amount := int(chest.get_meta("amount")) \
				if chest.has_meta("amount") else 30
			money += amount
			Audio.play("item_pegar_essencia", global_position)
			notify.emit("+%d de dinheiro" % amount)
		"doc":
			notify.emit("Documento coletado!")
		"ammo":
			var id := current_weapon if current_weapon > 0 \
				else highest_unlocked()
			var amount := 24
			if id >= 1:
				amount = int(weapon_stats(id)["chest_ammo"])
			add_ammo(amount, true, id)
		_:
			add_essence(INTERACT_ESSENCE)
			notify.emit("+%d essência" % INTERACT_ESSENCE)
	_spawn_impact(chest.global_position + Vector2(0, -46),
		Color(1.0, 0.85, 0.45))


func try_fire() -> bool:
	if current_weapon < 1 or dead or reload_timer > 0.0 \
			or attack_timer > 0.0 or blocking or climbing or in_water \
			or stun_timer > 0.0 or revive_timer > 0.0 \
			or victory_timer > 0.0:
		return false
	if fire_timer > 0.0:
		return false
	var id := current_weapon
	var stats := weapon_stats(id)
	if mags[id] <= 0:
		# Clique seco + pose dry_fire do pacote (sem metralhar aviso).
		fire_timer = 0.3
		dry_fires += 1
		Audio.play("arma_%s_clique_seco" % weapon_key(id), global_position)
		_dry_anim_timer = 0.35
		_aim_hold_timer = AIM_HOLD_TIME
		_face_toward_aim()
		if _dry_msg_timer <= 0.0:
			_dry_msg_timer = 1.2
			if reserves[id] > 0:
				notify.emit("Pente vazio — aperte R para recarregar")
			else:
				notify.emit("Sem munição! Procure baús e zumbis")
		return false
	fire_timer = float(stats["cooldown"])
	mags[id] -= 1
	shots_fired += 1
	last_shot_damage = int(stats["damage"]) + damage_bonus
	land_timer = 0.0
	var dir := _aim_direction()
	_face_toward_aim()
	visual_weapon = id
	# Pose de tiro do pacote; submetralhadora não tem fire_*:
	# mantém aim_* e o clarão conta a história (lacuna documentada).
	var fire_state := "fire_" + _aim_state(dir).trim_prefix("aim_")
	if WeaponData.ANIMATIONS[weapon_key(id)].has(fire_state):
		_fire_state = weapon_key(id) + "__" + fire_state
		_shoot_anim_timer = _anim_duration(_fire_state)
	else:
		_fire_state = ""
		_shoot_anim_timer = 0.0
	_aim_hold_timer = AIM_HOLD_TIME
	_equip_anim_timer = 0.0
	if _fire_state != "":
		sprite.play(_fire_state)
	var muzzle := muzzle_global()
	var spread := deg_to_rad(float(stats["spread_deg"]))
	for i in int(stats["pellets"]):
		var shot_dir := dir.rotated(randf_range(-spread, spread)) \
			if spread > 0.0 else dir
		var bullet := Node2D.new()
		bullet.set_script(BulletScript)
		bullet.global_position = muzzle + shot_dir * 12.0
		get_parent().add_child(bullet)
		bullet.launch(shot_dir, int(stats["damage"]) + damage_bonus,
			float(stats["bullet_speed"]), weapon_key(id) == "besta")
		last_bullet = bullet
	# Clarão/rastro de liberação + fumaça do pacote (besta: sem
	# clarão de fogo, sem fumaça, sem cápsula).
	var flash_scale := 0.65 if weapon_key(id) == "espingarda" else 0.5
	_spawn_fx("efeito_" + str(stats["flash"]), muzzle, dir.angle(),
		flash_scale, 0.12)
	if weapon_key(id) != "besta":
		_spawn_fx("efeito_fumaca_cano", muzzle, dir.angle(), 0.45, 0.4)
	if str(stats["casing"]) != "":
		var casing := Node2D.new()
		casing.set_script(CasingScript)
		casing.kind = str(stats["casing"])
		get_parent().add_child(casing)
		var eject_pt: Vector2 = WeaponData.EJECTION[weapon_key(id)].get(
			_aim_state(dir), Vector2(330, 150))
		casing.eject(global_position + _texture_point(eject_pt), facing)
	if is_on_floor():
		velocity.x -= dir.x * clampf(float(stats["damage"]) * 3.0, 30.0, 110.0)
	Audio.play("arma_%s_tiro" % weapon_key(id), global_position)
	if weapon_key(id) == "besta":
		Audio.play("arma_besta_virote", global_position)
	elif weapon_key(id) == "espingarda":
		Audio.play("arma_espingarda_cartucho", global_position)
	else:
		Audio.play("arma_%s_capsula" % weapon_key(id), global_position)
	_screen_shake_small()
	return true


func _spawn_fx(prefix: String, at: Vector2, angle: float,
		fx_scale: float, duration: float) -> void:
	# Efeito do pacote (3 quadros 512x448, pivô do clarão em 64,224).
	var fx := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", 3.0 / duration)
	frames.set_animation_loop("fx", false)
	for i in 3:
		frames.add_frame("fx", load(
			"res://assets/efeitos/arsenal/%s_%02d.png" % [prefix, i]))
	fx.sprite_frames = frames
	fx.offset = Vector2(192, 0)
	fx.scale = Vector2.ONE * fx_scale
	fx.rotation = angle
	fx.global_position = at
	fx.z_index = 7
	get_parent().add_child(fx)
	fx.play("fx")
	get_tree().create_timer(duration + 0.05).timeout.connect(fx.queue_free)


func start_reload() -> bool:
	if current_weapon < 1 or reload_timer > 0.0 \
			or attack_timer > 0.0 or dead or stun_timer > 0.0:
		return false
	var id := current_weapon
	var stats := weapon_stats(id)
	if mags[id] >= int(stats["mag"]) + mag_bonus:
		return false
	if reserves[id] <= 0:
		if _dry_msg_timer <= 0.0:
			_dry_msg_timer = 1.2
			notify.emit("Sem munição de reserva!")
		return false
	_equip_anim_timer = 0.0
	reload_timer = float(stats["reload"])
	Audio.play("arma_%s_recarga" % weapon_key(id), global_position)
	_reload_weapon = id
	_aim_hold_timer = 0.0
	_reload_pending = true
	return true


func _spawn_smoke(at: Vector2, dir: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.global_position = at
	p.z_index = 6
	p.amount = 7
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = dir
	p.spread = 26.0
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 85.0
	p.gravity = Vector2(0, -95)  # fumaça leve sobe e dissipa
	p.damping_min = 60.0
	p.damping_max = 110.0
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.5
	p.color = Color(0.82, 0.8, 0.78, 0.4)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)


func _screen_shake_small() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var tween := create_tween()
	tween.tween_property(cam, "offset",
		Vector2(randf_range(-2.5, 2.5), randf_range(-2, 2)), 0.03)
	tween.tween_property(cam, "offset", Vector2.ZERO, 0.06)


func _cancel_reload() -> void:
	if reload_timer > 0.0:
		reload_timer = 0.0
		_reload_pending = false


func _start_attack() -> void:
	attack_crouched = crouching or (is_on_floor()
		and Input.is_action_pressed("crouch"))
	_equip_anim_timer = 0.0
	if combo_window_timer <= 0.0:
		combo_index = 0
	_face_toward_aim()
	attack_timer = ATTACK_DURATION
	attack_elapsed = 0.0
	attack_hit_done = false
	combo_window_timer = ATTACK_DURATION + COMBO_WINDOW
	land_timer = 0.0
	_squash = -0.08
	if is_on_floor():
		velocity.x += float(facing) * (150.0 if combo_index < 2 else 190.0)
	if attack_crouched:
		# Sem pose de soco agachado no pacote: pose agachada
		# (armada se houver) + hitbox baixa. Lacuna p/ ChatGPT.
		_play_state("crouch_hold" if visual_weapon > 0 else "crouch")
	else:
		_play_state("kick" if combo_index == 2 else "punch")
	Audio.play("combate_chute_ar" if combo_index == 2
		else "combate_soco_ar", global_position)
	Audio.play("luna_esforco_chute" if combo_index == 2
		else "luna_esforco_soco", global_position)
	combo_index = (combo_index + 1) % 3


func _cancel_attack() -> void:
	attack_timer = 0.0
	attack_buffered = false
	combo_index = 0
	combo_window_timer = 0.0


func _apply_melee_hit() -> void:
	var idx := (combo_index + 2) % 3
	var reach: float = COMBO_RANGE[idx]
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.get("dead"):
			continue
		var rel: Vector2 = enemy.global_position - global_position
		if rel.x * float(facing) >= -14.0 and rel.x * float(facing) <= reach \
				and absf(rel.y) <= MELEE_HEIGHT:
			enemy.take_damage(COMBO_DAMAGE[idx],
				Vector2(float(facing) * COMBO_KNOCKBACK[idx], -0.25 if idx < 2 else -0.55))
			Audio.play("combate_chute_impacto" if idx == 2
				else "combate_soco_impacto", enemy.global_position)
			_spawn_impact(enemy.global_position + Vector2(0, -40 if attack_crouched else -92), Color(1.0, 0.92, 0.65))
			if idx == 2:
				_screen_shake()


func take_damage(amount: int, from_position: Vector2, source: Node = null) -> void:
	if dead or invincible_timer > 0.0 or revive_timer > 0.0:
		return
	# Parry: apertou o botão direito dentro da janela antes do impacto.
	if blocking and parry_window_timer > 0.0:
		parry_window_timer = 0.0
		_parry_timer = 0.30
		Audio.play("combate_parry", global_position)
		invincible_timer = 0.5
		_play_state("parry")
		var attacker := source
		if attacker == null:
			attacker = _nearest_enemy(150.0)
		if attacker != null and attacker.has_method("apply_stun"):
			attacker.apply_stun(1.5)
		_spawn_impact(global_position + Vector2(float(facing) * 40.0, -90),
			Color(0.6, 0.95, 1.0))
		return
	var knock := signf(global_position.x - from_position.x)
	if knock == 0.0:
		knock = -float(facing)
	if blocking:
		Audio.play("combate_block", global_position)
		# Defendido: -70% de dano, empurrão fraco, sem hurt/stun.
		health -= maxi(1, int(round(float(amount) * BLOCK_DAMAGE_FACTOR)))
		invincible_timer = 0.6
		velocity.x = knock * 140.0
		if health <= 0:
			_die()
		return
	health -= amount
	Audio.play("luna_dor", global_position)
	invincible_timer = INVINCIBLE_TIME
	hurt_timer = 0.40
	_cancel_reload()
	_interact_pending = false
	interact_timer = 0.0
	if climbing:
		_set_climbing(false)
	velocity.x = knock * (180.0 if in_water else 380.0)
	if not in_water:
		velocity.y = -260.0
	if health <= 0:
		_die()
		return
	if amount >= STUN_DAMAGE:
		_apply_stun()
	else:
		_play_state("hurt")


func _nearest_enemy(max_dist: float) -> Node:
	var best: Node = null
	var best_dist := max_dist
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy) or enemy.get("dead"):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


func _apply_stun() -> void:
	if dead:
		return
	stun_timer = STUN_TIME
	_cancel_attack()
	_play_state("stun")


func _die() -> void:
	dead = true
	health = maxi(health, 0)
	_cancel_attack()
	_cancel_reload()
	if climbing:
		_set_climbing(false)
	blocking = false
	crouching = false
	victory_timer = 0.0
	interact_timer = 0.0
	_interact_pending = false
	_play_state("death")
	Audio.play("luna_morte", global_position)
	died.emit()


func play_victory() -> void:
	if dead or victory_timer > 0.0:
		return
	victory_timer = VICTORY_TIME
	velocity.x = 0.0
	_play_state("victory")
	victory_started.emit()


func add_essence(amount: int) -> void:
	essence += amount
	Audio.play("item_pegar_essencia", global_position)


func respawn(at_position: Vector2) -> void:
	global_position = at_position
	velocity = Vector2.ZERO
	health = max_health
	dead = false
	in_water = false
	submerged = false
	if climbing:
		_set_climbing(false)
	_cancel_attack()
	_cancel_reload()
	stun_timer = 0.0
	hurt_timer = 0.0
	land_timer = 0.0
	revive_timer = 1.0  # revive do pacote dura 1,0s
	Audio.play("luna_reviver", global_position)
	invincible_timer = 1.3
	sprite.modulate = Color.WHITE
	_play_state("revive")


# ---------------- animação e visual ----------------

func _set_anim(state: String) -> void:
	var anim_name := state
	if state not in UNARMED_ONLY:
		var armed := _armed_anim(state)
		if armed != "":
			anim_name = armed
	if sprite.animation != anim_name:
		sprite.play(anim_name)


func _update_animation(direction: float) -> void:
	sprite.speed_scale = 1.0
	if dead:
		_set_anim("death")
		return
	if revive_timer > 0.0:
		_set_anim("revive")
		return
	if stun_timer > 0.0:
		_set_anim("stun")
		return
	if _parry_timer > 0.0:
		_set_anim("parry")
		return
	if hurt_timer > 0.0:
		_set_anim("hurt")
		return
	if _equip_anim_timer > 0.0 and _equip_anim != "":
		if sprite.animation != _equip_anim:
			sprite.play(_equip_anim)
		return
	if _shoot_anim_timer > 0.0 and _fire_state != "":
		if sprite.animation != _fire_state:
			sprite.play(_fire_state)
		return
	if _dry_anim_timer > 0.0 and current_weapon > 0:
		_set_anim("dry_fire")
		return
	if reload_timer > 0.0 and current_weapon > 0:
		# Animação de recarga do pacote esticada p/ o tempo da arma.
		var reload_anim := weapon_key(current_weapon) + "__reload"
		sprite.speed_scale = _anim_duration(reload_anim) \
			/ float(weapon_stats(current_weapon)["reload"])
		if sprite.animation != reload_anim:
			sprite.play(reload_anim)
		return
	if current_weapon > 0 and is_on_floor() \
			and not blocking and attack_timer <= 0.0 \
			and (_aim_hold_timer > 0.0 or Input.is_action_pressed("attack")):
		if crouching:
			_face_toward_aim()
			_set_anim("crouch_hold")
			return
		# Pose de mira do pacote (5 direções) seguindo o mouse.
		var dir := _aim_direction()
		_face_toward_aim()
		_set_anim(_aim_state(dir))
		sprite.speed_scale = 0.0
		return
	if interact_timer > 0.0:
		_set_anim("interact")
		return
	if victory_timer > 0.0:
		_set_anim("victory")
		return
	if attack_timer > 0.0:
		return  # punch/kick mandam até terminar
	if blocking:
		_set_anim("block")
		return
	if dash_timer > 0.0:
		_set_anim("dash")
		return
	if climbing:
		_set_anim("climb")
		if absf(Input.get_axis("move_up", "move_down")) < 0.01:
			sprite.speed_scale = 0.0  # parada na escada congela o ciclo
		return
	if in_water:
		_set_anim("swim")
		return
	if not is_on_floor():
		if velocity.y < -40.0:
			_set_anim("jump")
		elif velocity.y > 60.0:
			_set_anim("fall")
		return
	if crouching:
		if absf(direction) > 0.01:
			_set_anim("crouch_walk")  # arte armada do Pacote Mundo
		elif visual_weapon > 0:
			_set_anim("crouch_hold")
		else:
			_set_anim("crouch")
		return
	if land_timer > 0.0 and absf(velocity.x) < 180.0:
		_set_anim("land")
		return
	if absf(direction) > 0.01 or absf(velocity.x) > 40.0:
		if Input.is_action_pressed("walk") and absf(velocity.x) <= WALK_SPEED + 30.0:
			_set_anim("walk")
		else:
			_set_anim("run")
	else:
		_set_anim("idle")


func _update_modulate() -> void:
	var color := Color.WHITE
	if submerged:
		color = Color(0.62, 0.85, 1.15)  # tint azulado submersa
	if hurt_timer > 0.22:
		color = Color(2.5, 0.5, 0.5)
	if invincible_timer > 0.0 and not dead and revive_timer <= 0.0 \
			and hurt_timer <= 0.0:
		color.a = 0.45 if int(invincible_timer * 14.0) % 2 == 0 else 1.0
	sprite.modulate = color


func _update_sprite_motion(delta: float) -> void:
	_squash = move_toward(_squash, 0.0, delta * 1.6)
	var base := 0.47  # célula 512x448 do pacote; figura ~167px
	var stretch_x := 1.0 + _squash * 0.9
	var stretch_y := 1.0 - _squash
	if dash_timer > 0.0:
		stretch_x = 1.18
		stretch_y = 0.88
	var tilt := 0.0
	var target_y := -84.0  # pivô (256,400): pés na origem
	var idle_still := sprite.animation == "idle" and is_on_floor() \
		and absf(velocity.x) <= 40.0
	if idle_still:
		# Idle em guarda: nenhum squash/pulso/micro-movimento por
		# código; bounce de peso está nas poses do pacote.
		_squash = 0.0
		stretch_x = 1.0
		stretch_y = 1.0
	elif sprite.animation == "fall":
		target_y = -84.0
		tilt = clampf(velocity.y / 3200.0, 0.0, 0.18) * float(facing)
	elif in_water:
		target_y = -80.0
		tilt = clampf(velocity.y / 900.0, -0.22, 0.22) * float(facing)
	elif climbing:
		tilt = 0.0
	elif not is_on_floor():
		tilt = clampf(velocity.y / 2600.0, -0.16, 0.22) * float(facing)
	elif absf(velocity.x) > 40.0 and sprite.animation == "run":
		tilt = 0.07 * float(facing) + sin(Time.get_ticks_msec() / 90.0) * 0.015
	elif absf(velocity.x) > 40.0:
		tilt = 0.03 * float(facing)
	var blend := clampf(delta * 18.0, 0.0, 1.0)
	sprite.scale = sprite.scale.lerp(Vector2(base * stretch_x, base * stretch_y), blend)
	sprite.position.y = lerpf(sprite.position.y,
		target_y + (1.0 - stretch_y) * 84.0, blend)
	sprite.rotation = lerpf(sprite.rotation, tilt, clampf(delta * 10.0, 0.0, 1.0))


func _spawn_ghost() -> void:
	# Rastro do dash: cópia translúcida do quadro atual que some.
	if sprite.sprite_frames == null:
		return
	var ghost := Sprite2D.new()
	ghost.add_to_group("dash_ghost")
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.rotation = sprite.rotation
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(0.55, 0.85, 1.0, 0.45)
	ghost.z_index = 1
	get_parent().add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tween.tween_callback(ghost.queue_free)


func _spawn_splash() -> void:
	_spawn_impact(Vector2(global_position.x, water_rect.position.y + 6.0),
		Color(0.6, 0.85, 1.0))


func _spawn_impact(at: Vector2, color: Color) -> void:
	var p := CPUParticles2D.new()
	p.global_position = at
	p.z_index = 6
	p.amount = 14
	p.lifetime = 0.32
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(float(facing), -0.3)
	p.spread = 55.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = color
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


func _screen_shake() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var tween := create_tween()
	for i in 4:
		tween.tween_property(cam, "offset",
			Vector2(randf_range(-5, 5), randf_range(-4, 4)), 0.03)
	tween.tween_property(cam, "offset", Vector2.ZERO, 0.05)

# Passos/escalada/braçadas por temporizador (áudio do pacote):
# intervalo conforme velocidade; superfície padrão asfalto/concreto.
var _step_timer := 0.0


func _update_audio_steps(delta: float, direction: float) -> void:
	if dead:
		return
	_step_timer -= delta
	if _step_timer > 0.0:
		return
	if climbing:
		if Input.get_axis("move_up", "move_down") != 0.0:
			Audio.play("luna_escalar", global_position)
			_step_timer = 0.42
	elif in_water:
		if direction != 0.0 or Input.get_axis(
				"move_up", "move_down") != 0.0:
			Audio.play("luna_nadar", global_position)
			_step_timer = 0.55
	elif is_on_floor() and direction != 0.0 and dash_timer <= 0.0:
		if crouching:
			Audio.play("luna_passo_asfalto", global_position, -6.0)
			_step_timer = 0.55
		elif Input.is_action_pressed("walk"):
			Audio.play("luna_passo_asfalto", global_position)
			_step_timer = 0.48
		else:
			Audio.play("luna_corrida_asfalto", global_position)
			_step_timer = 0.33


func use_bandage() -> bool:
	if bandages <= 0 or dead or health >= max_health:
		return false
	bandages -= 1
	add_heal(25)
	return true


func use_kit() -> bool:
	if kits <= 0 or dead or health >= max_health:
		return false
	kits -= 1
	add_heal(50)
	return true

func _build_laser() -> void:
	if _laser != null:
		return
	_laser = Line2D.new()
	_laser.width = 2.0
	_laser.default_color = Color(1.0, 0.15, 0.2, 0.55)
	_laser.z_index = 8
	_laser.visible = false
	add_child(_laser)
	_laser_dot = Polygon2D.new()
	_laser_dot.polygon = PackedVector2Array([Vector2(-4,0),Vector2(0,-4),Vector2(4,0),Vector2(0,4)])
	_laser_dot.color = Color(1.0, 0.2, 0.25, 0.9)
	_laser_dot.z_index = 8
	_laser_dot.visible = false
	add_child(_laser_dot)


func laser_visible_now() -> bool:
	# Só armada E mirando de verdade (clique segurado ou pose de
	# mira logo após atirar). Nunca desarmada, nunca idle/walk
	# sem mirar, nunca no tutorial antes de pegar a arma.
	var aiming := _aim_hold_timer > 0.0 \
		or Input.is_action_pressed("attack") \
		or _shoot_anim_timer > 0.0
	return laser_enabled and current_weapon > 0 and aiming \
		and not dead and reload_timer <= 0.0 and not blocking \
		and not climbing and not in_water and attack_timer <= 0.0


func _update_laser(delta: float) -> void:
	_build_laser()
	_laser_cfg_timer -= delta
	if _laser_cfg_timer <= 0.0:
		_laser_cfg_timer = 0.5
		var cfg := ConfigFile.new()
		if cfg.load("user://opcoes.cfg") == OK:
			laser_enabled = bool(cfg.get_value("jogabilidade", "laser", true))
	if not laser_visible_now():
		_laser.visible = false
		_laser_dot.visible = false
		return
	var dir := _aim_direction()
	var from := muzzle_global()
	var to := from + dir * 900.0
	var query := PhysicsRayQueryParameters2D.create(from, to, 1 | 32)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	laser_end_global = hit.position if not hit.is_empty() else to
	_laser.points = PackedVector2Array([to_local(from), to_local(laser_end_global)])
	_laser.visible = true
	_laser_dot.position = to_local(laser_end_global)
	_laser_dot.visible = true
