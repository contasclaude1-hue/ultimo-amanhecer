# O Último Amanhecer — zumbis novos + sistema de armas

> **15/12/2026 (zumbis):** pacote do ChatGPT v3.0 integrado — **9 tipos**
> (comum, enfermeira, corredor, rastejante, cuspidor, explosivo,
> blindado, tanque e mutante), 358 sprites com spawn/patrulha/alerta/
> perseguição/ataque/hit/stun/morte. Comum intacto (30 HP, dano 10);
> especiais pelos multiplicadores sugeridos no pacote. Cuspidor cospe
> à distância, explosivo explode ao morrer, blindado reduz dano frontal.
>
> **15/12/2026 (armas):** magia removida (sem bola de fogo/mana).
> Luna começa só no soco/chute; armas são drops em baús — a primeira
> é a **pistola** (baú em x=820), com balas de verdade, recarga e
> munição em baús e de zumbis mortos. Detalhes em
> `docs/progresso-do-jogo.md`.
>
> **15/12/2026 (Luna):** refeita do zero pelo ChatGPT e integrada:
> **25 animações** (120 sprites 512×448, escala 0,47).

Plataforma 2D lateral desenhado à mão (Godot 4). Luna, a mensageira da cura,
atravessa as ruínas de uma cidade pós-apocalíptica, com mecânicas jogáveis
para todas as animações na fase de teste.

## Como jogar
- **Windows:** baixe o ZIP dos zumbis, extraia e dê dois cliques em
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
- **Mouse** — mirar (pistola na mão, mira limitada a ±55° da horizontal)
- **Desarmada: clique esquerdo** — combo soco → soco → chute
- **1** — desarmada · **2** — pistola (depois de desbloquear no baú)
- **Com pistola: clique esquerdo** — atirar mirando no mouse
  (semiautomático, dano 15/tiro; zumbi de 30 HP = 2 tiros)
- **F** — soco/chute mesmo armada (não conjura mais nada)
- **R** — recarregar a pistola (1,2s; cancela com dano/dash)
- **Botão direito segurado** — defender (dano -70%, anda devagar)
- **Botão direito apertado na hora do golpe** (janela de 0,18s) — parry:
  dano zero e o zumbi fica atordoado por 1,5s
- **E** — interagir/abrir baú (uma vez cada): essência x=360 (+5),
  **pistola x=820** (desbloqueia: pente 12 + 24 de reserva),
  munição x=1700 e x=2700 (+24 cada)
- **V** — comemoração de vitória (debug; também toca ao derrotar os
  9 zumbis da fase)

Munição: pente de 12 + reserva (HUD inferior direito, ex. "12 / 36").
Zumbi morto solta essência e, com a pistola desbloqueada, tem 60% de
chance de dropar caixa de munição (+12, coletar passando por cima,
some em ~20s). Pente vazio = clique seco + aviso para apertar R.

## Animações (25)
idle 60q/60fps (guarda de luta estilo SF6, sem squash/pulso) · run 30/60 ·
walk 28/30 · jump 16/30 · fall 16/30 · land 16/30 · dash 16/40 ·
crouch 12/12 · crouch_walk 24/24 · climb 24/24 · swim 24/24 ·
punch 30/60 · kick 30/60 · cast/charge só existem como animação do pacote (magia removida do
gameplay) · shoot 24/60 = gesto de tiro · reload 30/60 = recarga da
pistola (esticada p/ 1,2s) · block 30/60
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
- HUD: vida, essência, painel da arma/munição (inferior direito),
  mensagens temporárias e instruções completas em 2 linhas. Sem mana.
- Pistola desenhada por código (`scripts/pistol.gd`) em tamanho de
  mão (~25px), empunhadura ancorada na mão por quadro da animação,
  cano abaixado no porte e pose de braço estendido ao mirar/atirar;
  bala com varredura anti-túnel, tracer,
  muzzle flash, fumaça, cápsula ejetada com quique e impacto
  faísca/poeira (`scripts/bullet.gd`, `scripts/casing.gd`).

Loja, chefes, puzzles e novas armas entram nas próximas etapas.
