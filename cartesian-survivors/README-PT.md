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

---

## Projeto Final de CDI — AP2 (UNICATÓLICA RN | Engenharia de Software | 2026.2)

### 1. Problema, Objetivos e Integrantes
- **Problema:** Estudantes de Cálculo Diferencial e Integral (CDI) frequentemente têm dificuldade em conectar manipulações algébricas (funções, limites, derivadas e integrais) com sua representação visual no plano cartesiano.
- **Objetivo:** Gamificar a resolução de problemas das Aulas 1 a 4 dentro de um jogo de sobrevivência 2D (*Cartesian Survivors*), no qual cada quadrante do plano cartesiano representa um módulo de CDI. Resolver desafios nas estações matemáticas e baús mímicos exibe o gráfico em tempo real (`FunctionGraph.gd`), renderiza equações em LaTeX (`MathLatexView.gd`) e concede recompensas de combate/progressão.
- **Integrantes:** Enzo Victório Rodrigues *(adicione os demais integrantes do grupo, se houver)*.
- **Tecnologia e Arquitetura:** Godot 4.7 (GDScript), tema visual em plano cartesiano (`shaders/cartesian_grid.gdshader`), renderização de equações LaTeX em `CanvasItem` (`scripts/MathLatex.gd`, `scripts/MathLatexView.gd`), plotagem dinâmica de curvas e áreas (`scripts/FunctionGraph.gd`), gerenciador de desafios (`scripts/MimicChallenge.gd`), progressão por quadrantes (`scripts/QuarterManager.gd`) e árvore de habilidades persistente (`scripts/SkillTree.gd`, `scripts/MetaShop.gd`).

### 2. Conteúdo Matemático — Os Quatro Módulos

#### Aula 1 — Funções (Q1)
Implementado em `_generate_function_problem()` ([scripts/MimicChallenge.gd](scripts/MimicChallenge.gd)) e plotado em [scripts/FunctionGraph.gd](scripts/FunctionGraph.gd), com identificação de **tipo, domínio, imagem, entradas/saídas e gráfico**:
- **Constante** (`f(x) = c`, Domínio: `ℝ`, Imagem: `{c}`) — ex.: `f(x) = 4`, para `x = -2 → f(-2) = 4`.
- **Afim** (`f(x) = ax + b`, Domínio: `ℝ`, Imagem: `ℝ`) — ex.: `f(x) = 2x - 3`, para `x = 0 → -3`, `x = 4 → 5`.
- **Quadrática** (`f(x) = ax² + bx + c`, Domínio: `ℝ`, Imagem: `[y_min, +∞)` quando `a > 0`) — ex.: `f(x) = x² - 4x + 5`, vértice em `x = 2`, mínimo `f(2) = 1`.
- **Modular** (`f(x) = |x - h| + k`, Domínio: `ℝ`, Imagem: `[k, +∞)`) — ex.: `f(x) = |x - 2| + 1`, para `x = -1 → f(-1) = 4`.
- **Exponencial** (`f(x) = b^x`, Domínio: `ℝ`, Imagem: `(0, +∞)`) — ex.: `f(x) = 2^x`, para `x = 3 → f(3) = 8`.
- **Logarítmica** (`f(x) = log₂(x - h)`, Domínio: `x > h`, Imagem: `ℝ`) — ex.: `f(x) = log₂(x - 1)`, para `x = 5 → log₂(4) = 2`.
- **Trigonométrica** (`f(x) = a·sin(x)` ou `a·cos(x)`, Domínio: `ℝ`, Imagem: `[-a, a]`) — ex.: `f(x) = 3·cos(x)`, para `x = π → -3`.
- **Racional, Raiz e Composição:** Domínio de `1/(x - a)` (`ℝ \ {a}`), `√(x - a)` (`x ≥ a`), `1/√(x - a)` (`x > a`) e `f(g(x))`.
- **Interpretação no projeto:** O jogador explora o próprio plano `(x, y)` e usa os gráficos e domínios para desbloquear pontos de habilidade no Q1.

