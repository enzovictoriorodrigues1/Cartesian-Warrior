#!/usr/bin/env python3
"""Análise de Álgebra Linear e Geometria Analítica (ALGA) sobre dados de telemetria
do jogo Cartesian Survivors.

Executa passo a passo (sem caixa-preta) para cada quadrante/onda:
1. Vetor médio (centroide) e matriz centrada X
2. Matriz de covariância 2x2: Sigma = (1 / (n - 1)) * X^T X
3. Polinômio característico: lambda^2 - tr(Sigma)*lambda + det(Sigma) = 0
4. Autovalores (lambda1, lambda2), autovetores ortonormais (v1, v2) e razão de variância
5. Projeção ortogonal e sistema linear 2x2 de mira (Ax = b)
"""

import csv
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_PATH = ROOT / "dados" / "telemetria_alga.csv"
OUT_TXT = ROOT / "resultados" / "resumo_numerico.txt"
OUT_JSON = ROOT / "resultados" / "resumo_alga.json"


def load_waves(path: Path) -> dict[str, list[tuple[float, float]]]:
    waves: dict[str, list[tuple[float, float]]] = {}
    with path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            q = row["quadrante"]
            waves.setdefault(q, []).append((float(row["pos_x"]), float(row["pos_y"])))
    return waves


def analyze_wave(points: list[tuple[float, float]]) -> dict:
    n = len(points)
    mx = sum(p[0] for p in points) / n
    my = sum(p[1] for p in points) / n
    centered = [(p[0] - mx, p[1] - my) for p in points]

    cxx = sum(d[0] * d[0] for d in centered) / (n - 1)
    cxy = sum(d[0] * d[1] for d in centered) / (n - 1)
    cyy = sum(d[1] * d[1] for d in centered) / (n - 1)

    tr = cxx + cyy
    det = cxx * cyy - cxy * cxy
    disc = max(0.0, tr * tr - 4.0 * det)
    lambda1 = 0.5 * (tr + math.sqrt(disc))
    lambda2 = 0.5 * (tr - math.sqrt(disc))

    if abs(cxy) > 1e-9:
        vx, vy = lambda1 - cyy, cxy
    elif cxx >= cyy:
        vx, vy = 1.0, 0.0
    else:
        vx, vy = 0.0, 1.0
    norm = math.hypot(vx, vy)
    v1 = (vx / norm, vy / norm)
    v2 = (-v1[1], v1[0])

    # Projeção ortogonal do centroide sobre v1
    proj_scale = (mx * v1[0] + my * v1[1]) / (v1[0] ** 2 + v1[1] ** 2)
    proj_v1 = (proj_scale * v1[0], proj_scale * v1[1])

    # Sistema linear 2x2: [v1_x, v2_x; v1_y, v2_y] * [c1, c2]^T = [mx, my]^T
    det_basis = v1[0] * v2[1] - v2[0] * v1[1]
    c1 = (mx * v2[1] - v2[0] * my) / det_basis
    c2 = (v1[0] * my - mx * v1[1]) / det_basis

    return {
        "n": n,
        "centroide": [round(mx, 4), round(my, 4)],
        "covariancia": [[round(cxx, 4), round(cxy, 4)], [round(cxy, 4), round(cyy, 4)]],
        "traco": round(tr, 4),
        "determinante": round(det, 4),
        "lambda1": round(lambda1, 4),
        "lambda2": round(lambda2, 4),
        "variancia_explicada_v1_pct": round(100.0 * lambda1 / tr, 2) if tr > 0 else 0.0,
        "autovetor_v1": [round(v1[0], 4), round(v1[1], 4)],
        "autovetor_v2": [round(v2[0], 4), round(v2[1], 4)],
        "projecao_centroide_em_v1": [round(proj_v1[0], 4), round(proj_v1[1], 4)],
        "coordenadas_na_base_eigen": [round(c1, 4), round(c2, 4)],
    }


def main() -> None:
    waves = load_waves(DATA_PATH)
    results = {q: analyze_wave(pts) for q, pts in sorted(waves.items())}

    OUT_TXT.parent.mkdir(parents=True, exist_ok=True)
    lines = ["RESUMO NUMÉRICO — ÁLGEBRA LINEAR E GEOMETRIA ANALÍTICA (CARTESIAN SURVIVORS)", "=" * 78]
    for q, r in results.items():
        lines.append(f"\n[{q}] n={r['n']} | Centroide μ = {r['centroide']}")
        lines.append(f"  Matriz de Covariância Σ = {r['covariancia']}")
        lines.append(f"  tr(Σ) = {r['traco']} | det(Σ) = {r['determinante']}")
        lines.append(f"  Autovalores: λ1 = {r['lambda1']} ({r['variancia_explicada_v1_pct']}% da variância), λ2 = {r['lambda2']}")
        lines.append(f"  Autovetor dominante v1 = {r['autovetor_v1']} | Ortogonal v2 = {r['autovetor_v2']}")
        lines.append(f"  Projeção ortogonal proj_v1(μ) = {r['projecao_centroide_em_v1']}")
        lines.append(f"  Sistema Ax=μ na base {{v1, v2}}: c = {r['coordenadas_na_base_eigen']}")

    OUT_TXT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    OUT_JSON.write_text(json.dumps(results, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
