FIFTHPOINT 1.0.0 – ČESKÝ NÁVOD
World of Warcraft: Forever 1.60.1 / Interface 16001

INSTALACE
1. Ukonči WoW a zazálohuj složku WTF.
2. Rozbal hráčský ZIP do Interface/AddOns. Složka se musí jmenovat FifthPoint.
   Nepoužívej zdrojový GitHub ZIP. Při aktualizaci nahraď celý adresář
   AddOns/FifthPoint; nemaž uložená nastavení ve WTF.
3. Ve hře otevři editor kliknutím na ikonu u minimapy nebo příkazem /fifth.
4. V horní liště nebo v Options klikni na Language: English.
   Přepíná angličtinu, češtinu a němčinu. Příkazy /fifth cz, /fifth en a /fifth de.
   Jazyk a ostatní nastavení se ukládají pro každou postavu zvlášť.

AURY A GRAFIKA
V Aury vyber schopnost, zapni její auru a vyber vlastní ikonu nebo auru.
Názvy kouzel zůstávají anglické, aby odpovídaly názvům ve hře.
Záři, pulzování, velikost, pozici a další možnosti nastavíš jednotlivě.
V Grafika lze hledat ikony i aury anglicky i česky, bez ohledu na diakritiku.

PLÁTNO A POZICE
Spusť náhled zapnutých aur a odemkni ty, které chceš přesunout. Odemčené
efekty přetahuj myší; kolečkem měň velikost. Volitelná vodítka Plátna
(mřížka, kruh a středové osy) mají nastavitelné rozměry a střed.
Přichycení lze zapnout na mřížku, kruh nebo osy. Tlačítka Střed, Nahoře,
Dole, Vlevo, Vpravo a Pár umístí vybraný odemčený efekt. Vodítka jsou
pomůcky pro obrazovku, nikoli světové objekty, a mimo úpravy se nezobrazují.
Zavření editoru, začátek boje nebo teleport ukončí test.

COMBO HUD
V záložce Combo HUD vyber Diamant, Kouli nebo Čepel Shank. Všechny
režimy mají zlaté/fialové/šedé body a čtyři orientace. Volitelně přidej
oblouk a číselnou hodnotu energie. Pokud je Premeditation dostupné,
body mají fialovou pulzující záři; při nedostupnosti šedou. Skutečně
získané body z Premeditation se zbarví fialově. Žádné body se neodhadují.
Lze zapnout také poradní tipy na finishery podle zvoleného počtu bodů.

GHOSTLY STRIKE
V Aury > Ghostly Strike zvol Garrote aura, Ambush aura nebo jednu z ikon.
Spojený vizuál nahrazuje duplicitní upozornění na opener. Sleduje aktivní
buff, který dovolí další Ambush nebo Garrote bez Stealth. Energie, dosah,
zbraň a pozice stále rozhodují o možnosti seslání. Aktuální Stealth má
vlastní upozornění i mimo boj.

ČASOVAČE
V záložce Časovače lze pro vybranou auru a zvlášť pro Premeditation měnit
písmo, velikost, umístění a posuny. Náhled je pouze ukázka; skutečný
cooldown se ukáže, když klient poskytne potřebná data.

COOLDOWNY A PROFILY
Ve Cooldowny (/fifth cdm) zvol ruční výběr, CDM nebo kombinaci bez
duplicit. FifthPoint načte vybrané cooldowny Blizzardu a volitelně buffy,
aniž by upravil jeho nastavení. Pokud CDM není dostupný, ruční aury zůstanou.
V Profily (/fifth profiles) exportuj textový kód, sdílej jej s gildou,
nebo vlož a ověř kód před importem. Import rozložení je volitelný.
Předvolby PvP/PvE pro tři specializace mění výběr aur, ne rozložení.
Nový Energy Halo (/fifth halo) je volitelný zlatý otevřený oblouk v prostoru obrazovky.
Zobrazuje se při boji, volitelně také ve Stealth. Lze upravit jeho pozici,
šířku, výšku, tloušťku a zobrazení čísla. Původní oblouk zůstává.
Volitelná připomínka jedu (/fifth poison) je jedna zelená ampule (3C), jen pokud na vhodné
vybavené zbrani chybí jed. Volitelné nápisy MH vlevo a OH vpravo jen pro chybějící jed a pulzování. Po
nanesení jedů připomínka zmizí. Addon jedy nikdy sám nenanáší.

TESTOVÁNÍ
/fifth audit vypíše technickou diagnostiku, /fifth test all zobrazí celý
katalog. /fifth stop ukončí náhled. Při chybě pošli přesné znění první
Lua chyby a výstup /fifth audit spolu s verzí hry a addonu.
Tato verze je beta. Automatické simulace nenahrazují test přímo ve hře.

VOLITELNÉ ENERGY HALO
  Otevři /fifth halo nebo HUD zdrojů > Nastavení svatozáře.
  Zapnuté Halo je široká 2D elipsa v boji, volitelně také ve Stealth před
  bojem. Mimo boj se jinak nezobrazuje. Pokud hra znepřístupní energii
  nebo její maximum, Halo se skryje. Samostatně lze nastavit číslo energie,
  tloušťku, šířku, výšku a polohu X/Y. Odemkni pro přesun na Plátně.
  V náhledu lze zvolit 0/25/65/100 %. Nejde o živé hodnoty.
  Halo funguje nezávisle na combo bodech. Klasický oblouk energie zůstává
  uložen a při zapnutém Halo je pouze skrytý. Vypnutím Halo se obnoví.

České rozhraní používá přibalené písmo Noto Sans Display s českou diakritikou.
Při omezených údajích energie využívá Energy Halo nativní křivky klienta,
pokud jsou dostupné; stav zobrazuje příkaz /fifth audit.

Halo energie: Nízký profil, Čepelový oblouk (výchozí), Světelný oblouk
a Dvojitý oblouk. Všechny čtyři styly mají tři tloušťky a vlastní náhled.

CDM načítá výběr z rozložení Blizzardu i při neaktualizované cache.
Příkaz /fifth audit ukazuje zdroj a počet kouzel.


AKTUALIZACE 1.0.0
Tři malované tvary combo bodů s výraznou samostatnou fialovou září Premeditation.
Potvrzené body z Boot Knife jsou červené, Premeditation zůstává fialové.
Prázdné body mimo boj standardně zmizí, kromě Stealth. Combo HUD a připomínka
jedů se skryjí při otevření hlavních herních oken. Crusader a HUD rotace
byly odstraněny; starší data rotace se při importu profilu ignorují.