#### Aula 2 — Limites (Q2)
Implementado em `_generate_limit_problem()` ([scripts/MimicChallenge.gd](scripts/MimicChallenge.gd)):
- **Indeterminações `0/0` e fatoração:** `lim_{x→a} (x² - a²)/(x - a) = 2a`, `lim_{x→a} (x³ - a³)/(x - a) = 3a²` e `lim_{x→a} (x² + bx - a(a+b))/(x - a) = 2a + b`.
- **Racionalização e limite fundamental trigonométrico:** `lim_{x→0} (√(x + a) - √a)/x = 1/(2√a)` e `lim_{x→0} sin(ax)/x = a`.
- **Limites no infinito:** `lim_{x→∞} P(x)/Q(x)` comparando graus (`0`, `∞`, ou razão dos coeficientes líderes).
- **Casos de inexistência:** `lim_{x→a} (x² + bx + c)/(x - a)` quando o numerador não se anula em `a` → `"não existe (infinito)"`, com assíntota vertical marcada no gráfico.
- **Interpretação no projeto:** Modela o comportamento assintótico e descontinuidades removíveis no gráfico antes do desbloqueio do Q3.

#### Aula 3 — Derivadas (Q3)
Implementado em `_generate_derivative_problem()` ([scripts/MimicChallenge.gd](scripts/MimicChallenge.gd)) com **6 regras distintas**:
1. **Constante:** `f(x) = c → f'(x) = 0`.
2. **Potência:** `f(x) = c·x^n → f'(x) = c·n·x^(n-1)` (ex.: `f(x) = 3x² → f'(2) = 12`).
3. **Soma/Subtração:** `f(x) = ax² + bx + c·x^n → f'(x) = 2ax + b + c·n·x^(n-1)`.
4. **Produto:** `f(x) = (ax)(x² + b) → f'(x) = 3ax² + ab`.
5. **Quociente:** `f(x) = (ax + b)/(x + d) → f'(x) = (ad - b)/(x + d)²` (ex.: `f(x) = (2x + 1)/(x + 1)` em `x = 0 → f'(0) = 1`).
6. **Cadeia:** `f(x) = (mx + k)^n → f'(x) = n·m·(mx + k)^(n-1)`.
- **Interpretação no projeto:** Representa a taxa de variação instantânea da curva no ponto destacado no gráfico.

#### Aula 4 — Integrais (Q4)
Implementado em `_generate_integral_problem()` ([scripts/MimicChallenge.gd](scripts/MimicChallenge.gd)) com **6 regras distintas** (indefinidas e definidas, com sombreamento de área em `FunctionGraph.gd`):
1. **Constante (definida):** `∫_a^b c dx = c(b - a)` (ex.: `∫_1^4 3 dx = 9`).
2. **Potência (indefinida):** `∫ c·x^n dx = (c/(n+1))·x^(n+1)` (ex.: `∫ 3x² dx = x³`).
3. **Soma/Subtração (indefinida):** `∫ (ax² + bx + c) dx = (a/3)x³ + (b/2)x² + cx`.
4. **Exponencial (definida):** `∫_0^{ln(k)} e^x dx = k - 1` (ex.: `∫_0^{ln(4)} e^x dx = 3`).
5. **Trigonométrica (definida):** `∫_0^{π/2} a·cos(x) dx = a` e `∫_0^{π/2} a·sin(x) dx = a`.
6. **Substituição (definida, `u = x + k`):** `∫_0^1 n(x + k)^(n-1) dx = (1 + k)^n - k^n` (ex.: `∫_0^1 2(x + 1) dx = 3`).
7. **TFC e Área sob a curva:** cálculo de `F(b) - F(a)` com área hachurada no gráfico.

### 3. Registro de Prompts de IA e Validação Humana

| Ferramenta | Objetivo | Resumo do Prompt | Resultado e Ajustes | Validação Humana |
|---|---|---|---|---|
| **Antigravity (Gemini)** | Expandir módulos matemáticos para atender à rubrica de CDI (AP2) | *"compare the most updated main with the other remote branch quarter-progression; is this project congruent with the project requirements? implement this and update readme"* | Adicionados tipos de função (constante, afim, modular, exponencial, logarítmica, trigonométrica), regras de derivação (constante, quociente) e regras de integração (constante, exponencial, trigonométrica, substituição) em `MimicChallenge.gd` e `FunctionGraph.gd`, além da atualização de `test_runner.gd`. | Conferência algébrica manual dos geradores e das fórmulas de saída; validação dos casos de teste em `tests/test_runner.gd` e revisão das justificativas matemáticas no README. |
| **Antigravity (Gemini)** | Organizar repositório e documentação | *"pull the main from cartesian survivors and place it on a local branch ending; add everything from the quarter-progression"* | Merge da branch `origin/work/quarter-progression` na branch `ending` preservando Skill Tree, LaTeX, gráficos e testes. | Revisão do histórico de commits e verificação dos arquivos alterados via `git diff`. |

