extends Node2D
## O Último Amanhecer — Tutorial guiado (fase 0) + Fase 1 Cidade
## destruída e Fase 2 Hospital abandonado (rework 15/12/2026).
## Menu: Jogar = tutorial -> Fase 1; Selecionar fase (Tutorial/
## Fase 1/Fase 2); Pular tutorial = Fase 1 direto. As fases usam
## a mesma arquitetura:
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
const PhaseData := preload("res://scripts/phase_data.gd")
const Campaign := preload("res://scripts/campaign.gd")
const GameVersion := preload("res://scripts/version.gd")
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
	["comum", 950], ["comum_enfermeira", 1180], ["corredor", 1680],
	["rastejante", 1960], ["cuspidor", 2180], ["explosivo", 2440],
	["blindado", 2680], ["tanque", 2960], ["mutante_especial", 3180],
]
const SPAWN_POINT := Vector2(180, 620)

# Seleção de fase persiste entre recarregamentos da cena.
static var selected_phase := 1
static var auto_start := false

# Menu principal só quando a fase é a cena raiz (jogo de verdade) ou
# quando o roteiro de vídeo pede; testes instanciam direto no jogo.
var start_with_menu := true
var phase := -1  # -1 = usar selected_phase; 0 tutorial, 1/2 fases
var menu_open := false
var campaign_mode := false  # save/inventário persistente (jogo real)
var campaign: Dictionary = {}
var _phase_reward_given := false
var pause_open := false
var shop_open := false
var shop_money_label: Label
var shop_rows: Array = []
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
	campaign_mode = get_tree().current_scene == self \
		or has_meta("campaign")
	if campaign_mode:
		campaign = Campaign.load_state()
		if ResourceLoader.exists("res://scripts/options_panel.gd"):
			load("res://scripts/options_panel.gd").apply_saved()
	if phase < 0:
		phase = selected_phase
	_setup_phase()
	_build_parallax()
	_build_level()
	_ready_etapa2()
	_build_overlays()
	var audio_phase := 1 if phase == 0 else phase
	Audio.start_ambience(audio_phase)
	Audio.start_phase_music(audio_phase)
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
	if phase == 0:
		_setup_tutorial()
	elif phase == 1:
		_setup_phase1()
	elif phase == 2:
		_setup_phase2()
	elif phase >= 3 and phase <= 8:
		_setup_generic_phase(phase)
	else:
		phase = 1
		_setup_phase1()
	respawn_point = spawn_point


# Fases 3-8: geometria/arte do layout do Pacote Mundo +
# campanha (zumbis, baús, segredos) de phase_data.gd.
func _setup_generic_phase(n: int) -> void:
	var d: Dictionary = PhaseData.PHASES[n]
	phase_title = d["title"]
	phase_subtitle = d["subtitle"]
	asset_dir = d["asset_dir"]
	tile_prefix = d["tile"]
	cenario_prefix = d["cenario"]
	grounds = d["grounds"]
	platforms = d["platforms"]
	walls = d["walls"]
	pit_floors = d["pits"]
	ladder_rects = d["ladders"]
	water_rects = d["waters"]
	spawn_point = d["spawn"]
	checkpoint_pos = Vector2(d["checkpoint_x"], 640)
	shop_pos = Vector2(d["shop_x"], 640)
	exit_x = d["exit_x"]
	world_left = d["world_left"]
	world_right = d["world_right"]
	chest_defs = []
	for c in d["chests"]:
		var kind: String = c[0]
		var cx: float = c[2] + (110.0 if kind == "doc" else 0.0)
		chest_defs.append([kind, c[1], Vector2(cx, c[3]),
			_chest_prompt(kind)])
	sign_defs = []
	area_signs = []
	for a in d["areas"]:
		area_signs.append([a[0], Vector2(a[1], a[2])])
	decor_defs = []
	for e in d["decor"]:
		decor_defs.append([e[0], e[1], e[2], e[3]])
	zombie_defs = []
	for z in d["zombies"]:
		zombie_defs.append([z[0], z[1], 640])


func _chest_prompt(kind: String) -> String:
	match kind:
		"weapon":
			return "[E] abrir o baú de arma"
		"ammo":
			return "[E] abrir o baú de munição"
		"money":
			return "[E] abrir o baú de dinheiro"
		"doc":
			return "[E] ler o documento"
		_:
			return "[E] abrir o baú"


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
	exit_x = 3300.0
	world_left = -240.0
	world_right = 3440.0
	# Campanha: pistola no baú; demais armas na loja (progressivo)
	# ou em baús secretos. Dinheiro é a moeda da loja.
	chest_defs = [["money", 0, CHEST_POS, _chest_prompt("money")],
		["weapon", 1, Vector2(820, 640), _chest_prompt("weapon")],
		["money", 0, Vector2(1180, 340), _chest_prompt("money")]]
	for pos in AMMO_CHEST_POS:
		chest_defs.append(["ammo", 0, pos, _chest_prompt("ammo")])
	# Rework: placas desenhadas fora das fases (ilegíveis e
	# redundantes); quem ensina é o tutorial guiado.
	sign_defs = []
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


