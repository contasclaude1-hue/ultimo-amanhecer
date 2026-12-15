extends Node
## Atualizador automático via GitHub (15/12/2026).
## Fluxo: menu -> consulta version.json (main do repo) -> se houver
## versão maior com pck_url válido, avisa -> download assíncrono
## com progresso -> valida tamanho/SHA-256 -> backup do pacote
## anterior -> grava user://update/update.pck -> reinicia; o
## autoload BootUpdate aplica o .pck na abertura seguinte.
## Sem internet/erro/JSON inválido: sinaliza falha discreta e o
## jogo abre normal. Nunca apaga save/config (só user://update/).

signal no_update
signal update_available(info: Dictionary)
signal download_progress(fraction: float)
signal update_ready(version: String)
signal update_failed(message: String)

const GameVersion := preload("res://scripts/version.gd")
const UPDATE_DIR := "user://update"
const PACK_PATH := UPDATE_DIR + "/update.pck"
const BACKUP_PATH := UPDATE_DIR + "/update.pck.bak"
const PART_PATH := UPDATE_DIR + "/update.pck.part"
const ALLOWED_HOSTS := ["raw.githubusercontent.com", "github.com",
	"objects.githubusercontent.com"]
# Testes locais podem apontar para 127.0.0.1 (http só no loopback).
const LOCAL_HOSTS := ["127.0.0.1", "localhost"]

var _http: HTTPRequest
var _info: Dictionary = {}
var _downloading := false
var current_version := GameVersion.VERSION


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)


func check(url: String = GameVersion.VERSION_JSON_URL) -> void:
	if not _url_allowed(url):
		update_failed.emit("Endereço de atualização não permitido.")
		return
	if _http.request_completed.is_connected(_on_check_done):
		_http.request_completed.disconnect(_on_check_done)
	_http.request_completed.connect(_on_check_done)
	var err := _http.request(url)
	if err != OK:
		update_failed.emit("Sem conexão para verificar atualizações.")


func _on_check_done(result: int, code: int, _headers: PackedStringArray,
		body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		update_failed.emit("Sem conexão para verificar atualizações.")
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		update_failed.emit("Resposta de atualização inválida.")
		return
	var info: Dictionary = parsed
	var remote := str(info.get("version", ""))
	if remote.is_empty() \
			or GameVersion.compare(remote, current_version) <= 0:
		no_update.emit()
		return
	var pck_url := str(info.get("pck_url", ""))
	if pck_url.is_empty() or not _url_allowed(pck_url):
		# Versão nova anunciada sem pacote publicado: não incomoda.
		no_update.emit()
		return
	_info = info
	update_available.emit(info)


func download_and_apply(info: Dictionary = {}) -> void:
	if not info.is_empty():
		_info = info
	var url := str(_info.get("pck_url", ""))
	if url.is_empty() or not _url_allowed(url):
		update_failed.emit("Pacote de atualização indisponível.")
		return
	DirAccess.make_dir_recursive_absolute(UPDATE_DIR)
	if FileAccess.file_exists(PART_PATH):
		DirAccess.remove_absolute(PART_PATH)
	_http.download_file = PART_PATH
	_http.timeout = 120.0
	if _http.request_completed.is_connected(_on_check_done):
		_http.request_completed.disconnect(_on_check_done)
	if _http.request_completed.is_connected(_on_download_done):
		_http.request_completed.disconnect(_on_download_done)
	_http.request_completed.connect(_on_download_done)
	_downloading = true
	var err := _http.request(url)
	if err != OK:
		_downloading = false
		_http.download_file = ""
		update_failed.emit("Não foi possível baixar a atualização.")


func _process(_delta: float) -> void:
	if _downloading:
		var total := int(_info.get("pck_size", 0))
		if total > 0:
			download_progress.emit(clampf(
				float(_http.get_downloaded_bytes()) / float(total),
				0.0, 1.0))


func _on_download_done(result: int, code: int,
		_headers: PackedStringArray, _body: PackedByteArray) -> void:
	_downloading = false
	_http.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 \
			or not FileAccess.file_exists(PART_PATH):
		_discard_part()
		update_failed.emit("Download interrompido. Tente de novo depois.")
		return
	var expected_size := int(_info.get("pck_size", 0))
	var file := FileAccess.open(PART_PATH, FileAccess.READ)
	var size := file.get_length() if file else 0
	file = null
	if expected_size > 0 and size != expected_size:
		_discard_part()
		update_failed.emit("Pacote incompleto; nada foi aplicado.")
		return
	var expected_hash := str(_info.get("pck_sha256", "")).to_lower()
	if expected_hash.length() == 64:
		var actual := FileAccess.get_sha256(PART_PATH).to_lower()
		if actual != expected_hash:
			_discard_part()
			update_failed.emit("Pacote corrompido; nada foi aplicado.")
			return
	# Backup do pacote anterior e troca atômica do novo.
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.remove_absolute(BACKUP_PATH)
	if FileAccess.file_exists(PACK_PATH):
		DirAccess.rename_absolute(PACK_PATH, BACKUP_PATH)
	var err := DirAccess.rename_absolute(PART_PATH, PACK_PATH)
	if err != OK:
		_discard_part()
		update_failed.emit("Não foi possível gravar a atualização.")
		return
	var marker := FileAccess.open(UPDATE_DIR + "/installed_version.txt",
		FileAccess.WRITE)
	if marker:
		marker.store_string(str(_info.get("version", "")))
		marker = null
	download_progress.emit(1.0)
	update_ready.emit(str(_info.get("version", "")))


func restart_game() -> void:
	# Reabre o executável; o BootUpdate aplica o .pck novo.
	var exe := OS.get_executable_path()
	if OS.has_feature("editor"):
		get_tree().reload_current_scene()
		return
	OS.create_instance([])
	get_tree().quit()


func _discard_part() -> void:
	if FileAccess.file_exists(PART_PATH):
		DirAccess.remove_absolute(PART_PATH)


func _url_allowed(url: String) -> bool:
	var host := url.get_slice("://", 1).get_slice("/", 0) \
		.get_slice(":", 0).to_lower()
	if url.begins_with("https://") and host in ALLOWED_HOSTS:
		return true
	# Somente testes locais.
	return (url.begins_with("http://") or url.begins_with("https://")) \
		and host in LOCAL_HOSTS
