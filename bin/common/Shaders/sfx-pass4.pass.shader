#<!--
#   ScaleFX - Pass 4 (render)
#
#   by Sp00kyFox (c) 2016-2017, MIT License.
#   Ported from libretro/glsl-shaders scalefx/shaders.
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
    uniform sampler2D rubyOriginal;   // original game frame (libretro PassPrev5Texture)
    uniform vec2 rubyTextureSize;
    varying vec2 vTexCoord;

    // extract corners
    vec4 loadCrn(vec4 x){
        return floor(mod(x*80. + 0.5, 9.));
    }

    // extract mids
    vec4 loadMid(vec4 x){
        return floor(mod(x*8.888888 + 0.055555, 9.));
    }

    void main()
    {
        vec2 tx = floor(vTexCoord * rubyTextureSize);
        vec2 fc = fract(vTexCoord * rubyTextureSize);

        // read data
        vec4 E = texture2D(rubyTexture, (tx + vec2(0.5)) / rubyTextureSize);

        // extract data
        vec4 crn = loadCrn(E);
        vec4 mid = loadMid(E);

        // determine subpixel
        vec2 fp = floor(3.0 * fc);
        float sp = fp.y == 0. ? (fp.x == 0. ? crn.x : fp.x == 1. ? mid.x : crn.y) : (fp.y == 1. ? (fp.x == 0. ? mid.w : fp.x == 1. ? 0. : mid.y) : (fp.x == 0. ? crn.w : fp.x == 1. ? mid.z : crn.z));

        // output coordinate - 0 = E, 1 = D, 2 = D0, 3 = F, 4 = F0, 5 = B, 6 = B0, 7 = H, 8 = H0
        vec2 res = sp == 0. ? vec2(0.,0.) : sp == 1. ? vec2(-1.,0.) : sp == 2. ? vec2(-2.,0.) : sp == 3. ? vec2(1.,0.) : sp == 4. ? vec2(2.,0.) : sp == 5. ? vec2(0,-1) : sp == 6. ? vec2(0.,-2.) : sp == 7. ? vec2(0.,1.) : vec2(0.,2.);

        // output - colour comes from the ORIGINAL frame, position from the pass-3 encoding
        gl_FragColor = vec4(texture2D(rubyOriginal, (tx + res + vec2(0.5)) / rubyTextureSize).rgb, 1.0);
    }
