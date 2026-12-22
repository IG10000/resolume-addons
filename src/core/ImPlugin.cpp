#include "ImPlugin.h"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cctype>
#include <cstdlib>
#include "ImLicense.h"
#include "ImShaders.h"
#include "ImText.h"
#include <ctime>
#include "generated/prelude.inc"

using namespace ffglex;

namespace
{
const char* kQualityLabels[] = { "High", "Medium", "Low" };
const char* kBackgroundLabels[] = { "See-through", "Black" };
const char* kLayoutLabels[]     = { "Equal columns", "Arena's output", "From file" };
const char* kLayoutLabelsMask[] = { "Whole picture", "Arena's output", "From file" };
const char* kLayoutLabelsMeter[] = { "None", "Arena's output", "From file" };
const char* kDefaultPanel        = "128 x 128";
const int kPixUnit               = 14;// texture units for the pixel map's slice table and letter sheet (14, 15)

// "128 x 128", "128x256", "128*128", "128" ... -> width and height in pixels (2..8192). Anything unreadable: 128 x 128.
void ParsePanel( const std::string& t, float& w, float& h )
{
	std::vector< double > v;
	for( size_t i = 0; i < t.size() && v.size() < 2; )
	{
		if( std::isdigit( (unsigned char)t[ i ] ) || ( t[ i ] == '.' && i + 1 < t.size() && std::isdigit( (unsigned char)t[ i + 1 ] ) ) )
		{
			char* end = nullptr;
			v.push_back( std::strtod( t.c_str() + i, &end ) );
			i = (size_t)( end - t.c_str() );
		}
		else
			++i;
	}
	w = v.empty() ? 128.0f : (float)v[ 0 ];
	h = v.size() < 2 ? w : (float)v[ 1 ];
	w = std::max( 2.0f, std::min( 8192.0f, w ) );
	h = std::max( 2.0f, std::min( 8192.0f, h ) );
}
const float kQualityScale[]  = { 1.0f, 0.75f, 0.5f };
const char* kDefaultWord     = "IMMINENCE";
const int kHistFrames        = 48;// default history depth (IM Time and others); a family can ask for fewer
const int kMaxUnits          = 16;
const int kInputUnit         = 8;// first texture unit for pass outputs
const int kStatCols          = 128;// IM PC Stats: characters per line and lines in its text table
const int kStatRows          = 12;
}// namespace

GLint ImPlugin::Program::Loc( const char* name )
{
	auto it = locs.find( name );
	if( it != locs.end() )
		return it->second;
	GLint l       = glGetUniformLocation( id, name );
	locs[ name ] = l;
	return l;
}

// Arena's colour picker (hue, saturation, brightness, all 0..1) to RGB.
static void HsbToRgb( float h, float sat, float v, float* rgb )
{
	for( int c = 0; c < 3; ++c )
	{
		float k  = std::fmod( h * 6.0f + ( c == 0 ? 0.0f : c == 1 ? 4.0f : 2.0f ), 6.0f );
		float hc = std::max( 0.0f, std::min( 1.0f, std::fabs( k - 3.0f ) - 1.0f ) );
		rgb[ c ] = v * ( 1.0f - sat + sat * hc );
	}
}

ImPlugin::ImPlugin( const ImFamilyDef& fam ) :
	CFFGLPlugin( false ),
	family( fam )
{
	startTime = lastFrame = std::chrono::steady_clock::now();
	// Test hook (tools/host/soak.py): start the clocks as if the show had been running for hours, step them by a fixed
	// frame time, and never restart them. Unused in Arena.
	if( const char* tc = std::getenv( "IMMINENCE_TEST_CLOCK" ) )
	{
		double s0 = 0.0, bars0 = 0.0;
		if( std::sscanf( tc, "%lf,%lf", &s0, &bars0 ) >= 1 )
		{
			seconds   = s0;
			barCount  = bars0;
			beats     = bars0 * 4.0;
			testClock = true;
		}
	}
	// IMMINENCE_TEST_OLDWRAP: the clocks restart every hour / 4096 beats like v1.0.9, so the soak test can show it
	// would have caught that.
	testOldWrap = std::getenv( "IMMINENCE_TEST_OLDWRAP" ) != nullptr;
	memLog      = std::getenv( "IMMINENCE_MEMLOG" ) != nullptr;
	if( const char* td = std::getenv( "IMMINENCE_TEST_DT" ) )
		testDT = std::atof( td );
	for( int k = 0; k < imslice::kRows; ++k )
		sliceParam[ k ] = -1;
	histLayers = family.historyFrames > 0 ? family.historyFrames : kHistFrames;

	switch( family.kind )
	{
	case IM_KIND_EFFECT:
		SetMinInputs( 1 );
		SetMaxInputs( 1 );
		break;
	case IM_KIND_SOURCE:
		SetMinInputs( 0 );
		SetMaxInputs( 0 );
		break;
	case IM_KIND_MIXER:
		SetMinInputs( 2 );
		SetMaxInputs( 2 );
		break;
	}

	for( int s = 0; s < family.numStyles; ++s )
		if( family.styles[ s ].flags & IM_TEXT )
			needsText = true;

	if( family.kind == IM_KIND_MIXER )
		progressParam = AddHostParam( { R_PROGRESS } );
	if( family.numStyles > 1 )
		styleParam = AddHostParam( { R_STYLE } );
	for( int s = 0; s < family.numStyles; ++s )
		for( int p = 0; p < family.styles[ s ].numParams; ++p )
		{
			HostParam hp;
			hp.role  = R_STYLE_PARAM;
			hp.style = s;
			hp.def   = &family.styles[ s ].params[ p ];
			AddHostParam( hp );
		}
	if( needsText )
	{
		wordParam = AddHostParam( { R_WORD } );
		fontParam = AddHostParam( { R_FONT } );
	}
	if( family.features & IM_F_PIXMAP )
		panelParam = AddHostParam( { R_PANEL } );
	if( family.features & ( IM_F_SLICES | IM_F_MASK | IM_F_METER | IM_F_PIXMAP ) )
	{
		layoutModeParam = AddHostParam( { R_LAYOUT_MODE } );
		layoutFileParam = AddHostParam( { R_LAYOUT_FILE } );
		for( int k = 0; k < imslice::kRows && !( family.features & IM_F_PIXMAP ); ++k )
		{
			HostParam hp;
			hp.role          = R_SLICE;
			hp.slice         = k;
			sliceParam[ k ] = AddHostParam( hp );
		}
	}
	if( family.features & IM_F_COLOR )
	{
		colorParam = AddHostParam( { R_COLOR_H } );
		AddHostParam( { R_COLOR_S } );
		AddHostParam( { R_COLOR_B } );
	}
	if( family.features & IM_F_BRAND )
		for( int k = 0; k < 2; ++k )
			for( Role r : { R_BRAND_H, R_BRAND_S, R_BRAND_B } )
			{
				HostParam hp;
				hp.role  = r;
				hp.slice = k;
				int idx  = AddHostParam( hp );
				if( k == 0 && r == R_BRAND_H )
					brandParam = idx;
			}
	if( family.features & IM_F_THICK )
		thickParam = AddHostParam( { R_THICK } );
	if( family.kind != IM_KIND_MIXER && !( family.features & ( IM_F_PIXMAP | IM_F_STATS ) ) )
		beatParam = AddHostParam( { R_BEAT } );
	if( family.kind == IM_KIND_EFFECT )
		mixParam = AddHostParam( { R_MIX } );
	if( family.features & IM_F_KEEPALPHA )
		glowFillParam = AddHostParam( { R_GLOWFILL } );
	if( family.kind == IM_KIND_SOURCE )
		backgroundParam = AddHostParam( { R_BACKGROUND } );
	qualityParam = AddHostParam( { R_QUALITY } );
	unlockParam  = AddHostParam( { R_UNLOCK } );

	UpdateVisibility( false );
}

ImPlugin::~ImPlugin()
{
	// if Arena never stopped this instance properly, still let go of the stats readings
	if( statsAcquired )
	{
		imstats::Release();
		statsAcquired = false;
	}
}

