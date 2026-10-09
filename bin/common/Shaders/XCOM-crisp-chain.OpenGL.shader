#<!--
#   XCOM-crisp chain
#
#   My own scaler for X-COM's low resolution frames, not an import: it keeps the
#   palette and the pixel grid instead of smoothing them away. Pass code and the
#   measurements behind the three modes are in xcom-crisp.pass.shader, whose
#   header carries the numbers.
#
#   Two passes because the renderer treats a one-pass file as a legacy preset:
#   stock takes a 1x copy of the frame (NEAREST, so the scaler sees exact texels)
#   and xcom-crisp renders into the game area.
#
#   xcom-crisp's CRISP_BLEND switches between nearest, a dominant-axis two-tap
#   average and the exact area average; the default is whichever measured best
#   for this content. Everything else is fixed: quantised texel lookup, the
#   physical integer-scale test, and no colour that the game does not have.
#-->

passes:
  - shader: Shaders/stock.pass.shader
  - shader: Shaders/xcom-crisp.pass.shader
    filter: nearest # the scaler samples texel centres itself