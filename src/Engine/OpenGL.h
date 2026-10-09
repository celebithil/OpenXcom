// This file was copied from the bsnes project.

// This is the license info, from ruby.hpp:

/*
  ruby
  version: 0.08 (2011-11-25)
  license: public domain
 */
#pragma once

#ifndef __NO_OPENGL

#ifdef __APPLE__
#define GL_SILENCE_DEPRECATION
#endif

#include <SDL_opengl.h>
#include <string>
#include <vector>
#include <utility>

#include "Surface.h"

namespace OpenXcom
{

class Surface;

/// One rendering stage of a multipass shader chain.
struct GLShaderPass
{
	GLuint glprogram;
	std::string file;                  ///< pass shader definition (for logging)
	double scale;                      ///< output size = input size * scale
	double scaleX, scaleY;             ///< per axis overrides (0 = follow `scale`)
	bool scaleXViewport, scaleYViewport; ///< scale_x/y are relative to the output, not the input
	unsigned absoluteWidth, absoluteHeight; ///< fixed output size in pixels, 0 = unset
	bool filterLinear;                 ///< filter of this pass's input; for the last pass, how the result is magnified on screen
	std::vector<std::pair<std::string, std::string> > inputs; ///< sampler name -> "source"/"prevN"
	unsigned width, height;            ///< resolved intermediate target size
	unsigned targetWidth, targetHeight; ///< size the current target was actually created for
	GLuint fbo, texture;
	bool floatTexture;

	GLShaderPass() : glprogram(0), scale(1.0), scaleX(0.0), scaleY(0.0),
		scaleXViewport(false), scaleYViewport(false),
		absoluteWidth(0), absoluteHeight(0), filterLinear(false),
		width(0), height(0), targetWidth(0), targetHeight(0),
		fbo(0), texture(0), floatTexture(false) {}
};

/**
 * A static image texture declared by a chain preset ("textures:"), shared by
 * every pass of that chain. Lookup tables (hqx) are sampled with NEAREST by
 * default, exactly like libretro's per-texture "<name>_linear" flag; wrap mode
 * and mipmaps follow the per-texture "_wrap" / "_mipmap" keys.
 */
struct GLShaderTexture
{
	GLuint texture;
	std::string name;                    ///< sampler uniform the passes declare it under
	std::string file;                    ///< image path relative to the data directory (logging)
	unsigned width, height;              ///< image size
	bool linear;                         ///< sampling filter (false = NEAREST)
	GLenum wrap;                         ///< GL_CLAMP_TO_EDGE / GL_REPEAT / GL_MIRRORED_REPEAT
	bool mipmap;                         ///< generate and sample a mip chain (tex2Dlod presets)

	GLShaderTexture() : texture(0), width(0), height(0), linear(false),
		wrap(GL_CLAMP_TO_EDGE), mipmap(false) {}
};

std::string strGLError(GLenum glErr);

#define glErrorCheck() {\
	static bool reported = false;\
	GLenum glErr;\
	if (OpenGL::checkErrors && !reported && (glErr = glGetError()) != GL_NO_ERROR)\
	{\
		reported = true;\
		\
		do \
		{ \
			Log(LOG_WARNING) << __FILE__ << ":" << __LINE__ << ": glGetError() complaint: " << strGLError(glErr);\
		} while (((glErr = glGetError()) != GL_NO_ERROR));\
	}\
}


class OpenGL {
public:
  GLuint gltexture;
  GLuint glprogram;
  bool linear;
  bool shader_support;
  bool fbo_support;
  std::vector<GLShaderPass> chain;
  std::vector<GLShaderTexture> chainTextures;

  uint32_t *buffer;
  Surface::UniqueBufferPtr buffer_surface;
  Surface::UniqueSurfacePtr surface;
  unsigned iwidth, iheight, iformat, ibpp;

  static bool checkErrors;

  /// call to resize internal buffer; internal use
  void resize(unsigned width, unsigned height);
  /// actually returns pointer to data buffer where one is to write the image
  bool lock(uint32_t *&data, unsigned &pitch);
  /// make all the pixels go away
  void clear();
  /// make the buffer show up on screen
  void refresh(bool smooth, unsigned inwidth, unsigned inheight, unsigned outwidth, unsigned outheight, int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand);
  /// set a shader! but what kind?
  bool set_shader(const char *source_yaml_filename);
  /// set a multipass shader chain (YAML preset with a "passes:" list)
  bool set_shader_chain(const char *preset_yaml_filename);
  /// release all multipass resources
  void deleteChain();
  /// same but for fragment shader?
  void set_fragment_shader(const char *source);
  /// and vertex?
  void set_vertex_shader(const char *source);
  /// init(), because we're too cool to initialize everything in the constructor
  void init(int width, int height);
  /// more like exit, because destructors are for uncool people
  void term();
  /// Try to set VSync!
  void setVSync(bool sync);
  /// constructor -- like we said, we're too cool to actually construct things
  OpenGL();
  ~OpenGL();

private:
  /// compile+link one pass shader definition; returns program or 0
  GLuint buildPassProgram(const std::string &yamlPath);
  /// create intermediate render target; tries float texture first
  bool createTarget(GLShaderPass &pass, unsigned width, unsigned height);
  /// load a chain-declared static texture ("textures:" entry) into a GL texture
  bool loadChainTexture(const std::string &name, const std::string &file, bool linear,
                        GLenum wrap, bool mipmap);
  /// resolve pass output sizes from the base resolution
  void resolveChainSizes(unsigned outwidth, unsigned outheight);
  /// draw the chain: every pass into its FBO, the last one onto the screen
  void renderChain(bool smooth, unsigned outwidth, unsigned outheight,
                   int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand);
  /// final band-aware blit of a texture to the default framebuffer
  void present(GLuint texture, bool smooth, unsigned inwidth, unsigned inheight,
               unsigned outwidth, unsigned outheight,
               int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand);
};

}

#else

namespace OpenXcom { class OpenGL {}; }

#endif
