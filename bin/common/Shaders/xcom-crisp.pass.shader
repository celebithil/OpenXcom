#<!--
#   XCOM-crisp: pixel-exact scaler for X-COM's low resolution frames
#
#   Written for this engine, not ported from libretro. Its measurements live in
#   this file's header.
#
#   X-COM is pixel art: an 8 pixel font, one pixel panel borders, and a 256
#   colour palette whose channels step by 4 (src/Palette.cpp:52-75). With the
#   OpenGL backend the frame is already 32-bit RGB without the palette
#   (src/Engine/Zoom.cpp), so every blend a shader performs produces a colour the
#   game never had. Two things therefore matter more than smoothness:
#
#     1. The palette must survive. Measured on this content at 1920x1080, the
#        scalers in the tree mix 8-20 % of all blocks even where there is
#        nothing to mix (ScaleFX 8.65 %, xBR-Lv3 9.86 %, HQ3x 15.76 %,
#        Super-xBR 19.46 %), and HQ2x even recolours 0.95 % of flat blocks.
#        Measured on the single-pass forms: xBR-Lv3 as upstream has it, which
#        never came across into this tree, and HQ2x, since removed here in
#        favour of its -chain version; the percentages stand as what those
#        presets did.
#     2. The pixel grid must not crawl. At a non-integer window scale naive
#        nearest sampling lands between texels and the picture changes with the
#        window size - the failure the RetroArch shader spec warns about
#        ("we can end up just between two texels ... weird glitches which change
#        based on the resolution"). So the sample position is quantised to the
#        texel that actually contains it.
#
#   CRISP_BLEND selects what happens on top of that:
#
#     0 - nearest, nothing else. Every output pixel is exactly one texel: the
#         grid is mathematically perfect at any integer scale and the palette is
#         untouched. Edges are not smoothed at all.
#     1 - two-tap average towards the neighbour on the dominant axis, weighted
#         by the real overlap of the output pixel with that texel. Flat areas
#         stay bit-exact (the neighbour's weight is zero there), hard edges get
#         the correct average of two real texels, diagonals keep a staircase.
#     2 - exact separable area average over the texels the output pixel really
#         covers (up to 2x2, nine taps). This is the "2D" variant: diagonals are
#         handled by construction instead of by choosing an axis, which is what
#         removed the 50/50 X-vs-Y dithering of the earlier draft.
#
#   No texel is invented: every output pixel is a weighted average of texels that
#   actually lie under it. That is NOT the same as "no colour comes out of
#   nowhere", and the table below says why - at a non-integer scale 8-10 % of the
#   pixels land between palette entries.
#
#   The default is 0, and the measurements are why (pixels carrying a colour the
#   frame never had, and blocks that came out single-coloured and equal to their
#   own texel; palette- and block-statistics checks on same-frame menu dumps):
#
#     CRISP_BLEND   1920x1080 (4.000x)   1366x768 (3.839x)   800x600 (2.500x)
#        0           0.000 % / 100.00 %   0.000 % / 100.00 %   0.000 % / 100.00 %
#        1           0.000 % / 100.00 %   9.498 % /  69.93 %   8.130 % /  80.17 %
#        2           0.000 % / 100.00 %  10.227 % /  69.20 %   8.619 % /  79.79 %
#
#   Mode 0 stays at 100.00 % for every window measured, including the
#   half-integer 2.500x and the 4.006x of a 1919x1079 window.
#
#   On this content the palette argument decides it: any averaging puts 8-10 %
#   of the screen outside the frame's colour set at a non-integer scale, and it
#   also loses 20-30 points of exactly reproduced blocks. Mode 2 buys proper
#   diagonals for 0.7-0.4 points on the mixing and nothing at all on the palette,
#   which is not worth it for the interface; xBR-chain is the preset for the
#   diagonals. At an integer scale all three modes are the same code path, so the
#   switch costs nothing there.
#
#   The integer-scale fast path uses a physical criterion rather than a tolerance
#   on the scale. A window of 1919x1079 gives a frame of 479x269 and a scale of
#   4.006x, which is 3 px away from 4.0 across the whole image, so treating it
#   as 4.0 would leave 2-3 pixel seams at one edge. Hence
#   |s - round(s)| * texSize < 0.25 px.
#
#   No scanline on purpose: the text is 8 pixels tall, and at 3.8x a scanline
#   costs legibility while adding moire risk. For the CRT look use CRT,
#   CRT-interlaced or CRT-Lottes-chain.
#-->

language: "GLSL"
vertex: |
    #version 130
    #if defined(VERTEX)

    varying vec2 vTexCoord;

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        vTexCoord = gl_MultiTexCoord0.xy;
    }

    #endif

