extends Node
## Ícones Lucide (https://lucide.dev) para toda a interface.
##
## A fonte `assets/Fonts/lucide.ttf` é instalada como fallback do tema global,
## então basta inserir o glifo no texto de qualquer Label/Button:
##
##     label.text = Icons.with("brain", "Conhecimento: 3")
##
## O fallback mantém a fonte normal do projeto para as letras e usa a Lucide
## apenas nos caracteres da área de uso privado.

const FONT_PATH := "res://assets/Fonts/lucide.ttf"
const BODY_FONT_PATH := "res://assets/Fonts/JetBrainsMono-Regular.ttf"

## Tipos de controle que exibem texto e precisam da fonte com fallback.
## Registrar por tipo é necessário: o `default_font` herdado do tema não
## aplica a cadeia de fallback da FontVariation no Godot 4.7.
const TEXT_CONTROL_TYPES := [
	"Label", "Button", "RichTextLabel", "LineEdit", "TextEdit",
	"PopupMenu", "ItemList", "Tree", "TabBar", "ProgressBar",
]

## Nome do ícone no Lucide -> ponto de código na fonte.
const ICONS := {
	"activity": 0xe038,
	"anchor": 0xe03f,
	"aperture": 0xe040,
	"archive": 0xe041,
	"arrow-down": 0xe042,
	"arrow-left": 0xe048,
	"arrow-right": 0xe049,
	"arrow-up": 0xe04a,
	"arrow-up-right": 0xe04d,
	"atom": 0xe3d7,
	"award": 0xe04f,
	"badge": 0xe474,
	"badge-check": 0xe241,
	"banknote": 0xe052,
	"battery": 0xe053,
	"bike": 0xe1d2,
	"book": 0xe05e,
	"book-open": 0xe05f,
	"box": 0xe061,
	"boxes": 0xe2d0,
	"brain": 0xe3c6,
	"brain-circuit": 0xe3c7,
	"calculator": 0xe1bc,
	"calendar": 0xe058,
	"camera": 0xe064,
	"car": 0xe1d5,
	"chart-line": 0xe2a5,
	"chart-spline": 0xe60d,
	"check": 0xe06c,
	"chevron-down": 0xe06d,
	"chevron-right": 0xe06f,
	"chevron-up": 0xe070,
	"circle": 0xe076,
	"circle-check": 0xe226,
	"circle-help": 0xe082,
	"circle-pause": 0xe07f,
	"circle-play": 0xe080,
	"circle-x": 0xe084,
	"clover": 0xe092,
	"cog": 0xe30b,
	"coins": 0xe097,
	"compass": 0xe09b,
	"copy": 0xe09e,
	"cpu": 0xe0a9,
	"credit-card": 0xe0aa,
	"crosshair": 0xe0ac,
	"crown": 0xe1d6,
	"database": 0xe0ad,
	"diamond": 0xe2d2,
	"dices": 0xe2c5,
	"divide": 0xe0b0,
	"download": 0xe0b2,
	"dumbbell": 0xe3a1,
	"equal": 0xe1bd,
	"external-link": 0xe0b9,
	"eye": 0xe0ba,
	"eye-off": 0xe0bb,
	"file-text": 0xe0cc,
	"fingerprint": 0xe2cb,
	"flag": 0xe0d1,
	"flame": 0xe0d2,
	"flask-conical": 0xe0d5,
	"folder-open": 0xe247,
	"gamepad-2": 0xe0df,
	"gauge": 0xe1bf,
	"gem": 0xe242,
	"gift": 0xe0e1,
	"globe": 0xe0e8,
	"graduation-cap": 0xe234,
	"grid-2x2": 0xe4ff,
	"grid-3x3": 0xe0e9,
	"hammer": 0xe0ec,
	"hand": 0xe1d7,
	"hash": 0xe0ef,
	"heart": 0xe0f2,
	"heart-pulse": 0xe36e,
	"hexagon": 0xe0f3,
	"home": 0xe0f5,
	"hourglass": 0xe296,
	"image": 0xe0f6,
	"infinity": 0xe1e7,
	"keyboard": 0xe284,
	"layers": 0xe529,
	"layout-grid": 0xe0ff,
	"leaf": 0xe2de,
	"library": 0xe100,
	"lightbulb": 0xe1c2,
	"link": 0xe102,
	"list": 0xe106,
	"lock": 0xe10b,
	"log-out": 0xe10e,
	"magnet": 0xe2b5,
	"map": 0xe110,
	"map-pin": 0xe111,
	"medal": 0xe36f,
	"menu": 0xe115,
	"minus": 0xe11c,
	"monitor": 0xe11d,
	"moon": 0xe11e,
	"mountain": 0xe231,
	"mouse-pointer-click": 0xe120,
	"music": 0xe122,
	"navigation": 0xe123,
	"notebook-pen": 0xe596,
	"orbit": 0xe3e7,
	"package-open": 0xe2cc,
	"pause": 0xe12e,
	"pen-tool": 0xe131,
	"pencil": 0xe1f9,
	"percent": 0xe132,
	"pi": 0xe472,
	"piggy-bank": 0xe13a,
	"play": 0xe13c,
	"plus": 0xe13d,
	"power": 0xe140,
	"puzzle": 0xe29c,
	"radical": 0xe5c2,
	"rainbow": 0xe4c2,
	"rectangle-horizontal": 0xe376,
	"refresh-cw": 0xe145,
	"repeat": 0xe146,
	"rotate-ccw": 0xe148,
	"ruler": 0xe14b,
	"save": 0xe14d,
	"scan-line": 0xe258,
	"scroll": 0xe2ed,
	"scroll-text": 0xe45f,
	"server": 0xe153,
	"settings": 0xe154,
	"share-2": 0xe156,
	"shield": 0xe158,
	"shield-check": 0xe1ff,
	"shopping-cart": 0xe15c,
	"shuffle": 0xe15e,
	"sigma": 0xe201,
	"skull": 0xe221,
	"sliders-horizontal": 0xe29a,
	"smile": 0xe164,
	"snowflake": 0xe165,
	"sparkle": 0xe47e,
	"sparkles": 0xe412,
	"square": 0xe167,
	"square-check": 0xe559,
	"square-function": 0xe22d,
	"square-pen": 0xe172,
	"square-radical": 0xe5c3,
	"star": 0xe176,
	"star-half": 0xe20b,
	"stethoscope": 0xe2f1,
	"sun": 0xe178,
	"sword": 0xe2b3,
	"swords": 0xe2b4,
	"syringe": 0xe2f2,
	"table-2": 0xe2f9,
	"tag": 0xe17f,
	"target": 0xe180,
	"thermometer": 0xe186,
	"timer": 0xe1e0,
	"train": 0xe2a9,
	"trees": 0xe2f5,
	"triangle": 0xe192,
	"triangle-alert": 0xe193,
	"trophy": 0xe373,
	"upload": 0xe19e,
	"user": 0xe19f,
	"users": 0xe1a4,
	"utensils": 0xe2f6,
	"volume-2": 0xe1ab,
	"volume-x": 0xe1ac,
	"wallet": 0xe204,
	"wand": 0xe246,
	"waves": 0xe283,
	"wifi": 0xe1ae,
	"wind": 0xe1b0,
	"wrench": 0xe1b1,
	"x": 0xe1b2,
	"zap": 0xe1b4,
}

