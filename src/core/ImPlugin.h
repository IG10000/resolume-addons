#pragma once
#include <ffgl/FFGLPluginSDK.h>
#include <ffgl/FFGLLib.h>
#include <ffgl/FFGLLog.h>
#include <ffglex/FFGLScreenQuad.h>
#include <chrono>
#include <map>
#include <string>
#include <vector>
#include "ImDefs.h"
#include "ImSlices.h"
#include "ImStats.h"

// One class runs every IMMINENCE plugin. The family table (generated from the preview) decides whether it is an
// effect, a source or a transition, which styles it offers and which controls each style shows.
class ImPlugin : public CFFGLPlugin
{
public:
	explicit ImPlugin( const ImFamilyDef& family );
	~ImPlugin() override;

	FFResult InitGL( const FFGLViewportStruct* vp ) override;
	FFResult DeInitGL() override;
	FFResult ProcessOpenGL( ProcessOpenGLStruct* pGL ) override;

	FFResult SetFloatParameter( unsigned int index, float value ) override;
	float GetFloatParameter( unsigned int index ) override;
	FFResult SetTextParameter( unsigned int index, const char* value ) override;
	char* GetTextParameter( unsigned int index ) override;
	char* GetParameterDisplay( unsigned int index ) override;

private:
	enum Role
	{
		R_PROGRESS,// transitions: Arena's "Opacity", the crossfade position
		R_STYLE,
		R_STYLE_PARAM,
		R_WORD,
		R_FONT,
		R_BEAT,
		R_MIX,
		R_BACKGROUND,// sources: see-through or black behind the drawing
		R_QUALITY,
		R_UNLOCK,
		R_LAYOUT_MODE,// Equal columns / Arena's output (auto) / From file
		R_LAYOUT_FILE,// a saved Advanced Output preset (.xml)
		R_SLICE,      // one on/off switch per slice (like Arena's Slice In list)
		R_COLOR_H,
		R_COLOR_S,
		R_COLOR_B,
		R_BRAND_H,// brand colour pickers; HostParam.slice = 0 (Main) or 1 (Accent)
		R_BRAND_S,
		R_BRAND_B,
		R_THICK,
		R_GLOWFILL,// colour plugins: let glows spread onto transparent areas
		R_PANEL// IM Pixel Map: LED panel size in pixels, typed as "128 x 128"
	};
	struct HostParam
	{
		Role role;
		int style = -1;
		const ImParamDef* def = nullptr;
		float value = 0.0f;
		std::string text;
		int slice = -1;// R_SLICE: which slice row
	};
	struct Target
	{
		GLuint fbo = 0, tex = 0;
		int w = 0, h = 0;
		GLenum format = 0;
		bool mips = false;
	};
	struct Program
	{
		GLuint id = 0;
		bool failed = false;
		std::map< std::string, GLint > locs;
		GLint Loc( const char* name );
	};
	// Textures of a pass. Styles share them when their passes are the same (same id, size and format): only one style
	// renders per frame, so nine Enhance looks need one set of glow textures, not nine.
	struct SharedTarget
	{
		Target t[ 2 ];
		int cur = 0, prev = 0;
	};
	struct PassState
	{
		Program prog;
		SharedTarget* tgt = nullptr;
	};

	int AddHostParam( HostParam p );
	int StyleIndex() const;
	void UpdateVisibility( bool raise );
	float ShaderValue( const HostParam& p ) const;
	float Quality() const;

	bool EnsureTarget( Target& t, int w, int h, GLenum internalFormat, bool mips, GLenum wrap, bool nearest = false );
	void FreeTarget( Target& t );
	void ClearTarget( Target& t );
	Program* StyleProgram( int style );
	std::vector< PassState >& StylePasses( int style );
	void RunPasses( int style, int workW, int workH );
	GLuint ResolveInput( int style, const char* source );
	void SetCommonUniforms( Program& p, int rw, int rh );
	void ClearPasses();
	void ReportCompileProblem( const char* problem, const char* what, const char* driverLog );
	GLuint Compile( const std::string& fragment, const char* what );
	void CopyInput( const FFGLTextureStruct* in, Target& dst, bool linear );
	void BindStandardTextures( Program& p, GLuint prevTex );
	void UpdateTextTextures( unsigned flags );
	void PushHistory( bool linear );
	void UpdateClock();
	void RebaseClocks();
	void Draw( GLuint program );
	void RestoreState( GLuint hostFbo );
	int LayoutMode() const;
	bool LayoutActive() const;
	void RefreshLayout();
	void UploadLayout();
	void ApplyLayoutNames( bool raise );
	const char** LayoutLabels() const;
	void UploadPixmap( int w, int h );

	const ImFamilyDef& family;
	std::vector< HostParam > params;
	int styleParam = -1, wordParam = -1, fontParam = -1, beatParam = -1, mixParam = -1, qualityParam = -1;
	int backgroundParam = -1;
	int unlockParam = -1, progressParam = -1;
	int layoutModeParam = -1, layoutFileParam = -1, colorParam = -1, brandParam = -1, thickParam = -1, glowFillParam = -1;
	int sliceParam[ imslice::kRows ];
	int panelParam = -1;
	bool needsText = false;

