#<!--
#   hq2x chain, kernel on a true 2x grid
#
#   Maxim Stepin's hq2x edge scaler (Jules Blok's two-pass RetroArch split).
#   Passes ported from libretro/glsl-shaders hqx/hq2x.glslp; the chain layout is
#   NOT the upstream one, on purpose:
#
#   hq2x.glslp has the interpolation pass last, and libretro renders the last
#   pass into the viewport. So in RetroArch the 2x2 kernel is evaluated on the
#   *display* grid: at a 1920x1080 window with a 480x270 frame it runs on a 4x4
#   grid, and every source texel is covered by sixteen output pixels. That is
#   what HQ2x-chain does too - it is the faithful behaviour.
#
#   This preset instead gives the interpolation pass an intermediate target of
#   exactly 2x the source, so the kernel really runs on a 2x2 grid, and then
#   composits that image into the game area. That is what RetroArch shows when
#   the window is exactly 2x the source, and unlike the layout above it does
#   not depend on the window size at all: the kernel target is 2x the frame at
#   any window (960x540 at 1920x1080, 682x400 at 1366x768).
#
#   The final stock pass magnifies; its "filter" decides how:
#     nearest - blocks of 2x2 output pixels, true to the 2x result (default)
#     linear  - the same image, smoothed on the way to the screen
#-->

passes:
  - shader: Shaders/hqx-pass1.pass.shader # YUV difference detection, 1x (filter_linear0 = false)
  - shader: Shaders/hq2x-pass2.pass.shader # interpolation pass on a 2x grid (libretro scale = 2.0)
    scale: 2.0
    inputs:
      OrigTexture: source # original game frame, RetroArch OrigTexture
  - shader: Shaders/stock.pass.shader # composite the 2x image into the game area
    filter: nearest
textures:
  LUT: Shaders/hqx/hq2x.png # lookup table; NEAREST, as libretro LUT_linear = false