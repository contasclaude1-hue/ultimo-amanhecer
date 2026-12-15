extends CanvasLayer
## Tela de opções de volume (pt-BR), módulo reutilizável.
##
## Escolha: CanvasLayer (layer 90) com PROCESS_MODE_ALWAYS — fica
## acima do jogo/HUD e responde mesmo com a árvore pausada (menu de
## pausa). A UI é montada em código; nenhum .tscn é necessário.
##
## Uso pelo main:
##   const OptionsPanel := preload("res://scripts/options_panel.gd")
##   # no _ready do main (depois dos autoloads, p/ o Audio não
##   # sobrescrever o Master salvo com o padrão de -1 dB):
##   OptionsPanel.apply_saved()
##   var opcoes := OptionsPanel.new()
##   add_child(opcoes)            # nasce escondido
##   opcoes.closed.connect(...)   # opcional
##   opcoes.show_options()        # abre (sincroniza sliders c/ buses)
##   opcoes.hide_options()        # fecha (salva + emite closed)
##   # Esc ou botão Voltar também fecham. Se o main trata Esc p/
##   # pausar, ele deve ignorar o Esc enquanto opcoes.visible.
##
## Sliders 0-100% por bus: Geral (Master), Música (Musica),
## Ambiente, Efeitos, Interface. Aplica no AudioServer na hora
## (linear -> dB; 0% = -80 dB, mudo) e salva em user://opcoes.cfg
## a cada ajuste. Sem arquivo salvo, apply_saved() não mexe em nada
## (preserva o padrão do mixer: Master -1 dB, demais 0 dB) e os
## sliders abrem refletindo os buses atuais (Geral ~89%).
##
## Teste sonoro ao ajustar (com throttle) e ao soltar o slider,
## usando eventos do autoload Audio quando ele existe:
##   Geral/Interface -> ui_confirmar, Efeitos -> arma_pistola_tiro,
##   Ambiente -> ambiente_bip_monitor, Música -> bip curto próprio
##   roteado no bus Musica (não há evento curto nesse bus; a música
##   já tocando também reflete o ajuste). Sem o autoload Audio, tudo
##   cai para o bip próprio no bus correspondente — não quebra.

signal closed

const CFG_PATH := "user://opcoes.cfg"
const CFG_SECTION := "volume"
const MUTE_DB := -80.0
const TEST_THROTTLE_MS := 300

# Ordem de exibição: [bus, rótulo pt-BR, chave no cfg, evento teste]
const ROWS := [
	["Master", "Geral", "geral", "ui_confirmar"],
	["Musica", "Música", "musica", ""],
	["Ambiente", "Ambiente", "ambiente", "ambiente_bip_monitor"],
	["Efeitos", "Efeitos", "efeitos", "arma_pistola_tiro"],
	["Interface", "Interface", "interface", "ui_confirmar"],
]

const PAINEL_TEX := "res://assets/mundo/interface/elementos/ui_hud_painel.png"
const BOTAO_TEX := {
	"normal": "res://assets/mundo/interface/elementos/ui_botao_normal.png",
	"hover": "res://assets/mundo/interface/elementos/ui_botao_hover.png",
	"pressed": "res://assets/mundo/interface/elementos/ui_botao_pressionado.png",
}

var sliders := {}        # bus -> HSlider
var _value_labels := {}  # bus -> Label ("50%")
var _syncing := false    # true ao sincronizar UI sem disparar lógica
var _last_test_ms := {}  # bus -> ticks do último teste sonoro
var _beep_player: AudioStreamPlayer


# ---------- conversão e persistência (estáticas, sem a tela) ----------

static func percent_to_db(pct: float) -> float:
	if pct <= 0.0:
		return MUTE_DB
	return linear_to_db(clampf(pct, 0.0, 100.0) / 100.0)


static func db_to_percent(db: float) -> float:
	if db <= MUTE_DB + 1.0:
		return 0.0
	return clampf(db_to_linear(db) * 100.0, 0.0, 100.0)


## Garante os buses do jogo mesmo sem o autoload Audio ter rodado.
static func ensure_buses() -> void:
	for bus_name in ["Musica", "Efeitos", "Ambiente", "Interface"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
			AudioServer.set_bus_volume_db(idx, 0.0)


## Aplica um percentual (0-100) direto no AudioServer.
## Não usa Audio.set_bus_volume: ele limita a -40 dB e aqui
## 0% precisa ser mudo de verdade (-80 dB).
static func apply_percent(bus_name: String, pct: float) -> void:
	ensure_buses()
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, percent_to_db(pct))


static func current_percent(bus_name: String) -> float:
	ensure_buses()
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return 100.0
	return db_to_percent(AudioServer.get_bus_volume_db(idx))


