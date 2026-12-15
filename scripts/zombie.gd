extends CharacterBody2D
## Zumbis do pacote do ChatGPT v3.0 (9 tipos, sprites 512x448, pivô
## (256,400), escala 0.5). Estados: spawn, patrulha (walk), alerta,
## perseguição (chase), ataque com antecipação, hit, stun e morte
## completa antes de dropar/sumir. Hurtbox cobre cabeça-pés do desenho.
## Comum mantém os números atuais (30 HP, dano 10, perseguição base
## 105px/s com ritmo próprio 0.85-1.2x). Tipos novos usam os
## multiplicadores relativos sugeridos no catalogo.json do pacote,
## arredondados — são sugestão de design, ajustáveis pelo Maycon.
## Ao morrer solta essência e, se a pistola já foi desbloqueada,
## 60% de chance de caixa de munição (+12).

const ZombieData := preload("res://scripts/zombie_data.gd")
const EssenceScript := preload("res://scripts/essence.gd")
const AmmoDropScript := preload("res://scripts/ammo_drop.gd")
const HealDropScript := preload("res://scripts/heal_drop.gd")
const WeaponData := preload("res://scripts/weapon_data.gd")
const SpitScript := preload("res://scripts/spit.gd")

const GRAVITY := 2000.0
const DETECT_RANGE := 350.0
const AMMO_DROP_CHANCE := 0.6
const AMMO_DROP_AMOUNT := 12
const VISUAL_SCALE := 0.5

# hp/dano/velocidades derivados dos multiplicadores do pacote sobre o
# comum (30 HP, dano 10, patrulha 45, perseguição 105). windup =
# antecipação do ataque; hurt = [largura, altura] da hurtbox.
const TYPE_CONFIG := {
	"comum": {"hp": 30, "damage": 10, "patrol": 45.0, "chase": 105.0,
		"windup": 0.28, "range": 82.0, "hurt": Vector2(88, 176)},
	"comum_enfermeira": {"hp": 30, "damage": 10, "patrol": 45.0,
		"chase": 105.0, "windup": 0.28, "range": 82.0,
		"hurt": Vector2(84, 168)},
	"corredor": {"hp": 20, "damage": 9, "patrol": 70.0, "chase": 189.0,
		"windup": 0.22, "range": 86.0, "hurt": Vector2(84, 176)},
	"tanque": {"hp": 90, "damage": 15, "patrol": 28.0, "chase": 58.0,
		"windup": 0.45, "range": 92.0, "hurt": Vector2(112, 194)},
	"cuspidor": {"hp": 24, "damage": 8, "patrol": 38.0, "chase": 79.0,
		"windup": 0.35, "range": 78.0, "hurt": Vector2(84, 168)},
	"explosivo": {"hp": 33, "damage": 10, "patrol": 38.0, "chase": 79.0,
		"windup": 0.40, "range": 82.0, "hurt": Vector2(98, 174)},
	"rastejante": {"hp": 18, "damage": 8, "patrol": 42.0, "chase": 89.0,
		"windup": 0.25, "range": 76.0, "hurt": Vector2(134, 78)},
	"blindado": {"hp": 54, "damage": 12, "patrol": 34.0, "chase": 68.0,
		"windup": 0.35, "range": 86.0, "hurt": Vector2(98, 188)},
	"mutante_especial": {"hp": 84, "damage": 17, "patrol": 56.0,
		"chase": 131.0, "windup": 0.30, "range": 112.0,
		"hurt": Vector2(92, 172)},
}

signal died

# Nome legível e consistente acima do zumbi, só quando perto da Luna
# ou em alerta — sem poluir a tela com placas distantes.
const TYPE_NAMES := {
	"comum": "Zumbi comum", "comum_enfermeira": "Enfermeira",
	"corredor": "Corredor", "tanque": "Tanque", "cuspidor": "Cuspidor",
	"explosivo": "Explosivo", "rastejante": "Rastejante",
	"blindado": "Blindado", "mutante_especial": "Mutante",
}
const NAME_FONT := preload(
	"res://assets/mundo/interface/fontes/DejaVuSans-Bold.ttf")
var name_label: Label
var hp_bar_bg: Polygon2D
var hp_bar_fg: Polygon2D
var _hp_show_timer := 0.0
var hp_bars_enabled := true
var _hp_cfg_timer := 0.0
var _gemido_timer := randf_range(3.0, 9.0)
var _passo_timer := 0.0


