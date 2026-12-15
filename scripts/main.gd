extends Node2D
## O Último Amanhecer — Fase 1 Cidade destruída e Fase 2 Hospital
## abandonado (15/12/2026). As duas fases usam a mesma arquitetura:
## os dados de cada fase (geometria do layout JSON do Pacote Mundo,
## parallax em 5 camadas, baús, zumbis, checkpoint, loja, placas)
## ficam em _setup_phase(); física, dano, comandos e números são os
## mesmos nas duas. Acesso: menu principal -> "Selecionar fase"
## (Fase 1 / Fase 2) e, ao vencer a Fase 1, botão "Próxima fase"
## na tela de vitória. HUD organizado em grade (margem 24px):
## vida/essência/zumbis no painel superior esquerdo, título da fase
## no superior direito, arma+munição no inferior direito, mensagens
## (desbloqueio/pickup) num único aviso central superior.

const LADDER_RECT := Rect2(596, 520, 48, 120)
const WATER_RECT := Rect2(1305, 652, 140, 208)
const CHEST_POS := Vector2(360, 640)
const AMMO_CHEST_POS := [Vector2(1700, 640), Vector2(2700, 640)]
const CHECKPOINT_POS := Vector2(1250, 640)
const SHOP_POS := Vector2(1850, 640)
const WeaponData := preload("res://scripts/weapon_data.gd")
const FONT := preload(
	"res://assets/mundo/interface/fontes/DejaVuSans-Bold.ttf")
# Baús de arma da Fase 1 na ordem de desbloqueio do pacote.
const WEAPON_CHESTS := [[1, 820], [2, 1120], [3, 1550], [4, 2050],
	[5, 2320], [6, 2820], [7, 3050]]
# Placas de tutorial desenhadas do pacote (Fase 1): [arquivo, x]
const SIGNS := [
	["movimento", 240], ["pulo", 500], ["interagir", 730],
	["mira", 905], ["ataque", 1025], ["corpo_a_corpo", 1480],
	["recarga", 1780], ["cura", 2200],
]
const ZOMBIE_SPAWNS := [
	["comum", 950], ["comum_enfermeira", 1180], ["corredor", 1620],
	["rastejante", 1880], ["cuspidor", 2140], ["explosivo", 2400],
	["blindado", 2640], ["tanque", 2900], ["mutante_especial", 3140],
]
const SPAWN_POINT := Vector2(180, 620)

# Seleção de fase persiste entre recarregamentos da cena.
static var selected_phase := 1
static var auto_start := false

# Menu principal só quando a fase é a cena raiz (jogo de verdade) ou
# quando o roteiro de vídeo pede; testes instanciam direto no jogo.
var start_with_menu := true
var phase := 0  # 0 = usar selected_phase; testes podem forçar 1/2
var menu_open := false
var pause_open := false
var shop_open := false
var respawn_point := Vector2(180, 620)
var checkpoint_active := false

# Dados da fase atual (preenchidos em _setup_phase).
var phase_title := "Fase 1 — Cidade destruída"
var phase_subtitle := "Leve a cura pelo amanhecer."
var asset_dir := "fase1"
var tile_prefix := "tile_01_cidade"
var cenario_prefix := "cenario_01_cidade"
var grounds: Array = []
var platforms: Array = []
var walls: Array = []
var pit_floors: Array = []
var ladder_rects: Array = [LADDER_RECT]
var water_rects: Array = [WATER_RECT]
var spawn_point := SPAWN_POINT
var checkpoint_pos := CHECKPOINT_POS
var shop_pos := SHOP_POS
var chest_defs: Array = []  # [kind, weapon_id, Vector2, prompt]
var sign_defs: Array = []  # [arquivo, Vector2]
var area_signs: Array = []  # [texto, Vector2]
var decor_defs: Array = []  # [caminho sem .png, x, escala, y_base]
var zombie_defs: Array = []  # [tipo, x, y]
var exit_x := -1.0  # Fase 2: chegar à saída também vence
var world_left := -240.0
var world_right := 3440.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menus respondem na pausa
	if phase == 0:
		phase = selected_phase
	_setup_phase()
	_build_parallax()
	_build_level()
	_ready_etapa2()
	_build_overlays()
	Audio.start_ambience(phase)
	Audio.start_phase_music(phase)
	if auto_start and get_tree().current_scene == self:
		auto_start = false
		_show_phase_splash()
	elif start_with_menu and get_tree().current_scene == self:
		show_menu()
	elif start_with_menu and has_meta("force_menu"):
		show_menu()
	else:
		_show_phase_splash()


func _setup_phase() -> void:
	if phase == 2:
		_setup_phase2()
	else:
		phase = 1
		_setup_phase1()
	respawn_point = spawn_point


