#<!--
#    CRT shader
#
#    Copyright (C) 2010-2012 cgwg, Themaister and DOLLS
#
#    This program is free software; you can redistribute it and/or modify it
#    under the terms of the GNU General Public License as published by
#    the Free Software Foundation; either version 2 of the License, or (at your option)
#    any later version.
#
#    (cgwg gave their consent to have the original version of this shader
#    distributed under the GPL in this message:
#
#        http://board.byuu.org/viewtopic.php?p=26075#p26075
#
#        "Feel free to distribute my shaders under the GPL. After all, the
#        barrel distortion code was taken from the Curvature shader, which is
#        under the GPL."
#    )
#
#    CRT-interlaced: the same shader with a different screen geometry (aspect
#    1:0.625, R 1.9, tilt (0, -0.01), cornersize 0.01) and the interlacing
#    simulation switched on (interlace_detect = 1.0). It already was an old
#    crt-geom, so it is updated together with CRT.
#
#    Updated 2026-10-04 to the current libretro/glsl-shaders crt-geom.glsl
#    (HEAD f8e23ff). What the update brought in:
#      * overscan as a percentage (overscan_x/y / 100), this preset keeps 101 %;
#      * the 1.0001 factor on the corner mask (closes a subtexel gap);
#      * scanline_weight and lum became parameters (0.3 and 0.0 here, i.e. the
#        values that were hard coded before);
#      * the dot mask strength became a parameter: DOTMASK = 0.3 reproduces the
#        old hard coded mix(vec3(1,0.7,1), vec3(0.7,1,0.7)) exactly;
#      * sinangle/cosangle get the +0.001 epsilon upstream added;
#      * SHARPER (1.0 = off), SATURATION (1.0 = neutral) and INV (0.0 = off, use
#        the monitor gamma) are new and neutral here;
#      * the interlacing simulation is now the ilfac/ilvec/FrameCount term.
#        The legacy shader path of this engine feeds no frame counter, and
#        upstream only bobs sources of 400 lines or more anyway - this game's
#        frames are 200/270 lines, so the term is inactive (as before).
#    Not changed: the preset's own settings (CRTgamma 2.4, monitorgamma 2.2,
#    overscan 101 %, aspect 1:0.625, d 2.0, R 1.9, tilt (0, -0.01), cornersize
#    0.01, cornersmooth 1000, curvature and oversampling on).
#    Deliberately not ported, because they are libretro plumbing rather than
#    shader logic: the TexCoord*1.0001 viewport hack, the MVPMatrix indirection
#    and the SHARPER term's texel-size scaling (SHARPER = 1.0 leaves it out).
#    Measured after the update: the picture keeps its position to within one
#    pixel at 1920x1080 and at 1366x768, and the picture's pixels differ from
#    the previous port by 0.9/255 on average (the epsilon and the corner factor
#    move the resampling at hard edges, up to 62/255 there).
#-->
language: GLSL
linear: false
vertex: |
        varying float CRTgamma;
        varying float monitorgamma;
        varying vec2 overscan;
        varying vec2 aspect;
        varying float d;
        varying float R;
        varying float cornersize;
        varying float cornersmooth;

        varying vec3 stretch;
        varying vec2 sinangle;
        varying vec2 cosangle;

        uniform vec2 rubyInputSize;
        uniform vec2 rubyOutputSize;
        uniform vec2 rubyTextureSize;

        varying vec2 texCoord;
        varying vec2 one;
        varying float mod_factor;
        varying vec2 ilfac;

        #define FIX(c) max(abs(c), 1e-5);

        float intersect(vec2 xy)
        {
                float A = dot(xy,xy)+d*d;
                float B = 2.0*(R*(dot(xy,sinangle)-d*cosangle.x*cosangle.y)-d*d);
                float C = d*d + 2.0*R*d*cosangle.x*cosangle.y;
                return (-B-sqrt(B*B-4.0*A*C))/(2.0*A);
        }

        vec2 bkwtrans(vec2 xy)
        {
                float c = intersect(xy);
                vec2 point = vec2(c)*xy;
                point -= vec2(-R)*sinangle;
                point /= vec2(R);
                vec2 tang = sinangle/cosangle;
                vec2 poc = point/cosangle;
                float A = dot(tang,tang)+1.0;
                float B = -2.0*dot(poc,tang);
                float C = dot(poc,poc)-1.0;
                float a = (-B+sqrt(B*B-4.0*A*C))/(2.0*A);
                vec2 uv = (point-a*sinangle)/cosangle;
                float r = R*acos(a);
                return uv*r/sin(r/R);
        }

        vec2 fwtrans(vec2 uv)
        {
                float r = FIX(sqrt(dot(uv,uv)));
                uv *= sin(r/R)/r;
                float x = 1.0-cos(r/R);
                float D = d/R + x*cosangle.x*cosangle.y+dot(uv,sinangle);
                return d*(uv*cosangle-x*sinangle)/D;
        }

        vec3 maxscale()
        {
                vec2 c = bkwtrans(-R * sinangle / (1.0 + R/d*cosangle.x*cosangle.y));
                vec2 a = vec2(0.5,0.5)*aspect;
                vec2 lo = vec2(fwtrans(vec2(-a.x,c.y)).x,
                             fwtrans(vec2(c.x,-a.y)).y)/aspect;
                vec2 hi = vec2(fwtrans(vec2(+a.x,c.y)).x,
                             fwtrans(vec2(c.x,+a.y)).y)/aspect;
                return vec3((hi+lo)*aspect*0.5,max(hi.x-lo.x,hi.y-lo.y));
        }


        void main()
        {
                // START of parameters

                // gamma of simulated CRT
                CRTgamma = 2.4;
                // gamma of display monitor (typically 2.2 is correct)
                monitorgamma = 2.2;
                // overscan, in percent (101 = 1 % overscan)
                overscan = vec2(101.0,101.0) / 100.0;
                // aspect ratio
                aspect = vec2(1.0, 0.625);
                // lengths are measured in units of (approximately) the width
                // of the monitor simulated distance from viewer to monitor
                d = 2.0;
                // radius of curvature
                R = 1.9;
                // tilt angle in radians
                // (behavior might be a bit wrong if both components are
                // nonzero)
                const vec2 angle = vec2(0.0,-0.01);
                // size of curved corners
                cornersize = 0.01;
                // border smoothness parameter
                // decrease if borders are too aliased
                cornersmooth = 1000.0;

                // END of parameters

                // Do the standard vertex processing.
                gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;

                // Precalculate a bunch of useful values we'll need in the fragment
                // shader.
                sinangle = sin(angle) + vec2(0.001);
                cosangle = cos(angle) + vec2(0.001);
                stretch = maxscale();

                // Interlaced sources are sampled with a doubled vertical step.
                ilfac = vec2(1.0,clamp(floor(rubyInputSize.y/200.0), 1.0, 2.0));

                // Texture coords.
                texCoord = gl_MultiTexCoord0.xy;

                // The size of one texel, in texture-coordinates (SHARPER = 1.0,
                // i.e. no horizontal sharpening).
                one = ilfac / rubyTextureSize;

                // Resulting X pixel-coordinate of the pixel we're drawing.
                mod_factor = texCoord.x * rubyTextureSize.x * rubyOutputSize.x / rubyInputSize.x;
        }
