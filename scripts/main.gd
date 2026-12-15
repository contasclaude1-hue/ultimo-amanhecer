extends Node2D
## Fase de teste — sistema de armas da Luna — ruínas ao amanhecer.
## Cenário montado por código: parallax, plataformas, escada (x≈620),
## piscina no buraco do chão (x1300-1450) e baús: essência (x=360),
## pistola (x=820, após a escada e antes do 1º zumbi) e munição
## (x=1700 e x=2700).

const GROUND_COLOR := Color(0.23, 0.18, 0.16)
const PLATFORM_COLOR := Color(0.32, 0.25, 0.21)
const PLATFORM_TOP := Color(0.45, 0.5, 0.3)
const LADDER_RECT := Rect2(596, 520, 48, 120)
const WATER_RECT := Rect2(1305, 652, 140, 208)
const CHEST_POS := Vector2(360, 640)
const PISTOL_CHEST_POS := Vector2(820, 640)
const AMMO_CHEST_POS := [Vector2(1700, 640), Vector2(2700, 640)]
const PistolScript := preload("res://scripts/pistol.gd")


func _ready() -> void:
	_build_sky()
	_build_parallax()
	_build_level()
	_ready_etapa2()


func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -101
	add_child(layer)
	var sky := ColorRect.new()
	sky.color = Color(0.98, 0.62, 0.38)
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(sky)
	var glow := ColorRect.new()
	glow.color = Color(1.0, 0.8, 0.5, 0.55)
	glow.position = Vector2(0, 330)
	glow.size = Vector2(1280, 390)
	layer.add_child(glow)


func _build_parallax() -> void:
	var bg := ParallaxBackground.new()
	add_child(bg)
	# Prédios distantes destruídos.
	_add_building_layer(bg, 0.25, Color(0.42, 0.3, 0.36, 0.9),
		[[-100, 220, 180, 420], [140, 140, 150, 500], [360, 260, 200, 380],
		 [640, 110, 170, 530], [900, 230, 210, 410], [1180, 160, 160, 480],
		 [1420, 280, 220, 360], [1720, 130, 180, 510], [1980, 240, 200, 400],
		 [2260, 170, 170, 470], [2520, 260, 210, 380], [2820, 150, 180, 490]])
	# Ruínas mais próximas.
	_add_building_layer(bg, 0.55, Color(0.3, 0.22, 0.26, 0.95),
		[[60, 380, 220, 260], [420, 320, 190, 320], [760, 420, 240, 220],
		 [1150, 340, 200, 300], [1520, 430, 230, 210], [1900, 330, 210, 310],
		 [2280, 410, 240, 230], [2660, 350, 200, 290]])


func _add_building_layer(bg: ParallaxBackground, factor: float, color: Color, rects: Array) -> void:
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(factor, 0.4)
	bg.add_child(layer)
	for r in rects:
		var poly := Polygon2D.new()
		var x: float = r[0]
		var y: float = r[1]
		var w: float = r[2]
		var h: float = r[3]
		# Topo quebrado para cara de ruína.
		poly.polygon = PackedVector2Array([
			Vector2(x, y + h), Vector2(x, y + 40), Vector2(x + w * 0.35, y),
			Vector2(x + w * 0.55, y + 55), Vector2(x + w * 0.8, y + 15),
			Vector2(x + w, y + 70), Vector2(x + w, y + h)])
		poly.color = color
		layer.add_child(poly)


