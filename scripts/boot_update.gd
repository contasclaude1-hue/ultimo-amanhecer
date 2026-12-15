extends Node
## Autoload: aplica o .pck de atualização já baixado (user://update)
## ANTES da cena principal carregar. Se o pacote estiver corrompido,
## restaura o backup anterior; sem pacote, não faz nada. Nunca toca
## em saves/configurações (só lê user://update/).

const UPDATE_DIR := "user://update"
const PACK_PATH := UPDATE_DIR + "/update.pck"
const BACKUP_PATH := UPDATE_DIR + "/update.pck.bak"

var applied := false


func _ready() -> void:
	if not FileAccess.file_exists(PACK_PATH):
		return
	if ProjectSettings.load_resource_pack(PACK_PATH, true):
		applied = true
		print("Atualização aplicada: ", PACK_PATH)
		return
	# Pacote inválido: rollback para o backup, se existir.
	push_warning("Pacote de atualização inválido; tentando backup.")
	DirAccess.remove_absolute(PACK_PATH)
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.rename_absolute(BACKUP_PATH, PACK_PATH)
		if ProjectSettings.load_resource_pack(PACK_PATH, true):
			applied = true
			print("Rollback: backup de atualização aplicado.")
