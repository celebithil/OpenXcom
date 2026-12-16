// This file was copied from the bsnes project.

// This is the license info, from ruby.hpp:

/*
  ruby
  version: 0.08 (2011-11-25)
  license: public domain
 */

#ifndef __NO_OPENGL

#include "OpenGL.h"
#include <SDL.h>
#include "../Engine/Yaml.h"
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <string>
#include <vector>

#include "Logger.h"
#include "Surface.h"
#include "FileMap.h"
#include "../lodepng.h"

namespace OpenXcom
{

bool OpenGL::checkErrors = true;

std::string strGLError(GLenum glErr)
{
	std::string err;

	switch(glErr)
	{
	case GL_INVALID_ENUM:
		err = "GL_INVALID_ENUM";
		break;
	case GL_INVALID_VALUE:
		err = "GL_INVALID_VALUE";
		break;
	case GL_INVALID_OPERATION:
		err = "GL_INVALID_OPERATION";
		break;
	case GL_STACK_OVERFLOW:
		err = "GL_STACK_OVERFLOW";
		break;
	case GL_STACK_UNDERFLOW:
		err = "GL_STACK_UNDERFLOW";
		break;
	case GL_OUT_OF_MEMORY:
		err = "GL_OUT_OF_MEMORY";
		break;
	case GL_NO_ERROR:
		err = "No error! How did you even reach this code?";
		break;
	default:
		err = "Unknown error code!";
		break;
	}

	return err;
}

/* Helper types to convert between object pointers and function pointers.
   Although ignored by some compilers, this conversion is an extension
   and not guaranteed to be sane for every architecture.
 */
typedef void (*GenericFunctionPointer)();
typedef union
{
	GenericFunctionPointer FunctionPointer;
	void *ObjectPointer;
} UnsafePointerContainer;

inline static GenericFunctionPointer glGetProcAddress(const char *name)
{
	UnsafePointerContainer pc;
	pc.ObjectPointer = SDL_GL_GetProcAddress(name);
	return pc.FunctionPointer;
}

#ifndef __APPLE__
PFNGLCREATEPROGRAMPROC glCreateProgram = 0;
PFNGLDELETEPROGRAMPROC glDeleteProgram = 0;
PFNGLUSEPROGRAMPROC glUseProgram = 0;
PFNGLISPROGRAMPROC glIsProgram = 0;
PFNGLISSHADERPROC glIsShader = 0;
PFNGLCREATESHADERPROC glCreateShader = 0;
PFNGLDELETESHADERPROC glDeleteShader = 0;
PFNGLSHADERSOURCEPROC glShaderSource = 0;
PFNGLCOMPILESHADERPROC glCompileShader = 0;
PFNGLATTACHSHADERPROC glAttachShader = 0;
PFNGLDETACHSHADERPROC glDetachShader = 0;
PFNGLGETATTACHEDSHADERSPROC glGetAttachedShaders = 0;
PFNGLGETPROGRAMINFOLOGPROC glGetProgramInfoLog = 0;
PFNGLGETPROGRAMIVPROC glGetProgramiv = 0;
PFNGLGETSHADERINFOLOGPROC glGetShaderInfoLog = 0;
PFNGLGETSHADERIVPROC glGetShaderiv = 0;
PFNGLLINKPROGRAMPROC glLinkProgram = 0;
PFNGLGETUNIFORMLOCATIONPROC glGetUniformLocation = 0;
PFNGLUNIFORM1IPROC glUniform1i = 0;
PFNGLUNIFORM2FVPROC glUniform2fv = 0;
PFNGLUNIFORM4FVPROC glUniform4fv = 0;
#endif

// multipass (framebuffer object) entry points
#ifndef GL_FRAMEBUFFER
#define GL_FRAMEBUFFER 0x8D40
#endif
#ifndef GL_FRAMEBUFFER_COMPLETE
#define GL_FRAMEBUFFER_COMPLETE 0x8CD5
#endif
#ifndef GL_COLOR_ATTACHMENT0
#define GL_COLOR_ATTACHMENT0 0x8CE0
#endif
#ifndef GL_RGBA16F
#define GL_RGBA16F 0x881A
#endif
#ifndef PFNGLGENFRAMEBUFFERSPROC
typedef void (APIENTRYP PFNGLGENFRAMEBUFFERSPROC)(GLsizei n, GLuint *framebuffers);
#endif
#ifndef PFNGLDELETEFRAMEBUFFERSPROC
typedef void (APIENTRYP PFNGLDELETEFRAMEBUFFERSPROC)(GLsizei n, const GLuint *framebuffers);
#endif
#ifndef PFNGLBINDFRAMEBUFFERPROC
typedef void (APIENTRYP PFNGLBINDFRAMEBUFFERPROC)(GLenum target, GLuint framebuffer);
#endif
#ifndef PFNGLFRAMEBUFFERTEXTURE2DPROC
typedef void (APIENTRYP PFNGLFRAMEBUFFERTEXTURE2DPROC)(GLenum target, GLenum attachment, GLenum textarget, GLuint texture, GLint level);
#endif
#ifndef PFNGLCHECKFRAMEBUFFERSTATUSPROC
typedef GLenum (APIENTRYP PFNGLCHECKFRAMEBUFFERSTATUSPROC)(GLenum target);
#endif
#ifndef PFNGLACTIVETEXTUREPROC
typedef void (APIENTRYP PFNGLACTIVETEXTUREPROC)(GLenum texture);
#endif
// the bundled GL headers only carry the EXT entry point name
#ifndef PFNGLGENERATEMIPMAPPROC
typedef void (APIENTRYP PFNGLGENERATEMIPMAPPROC)(GLenum target);
#endif

static PFNGLGENFRAMEBUFFERSPROC pglGenFramebuffers = 0;
static PFNGLDELETEFRAMEBUFFERSPROC pglDeleteFramebuffers = 0;
static PFNGLBINDFRAMEBUFFERPROC pglBindFramebuffer = 0;
static PFNGLFRAMEBUFFERTEXTURE2DPROC pglFramebufferTexture2D = 0;
static PFNGLCHECKFRAMEBUFFERSTATUSPROC pglCheckFramebufferStatus = 0;
static PFNGLACTIVETEXTUREPROC pglActiveTexture = 0;
static PFNGLGENERATEMIPMAPPROC pglGenerateMipmap = 0;

void * (APIENTRYP glXGetCurrentDisplay)() = 0;
Uint32 (APIENTRYP glXGetCurrentDrawable)() = 0;
void (APIENTRYP glXSwapIntervalEXT)(void *display, Uint32 GLXDrawable, int interval);

Uint32 (APIENTRYP wglSwapIntervalEXT)(int interval);



void OpenGL::resize(unsigned width, unsigned height)
{
	if (gltexture == 0)
	{
		glGenTextures(1, &gltexture);
		glErrorCheck();
	}

	iwidth = width;
	iheight = height;

	std::tie(buffer_surface, surface) =  Surface::NewPair32Bit(iwidth, iheight);

	buffer = (uint32_t*) buffer_surface.get();

	glBindTexture(GL_TEXTURE_2D, gltexture);
	glErrorCheck();
	glPixelStorei(GL_UNPACK_ROW_LENGTH, surface->pitch / surface->format->BytesPerPixel);
	glErrorCheck();
	glTexImage2D(GL_TEXTURE_2D,
		/* mip-map level = */ 0, /* internal format = */ GL_RGB16_EXT,
		width, height, /* border = */ 0, /* format = */ GL_BGRA,
		iformat, buffer);
	glErrorCheck();

}

bool OpenGL::lock(uint32_t *&data, unsigned &pitch)
{
	pitch = iwidth * ibpp;
	return (data = buffer);
}

void OpenGL::clear() {
	//memset(buffer, 0, iwidth * iheight * ibpp);
	glClearColor(0.0, 0.0, 0.0, 1.0);
	glErrorCheck();
	glClear(GL_COLOR_BUFFER_BIT);
	glErrorCheck();
}

void OpenGL::refresh(bool smooth, unsigned inwidth, unsigned inheight, unsigned outwidth, unsigned outheight, int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand)
{
	while (glGetError() != GL_NO_ERROR); // clear possible error from who knows where
	clear();

	if (shader_support && fbo_support && !chain.empty())
	{
		//multipass chain: push the game frame into the source texture and go.
		//Sampling filters are decided per pass by renderChain (libretro
		//semantics: the pass's filter: field controls how that pass samples
		//its input). The global smooth flag only applies to the legacy
		//single-shader path below; it must not force GL_LINEAR here, or
		//every off-center tap of a scale/edge-detect pass would blend
		//neighbouring texels and smear the output.
		glBindTexture(GL_TEXTURE_2D, gltexture);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_BORDER);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_BORDER);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
		glErrorCheck();

