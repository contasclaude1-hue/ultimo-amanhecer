extends Node
## Pacote Mundo e Complementos (15/12/2026): menu principal -> jogo,
## pausa, checkpoint salvando respawn, loja "em breve", morte ->
## revive no checkpoint, vitória, complementos armados das 7 armas
## (climb/swim/block/parry/stun/interact/victory/crouch_walk) e
## cenário do pacote presente. Submetralhadora segue sem fire_*.

var failures: Array[String] = []
var main: Node2D
var player: Node2D
var sprite: AnimatedSprite2D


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
	main.set_meta("force_menu", true)
	add_child(main)
	await frames(3)
	player = main.get_node("Player")
	sprite = player.get_node("AnimatedSprite2D")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	# Menu principal aberto e jogo pausado.
	check(main.menu_open and main.menu_layer.visible,
		"menu principal visível ao abrir")
	check(get_tree().paused, "jogo pausado atrás do menu")
	main.start_game()
	await get_tree().create_timer(0.8).timeout
	check(not main.menu_open and not get_tree().paused,
		"Jogar -> carregando -> jogo rodando")
	# Cenário do pacote.
	var parallax := 0
	var sprites := 0
	for node in main.get_children():
		if node is ParallaxBackground:
			parallax = node.get_child_count()
		if node is Sprite2D:
			sprites += 1
	check(parallax == 5, "5 camadas de parallax (%d)" % parallax)
	check(sprites > 40, "tiles/decoracao do pacote (%d sprites)" % sprites)
	check(main.checkpoint_sprite != null and main.shop_prompt != null,
		"checkpoint e loja presentes")
	# Pausa liga/desliga.
	main.toggle_pause()
	check(main.pause_open and get_tree().paused, "pausa abre")
	main.toggle_pause()
	check(not main.pause_open and not get_tree().paused, "pausa fecha")
	# Loja abre/fecha sem economia.
	main.open_shop()
	check(main.shop_open and main.shop_layer.visible, "loja abre")
	main.close_shop()
	check(not main.shop_open and not get_tree().paused, "loja fecha")
	# Checkpoint salva respawn.
	player.global_position = main.CHECKPOINT_POS
	await frames(3)
	main.activate_checkpoint()
	check(main.checkpoint_active
		and main.respawn_point.distance_to(main.CHECKPOINT_POS) < 30.0,
		"checkpoint salva o respawn")
	# Complementos armados: 7 armas x 8 estados x 3 poses.
	var states := ["climb", "swim", "block", "parry", "stun",
		"interact", "victory", "crouch_walk"]
	for id in range(1, 8):
		player.unlock_weapon(id)
		var key: String = player.weapon_key(id)
		for state in states:
			var anim: String = key + "__" + state
			check(sprite.sprite_frames.has_animation(anim)
				and sprite.sprite_frames.get_frame_count(anim) == 3,
				"%s %s 3 poses" % [key, state])
	# Estado armado em uso: climb com pistola.
	player.equip_weapon(1)
	await frames(30)
	player._play_state("climb")
	check(sprite.animation == "pistola__climb",
		"climb armado toca (%s)" % sprite.animation)
	player._play_state("victory")
	check(sprite.animation == "pistola__victory",
		"victory armado toca (%s)" % sprite.animation)
	# Submetralhadora continua sem fire_* (lacuna documentada).
	player.unlock_weapon(2)
	check(not sprite.sprite_frames.has_animation(
		"submetralhadora__fire_horizontal"),
		"submetralhadora sem fire_* (pendente)")
	# Morte -> tela de morte -> revive no checkpoint.
	player.global_position = Vector2(3000, 640)
	player.invincible_timer = 0.0
	player.health = 5
	player.take_damage(50, player.global_position + Vector2(50, 0))
	check(player.dead, "Luna morre")
	await get_tree().create_timer(2.4).timeout
	check(not player.dead and player.health == player.MAX_HEALTH,
		"revive com HP cheio")
	check(player.global_position.distance_to(main.CHECKPOINT_POS) < 60.0,
		"renasce no checkpoint (%s)" % player.global_position)
	# Vitória mostra a tela do pacote.
	main._on_victory_started()
	await frames(2)
	check(main.victory_layer.visible, "tela de vitória visível")
	if failures.is_empty():
		print("ALL PASS test_mundo")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
