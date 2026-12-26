extends RefCounted
## What came with the last updates, for whoever played before. NO goes up by one with every new list; the card on the
## home page stays until you have looked.
const Book = preload("res://scripts/boek.gd")
const NO := 2
## icon, title, text, and what the button does: "" for nothing, or a word for main._news().
const LIST := [
	["vuurpijl", "Oudejaarsnacht", "Vuurwerk boven het water, carbid schieten met melkbussen, en een krat vuurpijlen aan boord.", "Aftellen", "oudjaar"],
	["sluis", "Zwartsluis", "Een nieuw dorp achter een sluis die echt werkt. Betaal in de klomp, dan tilt het water je op.", "Varen", "zwartsluis"],
	["klomp", "De klomp van Sjaak", "Vier nieuwe opdrachten in het verhaal, met de tweelingbroer van Siem. Hij hoort niets.", "Spelen", "sjaak"],
	["hengel", "Hengelen", "Lig stil bij vrij varen en tik op de hengel. Acht soorten vis, een laars en iemands pet.", "Vissen", "vis"],
	["boot", "Kies waar je begint", "Vrij varen kan nu meteen in elk dorp beginnen. Zelf erheen varen mag ook nog.", "", ""],
	["vlag", "Verder waar je was", "Even weg? Het spel onthoudt je plek, ook midden in een dag op het water.", "", ""],
]


static func fresh() -> bool: return int(Book.open().get_value("last", "nieuws", 0)) < NO


static func seen() -> void:
	Book.open().set_value("last", "nieuws", NO)
	Book.keep()