		glPixelStorei(GL_UNPACK_ROW_LENGTH, surface->pitch / surface->format->BytesPerPixel);
		glErrorCheck();

		glTexSubImage2D(GL_TEXTURE_2D,
			/* mip-map level = */ 0, /* x = */ 0, /* y = */ 0,
			iwidth, iheight, GL_BGRA, iformat, buffer);

		renderChain(smooth, outwidth, outheight, topBlackBand, bottomBlackBand, leftBlackBand, rightBlackBand);

		if (shader_support)
		{
			glUseProgram(0);
			glErrorCheck();
		}
		return;
	}

	if (shader_support && glprogram)
	{
		glUseProgram(glprogram);
		glErrorCheck();
		GLint location;

		float inputSize[2] = { (float)inwidth, (float)inheight };
		location = glGetUniformLocation(glprogram, "rubyInputSize");
		glUniform2fv(location, 1, inputSize);

		float outputSize[2] = { (float)outwidth, (float)outheight };
		location = glGetUniformLocation(glprogram, "rubyOutputSize");
		glUniform2fv(location, 1, outputSize);

		float textureSize[2] = { (float)iwidth, (float)iheight };
		location = glGetUniformLocation(glprogram, "rubyTextureSize");
		glUniform2fv(location, 1, textureSize);
		glErrorCheck();
    }

	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_BORDER);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_BORDER);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, smooth ? GL_LINEAR : GL_NEAREST);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, smooth ? GL_LINEAR : GL_NEAREST);

	glErrorCheck();

	glPixelStorei(GL_UNPACK_ROW_LENGTH, surface->pitch / surface->format->BytesPerPixel);

	glErrorCheck();

	glTexSubImage2D(GL_TEXTURE_2D,
		/* mip-map level = */ 0, /* x = */ 0, /* y = */ 0,
		iwidth, iheight, GL_BGRA, iformat, buffer);

	present(gltexture, smooth, inwidth, inheight, outwidth, outheight, topBlackBand, bottomBlackBand, leftBlackBand, rightBlackBand);
	glErrorCheck();

    if (shader_support)
	{
		glUseProgram(0);
		glErrorCheck();
	}
}

/**
 * Draws a texture over the screen area (respecting letterbox black bands).
 * Matrices and viewport are configured here; texture filtering and the
 * active program are the caller's responsibility.
 */
void OpenGL::present(GLuint texture, bool smooth, unsigned inwidth, unsigned inheight,
                     unsigned outwidth, unsigned outheight,
                     int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand)
{
	(void)texture; //bound by the caller
	(void)smooth;  //filtering decided by the caller
	(void)inwidth; //the input texture is always mapped 0..1 onto the target rect;
	(void)inheight;//its pixel size (a chain FBO can be 2x/3x/4x) must not stretch or offset the mapping

	glMatrixMode(GL_PROJECTION);
	glLoadIdentity();
	glOrtho(0, outwidth, 0, outheight, -1.0, 1.0);
	glViewport(0, 0, outwidth, outheight);

	glMatrixMode(GL_MODELVIEW);
	glLoadIdentity();

	glErrorCheck();

	//OpenGL projection sets 0,0 as *bottom-left* of screen.
	//therefore, below vertices flip image to support top-left source.
	//the input texture (game buffer or last chain FBO) maps 0..1 over the
	//target rect; the active pass shader does any remaining resampling.
	if (leftBlackBand + rightBlackBand + topBlackBand + bottomBlackBand == 0)
	{
		glBegin(GL_TRIANGLE_STRIP);
		glTexCoord2f(0, 0); glVertex3i(0, outheight, 0);
		glTexCoord2f(1, 0); glVertex3i(outwidth, outheight, 0);
		glTexCoord2f(0, 1); glVertex3i(0, 0, 0);
		glTexCoord2f(1, 1); glVertex3i(outwidth, 0, 0);
		glEnd();
	}
	else
	{
		int u1 = leftBlackBand;
		int u2 = outwidth - rightBlackBand;
		int v1 = outheight - topBlackBand;
		int v2 = bottomBlackBand;

		glBegin(GL_TRIANGLE_STRIP);
		glTexCoord2f(0, 0); glVertex3i(u1, v1, 0);
		glTexCoord2f(1, 0); glVertex3i(u2, v1, 0);
		glTexCoord2f(0, 1); glVertex3i(u1, v2, 0);
		glTexCoord2f(1, 1); glVertex3i(u2, v2, 0);
		glEnd();
	}
}

bool OpenGL::set_shader(const char *source_yaml_filename)
{
	if (!shader_support) return false;

	if (glprogram)
	{
		glDeleteProgram(glprogram);
		glprogram = 0;
	}

	if (source_yaml_filename && source_yaml_filename[0] != '\0')
	{
		glprogram = glCreateProgram();
		if (glprogram == 0)
		{
			Log(LOG_ERROR) << "Failed to create GLSL shader program";
			return false;
		}
		{
			auto reader = FileMap::getYAML(source_yaml_filename);

			bool is_glsl;
			std::string language = reader["language"].readVal<std::string>();
			is_glsl = (language == "GLSL");


			linear = reader["linear"].readVal(false); // some shaders want texture linear interpolation and some don't
			std::string fragment_source = reader["fragment"].readVal<std::string>("");
			std::string vertex_source = reader["vertex"].readVal<std::string>("");

			if (is_glsl)
			{
				if (!fragment_source.empty()) set_fragment_shader(fragment_source.c_str());
				if (!vertex_source.empty()) set_vertex_shader(vertex_source.c_str());
			}
			else
			{
				Log(LOG_ERROR) << "Unexpected shader language \"" << language << "\"";
			}
		}
		glLinkProgram(glprogram);
		glErrorCheck();
		GLint linkStatus;
		glGetProgramiv(glprogram, GL_LINK_STATUS, &linkStatus);
		glErrorCheck();
		if (linkStatus != GL_TRUE)
		{
			GLint infoLogLength;
			glGetProgramiv(glprogram, GL_INFO_LOG_LENGTH, &infoLogLength);
			glErrorCheck();
			if (infoLogLength == 0)
			{
				Log(LOG_ERROR) << "OpenGL shader link failed: No log returned from driver";
			}
			else
			{
				GLchar *infoLog = new GLchar[infoLogLength];
				glGetProgramInfoLog(glprogram, infoLogLength, NULL, infoLog);
				glErrorCheck();

				Log(LOG_ERROR) << "OpenGL shader link failed \"" << infoLog << "\"";

				delete[] infoLog;
			}
			glDeleteProgram(glprogram);
			glErrorCheck();
			glprogram = 0;
		}
	}
	if (glprogram)
	{
		Log(LOG_INFO) << "Loaded legacy single-shader preset \"" << source_yaml_filename << "\"";
	}
	return glprogram != 0;
}

// glGetUniformLocation returns -1 for uniforms a program does not declare;
// per the GL spec, uploading to location -1 is a silent no-op, but we only
// issue the call when the uniform actually exists.
static void setUniform2f(GLuint program, const char *name, const float values[2])
{
	GLint location = glGetUniformLocation(program, name);
	if (location >= 0)
	{
		glUniform2fv(location, 1, values);
	}
}

