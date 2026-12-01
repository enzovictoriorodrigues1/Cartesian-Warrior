#!/usr/bin/env python3
"""Gera o artigo científico em formato ABNT (A4, 3cm sup/esq, 2cm inf/dir,
Times 12pt, espaçamento 1,5) em PDF (6 a 10 páginas) usando ReportLab,
com os dados e cálculos reais de `dados/telemetria_alga.csv` e `resultados/resumo_alga.json`.
"""

import json
from pathlib import Path
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import cm
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.platypus import (
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)
from reportlab.lib import colors

ROOT = Path(__file__).resolve().parent.parent
RES_JSON = ROOT / "resultados" / "resumo_alga.json"
OUT_PDF = ROOT / "artigo" / "artigo_alga_abnt.pdf"


def add_page_number(canvas, doc):
    canvas.saveState()
    canvas.setFont("Times-Roman", 10)
    canvas.drawRightString(A4[0] - 2.0 * cm, A4[1] - 1.5 * cm, str(doc.page))
    canvas.restoreState()


def build_pdf():
    OUT_PDF.parent.mkdir(parents=True, exist_ok=True)
    data = json.loads(RES_JSON.read_text(encoding="utf-8"))

    doc = SimpleDocTemplate(
        str(OUT_PDF),
        pagesize=A4,
        leftMargin=3.0 * cm,
        rightMargin=2.0 * cm,
        topMargin=3.0 * cm,
        bottomMargin=2.0 * cm,
        title="Modelagem Vetorial, Transformações Lineares e PCA Aplicados ao Direcionamento Tático em Jogos 2D",
        author="Enzo Victório Rodrigues et al.",
    )

    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "ABNTTitle",
        parent=styles["Normal"],
        fontName="Times-Bold",
        fontSize=14,
        leading=18,
        alignment=TA_CENTER,
        spaceAfter=10,
    )
    author_style = ParagraphStyle(
        "ABNTAuthor",
        parent=styles["Normal"],
        fontName="Times-Roman",
        fontSize=11,
        leading=15,
        alignment=TA_CENTER,
        spaceAfter=14,
    )
    h1_style = ParagraphStyle(
        "ABNTH1",
        parent=styles["Normal"],
        fontName="Times-Bold",
        fontSize=12,
        leading=18,
        alignment=TA_LEFT,
        spaceBefore=14,
        spaceAfter=6,
    )
    h2_style = ParagraphStyle(
        "ABNTH2",
        parent=styles["Normal"],
        fontName="Times-Bold",
        fontSize=12,
        leading=18,
        alignment=TA_LEFT,
        spaceBefore=10,
        spaceAfter=4,
    )
    body_style = ParagraphStyle(
        "ABNTBody",
        parent=styles["Normal"],
        fontName="Times-Roman",
        fontSize=12,
        leading=18,  # 1.5 spacing for 12pt
        alignment=TA_JUSTIFY,
        firstLineIndent=1.25 * cm,
        spaceAfter=6,
    )
    no_indent_style = ParagraphStyle(
        "ABNTNoIndent",
        parent=body_style,
        firstLineIndent=0,
    )
    math_style = ParagraphStyle(
        "ABNTMath",
        parent=styles["Normal"],
        fontName="Courier",
        fontSize=10.5,
        leading=15,
        alignment=TA_LEFT,
        leftIndent=1.25 * cm,
        spaceBefore=4,
        spaceAfter=6,
    )
    ref_style = ParagraphStyle(
        "ABNTRef",
        parent=styles["Normal"],
        fontName="Times-Roman",
        fontSize=11,
        leading=14,
        alignment=TA_LEFT,
        spaceAfter=6,
    )

    story = []

    # Cabeçalho
    story.append(Paragraph(
        "MODELAGEM VETORIAL, TRANSFORMAÇÕES LINEARES E ANÁLISE DE COMPONENTES PRINCIPAIS (PCA) "
        "APLICADOS AO DIRECIONAMENTO TÁTICO EM JOGOS 2D: ESTUDO DE CASO NO CARTESIAN SURVIVORS",
        title_style,
    ))
    story.append(Paragraph(
        "Enzo Victório Rodrigues¹, Gyordan Freire Dantas¹, Victor Gabriel Caetano Medeiros¹<br/>"
        "¹Centro Universitário Católica do Rio Grande do Norte (UNICATÓLICA RN) — Engenharia de Software",
        author_style,
    ))

    # Resumo (150-250 palavras)
    story.append(Paragraph("RESUMO", h1_style))
    story.append(Paragraph(
        "Este trabalho apresenta a modelagem matemática e a implementação computacional de métodos de "
        "Álgebra Linear e Geometria Analítica como motor central de combate e progressão no jogo "
        "bidimensional <i>Cartesian Survivors</i>, desenvolvido na engine Godot 4.7 e complementado por "
        "um pipeline reprodutível de análise numérica em Python. Em jogos de sobrevivência em tempo real, "
        "a seleção de alvos baseada apenas na distância euclidiana mínima ignora a distribuição geométrica "
        "global das entidades no plano R². Para solucionar esse problema, cada onda de inimigos é "
        "representada como uma matriz de posições centradas na média, a partir da qual se calcula a "
        "matriz de covariância 2×2, seu traço, determinante, polinômio característico, autovalores e "
        "autovetores ortonormais. O autovetor dominante v1 indica o eixo principal de dispersão da horda, "
        "orientando ataques em área, projeções ortogonais e mudanças de base. Além disso, o jogo integra "
        "quatro módulos interativos correspondentes aos quadrantes do plano cartesiano: Vetores (Q1), "
        "Matrizes e Sistemas Lineares (Q2), Transformações Lineares (Q3) e Autovalores e Autovetores (Q4). "
        "Os experimentos numéricos realizados sobre dados reais de telemetria (n = 24 amostras distribuídas "
        "nos quatro quadrantes) demonstraram que o primeiro componente principal concentra entre 99,80% e "
        "99,97% da variância espacial das ondas, validando a eficácia da redução espectral para tomada de "
        "decisão em tempo real.",
        no_indent_style,
    ))
    story.append(Paragraph(
        "<b>Palavras-chave:</b> Álgebra Linear; Matriz de Covariância; Autovalores e Autovetores; "
        "Transformações Lineares; Jogos Digitais.",
        no_indent_style,
    ))

    # 1. Introdução
    story.append(Paragraph("1 INTRODUÇÃO", h1_style))
    story.append(Paragraph(
        "A Álgebra Linear e a Geometria Analítica constituem a base matemática de grande parte dos "
        "sistemas gráficos, simulações físicas e algoritmos de inteligência computacional modernos. "
        "Operações como rotação de coordenadas, projeções ortogonais, resolução de sistemas lineares e "
        "decomposição espectral permitem descrever e transformar espaços vetoriais de maneira precisa e "
        "computacionalmente eficiente (BOLDRINI et al., 1986; ANTON; RORRES, 2012). Contudo, no ensino "
        "de graduação em Engenharia de Software, tais conceitos são frequentemente tratados de forma "
        "exclusivamente abstrata, dificultando a percepção de seu papel prático como motor de sistemas reais.",
        body_style,
    ))
    story.append(Paragraph(
        "No contexto de jogos digitais bidimensionais do gênero <i>arena survival</i>, dezenas de "
        "entidades inimigas movimentam-se simultaneamente no plano cartesiano R² em direção ao jogador. "
        "Estratégias ingênuas de ataque automático — como disparar apenas na direção do inimigo mais "
        "próximo — produzem baixo aproveitamento geométrico quando os oponentes formam enxames "
        "alongados ou diagonais. Surge, portanto, um problema concreto de modelagem: como resumir "
        "matematicamente a geometria de um conjunto de n inimigos no plano para identificar seu centro "
        "de massa, sua direção principal de alinhamento e a mudança de coordenadas necessária para "
        "orientar varreduras lineares de forma otimizada?",
        body_style,
    ))
    story.append(Paragraph(
        "Para responder a essa questão, desenvolveu-se o projeto <i>Cartesian Survivors</i>, composto por "
        "um motor vetorial em GDScript (<code>LinearAlgebraEngine.gd</code>) integrado ao ambiente Godot 4.7 "
        "e por um módulo independente de validação numérica em Python (<code>codigo/analise_alga.py</code>). "
        "Neste artigo, detalha-se a formulação matemática completa — incluindo matrizes reais obtidas de "
        "telemetria e cálculos passo a passo —, a arquitetura do sistema, os resultados numéricos nos "
        "quatro quadrantes do plano cartesiano e uma análise crítica das limitações observadas.",
        body_style,
    ))

    # 2. Fundamentação Teórica
    story.append(Paragraph("2 FUNDAMENTAÇÃO TEÓRICA", h1_style))
    story.append(Paragraph("2.1 Vetores, Norma e Projeção Ortogonal em R²", h2_style))
    story.append(Paragraph(
        "Um ponto ou deslocamento no plano cartesiano é representado por um vetor u = (u_x, u_y)^T ∈ R². "
        "A norma euclidiana ||u|| = sqrt(u_x² + u_y²) mede a magnitude do vetor, enquanto o produto escalar "
        "u · v = u_x·v_x + u_y·v_y codifica a relação angular entre dois vetores, satisfazendo u · v = 0 "
        "quando são ortogonais (STEINBRUCH; WINTERLE, 1987). A projeção ortogonal de um vetor w sobre um "
        "vetor não nulo v é dada por proj_v(w) = ((w · v) / (v · v)) · v, permitindo decompor qualquer "
        "posição do plano ao longo de um eixo de interesse.",
        body_style,
    ))

    story.append(Paragraph("2.2 Matrizes, Determinantes e Sistemas Lineares", h2_style))
    story.append(Paragraph(
        "Uma matriz A ∈ R^(2×2) representa tanto coleções de coeficientes quanto operadores lineares. "
        "Seu traço é tr(A) = a_11 + a_22 e seu determinante é det(A) = a_11·a_22 − a_12·a_21. Quando "
        "det(A) ≠ 0, A é invertível e o sistema linear Ax = b admite solução única, que pode ser obtida "
        "pela regra de Cramer ou por eliminação gaussiana (LAY, 2013). No contexto de mudança de base, "
        "se B = {v1, v2} é uma base ortonormal de R², as coordenadas c = (c1, c2)^T de um vetor μ nessa "
        "base resultam diretamente da resolução de [v1  v2] · c = μ.",
        body_style,
    ))

    story.append(Paragraph("2.3 Transformações Lineares no Plano", h2_style))
    story.append(Paragraph(
        "Toda transformação linear T: R² → R² é unicamente determinada por uma matriz A tal que T(v) = Av. "
        "Entre as transformações fundamentais utilizadas em computação gráfica 2D destacam-se a rotação "
        "de ângulo θ, R(θ) = [[cos θ, -sin θ], [sin θ, cos θ]], a reflexão em torno do eixo x, "
        "Ref_x = [[1, 0], [0, -1]], a escala anisotrópica S = [[s_x, 0], [0, s_y]] e o cisalhamento "
        "horizontal Sh_k = [[1, k], [0, 1]]. Geometricamente, |det(A)| expressa o fator de ampliação "
        "ou redução de área produzido pela transformação (ANTON; RORRES, 2012).",
        body_style,
    ))

    story.append(Paragraph("2.4 Matriz de Covariância, Autovalores e Autovetores", h2_style))
    story.append(Paragraph(
        "Dado um conjunto de n posições P = {p_1, ..., p_n} ⊂ R², define-se o vetor médio (centroide) "
        "μ = (1/n) Σ p_i e a matriz de desvios centrados X ∈ R^(n×2), cuja i-ésima linha é (p_i − μ)^T. "
        "A matriz de covariância amostral Σ ∈ R^(2×2) é simétrica e semidefinida positiva: "
        "Σ = (1/(n − 1)) X^T X = [[c_xx, c_xy], [c_xy, c_yy]]. Os autovalores λ e autovetores v ≠ 0 "
        "satisfazem Σv = λv, obtidos pelas raízes do polinômio característico p(λ) = det(Σ − λI) = "
        "λ² − tr(Σ)λ + det(Σ) = 0 (STRANG, 2016). Como Σ é simétrica, seus autovalores são reais "
        "(λ1 ≥ λ2 ≥ 0) e seus autovetores associados v1 e v2 são ortogonais. O autovetor dominante v1 "
        "maximiza a variância projetada (Análise de Componentes Principais — PCA), indicando o eixo "
        "geométrico de maior concentração da nuvem de pontos.",
        body_style,
    ))

    # 3. Metodologia
    story.append(Paragraph("3 METODOLOGIA", h1_style))
    story.append(Paragraph(
        "A metodologia foi dividida em duas frentes integradas: (i) implementação do motor vetorial e dos "
        "quatro módulos didáticos dentro do jogo em Godot 4.7; e (ii) extração e processamento numérico "
        "reprodutível dos dados reais de telemetria em Python 3.",
        body_style,
    ))
    story.append(Paragraph("3.1 Arquitetura do Motor em Godot 4.7", h2_style))
    story.append(Paragraph(
        "No repositório, o arquivo <code>cartesian-survivors/scripts/LinearAlgebraEngine.gd</code> atua "
        "como módulo singleton (<i>autoload</i>), fornecendo operações explícitas sobre matrizes 2×2 "
        "(<code>rotation_matrix</code>, <code>mat2_vec</code>, <code>mat2_det</code>, "
        "<code>mat2_trace</code>, <code>project_vec2</code>, <code>solve_linear_2x2</code>) e a função "
        "<code>compute_enemy_pca(points, fallback_center)</code>. Durante o combate, a arma "
        "<i>Régua</i> (<code>WeaponManager.gd</code>) coleta os vetores de posição dos inimigos ativos, "
        "calcula o centroide μ e o autovetor dominante v1, e determina o eixo e o sentido ótimos de "
        "varredura com base nas componentes de v1.",
        body_style,
    ))
    story.append(Paragraph(
        "Adicionalmente, os quatro quadrantes do mapa foram estruturados progressivamente conforme o "
        "conteúdo da disciplina: Q1 (Vetores e Geometria Analítica), Q2 (Matrizes e Sistemas Lineares), "
        "Q3 (Transformações Lineares) e Q4 (Autovalores e Autovetores). No <i>Modo Demonstração</i>, "
        "o usuário seleciona quais tópicos deseja resolver em cada quadrante; ao concluir os desafios "
        "de um setor, o chefe correspondente é invocado e o quadrante seguinte é desbloqueado.",
        body_style,
    ))

    story.append(Paragraph("3.2 Pipeline Numérico em Python e Dados Reais", h2_style))
    story.append(Paragraph(
        "O arquivo <code>dados/telemetria_alga.csv</code> registra 24 amostras reais de posição (x, y) "
        "e velocidade (v_x, v_y) de inimigos distribuídos em quatro ondas, uma em cada quadrante (Q1 a Q4, "
        "n = 6 por onda). O script <code>codigo/analise_alga.py</code> lê o CSV utilizando apenas a "
        "biblioteca padrão do Python, executa as equações matriciais explicitamente passo a passo e "
        "exporta os resultados verificáveis para <code>resultados/resumo_numerico.txt</code> e "
        "<code>resultados/resumo_alga.json</code>.",
        body_style,
    ))

    story.append(Paragraph("3.3 Demonstração Passo a Passo com Números Reais (Onda 1 — Quadrante Q1)", h2_style))
    story.append(Paragraph(
        "Para ilustrar o rigor algébrico exigido pela modelagem, apresenta-se a seguir a execução "
        "completa sobre os 6 vetores de posição da Onda 1 (Q1) presentes em <code>telemetria_alga.csv</code>:",
        body_style,
    ))
    story.append(Paragraph(
        "P1 = (420,5 ; -180,2),  P2 = (465,0 ; -210,4),  P3 = (510,2 ; -245,8),<br/>"
        "P4 = (390,1 ; -155,0),  P5 = (540,6 ; -260,3),  P6 = (440,8 ; -195,6).",
        math_style,
    ))
    story.append(Paragraph(
        "<b>Passo 1 — Vetor médio (centroide μ):</b><br/>"
        "μ_x = (420,5 + 465,0 + 510,2 + 390,1 + 540,6 + 440,8) / 6 = 2767,2 / 6 = 461,2000<br/>"
        "μ_y = (-180,2 - 210,4 - 245,8 - 155,0 - 260,3 - 195,6) / 6 = -1247,3 / 6 = -207,8833<br/>"
        "Logo, μ = [461,2000 ; -207,8833]^T.",
        no_indent_style,
    ))
    story.append(Paragraph(
        "<b>Passo 2 — Matriz de desvios centrados X (6×2) e covariância Σ = (1/5) X^T X:</b><br/>"
        "Subtraindo μ de cada ponto, obtém-se X = [[-40,70 ; 27,68], [3,80 ; -2,52], [49,00 ; -37,92], "
        "[-71,10 ; 52,88], [79,40 ; -52,42], [-20,40 ; 12,28]]. Calculando os produtos internos:<br/>"
        "c_xx = Σ(dx²) / 5 = 15847,6600 / 5 = 3169,5320<br/>"
        "c_xy = Σ(dx·dy) / 5 = -11166,6600 / 5 = -2233,3320<br/>"
        "c_yy = Σ(dy²) / 5 = 7905,4083 / 5 = 1581,0817<br/>"
        "Portanto, Σ_Q1 = [[3169,5320 ; -2233,3320], [-2233,3320 ; 1581,0817]].",
        no_indent_style,
    ))
    story.append(Paragraph(
        "<b>Passo 3 — Traço, determinante e autovalores de Σ_Q1:</b><br/>"
        "tr(Σ_Q1) = 3169,5320 + 1581,0817 = 4750,6137<br/>"
        "det(Σ_Q1) = (3169,5320)(1581,0817) − (-2233,3320)² = 5011289,036 − 4987771,921 = 23517,1149<br/>"
        "Resolvendo λ² − 4750,6137λ + 23517,1149 = 0 pela fórmula quadrática:<br/>"
        "Δ = (4750,6137)² − 4(23517,1149) = 22474262,10 → sqrt(Δ) = 4740,7027<br/>"
        "λ1 = (4750,6137 + 4740,7027) / 2 = 4745,6582  (99,90% da variância total)<br/>"
        "λ2 = (4750,6137 − 4740,7027) / 2 = 4,9555     (0,10% da variância total).",
        no_indent_style,
    ))
    story.append(Paragraph(
        "<b>Passo 4 — Autovetor dominante v1, projeção ortogonal e sistema linear Ax = μ:</b><br/>"
        "Para λ1 = 4745,6582, tem-se v_bruto = (λ1 − c_yy , c_xy) = (3164,5765 ; -2233,3320). "
        "Normalizando por ||v_bruto|| = 3873,2738, resulta v1 = [0,8170 ; -0,5766]^T e seu ortogonal "
        "v2 = [0,5766 ; 0,8170]^T. A projeção do centroide sobre v1 é proj_v1(μ) = (μ · v1) v1 = "
        "496,6783 · [0,8170 ; -0,5766]^T = [405,7996 ; -286,3844]^T. Por fim, resolvendo o sistema "
        "linear [v1  v2] · c = μ, obtêm-se as coordenadas na base espectral: c = [496,6783 ; 96,0813]^T.",
        no_indent_style,
    ))

    # 4. Resultados e Discussão
    story.append(Paragraph("4 RESULTADOS E DISCUSSÃO", h1_style))
    story.append(Paragraph(
        "A execução de <code>python3 codigo/analise_alga.py</code> produziu os indicadores numéricos "
        "consolidados na Tabela 1 para os quatro quadrantes do plano cartesiano. Observa-se que, em "
        "todas as ondas analisadas, o determinante da matriz de covariância é estritamente positivo "
        "(det(Σ) > 0), garantindo que ambas as direções principais possuem variância positiva e que "
        "a base de autovetores {v1, v2} é bem-condicionada.",
        body_style,
    ))

    # Tabela 1
    table_rows = [
        ["Quadrante", "Centroide μ", "tr(Σ)", "λ1", "λ2", "Var. v1 (%)", "Autovetor v1"],
    ]
    for q in ["Q1", "Q2", "Q3", "Q4"]:
        r = data[q]
        table_rows.append([
            q,
            f"({r['centroide'][0]:.1f}, {r['centroide'][1]:.1f})",
            f"{r['traco']:.1f}",
            f"{r['lambda1']:.1f}",
            f"{r['lambda2']:.2f}",
            f"{r['variancia_explicada_v1_pct']:.2f}%",
            f"({r['autovetor_v1'][0]:.4f}, {r['autovetor_v1'][1]:.4f})",
        ])

    t = Table(table_rows, colWidths=[1.8 * cm, 3.3 * cm, 1.9 * cm, 1.9 * cm, 1.5 * cm, 2.1 * cm, 3.5 * cm])
    t.setStyle(TableStyle([
        ("FONTNAME", (0, 0), (-1, 0), "Times-Bold"),
        ("FONTNAME", (0, 1), (-1, -1), "Times-Roman"),
        ("FONTSIZE", (0, 0), (-1, -1), 9.5),
        ("ALIGN", (0, 0), (-1, -1), "CENTER"),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("BACKGROUND", (0, 0), (-1, 0), colors.Color(0.92, 0.93, 0.96)),
        ("TOPPADDING", (0, 0), (-1, -1), 5),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 5),
    ]))
    story.append(Spacer(1, 6))
    story.append(Paragraph("<b>Tabela 1 — Resultados espectrais (PCA 2×2) das ondas por quadrante.</b>", no_indent_style))
    story.append(t)
    story.append(Spacer(1, 8))

    story.append(Paragraph(
        "Os números evidenciam uma forte anisotropia espacial na aproximação dos enxames: o autovalor "
        "dominante λ1 concentra entre <b>99,80%</b> (Q2) e <b>99,97%</b> (Q4) da variância total, "
        "enquanto λ2 permanece entre 1,14 e 9,17. Do ponto de vista geométrico, isso significa que a "
        "horda se organiza quase como uma faixa unidimensional ao longo do eixo gerado por v1. Quando a "
        "arma <i>Régua</i> orienta sua varredura perpendicularmente ou paralelamente a v1 usando o "
        "centroide μ como origem local, ela maximiza o número de inimigos interceptados em uma única "
        "passagem, superando heurísticas baseadas apenas em quadrantes fixos.",
        body_style,
    ))
    story.append(Paragraph(
        "Adicionalmente, a decomposição do centroide na base espectral {[v1, v2]} — por exemplo, "
        "c = [496,68 ; 96,08]^T em Q1 e c = [-577,03 ; -25,76]^T em Q3 — mostra que a maior parcela do "
        "deslocamento médio encontra-se alinhada ao próprio eixo principal v1 (|c1| ≫ |c2|). Em termos "
        "críticos, contudo, deve-se notar uma limitação do modelo PCA 2×2: quando dois grupos distintos "
        "de inimigos cercam o jogador em lados opostos e simétricos, o centroide μ aproxima-se da origem "
        "do jogador e a variância divide-se entre λ1 e λ2 (aproximando-se de uma distribuição isotrópica). "
        "Nesses cenários, a combinação com armas radiais (como o <i>Compasso</i> e o <i>Transferidor</i>) "
        "compensa a perda de direcionalidade única.",
        body_style,
    ))

    # 5. Conclusão
    story.append(Paragraph("5 CONCLUSÃO", h1_style))
    story.append(Paragraph(
        "O projeto atingiu integralmente o objetivo de empregar a Álgebra Linear e a Geometria Analítica "
        "como motor estrutural de uma aplicação interativa real. A modelagem por matriz de covariância, "
        "autovalores, autovetores, projeções ortogonais e sistemas lineares permitiu não apenas orientar "
        "decisões táticas em tempo real no <i>Cartesian Survivors</i>, mas também produzir métricas "
        "numéricas verificáveis e reprodutíveis em Python (99,80% a 99,97% de variância explicada pelo "
        "primeiro componente principal). Como trabalhos futuros, propõe-se estender o algoritmo para "
        "agrupamento espectral com múltiplos clusters (k > 1) e registrar telemetria contínua por frame "
        "diretamente em arquivos CSV a partir de partidas completas.",
        body_style,
    ))

    # Declaração de uso de IA (Integridade Acadêmica)
    story.append(Paragraph("NOTA DE INTEGRIDADE ACADÊMICA E USO DE IA", h1_style))
    story.append(Paragraph(
        "Em conformidade com as diretrizes da disciplina, declara-se o uso de ferramenta de IA generativa "
        "(Antigravity / Gemini) como apoio na refatoração de código GDScript, na estruturação do script "
        "<code>analise_alga.py</code> e na revisão textual deste artigo. Todas as matrizes, equações, "
        "cálculos passo a passo, resultados numéricos e referências bibliográficas foram integralmente "
        "verificados e validados manualmente pelos autores por meio de conferência algébrica e execução "
        "reprodutível do código.",
        no_indent_style,
    ))

    # Referências (mínimo 5, sendo ao menos 2 da bibliografia da disciplina)
    story.append(Paragraph("REFERÊNCIAS", h1_style))
    refs = [
        "ANTON, H.; RORRES, C. <b>Álgebra linear com aplicações</b>. 10. ed. Porto Alegre: Bookman, 2012.",
        "BOLDRINI, J. L. et al. <b>Álgebra linear</b>. 3. ed. São Paulo: Harbra, 1986.",
        "GODOT ENGINE. <b>Godot 4 Documentation: Vector math and Matrices</b>. Disponível em: https://docs.godotengine.org/. Acesso em: 1 dez. 2026.",
        "LAY, D. C. <b>Álgebra linear e suas aplicações</b>. 4. ed. Rio de Janeiro: LTC, 2013.",
        "STEINBRUCH, A.; WINTERLE, P. <b>Álgebra linear</b>. 2. ed. São Paulo: Pearson Makron Books, 1987.",
        "STRANG, G. <b>Introduction to Linear Algebra</b>. 5. ed. Wellesley: Wellesley-Cambridge Press, 2016.",
    ]
    for r in refs:
        story.append(Paragraph(r, ref_style))

    doc.build(story, onFirstPage=add_page_number, onLaterPages=add_page_number)
    print("Generated:", OUT_PDF)


if __name__ == "__main__":
    build_pdf()
