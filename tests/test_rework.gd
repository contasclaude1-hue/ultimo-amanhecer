extends Node
## Rework total de animações da Luna: 25 animações + todas as mecânicas
## (walk, jump/fall/land, dash, crouch, climb, swim, cast/shoot/charge,
## reload, block/parry, hurt, stun, death/revive, interact, victory)
## e regressões (combo sem mana, tiro na cabeça).

var failures: Array[String] = []
var player: Node2D
var sprite: AnimatedSprite2D
var main: Node2D

const EXPECTED := {
	"idle": [60, 60.0, true], "run": [30, 60.0, true],
	"walk": [28, 30.0, true], "jump": [16, 30.0, false],
	"fall": [16, 30.0, true], "land": [16, 30.0, false],
	"dash": [16, 40.0, false], "crouch": [12, 12.0, true],
	"crouch_walk": [24, 24.0, true], "climb": [24, 24.0, true],
	"swim": [24, 24.0, true], "punch": [30, 60.0, false],
	"kick": [30, 60.0, false], "cast": [24, 60.0, false],
	"shoot": [24, 60.0, false], "charge": [30, 60.0, false],
	"reload": [30, 60.0, false], "block": [30, 60.0, false],
	"parry": [18, 60.0, false], "hurt": [16, 30.0, false],
	"stun": [28, 30.0, true], "death": [30, 30.0, false],
	"revive": [30, 30.0, false], "interact": [24, 30.0, false],
	"victory": [30, 30.0, true],
}


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	Input.action_release(action)


func teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO


func settle(pos: Vector2) -> void:
	teleport(pos)
	await frames(12)
	teleport(Vector2(pos.x, player.global_position.y))


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	sprite = player.get_node("AnimatedSprite2D")
	var zombies := get_tree().get_nodes_in_group("enemy")
	check(zombies.size() == 4, "4 zumbis na fase")
	for z in zombies:
		z.set_physics_process(false)  # congela IA durante os testes
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1100, 360)
	motion.global_position = Vector2(1100, 360)
	Input.parse_input_event(motion)

	await _test_animations()
	await _test_walk_run()
	await _test_jump_fall_land()
	await _test_dash()
	await _test_crouch()
	await _test_climb()
	await _test_swim()
	await _test_cast_shoot_charge()
	await _test_reload()
	await _test_block_parry(zombies[0])
	await _test_hurt_stun()
	await _test_interact()
	await _test_victory_debug()
	await _test_combo_headshot(zombies[0])
	await _test_death_revive()
	await _test_victory_clear(zombies)

	print("RESULT: ", "ALL PASS" if failures.is_empty() else "FAILURES %s" % str(failures))
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_animations() -> void:
	var sf := sprite.sprite_frames
	check(sf.get_animation_names().size() == 25,
		"25 animacoes (%d)" % sf.get_animation_names().size())
	var table_ok := true
	for anim_name in EXPECTED:
		var spec: Array = EXPECTED[anim_name]
		if not sf.has_animation(anim_name) \
				or sf.get_frame_count(anim_name) != int(spec[0]) \
				or absf(sf.get_animation_speed(anim_name) - float(spec[1])) > 0.01 \
				or sf.get_animation_loop(anim_name) != bool(spec[2]):
			table_ok = false
			print("  tabela errada: ", anim_name)
	check(table_ok, "contagens/FPS/loop das 25 animacoes")
	# Cada animação avança de quadro (física pausada p/ não sobrescrever).
	player.set_physics_process(false)
	var advance_ok := true
	for anim_name in EXPECTED:
		sprite.speed_scale = 1.0
		sprite.play(anim_name)
		await frames(10)
		if sprite.frame == 0 and sprite.is_playing():
			advance_ok = false
			print("  nao avancou: ", anim_name)
	check(advance_ok, "todas as animacoes avancam de quadro")
	sprite.speed_scale = 1.0
	player.set_physics_process(true)
	await settle(Vector2(300, 640))


