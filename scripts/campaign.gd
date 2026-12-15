extends RefCounted
## Campanha contínua (mega atualização 15/12/2026): save em
## user://campanha.json com inventário persistente, dinheiro,
## melhorias, baús abertos, documentos e progresso de fases.
## Economia: dinheiro do jogo (sem dinheiro real) é a moeda da
## loja; essência é recurso narrativo/secundário da cura.

const SAVE_PATH := "user://campanha.json"
static var save_path := SAVE_PATH  # testes trocam p/ arquivo temporário

# Preços balanceados: recompensa de fase 60-300, baú de dinheiro
# 25-60, drop de zumbi 3-12. Não dá p/ comprar tudo no início.
const WEAPON_PRICES := {1: 0, 2: 180, 3: 260, 4: 380, 5: 520,
	6: 340, 7: 300}
# Fase a partir da qual a arma aparece na loja.
const WEAPON_SHOP_PHASE := {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7}
const AMMO_PRICE := 30
const BANDAGE_PRICE := 25
const KIT_PRICE := 60
const UPGRADES := {
	"vida": {"name": "Vida máxima +25", "max": 3,
		"prices": [150, 250, 400]},
	"pente": {"name": "Pente maior +4", "max": 3,
		"prices": [120, 220, 360]},
	"dano": {"name": "Dano +2", "max": 3,
		"prices": [180, 300, 480]},
}
const ZOMBIE_MONEY := {"comum": 5, "comum_enfermeira": 6,
	"corredor": 7, "rastejante": 5, "cuspidor": 8, "explosivo": 9,
	"blindado": 12, "tanque": 18, "mutante_especial": 22}


static func default_state() -> Dictionary:
	return {
		"version": 1,
		"unlocked_phase": 1,       # maior fase liberada (1-8)
		"current_phase": 0,        # onde continuar (0 = tutorial)
		"completed": [],           # fases concluídas
		"money": 0,
		"essence": 0,
		"unlocked": [false, false, false, false, false, false,
			false, false],
		"mags": [0, 0, 0, 0, 0, 0, 0, 0],
		"reserves": [0, 0, 0, 0, 0, 0, 0, 0],
		"current_weapon": 0,
		"bandages": 1,
		"kits": 0,
		"upgrades": {"vida": 0, "pente": 0, "dano": 0},
		"opened_chests": [],       # "fase:x" — sem duplicar loot
		"documents": [],           # fases com documento coletado
		"checkpoint_phase": -1,
		"checkpoint_x": 0.0,
		"health": 100,
	}


static func load_state() -> Dictionary:
	var state := default_state()
	if not FileAccess.file_exists(save_path):
		return state
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return state
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for key in parsed:
			state[key] = parsed[key]
	return state


static func save_state(state: Dictionary) -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state, "\t"))
	return true


static func has_save() -> bool:
	return FileAccess.file_exists(save_path)


static func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
