#<!--
#   xBR freescale chain (2 passes)
#
#   Ported from libretro/glsl-shaders xbrz/xbrz-freescale-multipass.glslp.
#   This is the preset for the diagonals: where XCOM-crisp-chain keeps the frame
#   bit-exact and lets non-integer windows show their 1 px seams, xBRZ blends
#   along the detected diagonal lines, so sprites and rotated artwork read
#   better in a window that is not a multiple of the frame size.
#
#   Layout follows the upstream .glslp exactly: pass0 at the source size, pass1
#   at the viewport size. PassPrev2Texture has to be bound to the game frame,
#   because pass1 takes the colours from there while the analysis comes from
#   pass0 - hence the inputs: mapping.
#
#   Both passes need nearest sampling: pass0's output is packed data, and pass1's
#   fract()-based snapping to the source texel centre only works if the pass0
#   texture is read at texel centres.
#-->

passes:
  - shader: Shaders/xbrz-pass0.pass.shader
    filter: nearest # packed edge analysis, not an image
  - shader: Shaders/xbr-pass1.pass.shader
    filter: nearest
    inputs:
      PassPrev2Texture: source