func _setup_phase1() -> void:
	# Geometria e posições EXATAS da Fase 1 já aprovada.
	phase_title = "Fase 1 — Cidade destruída"
	phase_subtitle = "Leve a cura pelo amanhecer."
	asset_dir = "fase1"
	tile_prefix = "tile_01_cidade"
	cenario_prefix = "cenario_01_cidade"
	grounds = [Rect2(-200, 640, 1500, 120), Rect2(1450, 640, 1950, 120)]
	platforms = [Rect2(420, 520, 220, 28), Rect2(760, 430, 200, 28),
		Rect2(1080, 340, 200, 28), Rect2(1560, 520, 220, 28),
		Rect2(1920, 430, 200, 28), Rect2(2260, 340, 200, 28),
		Rect2(2580, 460, 260, 28)]
	walls = [Rect2(-240, 0, 40, 760), Rect2(3400, 0, 40, 760)]
	pit_floors = [Rect2(1300, 860, 150, 44)]
	ladder_rects = [LADDER_RECT]
	water_rects = [WATER_RECT]
	spawn_point = SPAWN_POINT
	checkpoint_pos = CHECKPOINT_POS
	shop_pos = SHOP_POS
	exit_x = -1.0
	world_left = -240.0
	world_right = 3440.0
	chest_defs = [["essence", 0, CHEST_POS, "[E] abrir o baú"]]
	for entry in WEAPON_CHESTS:
		chest_defs.append(["weapon", entry[0],
			Vector2(entry[1], 640), "[E] abrir o baú de arma"])
	for pos in AMMO_CHEST_POS:
		chest_defs.append(["ammo", 0, pos,
			"[E] abrir o baú de munição"])
	sign_defs = []
	for entry in SIGNS:
		sign_defs.append([entry[0], Vector2(entry[1], 640)])
	area_signs = []
	decor_defs = [
		["fase1/tile_01_cidade_decoracao_01", 300, 0.85, 640],
		["fase1/tile_01_cidade_decoracao_02", 980, 0.85, 640],
		["fase1/tile_01_cidade_decoracao_03", 1750, 0.8, 640],
		["fase1/tile_01_cidade_decoracao_04", 2900, 0.85, 640],
		["fase1/tile_01_cidade_decoracao_03", 700, 0.7, 640],
		["fase1/tile_01_cidade_decoracao_01", 1930, 0.75, 640],
	]
	zombie_defs = []
	for entry in ZOMBIE_SPAWNS:
		zombie_defs.append([entry[0], entry[1], 640])


func _setup_phase2() -> void:
	# Fase 2 — Hospital abandonado: geometria do layout.json do
	# pacote (fases/02_hospital), sem alterar física/números.
	# Ajustes de completabilidade (documentados): escada extra no
	# fosso seco x3008-3144 (fundo a 820, 180px abaixo do chão —
	# o pulo sobe ~162px, sem escada seria prisão) e baús de arma
	# espalhados (o layout só trazia essência/munição) para a fase
	# ser jogável direto pela seleção, sem depender da Fase 1.
	phase_title = "Fase 2 — Hospital abandonado"
	phase_subtitle = "Os corredores vazios guardam a cura."
	asset_dir = "fase2"
	tile_prefix = "tile_02_hospital"
	cenario_prefix = "cenario_02_hospital"
	grounds = [Rect2(0, 640, 1450, 120), Rect2(1590, 640, 1418, 120),
		Rect2(3144, 640, 1464, 120)]
	platforms = [Rect2(300, 530, 240, 28), Rect2(610, 420, 260, 28),
		Rect2(925, 310, 280, 28), Rect2(1280, 420, 200, 28),
		Rect2(1710, 500, 300, 28), Rect2(2050, 390, 230, 28),
		Rect2(2380, 280, 260, 28), Rect2(2700, 390, 220, 28),
		Rect2(3210, 520, 280, 28), Rect2(3540, 410, 260, 28),
		Rect2(3890, 520, 280, 28)]
	walls = [Rect2(0, 0, 36, 640), Rect2(4572, 0, 36, 640)]
	pit_floors = [Rect2(1450, 860, 140, 44), Rect2(3008, 820, 136, 64)]
	ladder_rects = [Rect2(485, 530, 48, 110), Rect2(2450, 280, 48, 360),
		Rect2(3052, 640, 48, 180)]
	water_rects = [Rect2(1455, 652, 130, 208)]
	spawn_point = Vector2(100, 620)
	checkpoint_pos = Vector2(1650, 640)
	shop_pos = Vector2(3400, 640)
	exit_x = 4480.0
	world_left = 0.0
	world_right = 4608.0
	chest_defs = [
		["weapon", 1, Vector2(450, 640), "[E] abrir o baú de arma"],
		["essence", 0, Vector2(1020, 310), "[E] abrir o baú"],
		["weapon", 2, Vector2(1150, 640), "[E] abrir o baú de arma"],
		["weapon", 3, Vector2(1850, 640), "[E] abrir o baú de arma"],
		["ammo", 0, Vector2(2100, 640), "[E] abrir o baú de munição"],
		["weapon", 4, Vector2(2350, 640), "[E] abrir o baú de arma"],
		["essence", 0, Vector2(2520, 280), "[E] abrir o baú"],
		["weapon", 5, Vector2(2750, 640), "[E] abrir o baú de arma"],
		["weapon", 6, Vector2(3650, 640), "[E] abrir o baú de arma"],
		["weapon", 7, Vector2(4050, 640), "[E] abrir o baú de arma"],
		["ammo", 0, Vector2(4180, 640), "[E] abrir o baú de munição"],
	]
	sign_defs = [
		["movimento", Vector2(250, 640)],
		["interagir", Vector2(560, 640)],
		["mira", Vector2(760, 640)],
		["cura", Vector2(3300, 640)],
	]
	area_signs = [
		["Recepção", Vector2(150, 452)],
		["Arquivo secreto", Vector2(1020, 122)],
		["Ala inundada", Vector2(1520, 372)],
		["Quarentena", Vector2(2520, 92)],
		["Corredor final", Vector2(4000, 452)],
		["Saída →", Vector2(4480, 452)],
	]
	decor_defs = [
		["fase2/tile_02_hospital_decoracao_01", 230, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_02", 600, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_03", 1110, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_04", 1840, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_01", 2180, 0.8, 640],
		["fase2/tile_02_hospital_decoracao_02", 2870, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_03", 3350, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_01", 4140, 0.85, 640],
		["fase2/tile_02_hospital_decoracao_02", 2320, 0.7, 280],
	]
	# 12 zumbis, os 9 tipos, distribuídos pelos corredores.
	zombie_defs = [
		["comum", 700, 640], ["comum_enfermeira", 950, 640],
		["comum", 1250, 640], ["corredor", 1750, 640],
		["rastejante", 1980, 640], ["comum_enfermeira", 2250, 640],
		["cuspidor", 2620, 640], ["explosivo", 2900, 640],
		["blindado", 3250, 640], ["corredor", 3550, 640],
		["tanque", 3850, 640], ["mutante_especial", 4250, 640],
	]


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
		spr.texture = _tex("res://assets/mundo/%s/%s_%s.png"
			% [asset_dir, cenario_prefix, entry[0]])
		spr.centered = false
		spr.position = Vector2(0, entry[3])
		spr.z_index = entry[2]
		spr.modulate.a = entry[4]
		layer.add_child(spr)