func audio_name() -> String:
	match zombie_type:
		"comum_enfermeira":
			return "enfermeira"
		"mutante_especial":
			return "mutante"
		_:
			return zombie_type

@export var zombie_type := "comum"

var health := 30
var max_health := 30
var spawn_x := 0.0
var patrol_dir := 1
var facing := 1
var attack_timer := 0.0
var attack_windup_timer := -1.0
var attack_kind := "melee"  # melee | spit
var flash_timer := 0.0
var stagger_timer := 0.0
var stun_timer := 0.0
var alert_timer := 0.0
var spawn_timer := 0.0
var aggro := false
var dead := false
var player: Node2D = null
var speed_factor := 1.0
var hurtbox: Area2D
var drop_roll_override := -1.0  # testes: >=0 força o sorteio do drop
var cfg: Dictionary = {}
var _stars: Sprite2D
var _trail_timer := 0.0
var _death_finished := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1
	spawn_x = global_position.x
	player = get_tree().get_first_node_in_group("player")
	cfg = TYPE_CONFIG.get(zombie_type, TYPE_CONFIG["comum"])
	max_health = cfg.hp
	health = max_health
	speed_factor = randf_range(0.85, 1.2)
	_build_hurtbox()
	_build_body_shape()
	_build_stars()
	_build_name_label()
	_build_hp_bar()
	_build_sprite_frames()
	sprite.scale = Vector2.ONE * VISUAL_SCALE
	# Canvas 512x448, pivô (256,400): centro do sprite fica 88px
	# acima dos pés em escala 0.5.
	sprite.position = Vector2(0, -88)
	sprite.rotation = 0.0
	_play("spawn_ground")
	spawn_timer = _anim_duration("spawn_ground")
	_spawn_fx(["zumbi_fx_poeira_spawn_00.png"], global_position, 0.45)


func _anim_duration(anim: String) -> float:
	var entry: Array = ZombieData.DATA[zombie_type][anim]
	var ticks := 0
	for frame in entry[1]:
		ticks += int(frame[1])
	return float(ticks) / 60.0


func _build_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var data: Dictionary = ZombieData.DATA[zombie_type]
	for anim in data:
		var entry: Array = data[anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 60.0)
		frames.set_animation_loop(anim, entry[0])
		for frame in entry[1]:
			var path := "res://assets/sprites/zumbis/%s/%s" % [zombie_type, frame[0]]
			# Duração por pose em ticks de 60Hz (relativa à velocidade).
			frames.add_frame(anim, load(path), float(frame[1]))
	sprite.sprite_frames = frames


func _build_hurtbox() -> void:
	hurtbox = Area2D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = 32
	hurtbox.collision_mask = 0
	hurtbox.add_to_group("enemy_hurtbox")
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = cfg.hurt
	shape.shape = rect
	shape.position = Vector2(0, -cfg.hurt.y / 2.0)
	hurtbox.add_child(shape)
	add_child(hurtbox)


func _build_body_shape() -> void:
	var shape_node: CollisionShape2D = $CollisionShape2D
	var capsule := CapsuleShape2D.new()
	var h: float = cfg.hurt.y
	capsule.radius = clampf(cfg.hurt.x * 0.28, 16.0, 34.0)
	capsule.height = maxf(h * 0.72, capsule.radius * 2.0 + 4.0)
	shape_node.shape = capsule
	shape_node.position = Vector2(0, -capsule.height / 2.0)


func _build_stars() -> void:
	_stars = Sprite2D.new()
	_stars.texture = load("res://assets/efeitos/zumbis/zumbi_fx_estrelas_atordoado_00.png")
	_stars.scale = Vector2.ONE * 0.32
	_stars.position = Vector2(0, -cfg.hurt.y - 8.0)
	_stars.z_index = 6
	_stars.visible = false
	add_child(_stars)


func _build_name_label() -> void:
	name_label = Label.new()
	name_label.text = TYPE_NAMES.get(zombie_type, "Zumbi")
	name_label.position = Vector2(-100, -cfg.hurt.y - 44.0)
	name_label.size = Vector2(200, 24)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.z_index = 6
	name_label.add_theme_font_override("font", NAME_FONT)
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color",
		Color(1, 0.92, 0.82))
	name_label.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.92))
	name_label.add_theme_constant_override("shadow_offset_x", 2)
	name_label.add_theme_constant_override("shadow_offset_y", 2)
	name_label.visible = false
	add_child(name_label)


