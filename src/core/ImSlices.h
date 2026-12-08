#pragma once
// Reads Arena's Advanced Output slices (a saved preset .xml) and turns every slice into an outline the shaders can
// trace: rounded corners, starting at the top middle, running clockwise. The browser preview does exactly the same
// steps in JavaScript (preview/index.html, sliceOutline), so the page and Arena draw the same shapes.
#include <string>
#include <vector>

namespace imslice
{
const int kRows      = 16;// slices a plugin can show
const int kTexW      = 82;// texels per slice row: header, bounding box, 64 points, 16 corners
const int kMaxPoints = 64;

struct Slice
{
	std::string name;
	std::string screen;
	bool enabled = true;
	std::vector< double > xy;// x0, y0, x1, y1, ... in composition pixels (y down)
	// for the pixel map: the slice's input rectangle and where it lands on the output (4 corners each, same order)
	std::vector< double > inRect, outRect;
	bool contour = false;// xy is a free shape (InputContour), not the rectangle
};

struct Layout
{
	std::string name;// file name without .xml
	double W = 0, H = 0;// composition size
	int total = 0;// slices in the file (only the first kRows are used)
	std::vector< Slice > slices;
	std::vector< Slice > all;// every slice, up to kPixRows (IM Pixel Map)
};

const int kPixRows = 64;// slices the pixel map can show
const int kPixW    = 96;// texels per pixel-map row (see PackPixmap)

// Parses the text of an Advanced Output preset. Returns false (and an explanation in error) if it has no slices.
bool ParseLayout( const std::string& xml, Layout& out, std::string& error );
bool LoadLayoutFile( const std::string& path, Layout& out, std::string& error );

// The preset Arena is using now: read from Documents\Resolume Arena\Preferences\AdvancedOutput.xml when it points to one,
// otherwise the most recently saved preset under Documents\Resolume Arena\Presets. Empty if none is found.
// "self" is set when the preferences file itself holds the slices.
std::string FindArenaLayout();

// A value that changes whenever the file is saved again (time and size), 0 if it does not exist.
long long FileStamp( const std::string& path );

// Fills kTexW x kRows RGBA floats for the shader. on[i] says whether slice i is switched on. round is 0..1.
void Pack( const Layout& layout, const std::vector< bool >& on, float round, std::vector< float >& data );

// Fills kPixW x kPixRows RGBA floats for IM Pixel Map: every slice's input corners, its real output size in LED pixels,
// its shape and three lines of text (name, size, details). With no layout (or an empty one) one row describes the whole
// picture of W x H. Returns the number of rows filled. The browser preview does the same (preview/index.html, packPixmap).
int PackPixmap( const Layout* layout, int W, int H, std::vector< float >& data );
}// namespace imslice
