// windows.h first and in full: FFGL.h (included by ImGuard.h) includes it with parts switched off, among them the text
// conversions (MultiByteToWideChar) this file needs.
#if defined( _WIN32 )
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <malloc.h>// _resetstkoflw
#endif
#include "ImGuard.h"
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <exception>
#include <mutex>
#include <set>
#include <string>


namespace imguard
{
namespace
{
std::atomic< int > g_faults{ 0 };
std::mutex g_mutex;               // guards the sets below and the log file
std::set< FFInstanceID > g_broken;// instances that faulted: they draw nothing from then on
std::set< FFInstanceID > g_drawn; // instances that finished their first frame (logged once)
char g_logPath[ 1024 ]   = { 0 };
bool g_logPathTried      = false;
const long kLogMaxBytes  = 256 * 1024;

const char* CodeName( FFUInt32 c )
{
	switch( c )
	{
	case FF_GET_INFO: return "get info";
	case FF_INITIALISE_V2: return "load (initialise)";
	case FF_DEINITIALISE: return "unload";
	case FF_GET_NUM_PARAMETERS: return "count controls";
	case FF_GET_PARAMETER_NAME: return "control name";
	case FF_GET_PARAMETER_DEFAULT: return "control default";
	case FF_GET_PARAMETER_DISPLAY: return "control display text";
	case FF_SET_PARAMETER: return "set control";
	case FF_GET_PARAMETER: return "read control";
	case FF_GET_PLUGIN_CAPS: return "capabilities";
	case FF_GET_EXTENDED_INFO: return "extended info";
	case FF_GET_PARAMETER_TYPE: return "control type";
	case FF_PROCESS_OPENGL: return "draw frame";
	case FF_INSTANTIATE_GL: return "start instance (InitGL)";
	case FF_DEINSTANTIATE_GL: return "stop instance";
	case FF_RESIZE: return "resize";
	case FF_GET_RANGE: return "control range";
	case FF_GET_PARAM_GROUP: return "control group";
	case FF_GET_PARAM_DISPLAY_NAME: return "control display name";
	case FF_GET_NUM_FILE_PARAMETER_EXTENSIONS: return "file control extensions";
	case FF_GET_FILE_PARAMETER_EXTENSION: return "file control extension";
	case FF_GET_PRAMETER_VISIBILITY: return "control visibility";
	case FF_GET_PARAMETER_EVENTS: return "control events";
	case FF_SET_BEATINFO: return "beat info";
	case FF_SET_HOSTINFO: return "host info";
	default: return "other";
	}
}

void CopyName( char* out, const char* name16 )
{
	int n = 0;
	if( name16 )
		for( ; n < 16 && name16[ n ]; ++n )
			out[ n ] = name16[ n ];
	out[ n ] = 0;
}

// The log path, worked out once without throwing. Empty when there is nowhere to write.
const char* Path()
{
	if( g_logPathTried )
		return g_logPath;
	g_logPathTried = true;
	if( const char* e = std::getenv( "IMMINENCE_LOG" ) )
	{
		std::snprintf( g_logPath, sizeof( g_logPath ), "%s", e );
		return g_logPath;
	}
#if defined( _WIN32 )
	wchar_t dir[ 600 ] = { 0 };
	DWORD n            = GetEnvironmentVariableW( L"APPDATA", dir, 520 );
	if( n == 0 || n >= 520 )
		return g_logPath;
	wcscat_s( dir, L"\\IMMINENCE" );
	CreateDirectoryW( dir, nullptr );
	wcscat_s( dir, L"\\IMMINENCE-log.txt" );
	if( WideCharToMultiByte( CP_UTF8, 0, dir, -1, g_logPath, (int)sizeof( g_logPath ), nullptr, nullptr ) <= 0 )
		g_logPath[ 0 ] = 0;
#endif
	return g_logPath;
}

FILE* OpenLog()
{
	const char* p = Path();
	if( !p[ 0 ] )
		return nullptr;
#if defined( _WIN32 )
	wchar_t wp[ 1024 ];
	if( MultiByteToWideChar( CP_UTF8, 0, p, -1, wp, 1024 ) <= 0 )
		return nullptr;
	FILE* f = _wfopen( wp, L"ab" );
#else
	FILE* f = std::fopen( p, "ab" );
#endif
	if( !f )
		return nullptr;
	// keep the log small: start again when it gets big
	if( std::fseek( f, 0, SEEK_END ) == 0 && std::ftell( f ) > kLogMaxBytes )
	{
		std::fclose( f );
#if defined( _WIN32 )
		f = _wfopen( wp, L"wb" );
#else
		f = std::fopen( p, "wb" );
#endif
	}
	return f;
}

// Writes one line (the caller holds g_mutex, except the fault filter, which must not wait on a lock).
void WriteLine( const char* name16, const char* text )
{
	FILE* f = OpenLog();
	if( !f )
		return;
	char name[ 17 ];
	CopyName( name, name16 );
	std::time_t t = std::time( nullptr );
	char when[ 32 ] = { 0 };
	if( std::tm* lt = std::localtime( &t ) )
		std::strftime( when, sizeof( when ), "%Y-%m-%d %H:%M:%S", lt );
	std::fprintf( f, "%s  %s: %s\r\n", when, name, text );
	std::fclose( f );
}

#if defined( _WIN32 )
const char* ExceptionName( DWORD code )
{
	switch( code )
	{
	case EXCEPTION_ACCESS_VIOLATION: return "bad memory access";
	case EXCEPTION_ARRAY_BOUNDS_EXCEEDED: return "array bounds";
	case EXCEPTION_DATATYPE_MISALIGNMENT: return "misaligned data";
	case EXCEPTION_FLT_DIVIDE_BY_ZERO:
	case EXCEPTION_INT_DIVIDE_BY_ZERO: return "divide by zero";
	case EXCEPTION_ILLEGAL_INSTRUCTION: return "illegal instruction";
	case EXCEPTION_IN_PAGE_ERROR: return "could not read a file from disk";
	case EXCEPTION_STACK_OVERFLOW: return "stack overflow";
	case 0xE06D7363: return "C++ error that nothing caught";
	default: return "fault";
	}
}

thread_local DWORD t_lastCode = 0;

// Runs while the fault is still "live": writes what we know, then lets the __except block take over.
LONG Filter( EXCEPTION_POINTERS* ep, FFUInt32 functionCode, const char* name16 )
{
	DWORD code = ep && ep->ExceptionRecord ? ep->ExceptionRecord->ExceptionCode : 0;
	t_lastCode = code;
	// a debugger's breakpoint is not ours to swallow
	if( code == EXCEPTION_BREAKPOINT || code == EXCEPTION_SINGLE_STEP )
		return EXCEPTION_CONTINUE_SEARCH;
	char module[ MAX_PATH ] = "?";
	unsigned long long offset = 0;
	void* addr = ep && ep->ExceptionRecord ? ep->ExceptionRecord->ExceptionAddress : nullptr;
	HMODULE mod = nullptr;
	if( addr && GetModuleHandleExA( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)addr, &mod ) && mod )
	{
		char full[ MAX_PATH ] = { 0 };
		if( GetModuleFileNameA( mod, full, MAX_PATH ) )
		{
			const char* base = std::strrchr( full, '\\' );
			std::snprintf( module, sizeof( module ), "%s", base ? base + 1 : full );
		}
		offset = (unsigned long long)( (const char*)addr - (const char*)mod );
	}
	char line[ 512 ];
	std::snprintf( line, sizeof( line ), "CAUGHT %s (code 0x%08lX) in %s+0x%llX while Arena asked it to: %s. Arena keeps running; this instance stops drawing.",
				   ExceptionName( code ), (unsigned long)code, module, offset, CodeName( functionCode ) );
	WriteLine( name16, line );
	return EXCEPTION_EXECUTE_HANDLER;
}

// Kept free of C++ objects with destructors, as __try requires.
bool CallSeh( PlugMainFn fn, FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID, const char* name16, FFMixed* out )
{
	__try
	{
		*out = fn( functionCode, inputValue, instanceID );
		return true;
	}
	__except( Filter( GetExceptionInformation(), functionCode, name16 ) )
	{
		if( t_lastCode == EXCEPTION_STACK_OVERFLOW )
			_resetstkoflw();
		return false;
	}
}
#endif

bool CallCaught( PlugMainFn fn, FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID, const char* name16, FFMixed* out )
{
#if defined( _WIN32 )
	return CallSeh( fn, functionCode, inputValue, instanceID, name16, out );
#else
	try
	{
		*out = fn( functionCode, inputValue, instanceID );
		return true;
	}
	catch( const std::exception& e )
	{
		std::string line = std::string( "CAUGHT C++ error (" ) + e.what() + ") while Arena asked it to: " + CodeName( functionCode ) +
						   ". Arena keeps running; this instance stops drawing.";
		WriteLine( name16, line.c_str() );
	}
	catch( ... )
	{
		std::string line = std::string( "CAUGHT unknown error while Arena asked it to: " ) + CodeName( functionCode ) + ". Arena keeps running; this instance stops drawing.";
		WriteLine( name16, line.c_str() );
	}
	return false;
#endif
}
}// namespace

