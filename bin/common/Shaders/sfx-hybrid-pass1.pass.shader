#<!--
#   ScaleFX - Pass 1 (corner strength)
#
#   by Sp00kyFox (c) 2016-2017, MIT License.
#   Ported from libretro/glsl-shaders scalefx/shaders.
#
#   Parameter values are libretro's "#pragma parameter" defaults (SFX_CLR 0.50,
#   SFX_SAA 1.00) - the same thing scalefx-hybrid.slangp resolves to, since it
#   ships no parameter overrides of its own. An earlier revision carried
#   SFX_CLR 0.60 / SFX_SAA 0.00, taken from the xsoft+scalefx-hybrid+level2aa
#   preset; aligned back to the defaults on 2026-10-06, and the resulting diff
#   against the mis-defaulted revision was measured.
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

    #define SFX_CLR 0.5   // ScaleFX Threshold
    #define SFX_SAA 1.0   // ScaleFX Filter AA

    // corner strength
    float str(float d, vec2 a, vec2 b){
        float diff = a.x - a.y;
        float wght1 = max(SFX_CLR - d, 0.) / SFX_CLR;
        float wght2 = clamp((1.-d) + (min(a.x, b.x) + a.x > min(a.y, b.y) + a.y ? diff : -diff), 0., 1.);
        return (SFX_SAA == 1. || 2.*d < a.x + a.y) ? (wght1 * wght2) * (a.x * a.y) : 0.;
    }

    void main()
    {
        /*  grid    metric      pattern

            A B     x y z       x y
            D E F     o w       w z
            G H I
        */
        vec2 tx = floor(vTexCoord * rubyTextureSize);
        #define TEX(x, y) texture2D(rubyTexture, (tx + vec2(x, y) + 0.5) / rubyTextureSize)
        #define TEXrgb(x, y) texture2D(rubyTexture, (tx + vec2(x, y) + 0.5) / rubyTextureSize).rgb

        // metric data
        vec4 A = TEX(-1,-1), B = TEX( 0,-1);
        vec4 D = TEX(-1, 0), E = TEX( 0, 0), F = TEX( 1, 0);
        vec4 G = TEX(-1, 1), H = TEX( 0, 1), I = TEX( 1, 1);

        // corner strength
        vec4 res;
        res.x = str(D.z, vec2(D.w, E.y), vec2(A.w, D.y));
        res.y = str(F.x, vec2(E.w, E.y), vec2(B.w, F.y));
        res.z = str(H.z, vec2(E.w, H.y), vec2(H.w, I.y));
        res.w = str(H.x, vec2(D.w, H.y), vec2(G.w, G.y));

        gl_FragColor = res;
    }
