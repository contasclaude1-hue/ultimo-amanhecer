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
