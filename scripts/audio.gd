extends Node
## Gerenciador de áudio (Pacote de Áudio do ChatGPT, 15/12/2026).
## Autoload "Audio". Buses: Master (-1 dB) <- Musica, Efeitos,
## Ambiente, Interface (0 dB), conforme eventos-audio.json.
## play(evento, pos): variação sem repetir a anterior, pitch leve
## 0,96-1,04 nos efeitos, anti-empilhamento (intervalo mínimo e
## teto de vozes por evento). Música dinâmica: 3 stems sincronizados
## por fase (exploração/perseguição/combate) com crossfade ~1,1s;
## menu com loop próprio; vitória/game over como stingers.
## Ambiente: cama da fase + loop extra + pontuais esparsos.
## Nenhum gameplay alterado: só reprodução de sons dos eventos
## que já existiam.

const AudioData := preload("res://scripts/audio_data.gd")
const BASE := "res://assets/audio/"
const POOL_SIZE := 24
const POOL2D_SIZE := 16
const MAX_SAME_EVENT := 3
const MIN_INTERVAL := 0.045

var _pool: Array[AudioStreamPlayer] = []
var _pool2d: Array[AudioStreamPlayer2D] = []
var _last_variant := {}
var _last_played := {}
var _stream_cache := {}
var played_count := 0  # testes: quantos sons dispararam

var _music_players: Array[AudioStreamPlayer] = []
var _music_targets: Array[float] = []
var _music_phase := 0
var music_state := "exploracao"
var _menu_player: AudioStreamPlayer
var _stinger_player: AudioStreamPlayer
var _amb_players: Array[AudioStreamPlayer] = []
var _amb_phase := 0
var _pontual_timer := 8.0
var _low_health_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_pool.append(p)
	for i in POOL2D_SIZE:
		var p := AudioStreamPlayer2D.new()
		p.bus = "Efeitos"
		p.max_distance = 950.0
		p.attenuation = 1.1
		add_child(p)
		_pool2d.append(p)
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = -60.0
		add_child(p)
		_music_players.append(p)
		_music_targets.append(-60.0)
	_menu_player = AudioStreamPlayer.new()
	_menu_player.bus = "Musica"
	add_child(_menu_player)
	_stinger_player = AudioStreamPlayer.new()
	_stinger_player.bus = "Musica"
	add_child(_stinger_player)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambiente"
		add_child(p)
		_amb_players.append(p)
	_low_health_player = AudioStreamPlayer.new()
	_low_health_player.bus = "Interface"
	add_child(_low_health_player)


func _ensure_buses() -> void:
	AudioServer.set_bus_volume_db(0, -1.0)
	for name in ["Musica", "Efeitos", "Ambiente", "Interface"]:
		if AudioServer.get_bus_index(name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, "Master")
			AudioServer.set_bus_volume_db(idx, 0.0)


func set_bus_volume(bus_name: String, db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, clampf(db, -40.0, 6.0))


func _stream(path: String, loop: bool) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path]
	var stream: AudioStream = load(BASE + path)
	if stream is AudioStreamOggVorbis:
		stream.loop = loop
	elif stream is AudioStreamWAV and loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_stream_cache[path] = stream
	return stream


## Toca um evento do catálogo. pos != INF usa player 2D posicional.
func play(event: String, pos: Vector2 = Vector2.INF,
		vol_offset: float = 0.0) -> bool:
	var entry: Array = AudioData.EVENTS.get(event, [])
	if entry.is_empty():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(event, -10.0)) < MIN_INTERVAL:
		return false
	var files: Array = entry[0]
	var idx := randi() % files.size()
	if files.size() > 1 and idx == int(_last_variant.get(event, -1)):
		idx = (idx + 1) % files.size()
	_last_variant[event] = idx
	_last_played[event] = now
	var stream := _stream(files[idx], bool(entry[3]))
	var vol := float(entry[2]) + vol_offset
	var pitch := randf_range(0.96, 1.04) \
		if entry[1] == "Efeitos" else 1.0
	if pos != Vector2.INF:
		var busy_same := 0
		for p in _pool2d:
			if p.playing and p.stream == stream:
				busy_same += 1
		if busy_same >= MAX_SAME_EVENT:
			return false
		for p in _pool2d:
			if not p.playing:
				p.stream = stream
				p.bus = entry[1]
				p.volume_db = vol
				p.pitch_scale = pitch
				p.global_position = pos
				p.play()
				played_count += 1
				return true
		return false
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.bus = entry[1]
			p.volume_db = vol
			p.pitch_scale = pitch
			p.play()
			played_count += 1
			return true
	return false


# ---------- música dinâmica e ambiente ----------