func _test_walk_run() -> void:
	await settle(Vector2(250, 640))
	var x0: float = player.global_position.x
	Input.action_press("walk")
	Input.action_press("move_right")
	await frames(45)
	var walk_dx: float = player.global_position.x - x0
	var walk_anim: String = sprite.animation
	Input.action_release("walk")
	Input.action_release("move_right")
	await settle(Vector2(250, 640))
	x0 = player.global_position.x
	Input.action_press("move_right")
	await frames(45)
	var run_dx: float = player.global_position.x - x0
	var run_anim: String = sprite.animation
	Input.action_release("move_right")
	check(walk_anim == "walk", "Ctrl+A/D usa walk (%s)" % walk_anim)
	check(run_anim == "run", "A/D usa run (%s)" % run_anim)
	check(walk_dx > 40.0 and walk_dx < run_dx * 0.7,
		"walk lento vs run (%.0fpx vs %.0fpx em 0,75s)" % [walk_dx, run_dx])


func _test_jump_fall_land() -> void:
	await settle(Vector2(300, 640))
	await frames(25)  # land anterior expira
	var seen := {}
	Input.action_press("jump")
	for i in 110:
		await get_tree().physics_frame
		seen[sprite.animation] = true
		if i == 25:
			Input.action_release("jump")
	check(seen.has("jump"), "subida usa jump")
	check(seen.has("fall"), "descida usa fall")
	check(seen.has("land"), "pouso usa land")
	check(player.is_on_floor(), "pousou no chao")


func _test_dash() -> void:
	await settle(Vector2(250, 640))
	await frames(25)
	player.dash_cooldown_timer = 0.0
	var x0: float = player.global_position.x
	Input.action_press("move_right")
	await tap("dash")
	var seen_dash := false
	for i in 20:
		await get_tree().physics_frame
		if sprite.animation == "dash":
			seen_dash = true
	Input.action_release("move_right")
	check(seen_dash, "dash usa anim dash")
	check(player.global_position.x - x0 > 90.0,
		"dash deslocou %.0fpx" % (player.global_position.x - x0))
	check(get_tree().get_nodes_in_group("dash_ghost").size() > 0,
		"dash deixa rastro (fantasmas)")


func _test_crouch() -> void:
	await settle(Vector2(300, 640))
	Input.action_press("crouch")
	await frames(8)
	check(player.crouching and sprite.animation == "crouch",
		"S agacha (%s)" % sprite.animation)
	var shape: CollisionShape2D = player.get_node("CollisionShape2D")
	var crouch_h: float = (shape.shape as CapsuleShape2D).height
	check(crouch_h < 60.0, "hitbox menor agachada (%.0fpx)" % crouch_h)
	var x0: float = player.global_position.x
	Input.action_press("move_right")
	await frames(30)
	check(sprite.animation == "crouch_walk",
		"A/D agachada usa crouch_walk (%s)" % sprite.animation)
	check(player.global_position.x - x0 > 25.0, "andou agachada")
	Input.action_release("move_right")
	Input.action_release("crouch")
	await frames(8)
	check(not player.crouching
		and (shape.shape as CapsuleShape2D).height > 80.0,
		"soltar S levanta e hitbox volta")


func _test_climb() -> void:
	await settle(Vector2(620, 640))
	Input.action_press("move_up")
	await frames(25)
	check(player.climbing, "W perto da escada escala (sem pular)")
	check(sprite.animation == "climb", "anim climb (%s)" % sprite.animation)
	check(player.global_position.y < 580.0,
		"subiu a escada (y=%.0f)" % player.global_position.y)
	for i in 80:
		await get_tree().physics_frame
		if not player.climbing:
			break
	Input.action_release("move_up")
	await frames(10)
	check(not player.climbing and player.global_position.y < 560.0
		and player.is_on_floor(),
		"saiu no topo da escada sobre a plataforma (y=%.0f)" % player.global_position.y)