func _build_level() -> void:
	for rect in grounds:
		_add_platform(rect, "chao")
	for rect in platforms:
		_add_platform(rect, "plataforma")
	for rect in walls:
		_add_platform(rect, "parede")
	for rect in pit_floors:
		_add_platform(rect, "plataforma")
	# Subsolo escuro (parede do pacote escurecida) sob o chão.
	var x := world_left
	while x < world_right:
		_sprite("res://assets/mundo/%s/%s_parede_centro.png"
			% [asset_dir, tile_prefix],
			Vector2(x + 128, 756 + 128), Vector2.ONE, -3,
			Color(0.20, 0.19, 0.22))
		x += 256.0
	# Paredes dos fossos (água e fosso seco).
	for rect in pit_floors:
		for px in [rect.position.x - 4.0,
				rect.position.x + rect.size.x + 4.0]:
			_sprite("res://assets/mundo/%s/%s_parede_centro.png"
				% [asset_dir, tile_prefix],
				Vector2(px, 770), Vector2(0.25, 1.05), -2,
				Color(0.55, 0.6, 0.68))
	_decorate()
	_build_ladders()
	_build_water()
	_build_checkpoint()
	_build_shop()
	_build_chests()
	_build_signs()
	_build_area_signs()
	_build_exit()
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
		spr.texture = _tex("res://assets/mundo/%s/%s_plataforma_longa.png"
			% [asset_dir, tile_prefix])
		spr.centered = false
		spr.position = rect.position + Vector2(0, -6)
		spr.scale = Vector2(rect.size.x / 256.0,
			(rect.size.y + 14.0) / 40.0)
		spr.z_index = -1
		add_child(spr)
	else:  # parede lateral: parede do pacote atrás do limite
		var y := rect.position.y
		while y < rect.position.y + rect.size.y:
			_sprite("res://assets/mundo/%s/%s_parede_centro.png"
				% [asset_dir, tile_prefix],
				Vector2(rect.get_center().x, y + 128),
				Vector2(0.55, 1.0), -2, Color(0.8, 0.78, 0.8))
			y += 256.0


func _ground_tile(name: String, x: float, top: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = _tex("res://assets/mundo/%s/%s_%s.png"
		% [asset_dir, tile_prefix, name])
	spr.centered = false
	spr.position = Vector2(x, top)
	spr.z_index = -1
	add_child(spr)


func _decorate() -> void:
	for entry in decor_defs:
		var spr := _sprite("res://assets/mundo/%s.png" % entry[0],
			Vector2(entry[1], entry[3]), Vector2.ONE * entry[2], -1)
		spr.offset = Vector2(0, -88)
	if phase == 1:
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
		_sprite(
			"res://assets/mundo/compartilhados/obstaculo_vegetacao_00.png",
			Vector2(560, 640), Vector2.ONE * 0.7, 0).offset = \
			Vector2(0, -60)
	else:
		# Obstáculos compartilhados com cara de hospital (só visual).
		_sprite(
			"res://assets/mundo/compartilhados/obstaculo_carrinho_00.png",
			Vector2(880, 640), Vector2.ONE * 0.6, 0).offset = \
			Vector2(0, -80)
		_sprite("res://assets/mundo/compartilhados/obstaculo_vidro_00.png",
			Vector2(1320, 640), Vector2.ONE * 0.6, 0).offset = \
			Vector2(0, -80)
		_sprite(
			"res://assets/mundo/compartilhados/obstaculo_escombro_00.png",
			Vector2(2050, 640), Vector2.ONE * 0.7, 0).offset = \
			Vector2(0, -60)
		_sprite(
			"res://assets/mundo/compartilhados/obstaculo_fio_eletrico_00.png",
			Vector2(2950, 640), Vector2.ONE * 0.6, 0).offset = \
			Vector2(0, -90)
		_sprite(
			"res://assets/mundo/compartilhados/obstaculo_carrinho_00.png",
			Vector2(3750, 640), Vector2.ONE * 0.6, 0).offset = \
			Vector2(0, -80)


# Rótulo do mundo: sempre centrado numa caixa de largura fixa, mesma
# fonte/tamanho por função — nada de texto solto desalinhado.
func _sign(text: String, center: Vector2, size: int = 16,
		width: float = 280.0, color: Color = Color(1, 0.96, 0.85)) -> Label:
	var label := Label.new()
	label.text = text
	label.position = center - Vector2(width / 2.0, size * 0.75)
	label.size = Vector2(width, size * 1.5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 4
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color",
		Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label


func _build_ladders() -> void:
	for rect in ladder_rects:
		var spr := _sprite(
			"res://assets/mundo/compartilhados/obstaculo_escada_centro_00.png",
			rect.get_center(), Vector2(1.35, rect.size.y / 136.0), 0)
		spr.offset = Vector2(0, -22)
		_sign("Escada: W/S",
			Vector2(rect.get_center().x, rect.position.y - 34), 15, 180)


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
	for rect in water_rects:
		var volume := TextureRect.new()
		volume.texture = _tex(
			"res://assets/mundo/efeitos/efeito_ambiente_agua_volume.png")
		volume.position = rect.position
		volume.size = rect.size
		volume.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		volume.stretch_mode = TextureRect.STRETCH_TILE
		volume.modulate = Color(0.75, 0.9, 1, 0.38)
		volume.z_index = 3
		add_child(volume)
		_anim_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_agua_superficie",
			4, 7.5, Vector2(rect.get_center().x, rect.position.y + 8),
			Vector2(rect.size.x / 256.0, 0.8), 4)
		_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_agua_espuma.png",
			Vector2(rect.get_center().x, rect.position.y + 26),
			Vector2(0.6, 0.6), 4, Color(1, 1, 1, 0.8))
		_sign("Água: W/S nada, Espaço sai",
			Vector2(rect.get_center().x, rect.position.y - 40), 15)


