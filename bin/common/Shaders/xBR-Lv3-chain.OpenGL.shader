#<!--
#   xBR-Lv3 multipass chain
#
#   Hyllian's xBR level 3 (2-pass edition).
#   Ported from libretro/glsl-shaders xbr/xbr-lv3-multipass.glslp.
#
#   The interpolation pass has no scale of its own upstream: libretro renders
#   the last shader into the output, i.e. at viewport resolution, and pass1
#   needs exactly that - it derives its interpolation thickness from
#   delta = InputSize.x / OutputSize.x. So pass1 must stay the last pass here
#   too; giving it an intermediate 1x target makes delta 1.0 and smears every
#   blend across a whole pixel instead of a quarter of it.
#-->

passes:
  - shader: Shaders/xlv3-pass0.pass.shader # edge info pass (scale_type = source, 1x)
  - shader: Shaders/xlv3-pass1.pass.shader # interpolation pass, rendered into the output
    inputs:
      OrigTexture: source # original game frame, RetroArch OrigTexture
