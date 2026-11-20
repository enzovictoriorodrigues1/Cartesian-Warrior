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
- Ao subir de nível, escolha uma melhoria. A partida pausa enquanto a tela de escolhas está aberta.
- Procure chefes e minibosses para obter recompensas e avançar pelos quadrantes.
- Pressione **E** perto de uma estação ou baú para interagir. Estações iniciam desafios matemáticos; baús podem ser mimics.

## Personagens

| Personagem | Arma inicial | Vida | Velocidade | Raio de coleta |
|---|---|---:|---:|---:|
| **Euler (P1)** | Lápis HD | 100 | 320 | 140 |
| **Descartes (P2)** | Compasso | 85 | 360 | 180 |

Euler é apresentado como opção equilibrada. Descartes começa com menos vida, mas tem maior velocidade e alcance de coleta. Os valores vêm da configuração atual do menu e do estado do jogo.

## Combate e progressão

### Inimigos

Os inimigos são formas geométricas com atributos diferentes: quadrados, triângulos, losangos e polígonos maiores. Há variantes de miniboss e boss, mais resistentes e perigosas. A configuração atual cria minibosses a cada **180 segundos**, bosses a cada **300 segundos** e limita a quantidade de inimigos ativos a **45**.

Ao serem derrotados, inimigos deixam gemas de XP: **1** para inimigo comum, **4** para miniboss e **9** para boss. Também podem deixar um item matemático especial: a probabilidade configurada é **3%**, com um dos efeitos — cura, XP e atração das gemas existentes, ou eliminação dos inimigos presentes.

### Experiência e melhorias

A XP enche a barra de experiência. Cada nível exige mais XP que o anterior. Ao avançar, o jogador recebe escolhas de armas e melhorias passivas. A partida é pausada durante a seleção.

## Quadrantes e chefes

O mundo é dividido pelos eixos em quatro regiões associadas a conteúdos matemáticos:

1. **Q1 — Funções** (x positivo, y negativo ou zero)
2. **Q2 — Limites** (x negativo, y negativo ou zero)
3. **Q3 — Derivadas** (x e y negativos)
4. **Q4 — Integrais** (x positivo, y positivo)

O jogo começa com Q1 desbloqueado. O HUD indica o quadrante da posição atual e quais permanecem bloqueados. Derrotar um boss libera o próximo quadrante, em sequência. **Na implementação atual, o personagem não é fisicamente impedido de entrar em quadrantes bloqueados**: o bloqueio é indicado na interface e a progressão é registrada ao derrotar bosses.

## Baús e estações matemáticas

- Baús de recompensa **não aparecem no início**: cada miniboss derrotado gera um baú em sua posição.
- Cada miniboss concede uma autorização para abrir um baú; essa autorização é consumida na abertura.
- Pressione **E** a até **72 unidades** do objeto interativo.
- Um em cada cinco baús pode ser um mimic. Um baú comum concede um ponto de habilidade; mimics iniciam um desafio.
- Quatro estações matemáticas pelo mapa cobrem coordenadas, Pitágoras, progressão e sistemas. Interagir inicia o desafio correspondente.

## Armas, passivas e melhorias

### Armas

- **Lápis** — ataque automático direcionado a inimigos.
- **Compasso** — ataque que orbita/atinge ao redor do personagem.
- **Esquadro**, **Transferidor** e **Régua** — armas adicionais com padrões de ataque e recargas próprios.

### Passivas

- **Constante Pi** — aprimora efeitos associados a armas circulares.
- **Número de Euler** — reduz recargas e afeta armas compatíveis.
- **Pitágoras** — aumenta a velocidade de movimento.

Armas podem evoluir até o nível **8** e passivas até o nível **5**. Vencer o desafio de um mimic concede um bônus temporário de **10×** aos efeitos passivos por **30 segundos**. Os nomes e descrições acima são resumos; os detalhes estão nos scripts do sistema de armas.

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
| [assets/](assets/) | Arte, sprites, ícones e recursos visuais. |
| [shaders/](shaders/) | Shaders usados no cenário e nos efeitos visuais. |

A cena inicial é [scenes/MainMenu.tscn](scenes/MainMenu.tscn) e a partida principal é [scenes/Main.tscn](scenes/Main.tscn). Os autoloads são [scripts/GameState.gd](scripts/GameState.gd) e [scripts/QuarterManager.gd](scripts/QuarterManager.gd).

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