static void setSamplerUnit(GLuint program, const char *name, int unit)
{
	GLint location = glGetUniformLocation(program, name);
	if (location >= 0)
	{
		glUniform1i(location, unit);
	}
}

// RetroArch/Cg-style pass ports (bin/common/Shaders/*.pass.shader) are compiled
// from sources whose bodies live inside "#if defined(VERTEX)" / "#if defined(FRAGMENT)"
// guards and which use HLSL-style aliases (float2, mul, lerp, saturate, frac, round...).
// The libretro originals ship those aliases as a "compatibility macros" block at the
// top of the file; OpenXcom's converter strips that block, so the renderer has to
// re-inject it here (the same way RetroArch wraps these shaders).
static std::string getShaderCompatPrelude(GLenum type)
{
	std::string prelude;
	prelude += (type == GL_VERTEX_SHADER) ? "#define VERTEX\n" : "#define FRAGMENT\n";
	prelude +=
		"#define mul(a,b) (b*a)\n"
		"#define lerp(a,b,c) mix(a,b,c)\n"
		"#define saturate(c) clamp(c, 0.0, 1.0)\n"
		"#define frac(x) (fract(x))\n"
		"#define float2 vec2\n"
		"#define float3 vec3\n"
		"#define float4 vec4\n"
		"#define bool2 bvec2\n"
		"#define bool3 bvec3\n"
		"#define bool4 bvec4\n"
		"#define float2x2 mat2\n"
		"#define float3x3 mat3\n"
		"#define float4x4 mat4\n"
		"#define float2x3 mat2x3\n"
		"#define float3x2 mat3x2\n"
		"#define float2x4 mat2x4\n"
		"#define float4x2 mat4x2\n"
		"#define float3x4 mat3x4\n"
		"#define float4x3 mat4x3\n"
		"#define texture_size TextureSize\n"
		"#define video_size InputSize\n"
		"#define input_size InputSize\n"
		"#define output_size OutputSize\n"
		"#define round(X) floor((X)+0.5)\n";
	return prelude;
}

static bool shaderNeedsCompat(const char *source)
{
	return strstr(source, "#if defined(VERTEX)") != 0
		|| strstr(source, "#if defined(FRAGMENT)") != 0;
}

