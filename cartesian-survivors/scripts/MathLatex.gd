class_name MathLatex
extends RefCounted

## Renderizador minimalista de LaTeX para BBCode do RichTextLabel.
## Cobre o subconjunto usado pelos desafios: frações, raízes, potências,
## índices, integrais, limites, letras gregas, conjuntos e operadores.

## Renderiza uma expressão LaTeX pura (sem delimitadores $).
static func math(source: String) -> String:
	return String(_parse_math(source, 0, "")["text"])

## Renderiza texto com trechos matemáticos entre $...$ e escapa o restante.
static func inline(source: String) -> String:
	var out := ""
	var i := 0
	var in_math := false
	while i < source.length():
		var ch := source[i]
		if ch == "$":
			in_math = not in_math
			i += 1
			continue
		if in_math:
			var res := _parse_math(source, i, "$")
			out += String(res["text"])
			i = int(res["next"])
		else:
			var j := source.find("$", i)
			if j == -1:
				j = source.length()
			out += _escape_text(source.substr(i, j - i))
			i = j
	return out

static func _parse_math(s: String, start: int, stop: String) -> Dictionary:
	var out := ""
	var i := start
	while i < s.length():
		var ch := s[i]
		if stop != "" and ch == stop:
			return {"text": out, "next": i + 1}
		if ch == "\\":
			var cmd := _read_command(s, i)
			var name: String = cmd["name"]
			i = int(cmd["next"])
			match name:
				"frac":
					var a := _read_arg(s, i)
					var b := _read_arg(s, int(a["next"]))
					out += _frac(String(a["text"]), String(b["text"]))
					i = int(b["next"])
				"sqrt":
					var a := _read_arg(s, i)
					out += "√(" + math(String(a["text"])) + ")"
					i = int(a["next"])
				"text", "mathrm", "operatorname", "mathit", "mathbf":
					var a := _read_arg(s, i)
					out += _escape_text(String(a["text"]))
					i = int(a["next"])
				"mathbb":
					var a := _read_arg(s, i)
					out += _blackboard(String(a["text"]))
					i = int(a["next"])
				"lim":
					out += "lim"
					var j := i
					while j < s.length() and s[j] == " ":
						j += 1
					if j < s.length() and s[j] == "_":
						var sub := _read_arg(s, j + 1)
						out += "(" + math(String(sub["text"])) + ")"
						i = int(sub["next"])
				"int":
					out += "∫"
				"sum":
					out += "Σ"
				"prod":
					out += "∏"
				"sin", "cos", "tan", "log", "ln", "exp", "max", "min":
					out += name
				"infty":
					out += "∞"
				"pi":
					out += "π"
				"alpha":
					out += "α"
				"beta":
					out += "β"
				"gamma":
					out += "γ"
				"delta":
					out += "δ"
				"Delta":
					out += "Δ"
				"theta":
					out += "θ"
				"lambda":
					out += "λ"
				"mu":
					out += "μ"
				"sigma":
					out += "σ"
				"phi":
					out += "φ"
				"omega":
					out += "ω"
				"le", "leq":
					out += "≤"
				"ge", "geq":
					out += "≥"
				"ne", "neq":
					out += "≠"
				"pm":
					out += "±"
				"cdot":
					out += "·"
				"times":
					out += "×"
				"div":
					out += "÷"
				"to", "rightarrow":
					out += "→"
				"leftarrow":
					out += "←"
				"in":
					out += "∈"
				"notin":
					out += "∉"
				"subset":
					out += "⊂"
				"cup":
					out += "∪"
				"cap":
					out += "∩"
				"setminus":
					out += "\\"
				"lbrace":
					out += "{"
				"rbrace":
					out += "}"
				"{", "}", "%", "&", "#", "_", "$":
					out += name
				"emptyset":
					out += "∅"
				"ldots", "dots":
					out += "…"
				"quad", "qquad":
					out += "  "
				",", ";", ":", "!", " ":
					out += " "
				"left", "right", "displaystyle", "textstyle":
					pass
				"begin", "end":
					# Ignora ambientes (ex.: cases); o conteúdo continua visível.
					var a := _read_arg(s, i)
					i = int(a["next"])
				"\\":
					out += "\n"
				_:
					# Comando desconhecido: mantém o nome legível.
					out += name
		elif ch == "^":
			var a := _read_arg(s, i + 1)
			out += _script_text(math(String(a["text"])), true)
			i = int(a["next"])
		elif ch == "_":
			var a := _read_arg(s, i + 1)
			out += _script_text(math(String(a["text"])), false)
			i = int(a["next"])
		elif ch == "{":
			var a := _read_arg(s, i)
			out += math(String(a["text"]))
			i = int(a["next"])
		elif ch == "}":
			i += 1
		else:
			out += _escape_char(ch)
			i += 1
	return {"text": out, "next": i}

static func _frac(a_raw: String, b_raw: String) -> String:
	var a := math(a_raw)
	var b := math(b_raw)
	return _frac_side(a) + "⁄" + _frac_side(b)