func _build_level() -> void:
	# Chão principal com um buraco no meio para testar pulo.
	_add_platform(Rect2(-200, 640, 1500, 120), GROUND_COLOR)
	_add_platform(Rect2(1450, 640, 1950, 120), GROUND_COLOR)
	# Plataformas em alturas variadas.
	_add_platform(Rect2(420, 520, 220, 28), PLATFORM_COLOR)
	_add_platform(Rect2(760, 430, 200, 28), PLATFORM_COLOR)
	_add_platform(Rect2(1080, 340, 200, 28), PLATFORM_COLOR)
	_add_platform(Rect2(1560, 520, 220, 28), PLATFORM_COLOR)
	_add_platform(Rect2(1920, 430, 200, 28), PLATFORM_COLOR)
	_add_platform(Rect2(2260, 340, 200, 28), PLATFORM_COLOR)
	_add_platform(Rect2(2580, 460, 260, 28), PLATFORM_COLOR)
	# Paredes nas bordas para a Luna não sair da fase.
	_add_platform(Rect2(-240, 0, 40, 760), GROUND_COLOR)
	_add_platform(Rect2(3400, 0, 40, 760), GROUND_COLOR)
	# Subsolo escuro sob todo o chão (a piscina desce até y=860).
	var underground := Polygon2D.new()
	underground.polygon = PackedVector2Array([Vector2(-240, 756), Vector2(3440, 756),
		Vector2(3440, 924), Vector2(-240, 924)])
	underground.color = Color(0.13, 0.11, 0.13)
	underground.z_index = -3
	add_child(underground)
	# Piscina no buraco do chão (x1300-1450): fundo escuro + chão do tanque.
	var pit := Polygon2D.new()
	pit.polygon = PackedVector2Array([Vector2(1296, 636), Vector2(1454, 636),
		Vector2(1454, 904), Vector2(1296, 904)])
	pit.color = Color(0.16, 0.14, 0.18)
	pit.z_index = -2
	add_child(pit)
	_add_platform(Rect2(1300, 860, 150, 44), GROUND_COLOR)
	_decorate()
	_build_ladder()
	_build_water()
	_build_chests()


func _add_platform(rect: Rect2, color: Color) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size / 2.0
	add_child(body)
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = rect.size
	shape.shape = rect_shape
	body.add_child(shape)
	var visual := Polygon2D.new()
	var hw := rect.size.x / 2.0
	var hh := rect.size.y / 2.0
	visual.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)])
	visual.color = color
	body.add_child(visual)
	# Faixa de mato/escombro no topo.
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, -hh + 8), Vector2(-hw, -hh + 8)])
	top.color = PLATFORM_TOP
	body.add_child(top)


func _decorate() -> void:
	# Escombros e um poste quebrado (só visual, sem colisão).
	for pos in [Vector2(300, 640), Vector2(980, 640), Vector2(1750, 640), Vector2(2900, 640)]:
		var rubble := Polygon2D.new()
		rubble.polygon = PackedVector2Array([
			pos + Vector2(-70, 0), pos + Vector2(-25, -38),
			pos + Vector2(30, -22), pos + Vector2(75, 0)])
		rubble.color = Color(0.36, 0.3, 0.28)
		add_child(rubble)
	var pole := Polygon2D.new()
	pole.polygon = PackedVector2Array([
		Vector2(1520, 640), Vector2(1532, 640), Vector2(1580, 430),
		Vector2(1645, 445), Vector2(1642, 458), Vector2(1588, 448)])
	pole.color = Color(0.2, 0.18, 0.2)
	add_child(pole)


func _poly(points: Array, color: Color, z: int = 1) -> Polygon2D:
	var poly := Polygon2D.new()
	var packed := PackedVector2Array()
	for p in points:
		packed.append(p)
	poly.polygon = packed
	poly.color = color
	poly.z_index = z
	add_child(poly)
	return poly


func _sign(text: String, pos: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.z_index = 4
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1, 0.96, 0.85))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(label)
	return label


func _build_ladder() -> void:
	# Escada de madeira em x≈620: do chão (640) à plataforma (520).
	var wood := Color(0.45, 0.32, 0.2)
	var wood_dark := Color(0.34, 0.23, 0.14)
	_poly([Vector2(610, 514), Vector2(617, 514), Vector2(617, 642), Vector2(610, 642)], wood)
	_poly([Vector2(623, 514), Vector2(630, 514), Vector2(630, 642), Vector2(623, 642)], wood)
	var y := 528.0
	while y < 640.0:
		_poly([Vector2(608, y), Vector2(632, y), Vector2(632, y + 5), Vector2(608, y + 5)], wood_dark)
		y += 22.0
	_sign("Escada: W sobe / S desce", Vector2(520, 486))