static GLuint createShader(GLenum type, const char *source)
{
	std::string compatCode;
	const char *shaderSource = source;
	int lastVariant = 0; // 0 = plain GLSL (no compat prelude), 130/120 = injected
	if (shaderNeedsCompat(source))
	{
		std::string prelude = getShaderCompatPrelude(type);
		// "#version" must stay the first token of the source.
		const char *p = source;
		while (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n') ++p;
		const char *eol = strchr(p, '\n');
		if (strncmp(p, "#version", 8) == 0)
		{
			if (eol)
			{
				compatCode.assign(source, eol - source + 1);
				compatCode += prelude;
				compatCode += eol + 1;
			}
			else
			{
				compatCode = source;
				compatCode += "\n";
				compatCode += prelude;
			}
		}
		else
		{
			compatCode = "#version 130\n";
			compatCode += prelude;
			compatCode += source;
		}
		shaderSource = compatCode.c_str();
		lastVariant = 130;
		Log(LOG_DEBUG) << "OpenGL shader: " << (type == GL_VERTEX_SHADER ? "vertex" : "fragment")
			<< " stage is a guarded pass; compat prelude injected, "
			<< compatCode.length() << " bytes total";
	}

	GLuint shader = glCreateShader(type);
	glErrorCheck();
	glShaderSource(shader, 1, &shaderSource, 0);
	glErrorCheck();
	glCompileShader(shader);
	glErrorCheck();

	GLint compileSuccess;
	glGetShaderiv(shader, GL_COMPILE_STATUS, &compileSuccess);
	glErrorCheck();

	// GL 2.1-era contexts reject "#version 130". The guarded passes carry a
	// legacy branch (#else: texture2D/varying/gl_FragColor), so retry the same
	// source with #version 120 before giving up.
	if (compileSuccess != GL_TRUE && lastVariant == 130)
	{
		std::string compatCode120 = compatCode;
		size_t ver = compatCode120.find("#version 130");
		if (ver != std::string::npos)
		{
			compatCode120.replace(ver, 12, "#version 120");
			shaderSource = compatCode120.c_str();
			lastVariant = 120;
			glShaderSource(shader, 1, &shaderSource, 0);
			glErrorCheck();
			glCompileShader(shader);
			glErrorCheck();
			glGetShaderiv(shader, GL_COMPILE_STATUS, &compileSuccess);
			glErrorCheck();
			if (compileSuccess == GL_TRUE)
			{
				Log(LOG_WARNING) << "OpenGL shader: driver rejected \"#version 130\"; "
					<< (type == GL_VERTEX_SHADER ? "vertex" : "fragment")
					<< " stage recompiled as GLSL 1.20 (legacy branch)";
			}
		}
	}
	if (compileSuccess != GL_TRUE)
	{
		GLint infoLogLength;
		glGetShaderiv(shader, GL_INFO_LOG_LENGTH, &infoLogLength);
		glErrorCheck();
		if (infoLogLength == 0)
		{
			Log(LOG_ERROR) << "OpenGL shader compilation failed: No log returned from driver";
		}
		else
		{
			GLchar *infoLog = new GLchar[infoLogLength];
			glGetShaderInfoLog(shader, infoLogLength, NULL, infoLog);
			glErrorCheck();

			Log(LOG_ERROR) << "OpenGL shader compilation failed (GLSL "
				<< (lastVariant == 120 ? "1.20" : (lastVariant == 130 ? "1.30" : "default"))
				<< "): \"" << infoLog << "\"";

			delete[] infoLog;
		}

		// dump what the driver actually received: the injected prelude shifts
		// the user-code line numbers quoted by the driver's info log
		if (!compatCode.empty())
		{
			int total = 1;
			for (const char *c = shaderSource; *c; ++c) if (*c == '\n') ++total;
			Log(LOG_ERROR) << "--- first " << (total < 25 ? total : 25) << " of " << total
				<< " lines of the " << (type == GL_VERTEX_SHADER ? "vertex" : "fragment")
				<< " source the driver received: ---";
			const char *start = shaderSource;
			int shown = 0;
			while (shown < 25 && *start)
			{
				const char *nl = strchr(start, '\n');
				std::string line = nl ? std::string(start, nl - start) : std::string(start);
				Log(LOG_ERROR) << line;
				++shown;
				if (!nl) break;
				start = nl + 1;
			}
		}

		glDeleteShader(shader);
		glErrorCheck();
		shader = 0;
	}

	return shader;
}

void OpenGL::set_fragment_shader(const char *source)
{
	GLint fragmentshader = createShader(GL_FRAGMENT_SHADER, source);
	if (fragmentshader)
	{
		glAttachShader(glprogram, fragmentshader);
		glErrorCheck();
		glDeleteShader(fragmentshader);
	}
}

void OpenGL::set_vertex_shader(const char *source)
{
	GLint vertexshader = createShader(GL_VERTEX_SHADER, source);
	if (vertexshader)
	{
		glAttachShader(glprogram, vertexshader);
		glErrorCheck();
		glDeleteShader(vertexshader);
	}
}

/**
 * Compiles a single pass shader definition (same YAML format as set_shader
 * uses, but the resulting program is standalone and "linear:" is ignored -
 * intermediate filtering is decided by the chain preset).
 */
GLuint OpenGL::buildPassProgram(const std::string &yamlPath)
{
	GLuint program = glCreateProgram();
	if (program == 0)
	{
		Log(LOG_ERROR) << "Failed to create GLSL shader program for \"" << yamlPath << "\"";
		return 0;
	}

	auto reader = FileMap::getYAML(yamlPath);
	std::string language = reader["language"].readVal<std::string>();
	if (language != "GLSL")
	{
		Log(LOG_ERROR) << "Unexpected shader language \"" << language << "\" in \"" << yamlPath << "\"";
		glDeleteProgram(program);
		return 0;
	}
	std::string fragment_source = reader["fragment"].readVal<std::string>("");
	std::string vertex_source = reader["vertex"].readVal<std::string>("");
	// NOTE: attach the compiled stages to THIS pass program. The legacy
	// set_fragment_shader()/set_vertex_shader() helpers attach to the class
	// member glprogram (they exist for the single-shader path), so reusing
	// them here produced programs with no attached stages: such a program
	// links "successfully" on some drivers (e.g. Mesa) but draws with the
	// fixed-function pipeline, silently turning every pass into an identity
	// blit. createShader() injects the compat prelude for guarded sources.
	GLuint fragmentshader = 0, vertexshader = 0;
	if (!fragment_source.empty())
		fragmentshader = createShader(GL_FRAGMENT_SHADER, fragment_source.c_str());
	if (!vertex_source.empty())
		vertexshader = createShader(GL_VERTEX_SHADER, vertex_source.c_str());
	if (fragmentshader)
	{
		glAttachShader(program, fragmentshader);
		glErrorCheck();
		glDeleteShader(fragmentshader);
	}
	if (vertexshader)
	{
		glAttachShader(program, vertexshader);
		glErrorCheck();
		glDeleteShader(vertexshader);
	}
	if (!fragmentshader && !vertexshader)
	{
		Log(LOG_ERROR) << "Pass \"" << yamlPath << "\" has neither a vertex nor a fragment shader";
		glDeleteProgram(program);
		return 0;
	}

	glLinkProgram(program);
	glErrorCheck();
	GLint linkStatus;
	glGetProgramiv(program, GL_LINK_STATUS, &linkStatus);
	glErrorCheck();
	if (linkStatus != GL_TRUE)
	{
		GLint infoLogLength;
		glGetProgramiv(program, GL_INFO_LOG_LENGTH, &infoLogLength);
		glErrorCheck();
		if (infoLogLength == 0)
		{
			Log(LOG_ERROR) << "OpenGL shader link failed (" << yamlPath << "): No log returned from driver";
		}
		else
		{
			GLchar *infoLog = new GLchar[infoLogLength];
			glGetProgramInfoLog(program, infoLogLength, NULL, infoLog);
			glErrorCheck();
			Log(LOG_ERROR) << "OpenGL shader link failed \"" << infoLog << "\" (" << yamlPath << ")";
			delete[] infoLog;
		}
		glDeleteProgram(program);
		return 0;
	}
	return program;
}

/**
 * Loads a multipass shader chain preset. The YAML file must contain a
 * "passes:" sequence; each entry supports:
 *   shader: <path to a .pass.shader definition>
 *   scale: <output size factor relative to the pass input, default 1.0>
 *   filter: nearest|linear (filtering of this pass's input; for the last pass, of the on-screen magnification)
 *   inputs: { <sampler name>: source|prevN ... } extra textures besides rubyTexture
 * Per axis scales, mirroring libretro's scale_type_x/y + scale_x/y (each axis
 * independently, either against the pass input or against the output):
 *   scale_x: <factor>, scale_y: <factor>   (absent = follow "scale")
 *   scale_x_viewport: true|false           (default false = against the input)
 *   scale_y_viewport: true|false
 *   absolute_width: <px>, absolute_height: <px>   (libretro scale_type = absolute:
 *                                                 fixed output size, 0 = unset)
 * An optional "textures:" map declares static images shared by every pass
 * (libretro lookup tables):
 *   textures: { <sampler name>: <image path> ... }
 *   <sampler name>_linear: true|false   (sampling filter, default false = NEAREST)
 * The last pass renders straight onto the screen; its scale is ignored.
 */
bool OpenGL::set_shader_chain(const char *preset_yaml_filename)
{
	deleteChain();

	if (!preset_yaml_filename || preset_yaml_filename[0] == '\0') return false;

	if (!shader_support || !fbo_support)
	{
		Log(LOG_WARNING) << "OpenGL framebuffers unavailable; multipass shader chains disabled.";
		return false;
	}

	auto reader = FileMap::getYAML(preset_yaml_filename);
	auto passesNode = reader["passes"];
	if (!passesNode || passesNode.childrenCount() == 0) return false; // not a chain preset

	// static textures (lookup tables) first: every pass of this chain can sample them
	auto texturesNode = reader["textures"];
	if (texturesNode && texturesNode.isMap())
	{
		for (auto& tn : texturesNode.children())
		{
			std::string name(tn.key());
			std::string file = tn.readVal<std::string>();
			// libretro's per-texture traits: _linear (absent = nearest),
			// _wrap (absent = clamp_to_edge) and _mipmap (absent = false, since a
			// mip chain blurs masks that the shader resizes by hand)
			std::string linearKey = name + "_linear";
			bool linear = reader[ryml::csubstr(linearKey.data(), linearKey.size())].readVal(false);
			std::string wrapKey = name + "_wrap";
			std::string wrap = reader[ryml::csubstr(wrapKey.data(), wrapKey.size())]
				.readVal<std::string>("clamp_to_edge");
			GLenum wrapMode = GL_CLAMP_TO_EDGE;
			if (wrap == "repeat") wrapMode = GL_REPEAT;
			else if (wrap == "mirrored_repeat") wrapMode = GL_MIRRORED_REPEAT;
			std::string mipKey = name + "_mipmap";
			bool mipmap = reader[ryml::csubstr(mipKey.data(), mipKey.size())].readVal(false);
			if (!loadChainTexture(name, file, linear, wrapMode, mipmap))
			{
				Log(LOG_ERROR) << "Chain \"" << preset_yaml_filename << "\" aborted: texture \""
					<< name << "\" (\"" << file << "\") could not be loaded; falling back to the previous filter";
				deleteChain();
				return false;
			}
		}
	}

	for (auto& pn : passesNode.children())
	{
		GLShaderPass p;
		p.file = pn["shader"].readVal<std::string>();
		p.scale = pn["scale"].readVal(1.0);
		// per axis scales, either against the pass input (libretro
		// scale_type_x/y = source) or against the output (= viewport); an
		// absent key keeps the isotropic "scale" above
		p.scaleX = pn["scale_x"].readVal(0.0);
		p.scaleY = pn["scale_y"].readVal(0.0);
		p.scaleXViewport = pn["scale_x_viewport"].readVal(false);
		p.scaleYViewport = pn["scale_y_viewport"].readVal(false);
		p.absoluteWidth = pn["absolute_width"].readVal(0u);
		p.absoluteHeight = pn["absolute_height"].readVal(0u);
		std::string filter = pn["filter"].readVal<std::string>("nearest");
		p.filterLinear = (filter == "linear");
		if (pn["inputs"] && pn["inputs"].isMap())
		{
			for (auto& in : pn["inputs"].children())
			{
				p.inputs.push_back(std::make_pair(std::string(in.key()), in.readVal<std::string>()));
			}
		}

		std::string inputsDesc;
		for (size_t k = 0; k < p.inputs.size(); ++k)
		{
			if (k) inputsDesc += ", ";
			inputsDesc += p.inputs[k].first + ":" + p.inputs[k].second;
		}
		Log(LOG_INFO) << "Building chain pass " << chain.size() << ": \"" << p.file
			<< "\" scale " << p.scale
			<< ((p.absoluteWidth || p.absoluteHeight)
				? std::string(", absolute ") + std::to_string(p.absoluteWidth) + "x"
					+ std::to_string(p.absoluteHeight)
				: std::string())
			<< ((p.scaleXViewport || p.scaleYViewport || p.scaleX > 0.0 || p.scaleY > 0.0)
				? std::string(", per axis x=") + (p.scaleXViewport ? std::string("viewport") : std::string("source"))
					+ "*" + (p.scaleX > 0.0 ? std::to_string(p.scaleX) : std::to_string(p.scale))
					+ " y=" + (p.scaleYViewport ? std::string("viewport") : std::string("source"))
					+ "*" + (p.scaleY > 0.0 ? std::to_string(p.scaleY) : std::to_string(p.scale))
				: std::string())
			<< ", filter " << filter
			<< (inputsDesc.empty() ? std::string() : std::string(", inputs [") + inputsDesc + "]");
		p.glprogram = buildPassProgram(p.file);
		Log(LOG_INFO) << "chain pass program id: " << p.glprogram;
		if (p.glprogram == 0)
		{
			Log(LOG_ERROR) << "Chain \"" << preset_yaml_filename
				<< "\" aborted at pass " << chain.size() << " (\"" << p.file
				<< "\"); falling back to the previous filter";
			deleteChain();
			return false;
		}
		chain.push_back(p);
	}

	if (chain.size() < 2)
	{
		Log(LOG_DEBUG) << "\"" << preset_yaml_filename << "\" is not a multipass chain preset ("
			<< chain.size() << " pass); trying the legacy single-shader path";
		deleteChain();
		return false; // single pass presets go through the legacy path
	}

	resolveChainSizes(iwidth, iheight);

	//create intermediate targets (everything except the final screen pass).
	//A pass with a viewport-relative scale cannot be sized until the output
	//size is known, so renderChain() builds its target on the first frame.
	for (size_t i = 0; i + 1 < chain.size(); ++i)
	{
		if (chain[i].scaleXViewport || chain[i].scaleYViewport)
		{
			Log(LOG_INFO) << "    pass " << i << ": target built on first render (viewport-relative scale)";
			continue;
		}
		if (!createTarget(chain[i], chain[i].width, chain[i].height))
		{
			Log(LOG_ERROR) << "Failed to create render target for pass " << i << " (\"" << chain[i].file << "\")";
			deleteChain();
			return false;
		}
	}

	Log(LOG_INFO) << "Loaded multipass shader chain \"" << preset_yaml_filename << "\" (" << chain.size() << " passes"
		<< (chain[chain.size() - 2].floatTexture ? ", float targets" : "") << ")";
	Log(LOG_INFO) << "  rendered from " << iwidth << "x" << iheight
		<< (chain.size() > 1 ? ", intermediate targets:" : "");
	for (size_t i = 0; i + 1 < chain.size(); ++i)
	{
		Log(LOG_INFO) << "    pass " << i << ": " << chain[i].width << "x" << chain[i].height
			<< " (\"" << chain[i].file << "\")";
	}
	Log(LOG_INFO) << "    pass " << chain.size() - 1 << ": -> screen (\"" << chain[chain.size() - 1].file << "\")";
	return true;
}

void OpenGL::resolveChainSizes(unsigned outwidth, unsigned outheight)
{
	unsigned pw = iwidth, ph = iheight;
	for (size_t i = 0; i + 1 < chain.size(); ++i)
	{
		GLShaderPass &p = chain[i];
		double sx = p.scaleX > 0.0 ? p.scaleX : p.scale;
		double sy = p.scaleY > 0.0 ? p.scaleY : p.scale;
		// libretro's scale_type_x/y: "source" scales against the pass input,
		// "viewport" against the output. The two axes are independent, which is
		// what makes presets like crt-hyllian-multipass (viewport x, source y)
		// expressible at all.
		// libretro's third scale type: "absolute" ignores both the input and
		// the output and takes the size in pixels, which is how a preset can
		// keep e.g. a bloom at a fixed 320x240 whatever the window is
		p.width  = p.absoluteWidth ? p.absoluteWidth
			: std::max(1u, (unsigned)lround(p.scaleXViewport ? outwidth * sx : pw * sx));
		p.height = p.absoluteHeight ? p.absoluteHeight
			: std::max(1u, (unsigned)lround(p.scaleYViewport ? outheight * sy : ph * sy));
		pw = p.width;
		ph = p.height;
	}
}

/**
 * Loads one image declared in the preset's "textures:" section into a GL
 * texture. libretro presets ship such images (lookup tables) next to the
 * shaders and sample them with their own "<name>_linear" flag, independent of
 * the per-pass "filter:" field, so the filter is fixed here at load time.
 */
bool OpenGL::loadChainTexture(const std::string &name, const std::string &file, bool linear,
                               GLenum wrap, bool mipmap)
{
	auto stream = FileMap::getIStream(file);
	if (!stream)
	{
		Log(LOG_ERROR) << "Chain texture \"" << name << "\": cannot open \"" << file << "\"";
		return false;
	}
	stream->seekg(0, std::ios::end);
	std::streamsize size = stream->tellg();
	stream->seekg(0, std::ios::beg);
	if (size <= 0)
	{
		Log(LOG_ERROR) << "Chain texture \"" << name << "\": \"" << file << "\" is empty";
		return false;
	}
	std::vector<unsigned char> png((size_t)size);
	if (!stream->read((char *)&png[0], size))
	{
		Log(LOG_ERROR) << "Chain texture \"" << name << "\": cannot read \"" << file << "\"";
		return false;
	}

	// always upload RGBA8: lookup tables carry interpolation weights in the
	// colour channels, so any other source layout has to be expanded first
	std::vector<unsigned char> image;
	unsigned width = 0, height = 0;
	lodepng::State state;
	state.info_raw.colortype = LCT_RGBA;
	state.info_raw.bitdepth = 8;
	unsigned error = lodepng::decode(image, width, height, state, png);
	if (error || image.empty())
	{
		Log(LOG_ERROR) << "Chain texture \"" << name << "\": lodepng failed on \"" << file
			<< "\": " << lodepng_error_text(error);
		return false;
	}

	GLShaderTexture t;
	t.name = name;
	t.file = file;
	t.width = width;
	t.height = height;
	t.linear = linear;
	t.wrap = wrap;
	// without the GL 3.0 entry point a preset asking for tex2Dlod cannot be
	// served faithfully, but sampling still works at the base level
	if (mipmap && !pglGenerateMipmap)
	{
		Log(LOG_WARNING) << "Chain texture " << name << ": \"" << file
			<< "\" asks for a mipmap, but glGenerateMipmap is unavailable; "
			<< "using the base level only";
	}
	t.mipmap = mipmap && pglGenerateMipmap != 0;
	glGenTextures(1, &t.texture);
	glBindTexture(GL_TEXTURE_2D, t.texture);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
	GLint filter = t.linear ? GL_LINEAR : GL_NEAREST;
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, t.wrap);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, t.wrap);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, t.mipmap ? GL_LINEAR_MIPMAP_LINEAR : filter);
	// the surface upload paths leave UNPACK_ROW_LENGTH at their own pitch and
	// never reset it; a leftover value would make the driver read this tightly
	// packed buffer with a foreign stride, i.e. past its end
	glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
	glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, (GLsizei)width, (GLsizei)height, 0,
		GL_RGBA, GL_UNSIGNED_BYTE, &image[0]);
	if (t.mipmap)
	{
		// presets that resize a mask in the shader sample it with tex2Dlod,
		// which needs a real mip chain
		pglGenerateMipmap(GL_TEXTURE_2D);
	}
	glErrorCheck();

	chainTextures.push_back(t);
	Log(LOG_INFO) << "Chain texture " << name << ": \"" << file << "\" " << width << "x" << height
		<< " (" << (t.linear ? "linear" : "nearest") << " filter, "
		<< (t.wrap == GL_REPEAT ? "repeat" : t.wrap == GL_MIRRORED_REPEAT ? "mirrored_repeat" : "clamp_to_edge")
		<< (t.mipmap ? ", mipmapped" : "") << ")";
	return true;
}

