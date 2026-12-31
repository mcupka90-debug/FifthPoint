# Wide Energy Halo (approved geometry)
These 236×100 originals reproduce the Regular open-front-energy-halo concept
approved in FifthPoint-Energy-Halo-Wide.jpg. The rear stays open. It is an
independent 2D screen-space design, never a 3D ground effect. The visible
pixels and alpha are identical to the approved Regular generator at 0, 25,
65 and 100 percent.

Run from source root:

    python tools/build_energy_halo.py

Requires Pillow. Writes 303 antialiased charge tiles (101 percentages × 3
ribbon thicknesses) as 12 power-of-two 2048×512 RGBA TGA atlases in
FifthPoint/textures/halo/. Each tile uses 256×128 cells with 10/14 pixel
transparent padding around the 236×100 render. Regular reproduces the
approved beveled elliptical front arc; Thin and Bold only scale ribbon
thickness, not its ellipse proportions. The script is self-contained.
