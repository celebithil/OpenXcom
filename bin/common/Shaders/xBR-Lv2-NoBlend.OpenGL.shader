#<!--
#   Hyllian's xBR-lv2-noblend Shader
#
#   Copyright (C) 2011-2016 Hyllian - sergiogdb@gmail.com
#
#   Ported to the OpenXcom single-pass OpenGL shader format from
#   libretro glsl-shaders (https://github.com/libretro/glsl-shaders).
#
#   Permission is hereby granted, free of charge, to any person obtaining a copy
#   of this software and associated documentation files (the "Software"), to deal
#   in the Software without restriction, including without limitation the rights
#   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
#   copies of the Software, and to permit persons to whom the Software is
#   furnished to do so, subject to the following conditions:
#
#   The above copyright notice and this permission notice shall be included in
#   all copies or substantial portions of the Software.
#
#-->

language: "GLSL"
linear: false
vertex: |
    uniform vec2 rubyTextureSize;

    varying vec2 texCoord;
    varying vec4 t1;
    varying vec4 t2;
    varying vec4 t3;
    varying vec4 t4;
    varying vec4 t5;
    varying vec4 t6;
    varying vec4 t7;

    void main() {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;

        float dx = (1.0 / rubyTextureSize.x);
        float dy = (1.0 / rubyTextureSize.y);

        texCoord     = gl_MultiTexCoord0.xy;
        texCoord.x *= 1.00000001;
        t1 = gl_MultiTexCoord0.xxxy + vec4( -dx, 0, dx,-2.0*dy); // A1 B1 C1
        t2 = gl_MultiTexCoord0.xxxy + vec4( -dx, 0, dx,    -dy); //  A  B  C
        t3 = gl_MultiTexCoord0.xxxy + vec4( -dx, 0, dx,      0); //  D  E  F
        t4 = gl_MultiTexCoord0.xxxy + vec4( -dx, 0, dx,     dy); //  G  H  I
        t5 = gl_MultiTexCoord0.xxxy + vec4( -dx, 0, dx, 2.0*dy); // G5 H5 I5
        t6 = gl_MultiTexCoord0.xyyy + vec4(-2.0*dx,-dy, 0,  dy); // A0 D0 G0
        t7 = gl_MultiTexCoord0.xyyy + vec4( 2.0*dx,-dy, 0,  dy); // C4 F4 I4
    }
