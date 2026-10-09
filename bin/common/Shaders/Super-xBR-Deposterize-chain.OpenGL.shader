#<!--
#   Super xBR + Deposterize multipass chain
#
#   Original multi-pass filters by their respective authors,
#   ported from libretro/glsl-shaders for the OpenXcom multipass renderer.
#
#   Measured on this tree, base 320x200 in a 1920x1080 window (dump, 2026-10-05):
#     pass0 320x200 -> pass1 320x200 -> pass2 320x200 -> pass3 640x400 ->
#     pass4 320x200 -> jinc2-noar 1920x1080, 0 errors
#   The accumulated scale of the chain is therefore 1.0 and that is not a defect:
#   OpenGL.cpp:881 sizes passes up to chain.size()-2 only, so the last pass draws at
#   the viewport and does the upscale itself - here 320x200 to 1920x1080, a 6x lift of
#   an antialiased native buffer. Compare Super-xBR-chain, which ends at 640x400 and
#   is lifted 3x instead. The final pass is jinc2-noar, not jinc2-sharper, because
#   that file is the anti-ringing-disabled variant written for this chain
#   (JINC2_AR_STRENGTH = 0 against 1.0 in jinc2-sharper) and is used nowhere else.
#-->

passes:
  - shader: Shaders/dptz-pass0.pass.shader
  - shader: Shaders/dptz-pass1.pass.shader
  - shader: Shaders/sxbr-p0-dptz.pass.shader
  - shader: Shaders/sxbr-p1-dptz.pass.shader
    scale: 2.0
    inputs:
      PassPrev2Texture: prev2 # deposterize output (2 passes back), like RetroArch PassPrev2Texture
  - shader: Shaders/sxbr-p2-dptz.pass.shader
    scale: 0.5 # libretro super-xbr-pass2 at 1x source (640x400 -> 320x200)
  - shader: Shaders/jinc2-noar.pass.shader