func start_menu_music() -> void:
	_stop_phase_music()
	if _menu_player.playing:
		return
	_menu_player.stream = _stream(
		"musica/musica_menu_loop.ogg", true)
	_menu_player.volume_db = -18.0
	_menu_player.play()


func start_phase_music(phase: int) -> void:
	if _music_phase == phase and _music_players[0].playing:
		_menu_player.stop()
		return
	_menu_player.stop()
	_music_phase = phase
	var keys := ["01_cidade", "02_hospital", "03_metro",
		"04_industria", "05_ponte", "06_floresta", "07_base",
		"08_laboratorio"]
	var key: String = keys[clampi(phase, 1, 8) - 1]
	var names := ["exploracao_loop", "perseguicao_stem_loop",
		"combate_stem_loop"]
	for i in 3:
		_music_players[i].stream = _stream(
			"musica/fases/%s/musica_%s_%s.ogg" % [key, key, names[i]],
			true)
		_music_players[i].volume_db = -60.0
		_music_players[i].play()  # os 3 juntos, sincronizados
	music_state = "exploracao"
	_apply_music_targets(true)


func _stop_phase_music() -> void:
	_music_phase = 0
	for p in _music_players:
		p.stop()


func set_music_state(state: String) -> void:
	if state == music_state or _music_phase == 0:
		return
	music_state = state
	_apply_music_targets(false)


func _apply_music_targets(instant: bool) -> void:
	# Volumes sugeridos do pacote: base -18, perseguição -22,
	# combate -21; camadas inativas em silêncio (-60).
	_music_targets[0] = -18.0
	_music_targets[1] = -22.0 if music_state != "exploracao" else -60.0
	_music_targets[2] = -21.0 if music_state == "combate" else -60.0
	if instant:
		for i in 3:
			_music_players[i].volume_db = _music_targets[i]


func play_stinger(event: String) -> void:
	var entry: Array = AudioData.EVENTS.get(event, [])
	if entry.is_empty():
		return
	_stinger_player.stream = _stream(entry[0][0], false)
	_stinger_player.volume_db = float(entry[2])
	_stinger_player.play()
	played_count += 1


func start_ambience(phase: int) -> void:
	if _amb_phase == phase and _amb_players[0].playing:
		return
	_amb_phase = phase
	var beds := ["01_cidade", "02_hospital", "03_metro",
		"04_industria", "05_ponte", "06_floresta", "07_base",
		"08_laboratorio"]
	var bed := "ambiente/fases/ambiente_%s_loop.ogg" \
		% beds[clampi(phase, 1, 8) - 1]
	_amb_players[0].stream = _stream(bed, true)
	_amb_players[0].volume_db = -23.0
	_amb_players[0].play()
	var extras := ["vento_ruinas", "goteira", "goteira",
		"vento_ruinas", "vento_ruinas", "vento_ruinas",
		"vento_ruinas", "goteira"]
	var extra := "ambiente/loops/ambiente_%s_loop.ogg" \
		% extras[clampi(phase, 1, 8) - 1]
	_amb_players[1].stream = _stream(extra, true)
	_amb_players[1].volume_db = -26.0
	_amb_players[1].play()
	_pontual_timer = randf_range(6.0, 12.0)


func stop_ambience() -> void:
	_amb_phase = 0
	for p in _amb_players:
		p.stop()


func set_low_health(active: bool) -> void:
	if active and not _low_health_player.playing:
		var entry: Array = AudioData.EVENTS.get(
			"ui_vida_baixa_loop", [])
		if not entry.is_empty():
			_low_health_player.stream = _stream(entry[0][0], true)
			_low_health_player.volume_db = float(entry[2])
			_low_health_player.play()
	elif not active and _low_health_player.playing:
		_low_health_player.stop()


func _process(delta: float) -> void:
	# Crossfade dos stems (~1,1s) sem reiniciar nenhum stream.
	for i in 3:
		var p := _music_players[i]
		if p.playing:
			p.volume_db = move_toward(p.volume_db,
				_music_targets[i], delta * 38.0)
	# Pontuais de ambiente esparsos, conforme a fase.
	if _amb_phase > 0 and not get_tree().paused:
		_pontual_timer -= delta
		if _pontual_timer <= 0.0:
			_pontual_timer = randf_range(8.0, 18.0)
			var options := ["ambiente_passaro", "ambiente_corvo",
				"ambiente_trovao_distante", "ambiente_porta_rangendo"] \
				if _amb_phase == 1 else ["ambiente_gota",
				"ambiente_lampada_falhando", "ambiente_bip_monitor",
				"ambiente_estrutura_rangendo", "ambiente_faisca"]
			play(options[randi() % options.size()])
