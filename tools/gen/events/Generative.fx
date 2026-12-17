@family {"family":"Generative","fid":"IEGN","name":"IM Generative","kind":"source","group":"Generative","desc":"IMMINENCE: living generative art on black: flow lines, reaction blooms, glowing cells, liquid chrome, ink in water, silk ribbons, a woven truchet, plasma, a bounded fractal dive, wave interference, dot-matrix waves and contour maps."}
@common
// ---- Generative helpers (prefix gn) ----
vec3 gnTone(vec3 c,float e){c=1.-exp(-max(c,0.)*e*1.2);return c*(1.+(h21(gl_FragCoord.xy+fract(uTime*7.3)*vec2(97.,61.))-.5)*.04);}
// two-colour ramp through a brighter middle (keeps gradients rich, never muddy)
vec3 gnRamp(float x,vec3 a,vec3 b){x=clamp(x,0.,1.);return mix(mix(a,b,x),mix(a,b,x)*1.25+.08,4.*x*(1.-x)*.5);}
// antialiased line from a value whose lines sit at whole numbers: w = half width in pixels
float gnIso(float v,float w){float f=abs(fract(v+.5)-.5);float fw=max(fwidth(v),1e-5);return 1.-smoothstep(w-.75,w+.75,f/fw);}
@style {"id":"gn-flow","label":"Flow Field Lines","desc":"Thousands of fine light strands stream along an invisible swirling current, like iron filings in a moving magnetic field.","events":[19,6,14,2,3],"weight":"heavy","params":[["Speed",0.4],["Swirl scale",0.5],["Strand length",0.6],["Density",0.5],["Colour",0.55],["Second colour",0.85],["Brightness",0.6]]}
vec2 gnVel(vec2 x,float t){
  // velocity = curl of a smooth stream function psi (always swirls, never piles up)
  float a=1.3,b=1.1;
  float c1=cos(1.7*x.x-2.1*x.y+t*1.3),c2=cos(.9*x.x+.4*x.y-t);
  float gx=a*cos(a*x.x+t)*cos(b*x.y-t*.7)+.6*1.7*c1+.5*.9*c2;
  float gy=-b*sin(a*x.x+t)*sin(b*x.y-t*.7)-.6*2.1*c1+.5*.4*c2;
  return vec2(gy,-gx);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.03,.35,uP0);
  float sc=mix(5.,1.8,uP1);
  vec2 x=p*sc;
  float stepL=mix(.006,.02,uP2);
  float dens=mix(110.,50.,uP3);
  float acc=0.,wsum=0.;
  float ph=fract(uTime*mix(.1,.9,uP0));
  for(int i=0;i<16;i++){
    float fi=float(i);
    vec2 v=gnVel(x,t);
    x+=normalize(v+1e-5)*stepL;
    float n=vnoise(x*dens);
    float d=smoothstep(.72,.95,n);
    float w=.4+.6*fract(fi/16.-ph);                   // moving comet weighting gives flow along the strands
    acc+=d*w;wsum+=1.;
  }
  acc/=wsum;
  vec2 v0=gnVel(p*sc,t);
  float sp=clamp(length(v0)*.35,0.,1.);
  vec3 col=gnRamp(sp,hsv(uP4,.85,1.),hsv(uP5,.75,1.))*acc*3.2;
  return gnTone(col,mix(.6,2.4,uP6));
}
@style {"id":"gn-reaction","label":"Reaction Bloom","desc":"Organic maze and spot patterns, like chemistry growing under a microscope, slowly morph and bloom outward from the centre.","events":[19,6,14,3,2],"weight":"medium","params":[["Pattern size",0.5],["Morph speed",0.35],["Bloom",0.5],["Mood",1,{"steps":["Spots","Maze","Mixed"]}],["Relief",0.6],["Colour",0.48],["Second colour",0.9],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.02,.25,uP1);
  float kf=mix(70.,25.,uP0);
  // band-limited noise (one wavelength in every direction) thresholded = Turing-like patterns
  float n=0.;vec2 g=vec2(0.);
  for(int i=0;i<9;i++){
    float fi=float(i);float a=fi*PI/9.+.3;
    vec2 kd=vec2(cos(a),sin(a))*kf;
    float ph=h11(fi*7.3)*TAU+t*(1.+.5*sin(fi*1.7));
    float arg=dot(kd,p)+ph;
    n+=cos(arg);g-=sin(arg)*kd;
  }
  n/=3.;g/=3.;
  int mood=opt(uP3,3);
  float r=length(p);
  float bloom=fract(uTime*mix(.01,.08,uP2));
  float bias=mood==0?-.55:mood==1?0.:mix(-.6,.2,smoothstep(.0,.6,r));
  bias+=(smoothstep(bloom*.9,bloom*.9+.2,r)-.5)*uP2*.8;          // a slow front of change moving outward
  float v=n-bias;
  float fw=max(fwidth(v),1e-4);
  float m=smoothstep(-fw,fw,v);
  // relief: light the pattern as if raised
  vec2 gn=g/max(length(g),1e-4);
  float lit=clamp(.6+dot(gn,normalize(vec2(-.6,.8)))*.4*uP4,0.,1.);
  float edge=exp(-abs(v)/(fw*3.))*.5;
  vec3 c1=hsv(uP5,.8,1.),c2=hsv(uP6,.7,.55);
  vec3 col=mix(c2*.15,c1*(.55+.6*lit),m)+c1*edge*.35;
  col*=smoothstep(.95,.3,r*.8)*(1.+k*.1);
  return gnTone(col,mix(.6,2.4,uP7));
}
@style {"id":"gn-voronoi","label":"Voronoi Cells","desc":"A slowly shifting mosaic of cells with glowing edges and soft bevelled glass faces; cells light up in turn on the beat.","events":[6,14,19,3,10],"weight":"medium","params":[["Cell size",0.5],["Speed",0.3],["Look",0,{"steps":["Glass","Neon edges","Organic"]}],["Beat light",0.5],["Colour",0.58],["Colour spread",0.35],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int look=opt(uP2,3);
  float t=uTime*mix(.05,.7,uP1);
  vec2 q=p*mix(10.,3.,uP0);
  if(look==2)q+=vec2(fbm(q*.5+t*.1),fbm(q*.5+5.-t*.1))*.8;
  vec2 i=floor(q),f=fract(q);float d1=8.,d2=8.;vec2 id=vec2(0.);vec2 r1=vec2(0.);
  for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
    vec2 gg=vec2(float(x),float(y));vec2 o=h22(i+gg);o=.5+.42*sin(t+o*TAU);
    vec2 r=gg+o-f;float d=dot(r,r);
    if(d<d1){d2=d1;d1=d;id=i+gg;r1=r;}else if(d<d2)d2=d;
  }
  d1=sqrt(d1);d2=sqrt(d2);
  float e=d2-d1;
  float hc=h21(id);
  float beat=step(abs(mod(bindex(1.),7.)-floor(hc*7.)),.5)*kick()*uP3;
  vec3 cc=hsv(uP4+(hc-.5)*uP5,mix(.5,.85,hc),1.);
  float px=fwidth(q.x)*1.2;
  vec3 col;
  if(look==1){
    col=cc*(exp(-e/(px*1.5))*1.2+exp(-e/.08)*.3)+cc*beat*.4*smoothstep(.0,.3,e);
  }else{
    float face=smoothstep(0.,.25,e);
    float bev=1.-smoothstep(0.,.12,e);
    vec2 nrm=normalize(-r1+1e-4);
    float lit=.45+.35*dot(nrm,normalize(vec2(-.5,.8)))*bev;
    float sheen=.5+.5*sin(q.x*.4+q.y*.3+uTime*.3+hc*3.);
    col=cc*(.22+.35*(1.-d1)+.15*sheen)*face*(look==2?1.2:1.)+cc*lit*bev*.6+vec3(1.)*exp(-e/(px*1.2))*.3;
    col+=cc*beat*.6*face;
  }
  return gnTone(col,mix(.6,2.4,uP6));
}
@style {"id":"gn-metal","label":"Liquid Metal","desc":"A flowing chrome surface ripples and folds, reflecting soft studio light; pick chrome, gold or dark metal.","events":[6,14,8,15,7],"weight":"heavy","params":[["Flow speed",0.3],["Scale",0.5],["Fold depth",0.5],["Metal",0,{"steps":["Chrome","Gold","Dark chrome","Rose"]}],["Light sweep",0.5],["Brightness",0.6]]}
float gnMH(vec2 q,vec2 w){return fbm(q+w);}
vec3 gnEnv(vec3 r,float sweep){
  // a soft studio: two long softboxes, a dim floor and a moving highlight
  float y=r.y,x=r.x;
  float box=smoothstep(.18,.05,abs(y-.45))*.9+smoothstep(.1,.02,abs(y+.15))*.35;
  float sweepL=exp(-pow((x-sweep)*3.,2.))*smoothstep(-.2,.6,y)*.8;
  return vec3(.04)+vec3(1.)*box+vec3(1.)*sweepL+vec3(.15)*smoothstep(-1.,1.,y);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.03,.4,uP0);
  vec2 q=p*mix(4.,1.4,uP1);
  vec2 w=vec2(fbm(q*.8+vec2(t,0.)),fbm(q*.8+vec2(3.,-t)))*1.6;
  float e=.01;
  float h0=gnMH(q,w),hx=gnMH(q+vec2(e,0.),w),hy=gnMH(q+vec2(0.,e),w);
  float dep=mix(1.,5.,uP2);
  vec3 n=normalize(vec3(-(hx-h0)/e*dep*.1,-(hy-h0)/e*dep*.1,1.));
  vec3 r=reflect(vec3(0.,0.,-1.),n);
  float sw=sin(uTime*mix(.1,.8,uP4))*.8;
  vec3 env=gnEnv(r,sw);
  int m=opt(uP3,4);
  vec3 tint=m==0?vec3(1.):m==1?vec3(1.,.78,.42):m==2?vec3(.35,.38,.42):vec3(1.,.7,.62);
  float fres=pow(1.-n.z,2.);
  vec3 c=env*tint*(.75+.5*fres);
  c+=tint*pow(max(dot(n,normalize(vec3(.3,.6,.75))),0.),60.)*.8*(1.+k*.3);
  return gnTone(c,mix(.6,2.,uP5));
}
@style {"id":"gn-ink","label":"Ink in Water","desc":"Luminous ink clouds bloom and curl through dark water in two colours, folding into fine tendrils.","events":[19,4,16,6,8],"weight":"heavy","params":[["Speed",0.3],["Scale",0.5],["Curl",0.6],["Ink amount",0.5],["Colour",0.92],["Second colour",0.55],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.02,.25,uP0);
  vec2 q=p*mix(3.,1.,uP1);
  float cu=mix(1.5,5.,uP2);
  vec2 a=vec2(fbm(q+vec2(t*.6,0.)),fbm(q+vec2(5.2,1.3)-t*.5));
  vec2 b=vec2(fbm(q+cu*a+vec2(1.7,9.2)+t*.4),fbm(q+cu*a+vec2(8.3,2.8)-t*.35));
  float f=fbm(q+cu*b);
  float amt=mix(.72,.48,uP3);
  float d=smoothstep(amt,amt+.3,f);
  float fine=smoothstep(amt-.05,amt+.05,f)-smoothstep(amt+.05,amt+.15,f);
  vec3 c1=hsv(uP4,.85,1.),c2=hsv(uP5,.8,1.);
  vec3 ink=hsv(mix(uP4,uP5,smoothstep(.3,.75,b.y+(a.x-.5)*.6)),.85,1.);
  vec3 col=ink*d*(.6+1.4*smoothstep(amt,amt+.45,f));
  col+=mix(ink,vec3(1.),.4)*smoothstep(amt+.22,amt+.45,f)*.35;
  col+=mix(c2,vec3(1.),.3)*fine*.25;
  col+=mix(c1,c2,.5)*smoothstep(.3,.9,a.y)*.05;
  return gnTone(col,mix(.6,2.4,uP6));
}
@style {"id":"gn-silk","label":"Silk Ribbons","desc":"Glossy silk ribbons twist and flow across the screen, catching a moving sheen as they fold over.","events":[4,7,8,16,12],"weight":"medium","params":[["Ribbons",2,{"ints":[1,6]}],["Speed",0.35],["Width",0.5],["Twist",0.5],["Wave",0.5],["Colour",0.95],["Colour spread",0.15],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float n=irange(uP0,1.,6.);
  float t=uTime*mix(.05,.6,uP1);
  vec3 col=vec3(0.);float px=1.5/uRes.y;
  for(int i=0;i<6;i++){
    float fi=float(i);if(fi>=n)break;
    float off=n>1.?(fi/(n-1.)-.5)*.55:0.;
    float x=p.x;
    float amp=mix(.05,.3,uP4);
    float yc=off*.9+amp*sin(x*(1.2+fi*.17)+t*(1.+fi*.13)+fi*2.)+amp*.4*sin(x*2.9-t*1.3+fi);
    float tw=x*mix(1.,5.,uP3)+t*1.4+fi*1.7;
    float W=mix(.02,.09,uP2)*(.35+.65*abs(cos(tw)));
    float v=(p.y-yc)/W;
    float inside=smoothstep(1.+px/W,1.-px/W,abs(v));
    if(inside<=0.)continue;
    // sheen: the surface faces the light where the twist and the cross-curve line up
    float face=cos(tw);
    float sheen=pow(abs(sin(tw+v*.9*sign(face)+.6)),6.);
    vec3 base=hsv(uP5+(fi/max(n-1.,1.)-.5)*uP6,.75,1.);
    vec3 rib=base*(.18+.55*(1.-v*v*.5))*mix(.55,1.,abs(face))+mix(base,vec3(1.),.6)*sheen*.9;
    rib*=.7+.3*(1.-abs(v));
    col=mix(col,rib,inside*.96);
  }
  return gnTone(col,mix(.6,2.2,uP7));
}
@style {"id":"gn-truchet","label":"Truchet Weave","desc":"Woven tubes of light curve from tile to tile in an endless knot, with light pulses running along every strand.","events":[6,14,3,19,20],"weight":"light","params":[["Tile size",0.5],["Flow speed",0.4],["Tube width",0.5],["Pulses",0.6],["Colour",0.12],["Second colour",0.55],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float sc=mix(14.,4.,uP0);
  vec2 q=p*sc+vec2(tmod(.05,512.),tmod(.03,512.));
  vec2 id=floor(q);vec2 f=fract(q)-.5;
  float flip=h21(id)>.5?1.:-1.;
  f.x*=flip;
  float s=f.x+f.y>0.?1.:-1.;
  vec2 cc=vec2(.5)*s;
  vec2 d2=f-cc;
  float r=length(d2);
  float d=abs(r-.5);
  float W=mix(.05,.2,uP2);
  float ang=atan(d2.y,d2.x);
  // keep the flow direction continuous from tile to tile
  float chk=mod(id.x+id.y,2.)<.5?1.:-1.;
  float along=ang/(PI*.5)*chk*flip*s;
  float pulse=pow(.5+.5*sin((along*2.+uTime*mix(.5,4.,uP1))*PI),mix(1.,12.,uP3));
  float px=fwidth(q.x)*1.2;
  float tube=smoothstep(W+px,W-px,d);
  float shade=sqrt(max(1.-(d/W)*(d/W),0.));
  vec3 c1=hsv(uP4,.8,1.),c2=hsv(uP5,.75,1.);
  vec3 base=mix(c1,c2,.5+.5*sin(id.x*.7+id.y*.4+uTime*.2));
  vec3 col=base*tube*(.2+.6*shade)+mix(base,vec3(1.),.5)*tube*shade*pulse*.9*(1.+k*.3);
  col+=base*exp(-max(d-W,0.)/(W*.6))*.12;
  return gnTone(col,mix(.6,2.2,uP6));
}
@style {"id":"gn-plasma","label":"Plasma Glow","desc":"Smooth rolling plasma in rich gradients with glowing crests, the classic VJ backdrop made deep and modern.","events":[2,3,17,19,6],"weight":"light","params":[["Speed",0.35],["Scale",0.5],["Colour",0.75],["Colour spread",0.4],["Crest glow",0.5],["Depth",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float t=uTime*mix(.1,1.,uP0);
  vec2 q=p*mix(6.,2.,uP1);
  float v=sin(q.x*1.1+t)+sin(q.y*1.3-t*.8)+sin((q.x+q.y)*.8+t*.6);
  vec2 c=vec2(sin(t*.31),cos(t*.27))*2.;
  v+=sin(length(q-c)*1.6-t*1.2);
  v+=.5*sin(length(q+c.yx)*2.4+t);
  v/=4.5;
  float x=v*.5+.5;
  vec3 col=hsv(uP2+(x-.5)*uP3,.8,1.)*mix(1.,smoothstep(.0,.8,x),uP5);
  float crest=exp(-abs(fract(v*2.5+.5)-.5)*14.)*uP4;
  col+=mix(col,vec3(1.),.4)*crest*.6*(1.+k*.3);
  return gnTone(col*.9,mix(.6,2.2,uP6));
}
@style {"id":"gn-fractal","label":"Fractal Zoom","desc":"A shimmering fractal set morphs and slowly dives in and back out, never deeper than the graphics card can draw cleanly.","events":[19,3,2,6],"weight":"heavy","params":[["Speed",0.3],["Zoom depth",0.5],["Morph",0.4],["Colour",0.62],["Colour spread",0.5],["Glow",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.02,.2,uP0);
  // bounded zoom: in, then smoothly back out (no float breakdown)
  float zp=.5-.5*cos(t*TAU*.35);
  float zoom=exp(-zp*mix(.5,3.5,uP1))*1.6;
  float a=t*mix(.2,1.2,uP2)+2.;
  vec2 cJ=vec2(-.75,.11)+.1*vec2(cos(a),sin(a*1.3));
  vec2 z=rot(t*.3)*p*zoom+vec2(.0,.0);
  vec2 dz=vec2(1.,0.);
  float trap=1e3;float it=0.;float esc=0.;
  for(int i=0;i<24;i++){
    dz=2.*vec2(z.x*dz.x-z.y*dz.y,z.x*dz.y+z.y*dz.x);
    z=vec2(z.x*z.x-z.y*z.y,2.*z.x*z.y)+cJ;
    trap=min(trap,abs(length(z)-.5));
    float m=dot(z,z);
    if(m>256.){esc=1.;break;}
    it+=1.;
  }
  float m=max(dot(z,z),1.0001);
  float sm=it-log2(max(log2(m),1e-4))+4.;
  float de=.5*sqrt(m/max(dot(dz,dz),1e-12))*log(m)/zoom;       // distance to the set, in picture units
  float px=1./uRes.y;
  float edge=exp(-de/(px*mix(2.,10.,uP5)))*esc;
  vec3 col=hsv(uP3+sm*.03*uP4,.75,1.)*(esc*clamp(sm/24.,0.,1.)*.6+edge*1.2);
  col+=hsv(uP3+.5*uP4,.6,1.)*exp(-trap*18.)*.35*(1.-esc*.5);
  col+=hsv(uP3,.5,.15)*(1.-esc);
  return gnTone(col,mix(.6,2.2,uP6));
}
@style {"id":"gn-waves","label":"Wave Interference","desc":"Ripples from several drifting points cross and interfere, building glowing moire-free patterns that always flow outward.","events":[19,14,5,6,12],"weight":"light","params":[["Sources",1,{"ints":[2,5]}],["Wavelength",0.65],["Speed",0.4],["Look",0,{"steps":["Glow","Lines","Colour phase"]}],["Colour",0.55],["Second colour",0.95],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick();
  float n=irange(uP0,2.,5.);int look=opt(uP3,3);
  float t=uTime*mix(.5,3.,uP2);
  float kw=mix(90.,25.,uP1);
  float v=0.;float amp=0.;
  for(int i=0;i<5;i++){
    float fi=float(i);if(fi>=n)break;
    vec2 s=vec2(sin(uTime*.11*(1.+fi*.3)+fi*2.1)*A.x*.35,cos(uTime*.09*(1.+fi*.2)+fi*1.3)*.3);
    float r=length(p-s);
    float w=1./(1.+r*3.);
    v+=cos(r*kw-t)*w;amp+=w;
  }
  v/=amp;
  vec3 c1=hsv(uP4,.8,1.),c2=hsv(uP5,.8,1.);
  vec3 col;
  if(look==0)col=mix(c1,c2,v*.5+.5)*pow(abs(v),1.5)*1.3;
  else if(look==1)col=mix(c1,c2,v*.5+.5)*gnIso(v*3.,1.2)*.9+mix(c1,c2,.5)*abs(v)*.1;
  else col=hsv(uP4+v*.25,.8,.35+.6*abs(v));
  return gnTone(col*(1.+k*.15),mix(.6,2.2,uP6));
}
@style {"id":"gn-dotwave","label":"Dot Matrix Waves","desc":"A grid of LED dots swells and shrinks with rolling waves, flat or as a floor in perspective, with a ripple on every beat.","events":[5,6,14,3,10],"weight":"light","params":[["Dots",0.5],["View",0,{"steps":["Flat","Floor"]}],["Wave speed",0.4],["Wave size",0.5],["Beat ripple",0.5],["Colour",0.52],["Second colour",0.85],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.3,2.,uP2);
  vec2 q=p;float fade=1.;
  if(opt(uP1,2)==1){
    float dy=.22-p.y;if(dy<=0.)return vec3(0.);
    float z=.35/dy;q=vec2(p.x*z,z-1.)*.6;fade=smoothstep(0.,.25,dy);
  }
  float N=mix(20.,60.,uP0);
  vec2 g=q*N;vec2 id=floor(g);vec2 f=fract(g)-.5;
  vec2 cp=(id+.5)/N;
  float r=length(cp);
  float ws=mix(4.,14.,1.-uP3);
  float h=.5+.25*sin(cp.x*ws+t)+.25*sin(length(cp-vec2(.4,.2))*ws*1.3-t*1.2);
  h+=uP4*uBeatAmt*1.2*exp(-pow((r-uBeat*.9)/.06,2.))*(1.-uBeat);
  h=clamp(h,0.,1.2);
  float rad=mix(.08,.44,clamp(h,0.,1.));
  float d=length(f)-rad;
  float fw=fwidth(g.x)*1.2;
  float dotA=smoothstep(fw,-fw,d);
  vec3 c=mix(hsv(uP5,.8,1.),hsv(uP6,.7,1.),clamp(h,0.,1.));
  vec3 col=c*dotA*(.25+.9*h)+c*exp(-max(d,0.)/.12)*.12*h;
  return gnTone(col*fade,mix(.6,2.2,uP7));
}
@style {"id":"gn-contour","label":"Contour Map","desc":"Topographic contour lines drift over a living landscape, with bold index lines and a scanning light sweep.","events":[5,14,6,19,13],"weight":"light","params":[["Scale",0.5],["Lines",0.5],["Drift",0.3],["Look",0,{"steps":["Glow lines","Height colours","Blueprint"]}],["Scan sweep",0.5],["Colour",0.5],["Brightness",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.01,.15,uP2);
  vec2 q=p*mix(3.,1.,uP0);
  vec2 qq=q+vec2(t,t*.6);
  float h=vnoise(qq)*.55+vnoise(qq*2.03+3.1)*.27+vnoise(qq*4.1-vec2(t*2.,1.7))*.12+vnoise(qq*8.3+5.)*.04;
  float N=mix(8.,30.,uP1);
  float v=h*N;
  float ln=gnIso(v,.9);
  float idx=gnIso(v/5.,1.6);
  int look=opt(uP3,3);
  vec3 c=hsv(uP5,.7,1.);
  float scan=fract(uTime*.08);
  float sw=exp(-pow((uv.y-1.+scan*1.2)/.06,2.))*uP4;
  vec3 col;
  if(look==0)col=c*(ln*.45+idx*.7)+c*idx*sw*1.2+mix(c,vec3(1.),.5)*ln*sw;
  else if(look==1){vec3 band=gnRamp(h*1.4-.2,hsv(uP5+.4,.7,.25),hsv(uP5,.6,.9));col=band*.35+vec3(1.)*(ln*.25+idx*.55)+band*sw*.5;}
  else{vec3 bg=vec3(.03,.12,.32);col=bg+vec3(.75,.88,1.)*(ln*.35+idx*.7)+vec3(.6,.8,1.)*sw*(ln+.15);}
  return gnTone(col,mix(.6,2.2,uP6));
}
