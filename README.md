# O Último Amanhecer — Tutorial + Fase 1 Cidade destruída + Fase 2 Hospital abandonado

> **15/12/2026 (rework fases + tutorial + atualizador, v0.2.0-rework):**
> Pedido do Maycon ("rework completo nas fases, tutorial no inicio
> ensinando a jogar detalhadamente, muito texto, organizar bem o
> cenario"). **Auditoria visual primeiro** (screenshots por trecho,
> `docs/auditoria-rework-fases.md`): faixa escura de subsolo com
> costuras, fileira de placas de baú, placas desenhadas ilegíveis,
> decoração flutuando, plataformas sem apoio e laje acima da
> colisão, chão com emendas, parallax da frente forte, placas de
> área grandes, zumbis colados em baús/loja. **Correções:**
> subsolo vira terra em grade, nome/placa do baú só perto
> (<=300px), placas desenhadas fora das fases, decoração/
> obstáculos/checkpoint/loja/baús ancorados pela área pintada
> real, laje alinhada à colisão + suportes, chão em grade exata
> com recorte, frente alpha 0,40, placas de área discretas,
> zumbis afastados (mesmos tipos/quantidades), splash com painel.
> **Tutorial guiado (fase 0):** 19 lições, uma por trecho, painel
> grande de texto pt-BR (objetivo, andar/correr, pulo, dash,
> agachar, escada, nadar, combo, bloqueio/parry, baú, arma,
> mirar/atirar, recarga, trocar, munição/drops, vida/cura/
> essência, checkpoint, loja, vitória); ação cumprida avança;
> primeiro zumbi só no combate. Menu: **Jogar = tutorial ->
> Fase 1**, Selecionar fase (Tutorial/Fase 1/Fase 2), **Pular
> tutorial** (menu e Esc na pausa). **Atualizador automático:**
> versão visível no menu, consulta `version.json` na main do
> GitHub ao abrir o menu, prompt "Atualização disponível —
> Baixar agora / Depois", barra de progresso, valida tamanho/
> SHA-256, backup+rollback, aplica `.pck` via
> `load_resource_pack` no boot e reinicia; offline abre normal
> com aviso discreto. Canal: version.json via push de textos;
> `.pck` como asset de Release (ainda não publicado — ver
> progresso). Testes: novo test_tutorial (42 checks) e
> test_updater (servidor local simulado) ALL PASS; regressões
> test_armas/zumbis/combo/rework/mundo/direcao/fase2/audio
> ALL PASS; importação e cena principal 300 frames OK.
> Build Windows: ultimo-amanhecer-rework-fases-windows.zip.

> **15/12/2026 (mapa 2 + HUD organizado):** **Fase 2 — Hospital
> abandonado** jogável, montada do layout/arte do Pacote Mundo
> (`fases/02_hospital`): parallax em 5 camadas, chão/plataformas
> alinhados às colisões do layout, 2 escadas do layout + 1 no fosso
> seco (sem ela o fosso de 180px seria prisão — o pulo sobe ~162px),
> ala inundada com água, placas de área (Recepção, Arquivo secreto,
> Ala inundada, Quarentena, Corredor final, Saída), 11 baús
> (7 armas, 2 munição, 2 essência nas rotas altas), checkpoint
> x=1650, loja x=3400 e 12 zumbis com os 9 tipos. Vence derrotando
> os 12 ou chegando à saída x=4480. **Acesso:** menu principal ->
> "Selecionar fase" (Fase 1 / Fase 2) e botão "Próxima fase:
> Hospital" na vitória da Fase 1. **HUD reorganizado em grade**
> (margem 24px): vida+essência+zumbis no painel superior esquerdo,
> título da fase no superior direito, arma+munição+dica no inferior
> direito, mensagens de desbloqueio/pickup num único aviso central,
> prompts [E] e placas centrados e consistentes, nome do zumbi
> legível só quando perto/em alerta, título da fase ao entrar e
> menus com botões em coluna centrada. Física, dano, comandos e
> números inalterados; Fase 1 intacta (regressões ALL PASS).
> **Áudio:** Pacote de Áudio do ChatGPT integrado (665 arquivos em
> `assets/audio/`, 279 eventos): buses Master/Musica/Efeitos/
> Ambiente/Interface, Luna/armas/zumbis/itens/interface, ambiente
> por fase e música dinâmica em 3 stems sincronizados
> (exploração/perseguição/combate) + menu/vitória/game over.
> Vocalizações são síntese provisória do pacote.

