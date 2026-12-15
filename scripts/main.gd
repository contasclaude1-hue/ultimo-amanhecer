extends Node2D
## Fase 1 — Cidade destruída (Pacote Mundo e Complementos, 15/12/2026).
## Cenário com arte do pacote: parallax em 5 camadas, chão/plataformas
## modulares alinhados aos Rect2 existentes (física/layout intactos),
## escada, água animada, placas de tutorial desenhadas, checkpoint
## (acampamento salva o respawn), loja visual "em breve", HUD/menus
## com skins do pacote (menu principal, pausa, morte, vitória).
## Baús: essência x=360, 7 armas (pistola 820, submetralhadora 1120,
## espingarda 1550, rifle de assalto 2050, rifle de precisão 2320,
## besta 2820, improvisada 3050) e munição x=1700/2700.

const LADDER_RECT := Rect2(596, 520, 48, 120)
const WATER_RECT := Rect2(1305, 652, 140, 208)
const CHEST_POS := Vector2(360, 640)
const AMMO_CHEST_POS := [Vector2(1700, 640), Vector2(2700, 640)]
const CHECKPOINT_POS := Vector2(1250, 640)
const SHOP_POS := Vector2(1850, 640)
const WeaponData := preload("res://scripts/weapon_data.gd")
const FONT := preload(
	"res://assets/mundo/interface/fontes/DejaVuSans-Bold.ttf")
# Baús de arma na ordem de desbloqueio do pacote.
const WEAPON_CHESTS := [[1, 820], [2, 1120], [3, 1550], [4, 2050],
	[5, 2320], [6, 2820], [7, 3050]]
# Placas de tutorial desenhadas do pacote: [arquivo, x]
const SIGNS := [
	["movimento", 240], ["pulo", 500], ["interagir", 730],
	["mira", 905], ["ataque", 1025], ["corpo_a_corpo", 1480],
	["recarga", 1780], ["cura", 2200],
]

# Menu principal só quando a fase é a cena raiz (jogo de verdade) ou
# quando o roteiro de vídeo pede; testes instanciam direto no jogo.
var start_with_menu := true
var menu_open := false
var pause_open := false
var shop_open := false
var respawn_point := Vector2(180, 620)
var checkpoint_active := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menus respondem na pausa
	_build_parallax()
	_build_level()
	_ready_etapa2()
	_build_overlays()
	if start_with_menu and get_tree().current_scene == self:
		show_menu()
	elif start_with_menu and has_meta("force_menu"):
		show_menu()


func _tex(path: String) -> Texture2D:
	return load(path)


func _sprite(path: String, pos: Vector2, scale_v: Vector2,
		z: int = 0, modulate_c: Color = Color.WHITE) -> Sprite2D:
	var spr := Sprite2D.new()
	spr.texture = _tex(path)
	spr.position = pos
	spr.scale = scale_v
	spr.z_index = z
	spr.modulate = modulate_c
	add_child(spr)
	return spr


# ---------- cenário: parallax, chão, plataformas, decoração ----------

func _build_parallax() -> void:
	var bg := ParallaxBackground.new()
	add_child(bg)
	# [arquivo, fator, z, y, alpha] — lençóis 2560x720 espelhados.
	var layers := [
		["ceu", Vector2(0.04, 0.10), -100, -30.0, 1.0],
		["distante", Vector2(0.25, 0.40), -80, -170.0, 1.0],
		["medio", Vector2(0.55, 0.40), -60, -170.0, 1.0],
		["decoracao", Vector2(0.78, 0.40), -25, -170.0, 0.95],
		["frente", Vector2(1.08, 0.40), 6, -170.0, 0.75],
	]
	for entry in layers:
		var layer := ParallaxLayer.new()
		layer.motion_scale = entry[1]
		layer.motion_mirroring = Vector2(2560, 0)
		bg.add_child(layer)
		var spr := Sprite2D.new()
		spr.texture = _tex(
			"res://assets/mundo/fase1/cenario_01_cidade_%s.png"
			% entry[0])
		spr.centered = false
		spr.position = Vector2(0, entry[3])
		spr.z_index = entry[2]
		spr.modulate.a = entry[4]
		layer.add_child(spr)