fragment: |
    uniform sampler2D rubyTexture;
    uniform vec2 rubyTextureSize;

    varying vec2 texCoord;
    varying vec4 t1;
    varying vec4 t2;
    varying vec4 t3;
    varying vec4 t4;
    varying vec4 t5;
    varying vec4 t6;
    varying vec4 t7;

    // parameter defaults (from libretro "#pragma parameter" lines)
    #define XBR_EQ_THRESHOLD 0.6
    #define XBR_LV2_COEFFICIENT 2.0

    #define lv2_cf XBR_LV2_COEFFICIENT

    const vec3 Y = vec3(0.2126, 0.7152, 0.0722);

    // Difference between vector components.
    vec4 df(vec4 A, vec4 B)
    {
        return vec4(abs(A-B));
    }

    // Compare two vectors and return their components are different.
    vec4 diff(vec4 A, vec4 B)
    {
        return vec4(notEqual(A, B));
    }

    // Determine if two vector components are equal based on a threshold.
    vec4 eq(vec4 A, vec4 B)
    {
        return (step(df(A, B), vec4(XBR_EQ_THRESHOLD)));
    }

    // Determine if two vector components are NOT equal based on a threshold.
    vec4 neq(vec4 A, vec4 B)
    {
        return (vec4(1.0, 1.0, 1.0, 1.0) - eq(A, B));
    }

    // Weighted distance.
    vec4 wd(vec4 a, vec4 b, vec4 c, vec4 d, vec4 e, vec4 f, vec4 g, vec4 h)
    {
        return (df(a,b) + df(a,c) + df(d,e) + df(d,f) + 4.0*df(g,h));
    }

    float c_df(vec3 c1, vec3 c2)
    {
        vec3 df = abs(c1 - c2);
        return df.r + df.g + df.b;
    }

    void main()
    {
        vec4 edri, edr, edr_l, edr_u; // px = pixel, edr = edge detection rule
        vec4 irlv1, irlv2l, irlv2u, block_3d;
        bvec4 nc, px;
        vec4 fx, fx_l, fx_u; // inequations of straight lines.

        vec2 fp  = fract(texCoord*rubyTextureSize);

        vec3 A1 = texture2D(rubyTexture, t1.xw ).xyz;
        vec3 B1 = texture2D(rubyTexture, t1.yw ).xyz;
        vec3 C1 = texture2D(rubyTexture, t1.zw ).xyz;
        vec3 A  = texture2D(rubyTexture, t2.xw ).xyz;
        vec3 B  = texture2D(rubyTexture, t2.yw ).xyz;
        vec3 C  = texture2D(rubyTexture, t2.zw ).xyz;
        vec3 D  = texture2D(rubyTexture, t3.xw ).xyz;
        vec3 E  = texture2D(rubyTexture, t3.yw ).xyz;
        vec3 F  = texture2D(rubyTexture, t3.zw ).xyz;
        vec3 G  = texture2D(rubyTexture, t4.xw ).xyz;
        vec3 H  = texture2D(rubyTexture, t4.yw ).xyz;
        vec3 I  = texture2D(rubyTexture, t4.zw ).xyz;
        vec3 G5 = texture2D(rubyTexture, t5.xw ).xyz;
        vec3 H5 = texture2D(rubyTexture, t5.yw ).xyz;
        vec3 I5 = texture2D(rubyTexture, t5.zw ).xyz;
        vec3 A0 = texture2D(rubyTexture, t6.xy ).xyz;
        vec3 D0 = texture2D(rubyTexture, t6.xz ).xyz;
        vec3 G0 = texture2D(rubyTexture, t6.xw ).xyz;
        vec3 C4 = texture2D(rubyTexture, t7.xy ).xyz;
        vec3 F4 = texture2D(rubyTexture, t7.xz ).xyz;
        vec3 I4 = texture2D(rubyTexture, t7.xw ).xyz;

        // equivalent of: mul(mat4x3(...), Y)
        vec4 b = vec4(dot(B, Y), dot(D, Y), dot(H, Y), dot(F, Y));
        vec4 c = vec4(dot(C, Y), dot(A, Y), dot(G, Y), dot(I, Y));
        vec4 e = vec4(dot(E, Y));
        vec4 d  = b.yzwx;
        vec4 f  = b.wxyz;
        vec4 g  = c.zwxy;
        vec4 h  = b.zwxy;
        vec4 i  = c.wxyz;

        vec4 i4 = vec4(dot(I4, Y), dot(C1, Y), dot(A0, Y), dot(G5, Y));
        vec4 i5 = vec4(dot(I5, Y), dot(C4, Y), dot(A1, Y), dot(G0, Y));
        vec4 h5 = vec4(dot(H5, Y), dot(F4, Y), dot(B1, Y), dot(D0, Y));
        vec4 f4 = h5.yzwx;

        vec4 Ao = vec4( 1.0, -1.0, -1.0, 1.0 );
        vec4 Bo = vec4( 1.0,  1.0, -1.0,-1.0 );
        vec4 Co = vec4( 1.5,  0.5, -0.5, 0.5 );
        vec4 Ax = vec4( 1.0, -1.0, -1.0, 1.0 );
        vec4 Bx = vec4( 0.5,  2.0, -0.5,-2.0 );
        vec4 Cx = vec4( 1.0,  1.0, -0.5, 0.0 );
        vec4 Ay = vec4( 1.0, -1.0, -1.0, 1.0 );
        vec4 By = vec4( 2.0,  0.5, -2.0,-0.5 );
        vec4 Cy = vec4( 2.0,  0.0, -1.0, 0.5 );

        // These inequations define the line below which interpolation occurs.
        fx     = vec4(greaterThan(Ao*fp.y+Bo*fp.x, Co));
        fx_l   = vec4(greaterThan(Ax*fp.y+Bx*fp.x, Cx));
        fx_u   = vec4(greaterThan(Ay*fp.y+By*fp.x, Cy));

        // CORNER_A corner detection
        irlv1      = diff(e,f) * diff(e,h);

        irlv2l = diff(e,g) * diff(d,g);
        irlv2u = diff(e,c) * diff(b,c);

        vec4 wd1 = wd( e, c,  g, i, h5, f4, h, f);
        vec4 wd2 = wd( h, d, i5, f, i4,  b, e, i);

        edri  = step(wd1, wd2) * irlv1;
        edr   = step(wd1 + vec4(0.1, 0.1, 0.1, 0.1), wd2) * step(vec4(0.5, 0.5, 0.5, 0.5), irlv1);
        edr_l = step( lv2_cf*df(f,g), df(h,c) ) * irlv2l * edr;
        edr_u = step( lv2_cf*df(h,c), df(f,g) ) * irlv2u * edr;

        nc = bvec4( edr * ( fx + edr_l * (fx_l)) + edr_u * fx_u);

        px = lessThanEqual(df(e, f), df(e, h));

        vec3 res1 = nc.x ? px.x ? F : H : nc.y ? px.y ? B : F : nc.z ? px.z ? D : B : E;
        vec3 res2 = nc.w ? px.w ? H : D : nc.z ? px.z ? D : B : nc.y ? px.y ? B : F : E;

        // equivalent of: mul(mat2x3(res1, res2), Y)
        vec2 df12 = abs( vec2(dot(res1, Y), dot(res2, Y)) - e.xy);

        vec3 res = mix(res1, res2, step(df12.x, df12.y));

        gl_FragColor.xyz = res;
    }
