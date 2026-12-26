extends RefCounted
## What came with the last updates, for whoever played before. NO goes up by one with every new list; the card on the
## home page stays until you have looked.
const Book = preload("res://scripts/boek.gd")
const NO := 7
## icon, title, text, and what the button does: "" for nothing, or a word for main._news().
const LIST := [
	["banaan", "De banaan", "Vier vrienden op een banaan achter je boot. Gooi ze eraf met scherpe bochten, en haal ze weer op.", "Vol gas", "banaan"],
	["kaplaars", "Kalenberg", "Een nieuw dorp vol riet, met een verhaal over linker laarzen. Zie je het bord Stil gebied? Laat je motor zakken.", "Varen", "kalenberg"],
	["trampoline", "Door de tuinen", "Achter de boot dwars door Kalenberg of Giethoorn. Door de was, over een brug, en 27 doelen om te halen.", "Gaan", "dorp"],
	["vuurpijl", "Oudejaarsnacht", "Vuurwerk boven het water, carbid schieten met melkbussen, en een krat vuurpijlen aan boord.", "Aftellen", "oudjaar"],
	["vlag", "Slalommen", "Achter de boot liggen oranje boeien. Vier op rij buitenom, aan de kant waar het vaantje heen wijst.", "Slalom", "slalom"],
	["beker", "Om de beurt", "Met zijn tweeën, drieën of vieren op één telefoon. Ieder een minuut achter de boot, en dan geef je hem door.", "Samen", "beurt"],
]


static func fresh() -> bool: return int(Book.open().get_value("last", "nieuws", 0)) < NO


static func seen() -> void:
	Book.open().set_value("last", "nieuws", NO)
	Book.keep()
