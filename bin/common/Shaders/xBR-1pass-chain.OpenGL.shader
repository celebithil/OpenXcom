#<!--
#   xBR freescale, single-pass variant
#
#   Ported from libretro/glsl-shaders xbrz/xbrz-freescale.glslp. Same picture as
#   xBR-chain, same weights, same thresholds - the difference is only where the
#   work happens: the single-pass shader evaluates the whole 8-neighbourhood
#   analysis for every *output* pixel, where the two-pass version does it once
#   per source texel and then only reads 0..255 flags. At 4x that is roughly an
#   order of magnitude more DistYCbCr work, so this preset exists to check that
#   claim, and to be the simpler thing to read, not the one to run.
#
#   The header used to say "xBRZ freescale" and name xBRZ-chain: both wrong.
#   This preset is Hyllian's continuous blending, so it belongs to the
#   xBR line. xBRZ-chain, the reference kernel version, is a different preset.
#
#   Two passes anyway: the engine treats a one-pass file as a legacy preset, so
#   stock takes the 1x copy and this pass renders into the game area. The pass
#   needs no inputs: Texture is its own pass input.
#-->

passes:
  - shader: Shaders/stock.pass.shader
  - shader: Shaders/xbr-freescale.pass.shader
    filter: nearest # pass0's texture is only read at texel centres