### 4. Banco de Questões Matemáticas (Estações, Baús e Modo Demonstração)

#### Q1 — Funções
1. **Quadrática (`f(x) = ax² + bx + c`):** calcular `f(x)` em um ponto dado. *(Resposta: inteiro)*
2. **Domínio:** `1/(x − a)` *(Resposta: `R \ {a}` ou `x!=a`)*, `√(x − a)` *(Resposta: `x >= a` ou `[a, +inf)`)*, `1/√(x − a)` *(Resposta: `x > a` ou `(a, +inf)`)*.
3. **Composição (`f(g(x))`):** calcular `f(g(x))` para `f ∈ {2x+1, x²-3, 3x}` e `g ∈ {x+2, x-1, 2x}`. *(Resposta: inteiro)*
4. **Imagem (Mínimo):** valor mínimo inteiro de `f(x) = ax² + bx + c` (`a > 0`). *(Resposta: inteiro)*
5. **Constante / Afim:** `f(x) = c` ou `f(x) = ax + b` avaliada em `x`. *(Resposta: inteiro)*
6. **Modular:** `f(x) = |x − h| + k` avaliada em `x`. *(Resposta: inteiro)*
7. **Exponencial:** `f(x) = b^x` (`b ∈ {2, 3}`, `x ∈ {0..3}`). *(Resposta: inteiro)*
8. **Logarítmica:** `f(x) = log₂(x − h)` para potências exatas de 2. *(Resposta: inteiro)*
9. **Trigonométrica:** `f(x) = a·sin(x)` ou `a·cos(x)` em `0`, `π/2` ou `π`. *(Resposta: inteiro)*

#### Q2 — Limites
1. **Ponto finito:** `lim_{x→a} (x²−a²)/(x−a)`, `lim_{x→a} (x³−a³)/(x−a)`, `lim_{x→0} (√(x+a)−√a)/x` *(fração `1/k`)* e `lim_{x→0} sin(ax)/x`.
2. **No infinito:** `lim_{x→∞} P(x)/Q(x)` *(aceita `0`, `∞`/`inf`, ou fração/inteiro)*.
3. **Forma `0/0`:** `lim_{x→a} (x² + bx − a(a+b))/(x − a) = 2a + b`.
4. **Função racional / Inexistência:** `lim_{x→a} (x² + bx + c)/(x − a)` → `2a + b` se `a` for raiz do numerador, ou `não existe` (`∞`, `nao existe`, `inexistente`, `∅`).

#### Q3 — Derivadas
1. **Potência:** `f(x) = c·x^n → f'(x₀)`.
2. **Soma / Diferença:** `f(x) = ax² + bx + c·x^n → f'(x₀)`.
3. **Produto:** `f(x) = (ax)(x² + b) → f'(x₀)`.
4. **Cadeia:** `f(x) = (mx + k)^n → f'(x₀)`.
5. **Constante:** `f(x) = c → f'(x₀) = 0`.
6. **Quociente:** `f(x) = (ax + b)/(x + d) → f'(x₀)` (com `x₀ = -d ± 1`, resultado inteiro exato).

#### Q4 — Integrais
1. **Potência (indefinida):** `∫ c·x^n dx` *(formato: `c/(n+1) x^(n+1)` ou `1/5 x^5`, com `+C` opcional)*.
2. **Soma (indefinida):** `∫ (ax² + bx + c) dx` com coeficientes múltiplos de `3` e `2` para resposta inteira limpa (ex.: `x^3 + 2x^2 + 3x`, com `+C` opcional).
3. **Definida (TFC):** `∫_a^b (ax² + bx + c) dx` *(inteiro ou fração)*.
4. **Área sob a curva:** `∫_0^b ax dx`.
5. **Constante (definida):** `∫_a^b c dx`.
6. **Exponencial (definida):** `∫_0^{ln(k)} e^x dx = k − 1`.
7. **Trigonométrica (definida):** `∫_0^{π/2} a·cos(x) dx = a` ou `∫_0^{π/2} a·sin(x) dx = a`.
8. **Substituição (definida, `u = x + k`):** `∫_0^1 n(x + k)^{n−1} dx = (1 + k)^n − k^n`.

#### Baús Mímicos
- Equações quadráticas fatoráveis (`ax² + bx + c = 0`) com raízes inteiras.