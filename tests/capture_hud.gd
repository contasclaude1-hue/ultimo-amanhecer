extends Node
## Conferência visual do HUD organizado + Fase 2 (screenshots /tmp).
var main: Node2D
var player: Node2D


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		"/tmp/hud-" + name + ".png")
	print("SHOT ", name)


func goto(x: float, y: float = 640.0) -> void:
	player.global_position = Vector2(x, y)
	player.velocity = Vector2.ZERO
	await wait(0.7)


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.set_meta("force_menu", true)
	add_child(main)
	await wait(0.6)
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
	await shot("menu")
	main.show_phase_select()
	await wait(0.4)
	await shot("selecao")
	main.hide_phase_select()
	main.start_game()
	await wait(1.2)
	await shot("fase1-hud")
	# Troca para a Fase 2 como o jogador faria na seleção.
	main.choose_phase(2)
	await wait(0.8)
	for child in get_children():
		if child.get("phase") == 2:
			main = child
	player = main.get_node("Player")
	for z in get_tree().get_nodes_in_group("enemy"):
		z.set_physics_process(false)
		z.health = 10000
	await wait(1.2)
	await shot("fase2-spawn")
	# HUD completo: pistola equipada, essência, aviso central, nome
	# do zumbi visível.
	player.unlock_weapon(1)
	player.equip_weapon(1)
	player.essence = 7
	main.show_toast("Pistola desbloqueada!")
	await goto(620)
	for z in get_tree().get_nodes_in_group("enemy"):
		if z.zombie_type == "comum":
			z.global_position = Vector2(880, 640)
			z.name_label.visible = true
			break
	await wait(0.5)
	await shot("fase2-hud")
	await goto(1520, 720)
	await wait(0.8)
	await shot("fase2-agua")
	await goto(2474)
	await shot("fase2-escada")
	await goto(3400)
	await shot("fase2-loja")
	main.open_shop()
	await wait(0.4)
	await shot("loja-tela")
	main.close_shop()
	main.toggle_pause()
	await wait(0.4)
	await shot("pausa")
	main.toggle_pause()
	player.play_victory()
	await wait(0.6)
	await shot("vitoria")
	get_tree().quit()