int ImPlugin::AddHostParam( HostParam p )
{
	unsigned int i = (unsigned int)params.size();
	switch( p.role )
	{
	case R_PROGRESS:
		// Arena drives the parameter called "Opacity" with the transition / crossfader position.
		SetParamInfo( i, "Opacity", FF_TYPE_STANDARD, 0.0f );
		p.value = 0.0f;
		break;
	case R_STYLE:
		SetOptionParamInfo( i, "Style", (unsigned int)family.numStyles, 0.0f );
		for( int s = 0; s < family.numStyles; ++s )
			SetParamElementInfo( i, (unsigned int)s, family.styles[ s ].label, (float)s );
		p.value = 0.0f;
		break;
	case R_STYLE_PARAM:
	{
		const ImStyleDef& st = family.styles[ p.style ];
		std::string name     = family.numStyles > 1 ? std::string( st.label ) + " - " + p.def->label : std::string( p.def->label );
		switch( p.def->kind )
		{
		case IM_SLIDER:
			SetParamInfo( i, name.c_str(), FF_TYPE_STANDARD, p.def->defaultValue );
			break;
		case IM_TOGGLE:
			SetParamInfo( i, name.c_str(), FF_TYPE_BOOLEAN, p.def->defaultValue > 0.5f );
			break;
		case IM_OPTION:
			SetOptionParamInfo( i, name.c_str(), (unsigned int)p.def->numOptions, p.def->defaultValue );
			for( int k = 0; k < p.def->numOptions; ++k )
				SetParamElementInfo( i, (unsigned int)k, p.def->optionLabels[ k ], (float)k );
			break;
		}
		p.value = p.def->defaultValue;
		if( family.numStyles > 1 )
			SetParamDisplayName( i, p.def->label, false );
		SetParamGroup( i, "Look" );
		break;
	}
	case R_WORD:
		p.text = kDefaultWord;
		SetParamInfo( i, "Word", FF_TYPE_TEXT, kDefaultWord );
		SetParamGroup( i, "Text" );
		break;
	case R_FONT:
	{
		int n           = 0;
		const auto* fts = imtext::FontChoices( &n );
		SetOptionParamInfo( i, "Font", (unsigned int)n, 0.0f );
		for( int k = 0; k < n; ++k )
			SetParamElementInfo( i, (unsigned int)k, fts[ k ].label, (float)k );
		SetParamGroup( i, "Text" );
		p.value = 0.0f;
		break;
	}
	case R_BEAT:
		SetParamInfo( i, "Beat punch", FF_TYPE_STANDARD, 1.0f );
		SetParamGroup( i, "Output" );
		p.value = 1.0f;
		break;
	case R_MIX:
		SetParamInfo( i, "Mix", FF_TYPE_STANDARD, 1.0f );
		SetParamGroup( i, "Output" );
		p.value = 1.0f;
		break;
	case R_BACKGROUND:
		// the pixel map is a test picture: black around the slices unless asked otherwise
		p.value = ( family.features & IM_F_PIXMAP ) ? 1.0f : 0.0f;
		SetOptionParamInfo( i, "Background", 2, p.value );
		for( int k = 0; k < 2; ++k )
			SetParamElementInfo( i, (unsigned int)k, kBackgroundLabels[ k ], (float)k );
		SetParamGroup( i, "Output" );
		break;
	case R_PANEL:
		p.text = kDefaultPanel;
		SetParamInfo( i, "Panel size (pixels)", FF_TYPE_TEXT, kDefaultPanel );
		SetParamGroup( i, "Look" );
		break;
	case R_QUALITY:
		SetOptionParamInfo( i, "Quality", 3, 0.0f );
		for( int k = 0; k < 3; ++k )
			SetParamElementInfo( i, (unsigned int)k, kQualityLabels[ k ], (float)k );
		SetParamGroup( i, "Output" );
		p.value = 0.0f;
		break;
	case R_UNLOCK:
		SetParamInfo( i, "Unlock code", FF_TYPE_TEXT, "" );
		SetParamGroup( i, "Licence" );
		break;
	case R_LAYOUT_MODE:
	{
		const char** labels = LayoutLabels();
		p.value             = ( family.features & ( IM_F_SLICES | IM_F_METER | IM_F_PIXMAP ) ) ? 1.0f : 0.0f;
		SetOptionParamInfo( i, "Slice layout", 3, p.value );
		for( int k = 0; k < 3; ++k )
			SetParamElementInfo( i, (unsigned int)k, labels[ k ], (float)k );
		SetParamGroup( i, "Slices" );
		break;
	}
	case R_LAYOUT_FILE:
		SetFileParamInfo( i, "Layout file", { "xml" }, "" );
		SetParamGroup( i, "Slices" );
		break;
	case R_SLICE:
	{
		std::string name = "Slice " + std::to_string( p.slice + 1 );
		SetParamInfo( i, name.c_str(), FF_TYPE_BOOLEAN, true );
		SetParamGroup( i, "Slices" );
		p.value = 1.0f;
		break;
	}
	case R_COLOR_H:
		SetParamInfo( i, "Hue", FF_TYPE_HUE, 0.0f );
		p.value = 0.0f;
		break;
	case R_COLOR_S:
		SetParamInfo( i, "Saturation", FF_TYPE_SATURATION, 0.0f );
		p.value = 0.0f;
		break;
	case R_COLOR_B:
		SetParamInfo( i, "Brightness", FF_TYPE_BRIGHTNESS, 1.0f );
		p.value = 1.0f;
		break;
	case R_BRAND_H:
	case R_BRAND_S:
	case R_BRAND_B:
	{
		// Main: a cola red, Accent: white. Arena shows each Hue/Saturation/Brightness trio as one colour picker.
		static const float kDef[ 2 ][ 3 ] = { { 0.991f, 0.91f, 0.84f }, { 0.0f, 0.0f, 1.0f } };
		const char* who = p.slice == 0 ? "Main colour" : "Accent colour";
		int c           = p.role == R_BRAND_H ? 0 : p.role == R_BRAND_S ? 1 : 2;
		std::string name = std::string( who ) + ( c == 0 ? "" : c == 1 ? " sat" : " bright" );
		FFUInt32 type    = c == 0 ? FF_TYPE_HUE : c == 1 ? FF_TYPE_SATURATION : FF_TYPE_BRIGHTNESS;
		p.value          = kDef[ p.slice ][ c ];
		SetParamInfo( i, name.c_str(), type, p.value );
		SetParamGroup( i, "Brand colours" );
		break;
	}
	case R_THICK:
		SetParamInfo( i, "Thickness", FF_TYPE_STANDARD, 0.5f );
		p.value = 0.5f;
		break;
	case R_GLOWFILL:
		SetParamInfo( i, "Glow fills transparent areas", FF_TYPE_BOOLEAN, false );
		SetParamGroup( i, "Output" );
		p.value = 0.0f;
		break;
	}
	params.push_back( p );
	return (int)i;
}

const char** ImPlugin::LayoutLabels() const
{
	if( family.features & IM_F_SLICES )
		return kLayoutLabels;
	if( family.features & IM_F_METER )
		return kLayoutLabelsMeter;
	return kLayoutLabelsMask;
}

int ImPlugin::StyleIndex() const
{
	if( styleParam < 0 )
		return 0;
	int s = (int)std::lround( params[ styleParam ].value );
	return std::max( 0, std::min( family.numStyles - 1, s ) );
}

void ImPlugin::UpdateVisibility( bool raise )
{
	int style      = StyleIndex();
	bool styleText = ( family.styles[ style ].flags & IM_TEXT ) != 0;
	for( size_t i = 0; i < params.size(); ++i )
	{
		const HostParam& p = params[ i ];
		bool visible       = true;
		if( p.role == R_STYLE_PARAM )
			visible = p.style == style && !( p.def->layoutRole == IM_LR_COLUMNS && LayoutActive() );
		else if( p.role == R_WORD || p.role == R_FONT )
			visible = styleText;
		else if( p.role == R_LAYOUT_FILE )
			visible = LayoutMode() == 2;
		else if( p.role == R_SLICE )
			visible = LayoutActive() && p.slice < (int)layout.slices.size();
		// IM Pixel Map is always drawn at full size (every LED pixel counts), so its Quality choice changes nothing;
		// the control is still shown because it reads out the size, memory and GPU time.
		SetParamVisibility( (unsigned int)i, visible, raise );
	}
}

float ImPlugin::ShaderValue( const HostParam& p ) const
{
	switch( p.def->kind )
	{
	case IM_TOGGLE:
		return p.value > 0.5f ? 1.0f : 0.0f;
	case IM_OPTION:
	{
		int k = std::max( 0, std::min( p.def->numOptions - 1, (int)std::lround( p.value ) ) );
		return p.def->optionValues[ k ];
	}
	default:
		return p.value;
	}
}

float ImPlugin::Quality() const
{
	int q = (int)std::lround( params[ qualityParam ].value );
	return kQualityScale[ std::max( 0, std::min( 2, q ) ) ];
}

FFResult ImPlugin::SetFloatParameter( unsigned int index, float value )
{
	if( index >= params.size() )
		return FF_FAIL;
	HostParam& p = params[ index ];
	switch( p.role )
	{
	case R_WORD:
	case R_UNLOCK:
	case R_PANEL:
		return FF_FAIL;
	case R_STYLE:
	{
		int before = StyleIndex();
		p.value    = std::round( value );
		if( StyleIndex() != before )
			UpdateVisibility( true );
		break;
	}
	case R_FONT:
	case R_QUALITY:
	case R_BACKGROUND:
		p.value = std::round( value );
		break;
	case R_LAYOUT_MODE:
	case R_LAYOUT_FILE:
		p.value = std::round( value );
		break;
	case R_STYLE_PARAM:
		p.value = p.def->kind == IM_OPTION ? std::round( value ) : value;
		break;
	default:
		p.value = value;
		break;
	}
	return FF_SUCCESS;
}

float ImPlugin::GetFloatParameter( unsigned int index )
{
	if( index >= params.size() )
		return 0.0f;
	return params[ index ].value;
}

FFResult ImPlugin::SetTextParameter( unsigned int index, const char* value )
{
	if( index >= params.size() )
		return FF_FAIL;
	HostParam& p = params[ index ];
	if( p.role != R_WORD && p.role != R_UNLOCK && p.role != R_LAYOUT_FILE && p.role != R_PANEL )
		return FF_FAIL;
	p.text = value ? value : "";
	if( p.role == R_UNLOCK && !p.text.empty() )
		imlic::TryUnlock( p.text );
	return FF_SUCCESS;
}

char* ImPlugin::GetTextParameter( unsigned int index )
{
	if( index >= params.size() )
		return (char*)FF_FAIL;
	HostParam& p = params[ index ];
	if( p.role != R_WORD && p.role != R_UNLOCK && p.role != R_LAYOUT_FILE && p.role != R_PANEL )
		return (char*)FF_FAIL;
	return const_cast< char* >( p.text.c_str() );
}

char* ImPlugin::GetParameterDisplay( unsigned int index )
{
	static char buf[ 128 ];
	if( index >= params.size() )
		return (char*)FF_FAIL;
	const HostParam& p = params[ index ];
	switch( p.role )
	{
	case R_STYLE:
		std::snprintf( buf, sizeof( buf ), "%s", family.styles[ StyleIndex() ].label );
		break;
	case R_FONT:
	{
		int n           = 0;
		const auto* fts = imtext::FontChoices( &n );
		int k           = std::max( 0, std::min( n - 1, (int)std::lround( p.value ) ) );
		std::snprintf( buf, sizeof( buf ), "%s", fts[ k ].label );
		break;
	}
	case R_QUALITY:
	{
		// Also shows what Arena hands this plugin (the input picture, for effects and transitions), the size it renders
		// to, and the graphics memory this instance holds. Use it to check what a clip effect receives.
		// The last part is the graphics card's time for this instance's own drawing, averaged over the last frames.
		const char* q = ( family.features & ( IM_F_PIXMAP | IM_F_STATS ) ) ? "Full size"
														  : kQualityLabels[ std::max( 0, std::min( 2, (int)std::lround( p.value ) ) ) ];
		int mb        = (int)( ( MemoryBytes() + ( 1u << 19 ) ) >> 20 );
		char gpu[ 32 ] = "";
		if( gpuMs >= 0.0f )
			std::snprintf( gpu, sizeof( gpu ), ", GPU %.1f ms", gpuMs );
		if( currentViewport.width > 0 && inW > 0 )
			std::snprintf( buf, sizeof( buf ), "%s - in %dx%d, out %ux%u, %d MB%s", q, inW, inH, (unsigned)currentViewport.width, (unsigned)currentViewport.height, mb, gpu );
		else if( currentViewport.width > 0 )
			std::snprintf( buf, sizeof( buf ), "%s - out %ux%u, %d MB%s", q, (unsigned)currentViewport.width, (unsigned)currentViewport.height, mb, gpu );
		else
			std::snprintf( buf, sizeof( buf ), "%s", q );
		break;
	}
	case R_BACKGROUND:
		std::snprintf( buf, sizeof( buf ), "%s", kBackgroundLabels[ std::max( 0, std::min( 1, (int)std::lround( p.value ) ) ) ] );
		break;
	case R_WORD:
	case R_UNLOCK:
	case R_LAYOUT_FILE:
	case R_PANEL:
		// text and file controls show their text, as the FFGL SDK does by default (this used to hand Arena the
		// number FF_FAIL where it expects the address of some text)
		return const_cast< char* >( p.text.c_str() );
	case R_LAYOUT_MODE:
	{
		const char** labels = LayoutLabels();
		std::snprintf( buf, sizeof( buf ), "%s", labels[ std::max( 0, std::min( 2, (int)std::lround( p.value ) ) ) ] );
		break;
	}
	case R_SLICE:
	case R_GLOWFILL:
		std::snprintf( buf, sizeof( buf ), "%s", p.value > 0.5f ? "On" : "Off" );
		break;
	case R_STYLE_PARAM:
		if( p.def->kind == IM_OPTION )
		{
			int k = std::max( 0, std::min( p.def->numOptions - 1, (int)std::lround( p.value ) ) );
			std::snprintf( buf, sizeof( buf ), "%s", p.def->optionLabels[ k ] );
			break;
		}
		if( p.def->kind == IM_TOGGLE )
		{
			std::snprintf( buf, sizeof( buf ), "%s", p.value > 0.5f ? "On" : "Off" );
			break;
		}
		// fall through
	default:
		std::snprintf( buf, sizeof( buf ), "%d%%", (int)std::lround( p.value * 100.0f ) );
		break;
	}
	return buf;
}

