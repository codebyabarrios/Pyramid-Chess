extends Node

signal theme_changed(set_name: String)
signal dark_mode_changed(enabled: bool)
signal guide_arrows_changed(enabled: bool)

var total_players: int = 1
var selected_side: String = "white"

var difficulty: String = "medium"

var is_dark_mode_active: bool = false

var show_guide_arrows: bool = false

var current_set_name: String = "comun"
var selected_piece_set: String:
	get:
		return current_set_name
	set(value):
		set_theme_set(value)

var piece_sets = {
	"comun": {
		"white_king": "res://scenes/king/White King.png",
		"black_king": "res://scenes/king/Black King.png",
		"white_queen": "res://scenes/queen/White Queen.png",
		"black_queen": "res://scenes/queen/Black Queen.png",
		"white_rook": "res://scenes/rook/White Rook.png",
		"black_rook": "res://scenes/rook/Black Rook.png",
		"white_bishop": "res://scenes/bishop/White Bishop.png",
		"black_bishop": "res://scenes/bishop/Black Bishop.png",
		"white_knight": "res://scenes/knight/White Knight.png",
		"black_knight": "res://scenes/knight/Black Knight.png",
		"white_pawn": "res://scenes/pawn/White Pawn.png",
		"black_pawn": "res://scenes/pawn/Black Pawn.png",
		"white_rider": "res://scenes/main character/White Rider.png",
		"black_rider": "res://scenes/main character/Black Rider.png",
		"white_tile": "res://Game assets/tile_white.png",
		"black_tile": "res://Game assets/tile_black.png"
	},
	"beige": {
		"white_king": "res://scenes/king/White King Beige.png",
		"black_king": "res://scenes/king/Black King Beige.png",
		"white_queen": "res://scenes/queen/White Queen Beige.png",
		"black_queen": "res://scenes/queen/Black Queen Beige.png",
		"white_rook": "res://scenes/rook/White Rook Beige.png",
		"black_rook": "res://scenes/rook/Black Rook Beige.png",
		"white_bishop": "res://scenes/bishop/White Bishop Beige.png",
		"black_bishop": "res://scenes/bishop/Black Bishop Beige.png",
		"white_knight": "res://scenes/knight/White Knight Beige.png",
		"black_knight": "res://scenes/knight/Black Knight Beige.png",
		"white_pawn": "res://scenes/pawn/White Pawn Beige.png",
		"black_pawn": "res://scenes/pawn/Black Pawn Beige.png",
		"white_rider": "res://scenes/main character/White Rider Beige.png",
		"black_rider": "res://scenes/main character/Black Rider Beige.png",
		"white_tile": "res://Game assets/tile_white_beige.png",
		"black_tile": "res://Game assets/tile_black_beige.png"
	},
	"warhol": {
		"white_king": "res://scenes/king/White King Warhol.png",
		"black_king": "res://scenes/king/Black King Warhol.png",
		"white_queen": "res://scenes/queen/White Queen Warhol.png",
		"black_queen": "res://scenes/queen/Black Queen Warhol.png",
		"white_rook": "res://scenes/rook/White Rook Warhol.png",
		"black_rook": "res://scenes/rook/Black Rook Warhol.png",
		"white_bishop": "res://scenes/bishop/White Bishop Warhol.png",
		"black_bishop": "res://scenes/bishop/Black Bishop Warhol.png",
		"white_knight": "res://scenes/knight/White Knight Warhol.png",
		"black_knight": "res://scenes/knight/Black Knight Warhol.png",
		"white_pawn": "res://scenes/pawn/White Pawn Warhol.png",
		"black_pawn": "res://scenes/pawn/Black Pawn Warhol.png",
		"white_rider": "res://scenes/main character/White Rider Warhol.png",
		"black_rider": "res://scenes/main character/Black Rider Warhol.png",
		"white_tile": "res://Game assets/tile_white_warhol.png",
		"black_tile": "res://Game assets/tile_black_warhol.png"
	},
	"retro": {
		"white_king": "res://scenes/king/White King Retro.png",
		"black_king": "res://scenes/king/Black King Retro.png",
		"white_queen": "res://scenes/queen/White Queen Retro.png",
		"black_queen": "res://scenes/queen/Black Queen Retro.png",
		"white_rook": "res://scenes/rook/White Rook Retro.png",
		"black_rook": "res://scenes/rook/Black Rook Retro.png",
		"white_bishop": "res://scenes/bishop/White Bishop Retro.png",
		"black_bishop": "res://scenes/bishop/Black Bishop Retro.png",
		"white_knight": "res://scenes/knight/White Knight Retro.png",
		"black_knight": "res://scenes/knight/Black Knight Retro.png",
		"white_pawn": "res://scenes/pawn/White Pawn Retro.png",
		"black_pawn": "res://scenes/pawn/Black Pawn Retro.png",
		"white_rider": "res://scenes/main character/White Rider Retro.png",
		"black_rider": "res://scenes/main character/Black Rider Retro.png",
		"white_tile": "res://Game assets/tile_white_retro.png",
		"black_tile": "res://Game assets/tile_black_retro.png"
	}
}