func _play(anim: String, restart: bool = false) -> void:
	if sprite.animation != anim or restart or not sprite.is_playing():
		sprite.play(anim)


func apply_stun(duration: float) -> void:
	if dead:
		return
	stun_timer = maxf(stun_timer, duration)
	Audio.play("zumbi_%s_atordoado" % audio_name(), global_position)
	attack_windup_timer = -1.0
	velocity.x = 0.0
	_play("stun", true)


func hp_fraction() -> float:
	return clampf(float(health) / float(maxi(max_health, 1)), 0.0, 1.0)


func _build_hp_bar() -> void:
	var w := 84.0 if zombie_type in ["tanque", "mutante_especial"] else 56.0
	var y: float = -cfg.hurt.y - 18.0
	hp_bar_bg = Polygon2D.new()
	hp_bar_bg.polygon = PackedVector2Array([Vector2(-w/2,y),Vector2(w/2,y),Vector2(w/2,y+7),Vector2(-w/2,y+7)])
	hp_bar_bg.color = Color(0, 0, 0, 0.72)
	hp_bar_bg.z_index = 7
	hp_bar_bg.visible = false
	add_child(hp_bar_bg)
	hp_bar_fg = Polygon2D.new()
	hp_bar_fg.z_index = 7
	hp_bar_fg.visible = false
	add_child(hp_bar_fg)
	_refresh_hp_bar()


func _refresh_hp_bar() -> void:
	if hp_bar_fg == null:
		return
	var w := 84.0 if zombie_type in ["tanque", "mutante_especial"] else 56.0
	var y: float = -cfg.hurt.y - 18.0
	var f := hp_fraction()
	hp_bar_fg.polygon = PackedVector2Array([Vector2(-w/2+1,y+1),Vector2(-w/2+1+(w-2)*f,y+1),Vector2(-w/2+1+(w-2)*f,y+6),Vector2(-w/2+1,y+6)])
	hp_bar_fg.color = Color(0.25,0.9,0.3) if f > 0.55 else (Color(0.95,0.8,0.2) if f > 0.28 else Color(0.95,0.25,0.2))


