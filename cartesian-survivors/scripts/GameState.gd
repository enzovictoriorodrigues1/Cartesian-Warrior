extends Node

var selected_character: String = "p1"

const CHARACTERS = {
	"p1": {
		"name": "Euler (P1)",
		"title": "O Matemático Clássico",
		"desc": "Equilibrado. Começa com o Lápis.",
		"texture_path": "res://assets/Arts/P1_Static.png",
		"starting_weapon": "pencil",
		"hp": 100.0,
		"speed": 320.0,
		"collection_radius": 140.0
	},
	"p2": {
		"name": "Descartes (P2)",
		"title": "O Geômetra Analítico",
		"desc": "Mais veloz e com maior raio de coleta. Começa com o Compasso.",
		"texture_path": "res://assets/Arts/P2_Static.png",
		"starting_weapon": "compass",
		"hp": 85.0,
		"speed": 360.0,
		"collection_radius": 180.0
	}
}
