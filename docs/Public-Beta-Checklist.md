# CurseForge submission checklist — Fifth Point 0.11.1 Beta

**Project name:** Fifth Point  
**Game:** World of Warcraft  
**Game flavor:** WoW Forever  
**Version compatibility:** 1.60.1 / Interface 16001 (observed client build 71619).  
**Release Type:** Beta  
**File display name:** Fifth Point 0.11.1 Beta  
**Game file:** FifthPoint-0.11.1-beta.zip (upload this, not the GitHub source ZIP)  
**Category:** Combat / Class Roles – Rogue, as applicable in the author dashboard.  
**Description:** CurseForge.txt  
**File changelog:** CurseForge-0.11.1-Changelog.txt  
**Project avatar:** FifthPoint-400.png

The author should select the exact Forever 1.60.1 game-version option
shown by CurseForge at upload; do not tag other clients just to increase
visibility. Beta is the release type, not a stable-release claim.

## Pre-submission QA

- [x] Correct TOC, addon folder, SavedVariables, version, original MIT notice.
- [x] ZIP opens; checksummed media manifest; RGBA power-of-two textures.
- [x] 44 simulated cases/suites passed against the extracted player archive, including
  client 71619 restricted visibility, numeric timers, CP event correlation,
  cooldown preview, four orientations, editor, migration, CDM source fallback,
  profiles, and CP style selection.
- [ ] Live verification on 1.60.1 build 71619: /fifth audit without new
  errors; stealth enter/leave; Premeditation 0/3/4 CP and cooldown; Timers
  checkbox/font/size/anchor/offset live and after reload; combat transitions.
- [ ] Energy Halo: combat and optional Stealth visibility, 0/25/65/100 energy,
  real max energy, drag/resize/test, persistent geometry, no duplicate arc,
  no visible HUD out of combat unless the approved Stealth option is active.
- [ ] Poison Reminder: no warning at unlearned levels or empty weapon slots,
  both/one weapon missing, applied poisons, stones/other temporary enchants,
  expiry, weapon swaps, presence in and out of combat, and hiding after application.
- [ ] Author confirms permissions to redistribute all original media and
  approves chosen license. Original SpellActivationOverlay code remains MIT
  with its original notice; no Blizzard icon images or overlay recordings
  are packaged. Artwork is original and uses spell icon motifs as visual
  references. The alert tick is procedurally generated and non-musical.
  The editor references built-in client UI textures and fonts, not copies.
- [ ] Take actual in-game screenshots (the rendered asset gallery is a
  labeled asset preview, not a screenshot of functional game UI).
- [ ] Review project and upload file with Beta and exact game version.
- [ ] Wait for moderation and confirm the file is listed on the project.

The public upload has not been submitted. Do not select Release until
live gameplay testing is successful.

Official submission and moderation guidance:
- https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project
- https://support.curseforge.com/support/solutions/articles/9000197279-moderation-policies
- https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips
