#<!--
#   ScaleFX - Pass 4 hybrid (render + reverse-AA)
#
#   by Sp00kyFox (c) 2016-2017, MIT License.
#   Ported from libretro/glsl-shaders scalefx/shaders
#   (scalefx-pass4-hybrid.glsl).
#
#   Note: the full "scalefx+rAA" preset additionally chains reverse-aa-post3x
#   post-process passes, which requires a multipass renderer and is out of
#   scope for this port.
#-->

language: "GLSL"
vertex: |
    varying vec2 vTexCoord;
    
    void main() {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        vTexCoord = gl_MultiTexCoord0.xy;
    }

fragment: |
    uniform sampler2D rubyTexture;    // packed resolve data (pass 3)
    uniform sampler2D rubyOriginal;   // original game frame
    uniform vec2 rubyTextureSize;     // both inputs have identical size
    varying vec2 vTexCoord;

    #define SFX_RAA 2.0

    // extract corners
    vec4 loadCrn(vec4 x){
        return floor(mod(x*80. + 0.5, 9.));
    }

    // extract mids
    vec4 loadMid(vec4 x){
        return floor(mod(x*8.888888 + 0.055555, 9.));
    }

    // reverse-AA derivative filter (matrix-free rewrite of the original res2x)
    vec3 res2x(vec3 pre2, vec3 pre1, vec3 px, vec3 pos1, vec3 pos2)
    {
        vec3 df0 = pre1 - pre2;
        vec3 df1 = px   - pre1;
        vec3 df2 = pos1 - px;
        vec3 df3 = pos2 - pos1;

        vec3 m = mix(px, 1.-px, step(px, vec3(0.5)));
        m = SFX_RAA * min(m, min(abs(df1), abs(df2)));
        vec3 t = (7. * (df1 + df2) - 3. * (df0 + df3)) / 16.;
        t = clamp(t, -m, m);
        return t;
    }

    void main()
    {
        vec2 tx = floor(vTexCoord * rubyTextureSize);
        vec2 fc = fract(vTexCoord * rubyTextureSize);
        vec2 fp = floor(3.0 * fc);

        // read data
        vec4 E = texture2D(rubyTexture, (tx + vec2(0.5)) / rubyTextureSize);

        // check adjacent pixels to prevent artifacts
        vec4 hn = texture2D(rubyTexture, (tx + vec2(fp.x - 1., 0.) + vec2(0.5)) / rubyTextureSize);
        vec4 vn = texture2D(rubyTexture, (tx + vec2(0., fp.y - 1.) + vec2(0.5)) / rubyTextureSize);

        // extract data
        vec4 crn = loadCrn(E), hc = loadCrn(hn), vc = loadCrn(vn);
        vec4 mid = loadMid(E), hm = loadMid(hn), vm = loadMid(vn);

        vec3 res = fp.y == 0. ? (fp.x == 0. ? vec3(crn.x, hc.y, vc.w) : fp.x == 1. ? vec3(mid.x, 0., vm.z) : vec3(crn.y, hc.x, vc.z)) : (fp.y == 1. ? (fp.x == 0. ? vec3(mid.w, hm.y, 0.) : fp.x == 1. ? vec3(0.) : vec3(mid.y, hm.w, 0.)) : (fp.x == 0. ? vec3(crn.w, hc.z, vc.x) : fp.x == 1. ? vec3(mid.z, 0., vm.x) : vec3(crn.z, hc.w, vc.y)));

        #define OTEX(x, y) texture2D(rubyOriginal, (tx + vec2(x, y) + 0.5) / rubyTextureSize).rgb

        // reverseAA
        vec3 E0 = OTEX( 0, 0);
        vec3 B0 = OTEX( 0,-1), B1 = OTEX( 0,-2), H0 = OTEX( 0, 1), H1 = OTEX( 0, 2);
        vec3 D0 = OTEX(-1, 0), D1 = OTEX(-2, 0), F0 = OTEX( 1, 0), F1 = OTEX( 2, 0);

        // output coordinate - 0 = E0, 1 = D0, 2 = D1, 3 = F0, 4 = F1, 5 = B0, 6 = B1, 7 = H0, 8 = H1
        vec3 sfx = res.x == 1. ? D0 : res.x == 2. ? D1 : res.x == 3. ? F0 : res.x == 4. ? F1 : res.x == 5. ? B0 : res.x == 6. ? B1 : res.x == 7. ? H0 : H1;

        // rAA weight
        vec2 w = 2. * fc - 1.;
        w.x = res.y == 0. ? w.x : 0.;
        w.y = res.z == 0. ? w.y : 0.;

        // rAA filter
        vec3 t1 = res2x(D1, D0, E0, F0, F1);
        vec3 t2 = res2x(B1, B0, E0, H0, H1);

        vec3 a = min(min(min(min(B0,D0),E0),F0),H0);
        vec3 b = max(max(max(max(B0,D0),E0),F0),H0);
        vec3 raa = clamp(E0 + w.x*t1 + w.y*t2, a, b);

        // hybrid output
        gl_FragColor = vec4((res.x != 0.) ? sfx : raa, 1.);
    }