func _build_ambient_fx() -> void:
	if phase == 1:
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
	else:
		# Hospital: goteiras, lâmpadas frias, poeira e neblina leve.
		for gx in [900.0, 2400.0, 3900.0]:
			_anim_sprite(
				"res://assets/mundo/efeitos/efeito_ambiente_goteira",
				4, 6.0, Vector2(gx, 420), Vector2.ONE * 0.9, 5)
		for lx in [600.0, 2000.0, 3400.0, 4300.0]:
			_sprite(
				"res://assets/mundo/efeitos/efeito_ambiente_lampada_fria.png",
				Vector2(lx, 300), Vector2.ONE * 1.1, -20,
				Color(0.8, 0.95, 1, 0.5))
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(1500, 470), Vector2.ONE * 1.4, 5)
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(3300, 470), Vector2.ONE * 1.4, 5)
		var fog2 := _anim_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_neblina",
			4, 3.0, Vector2(2600, 560), Vector2(2.6, 1.1), 5)
		fog2.modulate.a = 0.3


func _build_exit() -> void:
	if exit_x < 0.0:
		return
	_sprite(
		"res://assets/mundo/compartilhados/obstaculo_portao_aberto_00.png",
		Vector2(exit_x, 640), Vector2.ONE * 0.8, -1).offset = \
		Vector2(0, -140)


# ---------- checkpoint e loja ----------

var checkpoint_sprite: Sprite2D
var checkpoint_prompt: Label
var checkpoint_glow: AnimatedSprite2D
var shop_prompt: Label


func _build_checkpoint() -> void:
	checkpoint_sprite = _sprite(
		"res://assets/mundo/checkpoint/checkpoint_acampamento_inativo.png",
		checkpoint_pos, Vector2.ONE * 0.5, -1)
	checkpoint_sprite.offset = Vector2(0, -176)
	checkpoint_glow = _anim_sprite(
		"res://assets/mundo/checkpoint/efeito_ambiente_checkpoint",
		4, 6.0, checkpoint_pos + Vector2(0, -56),
		Vector2.ONE * 0.42, 1)
	checkpoint_glow.modulate.a = 0.75
	checkpoint_glow.visible = false
	_sign("Checkpoint", checkpoint_pos + Vector2(0, -196), 16)
	checkpoint_prompt = _sign("[E] ativar o checkpoint",
		checkpoint_pos + Vector2(0, -168), 16, 320,
		Color(1, 0.88, 0.5))
	checkpoint_prompt.visible = false


func activate_checkpoint() -> void:
	if checkpoint_active:
		return
	checkpoint_active = true
	respawn_point = checkpoint_pos + Vector2(0, -20)
	checkpoint_sprite.texture = _tex(
		"res://assets/mundo/checkpoint/checkpoint_acampamento_ativo.png")
	checkpoint_glow.visible = true
	Audio.play("item_checkpoint_ativado", checkpoint_pos)
	checkpoint_prompt.visible = false
	show_toast("Checkpoint ativado! A Luna renasce aqui.")


func _build_shop() -> void:
	var bench := _sprite(
		"res://assets/mundo/loja/loja_bancada_ativa.png",
		shop_pos, Vector2.ONE * 0.46, -1)
	bench.offset = Vector2(0, -176)
	_sign("Laboratório portátil", shop_pos + Vector2(0, -196), 16)
	shop_prompt = _sign("[E] ver a loja",
		shop_pos + Vector2(0, -168), 16, 320, Color(1, 0.88, 0.5))
	shop_prompt.visible = false


# ---------- baús e placas ----------

var chest_node: Node2D
var chest_prompt: Label
var chest_opened := false
var chests: Array = []