func _test_swim() -> void:
	teleport(Vector2(1375, 770))
	await frames(12)
	check(player.in_water, "entrou na agua da piscina")
	check(sprite.animation == "swim", "anim swim (%s)" % sprite.animation)
	var y0: float = player.global_position.y
	Input.action_press("move_up")
	await frames(35)
	Input.action_release("move_up")
	check(player.global_position.y < y0 - 40.0,
		"W nada para cima (y %.0f -> %.0f)" % [y0, player.global_position.y])
	teleport(Vector2(1375, 835))
	player.velocity = Vector2.ZERO
	await frames(8)
	check(player.submerged and sprite.modulate.b > sprite.modulate.r,
		"submersa com tint azulado")
	Input.action_press("move_down")
	await frames(20)
	Input.action_release("move_down")
	check(player.in_water, "S mergulha sem sair da agua")
	# Sair pulando perto da superfície.
	teleport(Vector2(1375, 705))
	player.velocity = Vector2.ZERO
	await frames(6)
	await tap("jump")
	await frames(18)
	check(player.global_position.y < 660.0,
		"Espaco sai da agua pulando (y=%.0f)" % player.global_position.y)


func _test_cast_shoot_charge() -> void:
	await settle(Vector2(500, 640))
	player.mana = 100.0
	player.shoot_timer = 0.0
	var seen := {}
	Input.action_press("shoot")
	await frames(2)
	Input.action_release("shoot")
	check(player.mana <= 90.5, "F rapido gasta mana no cast (%.1f)" % player.mana)
	var saw_projectile := false
	for i in 35:
		await get_tree().physics_frame
		seen[sprite.animation] = true
		if get_tree().get_nodes_in_group("projectile").size() > 0:
			saw_projectile = true
	check(seen.has("cast") or seen.has("shoot"),
		"cast/shoot tocaram (%s)" % str(seen.keys()))
	check(saw_projectile,
		"projetil saiu apos cast+shoot")
	check(player.last_shot_damage == 10 and player.last_shot_scale == 1.0,
		"tiro rapido dano 10 escala 1")
	# Segurar F carrega: bola maior e mais forte.
	await frames(30)
	player.mana = 100.0
	player.shoot_timer = 0.0
	Input.action_press("shoot")
	await frames(55)  # cast 0,2s + ~0,7s de charge
	check(player.charging and sprite.animation == "charge",
		"segurar F entra em charge (%s)" % sprite.animation)
	Input.action_release("shoot")
	await frames(6)
	check(player.last_shot_damage > 15 and player.last_shot_scale > 1.3,
		"charge solta bola maior/forte (dano %d, escala %.2f)"
		% [player.last_shot_damage, player.last_shot_scale])
	check(player.mana < 85.0, "charge gastou mana extra (%.1f)" % player.mana)


func _test_reload() -> void:
	await settle(Vector2(500, 640))
	await frames(25)
	player.mana = 10.0
	player.reload_cooldown_timer = 0.0
	player.velocity = Vector2.ZERO
	await tap("reload")
	await frames(10)
	check(sprite.animation == "reload", "R usa anim reload (%s)" % sprite.animation)
	await frames(35)
	check(player.mana > 50.0, "reload restaurou mana (%.1f)" % player.mana)
	check(player.reload_cooldown_timer > 0.0, "reload entrou em cooldown")


func _test_block_parry(zombie: Node2D) -> void:
	await settle(Vector2(500, 640))
	player.health = 100
	player.invincible_timer = 0.0
	Input.action_press("block")
	await frames(22)  # janela de parry (0,18s) expira: vira block
	check(player.blocking and sprite.animation == "block",
		"botao direito segurado usa block (%s)" % sprite.animation)
	player.take_damage(10, player.global_position + Vector2(50, 0))
	check(player.health == 97,
		"block reduz 70%% do dano (100 -> %d)" % player.health)
	Input.action_release("block")
	await frames(5)
	# Parry: apertar dentro da janela anula e atordoa o zumbi.
	zombie.global_position = player.global_position + Vector2(75, 0)
	zombie.stun_timer = 0.0
	zombie.set_physics_process(true)
	player.health = 100
	player.invincible_timer = 0.0
	Input.action_press("block")
	await frames(2)
	player.take_damage(10, zombie.global_position, zombie)
	check(player.health == 100, "parry anula o dano")
	check(sprite.animation == "parry", "anim parry (%s)" % sprite.animation)
	check(zombie.stun_timer > 0.5,
		"parry atordoa o zumbi (%.2fs)" % zombie.stun_timer)
	Input.action_release("block")
	await frames(5)
	zombie.set_physics_process(false)
	zombie.stun_timer = 0.0


