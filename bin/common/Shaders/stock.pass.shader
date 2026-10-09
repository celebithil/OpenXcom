#<!--
#   Stock passthrough (final stage of chains that rely on filtered sampling)
#
#   Ported from libretro/glsl-shaders stock.glsl.
#-->

language: "GLSL"
vertex: |
    #version 130
    varying vec2 vTexCoord;

    void main() {
        gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
        vTexCoord = gl_MultiTexCoord0.xy;
    }

fragment: |
    #version 130
    uniform sampler2D rubyTexture;
    varying vec2 vTexCoord;

    void main()
    {
        gl_FragColor = texture2D(rubyTexture, vTexCoord);
    }
