# O Último Amanhecer

## Decisões do Maycon
- 15/12/2026: estilo 2D desenhado à mão, plataforma 2D lateral, Godot 4, somente PC por enquanto.
- Mundo pós-apocalíptico com inimigos zumbis. SEM a Amora no projeto.
- Protagonista: Ideia 1 — a mensageira da cura (jovem corredora de comunidade de sobreviventes, carrega a cura no sangue, atravessa a cidade até o laboratório; magias = poderes do vírus mutado; loja/upgrades = laboratório portátil evoluindo).
- Controles: teclado (movimentação) + mouse (mirar e atirar magias).
- Referência: Celeste (movimentação precisa).
- Dificuldade: não mexer por agora.
- Sistemas pedidos: inimigos, magias, obstáculos, puzzles, chefes, upgrades, loja de armas/poderes.
- Divisão: Amora = projeto Godot, código, arte, testes, build. ChatGPT = história, diálogos, ideias de fases/puzzles/chefes, revisão. Maycon aprova cada etapa e responde perguntas durante o desenvolvimento.

## Pendente
- Nome do jogo: O Último Amanhecer (escolhido 15/12/2026).
- Protagonista: Luna (nome escolhido 15/12/2026); concept aprovado pendente de ajustes pedidos por ele.
- Plano de etapas aprovado para começar a Etapa 1.

## Feito
- Prompt para o ChatGPT: ~/workspace/your_files/prompt-chatgpt-jogo-2d-desenhado.md
- Teste de spritesheet desenhado à mão (Amora, só prova de estilo): ~/workspace/proactivity/amora-walk-preview.gif

## Etapa 1 — CONCLUÍDA em 15/12/2026
- Projeto Godot 4.3 em ~/workspace/ultimo-amanhecer/ (scenes/, scripts/, assets/sprites/, assets/backgrounds/, ui/), janela 1280x720 com stretch, inputs A/D/setas, Espaço/W/↑ pulo, Shift dash.
- Luna (CharacterBody2D): aceleração/desaceleração suaves, pulo de altura variável, coyote time 0.1s, jump buffer 0.1s, gravidade maior na queda, dash básico, câmera com suavização e limites.
- Arte desenhada à mão gerada (3 spritesheets em fundo verde, fundo removido e quadros alinhados por script): idle 4 quadros, corrida 8, pulo/queda 4 — PNGs transparentes em assets/sprites/, animações idle/run/jump/fall no AnimatedSprite2D.
- Fase de teste: ruínas ao amanhecer com parallax em 2 camadas, chão com buraco, 7 plataformas, escombros e poste quebrado, HUD com título e controles.
- Testes reais (Godot 4.3 headless): importação OK, cena rodou 300 frames sem erros; teste funcional simulando teclas: pousou no chão, correu 320px em 1s, pulo longo 168px, pulo curto 54px, pousou de novo. Screenshot em etapa1-screenshot.png.
- ZIP: ~/workspace/your_files/ultimo-amanhecer-etapa1.zip (1,2 MB, sem cache .godot nem sprites brutos).
- Como testar: abrir o Godot 4, Importar > project.godot, F5. Controles: A/D correr, Espaço pular (segurar = alto), Shift dash.
- Limitações: cenário é feito de formas simples (arte final de fundo fica para depois); alinhamento dos quadros de animação pode pedir ajuste fino; sem combate/inimigos (Etapa 2).

## Build jogável da Etapa 1 — exportada em 15/12/2026
- Maycon pediu compilado para jogar com dois cliques, sem abrir o Godot.
- export_presets.cfg criado no projeto com presets Linux x86_64 e Windows Desktop x86_64, ambos com PCK embutido (arquivo único).
- Exportado com Godot 4.3 headless (--export-release): `O-Ultimo-Amanhecer.x86_64` (Linux, 70.731.520 bytes ≈ 67 MB) e `O-Ultimo-Amanhecer.exe` (Windows, 88.871.744 bytes ≈ 85 MB), em ~/workspace/ultimo-amanhecer-build/.
- Teste real: binário Linux exportado rodou `--headless --quit-after 300`, iniciou e encerrou sem erros (exit 0). O .exe do Windows foi exportado e conferido como PE32+ x86-64, mas não é testável neste ambiente Linux.
- Pacote: ~/workspace/your_files/ultimo-amanhecer-etapa1-jogavel.zip (61 MB) com os dois executáveis (permissão de execução do Linux preservada no zip, 755) e LEIA-ME.txt em pt-BR com instruções de dois cliques e controles.
- Repositório GitHub (público, criado pelo Maycon em 15/12/2026): https://github.com/contasclaude1-hue/ultimo-amanhecer — colaboração Amora + ChatGPT via GitHub; Amora na main, ChatGPT em branches chatgpt/... ou docs/. Código/docs da Etapa 1 enviados em 15/12 (commit 864f125); sprites PNG enviados via upload web.

## Etapa 2 — CONCLUÍDA em 15/12/2026 (magia de energia + zumbi comum, aprovada pelo Maycon)
- Magia principal: esfera de energia verde-azulada, mira com o mouse, clique esquerdo atira (~4 tiros/s, projétil rápido com brilho/partículas), 10 de mana por tiro (100 total), regeneração 14/s. Luna vira para o lado da mira.
- HUD: barras de vida (100) e mana + contador de essência. Dano na Luna: flash vermelho, knockback, invencibilidade 0.8s piscando. Morte: mensagem e respawn no início com vida/mana cheias, essência mantida.
- Zumbi comum desenhado à mão (2 spritesheets geradas: andar 8 quadros, ataque 4; fundo removido e quadros alinhados — zumbi_walk_*/zumbi_attack_* em assets/sprites/). IA: patrulha curta, detecta a ~350px, persegue, ataca de perto com cooldown de 1s (10 de dano); vida 30 (3 tiros), flash + knockback ao tomar dano; ao morrer cai, some e solta essência que voa até a Luna. 4 zumbis na fase.
- Novos arquivos: scripts/projectile.gd, scripts/zombie.gd, scripts/essence.gd, scenes/zombie.tscn; ação de input "shoot" (mouse) no project.godot.
- Testes reais (Godot 4.3 headless): importação OK, cena rodou 300 frames sem erros; teste funcional por script: 4 zumbis presentes, tiro gastou mana (100→90) e criou projétil, zumbi morreu com 3 danos e a essência foi coletada (0→1), dano na Luna 100→90 com invencibilidade (2º golpe ignorado), corrida da Etapa 1 intacta, morte → respawn com HP cheio no início. Screenshot real (Xvfb): etapa2-screenshot.png.
- Build: SOMENTE Windows (Maycon não usa mais Linux): ~/workspace/your_files/ultimo-amanhecer-etapa2-windows.zip com O-Ultimo-Amanhecer.exe (PCK embutido) + LEIA-ME.txt. O .exe não é executável neste ambiente; validado por formato/exportação sem erro.
- Limitação: o zumbi de andar (com capuz) e o de ataque (careca) têm visual um pouco diferente entre animações; cenário continua de formas simples.

## Etapa 2 melhorada — feedback do Maycon jogando (15/12/2026)
- Feedback dele: "zumbi parece travado, sem animação, só anda e faz nada mais"; "a animação do cabelo dela precisa melhorar"; "hitbox do inimigo precisa melhorar, pois vc joga magia na cabeça nao acerta"; "o visual da magia pode ser algo mais animado, tipo uma bola de fogo azul com chamas".
- Causas encontradas: (1) os 8 quadros de andar do zumbi eram quase idênticos (diferença de silhueta ~3-9 mil px entre vizinhos, contra ~15-21 mil da corrida da Luna) e o recuo do dano era sobrescrito no frame seguinte; (2) cabelo da Luna quase estático nas folhas antigas; (3) sprite exibido tem ~176px de altura, mas a cápsula de colisão do zumbi tinha só 96px — a cabeça ficava ~74px acima da hitbox; (4) projétil era só círculos desenhados com rastro fraco.
- Correções: folhas novas geradas (3 imagens: zumbi andar+ataque na mesma folha = mesmo visual, corrida da Luna e pulo/queda da Luna com rabo de cavalo longo ondulando); zumbi com andar a 9fps + balanço do corpo, pausa de alerta ao detectar, velocidade/ritmo próprios por zumbi, ataque com windup escapável, reação a dano com flash + recuo + pausa; Luna com corrida a 14fps, inclinação do corpo e squash & stretch (pouso/pulo/dash); hurtbox separada de 88x178 cobrindo cabeça→pés e projétil com raio 16 + varredura por raycast (sem tunneling a 920px/s); magia virou bola de fogo azul: chamas tremulantes desenhadas, rastro de partículas azuis, luz pulsante e explosão de impacto.
- Testes reais (headless, tests/test_melhorias.tscn): animação de andar do zumbi avança (6 quadros distintos em 0,6s); tiros na cabeça, tronco e pernas acertam (30→20 em cada); tiro gasta mana (100→90); zumbi morre e essência é coletada (0→1); Luna correu 228px em 0,75s com animação de corrida avançando (8 quadros). Cena principal rodou 300 frames sem erros. Screenshot: etapa2-melhorada-screenshot.png.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-melhorada-windows.zip.