func _physics_process(delta: float) -> void:
	_hp_cfg_timer -= delta
	if _hp_cfg_timer <= 0.0:
		_hp_cfg_timer = 0.5
		var cfgf := ConfigFile.new()
		if cfgf.load("user://opcoes.cfg") == OK:
			hp_bars_enabled = bool(cfgf.get_value("jogabilidade", "barras_hp", true))
	_hp_show_timer = maxf(_hp_show_timer - delta, 0.0)
	var show_hp := hp_bars_enabled and not dead and (_hp_show_timer > 0.0 or aggro)
	if hp_bar_bg:
		hp_bar_bg.visible = show_hp
		hp_bar_fg.visible = show_hp
	if name_label:
		name_label.visible = not dead and is_instance_valid(player) \
			and (aggro or global_position.distance_to(
				player.global_position) < 460.0)
	if dead:
		return
	attack_timer -= delta
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0 and stun_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 980.0)
	else:
		velocity.y = 0.0
	if _stars:
		_stars.visible = stun_timer > 0.0
		if _stars.visible:
			_stars.rotation += delta * 2.2

	if spawn_timer > 0.0:
		spawn_timer -= delta
		velocity.x = 0.0
		move_and_slide()
		return
	if stun_timer > 0.0:
		stun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_play("stun")
		move_and_slide()
		return
	if stagger_timer > 0.0:
		stagger_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		return

	# Golpe/cuspe só sai no fim da antecipação, se ainda fizer sentido
	# (dá chance de escapar com dash/pulo).
	if attack_windup_timer >= 0.0:
		attack_windup_timer -= delta
		if attack_windup_timer < 0.0:
			_resolve_attack()

	var move_dir := 0.0
	var speed: float = cfg.patrol * speed_factor
	var busy := attack_windup_timer >= 0.0 \
		or (sprite.animation == "attack" and sprite.is_playing())
	if is_instance_valid(player) and not player.get("dead"):
		var dist := global_position.distance_to(player.global_position)
		var dx: float = player.global_position.x - global_position.x
		var dy: float = absf(player.global_position.y - global_position.y)
		if not aggro and dist <= DETECT_RANGE:
			aggro = true
			Audio.play("zumbi_%s_alerta" % audio_name(), global_position)
			alert_timer = _anim_duration("alert")
			_face(signf(dx))
			_play("alert", true)
		if alert_timer > 0.0:
			alert_timer -= delta
			busy = true
		elif aggro and not busy:
			if zombie_type == "cuspidor" and dist > 170.0 and dist <= 430.0 \
					and dy < 130.0 and attack_timer <= 0.0:
				_start_attack("spit", signf(dx))
				busy = true
			elif dist <= cfg.range and dy < 100.0:
				_face(signf(dx))
				if attack_timer <= 0.0:
					_start_attack("melee", signf(dx))
				busy = true
			else:
				move_dir = signf(dx)
				speed = cfg.chase * speed_factor
		elif not aggro:
			move_dir = _patrol()
	else:
		move_dir = _patrol()

	if move_dir != 0.0 and not busy:
		_face(move_dir)
		velocity.x = move_dir * speed
		_play("chase" if aggro else "walk")
		if zombie_type == "mutante_especial" and aggro:
			_trail_timer -= delta
			if _trail_timer <= 0.0:
				_trail_timer = 0.14
				_spawn_fx(["zumbi_fx_mutante_rastro_00.png",
					"zumbi_fx_mutante_rastro_01.png"],
					global_position + Vector2(0, -80), 0.3, true)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		if not busy and alert_timer <= 0.0:
			_play("idle")
	# Áudio: gemido esparso na patrulha e passos ao se mover.
	_gemido_timer -= delta
	if _gemido_timer <= 0.0:
		_gemido_timer = randf_range(6.0, 14.0)
		if is_instance_valid(player) and global_position.distance_to(
				player.global_position) < 750.0:
			Audio.play("zumbi_%s_gemido" % audio_name(),
				global_position)
	_passo_timer -= delta
	if move_dir != 0.0 and not busy and _passo_timer <= 0.0:
		_passo_timer = 0.62 if zombie_type in ["tanque", "rastejante"] \
			else 0.46
		var passo := "zumbi_%s_passo" % audio_name()
		if zombie_type == "tanque":
			passo = "zumbi_tanque_passo_pesado"
		elif zombie_type == "blindado":
			passo = "zumbi_blindado_passo_metalico"
		elif zombie_type == "rastejante":
			passo = "zumbi_rastejante_arrasto"
		Audio.play(passo, global_position)
	move_and_slide()


func _start_attack(kind: String, dir: float) -> void:
	attack_kind = kind
	if kind == "spit":
		Audio.play("zumbi_cuspidor_cuspe", global_position)
	else:
		Audio.play("zumbi_%s_ataque" % audio_name(), global_position)
	_face(dir)
	attack_timer = 1.1 if kind == "melee" else 2.2
	attack_windup_timer = cfg.windup if kind == "melee" else 0.45
	_play("attack", true)


func _resolve_attack() -> void:
	if not is_instance_valid(player) or player.get("dead"):
		return
	if attack_kind == "spit":
		var spit := Node2D.new()
		spit.set_script(SpitScript)
		spit.global_position = global_position + Vector2(facing * 34.0, -118)
		get_parent().add_child(spit)
		var target: Vector2 = player.global_position + Vector2(0, -92)
		spit.launch(target, cfg.damage)
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= cfg.range + 26.0 \
			and absf(player.global_position.y - global_position.y) < 110.0:
		if player.has_method("take_damage"):
			Audio.play("zumbi_%s_acerta_luna" % audio_name(),
				global_position)
			player.take_damage(cfg.damage, global_position, self)


func _patrol() -> float:
	if global_position.x > spawn_x + 90.0:
		patrol_dir = -1
	elif global_position.x < spawn_x - 90.0:
		patrol_dir = 1
	return float(patrol_dir)


func _face(dir: float) -> void:
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		sprite.flip_h = facing < 0