func _test_hurt_stun() -> void:
	await settle(Vector2(500, 640))
	player.health = 100
	player.invincible_timer = 0.0
	player.take_damage(10, player.global_position + Vector2(50, 0))
	check(player.health == 90 and sprite.animation == "hurt",
		"dano normal toca hurt sem atordoar")
	check(player.stun_timer <= 0.0, "dano de zumbi (10) nao atordoa")
	await frames(30)
	player.health = 100
	player.invincible_timer = 0.0
	player.take_damage(25, player.global_position + Vector2(50, 0))
	check(player.stun_timer > 0.5 and sprite.animation == "stun",
		"dano forte (25) atordoa com anim stun")
	await frames(85)
	check(player.stun_timer <= 0.0, "stun termina e devolve controle")


func _test_interact() -> void:
	await settle(Vector2(330, 640))
	var ess0: int = player.essence
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	var seen_interact := sprite.animation == "interact"
	await frames(60)
	check(seen_interact, "E perto do bau usa interact")
	check(player.essence == ess0 + 5,
		"bau deu +5 essencia (%d -> %d)" % [ess0, player.essence])
	check(main.chest_opened, "bau abriu (mudou de cor)")


func _test_victory_debug() -> void:
	await settle(Vector2(500, 640))
	await tap("victory_debug")
	await frames(4)
	check(sprite.animation == "victory", "V (debug) usa victory")
	await frames(135)
	check(sprite.animation == "idle",
		"depois da comemoracao volta ao idle (%s)" % sprite.animation)


func _test_combo_headshot(zombie: Node2D) -> void:
	# Regressão: combo sem mana + tiro na cabeça acerta.
	await settle(Vector2(500, 640))
	player.facing = 1
	sprite.flip_h = false
	zombie.global_position = Vector2(575, 640)
	zombie.health = 500
	zombie.dead = false
	zombie.stagger_timer = 0.0
	player.mana = 100.0
	var hp0: int = zombie.health
	for golpe in 3:
		await tap("attack")
		await frames(34)
		zombie.global_position = player.global_position + Vector2(75, 0)
		zombie.stagger_timer = 0.0
	await frames(20)
	check(player.mana > 99.0, "combo nao gastou mana (%.1f)" % player.mana)
	check(zombie.health <= hp0 - 30,
		"combo soco/soco/chute causou 30 (%d -> %d)" % [hp0, zombie.health])
	zombie.health = 30
	zombie.global_position = Vector2(950, 640)
	var proj := Area2D.new()
	proj.set_script(load("res://scripts/projectile.gd"))
	proj.global_position = Vector2(800, 640 - 158)  # altura da cabeça
	add_child(proj)
	proj.launch(Vector2.RIGHT, 920.0)
	await frames(40)
	check(zombie.health == 20,
		"tiro na cabeca acerta (30 -> %d)" % zombie.health)


func _test_death_revive() -> void:
	await settle(Vector2(500, 640))
	player.health = 10
	player.invincible_timer = 0.0
	player.take_damage(10, player.global_position + Vector2(50, 0))
	check(player.dead and sprite.animation == "death",
		"morrer toca death")
	await frames(40)
	check(sprite.animation == "death" and player.dead,
		"death segura no chao antes do respawn")
	var saw_revive := false
	for i in 220:
		await get_tree().physics_frame
		if sprite.animation == "revive":
			saw_revive = true
		if saw_revive and player.revive_timer <= 0.0 and not player.dead:
			break
	check(saw_revive, "respawn toca revive")
	check(not player.dead and player.health == 100,
		"revive devolve controle com vida cheia")


func _test_victory_clear(zombies: Array) -> void:
	await settle(Vector2(500, 640))
	for z in zombies:
		if is_instance_valid(z) and not z.dead:
			z.health = 1
			z.take_damage(999, Vector2.RIGHT)
	var saw_victory := false
	for i in 160:
		await get_tree().physics_frame
		if sprite.animation == "victory":
			saw_victory = true
			break
	check(main.victory_shown and saw_victory,
		"derrotar os 4 zumbis toca victory")