## Etapa 2 — idle fluido + controles novos (feedback do Maycon, 15/12/2026)
- Feedback: "poderia melhorar mais a animação da personagem quando ela fica parada, deixar algo mais fluido, parece um png que fica trocando de posição". Causa: idle antigo tinha só 4 quadros a 6fps, de outra versão da Luna (cabelo curto, jaqueta diferente da corrida nova), com poses diferentes entre quadros.
- Correção: folha idle nova gerada (2 imagens; a 1ª saiu com rabo de cavalo na frente do rosto e foi descartada; da 2ª foi usado o melhor quadro — mesma Luna da corrida, cabelo longo atrás das costas — como base de 8 quadros com deformação suave progressiva: respiração no peito/ombros, balanço do rabo de cavalo e do braço, piscada no quadro 6; quadros vizinhos diferem só ~500-1000px de silhueta e o ciclo volta ao início sem salto). Pés alinhados na mesma base das outras animações (célula 360x320, pés em y=320 em todos os quadros). Idle a 8fps + micro-movimento por código sincronizado com o ciclo (escala Y ±0,9%, oscilação ~1px, inclinação mínima) e transições de escala/posição suavizadas (sem salto idle<->corrida).
- Controles novos pedidos pelo Maycon: **clique esquerdo = ataque básico com cano de metal** (golpe corpo a corpo na direção mirada, cano desenhado por código girando na mão com arco de movimento e clarão de impacto, 10 de dano, cooldown 0,35s, knockback forte, sem custo de mana; área na frente da Luna cobrindo a altura do corpo do zumbi, cabeça inclusa) e **tecla F = magia** (bola de fogo azul mirando com o mouse, como antes, gastando mana). HUD, README e LEIA-ME atualizados.
- Testes reais (headless, tests/test_idle_cano.tscn): idle com 8 quadros ciclando todos, Luna parada com desvio 0,00px, micro-movimento de 3,25px, volta ao idle após correr, salto de sprite idle->corrida de 0,08px; clique de cano causou 10 de dano sem gastar mana, zumbi morreu com golpes de cano e soltou essência coletada (0->1), F atirou magia gastando mana (100->90). Testes anteriores (test_melhorias) e cena principal 300 frames sem erros. Screenshots reais (Xvfb): etapa2-idle-screenshot.png, etapa2-cano-screenshot.png e GIF do ciclo idle etapa2-idle-preview.gif.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-idle-fluido-windows.zip.
- Limitações: o golpe de cano é desenhado por código (sem spritesheet de ataque da Luna; o orçamento de imagens foi usado no idle) — o corpo dela não muda de pose ao golpear, só inclina de leve; a piscada é pintada sobre o quadro e a pálpebra é um pouco mais clara que a pele ao redor em zoom máximo.

## Etapa 2 — socos e chutes (feedback visual do Maycon, 15/12/2026)
- Feedback: "ao usar o ataque, o braço da fisica que bate é outro diferente, enquanto o do corpo continua lá, isso fica feio visualmente... tira o cano e deixar somente socos e chutes, MAS COM VISUAL E ANIMAÇÕES CORRETAS, nada de boneco travado e aparecendo 3 pernas ou 3 braços".
- Correção: cano desenhado por código removido por completo (scripts/melee_swing.gd deletado, sem braço extra sobre o corpo). Folhas novas desenhadas à mão geradas (2 imagens: soco 8 quadros e chute 8 quadros, mesma Luna, fundo verde removido, célula 360x320 pés na base) e inspecionadas quadro a quadro: exatamente 2 braços e 2 pernas em todos os 16 quadros, sem membros duplicados/fantasma. Animações punch/kick a 18fps (golpe ~0,44s).
- Combate: clique esquerdo encadeia combo soco (8) -> soco (8) -> chute (14, knockback maior + leve screen shake), com buffer de clique e janela de combo; passo curto a cada golpe, quase não anda durante o golpe, dash/pulo cancelam; partículas de impacto; sem custo de mana. F continua a bola de fogo azul mirando com o mouse.
- Testes reais (headless, tests/test_combo.tscn): punch/kick com 8 quadros; combo completo sem gastar mana (100->100), zumbi morreu (30->0) e essência coletada (0->1); F gastou mana. Regressão test_melhorias passou e cena principal rodou 300 frames sem erros. Screenshots reais (Xvfb): etapa2-soco-screenshot.png e etapa2-chute-screenshot.png.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-socos-chutes-windows.zip.
- Limitação: em alguns quadros o rabo de cavalo encosta na borda da célula da folha gerada (corte mínimo na ponta do cabelo); cenário continua de formas simples e sem som.

## Etapa 2 — animações fluidas e bugs visuais (feedback do Maycon, 15/12/2026)
- Feedback: "quando fica parada aparece algo na sobrancelha, e quando ataca, aparece tipo uma seta na parte de trás. podemos aumentar os números de quadros para deixar bem mais fluidos".
- Causas encontradas: (1) a piscada pintada sobre o quadro 5 do idle antigo era uma linha escura sobre olho/sobrancelha; (2) fragmentos soltos da folha gerada (ponta de cabelo da célula vizinha) nos quadros punch_5/punch_6 (crescente de 119/89px atrás dela, a "seta") e slivers no topo de kick_5/kick_6, além de halo de alpha baixo ao redor dos sprites.
- Correções: piscada repintada a partir do quadro vizinho (olho aberto limpo, verificado ampliado); todos os componentes soltos removidos e halo de alpha limpo — cada sprite final é um único componente, fundo 100% transparente ao redor, verificado sobre fundo claro e escuro.
- Quadros aumentados: idle 8->12 quadros a 10fps (interpolação por deformação dos quadros corrigidos; a folha idle nova gerada veio de frente/com nuvem de respiração e foi descartada), soco 8->12 e chute 8->12 a 24fps (folhas novas desenhadas à mão geradas, 3 imagens no total nesta rodada; anatomia inspecionada quadro a quadro: exatamente 2 braços e 2 pernas nos 36 quadros, sem membros extras/fantasma; morphing por fluxo óptico foi testado e descartado por criar pernas fantasma). Duração do golpe ~0,50s.
- Folha de contato ampliada (claro+escuro) e GIFs: ~/workspace/goals/jogo-2d-a-mensageira-da-cura/files/contato-animacoes-luna.png, luna-idle-12.gif, luna-combo-12.gif.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-animacoes-fluidas-windows.zip.
- Limitação: a jaqueta do idle continua creme (folha antiga) enquanto soco/chute/corrida são verdes; cenário de formas simples e sem som.

## Etapa 2 — skin unificada + fluidez máxima (feedback do Maycon, 15/12/2026)
- Feedback: "a personagem parada é uma skin, e batendo, movimento é outra skin — vamos deixar mais fluido, deixa 60 frames"; reforço: "ela parada, continua com bug visual no rosto, corrija".
- Skin unificada: idle regenerado a partir da referência do combate (mesma Luna: jaqueta VERDE remendada, mochila com 2 frascos azuis, rabo de cavalo longo, veias azuis, mesmas proporções da corrida/soco/chute). Rosto verificado ampliado quadro a quadro (sobrancelha/olho/nariz/boca limpos, sem piscada pintada); interpolação rígida (translação/escala/rotação mínimas) sem deformar o rosto e sem crossfade, para não criar membros fantasma.
- Decisão técnica "60 frames": idle com 60 quadros reais a 30fps (ciclo de 2s); soco/chute/corrida com 30 quadros a 60fps (golpe mantém 0,50s — 60 quadros num golpe de 0,5s exigiria 120fps, acima da tela de 60Hz, ou golpe de 1s lento demais); pulo/queda expandidos para 24 quadros a 60fps. Quadros intermediários gerados por transformações rígidas suaves entre quadros-chave (sem morphing/crossfade, que criavam fantasmas), PNGs quantizados para não inflar o projeto.
- Verificação: folha de contato com todas as animações + zoom do rosto do idle (contato-skin-unificada.png) e GIFs luna-idle-60.gif / luna-combo-60fps.gif na pasta do goal.
- Testes headless: test_skin60 (idle 60 ciclando todos, sem salto), test_combo e test_melhorias ALL PASS; cena principal 300 frames sem erros.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-skin-unificada-windows.zip.

## Etapa 2 — idle calmo, sem pulso (feedback do Maycon, 15/12/2026)
- Feedback: "não gostei, parece que o personagem tá com animação de pulse de coração".
- Causa: combinação de três coisas no idle anterior — (1) micro-movimento por código com escala X/Y senoidal + oscilação vertical + inclinação rítmica sincronizados ao ciclo; (2) ciclo curto de 2s (60 quadros a 30fps); (3) os próprios quadros variavam muito de posição/escala (caixa do sprite variava dezenas de px entre quadros, pés entre y=311 e y=320, rabo de cavalo balançando forte). Resultado: corpo inteiro expandindo/contraindo em ritmo de batimento.
- Correção: micro-movimento do idle removido por completo do código (sem escala senoidal, sem oscilação, sem inclinação parada; corrida/combate/dash/pulo inalterados). Idle refeito a partir de um único quadro limpo da skin unificada (jaqueta verde remendada, mochila com frascos azuis, cabelo longo): 60 quadros a 15fps = ciclo calmo de 4s, movimento mínimo e localizado — respiração só no peito/ombros (deslocamento máximo ~1px), ponta do rabo de cavalo balançando devagar (~1,7px), piscada natural nos quadros 52-57. Cabeça/rosto pixel-idênticos ao quadro limpo em todos os quadros (exceto a piscada, com sobrancelha intacta, verificado ampliado), pés e pernas totalmente fixos, caixa do sprite estável (variação de 1px; altura constante de 300px, pés sempre em y=320).
- Verificação: GIF luna-idle-calmo.gif e folha de contato com zoom do rosto contato-idle-calmo.png na pasta do goal.
- Testes headless: novo tests/test_idle_calmo.tscn (idle 60 quadros a 15fps ciclando todos, desvio 0,00px, variação de escala 0,0000, oscilação vertical 0,00px, rotação 0,0000 rad) ALL PASS; test_combo, test_melhorias e test_skin60 (atualizado para 15fps) ALL PASS; cena principal 300 frames sem erros.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-idle-calmo-windows.zip.

