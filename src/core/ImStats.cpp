// See ImStats.h.
#if defined( _WIN32 )
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <dxgi.h>
#include <pdh.h>
#include <pdhmsg.h>
#include <psapi.h>
#ifndef LOAD_LIBRARY_SEARCH_SYSTEM32
#define LOAD_LIBRARY_SEARCH_SYSTEM32 0x00000800
#endif
#if defined( _MSC_VER )
#pragma comment( lib, "pdh.lib" )
#endif
#else
#include <chrono>
#include <condition_variable>
#include <thread>
#include <fstream>
#include <sstream>
#include <unistd.h>
#endif
#include "ImStats.h"
#include "ImGuard.h"
#include <algorithm>
#include <atomic>
#include <cstring>
#include <mutex>
#include <vector>

namespace imstats
{
namespace
{
std::mutex g_sampleMutex;
Sample g_sample;
std::mutex g_lifeMutex;
int g_users = 0;
const double kGB = 1024.0 * 1024.0 * 1024.0;

void Publish( const Sample& s )
{
	std::lock_guard< std::mutex > lock( g_sampleMutex );
	unsigned seq = g_sample.seq + 1;
	g_sample     = s;
	g_sample.seq = seq;
}

#if defined( _WIN32 )
// ------------------------------------------------------------------------------------------------ Windows
// NVIDIA's management library, loaded only if it is installed. Only the few calls used here are declared.
typedef int( __cdecl* NvInit )();
typedef int( __cdecl* NvShutdown )();
typedef int( __cdecl* NvCount )( unsigned int* );
typedef int( __cdecl* NvHandle )( unsigned int, void** );
struct NvUtil
{
	unsigned int gpu, memory;
};
struct NvMem
{
	unsigned long long total, free, used;
};
typedef int( __cdecl* NvGetUtil )( void*, NvUtil* );
typedef int( __cdecl* NvGetMem )( void*, NvMem* );
typedef int( __cdecl* NvGetTemp )( void*, int, unsigned int* );

struct Nvml
{
	HMODULE lib     = nullptr;
	NvShutdown shut = nullptr;
	NvGetUtil util  = nullptr;
	NvGetMem mem    = nullptr;
	NvGetTemp temp  = nullptr;
	std::vector< void* > devices;