bool OpenGL::createTarget(GLShaderPass &pass, unsigned width, unsigned height)
{
	glGenTextures(1, &pass.texture);
	glBindTexture(GL_TEXTURE_2D, pass.texture);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
	GLint filter = pass.filterLinear ? GL_LINEAR : GL_NEAREST;
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);

	pglGenFramebuffers(1, &pass.fbo);

	//prefer float precision (ScaleFX metrics suffer from 8bit quantization)
	for (int attempt = 0; attempt < 2; ++attempt)
	{
		pass.floatTexture = (attempt == 0);
		if (pass.floatTexture)
			glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA16F, width, height, 0, GL_RGBA, GL_FLOAT, NULL);
		else
			glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, width, height, 0, GL_RGBA, GL_UNSIGNED_BYTE, NULL);
		glErrorCheck();

		pglBindFramebuffer(GL_FRAMEBUFFER, pass.fbo);
		pglFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, pass.texture, 0);
		if (pglCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE)
			break;

		glDeleteTextures(1, &pass.texture);
		pglDeleteFramebuffers(1, &pass.fbo);
		pass.texture = 0;
		pass.fbo = 0;
		if (pass.floatTexture)
		{
			//retry with 8bit precision
			glGenTextures(1, &pass.texture);
			glBindTexture(GL_TEXTURE_2D, pass.texture);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);
			pglGenFramebuffers(1, &pass.fbo);
			continue;
		}
		return false;
	}

	pglBindFramebuffer(GL_FRAMEBUFFER, 0);
	glBindTexture(GL_TEXTURE_2D, 0);
	glErrorCheck();
	pass.targetWidth = width;
	pass.targetHeight = height;
	return true;
}

