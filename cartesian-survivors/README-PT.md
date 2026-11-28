# Cartesian Survivors

**Cartesian Survivors** é um jogo 2D de sobrevivência com combate automático, progressão por experiência e um mundo organizado como um plano cartesiano. Explore os quadrantes, enfrente formas geométricas e avance por desafios matemáticos.

> Projeto feito em **Godot 4.7**. A interface do jogo está principalmente em português.

## Índice

- [Como abrir e executar](#como-abrir-e-executar)
- [Como jogar](#como-jogar)
- [Personagens](#personagens)
- [Combate e progressão](#combate-e-progressão)
- [Quadrantes e chefes](#quadrantes-e-chefes)
- [Baús e estações matemáticas](#baús-e-estações-matemáticas)
- [Armas, passivas e melhorias](#armas-passivas-e-melhorias)
- [Interface](#interface)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Controles](#controles)

## Como abrir e executar

1. Instale e abra o **Godot Engine 4.7**.
2. Na tela de projetos, escolha **Importar** e selecione [project.godot](project.godot).
3. Abra o projeto importado e pressione **F5** para iniciar pela cena principal configurada (o menu).
4. No menu, selecione Euler ou Descartes e pressione **Iniciar**.

O projeto usa GDScript, cenas, imagens e shaders incluídos na pasta; não há dependências externas conhecidas.

## Como jogar

- Movimente-se pelo mapa e sobreviva aos inimigos que se aproximam.
- O ataque inicial do lápis é automático; concentre-se em posicionamento e sobrevivência.
- Elimine inimigos para coletar gemas de experiência. Elas são atraídas quando você se aproxima e também podem ser puxadas por um efeito de XP.
- Ao subir de nível, escolha uma melhoria. A partida pausa enquanto a tela de escolhas está aberta, e cada carta mostra quais status aquele nível melhora.
- Use o botão **Ativar upgrade automático** na tela de escolhas (ou o botão equivalente na pausa) para deixar o jogo escolher as melhorias sozinho. O modo automático prioriza cura quando a vida está baixa e pode ser desligado a qualquer momento pela pausa.
- Pressione **Esc** durante a partida para pausar e ver seus status (vida, velocidade, coleta, nível, armas e passivas) no lado esquerdo.
- Procure **chefes de setor** para liberar quadrantes e obter baús; minibosses frequentes dão XP extra.
- Derrote o boss final em **15:00** para vencer a partida; a tela de vitória pausa o jogo.
- Pressione **E** perto de uma estação ou baú para interagir. Há várias estações espalhadas pelo mapa; estações iniciam desafios matemáticos e baús podem ser mimics.
- Cada erro custa **15 de vida** (ajustável em `BalanceConfig.math_error_hp_cost`). As tentativas vêm da sua vida atual: quanto mais vida o personagem tiver, mais tentativas. Errar todas deixa você com **1 de vida**.

## Personagens

| Personagem | Arma inicial | Vida | Velocidade | Raio de coleta |
|---|---|---:|---:|---:|
| **Euler (P1)** | Lápis HD | 100 | 320 | 140 |
| **Descartes (P2)** | Compasso | 85 | 360 | 180 |

Euler é apresentado como opção equilibrada. Descartes começa com menos vida, mas tem maior velocidade e alcance de coleta. Os valores vêm da configuração atual do menu e do estado do jogo.

Descartes (P2) começa com o Compasso, que orbita e causa dano em área. O antigo **Pulso da Origem** foi removido do jogo.

## Combate e progressão

### Inimigos

Os inimigos são formas geométricas com atributos diferentes: quadrados, triângulos, losangos e polígonos maiores. Há variantes de miniboss, chefe de setor e boss final. A configuração atual cria **minibosses frequentes a cada 30–45 segundos** (apenas XP, sem liberar setor), **chefes de setor em 3:00, 6:00, 9:00 e 12:00** e o boss final em **15:00** — derrotá-lo encerra a partida com vitória. O limite de inimigos ativos é **45**. Inimigos comuns ficam mais fortes com o tempo, e minibosses frequentes crescem mais devagar para continuarem justos.

Ao serem derrotados, inimigos deixam gemas de XP: **1** para inimigo comum, **4** para miniboss, **8** para chefe de setor e **9** para o boss final. Também podem deixar um item matemático especial: a probabilidade configurada é **1%**, com um dos efeitos — cura (∫), XP e atração das gemas (√), ou aumento temporário de dano (Σ, +50% por 12 s).

Ao aparecer, um chefe exibe um **aviso no topo da tela** explicando o que fazer; ao ser derrotado, outro aviso confirma a liberação do próximo quadrante e lembra de abrir o baú com **E**.

### Experiência e melhorias

A XP enche a barra de experiência. Cada nível exige mais XP que o anterior. Ao avançar, o jogador recebe escolhas de armas e melhorias passivas, com a prévia dos status ganhos em cada carta. A partida é pausada durante a seleção.

## Quadrantes e chefes

O mundo é dividido pelos eixos em quatro regiões associadas a conteúdos matemáticos:

1. **Q1 — Funções** (x positivo, y negativo ou zero)
2. **Q2 — Limites** (x negativo, y negativo ou zero)
3. **Q3 — Derivadas** (x e y negativos)
4. **Q4 — Integrais** (x positivo, y positivo)

O jogo começa com Q1 desbloqueado. O HUD indica o quadrante da posição atual e quais permanecem bloqueados, e linhas vermelhas marcam as fronteiras dos quadrantes ainda fechados. Cada **chefe de setor** derrotado avança um quadrante quando o tempo de sobrevivência atinge `180 × quadrantes desbloqueados` segundos (Q2 em 3:00, Q3 em 6:00, Q4 em 9:00); kills tardios não são perdidos. Minibosses frequentes (30–45 s) **não** liberam quadrantes. **Na implementação atual, o personagem não é fisicamente impedido de entrar em quadrantes bloqueados**: o bloqueio é indicado na interface e a progressão é registrada pelos chefes de setor.

## Baús e estações matemáticas

- Baús de recompensa **não aparecem no início**: cada **chefe de setor** derrotado gera um baú em sua posição.
- Cada chefe de setor concede uma autorização para abrir um baú; essa autorização é consumida na abertura. Minibosses frequentes apenas dão XP.
- Pressione **E** até **72 unidades** do objeto interativo.
- Um em cada cinco baús pode ser um mimic. Um baú comum concede um ponto de habilidade; mimics iniciam um desafio.
- Há **16 estações** (quatro por quadrante); o desafio segue o conteúdo do quadrante: funções, limites, derivadas e integrais.
- O desafio abre com um **teclado matemático** na tela (dígitos, operadores, frações, potências, raízes, π, ∞, ≥, ≤, ∈, ∪, chaves e parênteses). O enunciado é escrito em LaTeX e convertido para Unicode/BBCode por `scripts/MathLatex.gd`.

## Armas, passivas e melhorias

### Armas

- **Lápis** — ataque automático direcionado a inimigos.
- **Compasso** — ataque que orbita/atinge ao redor do personagem.
- **Esquadro**, **Transferidor** e **Régua** — armas adicionais com padrões de ataque e recargas próprios.

### Passivas

- **Constante Pi** — aprimora efeitos associados a armas circulares.
- **Número de Euler** — reduz recargas e afeta armas compatíveis.
- **Pitágoras** — aumenta a velocidade de movimento.

Armas podem evoluir até o nível **10** e passivas até o nível **5**. Vencer o desafio de um mimic concede um bônus temporário de **×1,5** aos efeitos passivos por **20 segundos**. Os nomes e descrições acima são resumos; os detalhes estão nos scripts do sistema de armas.

## Interface

Durante a partida, a interface reúne:

- barras e valores de vida e experiência;
- nível, tempo de sobrevivência e eliminações;
- armas, passivas e bônus temporários;
- minimapa com personagem, inimigos, elites e baús;
- indicador do quadrante atual e dos quadrantes bloqueados;
- escolhas ao subir de nível, pausa e tela de fim de partida.

O cenário mostra uma malha cartesiana, eixos e marcadores de coordenadas. O zoom da câmera acompanha a exploração.

## Estrutura do projeto

| Caminho | Conteúdo |
|---|---|
| [project.godot](project.godot) | Configuração do projeto, cena inicial e autoloads. |
| [scenes/](scenes/) | Cenas do menu, partida, interface, inimigos, itens e desafios. |
| [scripts/](scripts/) | Lógica em GDScript: jogador, inimigos, spawn, armas, interface, baús e progressão. |
| [tests/](tests/) | Runner de testes headless e sua cena. |
| [assets/](assets/) | Arte, sprites, ícones e recursos visuais. |
| [shaders/](shaders/) | Shaders usados no cenário e nos efeitos visuais. |

A cena inicial é [scenes/MainMenu.tscn](scenes/MainMenu.tscn) e a partida principal é [scenes/Main.tscn](scenes/Main.tscn). Os autoloads são [scripts/Lucide.gd](scripts/Lucide.gd), [scripts/GameState.gd](scripts/GameState.gd), [scripts/QuarterManager.gd](scripts/QuarterManager.gd) e [scripts/BalanceConfig.gd](scripts/BalanceConfig.gd).

## Testes

O projeto tem uma cena de testes headless que cobre o MetaShop compartilhado, o layout da Skill Tree, os geradores matemáticos, a validação de respostas, o pipeline de dano, o desbloqueio de quadrantes e a cena principal:

```sh
godot --headless --path cartesian-survivors res://tests/test_runner.tscn
```

A cena sai com código `0` quando tudo passa e `1` quando há falhas.

### Conhecimento infinito para testes

Ao rodar pelo editor, o MetaShop entra em modo de teste com conhecimento infinito (a HUD mostra o ícone de infinito e as compras não descontam nada). Para controlar manualmente:

- **F9** dentro da árvore de habilidades alterna o modo;
- `--infinite-knowledge` (ou `--test-knowledge`) liga o modo;
- `--no-infinite-knowledge` desliga mesmo quando aberto pelo editor;
- `CARTESIAN_INFINITE_KNOWLEDGE=1` liga pelo ambiente;
- **Esc** fecha a árvore.

O modo não altera o valor salvo de conhecimento; ele apenas ignora o custo, e os pré-requisitos continuam valendo.

### Interface, ícones e referências matemáticas

- Os ícones vêm da fonte [Lucide](https://lucide.dev) (`assets/Fonts/lucide.ttf`), combinada com a JetBrains Mono como fonte global em [scripts/Lucide.gd](scripts/Lucide.gd). A fonte é registrada no tema padrão do ThemeDB para controles de texto (`Label`, `Button` etc.), então rótulos estáticos das cenas e conteúdos em `CanvasLayer` também recebem o fallback. Use `Icons.with("brain", "texto")` para montar rótulos com ícone.
- A árvore de habilidades flui **de cima para baixo**, em cinco linhas de progressão, e o painel de fundo é opaco.
- Cada nó exibe uma referência matemática: Fibonacci, Newton, Leibniz, Riemann, Cauchy, Weierstrass, Noether, Mandelbrot, Pitágoras, Cayley, Euclides, Descartes, Arquimedes, Pascal, Fermat e Euler.

## Controles

| Ação | Controle |
|---|---|
| Mover | **WASD** ou **setas** |
| Interagir com baú/estação próxima | **E** |
| Pausar/retomar | **Esc** durante a partida |
| Alternar tela cheia | **F11** |
| Aproximar/afastar a câmera | **Roda do mouse** |

Os ataques são automáticos; não há botão de ataque manual descrito nos controles atuais.

---

README descritivo baseado nos scripts, cenas e configurações presentes no projeto. Como o jogo pode mudar, confira os arquivos-fonte se houver divergência com uma versão executável.