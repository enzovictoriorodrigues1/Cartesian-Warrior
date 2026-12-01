# Álgebra Linear e Geometria Analítica — Cartesian Survivors (Motor PCA & Transformações em $\mathbb{R}^2$)

**Integrantes:**
- Enzo Victório Rodrigues *(adicione os demais integrantes do trio)*

## Sobre o Problema e Resultado Principal
Este projeto aplica **Álgebra Linear e Geometria Analítica (ALGA)** como motor real de combate, direcionamento de armas e desafios interativos em $\mathbb{R}^2$ no jogo *Cartesian Survivors* (Godot 4.7), acompanhado de um pipeline reprodutível em Python sobre dados de telemetria de ondas de inimigos.

Em vez de apenas mirar no inimigo mais próximo, o sistema ([`LinearAlgebraEngine.gd`](cartesian-survivors/scripts/LinearAlgebraEngine.gd)) e o script de análise ([`codigo/analise_alga.py`](codigo/analise_alga.py)) modelam cada onda de inimigos como uma matriz centrada $X \in \mathbb{R}^{n \times 2}$, calculam a matriz de covariância $\Sigma = \frac{1}{n-1} X^T X$, resolvem o polinômio característico $\lambda^2 - \operatorname{tr}(\Sigma)\lambda + \det(\Sigma) = 0$ passo a passo e extraem o **autovetor dominante $\vec{v}_1$** para orientar ataques e projeções ortogonais. Nos dados reais de telemetria (`dados/telemetria_alga.csv`, $n=24$ amostras em 4 quadrantes), o primeiro autovalor $\lambda_1$ explicou entre **99,80% e 99,97%** da variância espacial das ondas (ex.: em Q1, $\lambda_1 = 4745{,}66$ com $\vec{v}_1 = [0{,}817,\; -0{,}5766]$).

## Estrutura do Repositório

```text
.
├── README.md
├── codigo/
│   └── analise_alga.py            # Análise passo a passo (covariância, autovalores, projeção e Ax=b)
├── dados/
│   └── telemetria_alga.csv        # Posições e velocidades reais dos inimigos por quadrante
├── resultados/
│   ├── resumo_numerico.txt        # Tabelas numéricas geradas
│   └── resumo_alga.json           # Saída estruturada para o artigo
└── cartesian-survivors/           # Projeto Godot 4.7 com os 4 módulos de ALGA (Q1–Q4)
```

## Módulos de Álgebra Linear no Jogo (Q1–Q4)
- **Q1 — Vetores e Geometria Analítica:** produto escalar, norma $\|\vec{v}\|$, ortogonalidade ($\vec{u}\cdot\vec{v}=0$) e projeção ortogonal.
- **Q2 — Matrizes e Sistemas Lineares:** determinante $2\times 2$, traço $\operatorname{tr}(A)$, produto $A\vec{v}$ e sistemas $A\vec{x}=\vec{b}$.
- **Q3 — Transformações Lineares:** rotação $R(90^\circ)$, reflexão, escala/área ($|\det(A)|$) e cisalhamento.
- **Q4 — Autovalores e Autovetores:** matrizes diagonais/triangulares, $\lambda_1 + \lambda_2 = \operatorname{tr}(A)$ e equação $A\vec{v} = \lambda\vec{v}$.

## Como Executar

### 1. Análise Numérica (Python)
- **Versão do Python:** Python 3.10+ (usa apenas biblioteca padrão: `csv`, `json`, `math`, `pathlib`; zero dependências externas).
- **Comando exato:**
  ```bash
  python3 codigo/analise_alga.py
  ```
- **Saída:** gera [`resultados/resumo_numerico.txt`](resultados/resumo_numerico.txt) e [`resultados/resumo_alga.json`](resultados/resumo_alga.json) a partir de [`dados/telemetria_alga.csv`](dados/telemetria_alga.csv).

### 2. Aplicação Interativa (Godot 4.7+)
```bash
godot --path cartesian-survivors
```
Ou abra `cartesian-survivors/project.godot` no Godot 4.7+ e pressione **F5**. O **Modo Demonstração** no menu principal permite selecionar individualmente os exercícios de Q1 a Q4.

## Acesso da Professora
- Caso o repositório seja tornado privado, adicione a usuária **`KarlaHaryanna`** em **Settings → Collaborators → Add people**.