func _build_level() -> void:
	# Chão principal com o buraco da piscina (x1300-1450).
	_add_platform(Rect2(-200, 640, 1500, 120), "chao")
	_add_platform(Rect2(1450, 640, 1950, 120), "chao")
	# Plataformas em alturas variadas (Rect2 intactos).
	for rect in [Rect2(420, 520, 220, 28), Rect2(760, 430, 200, 28),
			Rect2(1080, 340, 200, 28), Rect2(1560, 520, 220, 28),
			Rect2(1920, 430, 200, 28), Rect2(2260, 340, 200, 28),
			Rect2(2580, 460, 260, 28)]:
		_add_platform(rect, "plataforma")
	# Paredes nas bordas + fundo do tanque da piscina.
	_add_platform(Rect2(-240, 0, 40, 760), "parede")
	_add_platform(Rect2(3400, 0, 40, 760), "parede")
	_add_platform(Rect2(1300, 860, 150, 44), "plataforma")
	# Subsolo escuro (parede do pacote escurecida) sob o chão.
	for x in range(-240, 3440, 256):
		_sprite("res://assets/mundo/fase1/tile_01_cidade_parede_centro.png",
			Vector2(x + 128, 756 + 128), Vector2.ONE, -3,
			Color(0.20, 0.19, 0.22))
	# Paredes do tanque.
	for x in [1296.0, 1454.0]:
		_sprite("res://assets/mundo/fase1/tile_01_cidade_parede_centro.png",
			Vector2(x, 770), Vector2(0.25, 1.05), -2,
			Color(0.55, 0.6, 0.68))
	_decorate()
	_build_ladder()
	_build_water()
	_build_checkpoint()
	_build_shop()
	_build_chests()
	_build_signs()
	_build_ambient_fx()


func _add_platform(rect: Rect2, kind: String) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size / 2.0
	add_child(body)
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = rect.size
	shape.shape = rect_shape
	body.add_child(shape)
	if kind == "chao":
		# Tampas nas pontas + centro/variacao repetidos (512px).
		var x := rect.position.x
		var end := rect.position.x + rect.size.x
		_ground_tile("chao_esquerda", x, rect.position.y)
		x += 200.0
		var flip := false
		while x + 512.0 < end - 120.0:
			_ground_tile("chao_variacao" if flip else "chao_centro",
				x, rect.position.y)
			x += 512.0
			flip = not flip
		_ground_tile("chao_centro", end - 512.0, rect.position.y)
		_ground_tile("chao_direita", end - 200.0, rect.position.y)
	elif kind == "plataforma":
		# Laje do pacote esticada ao Rect2, topo na superfície física.
		var spr := Sprite2D.new()
		spr.texture = _tex(
			"res://assets/mundo/fase1/tile_01_cidade_plataforma_longa.png")
		spr.centered = false
		spr.position = rect.position + Vector2(0, -6)
		spr.scale = Vector2(rect.size.x / 256.0,
			(rect.size.y + 14.0) / 40.0)
		spr.z_index = -1
		add_child(spr)
	else:  # parede lateral: parede do pacote atrás do limite
		var y := rect.position.y
		while y < rect.position.y + rect.size.y:
			_sprite(
				"res://assets/mundo/fase1/tile_01_cidade_parede_centro.png",
				Vector2(rect.get_center().x, y + 128),
				Vector2(0.55, 1.0), -2, Color(0.8, 0.78, 0.8))
			y += 256.0


