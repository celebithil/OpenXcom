#<!--
#   ScaleFX - Pass 0 (metrics)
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
    uniform vec2 rubyTextureSize;
    varying vec2 vTexCoord;

    // Reference: http://www.compuphase.com/cmetric.htm
    float dist(vec3 A, vec3 B)
    {
        float r = 0.5 * (A.r + B.r);
        vec3 d = A - B;
        vec3 c = vec3(2. + r, 4., 3. - r);
        return sqrt(dot(c*d, d)) / 3.;
    }

    void main()
    {
        /*  grid    metric

            A B C   x y z
              E F     o w
        */
        vec2 tx = floor(vTexCoord * rubyTextureSize);
        #define TEX(x, y) texture2D(rubyTexture, (tx + vec2(x, y) + 0.5) / rubyTextureSize)
        #define TEXrgb(x, y) texture2D(rubyTexture, (tx + vec2(x, y) + 0.5) / rubyTextureSize).rgb

        vec3 A = TEXrgb(-1,-1);
        vec3 B = TEXrgb( 0,-1);
        vec3 C = TEXrgb( 1,-1);
        vec3 E = TEXrgb( 0, 0);
        vec3 F = TEXrgb( 1, 0);

        // output
        gl_FragColor = vec4(dist(E,A), dist(E,B), dist(E,C), dist(E,F));
    }
