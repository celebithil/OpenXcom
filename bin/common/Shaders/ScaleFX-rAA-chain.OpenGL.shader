#<!--
#   ScaleFX + reverse-AA post3x multipass chain
#
#   ScaleFX by Sp00kyFox, reverse-AA post3x by rAA authors.
#   Original multi-pass filters by their respective authors,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#
#   Structure and traits are libretro's scalefx+rAA.glslp field for field:
#   pass0..3 at 1x, pass4 at 3x, the two rAA passes at 1x of *that* (so they run
#   at 3x density - which is what their name says, and what libretro does), and
#   stock.glsl last with filter_linear = true, i.e. the bilinear composite that
#   takes the 3x image to the game area. At 1920x1080 with a 480x270 frame that
#   composite is 1440x810 -> screen.
#
#   (An earlier note claimed libretro instead ran the rAA passes at 1x of the
#   frame and upscaled with bilinear. That was wrong: scale5/scale6 in the
#   .glslp are relative to the pass input, which is pass4's 3x output.)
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
  - shader: Shaders/raa-post3x-pass0.pass.shader
  - shader: Shaders/raa-post3x-pass1.pass.shader
  - shader: Shaders/stock.pass.shader
    filter: linear # libretro filter_linear7=true: bilinear composite 3x image -> screen
