extends Node

## Motor de Álgebra Linear e Geometria Analítica (ALGA).
## Implementa matrizes 2x2, sistemas lineares, projeções ortogonais e PCA
## (matriz de covariância + autovalores/autovetores) aplicados ao combate.

static func rotation_matrix(theta: float) -> Array:
	var c := cos(theta)
	var s := sin(theta)
	return [[c, -s], [s, c]]

static func mat2_vec(m: Array, v: Vector2) -> Vector2:
	return Vector2(
		float(m[0][0]) * v.x + float(m[0][1]) * v.y,
		float(m[1][0]) * v.x + float(m[1][1]) * v.y
	)

static func mat2_det(m: Array) -> float:
	return float(m[0][0]) * float(m[1][1]) - float(m[0][1]) * float(m[1][0])

static func mat2_trace(m: Array) -> float:
	return float(m[0][0]) + float(m[1][1])

static func project_vec2(u: Vector2, v: Vector2) -> Vector2:
	var denom := v.dot(v)
	if is_zero_approx(denom):
		return Vector2.ZERO
	return v * (u.dot(v) / denom)

static func solve_linear_2x2(a11: float, a12: float, a21: float, a22: float, b1: float, b2: float) -> Dictionary:
	var det := a11 * a22 - a12 * a21
	if absf(det) < 1e-6:
		return {"ok": false, "det": det, "x": Vector2.ZERO}
	var x := (b1 * a22 - a12 * b2) / det
	var y := (a11 * b2 - b1 * a21) / det
	return {"ok": true, "det": det, "x": Vector2(x, y)}

## Calcula centroide, matriz de covariância 2x2, autovalores (λ1 >= λ2)
## e autovetor dominante v1 para um conjunto de posições no plano R².
static func compute_enemy_pca(points: Array[Vector2], fallback_center: Vector2) -> Dictionary:
	var n := points.size()
	if n == 0:
		return {
			"count": 0, "mean": fallback_center,
			"cxx": 0.0, "cxy": 0.0, "cyy": 0.0,
			"lambda1": 0.0, "lambda2": 0.0,
			"v1": Vector2.RIGHT, "v2": Vector2.DOWN,
		}
	var mean := Vector2.ZERO
	for p in points:
		mean += p
	mean /= float(n)
	if n == 1:
		return {
			"count": 1, "mean": mean,
			"cxx": 0.0, "cxy": 0.0, "cyy": 0.0,
			"lambda1": 0.0, "lambda2": 0.0,
			"v1": (mean - fallback_center).normalized() if mean != fallback_center else Vector2.RIGHT,
			"v2": Vector2.DOWN,
		}
	var cxx := 0.0
	var cxy := 0.0
	var cyy := 0.0
	for p in points:
		var d := p - mean
		cxx += d.x * d.x
		cxy += d.x * d.y
		cyy += d.y * d.y
	var denom := float(n - 1)
	cxx /= denom
	cxy /= denom
	cyy /= denom

	# Polinômio característico: λ² - tr(Σ)λ + det(Σ) = 0
	var tr := cxx + cyy
	var det := cxx * cyy - cxy * cxy
	var disc := maxf(0.0, tr * tr - 4.0 * det)
	var sqrt_disc := sqrt(disc)
	var lambda1 := 0.5 * (tr + sqrt_disc)
	var lambda2 := 0.5 * (tr - sqrt_disc)

	var v1 := Vector2.RIGHT
	if absf(cxy) > 1e-6:
		v1 = Vector2(lambda1 - cyy, cxy).normalized()
	elif cxx >= cyy:
		v1 = Vector2.RIGHT
	else:
		v1 = Vector2.DOWN
	var v2 := Vector2(-v1.y, v1.x)

	return {
		"count": n, "mean": mean,
		"cxx": cxx, "cxy": cxy, "cyy": cyy,
		"lambda1": lambda1, "lambda2": lambda2,
		"v1": v1, "v2": v2,
	}