void OpenGL::deleteChain()
{
	//static chain textures are loaded before the passes, so they can exist
	//even when no pass program did
	for (size_t i = 0; i < chainTextures.size(); ++i)
	{
		if (chainTextures[i].texture)
		{
			glDeleteTextures(1, &chainTextures[i].texture);
		}
	}
	chainTextures.clear();

	if (!chain.empty())
	{
		for (size_t i = 0; i < chain.size(); ++i)
		{
			if (chain[i].glprogram && glIsProgram(chain[i].glprogram))
			{
				glDeleteProgram(chain[i].glprogram);
			}
			if (chain[i].texture)
			{
				glDeleteTextures(1, &chain[i].texture);
			}
			if (chain[i].fbo && fbo_support)
			{
				pglDeleteFramebuffers(1, &chain[i].fbo);
			}
		}
		chain.clear();
		glErrorCheck();
	}
}

/**
 * Runs every pass of the loaded chain. Passes before the last one render a
 * fullscreen quad into their own framebuffer object; the final pass draws
 * onto the default framebuffer through present().
 */
void OpenGL::renderChain(bool smooth, unsigned outwidth, unsigned outheight,
                         int topBlackBand, int bottomBlackBand, int leftBlackBand, int rightBlackBand)
{

	GLuint prevTex = gltexture;
	unsigned pw = iwidth, ph = iheight;
	const size_t count = chain.size();

	Log(LOG_DEBUG) << "renderChain: " << count << " passes, input " << iwidth << "x" << iheight
		<< " -> output " << outwidth << "x" << outheight
		<< ", bands t" << topBlackBand << " b" << bottomBlackBand << " l" << leftBlackBand << " r" << rightBlackBand;

	// libretro's "viewport" is the core's game area, not the whole window: the
	// black bands around it are outside the core framebuffer. Everything that
	// is relative to the output - a viewport-relative pass scale, and the
	// OutputSize of the final pass - has to use the area, so that the result
	// does not depend on the window shape or its aspect ratio.
	const unsigned bandW = (unsigned)(leftBlackBand + rightBlackBand);
	const unsigned bandH = (unsigned)(topBlackBand + bottomBlackBand);
	const unsigned viewportW = outwidth > bandW ? outwidth - bandW : outwidth;
	const unsigned viewportH = outheight > bandH ? outheight - bandH : outheight;

	// A pass with a viewport-relative scale is only resolvable once the output
	// size is known, and the output follows the window, so re-resolve and
	// rebuild those targets whenever the resolved size no longer matches.
	for (size_t i = 0; i + 1 < count; ++i)
	{
		GLShaderPass &p = chain[i];
		if (!p.scaleXViewport && !p.scaleYViewport) continue;
		resolveChainSizes(viewportW, viewportH);
		break;
	}
	for (size_t i = 0; i + 1 < count; ++i)
	{
		GLShaderPass &p = chain[i];
		if ((!p.scaleXViewport && !p.scaleYViewport) || (p.targetWidth == p.width && p.targetHeight == p.height))
			continue;
		unsigned oldW = p.targetWidth, oldH = p.targetHeight;
		if (p.texture) glDeleteTextures(1, &p.texture);
		if (p.fbo) pglDeleteFramebuffers(1, &p.fbo);
		p.texture = 0;
		p.fbo = 0;
		p.floatTexture = false;
		if (!createTarget(p, p.width, p.height))
		{
			Log(LOG_ERROR) << "Chain pass " << i << " (\"" << p.file << "\"): viewport-relative target "
				<< p.width << "x" << p.height << " could not be created; chain disabled";
			deleteChain();
			return;
		}
		Log(LOG_INFO) << "Chain pass " << i << " target " << oldW << "x" << oldH
			<< " -> " << p.width << "x" << p.height << " (viewport-relative scale, game area "
			<< viewportW << "x" << viewportH << ")";
	}


	for (size_t i = 0; i < count; ++i)
	{
		GLShaderPass &p = chain[i];
		bool last = (i + 1 == count);
		unsigned ow = last ? viewportW : p.width;
		unsigned oh = last ? viewportH : p.height;

		Log(LOG_DEBUG) << "chain pass " << i << "/" << count << " \"" << p.file << "\" "
			<< pw << "x" << ph << " -> " << ow << "x" << oh << (last ? " screen" : " FBO");

		glUseProgram(p.glprogram);
		glErrorCheck();

		// Pass shaders declare their size uniforms under two conventions:
		// engine-native rubyInputSize/rubyOutputSize/rubyTextureSize, and the
		// bare InputSize/OutputSize/TextureSize used by libretro passes ported
		// without renaming (dptz, mlv4, raa, xbr-hybrid, jinc2-noar). A size
		// uniform that never resolves stays 0.0 and silently degenerates the
		// pass into an identity blit, so every known alias is set here.
		const float inputSize[2]   = { (float)pw, (float)ph };
		const float outputSize[2]  = { (float)ow, (float)oh };
		const float textureSize[2] = { (float)pw, (float)ph };
		const float origSize[2]    = { (float)iwidth, (float)iheight };

		setUniform2f(p.glprogram, "rubyInputSize", inputSize);
		setUniform2f(p.glprogram, "InputSize", inputSize);
		setUniform2f(p.glprogram, "rubyOutputSize", outputSize);
		setUniform2f(p.glprogram, "OutputSize", outputSize);
		setUniform2f(p.glprogram, "rubyTextureSize", textureSize);
		setUniform2f(p.glprogram, "TextureSize", textureSize);

		// libretro's Pass<N>TextureSize / Pass<N>InputSize name the input of
		// pass N (for the final pass that is the previous pass' output, for
		// pass 0 the game frame). crt-hyllian-pass1 measures its scanline grid
		// against Pass1TextureSize, so the index has to be honoured.
		{
			char passName[32];
			snprintf(passName, sizeof(passName), "Pass%dTextureSize", (int)i);
			setUniform2f(p.glprogram, passName, textureSize);
			snprintf(passName, sizeof(passName), "Pass%dInputSize", (int)i);
			setUniform2f(p.glprogram, passName, inputSize);
		}

		// PassPrevNTextureSize / PassPrevNInputSize describe pass i-N:
		// "TextureSize" is that pass' *input* - the size of the texture the
		// PassPrevNTexture sampler is bound to - and "InputSize" its *output*.
		// Looking further back than the start of the chain resolves to the game
		// frame, which is exactly what "inputs: {<sampler>: prevN}" binds there,
		// so a pass that samples PassPrev4Texture in pass 3 gets a size that
		// matches the texture it was handed. xBR-MLv4's last pass does exactly
		// that (its chain declares PassPrev4Texture: source): with one size for
		// every N it worked out the 2x intermediate's size instead of the
		// source's, and its refinement pass then computed sub-texel positions
		// and neighbour offsets on half a texel.
		for (int back = 1; back <= 8; ++back)
		{
			char passName[32];
			int j = (int)i - back;
			float prevTexSize[2], prevInSize[2];
			if (j < 0)
			{
				// before the first pass -> the original game frame
				prevTexSize[0] = prevInSize[0] = origSize[0];
				prevTexSize[1] = prevInSize[1] = origSize[1];
			}
			else
			{
				prevInSize[0] = (float)chain[j].width;
				prevInSize[1] = (float)chain[j].height;
				prevTexSize[0] = (j == 0) ? origSize[0] : (float)chain[j - 1].width;
				prevTexSize[1] = (j == 0) ? origSize[1] : (float)chain[j - 1].height;
			}
			snprintf(passName, sizeof(passName), "PassPrev%dTextureSize", back);
			setUniform2f(p.glprogram, passName, prevTexSize);
			snprintf(passName, sizeof(passName), "PassPrev%dInputSize", back);
			setUniform2f(p.glprogram, passName, prevInSize);
		}

		// The original game frame, for samplers aliased to "Original".
		setUniform2f(p.glprogram, "OrigTextureSize", origSize);
		setUniform2f(p.glprogram, "OrigInputSize", origSize);
		setUniform2f(p.glprogram, "rubyOriginalTextureSize", origSize);
		setUniform2f(p.glprogram, "rubyOriginalInputSize", origSize);

		//default input: previous pass output (or the game frame) on unit 0.
		//The pass's own filter: field decides how THIS pass samples its
		//input (libretro filter_linear semantics), overriding whatever the
		//producer pass or the global smooth flag left on the texture.
		pglActiveTexture(GL_TEXTURE0);
		glBindTexture(GL_TEXTURE_2D, prevTex);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, p.filterLinear ? GL_LINEAR : GL_NEAREST);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, p.filterLinear ? GL_LINEAR : GL_NEAREST);
		if (i == 0)
		{
			// The game frame texture has no wrap mode of its own, so it stays
			// GL_REPEAT, while every ported scaler samples neighbours a texel
			// or two outside the picture: repeating then pulls in the opposite
			// edge and leaves a garbage frame around the image. RetroArch's
			// default shader wrap mode is clamp-to-edge.
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
		}
		setSamplerUnit(p.glprogram, "rubyTexture", 0);
		setSamplerUnit(p.glprogram, "Texture", 0);

		//extra named inputs
		int unit = 0;
		for (size_t k = 0; k < p.inputs.size(); ++k)
		{
			const std::string &name = p.inputs[k].first;
			const std::string &semantic = p.inputs[k].second;
			GLuint tex = 0;
			unsigned srcw = 0, srch = 0;
			if (semantic == "source")
			{
				tex = gltexture;
				srcw = iwidth;
				srch = iheight;
			}
			else if (semantic.length() > 4 && semantic.compare(0, 4, "prev") == 0)
			{
				int back = atoi(semantic.c_str() + 4);
				if (back >= 1)
				{
					int srcIdx = (int)i - back;
					if (srcIdx >= 0 && (size_t)srcIdx < chain.size())
					{
						tex = chain[srcIdx].texture;
						srcw = chain[srcIdx].width;
						srch = chain[srcIdx].height;
					}
					else
					{
						// before the chain start -> the original game frame
						tex = gltexture;
						srcw = iwidth;
						srch = iheight;
					}
				}
			}
			if (tex == 0)
			{
				Log(LOG_ERROR) << "Shader chain pass " << i << ": invalid input \"" << semantic << "\"";
				continue;
			}
			unit++;
			pglActiveTexture(GL_TEXTURE0 + unit);
			glBindTexture(GL_TEXTURE_2D, tex);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, p.filterLinear ? GL_LINEAR : GL_NEAREST);
			glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, p.filterLinear ? GL_LINEAR : GL_NEAREST);
			setSamplerUnit(p.glprogram, name.c_str(), unit);
			// every extra input also gets its size in <name>Size/<name>InputSize
			const float inSize[2] = { (float)srcw, (float)srch };
			setUniform2f(p.glprogram, (name + "Size").c_str(), inSize);
			setUniform2f(p.glprogram, (name + "InputSize").c_str(), inSize);
			Log(LOG_DEBUG) << "chain pass " << i << " input \"" << name << "\" -> " << semantic
				<< " (" << srcw << "x" << srch << ") bound to unit " << unit;
		}

		//static chain textures (lookup tables): shared by every pass, each with
		//the filter its own "<name>_linear" flag asked for at load time
		for (size_t k = 0; k < chainTextures.size(); ++k)
		{
			const GLShaderTexture &t = chainTextures[k];
			++unit;
			pglActiveTexture(GL_TEXTURE0 + unit);
			glBindTexture(GL_TEXTURE_2D, t.texture);
			setSamplerUnit(p.glprogram, t.name.c_str(), unit);
			// same size convention as the extra inputs above
			const float texSize[2] = { (float)t.width, (float)t.height };
			setUniform2f(p.glprogram, (t.name + "Size").c_str(), texSize);
			setUniform2f(p.glprogram, (t.name + "InputSize").c_str(), texSize);
			Log(LOG_DEBUG) << "chain pass " << i << " texture \"" << t.name << "\" -> \"" << t.file
				<< "\" (" << t.width << "x" << t.height << ") bound to unit " << unit;
		}
		glErrorCheck();

		if (!last)
		{
			pglBindFramebuffer(GL_FRAMEBUFFER, p.fbo);
			glErrorCheck();
			glViewport(0, 0, p.width, p.height);
			glMatrixMode(GL_PROJECTION);
			glLoadIdentity();
			glMatrixMode(GL_MODELVIEW);
			glLoadIdentity();



			//fullscreen quad into the FBO. OpenGL FBOs keep row 0 at the
			//bottom (gl_FragCoord.y == 0), while every other texture in this
			//engine is top-down (SDL convention, v == 0 at the top). Sampling
			//V upside-down here stores the pass output top-down in the FBO
			//texture, so every pass reads its input in the same orientation
			//and chains stay upright regardless of the number of passes.
			glBegin(GL_QUADS);
			glTexCoord2f(0.0f, 1.0f); glVertex2i(-1,  1);
			glTexCoord2f(1.0f, 1.0f); glVertex2i( 1,  1);
			glTexCoord2f(1.0f, 0.0f); glVertex2i( 1, -1);
			glTexCoord2f(0.0f, 0.0f); glVertex2i(-1, -1);
			glEnd();
			glErrorCheck();


			prevTex = p.texture;
			pw = p.width;
			ph = p.height;
		}
	}

	pglBindFramebuffer(GL_FRAMEBUFFER, 0);
	pglActiveTexture(GL_TEXTURE0);
	GLint curProg = 0;
	glGetIntegerv(GL_CURRENT_PROGRAM, &curProg);
	Log(LOG_DEBUG) << "chain present: texture " << pw << "x" << ph
		<< " -> screen " << outwidth << "x" << outheight
		<< ", current program " << curProg
		<< ", last pass program " << (count ? chain[count - 1].glprogram : 0);
	present(prevTex, smooth, pw, ph, outwidth, outheight, topBlackBand, bottomBlackBand, leftBlackBand, rightBlackBand);
	glErrorCheck();
}