> **15/12/2026 (mundo):** Pacote Mundo e Complementos do ChatGPT
> integrado — Fase 1 **Cidade destruída** com cenário desenhado
> (parallax em 5 camadas, chão/plataformas modulares, escada, água
> animada, placas desenhadas, decoração e efeitos de ambiente),
> **menu principal, carregando, pausa (Esc), morte e vitória** com
> arte do pacote, HUD novo, **checkpoint** (acampamento x=1250, E
> ativa e salva o respawn), **loja visual "em breve"** (x=1850, sem
> preços definidos) e **Luna armada com animação própria** ao
> escalar, nadar, defender, aparar, atordoar, interagir, comemorar
> e andar agachada (7 armas × 8 estados × 3 poses). Fases 2-8 e os
> 3 chefões (Guardião da Cura, Colosso da Quarentena, Quimera
> Subterrânea) ainda são conceito/arte de referência.
>
> **15/12/2026 (zumbis):** pacote do ChatGPT v3.0 integrado — **9 tipos**
> (comum, enfermeira, corredor, rastejante, cuspidor, explosivo,
> blindado, tanque e mutante), 358 sprites com spawn/patrulha/alerta/
> perseguição/ataque/hit/stun/morte. Comum intacto (30 HP, dano 10);
> especiais pelos multiplicadores sugeridos no pacote. Cuspidor cospe
> à distância, explosivo explode ao morrer, blindado reduz dano frontal.
>
> **15/12/2026 (arsenal):** pacote Arsenal do ChatGPT integrado —
> **7 armas** em baús (pistola, submetralhadora, espingarda, rifle
> de assalto, rifle de precisão, besta, arma improvisada), Luna
> armada com sprites do pacote (arma desenhada no corpo; a pistola
> desenhada por código foi rejeitada e removida), baús/placas/
> ícones/efeitos do pacote. Magia removida (sem bola de fogo/mana).
> Detalhes em `docs/progresso-do-jogo.md`.
>
> **15/12/2026 (Luna):** refeita do zero pelo ChatGPT e integrada:
> **25 animações** (120 sprites 512×448, escala 0,47).

Plataforma 2D lateral desenhado à mão (Godot 4). Luna, a mensageira da cura,
atravessa as ruínas de uma cidade pós-apocalíptica, com mecânicas jogáveis
para todas as animações na fase de teste.

## Como jogar
- **Windows:** baixe o ZIP do mundo, extraia e dê dois cliques em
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
- **Mouse** — mirar (pose de mira do pacote em 5 direções:
  horizontal, diagonais, cima e baixo; até ~80° da horizontal)
- **Desarmada: clique esquerdo** — combo soco → soco → chute
- **1** — desarmada · **2-8** — armas desbloqueadas na ordem do
  pacote (2 pistola, 3 submetralhadora, 4 espingarda, 5 rifle de
  assalto, 6 rifle de precisão, 7 besta, 8 improvisada)
- **Roda do mouse** — cicla desarmada + armas desbloqueadas
  (troca com animação de sacar/guardar do pacote)
- **Armada: clique esquerdo** — atirar mirando no mouse
  (automáticas disparam segurando; as outras, por clique)
- **F** — soco/chute mesmo armada (poses armadas do pacote)
- **R** — recarregar a arma atual (tempo por arma; cancela com
  dano/dash)
- **Botão direito segurado** — defender (dano -70%, anda devagar)
- **Botão direito apertado na hora do golpe** (janela de 0,18s) — parry:
  dano zero e o zumbi fica atordoado por 1,5s
- **E** — interagir/abrir baú (uma vez cada): essência x=360 (+5);
  armas: **pistola x=820, submetralhadora x=1120, espingarda
  x=1550, rifle de assalto x=2050, rifle de precisão x=2320,
  besta x=2820, improvisada x=3050**; munição x=1700 e x=2700
  (munição da arma atual)
- **V** — comemoração de vitória (debug; também toca ao derrotar os
  9 zumbis da fase)
- **Esc** — pausa (Continuar / Menu principal / Sair)
- **E no checkpoint** (acampamento x=1250) — ativa e salva o
  respawn; **E na loja** (laboratório portátil x=1850) — abre a
  tela "em breve" (sem preços por enquanto)

