#<!--
#   hq2x chain
#
#   Maxim Stepin's hq2x edge scaler (Jules Blok's two-pass RetroArch split).
#   Ported from libretro/glsl-shaders hqx/hq2x.glslp.
#
#   The interpolation pass is the last pass here, exactly as in libretro, so the
#   kernel runs on the display grid - at 1920x1080 with a 480x270 frame that is
#   4x4. SCALE is baked into the pass files (hq2x-pass2 carries
#   `#define SCALE 2.`), not wired as the .glslp's `parameters = SCALE` -
#   this engine has no shader parameters - so the decisions it takes are a
#   2x2 kernel tiled across the 4x4 grid. HQ2x-exact-chain gives the kernel
#   a 2x target and
#   composites that. Re-measured 2026-10-05, source frame identical in both runs -
#   the menu animates, so a differing frame voids the comparison and one first
#   attempt was thrown out for exactly that - and viewport taken from the engine's
#   own bands rather than from the window:
#
#     base 480x270, 4x         viewport 1920x1080:    0 of 2 073 600  byte identical
#     base 960x540, 2x         viewport 1920x1080:    0 of 2 073 600  byte identical
#     base 341x200, 3.839x     viewport 1309x768:   711 of 1 005 312 (0.0707 %), max 26/255
#     base 320x200, 4.00625x4.005  viewport 1281x801: 58 of 1 026 882 (0.0056 %), max 24/255
#
#   The claim "byte identical at integer scales" is confirmed, twice. The "0.23 % at
#   1366x768" that used to stand here does not reproduce: it measures 0.0707 %, and a
#   second fractional window gives a third of that again. The direction is the
#   documented one - the display grid stops lining up with the kernel grid - but the
#   old number was too high by more than a factor of three and should not be cited.
#-->

passes:
  - shader: Shaders/hqx-pass1.pass.shader # YUV difference detection, 1x (filter_linear0 = false)
  - shader: Shaders/hq2x-pass2.pass.shader # interpolation pass (scale_type = source, scale = 2.0)
    scale: 2.0
    inputs:
      OrigTexture: source # original game frame, RetroArch OrigTexture
textures:
  LUT: Shaders/hqx/hq2x.png # lookup table; NEAREST, as libretro LUT_linear = false
