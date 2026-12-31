# Fifth Point 1.0.0 — Public release checklist

Project: Fifth Point (CurseForge 1895574)  
Game: World of Warcraft: Forever 1.60.1 / interface 16001  
File name: `FifthPoint-1.0.0.zip`  
Release type: Release (not Beta)  
Description: `CurseForge.txt`  
Changelog: `CurseForge-1.0.0-Changelog.txt`  
Avatar: `FifthPoint-400.png`  
Banner: `FifthPoint-Release-Banner.png`

## Before clicking Upload
- [ ] Run `/fifth audit` in the actual game; verify correct build and no errors. Confirm no material client update invalidates 16001 support.
- [ ] Update from existing saved variables without changing preferred positions and enabled signals. Check `/reload`, preview, combat/death transition. Confirm Rotation tab and commands are gone.
- [ ] Verify EN/CZ/DE menus, accents and font coverage; check language persists after reload.
- [ ] Test live procs, Ghostly + Garrote/Ambush, Riposte, active Slice and Dice, Boot Knife, Remorseless. Test on a bright and dark terrain.
- [ ] Check 0–5 CP, actual Premeditation and Boot Knife color attribution, cooldown/pulse on filled and empty points, stealth/out-of-combat rules, stock UI panel visibility.
- [ ] Try all four Energy Halo designs and three thicknesses; actual combat updates and 0, 25, 65, 100 energy; optional Stealth, resizing, native restricted output; no conflicting duplicate classic energy arc.
- [ ] Verify poisoning just one hand, both hands, expiration, weapon swaps, missing/unreadable records; MH/OH labels and optional visibility.
- [ ] Check Blizzard CDM integration if initialized; manual fallback; profile sharing and importing old 0.13.1 settings; no addon interactions write to external frames.
- [ ] Keep original MIT copyright notice and font OFL. Approve redistribution of original custom generated artwork and label all illustrative images accurately. Use your actual in-game screenshots as available.
- [ ] The project was confirmed approved/published by email on Dec 31. Verify the dashboard and update existing project description/summary, avatar and gallery. Select exact supported game version and Release type; submit once.

Automated Lua simulations and packaged-art checks are not a substitute for this checklist. See the included `FifthPoint/API-AUDIT.txt` for diagnostic details.