void OpenGL::init(int w, int h)
{
	//disable unused features
	glDisable(GL_ALPHA_TEST);
	glDisable(GL_BLEND);
	glDisable(GL_DEPTH_TEST);
	glDisable(GL_POLYGON_SMOOTH);
	glDisable(GL_STENCIL_TEST);
	glErrorCheck();

	//enable useful and required features
	glEnable(GL_DITHER);
	glEnable(GL_TEXTURE_2D);
	glErrorCheck();

    //bind shader functions
#ifndef __APPLE__
	glCreateProgram = (PFNGLCREATEPROGRAMPROC)glGetProcAddress("glCreateProgram");
	glDeleteProgram = (PFNGLDELETEPROGRAMPROC)glGetProcAddress("glDeleteProgram");
	glUseProgram = (PFNGLUSEPROGRAMPROC)glGetProcAddress("glUseProgram");
	glIsProgram = (PFNGLISPROGRAMPROC)glGetProcAddress("glIsProgram");
	glIsShader = (PFNGLISSHADERPROC)glGetProcAddress("glIsShader");
	glCreateShader = (PFNGLCREATESHADERPROC)glGetProcAddress("glCreateShader");
	glDeleteShader = (PFNGLDELETESHADERPROC)glGetProcAddress("glDeleteShader");
	glShaderSource = (PFNGLSHADERSOURCEPROC)glGetProcAddress("glShaderSource");
	glCompileShader = (PFNGLCOMPILESHADERPROC)glGetProcAddress("glCompileShader");
	glAttachShader = (PFNGLATTACHSHADERPROC)glGetProcAddress("glAttachShader");
	glDetachShader = (PFNGLDETACHSHADERPROC)glGetProcAddress("glDetachShader");
	glGetAttachedShaders = (PFNGLGETATTACHEDSHADERSPROC)glGetProcAddress("glGetAttachedShaders");
	glGetProgramiv = (PFNGLGETPROGRAMIVPROC)glGetProcAddress("glGetProgramiv");
	glGetProgramInfoLog = (PFNGLGETPROGRAMINFOLOGPROC)glGetProcAddress("glGetProgramInfoLog");
	glGetShaderiv = (PFNGLGETSHADERIVPROC)glGetProcAddress("glGetShaderiv");
	glGetShaderInfoLog = (PFNGLGETSHADERINFOLOGPROC)glGetProcAddress("glGetShaderInfoLog");
	glLinkProgram = (PFNGLLINKPROGRAMPROC)glGetProcAddress("glLinkProgram");
	glGetUniformLocation = (PFNGLGETUNIFORMLOCATIONPROC)glGetProcAddress("glGetUniformLocation");
	glUniform1i = (PFNGLUNIFORM1IPROC)glGetProcAddress("glUniform1i");
	glUniform2fv = (PFNGLUNIFORM2FVPROC)glGetProcAddress("glUniform2fv");
	glUniform4fv = (PFNGLUNIFORM4FVPROC)glGetProcAddress("glUniform4fv");

	shader_support = glCreateProgram && glDeleteProgram && glUseProgram && glCreateShader
	&& glDeleteShader && glShaderSource && glCompileShader && glAttachShader
	&& glDetachShader && glLinkProgram && glGetUniformLocation && glIsProgram && glIsShader
	&& glUniform1i && glUniform2fv && glUniform4fv && glGetAttachedShaders
	&& glGetShaderiv && glGetShaderInfoLog && glGetProgramiv && glGetProgramInfoLog;
#else
	shader_support = true;
#endif

	//bind framebuffer entry points (loaded on every platform; works fine under Cocoa too)
	pglGenFramebuffers = (PFNGLGENFRAMEBUFFERSPROC)glGetProcAddress("glGenFramebuffers");
	pglGenerateMipmap = (PFNGLGENERATEMIPMAPPROC)glGetProcAddress("glGenerateMipmap");
	pglDeleteFramebuffers = (PFNGLDELETEFRAMEBUFFERSPROC)glGetProcAddress("glDeleteFramebuffers");
	pglBindFramebuffer = (PFNGLBINDFRAMEBUFFERPROC)glGetProcAddress("glBindFramebuffer");
	pglFramebufferTexture2D = (PFNGLFRAMEBUFFERTEXTURE2DPROC)glGetProcAddress("glFramebufferTexture2D");
	pglCheckFramebufferStatus = (PFNGLCHECKFRAMEBUFFERSTATUSPROC)glGetProcAddress("glCheckFramebufferStatus");
	pglActiveTexture = (PFNGLACTIVETEXTUREPROC)glGetProcAddress("glActiveTexture");
	fbo_support = shader_support && pglGenFramebuffers && pglDeleteFramebuffers
	&& pglBindFramebuffer && pglFramebufferTexture2D && pglCheckFramebufferStatus && pglActiveTexture;

	// Log the context the driver actually gave us. Multipass passes compiled
	// from "#version 130" need an OpenGL 3.0+ context; the renderer can retry
	// them as GLSL 1.20 (legacy branch) but that only works if the driver
	// accepts the #version 130 constraint at all - so record it up front.
	const GLubyte *glVer = glGetString(GL_VERSION);
	const GLubyte *glSl  = glGetString(GL_SHADING_LANGUAGE_VERSION);
	const GLubyte *glRen = glGetString(GL_RENDERER);
	Log(LOG_INFO) << "OpenGL renderer: " << (glRen ? (const char*)glRen : "unknown");
	Log(LOG_INFO) << "OpenGL version: " << (glVer ? (const char*)glVer : "unknown")
		<< ", GLSL version: " << (glSl ? (const char*)glSl : "unknown");
	Log(LOG_INFO) << "OpenGL capabilities: shaders " << (shader_support ? "yes" : "no")
		<< ", framebuffers (multipass chains) " << (fbo_support ? "yes" : "no");

	glXGetCurrentDisplay = (void* (APIENTRYP)())glGetProcAddress("glXGetCurrentDisplay");
	glXGetCurrentDrawable = (Uint32 (APIENTRYP)())glGetProcAddress("glXGetCurrentDrawable");
	glXSwapIntervalEXT = (void (APIENTRYP)(void*, Uint32, int))glGetProcAddress("glXSwapIntervalEXT");

	wglSwapIntervalEXT = (Uint32 (APIENTRYP)(int))glGetProcAddress("wglSwapIntervalEXT");

	if (shader_support)
	{
		if (glprogram) {
			if (glIsProgram(glprogram))
			{
				glDeleteProgram(glprogram);
				glErrorCheck();
			}
		}
		glprogram = glCreateProgram();
		glErrorCheck();
	}

	//drop any stale multipass chain from a previous display mode
	deleteChain();

	//create surface texture
	resize(w, h);
}