## Etapa 2 — idle guarda de luta estilo SF6 (referência do Maycon, 15/12/2026)
- Referência enviada por ele: compilação de animações idle de Street Fighter 6 (YouTube tsVHQafFGFs). Estilo alvo registrado: idle de guarda de luta — só referência de movimento, personagem e arte originais da Luna, nada copiado.
- Novo idle aplicado: postura de guarda (perfil, joelhos levemente flexionados, punho alto à frente circulando e cotovelo baixo em contramovimento — guarda assimétrica, olhar fixo à frente); bounce/balanço de peso contínuo de 1 ciclo por segundo (60 quadros a 60fps, loop emendado), amplitude vertical pequena (quadril/tronco ~6px na folha 360x320, ~2% da altura), transferência de peso frente/trás, joelhos flexionando quando o quadril desce, respiração em peito/ombros, cabeça com leve contramovimento (amplitude menor e fase deslocada, sem deformar o rosto). SEM squash/escala do corpo em nenhum momento (foi o que virou o "pulso de coração") e sem micro-movimento por código.
- Follow-through com atraso: rabo de cavalo, mochila/frascos e barra da jaqueta balançam alguns quadros depois do tronco. Pés plantados (solas pixel-idênticas em todos os quadros, y=320) com microajuste vivo no calcanhar traseiro acima da sola. Rosto limpo em todos os quadros (verificado ampliado na folha de contato), skin unificada verde mantida.
- Verificação: GIF de aprovação luna-idle-sf6.gif (60fps, loop de 1s) e folha de contato com zoom do rosto contato-idle-sf6.png na pasta do goal.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-etapa2-idle-guarda-sf6-windows.zip.

## Rework total de animações da Luna — INTEGRAÇÃO CONCLUÍDA em 15/12/2026
- As 3 frentes de arte entregaram os sprites (360x320, .import prontos); a
  integração implementou todas as mecânicas/estados no código, sem gerar
  imagem nova. Preservados: movimentação Celeste (coyote/buffer/pulo
  variável), combo soco/soco/chute sem mana, bola de fogo azul, hitbox do
  zumbi com cabeça, idle guarda SF6 60q/60fps sem squash/pulso, skin única.
  Os antigos luna_jump_16..23 já não estavam no disco (jump refeito tem
  16 quadros); os .import deles foram deletados do GitHub.
- Tabela de animações (nome — quadros/FPS — tecla/gatilho):
  idle 60/60 loop (parada) · run 30/60 (A/D) · walk 28/30 (Ctrl+A/D) ·
  jump 16/30 (subida do pulo) · fall 16/30 loop (descida, offset +9px e
  inclinação leve compensam a pose horizontal) · land 16/30 (pouso com
  velocidade, 0,35s sem travar) · dash 16/40 (Shift, com fantasmas de
  rastro) · crouch 12/12 loop (S/↓, cápsula 84→48px) · crouch_walk 24/24
  (S+A/D) · climb 24/24 (W/S na escada x≈620 do chão à plataforma y=520;
  gravidade desligada, colisão do mundo desligada na escada, Espaço sai
  pulando, topo pousa na plataforma) · swim 24/24 (piscina no buraco do
  chão x1300-1450, superfície y=652, fundo y=860; A/D nada, W sobe, S
  mergulha, tint azulado submersa, Espaço na superfície sai pulando, sem
  dano de afogamento) · punch/kick 30/60 (clique esquerdo, combo) ·
  cast 24/60 (toque de F: cast curto de 0,20s com anim acelerada) ·
  shoot 24/60 (lança a bola mirando o mouse) · charge 30/60 (segurar F:
  loop só da sustentação 18-29, até 1s, mana extra +10 no máximo, soltar
  lança dano 10→30 e escala 1x→2x) · reload 30/60 (R: +50 de mana em
  0,5s, cooldown 4s, só parada no chão, cancela ao tomar dano — adaptação
  de "recarregar" para recanalizar mana) · block 30/60 (botão direito
  segurado: loop 16-29, anda a 90px/s, dano -70%, empurrão fraco) ·
  parry 18/60 (apertar botão direito até 0,18s antes do impacto: dano
  zero e zumbi atordoado 1,5s com estrelas; janela exposta p/ teste via
  parry_window_timer e take_damage(amount, from, source)) · hurt 16/30
  (dano, sem travar) · stun 28/30 loop (dano único ≥25 ou queda livre
  >420px, 1,2s com estrelas por código; dano de zumbi 10 não atordoa) ·
  death 30/30 (morte: 1s no chão antes da mensagem) · revive 30/30
  (respawn, invencível, controle só depois) · interact 24/30 (E no baú
  x=360: +5 essência uma vez, tampa muda de cor, prompt "[E] abrir o
  baú") · victory 30/30 loop (derrotar os 4 zumbis ou tecla V de debug,
  2s e volta ao idle).
- Adaptações registradas: cadência de tiro rápido caiu de ~4/s para o
  ciclo cast+shoot (~0,40s) por causa das animações novas; segurar F não
  atira mais em rajada (vira charge); W/↑ perto da escada escala e na
  água sobe em vez de pular (Espaço continua pulando/saindo); defesa e
  recanalização só no chão; ataque/magia/defesa desativados escalando e
  nadando; charge/block repetem só o trecho de sustentação via
  animation_finished.
- Inputs novos no project.godot: walk (Ctrl), crouch (S/↓), move_up
  (W/↑), move_down (S/↓), block (botão direito), reload (R), interact
  (E), victory_debug (V). Nomes antigos mantidos.
- HUD: título "Rework de animações" + instruções completas em 2 linhas;
  placas no mundo marcam escada e água; prompt [E] no baú.
- Testes headless: novo tests/test_rework.tscn cobrindo as 25 animações
  (contagens/FPS/loop e avanço de quadros), walk vs run, jump→fall→land,
  dash+rastro, crouch+hitbox, climb até a plataforma, swim/mergulho/tint/
  saída, cast+shoot gastando mana e projétil saindo, charge com dano e
  escala maiores, reload+cooldown, block -70%, parry anulando e
  atordoando o zumbi, hurt, stun por dano forte (e não por dano 10),
  interact +5 essência, victory por V e por limpar os 4 zumbis,
  death→revive no respawn automático, regressões de combo sem mana e
  tiro na cabeça — ALL PASS. Regressões test_combo, test_melhorias,
  test_skin60 e test_idle_calmo ALL PASS; cena principal 300 frames sem
  erros. Screenshots reais (Xvfb): rework-screenshot-escada-bau.png e
  rework-screenshot-agua.png; folha de contato completa das 25
  animações: contato-rework-todas.png (pasta do goal).
- Build: SOMENTE Windows:
  ~/workspace/your_files/ultimo-amanhecer-rework-animacoes-windows.zip
  (exe com PCK embutido de 133.054.736 bytes ≈ 127 MB + LEIA-ME.txt com
  todos os controles e onde ficam escada/água/baú; ZIP de 77.293.329
  bytes ≈ 74 MB, integridade conferida com unzip -t).
- Limitações das frentes de arte (resumo honesto): walk foi feito às
  pressas (ciclo menos polido que run); climb/swim usam interpolação
  entre poucos quadros-chave (movimento mais suave que desenhado);
  interact/victory têm deriva chibi (proporções mais fofas, 1 frasco
  visível); revive em vista 3/4 destoa um pouco do perfil das outras;
  fall é pose horizontal com base acima do chão da célula (compensado
  por offset no código). Cenário continua de formas simples e sem som.

## Revisão visual do ChatGPT (15/12/2026)
- Diagnóstico: conjunto parece coleção de ilustrações alternadas/deslocadas, não personagem única animada; aumentar quadros não resolve. Causa: folhas geradas independentemente por IA + interpolação rígida de bitmap inteiro.
- Recomendação: modelo canônico (ficha-mestra) da Luna da folha de combate (jovem atlética, jaqueta verde, 2 frascos redondos, sem chibi/creme), pipeline híbrido cutout articulado (rig Skeleton2D/Bone2D/Polygon2D + partes Sprite2D) + desenhos substitutos para poses difíceis + frame a frame nos extremos. VFX/magia/escudo em camadas separadas do corpo.
- Reprovados: walk, crouch_walk, interact, victory (chibi). Hurt/stun/death/revive com jaqueta creme. Block: escudo some na sustentação. Shoot: projétil pintado no sprite pode duplicar.
- Plano: P0 ficha-mestra + protótipo idle/walk/run com transições em vídeo 60fps para aprovação do Maycon; P1 locomoção/combate; P2 magia/defesa/navegação; P3 reações/interact/victory/zumbis. Não gerar mais folhas antes do protótipo aprovado.
- Perguntas ao Maycon: (1) travar identidade da folha de combate? (2) idle sempre guarda ou relaxado fora de combate? (3) vitória discreta ou enérgica? (4) aprova protótipo rig híbrido idle/walk/run antes de expandir?

