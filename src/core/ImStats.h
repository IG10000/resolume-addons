#pragma once
// Live computer readings for IM PC Stats: processor, memory, graphics card load, video memory and temperature.
//
// The readings are taken on a background thread twice a second, never on Arena's drawing thread, so a slow Windows
// counter or driver call can never stall a frame. The drawing thread only copies the latest values (and skips the copy
// if the thread happens to be writing at that moment). Every reading that a computer cannot give stays at -1 and is
// shown as "--".
//
// Windows: processor and memory from the system, the graphics card from NVIDIA's own library (nvml.dll, installed with
// the NVIDIA driver) when there is one, otherwise from the Windows performance counters (load and video memory, no
// temperature). Linux (the test host): processor and memory from /proc.
namespace imstats
{
struct Sample
{
	float cpu       = -1.0f;// whole processor, percent
	float ramUsed   = -1.0f;// GB in use on the computer
	float ramTotal  = -1.0f;// GB installed
	float appRam    = -1.0f;// GB used by this program (Arena)
	float gpu       = -1.0f;// graphics card load, percent
	float gpuTemp   = -1.0f;// degrees C
	float vramUsed  = -1.0f;// GB
	float vramTotal = -1.0f;// GB
	unsigned seq    = 0;    // goes up with every new reading
};

// The first instance that needs readings starts the thread; the last one to let go stops it.
void Acquire();
void Release();
// Copies the newest readings into out. Never waits: returns false if they were being written just then.
bool Latest( Sample& out );
}// namespace imstats
