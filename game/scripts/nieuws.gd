extends RefCounted
## What came with the last updates, for whoever played before. NO goes up by one with every new list; the card on the
## home page stays until you have looked.
const Book = preload("res://scripts/boek.gd")
const NO := 3
## icon, title, text, and what the button does: "" for nothing, or a word for main._news().
const LIST := [
	["vuurpijl", "Oudejaarsnacht", "Vuurwerk boven het water, carbid schieten met melkbussen, en een krat vuurpijlen aan boord.", "Aftellen", "oudjaar"],
	["sluis", "Zwartsluis", "Een nieuw dorp achter een sluis die echt werkt. Betaal in de klomp, dan tilt het water je op.", "Varen", "zwartsluis"],
	["vlag", "Slalommen", "Achter de boot liggen oranje boeien. Vier op rij buitenom, aan de kant waar het vaantje heen wijst.", "Slalom", "slalom"],
	["beker", "Om de beurt", "Met zijn tweeën, drieën of vieren op één telefoon. Ieder een minuut achter de boot, en dan geef je hem door.", "Samen", "beurt"],
	["hengel", "Hengelen", "Lig stil bij vrij varen en tik op de hengel. Acht soorten vis, een laars en iemands pet.", "Vissen", "vis"],
	["boot", "IJsbreken", "In de winter ligt er ijs op de sloten. Vaar er dwars doorheen, of spring erop.", "Winter", "winter"],
]


static func fresh() -> bool: return int(Book.open().get_value("last", "nieuws", 0)) < NO


static func seen() -> void:
	Book.open().set_value("last", "nieuws", NO)
	Book.keep()