# ---------- tutorial guiado (fase 0) ----------
# Um ensinamento por trecho, painel grande de texto pt-BR no HUD,
# ação cumprida avança o passo (prompt some/troca). Primeiro zumbi
# só depois do movimento básico. Pular: menu ou Esc -> Pular
# tutorial. Chegar à saída conclui mesmo pulando passos.
const TUTORIAL_STEPS := [
	["objetivo", 260, "Bem-vinda ao tutorial!",
		"Você é a Luna, a mensageira da cura. O sangue dela carrega\n"
		+ "a cura que pode salvar os sobreviventes — atravesse as\n"
		+ "ruínas, derrote os zumbis e leve a cura ao laboratório.\n"
		+ "Este caminho ensina tudo, um passo de cada vez."],
	["mover", 700, "Andar e correr",
		"Segure Ctrl + A ou D para ANDAR devagar (preciso, para\n"
		+ "lugares apertados). Solte o Ctrl e segure só A ou D\n"
		+ "para CORRER. As setas ← e → também funcionam.\n"
		+ "Faça os dois: ande um pouco, depois corra."],
	["pulo", 1120, "Pular (baixo e alto)",
		"Aperte Espaço (ou W / ↑) para pular. Toque rápido =\n"
		+ "pulo BAIXO. Segure o botão = pulo ALTO. Você pode\n"
		+ "pular um instante depois de sair da beirada (coyote\n"
		+ "time). Pule duas vezes: uma baixo, uma alto."],
	["dash", 1540, "Dash (impulso rápido)",
		"Aperte Shift enquanto corre para dar um DASH: um\n"
		+ "impulso rápido para frente, ótimo para fugir de um\n"
		+ "zumbi ou atravessar um trecho perigoso.\n"
		+ "Corra para a direita e aperte Shift."],
	["agachar", 1920, "Agachar",
		"Segure S (ou ↓) para AGACHAR: a Luna fica menor e\n"
		+ "passa por lugares baixos. Agachada, A e D fazem ela\n"
		+ "andar devagar sem levantar.\n"
		+ "Agache e ande um pouco para a direita.\nAgachada, clique/F = soco baixo e, armada,\nclique atira agachada."],
	["escada", 2280, "Escadas",
		"Perto de uma escada, aperte W para SUBIR e S para\n"
		+ "DESCER. Na escada você não cai. Espaço pula para\n"
		+ "sair dela. Suba esta escada até a plataforma."],
	["agua", 2570, "Nadar",
		"Na água a Luna nada: A e D nadam para os lados,\n"
		+ "W sobe, S mergulha. Perto da superfície, Espaço\n"
		+ "faz ela sair pulando. Atravesse esta piscina\n"
		+ "nadando e saia do outro lado."],
	["combo", 2920, "Lutar sem arma: soco, soco, chute",
		"Desarmada, o CLIQUE ESQUERDO do mouse ataca:\n"
		+ "1º clique soco, 2º clique soco, 3º clique CHUTE\n"
		+ "(mais forte e empurra o zumbi). A tecla F faz o\n"
		+ "mesmo combo. Acerte o zumbi à frente 3 vezes."],
	["bloqueio", 3340, "Bloquear e aparar (parry)",
		"Segure o BOTÃO DIREITO do mouse para BLOQUEAR:\n"
		+ "o dano cai 70%, mas você anda devagar. Se apertar\n"
		+ "o botão direito NO INSTANTE do golpe do zumbi,\n"
		+ "você APARA (parry): dano zero e ele fica atordoado.\n"
		+ "Segure o bloqueio por um instante para treinar."],
	["bau", 3760, "Abrir baús com E",
		"Baús guardam essência, armas e munição. Chegue\n"
		+ "perto e aperte E para abrir (cada baú abre uma\n"
		+ "vez). O ícone sobre o baú mostra o que há dentro.\n"
		+ "Abra o baú de essência à frente."],
	["arma", 4140, "Pegar sua primeira arma",
		"Armas ficam em baús de arma e são desbloqueadas\n"
		+ "para sempre. Ao abrir, a arma já vem equipada.\n"
		+ "São 7 armas no jogo, cada uma no seu baú.\n"
		+ "Abra o baú e pegue a pistola."],
	["atirar", 4520, "Mirar e atirar",
		"Com uma arma, o MOUSE mira (a Luna aponta para\n"
		+ "onde o mouse está, inclusive para cima e para\n"
		+ "baixo) e o CLIQUE ESQUERDO atira. Armas\n"
		+ "automáticas atiram segurando o clique.\n"
		+ "A MIRA LASER vermelha mostra onde a bala vai\n(desligável nas Opções). Mire no zumbi e atire.\nA barra sobre o zumbi mostra a vida dele."],
	["recarga", 4920, "Recarregar com R",
		"Cada arma tem um pente (balas prontas) e uma\n"
		+ "reserva. Aperte R para RECARREGAR o pente usando\n"
		+ "a reserva. Recarregar leva um tempo: faça isso\n"
		+ "longe dos zumbis! Aperte R agora."],
	["trocar", 5260, "Trocar de arma (1-8 e roda do mouse)",
		"Tecla 1 = desarmada (soco/chute). Teclas 2 a 8 =\n"
		+ "armas desbloqueadas, na ordem em que achou.\n"
		+ "A RODA do mouse também troca de arma.\n"
		+ "Aperte 1 e depois 2 para voltar à pistola."],
	["municao", 5600, "Munição e itens que os zumbis soltam",
		"Baús de munição enchem a reserva da arma atual.\n"
		+ "Zumbis mortos soltam essência e, muitas vezes,\n"
		+ "caixas de munição: passe por cima para coletar\n"
		+ "(somem depois de um tempo). Abra o baú de munição."],
	["cura", 5940, "Vida, cura e essência",
		"A barra vermelha (canto superior esquerdo) é sua\n"
		+ "VIDA. Bandagens (+25) e kits médicos (+50) caem\n"
		+ "de zumbis raros: passe por cima para se curar.\n"
		+ "Q usa bandagem, H usa kit médico. O DINHEIRO\n"
		+ "($) compra na loja; a ESSÊNCIA é da cura.\n"
		+ "Pegue a bandagem à frente."],
	["checkpoint", 6320, "Checkpoint: onde você renasce",
		"O acampamento é o CHECKPOINT. Aperte E perto\n"
		+ "dele para ativar: se a Luna cair, ela renasce\n"
		+ "aqui, e não no começo da fase. Ative este."],
	["loja", 6680, "Laboratório portátil (loja)",
		"A bancada é o LABORATÓRIO PORTÁTIL, a loja do\n"
		+ "jogo. Com DINHEIRO (baús, zumbis e fases) você\n"
		+ "compra armas, munição, cura e melhorias.\n"
		+ "Abra a loja, veja os preços e feche com Esc."],
	["vitoria", 7060, "Objetivo e vitória",
		"Para vencer uma fase: derrote TODOS os zumbis\n"
		+ "dela ou chegue à SAÍDA (quando houver). Se cair,\n"
		+ "você renasce no checkpoint. Esc pausa o jogo.\n"
		+ "Atravesse o portão à frente e conclua o tutorial!"],
]

var tutorial_step := 0
var _tut_flags := {}
var _tut_panel: TextureRect
var _tut_title: Label
var _tut_body: Label
var _tut_progress: Label
var _tut_heal: Node2D


func _setup_tutorial() -> void:
	phase_title = "Tutorial — Aprenda a jogar"
	phase_subtitle = "Um passo de cada vez, sem pressa."
	asset_dir = "fase1"
	tile_prefix = "tile_01_cidade"
	cenario_prefix = "cenario_01_cidade"
	grounds = [Rect2(-200, 640, 2700, 120),
		Rect2(2640, 640, 5000, 120)]
	platforms = [Rect2(1060, 520, 240, 28),
		Rect2(2140, 520, 260, 28)]
	walls = [Rect2(-240, 0, 40, 760), Rect2(7600, 0, 40, 760)]
	pit_floors = [Rect2(2500, 860, 140, 44)]
	ladder_rects = [Rect2(2300, 520, 48, 120)]
	water_rects = [Rect2(2505, 652, 130, 208)]
	spawn_point = Vector2(180, 620)
	checkpoint_pos = Vector2(6320, 640)
	shop_pos = Vector2(6680, 640)
	exit_x = 7160.0
	world_left = -240.0
	world_right = 7640.0
	chest_defs = [
		["essence", 0, Vector2(3760, 640), "[E] abrir o baú"],
		["weapon", 1, Vector2(4140, 640), "[E] abrir o baú de arma"],
		["ammo", 0, Vector2(5600, 640), "[E] abrir o baú de munição"],
	]
	sign_defs = [
		["movimento", Vector2(620, 640)],
		["pulo", Vector2(1040, 640)],
		["ataque", Vector2(2840, 640)],
		["interagir", Vector2(3680, 640)],
		["mira", Vector2(4440, 640)],
		["recarga", Vector2(4840, 640)],
		["cura", Vector2(5860, 640)],
	]
	area_signs = []
	for entry in TUTORIAL_STEPS:
		area_signs.append([entry[2].split(":")[0].split("(")[0].strip_edges(),
			Vector2(entry[1], 452)])
	decor_defs = [
		["fase1/tile_01_cidade_decoracao_03", 900, 0.8, 640],
		["fase1/tile_01_cidade_decoracao_02", 3600, 0.85, 640],
		["fase1/tile_01_cidade_decoracao_04", 6100, 0.85, 640],
	]
	# Zumbis controlados: só depois do movimento básico, um por
	# lição de combate (combo, bloqueio, tiro).
	zombie_defs = [["comum", 3040, 640], ["comum", 3460, 640],
		["comum", 4680, 640]]


func _build_tutorial_panel(hud: CanvasLayer) -> void:
	if phase != 0:
		return
	_tut_panel = _hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(16, 528), Vector2(500, 176))
	_tut_panel.modulate.a = 0.94
	_tut_title = _hud_label(hud, Vector2(36, 540), 20,
		Color(1.0, 0.9, 0.55))
	_tut_body = _hud_label(hud, Vector2(36, 568), 13,
		Color(1, 0.97, 0.9), 460)
	_tut_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_body.size = Vector2(460, 100)
	_tut_progress = _hud_label(hud, Vector2(36, 676), 12,
		Color(0.75, 1.0, 0.85))
	# Bandagem da lição de cura (não some com o tempo).
	_tut_heal = Node2D.new()
	_tut_heal.set_script(load("res://scripts/heal_drop.gd"))
	_tut_heal.amount = 25
	_tut_heal.lifetime = 99999.0
	_tut_heal.global_position = Vector2(6020, 594)
	add_child(_tut_heal)
	_tutorial_show_step()


func _tutorial_show_step() -> void:
	if _tut_title == null:
		return
	if tutorial_step >= TUTORIAL_STEPS.size():
		_tut_title.text = "Tutorial concluído!"
		_tut_body.text = "Você aprendeu tudo. Boa sorte, mensageira!"
		_tut_progress.text = ""
		return
	var entry: Array = TUTORIAL_STEPS[tutorial_step]
	_tut_title.text = entry[2]
	_tut_body.text = entry[3]
	_tut_progress.text = "Passo %d de %d  •  faça a ação para avançar" \
		% [tutorial_step + 1, TUTORIAL_STEPS.size()] \
		+ "  •  Esc: pausa / pular tutorial"