## P0 — Ficha-mestra + protótipo de rig idle/walk/run (aprovado pelo Maycon, 15/12/2026)
- Maycon aprovou: Luna da folha de combate + protótipo rig híbrido antes de expandir. Física/velocidades/dano/hitboxes/comandos intactos.
- Ficha-mestra provisória: arte canônica selecionada da guarda do combate (mesmo desenho de cast/punch/idle), salva em assets/modelo/ficha-mestra-luna.png; folha de conferência com zooms (rosto, cabelo, mão, mochila/frascos, botas, remendos) em ficha-mestra-luna.png na pasta do goal. Medidas na célula 360x320: altura da figura ~300px ≈ 4,6 cabeças (cabeça ~65px, estilizado), ombro→cotovelo ~46px, cotovelo→punho ~58px, quadril→joelho ~72px, joelho→sola ~82px, rabo de cavalo ~135px. Paleta travada: jaqueta verde remendada, calça marrom-avermelhada, botas marrons, mochila marrom com exatamente 2 frascos redondos azuis, veias ciano no antebraço perto.
- Rig cutout (scripts/luna_visual.gd, nó LunaVisual filho do CharacterBody2D): 15 partes recortadas da ficha-mestra em assets/modelo/partes/ (pelve, torso, cabeça, rabo em 3 segmentos com raiz fixa, mochila ancorada ao torso, braços perto/longe com superior+antebraço, coxas/canelas perto/longe; membros distantes escurecidos e atrás). Pivôs anatômicos, sem escalar o corpo inteiro. Lateralidade: veias no antebraço perto; flip espelha o rig inteiro (como os sprites antigos).
- Animações do protótipo por poses/curvas a 60fps: idle guarda 1,05s (bounce de peso, quadril poucos px, cabeça compensa, punhos circulam, cabelo/mochila com atraso, solas ancoradas, sem squash/pulso; sem piscada nesta entrega), walk 0,90s (passada sincronizada a 140px/s, oposição de braços, coluna ereta), run 0,55s (passada a 340px/s, bob, inclinação, braços em oposição). Transições com blend suave, fase do passo mantida walk<->run, flip nos dois sentidos.
- Coexistência: rig assume só idle/walk/run; as outras 22 animações continuam no AnimatedSprite2D antigo (troca automática, testada com soco/magia). Não expandir antes da aprovação visual do Maycon (P1 locomoção/combate, P2 magia/defesa/navegação, P3 reações/zumbis).
- Prova visual: vídeo MP4 60fps real do jogo (824 quadros, 13,7s: idle 3 ciclos, walk, idle, run, idle, zoom idle+walk) em prototipo-rig-idle-walk-run.mp4 + GIF luna-idle-rig.gif na pasta do goal.
- Testes headless: tests/test_rig.tscn ALL PASS (rig visível idle/walk/run, ciclo, transições, flip, solas mensuráveis via foot_positions(), soco sem mana no sprite antigo, magia gasta mana); test_combo ALL PASS; cena principal 300 frames sem erros. Patinação: passada dimensionada pela velocidade/ciclo (walk 140px/s em 0,90s, run 340px/s em 0,55s); medição fina de contato fica para validação visual no vídeo.
- Build: SOMENTE Windows: ~/workspace/your_files/ultimo-amanhecer-prototipo-rig-windows.zip (~75 MB, exe PE32+ x86-64 com PCK embutido + LEIA-ME do que testar). Exe não executável neste ambiente.
- Limitações honestas: partes são recortes rígidos de uma única arte (sem desenhos substitutos novos nesta entrega; mão/punho é o da guarda, far arm é recorte escurecido), joelho/cotovelo podem mostrar emenda em ângulos extremos, sem piscada, walk/run ainda sem poses de contato desenhadas à parte. Cenário simples e sem som, como antes.

## 15/12/2026 — Luna nova do ChatGPT integrada (pacote completo)

- Pacote recebido via Google Drive: `Luna-Pacote-Completo-25-Animacoes.zip` (48.898.888 bytes; 169 arquivos: 151 PNG, 5 MP4, 3 MD, 3 JSON; nenhum executável/script).
- Conteúdo: ficha-mestra (perfil/guarda/3/4/detalhes), 120 sprites RGBA 512×448 (25 animações, 114 poses + 6 transições), 12 efeitos RGBA 256×256 separados, 11 folhas originais, prévias MP4 60fps e `animacoes.json` com durações por pose (render a 60fps) e pivô de referência (256,400).
- Auditoria (checklist de aprovação): mesma Luna adulta em todas as animações, sem chibi, rosto limpo no zoom, jaqueta oliva remendada + calça marrom-avermelhada consistentes, mochila com exatamente 2 frascos redondos azuis, veias ciano no antebraço, anatomia 2 braços/2 pernas, transparência real nos 120 sprites, nenhum fragmento desconectado >20px, nada tocando as bordas da célula, nenhuma duplicata exata, efeitos separados do corpo. Folha de contato: goal files/contato-pacote-chatgpt.png.
- Integração: sprites antigos (640) e o rig cutout rejeitado pelo Maycon foram removidos; as 25 animações do pacote substituem todas as anteriores com os timings do `animacoes.json` (duração por pose a 60fps; charge/block/crouch repetem poses 2–3 na sustentação). Escala 0,47 e pivô ajustados (figura ~167px, pés na origem). Física, comandos, dano, dificuldade e hitboxes inalterados. Efeitos do pacote guardados em `assets/efeitos/` (ainda não ligados; magia atual mantida). Transições (6 poses) guardadas nos sprites, ainda não ligadas ao código.
- Limitações honestas: poses-chave poucas por animação (4 na maioria; idle 6, walk/run 8, punch/kick 6), então o movimento é mais "pose a pose" que fluido contínuo; algumas animações começam em pose neutra de perfil (cast/reload/block/hurt/victory) em vez da guarda, gerando pequeno salto na entrada; escalada com alternância fraca (o próprio ChatGPT admite); arte só voltada à direita (esquerda é espelho, lateralidade das veias inverte).
- Testes: importação OK; cena principal 300 frames sem erros; `test_rework` ALL PASS (25 animações contagens/loop/avanço + todas as mecânicas + combo + tiro na cabeça); `test_combo` ALL PASS. Vídeo de prova 60fps: goal files/prova-pacote-chatgpt.mp4 (604 quadros, idle/walk/run/combo/magia).
- Build somente Windows: `ultimo-amanhecer-luna-chatgpt-windows.zip` (exe PE32+ x86-64 com PCK embutido; não executável neste ambiente Linux).

## 15/12/2026 — Sistema de armas: pistola de baú, sem magia

- Decisão do Maycon: remover magias (bola de fogo, cast/charge/mana fora
  do gameplay e do HUD; `scripts/projectile.gd` apagado; animações
  cast/charge do pacote ficam só como sprites, sem uso). Começa só com
  soco/chute; armas são drops em baús (abrir desbloqueia); munições
  dropam em baús e de zumbis mortos; primeira arma: pistola.
- Controles: clique esquerdo desarmada = combo soco/soco/chute; tecla 1
  desarmada, 2 pistola; com pistola, clique atira mirando no mouse;
  F = soco/chute mesmo armada; R recarrega; E abre baú. Inputs novos
  `weapon_1`/`weapon_2`/`melee_f` no project.godot (ação `shoot`/F de
  magia removida).
- Baús (prompt [E], ícone distinto, abre uma vez, mensagem na tela):
  essência x=360 (+5, como antes), pistola x=820 (após escada/primeiro
  trecho, antes do 1º zumbi em 950; "Pistola desbloqueada!", pente 12
  cheio + 24 de reserva, já equipa), munição x=1700 e x=2700 (+24,
  "+24 munição").
- Tiro: bala de verdade a 1600px/s com varredura raycast anti-túnel
  (acerto cabeça/corpo na hurtbox do zumbi), dano 15 (zumbi 30 HP =
  2 tiros), semiautomático com cooldown 0,25s (segurar não metralha),
  tracer luminoso, muzzle flash, fumaça leve, cápsula ejetada com
  gravidade/quique no chão, recuo visual+corpo, impacto faísca/poeira
  em parede/chão, flash/recuo no zumbi e essência ao morrer. Gesto de
  tiro usa a animação `shoot` do pacote; Luna vira para a mira ao
  equipar/atirar e parada armada.
- Munição/recarga: pente 12 + reserva, HUD "Pistola 12 / 36" com ícone
  (inferior direito; desarmada mostra "Desarmada"); R recarrega em 1,2s
  com animação `reload` esticada, anda devagar, cancela com dano/dash;
  pente vazio = clique seco + prompt "[R] recarregar"; sem reserva =
  mensagem. Drops: baú de munição +24; zumbi morto mantém essência e,
  só com a pistola desbloqueada, 60% de chance de caixa de munição +12
  flutuante/brilhante, coletável ao passar, some em ~20s.
- Visual: pistola desenhada por código com polígonos
  (`scripts/pistol.gd`: ferrolho, serrilhado, janela de ejeção, miras
  com ponto ciano, empunhadura de madeira, dedos da Luna sobre o punho
  — sem terceira mão), overlay ancorado na mão e rotacionado para o
  mouse (espelha ao mirar p/ esquerda), abaixada na recarga, oculta no
  soco/defesa/escada/água. Mesmo desenho vira ícone do HUD e do baú.
- Testes headless: novo `tests/test_armas.tscn` (início desarmada sem
  mana/HUD, baú desbloqueia 12/24, teclas 1/2, tiro gasta munição e
  acerta corpo/cabeça 15+15, cápsula, semiautomático, R repõe pente,
  dano cancela recarga, clique seco, baú +24, drop +12 coletável,
  F soca armada, combo regressão) ALL PASS; `test_rework` e
  `test_combo` ajustados (sem magia) ALL PASS; `test_melhorias` ALL
  PASS; cena principal 300 frames sem erros. `test_idle_cano` mantém
  3 falhas pré-existentes do idle antigo (12 quadros) sem relação com
  armas — a parte de controles dele passa.
