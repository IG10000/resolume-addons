#include "ImSlices.h"
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <mutex>
#include <sstream>

#if defined( _WIN32 )
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <shlobj.h>
#endif

namespace fs = std::filesystem;

namespace imslice
{
namespace
{
// ------------------------------------------------------------------ a small, forgiving XML reader
struct Node
{
	std::string tag;
	std::vector< std::pair< std::string, std::string > > attrs;
	std::vector< Node > kids;
	const char* Attr( const char* name ) const
	{
		for( const auto& a : attrs )
			if( a.first == name )
				return a.second.c_str();
		return nullptr;
	}
};

std::string Decode( const std::string& s )
{
	std::string o;
	o.reserve( s.size() );
	for( size_t i = 0; i < s.size(); ++i )
	{
		if( s[ i ] == '&' )
		{
			size_t e = s.find( ';', i );
			if( e != std::string::npos && e - i < 10 )
			{
				std::string ent = s.substr( i + 1, e - i - 1 );
				const char* rep = ent == "amp" ? "&" : ent == "lt" ? "<" : ent == "gt" ? ">" : ent == "quot" ? "\"" : ent == "apos" ? "'" : nullptr;
				if( rep )
				{
					o += rep;
					i = e;
					continue;
				}
				if( !ent.empty() && ent[ 0 ] == '#' )
				{
					long c = ent.size() > 1 && ( ent[ 1 ] == 'x' || ent[ 1 ] == 'X' ) ? std::strtol( ent.c_str() + 2, nullptr, 16 ) : std::strtol( ent.c_str() + 1, nullptr, 10 );
					if( c > 0 && c < 0x80 )
						o += (char)c;
					else if( c >= 0x80 && c < 0x800 )
					{
						o += (char)( 0xC0 | ( c >> 6 ) );
						o += (char)( 0x80 | ( c & 0x3F ) );
					}
					else if( c >= 0x800 && c < 0x10000 )
					{
						o += (char)( 0xE0 | ( c >> 12 ) );
						o += (char)( 0x80 | ( ( c >> 6 ) & 0x3F ) );
						o += (char)( 0x80 | ( c & 0x3F ) );
					}
					i = e;
					continue;
				}
			}
		}
		o += s[ i ];
	}
	return o;
}

class Parser
{
public:
	explicit Parser( const std::string& t ) :
		s( t )
	{
	}
	void ParseChildren( Node& parent, int depth )
	{
		while( i < s.size() )
		{
			size_t lt = s.find( '<', i );
			if( lt == std::string::npos )
			{
				i = s.size();
				return;
			}
			i = lt;
			if( s.compare( i, 4, "<!--" ) == 0 )
			{
				size_t e = s.find( "-->", i );
				i        = e == std::string::npos ? s.size() : e + 3;
				continue;
			}
			if( s.compare( i, 2, "<?" ) == 0 || s.compare( i, 2, "<!" ) == 0 )
			{
				size_t e = s.find( '>', i );
				i        = e == std::string::npos ? s.size() : e + 1;
				continue;
			}
			if( s.compare( i, 2, "</" ) == 0 )
			{
				size_t e = s.find( '>', i );
				i        = e == std::string::npos ? s.size() : e + 1;
				return;
			}
			Node n;
			++i;
			while( i < s.size() && !std::isspace( (unsigned char)s[ i ] ) && s[ i ] != '>' && s[ i ] != '/' )
				n.tag += s[ i++ ];
			bool selfClosed = false;
			while( i < s.size() )
			{
				while( i < s.size() && std::isspace( (unsigned char)s[ i ] ) )
					++i;
				if( i >= s.size() )
					break;
				if( s[ i ] == '/' )
				{
					selfClosed = true;
					size_t e   = s.find( '>', i );
					i          = e == std::string::npos ? s.size() : e + 1;
					break;
				}
				if( s[ i ] == '>' )
				{
					++i;
					break;
				}
				std::string an;
				while( i < s.size() && s[ i ] != '=' && s[ i ] != '>' && s[ i ] != '/' && !std::isspace( (unsigned char)s[ i ] ) )
					an += s[ i++ ];
				while( i < s.size() && std::isspace( (unsigned char)s[ i ] ) )
					++i;
				std::string av;
				if( i < s.size() && s[ i ] == '=' )
				{
					++i;
					while( i < s.size() && std::isspace( (unsigned char)s[ i ] ) )
						++i;
					if( i < s.size() && ( s[ i ] == '"' || s[ i ] == '\'' ) )
					{
						char q   = s[ i++ ];
						size_t e = s.find( q, i );
						if( e == std::string::npos )
							e = s.size();
						av = s.substr( i, e - i );
						i  = std::min( s.size(), e + 1 );
					}
				}
				if( !an.empty() )
					n.attrs.push_back( { an, Decode( av ) } );
			}
			if( !selfClosed && depth < 64 )
				ParseChildren( n, depth + 1 );
			parent.kids.push_back( std::move( n ) );
		}
	}

private:
	const std::string& s;
	size_t i = 0;
};

void FindAll( const Node& n, const char* tag, std::vector< const Node* >& out )
{
	if( n.tag == tag )
		out.push_back( &n );
	for( const auto& k : n.kids )
		FindAll( k, tag, out );
}
const Node* Child( const Node& n, const char* tag, const char* nameAttr = nullptr )
{
	for( const auto& k : n.kids )
		if( k.tag == tag && ( !nameAttr || ( k.Attr( "name" ) && std::strcmp( k.Attr( "name" ), nameAttr ) == 0 ) ) )
			return &k;
	return nullptr;
}
std::string Trim( const std::string& s )
{
	size_t a = s.find_first_not_of( " \t\r\n" );
	if( a == std::string::npos )
		return std::string();
	size_t b = s.find_last_not_of( " \t\r\n" );
	return s.substr( a, b - a + 1 );
}

bool ReadFile( const fs::path& p, std::string& out, size_t limit = 64u << 20 )
{
	std::ifstream f( p, std::ios::binary );
	if( !f )
		return false;
	std::ostringstream ss;
	ss << f.rdbuf();
	out = ss.str();
	if( out.size() > limit )
		out.resize( limit );
	return true;
}

fs::path U8( const std::string& s )
{
	return fs::u8path( s );
}
std::string ToU8( const fs::path& p )
{
	auto u = p.u8string();
	return std::string( u.begin(), u.end() );
}

fs::path DocumentsDir()
{
	if( const char* e = std::getenv( "IMMINENCE_DOCS" ) )
		return U8( e );
#if defined( _WIN32 )
	wchar_t buf[ MAX_PATH ] = { 0 };
	if( SUCCEEDED( SHGetFolderPathW( nullptr, CSIDL_PERSONAL, nullptr, 0, buf ) ) )
		return fs::path( buf );
	if( const wchar_t* up = _wgetenv( L"USERPROFILE" ) )
		return fs::path( up ) / L"Documents";
	return fs::path();
#else
	const char* h = std::getenv( "HOME" );
	return h ? fs::path( h ) / "Documents" : fs::path();
#endif
}

std::string Lower( std::string s )
{
	for( auto& c : s )
		c = (char)std::tolower( (unsigned char)c );
	return s;
}
}// namespace

// ------------------------------------------------------------------ parse
bool ParseLayout( const std::string& xml, Layout& out, std::string& error )
{
	out = Layout();
	Node root;
	Parser( xml ).ParseChildren( root, 0 );
	std::vector< const Node* > sizes;
	FindAll( root, "CurrentCompositionTextureSize", sizes );
	if( !sizes.empty() )
	{
		const char* w = sizes[ 0 ]->Attr( "width" );
		const char* h = sizes[ 0 ]->Attr( "height" );
		out.W         = w ? std::atof( w ) : 0;
		out.H         = h ? std::atof( h ) : 0;
	}
	if( !( out.W > 0 && out.H > 0 ) )
	{
		error = "No composition size in this file";
		return false;
	}
	std::vector< const Node* > screens;
	FindAll( root, "Screen", screens );
	std::vector< Slice > all;
	for( const Node* scr : screens )
	{
		const Node* layers = Child( *scr, "layers" );
		if( !layers )
			continue;
		std::string screenName = Trim( scr->Attr( "name" ) ? scr->Attr( "name" ) : "" );
		for( const Node& el : layers->kids )
		{
			if( el.tag != "Slice" && el.tag != "Polygon" )
				continue;
			Slice sl;
			sl.name   = el.tag;
			sl.screen = screenName;
			if( const Node* common = Child( el, "Params", "Common" ) )
				for( const Node& p : common->kids )
				{
					const char* n = p.Attr( "name" );
					const char* v = p.Attr( "value" );
					if( n && v && std::strcmp( n, "Name" ) == 0 && !Trim( v ).empty() )
						sl.name = Trim( v );
					if( n && v && std::strcmp( n, "Enabled" ) == 0 )
						sl.enabled = std::strcmp( v, "0" ) != 0;
				}
			const Node* shape = nullptr;
			if( const Node* contour = Child( el, "InputContour" ) )
				shape = Child( *contour, "points" );
			if( !shape )
				shape = Child( el, "InputRect" );
			if( !shape )
				continue;
			for( const Node& v : shape->kids )
				if( v.tag == "v" && v.Attr( "x" ) && v.Attr( "y" ) )
				{
					sl.xy.push_back( std::atof( v.Attr( "x" ) ) );
					sl.xy.push_back( std::atof( v.Attr( "y" ) ) );
				}
			if( sl.xy.size() >= 6 )
				all.push_back( std::move( sl ) );
		}
	}
	if( all.empty() )
	{
		error = "No slices in this file";
		return false;
	}
	// two slices with the same name on different screens: add the screen name
	for( auto& s : all )
	{
		int same = 0;
		for( const auto& t : all )
			same += t.name == s.name;
		if( same > 1 && !s.screen.empty() )
			s.name = s.screen + " - " + s.name;
	}
	out.total = (int)all.size();
	if( (int)all.size() > kRows )
		all.resize( kRows );
	out.slices = std::move( all );
	return true;
}

bool LoadLayoutFile( const std::string& path, Layout& out, std::string& error )
{
	std::string text;
	fs::path p = U8( path );
	if( path.empty() || !ReadFile( p, text ) )
	{
		error = "Could not open the file";
		return false;
	}
	if( !ParseLayout( text, out, error ) )
		return false;
	out.name = ToU8( p.stem() );
	return true;
}

long long FileStamp( const std::string& path )
{
	if( path.empty() )
		return 0;
	std::error_code ec;
	fs::path p = U8( path );
	auto t     = fs::last_write_time( p, ec );
	if( ec )
		return 0;
	auto sz = fs::file_size( p, ec );
	if( ec )
		sz = 0;
	return (long long)t.time_since_epoch().count() ^ ( (long long)sz << 40 );
}

std::string FindArenaLayout()
{
	fs::path base = DocumentsDir() / "Resolume Arena";
	std::error_code ec;
	if( !fs::is_directory( base, ec ) )
		return std::string();

	// every saved preset that holds slices
	std::vector< fs::path > presets;
	fs::path presetDir = base / "Presets";
	if( fs::is_directory( presetDir, ec ) )
	{
		for( auto it = fs::recursive_directory_iterator( presetDir, fs::directory_options::skip_permission_denied, ec );
			 !ec && it != fs::recursive_directory_iterator(); it.increment( ec ) )
		{
			if( it.depth() > 3 )
			{
				it.disable_recursion_pending();
				continue;
			}
			if( !it->is_regular_file( ec ) || Lower( ToU8( it->path().extension() ) ) != ".xml" )
				continue;
			// remember which files are Advanced Output presets, so each file is only opened again after it changes
			static std::mutex cacheMutex;
			static std::map< std::string, std::pair< long long, bool > > cache;
			std::string key = ToU8( it->path() );
			long long stamp = FileStamp( key );
			bool isPreset   = false;
			{
				std::lock_guard< std::mutex > lock( cacheMutex );
				auto c = cache.find( key );
				if( c != cache.end() && c->second.first == stamp )
					isPreset = c->second.second;
				else
				{
					std::string head;
					std::ifstream f( it->path(), std::ios::binary );
					head.resize( 4096 );
					f.read( &head[ 0 ], (std::streamsize)head.size() );
					head.resize( (size_t)f.gcount() );
					isPreset     = head.find( "<ScreenSetup" ) != std::string::npos;
					cache[ key ] = { stamp, isPreset };
				}
			}
			if( isPreset )
				presets.push_back( it->path() );
		}
	}

	// Arena's own note of the current setup
	fs::path prefs = base / "Preferences" / "AdvancedOutput.xml";
	std::string text;
	if( ReadFile( prefs, text, 8u << 20 ) )
	{
		if( text.find( "<Slice" ) != std::string::npos || text.find( "<Polygon" ) != std::string::npos )
		{
			Layout l;
			std::string err;
			if( ParseLayout( text, l, err ) )
				return ToU8( prefs );
		}
		// any quoted value or text that names a preset
		std::vector< std::string > values;
		for( size_t i = 0; i < text.size(); ++i )
		{
			char q = text[ i ];
			if( q == '"' || q == '\'' || q == '>' )
			{
				char endc = q == '>' ? '<' : q;
				size_t e  = text.find( endc, i + 1 );
				if( e == std::string::npos )
					break;
				std::string v = Trim( Decode( text.substr( i + 1, e - i - 1 ) ) );
				if( !v.empty() && v.size() < 1024 )
					values.push_back( v );
				i = q == '>' ? e - 1 : e;
			}
		}
		for( const auto& v : values )
		{
			if( Lower( v ).size() > 4 && Lower( v ).compare( v.size() - 4, 4, ".xml" ) == 0 && fs::is_regular_file( U8( v ), ec ) )
				return v;
		}
		for( const auto& v : values )
		{
			std::string lv = Lower( v );
			for( const auto& p : presets )
			{
				std::string stem = Lower( ToU8( p.stem() ) ), file = Lower( ToU8( p.filename() ) );
				if( lv == stem || lv == file || ( lv.size() > file.size() && lv.compare( lv.size() - file.size(), file.size(), file ) == 0 ) )
					return ToU8( p );
			}
		}
	}

	// otherwise: the preset saved most recently
	fs::path best;
	fs::file_time_type bestT{};
	for( const auto& p : presets )
	{
		auto t = fs::last_write_time( p, ec );
		if( !ec && ( best.empty() || t > bestT ) )
		{
			best  = p;
			bestT = t;
		}
	}
	return best.empty() ? std::string() : ToU8( best );
}

// ------------------------------------------------------------------ outlines
namespace
{
struct Pt
{
	double x, y;
	bool corner;
};
struct OutlineOut
{
	std::vector< double > u, v, cum;// points in uv (0..1, y up) and the outline length up to each point
	std::vector< double > corners;   // outline length at each corner
	double L = 0;                    // whole outline length (picture units: height = 1)
	double box[ 4 ] = { 0, 0, 0, 0 };// bounding box in uv
};
}// namespace

static void Outline( const Slice& sl, double W, double H, double round, OutlineOut& o )
{
	double A = W / H;
	std::vector< Pt > P;
	for( size_t i = 0; i + 1 < sl.xy.size(); i += 2 )
		P.push_back( { ( sl.xy[ i ] - W / 2 ) / H, ( H / 2 - sl.xy[ i + 1 ] ) / H, false } );
	std::vector< Pt > Q;
	for( size_t i = 0; i < P.size(); ++i )
	{
		const Pt& q = P[ ( i + P.size() - 1 ) % P.size() ];
		if( std::hypot( P[ i ].x - q.x, P[ i ].y - q.y ) > 1e-5 )
			Q.push_back( P[ i ] );
	}
	P = Q;
	if( P.size() < 3 )
		return;
	double area = 0;
	for( size_t i = 0; i < P.size(); ++i )
	{
		const Pt& q = P[ ( i + 1 ) % P.size() ];
		area += P[ i ].x * q.y - q.x * P[ i ].y;
	}
	if( area > 0 )
		std::reverse( P.begin(), P.end() );
	while( P.size() > 62 )
	{
		std::vector< Pt > H2;
		for( size_t i = 0; i < P.size(); i += 2 )
			H2.push_back( P[ i ] );
		P = H2;
	}
	int nv = (int)P.size();
	int K  = 0;
	if( round > 0.001 )
	{
		K = std::min( 14, 2 * ( ( 62 / nv - 1 ) / 2 ) );
		if( K < 2 )
			K = 0;
	}
	std::vector< Pt > out;
	for( int i = 0; i < nv; ++i )
	{
		const Pt &V = P[ i ], &Pp = P[ ( i + nv - 1 ) % nv ], &Pn = P[ ( i + 1 ) % nv ];
		double lp = std::hypot( V.x - Pp.x, V.y - Pp.y ), ln = std::hypot( Pn.x - V.x, Pn.y - V.y );
		double dpx = ( V.x - Pp.x ) / lp, dpy = ( V.y - Pp.y ) / lp, dnx = ( Pn.x - V.x ) / ln, dny = ( Pn.y - V.y ) / ln;
		bool corner = dpx * dnx + dpy * dny < std::cos( 0.35 );
		double t    = round * round * 0.5 * std::min( lp, ln );
		if( K && corner && t > 1e-6 )
		{
			double ax = V.x - dpx * t, ay = V.y - dpy * t, bx = V.x + dnx * t, by = V.y + dny * t;
			for( int k = 0; k <= K; ++k )
			{
				double s = (double)k / K, u = 1 - s;
				out.push_back( { u * u * ax + 2 * s * u * V.x + s * s * bx, u * u * ay + 2 * s * u * V.y + s * s * by, k * 2 == K } );
			}
		}
		else
			out.push_back( { V.x, V.y, corner } );
	}
	double minx = 1e9, maxx = -1e9, miny = 1e9, maxy = -1e9;
	for( const auto& p : out )
	{
		minx = std::min( minx, p.x );
		maxx = std::max( maxx, p.x );
		miny = std::min( miny, p.y );
		maxy = std::max( maxy, p.y );
	}
	// start at the point nearest the top middle
	double Tx = ( minx + maxx ) / 2, Ty = maxy;
	int bj    = 0;
	double bt = 0, bd = 1e9;
	int n     = (int)out.size();
	for( int j = 0; j < n; ++j )
	{
		const Pt &a = out[ j ], &b = out[ ( j + 1 ) % n ];
		double ex = b.x - a.x, ey = b.y - a.y;
		double t = std::max( 0.0, std::min( 1.0, ( ( Tx - a.x ) * ex + ( Ty - a.y ) * ey ) / std::max( ex * ex + ey * ey, 1e-12 ) ) );
		double d = std::hypot( a.x + ex * t - Tx, a.y + ey * t - Ty );
		if( d < bd )
		{
			bd = d;
			bj = j;
			bt = t;
		}
	}
	const Pt a = out[ bj ], b = out[ ( bj + 1 ) % n ];
	std::vector< Pt > r;
	for( int j = bj + 1; j < n; ++j )
		r.push_back( out[ j ] );
	for( int j = 0; j <= bj; ++j )
		r.push_back( out[ j ] );
	if( bt > 1e-4 && bt < 1 - 1e-4 )
		r.insert( r.begin(), Pt{ a.x + ( b.x - a.x ) * bt, a.y + ( b.y - a.y ) * bt, false } );
	else if( bt <= 1e-4 )
	{
		r.pop_back();
		r.insert( r.begin(), a );
	}
	if( (int)r.size() > kMaxPoints )
		r.resize( kMaxPoints );
	double cum = 0;
	for( size_t j = 0; j < r.size(); ++j )
	{
		if( j )
			cum += std::hypot( r[ j ].x - r[ j - 1 ].x, r[ j ].y - r[ j - 1 ].y );
		if( r[ j ].corner && o.corners.size() < 16 )
			o.corners.push_back( cum );
		o.u.push_back( r[ j ].x / A + 0.5 );
		o.v.push_back( r[ j ].y + 0.5 );
		o.cum.push_back( cum );
	}
	o.L      = cum + std::hypot( r.front().x - r.back().x, r.front().y - r.back().y );
	o.box[ 0 ] = minx / A + 0.5;
	o.box[ 1 ] = miny + 0.5;
	o.box[ 2 ] = maxx / A + 0.5;
	o.box[ 3 ] = maxy + 0.5;
}

void Pack( const Layout& layout, const std::vector< bool >& on, float round, std::vector< float >& data )
{
	data.assign( (size_t)kTexW * kRows * 4, 0.0f );
	for( size_t r = 0; r < layout.slices.size() && r < (size_t)kRows; ++r )
	{
		OutlineOut o;
		Outline( layout.slices[ r ], layout.W, layout.H, round, o );
		if( o.u.size() < 3 )
			continue;
		float* row = &data[ r * kTexW * 4 ];
		row[ 0 ]   = (float)o.u.size();
		row[ 1 ]   = (float)o.L;
		row[ 2 ]   = (float)o.corners.size();
		row[ 3 ]   = ( r < on.size() && on[ r ] ) ? 1.0f : 0.0f;
		for( int k = 0; k < 4; ++k )
			row[ 4 + k ] = (float)o.box[ k ];
		for( size_t j = 0; j < o.u.size(); ++j )
		{
			row[ ( 2 + j ) * 4 + 0 ] = (float)o.u[ j ];
			row[ ( 2 + j ) * 4 + 1 ] = (float)o.v[ j ];
			row[ ( 2 + j ) * 4 + 2 ] = (float)o.cum[ j ];
		}
		for( size_t k = 0; k < o.corners.size(); ++k )
			row[ ( 66 + k ) * 4 ] = (float)o.corners[ k ];
	}
}
}// namespace imslice