func _build_water() -> void:
	# Água translúcida na frente da Luna + linha de superfície + bolhas.
	_poly([WATER_RECT.position, WATER_RECT.position + Vector2(WATER_RECT.size.x, 0),
		WATER_RECT.position + WATER_RECT.size,
		WATER_RECT.position + Vector2(0, WATER_RECT.size.y)],
		Color(0.15, 0.45, 0.95, 0.36), 3)
	_poly([Vector2(WATER_RECT.position.x, WATER_RECT.position.y),
		Vector2(WATER_RECT.position.x + WATER_RECT.size.x, WATER_RECT.position.y),
		Vector2(WATER_RECT.position.x + WATER_RECT.size.x, WATER_RECT.position.y + 6),
		Vector2(WATER_RECT.position.x, WATER_RECT.position.y + 6)],
		Color(0.55, 0.85, 1.0, 0.75), 3)
	for bubble in [Vector2(1340, 720), Vector2(1395, 780), Vector2(1365, 830), Vector2(1420, 700)]:
		var pts: Array = []
		for i in 12:
			var a := TAU * float(i) / 12.0
			pts.append(bubble + Vector2(cos(a), sin(a)) * 6.0)
		_poly(pts, Color(0.8, 0.93, 1.0, 0.5), 3)
	_sign("Água: W/S nada, Espaço sai", Vector2(1246, 612))


var chest_node: Node2D
var chest_lid: Polygon2D
var chest_prompt: Label
var chest_opened := false
var chests: Array = []  # {node, lid, prompt, kind, pos, opened}


func _build_chests() -> void:
	_make_chest("essence", CHEST_POS, Color(0.42, 0.28, 0.16),
		Color(0.52, 0.35, 0.2), "[E] abrir o baú")
	_make_chest("pistol", PISTOL_CHEST_POS, Color(0.24, 0.27, 0.3),
		Color(0.34, 0.38, 0.42), "[E] abrir o baú de arma")
	for pos in AMMO_CHEST_POS:
		_make_chest("ammo", pos, Color(0.3, 0.38, 0.2),
			Color(0.4, 0.49, 0.27), "[E] abrir o baú de munição")


func _make_chest(kind: String, pos: Vector2, body_color: Color,
		lid_color: Color, prompt_text: String) -> void:
	var node := Node2D.new()
	node.name = "Chest_" + kind + "_" + str(int(pos.x))
	node.position = pos
	node.z_index = 1
	node.add_to_group("chest")
	node.set_meta("opened", false)
	node.set_meta("kind", kind)
	add_child(node)
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-34, -34), Vector2(34, -34),
		Vector2(34, 0), Vector2(-34, 0)])
	body.color = body_color
	node.add_child(body)
	var lid := Polygon2D.new()
	lid.polygon = PackedVector2Array([Vector2(-37, -50), Vector2(37, -50),
		Vector2(34, -34), Vector2(-34, -34)])
	lid.color = lid_color
	node.add_child(lid)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(-6, -50), Vector2(6, -50),
		Vector2(6, 0), Vector2(-6, 0)])
	band.color = Color(0.18, 0.16, 0.15)
	node.add_child(band)
	var lock := Polygon2D.new()
	lock.polygon = PackedVector2Array([Vector2(-7, -38), Vector2(7, -38),
		Vector2(7, -24), Vector2(-7, -24)])
	lock.color = Color(0.95, 0.78, 0.3)
	node.add_child(lock)
	var icon_node: Node2D = null
	# Ícone distinto flutuando sobre o baú (arma / munição / essência).
	if kind == "pistol":
		var icon := Node2D.new()
		icon.set_script(PistolScript)
		icon.show_fingers = false
		icon.position = Vector2(-14, -72)
		icon.scale = Vector2.ONE * 1.3  # ícone ~33px, legível sem exagero
		node.add_child(icon)
		icon_node = icon
		_sign("Baú de arma", pos + Vector2(-44, -122))
	elif kind == "ammo":
		for i in 3:
			var bx := -16.0 + float(i) * 16.0
			var bullet_icon := Polygon2D.new()
			bullet_icon.polygon = PackedVector2Array([
				Vector2(bx - 4, -66), Vector2(bx, -80), Vector2(bx + 4, -66),
				Vector2(bx + 4, -56), Vector2(bx - 4, -56)])
			bullet_icon.color = Color(0.92, 0.68, 0.27)
			bullet_icon.z_index = 2
			node.add_child(bullet_icon)
		_sign("Munição", pos + Vector2(-34, -122))
	var prompt := _sign(prompt_text, pos + Vector2(-72, -100))
	prompt.visible = false
	chests.append({"node": node, "lid": lid, "prompt": prompt,
		"kind": kind, "pos": pos, "opened": false, "lid_color": lid_color,
		"icon": icon_node})
	if kind == "essence":
		chest_node = node
		chest_lid = lid
		chest_prompt = prompt


