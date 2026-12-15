extends Node
## Atualizador automático (15/12/2026) com servidor local simulado
## (TCPServer em 127.0.0.1): detecta versão nova, baixa o .pck de
## teste, valida tamanho/SHA-256, aplica via load_resource_pack e
## confirma o recurso novo; sem atualização; JSON inválido; sem
## rede (porta fechada); hash errado não aplica nada.

var failures: Array[String] = []
var server := TCPServer.new()
var routes := {}  # path -> PackedByteArray
var peers: Array[StreamPeerTCP] = []
const PORT := 18765
const BASE := "http://127.0.0.1:18765"


func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures.append(label)
		print("FAIL: ", label)


func _process(_delta: float) -> void:
	if server.is_connection_available():
		peers.append(server.take_connection())
	for peer in peers.duplicate():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			peers.erase(peer)
			continue
		var available: int = peer.get_available_bytes()
		if available <= 0:
			continue
		var request: String = peer.get_utf8_string(available)
		var path: String = request.split(" ")[1] if request.split(" ").size() > 1 \
			else "/"
		var body: PackedByteArray = routes.get(path, PackedByteArray())
		var code := 200 if routes.has(path) else 404
		var head := "HTTP/1.1 %d OK\r\nContent-Length: %d\r\n" \
			% [code, body.size()] + "Connection: close\r\n\r\n"
		peer.put_data(head.to_utf8_buffer())
		if not body.is_empty():
			peer.put_data(body)
		peer.disconnect_from_host()
		peers.erase(peer)


func make_updater() -> Node:
	var updater := Node.new()
	updater.set_script(load("res://scripts/updater.gd"))
	add_child(updater)
	return updater