### Armas (números nossos; o pacote não traz gameplay)
| Arma | Dano | Cadência | Pente | Recarga | Ao desbloquear |
|---|---|---|---|---|---|
| Pistola | 15 | semi 0,25s | 12 | 1,2s | +24 reserva |
| Submetralhadora | 7 | auto 0,09s | 30 | 1,6s | +60 |
| Espingarda | 6×6 projéteis | semi 0,9s | 6 | 2,2s | +18 |
| Rifle de assalto | 10 | auto 0,13s | 30 | 1,8s | +60 |
| Rifle de precisão | 45 | semi 1,1s | 5 | 2,4s | +15 |
| Besta | 30 (virote lento) | semi 0,8s | 1 | 1,4s | +12 |
| Arma improvisada | 20 (dispersão alta) | semi 0,45s | 4 | 2,0s | +12 |

Munição é por arma (pente + reserva separados; HUD inferior
direito com ícone do pacote, nome e pente/reserva). Zumbi morto
solta essência, tem 60% de chance de dropar caixa de munição da
arma equipada (visual por arma; coletar passando por cima, some
em ~20s) e raramente bandagem (+25 de vida, 12%) ou kit médico
(+50, 4%). Pente vazio = clique seco com pose dry_fire + aviso
para apertar R. Besta não tem clarão de fogo nem cápsula (só o
rastro de liberação e o virote visível). Submetralhadora não tem
poses fire_* no pacote: atira mantendo a pose de mira + clarão.

## Animações (25)
idle 60q/60fps (guarda de luta estilo SF6, sem squash/pulso) · run 30/60 ·
walk 28/30 · jump 16/30 · fall 16/30 · land 16/30 · dash 16/40 ·
crouch 12/12 · crouch_walk 24/24 · climb 24/24 · swim 24/24 ·
punch 30/60 · kick 30/60 · cast/charge/shoot/reload desarmados só
existem como animação do pacote antigo · block 30/60
(sustentação 16-29) · parry 18/60 · hurt 16/30 · stun 28/30 ·
death 30/30 · revive 30/30 · interact 24/30 · victory 30/30.
Carregadas por tabela no código (`scripts/player.gd`), skin única.

## Animações armadas (pacote Arsenal)
456 sprites 512×448 (66 poses/arma; submetralhadora 60, sem
fire_*), mesma escala 0,47 e pivô da Luna desarmada (sem salto ao
trocar). Por arma: pickup, draw, holster, idle, walk, run,
aim_* (5 direções), fire_* (3 exposições), recover, reload
(6 poses, esticada p/ o tempo da arma), dry_fire, jump, fall,
land, dash, crouch (+enter/hold/exit), hurt, death, revive,
punch, kick — tabela gerada dos animacoes.json do pacote por
`tools/gerar_weapon_data.py` em `scripts/weapon_data.gd`
(carregada sob demanda por arma). Complementos do Pacote Mundo: climb, swim, block, parry, stun,
interact, victory e crouch_walk armados (arma guardada no corpo,
168 poses) — sem fallback desarmado. Bala sai do ponto do cano do pacote
(pontos_visuais.json); clarão, fumaça, cápsula/cartucho, rastro e
impactos são os efeitos do pacote (`assets/efeitos/arsenal/`).

## Sistemas
- Dano forte (≥25 de uma vez) ou queda livre maior que 420px atordoa a
  Luna por 1,2s (estrelas por código); o dano normal do zumbi (10) não
  atordoa. Tomar dano toca hurt sem travar o controle.
- Morte: animação death (1s) → mensagem → respawn com revive (1s,
  invencível) antes de devolver o controle.
- 9 zumbis na fase (comum ao mutante), vitória ao derrotar todos.
- HUD: vida, essência, painel da arma (ícone do pacote + nome +
  pente/reserva), mensagens temporárias. Sem mana.
- Baús, placas de tutorial, drops e ícones com arte do pacote
  (`assets/itens/`, `assets/icones/`); bala com varredura
  anti-túnel, tracer/rastro, clarão, fumaça, cápsula/cartucho
  ejetado com quique e impacto faísca/poeira/zumbi
  (`scripts/bullet.gd`, `scripts/casing.gd`).

Fases 2-8 (hospital, metrô, indústria, ponte, floresta, base,
laboratório), chefões com sprites, preços da loja e puzzles
entram nas próximas etapas.
