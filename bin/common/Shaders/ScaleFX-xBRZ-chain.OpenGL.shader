#<!--
#   ScaleFX 3x base with the xBRZ 1.9 final upscale
#
#   A crossover of the two families: the ScaleFX stages do their 3x
#   scale2x-family work, and the xBRZ 1.9 pair does the final lift to
#   the game area instead of a composite: the analysis runs on the 3x
#   image, and the kernels take colour from it (PassPrev2Texture, two
#   back). The two families are used whole, no pass of either is
#   rewritten.
#
#   The analysis here is not the native-frame one: its line detectors
#   work on the softened 3x image, so the flags differ from a native
#   xBRZ run. The stage itself is still checkable: the reference in
#   the tree scales the same 3x image to the window, and the kernels
#   are the reference's.
#-->

passes:
    - shader: Shaders/sfx-pass0.pass.shader
    - shader: Shaders/sfx-pass1.pass.shader
    - shader: Shaders/sfx-pass2.pass.shader
      inputs:
        rubyMetrics: prev2 # metric data (pass 0 output), RetroArch PassPrev2Texture
    - shader: Shaders/sfx-pass3.pass.shader
    - shader: Shaders/sfx-pass4.pass.shader
      scale: 3.0
      inputs:
        rubyOriginal: source # original game frame, RetroArch PassPrev5Texture
    - shader: Shaders/xbrz-pass0.pass.shader
      filter: nearest # packed edge analysis of the 3x image, not an image
    - shader: Shaders/xbrz-kernels.pass.shader
      filter: nearest
      inputs:
        PassPrev2Texture: prev2 # the 3x image, two passes back
