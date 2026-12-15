extends RefCounted
## Versão embutida do jogo e canal de atualização (15/12/2026).
## O atualizador consulta version.json na main do GitHub; o pacote
## de atualização é um .pck (override via load_resource_pack)
## hospedado como asset de Release do mesmo repositório.

const VERSION := "0.3.0-campanha"
const VERSION_JSON_URL := "https://raw.githubusercontent.com/" \
	+ "contasclaude1-hue/ultimo-amanhecer/main/version.json"


# Compara "0.3.0-campanha" x "0.3.0": -1 menor, 0 igual, 1 maior.
static func compare(a: String, b: String) -> int:
	var pa := _parts(a)
	var pb := _parts(b)
	for i in 3:
		if pa[i] != pb[i]:
			return 1 if pa[i] > pb[i] else -1
	return 0


static func _parts(v: String) -> Array[int]:
	var core := v.strip_edges().trim_prefix("v").split("-")[0]
	var nums := core.split(".")
	var out: Array[int] = [0, 0, 0]
	for i in mini(3, nums.size()):
		out[i] = int(nums[i])
	return out