static func _frac_side(text: String) -> String:
	var plain := _strip_tags(text)
	if _is_balanced_wrap(plain, 0):
		return text
	if plain.begins_with("√(") and _is_balanced_wrap(plain, 1):
		return text
	if plain.contains("+") or plain.contains("-") or plain.contains("−") \
			or plain.contains(" ") or plain.contains("⁄") \
			or plain.contains("·") or plain.contains("×"):
		return "(" + text + ")"
	return text

## Verdadeiro se o parêntese em open_index fecha somente no último caractere.
static func _is_balanced_wrap(plain: String, open_index: int) -> bool:
	if open_index >= plain.length() or plain[open_index] != "(":
		return false
	var depth := 0
	for i in range(open_index, plain.length()):
		if plain[i] == "(":
			depth += 1
		elif plain[i] == ")":
			depth -= 1
			if depth == 0:
				return i == plain.length() - 1
	return false

static func _strip_tags(text: String) -> String:
	var out := ""
	var i := 0
	while i < text.length():
		if text[i] == "[":
			var j := text.find("]", i)
			if j == -1:
				break
			i = j + 1
		else:
			out += text[i]
			i += 1
	return out

static func _read_command(s: String, i: int) -> Dictionary:
	# s[i] é a barra invertida.
	var j := i + 1
	if j >= s.length():
		return {"name": "\\", "next": j}
	if not _is_letter(s[j]):
		return {"name": s[j], "next": j + 1}
	var start := j
	while j < s.length() and _is_letter(s[j]):
		j += 1
	return {"name": s.substr(start, j - start), "next": j}

static func _read_arg(s: String, i: int) -> Dictionary:
	while i < s.length() and s[i] == " ":
		i += 1
	if i >= s.length():
		return {"text": "", "next": i}
	if s[i] == "{":
		var depth := 0
		var start := i + 1
		while i < s.length():
			var ch := s[i]
			if ch == "\\":
				i += 2
				continue
			if ch == "{":
				depth += 1
			elif ch == "}":
				depth -= 1
				if depth == 0:
					return {"text": s.substr(start, i - start), "next": i + 1}
			i += 1
		return {"text": s.substr(start), "next": s.length()}
	if s[i] == "\\":
		var cmd := _read_command(s, i)
		return {"text": "\\" + String(cmd["name"]), "next": int(cmd["next"])}
	return {"text": s[i], "next": i + 1}

static func _is_letter(ch: String) -> bool:
	return (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z")

const SUPERS := {
	"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶",
	"7": "⁷", "8": "⁸", "9": "⁹", "+": "⁺", "-": "⁻", "−": "⁻", "=": "⁼",
	"(": "⁽", ")": "⁾", "a": "ᵃ", "b": "ᵇ", "c": "ᶜ", "d": "ᵈ", "e": "ᵉ",
	"f": "ᶠ", "g": "ᵍ", "h": "ʰ", "i": "ⁱ", "j": "ʲ", "k": "ᵏ", "l": "ˡ",
	"m": "ᵐ", "n": "ⁿ", "o": "ᵒ", "p": "ᵖ", "r": "ʳ", "s": "ˢ", "t": "ᵗ",
	"u": "ᵘ", "v": "ᵛ", "w": "ʷ", "x": "ˣ", "y": "ʸ", "z": "ᶻ",
}

const SUBS := {
	"0": "₀", "1": "₁", "2": "₂", "3": "₃", "4": "₄", "5": "₅", "6": "₆",
	"7": "₇", "8": "₈", "9": "₉", "+": "₊", "-": "₋", "−": "₋", "=": "₌",
	"(": "₍", ")": "₎", "a": "ₐ", "e": "ₑ", "h": "ₕ", "i": "ᵢ", "j": "ⱼ",
	"k": "ₖ", "l": "ₗ", "m": "ₘ", "n": "ₙ", "o": "ₒ", "p": "ₚ", "r": "ᵣ",
	"s": "ₛ", "t": "ₜ", "u": "ᵤ", "v": "ᵥ", "x": "ₓ",
}

## Expoente/índice em Unicode; cai para ^(...) ou _(...) se faltar glifo.
static func _script_text(text: String, superscript: bool) -> String:
	var map: Dictionary = SUPERS if superscript else SUBS
	var out := ""
	for ch in text:
		if not map.has(ch):
			return ("^(" if superscript else "_(") + text + ")"
		out += String(map[ch])
	return out

static func _blackboard(text: String) -> String:
	match text:
		"R":
			return "ℝ"
		"N":
			return "ℕ"
		"Z":
			return "ℤ"
		"Q":
			return "ℚ"
		"C":
			return "ℂ"
	return text

static func _escape_char(ch: String) -> String:
	if ch == "[":
		return "[lb]"
	if ch == "]":
		return "[rb]"
	return ch

static func _escape_text(text: String) -> String:
	return text.replace("[", "[lb]").replace("]", "[rb]")