## Lê user://opcoes.cfg -> {bus: percentual}. {} se não existir.
static func load_saved(path: String = CFG_PATH) -> Dictionary:
	var out := {}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return out
	for row in ROWS:
		if cfg.has_section_key(CFG_SECTION, row[2]):
			out[row[0]] = clampf(
				float(cfg.get_value(CFG_SECTION, row[2])), 0.0, 100.0)
	return out


## Salva {bus: percentual} em user://opcoes.cfg.
static func save_values(values: Dictionary,
		path: String = CFG_PATH) -> Error:
	var cfg := ConfigFile.new()
	cfg.load(path)  # preserva outras seções/chaves, se houver
	for row in ROWS:
		if values.has(row[0]):
			cfg.set_value(CFG_SECTION, row[2],
				clampf(float(values[row[0]]), 0.0, 100.0))
	return cfg.save(path)


## Boot: restaura os volumes salvos. Sem arquivo, não altera os
## buses (retorna false). Chamar no _ready do main, depois dos
## autoloads — o Audio._ready põe o Master em -1 dB e apagaria
## um Master salvo se isto rodasse antes dele.
static func apply_saved(path: String = CFG_PATH) -> bool:
	var saved := load_saved(path)
	if saved.is_empty():
		return false
	for bus_name in saved:
		apply_percent(bus_name, saved[bus_name])
	return true


# ---------- painel ----------

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	ensure_buses()
	_build_ui()
	_beep_player = AudioStreamPlayer.new()
	_beep_player.stream = _make_beep()
	add_child(_beep_player)
	_sync_from_buses()


func show_options() -> void:
	_sync_from_buses()
	visible = true
	if sliders.has("Master"):
		sliders["Master"].grab_focus()


func hide_options() -> void:
	if not visible:
		return
	_save_current()
	visible = false
	closed.emit()


# Nota: não sobrescrever hide()/show() nativos do CanvasLayer
# (warning tratado como erro neste projeto). hide() nativo esconde
# sem salvar/emitir closed — prefira hide_options().


func is_open() -> bool:
	return visible


func get_volume_percent(bus_name: String) -> float:
	if sliders.has(bus_name):
		return sliders[bus_name].value
	return current_percent(bus_name)


## Ajusta um bus pela API (slider, AudioServer e cfg juntos).
func set_volume_percent(bus_name: String, pct: float,
		play_test: bool = false) -> void:
	pct = clampf(pct, 0.0, 100.0)
	if sliders.has(bus_name):
		_syncing = true
		sliders[bus_name].value = pct
		_syncing = false
		_update_value_label(bus_name, pct)
	apply_percent(bus_name, pct)
	_save_current()
	if play_test:
		_play_test(bus_name, true)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (
			event is InputEventKey and event.pressed
			and not event.echo
			and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		hide_options()


func _on_slider_changed(bus_name: String, pct: float) -> void:
	_update_value_label(bus_name, pct)
	if _syncing:
		return
	apply_percent(bus_name, pct)
	_save_current()
	_play_test(bus_name, false)


func _on_slider_drag_ended(bus_name: String, _changed: bool) -> void:
	if _syncing:
		return
	_save_current()
	_play_test(bus_name, true)


func _save_current() -> void:
	var values := {}
	for row in ROWS:
		values[row[0]] = get_volume_percent(row[0])
	save_values(values)


func _sync_from_buses() -> void:
	_syncing = true
	for row in ROWS:
		var pct := current_percent(row[0])
		if sliders.has(row[0]):
			sliders[row[0]].value = pct
		_update_value_label(row[0], pct)
	_syncing = false


func _update_value_label(bus_name: String, pct: float) -> void:
	if _value_labels.has(bus_name):
		_value_labels[bus_name].text = "%d%%" % int(round(pct))


# ---------- teste sonoro ----------

func _play_test(bus_name: String, force: bool) -> void:
	var now := Time.get_ticks_msec()
	if not force and now - int(_last_test_ms.get(bus_name, -10000)) \
			< TEST_THROTTLE_MS:
		return
	_last_test_ms[bus_name] = now
	var event := ""
	for row in ROWS:
		if row[0] == bus_name:
			event = row[3]
	# Sem referenciar o identificador Audio: se o autoload não
	# existir (teste isolado), cai para o bip próprio.
	var audio := get_tree().root.get_node_or_null("Audio") \
		if is_inside_tree() else null
	if event != "" and audio != null and audio.has_method("play"):
		var vol_offset := -6.0 if event == "arma_pistola_tiro" else 0.0
		if audio.play(event, Vector2.INF, vol_offset):
			return
	_beep(bus_name)


func _beep(bus_name: String) -> void:
	if _beep_player == null:
		return
	_beep_player.bus = bus_name
	_beep_player.volume_db = -14.0
	_beep_player.stop()
	_beep_player.play()


## Bip curto (880 Hz, 0,12 s, com fade) gerado em código.
func _make_beep() -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * 0.12)
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var t := float(i) / rate
		var fade := 1.0 - float(i) / frames
		var sample := sin(TAU * 880.0 * t) * fade * 0.6
		data.encode_s16(i * 2, int(sample * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


# ---------- construção da UI ----------

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 480)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Opções"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color",
		Color(0.96, 0.82, 0.55))
	vbox.add_child(title)

	for row in ROWS:
		vbox.add_child(_make_row(row[0], row[1]))
	for toggle in [["laser", "Mira laser nas armas"], ["barras_hp", "Barra de HP dos inimigos"]]:
		var chk := CheckBox.new()
		chk.text = toggle[1]
		chk.add_theme_font_size_override("font_size", 16)
		chk.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
		var cfg0 := ConfigFile.new()
		chk.button_pressed = true
		if cfg0.load(CFG_PATH) == OK:
			chk.button_pressed = bool(cfg0.get_value("jogabilidade", toggle[0], true))
		var key: String = toggle[0]
		chk.toggled.connect(func(on: bool) -> void:
			var cfg := ConfigFile.new()
			cfg.load(CFG_PATH)
			cfg.set_value("jogabilidade", key, on)
			cfg.save(CFG_PATH))
		vbox.add_child(chk)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var btn_center := CenterContainer.new()
	vbox.add_child(btn_center)
	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(220, 50)
	voltar.add_theme_font_size_override("font_size", 17)
	voltar.add_theme_color_override("font_color",
		Color(0.95, 0.96, 0.97))
	voltar.add_theme_color_override("font_hover_color",
		Color(1.0, 0.9, 0.65))
	for state in BOTAO_TEX:
		voltar.add_theme_stylebox_override(state,
			_button_style(state))
	voltar.add_theme_stylebox_override("focus",
		_button_style("hover"))
	voltar.pressed.connect(hide_options)
	btn_center.add_child(voltar)