var font: FontFile
## Fonte da interface: JetBrains Mono como base e Lucide como fallback.
## Usar uma FontVariation (em vez de mexer em FontFile.fallbacks) evita que
## o glifo “notdef” da fonte base apareça em volta dos ícones.
var ui_font: FontVariation
## Tema global; os controles-raiz das cenas aplicam este tema em _ready().
var ui_theme: Theme

func _ready() -> void:
	font = load(FONT_PATH) as FontFile
	if font == null:
		push_warning("Fonte Lucide não encontrada em %s" % FONT_PATH)
		return
	_install_global_fallback()

## Devolve o glifo do ícone como texto.
func glyph(icon_name: String) -> String:
	var codepoint: int = ICONS.get(icon_name, ICONS["circle-help"])
	return String.chr(codepoint)

## Devolve "ícone  texto" com um espaço fino para alinhar em Labels/Buttons.
func with(icon_name: String, text: String) -> String:
	return "%s %s" % [glyph(icon_name), text]

## Atalho para ícones usados em títulos: "ícone  TÍTULO  ícone".
func around(icon_name: String, text: String) -> String:
	var g := glyph(icon_name)
	return "%s %s %s" % [g, text, g]

## Instala a Lucide como fallback do tema global. Assim qualquer Label/Button
## pode misturar texto normal e glifos sem trocar de fonte.
func _install_global_fallback() -> void:
	var body: Font = load(BODY_FONT_PATH) as Font
	if body == null:
		body = ThemeDB.fallback_font
	if body == null:
		return

	ui_font = FontVariation.new()
	ui_font.base_font = body
	ui_font.fallbacks = [font]

	var theme := Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = ThemeDB.fallback_font_size
	# Sem isto, Labels/Buttons herdados desenham a caixa "notdef" da fonte
	# primária em volta do glifo, em vez de usar o fallback Lucide.
	for type_name in TEXT_CONTROL_TYPES:
		theme.set_font("font", type_name, ui_font)
	ui_theme = theme
	get_tree().root.theme = theme

	# O tema do Window não é herdado por Controls (e CanvasLayer quebra a
	# cadeia de herança). Alterar o tema padrão do ThemeDB garante a fonte em
	# toda a árvore, inclusive em Labels estáticos das cenas.
	var default_theme := ThemeDB.get_default_theme()
	if default_theme != null:
		default_theme.default_font = ui_font
		for type_name in TEXT_CONTROL_TYPES:
			default_theme.set_font("font", type_name, ui_font)