func take_damage(amount: int, direction: Vector2) -> void:
	if dead:
		return
	var final_amount := amount
	# Blindado: golpe vindo da frente bate na blindagem (-50%).
	if zombie_type == "blindado" and signf(direction.x) == -float(facing) \
			and direction.x != 0.0:
		final_amount = maxi(1, int(round(amount * 0.5)))
		Audio.play("zumbi_blindado_ricochete", global_position)
		_spawn_fx(["zumbi_fx_blindagem_00.png", "zumbi_fx_blindagem_01.png"],
			global_position + Vector2(facing * 30.0, -110), 0.28)
	health -= final_amount
	_hp_show_timer = 4.0
	_refresh_hp_bar()
	if hp_bar_bg and hp_bars_enabled:
		hp_bar_bg.visible = true
		hp_bar_fg.visible = true
	Audio.play("zumbi_%s_atingido_%s" % [audio_name(),
		"tiro" if direction.length() < 2.0 else "soco"],
		global_position)
	aggro = true
	alert_timer = 0.0
	spawn_timer = 0.0
	flash_timer = 0.16
	sprite.modulate = Color(2.5, 0.6, 0.6)
	if health <= 0:
		_die()
		return
	stagger_timer = 0.10 if zombie_type == "tanque" else 0.22
	attack_windup_timer = -1.0
	var knock := 120.0 if zombie_type == "tanque" else 260.0
	velocity.x = signf(direction.x) * knock
	_play("hit", true)


func _die() -> void:
	dead = true
	if hp_bar_bg:
		hp_bar_bg.visible = false
		hp_bar_fg.visible = false
	collision_layer = 0
	collision_mask = 0
	if hurtbox:
		hurtbox.collision_layer = 0
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	if _stars:
		_stars.visible = false
	sprite.modulate = Color.WHITE
	velocity = Vector2.ZERO
	Audio.play("zumbi_%s_morte" % audio_name(), global_position)
	if zombie_type == "explosivo":
		Audio.play("zumbi_explosivo_chiado", global_position)
	_play("death", true)
	# Animação de morte completa antes de dropar/sumir.
	var tween := create_tween()
	tween.tween_interval(_anim_duration("death"))
	tween.tween_callback(_finish_death)


func _finish_death() -> void:
	if _death_finished:
		return
	_death_finished = true
	Audio.play("zumbi_%s_queda_corpo" % audio_name(), global_position)
	if zombie_type == "explosivo":
		_explode()
	var essence := Area2D.new()
	essence.set_script(EssenceScript)
	essence.global_position = global_position + Vector2(0, -60)
	get_parent().add_child(essence)
	# Munição (60%) da arma equipada/atual, visual do pacote por
	# arma; só depois de desbloquear alguma arma.
	if is_instance_valid(player) and player.has_any_weapon():
		var roll := drop_roll_override if drop_roll_override >= 0.0 else randf()
		if roll < AMMO_DROP_CHANCE:
			var wid: int = player.current_weapon if player.current_weapon > 0 \
				else player.highest_unlocked()
			var drop := Node2D.new()
			drop.set_script(AmmoDropScript)
			drop.weapon_id = wid
			drop.amount = int(WeaponData.STATS[
				WeaponData.ORDER[wid - 1]]["drop_ammo"])
			drop.global_position = global_position + Vector2(26, -34)
			get_parent().add_child(drop)
	# Cura rara: bandagem +25 (12%) ou kit médico +50 (4%).
	if is_instance_valid(player) and not player.get("dead"):
		var heal_roll := randf()
		if heal_roll < 0.16:
			var heal := Node2D.new()
			heal.set_script(HealDropScript)
			heal.kit = heal_roll < 0.04
			heal.amount = 50 if heal.kit else 25
			heal.global_position = global_position + Vector2(-30, -34)
			get_parent().add_child(heal)
	died.emit()
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)


func _explode() -> void:
	Audio.play("zumbi_explosivo_explosao", global_position)
	_spawn_fx(["zumbi_fx_explosao_00.png", "zumbi_fx_explosao_01.png",
		"zumbi_fx_explosao_02.png", "zumbi_fx_explosao_03.png"],
		global_position, 0.55)
	if is_instance_valid(player) and not player.get("dead"):
		if global_position.distance_to(player.global_position) <= 125.0:
			player.take_damage(20, global_position, self)


func _spawn_fx(files: Array, pos: Vector2, duration: float,
		behind: bool = false) -> void:
	var fx := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", float(files.size()) / duration)
	frames.set_animation_loop("fx", false)
	for f in files:
		frames.add_frame("fx", load("res://assets/efeitos/zumbis/" + f))
	fx.sprite_frames = frames
	fx.scale = Vector2.ONE * VISUAL_SCALE
	fx.global_position = pos + Vector2(0, -88)
	fx.z_index = 1 if behind else 7
	fx.flip_h = facing < 0
	get_parent().add_child(fx)
	fx.play("fx")
	get_tree().create_timer(duration + 0.05).timeout.connect(fx.queue_free)