- Vídeo de prova 60fps real do jogo (1093 quadros, 18,2s: combo
  desarmada, correr e abrir baú da pistola, atirar 2x e matar zumbi,
  coletar drop +12, tiros no chão, recarregar, abrir baú de munição
  +24, guardar/equipar 1/2 e tiro final) em
  goal files/prova-armas.mp4; quadros inspecionados (arma na mão,
  HUD de munição, baús, cápsula no chão, zumbi em flash de dano).
- Build somente Windows: `ultimo-amanhecer-armas-windows.zip` (exe
  PE32+ x86-64 com PCK embutido + LEIA-ME com comandos completos).
- Limitações honestas: pistola é desenho por código (não sprite do
  ChatGPT) e a mão da guarda nem sempre encosta perfeito no punho em
  ângulos extremos de mira; sem som (clique seco é visual/mensagem);
  uma única arma por enquanto; cenário continua de formas simples.

## 15/12/2026 — Correção visual da pistola (feedback do Maycon)

- Maycon rejeitou o visual anterior ("arma quase do tamanho do
  personagem, arma voando"): a pistola tinha ~48px na tela e âncora
  fixa ~20px abaixo do punho.
- Pistola redesenhada em proporção de mão: ~25px de comprimento
  (Luna ~167px, ~15% da altura), escala 1, mais fina; ícones de
  HUD/baú ~33-36px. Tracer e cápsula reduzidos na mesma proporção.
- Empunhadura ancorada na mão da frente por animação/quadro
  (`HAND_ANCHORS` em `scripts/player.gd`, coordenadas da arte
  512x448 conferidas em zoom, seguindo escala/rotação/espelho do
  sprite): idle/walk/run/shoot/reload/jump/fall/land/dash/crouch.
  Punho/dedos desenhados sobre a empunhadura cobrem a mão aberta da
  pose shoot — sem flutuar, sem terceira mão.
- Porte natural: equipada sem mirar, cano abaixado na mão (idle 38°,
  walk 64° acompanhando o balanço, run 28°, recarga 58° junto ao
  peito). Mirando/atirando, pose shoot de braço estendido segurada
  0,65s após o tiro (ou com clique segurado), mira limitada a ±55°
  da horizontal — bala, cano, flash, tracer e cápsula saem da boca
  do cano/janela de ejeção na nova posição.
- Conferência visual em zoom (10 poses): goal
  files/conferencia-arma-na-mao.png. Vídeo 60fps (636 quadros, 10,6s:
  baú/equipar, andar/correr equipada, mirar e matar zumbi, recarregar,
  tiro para a esquerda): goal files/prova-arma-corrigida.mp4.
- Testes: `test_armas` ALL PASS (novos checks de escala/comprimento/
  âncora na mão/mira ±55°), `test_combo` ALL PASS, cena principal
  300 frames sem erros.
- Build somente Windows:
  `ultimo-amanhecer-armas-corrigida-windows.zip`.
- Limitações honestas: pistola e punho são desenho por código sobre o
  sprite (não arte do ChatGPT); em ângulos extremos da mira o punho
  desenhado é uma aproximação; sem som, como antes.

## 15/12/2026 — Pacote de zumbis do ChatGPT v3.0 integrado

- ZIP recebido na pasta LUNA do Drive (74.266.166 bytes, 532 arquivos:
  429 PNG, 34 JSON, 5 MD, 2 MP4, 1 PY não executado). Conteúdo: 9 tipos
  (comum 70 sprites; enfermeira, corredor, tanque, cuspidor, explosivo,
  rastejante, blindado e mutante 36 cada = 358 corpos), 20 efeitos
  separados, fichas-mestras, animacoes.json por tipo (ticks a 60Hz,
  pivô 256,400, escala 0,5) e catalogo.json com multiplicadores
  sugeridos. Extraído em `~/workspace/ultimo-amanhecer-pacote-zumbis/`.
- Auditoria: todos 512×448 RGBA, transparência real, margem ≥4px,
  358 hashes únicos (zero duplicatas), pés na linha y≈394-405 do canvas,
  alturas em tela @0,5: comum 161-173px (Luna ~167), tanque até 192,
  rastejante 68-78. Folha de contato inspecionada: identidade consistente
  por tipo, poses reais de spawn/walk/alert/chase/attack/hit/stun/death.
  Goal files/contato-pacote-zumbis.png.
- Integração: sprites antigos (12) removidos; novos em
  `assets/sprites/zumbis/<tipo>/`, efeitos em `assets/efeitos/zumbis/`,
  fichas em `assets/modelo/zumbis/`, timings gerados em
  `scripts/zombie_data.gd`. `scripts/zombie.gd` reescrito por tipo:
  spawn com poeira, patrulha walk, alerta, chase, ataque com antecipação
  (comum 0,28s), hit, stun com estrelas do pacote, morte completa
  (1,0-1,3s) antes de dropar essência/munição e sumir. Hurtbox por tipo
  cobrindo cabeça-pés (rastejante baixa e larga).
- Números: comum intacto (30 HP, dano 10, patrulha 45, perseguição base
  105px/s × ritmo 0,85-1,2 — o código já era 105, não 95; mantido).
  Especiais pelos multiplicadores do catalogo.json arredondados
  (sugestão do pacote, ajustável): enfermeira 30/10, corredor 20 HP
  dano 9 perseguição 189, tanque 90/15/58 windup 0,45, cuspidor 24/8/79
  + cuspe em arco a 170-430px (dano 8, recarga 2,2s), explosivo 33/10/79
  + explosão ao morrer (raio 125, dano 20), rastejante 18/8/89,
  blindado 54/12/68 + dano frontal -50% com fx de blindagem,
  mutante 84/17/131 alcance 112 + rastro fx.
- Fase: 9 zumbis distribuídos x950 comum (depois do baú da pistola
  x820), 1180 enfermeira, 1620 corredor, 1880 rastejante, 2140 cuspidor,
  2400 explosivo, 2640 blindado, 2900 tanque, 3140 mutante, com placas
  de nome. Vitória ao derrotar os 9.
- Testes headless: novo `test_zumbis` ALL PASS (9 tipos/quadros/escala,
  números, patrulha/alerta/chase/ataque 10, tiro corpo+cabeça mata em 2,
  hit/death, drop pós-morte, combo mata enfermeira, cuspe, blindagem
  frontal/costas, explosão 20); `test_armas`, `test_combo`,
  `test_melhorias`, `test_rework` ALL PASS (contagens 4→9 e esperas de
  morte/drop ajustadas); importação OK; cena principal 300 frames sem erros.
- Vídeo 60fps (Movie Maker, 1336 quadros, 22,3s): goal
  files/prova-zumbis.mp4 — patrulha/alerta/perseguição/ataque do comum,
  morte por 2 tiros, combo na enfermeira, corredor, cuspe, explosão e
  desfile rastejante/blindado/tanque/mutante. Quadros inspecionados.
- Build somente Windows: `ultimo-amanhecer-zumbis-windows.zip`.
- Limitações honestas: arte semirrealista dos zumbis contrasta com a Luna
  pintada (direção "terror alto" do pacote); tipos novos têm só 3 poses
  de idle/alert/hit/stun/death e 6 de locomoção (menos fluidos que o
  comum); spawn dos tipos novos reusa os mesmos 3 desenhos nos dois
  modos; números dos especiais são a sugestão do pacote, não balanceamento
  aprovado; sem som; cenário continua simples.

## 15/12/2026 — Arsenal completo integrado (pacote do ChatGPT)
- Pacote Luna-Arsenal-Completo integrado: 456 sprites da Luna armada
  (7 armas, 66 poses/arma; submetralhadora 60 sem fire_*), 29 itens/
  placas, 43 efeitos, 20 ícones HUD copiados p/ assets/sprites/armas/,
  assets/itens/, assets/icones/, assets/efeitos/arsenal/ (folhas
  originais/referências/prévias NÃO copiadas). Tabela gerada dos
  animacoes.json + pontos_visuais.json por tools/gerar_weapon_data.py
  em scripts/weapon_data.gd; sprites armados carregados sob demanda
  por arma. Mesma escala 0,47/pivô da Luna desarmada (figura armada
  ~174px vs ~169px desarmada, pés no chão, sem salto ao trocar) —
  pacote sugeria 0,5, que deixaria a Luna armada maior que a desarmada.
- Pistola desenhada por código REMOVIDA por completo (scripts/pistol.gd
  deletado, sem overlay/âncora de mão): Luna armada = sprites do pacote
  com a arma desenhada no corpo. Estados ligados por arma: pickup,
  draw, holster, idle, walk, run, aim_* (5 direções pela mira do mouse,
  até ~80°), fire_* no tiro, reload (esticado p/ o tempo da arma),
  dry_fire, jump, fall, land, dash, crouch_hold, hurt, death, revive,
  punch/kick (F armado; arma visível na outra mão, conferido em
  montage). Sem arte armada (climb, swim, block, parry, stun, interact,
  victory, crouch_walk) usa a arte desarmada. Submetralhadora sem
  fire_*: mantém aim_* + clarão (pedir as 5 poses ao ChatGPT).
- Baús com arte do pacote (fechado→abrindo→aberto + luz), prompt [E],
  pickup ao desbloquear e mensagem "<Arma> desbloqueada/o!": pistola
  x820, submetralhadora x1120, espingarda x1550, rifle de assalto
  x2050, rifle de precisão x2320, besta x2820, improvisada x3050;
  essência x360; munição x1700/2700 (munição da arma atual). Placas de
  tutorial do pacote: movimento x240, pulo x500, interagir x730, mira
  x905, ataque x1025, corpo a corpo x1480, recarga x1780, cura x2200.
- Troca: 1=desarmada, 2-8=armas na ordem do pacote (só desbloqueadas),
  roda do mouse cicla; draw/holster animados. Munição por arma
  (pente/reserva separados). HUD: ícone do pacote + nome + pente/reserva.
- Números NOSSOS (pacote sem gameplay): pistola dano 15 semi 0,25s
  pente 12 recarga 1,2s; submetralhadora 7 auto 0,09s pente 30 recarga
  1,6s dispersão leve; espingarda 6 projéteis ×6 dispersão pente 6
  recarga 2,2s cooldown 0,9s; rifle de assalto 10 auto 0,13s pente 30
  recarga 1,8s; rifle de precisão 45 semi 1,1s pente 5 recarga 2,4s
  bala 2400px/s; besta 30 semi 0,8s pente 1 recarga 1,4s virote
  900px/s visível sem clarão/cápsula; improvisada 20 semi 0,45s pente 4
  recarga 2,0s dispersão alta. Desbloqueio: pente cheio + reserva
  (24/60/18/60/15/12/12). Bala sai do ponto do cano do pacote;
  clarão/fumaça/cápsula/cartucho/rastro/impactos do pacote.
- Drops: zumbi morto 60% caixa de munição da arma equipada (visual por
  arma), essência como antes, cura rara nova: bandagem +25 (12%) ou
  kit médico +50 (4%), coleta ao passar.
- Testes headless: importação OK; cena principal 300 frames sem erros;
  novo test_armas ALL PASS (52 checks: 10 baús, desbloqueio pistola/
  submetralhadora/espingarda nos baús, teclas 1-8, roda, mira cima,
  semi/auto, espingarda multi-projétil, besta virote 900px/s sem
  cápsula, recarga/cancela com dano, clique seco dry_fire, baú de
  munição da arma atual, drop de zumbi coletado, bandagem +25, F
  armado, combo desarmado, vitória 9 zumbis); test_zumbis (40),
  test_combo (9), test_rework (58), test_melhorias (10) ALL PASS.
  Física de movimento e números dos zumbis intactos.
- Vídeo do roteiro de testes (Movie Maker 60fps, 3472 quadros,
  57,9s, 1280x720): goal files/roteiro-testes-arsenal.mp4 — combo
  desarmado, baú da pistola (pickup), mira nas 5 direções atirando,
  matar zumbi + coletar drop, recarga, clique seco, as 7 armas
  desbloqueadas nos baús e atirando, baú de munição, troca 1-8.
  Quadros inspecionados (zoom mão/arma, HUD).
- Build somente Windows: ultimo-amanhecer-arsenal-windows.zip
  (92 MB; exe 144 MB PE32+ x86-64 + LEIA-ME com armas/comandos/baús).
- Limitações honestas/pedir ao ChatGPT: fire_* da submetralhadora (5
  poses); sem PNG de arma solta/pente no pacote (não faz falta: arma é
  desenhada no corpo e HUD usa retratos); pontos de cano/ejeção do
  pacote são aproximações (besta nem tinha ponto: estimado da arte);
  arte gerada por IA pode variar dedos/arma entre poses; sem som;
  cenário continua simples. Física de movimento e números dos zumbis
  NÃO foram alterados.

## 15/12/2026 — Pacote Mundo e Complementos integrado (Fase 1 + telas)
- ZIP do ChatGPT via Drive LUNA (219.520.625 bytes, 672 arquivos:
  630 PNG, 35 JSON, 4 MD, 2 TTF DejaVu + licença, 1 TXT; nenhum
  executável/script). Extraído em
  ultimo-amanhecer-pacote-mundo/extraido/. Inventário: 8 fases com
  parallax 5 camadas (40 lençóis 2560x720), tiles/decoracao por fase,
  layouts JSON, compartilhados (escada, obstáculos, 8 placas de
  tutorial desenhadas), 48 efeitos de ambiente, interface (fundos,
  botões PT-BR com 4 estados, HUD, dano/vida baixa, teclas, ícones),
  complementos: Luna armada 7 armas x 8 estados x 3 poses = 168,
  checkpoint (3 estados + luz), loja (bancada, ícones, botões, sem
  preços), 3 chefões só conceito. Auditoria: 587 RGBA/43 RGB
  (folhas/prévias), 1 duplicata (icone_kit_medico = icone_vida),
  nenhum PNG vazio; folha de contato contato-pacote-mundo.png.
- Integrado na Fase 1 (Cidade destruída) mantendo TODOS os Rect2,
  física, baús, zumbis, dano e comandos: parallax céu/distante/
  médio/decoração/frente (fatores do LEIA-ME), chão modular
  (tampas+centro/variação), plataformas-laje alinhadas ao topo
  físico, paredes, decoração (carros, poste, ônibus, barril com
  fogo animado, pneus, escombro, vegetação), escada desenhada,
  água com volume translúcido + superfície animada 7,5fps + espuma,
  placas de tutorial desenhadas (texto pintado), folhas/neblina/
  raio de sol leves. Assets em assets/mundo/ (203 PNG + fontes).
- Checkpoint x=1250: acampamento inativo -> [E] ativa (ativo + luz
  animada) e salva o respawn; morte renasce nele. Loja x=1850:
  bancada do laboratório portátil, [E] abre tela visual "em breve"
  com ícones, sem preços/economia inventados.
- Telas com arte do pacote: menu principal (fundo, logo, Jogar/
  Sair, comandos), carregando curto, pausa Esc (Continuar/Menu
  principal/Sair), morte (fundo + texto, respawn automático
  preservado), vitória (fundo + texto + Menu principal). HUD com
  painéis/moldura de vida do pacote, essência, slot da arma,
  vinheta de vida baixa (<=30) e flash de dano. Fonte DejaVu Bold.
- Complementos Luna armada ligados para as 7 armas: climb, swim,
  block (sustenta pose final), parry, stun, interact, victory,
  crouch_walk — arma guardada desenhada no corpo, timings do
  animacoes.json (ex.: interact 48 ticks = 0,8s, victory 120 = 2s).
  Não há mais fallback desarmado nesses estados.
- Chefões (só conceito aprovado, SEM sprites/regras): Guardião da
  Cura (mutante de laboratório, carapaça orgânica, brilho ciano);
  Colosso da Quarentena (infectado militar blindado, lento);
  Quimera Subterrânea (infectado alto/magro do metrô, investidas
  sinalizadas). Aguardam sprites do ChatGPT e decisão do Maycon.
- Pendências/limitações honestas: 5 poses fire_* da
  submetralhadora continuam ausentes (mantém aim_* + clarão);
  fases 2-8 são layouts/arte de referência no pacote, ainda NÃO
  são cenas jogáveis (só a Fase 1 foi montada); loja sem preços/
  atributos por decisão do pacote; céu espelhado mostra dois sóis
  no ciclo de 2560px; animações de ambiente validadas no vídeo,
  mas transições dos complementos podem variar (arte IA); sem som.
- Testes headless: importação OK; cena principal 300 frames sem
  erros; novo test_mundo ALL PASS (menu->jogar->carregando, pausa,
  loja, checkpoint/respawn, 7 armas x 8 estados x 3 poses, climb/
  victory armados, SMG sem fire_*, morte->revive no checkpoint,
  tela de vitória); regressões test_armas, test_zumbis, test_combo,
  test_rework e test_melhorias ALL PASS. Pré-existentes obsoletos
  (não causados por esta integração): test_animacoes12,
  test_idle_calmo, test_idle_cano e test_skin60 esperam idle de
  12/60 quadros das versões antigas; o pacote aprovado da Luna tem
  6 poses de idle (test_rework cobre o atual).
- Vídeo do roteiro de testes (Movie Maker 60fps, 2367 quadros,
  39,5s, 1280x720, ~29,8 MB): goal files/roteiro-testes-mundo.mp4 —
  menu principal -> carregando -> correr/pular plataforma -> escada
  sobe/desce -> baú da pistola -> atirar e matar zumbi -> checkpoint
  ativado -> nadar armada -> loja "em breve" -> agachar/defender
  armados -> pausa -> vitória -> morte -> renasce no checkpoint.
  Quadros representativos inspecionados (menu, cenário, HUD,
  checkpoint, loja, pausa, vitória, morte, respawn).
- Build somente Windows: ultimo-amanhecer-mundo-windows.zip
  (~124,8 MB; exe ~179,5 MB PE32+ x86-64 + LEIA-ME). Entrega ao
  Maycon: somente o vídeo primeiro; build por último, após
  aprovação dele (fluxo definido por ele em 15/12/2026).
- PNGs novos pendentes de upload web no GitHub: 371
  (assets/mundo/** 203 + complementos Luna armada
  assets/sprites/armas/<arma>/luna_<arma>_{climb,swim,block,parry,
  stun,interact,victory,crouch_walk}_0{0,1,2}.png 168), além dos
  .import correspondentes e das fontes DejaVu.

## Correção de direção (15/12/2026, bug reportado pelo Maycon)

- Bug: "ao mudar a direção da visão rápido, o personagem fica em
  um loop entre direita e esquerda, parecendo que tá girando".
  Reproduzido headless: 60 flips em 60 frames alternando a mira.
- Causa: 8 pontos do player.gd mudavam facing/flip_h pelo sinal
  instantâneo da mira/movimento, sem zona morta — movimento e mira
  brigavam a cada frame; e a origem da mira dependia do facing
  (peito +30px para o lado olhado), realimentando o flip ao cruzar
  o eixo da Luna.
- Correção: autoridade única de direção (_update_facing, uma
  decisão por frame; mirando/atirando a mira manda mesmo andando,
  andando sem mirar o movimento manda, parada armada segue a mira),
  zona morta de 56px em torno do eixo (histerese: dentro dela
  mantém a direção), tempo mínimo de 0,12s entre flips pela mira
  (movimento/dash respondem na hora) e origem da mira fixa no
  peito. Vale desarmada e armada; tiro sai na direção da mira.
- Teste novo tests/test_direcao.tscn ALL PASS: mouse cruzando o
  eixo dentro da zona morta (±40px, 60 frames) = 0 flips;
  cruzamento claro sustentado = 1 flip; alternância ampla rápida
  (±220px/frame, 60 frames) = 7 flips (antes 60); andando com
  mira na zona morta = 0 flips; tiro para a esquerda após virar OK.
- Regressões test_armas, test_zumbis, test_combo, test_rework e
  test_mundo ALL PASS; cena principal 300 frames sem erros.
- Vídeo de prova tela inteira 1280x720 60fps (Movie Maker):
  goal files/prova-correcao-direcao.mp4 — mira cruzando o eixo
  rápido sem girar, cruzamentos claros, tiros e andar nos dois
  sentidos. Entrega ao Maycon: somente o vídeo; build Windows
  recompilada e guardada (ultimo-amanhecer-mundo-windows.zip).

## 15/12/2026 — Fase 2 Hospital + HUD organizado + Pacote de Áudio

- **Fase 2 — Hospital abandonado jogável** (layout/arte do Pacote
  Mundo `fases/02_hospital`, assets em `assets/mundo/fase2/`, 17 PNG):
  parallax em 5 camadas, chão/plataformas/paredes nos Rect2 exatos do
  layout.json (mundo 4608px), decoração do pacote + obstáculos
  compartilhados (carrinho, vidro, escombro, fio elétrico), goteiras/
  lâmpadas frias/poeira/neblina. **Escada e água do tema:** 2 escadas
  do layout (recepção x485-533 e quarentena x2450, 360px) + ala
  inundada com água (x1455-1585). Ajustes documentados de
  completabilidade: escada extra no fosso seco x3008-3144 (fundo a
  820, 180px abaixo do chão; o pulo sobe ~162px, sem escada seria
  prisão) e 7 baús de arma espalhados (o layout só trazia
  essência/munição) p/ a fase ser jogável direto pela seleção.
  Baús: armas pistola x450, submetralhadora x1150, espingarda x1850,
  rifle de assalto x2350, rifle de precisão x2750, besta x3650,
  improvisada x4050; munição x2100/4180; essência nas rotas altas
  x1020 (arquivo secreto) e x2520 (quarentena). Checkpoint x1650,
  loja x3400, placas de área (Recepção/Arquivo secreto/Ala inundada/
  Quarentena/Corredor final/Saída) + placas de tutorial. 12 zumbis
  com os 9 tipos distribuídos. Vitória derrotando os 12 OU chegando
  à saída x4480. **Acesso:** menu principal -> "Selecionar fase"
  (Fase 1 Cidade destruída / Fase 2 Hospital abandonado) E botão
  "Próxima fase: Hospital" na vitória da Fase 1 (tela de vitória
  agora fica até escolher: próxima fase/continuar/menu).
  Arquitetura: `main.gd` orientado a dados de fase
  (`_setup_phase1/_setup_phase2`), player com múltiplas
  escadas/águas; física/dano/comandos/números inalterados, Fase 1
  com geometria e posições exatas de antes.
- **HUD/nomes/tudo organizado** (pedido "ta tudo desorganizado"):
  grade única com margem 24px e painéis 400px — vida (barra +
  número) e essência+zumbis restantes no painel superior esquerdo;
  título da fase no superior direito; arma (ícone+nome+munição) e
  dica alinhados no inferior direito; lembrete de comandos no
  inferior esquerdo; mensagens de desbloqueio/pickup/checkpoint num
  único aviso central superior com painel; título+subtítulo da fase
  ao entrar; prompts [E], nomes de baú (com placa), checkpoint/loja
  e placas de área centrados, mesma fonte/tamanhos por função;
  nome do zumbi (15px, centrado) só quando perto (<460px) ou em
  alerta, sem poluir; menus (principal, seleção, pausa, morte,
  vitória, loja) com títulos centrados e botões em coluna única
  320x76 pt-BR. Conferência visual inspecionada:
  goal files/conferencia-hud-organizado.png.
- **Pacote de Áudio integrado** (ZIP 58.766.407 bytes, 746 arquivos:
  676 WAV PCM16 mono 44,1kHz + 60 OGG + docs; nenhum script/
  executável). Auditoria própria: 0 clipping nos 676 WAV, 0
  silêncio, durações WAV 0,13-3,8s; QA do pacote: 735 áudios de
  runtime, 56 loops, picos -3,8 a -2,3 dBFS, 0 duplicados.
  Copiados 665 arquivos (43,5 MB) p/ `assets/audio/` (fases 1-2;
  chefões e fases 3-8 ficam no pacote). Autoload `Audio`
  (`scripts/audio.gd` + tabela gerada `scripts/audio_data.gd`, 279
  eventos): buses Master -1dB/Musica/Efeitos/Ambiente/Interface,
  variação sem repetição imediata, pitch 0,96-1,04 nos efeitos,
  anti-empilhamento, players posicionais 2D p/ sons do mundo.
  Ligados: Luna (passos andar/correr/agachar, pulo, aterrissagem
  leve/pesada, dash, escada, nado, mergulho, sair da água, dor,
  morte, reviver, esforços), corpo a corpo (soco/chute no ar e
  impacto, block, parry), 7 armas (tiro, recarga, clique seco,
  sacar/guardar, cápsula/cartucho/virote, impactos
  zumbi/concreto/terra), 9 zumbis (gemido de patrulha, alerta,
  ataque, acerta Luna, atingido soco/tiro, atordoado, morte, queda
  do corpo, passos por tipo, cuspe/impacto, chiado+explosão,
  ricochete do blindado), itens (baú, desbloqueio, munição,
  essência, bandagem/kit, checkpoint, loja), interface (confirmar,
  voltar, selecionar fase, iniciar, pausa/retomar, vitória, game
  over, loop de vida baixa), ambiente (cama da fase + vento/goteira
  + pontuais esparsos por fase) e **música dinâmica**: menu em loop,
  3 stems sincronizados por fase (exploração/perseguição/combate,
  crossfade ~1,1s por aggro/distância), stingers de vitória e
  game over. Vocalizações são síntese provisória do pacote (não
  vozes humanas), conforme o LEIA-ME dele.
- Testes headless: importação OK; cena principal 300 frames sem
  erros; novo `test_fase2` ALL PASS (24 checks: layout, baús sobre
  superfícies, rota alta <=162px, 12 zumbis/9 tipos, HUD em grade,
  baú da pistola, escada longa, água, checkpoint, loja, saída
  vence, seleção troca p/ Fase 1 intacta); novo `test_audio` ALL
  PASS (buses, 279 eventos/665 arquivos carregam, disparo por
  categoria, anti-empilhamento, stems+crossfade, ambiente, vida
  baixa, stingers, menu); regressões test_armas, test_zumbis,
  test_combo, test_rework, test_mundo e test_direcao ALL PASS.
- Vídeo completo COM SOM (Movie Maker 60fps, 7133 quadros, 118,9s,
  1280x720, H.264 + AAC estéreo; volumedetect média -21,9 dB, pico
  -4,8 dB após +8 dB na conversão): goal
  files/video-completo-teste-tudo.mp4 — menu -> seleção -> Fase 2
  (andar/correr/pular/dash/agachar, escadas, água) -> combo
  desarmado -> baús e as 7 armas atirando/recarregando/trocando 1-8
  -> 9 tipos de zumbi -> checkpoint, loja, drops/cura -> pausa ->
  morte/respawn no checkpoint -> vitória na saída. Quadros
  inspecionados (HUD organizado, sem tela preta). Limitação do
  roteiro: zumbis-alvo com física pausada mantêm o flash vermelho
  de dano (no jogo real ele apaga em 0,16s).
- Build somente Windows guardada: ultimo-amanhecer-mapa2-windows.zip
  (~172 MB; exe ~231 MB PE32+ x86-64 + LEIA-ME). Entrega ao Maycon:
  somente o vídeo primeiro; build por último, após aprovação.
- PNGs/áudios novos pendentes de upload web no GitHub: 17 PNG da
  Fase 2 (assets/mundo/fase2/) + 665 áudios (assets/audio/**),
  além dos pendentes anteriores do Pacote Mundo.

## Rework fases + tutorial + atualizador automático — 15/12/2026 (v0.2.0-rework)
- Pedido do Maycon: "precisa fazer rework completo nas fases,
  tutorial no inicio ensinando a jogar detalhadamente - muito
  texto no jogo - organizar bem o cenario". Depois: sem vídeo,
  entrega é a build Windows; e atualizador automático via GitHub
  para nunca mais baixar ZIP na mão.
- Auditoria visual primeiro (tests/capture_auditoria.tscn, Xvfb,
  F1 x300/900/1400/2000/2600/3150 e F2 x300..4400; folha
  auditoria-rework-antes.png no goal): faixa escura de subsolo
  (~1/3 da tela, costuras vermelhas), fileira de placas de nome
  dos baús sobrepostas, placas desenhadas 154x134 ilegíveis
  encavaladas, decoração flutuando (offsets chutados), plataformas
  sem apoio com laje 6px acima da colisão, chão com emendas/
  sobreposição, parallax da frente alpha 0,75, placas de área F2
  grandes, nome+prompt de checkpoint/loja empilhados, zumbis
  colados em baús/loja, splash sem fundo. Detalhe e correções em
  docs/auditoria-rework-fases.md; conferência depois em
  auditoria-rework-depois.png (menu/tutorial/F1/F2).
- Reorganização (código/montagem, sem arte nova, física/dano/
  comandos/números preservados): subsolo = terra escura em grade
  512px; placa+nome do baú só <=300px (ícone pequeno permanente,
  prompt [E] acima); placas desenhadas fora das Fases 1/2;
  decoração/obstáculos/checkpoint/loja/baús/portão ancorados pela
  área pintada real (used_rect, base no chão); laje com topo na
  colisão + suportes escuros nas pontas (fora dos fossos); chão
  em grade exata com region_rect (tampas+centros sem sobrepor);
  frente alpha 0,40 e camada decoracao 0,85; placas de área F2
  0,62; zumbis F1 afastados (corredor 1680, rastejante 1960,
  cuspidor 2180, explosivo 2440, blindado 2680, tanque 2960,
  mutante 3180) e F2 (corredor 3500, mutante 4320), mesmos
  tipos/quantidades (9/12); decoração da plataforma da quarentena
  removida; splash com painel; textos menu/HUD/loja/morte/vitória
  revisados pt-BR.
- Tutorial guiado (fase 0, ~7160px, arte da Fase 1): painel
  grande no HUD (700x236, título+texto detalhado+progresso),
  19 lições na ordem objetivo/contexto, andar/correr, pulo
  baixo/alto, dash, agachar, escada, nadar, combo soco/soco/
  chute, bloquear/parry, abrir baú (essência), pegar arma
  (pistola), mirar/atirar, recarregar, trocar 1/2+roda, munição/
  drops, vida/cura/essência (bandagem), checkpoint, loja,
  objetivo/vitória (portão). Ação cumprida avança o passo e o
  prompt troca; passar bem do trecho também avança (nunca trava);
  3 zumbis comuns de treino só a partir do combate; vitória só
  na saída. Menu: Jogar=tutorial->botão "Começar a Fase 1";
  Selecionar fase (Tutorial/Fase 1/Fase 2); Pular tutorial no
  menu e no Esc dentro do tutorial.
- Atualizador automático: scripts/version.gd (VERSION
  0.2.0-rework + URL), scripts/updater.gd, autoload
  scripts/boot_update.gd (aplica user://update/update.pck antes
  da cena, rollback p/ .bak se inválido) e version.json na raiz
  do repo. Menu mostra a versão e status discreto; ao abrir,
  consulta raw.githubusercontent.com/.../main/version.json
  (timeout 10s, assíncrono); versão maior + pck_url HTTPS de host
  permitido (raw/github/objects) -> prompt pt-BR "Atualização
  disponível (vX) — Baixar agora / Depois" com notas e barra de
  progresso; download p/ .part, valida tamanho e SHA-256 (se
  presentes), backup do anterior, troca p/ update.pck, grava
  installed_version.txt e reinicia (OS.create_instance); nunca
  apaga save/config. Offline/erro/JSON inválido: aviso discreto,
  jogo normal (provado no sandbox: TLS bloqueado e o jogo rodou).
  CANAL REAL: version.json publicado via push de textos com a
  mesma versão e pck_url vazio (não pede atualização à toa);
  binário .pck NÃO vai por push-files — primeira atualização
  real exige subir o .pck como asset de Release no GitHub
  (browser logado) e preencher pck_url/pck_size/pck_sha256 no
  version.json. Passo a passo futuro: bump em version.gd ->
  exportar .pck (--export-pack "Windows Desktop" update.pck) ->
  sha256sum -> Release com o asset -> atualizar version.json ->
  push. Limitações: .pck completo é grande (~170-230MB, baixa
  inteiro; sem delta), troca de .exe não é feita (só override de
  recursos — mudança de engine/template exige ZIP novo),
  SmartScreen continua no primeiro ZIP, redirect do GitHub p/
  objects.githubusercontent.com já permitido.
- Testes headless: importação OK; cena principal 300 frames exit
  0; novo test_tutorial ALL PASS (42 checks: menu/versão, 19
  lições executadas uma a uma, saída vence, F1/F2 baús sobre
  superfícies/sem placas/placa oculta de longe/9 e 12 zumbis);
  novo test_updater ALL PASS (servidor local TCP simulado:
  detecta 9.9.9-test, baixa .pck de teste, valida hash/tamanho,
  load_resource_pack aplica e marcador aparece; mesma versão sem
  prompt; JSON inválido e sem rede = falha discreta; hash errado
  não aplica e descarta parcial); regressões test_armas,
  test_zumbis, test_combo, test_rework, test_mundo, test_direcao,
  test_fase2 e test_audio ALL PASS.
- Build somente Windows: ultimo-amanhecer-rework-fases-windows.zip
  (172.416.268 bytes, unzip -t OK, exe 231.021.168 bytes PE32+
  x86-64 + LEIA-ME com tutorial/pular/comandos/atualizador/o que
  testar). Entrega ao Maycon: a build (sem vídeo, a pedido dele).
- Lista curta p/ ChatGPT (arte faltante real): suportes/pilares
  próprios de plataforma; tiles de subsolo/terra; placas de
  tutorial com texto grande na arte; SMG sem fire_*; preços da
  loja e chefões só em conceito (pendências antigas).

## Mega atualização 0.3.0-campanha (15/12/2026 noite)
- UI ~30% menor + HUD minimalista (ícones+números, sem frases
  permanentes; dicas só tutorial/contextuais). Splash menor.
- Campanha contínua tutorial->8 fases (Cidade/Hospital/Metrô/
  Indústria/Ponte/Floresta/Base/Laboratório), arte/layouts do
  Pacote Mundo (fases 3-8: 17 PNG cada), música/ambiente por fase,
  seleção desbloqueada por progresso, Continuar campanha.
- Persistência user://campanha.json: armas/munições/dinheiro/
  essência/bandagens/kits/melhorias/baús abertos/documentos/
  checkpoint; sem duplicar loot ao recarregar.
- Economia: dinheiro (baús/zumbis/fases 60-300), essência
  secundária. Loja: 7 armas progressivas ($0/180/260/380/520/
  340/300, liberam fases 1-7; SMG baú secreto fase 3, besta fase 6),
  munição $30, bandagem $25, kit $60, melhorias vida/pente/dano.
- Opções: 5 sliders de volume c/ teste sonoro + toggles mira
  laser e barras HP, salvos em user://opcoes.cfg.
- Mira laser (cano->obstáculo), barra HP sobre zumbis, soco e
  tiro agachado (pose crouch_hold; sem pose de soco agachado no
  pacote — lacuna p/ ChatGPT), muzzle sincronizado com flip +
  rastro curto (fim do rastro nas costas).
- Mapas: parallax alinhado ao chão (sem faixa de céu), câmera
  limit_bottom 800, subsolo claro, paredes de fosso encostadas,
  água até as bordas. Screenshots conferidas (tutorial/laser/
  fases 3/5/8/opções).
- Testes ALL PASS: test_mega (8 fases, persistência, loja,
  muzzle 7 armas x 4 direções, laser, agachado, HP), test_opcoes,
  tutorial/armas/zumbis/combo/rework/mundo/direcao/fase2/audio/
  updater. Backup pré-mega em ultimo-amanhecer-backup-2026-12-15-pre-mega.tar.gz.
- Build Windows ultimo-amanhecer-mega-atualizacao-windows.zip
  (exe PE32+ 266.457.392 + LEIA-ME). .pck OTA 182.242.544 bytes
  sha256 a381e99b... pronto p/ Release v0.3.0-campanha; version.json
  novo só publicar DEPOIS do asset existir (validar URL pública).
- Pendências ChatGPT: chefões sem sprites, SMG fire_*, soco/tiro
  agachado dedicados, plataformas móveis (não implementadas —
  sem arte/mecânica dedicada nesta entrega).

## Correção gota gigante + laser (15/12/2026 noite)
- Screenshot do Maycon: gota/respingo gigante flutuando no céu.
  Era o efeito_ambiente_goteira do hospital: _build_ambient_fx
  tratava phase==0 (tutorial, cenário de cidade) como hospital,
  com escala 0,9 em y=420 (meio do céu). Correção: tutorial usa
  o ambiente da cidade (fogo/folhas/neblina/raio de sol); no
  hospital a goteira ficou discreta (escala 0,45, base encostada
  no chão y=640, alpha 0,85).
- Auditoria de efeitos/drops: folhas 1,4->0,8, poeira 1,4/1,3->0,9
  encostada no chão, fogo base no chão; brilho de ammo/heal drop
  estava ~97px acima do item (offset -176) — centrado no item
  (offset -44, escala 0,5).
- Laser aparecia desarmada/sem mirar: laser_visible_now agora
  exige arma equipada E mirando de verdade (clique segurado, pose
  de mira pós-tiro ou animação de tiro). Nunca desarmada, nunca
  idle/walk sem mirar, nunca no tutorial antes da pistola.
- Testes: novo test_gota ALL PASS (tutorial/fase1 sem goteira,
  hospital 3 goteiras no chão, poeira/folhas <=1.0, brilho
  centrado, laser oculto desarmada/idle e visível mirando,
  espuma pequena na superfície); test_mega ALL PASS (laser com
  clique segurado). Screenshot conferencia-gota-laser.png.
- Build Windows mega recompilada e ZIP do projeto completo
  editável gerado (sem .godot/cache).
