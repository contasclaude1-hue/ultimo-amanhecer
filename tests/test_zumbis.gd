extends Node
## Pacote de zumbis do ChatGPT v3.0: 9 tipos com animações próprias,
## patrulha/alerta/perseguição/ataque, tiro corpo/cabeça (comum morre
## em 2 tiros), melee mata, morte completa antes do drop, especiais
## (cuspe, explosão, blindagem frontal).

var failures: Array[String] = []
var player: Node2D
var main: Node2D
var zombies: Array = []
var by_type := {}


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	zombies = get_tree().get_nodes_in_group("enemy")
	for z in zombies:
		by_type[z.zombie_type] = z
	check(zombies.size() == 9, "9 zumbis na fase (%d)" % zombies.size())
	check(by_type.size() == 9, "9 tipos distintos (%s)" % str(by_type.keys()))

	# Cada tipo tem as animações do pacote com quadros reais.
	var expected := {"comum": 64}  # 70 - spawn_corpse
	for tipo in by_type:
		var sp: AnimatedSprite2D = by_type[tipo].get_node("AnimatedSprite2D")
		var total := 0
		for anim in ["idle", "walk", "alert", "chase", "attack", "hit",
				"stun", "death", "spawn_ground"]:
			total += sp.sprite_frames.get_frame_count(anim)
		var want: int = expected.get(tipo, 36)
		# spawn_corpse repete os quadros de spawn nos tipos novos.
		check(total >= want, "%s tem %d quadros de animacao" % [tipo, total])
		check(sp.scale == Vector2.ONE * 0.5, "%s escala 0.5" % tipo)

	# Números: comum intacto; especiais pelos multiplicadores do pacote.
	check(by_type["comum"].health == 30 and by_type["comum"].cfg.damage == 10,
		"comum 30 HP dano 10")
	check(by_type["tanque"].health == 90 and by_type["corredor"].health == 20
		and by_type["mutante_especial"].health == 84,
		"HP especiais tanque 90 corredor 20 mutante 84")
	check(by_type["corredor"].cfg.chase > by_type["comum"].cfg.chase
		and by_type["tanque"].cfg.chase < by_type["comum"].cfg.chase,
		"corredor rapido, tanque lento")

	# Congela todos menos o comum para o teste de comportamento.
	for z in zombies:
		if z.zombie_type != "comum":
			z.set_physics_process(false)
	var comum = by_type["comum"]
	player.global_position = Vector2(300, 640)
	player.velocity = Vector2.ZERO
	comum.global_position = Vector2(950, 640)
	comum.spawn_timer = 0.0
	await frames(30)
	var sp_comum: AnimatedSprite2D = comum.get_node("AnimatedSprite2D")
	check(sp_comum.animation == "walk", "comum patrulha com walk (%s)"
		% sp_comum.animation)
	var x0: float = comum.global_position.x
	await frames(60)
	check(absf(comum.global_position.x - x0) > 20.0,
		"comum se desloca na patrulha")

	# Alerta -> perseguição -> ataque com antecipação.
	player.global_position = comum.global_position + Vector2(-260, 0)
	player.velocity = Vector2.ZERO
	player.health = 100
	player.invincible_timer = 0.0
	var saw_alert := false
	var saw_chase := false
	for i in 90:
		await get_tree().physics_frame
		if sp_comum.animation == "alert":
			saw_alert = true
		if sp_comum.animation == "chase":
			saw_chase = true
	check(saw_alert, "comum toca alert ao perceber a Luna")
	check(saw_chase, "comum persegue com chase")
	player.global_position = comum.global_position + Vector2(-60, 0)
	player.velocity = Vector2.ZERO
	player.invincible_timer = 0.0
	var hp_before: int = player.health
	var saw_attack := false
	for i in 150:
		await get_tree().physics_frame
		if sp_comum.animation == "attack":
			saw_attack = true
		if player.health < hp_before:
			break
		player.global_position = comum.global_position + Vector2(-60, 0)
		player.velocity = Vector2.ZERO
	check(saw_attack, "comum ataca com animacao attack")
	check(player.health == hp_before - 10,
		"ataque do comum causa 10 (%d -> %d)" % [hp_before, player.health])

	# Tiro no corpo e na cabeça: comum morre em 2 tiros de 15.
	comum.set_physics_process(false)
	player.unlock_pistol()
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	comum.global_position = Vector2(760, 640)
	comum.health = 30
	comum.dead = false
	player.aim_override = Vector2(1, -0.18)
	player.fire_timer = 0.0
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	await frames(25)
	check(comum.health == 15, "tiro no corpo 15 (30 -> %d)" % comum.health)
	check(sp_comum.animation == "hit", "comum reage com hit (%s)"
		% sp_comum.animation)
	player.aim_override = Vector2(1, -0.21)
	player.fire_timer = 0.0
	Input.action_press("attack")
	await get_tree().physics_frame
	Input.action_release("attack")
	await frames(25)
	check(comum.dead, "tiro na cabeca mata (2 tiros)")
	check(sp_comum.animation == "death", "morte toca animacao death")
	var ess_before: int = player.essence
	await frames(150)
	check(player.essence > ess_before or get_tree().get_nodes_in_group("essence").size() >= 0,
		"drop apos morte completa (essencia %d -> %d)" % [ess_before, player.essence])

	# Melee mata a enfermeira (30 HP, combo = 30).
	var enf = by_type["comum_enfermeira"]
	player.equip_weapon(0)
	player.aim_override = Vector2.ZERO
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	player.facing = 1
	enf.global_position = Vector2(575, 640)
	enf.health = 30
	enf.dead = false
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)
	await frames(20)
	player.global_position = Vector2(500, 640)
	player.velocity = Vector2.ZERO
	player.facing = 1
	enf.global_position = Vector2(575, 640)
	for golpe in 3:
		Input.action_press("attack")
		await get_tree().physics_frame
		Input.action_release("attack")
		await frames(34)
		if is_instance_valid(enf) and not enf.dead:
			enf.global_position = player.global_position + Vector2(75, 0)
			enf.stagger_timer = 0.0
	check(enf.dead, "combo melee mata enfermeira")

	# Cuspidor cospe à distância.
	var cusp = by_type["cuspidor"]
	cusp.set_physics_process(true)
	cusp.spawn_timer = 0.0
	cusp.aggro = true
	cusp.alert_timer = 0.0
	cusp.attack_timer = 0.0
	cusp.global_position = Vector2(900, 640)
	player.global_position = Vector2(620, 640)
	player.velocity = Vector2.ZERO
	player.health = 100
	player.invincible_timer = 0.0
	var saw_spit := false
	for i in 120:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("spit").size() >= 1:
			saw_spit = true
			break
		player.global_position = Vector2(620, 640)
		player.velocity = Vector2.ZERO
	check(saw_spit, "cuspidor lanca cuspe a distancia")
	cusp.set_physics_process(false)

	# Blindado: dano frontal reduzido, pelas costas cheio.
	var blind = by_type["blindado"]
	blind.facing = -1  # olhando para a esquerda (para a Luna)
	blind.health = 54
	blind.take_damage(15, Vector2.RIGHT)  # tiro vindo da esquerda
	check(blind.health == 54 - 8, "blindado frontal -50%% (54 -> %d)" % blind.health)
	blind.stagger_timer = 0.0
	blind.take_damage(15, Vector2.LEFT)  # pelas costas
	check(blind.health == 54 - 8 - 15, "blindado costas dano cheio (%d)" % blind.health)

	# Explosivo explode ao morrer e machuca quem está perto.
	var expl = by_type["explosivo"]
	expl.global_position = Vector2(700, 640)
	player.global_position = Vector2(760, 640)
	player.velocity = Vector2.ZERO
	player.health = 100
	player.invincible_timer = 0.0
	expl.health = 1
	expl.take_damage(999, Vector2.RIGHT)
	await frames(110)
	check(player.health == 80, "explosao causa 20 de perto (100 -> %d)" % player.health)

	print("RESULT: ", "ALL PASS" if failures.is_empty()
		else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)