func _ground_tile(name: String, x: float, top: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = _tex(
		"res://assets/mundo/fase1/tile_01_cidade_%s.png" % name)
	spr.centered = false
	spr.position = Vector2(x, top)
	spr.z_index = -1
	add_child(spr)


func _decorate() -> void:
	# Decoração da fase + obstáculos compartilhados (só visual).
	var decor := [
		["fase1/tile_01_cidade_decoracao_01", 300, 0.85],
		["fase1/tile_01_cidade_decoracao_02", 980, 0.85],
		["fase1/tile_01_cidade_decoracao_03", 1750, 0.8],
		["fase1/tile_01_cidade_decoracao_04", 2900, 0.85],
		["fase1/tile_01_cidade_decoracao_03", 700, 0.7],
		["fase1/tile_01_cidade_decoracao_01", 1930, 0.75],
	]
	for entry in decor:
		var spr := _sprite("res://assets/mundo/%s.png" % entry[0],
			Vector2(entry[1], 640), Vector2.ONE * entry[2], -1)
		spr.offset = Vector2(0, -88)
	_sprite("res://assets/mundo/compartilhados/obstaculo_poste_00.png",
		Vector2(1520, 640), Vector2.ONE * 0.85, -1).offset = \
		Vector2(0, -150)
	_sprite("res://assets/mundo/compartilhados/obstaculo_onibus_00.png",
		Vector2(2620, 640), Vector2.ONE * 0.72, -2).offset = \
		Vector2(0, -96)
	_sprite("res://assets/mundo/compartilhados/obstaculo_barril_00.png",
		Vector2(1040, 640), Vector2.ONE * 0.55, 0).offset = \
		Vector2(0, -80)
	_sprite("res://assets/mundo/compartilhados/obstaculo_pneus_00.png",
		Vector2(1980, 640), Vector2.ONE * 0.6, 0).offset = \
		Vector2(0, -70)
	_sprite("res://assets/mundo/compartilhados/obstaculo_escombro_00.png",
		Vector2(2380, 640), Vector2.ONE * 0.7, 0).offset = \
		Vector2(0, -60)
	_sprite("res://assets/mundo/compartilhados/obstaculo_vegetacao_00.png",
		Vector2(560, 640), Vector2.ONE * 0.7, 0).offset = \
		Vector2(0, -60)


func _sign(text: String, pos: Vector2, size: int = 15) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.z_index = 4
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(1, 0.96, 0.85))
	label.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label


func _build_ladder() -> void:
	# Escada desenhada do pacote sobre o LADDER_RECT existente.
	var spr := _sprite(
		"res://assets/mundo/compartilhados/obstaculo_escada_centro_00.png",
		Vector2(620, 583), Vector2(1.35, 0.88), 0)
	spr.offset = Vector2(0, -22)
	_sign("Escada: W sobe / S desce", Vector2(520, 486))


func _anim_sprite(prefix: String, count: int, fps: float,
		pos: Vector2, scale_v: Vector2, z: int) -> AnimatedSprite2D:
	var anim := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fx")
	frames.set_animation_speed("fx", fps)
	frames.set_animation_loop("fx", true)
	for i in count:
		frames.add_frame("fx", _tex("%s_%02d.png" % [prefix, i]))
	anim.sprite_frames = frames
	anim.position = pos
	anim.scale = scale_v
	anim.z_index = z
	anim.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(anim)
	anim.play("fx")
	return anim


func _build_water() -> void:
	# Volume translúcido + superfície animada do pacote (4 quadros).
	var volume := TextureRect.new()
	volume.texture = _tex(
		"res://assets/mundo/efeitos/efeito_ambiente_agua_volume.png")
	volume.position = WATER_RECT.position
	volume.size = WATER_RECT.size
	volume.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	volume.stretch_mode = TextureRect.STRETCH_TILE
	volume.modulate = Color(0.75, 0.9, 1, 0.38)
	volume.z_index = 3
	add_child(volume)
	_anim_sprite(
		"res://assets/mundo/efeitos/efeito_ambiente_agua_superficie",
		4, 7.5, Vector2(WATER_RECT.get_center().x, WATER_RECT.position.y + 8),
		Vector2(WATER_RECT.size.x / 256.0, 0.8), 4)
	_sprite(
		"res://assets/mundo/efeitos/efeito_ambiente_agua_espuma.png",
		Vector2(WATER_RECT.get_center().x, WATER_RECT.position.y + 26),
		Vector2(0.6, 0.6), 4, Color(1, 1, 1, 0.8))
	_sign("Água: W/S nada, Espaço sai", Vector2(1246, 612))


func _build_ambient_fx() -> void:
	# Efeitos leves do pacote: fogo no barril, folhas, neblina.
	_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_fogo",
		4, 12.0, Vector2(1040, 586), Vector2.ONE * 0.55, 1)
	_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_folhas",
		4, 6.0, Vector2(700, 470), Vector2.ONE * 1.4, 5)
	_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_folhas",
		4, 6.0, Vector2(2300, 430), Vector2.ONE * 1.4, 5)
	var fog := _anim_sprite(
		"res://assets/mundo/efeitos/efeito_ambiente_neblina",
		4, 3.0, Vector2(1600, 560), Vector2(2.6, 1.1), 5)
	fog.modulate.a = 0.35
	_sprite("res://assets/mundo/efeitos/efeito_ambiente_raio_sol.png",
		Vector2(420, 330), Vector2.ONE * 1.6, -20,
		Color(1, 1, 1, 0.35))


