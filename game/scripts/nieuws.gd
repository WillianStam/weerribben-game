extends RefCounted
## What came with the last updates, for whoever played before. NO goes up by one with every new list; the card on the
## home page stays until you have looked.
const Book = preload("res://scripts/boek.gd")
const NO := 61
## icon, title, text, and what the button does: "" for nothing, or a word for main._news().
const LIST := [
	["foto", "Sst, een roerdomp", "Op fotojacht hoor je nu op tijd dat er een dier zit. En wie je wegjaagt, komt terug als het stil is.", "Foto's", "kalender"],
	["vlag", "Iedereen in eigen kleren", "Geert, Truus, Wouter en de rest lijken nu op hun tekening. En elke boom heeft echte takken, ook kaal.", "Kijken", "avond"],
	["foto", "Foto's om rond te sturen", "Deel een foto uit je album en hij wordt een echte kaart. Precies goed voor in de groepsapp.", "Album", "album"],
	["zon", "Alles in het water", "Huizen, bomen en lampjes staan nu ondersteboven in de sloot. En de zon geeft eindelijk echte schaduw.", "Kijken", "avond"],
	["zon", "Ballon in de avond", "Soms vlieg je 's avonds, boven de lichtjes van het dorp. Stuur dan dwars door de spreeuwen: 75 punten.", "Omhoog", "mand"],
	["zon", "Zelf de lucht in", "Met de ballon over alle vijf dorpen. Hoger is naar rechts, lager naar links. En iedereen wil een broodje.", "Omhoog", "mand"],
	["vlag", "Weekend 19: Oma wil omhoog", "Tachtig, en nog nooit van boven gezien waar ze woont. De ballon was in de aanbieding. Hou het touw vast.", "Verhaal", "vlot"],
	["zon", "Kijk eens omhoog", "'s Avonds duizend spreeuwen boven het riet. En soms een ballon die net iets te laag hangt. Tik de mand aan.", "Varen", "lucht"],
	["zon", "Je eigen vrienden", "Geef Sproet, Lange, Krullie, Bolle en Slof de namen van je eigen vrienden. In het hele spel.", "Namen", "vrienden"],
	["vlag", "Weekend 18: Harm is weg", "Een week op dertig koeien passen. Het hooi drijft weg, het hek staat open, en niemand wil slapen.", "Verhaal", "vlot"],
	["vlag", "Weekend 17: Een hond van niemand", "Hij is weg, hij is terug, hij wordt gezocht. En hij blijkt nog een andere naam te hebben.", "Verhaal", "vlot"],
	["hond", "Een hond aan boord", "Hij zit ergens op de kant te wachten. Vaar rustig langs hem. En gooi dan eens een flesje.", "Varen", "hond"],
	["noot", "Het beestenkoor", "Vier vrienden bij het vuur doen dieren na. Tik de rij terug, ook met je ogen dicht. Steeds eentje erbij.", "Spelen", "koor"],
	["vlag", "Weekend 16: Motorvrij", "Een weekend zonder motoren. Zeilen, verstoppen, patat bezorgen, en de barones die ronkt.", "Verhaal", "vlot"],
	["vlag", "Hijs de zeilen", "Een zeiljol in de schuur, en een wedstrijd om de boeien. Tegen de wind in? Schuin, en om en om.", "Zeilen", "zeilen"],
	["vlag", "Weekend 15: Wouter is vrij", "De agent heeft vakantie. Hij springt, peddelt, vlucht met je mee en was ooit kampioen SLOOT.", "Verhaal", "vlot"],
	["vlag", "SLOOT", "Achter de boot tegen een vriend: om de beurt doet iemand een truc voor. Lukt nadoen niet? Een letter erbij.", "Spelen", "sloot"],
	["vlag", "Fierljeppen", "Links, rechts, links: rennen, in de stok en klimmen. Haal je droog de overkant? In elk dorp ligt een sloot klaar.", "Springen", "fierljep"],
	["foto", "De kalender van Truus", "Zes dieren, twaalf foto's, en haar kano. Kom stil dichtbij. De kalender kun je rondsturen.", "Foto's", "kalender"],
	["zon", "De kano", "Geen motor, wel een peddel. Tik links en rechts op de maat. En de otters blijven gewoon zitten.", "Kijken", "kano"],
	["vlag", "Verstoppertje", "Vier vrienden in de sloten, achter een doos, een parasol, een struik en een hooiberg. Luister wie er giechelt.", "Zoeken", "zoek"],
	["vlag", "Weekend 14: Weer van voren af aan", "Kuikens in de slaapzak, eieren in de sloot, tulpen voor heel het dorp. En het laatste lied.", "Verhaal", "vlot"],
	["zon", "Het is lente", "Bloesem, gele weilanden, en zes kuikens die denken dat jij hun moeder bent. Vaar niet te hard.", "Varen", "lente"],
	["vuurpijl", "Weekend 13: Het jaar uit", "IJsbreken, kunstrijden met een boot, en om twaalf uur vuurpijlen op de tel. Slof telt af.", "Verhaal", "vlot"],
	["vlag", "Weekend 12: Elf november", "Met lampionnen langs de deuren, een stoet van licht door het dorp, en een nieuw liedje. Vier opdrachten.", "Verhaal", "vlot"],
	["beker", "De cup", "Vier of vijf races op rij tegen je vrienden, met punten. En dan het podium op, op de Wijde.", "Racen", "cup"],
	["zon", "Het is herfst", "Rode bomen, geel riet en blaadjes op het water. Ook in het verhaal, vanaf weekend 7.", "Varen", "herfst"],
	["beker", "Race tegen je vrienden", "Sproet, Lange, Krullie en Slof varen mee, op elke baan. Win je, dan worden ze de volgende keer sneller.", "Racen", "races"],
	["noot", "Licht op je boeg", "In het donker schijnt je lamp over het water en langs het riet. Alle boten voeren rood, groen en wit.", "Varen", "nacht"],
	["vlag", "Weekend 11: Oma wordt tachtig", "Een taart op de boeg, een glijbaan op een theeblad, en een plek aan tafel die je moet verdienen. Vier opdrachten.", "Verhaal", "vlot"],
	["beker", "Kies je baan of je achtervolging", "Elf banen en twaalf achtervolgingen, nu met een plaatje. Je beste tijd en je sterren staan erbij.", "Kijken", "races"],
	["vlag", "Het steekspel", "Twee punters, twee stokken met een bal eraan, en vijf man uit het dorp die nog droog zijn.", "Steken", "steek"],
	["zon", "De barbecue", "Worst, burgers en maïs op een half olievat. Draai ze op tijd om, blus de vlammen, en let op de eend.", "Bakken", "bak"],
	["vlag", "Glijbanen op het meer", "Achter de boot over een pijp, een regenboog, tien picknicktafels of een caravan. Trucs bovenop tellen dubbel.", "Glijden", "slalom"],
	["vlag", "Weekend 10: Het optreden", "De band is naar huis. Zeeziek, op de helling. Dus staan jullie zelf op het podium. Vier opdrachten.", "Verhaal", "vlot"],
	["slot", "Trailer erin", "Drie boten achteruit de helling af, en de hele camping kijkt mee. Vergeet de handrem niet.", "Proberen", "trailer"],
	["vlag", "Schansen van alles", "Een hooiwagen, een halve steiger, de frietreclame van Rinus. Vijf soorten. En te vroeg drukken mag nu ook.", "Springen", "schansen"],
	["vlag", "Weekend 9: Met vakantie", "Een zwaai aan het touw, acht haringen, drie zakken piepers en een tent. Naar de overkant! Vier opdrachten.", "Verhaal", "vlot"],
	["foto", "Stuur je sprong rond", "Maak een filmpje van je mooiste sprong: na een trickrun, of met de boot onder pauze. Klaar voor de groepsapp.", "Trickrun", "film"],
	["golf", "Negenhonderd ton piepers", "Bij Zwartsluis vaart een vrachtschip. Hij wijkt voor niemand, maar van zijn golven kun je springen.", "Erheen", "schip"],
	["tent", "Blijven slapen", "Een nieuwe dag met je vrienden die pas de volgende ochtend ophoudt. Neem een tent mee, en geduld.", "Kamperen", "tent"],
	["touw", "Aan het touw", "In elk dorp staat een boom met een touw boven het water. Vasthouden is zwaaien, loslaten is vliegen.", "Slingeren", "touw"],
	["vlag", "Weekend 8: Nummer 13", "Er drijft een voordeur langs het vlot. Van wie is hij, en waarom zoekt Wouter hem ook? Vier nieuwe opdrachten.", "Verhaal", "vlot"],
	["golf", "Surfen zonder touw", "Vlak achter de boot staat een hoge golf. Zoek de lichte plek, gooi het touw weg en surf door zo lang je kunt.", "Surfen", "surf"],
	["vlag", "Zet je eigen baan uit", "Vaar een race voor, in welk dorp je wilt. Stuur hem als link naar een vriend, met jouw tijd erbij.", "Uitzetten", "baan"],
	["brug", "Brugspringen", "Weer een nieuwe dag met je vrienden. Na de patat klimmen jullie met zijn drieën op de leuning van de hoge brug.", "Beginnen", "leuning"],
	["hoepel", "De voordeur", "Iemand is zijn voordeur kwijt. Nummer 13, met bel en brievenbus. Zet hem achter de boot en draai er plat op rond.", "Proberen", "deur"],
	["beker", "De waterspelen", "Keilen, bommetjes, trucs, banaan, watergevecht en een race. Om de beurt op één telefoon, tot er een wint.", "Spelen", "spelen"],
	["zon", "Geen zuchtje wind", "Een nieuwe dag met je vrienden, op water als een spiegel. Na de patat gaat de motor uit en keilen jullie erom.", "Beginnen", "stil"],
	["noot", "Gitaar bij het vuur", "Vijf liedjes, twee duimen. Speel op de maat, dan klapt iedereen mee en gaan ze zingen. Ook na een hele dag.", "Spelen", "gitaar"],
	["vlag", "Weekend 7: Nazomer", "Het vlot krijgt een toegift. Van de brug, keilen om de afwas, en waar blijft die vijfde vriend? Vier opdrachten.", "Verhaal", "vlot"],
	["steen", "Steentje keilen", "Lig stil op open water. Veeg een platte steen weg en tik mee op elke stuiter. Je vriend is na jou.", "Keilen", "keil"],
	["vlieger", "Wind op de Beulaker", "Kitesurfers, windsurfers en een tjalk van honderd jaar oud. Spring tegelijk met een kiter de lucht in.", "Varen", "beulaker"],
	["brug", "Van de brug", "Stop bij een hoge brug en klim met je vrienden op de reling. Drie, twee, één, nu! Wie blijft staan, krijgt een duw.", "Springen", "brug"],
	["zon", "33 graden", "Een hele dag met je vrienden, maar dan bloedheet. Na de patat gaan de emmers ballonnen open.", "Beginnen", "hitte"],
	["ballon", "Het watergevecht", "Vier boten, vier emmers ballonnen. Jij stuurt, je vrienden gooien. Blijf uit de rode ringen, dan blijf je droog.", "Natgooien", "nat"],
	["schaats", "De ijsbaan ligt erin", "Het vriest! Spring met je boot het ijs op en draai een pirouette. Remmen kan niet. Koek en zopie is er wel.", "IJs op", "winter"],
	["hoepel", "Zonder klok", "Achter de boot zolang je wilt. Geen tijd, geen record, en de zon zakt langzaam in het meer.", "Aanhaken", "los"],
	["salto", "De dubbele golf", "Achter de boot start je nu in het water. En roept je maat 'dubbele golf', spring dan bovenop: hoger kom je nergens.", "Varen", "slalom"],
	["beker", "Daag een vriend uit", "Stuur je race als link. Je vriend vaart tegen jouw geest, in dezelfde boot.", "Racen", "race"],
	["vlag", "Het vlot", "Een nieuw verhaal: bouw met je vrienden een zomer lang aan je eigen vlot. 28 opdrachten.", "Beginnen", "vlot"],
	["bank", "Je vlot, jouw smaak", "Ga op je vlot even zitten en kies een vlag, een glijbaan of een hottub. Wie opstaat, haalt patat.", "Bekijken", "thuis"],
	["kwast", "Een naam op je boot", "Achterop staat nu hoe je boot heet, op beide kanten van de motor. Kies in de schuur wat er komt te staan.", "Schuur", "naam"],
	["beker", "De jury", "Doe een truc vlak langs je eigen vlot, varend of achter de boot. Je vrienden geven cijfers. Wouter altijd een zes.", "Proberen", "thuis"],
	["klomp", "Links bij links", "Het verhaal gaat verder: Sjaak is verliefd, en zijn hele inboedel moet naar Kalenberg. Deel 16, vier opdrachten.", "Verhaal", "verhaal"],
	["bank", "De verhuizing", "Een bank, een piano en opa's klok op een schuit achter je boot. Niets staat vast, dus rustig door de bocht.", "Inladen", "sjouw"],
	["trampoline", "Door de tuinen", "Achter de boot dwars door Kalenberg of Giethoorn. Door de was, over een brug, en 27 doelen om te halen.", "Gaan", "dorp"],
	["vuurpijl", "Oudejaarsnacht", "Vuurwerk boven het water, carbid schieten met melkbussen, en een krat vuurpijlen aan boord.", "Aftellen", "oudjaar"],
]


static func fresh() -> bool: return int(Book.open().get_value("last", "nieuws", 0)) < NO


static func seen() -> void:
	Book.open().set_value("last", "nieuws", NO)
	Book.keep()
