#<!--
#   Scale2xPlus chain
#
#   guest(r) / Andrea Mazzoleni's Scale2xPlus edge scaler.
#   Ported from libretro/glsl-shaders scalenx/scale2xplus.glslp.
#-->

passes:
  - shader: Shaders/scale2xplus.pass.shader
    scale: 2.0
  - shader: Shaders/stock.pass.shader # final composite (filter linear, like libretro filter_linear1=true)
    filter: linear