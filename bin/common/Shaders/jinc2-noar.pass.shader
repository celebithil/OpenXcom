#<!--
#   Jinc2 sharper (anti-ringing disabled)
#
#   by Hyllian, GNU GPL v2 license.
#   Variant for the Super xBR + Deposterize chain (JINC2_AR_STRENGTH = 0).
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

    vec4 _oPosition1; 
    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        COL0 = gl_Color;
        TEX0.xy = gl_MultiTexCoord0.xy * 1.0001;
    }
    #endif

fragment: |
    #version 130
    #if defined(FRAGMENT)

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

    #if __VERSION__ >= 130
    #define COMPAT_VARYING in
    #define COMPAT_TEXTURE texture
    out COMPAT_PRECISION vec4 FragColor;
    #else
    #define COMPAT_VARYING varying
    #define FragColor gl_FragColor
    #define COMPAT_TEXTURE texture2D
    #endif

    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;
    uniform sampler2D Texture;
    COMPAT_VARYING vec4 TEX0;

    // compatibility #defines
    #define Source Texture
    #define vTexCoord TEX0.xy

    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define OutputSize vec4(OutputSize, 1.0 / OutputSize)


    #define JINC2_WINDOW_SINC 0.42
    #define JINC2_SINC 0.92
    #define JINC2_AR_STRENGTH 0.0
    #define halfpi  1.5707963267948966192313216916398
    #define pi      3.1415926535897932384626433832795
    #define wa      (JINC2_WINDOW_SINC*pi)
    #define wb      (JINC2_SINC*pi)


    const vec3 Y = vec3(0.299, 0.587, 0.114);

    float df(float A, float B)
    {
        return abs(A-B);
    }

    // Calculates the distance between two points
    float d(vec2 pt1, vec2 pt2)
    {
      vec2 v = pt2 - pt1;
      return sqrt(dot(v,v));
    }

    vec3 min4(vec3 a, vec3 b, vec3 c, vec3 d)
    {
        return min(a, min(b, min(c, d)));
    }
    vec3 max4(vec3 a, vec3 b, vec3 c, vec3 d)
    {
        return max(a, max(b, max(c, d)));
    }

    vec4 resampler(vec4 x)
    {
        vec4 res;
        res.x = (x.x==0.0) ?  wa*wb  :  sin(x.x*wa)*sin(x.x*wb)/(x.x*x.x);
        res.y = (x.y==0.0) ?  wa*wb  :  sin(x.y*wa)*sin(x.y*wb)/(x.y*x.y);
        res.z = (x.z==0.0) ?  wa*wb  :  sin(x.z*wa)*sin(x.z*wb)/(x.z*x.z);
        res.w = (x.w==0.0) ?  wa*wb  :  sin(x.w*wa)*sin(x.w*wb)/(x.w*x.w);
        return res;
    }

    void main()
    {
          vec3 color;
          mat4x4 weights;

          vec2 dx = vec2(1.0, 0.0);
          vec2 dy = vec2(0.0, 1.0);

          vec2 pc = vTexCoord * SourceSize.xy;

          vec2 tc = (floor(pc-vec2(0.5,0.5))+vec2(0.5,0.5));

          weights[0] = resampler(vec4(d(pc, tc    -dx    -dy), d(pc, tc           -dy), d(pc, tc    +dx    -dy), d(pc, tc+2.0*dx    -dy)));
          weights[1] = resampler(vec4(d(pc, tc    -dx       ), d(pc, tc              ), d(pc, tc    +dx       ), d(pc, tc+2.0*dx       )));
          weights[2] = resampler(vec4(d(pc, tc    -dx    +dy), d(pc, tc           +dy), d(pc, tc    +dx    +dy), d(pc, tc+2.0*dx    +dy)));
          weights[3] = resampler(vec4(d(pc, tc    -dx+2.0*dy), d(pc, tc       +2.0*dy), d(pc, tc    +dx+2.0*dy), d(pc, tc+2.0*dx+2.0*dy)));

          //weights[0][0] = weights[0][3] = weights[3][0] = weights[3][3] = 0.0;

          dx = dx / SourceSize.xy;
          dy = dy / SourceSize.xy;
          tc = tc / SourceSize.xy;

         // reading the texels

          vec3 c00 = COMPAT_TEXTURE(Source, tc    -dx    -dy).xyz;
          vec3 c10 = COMPAT_TEXTURE(Source, tc           -dy).xyz;
          vec3 c20 = COMPAT_TEXTURE(Source, tc    +dx    -dy).xyz;
          vec3 c30 = COMPAT_TEXTURE(Source, tc+2.0*dx    -dy).xyz;
          vec3 c01 = COMPAT_TEXTURE(Source, tc    -dx       ).xyz;
          vec3 c11 = COMPAT_TEXTURE(Source, tc              ).xyz;
          vec3 c21 = COMPAT_TEXTURE(Source, tc    +dx       ).xyz;
          vec3 c31 = COMPAT_TEXTURE(Source, tc+2.0*dx       ).xyz;
          vec3 c02 = COMPAT_TEXTURE(Source, tc    -dx    +dy).xyz;
          vec3 c12 = COMPAT_TEXTURE(Source, tc           +dy).xyz;
          vec3 c22 = COMPAT_TEXTURE(Source, tc    +dx    +dy).xyz;
          vec3 c32 = COMPAT_TEXTURE(Source, tc+2.0*dx    +dy).xyz;
          vec3 c03 = COMPAT_TEXTURE(Source, tc    -dx+2.0*dy).xyz;
          vec3 c13 = COMPAT_TEXTURE(Source, tc       +2.0*dy).xyz;
          vec3 c23 = COMPAT_TEXTURE(Source, tc    +dx+2.0*dy).xyz;
          vec3 c33 = COMPAT_TEXTURE(Source, tc+2.0*dx+2.0*dy).xyz;



          color = mul(weights[0], mat4x3(c00, c10, c20, c30));
          color+= mul(weights[1], mat4x3(c01, c11, c21, c31));
          color+= mul(weights[2], mat4x3(c02, c12, c22, c32));
          color+= mul(weights[3], mat4x3(c03, c13, c23, c33));
          color = color/(dot(mul(weights, vec4(1.)), vec4(1.)));



          // Anti-ringing
          //  Get min/max samples
          pc = vTexCoord;
          c00 = COMPAT_TEXTURE(Source, pc              ).xyz;
          c11 = COMPAT_TEXTURE(Source, pc    +dx       ).xyz;
          c21 = COMPAT_TEXTURE(Source, pc    -dx       ).xyz;
          c12 = COMPAT_TEXTURE(Source, pc           +dy).xyz;
          c22 = COMPAT_TEXTURE(Source, pc           -dy).xyz;


          vec3 min_sample = min4(c11, c21, c12, c22);
          vec3 max_sample = max4(c11, c21, c12, c22);
        min_sample = min(min_sample, c00);
        max_sample = max(max_sample, c00);

          vec3 aux = color;

            color = clamp(color, min_sample, max_sample);
            color = mix(aux, color, JINC2_AR_STRENGTH);

       FragColor = vec4(color, 1.);
    } 
    #endif
