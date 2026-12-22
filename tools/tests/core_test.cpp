// Checks the two things that could close Arena before a single frame is drawn, without Arena and without OpenGL:
//  1. the crash guard around plugMain turns an error inside a plugin into a plain failure and a line in the log;
//  2. reading Arena's slice files never throws, whatever odd file names or characters they hold.
// Build: cmake -DIM_BUILD_TESTS=ON, then run im_core_test. It prints PASS or FAIL lines and exits non-zero on a failure.
#if defined( _WIN32 )
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>// before FFGL.h, which includes it with parts switched off
#endif
#include "core/ImGuard.h"
#include "core/ImStats.h"
#include <chrono>
#include <thread>
#include "core/ImSlices.h"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <stdexcept>
#include <string>

namespace fs = std::filesystem;

static int g_failed = 0;
static void Check( bool ok, const char* what )
{
	std::printf( "%s  %s\n", ok ? "PASS" : "FAIL", what );
	if( !ok )
		++g_failed;
}

static FFMixed Throws( FFUInt32, FFMixed, FFInstanceID )
{
	throw std::runtime_error( "test error" );
}
static FFMixed ThrowsInt( FFUInt32, FFMixed, FFInstanceID )
{
	throw 42;
}
static FFMixed Works( FFUInt32, FFMixed, FFInstanceID )
{
	FFMixed r;
	r.UIntValue = FF_SUCCESS;
	return r;
}
#if defined( _WIN32 )
static volatile int* g_null = nullptr;
static FFMixed ReadsNull( FFUInt32, FFMixed, FFInstanceID )
{
	FFMixed r;
	r.UIntValue = (FFUInt32)*g_null;// access violation, the kind of fault that closes Arena
	return r;
}
static FFMixed DividesByZero( FFUInt32 code, FFMixed, FFInstanceID )
{
	volatile int zero = (int)code - (int)code;
	FFMixed r;
	r.UIntValue = (FFUInt32)( 10 / zero );
	return r;
}
#endif

static void WriteText( const fs::path& p, const std::string& text )
{
	std::ofstream f( p, std::ios::binary );
	f << text;
}

