#<!--
#   Super xBR multipass chain (2x + jinc2 sharpen)
#
#   Original multi-pass filters by Sp00kyFox / Hyllian,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#-->

passes:
  - shader: Shaders/sxbr-pass0.pass.shader
  - shader: Shaders/sxbr-pass1.pass.shader
    scale: 2.0
    inputs:
      rubyOriginal: source
  - shader: Shaders/jinc2-sharper.pass.shader