func _build_chests() -> void:
	for entry in chest_defs:
		_make_chest(entry[0], entry[1], entry[2], entry[3])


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
	var icon_node := Sprite2D.new()
	var label_text := ""
	if kind == "weapon":
		var key: String = WeaponData.ORDER[weapon_id - 1]
		icon_node.texture = load("res://assets/icones/icone_%s.png" % key)
		label_text = str(WeaponData.STATS[key]["name"])
	elif kind == "ammo":
		icon_node.texture = load(
			"res://assets/icones/icone_caixa_municao.png")
		label_text = "Munição"
	else:
		icon_node.texture = load("res://assets/icones/icone_essencia.png")
		label_text = "Essência"
	icon_node.position = Vector2(0, -92)
	icon_node.scale = Vector2.ONE * 0.5
	node.add_child(icon_node)
	# Nome centrado sobre o baú, prompt [E] logo abaixo: grade fixa.
	var plate := _sprite(
		"res://assets/mundo/interface/elementos/ui_placa_rotulo.png",
		pos + Vector2(0, -140), Vector2(0.62, 0.62), 3)
	plate.modulate.a = 0.9
	_sign(label_text, pos + Vector2(0, -140), 16, 240)
	var prompt := _sign(prompt_text, pos + Vector2(0, -114), 15, 300,
		Color(1, 0.88, 0.5))
	prompt.visible = false
	chests.append({"node": node, "sprite": spr, "prompt": prompt,
		"kind": kind, "pos": pos, "opened": false, "icon": icon_node,
		"open_timer": 0.0})
	if kind == "essence" and chest_node == null:
		chest_node = node
		chest_prompt = prompt


func _build_signs() -> void:
	# Placas desenhadas do pacote (texto já pintado na arte).
	for entry in sign_defs:
		var spr := _sprite(
			"res://assets/mundo/placas/obstaculo_placa_%s_00.png"
			% entry[0], entry[1], Vector2.ONE * 0.30, 0)
		spr.offset = Vector2(0, -176)


func _build_area_signs() -> void:
	# Placas de área do layout (Recepção, Quarentena...): placa do
	# pacote + texto centrado, sempre no mesmo tamanho/altura.
	for entry in area_signs:
		var plate := _sprite(
			"res://assets/mundo/interface/elementos/ui_placa_rotulo.png",
			entry[1], Vector2(0.85, 0.85), 3)
		plate.modulate.a = 0.92
		_sign(entry[0], entry[1], 17, 260)


# ---------- zumbis, HUD, morte/respawn, vitória ----------

const ZombieScene := preload("res://scenes/zombie.tscn")

var player: Node2D = null
var health_bar: Control
var health_fill: TextureRect
var health_label: Label
var essence_label: Label
var zombies_label: Label
var phase_label: Label
var weapon_label: Label
var weapon_hint: Label
var weapon_icon: TextureRect
var toast_label: Label
var toast_panel: TextureRect
var _toast_timer := 0.0
var splash_label: Label
var splash_sub: Label
var _splash_timer := 0.0
var death_label: Label
var victory_label: Label
var zombies_remaining := 0
var zombies_total := 0
var victory_shown := false
var _victory_token := 0
var _prev_health := 100
var low_health_overlay: TextureRect
var damage_flash: TextureRect
var _damage_flash_timer := 0.0
const BAR_WIDTH := 260.0
const HUD_MARGIN := 24.0


func _ready_etapa2() -> void:
	player = $Player
	player.z_index = 2
	player.global_position = spawn_point
	player.ladder_rects = ladder_rects
	player.water_rects = water_rects
	player.ladder_rect = ladder_rects[0]
	player.water_rect = water_rects[0]
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		cam.limit_left = int(world_left)
		cam.limit_right = int(world_right)
		cam.limit_top = -700
		cam.limit_bottom = 920
	_spawn_zombies()
	_build_hud()
	player.died.connect(_on_player_died)
	player.interacted.connect(_on_player_interacted)
	player.notify.connect(show_toast)
	player.victory_started.connect(_on_victory_started)


func _spawn_zombies() -> void:
	for entry in zombie_defs:
		var zombie := ZombieScene.instantiate()
		zombie.zombie_type = entry[0]
		zombie.position = Vector2(entry[1], entry[2])
		add_child(zombie)
		zombies_remaining += 1
		zombie.died.connect(_on_zombie_died)
	zombies_total = zombies_remaining


