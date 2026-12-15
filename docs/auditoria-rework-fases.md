# Auditoria visual — rework das fases + tutorial (15/12/2026)

Método: `tests/capture_auditoria.tscn` sob Xvfb 1280x720, screenshots
por trecho (Fase 1: x300/900/1400/2000/2600/3150; Fase 2:
x300/1000/1750/2450/3150/3850/4400) antes de qualquer mudança.
Folha de contato: goal files `auditoria-rework-antes.png`.

## Desorganizações concretas encontradas

1. **Faixa escura gigante embaixo**: ~200px (quase 1/3 da tela) de
   subsolo com costuras verticais vermelhas da parede do pacote,
   competindo com o jogável e parecendo erro de montagem.
2. **Placas de nome dos baús poluindo tudo**: placa grande + nome
   permanente sobre cada baú, formando uma fileira de placas escuras
   que se sobrepõem entre si, aos zumbis, ao checkpoint/loja e ao
   título da fase (splash) — ex.: "Essência/Pistola/Submetralhadora"
   empilhadas no início da Fase 1.
3. **Placas desenhadas de tutorial ilegíveis e redundantes**: arte
   512x448 exibida a 0,30 (154x134px) com texto minúsculo pintado,
   encavaladas nos baús (MOVIMENTO/PULO/INTERAGIR/MIRA lado a lado);
   não ensinam de verdade — o tutorial novo substitui.
4. **Decoração flutuando/afundando**: offsets fixos chutados
   (-88/-80/-150...) sem relação com a altura real/área pintada de
   cada sprite; carro virado, barril e poste fora do chão.
5. **Plataformas flutuando sem apoio** e laje visual 6px acima da
   colisão (topo em `rect.y-6`): pés afundam na laje; sem suportes,
   parecem tábuas soltas no ar.
6. **Chão com emendas**: tiles de 512px sobrepostos a cada 200/512px
   e tampas esquerda/direita sobre o centro — repetição e costuras
   visíveis, pontas desalinhadas do fim do retângulo físico.
7. **Parallax da frente forte demais** (alpha 0,75, z=6): silhuetas
   escuras por cima do chão/personagem, brigando com o jogável.
8. **Placas de área da Fase 2 grandes demais** (0,85) e em alturas
   inconsistentes, sobrepondo baús/HUD (Recepção, Ala inundada).
9. **Checkpoint/loja**: nome + prompt [E] empilhados sobre o sprite,
   prompt abaixo do nome encostando na arte; com as placas dos baús
   vizinhos vira um bloco de texto só.
10. **Distribuição apertada**: zumbis colados em baús/loja
    (corredor x1620 no baú da espingarda x1550; rastejante x1880 na
    loja x1850; tanque x2900 entre besta x2820 e improvisada x3050;
    na Fase 2, corredor x3550 no baú da besta x3650 e mutante x4250
    no baú de munição x4180) e decoração da Fase 2 sobre a
    plataforma da quarentena (x2320, y280) junto ao baú de essência.
11. **Splash do título sobre o cenário sem fundo**: texto branco
    direto sobre placas/fundo claro, leitura ruim.
12. **Água/fosso**: volume azul descendo até o subsolo escuro com
    paredes laterais desalinhadas do buraco, reforçando a faixa
    escura do item 1.

## Correções aplicadas (código/montagem, sem arte nova)

- Subsolo vira terra escura coerente (tile de chão escurecido,
  alinhado em grade de 512px, sem costuras vermelhas).
- Nome/placa do baú só aparecem perto (<=300px); ícone pequeno
  permanente; prompt [E] acima da placa, sem sobreposição.
- Placas desenhadas removidas das Fases 1/2 (ficam só no tutorial,
  menores); placas de área da Fase 2 menores e em altura consistente.
- Decoração/obstáculos/checkpoint/loja/baús ancorados pela área
  pintada real do sprite (used_rect): base exatamente no chão.
- Laje da plataforma com topo alinhado à colisão + suportes
  verticais escuros nas pontas até o chão (fora dos fossos).
- Chão remontado em grade exata com recorte (region_rect): tampa
  esquerda, centros/variação e tampa direita sem sobreposição.
- Parallax da frente alpha 0,40; splash com painel atrás.
- Zumbis afastados de baús/loja (mesmos tipos/quantidades);
  decoração da plataforma da quarentena removida.
- Tutorial guiado novo (fase 0) com painel grande de texto pt-BR,
  um ensinamento por trecho, antes da Fase 1.

## Falta de arte real (para o ChatGPT, se ele quiser)

- Suportes/pilares próprios para plataformas (hoje: parede do
  pacote escurecida reaproveitada).
- Tiles de subsolo/terra próprios (hoje: chão escurecido).
- Placas de tutorial com texto grande legível na arte (hoje o
  tutorial usa painel de texto do jogo; as placas do pacote têm
  texto pequeno pintado).
- SMG sem poses fire_* (pendência antiga do pacote Arsenal).
- Preços/atributos da loja (shop desenhada sem preços) e chefões
  só em conceito (pendências antigas do Pacote Mundo).
