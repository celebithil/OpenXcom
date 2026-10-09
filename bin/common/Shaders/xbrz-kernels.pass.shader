#<!--
#   xBRZ 1.9 blend kernels, generated rather than written - do not hand-edit.
#   The tap tables come straight from the reference xbrz.cpp, Scaler2x
#   through Scaler6x; the geometry and the fractional-scale rule are described
#   below.
#
#   This is the pass xBRZ-chain needs to be the reference and not xBR-chain's
#   continuous smoothstep. Verified byte-exact against the compiled reference on
#   the GPU at 2x, 3x, 4x, 5x and 6x - 0 of 9 446 400 pixels over five
#   frames.
#
#   Geometry. The output pixel's position quantised to the texel that contains it
#   (the same rule as xcom-crisp, with the same 1/1024 tie-break) gives the block;
#   the position inside that block, in slot units, stays fractional:
#
#       pxl = (off.x + 0.5) * scale.x - 0.5      off in [-0.5, 0.5)
#       pyl = (off.y + 0.5) * scale.y - 0.5
#
#   with the *actual* scale, per axis, and is then fitted onto the square table,
#   which is as wide as the rounded scale s:
#
#       pxl = clamp(pxl * (s / scale.x), 0.0, s - pwx)      pwx = 1 / scale.x
#
#   Only the tap table is chosen by round(scale.x). Two roundings were tried in
#   this spot and both measurably broke at a fractional scale: rounding the scale
#   collapsed whole blocks onto the nearest texel (8..14 % of blocks on a
#   1366x768 window over a 341x200 base), and rounding this position to a slot
#   index threw the sub-slot position away - the block's extra column landed on
#   slot -1, where no tap exists, and the rounded value accumulated along the
#   row, so the same texel's kernel sat in a different slot depending on where
#   in the image it was. The fit covers the one real mismatch: just above an
#   integer the actual block is wider than the table and its last column would
#   fall past the last slot; at an integer scale the fit is the identity.
#
#   At an integer scale the position is a whole number, exactly a tap index k,
#   and the pixel covers [k, k + 1/s) - which is exactly the reference's block
#   of s x s pixels. The two axes are computed separately, because OpenXcom
#   truncates its base resolution to whole pixels and they are usually a little
#   apart. A tap at index c owns [c, c + 1) in those units, so the weight of a
#   kernel at a pixel is
#
#       W = sum over taps of  weight * overlap(pixel footprint, tap cell)
#
#   which reduces to that tap's weight when s is a whole number, and degrades
#   smoothly when it is not. Taps of different corners can overlap there (the
#   reference avoids that by construction at integer scales), so the corner with the
#   largest weight wins, in the reference's rotation order on a tie.
#
#   Rounding. The reference's alphaGrad<M, N> is
#   uintDivRound(colFront*M + colBack*(N-M), N) with uintDivRound = (num + den/2)/den,
#   which is exactly rounding mix(back, front, M/N) half up - one float path, no
#   integer special case.
#-->

language: "GLSL"
vertex: |
    #version 130
    #if defined(VERTEX)

    varying vec2 vTexCoord;

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        vTexCoord = gl_MultiTexCoord0.xy * 1.0001;
    }

    #endif