func _hud_label(parent: Node, pos: Vector2, size: int,
		color: Color, width: float = 0.0,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = pos
	if width > 0.0:
		label.size = Vector2(width, size * 1.5)
	label.horizontal_alignment = align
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
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.position = pos
	rect.size = size
	parent.add_child(rect)
	return rect


func _build_hud() -> void:
	# Grade única: margem 24px, painéis 400x104, linhas a cada 44px.
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var cream := Color(1, 0.95, 0.85)
	# Superior esquerdo: vida (linha 1) + essência/zumbis (linha 2).
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(HUD_MARGIN, HUD_MARGIN), Vector2(400, 104))
	_hud_tex(hud, "res://assets/icones/icone_vida.png",
		Vector2(40, 38), Vector2(32, 32))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_vida_moldura.png",
		Vector2(84, 36), Vector2(BAR_WIDTH + 20, 40))
	health_bar = Control.new()
	health_bar.position = Vector2(94, 42)
	health_bar.size = Vector2(BAR_WIDTH, 28)
	health_bar.clip_contents = true
	hud.add_child(health_bar)
	health_fill = _hud_tex(health_bar,
		"res://assets/mundo/interface/elementos/ui_hud_vida_preenchimento.png",
		Vector2.ZERO, Vector2(BAR_WIDTH, 28))
	health_label = _hud_label(hud, Vector2(94, 42), 18, cream,
		BAR_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	health_label.text = "100 / 100"
	_hud_tex(hud, "res://assets/icones/icone_essencia.png",
		Vector2(42, 88), Vector2(28, 28))
	essence_label = _hud_label(hud, Vector2(78, 90), 20,
		Color(0.6, 1.0, 0.8))
	essence_label.text = "Essência: 0"
	zombies_label = _hud_label(hud, Vector2(244, 90), 20, cream,
		164, HORIZONTAL_ALIGNMENT_RIGHT)
	zombies_label.text = "Zumbis: %d" % zombies_remaining
	# Superior direito: título da fase (mesma margem/largura).
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(856, HUD_MARGIN), Vector2(400, 56))
	phase_label = _hud_label(hud, Vector2(856, 38), 20, cream,
		400, HORIZONTAL_ALIGNMENT_CENTER)
	phase_label.text = phase_title
	# Inferior direito: arma + munição + dica, alinhados ao slot.
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(856, 592), Vector2(400, 104))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_slot_normal.png",
		Vector2(872, 608), Vector2(72, 72))
	weapon_icon = TextureRect.new()
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.position = Vector2(876, 612)
	weapon_icon.size = Vector2(64, 64)
	hud.add_child(weapon_icon)
	weapon_label = _hud_label(hud, Vector2(960, 612), 22, cream)
	weapon_label.text = "Desarmada"
	weapon_hint = _hud_label(hud, Vector2(960, 650), 15,
		Color(1, 0.88, 0.5))
	weapon_hint.text = "clique: soco/soco/chute"
	# Inferior esquerdo: lembrete curto de comandos.
	_hud_label(hud, Vector2(HUD_MARGIN, 684), 14,
		Color(1, 1, 1, 0.85)).text = \
		"[E] interagir  •  [Esc] pausa  •  [1-8] armas"
	# Aviso único central (desbloqueio/pickup/checkpoint): um só lugar.
	toast_panel = _hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(340, 104), Vector2(600, 56))
	toast_panel.visible = false
	toast_label = _hud_label(hud, Vector2(340, 116), 26,
		Color(1.0, 0.9, 0.55), 600, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.visible = false
	# Título da fase ao entrar (some sozinho).
	splash_label = _hud_label(hud, Vector2(240, 250), 52, cream,
		800, HORIZONTAL_ALIGNMENT_CENTER)
	splash_label.text = phase_title
	splash_label.visible = false
	splash_sub = _hud_label(hud, Vector2(240, 322), 22,
		Color(0.85, 1.0, 0.9), 800, HORIZONTAL_ALIGNMENT_CENTER)
	splash_sub.text = phase_subtitle
	splash_sub.visible = false
	# Vinheta de vida baixa + flash de dano do pacote.
	low_health_overlay = _hud_tex(hud,
		"res://assets/mundo/interface/dano/ui_dano_vinheta_vida_baixa.png",
		Vector2.ZERO, Vector2(1280, 720))
	low_health_overlay.visible = false
	damage_flash = _hud_tex(hud,
		"res://assets/mundo/interface/dano/ui_dano_flash_00.png",
		Vector2.ZERO, Vector2(1280, 720))
	damage_flash.visible = false


func show_toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_panel.visible = true
	toast_label.modulate.a = 1.0
	toast_panel.modulate.a = 0.92
	_toast_timer = 2.4


func _show_phase_splash() -> void:
	if splash_label == null:
		return
	splash_label.visible = true
	splash_sub.visible = true
	splash_label.modulate.a = 1.0
	splash_sub.modulate.a = 1.0
	_splash_timer = 2.6


# ---------- telas: menu, seleção, pausa, loja, morte, vitória ----------

var menu_layer: CanvasLayer
var select_layer: CanvasLayer
var pause_layer: CanvasLayer
var shop_layer: CanvasLayer
var death_layer: CanvasLayer
var victory_layer: CanvasLayer
var loading_layer: CanvasLayer
var victory_next_button: TextureButton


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
	button.pressed.connect(func() -> void: Audio.play("ui_confirmar"))
	button.pressed.connect(callable)
	layer.add_child(button)
	return button


# Botão com texto pt-BR sobre a arte genérica do pacote (seleção de
# fase, próxima fase): mesma caixa 320x76 dos botões desenhados.
func _text_button(layer: CanvasLayer, text: String, pos: Vector2,
		callable: Callable, width: float = 320.0) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _tex(
		"res://assets/mundo/interface/elementos/ui_botao_normal.png")
	button.texture_hover = _tex(
		"res://assets/mundo/interface/elementos/ui_botao_hover.png")
	button.texture_pressed = _tex(
		"res://assets/mundo/interface/elementos/ui_botao_pressionado.png")
	button.position = pos
	button.size = Vector2(width, 76)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.pressed.connect(func() -> void: Audio.play("ui_confirmar"))
	button.pressed.connect(callable)
	layer.add_child(button)
	var label := _hud_label(button, Vector2(0, 22), 22,
		Color(1, 0.95, 0.85), width, HORIZONTAL_ALIGNMENT_CENTER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	return button


func _center_title(layer: CanvasLayer, text: String, y: float,
		size: int = 46) -> Label:
	var label := _hud_label(layer, Vector2(140, y), size,
		Color(1, 0.95, 0.85), 1000, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = text
	return label


func _build_overlays() -> void:
	var cream := Color(1, 0.95, 0.85)
	# Menu principal: logo/título centrados, botões em coluna única.
	menu_layer = _overlay_layer(30)
	_overlay_bg(menu_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png")
	_hud_tex(menu_layer,
		"res://assets/mundo/interface/elementos/ui_titulo_logo.png",
		Vector2(390, 44), Vector2(500, 116))
	_hud_label(menu_layer, Vector2(240, 172), 22, cream, 800,
		HORIZONTAL_ALIGNMENT_CENTER).text = \
		"%s\n%s" % [phase_title, phase_subtitle]
	_menu_button(menu_layer, "jogar", Vector2(480, 262), start_game)
	_text_button(menu_layer, "Selecionar fase", Vector2(480, 354),
		show_phase_select)
	_menu_button(menu_layer, "sair", Vector2(480, 446),
		func() -> void: get_tree().quit())
	_hud_label(menu_layer, Vector2(140, 632), 16,
		Color(1, 1, 1, 0.92), 1000,
		HORIZONTAL_ALIGNMENT_CENTER).text = \
		"A/D correr  •  Ctrl andar  •  Espaço pular  •  Shift dash  •  " \
		+ "S agachar  •  W/S escada e água  •  E interagir\n" \
		+ "Clique atira/soco  •  F soco/chute  •  R recarrega  •  " \
		+ "1-8 e roda trocam de arma  •  Botão direito defende  •  " \
		+ "Esc pausa"
	# Seleção de fase.
	select_layer = _overlay_layer(36)
	_overlay_bg(select_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png")
	_center_title(select_layer, "Selecionar fase", 120)
	_text_button(select_layer, "Fase 1 — Cidade destruída",
		Vector2(400, 240), func() -> void: choose_phase(1), 480.0)
	_text_button(select_layer, "Fase 2 — Hospital abandonado",
		Vector2(400, 340), func() -> void: choose_phase(2), 480.0)
	_menu_button(select_layer, "voltar", Vector2(480, 460),
		hide_phase_select)
	# Pausa.
	pause_layer = _overlay_layer(31)
	_overlay_bg(pause_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.88)
	_center_title(pause_layer, "Pausa", 150)
	_hud_label(pause_layer, Vector2(240, 216), 20, cream, 800,
		HORIZONTAL_ALIGNMENT_CENTER).text = phase_title
	_menu_button(pause_layer, "continuar", Vector2(480, 262),
		toggle_pause)
	_menu_button(pause_layer, "menu_principal", Vector2(480, 354),
		go_to_menu)
	_menu_button(pause_layer, "sair", Vector2(480, 446),
		func() -> void: get_tree().quit())
	# Loja (visual, sem preços/economia — "em breve").
	shop_layer = _overlay_layer(32)
	_overlay_bg(shop_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.9)
	_hud_tex(shop_layer,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(290, 110), Vector2(700, 470))
	_center_title(shop_layer, "Laboratório portátil", 140, 34)
	_hud_label(shop_layer, Vector2(340, 200), 21,
		Color(0.75, 1.0, 0.85), 600,
		HORIZONTAL_ALIGNMENT_CENTER).text = \
		"Loja em breve!\nMunição, cura e equipamentos ainda\n" \
		+ "não têm preço nem efeito definidos.\n" \
		+ "As armas continuam nos baús da fase."
	var icons := ["icone_municao_pistola", "icone_kit_medico",
		"icone_bandagem", "icone_caixa_municao", "icone_essencia"]
	for i in icons.size():
		_hud_tex(shop_layer, "res://assets/icones/%s.png" % icons[i],
			Vector2(390 + i * 104, 336), Vector2(76, 76))
	_menu_button(shop_layer, "voltar", Vector2(480, 460), close_shop)
	# Morte (respawn automático preservado).
	death_layer = _overlay_layer(33)
	_overlay_bg(death_layer,
		"res://assets/mundo/interface/fundos/ui_morte_fundo.png", 0.88)
	death_label = _center_title(death_layer,
		"A Luna caiu...\nmas a cura não pode parar.", 290, 44)
	# Vitória (+ próxima fase a partir da Fase 1).
	victory_layer = _overlay_layer(34)
	_overlay_bg(victory_layer,
		"res://assets/mundo/interface/fundos/ui_vitoria_fundo.png", 0.93)
	victory_label = _center_title(victory_layer,
		"Vitória! A cura avança.", 210, 48)
	_hud_label(victory_layer, Vector2(240, 286), 22, cream, 800,
		HORIZONTAL_ALIGNMENT_CENTER).text = phase_title + " concluída"
	if phase == 1:
		victory_next_button = _text_button(victory_layer,
			"Próxima fase: Hospital", Vector2(400, 336),
			func() -> void: choose_phase(2), 480.0)
	else:
		victory_next_button = _text_button(victory_layer,
			"Jogar a Fase 2 de novo", Vector2(400, 336),
			func() -> void: choose_phase(2), 480.0)
	_text_button(victory_layer, "Continuar jogando", Vector2(480, 428),
		func() -> void: victory_layer.visible = false)
	_menu_button(victory_layer, "menu_principal", Vector2(480, 520),
		go_to_menu)
	# Carregando (transição curta do menu para a fase).
	loading_layer = _overlay_layer(35)
	_overlay_bg(loading_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png")
	_center_title(loading_layer, "Carregando %s..." % phase_title,
		330, 36)


func show_menu() -> void:
	menu_open = true
	Audio.start_menu_music()
	menu_layer.visible = true
	get_tree().paused = true


func show_phase_select() -> void:
	Audio.play("ui_selecionar_fase")
	select_layer.visible = true


func hide_phase_select() -> void:
	Audio.play("ui_voltar")
	select_layer.visible = false


func choose_phase(n: int) -> void:
	selected_phase = n
	auto_start = true
	select_layer.visible = false
	victory_layer.visible = false
	menu_open = false
	get_tree().paused = false
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()
	else:
		# Testes/vídeo: recarrega a cena da fase dentro do pai atual.
		var parent := get_parent()
		var fresh: Node = load("res://scenes/main.tscn").instantiate()
		fresh.phase = n
		fresh.start_with_menu = false
		parent.add_child(fresh)
		queue_free()


func start_game() -> void:
	Audio.play("ui_iniciar_jogo")
	Audio.start_phase_music(phase)
	menu_open = false
	menu_layer.visible = false
	loading_layer.visible = true
	await get_tree().create_timer(0.55).timeout
	loading_layer.visible = false
	get_tree().paused = false
	_show_phase_splash()


func toggle_pause() -> void:
	if menu_open or shop_open:
		return
	pause_open = not pause_open
	Audio.play("ui_pausar" if pause_open else "ui_retomar")
	pause_layer.visible = pause_open
	get_tree().paused = pause_open


func open_shop() -> void:
	Audio.play("item_loja_abrir", shop_pos)
	shop_open = true
	shop_layer.visible = true
	get_tree().paused = true


func close_shop() -> void:
	Audio.play("ui_voltar")
	shop_open = false
	shop_layer.visible = false
	get_tree().paused = false


func go_to_menu() -> void:
	pause_open = false
	pause_layer.visible = false
	victory_layer.visible = false
	auto_start = false
	if get_tree().current_scene == self:
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if shop_open:
			close_shop()
		elif select_layer.visible:
			hide_phase_select()
		elif not menu_open:
			toggle_pause()
	if event.is_action_pressed("interact") and not menu_open \
			and not pause_open and not shop_open \
			and is_instance_valid(player) and not player.dead:
		var pos: Vector2 = player.global_position
		if not checkpoint_active \
				and pos.distance_to(checkpoint_pos) < 110.0:
			activate_checkpoint()
		elif pos.distance_to(shop_pos) < 110.0:
			open_shop()


var _music_check_timer := 0.0


func _update_music_state(delta: float) -> void:
	_music_check_timer -= delta
	if _music_check_timer > 0.0 or not is_instance_valid(player):
		return
	_music_check_timer = 0.5
	var state := "exploracao"
	for z in get_tree().get_nodes_in_group("enemy"):
		if z.get("dead") or not z.get("aggro"):
			continue
		var dist: float = z.global_position.distance_to(
			player.global_position)
		if dist < 300.0:
			state = "combate"
			break
		if dist < 650.0:
			state = "perseguicao"
	Audio.set_music_state(state)


func _process(delta: float) -> void:
	_update_music_state(delta)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		var a := clampf(_toast_timer / 0.6, 0.0, 1.0)
		if toast_label:
			toast_label.modulate.a = a
			toast_panel.modulate.a = a * 0.92
			toast_label.visible = _toast_timer > 0.0
			toast_panel.visible = _toast_timer > 0.0
	if _splash_timer > 0.0:
		_splash_timer -= delta
		var sa := clampf(_splash_timer / 0.7, 0.0, 1.0)
		if splash_label:
			splash_label.modulate.a = sa
			splash_sub.modulate.a = sa
			splash_label.visible = _splash_timer > 0.0
			splash_sub.visible = _splash_timer > 0.0
	if _damage_flash_timer > 0.0:
		_damage_flash_timer -= delta
		damage_flash.visible = _damage_flash_timer > 0.0
		damage_flash.modulate.a = clampf(_damage_flash_timer / 0.25,
			0.0, 0.85)
	if is_instance_valid(player) and health_bar:
		health_bar.size.x = BAR_WIDTH * clampf(
			float(player.health) / float(player.MAX_HEALTH), 0.0, 1.0)
		health_label.text = "%d / %d" % [player.health,
			player.MAX_HEALTH]
		if player.health < _prev_health:
			_damage_flash_timer = 0.28
		_prev_health = player.health
		low_health_overlay.visible = player.health > 0 \
			and player.health <= 30
		Audio.set_low_health(low_health_overlay.visible)
		if low_health_overlay.visible:
			low_health_overlay.modulate.a = 0.65 + 0.3 * sin(
				Time.get_ticks_msec() / 280.0)
		essence_label.text = "Essência: %d" % player.essence
		zombies_label.text = "Zumbis: %d" % zombies_remaining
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
		# Fase 2: chegar à saída também conclui a fase.
		if exit_x > 0.0 and not victory_shown and not player.dead \
				and player.global_position.x >= exit_x - 30.0 \
				and player.global_position.y > 560.0:
			victory_shown = true
			player.play_victory()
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
			and player.global_position.distance_to(checkpoint_pos) < 110.0
		shop_prompt.visible = player.global_position.distance_to(
			shop_pos) < 110.0


func _on_player_died() -> void:
	Audio.play_stinger("musica_game_over")
	Audio.play("ui_game_over")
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
	# A tela fica até o jogador escolher: próxima fase, continuar
	# jogando ou menu principal.
	Audio.play_stinger("musica_vitoria")
	Audio.play("ui_vitoria")
	victory_layer.visible = true