# ---------- zumbis, HUD, morte/respawn, vitória ----------

const ZombieScene := preload("res://scenes/zombie.tscn")
const SPAWN_POINT := Vector2(180, 620)

var player: Node2D = null
var health_bar: ColorRect
var essence_label: Label
var weapon_label: Label
var weapon_hint: Label
var weapon_icon: Node2D
var toast_label: Label
var _toast_timer := 0.0
var death_label: Label
var victory_label: Label
var zombies_remaining := 0
var victory_shown := false
var _victory_token := 0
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


# Os 9 tipos do pacote do ChatGPT, do comum ao mutante, sem bloquear
# o baú da pistola (x=820): o primeiro zumbi continua depois dele.
const ZOMBIE_SPAWNS := [
	["comum", 950], ["comum_enfermeira", 1180], ["corredor", 1620],
	["rastejante", 1880], ["cuspidor", 2140], ["explosivo", 2400],
	["blindado", 2640], ["tanque", 2900], ["mutante_especial", 3140],
]
const ZOMBIE_NAMES := {
	"comum": "Zumbi comum", "comum_enfermeira": "Enfermeira",
	"corredor": "Corredor", "rastejante": "Rastejante",
	"cuspidor": "Cuspidor", "explosivo": "Explosivo",
	"blindado": "Blindado", "tanque": "Tanque",
	"mutante_especial": "Mutante",
}


func _spawn_zombies() -> void:
	for entry in ZOMBIE_SPAWNS:
		var zombie := ZombieScene.instantiate()
		zombie.zombie_type = entry[0]
		zombie.position = Vector2(entry[1], 640)
		add_child(zombie)
		zombies_remaining += 1
		zombie.died.connect(_on_zombie_died)
		_sign(ZOMBIE_NAMES[entry[0]], Vector2(entry[1] - 42, 420))


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	health_bar = _make_bar(hud, Vector2(24, 16), Color(0.85, 0.25, 0.3))
	essence_label = Label.new()
	essence_label.position = Vector2(300, 14)
	essence_label.add_theme_font_size_override("font_size", 22)
	essence_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	essence_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	essence_label.text = "Essência: 0"
	hud.add_child(essence_label)
	# Painel da arma (canto inferior direito): ícone + pente/reserva.
	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.5)
	panel.position = Vector2(948, 624)
	panel.size = Vector2(308, 80)
	hud.add_child(panel)
	weapon_icon = Node2D.new()
	weapon_icon.set_script(PistolScript)
	weapon_icon.show_fingers = false
	weapon_icon.position = Vector2(972, 664)
	weapon_icon.scale = Vector2.ONE * 1.45  # ícone ~36px no painel
	hud.add_child(weapon_icon)
	weapon_label = Label.new()
	weapon_label.position = Vector2(1040, 632)
	weapon_label.add_theme_font_size_override("font_size", 30)
	weapon_label.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	weapon_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	weapon_label.text = "Desarmada"
	hud.add_child(weapon_label)
	weapon_hint = Label.new()
	weapon_hint.position = Vector2(1040, 670)
	weapon_hint.add_theme_font_size_override("font_size", 15)
	weapon_hint.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	weapon_hint.text = "clique: soco/soco/chute"
	hud.add_child(weapon_hint)
	# Mensagem temporária (desbloqueio, munição, avisos).
	toast_label = Label.new()
	toast_label.position = Vector2(240, 150)
	toast_label.size = Vector2(800, 48)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 34)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	toast_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	toast_label.visible = false
	hud.add_child(toast_label)
	death_label = Label.new()
	death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.add_theme_font_size_override("font_size", 44)
	death_label.add_theme_color_override("font_color", Color(1, 0.9, 0.85))
	death_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	death_label.text = "A Luna caiu... mas a cura não pode parar."
	death_label.visible = false
	hud.add_child(death_label)
	victory_label = Label.new()
	victory_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	victory_label.add_theme_font_size_override("font_size", 44)
	victory_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	victory_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	victory_label.text = "Vitória! A cura avança."
	victory_label.visible = false
	hud.add_child(victory_label)


