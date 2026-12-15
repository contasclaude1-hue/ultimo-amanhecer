extends Node2D
## Fase de teste — Etapa 2 (combate e magia) — ruínas ao amanhecer.
## Cenário montado por código: parallax, plataformas e decoração.

const GROUND_COLOR := Color(0.23, 0.18, 0.16)
const PLATFORM_COLOR := Color(0.32, 0.25, 0.21)
const PLATFORM_TOP := Color(0.45, 0.5, 0.3)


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
	_decorate()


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
		Vector2(1320, 640), Vector2(1332, 640), Vector2(1380, 430),
		Vector2(1445, 445), Vector2(1442, 458), Vector2(1388, 448)])
	pole.color = Color(0.2, 0.18, 0.2)
	add_child(pole)


# ---------- Etapa 2: zumbis, HUD de vida/mana/essência e respawn ----------

const ZombieScene := preload("res://scenes/zombie.tscn")
const SPAWN_POINT := Vector2(180, 620)

var player: Node2D = null
var health_bar: ColorRect
var mana_bar: ColorRect
var essence_label: Label
var death_label: Label
const BAR_WIDTH := 260.0


func _ready_etapa2() -> void:
	player = $Player
	_spawn_zombies()
	_build_hud()
	player.died.connect(_on_player_died)


func _spawn_zombies() -> void:
	for pos in [Vector2(950, 640), Vector2(1800, 640), Vector2(2500, 640), Vector2(3050, 640)]:
		var zombie := ZombieScene.instantiate()
		zombie.position = pos
		add_child(zombie)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	health_bar = _make_bar(hud, Vector2(24, 16), Color(0.85, 0.25, 0.3))
	mana_bar = _make_bar(hud, Vector2(24, 38), Color(0.25, 0.75, 0.95))
	essence_label = Label.new()
	essence_label.position = Vector2(300, 14)
	essence_label.add_theme_font_size_override("font_size", 22)
	essence_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	essence_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	essence_label.text = "Essência: 0"
	hud.add_child(essence_label)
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


func _process(_delta: float) -> void:
	if is_instance_valid(player) and health_bar:
		health_bar.size.x = BAR_WIDTH * clampf(float(player.health) / float(player.MAX_HEALTH), 0.0, 1.0)
		mana_bar.size.x = BAR_WIDTH * clampf(player.mana / player.MAX_MANA, 0.0, 1.0)
		essence_label.text = "Essência: %d" % player.essence


func _on_player_died() -> void:
	death_label.visible = true
	await get_tree().create_timer(1.4).timeout
	player.respawn(SPAWN_POINT)
	death_label.visible = false
