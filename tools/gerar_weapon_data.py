#!/usr/bin/env python3
"""Gera scripts/weapon_data.gd a partir dos animacoes.json e
pontos_visuais.json do pacote Arsenal (ChatGPT, 15/12/2026).

Uso: python3 tools/gerar_weapon_data.py [pasta-do-pacote]
Padrao: ../ultimo-amanhecer-pacote-arsenal/extraido/Luna-Arsenal-Completo

Os numeros de gameplay (dano/cadencia/pente/recarga) NAO vem do
pacote: sao nossos, definidos em STATS abaixo e documentados no
README/docs. A submetralhadora nao tem fire_* no pacote (lacuna
conhecida): o jogo usa aim_* + clarão, sem inventar pose.
A besta nao tem ponto de cano no manifesto: MUZZLE_MANUAL foi
estimado do bbox/arte das poses aim_* (conferido em montage).
"""
import json
import os
import sys

ORDER = ["pistola", "submetralhadora", "espingarda", "rifle_assalto",
         "rifle_precisao", "besta", "improvisada"]

# nome, genero p/ "desbloqueada/o", dano, cooldown_s, automatica,
# pente, recarga_s, velocidade_bala, projeteis, dispersao_graus,
# reserva_ao_desbloquear, municao_bau, municao_drop_zumbi,
# capsula ("capsula"/"cartucho"/"" = nenhuma), clarão (prefixo efeito)
STATS = {
    "pistola": ("Pistola", "a", 15, 0.25, False, 12, 1.2, 1600, 1, 0.6,
                24, 24, 12, "capsula", "clarao_pistola"),
    "submetralhadora": ("Submetralhadora", "a", 7, 0.09, True, 30, 1.6,
                        1500, 1, 2.5, 60, 60, 30, "capsula",
                        "clarao_submetralhadora"),
    "espingarda": ("Espingarda", "a", 6, 0.9, False, 6, 2.2, 1450, 6,
                   7.0, 18, 18, 6, "cartucho", "clarao_espingarda"),
    "rifle_assalto": ("Rifle de assalto", "o", 10, 0.13, True, 30, 1.8,
                      1700, 1, 1.8, 60, 60, 30, "capsula",
                      "clarao_rifle_assalto"),
    "rifle_precisao": ("Rifle de precisão", "o", 45, 1.1, False, 5, 2.4,
                       2400, 1, 0.0, 15, 15, 5, "capsula",
                       "clarao_rifle_precisao"),
    "besta": ("Besta", "a", 30, 0.8, False, 1, 1.4, 900, 1, 0.0,
              12, 12, 6, "", "rastro_liberacao_besta"),
    "improvisada": ("Arma improvisada", "a", 20, 0.45, False, 4, 2.0,
                    1400, 1, 6.0, 12, 12, 4, "capsula",
                    "clarao_improvisada"),
}

# Besta: sem ponto no manifesto; estimado da arte (frente da besta).
MUZZLE_MANUAL = {
    "besta": {
        "aim_horizontal": [400, 168], "aim_diagonal_cima": [382, 118],
        "aim_diagonal_baixo": [370, 218], "aim_cima": [340, 62],
        "aim_baixo": [338, 292],
    },
}


def gd_bool(v):
    return "true" if v else "false"


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    pkg = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
        here, "..", "..", "ultimo-amanhecer-pacote-arsenal",
        "extraido", "Luna-Arsenal-Completo")
    out = []
    out.append("extends RefCounted")
    out.append("## GERADO por tools/gerar_weapon_data.py dos animacoes.json")
    out.append("## e pontos_visuais.json do pacote Arsenal (15/12/2026).")
    out.append("## Nao editar a mao: rode o gerador. Numeros de gameplay")
    out.append("## sao nossos (o pacote nao traz dano/cadencia/pente).")
    out.append("## ANIMATIONS: arma -> estado -> [loop, [[arquivo, ticks60], ...]]")
    out.append("## MUZZLE/EJECTION: arma -> estado aim_* -> Vector2 na textura 512x448")
    out.append("")
    out.append("const ORDER := %s" % json.dumps(ORDER))
    out.append("")
    out.append("const STATS := {")
    for w in ORDER:
        s = STATS[w]
        out.append(
            '\t"%s": {"name": "%s", "gender": "%s", "damage": %d, '
            '"cooldown": %s, "auto": %s, "mag": %d, "reload": %s, '
            '"bullet_speed": %d, "pellets": %d, "spread_deg": %s, '
            '"unlock_reserve": %d, "chest_ammo": %d, "drop_ammo": %d, '
            '"casing": "%s", "flash": "%s"},'
            % (w, s[0], s[1], s[2], s[3], gd_bool(s[4]), s[5], s[6],
               s[7], s[8], s[9], s[10], s[11], s[12], s[13], s[14]))
    out.append("}")
    out.append("")
    anims, muzzle, ejection = {}, {}, {}
    for w in ORDER:
        with open(os.path.join(pkg, "armas", w, "animacoes.json")) as f:
            data = json.load(f)
        anims[w] = {}
        for state, spec in data["animations"].items():
            frames = [[os.path.basename(fr["file"]), fr["ticks"]]
                      for fr in spec["frames"]]
            anims[w][state] = [bool(spec["loop"]), frames]
        with open(os.path.join(pkg, "armas", w, "documentacao",
                               "pontos_visuais.json")) as f:
            pts = json.load(f)["frames"]
        muzzle[w], ejection[w] = {}, {}
        for path, p in pts.items():
            state = p.get("state", "")
            if not state.startswith("aim_"):
                continue
            if p.get("muzzle_texture_px"):
                muzzle[w][state] = p["muzzle_texture_px"]
            if p.get("ejection_visual_hint_px"):
                ejection[w][state] = p["ejection_visual_hint_px"]
        for state, pt in MUZZLE_MANUAL.get(w, {}).items():
            muzzle[w].setdefault(state, pt)
    out.append("const ANIMATIONS := {")
    for w in ORDER:
        out.append('\t"%s": {' % w)
        for state, (loop, frames) in anims[w].items():
            fr = ", ".join('["%s", %d]' % (f, t) for f, t in frames)
            out.append('\t\t"%s": [%s, [%s]],' % (state, gd_bool(loop), fr))
        out.append("\t},")
    out.append("}")
    out.append("")
    for name, table in (("MUZZLE", muzzle), ("EJECTION", ejection)):
        out.append("const %s := {" % name)
        for w in ORDER:
            items = ", ".join(
                '"%s": Vector2(%d, %d)' % (s, p[0], p[1])
                for s, p in sorted(table[w].items()))
            out.append('\t"%s": {%s},' % (w, items))
        out.append("}")
        out.append("")
    dest = os.path.join(here, "..", "scripts", "weapon_data.gd")
    with open(dest, "w") as f:
        f.write("\n".join(out))
    print("weapon_data.gd gerado:", dest)
    for w in ORDER:
        print(w, len(anims[w]), "estados, muzzle", len(muzzle[w]))


if __name__ == "__main__":
    main()