// ------------------------------------------------------------------------------------------------ slice layout

int ImPlugin::LayoutMode() const
{
	if( layoutModeParam < 0 )
		return 0;
	return std::max( 0, std::min( 2, (int)std::lround( params[ layoutModeParam ].value ) ) );
}

bool ImPlugin::LayoutActive() const
{
	return LayoutMode() > 0 && layoutLoaded && !layout.slices.empty();
}

void ImPlugin::ApplyLayoutNames( bool raise )
{
	for( int k = 0; k < imslice::kRows; ++k )
	{
		if( sliceParam[ k ] < 0 )
			continue;
		std::string name = LayoutActive() && k < (int)layout.slices.size() ? layout.slices[ k ].name : "Slice " + std::to_string( k + 1 );
		SetParamDisplayName( (unsigned int)sliceParam[ k ], name, raise );
	}
	if( layoutModeParam >= 0 )
	{
		std::string label = "Slice layout";
		if( !layoutStatus.empty() )
			label += ": " + layoutStatus;
		if( !sizeNote.empty() && LayoutActive() )
			label += " - " + sizeNote;
		if( label.size() > 110 )
			label = label.substr( 0, 107 ) + "...";
		SetParamDisplayName( (unsigned int)layoutModeParam, label, raise );
	}
}

// Finds and (re)loads the layout. Checks the files every few seconds, so saving the preset again in Arena updates the
// plugin by itself.
void ImPlugin::RefreshLayout()
{
	if( layoutModeParam < 0 )
		return;
	int mode         = LayoutMode();
	std::string file = mode == 2 && layoutFileParam >= 0 ? params[ layoutFileParam ].text : std::string();
	auto now         = std::chrono::steady_clock::now();
	bool changed     = mode != layoutModeSeen || file != layoutFileSeen;
	if( !changed && now - layoutChecked < std::chrono::milliseconds( 2500 ) )
		return;
	layoutChecked  = now;
	layoutModeSeen = mode;
	layoutFileSeen = file;
	std::string path = mode == 1 ? imslice::FindArenaLayout() : file;
	long long stamp  = imslice::FileStamp( path );
	if( !changed && path == layoutPath && stamp == layoutStamp )
		return;
	layoutPath   = path;
	layoutStamp  = stamp;
	layoutLoaded = false;
	layoutStatus.clear();
	if( mode > 0 )
	{
		std::string err;
		imslice::Layout l;
		if( !path.empty() && imslice::LoadLayoutFile( path, l, err ) )
		{
			layout       = std::move( l );
			layoutLoaded = true;
			layoutStatus = layout.name + " (" + std::to_string( layout.slices.size() ) + " slices)";
		}
		else if( path.empty() )
			layoutStatus = mode == 1 ? "no saved layout found" : "choose a file";
		else
			layoutStatus = err;
	}
	layoutDirty = true;
	pixDirty    = true;
	ApplyLayoutNames( true );
	UpdateVisibility( true );
}

// IM Pixel Map: the table of every slice (or of the whole picture when no layout is loaded), packed again whenever the
// layout or the picture size changes.
void ImPlugin::UploadPixmap( int w, int h )
{
	if( !pixTex || !( family.features & IM_F_PIXMAP ) )
		return;
	if( !pixDirty && w == pixPackedW && h == pixPackedH )
		return;
	std::vector< float > data;
	pixRows = imslice::PackPixmap( LayoutActive() ? &layout : nullptr, w, h, data );
	glBindTexture( GL_TEXTURE_2D, pixTex );
	glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, imslice::kPixW, imslice::kPixRows, GL_RGBA, GL_FLOAT, data.data() );
	glBindTexture( GL_TEXTURE_2D, 0 );
	pixDirty   = false;
	pixPackedW = w;
	pixPackedH = h;
}

void ImPlugin::UploadLayout()
{
	if( !sliceTex || !LayoutActive() )
		return;
	float round = 0.0f;
	int style   = StyleIndex();
	for( const HostParam& p : params )
		if( p.role == R_STYLE_PARAM && p.style == style && p.def->layoutRole == IM_LR_ROUND )
			round = p.value;
	std::vector< bool > on( layout.slices.size(), true );
	for( size_t k = 0; k < on.size() && k < (size_t)imslice::kRows; ++k )
		on[ k ] = sliceParam[ k ] < 0 || params[ sliceParam[ k ] ].value > 0.5f;
	if( !layoutDirty && std::fabs( round - packedRound ) < 1e-4f && on == packedOn )
		return;
	std::vector< float > data;
	imslice::Pack( layout, on, round, data );
	glBindTexture( GL_TEXTURE_2D, sliceTex );
	glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, imslice::kTexW, imslice::kRows, GL_RGBA, GL_FLOAT, data.data() );
	glBindTexture( GL_TEXTURE_2D, 0 );
	packedRound = round;
	packedOn    = on;
	layoutDirty = false;
}

// ------------------------------------------------------------------------------------------------ GL helpers

GLuint ImPlugin::Compile( const std::string& fragment, const char* what )
{
	auto compileStage = [ & ]( GLenum type, const char* text ) -> GLuint {
		GLuint s = glCreateShader( type );
		glShaderSource( s, 1, &text, nullptr );
		glCompileShader( s );
		GLint ok = 0;
		glGetShaderiv( s, GL_COMPILE_STATUS, &ok );
		if( !ok )
		{
			char log[ 2048 ] = { 0 };
			glGetShaderInfoLog( s, sizeof( log ) - 1, nullptr, log );
			FFGLLog::LogToHost( ( std::string( "IMMINENCE: shader failed (" ) + what + "): " + log ).c_str() );
			glDeleteShader( s );
			return 0;
		}
		return s;
	};
	GLuint vs = compileStage( GL_VERTEX_SHADER, kImVertex );
	GLuint fs = compileStage( GL_FRAGMENT_SHADER, fragment.c_str() );
	if( !vs || !fs )
	{
		if( vs )
			glDeleteShader( vs );
		if( fs )
			glDeleteShader( fs );
		return 0;
	}
	GLuint prog = glCreateProgram();
	glAttachShader( prog, vs );
	glAttachShader( prog, fs );
	glLinkProgram( prog );
	glDeleteShader( vs );
	glDeleteShader( fs );
	GLint ok = 0;
	glGetProgramiv( prog, GL_LINK_STATUS, &ok );
	if( !ok )
	{
		char log[ 2048 ] = { 0 };
		glGetProgramInfoLog( prog, sizeof( log ) - 1, nullptr, log );
		FFGLLog::LogToHost( ( std::string( "IMMINENCE: link failed (" ) + what + "): " + log ).c_str() );
		glDeleteProgram( prog );
		return 0;
	}
	return prog;
}

bool ImPlugin::EnsureTarget( Target& t, int w, int h, GLenum internalFormat, bool mips, GLenum wrap, bool nearest )
{
	if( t.tex && t.w == w && t.h == h && t.format == internalFormat )
		return false;
	FreeTarget( t );
	t.w      = w;
	t.h      = h;
	t.format = internalFormat;
	t.mips   = mips;
	glGenTextures( 1, &t.tex );
	glBindTexture( GL_TEXTURE_2D, t.tex );
	GLenum type = internalFormat == GL_RGBA16F ? GL_HALF_FLOAT : internalFormat == GL_RGBA32F ? GL_FLOAT : GL_UNSIGNED_BYTE;
	glTexImage2D( GL_TEXTURE_2D, 0, internalFormat, w, h, 0, GL_RGBA, type, nullptr );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, nearest ? GL_NEAREST : mips ? GL_LINEAR_MIPMAP_LINEAR : GL_LINEAR );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, nearest ? GL_NEAREST : GL_LINEAR );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, wrap );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, wrap );
	if( mips )
		glGenerateMipmap( GL_TEXTURE_2D );
	glBindTexture( GL_TEXTURE_2D, 0 );
	glGenFramebuffers( 1, &t.fbo );
	glBindFramebuffer( GL_FRAMEBUFFER, t.fbo );
	glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t.tex, 0 );
	ClearTarget( t );
	return true;
}

void ImPlugin::FreeTarget( Target& t )
{
	if( t.fbo )
		glDeleteFramebuffers( 1, &t.fbo );
	if( t.tex )
		glDeleteTextures( 1, &t.tex );
	t = Target();
}

void ImPlugin::ClearTarget( Target& t )
{
	if( !t.fbo )
		return;
	glBindFramebuffer( GL_FRAMEBUFFER, t.fbo );
	glClearColor( 0.0f, 0.0f, 0.0f, 0.0f );
	glClear( GL_COLOR_BUFFER_BIT );
}

void ImPlugin::Draw( GLuint program )
{
	glUseProgram( program );
	quad.Draw();
}

void ImPlugin::CopyInput( const FFGLTextureStruct* in, Target& dst, bool linear )
{
	GLuint prog = linear && copyLinProg ? copyLinProg : copyProg;
	glBindFramebuffer( GL_FRAMEBUFFER, dst.fbo );
	glViewport( 0, 0, dst.w, dst.h );
	glUseProgram( prog );
	glActiveTexture( GL_TEXTURE0 );
	glBindTexture( GL_TEXTURE_2D, in->Handle );
	FFGLTexCoords m = GetMaxGLTexCoords( *in );
	glUniform1i( glGetUniformLocation( prog, "uIn" ), 0 );
	glUniform2f( glGetUniformLocation( prog, "uMaxUV" ), m.s, m.t );
	quad.Draw();
	glBindTexture( GL_TEXTURE_2D, 0 );
}

