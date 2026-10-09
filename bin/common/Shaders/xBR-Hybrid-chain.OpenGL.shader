#<!--
#   2xBR Hybrid v5 gamma multipass chain
#
#   Original multi-pass filters by their respective authors,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#-->

passes:
  - shader: Shaders/xbr-hybrid-v5-gamma.pass.shader
    scale: 2.0
  - shader: Shaders/xbr-hybrid-v5-gamma.pass.shader
    scale: 1.0 # libretro scale 2x source (input is already 2x -> stays 640x400)
  - shader: Shaders/stock.pass.shader
    filter: linear # libretro filter_linear2=true: final composite to screen