FFMixed Call( PlugMainFn fn, FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID, const char* name16 )
{
	FFMixed fail;
	fail.PointerValue = nullptr;
	fail.UIntValue    = FF_FAIL;

	bool firstDraw = false;
	if( instanceID && ( functionCode == FF_PROCESS_OPENGL || functionCode == FF_RESIZE ) )
	{
		std::lock_guard< std::mutex > lock( g_mutex );
		if( g_broken.count( instanceID ) )
			return fail;// it failed before: draw nothing rather than fail again every frame
		firstDraw = functionCode == FF_PROCESS_OPENGL && !g_drawn.count( instanceID );
	}
	if( functionCode == FF_GET_INFO )
	{
		// the very first thing Arena asks a plugin file: if the log stops right after this line, Arena closed while it
		// was reading the plugin (before any instance or drawing)
		static std::atomic< bool > s_seen{ false };
		if( !s_seen.exchange( true ) )
		{
			std::lock_guard< std::mutex > lock( g_mutex );
			WriteLine( name16, "Arena is reading this plugin" );
		}
	}
	else if( functionCode == FF_INSTANTIATE_GL )
	{
		const FFGLViewportStruct* vp = (const FFGLViewportStruct*)inputValue.PointerValue;
		char line[ 128 ];
		std::snprintf( line, sizeof( line ), "starting an instance at %ux%u", vp ? (unsigned)vp->width : 0u, vp ? (unsigned)vp->height : 0u );
		std::lock_guard< std::mutex > lock( g_mutex );
		WriteLine( name16, line );
	}
	else if( firstDraw )
	{
		std::lock_guard< std::mutex > lock( g_mutex );
		WriteLine( name16, "drawing its first frame" );
	}

	FFMixed r = fail;
	bool ok   = CallCaught( fn, functionCode, inputValue, instanceID, name16, &r );
	if( functionCode == FF_DEINSTANTIATE_GL && instanceID )
	{
		// the host may reuse the address for a new instance
		std::lock_guard< std::mutex > lock( g_mutex );
		g_broken.erase( instanceID );
		g_drawn.erase( instanceID );
	}
	if( !ok )
	{
		++g_faults;
		std::lock_guard< std::mutex > lock( g_mutex );
		if( instanceID && functionCode != FF_DEINSTANTIATE_GL )
			g_broken.insert( instanceID );
		// the usual "failed" answer; calls that hand back text get an empty text, so a host that reads it anyway is safe
		static char empty[ 1 ] = { 0 };
		r = fail;
		if( functionCode == FF_GET_PARAMETER_DISPLAY || functionCode == FF_GET_PARAMETER_NAME )
			r.PointerValue = empty;
		return r;
	}

	if( functionCode == FF_INITIALISE_V2 )
	{
		std::lock_guard< std::mutex > lock( g_mutex );
		WriteLine( name16, r.UIntValue == FF_SUCCESS ? "loaded" : "could not load (initialise failed)" );
	}
	else if( functionCode == FF_INSTANTIATE_GL )
	{
		std::lock_guard< std::mutex > lock( g_mutex );
		WriteLine( name16, r.PointerValue && r.PointerValue != (void*)(uintptr_t)FF_FAIL ? "instance started" : "instance could not start" );
	}
	else if( firstDraw )
	{
		std::lock_guard< std::mutex > lock( g_mutex );
		g_drawn.insert( instanceID );
		WriteLine( name16, "first frame drawn" );
	}
	return r;
}

void Note( const char* name16, const char* text )
{
	std::lock_guard< std::mutex > lock( g_mutex );
	WriteLine( name16, text );
}

int FaultCount()
{
	return g_faults.load();
}

const char* LogPath()
{
	std::lock_guard< std::mutex > lock( g_mutex );
	return Path();
}
}// namespace imguard