ImPlugin::Program* ImPlugin::StyleProgram( int style )
{
	Program& p = stylePrograms[ style ];
	if( p.id || p.failed )
		return &p;
	std::string fs;
	for( const char* const* c = kImPrelude; *c; ++c )
		fs += *c;
	const ImStyleDef& sd = family.styles[ style ];
	for( int k = 0; k < sd.numInputs; ++k )
		fs += std::string( "uniform sampler2D " ) + sd.inputNames[ k ] + ";\n";
	for( const char* const* c = sd.source; *c; ++c )
		fs += *c;
	fs += kImMain;
	std::string what = std::string( family.name ) + " / " + family.styles[ style ].label;
	p.id             = CompileCached( fs, what.c_str() );
	p.failed         = p.id == 0;
	return &p;
}

void ImPlugin::BindStandardTextures( Program& p, GLuint prevTex )
{
	struct Bind
	{
		const char* name;
		GLenum target;
		GLuint tex;
	} binds[] = {
		{ "uSrc", GL_TEXTURE_2D, src.tex },
		{ "uPrev", GL_TEXTURE_2D, prevTex ? prevTex : dummy2D },
		{ "uText", GL_TEXTURE_2D, textTex ? textTex : dummy2D },
		{ "uClip", GL_TEXTURE_2D, dummy2D },
		{ "uHist", GL_TEXTURE_2D_ARRAY, histTex ? histTex : dummyArray },
		{ "uGlyph", GL_TEXTURE_2D, glyphTex ? glyphTex : dummy2D },
		{ "uSrc2", GL_TEXTURE_2D, src2.tex ? src2.tex : dummy2D },
		{ "uSlices", GL_TEXTURE_2D, sliceTex ? sliceTex : dummy2D },
	};
	for( int u = 0; u < (int)( sizeof( binds ) / sizeof( binds[ 0 ] ) ); ++u )
	{
		glActiveTexture( GL_TEXTURE0 + u );
		glBindTexture( binds[ u ].target, binds[ u ].tex );
		glUniform1i( p.Loc( binds[ u ].name ), u );
	}
	if( family.features & IM_F_PIXMAP )
	{
		glActiveTexture( GL_TEXTURE0 + kPixUnit );
		glBindTexture( GL_TEXTURE_2D, pixTex ? pixTex : dummy2D );
		glUniform1i( p.Loc( "uPix" ), kPixUnit );
		glActiveTexture( GL_TEXTURE0 + kPixUnit + 1 );
		glBindTexture( GL_TEXTURE_2D, fontTex ? fontTex : dummy2D );
		glUniform1i( p.Loc( "uFont" ), kPixUnit + 1 );
	}
	if( family.features & IM_F_STATS )
	{
		glActiveTexture( GL_TEXTURE0 + kPixUnit );
		glBindTexture( GL_TEXTURE_2D, statTex ? statTex : dummy2D );
		glUniform1i( p.Loc( "uStat" ), kPixUnit );
		glActiveTexture( GL_TEXTURE0 + kPixUnit + 1 );
		glBindTexture( GL_TEXTURE_2D, fontTex ? fontTex : dummy2D );
		glUniform1i( p.Loc( "uFont" ), kPixUnit + 1 );
	}
	glActiveTexture( GL_TEXTURE0 );
}

std::vector< ImPlugin::PassState >& ImPlugin::StylePasses( int style )
{
	auto it = passStates.find( style );
	if( it != passStates.end() )
		return it->second;
	const ImStyleDef& sd = family.styles[ style ];
	std::vector< PassState >& v = passStates[ style ];
	v.resize( (size_t)sd.numPasses );
	for( int i = 0; i < sd.numPasses; ++i )
	{
		const ImPassDef& pd = sd.passes[ i ];
		std::string fs;
		for( const char* const* c = kImPrelude; *c; ++c )
			fs += *c;
		for( int k = 0; k < pd.numInputs; ++k )
			fs += std::string( "uniform sampler2D " ) + pd.inputNames[ k ] + ";\n";
		for( const char* const* c = pd.source; *c; ++c )
			fs += *c;
		fs += kImPassMain;
		std::string what  = std::string( family.name ) + " / " + sd.label + " / pass " + pd.id;
		v[ i ].prog.id     = CompileCached( fs, what.c_str() );
		v[ i ].prog.failed = v[ i ].prog.id == 0;
		std::string key    = std::string( pd.id ) + "|" + std::to_string( (int)pd.size ) + "|" + std::to_string( pd.a ) + "|" +
						  std::to_string( pd.b ) + "|" + ( pd.f32 ? "f32" : "f16" ) + ( pd.mips ? "|mips" : "" ) + ( pd.feedback ? "|fb" : "" );
		v[ i ].tgt = &sharedTargets[ key ];
	}
	return v;
}

GLuint ImPlugin::CompileCached( const std::string& fragment, const char* what )
{
	auto it = programCache.find( fragment );
	if( it != programCache.end() )
		return it->second;
	GLuint id                = Compile( fragment, what );
	programCache[ fragment ] = id;
	return id;
}

// Every texture this instance holds (shown in the Quality control, and logged by the test host).
size_t ImPlugin::MemoryBytes() const
{
	auto bpp = []( GLenum f ) -> size_t { return f == GL_RGBA32F ? 16 : f == GL_RGBA16F ? 8 : 4; };
	auto tex = [ & ]( const Target& t ) -> size_t {
		if( !t.tex )
			return 0;
		size_t b = (size_t)t.w * t.h * bpp( t.format );
		return t.mips ? b * 4 / 3 : b;
	};
	size_t total = tex( src ) + tex( src2 ) + tex( out[ 0 ] ) + tex( out[ 1 ] );
	for( const auto& kv : sharedTargets )
		total += tex( kv.second.t[ 0 ] ) + tex( kv.second.t[ 1 ] );
	if( histTex )
		total += (size_t)histW * histH * histLayers * ( histFmt == GL_RGBA16F ? 8 : 4 );
	return total;
}

void ImPlugin::WarmUp( int W, int H )
{
	W = std::max( 8, W );
	H = std::max( 8, H );
	bool linear = ( family.features & IM_F_LINEAR ) != 0;
	float q     = Quality();
	int IW = std::max( 8, (int)std::lround( W * q ) ), IH = std::max( 8, (int)std::lround( H * q ) );
	bool full = linear || ( family.features & ( IM_F_PIXMAP | IM_F_STATS ) );
	int RW = full ? W : IW, RH = full ? H : IH;
	GLint prevFbo = 0;
	glGetIntegerv( GL_FRAMEBUFFER_BINDING, &prevFbo );
	EnsureTarget( src, RW, RH, linear ? GL_RGBA16F : GL_RGBA8, true, GL_MIRRORED_REPEAT );
	EnsureTarget( out[ 0 ], RW, RH, GL_RGBA16F, false, GL_CLAMP_TO_EDGE );
	srcW = RW;
	srcH = RH;
	UploadPixmap( RW, RH );
	// the history buffer too, so the first switch to a style with trails does not allocate 48 frames mid-show, and
	// every style is drawn with the real texture formats it will see
	for( int s = 0; s < family.numStyles; ++s )
		if( family.styles[ s ].flags & IM_HISTORY )
		{
			PushHistory( linear );
			break;
		}
	for( int s = 0; s < family.numStyles; ++s )
	{
		Program* prg = StyleProgram( s );
		StylePasses( s );
		if( family.styles[ s ].numPasses > 0 )
			RunPasses( s, IW, IH );
		if( prg && prg->id )
		{
			glBindFramebuffer( GL_FRAMEBUFFER, out[ 0 ].fbo );
			glViewport( 0, 0, RW, RH );
			glUseProgram( prg->id );
			if( family.styles[ s ].flags & IM_FEEDBACK )
				EnsureTarget( out[ 1 ], RW, RH, GL_RGBA16F, false, GL_CLAMP_TO_EDGE );
			BindStandardTextures( *prg, ( family.styles[ s ].flags & IM_FEEDBACK ) ? out[ 1 ].tex : dummy2D );
			const ImStyleDef& sd = family.styles[ s ];
			for( int k = 0; k < sd.numInputs; ++k )
			{
				glActiveTexture( GL_TEXTURE0 + kInputUnit + k );
				glBindTexture( GL_TEXTURE_2D, ResolveInput( s, sd.inputSources[ k ] ) );
				glUniform1i( prg->Loc( sd.inputNames[ k ] ), kInputUnit + k );
			}
			glActiveTexture( GL_TEXTURE0 );
			SetCommonUniforms( *prg, RW, RH );
			quad.Draw();
		}
	}
	ClearTarget( out[ 0 ] );
	ClearPasses();
	freshFrames = 0;
	RestoreState( (GLuint)prevFbo );
}

void ImPlugin::ClearPasses()
{
	for( auto& kv : sharedTargets )
	{
		ClearTarget( kv.second.t[ 0 ] );
		ClearTarget( kv.second.t[ 1 ] );
	}
}

GLuint ImPlugin::ResolveInput( int style, const char* source )
{
	std::string s = source;
	if( s == "src" )
		return src.tex;
	bool prev = s.size() > 5 && s.compare( s.size() - 5, 5, "@prev" ) == 0;
	if( prev )
		s = s.substr( 0, s.size() - 5 );
	const ImStyleDef& sd       = family.styles[ style ];
	std::vector< PassState >& v = StylePasses( style );
	for( int i = 0; i < sd.numPasses; ++i )
		if( s == sd.passes[ i ].id )
		{
			SharedTarget& st = *v[ (size_t)i ].tgt;
			GLuint t         = st.t[ prev ? st.prev : st.cur ].tex;
			return t ? t : dummy2D;
		}
	return dummy2D;
}

