#<!--
#   hq3x chain
#
#   Maxim Stepin's hq3x edge scaler (Jules Blok's two-pass RetroArch split).
#   Ported from libretro/glsl-shaders hqx/hq3x.glslp.
#
#   The interpolation pass is the last pass here, exactly as in libretro, so the
#   kernel runs on the display grid - at 1920x1080 with a 480x270 frame that is
#   4x4. SCALE is baked into the pass files (hq3x-pass2 carries
#   `#define SCALE 3.`), not wired as the .glslp's `parameters = SCALE` -
#   this engine has no shader parameters - so the decisions it takes are a
#   3x3 kernel tiled across the 4x4 grid. HQ3x-exact-chain gives the kernel
#   a 3x target and
#   composites that. Re-measured 2026-10-05, source frame identical in both runs,
#   viewport from the engine's own bands:
#
#     base 341x200, 3.839x     viewport 1309x768:    0 of 1 005 312 (0.0000 %)
#     base 320x200, 4.00625x4.005  viewport 1281x801: 57 of 1 026 882 (0.0056 %), max 48/255
#
#   The "byte identical at 1920x1080" part was not re-measured here (measured for
#   HQ2x, twice, at 2x and 4x). The "0.17 % at 1366x768" that used to stand here
#   does not reproduce: on that window the two chains are byte identical, and the
#   difference shows up on the other fractional window instead. One window is not a
#   general claim, so this is recorded as two measurements rather than as a single
#   corrected constant - and HQ3x-exact is not a duplicate, it does differ at
#   4.00625x4.005.
#-->

passes:
  - shader: Shaders/hqx-pass1.pass.shader # YUV difference detection, 1x (filter_linear0 = false)
  - shader: Shaders/hq3x-pass2.pass.shader # interpolation pass (scale_type = source, scale = 3.0)
    scale: 3.0
    inputs:
      OrigTexture: source # original game frame, RetroArch OrigTexture
textures:
  LUT: Shaders/hqx/hq3x.png # lookup table; NEAREST, as libretro LUT_linear = false
