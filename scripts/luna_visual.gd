extends Node2D
## LunaVisual — rig cutout híbrido (P0 aprovado 15/12/2026).
## Partes recortadas da ficha-mestra (skin do combate) em
## assets/modelo/partes/, articuladas por pivôs anatômicos.
## Idle (guarda SF6) / Walk / Run por poses com curvas a 60fps;
## as outras 22 animações continuam no AnimatedSprite2D antigo.
## Sem escala global do corpo, sem squash/pulso. Física intacta:
## este nó é só apresentação, filho do CharacterBody2D.
## Lateralidade: veias ciano no antebraço "perto"; no flip o rig
## espelha inteiro (scale.x), como os sprites antigos faziam.

const SCALE := 0.55
const ORIGIN := Vector2(180.0, 320.0)  # pés, centro da célula 360x320

# nome -> [pai, pivô na célula, z]
const PARTS := {
	"coxa_longe": ["pelve", Vector2(162, 172), -3],
	"canela_longe": ["coxa_longe", Vector2(138, 240), -3],
	"mochila": ["torso", Vector2(162, 112), -2],
	"rabo_base": ["cabeca", Vector2(198, 46), -2],
	"rabo_meio": ["rabo_base", Vector2(162, 42), -2],
	"rabo_ponta": ["rabo_meio", Vector2(128, 48), -2],
	"braco_longe_superior": ["torso", Vector2(192, 100), -1],
	"braco_longe_antebraco": ["braco_longe_superior", Vector2(194, 142), -1],
	"pelve": ["raiz", Vector2(182, 174), 0],
	"torso": ["pelve", Vector2(182, 174), 1],
	"cabeca": ["torso", Vector2(206, 86), 2],
	"coxa_perto": ["pelve", Vector2(196, 172), 3],
	"canela_perto": ["coxa_perto", Vector2(220, 238), 3],
	"braco_perto_superior": ["torso", Vector2(206, 100), 4],
	"braco_perto_antebraco": ["braco_perto_superior", Vector2(216, 144), 4],
}
const PIVOTS := {
	"raiz": Vector2(182, 174), "pelve": Vector2(182, 174),
	"torso": Vector2(182, 174), "cabeca": Vector2(206, 86),
	"rabo_base": Vector2(198, 46), "rabo_meio": Vector2(162, 42),
	"rabo_ponta": Vector2(128, 48), "mochila": Vector2(162, 112),
	"braco_longe_superior": Vector2(192, 100),
	"braco_longe_antebraco": Vector2(194, 142),
	"braco_perto_superior": Vector2(206, 100),
	"braco_perto_antebraco": Vector2(216, 144),
	"coxa_longe": Vector2(162, 172), "canela_longe": Vector2(138, 240),
	"coxa_perto": Vector2(196, 172), "canela_perto": Vector2(220, 238),
}

var state := "idle"
var phase := 0.0  # ciclos
var _nodes := {}
var _pose := {}  # junta -> rotação atual (rad)
var _pelvis_offset := Vector2.ZERO
var _root: Node2D


func _cell(p: Vector2) -> Vector2:
	return (p - ORIGIN) * SCALE


func _ready() -> void:
	_root = Node2D.new()
	_root.name = "Raiz"
	_root.position = _cell(PIVOTS["raiz"])
	add_child(_root)
	_nodes["raiz"] = _root
	# Ordem de criação garante pais antes dos filhos.
	var order := ["pelve", "torso", "cabeca", "rabo_base", "rabo_meio",
		"rabo_ponta", "mochila", "braco_longe_superior",
		"braco_longe_antebraco", "braco_perto_superior",
		"braco_perto_antebraco", "coxa_longe", "canela_longe",
		"coxa_perto", "canela_perto"]
	for part_name in order:
		var spec: Array = PARTS[part_name]
		var parent_name: String = spec[0]
		var pivot: Vector2 = spec[1]
		var joint := Node2D.new()
		joint.name = part_name
		joint.position = _cell(pivot) - _cell(PIVOTS[parent_name])
		joint.z_index = int(spec[2])
		_nodes[parent_name].add_child(joint)
		_nodes[part_name] = joint
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/modelo/partes/%s.png" % part_name)
		spr.scale = Vector2(SCALE, SCALE)
		spr.offset = Vector2(180.0 - pivot.x, 160.0 - pivot.y)
		joint.add_child(spr)
		_pose[part_name] = 0.0
	_pose["pelve"] = 0.0


func set_facing(facing: int) -> void:
	scale.x = float(facing)