const THEME_SETS: Array[String] = ["comun", "beige", "warhol", "retro"]

var THEMES: Dictionary = {
	"comun": {
		"panel_bg": Color("#141414"),
		"panel_bg_translucent": Color(0.08, 0.08, 0.08, 0.82),
		"panel_border": Color("#3A3A3A"),
		"text_primary": Color("#F5F5F5"),
		"text_secondary": Color("#B8B8B8"),
		"tile_light": Color("#EAEAEA"),
		"tile_dark": Color("#262626"),
		"p1_accent": Color("#FFFFFF"),
		"p2_accent": Color("#9E9E9E"),
		"danger": Color("#E55353"),
		"dark_overlay": Color(0.02, 0.02, 0.03, 0.92),
	},
	"beige": {
		"panel_bg": Color("#2B2118"),
		"panel_bg_translucent": Color(0.17, 0.13, 0.09, 0.84),
		"panel_border": Color("#8C6D46"),
		"text_primary": Color("#F7EFE2"),
		"text_secondary": Color("#D6C3A5"),
		"tile_light": Color("#EFE3CC"),
		"tile_dark": Color("#6E5239"),
		"p1_accent": Color("#F2D08A"),
		"p2_accent": Color("#C48B5A"),
		"danger": Color("#D95D39"),
		"dark_overlay": Color(0.06, 0.04, 0.02, 0.92),
	},
	"warhol": {
		"panel_bg": Color("#1B1035"),
		"panel_bg_translucent": Color(0.11, 0.06, 0.21, 0.84),
		"panel_border": Color("#FF2A85"),
		"text_primary": Color("#FFF94F"),
		"text_secondary": Color("#5CE1E6"),
		"tile_light": Color("#FFDF5D"),
		"tile_dark": Color("#2E1A5E"),
		"p1_accent": Color("#FF2A85"),
		"p2_accent": Color("#00E5FF"),
		"danger": Color("#FF5400"),
		"dark_overlay": Color(0.04, 0.01, 0.09, 0.93),
	},
	"retro": {
		"panel_bg": Color("#0F2027"),
		"panel_bg_translucent": Color(0.06, 0.13, 0.15, 0.85),
		"panel_border": Color("#39FF14"),
		"text_primary": Color("#E6FFF0"),
		"text_secondary": Color("#7CE8B8"),
		"tile_light": Color("#9BBC0F"),
		"tile_dark": Color("#0F390F"),
		"p1_accent": Color("#39FF14"),
		"p2_accent": Color("#FFB000"),
		"danger": Color("#FFB000"),
		"dark_overlay": Color(0.01, 0.05, 0.04, 0.93),
	},
}

func normalize_set_name(set_name: String) -> String:
	var key: String = set_name.strip_edges().to_lower()
	if THEMES.has(key):
		return key
	return "comun"

func get_theme_set(set_name: String = "") -> Dictionary:
	var target: String = current_set_name if set_name.is_empty() else set_name
	var key: String = normalize_set_name(target)
	var theme_data: Variant = THEMES.get(key, THEMES["comun"])
	if theme_data is Dictionary:
		return theme_data
	return THEMES["comun"]

func get_theme_color(token: String, fallback: Color = Color.WHITE, set_name: String = "") -> Color:
	var palette: Dictionary = get_theme_set(set_name)
	if not palette.has(token):
		return fallback
	var value: Variant = palette[token]
	if value is Color:
		return value
	return fallback

func get_piece_set(set_name: String = "") -> Dictionary:
	var target: String = current_set_name if set_name.is_empty() else set_name
	var key: String = normalize_set_name(target)
	if not piece_sets.has(key):
		key = "comun"
	var data: Variant = piece_sets.get(key, piece_sets["comun"])
	if data is Dictionary:
		return data
	return piece_sets["comun"]

func get_piece_texture_path(piece_key: String, set_name: String = "") -> String:
	var set_data: Dictionary = get_piece_set(set_name)
	var fallback_data: Dictionary = piece_sets["comun"]
	var path: Variant = set_data.get(piece_key, fallback_data.get(piece_key, ""))
	if path is String:
		return path
	return ""

func set_theme_set(set_name: String) -> String:
	var normalized: String = normalize_set_name(set_name)
	var changed: bool = current_set_name != normalized
	current_set_name = normalized
	if emit_signal and changed:
		theme_changed.emit(normalized)
	return normalized

func set_dark_mode(enabled: bool, emit_signal: bool = true) -> void:
	var changed: bool = is_dark_mode_active != enabled
	is_dark_mode_active = enabled
	if emit_signal and changed:
		dark_mode_changed.emit(enabled)

func set_guide_arrows(enabled: bool, emit_signal: bool = true) -> void:
	var changed: bool = show_guide_arrows != enabled
	show_guide_arrows = enabled
	if emit_signal and changed:
		guide_arrows_changed.emit(enabled)