func _tutorial_advance() -> void:
	tutorial_step += 1
	_tut_flags.clear()
	if tutorial_step < TUTORIAL_STEPS.size():
		show_toast("Muito bem! Próximo passo...")
	_tutorial_show_step()


func _tutorial_update(delta: float) -> void:
	if phase != 0 or tutorial_step >= TUTORIAL_STEPS.size() \
			or not is_instance_valid(player) or get_tree().paused:
		return
	var entry: Array = TUTORIAL_STEPS[tutorial_step]
	var id: String = entry[0]
	var x: float = player.global_position.x
	var done := false
	match id:
		"objetivo":
			done = x > 500.0
		"mover":
			if Input.is_action_pressed("walk") and \
					absf(player.velocity.x) > 30.0:
				_tut_flags["andou"] = true
			if not Input.is_action_pressed("walk") and \
					absf(player.velocity.x) > 220.0:
				_tut_flags["correu"] = true
			done = _tut_flags.has("andou") and _tut_flags.has("correu")
		"pulo":
			if player.velocity.y < -350.0 and not _tut_flags.has("no_ar"):
				_tut_flags["no_ar"] = true
				_tut_flags["pulos"] = int(_tut_flags.get("pulos", 0)) + 1
			if player.is_on_floor():
				_tut_flags.erase("no_ar")
			done = int(_tut_flags.get("pulos", 0)) >= 2
		"dash":
			done = player.dash_timer > 0.0
		"agachar":
			if player.crouching and absf(player.velocity.x) > 20.0:
				_tut_flags["t"] = float(_tut_flags.get("t", 0.0)) + delta
			done = float(_tut_flags.get("t", 0.0)) > 0.7
		"escada":
			done = player.climbing and player.global_position.y < 565.0
		"agua":
			if player.in_water:
				_tut_flags["nadou"] = true
			done = _tut_flags.has("nadou") and not player.in_water \
				and x > 2640.0
		"combo":
			if player.attack_timer > 0.0 and not _tut_flags.has("atk"):
				_tut_flags["atk"] = true
				_tut_flags["hits"] = int(_tut_flags.get("hits", 0)) + 1
			if player.attack_timer <= 0.0:
				_tut_flags.erase("atk")
			done = int(_tut_flags.get("hits", 0)) >= 3
		"bloqueio":
			if player.blocking:
				_tut_flags["t"] = float(_tut_flags.get("t", 0.0)) + delta
			done = float(_tut_flags.get("t", 0.0)) > 0.9
		"bau":
			done = chests.size() > 0 and chests[0].opened
		"arma":
			done = player.current_weapon == 1
		"atirar":
			done = player.mags[1] < 12
		"recarga":
			done = player.reload_timer > 0.0 or player.mags[1] >= 12
		"trocar":
			if player.current_weapon == 0:
				_tut_flags["desarmou"] = true
			done = _tut_flags.has("desarmou") \
				and player.current_weapon == 1
		"municao":
			done = chests.size() > 2 and chests[2].opened
		"cura":
			done = not is_instance_valid(_tut_heal)
		"checkpoint":
			done = checkpoint_active
		"loja":
			if shop_open:
				_tut_flags["abriu"] = true
			done = _tut_flags.has("abriu") and not shop_open
		"vitoria":
			done = victory_shown
	# Nunca trava: quem passou bem do trecho avança mesmo assim.
	if not done and id != "vitoria" and x > float(entry[1]) + 560.0:
		done = true
	if done:
		_tutorial_advance()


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
		["money", 0, Vector2(1020, 310), _chest_prompt("money")],
		["doc", 0, Vector2(1130, 310), _chest_prompt("doc")],
		["ammo", 0, Vector2(2100, 640), _chest_prompt("ammo")],
		["money", 0, Vector2(2520, 280), _chest_prompt("money")],
		["ammo", 0, Vector2(4180, 640), _chest_prompt("ammo")],
	]
	sign_defs = []  # rework: tutorial ensina; sem placas na fase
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
	]
	# 12 zumbis, os 9 tipos, distribuídos pelos corredores.
	zombie_defs = [
		["comum", 700, 640], ["comum_enfermeira", 950, 640],
		["comum", 1250, 640], ["corredor", 1750, 640],
		["rastejante", 1980, 640], ["comum_enfermeira", 2250, 640],
		["cuspidor", 2620, 640], ["explosivo", 2900, 640],
		["blindado", 3250, 640], ["corredor", 3500, 640],
		["tanque", 3850, 640], ["mutante_especial", 4320, 640],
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
		# Bases pintadas alinhadas ao chão (y=640): sem faixa de
		# céu entre decoração e chão (bug reportado 15/12).
		["ceu", Vector2(0.04, 0.10), -100, -60.0, 1.0],
		["distante", Vector2(0.25, 0.40), -80, -12.0, 1.0],
		["medio", Vector2(0.55, 0.40), -60, -12.0, 1.0],
		["decoracao", Vector2(0.78, 0.40), -25, 0.0, 0.85],
		["frente", Vector2(1.08, 0.40), 6, -30.0, 0.40],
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
	# Subsolo: terra escura em grade exata de 512px (tile de chão
	# escurecido), sem costuras — cross-section coerente do terreno.
	for row_y in [760.0]:
		var x := world_left
		while x < world_right:
			var w := minf(512.0, world_right - x)
			var spr := Sprite2D.new()
			spr.texture = _tex("res://assets/mundo/%s/%s_chao_centro.png"
				% [asset_dir, tile_prefix])
			spr.centered = false
			spr.region_enabled = true
			spr.region_rect = Rect2(0, 0, w, 120)
			spr.position = Vector2(x, row_y)
			spr.z_index = -3
			spr.modulate = Color(0.38, 0.35, 0.36)
			add_child(spr)
			x += 512.0
	# Paredes dos fossos alinhadas às bordas do buraco.
	for rect in pit_floors:
		for px in [rect.position.x - 18.0,
				rect.position.x + rect.size.x + 18.0]:
			# Parede do fosso: do chão (640) ao fundo (860+),
			# encostada na borda, sem vão.
			_sprite(
				"res://assets/mundo/%s/%s_parede_centro.png"
				% [asset_dir, tile_prefix],
				Vector2(px, 752), Vector2(0.16, 0.92), -2,
				Color(0.55, 0.57, 0.62))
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
		# Grade exata sem sobreposição: tampa esquerda (256),
		# centro/variação (512, último recortado) e tampa direita.
		var x := rect.position.x
		var end := rect.position.x + rect.size.x
		_ground_tile("chao_esquerda", x, rect.position.y, 256.0)
		x += 256.0
		var flip := false
		while x < end - 256.0:
			var w := minf(512.0, end - 256.0 - x)
			_ground_tile("chao_variacao" if flip else "chao_centro",
				x, rect.position.y, w)
			x += w
			flip = not flip
		_ground_tile("chao_direita", end - 256.0, rect.position.y, 256.0)
	elif kind == "plataforma":
		# Laje com o topo EXATAMENTE na superfície física + suportes
		# escuros nas pontas até o chão (fora dos fossos/água).
		var spr := Sprite2D.new()
		spr.texture = _tex("res://assets/mundo/%s/%s_plataforma_longa.png"
			% [asset_dir, tile_prefix])
		spr.centered = false
		spr.position = rect.position
		spr.scale = Vector2(rect.size.x / 256.0,
			(rect.size.y + 14.0) / 40.0)
		spr.z_index = -1
		add_child(spr)
		if rect.position.y < 600.0:
			for sx in [rect.position.x + 26.0,
					rect.position.x + rect.size.x - 26.0]:
				var over_pit := false
				for pit in pit_floors:
					if sx > pit.position.x - 30.0 and sx < \
							pit.position.x + pit.size.x + 30.0:
						over_pit = true
				if over_pit:
					continue
				var h := 640.0 - (rect.position.y + rect.size.y)
				var post := _sprite(
					"res://assets/mundo/%s/%s_parede_centro.png"
					% [asset_dir, tile_prefix],
					Vector2(sx, rect.position.y + rect.size.y + h / 2.0),
					Vector2(0.15, h / 256.0), -2,
					Color(0.5, 0.48, 0.5))
				post.offset = Vector2.ZERO
	else:  # parede lateral: parede do pacote atrás do limite
		var y := rect.position.y
		while y < rect.position.y + rect.size.y:
			_sprite("res://assets/mundo/%s/%s_parede_centro.png"
				% [asset_dir, tile_prefix],
				Vector2(rect.get_center().x, y + 128),
				Vector2(0.55, 1.0), -2, Color(0.8, 0.78, 0.8))
			y += 256.0

func _ground_tile(name: String, x: float, top: float,
		width: float = 512.0) -> void:
	var spr := Sprite2D.new()
	spr.texture = _tex("res://assets/mundo/%s/%s_%s.png"
		% [asset_dir, tile_prefix, name])
	spr.centered = false
	spr.region_enabled = true
	spr.region_rect = Rect2(0, 0, width, 120)
	spr.position = Vector2(x, top)
	spr.z_index = -1
	add_child(spr)


# Sprite ancorado pela área pintada real: base exatamente em
# ground_y e centro horizontal no x pedido (nada flutuando).
func _grounded(path: String, x: float, ground_y: float,
		scale_v: float, z: int = -1,
		modulate_c: Color = Color.WHITE) -> Sprite2D:
	var spr := _sprite(path, Vector2(x, ground_y),
		Vector2.ONE * scale_v, z, modulate_c)
	var img := spr.texture.get_image()
	var used := img.get_used_rect()
	var size := spr.texture.get_size()
	spr.offset = Vector2(
		-(used.position.x + used.size.x / 2.0 - size.x / 2.0),
		-(used.position.y + used.size.y - size.y / 2.0))
	return spr

func _decorate() -> void:
	for entry in decor_defs:
		_grounded("res://assets/mundo/%s.png" % entry[0],
			entry[1], entry[3], entry[2], -1)
	# Obstáculos compartilhados ancorados no chão, um por trecho,
	# longe de baús/checkpoint/loja (rework de organização).
	var shared := "res://assets/mundo/compartilhados/obstaculo_%s_00.png"
	if phase == 1:
		_grounded(shared % "vegetacao", 560, 640, 0.7, 0)
		_grounded(shared % "barril", 1010, 640, 0.55, 0)
		_grounded(shared % "poste", 1520, 640, 0.85, -1)
		_grounded(shared % "pneus", 1980, 640, 0.6, 0)
		_grounded(shared % "escombro", 2380, 640, 0.7, 0)
		_grounded(shared % "onibus", 2620, 640, 0.72, -2)
	elif phase == 2:
		_grounded(shared % "carrinho", 880, 640, 0.6, 0)
		_grounded(shared % "vidro", 1320, 640, 0.6, 0)
		_grounded(shared % "escombro", 2050, 640, 0.7, 0)
		_grounded(shared % "fio_eletrico", 2950, 640, 0.6, 0)
		_grounded(shared % "carrinho", 3750, 640, 0.6, 0)
	elif phase >= 3:
		var themes := {3: ["escombro", "fio_eletrico", "vidro"],
			4: ["barril", "fio_eletrico", "pneus"],
			5: ["ponte_quebrada", "vegetacao", "escombro"],
			6: ["vegetacao", "escombro", "vegetacao"],
			7: ["pneus", "barril", "escombro"],
			8: ["vidro", "carrinho", "fio_eletrico"]}
		var obs: Array = themes[phase]
		for i in 3:
			_grounded(shared % obs[i],
				world_left + (world_right - world_left) \
				* (0.22 + 0.28 * i), 640, 0.65, 0)
	else:  # tutorial: poucos marcos, caminho limpo
		_grounded(shared % "vegetacao", 480, 640, 0.7, 0)
		_grounded(shared % "poste", 1700, 640, 0.85, -1)
		_grounded(shared % "barril", 4400, 640, 0.55, 0)
		_grounded(shared % "pneus", 5400, 640, 0.6, 0)
		_grounded(shared % "escombro", 6400, 640, 0.7, 0)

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
		_sign("Escada: W / S",
			Vector2(rect.get_center().x, rect.position.y - 30), 15, 200)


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
		# Água preenche o fosso até as bordas/margem alinhada.
		volume.position = rect.position + Vector2(-8, -6)
		volume.size = rect.size + Vector2(16, 6)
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
		_sign("Água: W / S nada, Espaço sai",
			Vector2(rect.get_center().x, rect.position.y - 36), 15, 320)


func _build_ambient_fx() -> void:
	if phase == 0 or phase == 1:
		# Tutorial (0) e Fase 1: cidade ao amanhecer — sem goteira
		# de hospital no céu (bug da gota gigante reportado).
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_fogo",
			4, 12.0, Vector2(1040, 592), Vector2.ONE * 0.55, 1)
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_folhas",
			4, 6.0, Vector2(700, 500), Vector2.ONE * 0.8, 5)
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_folhas",
			4, 6.0, Vector2(2300, 470), Vector2.ONE * 0.8, 5)
		var fog := _anim_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_neblina",
			4, 3.0, Vector2(1600, 560), Vector2(2.6, 1.1), 5)
		fog.modulate.a = 0.35
		_sprite("res://assets/mundo/efeitos/efeito_ambiente_raio_sol.png",
			Vector2(420, 330), Vector2.ONE * 1.6, -20,
			Color(1, 1, 1, 0.35))
	elif phase == 2:
		# Hospital: goteiras, lâmpadas frias, poeira e neblina leve.
		for gx in [900.0, 2400.0, 3900.0]:
			# Goteira discreta: sprite 192px, conteúdo até y=184;
			# escala 0,45 e base encostada no chão (y=640).
			var drip := _anim_sprite(
				"res://assets/mundo/efeitos/efeito_ambiente_goteira",
				4, 6.0, Vector2(gx, 600), Vector2.ONE * 0.45, 5)
			drip.modulate.a = 0.85
		for lx in [600.0, 2000.0, 3400.0, 4300.0]:
			_sprite(
				"res://assets/mundo/efeitos/efeito_ambiente_lampada_fria.png",
				Vector2(lx, 300), Vector2.ONE * 1.1, -20,
				Color(0.8, 0.95, 1, 0.5))
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(1500, 560), Vector2.ONE * 0.9, 5)
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(3300, 560), Vector2.ONE * 0.9, 5)
		var fog2 := _anim_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_neblina",
			4, 3.0, Vector2(2600, 560), Vector2(2.6, 1.1), 5)
		fog2.modulate.a = 0.3
	else:  # fases 3-8: poeira/neblina/luz conforme o tema
		var mid := (world_left + world_right) / 2.0
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(mid - 900, 560), Vector2.ONE * 0.9, 5)
		_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_poeira",
			4, 5.0, Vector2(mid + 900, 560), Vector2.ONE * 0.9, 5)
		var fog3 := _anim_sprite(
			"res://assets/mundo/efeitos/efeito_ambiente_neblina",
			4, 3.0, Vector2(mid, 560), Vector2(2.6, 1.1), 5)
		fog3.modulate.a = 0.32 if phase in [3, 6, 8] else 0.2
		if phase in [4, 7]:
			_anim_sprite("res://assets/mundo/efeitos/efeito_ambiente_fogo",
				4, 12.0, Vector2(mid - 400, 596), Vector2.ONE * 0.5, 1)


