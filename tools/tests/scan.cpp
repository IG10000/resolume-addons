// Does to every IMMINENCE plugin what Arena does when it starts and scans the Extra Effects folder, but without
// OpenGL: load the file, ask for its name, start it, read every control (name, type, default, range, group, choices,
// file types, how it shows its value), then close it and unload it. Any add-on that would close Arena at this stage
// closes this program instead, and the last line printed names it.
//
//   im_scan <folder with IMMINENCE_*.dll>      (Windows; on Linux and macOS it reads IMMINENCE_*.so / .bundle)
#include <algorithm>
#include <cstdio>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <string>
#include <vector>

#if defined( _WIN32 )
#include <windows.h>
#else
#include <dlfcn.h>
#endif

namespace fs = std::filesystem;

// The few FreeFrame values this needs, copied from FFGL.h so this file does not need OpenGL headers.
typedef uint32_t FFUInt32;
typedef union
{
	FFUInt32 UIntValue;
	void* PointerValue;
} FFMixed;
typedef FFMixed( *PlugMain )( FFUInt32, FFMixed, void* );

const FFUInt32 kFail = 0xFFFFFFFF;
enum : FFUInt32
{
	GET_INFO = 0, DEINITIALISE = 2, GET_NUM_PARAMETERS = 4, GET_PARAMETER_NAME = 5, GET_PARAMETER_DEFAULT = 6,
	GET_PARAMETER_DISPLAY = 7, GET_PLUGIN_CAPS = 10, GET_EXTENDED_INFO = 13, GET_PARAMETER_TYPE = 15,
	GET_NUM_PARAMETER_ELEMENTS = 31, GET_PARAMETER_USAGE = 32, GET_PLUGIN_SHORT_NAME = 33, INITIALISE_V2 = 34,
	GET_PARAMETER_ELEMENT_NAME = 35, GET_PARAMETER_ELEMENT_VALUE = 36, GET_RANGE = 41, GET_THUMBNAIL = 42,
	GET_NUM_FILE_PARAMETER_EXTENSIONS = 43, GET_FILE_PARAMETER_EXTENSION = 44, GET_PARAMETER_VISIBILITY = 45,
	GET_NUM_ELEMENT_SEPARATORS = 47, GET_PARAM_GROUP = 50, GET_PARAM_DISPLAY_NAME = 51
};
const FFUInt32 TYPE_OPTION = 11, TYPE_TEXT = 100, TYPE_FILE = 102;

struct PluginInfo
{
	FFUInt32 apiMajor, apiMinor;
	char id[ 4 ];
	char name[ 16 ];
	FFUInt32 type;
};
struct ExtendedInfo
{
	FFUInt32 major, minor;
	const char* description;
	const char* about;
	FFUInt32 size;
	void* block;
};
struct StringBuffer
{
	char* address;
	FFUInt32 maxToWrite;
};
struct GetString
{
	FFUInt32 parameterNumber;
	StringBuffer buffer;
};
struct GetRange
{
	FFUInt32 parameterNumber;
	float min, max;
};
struct TwoNumbers
{
	FFUInt32 a, b;
};
struct Thumbnail
{
	FFUInt32 width, height;
	void* pixels;
};

static FFMixed U( FFUInt32 v )
{
	FFMixed m;
	m.PointerValue = nullptr;
	m.UIntValue    = v;
	return m;
}
static FFMixed P( void* p )
{
	FFMixed m;
	m.PointerValue = p;
	return m;
}
// a returned string must be readable, or Arena would crash reading it
static bool GoodString( const void* p )
{
	if( p == nullptr || (uintptr_t)p == (uintptr_t)kFail || (uintptr_t)p < 0x10000 )
		return false;
	return std::strlen( (const char*)p ) < 4096;
}

