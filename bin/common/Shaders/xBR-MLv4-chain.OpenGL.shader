#<!--
#   xBR MLv4 multipass chain
#
#   Original multi-pass filters by their respective authors,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#-->

passes:
  - shader: Shaders/mlv4-pass1.pass.shader
  - shader: Shaders/mlv4-pass2.pass.shader
    inputs:
      PassPrev2Texture: source
  - shader: Shaders/mlv4-pass3.pass.shader
    scale: 2.0
    inputs:
      PassPrev3Texture: source
  - shader: Shaders/mlv4-pass4.pass.shader
    inputs:
      PassPrev4Texture: source
