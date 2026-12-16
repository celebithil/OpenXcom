#<!--
#   xBRZ 1.9 multipass chain (2 passes)
#
#   Ported from libretro/glsl-shaders xbrz/xbrz-freescale-multipass.glslp, and
#   then brought to the reference: the analysis in xbrz-pass0 is xBRZ 1.9's own
#   (verified against the compiled reference, bit for bit) and the blending in
#   xbrz-kernels is the reference's integer kernels instead of Hyllian's continuous
#   smoothstep. xBR-chain is the continuous variant, kept for comparison.
#
#   The upstream .glslp layout is kept: pass0 at the source size, pass1 at the
#   viewport size. PassPrev2Texture has to be bound to the game frame because pass1
#   takes the colours from there while the analysis comes from pass0.
#
#   Both passes need nearest sampling: pass0's output is packed data, and pass1
#   snaps to the source texel centre, which only reads back exactly if the analysis
#   texture is sampled at texel centres.
#
#   Verified byte-exact against the compiled reference xBRZ 1.9 at 2x..6x.
#-->

passes:
  - shader: Shaders/xbrz-pass0.pass.shader
    filter: nearest # packed edge analysis, not an image
  - shader: Shaders/xbrz-kernels.pass.shader
    filter: nearest
    inputs:
      PassPrev2Texture: source
