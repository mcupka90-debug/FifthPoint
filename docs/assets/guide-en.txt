Fifth Point 1.0.0
English / Czech / German interface: click Language or use /fifth en, /fifth cz, /fifth de.
Localized quick-start guides: README-csCZ.txt and README-deDE.txt.
Rogue alerts and circular Resource HUD for WoW Forever 1.60.1 (interface 16001).

INSTALL / UPDATE
1. Back up WTF, especially the character's SavedVariables/FifthPoint.lua.
2. Fully exit WoW. Replace the whole Interface/AddOns/FifthPoint folder
   with the FifthPoint folder inside the player ZIP. Do not copy the ZIP.
3. Keep the WTF folder. Disable the old SpellActivationOverlay if it
   duplicates alerts. Start WoW and click the FifthPoint minimap icon.

The existing per-character SavedVariables migrate to schema 5. The ringPreset
migration normalizes untouched old factory layouts and remaps retired
generic blade artwork to the spell's own art. Valid glyph selections,
enabled states, individual placement and timing choices are preserved.
Legacy themes and color overrides are intentionally retired; the diamond
shape remains, with new unified artwork.
Back up SavedVariables before upgrading; restore the backup before reverting.

SETTINGS
Auras: choose a spell from the paged catalog. Enable aura is independent
of a test. Show cooldown keeps a learned ability's glyph dimmed during
its own cooldown. Numeric countdowns are independent of cooldown visibility.
Open the Timers tab (or /fifth timers), select a spell and adjust font,
size, anchor and X/Y offset. Preview spell timer shows moving sample
seconds even when live timing is disabled. Preview Premed timer shows a
sample cooldown and two violet points. The inline style sample is visible
in the editor; Canvas reveals the HUD preview without the large menu.
Glow uses the spell artwork color or Off. Pulse changes only intensity.
The glow mask is suppressed on cooldown. Fade reduces art and light
in the final 1–5 seconds when expiry is readable.

Artwork: search by spell name, and filter All / Icons / Auras. The
spell list indicates I (icon) or I+A (icon and aura). There are 37 original glyphs
and six Signature Aura pairs including active Slice and Dice, plus a top-only Boot Knife aura. No original
Blizzard game icons or overlays are bundled. Signature forms support
Top, Bottom, Left, Right, Sides and Natural. Non-signature spells
use compact glyphs. Enable Follow ring to align to the adjustable
shared circular center and radius in Options; drag an unlocked element
to place it independently. Scale/aspect/opacity are adjustable. Signature art uses long original painted arcs on 512px textures.
The shared ring guides placement, but does not bend or shrink the artwork.
The new hand-painted parenthesis art includes the fused Ghostly + Garrote variant.

Resource HUD: choose Diamond (original), Orb or Shank Blade; each has the
same gold/grey/violet/red states. Five points follow a curved arc on Bottom,
Top, Left or Right. Pulse at full 5/5, set size and radius, follow ring
or drag independently. Existing optional Energy arc remains available.
Energy Halo (/fifth halo) is an optional new standalone open gold ellipse; choose
combat-only (default) or also while Stealthed. Adjust its placement,
width, height, thickness, and number independently of the combo points.
Choose Low Profile, Blade Crescent, Ground Sweep or Double Trace from
the four thumbnails. Blade Crescent is the default for existing profiles.
It is a 2D screen-space display, not a world-space ground effect.
If energy is restricted in combat, native UI curves display the fill where
supported; /fifth audit reports the active renderer without revealing hidden values.

Poison Reminder (/fifth poison): optional single poison ampoule (3C) glyph, shown only while
an applicable equipped weapon lacks its poison. Configure visibility,
position, size, optional MH (left) and OH (right) labels, and pulse. Both coated hides it.
The addon never applies poisons or changes your equipment. It checks level
20+, equipped one-handed melee weapons, and readable native enchant records.
Unknown active enchants or unreadable data suppress uncertain warnings.
A small warning can appear before combat, independently of Energy Halo.

Cooldowns (/fifth cdm): Manual is the default and preserves original alerts.
CDM now reads the initialized Blizzard settings provider or a read-only
active-layout snapshot. /fifth audit shows its data source and spell count.
CDM shows the selected Blizzard Essential/Utility cooldowns and optional
Tracked Buffs as an independent icon row. Hybrid keeps manual indicators
and avoids duplicate readiness cues; it retains equivalent explicitly
enabled manual cooldown glyphs when their visibility permits. Set the size, spacing, columns,
position, combat visibility, countdown and glow. Configure selections in
Blizzard's Cooldown Manager; Refresh Blizzard selection reads the list.
If unavailable, manual alerts remain. Ready glow means the cooldown has
recovered, not that the spell can be cast given energy, range or target.
Live Forever validation required. If a manual cue is restricted, its
countdown may still be hidden in Hybrid mode; use CDM mode for that row.
Profiles (/fifth profiles): Export a code and copy it to share. Paste a
code, Validate, and deliberately Import. Layout import is optional and
off by default. Choose a specialization and PvP/PvE preset to enable a
starting selection of combat alerts. Presets preserve positions and Energy.
Export a backup first. Profile edits are only allowed outside combat.