	bool Open()
	{
		lib = LoadLibraryExA( "nvml.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32 );
		if( !lib )
			lib = LoadLibraryA( "C:\\Program Files\\NVIDIA Corporation\\NVSMI\\nvml.dll" );
		if( !lib )
			return false;
		NvInit init   = (NvInit)GetProcAddress( lib, "nvmlInit_v2" );
		shut          = (NvShutdown)GetProcAddress( lib, "nvmlShutdown" );
		NvCount count = (NvCount)GetProcAddress( lib, "nvmlDeviceGetCount_v2" );
		NvHandle get  = (NvHandle)GetProcAddress( lib, "nvmlDeviceGetHandleByIndex_v2" );
		util          = (NvGetUtil)GetProcAddress( lib, "nvmlDeviceGetUtilizationRates" );
		mem           = (NvGetMem)GetProcAddress( lib, "nvmlDeviceGetMemoryInfo" );
		temp          = (NvGetTemp)GetProcAddress( lib, "nvmlDeviceGetTemperature" );
		unsigned int n = 0;
		if( !init || !shut || !count || !get || init() != 0 )
		{
			FreeLibrary( lib );
			lib  = nullptr;
			shut = nullptr;
			return false;
		}
		if( count( &n ) == 0 )
			for( unsigned int i = 0; i < n && i < 8; ++i )
			{
				void* h = nullptr;
				if( get( i, &h ) == 0 && h )
					devices.push_back( h );
			}
		if( devices.empty() )
		{
			Close();
			return false;
		}
		return true;
	}
	void Close()
	{
		if( lib )
		{
			if( shut )
				shut();
			FreeLibrary( lib );
		}
		lib = nullptr;
		devices.clear();
	}
	// the busiest card (a show PC with two cards reports the one doing the work)
	void Read( Sample& s )
	{
		float best = -1.0f;
		for( void* d : devices )
		{
			NvUtil u{};
			if( !util || util( d, &u ) != 0 || (float)u.gpu < best )
				continue;
			best = (float)u.gpu;
			s.gpu = best;
			NvMem m{};
			if( mem && mem( d, &m ) == 0 && m.total > 0 )
			{
				s.vramUsed  = (float)( m.used / kGB );
				s.vramTotal = (float)( m.total / kGB );
			}
			unsigned int t = 0;
			if( temp && temp( d, 0, &t ) == 0 && t > 0 && t < 150 )
				s.gpuTemp = (float)t;
		}
	}
};

// Windows' own counters for any graphics card (load and video memory in use, no temperature)
struct Pdh
{
	PDH_HQUERY q        = nullptr;
	PDH_HCOUNTER engine = nullptr, memory = nullptr;
	bool Open()
	{
		if( PdhOpenQueryW( nullptr, 0, &q ) != ERROR_SUCCESS )
			return false;
		if( PdhAddEnglishCounterW( q, L"\\GPU Engine(*engtype_3D)\\Utilization Percentage", 0, &engine ) != ERROR_SUCCESS )
			engine = nullptr;
		if( PdhAddEnglishCounterW( q, L"\\GPU Adapter Memory(*)\\Dedicated Usage", 0, &memory ) != ERROR_SUCCESS )
			memory = nullptr;
		if( !engine && !memory )
		{
			Close();
			return false;
		}
		PdhCollectQueryData( q );
		return true;
	}
	void Close()
	{
		if( q )
			PdhCloseQuery( q );
		q = nullptr;
		engine = memory = nullptr;
	}
	static bool Array( PDH_HCOUNTER c, std::vector< double >& out )
	{
		out.clear();
		DWORD bytes = 0, items = 0;
		if( PdhGetFormattedCounterArrayW( c, PDH_FMT_DOUBLE | PDH_FMT_NOCAP100, &bytes, &items, nullptr ) != (PDH_STATUS)PDH_MORE_DATA || !bytes )
			return false;
		std::vector< unsigned char > buf( bytes );
		auto* v = (PDH_FMT_COUNTERVALUE_ITEM_W*)buf.data();
		if( PdhGetFormattedCounterArrayW( c, PDH_FMT_DOUBLE | PDH_FMT_NOCAP100, &bytes, &items, v ) != ERROR_SUCCESS )
			return false;
		for( DWORD i = 0; i < items; ++i )
			if( v[ i ].FmtValue.CStatus == ERROR_SUCCESS || v[ i ].FmtValue.CStatus == PDH_CSTATUS_NEW_DATA )
				out.push_back( v[ i ].FmtValue.doubleValue );
		return true;
	}
	void Read( Sample& s, float vramTotal )
	{
		if( !q || PdhCollectQueryData( q ) != ERROR_SUCCESS )
			return;
		std::vector< double > v;
		if( engine && Array( engine, v ) )
		{
			double sum = 0.0;
			for( double x : v )
				sum += std::max( 0.0, x );
			s.gpu = (float)std::min( 100.0, sum );
		}
		if( memory && Array( memory, v ) && !v.empty() )
		{
			s.vramUsed = (float)( *std::max_element( v.begin(), v.end() ) / kGB );
			if( vramTotal > 0.0f )
				s.vramTotal = vramTotal;
		}
	}
};

// the video memory of the biggest graphics card, from DXGI (loaded at run time, so nothing extra to link)
float VramTotalGB()
{
	typedef HRESULT( WINAPI * Create )( REFIID, void** );
	HMODULE dxgi = LoadLibraryExA( "dxgi.dll", nullptr, LOAD_LIBRARY_SEARCH_SYSTEM32 );
	if( !dxgi )
		return -1.0f;
	float best        = -1.0f;
	Create create     = (Create)GetProcAddress( dxgi, "CreateDXGIFactory1" );
	IDXGIFactory1* f  = nullptr;
	if( create && SUCCEEDED( create( __uuidof( IDXGIFactory1 ), (void**)&f ) ) && f )
	{
		for( UINT i = 0; i < 8; ++i )
		{
			IDXGIAdapter1* a = nullptr;
			if( FAILED( f->EnumAdapters1( i, &a ) ) || !a )
				break;
			DXGI_ADAPTER_DESC1 d;
			std::memset( &d, 0, sizeof( d ) );
			if( SUCCEEDED( a->GetDesc1( &d ) ) && !( d.Flags & DXGI_ADAPTER_FLAG_SOFTWARE ) )
				best = std::max( best, (float)( d.DedicatedVideoMemory / kGB ) );
			a->Release();
		}
		f->Release();
	}
	FreeLibrary( dxgi );
	return best;
}

unsigned long long Ft( const FILETIME& f ) { return ( (unsigned long long)f.dwHighDateTime << 32 ) | f.dwLowDateTime; }

struct Ctx
{
	std::atomic< bool > stop{ false };
	HMODULE self = nullptr;
};

void Loop( Ctx* c )
{
	Nvml nv;
	Pdh pdh;
	bool haveNv  = nv.Open();
	bool havePdh = !haveNv && pdh.Open();
	float vramTotal = haveNv ? -1.0f : VramTotalGB();
	unsigned long long pi = 0, pk = 0, pu = 0;
	bool first = true;
	while( !c->stop.load() )
	{
		Sample s;
		FILETIME fi, fk, fu;
		if( GetSystemTimes( &fi, &fk, &fu ) )
		{
			unsigned long long i = Ft( fi ), k = Ft( fk ), u = Ft( fu );
			if( !first )
			{
				unsigned long long di = i - pi, dt = ( k - pk ) + ( u - pu );// kernel time includes idle time
				if( dt > 0 )
					s.cpu = (float)( 100.0 * ( 1.0 - (double)di / (double)dt ) );
			}
			pi = i, pk = k, pu = u;
		}
		MEMORYSTATUSEX m;
		m.dwLength = sizeof( m );
		if( GlobalMemoryStatusEx( &m ) )
		{
			s.ramTotal = (float)( m.ullTotalPhys / kGB );
			s.ramUsed  = (float)( ( m.ullTotalPhys - m.ullAvailPhys ) / kGB );
		}
		PROCESS_MEMORY_COUNTERS_EX pm;
		if( K32GetProcessMemoryInfo( GetCurrentProcess(), (PROCESS_MEMORY_COUNTERS*)&pm, sizeof( pm ) ) )
			s.appRam = (float)( pm.PrivateUsage / kGB );
		if( haveNv )
			nv.Read( s );
		else if( havePdh )
			pdh.Read( s, vramTotal );
		if( s.cpu >= 0.0f )
			s.cpu = std::min( 100.0f, std::max( 0.0f, s.cpu ) );
		if( !first )
			Publish( s );
		first = false;
		for( int k = 0; k < 5 && !c->stop.load(); ++k )
			Sleep( 100 );
	}
	nv.Close();
	pdh.Close();
}

// A fault inside a driver library is caught here, written to the log, and the readings stop (Arena keeps running).
// This function holds no C++ objects, so it may use __try.
void GuardedLoop( Ctx* c )
{
#if defined( _MSC_VER )
	__try
	{
		Loop( c );
	}
	__except( EXCEPTION_EXECUTE_HANDLER )
	{
		imguard::Note( "IM PC Stats", "a fault while reading the computer's stats: the readings stop until Arena restarts" );
	}
#else
	Loop( c );
#endif
}

DWORD WINAPI ThreadMain( LPVOID p )
{
	Ctx* c       = (Ctx*)p;
	HMODULE self = c->self;
	GuardedLoop( c );
	// c is left allocated on purpose (a few bytes): Stop may still be setting its flag at this moment
	// the thread holds its own reference to this plugin file, so Windows can never unload the file under it,
	// even if Arena unloads plugins without stopping them first; it lets go of it as it ends
	if( self )
		FreeLibraryAndExitThread( self, 0 );
	return 0;
}

Ctx* g_ctx = nullptr;

void Start()
{
	Ctx* c       = new Ctx();
	HMODULE self = nullptr;
	if( GetModuleHandleExA( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCSTR)&ThreadMain, &self ) )
		c->self = self;
	HANDLE h = CreateThread( nullptr, 0, ThreadMain, c, 0, nullptr );
	if( !h )
	{
		if( self )
			FreeLibrary( self );
		delete c;
		return;
	}
	SetThreadPriority( h, THREAD_PRIORITY_BELOW_NORMAL );
	CloseHandle( h );
	g_ctx = c;
}
void Stop()
{
	// the thread sees the flag within a tenth of a second and ends by itself; nothing here waits for it
	if( g_ctx )
		g_ctx->stop = true;
	g_ctx = nullptr;
}
#else
// ------------------------------------------------------------------------------------------------ Linux (test host)
std::thread g_thread;
std::atomic< bool > g_stop{ false };

void Loop()
{
	unsigned long long pIdle = 0, pTotal = 0;
	bool first = true;
	while( !g_stop.load() )
	{
		Sample s;
		std::ifstream st( "/proc/stat" );
		std::string cpu;
		unsigned long long v[ 8 ] = { 0 }, total = 0;
		if( st >> cpu )
		{
			for( auto& x : v )
				st >> x;
			for( auto x : v )
				total += x;
			unsigned long long idle = v[ 3 ] + v[ 4 ];
			if( !first && total > pTotal )
				s.cpu = (float)( 100.0 * ( 1.0 - (double)( idle - pIdle ) / (double)( total - pTotal ) ) );
			pIdle  = idle;
			pTotal = total;
		}
		std::ifstream mi( "/proc/meminfo" );
		std::string key;
		unsigned long long kb, memTotal = 0, memAvail = 0;
		std::string unit;
		while( mi >> key >> kb )
		{
			std::getline( mi, unit );
			if( key == "MemTotal:" )
				memTotal = kb;
			else if( key == "MemAvailable:" )
				memAvail = kb;
		}
		if( memTotal )
		{
			s.ramTotal = (float)( memTotal * 1024.0 / kGB );
			s.ramUsed  = (float)( ( memTotal - memAvail ) * 1024.0 / kGB );
		}
		std::ifstream sm( "/proc/self/statm" );
		unsigned long long pages = 0, rss = 0;
		if( sm >> pages >> rss )
			s.appRam = (float)( rss * (double)sysconf( _SC_PAGESIZE ) / kGB );
		if( s.cpu >= 0.0f )
			s.cpu = std::min( 100.0f, std::max( 0.0f, s.cpu ) );
		if( !first )
			Publish( s );
		first = false;
		for( int k = 0; k < 5 && !g_stop.load(); ++k )
			std::this_thread::sleep_for( std::chrono::milliseconds( 100 ) );
	}
}
void Start()
{
	g_stop   = false;
	g_thread = std::thread( Loop );
}
void Stop()
{
	g_stop = true;
	if( g_thread.joinable() )
		g_thread.join();
}
#endif
}// namespace

void Acquire()
{
	std::lock_guard< std::mutex > lock( g_lifeMutex );
	if( g_users++ == 0 )
	{
		try
		{
			Start();
		}
		catch( ... )
		{
		}
	}
}

void Release()
{
	std::lock_guard< std::mutex > lock( g_lifeMutex );
	if( g_users > 0 && --g_users == 0 )
		Stop();
}

bool Latest( Sample& out )
{
	std::unique_lock< std::mutex > lock( g_sampleMutex, std::try_to_lock );
	if( !lock.owns_lock() )
		return false;
	out = g_sample;
	return true;
}
}// namespace imstats