# ---------- checkpoint e loja ----------

var checkpoint_sprite: Sprite2D
var checkpoint_prompt: Label
var checkpoint_glow: AnimatedSprite2D
var shop_prompt: Label


func _build_checkpoint() -> void:
	checkpoint_sprite = _sprite(
		"res://assets/mundo/checkpoint/checkpoint_acampamento_inativo.png",
		CHECKPOINT_POS, Vector2.ONE * 0.5, -1)
	checkpoint_sprite.offset = Vector2(0, -176)
	checkpoint_glow = _anim_sprite(
		"res://assets/mundo/checkpoint/efeito_ambiente_checkpoint",
		4, 6.0, CHECKPOINT_POS + Vector2(0, -56),
		Vector2.ONE * 0.42, 1)
	checkpoint_glow.modulate.a = 0.75
	checkpoint_glow.visible = false
	_sign("Checkpoint", CHECKPOINT_POS + Vector2(-52, -212))
	checkpoint_prompt = _sign("[E] ativar o checkpoint",
		CHECKPOINT_POS + Vector2(-92, -186))
	checkpoint_prompt.visible = false


func activate_checkpoint() -> void:
	if checkpoint_active:
		return
	checkpoint_active = true
	respawn_point = CHECKPOINT_POS + Vector2(0, -20)
	checkpoint_sprite.texture = _tex(
		"res://assets/mundo/checkpoint/checkpoint_acampamento_ativo.png")
	checkpoint_glow.visible = true
	checkpoint_prompt.visible = false
	show_toast("Checkpoint ativado! A Luna renasce aqui.")


func _build_shop() -> void:
	var bench := _sprite(
		"res://assets/mundo/loja/loja_bancada_ativa.png",
		SHOP_POS, Vector2.ONE * 0.46, -1)
	bench.offset = Vector2(0, -176)
	_sign("Laboratório portátil", SHOP_POS + Vector2(-86, -212))
	shop_prompt = _sign("[E] ver a loja",
		SHOP_POS + Vector2(-58, -186))
	shop_prompt.visible = false


# ---------- baús e placas ----------

var chest_node: Node2D
var chest_prompt: Label
var chest_opened := false
var chests: Array = []


func _build_chests() -> void:
	_make_chest("essence", 0, CHEST_POS, "[E] abrir o baú")
	for entry in WEAPON_CHESTS:
		_make_chest("weapon", entry[0], Vector2(entry[1], 640),
			"[E] abrir o baú de arma")
	for pos in AMMO_CHEST_POS:
		_make_chest("ammo", 0, pos, "[E] abrir o baú de munição")


func _chest_texture(kind: String, state: String) -> Texture2D:
	var name := "arma" if kind == "weapon" else \
		("municao" if kind == "ammo" else "essencia")
	return load("res://assets/itens/item_bau_%s_%s.png" % [name, state])


func _make_chest(kind: String, weapon_id: int, pos: Vector2,
		prompt_text: String) -> void:
	var node := Node2D.new()
	node.name = "Chest_" + kind + "_" + str(int(pos.x))
	node.position = pos
	node.z_index = 1
	node.add_to_group("chest")
	node.set_meta("opened", false)
	node.set_meta("kind", kind)
	if weapon_id > 0:
		node.set_meta("weapon_id", weapon_id)
	add_child(node)
	var spr := Sprite2D.new()
	spr.texture = _chest_texture(kind, "fechado")
	spr.offset = Vector2(0, -176)
	spr.scale = Vector2.ONE * 0.32
	node.add_child(spr)
	var icon_node: Sprite2D = null
	if kind == "weapon":
		var key: String = WeaponData.ORDER[weapon_id - 1]
		icon_node = Sprite2D.new()
		icon_node.texture = load("res://assets/icones/icone_%s.png" % key)
		icon_node.position = Vector2(0, -92)
		icon_node.scale = Vector2.ONE * 0.5
		node.add_child(icon_node)
		_sign(str(WeaponData.STATS[key]["name"]), pos + Vector2(-52, -148))
	elif kind == "ammo":
		icon_node = Sprite2D.new()
		icon_node.texture = load(
			"res://assets/icones/icone_caixa_municao.png")
		icon_node.position = Vector2(0, -92)
		icon_node.scale = Vector2.ONE * 0.5
		node.add_child(icon_node)
		_sign("Munição", pos + Vector2(-34, -148))
	elif kind == "essence":
		icon_node = Sprite2D.new()
		icon_node.texture = load("res://assets/icones/icone_essencia.png")
		icon_node.position = Vector2(0, -92)
		icon_node.scale = Vector2.ONE * 0.5
		node.add_child(icon_node)
		_sign("Essência", pos + Vector2(-38, -148))
	var prompt := _sign(prompt_text, pos + Vector2(-72, -122))
	prompt.visible = false
	chests.append({"node": node, "sprite": spr, "prompt": prompt,
		"kind": kind, "pos": pos, "opened": false, "icon": icon_node,
		"open_timer": 0.0})
	if kind == "essence":
		chest_node = node
		chest_prompt = prompt


