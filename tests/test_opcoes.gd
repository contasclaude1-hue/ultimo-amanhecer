extends Node
## Opções de volume: painel instancia/esconde, sliders aplicam no
## AudioServer na hora (linear->dB, 0% = -80 dB), teste sonoro
## dispara, salva em user://opcoes.cfg, zera os buses e
## apply_saved() restaura; Esc fecha e emite closed.
## Preserva o opcoes.cfg e os volumes reais: restaura tudo no fim.

const OptionsPanel := preload("res://scripts/options_panel.gd")
const CFG := "user://opcoes.cfg"
const BUSES := ["Master", "Musica", "Ambiente", "Efeitos", "Interface"]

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


func bus_db(bus_name: String) -> float:
	return AudioServer.get_bus_volume_db(
		AudioServer.get_bus_index(bus_name))


func approx(a: float, b: float, tol: float = 0.05) -> bool:
	return absf(a - b) <= tol


func _ready() -> void:
	await frames(3)
	# Backup do estado real (cfg + buses) p/ restaurar no fim.
	var cfg_existed := FileAccess.file_exists(CFG)
	var cfg_backup := FileAccess.get_file_as_bytes(CFG) \
		if cfg_existed else PackedByteArray()
	var db_backup := {}
	for b in BUSES:
		db_backup[b] = bus_db(b)

	# Conversão pura.
	check(OptionsPanel.percent_to_db(0.0) == -80.0,
		"0% = -80 dB (mudo)")
	check(approx(OptionsPanel.percent_to_db(100.0), 0.0),
		"100% = 0 dB")
	check(approx(OptionsPanel.percent_to_db(50.0),
		linear_to_db(0.5)), "50% = linear_to_db(0.5)")
	check(OptionsPanel.db_to_percent(-80.0) == 0.0
		and approx(OptionsPanel.db_to_percent(0.0), 100.0),
		"db_to_percent inverte")

	# Instancia escondido, abre sincronizado com os buses.
	var panel = OptionsPanel.new()
	add_child(panel)
	await frames(2)
	check(not panel.visible, "painel nasce escondido")
	check(panel.sliders.size() == 5, "5 sliders (um por bus)")
	panel.show_options()
	check(panel.visible and panel.is_open(), "show_options abre")
	check(approx(panel.get_volume_percent("Master"),
		OptionsPanel.current_percent("Master"), 1.0),
		"slider Geral sincronizado com o bus Master")

	# Mexer nos sliders aplica na hora + dispara teste sonoro.
	var audio := get_tree().root.get_node_or_null("Audio")
	var played_before: int = audio.played_count if audio else 0
	panel.sliders["Efeitos"].value = 50.0
	check(approx(bus_db("Efeitos"), linear_to_db(0.5)),
		"Efeitos 50%% -> %s dB no AudioServer" % snappedf(bus_db("Efeitos"), 0.01))
	if audio:
		check(audio.played_count > played_before,
			"teste sonoro de Efeitos disparou (tiro)")
	panel.sliders["Interface"].value = 0.0
	check(bus_db("Interface") == -80.0, "Interface 0% = -80 dB")
	panel.sliders["Musica"].value = 25.0
	check(approx(bus_db("Musica"), linear_to_db(0.25)),
		"Música 25%% -> %s dB" % snappedf(bus_db("Musica"), 0.01))
	panel.sliders["Ambiente"].value = 100.0
	check(approx(bus_db("Ambiente"), 0.0), "Ambiente 100% = 0 dB")
	panel.set_volume_percent("Master", 80.0)
	check(approx(bus_db("Master"), linear_to_db(0.8)),
		"Geral 80%% via API -> %s dB" % snappedf(bus_db("Master"), 0.01))

	# Salvou no cfg.
	check(FileAccess.file_exists(CFG), "user://opcoes.cfg existe")
	var cfg := ConfigFile.new()
	check(cfg.load(CFG) == OK, "opcoes.cfg carrega")
	check(float(cfg.get_value("volume", "efeitos", -1)) == 50.0
		and float(cfg.get_value("volume", "interface", -1)) == 0.0
		and float(cfg.get_value("volume", "musica", -1)) == 25.0
		and float(cfg.get_value("volume", "ambiente", -1)) == 100.0
		and float(cfg.get_value("volume", "geral", -1)) == 80.0,
		"cfg guarda os 5 percentuais")

	# Zera os buses e apply_saved() (estático, sem a tela) restaura.
	for b in BUSES:
		AudioServer.set_bus_volume_db(
			AudioServer.get_bus_index(b), -30.0)
	check(OptionsPanel.apply_saved(), "apply_saved retorna true")
	check(approx(bus_db("Master"), linear_to_db(0.8))
		and approx(bus_db("Musica"), linear_to_db(0.25))
		and approx(bus_db("Ambiente"), 0.0)
		and approx(bus_db("Efeitos"), linear_to_db(0.5))
		and bus_db("Interface") == -80.0,
		"apply_saved restaurou os 5 buses")

	# Sem arquivo, apply_saved não mexe em nada.
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(CFG))
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("Efeitos"), -12.0)
	check(not OptionsPanel.apply_saved()
		and approx(bus_db("Efeitos"), -12.0),
		"sem cfg, apply_saved preserva os buses")

	# Esc fecha e emite closed; hide() também.
	var closed_count := [0]
	panel.closed.connect(func() -> void: closed_count[0] += 1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	panel._input(esc)
	check(not panel.visible and closed_count[0] == 1,
		"Esc fecha e emite closed")
	panel.show_options()
	panel.hide_options()
	check(not panel.visible and closed_count[0] == 2,
		"hide_options() fecha e emite closed")

	# Restaura estado real.
	panel.queue_free()
	for b in BUSES:
		AudioServer.set_bus_volume_db(
			AudioServer.get_bus_index(b), db_backup[b])
	if cfg_existed:
		var f := FileAccess.open(CFG, FileAccess.WRITE)
		f.store_buffer(cfg_backup)
		f.close()
	elif FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(CFG))

	await frames(3)
	if failures.is_empty():
		print("ALL PASS test_opcoes")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
