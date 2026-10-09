#<!--
#   Deposterize - pass 0 (horizontal)
#
#   Ported from libretro/glsl-shaders misc/shaders/deposterize-pass0.glsl.
#-->

language: "GLSL"
vertex: |
    #version 130
    #if defined(VERTEX)

    #if __VERSION__ >= 130
    #define COMPAT_VARYING out
    #define COMPAT_ATTRIBUTE in
    #define COMPAT_TEXTURE texture
    #else
    #define COMPAT_VARYING varying 
    #define COMPAT_ATTRIBUTE attribute 
    #define COMPAT_TEXTURE texture2D
    #endif

    #ifdef GL_ES
    #define COMPAT_PRECISION mediump
    #else
    #define COMPAT_PRECISION
    #endif

    COMPAT_VARYING vec4 COL0;
    COMPAT_VARYING vec4 TEX0;
    COMPAT_VARYING vec4 t1;

    vec4 _oPosition1; 
    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;

    #define vTexCoord TEX0.xy
    #define SourceSize vec4(TextureSize, 1.0 / TextureSize)

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        COL0 = gl_Color;
        TEX0.xy = gl_MultiTexCoord0.xy * 1.0001;
        vec2 ps = vec2(SourceSize.zw);
        float dx = ps.x;
        float dy = ps.y;
        t1 = vTexCoord.xxxy + vec4( -dx, 0, dx,      0); //  D  E  F
    }
    #endif

fragment: |
    #version 130
    #if defined(FRAGMENT)

    #if __VERSION__ >= 130
    #define COMPAT_VARYING in
    #define COMPAT_TEXTURE texture
    out vec4 FragColor;
    #else
    #define COMPAT_VARYING varying
    #define FragColor gl_FragColor
    #define COMPAT_TEXTURE texture2D
    #endif

    #ifdef GL_ES
    #ifdef GL_FRAGMENT_PRECISION_HIGH
    precision highp float;
    #else
    precision mediump float;
    #endif
    #define COMPAT_PRECISION mediump
    #else
    #define COMPAT_PRECISION
    #endif

    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;
    uniform sampler2D Texture;
    COMPAT_VARYING vec4 TEX0;
    COMPAT_VARYING vec4 t1;

    // compatibility #defines
    #define Source Texture
    #define vTexCoord TEX0.xy

    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define OutputSize vec4(OutputSize, 1.0 / OutputSize)


    #define EQ_THRESH1 0.01
    #define DIFF_THRESH1 0.06


    #define EQ   EQ_THRESH1
    #define DF  DIFF_THRESH1

    vec3 df3(vec3 c1, vec3 c2)
    {
          return abs(c1 - c2);
    }

    bvec3 eq3(vec3 A, vec3 B)
    {
        return lessThanEqual(df3(A, B) , vec3(EQ));
    }

    void main()
    {
        vec3 res;

        vec3 D  = COMPAT_TEXTURE(Source, t1.xw).rgb;
        vec3 E  = COMPAT_TEXTURE(Source, t1.yw).rgb;
        vec3 F  = COMPAT_TEXTURE(Source, t1.zw).rgb;

        bvec3 test1 = eq3(D, F);
        bvec3 test2 = eq3(D, E);
        bvec3 test3 = eq3(E, F);

        bvec3 test4 = lessThanEqual(df3(E, F) , vec3(DF, DF, DF));
        bvec3 test5 = lessThanEqual(df3(D, E) , vec3(DF, DF, DF));

        res = ((test1 == bvec3(false)) && ((test4 == bvec3(true)) && (test2 == bvec3(true)) || (test5 == bvec3(true)) && (test3 == bvec3(true)))) ? 0.5*(D+F) : E;

       FragColor = vec4(res, 1.0);
    } 
    #endif