int main( int argc, char** argv )
{
	std::setvbuf( stdout, nullptr, _IONBF, 0 );// the last line names the plugin even if one crashes this program
	if( argc < 2 )
	{
		std::fprintf( stderr, "usage: im_scan <folder with the plugins>\n" );
		return 2;
	}
#if defined( _WIN32 )
	const char* ext = ".dll";
	// no "this program has stopped working" box on the build machine: a crash should just end the run
	SetErrorMode( SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX );
#elif defined( __APPLE__ )
	const char* ext = ".bundle";
#else
	const char* ext = ".so";
#endif
	std::vector< fs::path > files;
	for( auto& e : fs::directory_iterator( argv[ 1 ] ) )
	{
		std::string n = e.path().filename().string();
		if( n.rfind( "IMMINENCE_", 0 ) == 0 && e.path().extension() == ext )
			files.push_back( e.path() );
	}
	std::sort( files.begin(), files.end() );
	if( files.empty() )
	{
		std::fprintf( stderr, "no IMMINENCE plugins in %s\n", argv[ 1 ] );
		return 2;
	}

	int problems = 0;
	auto bad = [ & ]( const std::string& file, const char* what, int param ) {
		++problems;
		if( param >= 0 )
			std::printf( "  PROBLEM %s: %s (control %d)\n", file.c_str(), what, param );
		else
			std::printf( "  PROBLEM %s: %s\n", file.c_str(), what );
	};

	for( int round = 0; round < 2; ++round )// twice, as Arena does when it rescans after a restart of the scan
	{
		for( auto& f : files )
		{
			std::string file = f.filename().string();
			std::printf( "%s ... ", file.c_str() );
			std::fflush( stdout );
#if defined( _WIN32 )
			HMODULE lib = LoadLibraryW( f.wstring().c_str() );
			PlugMain plug = lib ? (PlugMain)GetProcAddress( lib, "plugMain" ) : nullptr;
#else
			void* lib     = dlopen( f.string().c_str(), RTLD_NOW | RTLD_LOCAL );
			PlugMain plug = lib ? (PlugMain)dlsym( lib, "plugMain" ) : nullptr;
#endif
			if( !lib || !plug )
			{
				std::printf( "\n" );
				bad( file, "could not be loaded", -1 );
				continue;
			}
			PluginInfo* info = (PluginInfo*)plug( GET_INFO, U( 0 ), nullptr ).PointerValue;
			if( !info || (uintptr_t)info == kFail )
				bad( file, "no plugin information", -1 );
			if( plug( INITIALISE_V2, U( 0 ), nullptr ).UIntValue != 0 )
				bad( file, "failed to start", -1 );
			ExtendedInfo* ext2 = (ExtendedInfo*)plug( GET_EXTENDED_INFO, U( 0 ), nullptr ).PointerValue;
			if( ext2 && (uintptr_t)ext2 != kFail && ext2->description && !GoodString( ext2->description ) )
				bad( file, "unreadable description", -1 );
			void* shortName = plug( GET_PLUGIN_SHORT_NAME, U( 0 ), nullptr ).PointerValue;
			(void)shortName;
			for( FFUInt32 cap = 0; cap < 32; ++cap )
				plug( GET_PLUGIN_CAPS, U( cap ), nullptr );
			Thumbnail th = { 0, 0, nullptr };
			plug( GET_THUMBNAIL, P( &th ), nullptr );

			FFUInt32 n = plug( GET_NUM_PARAMETERS, U( 0 ), nullptr ).UIntValue;
			if( n == kFail || n > 200 )
			{
				bad( file, "bad number of controls", -1 );
				n = 0;
			}
			char buf[ 256 ];
			for( FFUInt32 i = 0; i < n; ++i )
			{
				if( !GoodString( plug( GET_PARAMETER_NAME, U( i ), nullptr ).PointerValue ) )
					bad( file, "control name cannot be read", (int)i );
				FFUInt32 type = plug( GET_PARAMETER_TYPE, U( i ), nullptr ).UIntValue;
				FFMixed def   = plug( GET_PARAMETER_DEFAULT, U( i ), nullptr );
				if( ( type == TYPE_TEXT || type == TYPE_FILE ) && def.PointerValue && !GoodString( def.PointerValue ) )
					bad( file, "text default cannot be read", (int)i );
				// without an instance the plugin must answer "no" (FF_FAIL), not hand back a pointer that crashes
				void* disp = plug( GET_PARAMETER_DISPLAY, U( i ), nullptr ).PointerValue;
				if( disp && (uintptr_t)disp != kFail && !GoodString( disp ) )
					bad( file, "value display cannot be read", (int)i );
				plug( GET_PARAMETER_USAGE, U( i ), nullptr );
				plug( GET_PARAMETER_VISIBILITY, U( i ), nullptr );
				plug( GET_NUM_ELEMENT_SEPARATORS, U( i ), nullptr );
				GetRange range = { i, 0.f, 0.f };
				plug( GET_RANGE, P( &range ), nullptr );
				std::memset( buf, 0, sizeof( buf ) );
				GetString gs = { i, { buf, (FFUInt32)sizeof( buf ) - 1 } };
				plug( GET_PARAM_GROUP, P( &gs ), nullptr );
				plug( GET_PARAM_DISPLAY_NAME, P( &gs ), nullptr );
				FFUInt32 els = plug( GET_NUM_PARAMETER_ELEMENTS, U( i ), nullptr ).UIntValue;
				if( type == TYPE_OPTION && ( els == kFail || els == 0 || els > 500 ) )
					bad( file, "a choice list has no choices", (int)i );
				if( els != kFail && els <= 500 )
					for( FFUInt32 e = 0; e < els; ++e )
					{
						TwoNumbers q = { i, e };
						void* nm     = plug( GET_PARAMETER_ELEMENT_NAME, P( &q ), nullptr ).PointerValue;
						if( type == TYPE_OPTION && !GoodString( nm ) )
							bad( file, "a choice name cannot be read", (int)i );
						plug( GET_PARAMETER_ELEMENT_VALUE, P( &q ), nullptr );
					}
				if( type == TYPE_FILE )
				{
					FFUInt32 ne = plug( GET_NUM_FILE_PARAMETER_EXTENSIONS, U( i ), nullptr ).UIntValue;
					for( FFUInt32 e = 0; ne != kFail && e < ne && e < 20; ++e )
					{
						TwoNumbers q = { i, e };
						if( !GoodString( plug( GET_FILE_PARAMETER_EXTENSION, P( &q ), nullptr ).PointerValue ) )
							bad( file, "a file type cannot be read", (int)i );
					}
				}
			}
			char name[ 17 ] = { 0 };// read before unloading: the text lives inside the plugin file
			if( info && (uintptr_t)info != kFail )
				std::memcpy( name, info->name, 16 );
			plug( DEINITIALISE, U( 0 ), nullptr );
#if defined( _WIN32 )
			FreeLibrary( lib );
#else
			dlclose( lib );
#endif
			std::printf( "ok  \"%s\", %u controls\n", name, (unsigned)n );
		}
	}
	// Arena keeps every plugin in Extra Effects loaded at the same time. Load them all together, start each one, read
	// it again while all the others are loaded, then let them all go: this would catch limits on how many plugin files
	// one program can hold, or plugins that disturb each other.
	{
		std::printf( "\nAll plugins loaded together:\n" );
		struct Held
		{
#if defined( _WIN32 )
			HMODULE lib;
#else
			void* lib;
#endif
			PlugMain plug;
			std::string file;
		};
		std::vector< Held > held;
		for( auto& f : files )
		{
			Held h;
			h.file = f.filename().string();
#if defined( _WIN32 )
			h.lib  = LoadLibraryW( f.wstring().c_str() );
			h.plug = h.lib ? (PlugMain)GetProcAddress( h.lib, "plugMain" ) : nullptr;
#else
			h.lib  = dlopen( f.string().c_str(), RTLD_NOW | RTLD_LOCAL );
			h.plug = h.lib ? (PlugMain)dlsym( h.lib, "plugMain" ) : nullptr;
#endif
			if( !h.lib || !h.plug )
			{
				bad( h.file, "could not be loaded while the others were loaded", -1 );
				continue;
			}
			if( h.plug( INITIALISE_V2, U( 0 ), nullptr ).UIntValue != 0 )
				bad( h.file, "failed to start while the others were loaded", -1 );
			held.push_back( h );
		}
		for( auto& h : held )
		{
			PluginInfo* info = (PluginInfo*)h.plug( GET_INFO, U( 0 ), nullptr ).PointerValue;
			FFUInt32 n       = h.plug( GET_NUM_PARAMETERS, U( 0 ), nullptr ).UIntValue;
			for( FFUInt32 i = 0; i < n && n != kFail; ++i )
				if( !GoodString( h.plug( GET_PARAMETER_NAME, U( i ), nullptr ).PointerValue ) )
					bad( h.file, "control name cannot be read while the others were loaded", (int)i );
			if( !info || (uintptr_t)info == kFail )
				bad( h.file, "no plugin information while the others were loaded", -1 );
		}
		for( auto& h : held )
		{
			h.plug( DEINITIALISE, U( 0 ), nullptr );
#if defined( _WIN32 )
			FreeLibrary( h.lib );
#else
			dlclose( h.lib );
#endif
		}
		std::printf( "  %d plugins were loaded and read at the same time, then unloaded\n", (int)held.size() );
	}

	if( problems )
		std::printf( "\n%d problem(s)\n", problems );
	else
		std::printf( "\nAll %d plugins loaded, were read and unloaded twice, and all together, without a crash\n", (int)files.size() );
	return problems ? 1 : 0;
}