// Everything a shader can read that is the same for every pass of a frame.
void ImPlugin::SetCommonUniforms( Program& p, int rw, int rh )
{
	int style = StyleIndex();
	float pv[ 16 ] = { 0 };
	for( const HostParam& hp : params )
		if( hp.role == R_STYLE_PARAM && hp.style == style && hp.def->slot >= 0 && hp.def->slot < 16 )
			pv[ hp.def->slot ] = ShaderValue( hp );
	static const char* slotNames[ 16 ] = { "uP0", "uP1", "uP2", "uP3", "uP4", "uP5", "uP6", "uP7", "uP8", "uP9", "uP10", "uP11", "uP12", "uP13", "uP14", "uP15" };
	for( int k = 0; k < 16; ++k )
		glUniform1f( p.Loc( slotNames[ k ] ), pv[ k ] );
	float tempo = bpm > 1.0f ? bpm : 120.0f;
	glUniform2f( p.Loc( "uRes" ), (float)rw, (float)rh );
	glUniform2f( p.Loc( "uSrcRes" ), (float)srcW, (float)srcH );
	// Both clocks run on without ever wrapping, so motion never jumps in a long show. They only restart at a moment the
	// picture starts fresh anyway (RebaseClocks), which keeps the float values small and precise.
	glUniform1f( p.Loc( "uTime" ), (float)( testOldWrap ? std::fmod( seconds, 3600.0 ) : seconds ) );
	glUniform1f( p.Loc( "uBeats" ), (float)( testOldWrap ? std::fmod( beats, 4096.0 ) : beats ) );
	// the same time in two exact parts (a multiple of 1024 s, and the rest) for motion that must stay precise for hours
	double hi = std::floor( seconds / 1024.0 ) * 1024.0;
	glUniform1f( p.Loc( "uTimeHi" ), (float)hi );
	glUniform1f( p.Loc( "uTimeLo" ), (float)( seconds - hi ) );
	glUniform1f( p.Loc( "uBeat" ), (float)( beats - std::floor( beats ) ) );
	glUniform1f( p.Loc( "uClipAspect" ), 16.0f / 9.0f );
	glUniform1f( p.Loc( "uBeatAmt" ), beatParam >= 0 ? params[ beatParam ].value : 1.0f );
	glUniform1f( p.Loc( "uProgress" ), progressParam >= 0 ? params[ progressParam ].value : 0.0f );
	glUniform1f( p.Loc( "uHead" ), (float)histHead );
	glUniform1f( p.Loc( "uFPB" ), fps * 60.0f / tempo );
	glUniform1f( p.Loc( "uDT" ), std::max( frameDT, 1e-3f ) );
	glUniform1f( p.Loc( "uFresh" ), (float)freshFrames );
	glUniform1f( p.Loc( "uHN" ), (float)histLayers );

	// slices, colour and thickness
	bool active = LayoutActive();
	float refH  = (float)srcH;
	if( active && layout.H > 0 )
	{
		std::vector< float > hs;
		for( size_t k = 0; k < layout.slices.size() && k < (size_t)imslice::kRows; ++k )
		{
			if( sliceParam[ k ] >= 0 && params[ sliceParam[ k ] ].value < 0.5f )
				continue;
			const auto& xy = layout.slices[ k ].xy;
			double lo = 1e30, hi = -1e30;
			for( size_t j = 1; j < xy.size(); j += 2 )
			{
				lo = std::min( lo, xy[ j ] );
				hi = std::max( hi, xy[ j ] );
			}
			hs.push_back( (float)( ( hi - lo ) / layout.H * srcH ) );
		}
		if( !hs.empty() )
		{
			std::sort( hs.begin(), hs.end() );
			refH = std::max( 32.0f, hs[ hs.size() / 2 ] );
		}
	}
	glUniform1f( p.Loc( "uRefH" ), refH );
	glUniform1f( p.Loc( "uLayout" ), active ? 1.0f : 0.0f );
	glUniform1f( p.Loc( "uSliceN" ), active ? (float)layout.slices.size() : 0.0f );
	glUniform1f( p.Loc( "uSliceMask" ), active && ( family.features & IM_F_MASK ) ? 1.0f : 0.0f );
	if( family.features & IM_F_PIXMAP )
	{
		float pw = 128.0f, ph = 128.0f;
		if( panelParam >= 0 )
			ParsePanel( params[ panelParam ].text, pw, ph );
		glUniform1f( p.Loc( "uPixN" ), (float)pixRows );
		glUniform2f( p.Loc( "uPanel" ), pw, ph );
		glUniform2f( p.Loc( "uPixComp" ), active ? (float)layout.W : (float)srcW, active ? (float)layout.H : (float)srcH );
	}
	if( family.features & IM_F_STATS )
		glUniform2f( p.Loc( "uStatN" ), (float)statCols, (float)statLines );
	glUniform1f( p.Loc( "uThickLog" ), thickParam >= 0 ? ( params[ thickParam ].value - 0.5f ) * 3.0f : 0.0f );
	float tint[ 3 ] = { 1.0f, 1.0f, 1.0f };
	if( colorParam >= 0 )
	{
		HsbToRgb( params[ colorParam ].value, params[ colorParam + 1 ].value, params[ colorParam + 2 ].value, tint );
	}
	glUniform3f( p.Loc( "uTintInv" ), 1.0f - tint[ 0 ], 1.0f - tint[ 1 ], 1.0f - tint[ 2 ] );
	if( brandParam >= 0 )
		for( int k = 0; k < 2; ++k )
		{
			float rgb[ 3 ];
			HsbToRgb( params[ brandParam + 3 * k ].value, params[ brandParam + 3 * k + 1 ].value, params[ brandParam + 3 * k + 2 ].value, rgb );
			glUniform3f( p.Loc( k == 0 ? "uBrandA" : "uBrandB" ), rgb[ 0 ], rgb[ 1 ], rgb[ 2 ] );
		}
}

// Runs the style's passes in order. Sizes: 1/n of the working size (Quality) or fixed. Feedback passes keep last frame.
void ImPlugin::RunPasses( int style, int workW, int workH )
{
	const ImStyleDef& sd       = family.styles[ style ];
	std::vector< PassState >& v = StylePasses( style );
	for( int i = 0; i < sd.numPasses; ++i )
	{
		const ImPassDef& pd = sd.passes[ i ];
		SharedTarget& st    = *v[ (size_t)i ].tgt;
		int w               = pd.size == IM_PS_DIV ? std::max( 1, ( workW + pd.a - 1 ) / pd.a ) : pd.a;
		int h               = pd.size == IM_PS_DIV ? std::max( 1, ( workH + pd.a - 1 ) / pd.a ) : pd.b;
		GLenum fmt          = pd.f32 ? GL_RGBA32F : GL_RGBA16F;
		bool fresh          = EnsureTarget( st.t[ 0 ], w, h, fmt, pd.mips, GL_CLAMP_TO_EDGE, pd.f32 );
		if( pd.feedback )
			fresh |= EnsureTarget( st.t[ 1 ], w, h, fmt, pd.mips, GL_CLAMP_TO_EDGE, pd.f32 );
		if( fresh )
			st.cur = 0;
		st.prev = st.cur;
	}
	for( int i = 0; i < sd.numPasses; ++i )
	{
		const ImPassDef& pd = sd.passes[ i ];
		PassState& ps       = v[ (size_t)i ];
		SharedTarget& st    = *ps.tgt;
		int write           = pd.feedback ? 1 - st.prev : 0;
		Target& t           = st.t[ write ];
		glBindFramebuffer( GL_FRAMEBUFFER, t.fbo );
		glViewport( 0, 0, t.w, t.h );
		if( !ps.prog.id )
		{
			glClearColor( 0, 0, 0, 0 );
			glClear( GL_COLOR_BUFFER_BIT );
			st.cur = write;
			continue;
		}
		glUseProgram( ps.prog.id );
		BindStandardTextures( ps.prog, 0 );
		for( int k = 0; k < pd.numInputs; ++k )
		{
			glActiveTexture( GL_TEXTURE0 + kInputUnit + k );
			glBindTexture( GL_TEXTURE_2D, ResolveInput( style, pd.inputSources[ k ] ) );
			glUniform1i( ps.prog.Loc( pd.inputNames[ k ] ), kInputUnit + k );
		}
		glActiveTexture( GL_TEXTURE0 );
		SetCommonUniforms( ps.prog, t.w, t.h );
		quad.Draw();
		st.cur = write;
		if( pd.mips )
		{
			glBindTexture( GL_TEXTURE_2D, t.tex );
			glGenerateMipmap( GL_TEXTURE_2D );
			glBindTexture( GL_TEXTURE_2D, 0 );
		}
	}
}

void ImPlugin::UpdateTextTextures( unsigned flags )
{
	glPixelStorei( GL_UNPACK_ALIGNMENT, 1 );
	if( flags & IM_TEXT )
	{
		std::string word = wordParam >= 0 ? params[ wordParam ].text : kDefaultWord;
		int font         = fontParam >= 0 ? (int)std::lround( params[ fontParam ].value ) : 0;
		if( !textTex || word != renderedWord || font != renderedFont )
		{
			std::vector< unsigned char > img;
			imtext::RenderWord( word, font, img );
			if( !textTex )
				glGenTextures( 1, &textTex );
			glBindTexture( GL_TEXTURE_2D, textTex );
			glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, imtext::kWordW, imtext::kWordH, 0, GL_RED, GL_UNSIGNED_BYTE, img.data() );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT );
			glGenerateMipmap( GL_TEXTURE_2D );
			glBindTexture( GL_TEXTURE_2D, 0 );
			renderedWord = word;
			renderedFont = font;
		}
	}
	if( ( flags & IM_GLYPH ) && !glyphsReady )
	{
		std::vector< unsigned char > img;
		imtext::RenderGlyphAtlas( img );
		if( !glyphTex )
			glGenTextures( 1, &glyphTex );
		glBindTexture( GL_TEXTURE_2D, glyphTex );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, imtext::kGlyphW, imtext::kGlyphH, 0, GL_RED, GL_UNSIGNED_BYTE, img.data() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glBindTexture( GL_TEXTURE_2D, 0 );
		glyphsReady = true;
	}
	if( ( flags & IM_FONT ) && !fontReady )
	{
		std::vector< unsigned char > img;
		imtext::RenderFontAtlas( img );
		if( !fontTex )
			glGenTextures( 1, &fontTex );
		glBindTexture( GL_TEXTURE_2D, fontTex );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, imtext::kFontW, imtext::kFontW, 0, GL_RED, GL_UNSIGNED_BYTE, img.data() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glGenerateMipmap( GL_TEXTURE_2D );
		glBindTexture( GL_TEXTURE_2D, 0 );
		fontReady = true;
	}
	glPixelStorei( GL_UNPACK_ALIGNMENT, 4 );
}