	// GL
	ffglex::FFGLScreenQuad quad;
	GLuint copyProg = 0, copyLinProg = 0, compProg = 0, clearProg = 0;
	std::map< int, Program > stylePrograms;
	std::map< int, std::vector< PassState > > passStates;
	std::map< std::string, SharedTarget > sharedTargets;
	std::map< std::string, GLuint > programCache;// fragment source -> program: identical shaders are compiled once
	GLuint CompileCached( const std::string& fragment, const char* what );
	int inW = 0, inH = 0;// size of the picture Arena hands in (effects and transitions)
	size_t MemoryBytes() const;
	int freshFrames = 0;// frames since this style started, or since Arena paused us: shaders only use pictures newer than this
	std::chrono::steady_clock::time_point lastProcess;
	bool processedOnce = false;
	float frameDT = 1.0f / 60.0f;
	int srcW = 0, srcH = 0;
	Target src, src2, out[ 2 ];
	GLuint histTex = 0, histFbo = 0;
	int histW = 0, histH = 0, histHead = 0, histLayers = 48;
	GLenum histFmt = 0;
	GLuint textTex = 0, glyphTex = 0, dummy2D = 0, dummyArray = 0;
	int cur = 0, lastStyle = -1, lastW = 0, lastH = 0;
	bool srcCleared = false;
	std::string renderedWord;
	int renderedFont = -1;
	bool glyphsReady = false;

	// clock
	std::chrono::steady_clock::time_point startTime, lastFrame;
	double seconds = 0.0;
	double beats = 0.0;
	float lastBarPhase = 0.0f;
	double barCount = 0.0;
	bool testClock  = false;// IMMINENCE_TEST_CLOCK set: clocks start late and never restart (soak test)
	bool testOldWrap = false;// IMMINENCE_TEST_OLDWRAP: restart the clocks like v1.0.9 (soak test proof)
	double testDT   = 0.0;  // IMMINENCE_TEST_DT: fixed frame time for tests
	float fps = 60.0f;
	bool unlockedShown = false;

	// slice layout
	imslice::Layout layout;
	bool layoutLoaded = false;
	std::string layoutPath, layoutStatus, sizeNote;
	long long layoutStamp = 0;
	int layoutModeSeen = -1;
	std::string layoutFileSeen;
	std::chrono::steady_clock::time_point layoutChecked;
	bool layoutDirty = true;
	float packedRound = -1.0f;
	std::vector< bool > packedOn;
	GLuint sliceTex = 0;

	// GPU time of this instance's own drawing, from GL timestamps read a few frames later (nothing ever waits for them).
	// Shown in the Quality control. gpuMs < 0: not measured yet.
	static const int kGpuSlots = 4;
	GLuint gpuQ[ kGpuSlots * 2 ] = { 0 };
	bool gpuPending[ kGpuSlots ] = { false };
	int gpuNext   = 0;
	float gpuMs   = -1.0f;
	void GpuTimerCollect();
	int GpuTimerBegin();
	void GpuTimerEnd( int slot );
	bool memLog = false;// IMMINENCE_MEMLOG set: print the memory this instance holds every frame (tests)

	// pixel map
	GLuint pixTex = 0, fontTex = 0;
	bool fontReady = false, pixDirty = true;
	int pixRows = 0, pixPackedW = -1, pixPackedH = -1;

	// PC stats (IM_F_STATS): readings come from a background thread (ImStats); here they become lines of text in a small
	// table (one texel per character) that the style draws with the letter sheet
	GLuint statTex = 0;
	bool statsAcquired = false;
	imstats::Sample statSample;
	std::string statKey;
	int statCols = 0, statLines = 0;
	double statFrameMs = -1.0;
	bool statHaveFrame = false;
	std::chrono::steady_clock::time_point statLastFrame, statBuilt;
	float SlotValue( int style, int slot ) const;
	void UpdateStats( int style );
};

// Defines the plugin class and the FFGL registration for one family table.
#define IM_DEFINE_PLUGIN( FAMILY )                                                                  \
	class ImFamilyPlugin : public ImPlugin                                                          \
	{                                                                                               \
	public:                                                                                         \
		ImFamilyPlugin() :                                                                          \
			ImPlugin( FAMILY )                                                                      \
		{                                                                                           \
		}                                                                                           \
	};                                                                                              \
	static CFFGLPluginInfo s_imPluginInfo( PluginFactory< ImFamilyPlugin >, FAMILY.id, FAMILY.name, \
										   2, 1, 1, 0,                                              \
										   FAMILY.kind == IM_KIND_EFFECT   ? FF_EFFECT              \
										   : FAMILY.kind == IM_KIND_SOURCE ? FF_SOURCE              \
																		   : FF_MIXER,              \
										   FAMILY.description, "IMMINENCE VJ Pack" );