func _build_signs() -> void:
	# Placas desenhadas do pacote (texto já pintado na arte).
	for entry in SIGNS:
		var spr := _sprite(
			"res://assets/mundo/placas/obstaculo_placa_%s_00.png"
			% entry[0],
			Vector2(entry[1], 640), Vector2.ONE * 0.30, 0)
		spr.offset = Vector2(0, -176)


# ---------- zumbis, HUD, morte/respawn, vitória ----------

const ZombieScene := preload("res://scenes/zombie.tscn")
const SPAWN_POINT := Vector2(180, 620)

var player: Node2D = null
var health_bar: Control
var health_fill: TextureRect
var essence_label: Label
var weapon_label: Label
var weapon_hint: Label
var weapon_icon: TextureRect
var toast_label: Label
var _toast_timer := 0.0
var death_label: Label
var victory_label: Label
var zombies_remaining := 0
var victory_shown := false
var _victory_token := 0
var _prev_health := 100
var low_health_overlay: TextureRect
var damage_flash: TextureRect
var _damage_flash_timer := 0.0
const BAR_WIDTH := 260.0


func _ready_etapa2() -> void:
	player = $Player
	player.z_index = 2
	player.ladder_rect = LADDER_RECT
	player.water_rect = WATER_RECT
	_spawn_zombies()
	_build_hud()
	player.died.connect(_on_player_died)
	player.interacted.connect(_on_player_interacted)
	player.notify.connect(show_toast)
	player.victory_started.connect(_on_victory_started)


const ZOMBIE_SPAWNS := [
	["comum", 950], ["comum_enfermeira", 1180], ["corredor", 1620],
	["rastejante", 1880], ["cuspidor", 2140], ["explosivo", 2400],
	["blindado", 2640], ["tanque", 2900], ["mutante_especial", 3140],
]


func _spawn_zombies() -> void:
	for entry in ZOMBIE_SPAWNS:
		var zombie := ZombieScene.instantiate()
		zombie.zombie_type = entry[0]
		zombie.position = Vector2(entry[1], 640)
		add_child(zombie)
		zombies_remaining += 1
		zombie.died.connect(_on_zombie_died)


