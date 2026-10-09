#<!--
#   hqx - pass 2 (hq3x interpolation, SCALE=3)
#
#   Ported from libretro/glsl-shaders (hqx/shader-files/hqx-pass2.glsl).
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

    uniform mat4 MVPMatrix;
    uniform COMPAT_PRECISION int FrameDirection;
    uniform COMPAT_PRECISION int FrameCount;
    uniform COMPAT_PRECISION vec2 OutputSize;
    uniform COMPAT_PRECISION vec2 TextureSize;
    uniform COMPAT_PRECISION vec2 InputSize;

    // vertex compatibility #defines
    #define vTexCoord TEX0.xy
    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define outsize vec4(OutputSize, 1.0 / OutputSize)

    void main()
    {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        TEX0.xy = gl_MultiTexCoord0.xy;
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
    uniform sampler2D LUT;
    uniform sampler2D OrigTexture;
    COMPAT_VARYING vec4 TEX0;

    // fragment compatibility #defines
    #define Source Texture
    #define vTexCoord TEX0.xy

    #define SourceSize vec4(TextureSize, 1.0 / TextureSize) //either TextureSize or InputSize
    #define outsize vec4(OutputSize, 1.0 / OutputSize)

    #ifdef PARAMETER_UNIFORM
    uniform COMPAT_PRECISION float SCALE;
    #else
    #define SCALE 3.
    #endif

    #define Original OrigTexture

    void main()
    {
    	vec2 fp = fract(vTexCoord * SourceSize.xy);
    	vec2 quad = sign(-0.5 + fp);

    	float dx = SourceSize.z;
    	float dy = SourceSize.w;

    	vec3 p1 = COMPAT_TEXTURE(Original, vTexCoord).rgb;
    	vec3 p2 = COMPAT_TEXTURE(Original, vTexCoord + vec2(dx, dy) * quad).rgb;
    	vec3 p3 = COMPAT_TEXTURE(Original, vTexCoord + vec2(dx, 0.0) * quad).rgb;
    	vec3 p4 = COMPAT_TEXTURE(Original, vTexCoord + vec2(0.0, dy) * quad).rgb;

    	vec2 index = COMPAT_TEXTURE(Source, vTexCoord).xy * vec2(255.0, 15.0 * (SCALE * SCALE));
    	index.y += dot(floor(fp * SCALE), vec2(1.0, SCALE));

    	vec2 step = 1.0 / vec2(256.0, 16.0 * (SCALE * SCALE));
    	vec2 offset = step / 2.0;
    	vec4 weights = COMPAT_TEXTURE(LUT, index * step + offset);
    	float sum = dot(weights, vec4(1.0));
    	vec4 tmp = vec4(float((weights/sum).x), float((weights/sum).y), float((weights/sum).z), float((weights/sum).w));
    	vec3 res = tmp.x * p1.xyz;
    	res = res + tmp.y * p2.xyz;
    	res = res + tmp.z * p3.xyz;
    	res = res + tmp.w * p4.xyz;

    	FragColor = vec4(res.xyz, 1.0);
    } 
    #endif
