@family {"family":"Stats","fid":"IEST","name":"IM PC Stats","kind":"source","group":"Show tools","features":"IM_F_STATS | IM_F_FXALPHA","desc":"IMMINENCE: live computer readings for the show: processor, memory, graphics card load, video memory and temperature, Arena's frame rate and the time, as a footer or header bar, a corner card or a full-screen monitor. Readings are taken on a separate thread twice a second, so they never slow Arena down."}
@common
// ---- PC Stats (prefix st) ----
// The plugin writes the readings as lines of text into uStat: one texel per character, row 0 = top line.
//   r = character code (32..95), g = colour (0 label, 1 value, 2 warning, 3 danger, 4 heading or not available, x50),
//   b = the line's level 0..1 for its bar, a = 1 if the line has a bar. uStatN = (characters in the widest line, lines).
// The characters come from the letter sheet uFont (64 characters, 8 x 8 cells of 128 pixels), like IM Pixel Map's.
uniform sampler2D uStat;
uniform sampler2D uFont;
uniform vec2 uStatN;
vec4 stCell(int x,int y){return texelFetch(uStat,ivec2(x,y),0);}
// one character of code (0..1 texel value) at f (0..1 across its 0.62-wide box, 0..1 up), lh = line height in pixels
float stGlyph(float code,vec2 f,float lh){
  int k=int(code*255.+.5)-32;if(k<=0||k>63)return 0.;
  vec2 tuv=vec2((float(k-(k/8)*8)+.5+(f.x-.5)*.62)/8.,(7.-float(k/8)+f.y)/8.);
  float a=textureLod(uFont,tuv,log2(max(128./lh,1.))).r;
  return smoothstep(.22,.78,a);
}
vec3 stColour(int c,int accent){
  vec3 val=accent==1?vec3(1.,.24,.36):accent==2?vec3(.3,.86,1.):accent==3?vec3(.36,1.,.56):vec3(1.);
  if(c==0)return vec3(.66,.69,.76);
  if(c==2)return vec3(1.,.74,.16);
  if(c==3)return vec3(1.,.27,.25);
  if(c==4)return vec3(.48,.5,.56);
  return val;
}
@style {"id":"st-stats","label":"PC Stats","desc":"Live readings of this computer: processor, memory, graphics card, video memory, temperature, Arena's frame rate and the time, in a bar, a corner card or full screen. Numbers turn yellow, then red, when a reading runs high.","events":[],"weight":"light","params":[["Layout",0,{"steps":["Footer bar","Header bar","Card top left","Card top right","Card bottom left","Card bottom right","Full screen"]}],["Size",0.3],["Panel opacity",0.8],["CPU",1,"toggle"],["Memory (RAM)",1,"toggle"],["GPU load",1,"toggle"],["Video memory (VRAM)",1,"toggle"],["GPU temperature",1,"toggle"],["Frame rate",1,"toggle"],["Clock",1,"toggle"],["Warning colours",1,"toggle"],["Number colour",0,{"steps":["White","Red","Cyan","Green"]}]]}
vec3 fx(vec2 uv){
  vec2 P=uv*uRes;                       // pixels, origin bottom left
  int lay=opt(uP0,7);int accent=opt(uP11,4);
  float n=max(uStatN.x,1.),lines=max(uStatN.y,1.);
  float px=1.;
  // the text block: origin o (bottom left of its last line), line height lh, line step ls, box b0..b1
  float lh,ls;vec2 o,b0,b1;
  if(lay<2){
    float H=mix(.026,.085,uP1)*uRes.y;
    float pad=H*.45;
    lh=min(H*.72,(uRes.x-2.*pad)/(n*.62));ls=lh;
    b0=vec2(0.,lay==0?0.:uRes.y-H);b1=vec2(uRes.x,b0.y+H);
    o=vec2(pad,b0.y+(H-lh)*.5);
  }else if(lay<6){
    lh=mix(.022,.06,uP1)*uRes.y;ls=lh*1.32;
    vec2 sz=vec2(n*.62*lh+lh*1.4,lines*ls+lh*.9);
    float m=lh*.9;
    bool right=lay==3||lay==5,top=lay==2||lay==3;
    b0=vec2(right?uRes.x-m-sz.x:m,top?uRes.y-m-sz.y:m);b1=b0+sz;
    o=b0+vec2(lh*.7,lh*.45);
  }else{
    lh=min(uRes.y/(lines*1.32+1.4),uRes.x/(n*.62+2.))*mix(.55,1.,uP1);ls=lh*1.32;
    vec2 sz=vec2(n*.62*lh+lh*1.4,lines*ls+lh*.9);
    b0=(uRes-sz)*.5;b1=b0+sz;
    o=b0+vec2(lh*.7,lh*.45);
  }
  // background panel (rounded for cards)
  vec2 c=(b0+b1)*.5,hb=(b1-b0)*.5;
  float rr=lay<2?0.:lh*.35;
  float inside=clamp(.5-sdRB(P-c,hb,rr)/px,0.,1.);
  float bgA=inside*uP2*.92;
  vec3 bg=vec3(.035,.04,.055);
  // which character this pixel is in
  float row=floor((o.y+(lines-1.)*ls+lh-P.y)/ls);          // 0 = top line
  float ly=o.y+(lines-1.-row)*ls;                            // bottom of that line
  vec2 f=vec2((P.x-o.x)/(lh*.62),(P.y-ly)/lh);
  float col=floor(f.x);
  vec3 txt=vec3(0.);float ta=0.;
  if(row>=0.&&row<lines&&col>=0.&&col<n&&f.y>=0.&&f.y<=1.){
    vec4 t=stCell(int(col),int(row));
    float g=stGlyph(t.r,vec2(fract(f.x),f.y),lh);
    int ci=int(t.g*255./50.+.5);
    txt=stColour(ci,accent);ta=g;
  }
  // a thin level bar under each card line that has one
  if(lay>=2&&row>=0.&&row<lines){
    vec4 t=stCell(0,int(row));
    if(t.a>.5){
      float x0=o.x+6.*lh*.62,x1=b1.x-lh*.7,yb=ly-lh*.12,hh=max(lh*.055,1.);
      float inBar=step(x0,P.x)*step(P.x,x1)*smoothstep(hh+px,hh,abs(P.y-yb));
      float fill=step(P.x,mix(x0,x1,t.b));
      int sev=int(stCell(6,int(row)).g*255./50.+.5);
      vec3 bc=sev==3?vec3(1.,.27,.25):sev==2?vec3(1.,.74,.16):vec3(.25,.85,.45);
      vec3 barC=mix(vec3(.16,.17,.21),bc,fill);
      txt=mix(barC,txt,ta);ta=max(ta,inBar*inside);
    }
  }
  vec3 outC=bg*bgA*(1.-ta)+txt*ta;
  gA=clamp(bgA+ta*(1.-bgA),0.,1.);
  return outC;
}