void ImPlugin::PushHistory( bool linear )
{
	int w = std::min( src.w, 768 );
	int h = std::max( 2, (int)std::lround( (double)w * src.h / std::max( 1, src.w ) ) );
	GLenum hf = linear ? GL_RGBA16F : GL_RGBA8;
	if( !histTex || w != histW || h != histH || hf != histFmt )
	{
		histFmt = hf;
		if( histTex )
			glDeleteTextures( 1, &histTex );
		glGenTextures( 1, &histTex );
		glBindTexture( GL_TEXTURE_2D_ARRAY, histTex );
		glTexImage3D( GL_TEXTURE_2D_ARRAY, 0, hf, w, h, histLayers, 0, GL_RGBA, hf == GL_RGBA16F ? GL_HALF_FLOAT : GL_UNSIGNED_BYTE, nullptr );
		glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glBindTexture( GL_TEXTURE_2D_ARRAY, 0 );
		if( !histFbo )
			glGenFramebuffers( 1, &histFbo );
		glBindFramebuffer( GL_FRAMEBUFFER, histFbo );
		for( int l = 0; l < histLayers; ++l )
		{
			glFramebufferTextureLayer( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, histTex, 0, l );
			glClearColor( 0, 0, 0, 0 );
			glClear( GL_COLOR_BUFFER_BIT );
		}
		histW    = w;
		histH    = h;
		histHead = 0;
	}
	histHead = ( histHead + 1 ) % histLayers;
	glBindFramebuffer( GL_READ_FRAMEBUFFER, src.fbo );
	glBindFramebuffer( GL_DRAW_FRAMEBUFFER, histFbo );
	glFramebufferTextureLayer( GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, histTex, 0, histHead );
	glBlitFramebuffer( 0, 0, src.w, src.h, 0, 0, histW, histH, GL_COLOR_BUFFER_BIT, GL_LINEAR );
}

void ImPlugin::UpdateClock()
{
	auto now  = std::chrono::steady_clock::now();
	double dt = std::chrono::duration< double >( now - lastFrame ).count();
	lastFrame = now;
	dt        = std::max( 0.0, std::min( 0.25, dt ) );
	if( testDT > 0.0 )
		dt = testDT;
	frameDT   = (float)dt;
	seconds += dt;
	if( dt > 1e-4 )
		fps += ( (float)std::min( 240.0, 1.0 / dt ) - fps ) * 0.05f;

	// Follow Arena's beat: count bars from the bar phase it sends. If it stops sending, keep time from the BPM.
	float tempo = bpm > 1.0f ? bpm : 120.0f;
	if( barPhase + 0.5f < lastBarPhase )
		barCount += 1.0;
	bool phaseMoved = std::fabs( barPhase - lastBarPhase ) > 1e-6f;
	lastBarPhase    = barPhase;
	if( phaseMoved )
		beats = barCount * 4.0 + barPhase * 4.0;
	else
		beats += dt * tempo / 60.0;
}

// Called only when the picture starts fresh (new style, new size, or back after being off), so nobody can see the
// clocks restart. Time drops back below an hour; the beat count drops by whole blocks of 1024 bars, so the bar and
// every beat cycle up to 4096 beats stay in step with Arena.
void ImPlugin::RebaseClocks()
{
	if( testClock )
		return;
	if( seconds >= 3600.0 )
		seconds = std::fmod( seconds, 3600.0 );
	if( barCount >= 1024.0 )
	{
		double k = std::floor( barCount / 1024.0 ) * 1024.0;
		barCount -= k;
		beats -= k * 4.0;
	}
}

void ImPlugin::RestoreState( GLuint hostFbo )
{
	for( int u = 0; u < kMaxUnits; ++u )
	{
		glActiveTexture( GL_TEXTURE0 + u );
		glBindTexture( GL_TEXTURE_2D, 0 );
		glBindTexture( GL_TEXTURE_2D_ARRAY, 0 );
	}
	glActiveTexture( GL_TEXTURE0 );
	glUseProgram( 0 );
	glBindFramebuffer( GL_FRAMEBUFFER, hostFbo );
}

// ------------------------------------------------------------------------------------------------ lifecycle

FFResult ImPlugin::InitGL( const FFGLViewportStruct* vp )
{
	if( !quad.Initialise() )
		return FF_FAIL;
	copyProg  = Compile( kImCopy, "copy" );
	copyLinProg = Compile( kImCopyLin, "copy linear" );
	compProg  = Compile( kImComposite, "composite" );
	clearProg = Compile( kImClear, "clear" );
	if( !copyProg || !compProg || !clearProg )
	{
		DeInitGL();
		return FF_FAIL;
	}
	// 1x1 stand-ins so every sampler always has a texture of the right type bound
	const unsigned char black[ 4 ] = { 0, 0, 0, 0 };
	glGenTextures( 1, &dummy2D );
	glBindTexture( GL_TEXTURE_2D, dummy2D );
	glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, 1, 1, 0, GL_RGBA, GL_UNSIGNED_BYTE, black );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
	glBindTexture( GL_TEXTURE_2D, 0 );
	glGenTextures( 1, &dummyArray );
	glBindTexture( GL_TEXTURE_2D_ARRAY, dummyArray );
	glTexImage3D( GL_TEXTURE_2D_ARRAY, 0, GL_RGBA8, 1, 1, 1, 0, GL_RGBA, GL_UNSIGNED_BYTE, black );
	glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
	glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
	glBindTexture( GL_TEXTURE_2D_ARRAY, 0 );
	std::vector< float > zeros( (size_t)imslice::kTexW * imslice::kRows * 4, 0.0f );
	glGenTextures( 1, &sliceTex );
	glBindTexture( GL_TEXTURE_2D, sliceTex );
	glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA32F, imslice::kTexW, imslice::kRows, 0, GL_RGBA, GL_FLOAT, zeros.data() );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
	glBindTexture( GL_TEXTURE_2D, 0 );
	layoutDirty = true;
	if( family.features & IM_F_PIXMAP )
	{
		std::vector< float > pz( (size_t)imslice::kPixW * imslice::kPixRows * 4, 0.0f );
		glGenTextures( 1, &pixTex );
		glBindTexture( GL_TEXTURE_2D, pixTex );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA32F, imslice::kPixW, imslice::kPixRows, 0, GL_RGBA, GL_FLOAT, pz.data() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glBindTexture( GL_TEXTURE_2D, 0 );
		pixDirty   = true;
		pixPackedW = pixPackedH = -1;
		UpdateTextTextures( IM_FONT );
	}
	if( family.features & IM_F_STATS )
	{
		std::vector< unsigned char > blank( (size_t)kStatCols * kStatRows * 4, 0 );
		glGenTextures( 1, &statTex );
		glBindTexture( GL_TEXTURE_2D, statTex );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, kStatCols, kStatRows, 0, GL_RGBA, GL_UNSIGNED_BYTE, blank.data() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glBindTexture( GL_TEXTURE_2D, 0 );
		statKey.clear();
		UpdateTextTextures( IM_FONT );
		if( !statsAcquired )
		{
			imstats::Acquire();
			statsAcquired = true;
		}
	}
	glGenQueries( kGpuSlots * 2, gpuQ );
	for( bool& b : gpuPending )
		b = false;
	gpuMs = -1.0f;
	// Compile every style and pass now, when the plugin loads, and draw each one once into its own targets: drivers
	// finish preparing a shader on its first real draw, so this is what makes a style switch in the show instant.
	WarmUp( vp ? (int)vp->width : 0, vp ? (int)vp->height : 0 );
	return CFFGLPlugin::InitGL( vp );
}

FFResult ImPlugin::DeInitGL()
{
	for( auto& kv : programCache )
		if( kv.second )
			glDeleteProgram( kv.second );
	programCache.clear();
	stylePrograms.clear();
	passStates.clear();
	for( auto& kv : sharedTargets )
	{
		FreeTarget( kv.second.t[ 0 ] );
		FreeTarget( kv.second.t[ 1 ] );
	}
	sharedTargets.clear();
	for( GLuint* p : { &copyProg, &copyLinProg, &compProg, &clearProg } )
		if( *p )
		{
			glDeleteProgram( *p );
			*p = 0;
		}
	FreeTarget( src );
	FreeTarget( src2 );
	FreeTarget( out[ 0 ] );
	FreeTarget( out[ 1 ] );
	fontReady = false;
	glyphsReady = false;
	renderedFont = -1;
	if( statsAcquired )
	{
		imstats::Release();
		statsAcquired = false;
	}
	for( GLuint* t : { &histTex, &textTex, &glyphTex, &dummy2D, &dummyArray, &sliceTex, &pixTex, &fontTex, &statTex } )
		if( *t )
		{
			glDeleteTextures( 1, t );
			*t = 0;
		}
	if( histFbo )
	{
		glDeleteFramebuffers( 1, &histFbo );
		histFbo = 0;
	}
	if( gpuQ[ 0 ] )
		glDeleteQueries( kGpuSlots * 2, gpuQ );
	for( GLuint& q : gpuQ )
		q = 0;
	for( bool& b : gpuPending )
		b = false;
	quad.Release();
	return FF_SUCCESS;
}

// ------------------------------------------------------------------------------------------------ GPU time
// Two GL timestamps around this instance's drawing each frame. Results are read only once the graphics card has them
// (a few frames later), so measuring never makes Arena wait. Timestamps rather than a GL_TIME_ELAPSED query, because
// Arena may have its own elapsed-time query running and those cannot be nested.

void ImPlugin::GpuTimerCollect()
{
	if( !gpuQ[ 0 ] )
		return;
	for( int k = 0; k < kGpuSlots; ++k )
	{
		if( !gpuPending[ k ] )
			continue;
		GLint ready = 0;
		glGetQueryObjectiv( gpuQ[ 2 * k + 1 ], GL_QUERY_RESULT_AVAILABLE, &ready );
		if( !ready )
			continue;
		GLuint64 t0 = 0, t1 = 0;
		glGetQueryObjectui64v( gpuQ[ 2 * k ], GL_QUERY_RESULT, &t0 );
		glGetQueryObjectui64v( gpuQ[ 2 * k + 1 ], GL_QUERY_RESULT, &t1 );
		gpuPending[ k ] = false;
		if( t1 < t0 )
			continue;
		float ms = (float)( (double)( t1 - t0 ) * 1e-6 );
		if( ms > 1000.0f )
			continue;
		gpuMs = gpuMs < 0.0f ? ms : gpuMs + ( ms - gpuMs ) * 0.1f;// smoothed over the last frames
	}
}

int ImPlugin::GpuTimerBegin()
{
	if( !gpuQ[ 0 ] )
		return -1;
	for( int n = 0; n < kGpuSlots; ++n )
	{
		int k   = ( gpuNext + n ) % kGpuSlots;
		if( gpuPending[ k ] )
			continue;
		gpuNext = ( k + 1 ) % kGpuSlots;
		glQueryCounter( gpuQ[ 2 * k ], GL_TIMESTAMP );
		return k;
	}
	return -1;// every slot still waits for the card: skip measuring this frame
}

