#<!--
#    Pixellate Shader
#
#    Copyright (c) 2011, 2012 Fes
#    Permission to use, copy, modify, and/or distribute this software for any
#    purpose with or without fee is hereby granted, provided that the above
#    copyright notice and this permission notice appear in all copies.
#    THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
#    WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
#    MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
#    SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
#    WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
#    ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR
#    IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
#    (Fes gave their permission to have this shader distributed under this
#    licence in this forum post:
#        http://board.byuu.org/viewtopic.php?p=57295#p57295
#
#    Updated 2026-10-04 to the current libretro/glsl-shaders
#    interpolation/shaders/pixellate.glsl (HEAD f8e23ff). Changes:
#      * the pixel footprint is computed from the input/output sizes instead of
#        the screen-space derivatives dFdx/dFdy (upstream moved off them), and
#        the coverage factor is now 0.999 instead of 0.99;
#      * upstream's INTERPOLATE_IN_LINEAR_GAMMA option is on by default there, so
#        the four corner samples are taken in linear gamma and the average is
#        encoded back - define it as 0.0 to average in gamma space instead.
#
#    Verified: the shader's own formula was re-implemented in Python and
#    evaluated against screenshots. At
#    1920x1080 the port reproduces it bit for bit (max |delta| = 0). At
#    1366x768 (3.839x, non-integer) it matches to max |delta| = 6/255 with
#    0.0510 % of pixels above 2/255. The previous port was off by up to 213/255
#    from its own formula at that geometry.
#
#    What the preset is, measured rather than inferred. The footprint is
#    |in/(out*tex)|/2*0.999, and on this path in == tex, so it collapses to half
#    an OUTPUT pixel: the block is 0.999/scale texels wide - 0.2497 of a texel at
#    4x, 0.2602 at 3.839x. A pixelate whose kernel is narrower than one texel
#    cannot merge texels, so:
#      * at an integer scale the output IS the identity image, exactly - measured
#        0 of 2 073 600 differing pixels at 1920x1080, against the formula and
#        against Raw alike;
#      * at a fractional scale it blends only where an output pixel straddles a
#        texel boundary - 10.23 % of pixels differ from the identity at 3.839x,
#        8.27 % of them by more than 2/255.
#    So "Pixellate does nothing" is the algorithm, not a broken binding - and that
#    is what makes the integer geometry useless as a test: a shader that never ran
#    and one that works perfectly both return the identity there. Only a fractional
#    window separates them, which is why the check is run at both.
#
#    When measuring: dump the viewport, not the window. These are legacy
#    single-shader presets, so they end in present() and a screenshot-dump check
#    never sees their bands - at 1366x768 the bands are l28 r29, and using x=0
#    instead of x=28 turns max |delta| = 6 into 252. The check now refuses such
#    an area.
#-->
language: "GLSL"
vertex: |
  void main() {
    gl_Position    = ftransform();
    gl_TexCoord[0] = gl_MultiTexCoord0;
  }
linear: false
fragment: |
  uniform sampler2D rubyTexture;
  uniform vec2      rubyInputSize;
  uniform vec2      rubyOutputSize;
  uniform vec2      rubyTextureSize;

  #define INTERPOLATE_IN_LINEAR_GAMMA 1.0

  void main() {
    vec2 texelSize = 1.0 / rubyTextureSize;

    vec2 range = vec2(abs(rubyInputSize.x / (rubyOutputSize.x * rubyTextureSize.x)),
                      abs(rubyInputSize.y / (rubyOutputSize.y * rubyTextureSize.y)));
    range = range / 2.0 * 0.999;

    float left   = gl_TexCoord[0].x - range.x;
    float top    = gl_TexCoord[0].y + range.y;
    float right  = gl_TexCoord[0].x + range.x;
    float bottom = gl_TexCoord[0].y - range.y;

    vec3 topLeftColor     = texture2D(rubyTexture, (floor(vec2(left, top)     / texelSize) + 0.5) * texelSize).rgb;
    vec3 bottomRightColor = texture2D(rubyTexture, (floor(vec2(right, bottom) / texelSize) + 0.5) * texelSize).rgb;
    vec3 bottomLeftColor  = texture2D(rubyTexture, (floor(vec2(left, bottom)  / texelSize) + 0.5) * texelSize).rgb;
    vec3 topRightColor    = texture2D(rubyTexture, (floor(vec2(right, top)    / texelSize) + 0.5) * texelSize).rgb;

    if (INTERPOLATE_IN_LINEAR_GAMMA > 0.5) {
      topLeftColor     = pow(topLeftColor, vec3(2.2));
      bottomRightColor = pow(bottomRightColor, vec3(2.2));
      bottomLeftColor  = pow(bottomLeftColor, vec3(2.2));
      topRightColor    = pow(topRightColor, vec3(2.2));
    }

    vec2 border = clamp(floor(gl_TexCoord[0].xy / texelSize + 0.5) * texelSize, vec2(left, bottom), vec2(right, top));

    float totalArea = 4.0 * range.x * range.y;

    vec3 averageColor;
    averageColor  = ((border.x - left)  * (top - border.y)    / totalArea) * topLeftColor;
    averageColor += ((right - border.x) * (border.y - bottom) / totalArea) * bottomRightColor;
    averageColor += ((border.x - left)  * (border.y - bottom) / totalArea) * bottomLeftColor;
    averageColor += ((right - border.x) * (top - border.y)    / totalArea) * topRightColor;

    gl_FragColor = (INTERPOLATE_IN_LINEAR_GAMMA > 0.5) ? vec4(pow(averageColor, vec3(1.0 / 2.2)), 1.0) : vec4(averageColor, 1.0);
  }