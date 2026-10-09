#<!--
#   Jinc2 sharper (final smoothing)
#
#   by Hyllian (c), GNU GPL v2.
#   Ported from libretro/glsl-shaders xbr/shaders/super-xbr/custom-jinc2-sharper.glsl.
#-->

language: "GLSL"
vertex: |
    varying vec2 vTexCoord;
    
    void main() {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        vTexCoord = gl_MultiTexCoord0.xy;
    }

fragment: |
    uniform sampler2D rubyTexture;
    uniform vec2 rubyTextureSize;
    varying vec2 vTexCoord;

    #define JINC2_WINDOW_SINC 0.42
    #define JINC2_SINC 0.92
    #define JINC2_AR_STRENGTH 1.0

    #define halfpi  1.5707963267948966192313216916398
    #define pi      3.1415926535897932384626433832795
    #define wa      (JINC2_WINDOW_SINC*pi)
    #define wb      (JINC2_SINC*pi)

    const vec3 Y = vec3(0.299, 0.587, 0.114);

    float df(float A, float B)
    {
        return abs(A-B);
    }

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
        vec4 resn;
        resn.x = (x.x==0.0) ?  wa*wb  :  sin(x.x*wa)*sin(x.x*wb)/(x.x*x.x);
        resn.y = (x.y==0.0) ?  wa*wb  :  sin(x.y*wa)*sin(x.y*wb)/(x.y*x.y);
        resn.z = (x.z==0.0) ?  wa*wb  :  sin(x.z*wa)*sin(x.z*wb)/(x.z*x.z);
        resn.w = (x.w==0.0) ?  wa*wb  :  sin(x.w*wa)*sin(x.w*wb)/(x.w*x.w);
        return resn;
    }

    void main()
    {
        vec3 color;
        mat4 kweights;

        vec2 dxyl = vec2(1.0, 0.0);
        vec2 dyln = vec2(0.0, 1.0);

        vec2 pc = vTexCoord * rubyTextureSize;

        vec2 tc = (floor(pc-vec2(0.5,0.5))+vec2(0.5,0.5));

        kweights[0] = resampler(vec4(d(pc, tc      -dxyl     -dyln), d(pc, tc             -dyln), d(pc, tc    +dxyl     -dyln), d(pc, tc+2.0*dxyl   -dyln)));
        kweights[1] = resampler(vec4(d(pc, tc      -dxyl         ), d(pc, tc                 ), d(pc, tc    +dxyl         ), d(pc, tc+2.0*dxyl       )));
        kweights[2] = resampler(vec4(d(pc, tc      -dxyl     +dyln), d(pc, tc             +dyln), d(pc, tc    +dxyl     +dyln), d(pc, tc+2.0*dxyl   +dyln)));
        kweights[3] = resampler(vec4(d(pc, tc      -dxyl+2.0*dyln), d(pc, tc       +2.0*dyln), d(pc, tc    +dxyl+2.0*dyln), d(pc, tc+2.0*dxyl+2.0*dyln)));

        vec2 dxv = dxyl / rubyTextureSize;
        vec2 dyv = dyln / rubyTextureSize;
        vec2 tcv = tc / rubyTextureSize;

        // reading the texels
        vec3 c00 = texture2D(rubyTexture, tcv      -dxv      -dyv).xyz;
        vec3 c10 = texture2D(rubyTexture, tcv                -dyv).xyz;
        vec3 c20 = texture2D(rubyTexture, tcv    +dxv        -dyv).xyz;
        vec3 c30 = texture2D(rubyTexture, tcv+2.0*dxv        -dyv).xyz;
        vec3 c01 = texture2D(rubyTexture, tcv      -dxv          ).xyz;
        vec3 c11 = texture2D(rubyTexture, tcv                  ).xyz;
        vec3 c21 = texture2D(rubyTexture, tcv    +dxv          ).xyz;
        vec3 c31 = texture2D(rubyTexture, tcv+2.0*dxv          ).xyz;
        vec3 c02 = texture2D(rubyTexture, tcv      -dxv    +dyv).xyz;
        vec3 c12 = texture2D(rubyTexture, tcv            +dyv).xyz;
        vec3 c22 = texture2D(rubyTexture, tcv    +dxv    +dyv).xyz;
        vec3 c32 = texture2D(rubyTexture, tcv+2.0*dxv    +dyv).xyz;
        vec3 c03 = texture2D(rubyTexture, tcv      -dxv+2.0*dyv).xyz;
        vec3 c13 = texture2D(rubyTexture, tcv          +2.0*dyv).xyz;
        vec3 c23 = texture2D(rubyTexture, tcv    +dxv+2.0*dyv).xyz;
        vec3 c33 = texture2D(rubyTexture, tcv+2.0*dxv+2.0*dyv).xyz;

        // equivalent of the original mul(weights[k], mat4x3(...)) forms
        color  = c00*kweights[0].x + c10*kweights[0].y + c20*kweights[0].z + c30*kweights[0].w;
        color += c01*kweights[1].x + c11*kweights[1].y + c21*kweights[1].z + c31*kweights[1].w;
        color += c02*kweights[2].x + c12*kweights[2].y + c22*kweights[2].z + c32*kweights[2].w;
        color += c03*kweights[3].x + c13*kweights[3].y + c23*kweights[3].z + c33*kweights[3].w;
        color /= dot(kweights * vec4(1.), vec4(1.));

        // Anti-ringing
        pc = vTexCoord;
        c00 = texture2D(rubyTexture, pc           ).xyz;
        c11 = texture2D(rubyTexture, pc + dxv     ).xyz;
        c21 = texture2D(rubyTexture, pc - dxv     ).xyz;
        c12 = texture2D(rubyTexture, pc + dyv     ).xyz;
        c22 = texture2D(rubyTexture, pc - dyv     ).xyz;

        vec3 min_sample = min4(c11, c21, c12, c22);
        vec3 max_sample = max4(c11, c21, c12, c22);
        min_sample = min(min_sample, c00);
        max_sample = max(max_sample, c00);

        vec3 aux = color;

        color = clamp(color, min_sample, max_sample);
        color = mix(aux, color, JINC2_AR_STRENGTH);

        gl_FragColor = vec4(color, 1.);
    }
