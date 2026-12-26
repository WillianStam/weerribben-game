extends RefCounted
## What is said on your own raft when you sit down for a moment. need: from which job of the summer (counted from 0) this
## can be (and maybe what has to float beside the raft), so nobody talks before they are there. In the evening is true: only when it is dark or nearly.

const TALKS := [
	[1, [["sproet", "Wat doen we morgen?"], ["jij", "Dit."], ["sproet", "En overmorgen?"], ["jij", "Dan rusten we uit."]]],
	[1, [["sproet", "Ik heb mijn baas gebeld. Ik ben ziek."], ["jij", "Wat heb je?"], ["sproet", "Een vlot."]]],
	[1, [["jij", "Je verbrandt."], ["sproet", "Ik rijp."]]],
	[4, [["lange", "Als je heel stil ligt, hoor je het water."], ["sproet", "Ik hoor alleen jou."], ["lange", "Dan lig je niet stil."]]],
	[4, [["sproet", "Hoe diep is het hier?"], ["lange", "Tot hier."], ["sproet", "Bij jou of bij mij?"], ["lange", "Bij jou is het dan op."]]],
	[4, [["lange", "Er zit een gat in mijn broek."], ["sproet", "Dat is je zak."], ["lange", "O ja."]]],
	[5, [["jij", "Van wie is dat theeblad nou?"], ["lange", "Vraag het Geert."], ["jij", "Heb ik gedaan. Hij ging vissen."], ["lange", "Zonder hengel."]]],
	[6, [["sproet", "Deze bank heeft meer meegemaakt dan wij."], ["lange", "Ik zit op iets."], ["sproet", "Dat bedoel ik."]]],
	[7, [["lange", "Wie let er op het vuur?"], ["sproet", "Ik."], ["lange", "Je slaapt."], ["sproet", "Met mijn ogen dicht let ik beter op."]]],
	[9, [["jij", "Zes mensen per uur, zei Wouter."], ["sproet", "We zijn met vier."], ["jij", "Dan moeten er nog twee snel op en af."]]],
	[11, [["wouter", "Is dit een vaartuig of een bouwwerk?"], ["lange", "Een gevoel."], ["wouter", "Daar heb ik geen formulier voor."]]],
	[11, [["sproet", "Zal ik de motor eens proberen?"], ["jij", "Geert zei dat hij het niet doet."], ["sproet", "Hij bromde net."], ["lange", "Dat was ik."]]],
	[12, [["krullie", "Vroeger zat ik in vergaderingen."], ["sproet", "En nu?"], ["krullie", "Nu lig ik erin."]]],
	[12, [["krullie", "Wie heeft de laatste stroopwafel?"], ["lange", "De meeuw."], ["krullie", "Heb je hem die gegeven?"], ["lange", "We hebben onderhandeld."]]],
	[13, [["krullie", "Van wie is die gele zwembroek aan de lijn?"], ["sproet", "Van mij."], ["krullie", "En wat heb je nu aan?"], ["sproet", "Een houding."]]],
	[14, [["lange", "Het lekt."], ["krullie", "Het regent niet eens."], ["lange", "Dan lekt het de andere kant op."]]],
	[15, [["krullie", "De otters hebben jongen."], ["sproet", "Hoeveel?"], ["krullie", "Drie. Ze hebben er een naar jou genoemd."], ["sproet", "Echt?"], ["krullie", "Die het meeste eet."]]],
	[16, [["sproet", "Ik luid hem elke ochtend."], ["lange", "Je luidt hem om kwart voor een."], ["sproet", "Elke ochtend, ja."]]],
	[17, [["krullie", "Kun jij iets spelen?"], ["jij", "Vlooienmars."], ["krullie", "En nog iets?"], ["jij", "Vlooienmars, maar dan zielig."]]],
	[18, [["sproet", "Halt. Twee euro."], ["lange", "Ik woon hier."], ["sproet", "Bewoners een euro vijftig."]]],
	[20, [["truus", "Vierduizend lampjes, en ze doen het allemaal."], ["wouter", "Je ziet ons vanuit de ruimte."], ["truus", "Dan weten ze daar ook waar de koffie staat."]]],
	[21, [["lange", "Die beker staat scheef."], ["krullie", "Het vlot staat scheef."], ["sproet", "De Wieden staan scheef. Die beker is het enige dat klopt."]]],
	[22, [["oma", "Wie heeft er in mijn theeblad gestaan?"], ["geert", "Dat was in 1974."], ["oma", "Ik vroeg niet wanneer."]]],
	[22, [["oma", "Eet je wel genoeg, jongen?"], ["jij", "Ja, oma."], ["oma", "Ik had het tegen Geert."]]],
	[23, [["geert", "Weet je wat het mooiste is van een vlot?"], ["jij", "Nou?"], ["geert", "Je hoeft nergens heen. Je bent er al."]]],
	[23, [["sproet", "Volgend jaar weer?"], ["lange", "Volgend jaar weer."], ["krullie", "Volgend jaar weer."], ["jij", "Ik ga eerst morgen eens doen."]]],
	# About what you put beside it yourself.
	[7, [["sproet", "Hoe heet hij?"], ["lange", "Flamingo."], ["sproet", "Dat is wat hij is."], ["lange", "Dan heeft hij geluk gehad."]], "flamingo"],
	[7, [["lange", "Hij kijkt naar me."], ["sproet", "Zijn ogen zijn opgeplakt."], ["lange", "Daarom juist."]], "flamingo"],
	[11, [["sproet", "Vanaf welke leeftijd mag je op die glijbaan?"], ["lange", "Tot welke, bedoel je."], ["sproet", "Ik ga gewoon."]], "glijbaan"],
	[11, [["krullie", "Er staat een bordje bij: niet rennen."], ["sproet", "Ik ren niet. Ik val met een plan."]], "glijbaan"],
	[19, [["krullie", "Hoe warm is dat bad?"], ["lange", "Lekker."], ["krullie", "In graden."], ["lange", "Heel lekker."]], "hottub"],
	[19, [["wouter", "Dat is open vuur op een vaartuig."], ["sproet", "Het is een bad."], ["wouter", "Hoe warm?"], ["sproet", "Kom erin en meet het."]], "hottub"],
]
