extends CanvasLayer
## The first screen: play alone, host a kitchen, join a friend's, or see the options.

const Kit = preload("res://src/ui/kit.gd")
const Network = preload("res://src/game/network.gd")
const FrenchStamp = preload("res://src/ui/french_stamp.gd")

var game: Node
var _address: LineEdit


func _ready() -> void:
	layer = 10
	var column := Kit.screen(self, 18)
	var title := Kit.logo(column, 325.0)
	var stamp := FrenchStamp.new()
	title.add_child(stamp)
	stamp.stay()
	var card := Kit.column(Kit.chunky(column, Kit.CREAM, 28, Vector2(34, 28)))
	Kit.button(card, "Jouer seul", Kit.MAIN, func(): game.saves_screen.open(game.network.play_solo), 370.0, "alone")
	Kit.button(card, "Héberger une partie", Kit.PLAIN, func(): game.saves_screen.open(game.network.host_online), 370.0, "friends")
	var row := Kit.row(card)
	_address = Kit.field(row, "Code de l'hôte", 180.0)
	Kit.button(row, "Rejoindre", Kit.MAIN, func(): game.network.join(_address.text.strip_edges()), 180, "next")
	var last := Kit.row(card)
	Kit.button(last, "Cuisinier", Kit.PLAIN, func(): game.cook_screen.open(), 185.0, "cook")
	Kit.button(last, "Options", Kit.PLAIN, func(): game.options_screen.open(), 175.0, "settings")
	if not OS.has_feature("web"):
		Kit.button(card, "Quitter le jeu", Kit.PLAIN, func(): get_tree().quit(), 370.0, "leave")
	var status := Kit.label(column, Network.last_words, 18)
	Network.last_words = ""
	game.network.status_changed.connect(func(text: String): status.text = text)