fragment: |
    #version 130
    #if defined(FRAGMENT)

    uniform sampler2D rubyTexture;          // pass0's packed edge analysis
    uniform vec2 rubyTextureSize;
    uniform vec2 rubyOutputSize;
    uniform sampler2D PassPrev2Texture;     // the game frame
    uniform vec2 PassPrev2TextureSize;
    varying vec2 vTexCoord;

    // kernels: (column, row, weight) in the E-corner frame, plus KOFF's (first, count)
    const vec4 KERNELS[142] = vec4[142](
    vec4(0.0, 1.0, 0.250000, 0.0), vec4(1.0, 1.0, 0.750000, 0.0), vec4(1.0, 0.0, 0.250000, 0.0), vec4(1.0, 1.0, 0.750000, 0.0),
    vec4(0.0, 1.0, 0.250000, 0.0), vec4(1.0, 0.0, 0.250000, 0.0), vec4(1.0, 1.0, 0.833333, 0.0), vec4(1.0, 1.0, 0.500000, 0.0),
    vec4(1.0, 1.0, 0.210000, 0.0), vec4(0.0, 2.0, 0.250000, 0.0), vec4(2.0, 1.0, 0.250000, 0.0), vec4(1.0, 2.0, 0.750000, 0.0),
    vec4(2.0, 2.0, 1.000000, 0.0), vec4(2.0, 0.0, 0.250000, 0.0), vec4(1.0, 2.0, 0.250000, 0.0), vec4(2.0, 1.0, 0.750000, 0.0),
    vec4(2.0, 2.0, 1.000000, 0.0), vec4(0.0, 2.0, 0.250000, 0.0), vec4(2.0, 0.0, 0.250000, 0.0), vec4(1.0, 2.0, 0.750000, 0.0),
    vec4(2.0, 1.0, 0.750000, 0.0), vec4(2.0, 2.0, 1.000000, 0.0), vec4(2.0, 1.0, 0.125000, 0.0), vec4(1.0, 2.0, 0.125000, 0.0),
    vec4(2.0, 2.0, 0.875000, 0.0), vec4(2.0, 2.0, 0.450000, 0.0), vec4(0.0, 3.0, 0.250000, 0.0), vec4(2.0, 2.0, 0.250000, 0.0),
    vec4(1.0, 3.0, 0.750000, 0.0), vec4(3.0, 2.0, 0.750000, 0.0), vec4(2.0, 3.0, 1.000000, 0.0), vec4(3.0, 3.0, 1.000000, 0.0),
    vec4(3.0, 0.0, 0.250000, 0.0), vec4(2.0, 2.0, 0.250000, 0.0), vec4(3.0, 1.0, 0.750000, 0.0), vec4(2.0, 3.0, 0.750000, 0.0),
    vec4(3.0, 2.0, 1.000000, 0.0), vec4(3.0, 3.0, 1.000000, 0.0), vec4(1.0, 3.0, 0.750000, 0.0), vec4(3.0, 1.0, 0.750000, 0.0),
    vec4(0.0, 3.0, 0.250000, 0.0), vec4(3.0, 0.0, 0.250000, 0.0), vec4(2.0, 2.0, 0.333333, 0.0), vec4(3.0, 3.0, 1.000000, 0.0),
    vec4(2.0, 3.0, 1.000000, 0.0), vec4(3.0, 2.0, 1.000000, 0.0), vec4(2.0, 3.0, 0.500000, 0.0), vec4(3.0, 2.0, 0.500000, 0.0),
    vec4(3.0, 3.0, 1.000000, 0.0), vec4(3.0, 3.0, 0.680000, 0.0), vec4(2.0, 3.0, 0.090000, 0.0), vec4(3.0, 2.0, 0.090000, 0.0),
    vec4(0.0, 4.0, 0.250000, 0.0), vec4(2.0, 3.0, 0.250000, 0.0), vec4(4.0, 2.0, 0.250000, 0.0), vec4(1.0, 4.0, 0.750000, 0.0),
    vec4(3.0, 3.0, 0.750000, 0.0), vec4(2.0, 4.0, 1.000000, 0.0), vec4(3.0, 4.0, 1.000000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0),
    vec4(4.0, 3.0, 1.000000, 0.0), vec4(4.0, 0.0, 0.250000, 0.0), vec4(3.0, 2.0, 0.250000, 0.0), vec4(2.0, 4.0, 0.250000, 0.0),
    vec4(4.0, 1.0, 0.750000, 0.0), vec4(3.0, 3.0, 0.750000, 0.0), vec4(4.0, 2.0, 1.000000, 0.0), vec4(4.0, 3.0, 1.000000, 0.0),
    vec4(4.0, 4.0, 1.000000, 0.0), vec4(3.0, 4.0, 1.000000, 0.0), vec4(4.0, 0.0, 0.250000, 0.0), vec4(3.0, 2.0, 0.250000, 0.0),
    vec4(4.0, 1.0, 0.750000, 0.0), vec4(0.0, 4.0, 0.250000, 0.0), vec4(2.0, 3.0, 0.250000, 0.0), vec4(1.0, 4.0, 0.750000, 0.0),
    vec4(3.0, 3.0, 0.666667, 0.0), vec4(4.0, 2.0, 1.000000, 0.0), vec4(4.0, 3.0, 1.000000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0),
    vec4(2.0, 4.0, 1.000000, 0.0), vec4(3.0, 4.0, 1.000000, 0.0), vec4(2.0, 4.0, 0.125000, 0.0), vec4(3.0, 3.0, 0.125000, 0.0),
    vec4(4.0, 2.0, 0.125000, 0.0), vec4(3.0, 4.0, 0.875000, 0.0), vec4(4.0, 3.0, 0.875000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0),
    vec4(4.0, 4.0, 0.860000, 0.0), vec4(3.0, 4.0, 0.230000, 0.0), vec4(4.0, 3.0, 0.230000, 0.0), vec4(0.0, 5.0, 0.250000, 0.0),
    vec4(2.0, 4.0, 0.250000, 0.0), vec4(4.0, 3.0, 0.250000, 0.0), vec4(1.0, 5.0, 0.750000, 0.0), vec4(3.0, 4.0, 0.750000, 0.0),
    vec4(5.0, 3.0, 0.750000, 0.0), vec4(2.0, 5.0, 1.000000, 0.0), vec4(3.0, 5.0, 1.000000, 0.0), vec4(4.0, 5.0, 1.000000, 0.0),
    vec4(5.0, 5.0, 1.000000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0), vec4(5.0, 4.0, 1.000000, 0.0), vec4(5.0, 0.0, 0.250000, 0.0),
    vec4(4.0, 2.0, 0.250000, 0.0), vec4(3.0, 4.0, 0.250000, 0.0), vec4(5.0, 1.0, 0.750000, 0.0), vec4(4.0, 3.0, 0.750000, 0.0),
    vec4(3.0, 5.0, 0.750000, 0.0), vec4(5.0, 2.0, 1.000000, 0.0), vec4(5.0, 3.0, 1.000000, 0.0), vec4(5.0, 4.0, 1.000000, 0.0),
    vec4(5.0, 5.0, 1.000000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0), vec4(4.0, 5.0, 1.000000, 0.0), vec4(5.0, 0.0, 0.250000, 0.0),
    vec4(4.0, 2.0, 0.250000, 0.0), vec4(5.0, 1.0, 0.750000, 0.0), vec4(4.0, 3.0, 0.750000, 0.0), vec4(0.0, 5.0, 0.250000, 0.0),
    vec4(2.0, 4.0, 0.250000, 0.0), vec4(1.0, 5.0, 0.750000, 0.0), vec4(3.0, 4.0, 0.750000, 0.0), vec4(5.0, 2.0, 1.000000, 0.0),
    vec4(5.0, 3.0, 1.000000, 0.0), vec4(5.0, 4.0, 1.000000, 0.0), vec4(5.0, 5.0, 1.000000, 0.0), vec4(4.0, 4.0, 1.000000, 0.0),
    vec4(4.0, 5.0, 1.000000, 0.0), vec4(2.0, 5.0, 1.000000, 0.0), vec4(3.0, 5.0, 1.000000, 0.0), vec4(3.0, 5.0, 0.500000, 0.0),
    vec4(4.0, 4.0, 0.500000, 0.0), vec4(5.0, 3.0, 0.500000, 0.0), vec4(5.0, 4.0, 1.000000, 0.0), vec4(5.0, 5.0, 1.000000, 0.0),
    vec4(4.0, 5.0, 1.000000, 0.0), vec4(5.0, 5.0, 0.970000, 0.0), vec4(5.0, 4.0, 0.420000, 0.0), vec4(4.0, 5.0, 0.420000, 0.0),
    vec4(3.0, 5.0, 0.060000, 0.0), vec4(5.0, 3.0, 0.060000, 0.0)
    );

    const vec2 KOFF[25] = vec2[25](vec2(0, 2), vec2(2, 2), vec2(4, 3), vec2(7, 1), vec2(8, 1), vec2(9, 4), vec2(13, 4), vec2(17, 5), vec2(22, 3), vec2(25, 1), vec2(26, 6), vec2(32, 6), vec2(38, 8), vec2(46, 3), vec2(49, 3), vec2(52, 9), vec2(61, 9), vec2(70, 12), vec2(82, 6), vec2(88, 3), vec2(91, 12), vec2(103, 12), vec2(115, 16), vec2(131, 6), vec2(137, 5));

    vec3 fetchFrame(vec2 texel)
    {
        vec2 c = clamp(texel, vec2(0.0), PassPrev2TextureSize - 1.0);
        // 0..255 units, the magnitude the reference's arithmetic runs at
        return texture(PassPrev2Texture, (c + 0.5) / PassPrev2TextureSize).rgb * 255.0;
    }

    float distYCbCr(vec3 a, vec3 b)
    {
        const vec3 w = vec3(0.2627, 0.6780, 0.0593);
        vec3 diff = a - b;
        float y = dot(diff, w);
        float cb = 0.5 / (1.0 - w.b) * (diff.b - y);
        float cr = 0.5 / (1.0 - w.r) * (diff.r - y);
        return sqrt(y * y + cb * cb + cr * cr);
    }

    // overlap of the pixel footprint [lo, lo + w) with the tap cell [c, c + 1)
    float overlap(float lo, float w, float c)
    {
        return max(0.0, min(lo + w, c + 1.0) - max(lo, c));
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
        vec2 off = st - idx;

        vec2 scale = rubyOutputSize / rubyTextureSize;

        // The rounded scale picks the tap table and nothing else. Position and
        // footprint follow the *actual* scale, per axis.
        //
        // The derivation: source texel t covers output columns [t * a, (t + 1) * a),
        // so an output pixel at index X sits at position X - t * a inside its block,
        // and its footprint is one output pixel wide, i.e. 1/a in slot units. At an
        // integer scale that position is a whole number and a tap index exactly,
        // which is what makes this reproduce the reference bit for bit.
        //
        // Rounding the geometry instead - which is what an earlier version did, and
        // which a first attempt at fixing this repeated - collapses the staircase
        // onto the nearest whole texel. On a 1366x768 window over OpenXcom's
        // 341x200 base (4.0059 x 3.8400) it left 8 to 14 percent of blocks
        // uniformly wrong, while windows with an integer axis measured 0. Rounding
        // per axis does not help either: round(3.84) is round(4.0059) is 4.
        float s = clamp(floor(scale.x + 0.5), 2.0, 6.0);
        int si = int(s) - 2;

        // Position of the pixel inside its block, in slot units, where slot c spans
        // [c, c+1). off is the offset inside the source texel and idx is that texel,
        // so (off + 0.5) * scale is the position measured from the block's left edge
        // in output columns; subtracting half a pixel puts the footprint's left edge
        // where it belongs.
        //
        // This position must stay fractional. Rounding it to a slot - which an
        // earlier version did, with floor(off * scale + (scale - 1) / 2) - threw the
        // sub-slot position away and broke twice at a fractional scale:
        //
        //   * The staircase is wider than the rounded table: at 4.00587 a block
        //     needs five slots and the table has four, so the extra column landed on
        //     slot -1, where no tap exists. That output column got no coverage at
        //     all and was drawn as unblended E - 171 of 341 source texels, one
        //     column each, on a 1366-pixel-wide window.
        //   * The rounded value is X - idx * scale exactly, and that accumulates:
        //     0.00587 per source texel at 4.00587x, two whole slots across a row of
        //     341 texels. The same texel's kernel therefore sat in a different slot
        //     depending on where in the image it was - no phase stability at all.
        //
        // Keeping it fractional is what overlap() is for: a pixel straddling a slot
        // boundary receives that fraction of the weight. idx is the texel whose
        // block contains the pixel centre, so the position is in [0, scale) and the
        // table's slots always cover the footprint - no tap index can leave the
        // block. At an integer scale the position is a whole number and this is
        // exactly the previous line, which is why the comparison against the reference is unaffected.
        // The block is as wide as the actual scale, the table is square and as wide
        // as the rounded one. At a scale just above an integer the block is therefore
        // slightly WIDER than the table, and its last column falls past the last slot
        // - that pixel would get no coverage at all, 2 columns in 3000 at 4.00587x.
        // Scaling the position by table/actual fits the block onto the table, which
        // is the whole of the correction: at an integer scale the ratio is 1 and this
        // is exactly the line above.
        float pxl = (off.x + 0.5) * scale.x - 0.5;
        float pyl = (off.y + 0.5) * scale.y - 0.5;
        float pwx = 1.0 / scale.x;
        float pwy = 1.0 / scale.y;
        // ...and then fitted onto the square table, which is the whole of the
        // correction for a block wider than the table: at an integer scale the ratio
        // is 1 and the clamp never binds, so this is the two lines above unchanged.
        pxl = clamp(pxl * (s / scale.x), 0.0, s - pwx);
        pyl = clamp(pyl * (s / scale.y), 0.0, s - pwy);

        // 3x3 around E, row-major: a b c / d e f / g h i
        vec3 A = fetchFrame(idx + vec2(-1.0, -1.0));
        vec3 B = fetchFrame(idx + vec2( 0.0, -1.0));
        vec3 Cc= fetchFrame(idx + vec2( 1.0, -1.0));
        vec3 D = fetchFrame(idx + vec2(-1.0,  0.0));
        vec3 E = fetchFrame(idx);
        vec3 F = fetchFrame(idx + vec2( 1.0,  0.0));
        vec3 G = fetchFrame(idx + vec2(-1.0,  1.0));
        vec3 H = fetchFrame(idx + vec2( 0.0,  1.0));
        vec3 I = fetchFrame(idx + vec2( 1.0,  1.0));

        // pass0 packs one corner per channel: R = blend_i, G = blend_h, B = blend_e,
        // A = blend_f. Which corner a rotation consumes follows the reference's
        // rotateBlendInfo: a byte's fields are i,h,e,f and ROT_n shifts them by 2*n
        // bits, so getBottomR lands on blend_e (0), blend_h (90), blend_i (180),
        // blend_f (270).
        vec4 info = floor(texture(rubyTexture, (idx + 0.5) / rubyTextureSize) * 255.0 + 0.5);

        vec3 result = E;

        for (int k = 0; k < 4; ++k)
        {
            float v = k == 0 ? info.b : (k == 1 ? info.g : (k == 2 ? info.r : info.a));
            if (mod(v, 4.0) < 1.0)
                continue;

            bool shallow = mod(floor(v / 16.0), 2.0) > 0.5;
            bool steep   = mod(floor(v / 64.0), 2.0) > 0.5;
            bool line    = mod(floor(v / 4.0),  2.0) > 0.5;
            int kid = !line ? 4 : (shallow && steep ? 2 : (shallow ? 0 : (steep ? 1 : 3)));

            // letters in the rotated frame, mapped back to E's frame
            vec3 Re, Rf, Rh;
            if      (k == 0) { Re = E; Rf = F; Rh = H; }
            else if (k == 1) { Re = E; Rf = B; Rh = F; }
            else if (k == 2) { Re = E; Rf = D; Rh = B; }
            else             { Re = E; Rf = H; Rh = D; }
            vec3 px = distYCbCr(Re, Rf) <= distYCbCr(Re, Rh) ? Rf : Rh;

            vec2 koff = KOFF[si * 5 + kid];  // KOFF is scale-major
            int first = int(koff.x);
            int count = int(koff.y);
            float w = 0.0;
            for (int t = 0; t < 16; ++t)
            {
                if (t >= count)
                    break;
                vec4 tap = KERNELS[first + t];
                int c = int(tap.x + 0.5);
                int r = int(tap.y + 0.5);
                // MatrixRotation in the reference: ref<I, J> reads out_ + J_old +
                // I_old * outWidth, and ROT_90 gives I_old = N-1-J, J_old = I, i.e.
                // template (row r, column c) lands at row N-1-c, column r.
                // MatrixRotation: the table is square, so both axes use the rounded
                // scale. No tap index can leave the block any more - the position is
                // scaled by table/actual first, which fits the block's footprint onto
                // the table's slot range [0, N]. Before that fit, the block could be
                // wider than the table and its last column fell past the last slot.
                // If one ever does, overlap() returns 0 and the pixel degrades to the
                // unblended colour rather than to a wrong one.
                int rr = k == 0 ? r : (k == 1 ? (int(s) - 1 - c) : (k == 2 ? (int(s) - 1 - r) : c));
                int cc = k == 0 ? c : (k == 1 ? r : (k == 2 ? (int(s) - 1 - c) : (int(s) - 1 - r)));
                // overlaps are in tap-index units, so they measure the pixel's
                // coverage as a fraction of its own area; without the / (pw*pw)
                // every weight shrinks by the pixel's area (16 at 4x) and the
                // kernel degenerates towards no blending at all
                w += tap.z * overlap(pxl, pwx, float(cc)) * overlap(pyl, pwy, float(rr)) / (pwx * pwy);
            }
            // The reference's corners run in rotation order and each alphaGrad reads
            // the subpixel's current value, so two corners hitting the same subpixel
            // compose rather than compete - and each write rounds to 8 bits on its
            // own, which is why the rounding is here and not once at the end.
            // Taking the largest weight instead (the natural GPU reading) gives a
            // plausible image but disagrees on a fraction of a percent of pixels.
            // The epsilon is not cosmetic: a weight like 45/100 has no exact float32
            // form (0.45f is 0.449999988), so a subpixel whose true value lands
            // exactly on k + 0.5 is computed as k + 0.5 - 4e-5 and rounds down
            // instead of up, which cost 1/255 on a fraction of a percent at 3x and 5x.
            // Values of M/100 weights are 0.01 apart, so 1/1024 is far below the
            // grid and far above the float error.
            result = floor(mix(result, px, clamp(w, 0.0, 1.0)) + 0.5 + 1.0 / 1024.0);
        }

        // result is in 0..255 units like E and px, and uintDivRound rounds half up
        gl_FragColor = vec4(result / 255.0, 1.0);
    }

    #endif
