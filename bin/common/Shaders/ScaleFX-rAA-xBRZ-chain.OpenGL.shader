#<!--
#   ScaleFX + reverse-AA with the xBRZ 1.9 final upscale
#
#   The rAA edition of the crossover: the ScaleFX stages and the two
#   anti-ringing passes clean the 3x image, and the xBRZ 1.9 pair
#   replaces the bilinear lift that the rAA chain ends with: analysis
#   on the cleaned 3x image, kernels taking colour from it
#   (PassPrev2Texture, two back). No pass of either family is
#   rewritten.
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
    - shader: Shaders/raa-post3x-pass0.pass.shader
    - shader: Shaders/raa-post3x-pass1.pass.shader
    - shader: Shaders/xbrz-pass0.pass.shader
      filter: nearest # packed edge analysis of the cleaned 3x image, not an image
    - shader: Shaders/xbrz-kernels.pass.shader
      filter: nearest
      inputs:
        PassPrev2Texture: prev2 # the cleaned 3x image, two passes back