int main()
{
	std::setvbuf( stdout, nullptr, _IONBF, 0 );// every line reaches the build log even if a check crashes the program
	std::printf( "core test starting\n" );
#if defined( _WIN32 )
	SetErrorMode( SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX );// a crash ends the run instead of waiting on a dialog
#endif
	fs::path tmp = fs::temp_directory_path() / "imminence-core-test";
	std::error_code ec;
	fs::remove_all( tmp, ec );
	fs::create_directories( tmp );

	std::string logPath = ( tmp / "log.txt" ).string();
#if defined( _WIN32 )
	_putenv_s( "IMMINENCE_LOG", logPath.c_str() );
	_putenv_s( "IMMINENCE_DOCS", tmp.string().c_str() );
#else
	setenv( "IMMINENCE_LOG", logPath.c_str(), 1 );
	setenv( "IMMINENCE_DOCS", tmp.string().c_str(), 1 );
#endif

	// ---------------------------------------------------------------- 1. the guard
	FFMixed in;
	in.PointerValue = nullptr;// the whole 64 bits: setting only UIntValue leaves the top half of a pointer undefined
	int before   = imguard::FaultCount();
	FFMixed r    = imguard::Call( Works, FF_GET_NUM_PARAMETERS, in, nullptr, "IM Test" );
	Check( r.UIntValue == FF_SUCCESS && imguard::FaultCount() == before, "a normal call passes straight through" );

	r = imguard::Call( Throws, FF_INITIALISE_V2, in, nullptr, "IM Test" );
	Check( r.UIntValue == FF_FAIL && imguard::FaultCount() == before + 1, "a C++ error during loading becomes a plain failure" );

	r = imguard::Call( ThrowsInt, FF_GET_PARAMETER_NAME, in, nullptr, "IM Test" );
	Check( r.PointerValue != nullptr && imguard::FaultCount() == before + 2, "a failed name query returns an empty name, not a bad pointer" );

	int fakeInstance = 0;
	r = imguard::Call( Throws, FF_INSTANTIATE_GL, in, &fakeInstance, "IM Test" );
	Check( r.UIntValue == FF_FAIL, "a failed instance start is reported to the host" );
	r = imguard::Call( Works, FF_PROCESS_OPENGL, in, &fakeInstance, "IM Test" );
	Check( r.UIntValue == FF_FAIL, "an instance that failed stops drawing instead of failing every frame" );
	r = imguard::Call( Works, FF_DEINSTANTIATE_GL, in, &fakeInstance, "IM Test" );
	Check( r.UIntValue == FF_SUCCESS, "that instance can still be closed" );
	r = imguard::Call( Works, FF_PROCESS_OPENGL, in, &fakeInstance, "IM Test" );
	Check( r.UIntValue == FF_SUCCESS, "a new instance at the same address draws again" );

#if defined( _WIN32 )
	int f0 = imguard::FaultCount();
	r      = imguard::Call( ReadsNull, FF_PROCESS_OPENGL, in, nullptr, "IM Test" );
	Check( r.UIntValue == FF_FAIL && imguard::FaultCount() == f0 + 1, "a memory access fault is caught and Arena keeps running" );
	r = imguard::Call( DividesByZero, FF_RESIZE, in, nullptr, "IM Test" );
	Check( r.UIntValue == FF_FAIL && imguard::FaultCount() == f0 + 2, "a divide by zero is caught" );
#endif

	{
		std::ifstream f( logPath, std::ios::binary );
		std::string text( ( std::istreambuf_iterator< char >( f ) ), std::istreambuf_iterator< char >() );
		Check( text.find( "IM Test" ) != std::string::npos && text.find( "CAUGHT" ) != std::string::npos,
			   "the log file names the add-on and what went wrong" );
	}

	// ---------------------------------------------------------------- 2. slice files that used to throw
	const char* good =
		"<?xml version=\"1.0\"?><XmlState name=\"Odd &#xD800; name &#x1F600;\"><ScreenSetup>"
		"<CurrentCompositionTextureSize width=\"1920\" height=\"1080\"/>"
		"<screens><Screen name=\"S\"><layers><Slice uniqueId=\"1\"><Params name=\"Common\">"
		"<Param name=\"Name\" value=\"&#xDFFF;slice\"/></Params>"
		"<InputRect><v x=\"0\" y=\"0\"/><v x=\"960\" y=\"0\"/><v x=\"960\" y=\"540\"/><v x=\"0\" y=\"540\"/></InputRect>"
		"</Slice></layers></Screen></screens></ScreenSetup></XmlState>";

	fs::path presets = tmp / "Resolume Arena" / "Presets" / "Advanced Output";
	fs::path prefs   = tmp / "Resolume Arena" / "Preferences";
	fs::create_directories( presets );
	fs::create_directories( prefs );
	WriteText( presets / "plain.xml", good );
#if defined( _WIN32 )
	// a file name that is not valid UTF-8 once converted (a lone surrogate) used to throw inside std::filesystem
	{
		std::wstring odd = ( presets.wstring() + L"\\odd" ) + (wchar_t)0xD800 + L".xml";
		HANDLE h = CreateFileW( odd.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr );
		if( h != INVALID_HANDLE_VALUE )
		{
			DWORD n = 0;
			WriteFile( h, good, (DWORD)std::strlen( good ), &n, nullptr );
			CloseHandle( h );
		}
		std::wstring oddDir = presets.wstring() + L"\\dir" + (wchar_t)0xDC00;
		CreateDirectoryW( oddDir.c_str(), nullptr );
	}
#else
	WriteText( presets / "odd\xff\xfe.xml", good );
#endif
	WriteText( prefs / "AdvancedOutput.xml",
			   "<?xml version=\"1.0\"?><XmlState><Preset value=\"bad \xff\xfe &#xD800; name.xml\"/></XmlState>" );

	bool threw = false;
	std::string found;
	try
	{
		found = imslice::FindArenaLayout();
	}
	catch( ... )
	{
		threw = true;
	}
	Check( !threw, "finding Arena's slice layout never throws, even with odd names" );

	imslice::Layout layout;
	std::string error;
	threw = false;
	bool ok = false;
	try
	{
		ok = imslice::ParseLayout( good, layout, error );
		imslice::LoadLayoutFile( "bad \xff\xfe name.xml", layout, error );
		imslice::LoadLayoutFile( std::string( "\xed\xa0\x80.xml" ), layout, error );
		imslice::FileStamp( "\xff\xff\xff" );
	}
	catch( ... )
	{
		threw = true;
	}
	Check( !threw, "reading a layout with broken characters never throws" );
	Check( ok, "a layout with odd characters in its names is still read" );

	std::vector< float > pix;
	int rows = imslice::PackPixmap( &layout, 1920, 1080, pix );
	Check( rows >= 1 && (int)pix.size() == imslice::kPixW * imslice::kPixRows * 4, "the pixel map can be filled from it" );

	// PC Stats: the readings thread starts, delivers, stops without waiting, and starts again (as Arena does when a
	// clip with IM PC Stats is stopped and played)
	{
		threw = false;
		imstats::Sample s;
		bool got = false, cpu = false, ram = false;
		try
		{
			for( int round = 0; round < 2; ++round )
			{
				imstats::Acquire();
				for( int k = 0; k < 40 && !( s.seq > 0 && s.cpu >= 0.0f ); ++k )
				{
					std::this_thread::sleep_for( std::chrono::milliseconds( 100 ) );
					imstats::Latest( s );
				}
				got |= s.seq > 0;
				cpu |= s.cpu >= 0.0f && s.cpu <= 100.0f;
				ram |= s.ramTotal > 0.0f && s.ramUsed >= 0.0f && s.ramUsed <= s.ramTotal;
				std::printf( "  stats: cpu %.0f%%, ram %.1f/%.1f GB, app %.2f GB, gpu %.0f%%, vram %.2f/%.2f GB, temp %.0f\n", s.cpu, s.ramUsed,
							 s.ramTotal, s.appRam, s.gpu, s.vramUsed, s.vramTotal, s.gpuTemp );
				auto t0 = std::chrono::steady_clock::now();
				imstats::Release();
				Check( std::chrono::steady_clock::now() - t0 < std::chrono::milliseconds( 500 ), "stopping the PC stats readings does not hold anything up" );
				s = imstats::Sample();
			}
		}
		catch( ... )
		{
			threw = true;
		}
		Check( !threw, "the PC stats readings never throw" );
		Check( got, "PC stats readings arrive" );
		Check( cpu, "the processor reading is between 0 and 100%" );
		Check( ram, "the memory reading is sensible" );
	}

	fs::remove_all( tmp, ec );
	std::printf( g_failed ? "\n%d check(s) FAILED\n" : "\nAll checks passed\n", g_failed );
	return g_failed ? 1 : 0;
}
