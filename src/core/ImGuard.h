#pragma once
// A safety net around every call Arena makes into an IMMINENCE plugin (plugMain in FFGL.cpp goes through here).
//
// Without it, any error inside a plugin (a C++ exception, a bad memory read, a crash inside the graphics driver while
// it compiles or draws one of our shaders) takes the whole of Arena down with it, which is what "Arena closes at
// start-up while the plugin is in Extra Effects" looks like. With it:
//   - the error is caught, the call returns FF_FAIL, and Arena keeps running;
//   - the instance that failed stops drawing (Arena shows nothing for it) instead of failing again every frame;
//   - one line about it goes to %APPDATA%\IMMINENCE\IMMINENCE-log.txt: which plugin, what Arena asked it to do, and
//     what went wrong (with the module and offset for a hardware fault).
// The log also gets a short line when each plugin loads and when an instance first starts and first draws, so even a
// crash nothing can catch (the driver killing the process, a GPU reset) leaves the last step it reached on disk.
#include <ffgl/FFGL.h>

namespace imguard
{
typedef FFMixed ( *PlugMainFn )( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID );

// Calls fn and catches everything it throws or faults on. name16: the plugin's name, at most 16 characters (FFGL style).
FFMixed Call( PlugMainFn fn, FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID, const char* name16 );

// One line in the log (also used by the plugin for notes worth keeping, like a layout file it could not read).
void Note( const char* name16, const char* text );

// Errors caught since the plugin loaded (all instances). Used by the tests.
int FaultCount();

// Where the log goes (empty when it can't be written).
const char* LogPath();
}// namespace imguard
