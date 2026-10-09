#<!--
#   CRT-Lottes chain
#
#   Lottes' fast CRT shader with mask, scanlines and curvature.
#   Ported from libretro/glsl-shaders crt/crt-lottes.glslp.
#
#   Upstream this is a single-shader preset without any scale, so libretro
#   renders it into the output and its mask/scanline pitch comes from
#   OutputSize - at viewport resolution. It therefore has to be the last pass
#   here too, with the stock pass giving it a 1x copy of the frame to read.
#-->

passes:
  - shader: Shaders/stock.pass.shader # 1x copy of the frame
  - shader: Shaders/crt-lottes.pass.shader # rendered into the output (filter nearest, like libretro filter_linear0 = false)