void OpenGL::setVSync(bool sync)
{
	const int interval = sync ? 1 : 0;
	if (glXGetCurrentDisplay && glXGetCurrentDrawable && glXSwapIntervalEXT)
	{
		void *dpy = glXGetCurrentDisplay();
		glErrorCheck();
		Uint32 drawable = glXGetCurrentDrawable();
		glErrorCheck();

		if (drawable) {
			glXSwapIntervalEXT(dpy, drawable, interval);
			glErrorCheck();
			// Log(LOG_INFO) << "Made an attempt to set vsync via GLX.";
		}
	} else if (wglSwapIntervalEXT)
	{
		wglSwapIntervalEXT(interval);
		glErrorCheck();
		// Log(LOG_INFO) << "Made an attempt to set vsync via WGL.";
	}
}

void OpenGL::term()
{
	deleteChain();

	if (gltexture) {
		glDeleteTextures(1, &gltexture);
		glErrorCheck();
		gltexture = 0;
	}

	if (glprogram) {
		glDeleteProgram(glprogram);
		glprogram = 0;
	}

	if (buffer) {
		buffer = 0;
		iwidth = 0;
		iheight = 0;
	}
}

  OpenGL::OpenGL() : gltexture(0), glprogram(0), linear(false), shader_support(false),
                     fbo_support(false),
                     buffer(NULL), iwidth(0), iheight(0),
                     iformat(GL_UNSIGNED_INT_8_8_8_8_REV), // this didn't seem to be set anywhere before...
                     ibpp(32)                              // ...nor this
  { }

  OpenGL::~OpenGL()
	{
		term();
	}

}

#endif
