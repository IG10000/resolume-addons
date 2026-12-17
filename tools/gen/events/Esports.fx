@family {"family":"Esports","fid":"IEES","name":"IM Esports","kind":"effect","group":"Esports & Gaming","desc":"IMMINENCE: game-show looks over any clip: HUD frames, CRT, hex shields, glitch, health bars, target lock, neon grid, hologram, team splits and victory bursts."}
@common
// HUD colours: 0 cyan, 1 magenta, 2 lime, 3 orange, 4 gold, 5 white
vec3 esCol(int k){return k==0?vec3(.1,.85,1.):k==1?vec3(1.,.15,.75):k==2?vec3(.45,1.,.2):k==3?vec3(1.,.5,.08):k==4?vec3(1.,.78,.25):vec3(.92,.96,1.);}
float esSq(float x){return x*x;}
// one thin HUD line from a distance (picture units), pixel-accurate
float esLn(float d,float wpx){float px=1./uRes.y;return smoothstep((wpx+1.)*px,max(wpx-1.,0.)*px,abs(d));}
@style {"id":"es-hud","label":"HUD Corners","desc":"A clean sci-fi frame over the clip: corner brackets, ruler ticks, a slow scanning line, live data bars and a faint centre mark.","events":[10,3,6],"weight":"light","params":[["Colour",0,{"steps":["Cyan","Magenta","Lime","Orange","Gold","White"]}],["Inset",0.35],["Detail",0.6],["Scan line",0.5],["Beat pulse",0.4],["Darken edges",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP4;vec3 hc=esCol(opt(uP0,6));
  vec3 col=src(uv).rgb;
  float m=mix(.025,.09,uP1);vec2 b=A*.5-m;
  vec2 q=abs(p);vec2 cb=b-q;
  col*=1.-uP5*.55*smoothstep(.22,0.,min(cb.x,cb.y));
  float L=.11;
  float br=max(esLn(q.x-b.x,1.5)*step(b.y-L,q.y)*step(q.y,b.y),esLn(q.y-b.y,1.5)*step(b.x-L,q.x)*step(q.x,b.x));
  float L2=.05;vec2 b2=b-.012;
  float br2=max(esLn(q.x-b2.x,.6)*step(b2.y-L2,q.y)*step(q.y,b2.y),esLn(q.y-b2.y,.6)*step(b2.x-L2,q.x)*step(q.x,b2.x));
  float cell=A.x/64.;
  float tx=abs(fract(p.x/cell+.5)-.5)*cell;
  float big=step(.5,fract(p.x/cell*.2+.1));
  float tick=esLn(tx,.5)*step(b.y-mix(.006,.014,big),q.y)*step(q.y,b.y)*step(q.x,b.x-L-.02)*uP2;
  float ty=abs(fract(p.y/cell+.5)-.5)*cell;
  tick=max(tick,esLn(ty,.5)*step(b.x-.008,q.x)*step(q.x,b.x)*step(q.y,b.y-L-.02)*uP2);
  float sy=(fract(uTime*.12)*2.-1.)*b.y;
  float scan=exp(-abs(p.y-sy)/.004)*.5+exp(-max(sy-p.y,0.)/.08)*step(p.y,sy)*.06;
  scan*=step(q.x,b.x)*step(q.y,b.y)*uP3;
  vec2 dq=p-vec2(-b.x+.03,-b.y+.03);
  float bars=0.;
  if(dq.x>0.&&dq.x<.16&&dq.y>0.&&dq.y<.06){
    float bi=floor(dq.x/.016);float bx=fract(dq.x/.016);
    float hgt=.012+.045*(.5+.5*sin(uTime*mix(1.,3.,h11(bi))+bi*1.7+k*2.));
    bars=step(bx,.7)*step(dq.y,hgt)*uP2;
  }
  vec2 dr=p-vec2(b.x-.17,b.y-.045);
  float rings=0.;
  if(abs(dr.x)<.16&&abs(dr.y)<.03){
    float seg=floor((dr.x+.16)/.02);
    rings=esLn(dr.y+.01,.5)*.6+step(abs(dr.y-.008),.004)*step(fract((dr.x+.16)/.02),.75)*step(seg,floor(8.*(.5+.5*sin(uTime*.7))+.5))*.8;
    rings*=uP2;
  }
  float cr=length(p);
  float cm=esLn(cr-.03,.7)*step(.4,abs(fract(atan(p.y,p.x)/TAU*4.+uTime*.05)-.5)*2.)+esLn(p.x,.7)*step(.04,abs(p.y))*step(abs(p.y),.07)+esLn(p.y,.7)*step(.04,abs(p.x))*step(abs(p.x),.07);
  cm*=.6*uP2;
  float cgl=exp(-length(cb)/.03)*.25;
  col+=hc*(br*(1.+k*.8)+br2*.7+tick*.6+scan+bars*.8+rings+cm+cgl*(1.+k));
  return col;
}
@style {"id":"es-crt","label":"Scan Lines CRT","desc":"Turns the clip into an arcade monitor: curved glass, scan lines, phosphor stripes, soft glow and a slow rolling bar.","events":[10,3,19],"weight":"medium","params":[["Curvature",0.4],["Scan lines",0.5],["Phosphor mask",0.4],["Glow",0.5],["Rolling bar",0.3],["Colour fringe",0.3],["Line size",0.5]]}
vec3 fx(vec2 uv){
  vec2 c=uv-.5;float cv=uP0*.32;
  vec2 cu=c*(1.+cv*dot(c,c)*1.2);cu*=1.-cv*.12;
  vec2 u=cu+.5;
  vec2 e=smoothstep(0.,.006,u)*smoothstep(1.,.994,u);float ins=e.x*e.y;
  vec2 dir=normalize(c+1e-5)*uP5*.004*(1.+length(c)*2.);
  vec3 col=vec3(src(u+dir).r,src(u).g,src(u-dir).b);
  vec3 bl=textureLod(uSrc,u,3.).rgb;
  float lines=uRes.y/mix(2.,6.,uP6);
  float sc=.5+.5*cos(u.y*lines*TAU);
  float lum=luma(col);
  col*=mix(1.,mix(.45,1.,sc)+lum*.25*(1.-sc),uP1);
  float mx=mod(floor(uv.x*uRes.x),3.);
  vec3 mk=mx<.5?vec3(1.,.55,.55):mx<1.5?vec3(.55,1.,.55):vec3(.55,.55,1.);
  col*=mix(vec3(1.),mk*1.25,uP2*.6);
  col+=bl*uP3*.45;
  float rb=fract(u.y*.7-uTime*.08);
  col*=1.+uP4*.12*exp(-esSq((rb-.5)/.08));
  vec2 vg=c*vec2(1.,1.2);
  col*=1.-.55*dot(vg,vg)*(.5+cv*2.);
  col*=ins;
  return col*1.08;
}
@style {"id":"es-hex","label":"Hex Shield Overlay","desc":"A glowing hexagon force field over the clip, strongest at the edges, rippling out from impacts on the beat.","events":[10,3,6],"weight":"medium","params":[["Hex size",0.4],["Colour",0,{"steps":["Cyan","Magenta","Lime","Orange","Gold","White"]}],["Shield strength",0.5],["Impacts on beat",0.6],["Edge glow",0.5],["Bend",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 hc=esCol(opt(uP1,6));
  float S=mix(40.,12.,uP0);
  float bI=floor(uBeats);float bF=fract(uBeats);
  float tS=bF*secPerBeat();
  vec2 ic=(vec2(h11(bI*1.3),h11(bI*2.7+.3))-.5)*vec2(A.x*.8,.7);
  float ir=length(p-ic);float R=tS*.9;
  float wave=exp(-esSq((ir-R)/.05))*exp(-tS*1.5)*uP3;
  vec2 off=normalize(p-ic+1e-5)*wave*.012*uP5;
  vec3 clip=src(uv-off/A).rgb;
  vec2 q=p*S;
  vec2 sv=vec2(1.,1.7320508);
  vec2 a=mod(q,sv)-sv*.5,b=mod(q-sv*.5,sv)-sv*.5;
  vec2 g=dot(a,a)<dot(b,b)?a:b;vec2 id=floor((q-g)*2.+.5);
  vec2 ag=abs(g);
  float hd=max(dot(ag,vec2(.8660254,.5)),ag.y);
  float px=S/uRes.y;
  float edge=smoothstep(px*1.6,0.,.5-hd);
  vec2 cc=(q-g)/S;
  float rim=smoothstep(.15,.9,length(cc/(A*.5)));
  float shim=.5+.5*sin(uTime*1.3+h21(id)*30.);
  float cw=exp(-esSq((length(cc-ic)-R)/.06))*exp(-tS*1.5)*uP3;
  float str=uP2*(.12+.88*rim*uP4)+cw*1.5;
  vec3 col=clip;
  col+=hc*edge*str*(.6+.4*shim);
  col+=hc*(1.-hd*1.6)*.08*str*shim+hc*cw*.25;
  col+=hc*wave*.35;
  return col;
}
@style {"id":"es-glitch","label":"Data Glitch","desc":"Bursts of digital corruption on the beat: shifted slices, colour-split edges and blocky data errors, rate-limited for safety.","events":[10,3,6],"weight":"medium","params":[["Amount",0.5],["Burst every",0,{"steps":["Beat","2 beats","Bar"]}],["Colour split",0.5],["Blocks",0.5],["Slice size",0.5],["Constant noise",0.15],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  float per=opt(uP1,3)==0?1.:opt(uP1,3)==1?2.:4.;
  float env=flashEnv(per,5.,uP6);
  float amt=clamp(uP0*env+uP5*.25,0.,1.);
  float seed=floor(uBeats/safePer(per,uP6))+floor(env*4.)*.37;
  float rows=mix(70.,10.,uP4);
  float ry=floor(uv.y*rows);
  float hs=h21(vec2(ry,seed));
  vec2 u=uv;
  if(hs<amt*.6)u.x+=(h21(vec2(ry,seed+1.))-.5)*.25*amt;
  vec2 bg=floor(uv*vec2(16.,9.));float hb=h21(bg+seed*3.1);
  bool blk=hb<amt*uP3*.35;
  vec2 G=vec2(16.,9.);
  if(blk)u=(floor(u*G)+floor((h22(bg+seed)-.5)*5.)+fract(u*G))/G;
  float sp=uP2*amt*.02+uP2*.0015;
  vec3 col=vec3(src(u+vec2(sp,0.)).r,src(u).g,src(u-vec2(sp,0.)).b);
  if(blk){col=floor(col*4.)/4.;col=mix(col,col.brg,step(.5,h21(bg+seed*7.)));}
  float ln=step(.985-amt*.05,h21(vec2(floor(uv.y*uRes.y*.5),seed)));
  col=mix(col,vec3(luma(col)),ln*.7);
  return col;
}
@style {"id":"es-health","label":"Health Bar Glow","desc":"Two glowing segmented team health bars over the clip that take hits and recover on the beat, with a lagging damage trail.","events":[10,3],"weight":"light","params":[["Layout",0,{"steps":["Top pair","Bottom pair"]}],["Team A hue",0.55],["Team B hue",0.95],["Health A",0.75],["Health B",0.6],["Auto play",1,"toggle"],["Glow",0.5],["Size",0.5]]}
float esBar(vec2 p,vec2 o,float len,float hgt,float dirx,float v,float tr,vec3 tc,float gl,inout vec3 col){
  vec2 d=p-o;d.x*=dirx;
  float px=1./uRes.y;
  float sk=d.y*.6;
  float x=(d.x+sk)/len;
  float inb=step(0.,x)*step(x,1.)*step(abs(d.y),hgt);
  float fr=max(esLn(abs(d.y)-hgt,1.)*step(-.004,x)*step(x,1.004),esLn((x-1.)*len,1.)*step(abs(d.y),hgt)+esLn(x*len,1.)*step(abs(d.y),hgt));
  float seg=step(.12,fract(x*20.))*step(fract(x*20.),.96);
  float fill=step(x,v)*inb*seg;
  float trail=step(v,x)*step(x,tr)*inb*seg;
  float shine=smoothstep(hgt,hgt*.2,abs(d.y-hgt*.45))*.35;
  col=mix(col,col*.3,inb*.7);
  col+=tc*fill*(.75+shine+.3*(1.-x))+vec3(1.,.95,.9)*trail*.75;
  col+=tc*fr*.9;
  float gd=max(max(abs(d.y)-hgt,0.),max(max(-x,x-v)*len,0.));
  col+=tc*exp(-gd/.012)*gl*.5*(1.-inb*.5)*step(-.02,x)*step(x,v+.03);
  return inb;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 col=src(uv).rgb;
  float sz=mix(.7,1.3,uP7);
  float y=opt(uP0,2)==0?.42:-.42;
  float len=A.x*.36*sz,hgt=.016*sz;
  vec3 ta=hsv(uP1,.85,1.),tb=hsv(uP2,.85,1.);
  float va=uP3,vb=uP4,tra=va,trb=vb;
  if(uP5>.5){
    float b=uBeats/2.;float i=floor(b);float f=fract(b);
    float a0=.25+.7*h11(i*1.7),a1=.25+.7*h11((i+1.)*1.7);
    float b0=.25+.7*h11(i*2.9+.4),b1=.25+.7*h11((i+1.)*2.9+.4);
    va=mix(a0,a1,smoothstep(0.,.12,f));tra=mix(a0,a1,smoothstep(.35,.9,f));
    vb=mix(b0,b1,smoothstep(0.,.12,f));trb=mix(b0,b1,smoothstep(.35,.9,f));
    tra=max(tra,va);trb=max(trb,vb);
  }
  esBar(p,vec2(-.05*sz,y),len,hgt,-1.,va,tra,ta,uP6,col);
  esBar(p,vec2(.05*sz,y),len,hgt,1.,vb,trb,tb,uP6,col);
  vec2 dc=p-vec2(0.,y);
  float dia=abs(dc.x)+abs(dc.y)-.028*sz;
  col=mix(col,col*.25,smoothstep(.002,-.002,dia));
  col+=mix(ta,tb,step(0.,dc.x))*esLn(dia,1.2)+vec3(1.)*smoothstep(.002,-.002,dia+.016*sz)*.8;
  return col;
}
@style {"id":"es-target","label":"Target Lock","desc":"A targeting reticle hunts across the clip and locks on every few bars, magnifying the target and dimming the rest.","events":[10,3,6],"weight":"light","params":[["Colour",3,{"steps":["Cyan","Magenta","Lime","Orange","Gold","White"]}],["Lock every",0,{"steps":["Bar","2 bars","4 bars"]}],["Zoom",0.4],["Size",0.4],["Dim outside",0.35],["Beat pulse",0.4],["Move around",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;vec3 hc=esCol(opt(uP0,6));float k=kick()*uP5;
  float per=opt(uP1,3)==0?4.:opt(uP1,3)==1?8.:16.;
  float ci=bindex(per),ph=bphase(per);
  vec2 T1=uP6>.5?(vec2(h11(ci*1.31),h11(ci*2.17+.4))-.5)*vec2(A.x*.6,.5):vec2(0.);
  vec2 T0=uP6>.5?(vec2(h11((ci-1.)*1.31),h11((ci-1.)*2.17+.4))-.5)*vec2(A.x*.6,.5):vec2(0.);
  float mv=smoothstep(0.,.22,ph);
  vec2 T=mix(T0,T1,mv*mv*(3.-2.*mv));
  float lock=smoothstep(.2,.32,ph);
  float R=mix(.08,.22,uP3);
  float br=mix(R*2.2,R,lock);
  vec2 d=p-T;float r=length(d);
  float zf=1.+uP2*1.2*lock;
  float inZ=smoothstep(R*.98+.002,R*.98,r);
  vec2 su=(T+d/zf)/A+.5;
  vec3 col=mix(src(uv).rgb,src(su).rgb,inZ);
  col*=1.-uP4*lock*(1.-smoothstep(R*1.6,R,r))*.8;
  float a=atan(d.y,d.x);
  float rot1=uTime*.8;
  float arcs=esLn(r-R*1.18,1.6)*step(.25,abs(fract((a+rot1)/TAU*4.)-.5)*2.);
  float ring=esLn(r-R,1.)*(.4+.6*lock);
  float ticks=esLn(r-R*1.35,.8)*step(.8,abs(fract((a-rot1*.5)/TAU*24.)-.5)*2.)*.7;
  float cross=(esLn(d.x,.8)*step(R*.25,abs(d.y))*step(abs(d.y),R*.7)+esLn(d.y,.8)*step(R*.25,abs(d.x))*step(abs(d.x),R*.7))*.8;
  vec2 q=abs(d);float bl=br*.35;
  float brk=max(esLn(q.x-br,1.6)*step(br-bl,q.y)*step(q.y,br),esLn(q.y-br,1.6)*step(br-bl,q.x)*step(q.x,br));
  float dot_=smoothstep(.004,.002,r)*lock;
  float blink=lock*(.6+.4*step(.5,fract(uTime*2.)));
  col+=hc*(arcs*.9+ring*.8+ticks+cross+brk*(1.2+k)+dot_)*(1.+k*.5);
  col+=hc*exp(-abs(r-R)/.01)*.25*blink;
  return col;
}
@style {"id":"es-grid","label":"Neon Grid Floor","desc":"A retro neon perspective grid floor rushes toward the viewer under the clip, with a glowing horizon line.","events":[10,3,19],"weight":"light","params":[["Hue",0.85],["Speed",0.5],["Grid density",0.5],["Horizon height",0.4],["Glow",0.6],["Mix",0.8],["Beat pulse",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float k=kick()*uP6;
  vec3 hc=hsv(uP0,.8,1.),hc2=hsv(uP0+.12,.7,1.);
  vec3 col=src(uv).rgb;
  float yh=mix(-.25,.15,uP3);
  float below=yh-p.y;
  float fl=smoothstep(0.,.02,below);
  float z=.35/max(below,.002);
  float dens=mix(1.5,5.,uP2);
  float wx=p.x*z*dens,wz=(z+uTime*mix(.3,4.,uP1)*(1.+k*.3))*dens*.5;
  float fx_=abs(fract(wx)-.5)/max(fwidth(wx),1e-4);
  float fz=abs(fract(wz)-.5)/max(fwidth(wz),1e-4);
  float g=max(smoothstep(2.,.5,fx_),smoothstep(2.,.5,fz));
  float gg=max(exp(-fx_*.25),exp(-fz*.25))*uP4;
  float fade=exp(-z*.12)*smoothstep(0.,.08,below);
  vec3 grid=(hc*(g*1.4+gg*.5)*(1.+k*.8))*fade;
  vec3 floor_=mix(vec3(0.),hc*.12,exp(-below*6.));
  vec3 base=mix(col,col*.35+floor_,fl*uP5);
  col=base+grid*uP5*fl;
  col+=hc2*exp(-abs(p.y-yh)/.01)*.9*uP5*uP4+hc*exp(-abs(p.y-yh)/.12)*.25*uP5*uP4;
  return col;
}
@style {"id":"es-pixel","label":"Pixel Dissolve","desc":"The clip breaks into big glowing pixels that shrink and scatter away, then rebuild, by hand or on a beat cycle.","events":[10,3,6],"weight":"light","params":[["Amount",0.5],["Block size",0.5],["Scatter",0.5],["Auto play",1,"toggle"],["Cycle",1,{"steps":["1 bar","2 bars","4 bars"]}],["Edge glow",0.5]]}
vec3 fx(vec2 uv){
  float per=opt(uP4,3)==0?4.:opt(uP4,3)==1?8.:16.;
  float a=uP0;
  if(uP3>.5)a=uP0*(.5-.5*cos(TAU*bphase(per)));
  float B=mix(12.,80.,uP1);
  vec2 cells=uRes/B;
  vec2 id=floor(uv*cells);vec2 f=fract(uv*cells)-.5;
  float h=h21(id);
  float s=smoothstep(h*.6,h*.6+.4,a);
  vec3 orig=src(uv).rgb;
  if(s<=0.)return orig;
  vec3 bc=textureLod(uSrc,(id+.5)/cells,log2(B)).rgb;
  float pix=smoothstep(0.,.3,s);
  float sh=smoothstep(.3,1.,s);
  float sz=.5*(1.-sh);
  vec2 o=(h22(id+3.)-.5)*sh*uP2*.9;
  vec2 dd=abs(f-o);
  float px=cells.y/uRes.y*1.5;
  float inb=smoothstep(sz+px,sz-px,max(dd.x,dd.y));
  float edge=smoothstep(px*1.5,0.,abs(max(dd.x,dd.y)-sz+px))*inb;
  vec3 back=textureLod(uSrc,uv,4.).rgb*.25*(1.-sh);
  vec3 blk=mix(back,bc*1.15,inb)+(bc*2.+vec3(.08))*edge*uP5;
  vec3 col=mix(orig,blk,pix);
  return col;
}
@style {"id":"es-holo","label":"Hologram Flicker","desc":"Turns the clip into a flickering projected hologram: one-colour glow, moving scan lines, glitchy jitter and glowing edges, with flicker limited for safety.","events":[10,6,3,19],"weight":"medium","params":[["Hue",0.52],["Flicker",0.4],["Scan lines",0.5],["Jitter",0.4],["Edge glow",0.5],["Mix",0.9],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 hc=hsv(uP0,.75,1.);
  float tq=floor(uTime*12.);
  float band=floor(uv.y*40.);
  float jt=step(h21(vec2(band,tq)),uP3*.15)*(h21(vec2(band,tq+1.))-.5)*.04*uP3;
  vec2 u=uv+vec2(jt+sin(uv.y*30.+uTime*4.)*.0015*uP3,0.);
  vec3 o=src(uv).rgb;
  float l=luma(src(u).rgb);
  float lr=luma(src(u+vec2(.003,0.)).rgb),lb=luma(src(u-vec2(.003,0.)).rgb);
  vec2 e=vec2(1./uRes.x,1./uRes.y)*3.;
  float gx=luma(textureLod(uSrc,u+vec2(e.x,0.),1.).rgb)-luma(textureLod(uSrc,u-vec2(e.x,0.),1.).rgb);
  float gy=luma(textureLod(uSrc,u+vec2(0.,e.y),1.).rgb)-luma(textureLod(uSrc,u-vec2(0.,e.y),1.).rgb);
  float edg=clamp(length(vec2(gx,gy))*4.,0.,1.);
  vec3 h=hc*(l*1.15+.04)+vec3(lr-l,0.,lb-l)*.6*hc.b;
  h+=hc*edg*uP4*1.2;
  float sl=.65+.35*sin(uv.y*uRes.y*.6-uTime*8.);
  h*=mix(1.,sl,uP2);
  h+=hc*.08*exp(-esSq((fract(uv.y*.5-uTime*.15)-.5)/.05))*uP2;
  float fl=flashEnv(1.,9.,uP6)*step(.4,h11(bindex(safePer(1.,uP6))*1.7));
  h*=1.-uP1*.45*fl;
  h*=1.-uP1*.08*(h11(tq)-.5);
  h+=hc*grainN(uv)*.05;
  return mix(o,h,uP5);
}
@style {"id":"es-energy","label":"Energy Edge","desc":"Finds the outlines in the clip and runs crackling neon energy along them, with a soft glow and the clip dimmed behind.","events":[10,3,6,19],"weight":"medium","params":[["Colour",0,{"steps":["Cyan","Magenta","Lime","Orange","Gold","White"]}],["Edge threshold",0.4],["Glow",0.6],["Electric",0.5],["Dim clip",0.4],["Beat pulse",0.4]]}
float esEdge(vec2 uv,float lod,float s){
  vec2 e=s/uRes;
  float tl=luma(textureLod(uSrc,uv+vec2(-e.x,e.y),lod).rgb),t=luma(textureLod(uSrc,uv+vec2(0.,e.y),lod).rgb),tr=luma(textureLod(uSrc,uv+e,lod).rgb);
  float l=luma(textureLod(uSrc,uv-vec2(e.x,0.),lod).rgb),r=luma(textureLod(uSrc,uv+vec2(e.x,0.),lod).rgb);
  float bl=luma(textureLod(uSrc,uv-e,lod).rgb),b=luma(textureLod(uSrc,uv-vec2(0.,e.y),lod).rgb),br=luma(textureLod(uSrc,uv+vec2(e.x,-e.y),lod).rgb);
  float gx=-tl-2.*l-bl+tr+2.*r+br,gy=tl+2.*t+tr-bl-2.*b-br;
  return length(vec2(gx,gy));
}
vec3 fx(vec2 uv){
  vec3 hc=esCol(opt(uP0,6));float k=kick()*uP5;
  vec3 col=src(uv).rgb;
  float th=mix(.1,.9,uP1);
  float e1=smoothstep(th,th+.3,esEdge(uv,1.,1.5));
  float e2=smoothstep(th*.8,th*.8+.5,esEdge(uv,3.,6.));
  vec2 q=uv*uRes/uRes.y;
  float el=vnoise(q*60.+vec2(uTime*6.,-uTime*4.))*vnoise(q*23.-uTime*3.);
  float arc=mix(1.,smoothstep(.15,.45,el)*2.,uP3);
  col*=1.-uP4*.85;
  col+=hc*e1*arc*1.3*(1.+k*.8)+mix(hc,vec3(1.),.6)*e1*smoothstep(.35,.6,el)*uP3;
  col+=hc*e2*uP2*.6*(1.+k*.5);
  return col;
}
@style {"id":"es-split","label":"Split Team Colours","desc":"Splits the screen on a diagonal into two team colour grades, with a glowing seam that throws sparks and jolts on every bar.","events":[10,9,3],"weight":"light","params":[["Team A hue",0.58],["Team B hue",0.02],["Grade strength",0.45],["Angle",0.6],["Seam glow",0.6],["Beat slam",0.5],["Seam position",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 ta=hsv(uP0,.85,1.),tb=hsv(uP1,.85,1.);
  float ang=mix(-.6,.6,uP3);
  vec2 n=vec2(cos(ang),sin(ang));
  float ph=bphase(4.);float slam=exp(-ph*4.*secPerBeat()*3.)*uP5;
  float off=(uP6-.5)*A.x*.8+sin(ph*40.)*.01*slam;
  float s=dot(p,n)-off;
  float px=1.5/uRes.y;
  float side=smoothstep(-px,px,s);
  vec3 c=src(uv).rgb;float l=luma(c);
  vec3 ga=mix(c,ta*(l*1.5+.03)+c*.15,uP2);
  vec3 gb=mix(c,tb*(l*1.5+.03)+c*.15,uP2);
  vec3 col=mix(gb,ga,side);
  float seam=exp(-abs(s)/(.004+.01*slam))*1.2+exp(-abs(s)/.05)*.25;
  vec3 sc=mix(tb,ta,side)*.5+vec3(.6);
  col+=sc*seam*uP4*(1.+slam*1.5);
  vec2 tdir=vec2(-n.y,n.x);
  float along=dot(p,tdir);
  float cell=floor(along*40.);float hs=h21(vec2(cell,floor(uTime*8.)));
  float spk=exp(-length(vec2(fract(along*40.)-.5,(s-(hs-.5)*.06*(.3+slam))*40.))*6.)*step(hs,.25+slam*.4);
  col+=vec3(1.,.9,.7)*spk*uP4*.8;
  return col;
}
@style {"id":"es-victory","label":"Victory Burst","desc":"A golden victory moment on every phrase: rays, a shockwave ring and flying sparks burst from the centre and warm the whole picture, then settle.","events":[10,9,6,7],"weight":"medium","params":[["Burst every",2,{"steps":["Bar","2 bars","4 bars","8 bars"]}],["Rays",0.6],["Sparks",0.6],["Gold grade",0.5],["Shockwave",0.5],["Intensity",0.6],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int bo=opt(uP0,4);float per=bo==0?4.:bo==1?8.:bo==2?16.:32.;
  float P=safePer(per,uP6);
  float tS=fract(uBeats/P)*P*secPerBeat();
  float env=exp(-tS*1.1);
  float pop=exp(-tS*6.);
  vec3 g1=vec3(1.,.78,.3),g2=vec3(1.,.93,.7);
  vec3 c=src(uv).rgb;
  vec3 gold=c*mix(vec3(1.),vec3(1.25,1.02,.62),uP3*env)+g1*luma(c)*.25*uP3*env;
  float r=length(p);float a=atan(p.y,p.x);
  float rn=vnoise(vec2(a*12.,tS*.5))*.6+vnoise(vec2(a*31.,-tS*.4))*.4;
  float rays=pow(smoothstep(.35,.85,rn),2.)*exp(-r*1.6)*uP1*env*(1.+pop);
  float R=tS*mix(.5,1.4,uP4);
  float ring=exp(-abs(r-R)/.015)*exp(-tS*1.4)*uP4;
  float seg=floor(a/TAU*90.);float hs=h11(seg+floor(uBeats/P)*7.3);
  float sr=tS*mix(.3,1.2,hs);
  vec2 sp=vec2(cos((seg+.5)/90.*TAU),sin((seg+.5)/90.*TAU))*sr;
  sp.y-=tS*tS*.08;
  float spark=exp(-length(p-sp)/.004)*step(hs,.7)*exp(-tS*.9)*uP2;
  float core=exp(-r/.08)*pop+exp(-r/.3)*env*.3;
  vec3 add=g1*rays*1.2+g2*ring*1.5+g2*spark*2.+g2*core*.9;
  return gold+add*uP5*1.3;
}