func _hud_label(parent: Node, pos: Vector2, size: int,
		color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label


func _hud_tex(parent: Node, path: String, pos: Vector2,
		size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = _tex(path)
	rect.position = pos
	rect.size = size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	parent.add_child(rect)
	return rect


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	# Painel de vida/essência com skins do pacote.
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(14, 10), Vector2(420, 92))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_vida_moldura.png",
		Vector2(34, 24), Vector2(BAR_WIDTH + 20, 40))
	health_bar = Control.new()
	health_bar.position = Vector2(44, 30)
	health_bar.size = Vector2(BAR_WIDTH, 28)
	health_bar.clip_contents = true
	hud.add_child(health_bar)
	health_fill = _hud_tex(health_bar,
		"res://assets/mundo/interface/elementos/ui_hud_vida_preenchimento.png",
		Vector2.ZERO, Vector2(BAR_WIDTH, 28))
	_hud_tex(hud, "res://assets/icones/icone_essencia.png",
		Vector2(38, 66), Vector2(24, 24))
	essence_label = _hud_label(hud, Vector2(72, 66), 22,
		Color(0.6, 1.0, 0.8))
	essence_label.text = "Essência: 0"
	_hud_label(hud, Vector2(300, 66), 17, Color(1, 0.95, 0.85)).text = \
		"Fase 1 — Cidade destruída"
	# Painel da arma (canto inferior direito).
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(876, 612), Vector2(392, 98))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_slot_normal.png",
		Vector2(894, 626), Vector2(70, 70))
	weapon_icon = TextureRect.new()
	weapon_icon.position = Vector2(898, 630)
	weapon_icon.size = Vector2(62, 62)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud.add_child(weapon_icon)
	weapon_label = _hud_label(hud, Vector2(976, 628), 21,
		Color(1, 0.95, 0.85))
	weapon_label.text = "Desarmada"
	weapon_hint = _hud_label(hud, Vector2(976, 662), 15,
		Color(1, 0.88, 0.5))
	weapon_hint.text = "clique: soco/soco/chute"
	# Vinheta de vida baixa + flash de dano do pacote.
	low_health_overlay = _hud_tex(hud,
		"res://assets/mundo/interface/dano/ui_dano_vinheta_vida_baixa.png",
		Vector2.ZERO, Vector2(1280, 720))
	low_health_overlay.visible = false
	damage_flash = _hud_tex(hud,
		"res://assets/mundo/interface/dano/ui_dano_flash_00.png",
		Vector2.ZERO, Vector2(1280, 720))
	damage_flash.visible = false
	toast_label = _hud_label(hud, Vector2(240, 150), 34,
		Color(1.0, 0.9, 0.55))
	toast_label.size = Vector2(800, 48)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.visible = false


func show_toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_label.modulate.a = 1.0
	_toast_timer = 2.4


# ---------- telas: menu, pausa, loja, morte, vitória, carregando ----------

var menu_layer: CanvasLayer
var pause_layer: CanvasLayer
var shop_layer: CanvasLayer
var death_layer: CanvasLayer
var victory_layer: CanvasLayer
var loading_layer: CanvasLayer


func _overlay_layer(layer_no: int) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = layer_no
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	layer.visible = false
	return layer


func _overlay_bg(layer: CanvasLayer, path: String,
		alpha: float = 1.0) -> void:
	var bg := _hud_tex(layer, path, Vector2.ZERO, Vector2(1280, 720))
	bg.modulate.a = alpha


func _menu_button(layer: CanvasLayer, name: String, pos: Vector2,
		callable: Callable) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _tex(
		"res://assets/mundo/interface/botoes/ui_botao_%s_normal.png"
		% name)
	button.texture_hover = _tex(
		"res://assets/mundo/interface/botoes/ui_botao_%s_hover.png"
		% name)
	button.texture_pressed = _tex(
		"res://assets/mundo/interface/botoes/ui_botao_%s_pressionado.png"
		% name)
	button.position = pos
	button.size = Vector2(320, 76)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.pressed.connect(callable)
	layer.add_child(button)
	return button


