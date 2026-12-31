# Fifth Point 1.0.0

An independent, display-only combat HUD for Rogue players in **World of Warcraft: Forever 1.60.1 (Interface 16001)**. Built around a customizable circular layout and original hand-painted, WoW-inspired artwork. It keeps combat information near your character without automating gameplay.

![Fifth Point logo](docs/FifthPoint-400.png)

## Features

- **46 configurable signals**: ability readiness, reactive effects, active buffs and procs, using client-reported spell states.
- **37 original painted glyphs**, plus six side/top Signature Aura pairs and a top-only Boot Knife aura. Ghostly Strike can be combined with Garrote or Ambush to present the actual opener buff as one cue.
- **Combo Points:** Diamond, Orb and Shank Blade, four orientations, optional full-point pulse and finisher threshold hints. Confirmed Premeditation gains are purple; confirmed Boot Knife gains red. Available Premeditation has a strong independently pulsing violet outline; its unavailable state is grey and the remaining time appears when readable.
- **Energy Halo:** four painted open arcs (Low Profile, Blade Crescent, Ground Sweep and Double Trace), three thicknesses, custom width, height, position and optional numeric energy. Optional Stealth visibility; otherwise combat-only by default.
- **Poison Reminder:** optional painted ampoule, independent missing MH/OH labels and visibility. Display only; never applies poison.
- **Stealth:** optional independent active indicator, including outside combat. Empty combo points normally hide outside combat except Stealth. Combo and poison displays hide over major stock panels.
- **Canvas:** preview enabled alerts, independently move and resize them; grid, circle and axis guides with adjustable radius and origin; snap to guides and quick alignment.
- **Timers:** separate numeric countdowns with adjustable font, size, anchor and offset. No false timers and no forced recreation of restricted values.
- **Cooldown Manager:** optional read-only Blizzard CDM integration in Manual, CDM or Hybrid mode with independent layout. No modifications to Blizzard or third-party frames. Availability depends on readable initialized client data.
- **Profiles:** share validated text codes, import with or without layout, six optional PvE/PvP starter presets.
- **English, Czech and German UI.** Switch in the editor or use `/fifth en`, `/fifth cz`, `/fifth de`.

## Install or update

Download the **player ZIP** (`FifthPoint-1.0.0.zip`). Fully exit WoW, back up `WTF`, and replace `Interface/AddOns/FifthPoint` with the folder of the same name inside the ZIP. Keep your saved variables. Start WoW and click the minimap button or type `/fifth` outside combat.

Existing valid settings migrate without replacing your layout. Rotation HUD and Crusader have been retired; old rotation profile records are ignored. If reverting to an older version, restore your previous saved-variable backup.

- [Guide / Wiki](docs/index.html)
- [English quick start](FifthPoint/README.txt)
- [Český rychlý návod](FifthPoint/README-csCZ.txt)
- [Deutsche Kurzanleitung](FifthPoint/README-deDE.txt)
- [Full changelog](FifthPoint/CHANGELOG.txt)
- [Release and hosting guide](docs/Release.md)

## Client compatibility and verification

Targets Forever **1.60.1 / 16001**; other interfaces are not claimed. Optional restricted client values are not guessed. Native UI sinks display some restricted resources where supported, while uncertain readiness cues are suppressed. ` /fifth audit` prints the client build and available diagnostic states. Compatibility with a newer version is not asserted merely because the TOC loads.

Build locally from repository root with Python 3, FontTools, and Lua 5.1 or texlua:

```sh
python3 tools/package.py
```

The release check validates TOC, source, API inventory, font coverage, texture hashes, and extensive Lua simulations against the extracted player archive. Automated tests are not a live game test. See [API-AUDIT.txt](FifthPoint/API-AUDIT.txt) for live verification before public release.

## Source art and attribution

Original production source artwork is retained in `art-source/`. Runtime assets contain only the custom artwork and notification sound; no original Blizzard icon pixels, recordings or overlays are bundled. Actual spell icon motifs were used as visual reference. The MIT notice and copyright of the original upstream SpellActivationOverlay code by [Vinny/Ennvina](https://www.curseforge.com/wow/addons/spellactivationoverlay) remain in `LICENSE`; the dependency is not required separately. World of Warcraft is a trademark of Blizzard Entertainment, Inc. This is an independent community project, not affiliated with Blizzard.

### Artwork rebuild

The current production artwork can be regenerated independently from staged approved sources (Python with Pillow, NumPy and SciPy):

```sh
python3 tools/build_style100.py
python3 tools/build_combo_painterly.py
python3 tools/build_energy_halo_styles.py
python3 tools/build_brand100.py
python3 tools/test_energy_halo_assets.py
```

`tools/assets.json` records the release hashes. Re-check the actual output and update the audited manifest only after reviewing a deliberate artwork change. Older concept source plates are retained for history, not part of the player ZIP.