func _ready() -> void:
	# Limpa estado anterior do teste (só user://update).
	for name in ["update.pck", "update.pck.bak", "update.pck.part",
			"installed_version.txt"]:
		var path: String = "user://update/" + name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

	# .pck de teste com marcador + version.gd novo.
	DirAccess.make_dir_recursive_absolute("/tmp/updater-test")
	var marker_src := FileAccess.open("/tmp/updater-test/marker.txt",
		FileAccess.WRITE)
	marker_src.store_string("atualizacao-aplicada")
	marker_src = null
	var version_src := FileAccess.open("/tmp/updater-test/version.gd",
		FileAccess.WRITE)
	version_src.store_string(
		"extends RefCounted\nconst VERSION := \"9.9.9-test\"\n")
	version_src = null
	var packer := PCKPacker.new()
	var err := packer.pck_start("/tmp/updater-test/update-test.pck")
	check(err == OK, "PCKPacker cria o pacote de teste")
	packer.add_file("res://update_test_marker.txt",
		"/tmp/updater-test/marker.txt")
	packer.add_file("res://scripts/version.gd",
		"/tmp/updater-test/version.gd")
	packer.flush()
	var pck_bytes := FileAccess.get_file_as_bytes(
		"/tmp/updater-test/update-test.pck")
	var sha := FileAccess.get_sha256("/tmp/updater-test/update-test.pck")
	check(pck_bytes.size() > 0 and sha.length() == 64,
		"pacote de teste: %d bytes, sha256 ok" % pck_bytes.size())

	var info := {
		"version": "9.9.9-test",
		"pck_url": BASE + "/update-test.pck",
		"pck_size": pck_bytes.size(),
		"pck_sha256": sha,
		"notes": "Teste do atualizador.",
	}
	routes["/version.json"] = JSON.stringify(info).to_utf8_buffer()
	routes["/update-test.pck"] = pck_bytes
	routes["/same.json"] = JSON.stringify({
		"version": "0.2.0-rework", "pck_url": BASE + "/update-test.pck",
	}).to_utf8_buffer()
	routes["/bad.json"] = "isto nao e json".to_utf8_buffer()
	var bad_info := info.duplicate()
	bad_info["pck_sha256"] = "0".repeat(64)
	routes["/badhash.json"] = JSON.stringify(bad_info).to_utf8_buffer()
	check(server.listen(PORT, "127.0.0.1") == OK,
		"servidor local simulado ouvindo")

	# 1) Versão nova detectada + download + aplicar.
	var updater := make_updater()
	var got := {}
	updater.update_available.connect(
		func(i: Dictionary) -> void: got["info"] = i)
	updater.update_ready.connect(
		func(v: String) -> void: got["ready"] = v)
	updater.update_failed.connect(
		func(m: String) -> void: got["failed"] = m)
	updater.check(BASE + "/version.json")
	await get_tree().create_timer(3.0).timeout
	check(got.has("info")
		and str(got.info.get("version", "")) == "9.9.9-test",
		"detectou versão nova 9.9.9-test")
	updater.download_and_apply()
	await get_tree().create_timer(3.0).timeout
	check(str(got.get("ready", "")) == "9.9.9-test",
		"download validado e gravado (update_ready)")
	check(FileAccess.file_exists("user://update/update.pck"),
		"user://update/update.pck existe")
	check(FileAccess.get_file_as_string(
		"user://update/installed_version.txt") == "9.9.9-test",
		"installed_version.txt registra a versão")
	var applied: bool = ProjectSettings.load_resource_pack(
		"user://update/update.pck", true)
	check(applied and FileAccess.file_exists(
		"res://update_test_marker.txt")
		and FileAccess.get_file_as_string(
			"res://update_test_marker.txt") == "atualizacao-aplicada",
		"load_resource_pack aplica e o recurso novo aparece")
	updater.queue_free()

	# 2) Sem atualização (mesma versão).
	var updater2 := make_updater()
	var state2 := {"no": false}
	updater2.no_update.connect(func() -> void: state2["no"] = true)
	updater2.check(BASE + "/same.json")
	await get_tree().create_timer(2.0).timeout
	check(state2["no"], "mesma versão: sem atualização, sem prompt")
	updater2.queue_free()

	# 3) JSON inválido e 4) sem rede: falha discreta, nada quebra.
	var updater3 := make_updater()
	var state3 := {"failed": ""}
	updater3.update_failed.connect(
		func(m: String) -> void: state3["failed"] = m)
	updater3.check(BASE + "/bad.json")
	await get_tree().create_timer(2.0).timeout
	check(str(state3["failed"]) != "", "JSON inválido: falha discreta")
	state3["failed"] = ""
	updater3.check("http://127.0.0.1:18766/version.json")
	await get_tree().create_timer(3.0).timeout
	check(str(state3["failed"]) != "",
		"sem rede: falha discreta, jogo abre normal")
	updater3.queue_free()

	# 5) Hash errado: baixa mas NÃO aplica (pacote anterior intacto).
	var before := FileAccess.get_sha256("user://update/update.pck")
	var updater4 := make_updater()
	var state4 := {"failed": "", "ready": false}
	updater4.update_failed.connect(
		func(m: String) -> void: state4["failed"] = m)
	updater4.update_ready.connect(
		func(_v: String) -> void: state4["ready"] = true)
	updater4.update_available.connect(
		func(_i: Dictionary) -> void: updater4.download_and_apply())
	updater4.check(BASE + "/badhash.json")
	await get_tree().create_timer(3.0).timeout
	check(not state4["ready"] and str(state4["failed"]) != ""
		and FileAccess.get_sha256("user://update/update.pck") == before
		and not FileAccess.file_exists("user://update/update.pck.part"),
		"hash errado: nada aplicado, parcial descartado")
	updater4.queue_free()

	# Limpeza: não deixar pacote de teste para a próxima abertura.
	for name in ["update.pck", "update.pck.bak", "installed_version.txt"]:
		var path: String = "user://update/" + name
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	server.stop()
	if failures.is_empty():
		print("ALL PASS test_updater")
	else:
		print("FAILURES: ", failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