Premeditation effect: prominent pulsing violet halo when learned and usable,
grey when unavailable, no edge if unlearned or disabled. Set glow intensity,
pulse, cooldown time and pre-combat display independently in Resource HUD.
The timer only uses readable client-reported remaining cooldown; the HUD
can appear before combat while Premeditation is usable or credited points
are present, even if combat-only. Confirmed gained points are blue-violet.
The longer diamond tip faces inward in all four orientations. A cast and
readable points change must agree; restricted or ambiguous gains are not
guessed. Timers > Preview Premed timer is an illustrative sample.
Energy arc is optional and disabled by default; its numeric value is
independent. Select optional finisher hints and CP thresholds per spell
(Slice and Dice: 3; Eviscerate: 5 by default). Only one qualifying cue
is shown when actual readable combo points, energy cost, learned ability
and usable/ready state meet the configured threshold. A cue is a display
aid, not a rotation solver or auto-cast. If required information is
missing or secret, the cue hides; energy/CP never guessed.

TEST
Start test shows the selected spell even if disabled or unlearned.
Preview enabled shows only checked spell rows, and combo points only
when enabled. Canvas collapses settings to a small toolbar and uses
this checked-only preview; its group unlock controls respect it.
Canvas includes independent Grid, Circle and Center axes toggles. Set
grid spacing, circle radius and the X/Y center to match your character
on screen. Screen center resets only the guide origin; HUD ring copies
the saved common ring geometry into the guides. Snap cycles Off, Grid,
Ring (near the circle) and Axis (near the center lines). Drag unlocked
auras or Resource HUD to apply snap; their actual saved offsets never
change just because the guides change. Toggle the target between the
selected spell and Resource HUD, then use Center/Top/Bottom/Left/Right
for quick placement. Pair fits a two-sided signature to the ring.
Choose the Resource HUD target to align its orientation and radius.
The guides are screen-space editing aids, not a projected world circle.
They hide when stopping preview, leaving Canvas or entering combat.
Unlock a single spell to drag/scroll independently. The explicit slash
command /fifth test all remains a full spell-catalog diagnostic.
Preview seconds are illustrative only. Test mode never changes
live enable flags, and ends when closed, entering combat, death or
world change. Settings save on normal logout or /reload.

READY / ACTIVE
Riposte is reactive. Shank defaults to combat-only and off until
enabled. Sprint, Gouge, Blind, Kick, Evasion, Vanish, Preparation,
and other learned abilities have optional readiness
rows. Finishers also need readable positive combo points.
In Auras > Ghostly Strike, choose Garrote aura, Ambush aura,
Garrote icon or Ambush icon. The artwork represents the same client-owned
Ghostly Strike opener buff: the next Ambush or Garrote does not require
Stealth while the buff is active. The selection enables this one aura
and turns off the two legacy Ghostly-only opener alerts. Energy, range,
weapon and facing restrictions still apply. The normal Ghostly artwork
and independent spell-readiness rows remain optional.
Slice and Dice, Ghostly Strike, Adrenaline Rush, Cold Blood, Blade
Flurry, Sprint, Evasion, Vanish, Stealth, Poised, Venom, Boot Knife
and Death Mark have separate active/proc rows where supported.
Stealth (active) is enabled by default and reflects actual stealth rather
than readiness, including before combat. Turn it off in Auras if desired.
Poised uses the proc buff (1328826), not its passive talent. Venom
uses the actual 6-second buff (1310703). Death Mark reads only the
player's current-target debuff; restricted data may prevent display.
Premeditation is shown exclusively on the Resource HUD, not as a large
separate aura or speculative cast-window estimate.
Unused passive, item and noncombat utility glyphs are no longer
included. They do not have invented proc triggers.

SLASH SHORTCUTS
/fifth                  open/close settings
/fifth artwork          searchable texture gallery
/fifth combo            Resource HUD
/fifth halo             Energy Halo
/fifth poison           Poison Reminder
/fifth timers           Numeric timer settings
/fifth test [spell|all] preview
/fifth unlock [spell|all] /fifth lock [spell|all]
/fifth stop             return to live
/fifth list             catalog keys
/fifth status           current configuration
/fifth audit            API and client build diagnostics

RELEASE VERIFICATION: automated simulations verify logic, assets, migration and the
editor, not actual in-game rendering or restricted API behavior.
See API-AUDIT.txt for the live test checklist before public upload.
Source retains MIT attribution.

ENERGY HALO (optional)
  Open /fifth halo, or Resource HUD > Energy Halo settings.
  Enable to show the wide front-only 2D ellipse in combat. Optional Show
  in Stealth also enables it before combat. Ordinary out-of-combat display
  is off. Readable energy uses a continuous fill; supported restricted energy uses native UI curves. Otherwise Halo is hidden.
  Show or hide the current energy number. Thin, Regular (approved visual)
  and Bold modify the same ribbon's thickness. Unlock to change width,
  height, X/Y or drag using Canvas. Select 0/25/65/100% sample charge in
  the editor; these are previews only. Halo is independent of combo points.
  Existing optional classic Energy arc is preserved, but hidden while Halo
  is enabled to avoid duplicate energy displays. Disabling Halo restores
  the previous arc preference. No spell markers or world-space ground
  positioning.


1.0.0 RESOURCE UPDATE
Three painted combo point styles, strong separate violet ready glow.
Confirmed Boot Knife points are red until spent; Premeditation stays violet.
Empty CP normally hide outside combat except in Stealth; CP and poison reminders
hide when major stock panels open. Crusader and Rotation HUD are retired.
Legacy rotation profile records are skipped without changing other settings.
