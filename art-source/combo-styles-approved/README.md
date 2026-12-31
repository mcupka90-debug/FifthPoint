# Approved combo point style masters
Original FifthPoint alternate style artwork reviewed with Matej: Orb and
Shank Blade, with the latter's additional light inner bevel removed.

Each 128 x 128 RGBA PNG is the accepted, upright source image (filled gold,
purple Premeditation fill, or neutral empty state). The deterministic source
geometry, trace, palette and rendering are in ../../tools/build_combo_styles.py.
It is self-contained and does not read files from this or any other folder.

From the source root, install Python Pillow, NumPy and SciPy, then run:

    python tools/build_combo_styles.py

The generator writes 12 128 x 128 RGBA TGAs into FifthPoint/textures/resource/.
Each of the six base state textures is pixel-identical to the corresponding
upright master when rotated 180 degrees (native Combo.lua UV orientation).
Its matched glow, Premeditation edge and glow halo are white alpha masks.
Only the alternate assets are generated; the original Diamond files remain
unchanged. No Energy graphics or other artwork are changed.
