#<!--
#   hq4x chain
#
#   Maxim Stepin's hq4x edge scaler (Jules Blok's two-pass RetroArch split).
#   Ported from libretro/glsl-shaders hqx/hq4x.glslp.
#-->

passes:
  - shader: Shaders/hqx-pass1.pass.shader # YUV difference detection, 1x (filter_linear0 = false)
  - shader: Shaders/hq4x-pass2.pass.shader # interpolation pass (scale_type = source, scale = 4.0)
    scale: 4.0
    inputs:
      OrigTexture: source # original game frame, RetroArch OrigTexture
textures:
  LUT: Shaders/hqx/hq4x.png # lookup table; NEAREST, as libretro LUT_linear = false