func _make_row(bus_name: String, label_text: String) -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)

	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(104, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color",
		Color(0.92, 0.94, 0.96))
	hbox.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = 100.0
	slider.custom_minimum_size = Vector2(0, 34)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", _track_style(
		Color(0.16, 0.18, 0.22, 0.95)))
	slider.add_theme_stylebox_override("grabber_area", _track_style(
		Color(0.93, 0.68, 0.32, 0.95)))
	slider.add_theme_stylebox_override("grabber_area_highlight",
		_track_style(Color(1.0, 0.78, 0.42, 1.0)))
	slider.value_changed.connect(
		func(v: float) -> void: _on_slider_changed(bus_name, v))
	slider.drag_ended.connect(
		func(changed: bool) -> void:
			_on_slider_drag_ended(bus_name, changed))
	hbox.add_child(slider)
	sliders[bus_name] = slider

	var value_label := Label.new()
	value_label.text = "100%"
	value_label.custom_minimum_size = Vector2(54, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.add_theme_color_override("font_color",
		Color(0.96, 0.82, 0.55))
	hbox.add_child(value_label)
	_value_labels[bus_name] = value_label
	return hbox


func _track_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 4
	s.corner_radius_top_right = 4
	s.corner_radius_bottom_left = 4
	s.corner_radius_bottom_right = 4
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _panel_style() -> StyleBox:
	if ResourceLoader.exists(PAINEL_TEX):
		var s := StyleBoxTexture.new()
		s.texture = load(PAINEL_TEX)
		# Preserva os cantos com parafuso da placa (384x128).
		s.texture_margin_left = 52
		s.texture_margin_right = 52
		s.texture_margin_top = 34
		s.texture_margin_bottom = 34
		# Padding fica com o MarginContainer interno.
		s.content_margin_left = 0
		s.content_margin_right = 0
		s.content_margin_top = 0
		s.content_margin_bottom = 0
		return s
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.08, 0.1, 0.13, 0.97)
	flat.border_color = Color(0.93, 0.68, 0.32)
	flat.set_border_width_all(2)
	flat.set_corner_radius_all(10)
	return flat


func _button_style(state: String) -> StyleBox:
	var path: String = BOTAO_TEX[state]
	if ResourceLoader.exists(path):
		var s := StyleBoxTexture.new()
		s.texture = load(path)
		s.texture_margin_left = 30
		s.texture_margin_right = 30
		s.texture_margin_top = 16
		s.texture_margin_bottom = 16
		return s
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.14, 0.17, 0.21) if state == "normal" \
		else Color(0.2, 0.24, 0.3)
	flat.border_color = Color(0.93, 0.68, 0.32)
	flat.set_border_width_all(1)
	flat.set_corner_radius_all(8)
	return flat