void ImPlugin::GpuTimerEnd( int slot )
{
	if( slot < 0 || !gpuQ[ 0 ] )
		return;
	glQueryCounter( gpuQ[ 2 * slot + 1 ], GL_TIMESTAMP );
	gpuPending[ slot ] = true;
}

// ------------------------------------------------------------------------------------------------ render

FFResult ImPlugin::ProcessOpenGL( ProcessOpenGLStruct* pGL )
{
	const FFGLTextureStruct* inA = nullptr;
	const FFGLTextureStruct* inB = nullptr;
	if( family.kind == IM_KIND_EFFECT )
	{
		if( pGL->numInputTextures < 1 || !pGL->inputTextures[ 0 ] )
			return FF_FAIL;
		inA = pGL->inputTextures[ 0 ];
	}
	else if( family.kind == IM_KIND_MIXER )
	{
		if( pGL->numInputTextures < 2 || !pGL->inputTextures[ 0 ] || !pGL->inputTextures[ 1 ] )
			return FF_FAIL;
		inA = pGL->inputTextures[ 0 ];
		inB = pGL->inputTextures[ 1 ];
	}

	if( inA )
	{
		inW = (int)inA->Width;
		inH = (int)inA->Height;
	}
	GpuTimerCollect();
	int gpuSlot = GpuTimerBegin();
	UpdateClock();
	RefreshLayout();
	UploadLayout();
	bool locked = !imlic::IsUnlocked();
	if( !locked && !unlockedShown )
	{
		SetParamDisplayName( (unsigned int)unlockParam, "Unlocked", true );
		unlockedShown = true;
	}

	int W = std::max( 1, (int)currentViewport.width );
	int H = std::max( 1, (int)currentViewport.height );
	float q = Quality();
	int IW  = std::max( 8, (int)std::lround( W * q ) );
	int IH  = std::max( 8, (int)std::lround( H * q ) );
	// Color Engine / Enhance: the input is converted to linear light in a 16-bit texture and the style itself always
	// runs at full size (sharpness is never lost); Quality only makes their helper passes smaller.
	bool linear = ( family.features & IM_F_LINEAR ) != 0;
	bool full   = linear || ( family.features & ( IM_F_PIXMAP | IM_F_STATS ) );
	int RW      = full ? W : IW;
	int RH      = full ? H : IH;

	int style            = StyleIndex();
	const ImStyleDef& sd = family.styles[ style ];
	unsigned flags       = sd.flags;

	// a slice preset made for another canvas is reported in the Slice layout label
	if( layoutModeParam >= 0 )
	{
		std::string note;
		if( LayoutActive() && layout.W > 0 && layout.H > 0 )
		{
			double ar = ( layout.W / layout.H ) / ( (double)W / H );
			if( std::fabs( ar - 1.0 ) > 0.01 )
				note = "size mismatch: preset " + std::to_string( (int)layout.W ) + "x" + std::to_string( (int)layout.H ) + ", picture " +
					   std::to_string( W ) + "x" + std::to_string( H );
		}
		if( note != sizeNote )
		{
			sizeNote = note;
			ApplyLayoutNames( true );
		}
	}

	GLboolean wasBlend   = glIsEnabled( GL_BLEND );
	GLboolean wasScissor = glIsEnabled( GL_SCISSOR_TEST );
	GLboolean wasDepth   = glIsEnabled( GL_DEPTH_TEST );
	glDisable( GL_BLEND );
	glDisable( GL_SCISSOR_TEST );
	glDisable( GL_DEPTH_TEST );

	bool resized = EnsureTarget( src, RW, RH, linear ? GL_RGBA16F : GL_RGBA8, true, GL_MIRRORED_REPEAT );
	if( family.kind == IM_KIND_MIXER || ( flags & IM_SECOND ) )
		resized |= EnsureTarget( src2, RW, RH, GL_RGBA8, true, GL_MIRRORED_REPEAT );
	resized |= EnsureTarget( out[ 0 ], RW, RH, GL_RGBA16F, false, GL_CLAMP_TO_EDGE );
	if( flags & IM_FEEDBACK )
		resized |= EnsureTarget( out[ 1 ], RW, RH, GL_RGBA16F, false, GL_CLAMP_TO_EDGE );
	srcW = RW;
	srcH = RH;
	UploadPixmap( RW, RH );

	// Start fresh when the style changes, the size changes, or Arena did not call us for a while (the effect was
	// bypassed or its clip stopped): no trail, feedback or meter state from before is reused.
	auto now   = std::chrono::steady_clock::now();
	bool gap   = processedOnce && std::chrono::duration< double >( now - lastProcess ).count() > 1.0;
	lastProcess   = now;
	processedOnce = true;
	if( resized || style != lastStyle || gap )
	{
		ClearTarget( out[ 0 ] );
		ClearTarget( out[ 1 ] );
		ClearPasses();
		srcCleared  = false;
		freshFrames = 0;
		RebaseClocks();
	}
	lastStyle = style;

	// 1. inputs, copied into our own textures so the styles can blur them with mipmaps
	bool srcChanged = true;
	if( family.kind == IM_KIND_SOURCE )
	{
		// a source has no input: its picture is cleared once and never changes, so its mipmaps are made only then
		// (before, the full-size texture was mipmapped again every frame for nothing)
		srcChanged = !srcCleared;
		if( !srcCleared )
			ClearTarget( src );
		srcCleared = true;
	}
	else
		CopyInput( inA, src, linear );
	if( inB )
		CopyInput( inB, src2, false );
	glBindTexture( GL_TEXTURE_2D, src.tex );
	if( srcChanged )
		glGenerateMipmap( GL_TEXTURE_2D );
	if( inB )
	{
		glBindTexture( GL_TEXTURE_2D, src2.tex );
		glGenerateMipmap( GL_TEXTURE_2D );
	}
	glBindTexture( GL_TEXTURE_2D, 0 );
	if( flags & IM_HISTORY )
		PushHistory( linear );
	if( flags & ( IM_TEXT | IM_GLYPH | IM_FONT ) )
		UpdateTextTextures( flags );
	if( family.features & IM_F_STATS )
		UpdateStats( style );

	// 2. the style's passes, then the style itself
	if( sd.numPasses > 0 )
		RunPasses( style, IW, IH );
	int write    = ( flags & IM_FEEDBACK ) ? cur : 0;
	int read     = 1 - cur;
	Program* prg = StyleProgram( style );
	glBindFramebuffer( GL_FRAMEBUFFER, out[ write ].fbo );
	glViewport( 0, 0, RW, RH );
	if( prg && prg->id )
	{
		glUseProgram( prg->id );
		BindStandardTextures( *prg, ( flags & IM_FEEDBACK ) ? out[ read ].tex : dummy2D );
		for( int k = 0; k < sd.numInputs; ++k )
		{
			glActiveTexture( GL_TEXTURE0 + kInputUnit + k );
			glBindTexture( GL_TEXTURE_2D, ResolveInput( style, sd.inputSources[ k ] ) );
			glUniform1i( prg->Loc( sd.inputNames[ k ] ), kInputUnit + k );
		}
		glActiveTexture( GL_TEXTURE0 );
		SetCommonUniforms( *prg, RW, RH );
		quad.Draw();
	}
	else
	{
		// style failed to compile: pass the input through untouched rather than going black
		glUseProgram( copyProg );
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, inB && progressParam >= 0 && params[ progressParam ].value > 0.5f ? inB->Handle : inA ? inA->Handle : dummy2D );
		glUniform1i( glGetUniformLocation( copyProg, "uIn" ), 0 );
		FFGLTexCoords m = inA ? GetMaxGLTexCoords( *inA ) : FFGLTexCoords{ 1.0f, 1.0f };
		glUniform2f( glGetUniformLocation( copyProg, "uMaxUV" ), m.s, m.t );
		quad.Draw();
	}
	if( flags & IM_FEEDBACK )
		cur = 1 - cur;
	++freshFrames;

	// 3. composite into Arena's framebuffer: mix with the original, alpha, watermark
	glBindFramebuffer( GL_FRAMEBUFFER, pGL->HostFBO );
	glViewport( currentViewport.x, currentViewport.y, W, H );
	glUseProgram( compProg );
	glActiveTexture( GL_TEXTURE0 );
	glBindTexture( GL_TEXTURE_2D, out[ write ].tex );
	glActiveTexture( GL_TEXTURE1 );
	glBindTexture( GL_TEXTURE_2D, inA ? inA->Handle : dummy2D );
	glActiveTexture( GL_TEXTURE2 );
	glBindTexture( GL_TEXTURE_2D, inB ? inB->Handle : dummy2D );
	glActiveTexture( GL_TEXTURE0 );
	FFGLTexCoords ma = inA ? GetMaxGLTexCoords( *inA ) : FFGLTexCoords{ 1.0f, 1.0f };
	FFGLTexCoords mb = inB ? GetMaxGLTexCoords( *inB ) : FFGLTexCoords{ 1.0f, 1.0f };
	glUniform1i( glGetUniformLocation( compProg, "uFx" ), 0 );
	glUniform1i( glGetUniformLocation( compProg, "uOrig" ), 1 );
	glUniform1i( glGetUniformLocation( compProg, "uOrigB" ), 2 );
	glUniform2f( glGetUniformLocation( compProg, "uOrigMaxUV" ), ma.s, ma.t );
	glUniform2f( glGetUniformLocation( compProg, "uOrigBMaxUV" ), mb.s, mb.t );
	glUniform1f( glGetUniformLocation( compProg, "uKind" ), (float)family.kind );
	glUniform1f( glGetUniformLocation( compProg, "uMix" ), mixParam >= 0 ? params[ mixParam ].value : 1.0f );
	glUniform1f( glGetUniformLocation( compProg, "uProgress" ), progressParam >= 0 ? params[ progressParam ].value : 0.0f );
	glUniform1f( glGetUniformLocation( compProg, "uLocked" ), locked ? 1.0f : 0.0f );
	glUniform1f( glGetUniformLocation( compProg, "uOpaque" ), backgroundParam >= 0 && params[ backgroundParam ].value > 0.5f ? 1.0f : 0.0f );
	glUniform1f( glGetUniformLocation( compProg, "uFxAlpha" ), ( family.features & IM_F_FXALPHA ) ? 1.0f : 0.0f );
	glUniform1f( glGetUniformLocation( compProg, "uKeepAlpha" ), ( family.features & IM_F_KEEPALPHA ) && !( glowFillParam >= 0 && params[ glowFillParam ].value > 0.5f ) ? 1.0f : 0.0f );
	glUniform1f( glGetUniformLocation( compProg, "uTime" ), (float)seconds );
	glUniform2f( glGetUniformLocation( compProg, "uRes" ), (float)W, (float)H );
	quad.Draw();

	if( memLog )
		std::fprintf( stderr, "IMMEM %zu\n", MemoryBytes() );
	GpuTimerEnd( gpuSlot );
	RestoreState( pGL->HostFBO );
	if( wasBlend )
		glEnable( GL_BLEND );
	if( wasScissor )
		glEnable( GL_SCISSOR_TEST );
	if( wasDepth )
		glEnable( GL_DEPTH_TEST );
	return FF_SUCCESS;
}

