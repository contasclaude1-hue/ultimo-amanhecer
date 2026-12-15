# O Último Amanhecer — Etapa 2

Plataforma 2D lateral desenhado à mão (Godot 4). Luna, a mensageira da cura,
atravessa as ruínas de uma cidade pós-apocalíptica.

## Como jogar
- **Windows:** baixe o ZIP da Etapa 2 (idle guarda de luta), extraia e dê dois cliques em
  `O-Ultimo-Amanhecer.exe` (se o SmartScreen avisar: "Mais informações" →
  "Executar assim mesmo").
- **Godot:** abra o Godot 4 (4.3+), Importar → `project.godot`, F5.

## Controles
- **A/D ou ←/→** — correr
- **Espaço / W / ↑** — pular (segurar = pulo alto, soltar = pulo curto)
- **Shift** — dash
- **Mouse** — mirar
- **Clique esquerdo** — ataque básico: combo soco → soco → chute (sem custo de mana)
- **F** — magia: bola de fogo azul mirando com o mouse (gasta mana)

## O que tem nesta etapa
- Movimentação precisa estilo Celeste: coyote time, jump buffer, pulo de
  altura variável e dash (Etapa 1).
- **Ataque básico (clique esquerdo):** combo de soco → soco → chute com
  animações desenhadas à mão do corpo inteiro (30 quadros cada a 60fps),
  clicando em sequência para encadear; socos causam 8 de dano e o chute
  14 com empurrão forte e leve tremida de tela, sem custo de mana.
  (O cano de metal desenhado por código foi removido: o braço do golpe
  não combinava com o corpo.)
- **Magia (tecla F):** bola de fogo azul animada (chamas tremulantes,
  rastro de fogo, luz pulsante e explosão no impacto) mirando com o mouse,
  ~4 tiros/s, 10 de mana por tiro, mana regenera com o tempo.
- **HUD:** barras de vida e mana + contador de essência.
- **Zumbi comum** desenhado à mão (mesmo visual andando e atacando):
  patrulha, pausa de alerta ao perceber a Luna, persegue com os braços
  estendidos em ritmos diferentes por zumbi, ataca com as garras (dá para
  escapar do golpe), reage ao dano com flash e recuo; morre com 3 tiros e
  solta essência que voa até a Luna. São 4 na fase de teste. A hitbox
  cobre o corpo inteiro, incluindo a cabeça.
- **Luna (skin única em todas as animações):** jaqueta verde remendada, mochila com frascos azuis e rabo de cavalo longo balançando na corrida, no pulo e na queda,
  com inclinação do corpo e squash & stretch ao pousar/pular/dash.
  Parada, ela fica em guarda de luta (referência de movimento: idles de
  Street Fighter 6): bounce de peso contínuo de 1 ciclo por segundo
  (60 quadros a 60fps), joelhos flexionando, mãos em guarda circulando,
  respiração no peito/ombros e follow-through atrasado no rabo de cavalo,
  jaqueta e mochila — sem squash/escala do corpo e com os pés plantados.
- Dano na Luna: flash vermelho, empurrão e breve invencibilidade.
  Se a vida zerar, ela renasce no início (essência mantida).

Loja, chefes, puzzles e novas magias entram nas próximas etapas.
