#<!--
#   Scale2xSFX chain
#
#   Sp00kyFox's Scale2xSFX edge scaler.
#   Ported from libretro/glsl-shaders scalenx/scale2xSFX.glslp.
#-->

passes:
  - shader: Shaders/scale2xSFX.pass.shader
    scale: 2.0
  - shader: Shaders/stock.pass.shader # final composite (filter linear, like libretro filter_linear1=true)
    filter: linear