func _build_overlays() -> void:
	# Menu principal.
	menu_layer = _overlay_layer(30)
	_overlay_bg(menu_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png")
	_hud_tex(menu_layer,
		"res://assets/mundo/interface/elementos/ui_titulo_logo.png",
		Vector2(70, 60), Vector2(560, 130))
	_hud_label(menu_layer, Vector2(84, 196), 22,
		Color(1, 0.95, 0.85)).text = \
		"Fase 1 — Cidade destruída\nLeve a cura pelo amanhecer."
	_menu_button(menu_layer, "jogar", Vector2(84, 300), start_game)
	_menu_button(menu_layer, "sair", Vector2(84, 396),
		func() -> void: get_tree().quit())
	_hud_label(menu_layer, Vector2(84, 620), 16,
		Color(1, 1, 1, 0.92)).text = \
		"A/D correr  •  Ctrl andar  •  Espaço pular  •  Shift dash  •  " \
		+ "S agachar  •  W/S escada e água  •  E interagir\n" \
		+ "Clique atira/soco  •  F soco/chute  •  R recarrega  •  " \
		+ "1-8 e roda trocam de arma  •  Botão direito defende  •  " \
		+ "Esc pausa"
	# Pausa.
	pause_layer = _overlay_layer(31)
	_overlay_bg(pause_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.72)
	_hud_label(pause_layer, Vector2(490, 170), 46,
		Color(1, 0.95, 0.85)).text = "Pausa"
	_menu_button(pause_layer, "continuar", Vector2(480, 260),
		toggle_pause)
	_menu_button(pause_layer, "menu_principal", Vector2(480, 356),
		go_to_menu)
	_menu_button(pause_layer, "sair", Vector2(480, 452),
		func() -> void: get_tree().quit())
	# Loja (visual, sem preços/economia — "em breve").
	shop_layer = _overlay_layer(32)
	_overlay_bg(shop_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.82)
	_hud_tex(shop_layer,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(290, 110), Vector2(700, 470))
	_hud_label(shop_layer, Vector2(360, 140), 34,
		Color(1, 0.95, 0.85)).text = "Laboratório portátil"
	_hud_label(shop_layer, Vector2(360, 196), 21,
		Color(0.75, 1.0, 0.85)).text = \
		"Loja em breve!\nMunição, cura e equipamentos ainda\n" \
		+ "não têm preço nem efeito definidos.\n" \
		+ "As armas continuam nos baús da fase."
	var icons := ["icone_municao_pistola", "icone_kit_medico",
		"icone_bandagem", "icone_caixa_municao", "icone_essencia"]
	for i in icons.size():
		_hud_tex(shop_layer, "res://assets/icones/%s.png" % icons[i],
			Vector2(370 + i * 110, 340), Vector2(76, 76))
	_menu_button(shop_layer, "voltar", Vector2(480, 470), close_shop)
	# Morte (respawn automático preservado).
	death_layer = _overlay_layer(33)
	_overlay_bg(death_layer,
		"res://assets/mundo/interface/fundos/ui_morte_fundo.png", 0.88)
	death_label = _hud_label(death_layer, Vector2(190, 300), 44,
		Color(1, 0.9, 0.85))
	death_label.size = Vector2(900, 120)
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.text = "A Luna caiu...\nmas a cura não pode parar."
	# Vitória.
	victory_layer = _overlay_layer(34)
	_overlay_bg(victory_layer,
		"res://assets/mundo/interface/fundos/ui_vitoria_fundo.png", 0.85)
	victory_label = _hud_label(victory_layer, Vector2(190, 250), 48,
		Color(0.85, 1.0, 0.85))
	victory_label.size = Vector2(900, 80)
	victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_label.text = "Vitória! A cura avança."
	_menu_button(victory_layer, "menu_principal", Vector2(480, 420),
		go_to_menu)
	# Carregando (transição curta do menu para a fase).
	loading_layer = _overlay_layer(35)
	_overlay_bg(loading_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png")
	_hud_label(loading_layer, Vector2(390, 330), 36,
		Color(1, 0.95, 0.85)).text = "Carregando a cidade destruída..."


func show_menu() -> void:
	menu_open = true
	menu_layer.visible = true
	get_tree().paused = true


func start_game() -> void:
	menu_open = false
	menu_layer.visible = false
	loading_layer.visible = true
	await get_tree().create_timer(0.55).timeout
	loading_layer.visible = false
	get_tree().paused = false


func toggle_pause() -> void:
	if menu_open or shop_open:
		return
	pause_open = not pause_open
	pause_layer.visible = pause_open
	get_tree().paused = pause_open


func open_shop() -> void:
	shop_open = true
	shop_layer.visible = true
	get_tree().paused = true


func close_shop() -> void:
	shop_open = false
	shop_layer.visible = false
	get_tree().paused = false


func go_to_menu() -> void:
	pause_open = false
	pause_layer.visible = false
	victory_layer.visible = false
	if get_tree().current_scene == self:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if shop_open:
			close_shop()
		elif not menu_open:
			toggle_pause()
	if event.is_action_pressed("interact") and not menu_open \
			and not pause_open and not shop_open \
			and is_instance_valid(player) and not player.dead:
		var pos: Vector2 = player.global_position
		if not checkpoint_active \
				and pos.distance_to(CHECKPOINT_POS) < 110.0:
			activate_checkpoint()
		elif pos.distance_to(SHOP_POS) < 110.0:
			open_shop()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if toast_label:
			toast_label.modulate.a = clampf(_toast_timer / 0.6, 0.0, 1.0)
			toast_label.visible = _toast_timer > 0.0
	if _damage_flash_timer > 0.0:
		_damage_flash_timer -= delta
		damage_flash.visible = _damage_flash_timer > 0.0
		damage_flash.modulate.a = clampf(_damage_flash_timer / 0.25,
			0.0, 0.85)
	if is_instance_valid(player) and health_bar:
		health_bar.size.x = BAR_WIDTH * clampf(
			float(player.health) / float(player.MAX_HEALTH), 0.0, 1.0)
		if player.health < _prev_health:
			_damage_flash_timer = 0.28
		_prev_health = player.health
		low_health_overlay.visible = player.health > 0 \
			and player.health <= 30
		if low_health_overlay.visible:
			low_health_overlay.modulate.a = 0.65 + 0.3 * sin(
				Time.get_ticks_msec() / 280.0)
		essence_label.text = "Essência: %d" % player.essence
		var wid: int = player.current_weapon
		if wid > 0:
			var key: String = WeaponData.ORDER[wid - 1]
			weapon_icon.texture = load(
				"res://assets/icones/icone_%s.png" % key)
			weapon_icon.modulate.a = 1.0
			weapon_label.text = "%s  %d / %d" % [
				WeaponData.STATS[key]["name"],
				player.mags[wid], player.reserves[wid]]
			if player.reload_timer > 0.0:
				weapon_hint.text = "recarregando..."
			elif player.mags[wid] <= 0:
				weapon_hint.text = "[R] recarregar" \
					if player.reserves[wid] > 0 else "sem munição!"
			else:
				weapon_hint.text = "clique atira • F soco • R recarrega"
		elif player.has_any_weapon():
			weapon_icon.texture = null
			weapon_label.text = "Desarmada"
			weapon_hint.text = "1-8 / roda: trocar de arma"
		else:
			weapon_icon.texture = null
			weapon_label.text = "Desarmada"
			weapon_hint.text = "clique: soco/soco/chute"
	if is_instance_valid(player) and not get_tree().paused:
		for chest in chests:
			chest.prompt.visible = not chest.opened \
				and player.global_position.distance_to(chest.pos) < 95.0
			if chest.open_timer > 0.0:
				chest.open_timer -= delta
				if chest.open_timer <= 0.0:
					chest.sprite.texture = _chest_texture(
						chest.kind, "aberto")
		checkpoint_prompt.visible = not checkpoint_active \
			and player.global_position.distance_to(CHECKPOINT_POS) < 110.0
		shop_prompt.visible = player.global_position.distance_to(
			SHOP_POS) < 110.0


func _on_player_died() -> void:
	await get_tree().create_timer(1.0).timeout
	death_layer.visible = true
	await get_tree().create_timer(0.9).timeout
	player.respawn(respawn_point)
	death_layer.visible = false


func _on_player_interacted(node: Node) -> void:
	for chest in chests:
		if chest.node == node:
			chest.opened = true
			chest.sprite.texture = _chest_texture(chest.kind, "abrindo")
			chest.open_timer = 0.45
			chest.prompt.visible = false
			if chest.icon:
				chest.icon.visible = false
			var light := AnimatedSprite2D.new()
			var frames := SpriteFrames.new()
			frames.remove_animation("default")
			frames.add_animation("fx")
			frames.set_animation_speed("fx", 5.0)
			frames.set_animation_loop("fx", false)
			for i in 2:
				frames.add_frame("fx", load(
					"res://assets/efeitos/arsenal/efeito_luz_bau_%02d.png" % i))
			light.sprite_frames = frames
			light.offset = Vector2(0, -176)
			light.scale = Vector2.ONE * 0.5
			light.position = chest.pos
			light.z_index = 2
			add_child(light)
			light.play("fx")
			get_tree().create_timer(0.6).timeout.connect(light.queue_free)
			if chest.kind == "essence":
				chest_opened = true


func _on_zombie_died() -> void:
	zombies_remaining -= 1
	if zombies_remaining <= 0 and not victory_shown:
		victory_shown = true
		player.play_victory()


func _on_victory_started() -> void:
	_victory_token += 1
	var token := _victory_token
	victory_layer.visible = true
	await get_tree().create_timer(2.2).timeout
	if token == _victory_token:
		victory_layer.visible = false
