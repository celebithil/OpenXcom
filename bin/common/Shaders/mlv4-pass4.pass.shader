#<!--
#   xBR-MLV4 multipass - pass 4
#
#   MLV4 scaler (Hyllian's multi-level xBR v4).
#   Ported from libretro/glsl-shaders xbr/shaders/xbr-mlv4-multipass.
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
    COMPAT_VARYING float scale_factor;

    vec4 _oPosition1; 
    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;
    uniform COMPAT_PRECISION vec2 PassPrev4TextureSize;
    uniform COMPAT_PRECISION vec2 PassPrev4InputSize;
    uniform COMPAT_PRECISION vec2 OrigTextureSize;
    uniform COMPAT_PRECISION vec2 OrigInputSize;

    // compatibility #defines
    #define vTexCoord TEX0.xy
    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define OutSize vec4(OutputSize, 1.0 / OutputSize)

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        TEX0.xy = gl_MultiTexCoord0.xy * vec2(1.0004, 0.9995);
        float2 ps = float2(1.0/PassPrev4TextureSize.x, 1.0/PassPrev4TextureSize.y);
        float dx = ps.x;
        float dy = ps.y;

        //      A3 B3 C3
        //      A1 B1 C1
        //A2 A0  A  B  C C4 C6
        //D2 D0  D  E  F F4 F6
        //G2 G0  G  H  I I4 I6
        //      G5 H5 I5
        //      G7 H7 I7

        t1           = float4(dx, 0., 0., dy);  // F  H
        scale_factor = output_size.x/PassPrev4InputSize.x;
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
    uniform COMPAT_PRECISION vec2 PassPrev4TextureSize;
    uniform COMPAT_PRECISION vec2 PassPrev4InputSize;
    uniform COMPAT_PRECISION vec2 OrigTextureSize;
    uniform COMPAT_PRECISION vec2 OrigInputSize;
    uniform sampler2D Texture;
    uniform sampler2D PassPrev4Texture;
    COMPAT_VARYING vec4 TEX0;
    COMPAT_VARYING vec4 t1;
    COMPAT_VARYING float scale_factor;

    // compatibility #defines
    #define Source Texture
    #define vTexCoord TEX0.xy

    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define OutSize vec4(OutputSize, 1.0 / OutputSize)

    const float3 bin            = float3( 4.0,  2.0,  1.0);
    const float4 low            = float4(-64.0, -64.0, -64.0, -64.0);
    const float4 high           = float4( 64.0,  64.0,  64.0,  64.0);

    const float2x4 sym_vectors  = float2x4(1.,  1.,   -1., -1.,    1., -1.,   -1.,  1.);

    float4 remapFrom01(float4 v, float4 low, float4 high)
    {
        return round(lerp(low, high, v));
    }

    float c_df(float3 c1, float3 c2)
    {
        float3 df = abs(c1 - c2);
        return df.r + df.g + df.b;
    }


    float4 unpack_info(float i)
    {
        float4 info;
        info.x = round(modf(i/2.0, i));
        info.y = round(modf(i/2.0, i));
        info.z = round(modf(i/2.0, i));
        info.w = i;

        return info;
    }


    float df(float A, float B)
    {
        return abs(A-B);
    }

    #define GET_PIXEL(PARAM, PIXEL)     info = PARAM;     ay.z = round(  modf( info/1.9999, info )  );     ay.y = round(  modf( info/1.9999, info )  );     ay.x = round(  modf( info/1.9999, info )  );     ax.z = round(  modf( info/1.9999, info )  );     ax.y = round(  modf( info/1.9999, info )  );     ax.x = round(  info  );     iq.x = dot( ax, bin ) - 1.9999;     iq.y = dot( ay, bin ) - 1.9999;     PIXEL = COMPAT_TEXTURE( PassPrev4Texture, vTexCoord + iq.x*t1.xy + iq.y*t1.zw ).xyz; 
    void main()
    {
        float2 fp = frac( vTexCoord*PassPrev4TextureSize.xy ) - float2( 0.5, 0.5 ); // pos = pixel position

        float2 pxcoord = floor(vTexCoord*PassPrev4TextureSize.xy)/PassPrev4TextureSize.xy;

        float4 UL = COMPAT_TEXTURE(Source, pxcoord + 0.25*t1.xy + 0.25*t1.zw );
        float4 UR = COMPAT_TEXTURE(Source, pxcoord + 0.75*t1.xy + 0.25*t1.zw );
        float4 DL = COMPAT_TEXTURE(Source, pxcoord + 0.25*t1.xy + 0.75*t1.zw );
        float4 DR = COMPAT_TEXTURE(Source, pxcoord + 0.75*t1.xy + 0.75*t1.zw );

        float4 ulparam = remapFrom01( UL, low, high ); // retrieve 1st pass info
        float4 urparam = remapFrom01( UR, low, high ); // retrieve 1st pass info
        float4 dlparam = remapFrom01( DL, low, high ); // retrieve 1st pass info
        float4 drparam = remapFrom01( DR, low, high ); // retrieve 1st pass info

        float3 E = COMPAT_TEXTURE( PassPrev4Texture, vTexCoord ).xyz;

        float3 ax, ay, PX, PY, PZ, PW;
        float info;
        float2 iq;

    #ifdef DEBUG
        PX = unpack_info(ulparam.w).xyz;
        PY = unpack_info(urparam.w).xyz;
        PZ = unpack_info(dlparam.w).xyz;
        PW = unpack_info(drparam.w).xyz;
    #else    
        GET_PIXEL(ulparam.w, PX);
        GET_PIXEL(urparam.w, PY);
        GET_PIXEL(dlparam.w, PZ);
        GET_PIXEL(drparam.w, PW);
    #endif

        float3 fp1 = float3( fp, -1. );

        float3 color;
        float4 fx;

        float4 inc   = float4(abs(ulparam.x/ulparam.y), abs(urparam.x/urparam.y), abs(dlparam.x/dlparam.y), abs(drparam.x/drparam.y));
        float4 level = max(inc, 1.0/inc);

        fx.x    = saturate( dot( fp1, ulparam.xyz ) * scale_factor/( 8. * level.x ) + 0.5 );
        fx.y    = saturate( dot( fp1, urparam.xyz ) * scale_factor/( 8. * level.y ) + 0.5 );
        fx.z    = saturate( dot( fp1, dlparam.xyz ) * scale_factor/( 8. * level.z ) + 0.5 );
        fx.w    = saturate( dot( fp1, drparam.xyz ) * scale_factor/( 8. * level.w ) + 0.5 );

        float3 c1, c2, c3, c4;

        c1 = lerp( E, PX, fx.x );
        c2 = lerp( E, PY, fx.y );
        c3 = lerp( E, PZ, fx.z );
        c4 = lerp( E, PW, fx.w );

        color = c1;
        color = ( (c_df(c2, E) > c_df(color, E)) ) ? c2 : color;
        color = ( (c_df(c3, E) > c_df(color, E)) ) ? c3 : color;
        color = ( (c_df(c4, E) > c_df(color, E)) ) ? c4 : color;

        FragColor = float4( color, 1.0 );
    } 
    #endif