func _make_bar(hud: CanvasLayer, pos: Vector2, color: Color) -> ColorRect:
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.55)
	back.position = pos - Vector2(2, 2)
	back.size = Vector2(BAR_WIDTH + 4, 18)
	hud.add_child(back)
	var bar := ColorRect.new()
	bar.color = color
	bar.position = pos
	bar.size = Vector2(BAR_WIDTH, 14)
	hud.add_child(bar)
	return bar


func show_toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_label.modulate.a = 1.0
	_toast_timer = 2.4


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if toast_label:
			toast_label.modulate.a = clampf(_toast_timer / 0.6, 0.0, 1.0)
			toast_label.visible = _toast_timer > 0.0
	if is_instance_valid(player) and health_bar:
		health_bar.size.x = BAR_WIDTH * clampf(float(player.health) / float(player.MAX_HEALTH), 0.0, 1.0)
		essence_label.text = "Essência: %d" % player.essence
		if player.current_weapon == 1:
			weapon_icon.visible = true
			weapon_label.text = "Pistola  %d / %d" % [player.ammo_mag, player.ammo_reserve]
			if player.reload_timer > 0.0:
				weapon_hint.text = "recarregando..."
			elif player.ammo_mag <= 0:
				weapon_hint.text = "[R] recarregar" if player.ammo_reserve > 0 else "sem munição!"
			else:
				weapon_hint.text = "clique atira • F soco • R recarrega • 1 guarda"
		elif player.has_pistol:
			weapon_icon.visible = true
			weapon_icon.modulate.a = 0.35
			weapon_label.text = "Desarmada"
			weapon_hint.text = "[2] pistola (%d / %d)" % [player.ammo_mag, player.ammo_reserve]
		else:
			weapon_icon.visible = false
			weapon_label.text = "Desarmada"
			weapon_hint.text = "clique: soco/soco/chute"
		if player.current_weapon == 1:
			weapon_icon.modulate.a = 1.0
	if is_instance_valid(player):
		for chest in chests:
			chest.prompt.visible = not chest.opened \
				and player.global_position.distance_to(chest.pos) < 95.0


func _on_player_died() -> void:
	# Animação death (1s) primeiro, depois a mensagem e o respawn
	# (que toca revive antes de devolver o controle).
	await get_tree().create_timer(1.0).timeout
	death_label.visible = true
	await get_tree().create_timer(0.9).timeout
	player.respawn(SPAWN_POINT)
	death_label.visible = false


func _on_player_interacted(node: Node) -> void:
	for chest in chests:
		if chest.node == node:
			chest.opened = true
			chest.lid.color = chest.lid_color.darkened(0.35)
			chest.lid.position = Vector2(-16, -10)
			chest.lid.rotation = -0.55
			chest.prompt.visible = false
			if chest.icon:
				chest.icon.visible = false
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
	victory_label.visible = true
	await get_tree().create_timer(2.2).timeout
	if token == _victory_token:
		victory_label.visible = false