func _build_exit() -> void:
	if exit_x < 0.0:
		return
	_grounded(
		"res://assets/mundo/compartilhados/obstaculo_portao_aberto_00.png",
		exit_x, 640, 0.8, -1)

# ---------- checkpoint e loja ----------

var checkpoint_sprite: Sprite2D
var checkpoint_prompt: Label
var checkpoint_glow: AnimatedSprite2D
var shop_prompt: Label


func _build_checkpoint() -> void:
	checkpoint_sprite = _grounded(
		"res://assets/mundo/checkpoint/checkpoint_acampamento_inativo.png",
		checkpoint_pos.x, checkpoint_pos.y, 0.5, -1)
	checkpoint_glow = _anim_sprite(
		"res://assets/mundo/checkpoint/efeito_ambiente_checkpoint",
		4, 6.0, checkpoint_pos + Vector2(0, -56),
		Vector2.ONE * 0.42, 1)
	checkpoint_glow.modulate.a = 0.75
	checkpoint_glow.visible = false
	_sign("Checkpoint", checkpoint_pos + Vector2(0, -196), 16)
	checkpoint_prompt = _sign("[E] ativar o checkpoint",
		checkpoint_pos + Vector2(0, -226), 16, 340,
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
	show_toast("Checkpoint ativado! Progresso salvo.")
	if campaign_mode:
		campaign["checkpoint_phase"] = phase
		campaign["checkpoint_x"] = checkpoint_pos.x
		_save_campaign()


func _build_shop() -> void:
	_grounded("res://assets/mundo/loja/loja_bancada_ativa.png",
		shop_pos.x, shop_pos.y, 0.46, -1)
	_sign("Laboratório portátil", shop_pos + Vector2(0, -196), 16)
	shop_prompt = _sign("[E] ver a loja",
		shop_pos + Vector2(0, -226), 16, 340, Color(1, 0.88, 0.5))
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
	if kind == "money":
		node.set_meta("amount", 25 + phase * 7)
	if weapon_id > 0:
		node.set_meta("weapon_id", weapon_id)
	add_child(node)
	var spr := Sprite2D.new()
	spr.texture = _chest_texture(kind, "fechado")
	var cimg := spr.texture.get_image().get_used_rect()
	var csize := spr.texture.get_size()
	spr.offset = Vector2(
		-(cimg.position.x + cimg.size.x / 2.0 - csize.x / 2.0),
		-(cimg.position.y + cimg.size.y - csize.y / 2.0))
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
	elif kind == "money":
		icon_node.texture = load("res://assets/icones/icone_tesouro.png")
		label_text = "Dinheiro"
	elif kind == "doc":
		icon_node.texture = load("res://assets/icones/icone_essencia.png")
		label_text = "Documento"
	else:
		icon_node.texture = load("res://assets/icones/icone_essencia.png")
		label_text = "Essência"
	icon_node.position = Vector2(0, -78)
	icon_node.scale = Vector2.ONE * 0.38
	node.add_child(icon_node)
	# Rework: placa+nome só aparecem perto (<=300px); de longe só
	# o ícone pequeno marca o baú — sem fileira de placas na tela.
	var plate := _sprite(
		"res://assets/mundo/interface/elementos/ui_placa_rotulo.png",
		pos + Vector2(0, -118), Vector2(0.4, 0.4), 3)
	plate.modulate.a = 0.9
	plate.visible = false
	var name_label := _sign(label_text, pos + Vector2(0, -118), 13, 200)
	name_label.visible = false
	var prompt := _sign(prompt_text, pos + Vector2(0, -162), 15, 320,
		Color(1, 0.88, 0.5))
	prompt.visible = false
	var already: bool = campaign_mode and _chest_id(pos) \
		in campaign.get("opened_chests", [])
	if already:
		spr.texture = _chest_texture(kind, "aberto")
		icon_node.visible = false
		node.set_meta("opened", true)
	chests.append({"node": node, "sprite": spr, "prompt": prompt,
		"kind": kind, "pos": pos, "opened": already,
		"icon": icon_node,
		"open_timer": 0.0, "plate": plate, "name_label": name_label})
	if kind == "essence" and chest_node == null:
		chest_node = node
		chest_prompt = prompt


func _build_signs() -> void:
	# Placas desenhadas do pacote (só no tutorial, menores e
	# ancoradas no chão; nas fases quem ensina é o tutorial).
	for entry in sign_defs:
		_grounded("res://assets/mundo/placas/obstaculo_placa_%s_00.png"
			% entry[0], entry[1].x, entry[1].y, 0.24, 0)

func _build_area_signs() -> void:
	# Placas de área discretas, mesmo tamanho em toda a fase.
	for entry in area_signs:
		var plate := _sprite(
			"res://assets/mundo/interface/elementos/ui_placa_rotulo.png",
			entry[1], Vector2(0.46, 0.46), 3)
		plate.modulate.a = 0.85
		_sign(entry[0], entry[1], 13, 200)

# ---------- zumbis, HUD, morte/respawn, vitória ----------

const ZombieScene := preload("res://scenes/zombie.tscn")

var player: Node2D = null
var health_bar: Control
var health_fill: TextureRect
var health_label: Label
var essence_label: Label
var _heal_label: Label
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
const BAR_WIDTH := 182.0
const HUD_MARGIN := 16.0


func _ready_etapa2() -> void:
	player = $Player
	player.z_index = 2
	player.global_position = spawn_point
	player.ladder_rects = ladder_rects
	player.water_rects = water_rects
	player.ladder_rect = ladder_rects[0] if ladder_rects.size() > 0 else Rect2()
	player.water_rect = water_rects[0] if water_rects.size() > 0 else Rect2()
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		cam.limit_left = int(world_left)
		cam.limit_right = int(world_right)
		cam.limit_top = -700
		cam.limit_bottom = 800
	_spawn_zombies()
	if campaign_mode:
		_apply_campaign_to_player()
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
		Vector2(HUD_MARGIN, HUD_MARGIN), Vector2(300, 80))
	_hud_tex(hud, "res://assets/icones/icone_vida.png",
		Vector2(28, 26), Vector2(24, 24))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_vida_moldura.png",
		Vector2(60, 24), Vector2(BAR_WIDTH + 16, 30))
	health_bar = Control.new()
	health_bar.position = Vector2(68, 28)
	health_bar.size = Vector2(BAR_WIDTH, 22)
	health_bar.clip_contents = true
	hud.add_child(health_bar)
	health_fill = _hud_tex(health_bar,
		"res://assets/mundo/interface/elementos/ui_hud_vida_preenchimento.png",
		Vector2.ZERO, Vector2(BAR_WIDTH, 22))
	health_label = _hud_label(hud, Vector2(68, 29), 14, cream,
		BAR_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	health_label.text = "100 / 100"
	_hud_tex(hud, "res://assets/icones/icone_essencia.png",
		Vector2(30, 60), Vector2(20, 20))
	essence_label = _hud_label(hud, Vector2(56, 61), 15,
		Color(0.6, 1.0, 0.8))
	essence_label.text = "0"
	zombies_label = _hud_label(hud, Vector2(176, 61), 15, cream,
		124, HORIZONTAL_ALIGNMENT_RIGHT)
	zombies_label.text = "☠ %d" % zombies_remaining
	# Superior direito: título da fase (mesma margem/largura).
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(964, HUD_MARGIN), Vector2(300, 44))
	phase_label = _hud_label(hud, Vector2(964, 27), 15, cream,
		300, HORIZONTAL_ALIGNMENT_CENTER)
	phase_label.text = phase_title
	# Inferior direito: arma + munição + dica, alinhados ao slot.
	_hud_tex(hud, "res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(964, 624), Vector2(300, 80))
	_hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_slot_normal.png",
		Vector2(976, 636), Vector2(56, 56))
	weapon_icon = TextureRect.new()
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.position = Vector2(980, 640)
	weapon_icon.size = Vector2(48, 48)
	hud.add_child(weapon_icon)
	weapon_label = _hud_label(hud, Vector2(1044, 640), 17, cream)
	weapon_label.text = "Desarmada"
	weapon_hint = _hud_label(hud, Vector2(1044, 668), 12,
		Color(1, 0.88, 0.5))
	weapon_hint.text = ""
	# Sem lembrete permanente de comandos (rework HUD): dicas só
	# no tutorial/contextuais. Ícones de cura no canto inferior.
	_hud_tex(hud, "res://assets/icones/icone_bandagem.png",
		Vector2(28, 676), Vector2(26, 26))
	_hud_tex(hud, "res://assets/icones/icone_kit_medico.png",
		Vector2(96, 676), Vector2(26, 26))
	_hud_tex(hud, "res://assets/icones/icone_tesouro.png",
		Vector2(102, 58), Vector2(20, 20))
	_heal_label = _hud_label(hud, Vector2(56, 680), 14, cream)
	_heal_label.text = "Q 1        H 0"
	_build_tutorial_panel(hud)
	# Aviso único central (desbloqueio/pickup/checkpoint): um só lugar.
	toast_panel = _hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(420, 76), Vector2(440, 42))
	toast_panel.visible = false
	toast_label = _hud_label(hud, Vector2(420, 85), 18,
		Color(1.0, 0.9, 0.55), 440, HORIZONTAL_ALIGNMENT_CENTER)
	toast_label.visible = false
	# Título da fase ao entrar (some sozinho).
	var splash_panel := _hud_tex(hud,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(430, 96), Vector2(420, 84))
	splash_panel.modulate.a = 0.82
	splash_panel.visible = false
	splash_label = _hud_label(hud, Vector2(340, 110), 24, cream,
		600, HORIZONTAL_ALIGNMENT_CENTER)
	splash_label.text = phase_title
	splash_label.visible = false
	splash_label.set_meta("panel", splash_panel)
	splash_sub = _hud_label(hud, Vector2(340, 146), 14,
		Color(0.85, 1.0, 0.9), 600, HORIZONTAL_ALIGNMENT_CENTER)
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
	var panel: TextureRect = splash_label.get_meta("panel")
	panel.visible = true
	panel.modulate.a = 0.82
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
var version_label: Label
var update_layer: CanvasLayer
var update_label: Label
var update_bar_bg: ColorRect
var update_bar_fg: ColorRect
var update_status_label: Label
var updater: Node
var _update_checked := false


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
	button.size = Vector2(264, 60)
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
	button.size = Vector2(width, 60)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.pressed.connect(func() -> void: Audio.play("ui_confirmar"))
	button.pressed.connect(callable)
	layer.add_child(button)
	var label := _hud_label(button, Vector2(0, 17), 17,
		Color(1, 0.95, 0.85), width, HORIZONTAL_ALIGNMENT_CENTER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	return button


func _center_title(layer: CanvasLayer, text: String, y: float,
		size: int = 34) -> Label:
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
		Vector2(440, 30), Vector2(400, 93))
	_hud_label(menu_layer, Vector2(340, 132), 16, cream, 600,
		HORIZONTAL_ALIGNMENT_CENTER).text = \
		"A mensageira da cura atravessa as ruínas."
	var by := 168.0
	if campaign_mode and Campaign.has_save() \
			and int(campaign.get("current_phase", 0)) >= 1:
		_text_button(menu_layer, "Continuar campanha",
			Vector2(508, by),
			func() -> void: start_from_menu(
				int(campaign.get("current_phase", 1))))
		by += 68.0
	_menu_button(menu_layer, "jogar", Vector2(508, by),
		func() -> void: start_from_menu(0))
	by += 68.0
	_text_button(menu_layer, "Pular tutorial", Vector2(508, by),
		func() -> void: start_from_menu(1))
	by += 68.0
	_text_button(menu_layer, "Selecionar fase", Vector2(508, by),
		show_phase_select)
	by += 68.0
	_text_button(menu_layer, "Opções (volume)", Vector2(508, by),
		show_options)
	by += 68.0
	_menu_button(menu_layer, "sair", Vector2(508, by),
		func() -> void: get_tree().quit())
	version_label = _hud_label(menu_layer, Vector2(24, 684), 15,
		Color(1, 1, 1, 0.8))
	version_label.text = "Versão " + GameVersion.VERSION
	_hud_label(menu_layer, Vector2(140, 620), 13,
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
	_center_title(select_layer, "Selecionar fase", 40, 30)
	var unlocked_max := 8
	if campaign_mode:
		unlocked_max = int(campaign.get("unlocked_phase", 1))
	_text_button(select_layer, "Tutorial — Aprenda a jogar",
		Vector2(440, 92), func() -> void: choose_phase(0), 400.0)
	for n in range(1, 9):
		var title: String = PhaseData.PHASES[n]["title"]
		var locked := n > unlocked_max
		var label := ("🔒 " + title) if locked else title
		var btn := _text_button(select_layer, label,
			Vector2(440, 92 + n * 62),
			func() -> void: choose_phase(n), 400.0)
		btn.disabled = locked
		if locked:
			btn.modulate = Color(0.55, 0.55, 0.55)
	_menu_button(select_layer, "voltar", Vector2(508, 652),
		hide_phase_select)
	# Pausa.
	pause_layer = _overlay_layer(31)
	_overlay_bg(pause_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.88)
	_center_title(pause_layer, "Pausa", 110, 34)
	_hud_label(pause_layer, Vector2(340, 162), 16, cream, 600,
		HORIZONTAL_ALIGNMENT_CENTER).text = phase_title
	_menu_button(pause_layer, "continuar", Vector2(508, 196),
		toggle_pause)
	var py := 264.0
	if phase == 0:
		_text_button(pause_layer, "Pular tutorial", Vector2(508, py),
			func() -> void: choose_phase(1))
		py += 68.0
	_text_button(pause_layer, "Opções (volume)", Vector2(508, py),
		show_options)
	py += 68.0
	_menu_button(pause_layer, "menu_principal", Vector2(508, py),
		go_to_menu)
	py += 68.0
	_menu_button(pause_layer, "sair", Vector2(508, py),
		func() -> void: get_tree().quit())
	# Loja funcional (mega atualização): armas progressivas,
	# munição, cura e melhorias com dinheiro do jogo.
	shop_layer = _overlay_layer(32)
	_overlay_bg(shop_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.92)
	_hud_tex(shop_layer,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(240, 36), Vector2(800, 648))
	_center_title(shop_layer, "Laboratório portátil — Loja", 52, 26)
	shop_money_label = _hud_label(shop_layer, Vector2(290, 96), 17,
		Color(1.0, 0.9, 0.55), 700, HORIZONTAL_ALIGNMENT_CENTER)
	shop_rows.clear()
	var items := _shop_items()
	for i in items.size():
		var col := i % 2
		var row := i / 2
		var bx := 282.0 + col * 392.0
		var by2 := 132.0 + row * 64.0
		var btn := _text_button(shop_layer, "", Vector2(bx, by2),
			_shop_buy.bind(i), 372.0)
		shop_rows.append(btn)
	_menu_button(shop_layer, "voltar", Vector2(508, 612), close_shop)
	# Documento de história coletável.
	doc_layer = _overlay_layer(37)
	_overlay_bg(doc_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.9)
	_hud_tex(doc_layer,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(340, 180), Vector2(600, 320))
	doc_label = _hud_label(doc_layer, Vector2(390, 220), 18, cream,
		500, HORIZONTAL_ALIGNMENT_CENTER)
	doc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	doc_label.size = Vector2(500, 240)
	# Morte (respawn automático preservado).
	death_layer = _overlay_layer(33)
	_overlay_bg(death_layer,
		"res://assets/mundo/interface/fundos/ui_morte_fundo.png", 0.88)
	death_label = _center_title(death_layer,
		"A Luna caiu...\nMas a cura não pode parar.\nVocê renasce no checkpoint.", 290, 44)
	# Vitória (+ próxima fase a partir da Fase 1).
	victory_layer = _overlay_layer(34)
	_overlay_bg(victory_layer,
		"res://assets/mundo/interface/fundos/ui_vitoria_fundo.png", 0.93)
	victory_label = _center_title(victory_layer,
		"Tutorial concluído!" if phase == 0
		else ("A cura chegou ao laboratório!" if phase == 8
		else "Vitória! A cura avança."), 210, 36)
	_hud_label(victory_layer, Vector2(240, 286), 22, cream, 800,
		HORIZONTAL_ALIGNMENT_CENTER).text = \
		"Você aprendeu tudo. Agora a cidade espera." if phase == 0 \
		else phase_title + " concluída"
	if phase < 8:
		var nxt: int = phase + 1
		var nxt_title: String = PhaseData.PHASES[nxt]["title"]
		victory_next_button = _text_button(victory_layer,
			"Começar a Fase 1" if phase == 0 else "Próxima: " + nxt_title, Vector2(400, 336),
			func() -> void: choose_phase(nxt), 480.0)
	else:
		victory_next_button = _text_button(victory_layer,
			"Campanha concluída! Jogar de novo", Vector2(400, 336),
			func() -> void: choose_phase(1), 480.0)
	_text_button(victory_layer, "Continuar jogando", Vector2(480, 428),
		func() -> void: victory_layer.visible = false)
	_menu_button(victory_layer, "menu_principal", Vector2(480, 520),
		go_to_menu)
	# Carregando (transição curta do menu para a fase).
	# Atualizador automático (GitHub): prompt + progresso no menu.
	update_layer = _overlay_layer(40)
	_overlay_bg(update_layer,
		"res://assets/mundo/interface/fundos/ui_menu_principal_fundo.png",
		0.9)
	_hud_tex(update_layer,
		"res://assets/mundo/interface/elementos/ui_hud_painel.png",
		Vector2(290, 190), Vector2(700, 320))
	_center_title(update_layer, "Atualização disponível", 222, 36)
	update_label = _hud_label(update_layer, Vector2(340, 282), 21,
		cream, 600, HORIZONTAL_ALIGNMENT_CENTER)
	update_bar_bg = ColorRect.new()
	update_bar_bg.color = Color(0, 0, 0, 0.55)
	update_bar_bg.position = Vector2(390, 392)
	update_bar_bg.size = Vector2(500, 22)
	update_bar_bg.visible = false
	update_layer.add_child(update_bar_bg)
	update_bar_fg = ColorRect.new()
	update_bar_fg.color = Color(0.45, 0.95, 0.6)
	update_bar_fg.position = Vector2(392, 394)
	update_bar_fg.size = Vector2(0, 18)
	update_bar_fg.visible = false
	update_layer.add_child(update_bar_fg)
	_text_button(update_layer, "Baixar agora", Vector2(330, 436),
		_on_update_download, 300.0)
	_text_button(update_layer, "Depois", Vector2(650, 436),
		func() -> void: update_layer.visible = false, 300.0)
	update_status_label = _hud_label(menu_layer, Vector2(856, 684),
		15, Color(1, 1, 1, 0.75), 400, HORIZONTAL_ALIGNMENT_RIGHT)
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
	_check_updates()


func _check_updates() -> void:
	if _update_checked:
		return
	_update_checked = true
	updater = Node.new()
	updater.set_script(load("res://scripts/updater.gd"))
	add_child(updater)
	updater.update_available.connect(_on_update_available)
	updater.download_progress.connect(_on_update_progress)
	updater.update_ready.connect(_on_update_ready)
	updater.update_failed.connect(_on_update_failed)
	updater.no_update.connect(
		func() -> void: update_status_label.text = "Jogo atualizado.")
	update_status_label.text = "Verificando atualizações..."
	updater.check()


func _on_update_available(info: Dictionary) -> void:
	update_status_label.text = ""
	var notes := str(info.get("notes", ""))
	update_label.text = "Versão %s (você tem a %s).\n%s\n" \
		% [str(info.get("version", "?")), GameVersion.VERSION, notes] \
		+ "O jogo baixa e reinicia sozinho na versão nova."
	update_layer.visible = true


func _on_update_download() -> void:
	update_label.text = "Baixando atualização... não feche o jogo."
	update_bar_bg.visible = true
	update_bar_fg.visible = true
	updater.download_and_apply()


func _on_update_progress(fraction: float) -> void:
	update_bar_fg.size.x = 496.0 * fraction
	update_label.text = "Baixando atualização... %d%%" \
		% int(fraction * 100.0)


func _on_update_ready(version: String) -> void:
	update_label.text = "Atualização %s instalada!\n" % version \
		+ "Reiniciando o jogo..."
	await get_tree().create_timer(1.2).timeout
	updater.restart_game()


func _on_update_failed(message: String) -> void:
	# Discreto: nunca bloqueia o jogo (offline abre normal).
	update_layer.visible = false
	update_status_label.text = message


func show_phase_select() -> void:
	Audio.play("ui_selecionar_fase")
	select_layer.visible = true


func hide_phase_select() -> void:
	Audio.play("ui_voltar")
	select_layer.visible = false


func choose_phase(n: int) -> void:
	if campaign_mode:
		_save_campaign()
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


func start_from_menu(target: int) -> void:
	# Jogar = tutorial (0); Pular tutorial = Fase 1 (1).
	if phase == target:
		start_game()
	else:
		choose_phase(target)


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
	if phase == 0:
		_tut_flags["abriu"] = true
	Audio.play("item_loja_abrir", shop_pos)
	shop_open = true
	_refresh_shop()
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
		if doc_layer and doc_layer.visible:
			doc_layer.visible = false
			get_tree().paused = false
		elif shop_open:
			close_shop()
		elif select_layer.visible:
			hide_phase_select()
		elif not menu_open:
			toggle_pause()
	if event is InputEventKey and event.pressed and not event.echo \
			and is_instance_valid(player) and not menu_open \
			and not pause_open and not shop_open:
		if event.physical_keycode == KEY_Q:
			if not player.use_bandage():
				show_toast("Sem bandagem ou vida cheia (Q usa bandagem)")
		elif event.physical_keycode == KEY_H:
			if not player.use_kit():
				show_toast("Sem kit médico ou vida cheia (H usa kit)")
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
	_tutorial_update(delta)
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
			var sp: TextureRect = splash_label.get_meta("panel")
			sp.visible = _splash_timer > 0.0
			sp.modulate.a = sa * 0.82
	if _damage_flash_timer > 0.0:
		_damage_flash_timer -= delta
		damage_flash.visible = _damage_flash_timer > 0.0
		damage_flash.modulate.a = clampf(_damage_flash_timer / 0.25,
			0.0, 0.85)
	if is_instance_valid(player) and health_bar:
		health_bar.size.x = BAR_WIDTH * clampf(
			float(player.health) / float(player.max_health), 0.0, 1.0)
		health_label.text = "%d / %d" % [player.health,
			player.max_health]
		if player.health < _prev_health:
			_damage_flash_timer = 0.28
		_prev_health = player.health
		low_health_overlay.visible = player.health > 0 \
			and player.health <= 30
		Audio.set_low_health(low_health_overlay.visible)
		if low_health_overlay.visible:
			low_health_overlay.modulate.a = 0.65 + 0.3 * sin(
				Time.get_ticks_msec() / 280.0)
		essence_label.text = "%d       $%d" % [player.essence, player.money]
		_heal_label.text = "Q %d        H %d" % [player.bandages, player.kits]
		zombies_label.text = ("Passo %d/%d" % [mini(tutorial_step + 1,
			TUTORIAL_STEPS.size()), TUTORIAL_STEPS.size()]) if phase == 0 \
			else "☠ %d" % zombies_remaining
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
				weapon_hint.text = ""
		elif player.has_any_weapon():
			weapon_icon.texture = null
			weapon_label.text = "Desarmada"
			weapon_hint.text = ""
		else:
			weapon_icon.texture = null
			weapon_label.text = "Desarmada"
			weapon_hint.text = ""
		# Fase 2: chegar à saída também conclui a fase.
		if exit_x > 0.0 and not victory_shown and not player.dead \
				and player.global_position.x >= exit_x - 30.0 \
				and player.global_position.y > 560.0:
			victory_shown = true
			player.play_victory()
	if is_instance_valid(player) and not get_tree().paused:
		for chest in chests:
			var dist: float = player.global_position.distance_to(chest.pos)
			chest.prompt.visible = not chest.opened and dist < 95.0
			var show_plate: bool = not chest.opened and dist < 300.0
			chest.plate.visible = show_plate
			chest.name_label.visible = show_plate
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
			chest_opened = true
			if campaign_mode:
				var opened: Array = campaign.get("opened_chests", [])
				if _chest_id(chest.pos) not in opened:
					opened.append(_chest_id(chest.pos))
				campaign["opened_chests"] = opened
				if chest.kind == "doc":
					var docs: Array = campaign.get("documents", [])
					if phase not in docs:
						docs.append(phase)
					campaign["documents"] = docs
				_save_campaign()
			if chest.kind == "doc" and PhaseData.DOCUMENTS.has(phase):
				var doc: Array = PhaseData.DOCUMENTS[phase]
				show_toast("Documento: " + str(doc[0]))
				if doc_label:
					doc_label.text = str(doc[0]) + "\n\n" + str(doc[1]) \
						+ "\n\n[Esc] fechar"
					doc_layer.visible = true
					get_tree().paused = true


func _on_zombie_died() -> void:
	zombies_remaining -= 1
	if is_instance_valid(player):
		# Dinheiro do jogo por infectado (economia da loja).
		player.money += 6 + phase * 2
	if phase == 0:
		return  # tutorial vence na saída, não matando os treinos
	if zombies_remaining <= 0 and not victory_shown:
		victory_shown = true
		player.play_victory()


func _on_victory_started() -> void:
	if campaign_mode and phase >= 1 and not _phase_reward_given:
		_phase_reward_given = true
		var reward: int = PhaseData.PHASES[phase]["reward"]
		player.money += reward
		var completed: Array = campaign.get("completed", [])
		if phase not in completed:
			completed.append(phase)
		campaign["completed"] = completed
		campaign["unlocked_phase"] = maxi(
			int(campaign.get("unlocked_phase", 1)),
			mini(8, phase + 1))
		campaign["current_phase"] = mini(8, phase + 1)
		_save_campaign()
		show_toast("Fase concluída! +%d de dinheiro" % reward)
	_victory_token += 1
	var token := _victory_token
	# A tela fica até o jogador escolher: próxima fase, continuar
	# jogando ou menu principal.
	Audio.play_stinger("musica_vitoria")
	Audio.play("ui_vitoria")
	victory_layer.visible = true


func _chest_id(pos: Vector2) -> String:
	return "%d:%d:%d" % [phase, int(pos.x), int(pos.y)]


# ---------- campanha: inventário persistente ----------
var doc_layer: CanvasLayer
var doc_label: Label


func _apply_campaign_to_player() -> void:
	var up: Dictionary = campaign.get("upgrades", {})
	player.max_health = 100 + 25 * int(up.get("vida", 0))
	player.mag_bonus = 4 * int(up.get("pente", 0))
	player.damage_bonus = 2 * int(up.get("dano", 0))
	player.money = int(campaign.get("money", 0))
	player.essence = int(campaign.get("essence", 0))
	player.bandages = int(campaign.get("bandages", 1))
	player.kits = int(campaign.get("kits", 0))
	var unlocked: Array = campaign.get("unlocked", [])
	var mags: Array = campaign.get("mags", [])
	var reserves: Array = campaign.get("reserves", [])
	for i in 8:
		if i < unlocked.size():
			player.unlocked[i] = bool(unlocked[i])
		if i < mags.size():
			player.mags[i] = int(mags[i])
		if i < reserves.size():
			player.reserves[i] = int(reserves[i])
	player.current_weapon = int(campaign.get("current_weapon", 0))
	if player.current_weapon > 0 and \
			not player.unlocked[player.current_weapon]:
		player.current_weapon = 0
	player.visual_weapon = player.current_weapon
	player.health = clampi(int(campaign.get("health", player.max_health)),
		1, player.max_health)
	# Checkpoint salvo desta fase vira respawn.
	if int(campaign.get("checkpoint_phase", -1)) == phase \
			and phase >= 1:
		checkpoint_active = true
		respawn_point = Vector2(
			float(campaign.get("checkpoint_x", checkpoint_pos.x)),
			620)


func _save_campaign() -> void:
	if not campaign_mode or not is_instance_valid(player):
		return
	campaign["money"] = player.money
	campaign["essence"] = player.essence
	campaign["bandages"] = player.bandages
	campaign["kits"] = player.kits
	campaign["unlocked"] = Array(player.unlocked)
	campaign["mags"] = Array(player.mags)
	campaign["reserves"] = Array(player.reserves)
	campaign["current_weapon"] = player.current_weapon
	campaign["health"] = player.health
	if phase >= 1:
		campaign["current_phase"] = phase
	Campaign.save_state(campaign)


# ---------- loja / economia ----------
func _shop_items() -> Array:
	# [id, texto-base] — preços em campaign.gd
	var items := []
	for wid in range(1, 8):
		items.append(["weapon_%d" % wid, wid])
	items.append(["ammo", 0])
	items.append(["bandage", 0])
	items.append(["kit", 0])
	for key in ["vida", "pente", "dano"]:
		items.append(["upgrade_" + key, key])
	return items


func _shop_item_text(item: Array) -> String:
	var id: String = item[0]
	if id.begins_with("weapon_"):
		var wid: int = item[1]
		var key: String = WeaponData.ORDER[wid - 1]
		var name: String = WeaponData.STATS[key]["name"]
		if player.unlocked[wid]:
			return "%s — já tem" % name
		if phase < int(Campaign.WEAPON_SHOP_PHASE[wid]):
			return "%s — libera na Fase %d" % [name,
				int(Campaign.WEAPON_SHOP_PHASE[wid])]
		var price: int = Campaign.WEAPON_PRICES[wid]
		return "%s — $%d" % [name, price] if price > 0 \
			else "%s — grátis" % name
	match id:
		"ammo":
			return "Munição (arma atual) — $%d" % Campaign.AMMO_PRICE
		"bandage":
			return "Bandagem +25 (tem %d) — $%d" % [player.bandages,
				Campaign.BANDAGE_PRICE]
		"kit":
			return "Kit médico +50 (tem %d) — $%d" % [player.kits,
				Campaign.KIT_PRICE]
		_:
			var key2: String = item[1]
			var spec: Dictionary = Campaign.UPGRADES[key2]
			var lvl: int = int(campaign.get("upgrades", {}).get(key2, 0)) \
				if campaign_mode else 0
			if lvl >= int(spec["max"]):
				return "%s — máximo" % spec["name"]
			return "%s (nv %d) — $%d" % [spec["name"], lvl + 1,
				int(spec["prices"][lvl])]


func _refresh_shop() -> void:
	if shop_money_label:
		shop_money_label.text = "Dinheiro: $%d   •   Essência: %d" \
			% [player.money, player.essence]
	var items := _shop_items()
	for i in mini(items.size(), shop_rows.size()):
		var btn: TextureButton = shop_rows[i]
		var label: Label = btn.get_child(0)
		label.text = _shop_item_text(items[i])


func _shop_buy(index: int) -> void:
	var item: Array = _shop_items()[index]
	var id: String = item[0]
	var price := 0
	if id.begins_with("weapon_"):
		var wid: int = item[1]
		if player.unlocked[wid]:
			show_toast("Você já tem essa arma.")
			return
		if phase < int(Campaign.WEAPON_SHOP_PHASE[wid]):
			show_toast("Essa arma libera numa fase mais adiante.")
			return
		price = int(Campaign.WEAPON_PRICES[wid])
	elif id == "ammo":
		price = Campaign.AMMO_PRICE
	elif id == "bandage":
		price = Campaign.BANDAGE_PRICE
	elif id == "kit":
		price = Campaign.KIT_PRICE
	else:
		var key2: String = item[1]
		var spec: Dictionary = Campaign.UPGRADES[key2]
		var lvl: int = int(campaign.get("upgrades", {}).get(key2, 0)) \
			if campaign_mode else 0
		if lvl >= int(spec["max"]):
			show_toast("Melhoria no nível máximo.")
			return
		price = int(spec["prices"][lvl])
	if player.money < price:
		Audio.play("ui_erro")
		show_toast("Dinheiro insuficiente: precisa de $%d." % price)
		return
	player.money -= price
	if id.begins_with("weapon_"):
		player.unlock_weapon(int(item[1]))
	elif id == "ammo":
		var wid2: int = player.current_weapon \
			if player.current_weapon > 0 else player.highest_unlocked()
		if wid2 < 1:
			wid2 = 1
		player.add_ammo(int(WeaponData.STATS[
			WeaponData.ORDER[wid2 - 1]]["chest_ammo"]), true, wid2)
	elif id == "bandage":
		player.bandages += 1
		show_toast("Bandagem comprada (Q usa).")
	elif id == "kit":
		player.kits += 1
		show_toast("Kit médico comprado (H usa).")
	else:
		var key3: String = item[1]
		var up: Dictionary = campaign.get("upgrades", {})
		up[key3] = int(up.get(key3, 0)) + 1
		campaign["upgrades"] = up
		match key3:
			"vida":
				player.max_health += 25
				player.health += 25
			"pente":
				player.mag_bonus += 4
			"dano":
				player.damage_bonus += 2
		show_toast("Melhoria aplicada: "
			+ str(Campaign.UPGRADES[key3]["name"]))
	Audio.play("item_loja_comprar")
	_refresh_shop()
	if campaign_mode:
		_save_campaign()


# ---------- opções de volume ----------
var options_panel: Node = null


func show_options() -> void:
	if options_panel == null:
		if not ResourceLoader.exists("res://scripts/options_panel.gd"):
			show_toast("Opções indisponíveis nesta versão.")
			return
		options_panel = load("res://scripts/options_panel.gd").new()
		add_child(options_panel)
	options_panel.show_options()
