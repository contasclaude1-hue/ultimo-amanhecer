# O Último Amanhecer — Protótipo de rig (P0)

> **P0 (15/12/2026):** ficha-mestra da Luna (skin do combate) + rig
> cutout articulado (`scripts/luna_visual.gd`, partes em
> `assets/modelo/partes/`) assumindo **idle/walk/run** para aprovação
> visual. As outras 22 animações continuam nos sprites do rework.
> Detalhes e medidas em `docs/progresso-do-jogo.md`.

Plataforma 2D lateral desenhado à mão (Godot 4). Luna, a mensageira da cura,
atravessa as ruínas de uma cidade pós-apocalíptica. Esta versão integra o
rework total de animações: **25 animações** (640 quadros) com mecânicas
jogáveis para todas elas na fase de teste.

## Como jogar
- **Windows:** baixe o ZIP do rework, extraia e dê dois cliques em
  `O-Ultimo-Amanhecer.exe` (se o SmartScreen avisar: "Mais informações" →
  "Executar assim mesmo").
- **Godot:** abra o Godot 4 (4.3+), Importar → `project.godot`, F5.

## Controles
- **A/D ou ←/→** — correr · **Ctrl+A/D** — andar devagar
- **Espaço / W / ↑** — pular (segurar = alto, soltar = curto; coyote time
  e jump buffer estilo Celeste)
- **Shift** — dash com rastro
- **S / ↓** — agachar (A/D agachada anda; hitbox menor)
- **W/S perto da escada** (x≈620, placa "Escada") — escalar; Espaço pula
  para sair
- **Na água** (piscina no buraco do chão, x1300-1450, placa "Água") —
  A/D nada, W/↑ sobe, S/↓ mergulha, Espaço perto da superfície sai pulando
- **Mouse** — mirar
- **Clique esquerdo** — combo soco → soco → chute (sem mana)
- **F toque rápido** — cast curto + bola de fogo azul (10 de mana)
- **F segurado** — carrega a magia (até 1s, +10 de mana no máximo);
  soltar lança bola maior e mais forte (dano 10→30, tamanho 1x→2x)
- **R** — recanalizar mana (+50 em 0,5s, cooldown 4s; parada no chão,
  cancela ao tomar dano)
- **Botão direito segurado** — defender (dano -70%, anda devagar)
- **Botão direito apertado na hora do golpe** (janela de 0,18s) — parry:
  dano zero e o zumbi fica atordoado por 1,5s
- **E** — interagir (baú em x=360, perto do início: +5 de essência, uma vez)
- **V** — comemoração de vitória (debug; também toca ao derrotar os
  4 zumbis da fase)

## Animações (25)
idle 60q/60fps (guarda de luta estilo SF6, sem squash/pulso) · run 30/60 ·
walk 28/30 · jump 16/30 · fall 16/30 · land 16/30 · dash 16/40 ·
crouch 12/12 · crouch_walk 24/24 · climb 24/24 · swim 24/24 ·
punch 30/60 · kick 30/60 · cast 24/60 · shoot 24/60 · charge 30/60
(sustentação em loop nos quadros 18-29) · reload 30/60 · block 30/60
(sustentação 16-29) · parry 18/60 · hurt 16/30 · stun 28/30 ·
death 30/30 · revive 30/30 · interact 24/30 · victory 30/30.
Carregadas por tabela no código (`scripts/player.gd`), skin única.

## Sistemas
- Dano forte (≥25 de uma vez) ou queda livre maior que 420px atordoa a
  Luna por 1,2s (estrelas por código); o dano normal do zumbi (10) não
  atordoa. Tomar dano toca hurt sem travar o controle.
- Morte: animação death (1s) → mensagem → respawn com revive (1s,
  invencível) antes de devolver o controle.
- Zumbi comum: patrulha, alerta, persegue, ataca com windup escapável,
  reage ao dano, atordoa com parry; hitbox cobre cabeça→pés. 4 na fase.
- HUD: vida, mana, essência e instruções completas em 2 linhas.

Loja, chefes, puzzles e novas magias entram nas próximas etapas.