fragment: |
    #version 130
    #if defined(FRAGMENT)

    uniform sampler2D rubyTexture;
    uniform vec2 rubyTextureSize;  // the 1x copy of the game frame, in texels
    uniform vec2 rubyInputSize;    // same size, libretro InputSize
    uniform vec2 rubyOutputSize;   // game area in pixels (the window minus bands)
    varying vec2 vTexCoord;

    // 0 = nearest, 1 = dominant-axis two-tap, 2 = exact area over the covered
    // texels. 0 is the measured default; see the table in the header.
    #define CRISP_BLEND 0

    vec3 fetch(vec2 texel)
    {
        vec2 c = clamp(texel, vec2(0.0), rubyTextureSize - 1.0);
        return texture(rubyTexture, (c + 0.5) / rubyTextureSize).rgb;
    }

    void main()
    {
        // Source texel coordinates: texel i is centred at i and covers i-0.5 ..
        // i+0.5, so the texel containing the sample comes from a rounding.
        vec2 st = vTexCoord * rubyTextureSize - 0.5;
        // The epsilon breaks ties away from zero on purpose. At a half-integer
        // scale (2.5x here) every second pixel centre sits exactly on a texel
        // edge, and the interpolated coordinate then lands a few float32 ulps
        // either side of it - measured 2e-6 below, which is enough for floor()
        // to pick the neighbouring texel. Without the epsilon the picture would
        // depend on the driver's rounding. 1/1024 of a texel is 0.004 px at 4x,
        // and it gives the edge to the texel on its right.
        vec2 idx = floor(st + 0.5 + 1.0 / 1024.0);
        vec2 off = st - idx;                      // -0.5 .. 0.5 from its centre

        vec3 colour = fetch(idx);

        // Integer scale: whole texels only, so nearest is exact.
        vec2 scale = rubyOutputSize / rubyTextureSize;
        vec2 drift = abs(scale - floor(scale + 0.5)) * rubyTextureSize;
        if (drift.x < 0.25 && drift.y < 0.25)
        {
            gl_FragColor = vec4(colour, 1.0);
            return;
        }

    #if CRISP_BLEND == 1
        // The output pixel covers 1/scale texels centred on the sample, so how
        // much of it falls on the neighbour is an overlap, not a distance. The
        // neighbour sits on the side the pixel leans to; by symmetry the overlap
        // is the same on both sides, so the lean is used as |lean|.
        vec2 half_window = 0.5 / scale;
        bool horizontal = abs(off.x) > abs(off.y);
        float lean = horizontal ? off.x : off.y;
        float h = horizontal ? half_window.x : half_window.y;
        vec2 dir = horizontal ? vec2(lean >= 0.0 ? 1.0 : -1.0, 0.0)
                              : vec2(0.0, lean >= 0.0 ? 1.0 : -1.0);
        float a = abs(lean);
        float overlap = max(0.0, min(a + h, 1.5) - max(a - h, 0.5));
        float own = max(0.0, min(a + h, 0.5) - max(a - h, -0.5));
        float total = own + overlap;
        if (total > 0.0)
        {
            colour = mix(colour, fetch(idx + dir), overlap / total);
        }

    #elif CRISP_BLEND == 2
        // Exact separable area average: one overlap per axis per neighbouring
        // texel, multiplied out. At 2x and above the window is at most one texel
        // wide, so three texels per axis always suffice.
        vec2 half_window = 0.5 / scale;
        vec2 lo = off - half_window;
        vec2 hi = off + half_window;
        float oxm = max(0.0, min(-0.5, hi.x) - max(-1.5, lo.x));
        float ox0 = max(0.0, min( 0.5, hi.x) - max(-0.5, lo.x));
        float oxp = max(0.0, min( 1.5, hi.x) - max( 0.5, lo.x));
        float oym = max(0.0, min(-0.5, hi.y) - max(-1.5, lo.y));
        float oy0 = max(0.0, min( 0.5, hi.y) - max(-0.5, lo.y));
        float oyp = max(0.0, min( 1.5, hi.y) - max( 0.5, lo.y));

        vec3 sum = colour * (ox0 * oy0);
        sum += fetch(idx + vec2(-1.0,  0.0)) * (oxm * oy0);
        sum += fetch(idx + vec2( 1.0,  0.0)) * (oxp * oy0);
        sum += fetch(idx + vec2( 0.0, -1.0)) * (ox0 * oym);
        sum += fetch(idx + vec2( 0.0,  1.0)) * (ox0 * oyp);
        sum += fetch(idx + vec2(-1.0, -1.0)) * (oxm * oym);
        sum += fetch(idx + vec2( 1.0, -1.0)) * (oxp * oym);
        sum += fetch(idx + vec2(-1.0,  1.0)) * (oxm * oyp);
        sum += fetch(idx + vec2( 1.0,  1.0)) * (oxp * oyp);

        float covered = (oxm + ox0 + oxp) * (oym + oy0 + oyp);
        if (covered > 0.0)
        {
            colour = sum / covered;
        }
    #endif

        gl_FragColor = vec4(colour, 1.0);
    }

    #endif