// ------------------------------------------------------------------------------------------------ PC stats
float ImPlugin::SlotValue( int style, int slot ) const
{
	for( const HostParam& hp : params )
		if( hp.role == R_STYLE_PARAM && hp.style == style && hp.def->slot == slot )
			return ShaderValue( hp );
	return 0.0f;
}

namespace
{
// the slots of IM PC Stats' controls (tools/gen/events/Stats.fx keeps the same order)
enum StatSlot
{
	ST_LAYOUT = 0,
	ST_SIZE,
	ST_BACK,
	ST_CPU,
	ST_RAM,
	ST_GPU,
	ST_VRAM,
	ST_TEMP,
	ST_FPS,
	ST_CLOCK,
	ST_WARN,
	ST_COLOUR
};
const int kStatLayouts = 7;// Footer bar, Header bar, four corner cards, Full screen
// colours, as the shader reads them: 0 label, 1 value, 2 warning, 3 danger, 4 not available or heading
struct StatItem
{
	std::string label, value;
	int sev   = 1;
	float lvl = -1.0f;// 0..1 for a bar, < 0 none
};
int Sev( bool warn, float x, float amber, float red, bool lower = false )
{
	if( !warn || x < 0.0f )
		return 1;
	if( lower )
		return x < red ? 3 : x < amber ? 2 : 1;
	return x >= red ? 3 : x >= amber ? 2 : 1;
}
std::string Fmt( const char* f, double a, double b = 0.0 )
{
	char buf[ 64 ];
	std::snprintf( buf, sizeof( buf ), f, a, b );
	return buf;
}
}// namespace

void ImPlugin::UpdateStats( int style )
{
	if( !statTex )
		return;
	imstats::Sample s;
	if( imstats::Latest( s ) )
		statSample = s;
	// Arena's frame rate, measured from how often Arena asks this instance to draw
	auto now = std::chrono::steady_clock::now();
	if( statHaveFrame )
	{
		double ms = std::chrono::duration< double, std::milli >( now - statLastFrame ).count();
		if( ms > 0.05 && ms < 1000.0 )
			statFrameMs = statFrameMs < 0.0 ? ms : statFrameMs + ( ms - statFrameMs ) * 0.06;
	}
	statLastFrame = now;
	statHaveFrame = true;
	// the text changes at most four times a second, so the numbers can be read
	if( !statKey.empty() && std::chrono::duration< double >( now - statBuilt ).count() < 0.25 )
		return;
	statBuilt = now;

	auto on   = [ & ]( int slot ) { return SlotValue( style, slot ) > 0.5f; };
	int lay   = std::max( 0, std::min( kStatLayouts - 1, (int)std::floor( SlotValue( style, ST_LAYOUT ) * kStatLayouts ) ) );
	bool card = lay >= 2;
	bool warn = on( ST_WARN );
	const imstats::Sample& v = statSample;
	std::vector< StatItem > items;
	const char* na = "--";
	if( on( ST_CPU ) )
	{
		StatItem it{ "CPU", v.cpu >= 0.0f ? Fmt( "%3.0f%%", v.cpu ) : na };
		it.sev = v.cpu >= 0.0f ? Sev( warn, v.cpu, 75.0f, 90.0f ) : 4;
		it.lvl = v.cpu >= 0.0f ? v.cpu / 100.0f : -1.0f;
		items.push_back( it );
	}
	if( on( ST_RAM ) )
	{
		bool ok = v.ramUsed >= 0.0f && v.ramTotal > 0.0f;
		StatItem it{ "RAM", ok ? Fmt( "%4.1f/%.0f GB", v.ramUsed, v.ramTotal ) : na };
		if( ok && v.appRam >= 0.0f )
			it.value += Fmt( " (ARENA %.1f)", v.appRam );
		it.sev = ok ? Sev( warn, v.ramUsed / v.ramTotal, 0.80f, 0.92f ) : 4;
		it.lvl = ok ? v.ramUsed / v.ramTotal : -1.0f;
		items.push_back( it );
	}
	if( on( ST_GPU ) )
	{
		StatItem it{ "GPU", v.gpu >= 0.0f ? Fmt( "%3.0f%%", v.gpu ) : na };
		it.sev = v.gpu >= 0.0f ? Sev( warn, v.gpu, 80.0f, 95.0f ) : 4;
		it.lvl = v.gpu >= 0.0f ? v.gpu / 100.0f : -1.0f;
		items.push_back( it );
	}
	if( on( ST_VRAM ) )
	{
		bool ok = v.vramUsed >= 0.0f;
		bool tot = v.vramTotal > 0.0f;
		StatItem it{ "VRAM", ok ? ( tot ? Fmt( "%4.1f/%.0f GB", v.vramUsed, v.vramTotal ) : Fmt( "%4.1f GB", v.vramUsed ) ) : na };
		it.sev = ok && tot ? Sev( warn, v.vramUsed / v.vramTotal, 0.85f, 0.95f ) : ok ? 1 : 4;
		it.lvl = ok && tot ? v.vramUsed / v.vramTotal : -1.0f;
		items.push_back( it );
	}
	if( on( ST_TEMP ) )
	{
		StatItem it{ card ? "TEMP" : "GPU TEMP", v.gpuTemp >= 0.0f ? Fmt( "%2.0fC", v.gpuTemp ) : na };
		it.sev = v.gpuTemp >= 0.0f ? Sev( warn, v.gpuTemp, 78.0f, 86.0f ) : 4;
		it.lvl = v.gpuTemp >= 0.0f ? std::max( 0.0f, std::min( 1.0f, ( v.gpuTemp - 30.0f ) / 65.0f ) ) : -1.0f;
		items.push_back( it );
	}
	if( on( ST_FPS ) )
	{
		bool ok    = statFrameMs > 0.0;
		double fpv = ok ? 1000.0 / statFrameMs : -1.0;
		StatItem it{ card ? "FPS" : "ARENA", ok ? Fmt( "%3.0f FPS %5.1f MS", fpv, statFrameMs ) : na };
		if( card && ok )
			it.value = Fmt( "%3.0f  %5.1f MS", fpv, statFrameMs );
		it.sev = ok ? Sev( warn, (float)fpv, 50.0f, 30.0f, true ) : 4;
		items.push_back( it );
	}
	if( on( ST_CLOCK ) )
	{
		std::time_t t = std::time( nullptr );
		std::tm lt{};
#if defined( _WIN32 )
		localtime_s( &lt, &t );
#else
		localtime_r( &t, &lt );
#endif
		char buf[ 16 ];
		std::snprintf( buf, sizeof( buf ), "%02d:%02d:%02d", lt.tm_hour, lt.tm_min, lt.tm_sec );
		items.push_back( StatItem{ "TIME", buf } );
	}

	// lay the items out as lines of characters (code) and colours
	struct Line
	{
		std::string text, col;
		float lvl = -1.0f;
	};
	std::vector< Line > lines;
	auto add = [ & ]( Line& L, const std::string& t, int c ) {
		L.text += t;
		L.col += std::string( t.size(), (char)c );
	};
	if( !card )
	{
		Line L;
		for( size_t i = 0; i < items.size(); ++i )
		{
			if( i )
				add( L, "   ", 0 );
			add( L, items[ i ].label + " ", 0 );
			add( L, items[ i ].value, items[ i ].sev );
		}
		if( items.empty() )
			add( L, "PC STATS: TURN ON A READING", 4 );
		lines.push_back( L );
	}
	else
	{
		Line head;
		add( head, "PC STATS", 4 );
		lines.push_back( head );
		for( const StatItem& it : items )
		{
			Line L;
			std::string lab = it.label;
			lab.resize( 6, ' ' );
			add( L, lab, 0 );
			add( L, it.value, it.sev );
			L.lvl = it.lvl;
			lines.push_back( L );
		}
	}
	if( (int)lines.size() > kStatRows )
		lines.resize( kStatRows );
	std::string key;
	int cols = 0;
	for( auto& L : lines )
	{
		for( char& ch : L.text )
			if( (unsigned char)ch < 32 || (unsigned char)ch > 95 )
				ch = ' ';
		if( (int)L.text.size() > kStatCols )
		{
			L.text.resize( kStatCols );
			L.col.resize( kStatCols );
		}
		cols = std::max( cols, (int)L.text.size() );
		key += L.text + '|' + L.col + '|' + std::to_string( (int)std::lround( L.lvl * 255.0f ) ) + '\n';
	}
	if( key == statKey )
		return;
	statKey   = key;
	statCols  = card ? std::max( cols, 18 ) : cols;// cards keep a steady width while numbers change
	statLines = (int)lines.size();
	std::vector< unsigned char > img( (size_t)kStatCols * kStatRows * 4, 0 );
	for( int r = 0; r < statLines; ++r )
	{
		const Line& L = lines[ r ];
		unsigned char lv = L.lvl >= 0.0f ? (unsigned char)std::lround( std::max( 0.0f, std::min( 1.0f, L.lvl ) ) * 255.0f ) : 0;
		for( int c = 0; c < kStatCols; ++c )
		{
			unsigned char* px = &img[ ( (size_t)r * kStatCols + c ) * 4 ];
			px[ 0 ]           = c < (int)L.text.size() ? (unsigned char)L.text[ c ] : 32;
			px[ 1 ]           = c < (int)L.col.size() ? (unsigned char)( L.col[ c ] * 50 ) : 0;
			px[ 2 ]           = lv;
			px[ 3 ]           = L.lvl >= 0.0f ? 255 : 0;
		}
	}
	glPixelStorei( GL_UNPACK_ALIGNMENT, 1 );
	glBindTexture( GL_TEXTURE_2D, statTex );
	glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, kStatCols, kStatRows, GL_RGBA, GL_UNSIGNED_BYTE, img.data() );
	glBindTexture( GL_TEXTURE_2D, 0 );
	glPixelStorei( GL_UNPACK_ALIGNMENT, 4 );
}
