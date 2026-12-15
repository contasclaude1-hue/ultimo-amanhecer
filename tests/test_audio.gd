extends Node
## Áudio (15/12/2026): buses, streams do pacote carregam, eventos
## disparam sem erro, anti-empilhamento, música dinâmica em stems
## sincronizados com crossfade, ambiente em loop, vida baixa.

var failures: Array[String] = []


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	await frames(3)
	for bus_name in ["Master", "Musica", "Efeitos", "Ambiente",
			"Interface"]:
		check(AudioServer.get_bus_index(bus_name) >= 0,
			"bus %s existe" % bus_name)
	check(absf(AudioServer.get_bus_volume_db(0) + 1.0) < 0.01,
		"Master em -1 dB")
	var data = load("res://scripts/audio_data.gd")
	var events: Dictionary = data.EVENTS
	check(events.size() >= 270,
		"%d eventos do pacote ligados" % events.size())
	# Todos os arquivos referenciados existem e carregam.
	var missing := 0
	var total_files := 0
	for event in events:
		for f in events[event][0]:
			total_files += 1
			if not ResourceLoader.exists("res://assets/audio/" + f):
				missing += 1
	check(missing == 0,
		"%d arquivos referenciados, 0 faltando" % total_files)
	# Um evento de cada categoria dispara.
	var before: int = Audio.played_count
	for event in ["luna_pulo", "luna_passo_asfalto", "combate_soco_ar",
			"arma_pistola_tiro", "arma_besta_tiro",
			"arma_espingarda_recarga", "zumbi_comum_gemido",
			"zumbi_mutante_morte", "zumbi_explosivo_explosao",
			"item_bau_abrir", "item_checkpoint_ativado",
			"ui_confirmar", "ambiente_gota"]:
		check(Audio.play(event, Vector2(100, 640)),
			"dispara %s" % event)
		await frames(4)
	check(Audio.played_count >= before + 13,
		"13 sons dispararam (%d)" % (Audio.played_count - before))
	# Anti-empilhamento: mesmo evento em rajada não empilha tudo.
	var b2: int = Audio.played_count
	for i in 20:
		Audio.play("arma_submetralhadora_tiro", Vector2(100, 640))
	check(Audio.played_count - b2 <= 3,
		"anti-empilhamento limita rajada (%d)"
		% (Audio.played_count - b2))
	# Música dinâmica da Fase 2: 3 stems tocando juntos.
	Audio.start_phase_music(2)
	await frames(5)
	var stems_playing := 0
	for p in Audio._music_players:
		if p.playing:
			stems_playing += 1
	check(stems_playing == 3, "3 stems sincronizados tocando")
	check(Audio._music_players[0].volume_db > -30.0
		and Audio._music_players[2].volume_db < -50.0,
		"exploração audível, combate em silêncio")
	Audio.set_music_state("combate")
	check(Audio.music_state == "combate"
		and Audio._music_targets[2] == -21.0,
		"estado combate mira -21 dB no stem")
	await get_tree().create_timer(1.4).timeout
	check(Audio._music_players[2].volume_db > -30.0,
		"crossfade subiu o stem de combate (%.1f dB)"
		% Audio._music_players[2].volume_db)
	Audio.set_music_state("exploracao")
	# Ambiente + vida baixa + stingers + menu.
	Audio.start_ambience(2)
	await frames(3)
	check(Audio._amb_players[0].playing
		and Audio._amb_players[1].playing,
		"cama do hospital + goteira em loop")
	Audio.set_low_health(true)
	await frames(3)
	check(Audio._low_health_player.playing, "loop de vida baixa liga")
	Audio.set_low_health(false)
	check(not Audio._low_health_player.playing,
		"loop de vida baixa desliga")
	Audio.play_stinger("musica_vitoria")
	await frames(3)
	check(Audio._stinger_player.playing, "stinger de vitória toca")
	Audio.start_menu_music()
	await frames(3)
	check(Audio._menu_player.playing, "música do menu toca")
	if failures.is_empty():
		print("ALL PASS test_audio")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