## Avança a animação do rig. speed = |velocity.x| do corpo físico.
func update_rig(delta: float, new_state: String, speed: float) -> void:
	if new_state != state:
		state = new_state
		# Mantém a fase do passo ao trocar walk<->run (sem salto).
	var cycle := 1.05
	if state == "walk":
		cycle = 0.90
	elif state == "run":
		cycle = 0.55
	phase = fmod(phase + delta / cycle, 1.0)
	var target := _target_pose()
	# Transição suave entre estados/poses (sem salto de posição).
	var blend := 1.0 - exp(-delta * 16.0)
	for joint_name in target:
		if joint_name == "_pelvis":
			continue
		_pose[joint_name] = lerpf(float(_pose.get(joint_name, 0.0)),
			float(target[joint_name]), blend)
	_pelvis_offset = _pelvis_offset.lerp(target["_pelvis"], blend)
	_apply()


func _apply() -> void:
	_root.position = _cell(PIVOTS["raiz"]) + _pelvis_offset
	for joint_name in _pose:
		if _nodes.has(joint_name):
			_nodes[joint_name].rotation = float(_pose[joint_name])


func _target_pose() -> Dictionary:
	var t := phase * TAU
	var p := {}
	for joint_name in PARTS:
		p[joint_name] = 0.0
	p["_pelvis"] = Vector2.ZERO
	if state == "idle":
		# Guarda viva SF6: bounce de peso ~1 ciclo/s, solas ancoradas,
		# quadril desloca poucos px, cabeça compensa, punhos circulam,
		# cabelo/mochila com atraso. Sem escala do corpo.
		var bounce := sin(t)
		p["_pelvis"] = Vector2(1.6 * sin(t), 2.6 * bounce)
		p["pelve"] = 0.035 * sin(t)
		p["torso"] = -0.030 * sin(t) + 0.02
		p["cabeca"] = 0.025 * sin(t + 0.5)
		p["braco_perto_superior"] = 0.10 * sin(t + 0.4)
		p["braco_perto_antebraco"] = -0.14 * sin(t + 0.9)
		p["braco_longe_superior"] = -0.08 * sin(t + 0.4)
		p["braco_longe_antebraco"] = 0.10 * sin(t + 1.1)
		p["coxa_perto"] = 0.045 * sin(t)
		p["canela_perto"] = -0.06 * maxf(0.0, sin(t))
		p["coxa_longe"] = -0.045 * sin(t)
		p["canela_longe"] = -0.06 * maxf(0.0, -sin(t))
		p["mochila"] = 0.03 * sin(t - 0.7)
		p["rabo_base"] = 0.05 * sin(t - 0.8)
		p["rabo_meio"] = 0.07 * sin(t - 1.2)
		p["rabo_ponta"] = 0.09 * sin(t - 1.6)
	elif state == "walk" or state == "run":
		var run := state == "run"
		var amp := 0.62 if run else 0.40  # passada ~ velocidade do corpo
		var shin_amp := 0.95 if run else 0.50
		var bob := 4.6 if run else 2.2
		var s := sin(t)
		var c := cos(t)
		p["_pelvis"] = Vector2(0.0, -bob * absf(c) + (2.0 if run else 0.0))
		p["pelve"] = 0.05 * s
		p["torso"] = (0.14 if run else 0.05) + 0.04 * s
		p["cabeca"] = -(0.08 if run else 0.03) + 0.03 * sin(t + 0.6)
		# Pernas em oposição; canela dobra na fase de balanço (swing).
		p["coxa_perto"] = amp * s
		p["coxa_longe"] = -amp * s
		p["canela_perto"] = shin_amp * maxf(0.0, -sin(t - 0.7))
		p["canela_longe"] = shin_amp * maxf(0.0, sin(t - 0.7))
		# Braços em oposição às pernas (guarda na corrida, natural no walk).
		var arm_amp := 0.55 if run else 0.32
		p["braco_perto_superior"] = -arm_amp * s
		p["braco_longe_superior"] = arm_amp * s
		p["braco_perto_antebraco"] = -0.25 - 0.30 * maxf(0.0, -s)
		p["braco_longe_antebraco"] = -0.25 - 0.30 * maxf(0.0, s)
		p["mochila"] = 0.05 * sin(t * 2.0 - 0.8)
		p["rabo_base"] = (0.16 if run else 0.05) + 0.06 * sin(t * 2.0 - 0.9)
		p["rabo_meio"] = 0.09 * sin(t * 2.0 - 1.4)
		p["rabo_ponta"] = 0.12 * sin(t * 2.0 - 1.9)
	return p


## Posição mundial aproximada das solas (para teste de patinação).
func foot_positions() -> Array:
	var out := []
	for shin in ["canela_perto", "canela_longe"]:
		var node: Node2D = _nodes[shin]
		# Sola ~ (235,315) perto / (120,315) longe na célula.
		var sole_cell := Vector2(235, 315) if shin == "canela_perto" \
			else Vector2(120, 315)
		out.append(node.to_global(_cell(sole_cell) - _cell(PIVOTS[shin])))
	return out