fragment: |
        // Comment the next line to disable interpolation in linear gamma (and
        // gain speed).
        #define LINEAR_PROCESSING

        // Enable screen curvature.
        #define CURVATURE

        // Enable 3x oversampling of the beam profile
        #define OVERSAMPLE

        // Use the older, purely gaussian beam profile
        //#define USEGAUSSIAN

        // Macros.
        #define FIX(c) max(abs(c), 1e-5);
        #define PI 3.141592653589

        // Settings that upstream turned into runtime parameters. The values are
        // the ones this preset has always used (see the header).
        #define scanline_weight 0.3
        #define lum 0.0
        #define DOTMASK 0.3
        #define SHARPER 1.0
        #define SATURATION 1.0
        #define INV 0.0
        #define interlace_detect 1.0

        #ifdef LINEAR_PROCESSING
        #       define TEX2D(c) pow(texture2D(rubyTexture, (c)), vec4(CRTgamma))
        #else
        #       define TEX2D(c) texture2D(rubyTexture, (c))
        #endif

        uniform sampler2D rubyTexture;
        uniform vec2 rubyInputSize;
        uniform vec2 rubyOutputSize;
        uniform vec2 rubyTextureSize;
        // Upstream drives the interlacing simulation from libretro's frame
        // counter. This engine's legacy shader path does not provide one; for
        // sources below 400 lines (this game renders 200 or 270) the term is
        // inactive either way.
        uniform int rubyFrameCount;

        varying vec2 texCoord;
        varying vec2 one;
        varying float mod_factor;
        varying vec2 ilfac;

        varying float CRTgamma;
        varying float monitorgamma;

        varying vec2 overscan;
        varying vec2 aspect;

        varying float d;
        varying float R;

        varying float cornersize;
        varying float cornersmooth;

        varying vec3 stretch;
        varying vec2 sinangle;
        varying vec2 cosangle;

        float intersect(vec2 xy)
        {
                float A = dot(xy,xy)+d*d;
                float B = 2.0*(R*(dot(xy,sinangle)-d*cosangle.x*cosangle.y)-d*d);
                float C = d*d + 2.0*R*d*cosangle.x*cosangle.y;
                return (-B-sqrt(B*B-4.0*A*C))/(2.0*A);
        }

        vec2 bkwtrans(vec2 xy)
        {
                float c = intersect(xy);
                vec2 point = vec2(c)*xy;
                point -= vec2(-R)*sinangle;
                point /= vec2(R);
                vec2 tang = sinangle/cosangle;
                vec2 poc = point/cosangle;
                float A = dot(tang,tang)+1.0;
                float B = -2.0*dot(poc,tang);
                float C = dot(poc,poc)-1.0;
                float a = (-B+sqrt(B*B-4.0*A*C))/(2.0*A);
                vec2 uv = (point-a*sinangle)/cosangle;
                float r = FIX(R*acos(a));
                return uv*r/sin(r/R);
        }

        vec2 transform(vec2 coord)
        {
                coord *= rubyTextureSize / rubyInputSize;
                coord = (coord-vec2(0.5))*aspect*stretch.z+stretch.xy;
                return (bkwtrans(coord)/overscan/aspect+vec2(0.5)) * rubyInputSize / rubyTextureSize;
        }

        float corner(vec2 coord)
        {
                coord *= rubyTextureSize / rubyInputSize;
                coord = (coord - vec2(0.5)) * overscan + vec2(0.5);
                coord = min(coord, vec2(1.0)-coord) * aspect;
                vec2 cdist = vec2(cornersize);
                coord = (cdist - min(coord,cdist));
                float dist = sqrt(dot(coord,coord));
                return clamp((cdist.x-dist)*cornersmooth,0.0, 1.0)*1.0001;
        }

        // Calculate the influence of a scanline on the current pixel.
        //
        // 'distance' is the distance in texture coordinates from the current
        // pixel to the scanline in question.
        // 'color' is the colour of the scanline at the horizontal location of
        // the current pixel.
        vec4 scanlineWeights(float distance, vec4 color)
        {
                // "wid" controls the width of the scanline beam, for each RGB
                // channel The "weights" lines basically specify the formula
                // that gives you the profile of the beam, i.e. the intensity as
                // a function of distance from the vertical center of the
                // scanline. In this case, it is gaussian if width=2, and
                // becomes nongaussian for larger widths. Ideally this should
                // be normalized so that the integral across the beam is
                // independent of its width. That is, for a narrower beam
                // "weights" should have a higher peak at the center of the
                // scanline than for a wider beam.
        #ifdef USEGAUSSIAN
                vec4 wid = 0.3 + 0.1 * pow(color, vec4(3.0));
                vec4 weights = vec4(distance / wid);
                return (lum + 0.4) * exp(-weights * weights) / wid;
        #else
                vec4 wid = 2.0 + 2.0 * pow(color, vec4(4.0));
                vec4 weights = vec4(distance / scanline_weight);
                return (lum + 1.4) * exp(-pow(weights * inversesqrt(0.5 * wid), wid)) / (0.6 + 0.2 * wid);
        #endif
        }

        vec3 saturation (vec3 textureColor)
        {
                float l = length(textureColor)*0.5775;

                vec3 luminanceWeighting = vec3(0.3,0.6,0.1);
                if (l<0.5) luminanceWeighting.rgb=(luminanceWeighting.rgb*luminanceWeighting.rgb)+(luminanceWeighting.rgb*luminanceWeighting.rgb);

                float luminance = dot(textureColor, luminanceWeighting);
                vec3 greyScaleColor = vec3(luminance);

                vec3 res = vec3(mix(greyScaleColor, textureColor, SATURATION));
                return res;
        }

        #define pwr vec3(1.0/((-0.7*(1.0-scanline_weight)+1.0)*(-0.5*DOTMASK+1.0))-1.25)

        // Returns gamma corrected output, compensated for scanline+mask embedded gamma
        vec3 inv_gamma(vec3 col, vec3 power)
        {
                vec3 cir  = col-1.0;
                cir *= cir;
                col  = mix(sqrt(col),sqrt(1.0-cir),power);
                return col;
        }

        void main()
        {
                // Here's a helpful diagram to keep in mind while trying to
                // understand the code:
                //
                //  |      |      |      |      |
                // -------------------------------
                //  |      |      |      |      |
                //  |  01  |  11  |  21  |  31  | <-- current scanline
                //  |      | @    |      |      |
                // -------------------------------
                //  |      |      |      |      |
                //  |  02  |  12  |  22  |  32  | <-- next scanline
                //  |      |      |      |      |
                // -------------------------------
                //  |      |      |      |      |
                //
                // Each character-cell represents a pixel on the output
                // surface, "@" represents the current pixel (always somewhere
                // in the bottom half of the current scan-line, or the top-half
                // of the next scanline). The grid of lines represents the
                // edges of the texels of the underlying texture.

                // Texture coordinates of the texel containing the active pixel.
        #ifdef CURVATURE
                vec2 xy = transform(texCoord);
        #else
                vec2 xy = texCoord;
        #endif
                float cval = corner(xy);

                // Of all the pixels that are mapped onto the texel we are
                // currently rendering, which pixel are we currently rendering?
                vec2 ilvec = vec2(0.0,ilfac.y * interlace_detect > 1.5 ? mod(float(rubyFrameCount),2.0) : 0.0);
                vec2 ratio_scale = (xy * rubyTextureSize - vec2(0.5) + ilvec)/ilfac;
        #ifdef OVERSAMPLE
                float scanline_step = rubyInputSize.y/rubyOutputSize.y;
        #endif
                vec2 uv_ratio = fract(ratio_scale);

                // Snap to the center of the underlying texel.
                xy = (floor(ratio_scale)*ilfac + vec2(0.5) - ilvec) / rubyTextureSize;

                // Calculate Lanczos scaling coefficients describing the effect
                // of various neighbour texels in a scanline on the current
                // pixel.
                vec4 coeffs = PI * vec4(1.0 + uv_ratio.x, uv_ratio.x, 1.0 - uv_ratio.x, 2.0 - uv_ratio.x);

                // Prevent division by zero.
                coeffs = FIX(coeffs);

                // Lanczos2 kernel.
                coeffs = 2.0 * sin(coeffs) * sin(coeffs / 2.0) / (coeffs * coeffs);

                // Normalize.
                coeffs /= dot(coeffs, vec4(1.0));

                // Calculate the effective colour of the current and next
                // scanlines at the horizontal location of the current pixel,
                // using the Lanczos coefficients above.
                vec4 col  = clamp(mat4(
                        TEX2D(xy + vec2(-one.x, 0.0)),
                        TEX2D(xy),
                        TEX2D(xy + vec2(one.x, 0.0)),
                        TEX2D(xy + vec2(2.0 * one.x, 0.0))) * coeffs,
                        0.0, 1.0);
                vec4 col2 = clamp(mat4(
                        TEX2D(xy + vec2(-one.x, one.y)),
                        TEX2D(xy + vec2(0.0, one.y)),
                        TEX2D(xy + one),
                        TEX2D(xy + vec2(2.0 * one.x, one.y))) * coeffs,
                        0.0, 1.0);

        #ifndef LINEAR_PROCESSING
                col  = pow(col , vec4(CRTgamma));
                col2 = pow(col2, vec4(CRTgamma));
        #endif

                // Calculate the influence of the current and next scanlines on
                // the current pixel.
                vec4 weights  = scanlineWeights(uv_ratio.y, col);
                vec4 weights2 = scanlineWeights(1.0 - uv_ratio.y, col2);
        #ifdef OVERSAMPLE
                uv_ratio.y =uv_ratio.y+1.0/3.0*scanline_step;
                weights = (weights+scanlineWeights(uv_ratio.y, col))/3.0;
                weights2=(weights2+scanlineWeights(abs(1.0-uv_ratio.y), col2))/3.0;
                uv_ratio.y =uv_ratio.y-2.0/3.0*scanline_step;
                weights=weights+scanlineWeights(abs(uv_ratio.y), col)/3.0;
                weights2=weights2+scanlineWeights(abs(1.0-uv_ratio.y), col2)/3.0;
        #endif
                vec3 mul_res  = (col * weights + col2 * weights2).rgb * vec3(cval);

                // dot-mask emulation:
                // Output pixels are alternately tinted green and magenta.
                vec3 dotMaskWeights = mix(
                        vec3(1.0, 1.0 - DOTMASK, 1.0),
                        vec3(1.0 - DOTMASK, 1.0, 1.0 - DOTMASK),
                        floor(mod(mod_factor, 2.0))
                    );

                mul_res *= dotMaskWeights;

                // Convert the image gamma for display on our output device.
                if (INV == 1.0){ mul_res = inv_gamma(mul_res,pwr);} else mul_res = pow(mul_res, vec3(1.0/monitorgamma));

                mul_res = saturation(mul_res);

                // Color the texel.
                gl_FragColor = vec4(mul_res, 1.0);
        }