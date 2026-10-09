#<!--
#   xBR freescale, pass 1 - continuous line blending
#
#   NOT xBRZ 1.9. The analysis in xbrz-pass0 is the reference's and matches it
#   bit for bit, but the blending here is Hyllian's continuous one: a smoothstep
#   weight from get_left_ratio, with all four corners mixing the same output
#   pixel one after another. xBRZ 1.9 writes integer kernels into fixed subpixels
#   of the scale x scale block, the four corners into disjoint pixels, with
#   rational weights (1/4, 3/4, 1/2, 1/3, 5/6, 68/100, ...). At 4x the two
#   differ on 1.63 % of pixels; for the reference behaviour see
#   xbrz-kernels.pass.shader.
#
#
#   Copyright (C) 2011/2016 Hyllian - sergiogdb@gmail.com, MIT License.
#   Ported from libretro/glsl-shaders xbrz/shaders.
#
#   The fragment stage is verbatim. The algorithm is Hyllian's xBR-vertex code
#   plus the xBRZ line-blending from the DeSmuME source (HqMAME project, Zenju,
#   GPL-3.0 with the MAME linking exception, as quoted in the upstream file).
#   The vertex stage is rewritten for this engine's quad.
#
#   Runs at the game area's resolution. The analysis comes from pass0 through
#   Texture (sampled at the source texel centre, so both passes agree on which
#   texel a pixel belongs to), the colours come from PassPrev2Texture, which the
#   chain binds to the game frame. The per-axis scale that weights the blend is
#   OutputSize.xy * OriginalSize.zw = game area / frame.
#-->

language: "GLSL"
vertex: |
    #version 130
    #if defined(VERTEX)

    varying vec4 TEX0;

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        TEX0.xy = gl_MultiTexCoord0.xy * 1.0001;
    }

    #endif

