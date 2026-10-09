#<!--
#   ScaleFX multipass chain
#
#   Original multi-pass filters by Sp00kyFox / Hyllian,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#-->

passes:
  - shader: Shaders/sfx-pass0.pass.shader
  - shader: Shaders/sfx-pass1.pass.shader
  - shader: Shaders/sfx-pass2.pass.shader
    inputs:
      rubyMetrics: prev2 # metric data (pass 0 output), RetroArch PassPrev2Texture
  - shader: Shaders/sfx-pass3.pass.shader
  - shader: Shaders/sfx-pass4.pass.shader
    scale: 3.0
    inputs:
      rubyOriginal: source # original game frame, RetroArch PassPrev5Texture
  - shader: Shaders/stock.pass.shader # final composite 960x600 -> screen (filter nearest, like libretro filter_linear4=false)
