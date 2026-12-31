local _,Core=...
local S=Core.Signals
if not S then return end
-- UI translations only: stable spell IDs, settings and commands stay in English.
local cz={
    ["German"]="Němčina",
    ["Language: German"]="Jazyk: Němčina",
    ["Fifth Point | Language: German"]="Fifth Point | Jazyk: Němčina",
    ["Disabled"]="Vypnuto",
    ["Outside combat"]="Mimo boj",
    ["Boot Knife points red"]="Body z Boot Knife červeně",
    ["Empty CP outside combat"]="Prázdné CP mimo boj",
    ["Own icon + top aura available"]="Vlastní ikona + horní aura",
    ["While the actual Boot Knife buff is active. Signature aura is top only."]="Pouze při skutečném buffu Boot Knife. Aura jen nahoře.",
    ["Halo style"]="Styl halo",
    ["Low Profile"]="Nízký profil",
    ["Blade Crescent"]="Čepelový oblouk",
    ["Ground Sweep"]="Světelný oblouk",
    ["Double Trace"]="Dvojitý oblouk",

    ["Energy Halo"]="Halo energie",
    ["Energy Halo settings"]="Nastavení svatozáře",
    ["Enable Energy Halo"]="Zapnout Energy Halo",
    ["Energy number"]="Číslo energie",
    ["Show in Stealth"]="Zobrazit ve Stealth",
    ["Lock Halo"]="Zamknout svatozář",
    ["Unlock Halo"]="Odemknout svatozář",
    ["The Halo is a 2D screen-space arc. It appears only in combat, or optionally in Stealth before combat."]="Halo je 2D oblouk na obrazovce. Zobrazí se jen v boji, případně před bojem ve Stealth.",
    ["While Halo is enabled the classic Energy arc is hidden. Your previous arc preferences stay saved."]="Je-li Halo zapnuté, klasický oblouk je skrytý. Předchozí nastavení zůstává uloženo.",
    ["Preview charge"]="Náhled nabití",
    ["Samples are previews only. Live energy is never guessed when the game restricts the data."]="Ukázky jsou pouze náhledy. Při omezení herních dat se živá energie neodhaduje.",
    ["Back to Resource HUD"]="Zpět na HUD zdrojů",
    ["Enable Halo and unlock it to drag in Canvas. Width and height control the ellipse independently."]="Zapni a odemkni Halo pro přesun na Plátně. Šířka a výška upravují elipsu samostatně.",
    ["Halo layout"]="Rozložení svatozáře",
    ["Halo width"]="Šířka svatozáře",
    ["Halo height"]="Výška svatozáře",
    ["Thickness:"]="Tloušťka:",
    ["Thin"]="Tenká",
    ["Regular"]="Normální",
    ["Bold"]="Výrazná",
    ["Reset Halo layout"]="Obnovit rozložení",
    ["Energy Halo preview"]="Náhled Energy Halo",
    ["Poison"]="Jed",
    ["Poison reminder"]="Připomenutí jedu",
    ["Enable poison reminder"]="Zapnout připomenutí jedu",
    ["Show MH / OH labels"]="Zobrazit označení MH / OH",
    ["Gentle pulse"]="Jemné pulzování",
    ["Lock poison reminder"]="Zamknout připomenutí jedu",
    ["Preview poison reminder"]="Náhled připomenutí jedu",
    ["Hide poison preview"]="Skrýt náhled jedu",
    ["Shows only when a weapon is missing poison. Unknown or unreadable weapon data is ignored."]="Zobrazí se, pouze pokud na zbrani chybí jed. Neznámé nebo nedostupné údaje se ignorují.",
    ["Preview is temporary. Enable and unlock the reminder to arrange it in Canvas."]="Náhled je dočasný. Pro umístění v Canvas připomenutí zapni a odemkni.",

    ["CP shape:"]="Tvar combo bodů:",
    ["Diamond"]="Diamant",
    ["Orb"]="Koule",
    ["Shank Blade"]="Čepel Shank",
    ["Cooldowns"]="Cooldowny",
    ["Profiles"]="Profily",
    ["Ready glow means cooldown recovered, not energy, range or target readiness."]="Záře značí skončený cooldown, nikoli dostatek energie, dosah či vhodný cíl.",
    ["Cooldown Manager source"]="Zdroj Cooldown Manageru",
    ["Manual"]="Ručně",
    ["CDM"]="CDM",
    ["Hybrid"]="Kombinace",
    ["Manual keeps your existing alerts. CDM uses selected Blizzard cooldowns; Hybrid combines both without duplicate readiness cues."]="Ručně zachová stávající aury. CDM převezme vybraná kouzla Blizzardu; Kombinace spojí oba zdroje bez duplicit.",
    ["Blizzard selection"]="Výběr Blizzardu",
    ["Essential cooldowns"]="Hlavní cooldowny",
    ["Utility cooldowns"]="Užitkové cooldowny",
    ["Tracked buffs"]="Sledované buffy",
    ["Numeric cooldowns"]="Číselné odpočty",
    ["Ready glow"]="Záře při připravení",
    ["Refresh Blizzard selection"]="Obnovit výběr Blizzardu",
    ["Choose spells in Blizzard's own Cooldown Manager. FifthPoint reads the saved list; it never changes Blizzard or EllesmereUI settings."]="Vyber kouzla v Blizzard Cooldown Manageru. FifthPoint načte uložený seznam a nikdy nemění nastavení Blizzardu ani EllesmereUI.",
    ["Unavailable or restricted values are never guessed. If the source is unavailable the existing manual alerts remain."]="Nedostupné hodnoty se neodhadují. Pokud zdroj není dostupný, ruční aury zůstanou.",
    ["Cooldown icon layout"]="Rozložení ikon cooldownů",
    ["Icon size"]="Velikost ikon",
    ["Icon spacing"]="Rozestup ikon",
    ["Icons per row"]="Ikony na řádek",
    ["Reset CDM layout"]="Obnovit rozložení CDM",
    ["Lock cooldown row"]="Zamknout řádek cooldownů",
    ["Use Canvas to keep the preview visible while arranging your combat HUD."]="Použij Plátno pro viditelný náhled při nastavování bojového HUDu.",
    ["Waiting for Blizzard CDM"]="Čekání na Blizzard CDM",
    ["Blizzard cache"]="Blizzard cache",
    ["Active layout"]="Aktivní rozložení",
    ["Default layout"]="Výchozí rozložení",
    ["Layout not loaded"]="Rozložení nenačteno",
    ["Layout unreadable"]="Rozložení nečitelné",
    ["Layout switching"]="Změna rozložení",
    ["Static API unavailable"]="API není dostupné",
    ["No categories"]="Bez kategorií",
    ["Ready"]="Připraveno",
    ["No selected spells"]="Žádná vybraná kouzla",
    ["No CDM API"]="CDM API není dostupné",
    ["Unavailable"]="Nedostupné",
    ["spells"]="kouzel",
    ["Cooldowns preview"]="Náhled cooldownů",
    ["Share your combat profile"]="Sdílení bojového profilu",
    ["Export a text code to share with your guild. Copy it from the field below, or paste a code and validate it."]="Exportuj textový kód pro gildu. Zkopíruj jej z pole nebo vlož jiný kód a ověř ho.",
    ["Export profile"]="Exportovat profil",
    ["Validate code"]="Ověřit kód",
    ["Import layout too"]="Importovat také rozložení",
    ["By default, import preserves your positions, sizes and CP shape. The Import button changes your current character's combat preferences."]="Import standardně zachová polohy, velikosti a tvar combo bodů. Tlačítko Import změní bojové nastavení této postavy.",
    ["Import profile"]="Importovat profil",
    ["Export your current profile before importing or applying a preset. Paste only FifthPoint profile codes."]="Před importem/předvolbou exportuj vlastní profil. Vkládej jen kódy FifthPoint.",
    ["Combat presets"]="Bojové předvolby",
    ["Assassination"]="Assassination",
    ["Combat"]="Combat",
    ["Subtlety"]="Subtlety",
    ["Select a specialization and activity. A preset changes alert selections, not your personal layout or Energy settings."]="Vyber specializaci a aktivitu. Předvolba změní výběr aur, ne rozložení či Energy.",
    ["Apply selected preset"]="Použít předvolbu",
    ["Presets are optional starting points, not automated rotations. Unlearned spells are never presented as ready."]="Předvolby jsou volitelné výchozí nastavení, nikoli automatická rotace. Nenaučená kouzla se nezobrazují jako připravená.",
    ["Profile exported."]="Profil exportován.",
    ["Profile imported."]="Profil importován.",
    ["Preset applied."]="Předvolba použita.",
    ["Leave combat to change profiles."]="Opusť boj pro změnu profilu.",
    ["Invalid or incompatible profile code."]="Neplatný nebo nekompatibilní kód profilu.",
    ["Profile must be restored outside combat."]="Profil obnov mimo boj.",
    ["Unknown combat preset."]="Neznámá bojová předvolba.",
    ["Profile code is valid."]="Kód profilu je platný.",
    ["Test"]="Test",
    ["Live auras"]="Živé aury",
    ["native"]="nativní",
    ["readable only"]="pouze čitelné",
    ["not learned"]="nenaučeno",
    ["combat only"]="pouze v boji",
    ["Fifth Point | Language: English"]="Fifth Point | Jazyk: Angličtina",
    ["Fifth Point | Language: Czech"]="Fifth Point | Jazyk: Čeština",
    ["Combat check:"]="Kontrola boje:",
    ["events registered"]="registrovaných událostí",
    ["native aura slots"]="nativních slotů aur",
    ["textures"]="textur",
    ["Fifth Point | Startup has not completed."]="Fifth Point | Spuštění nebylo dokončeno.",
    ["Fifth Point | No load issues detected. Check live procs in combat."]="Fifth Point | Při načtení nebyly nalezeny problémy. Ověř procy v boji.",

    [" • TIMER SAMPLE"]=" • UKÁZKA ČASOVAČE",
    ["< Prev"]="< Předch.",
    ["< Previous"]="< Předch.",
    ["A real countdown only appears when the client provides readable cooldown time. Purple diamonds indicate confirmed Premeditation point gains."]="Skutečný odpočet se zobrazí, jen když hra poskytne čas cooldownu. Fialové diamanty značí potvrzené body z Premeditation.",
    ["Above"]="Nad",
    ["Action bar highlights"]="Zvýraznění na liště schopností",
    ["After a parry, while Riposte is usable against your target."]="Po odražení útoku, když lze na cíl použít Riposte.",
    ["Alert sound"]="Zvuk upozornění",
    ["All artwork"]="Vše",
    ["All auras"]="Všechny aury",
    ["Ambush and Garrote follow Ghostly Strike. Button highlights work independently of the light effects."]="Ambush a Garrote reagují na Ghostly Strike. Zvýraznění tlačítek funguje nezávisle na aurách.",
    ["Ambush aura"]="Ambush aura",
    ["Ambush icon"]="Ikona Ambush",
    ["Artwork"]="Grafika",
    ["Aspect / thickness"]="Poměr / tloušťka",
    ["Auras"]="Aury",
    ["Axis"]="Osy",
    ["Below"]="Pod",
    ["Bold"]="Tučné",
    ["Bottom"]="Dole",
    ["Canvas"]="Plátno",
    ["Catalog diagnostic"]="Kontrola katalogu",
    ["Catalog includes disabled spells. Cooldown preview also shows two purple Premeditation points."]="Katalog zahrnuje i vypnutá kouzla. Náhled cooldownu ukáže také dva fialové body Premeditation.",
    ["Center"]="Střed",
    ["Center X"]="Střed X",
    ["Center Y"]="Střed Y",
    ["Center axes"]="Středové osy",
    ["Choose any spell. Enabled effects appear when their conditions are satisfied."]="Vyber kouzlo. Zapnuté efekty se zobrazí po splnění podmínek.",
    ["Choose visual"]="Vybrat grafiku",
    ["Circle"]="Kruh",
    ["Circle radius"]="Poloměr kruhu",
    ["Clean"]="Čisté",
    ["Click an artwork to select it for this spell."]="Klikni na grafiku, kterou chceš pro kouzlo použít.",
    ["Color gained points"]="Obarvit získané body",
    ["Combo off"]="Combo vyp",
    ["Combo on"]="Combo zap",
    ["Combo points preview"]="Náhled combo bodů",
    ["Combo threshold"]="Počet combo bodů",
    ["Cooldown time"]="Čas cooldownu",
    ["Czech"]="Čeština",
    ["Diagnostics"]="Diagnostika",
    ["Drag the aura to move it or scroll over it to resize. Move the menu aside if necessary."]="Přetáhni auru nebo změň velikost kolečkem myši. Podle potřeby posuň menu.",
    ["Edit aura"]="Upravit auru",
    ["Editing and testing"]="Úpravy a testování",
    ["Enable aura"]="Zapnout auru",
    ["Enable finisher hints"]="Zapnout tipy na finishery",
    ["Enable highlights"]="Zapnout zvýraznění",
    ["Enable live auras"]="Zapnout živé aury",
    ["Enable numeric countdown"]="Zapnout číselný odpočet",
    ["Enable resource HUD"]="Zapnout combo HUD",
    ["Energy arc"]="Oblouk energie",
    ["Energy numbers"]="Číslo energie",
    ["English"]="Angličtina",
    ["FIFTH POINT / CANVAS"]="FIFTH POINT / PLÁTNO",
    ["Fade final seconds"]="Mizení (poslední sekundy)",
    ["Fade timed effects"]="Postupné mizení",
    ["Fantasy"]="Fantasy",
    ["Fifth Point | Leave combat to edit auras."]="Fifth Point | Pro úpravu aur opusť boj.",
    ["Fifth Point | Open settings outside combat."]="Fifth Point | Nastavení otevři mimo boj.",
    ["Fifth Point | Unknown spell. Use /fifth list."]="Fifth Point | Neznámé kouzlo. Použij /fifth list.",
    ["Find spell (Auras)"]="Najít kouzlo (Aury)",
    ["Finisher hints"]="Tipy na finishery",
    ["Follow ring"]="Podle kruhu",
    ["Follow shared ring"]="Podle společného kruhu",
    ["Font size"]="Velikost písma",
    ["Font:"]="Písmo:",
    ["Full settings"]="Celé nastavení",
    ["Game"]="Herní",
    ["Garrote aura"]="Garrote aura",
    ["Garrote icon"]="Ikona Garrote",
    ["Ghostly + Ambush aura"]="Ghostly + Ambush aura",
    ["Ghostly + Ambush icon"]="Ghostly + Ambush ikona",
    ["Ghostly + Garrote aura"]="Ghostly + Garrote aura",
    ["Ghostly + Garrote icon"]="Ghostly + Garrote ikona",
    ["Ghostly Strike opener  |  One alert replaces separate opener cues"]="Ghostly Strike opener | Jedno upozornění místo samostatných",
    ["Glow:"]="Záře:",
    ["Grid"]="Mřížka",
    ["Grid spacing"]="Rozestup mřížky",
    ["HUD ring"]="Kruh HUD",
    ["Hide Premed sample"]="Skrýt ukázku Premed",
    ["Hide spell timer sample"]="Skrýt ukázku času kouzla",
    ["Hide timer sample"]="Skrýt časovač",
    ["Hints use your thresholds plus readable readiness, combo points and energy."]="Tipy zohledňují zvolený počet bodů, dostupnost schopností a energii, pokud je hra poskytuje.",
    ["Horizontal offset"]="Vodorovný posun",
    ["Icon + aura"]="Ikona + aura",
    ["Icon only"]="Pouze ikona",
    ["Icons"]="Ikony",
    ["Independent text style. The default center is inside the resource arc, toward your character."]="Samostatný styl textu. Výchozí střed je uvnitř oblouku směrem k postavě.",
    ["Language: Czech"]="Jazyk: Čeština",
    ["Language: English"]="Jazyk: Angličtina",
    ["Layout guides  |  Edit only"]="Vodítka | Jen při úpravách",
    ["Left"]="Vlevo",
    ["Left-click: Open / close editor"]="Levý klik: Otevřít / zavřít editor",
    ["Live"]="Živě",
    ["Live off"]="Živě vypnuto",
    ["Lock"]="Zamknout",
    ["Lock catalog"]="Zamknout katalog",
    ["Lock combo points"]="Zamknout combo body",
    ["Lock enabled"]="Zamknout zapnuté",
    ["Locked"]="Zamčeno",
    ["Master opacity"]="Celkové krytí",
    ["Natural"]="Přirozený",
    ["Next >"]="Další >",
    ["Next Ambush or Garrote can ignore Stealth during this opener buff; energy, range and positioning still apply."]="Další Ambush nebo Garrote během tohoto buffu nevyžaduje Stealth. Energie, dosah a pozice stále rozhodují.",
    ["No enabled elements. Check spells or enable combo points to preview them."]="Nic není zapnuto. Zaškrtni kouzla nebo zapni combo body pro náhled.",
    ["Normal"]="Běžné",
    ["Numeric timers only. Native aura text uses client-owned time; readable cooldowns use real seconds. Timers tab has live layout samples, size, font and positioning."]="Pouze číselné časovače. Čas aury určuje hra, cooldown používá skutečné sekundy. V Časovačích nastavíš písmo, velikost a pozici.",
    ["Numeric timers, cooldown display and fade are independent per spell. Open Timers to edit font, size and position."]="Čas, cooldown a mizení lze nastavit pro každé kouzlo zvlášť. Písmo, velikost a pozici uprav v Časovačích.",
    ["Off"]="Vyp",
    ["Offsets are relative to the selected aura. Use Canvas (top of editor) to move the menu out of the way. A preview is illustrative, never a live cooldown."]="Posuny jsou vůči vybrané auře. Plátno v horním menu uvolní obrazovku. Náhled je ukázka, ne skutečný cooldown.",
    ["On"]="Zap",
    ["Only in combat"]="Pouze v boji",
    ["Opacity"]="Krytí",
    ["Open Fifth Point"]="Otevřít FifthPoint",
    ["Optional light during the Ghostly Strike button highlight."]="Volitelná aura při aktivním upozornění Ghostly Strike.",
    ["Optional light while Shank is usable against your target."]="Volitelná aura, když lze na cíl použít Shank.",
    ["Options"]="Nastavení",
    ["Orientation and curvature"]="Orientace a zakřivení",
    ["Original spell-identity art. Select a glyph or signature matching your spell."]="Originální grafika kouzel. Vyber ikonu nebo auru pro zvolené kouzlo.",
    ["Own ability glyph"]="Vlastní ikona kouzla",
    ["Own icon + signature aura available"]="Dostupná vlastní ikona i aura",
    ["Own icon only • no signature aura"]="Pouze vlastní ikona, bez aury",
    ["Own radius"]="Vlastní poloměr",
    ["Own signature aura"]="Vlastní aura",
    ["Own spell icon"]="Vlastní ikona",
    ["Pair"]="Pár",
    ["Place unlocked:"]="Umístit odemčené:",
    ["Position and size  |  Signature shapes share the common ring"]="Pozice a velikost | Aury sdílejí společný kruh",
    ["Position:"]="Pozice:",
    ["Premed before combat"]="Premed i mimo boj",
    ["Premed gained"]="Premed body",
    ["Premed ready"]="Premed připr.",
    ["Premeditation cooldown timer"]="Časovač cooldownu Premeditation",
    ["Premeditation effect"]="Efekt Premeditation",
    ["Premeditation glow intensity"]="Intenzita záře Premeditation",
    ["Premeditation • TIMER SAMPLE"]="Premeditation • UKÁZKA ČASOVAČE",
    ["Preview"]="Náhled",
    ["Preview Premed timer + 2 gained CP"]="Náhled Premed času + 2 získané body",
    ["Preview active"]="Náhled aktivní aury",
    ["Preview checked HUD"]="Náhled zapnutých aur",
    ["Preview cooldown"]="Náhled cooldownu",
    ["Preview enabled"]="Náhled zapnutých",
    ["Preview full catalog"]="Náhled katalogu",
    ["Preview spell timer"]="Náhled času kouzla",
    ["Preview timer sample"]="Náhled časovače",
    ["Print status"]="Vypsat stav",
    ["Pulse glow"]="Pulzující záře",
    ["Pulse glow at 5/5"]="Pulzování při 5/5",
    ["Pulse violet glow"]="Pulzující fialová záře",
    ["Radius"]="Poloměr",
    ["Ready when learned, usable and off its own cooldown. Range and facing may still matter."]="Po naučení, pokud je kouzlo použitelné a mimo vlastní cooldown. Dosah a pozice mohou rozhodovat.",
    ["Reset appearance"]="Obnovit vzhled",
    ["Reset layout"]="Obnovit rozložení",
    ["Resource HUD"]="Combo HUD",
    ["Resource HUD preview"]="Náhled combo HUD",
    ["Right"]="Vpravo",
    ["Right-drag: Move minimap icon"]="Pravým tlačítkem přetáhni ikonu minimapy",
    ["Ring"]="Kruh",
    ["Run audit"]="Spustit kontrolu",
    ["SPELL CATALOG   •   I = icon  A = aura"]="KATALOG KOUZEL • I = ikona A = aura",
    ["Screen center"]="Střed obrazovky",
    ["Select in list or drag unlocked effects. Scroll to resize."]="Vyber v seznamu nebo přetáhni odemčený efekt. Kolečkem měníš velikost.",
    ["Shared signature ring"]="Společný kruh aury",
    ["Show cooldown"]="Zobrazit cooldown",
    ["Shown only while the matching aura is active."]="Zobrazuje se pouze během odpovídající aktivní aury.",
    ["Shows the active Slice and Dice buff (either rank), not whether it can be cast."]="Ukazuje aktivní buff Slice and Dice (libovolná úroveň), ne dostupnost seslání.",
    ["Shows when you are actually stealthed, including before combat and Vanish. Hides on leaving stealth."]="Zobrazuje skutečný Stealth včetně doby před bojem a Vanish. Po opuštění Stealth zmizí.",
    ["Side gap"]="Rozestup stran",
    ["Sides"]="Po stranách",
    ["Signal behaviour"]="Chování upozornění",
    ["Signature aura (where available)"]="Vlastní aura (pokud dostupná)",
    ["Size"]="Velikost",
    ["Snap:"]="Přichytit:",
    ["Snap: Off"]="Přichytit: Vyp",
    ["Spell"]="Kouzlo",
    ["Spell color"]="Barva kouzla",
    ["Spell timer • selected spell"]="Časovač vybraného kouzla",
    ["Spell:"]="Kouzlo:",
    ["Start test"]="Spustit test",
    ["Start test for one spell, or Preview enabled to show the checked HUD. Unlock enabled lets you drag or resize those effects. Use /fifth test all only to inspect the full catalog."]="Spusť test jednoho kouzla nebo náhled zapnutých aur. Odemkni je pro přesun či změnu velikosti. /fifth test all zobrazí celý katalog.",
    ["Start test to edit the effect directly on screen."]="Spusť test pro úpravu efektu přímo na obrazovce.",
    ["Stop"]="Stop",
    ["Stop preview"]="Ukončit náhled",
    ["Stop test"]="Ukončit test",
    ["Style sample (live layout via Preview)."]="Ukázka vzhledu (rozložení přes Náhled).",
    ["Testing"]="Testování",
    ["Timer"]="Časovač",
    ["Timer settings"]="Nastavit čas",
    ["Timers"]="Časovače",
    ["Timers and readable effects"]="Časovače a dostupné efekty",
    ["Top"]="Nahoře",
    ["Unified painted-metal diamonds"]="Kovové diamanty",
    ["Unlock"]="Odemknout",
    ["Unlock catalog"]="Odemknout katalog",
    ["Unlock combo points"]="Odemknout combo body",
    ["Unlock enabled"]="Odemknout zapnuté",
    ["Unlock to drag or resize. Stop test to return to live alerts."]="Odemkni pro přesun a změnu velikosti. Ukončením testu vrátíš živé aury.",
    ["Unlock to test and move or resize this spell. Drag the menu itself to move it aside."]="Odemkni kouzlo pro test, přesun a změnu velikosti. Menu můžeš odtáhnout stranou.",
    ["Unlocked"]="Odemčeno",
    ["Use /fifth outside combat. Close Settings to see the full preview."]="Použij /fifth mimo boj. Zavřením Nastavení zobrazíš celý náhled.",
    ["Vertical offset"]="Svislý posun",
    ["While the Holy Strength weapon enchant buff is active."]="Když je aktivní buff Holy Strength z enchantu zbraně.",
    ["While the critical strike bonus from a kill is active."]="Když je aktivní bonus ke kritickému zásahu po zabití.",
    ["X offset"]="Posun X",
    ["Y offset"]="Posun Y",
    ["Your changes are saved per character. Closing this window or entering combat returns to live alerts."]="Změny se ukládají pro každou postavu zvlášť. Zavření okna nebo začátek boje vrátí živé aury.",
    ["cooldown sim"]="ukázka cooldownu",
}
function S:L(text)
    if type(text)~="string" or not self.db then return text end
    local german=self.db.language=="deDE"
    local dictionary=german and self.deDE or (self.db.language=="csCZ" and cz)
    if not dictionary then return text end
    if dictionary[text] then return dictionary[text] end
    -- Preserve WoW markup; translate the text inside a complete color span.
    local color,value=text:match("^(|c%x%x%x%x%x%x%x%x)(.-)|r$")
    if color then return color..self:L(value).."|r" end
    local left,separator,right=text:match("^(.-)(%s+/%s+)(.+)$")
    if left then return self:L(left)..separator..self:L(right) end
    for _,prefix in ipairs({"Font:","Position:","Snap:","Spell:","Glow:","CP shape:","Thickness:"}) do
        if text:sub(1,#prefix+1)==prefix.." " then
            return self:L(prefix).." "..self:L(text:sub(#prefix+2))
        end
    end
    local n=text:match("^(%d+) checked spells$")
    if n then return n..(german and " aktivierte Zauber" or " zapnutých kouzel") end
    n=text:match("^(%d+) matches$")
    if n then return n..(german and " Treffer" or " výsledků") end
    local count,rest=text:match("^(%d+/5%s+)(.*)$")
    if count then return count..self:L(rest) end
    local badge,art=text:match("^(%[AURA%]) (.+)$")
    if badge then return "[AURA] "..self:L(art) end
    badge,art=text:match("^(%[ICON%]) (.+)$")
    if badge then return (german and "[SYMBOL] " or "[IKONA] ")..self:L(art) end
    local name=text:match("^(.-) glyph$")
    if name then return name..(german and " • Symbol" or " • ikona") end
    local suffixes=german and {[" (ready)"]=" (bereit)",[" (active)"]=" (aktiv)",[" (buff)"]=" (Buff)",[" (proc)"]=" (Proc)",[" (target debuff)"]=" (Ziel-Debuff)"} or {[" (ready)"]=" (připraveno)",[" (active)"]=" (aktivní)",[" (buff)"]=" (buff)",[" (proc)"]=" (proc)",[" (target debuff)"]=" (debuff cíle)"}
    for ending,translation in pairs(suffixes) do
        if text:sub(-#ending)==ending then return text:sub(1,-#ending-1)..translation end
    end
    if german and text:sub(1,9)=="ROGUE HUD" then return "SCHURKEN-HUD"..text:sub(10) end
    return text
end

-- Czech search is case- and accent-insensitive, and also matches English names.
local accent={["ä"]="ae",["ö"]="oe",["ü"]="ue",["Ä"]="ae",["Ö"]="oe",["Ü"]="ue",["ß"]="ss",["ẞ"]="ss",["á"]="a",["č"]="c",["ď"]="d",["é"]="e",["ě"]="e",["í"]="i",["ň"]="n",["ó"]="o",["ř"]="r",["š"]="s",["ť"]="t",["ú"]="u",["ů"]="u",["ý"]="y",["ž"]="z",["Á"]="a",["Č"]="c",["Ď"]="d",["É"]="e",["Ě"]="e",["Í"]="i",["Ň"]="n",["Ó"]="o",["Ř"]="r",["Š"]="s",["Ť"]="t",["Ú"]="u",["Ů"]="u",["Ý"]="y",["Ž"]="z"}
function S:SearchText(text)
    for from,to in pairs(accent) do text=text:gsub(from,to) end
    text=string.lower(text)
    if self.db and self.db.language=="deDE" then return (text:gsub("ae","a"):gsub("oe","o"):gsub("ue","u")) end
    return text
end

-- Strong references matter: a Lua wrapper for a native widget may otherwise
-- be collected even while the client still owns the region. All registered
-- regions belong to FifthPoint and live for the lifetime of the addon.
local localizedFonts={}
local buttonFonts={}
local faces={}
local fontRoot="Interface\\AddOns\\FifthPoint\\fonts\\"
local function fontPath(bold,alternate)
    return fontRoot..(alternate and "NotoSansDisplay-" or "NotoSans-")..(bold and "Bold.ttf" or "Regular.ttf")
end
local function normalPath(path)
    return type(path)=="string" and path:gsub("\\","/"):lower() or ""
end
local function getFont(widget)
    if not widget or type(widget.GetFont)~="function" then return end
    local ok,path,size,flags=pcall(widget.GetFont,widget)
    if ok and type(path)=="string" and path~="" and type(size)=="number" and size>0 then return path,size,flags or "" end
end
local function setVerified(widget,path,size,flags)
    if not widget or type(widget.SetFont)~="function" then return false end
    local ok,result=pcall(widget.SetFont,widget,path,size,flags)
    if not ok or result==false then return false end
    -- A successful pcall (or even true) is not sufficient if the client kept
    -- an inherited/old face. Verify the actual client-reported file and size.
    local actual,actualSize=getFont(widget)
    return normalPath(actual)==normalPath(path) and actualSize and math.abs(actualSize-size)<1
end
local function applyFont(widget,entry,cz,alternate)
    if not entry.path then return false end
    if not cz then
        local restored=setVerified(widget,entry.path,entry.size,entry.flags)
        entry.mode=restored and "en" or nil
        entry.applied=restored and false or nil
        return restored
    end
    local candidates=alternate and {true} or {false,true}
    for _,fallback in ipairs(candidates) do
        if setVerified(widget,fontPath(entry.bold,fallback),entry.size,entry.flags)
          or setVerified(widget,fontPath(entry.bold,fallback),entry.size,"") then
            entry.mode=fallback and "alternate" or "czech"
            entry.applied=true
            return true
        end
    end
    setVerified(widget,entry.path,entry.size,entry.flags)
    entry.mode="fallback";entry.applied=nil
    return false
end
function S:LocalizeFont(widget,bold)
    if not widget or type(widget.SetFont)~="function" or localizedFonts[widget] then return end
    local path,size,flags=getFont(widget)
    if not path then return end
    local entry={path=path,size=size,flags=flags,bold=bold==true,mode="en",applied=false}
    localizedFonts[widget]=entry
    if self.db and (self.db.language=="csCZ" or self.db.language=="deDE") then applyFont(widget,entry,true) end
end
local function localFace(base)
    if faces[base] then return faces[base] end
    local path,size,flags=getFont(base)
    if not path or type(CreateFont)~="function" then return end
    local name="FifthPointCzechButtonFont"..tostring(#S.czButtonFaces+1)
    local ok,copy=pcall(CreateFont,name)
    if not ok or not copy or type(copy.CopyFontObject)~="function" then return end
    local copied=pcall(copy.CopyFontObject,copy,base)
    if not copied then return end
    S.czButtonFaces[#S.czButtonFaces+1]=copy
    if not applyFont(copy,{path=path,size=size,flags=flags,bold=true},true) then return end
    faces[base]=copy
    return copy
end
S.czButtonFaces={}
local function applyButton(button,entries,cz)
    for _,entry in ipairs(entries) do
        local target=cz and entry.copy or entry.base
        local ok=pcall(button[entry.setter],button,target)
        local read,actual=pcall(button[entry.getter],button)
        entry.applied=ok and read and actual==target and cz or nil
    end
end
function S:LocalizeButtonFont(button)
    local entries={}
    for _,state in ipairs({"Normal","Highlight","Disabled"}) do
        local getter="Get"..state.."FontObject"
        local setter="Set"..state.."FontObject"
        if type(button[getter])=="function" and type(button[setter])=="function" then
            local ok,base=pcall(button[getter],button)
            if ok and base then
                local copy=localFace(base)
                if copy then entries[#entries+1]={base=base,copy=copy,setter=setter,getter=getter} end
            end
        end
    end
    if #entries>0 then
        buttonFonts[button]=entries
        if self.db and (self.db.language=="csCZ" or self.db.language=="deDE") then applyButton(button,entries,true) end
    elseif type(button.GetFontString)=="function" then
        local ok,fs=pcall(button.GetFontString,button)
        if ok then self:LocalizeFont(fs,true) end
    end
end
function S:RefreshLocalizedFonts()
    local cz=self.db and (self.db.language=="csCZ" or self.db.language=="deDE")
    for widget,entry in pairs(localizedFonts) do applyFont(widget,entry,cz) end
    for button,entries in pairs(buttonFonts) do applyButton(button,entries,cz) end
end

-- Force text to rebuild after a face change. If the engine reports a blank
-- visible glyph run, retry the independent fallback face. Preserve readable
-- text using transliteration only if both bundled faces fail to render.
local function plainLocalized(text)
    local upper={["Ä"]="Ae",["Ö"]="Oe",["Ü"]="Ue",["ẞ"]="SS",["Á"]="A",["Č"]="C",["Ď"]="D",["É"]="E",["Ě"]="E",["Í"]="I",["Ň"]="N",["Ó"]="O",["Ř"]="R",["Š"]="S",["Ť"]="T",["Ú"]="U",["Ů"]="U",["Ý"]="Y",["Ž"]="Z"}
    for from,to in pairs(accent) do text=text:gsub(from,upper[from] or to) end
    return text
end
local function nonblank(text)
    return type(text)=="string" and text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("%S")~=nil
end
local function visibleWidth(widget)
    if type(widget.IsVisible)=="function" then
        local ok,v=pcall(widget.IsVisible,widget)
        if not ok or v~=true then return end
    end
    if type(widget.GetStringWidth)=="function" then
        local ok,width=pcall(widget.GetStringWidth,widget)
        if ok and type(width)=="number" then return width end
    end
end
function S:PaintLocalizedText(widget,text,force)
    if type(text)~="string" then text="" end
    local entry=localizedFonts[widget]
    local cz=self.db and (self.db.language=="csCZ" or self.db.language=="deDE")
    if force then widget:SetText("") end
    widget:SetText(text)
    if not cz or not nonblank(text) then return end
    if entry then
        if entry.mode=="fallback" or visibleWidth(widget)==0 then
            if entry.mode~="alternate" and applyFont(widget,entry,true,true) then
                widget:SetText("");widget:SetText(text)
            end
            if entry.mode=="fallback" or visibleWidth(widget)==0 then
                setVerified(widget,entry.path,entry.size,entry.flags)
                entry.mode="fallback"
                widget:SetText("");widget:SetText(plainLocalized(text))
            end
        end
    elseif buttonFonts[widget] and type(widget.GetFontString)=="function" then
        local ok,fs=pcall(widget.GetFontString,widget)
        if ok and fs and visibleWidth(fs)==0 then
            -- A button's active region may be reset to the template by the
            -- client. Retry directly on the region without altering globals.
            self:LocalizeFont(fs,true)
            local fe=localizedFonts[fs]
            if fe then applyFont(fs,fe,true,true) end
            widget:SetText("");widget:SetText(text)
            if visibleWidth(fs)==0 then widget:SetText(plainLocalized(text)) end
        end
    end
end