fragment: |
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
    uniform sampler2D PassPrev2Texture;
    uniform COMPAT_PRECISION vec2 PassPrev2TextureSize;
    COMPAT_VARYING vec4 TEX0;

    // compatibility #defines
    #define Source Texture
    #define vTexCoord TEX0.xy

    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define OutSize vec4(OutputSize, 1.0 / OutputSize)
    #define OriginalSize vec4(PassPrev2TextureSize, 1.0 / PassPrev2TextureSize)

    #define BLEND_NONE 0.
    #define BLEND_NORMAL 1.
    #define BLEND_DOMINANT 2.
    #define LUMINANCE_WEIGHT 1.0
    #define EQUAL_COLOR_TOLERANCE 30.0/255.0
    #define STEEP_DIRECTION_THRESHOLD 2.4  // xBRZ 1.9 value; the libretro copy has 2.2
    #define DOMINANT_DIRECTION_THRESHOLD 3.6

    float DistYCbCr(vec3 pixA, vec3 pixB)
    {
      const vec3 w = vec3(0.2627, 0.6780, 0.0593);
      const float scaleB = 0.5 / (1.0 - w.b);
      const float scaleR = 0.5 / (1.0 - w.r);
      vec3 diff = pixA - pixB;
      float Y = dot(diff.rgb, w);
      float Cb = scaleB * (diff.b - Y);
      float Cr = scaleR * (diff.r - Y);

      return sqrt(((LUMINANCE_WEIGHT * Y) * (LUMINANCE_WEIGHT * Y)) + (Cb * Cb) + (Cr * Cr));
    }

    bool IsPixEqual(const vec3 pixA, const vec3 pixB)
    {
      return (DistYCbCr(pixA, pixB) < EQUAL_COLOR_TOLERANCE);
    }

    float get_left_ratio(vec2 center, vec2 origin, vec2 direction, vec2 scale)
    {
      vec2 P0 = center - origin;
      vec2 proj = direction * (dot(P0, direction) / dot(direction, direction));
      vec2 distv = P0 - proj;
      vec2 orth = vec2(-direction.y, direction.x);
      float side = sign(dot(P0, orth));
      float v = side * length(distv * scale);

    //  return step(0, v);
      return smoothstep(-sqrt(2.0)/2.0, sqrt(2.0)/2.0, v);
    }

    #define eq(a,b)  (a == b)
    #define neq(a,b) (a != b)

    #define P(x,y) COMPAT_TEXTURE(PassPrev2Texture, coord + OriginalSize.zw * vec2(x, y)).rgb

    void main()
    {
      //---------------------------------------
      // Input Pixel Mapping: -|B|-
      //                      D|E|F
      //                      -|H|-

      vec2 scale = OutputSize.xy * OriginalSize.zw;
      vec2 pos = fract(vTexCoord * OriginalSize.xy) - vec2(0.5, 0.5);
      vec2 coord = vTexCoord - pos * OriginalSize.zw;

      vec3 B = P( 0.,-1.);
      vec3 D = P(-1., 0.);
      vec3 E = P( 0., 0.);
      vec3 F = P( 1., 0.);
      vec3 H = P( 0., 1.);

      vec4 info = floor(COMPAT_TEXTURE(Source, coord) * 255.0 + 0.5);

      // info Mapping: x|y|
      //               w|z|

      vec4 blendResult = floor(mod(info, 4.0));
      vec4 doLineBlend = floor(mod(info / 4.0, 4.0));
      vec4 haveShallowLine = floor(mod(info / 16.0, 4.0));
      vec4 haveSteepLine = floor(mod(info / 64.0, 4.0));

      vec3 res = E;

      // Pixel Tap Mapping: -|-|-
      //                    -|E|F
      //                    -|H|-

      if(blendResult.z > BLEND_NONE)
      {
        vec2 origin = vec2(0.0, 1.0 / sqrt(2.0));
        vec2 direction = vec2(1.0, -1.0);
        if(doLineBlend.z > 0.0)
        {
          origin = haveShallowLine.z > 0.0? vec2(0.0, 0.25) : vec2(0.0, 0.5);
          direction.x += haveShallowLine.z;
          direction.y -= haveSteepLine.z;
        }

        vec3 blendPix = mix(H,F, step(DistYCbCr(E, F), DistYCbCr(E, H)));
        res = mix(res, blendPix, get_left_ratio(pos, origin, direction, scale));
      }

      // Pixel Tap Mapping: -|-|-
      //                    D|E|-
      //                    -|H|-
      if(blendResult.w > BLEND_NONE)
      {
        vec2 origin = vec2(-1.0 / sqrt(2.0), 0.0);
        vec2 direction = vec2(1.0, 1.0);
        if(doLineBlend.w > 0.0)
        {
          origin = haveShallowLine.w > 0.0? vec2(-0.25, 0.0) : vec2(-0.5, 0.0);
          direction.y += haveShallowLine.w;
          direction.x += haveSteepLine.w;
        }

        vec3 blendPix = mix(H,D, step(DistYCbCr(E, D), DistYCbCr(E, H)));
        res = mix(res, blendPix, get_left_ratio(pos, origin, direction, scale));
      }

      // Pixel Tap Mapping: -|B|-
      //                    -|E|F
      //                    -|-|-
       if(blendResult.y > BLEND_NONE)
      {
        vec2 origin = vec2(1.0 / sqrt(2.0), 0.0);
        vec2 direction = vec2(-1.0, -1.0);

        if(doLineBlend.y > 0.0)
        {
          origin = haveShallowLine.y > 0.0? vec2(0.25, 0.0) : vec2(0.5, 0.0);
          direction.y -= haveShallowLine.y;
          direction.x -= haveSteepLine.y;
        }

        vec3 blendPix = mix(F,B, step(DistYCbCr(E, B), DistYCbCr(E, F)));
        res = mix(res, blendPix, get_left_ratio(pos, origin, direction, scale));
      }

      // Pixel Tap Mapping: -|B|-
      //                    D|E|-
      //                    -|-|-
      if(blendResult.x > BLEND_NONE)
      {
        vec2 origin = vec2(0.0, -1.0 / sqrt(2.0));
        vec2 direction = vec2(-1.0, 1.0);
        if(doLineBlend.x > 0.0)
        {
          origin = haveShallowLine.x > 0.0? vec2(0.0, -0.25) : vec2(0.0, -0.5);
          direction.x -= haveShallowLine.x;
          direction.y += haveSteepLine.x;
        }

        vec3 blendPix = mix(D,B, step(DistYCbCr(E, B), DistYCbCr(E, D)));
        res = mix(res, blendPix, get_left_ratio(pos, origin, direction, scale));
      }

      FragColor = vec4(res, 1.0);
    } 
