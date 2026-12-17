@family {"family":"Corporate","fid":"IECO","name":"IM Corporate","kind":"source","group":"Corporate & Tech","desc":"IMMINENCE: calm, premium backgrounds for conferences, keynotes, launches and expos: data grids, networks, charts, gradient meshes, hex and circuit patterns, a dotted globe and minimal waves."}
@common
// ---------------- Corporate helpers (co*) ----------------
// two-tone palettes: 0 blue, 1 teal, 2 violet, 3 gold, 4 red. t: 0 deep .. 1 bright
vec3 coPal(int k,float t){
  vec3 a,b,c;
  if(k==1){a=vec3(.0,.08,.09);b=vec3(.0,.62,.6);c=vec3(.7,1.,.9);}
  else if(k==2){a=vec3(.05,.02,.12);b=vec3(.45,.2,1.);c=vec3(1.,.6,.95);}
  else if(k==3){a=vec3(.08,.05,.01);b=vec3(.95,.62,.2);c=vec3(1.,.95,.8);}
  else if(k==4){a=vec3(.1,.01,.02);b=vec3(.92,.12,.2);c=vec3(1.,.7,.6);}
  else{a=vec3(.01,.03,.1);b=vec3(.1,.45,1.);c=vec3(.7,.95,1.);}
  t=clamp(t,0.,1.);
  return t<.6?mix(a,b,t/.6):mix(b,c,(t-.6)/.4);
}
float coAA(float d,float w){float f=fwidth(d)*.8+1e-5;return smoothstep(w+f,w-f,abs(d));}
@style {"id":"co-grid","label":"Data Grid Flow","desc":"A calm grid floor stretching to a glowing horizon, with points of light running along its lines like data on the move.","events":[5,14,6,11],"weight":"medium","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Speed",0.3],["Pulses",0.5],["Grid size",0.5],["Horizon glow",0.6],["Tilt",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  float hz=mix(.35,.75,uP5);
  float dy=hz-p.y;
  vec3 col=vec3(0.);
  col+=coPal(pk,.75)*exp(-abs(dy)*mix(8.,4.,uP4))*.5*uP4;
  if(dy>.005){
    float z=.35/dy;
    float k=mix(3.,7.,uP3);
    vec2 g=vec2(p.x*z*k,z*k+uTime*mix(.1,1.,uP1));
    vec2 f=abs(fract(g)-.5);vec2 fw=fwidth(g);
    float lx=smoothstep(fw.x*1.5,0.,f.x-.012*z*.1),lz=smoothstep(fw.y*1.5,0.,f.y-.012*z*.1);
    float fade=exp(-z*.12)*smoothstep(0.,.05,dy);
    float lines=max(lx,lz)*fade;
    // dots on the crossings
    float dots=smoothstep(.08,.02,length(fract(g)-.5))*fade;
    // pulses running along the lines that go into the distance
    float ci=floor(g.x+.5);float hc=h11(ci*1.37);
    float pp=fract(uTime*mix(.05,.25,uP1)*(.5+hc)+hc*9.);
    float zpos=pp*30.;
    float dz=(z*k)-zpos*1.;
    float pulse=exp(-abs(fract(g.x+.5)-.5)/max(fw.x,1e-4)*.6)*exp(-max(-dz,0.)*6.-max(dz,0.)*2.5)*step(hc,uP2)*fade*1.5;
    float ri=floor(g.y+.5);float hr=h11(ri*2.1+3.);
    float px2=fract(uTime*.07*(.5+hr)+hr*5.)*40.-20.;
    float pulse2=exp(-abs(fract(g.y+.5)-.5)/max(fw.y,1e-4)*.6)*exp(-abs(g.x-px2)*.6)*step(hr,uP2*.6)*fade;
    col+=coPal(pk,.55)*lines*.55+coPal(pk,.85)*dots*.5+coPal(pk,1.)*(pulse+pulse2);
  }
  return col;
}
@style {"id":"co-network","label":"Network Nodes","desc":"Glowing nodes drift slowly and link up with fine lines when they come close, with sparks of light travelling between them: the connected-world look.","events":[5,14,6,11],"weight":"heavy","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Density",0.5],["Speed",0.3],["Link reach",0.5],["Sparks",0.5],["Depth",0.5]]}
vec2 coNode(vec2 id,float t){vec2 h=h22(id);return id+.5+.38*vec2(sin(t*(.6+h.x)+h.y*6.28),cos(t*(.5+h.y)+h.x*6.28));}
vec3 coNet(vec2 p,float sc,float t,int pk,float reach,float spk,float seed){
  vec2 g=p*sc+seed;vec2 id=floor(g);
  float lines=0.,nodes=0.,sparks=0.;
  vec2 P[9];
  for(int j=0;j<9;j++){vec2 o=vec2(float(j%3)-1.,float(j/3)-1.);P[j]=coNode(id+o,t);}
  for(int j=0;j<9;j++){
    float dn=length(g-P[j]);
    nodes+=exp(-dn*22.)+smoothstep(.06,.03,dn)*.8;
    for(int k=j+1;k<9;k++){
      vec2 d=P[k]-P[j];float L=length(d);
      if(L>mix(.9,1.5,reach))continue;
      float sd=sdSeg(g,P[j],P[k]);
      float a=smoothstep(mix(.9,1.5,reach),.4,L);
      lines+=smoothstep(.02,.0,sd)*a*.7+exp(-sd*40.)*a*.15;
      float hs=h21(id*7.+vec2(float(j),float(k)));
      if(hs<spk*.35){float tt=fract(t*.4+hs*7.);vec2 sp=mix(P[j],P[k],tt);sparks+=exp(-length(g-sp)*30.)*a;}
    }
  }
  return coPal(pk,.55)*lines+coPal(pk,.9)*nodes*.8+vec3(1.)*sparks;
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  float t=uTime*mix(.1,.7,uP2);
  float sc=mix(3.,7.,uP1);
  vec3 col=coNet(p,sc,t,pk,uP3,uP4,0.);
  if(uP5>.01)col+=coNet(p+vec2(.13,.07),sc*1.9,t*.7,pk,uP3,uP4*.5,17.)*.35*uP5;
  col+=coPal(pk,.4)*exp(-length(p)*1.5)*.08;
  return col;
}
@style {"id":"co-bars","label":"Bar Chart Rise","desc":"Glossy 3D bars rise one after another to new values on every phrase, with lit tops, a trend line and a faint grid: instant results-and-growth story.","events":[5,14,6,11],"weight":"light","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Bars",4,{"ints":[4,12]}],["Growth",0.6],["Trend line",1,"toggle"],["Change every",1,{"steps":["4 bars","8 bars","16 bars"]}],["Glow",0.5]]}
float coBarH(float i,float n,float ep,float gr){float h=h11(i*3.7+ep*11.3);return clamp(.25+.55*h*(1.-gr*.6)+gr*.6*(i/(n-1.))*.8,.08,.95);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int pk=opt(uP0,5);
  float n=irange(uP1,4.,12.);
  float per=opt(uP4,3)==0?16.:opt(uP4,3)==1?32.:64.;
  float ep=bindex(per);float ph=bphase(per)*per*secPerBeat();
  float W=A.x*.78;float x0=-W*.5;float bwid=W/n;
  float base=-.36;float H=.62;
  vec3 col=vec3(0.);
  // grid lines
  for(int i=0;i<5;i++){float y=base+H*float(i)/4.;col+=coPal(pk,.35)*smoothstep(px,0.,abs(p.y-y)-.0005)*.35*step(abs(p.x),W*.5+.02);}
  float i=floor((p.x-x0)/bwid);
  vec2 top0,top1;
  if(i>=0.&&i<n){
    float h0=coBarH(i,n,ep-1.,uP2),h1=coBarH(i,n,ep,uP2);
    float a=smoothstep(0.,1.,clamp((ph-i*.12)/.9,0.,1.));a=1.-pow(1.-a,3.);
    float h=mix(h0,h1,a)*H;
    float cx=x0+(i+.5)*bwid;float hw=bwid*.32;
    float dep=bwid*.12;
    vec3 bc=coPal(pk,.45+.45*i/max(n-1.,1.));
    // front face
    float fd=sdBox(p-vec2(cx,base+h*.5),vec2(hw,h*.5));
    float front=smoothstep(px,-px,fd);
    vec3 fc=bc*mix(.55,1.05,(p.y-base)/max(h,.01));
    // side face (slanted)
    vec2 sq=p-vec2(cx+hw,base);
    float side=step(0.,sq.x)*step(sq.x,dep)*step(sq.x*.7,sq.y)*step(sq.y,h+sq.x*.7);
    // top face
    vec2 tq=p-vec2(cx-hw,base+h);
    float topf=step(0.,tq.y)*step(tq.y,dep*.7)*step(tq.y/.7,tq.x)*step(tq.x,hw*2.+tq.y/.7);
    col=mix(col,bc*.45,side*(1.-front));
    col=mix(col,mix(bc,vec3(1.),.45),topf*(1.-front));
    col=mix(col,fc,front);
    col+=bc*exp(-length((p-vec2(cx,base+h))*vec2(.6,2.))/.04)*.45*uP5;
    col+=vec3(1.)*exp(-abs(fd)/.0015)*.15*front;
  }
  // baseline
  col+=coPal(pk,.9)*smoothstep(px,0.,abs(p.y-base)-.001)*step(abs(p.x),W*.5+.03);
  // trend line through the tops
  if(uP3>.5){
    float best=1e3;
    for(int j=0;j<12;j++){float fj=float(j);if(fj>=n-1.)break;
      float aj=1.-pow(1.-clamp((ph-fj*.12)/.9,0.,1.),3.),ak=1.-pow(1.-clamp((ph-(fj+1.)*.12)/.9,0.,1.),3.);
      vec2 a=vec2(x0+(fj+.5)*bwid,base+mix(coBarH(fj,n,ep-1.,uP2),coBarH(fj,n,ep,uP2),aj)*H+.03);
      vec2 b=vec2(x0+(fj+1.5)*bwid,base+mix(coBarH(fj+1.,n,ep-1.,uP2),coBarH(fj+1.,n,ep,uP2),ak)*H+.03);
      best=min(best,sdSeg(p,a,b));}
    col+=vec3(1.)*smoothstep(px,-px,best-.002)*.9+coPal(pk,1.)*exp(-best/.012)*.35;
  }
  return col;
}
@style {"id":"co-mesh","label":"Clean Gradient Mesh","desc":"Large soft fields of colour that slowly flow into each other with a fine grain: the premium keynote background that sits calmly under any text.","events":[5,6,14,11,4],"weight":"light","params":[["Palette",0,{"steps":["Ocean","Sunrise","Aurora","Royal","Midnight"]}],["Speed",0.25],["Softness",0.5],["Brightness",0.7],["Grain",0.3],["Light streak",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  vec3 c0,c1,c2,c3;
  if(pk==0){c0=vec3(.02,.06,.2);c1=vec3(.05,.4,.85);c2=vec3(.2,.8,.9);c3=vec3(.35,.2,.8);}
  else if(pk==1){c0=vec3(.25,.05,.15);c1=vec3(1.,.45,.25);c2=vec3(1.,.8,.45);c3=vec3(.8,.2,.45);}
  else if(pk==2){c0=vec3(.02,.12,.15);c1=vec3(.1,.8,.55);c2=vec3(.4,.3,.95);c3=vec3(.1,.5,.9);}
  else if(pk==3){c0=vec3(.08,.02,.18);c1=vec3(.45,.15,.75);c2=vec3(.95,.7,.35);c3=vec3(.2,.1,.5);}
  else{c0=vec3(.01,.01,.04);c1=vec3(.06,.12,.35);c2=vec3(.3,.45,.8);c3=vec3(.12,.05,.25);}
  float t=tmod(mix(.03,.25,uP1),1000.);
  vec2 q=warp(p*.9,t,.6);
  vec2 b1=vec2(sin(t*.7)*.5,cos(t*.5)*.3),b2=vec2(cos(t*.6+2.)*.6,sin(t*.8+1.)*.35),b3=vec2(sin(t*.45+4.)*.55,cos(t*.65+3.)*.3);
  float s=mix(.12,.45,uP2);
  float w1=exp(-dot(q-b1,q-b1)/s),w2=exp(-dot(q-b2,q-b2)/s),w3=exp(-dot(q-b3,q-b3)/s);
  vec3 col=c0;
  col=mix(col,c1,w1);col=mix(col,c3,w3*.9);col=mix(col,c2,w2*.85);
  col*=mix(.4,1.2,uP3);
  float st=exp(-pow((p.x*.4+p.y)-.2*sin(t*.5),2.)*30.)*uP5*.25;
  col+=mix(c2,vec3(1.),.5)*st;
  col+=grainN(uv)*.06*uP4;
  return max(col,0.);
}
@style {"id":"co-line","label":"Line Graph Glow","desc":"A glowing line graph draws itself across the screen over a soft filled area, data points popping as it passes, then holds and redraws with new data.","events":[5,14,6,11],"weight":"medium","params":[["Colours",1,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Draw time",0,{"steps":["4 bars","8 bars","16 bars"]}],["Rise",0.6],["Fill",0.6],["Points",1,"toggle"],["Grid",0.5]]}
float coSer(float x,float ep,float rise){float v=.5+.22*(vnoise(vec2(x*5.,ep*7.))-.5)*2.+.12*(vnoise(vec2(x*13.,ep*3.))-.5)*2.;return v+rise*(x-.5)*.5;}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int pk=opt(uP0,5);
  float per=opt(uP1,3)==0?16.:opt(uP1,3)==1?32.:64.;
  float ep=bindex(per);float ph=bphase(per);
  float W=A.x*.8,x0=-W*.5,base=-.34,H=.6;
  float draw=smoothstep(0.,.7,ph);
  float xh=x0+W*draw;
  vec3 col=vec3(0.);
  // grid
  vec2 gq=vec2((p.x-x0)/W*10.,(p.y-base)/H*5.);
  vec2 gf=abs(fract(gq+.5)-.5)/fwidth(gq);
  float grid=(1.-min(min(gf.x,gf.y),1.))*step(abs(p.x),W*.5)*step(base,p.y)*step(p.y,base+H);
  col+=coPal(pk,.4)*grid*.25*uP5;
  // the series sampled at 16 points: distance to the nearest segments
  float N=16.;float fx_=(p.x-x0)/W*(N-1.);float i0=clamp(floor(fx_),0.,N-2.);
  float best=1e3;
  for(int j=-1;j<=1;j++){float i=clamp(i0+float(j),0.,N-2.);
    vec2 a=vec2(x0+W*i/(N-1.),base+H*coSer(i/(N-1.),ep,uP2));
    vec2 b=vec2(x0+W*(i+1.)/(N-1.),base+H*coSer((i+1.)/(N-1.),ep,uP2));
    best=min(best,sdSeg(p,a,b));}
  float vis=smoothstep(xh+.002,xh-.002,p.x);
  // area fill under the line
  float xi=clamp(fx_,0.,N-1.);float fi=floor(min(xi,N-2.));float ft=xi-fi;
  float yl=base+H*mix(coSer(fi/(N-1.),ep,uP2),coSer((fi+1.)/(N-1.),ep,uP2),ft);
  float under=step(base,p.y)*step(p.y,yl)*step(abs(p.x),W*.5);
  col+=coPal(pk,.55)*under*vis*mix(.05,.5,(p.y-base)/max(yl-base,.01))*uP3;
  col+=coPal(pk,1.)*smoothstep(.004,.0015,best)*vis+coPal(pk,.8)*exp(-best/.015)*.5*vis;
  // points
  if(uP4>.5){float ki=floor(fx_+.5);if(ki>=0.&&ki<N){vec2 c=vec2(x0+W*ki/(N-1.),base+H*coSer(ki/(N-1.),ep,uP2));
    float on=smoothstep(0.,.03,xh-c.x);float d=length(p-c);
    col=mix(col,vec3(1.),smoothstep(.007+px,.007-px,d)*on);col+=coPal(pk,.9)*smoothstep(.002,0.,abs(d-.012))*on;}}
  // drawing head
  float hy=base+H*coSer(clamp((xh-x0)/W,0.,1.),ep,uP2);
  float hd=length(p-vec2(xh,hy));
  col+=vec3(1.)*exp(-hd/.008)*step(ph,.72)+coPal(pk,1.)*exp(-hd/.04)*.4*step(ph,.72);
  // fade out before the next draw
  col*=1.-smoothstep(.93,1.,ph);
  col+=coPal(pk,.9)*smoothstep(px,0.,abs(p.y-base)-.001)*step(abs(p.x),W*.5)*.7;
  return col;
}
@style {"id":"co-hex","label":"Hex Tech Pattern","desc":"A fine honeycomb of hexagons with glowing edges; waves of light roll across it and single cells flicker on like a system coming alive.","events":[5,14,10,6],"weight":"light","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Cell size",0.5],["Wave speed",0.35],["Sparkle",0.5],["Edge glow",0.5],["Fill",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  float sc=mix(22.,8.,uP1);
  vec2 q=p*sc;
  const vec2 s=vec2(1.,1.7320508);
  vec2 a=mod(q,s)-s*.5,b=mod(q-s*.5,s)-s*.5;
  vec2 gv=dot(a,a)<dot(b,b)?a:b;
  vec2 id=q-gv;
  float ed=.5-max(abs(gv.x)*.5+abs(gv.y)*.866,abs(gv.x));
  float hd=sdHex(gv,.5);
  float fw=fwidth(ed)*1.2;
  float edge=smoothstep(.03+fw,.03-fw,ed)+exp(-ed*14.)*.4*uP4;
  hd=-ed;
  vec2 cp=id/sc;
  float t=uTime*mix(.1,.8,uP2);
  float wave=exp(-pow(fract(cp.x*.35+cp.y*.2-t*.25)-.5,2.)*18.);
  float hh=h21(id);
  float spk=pow(.5+.5*sin(uTime*(.5+hh*2.)+hh*60.),20.)*step(1.-uP3*.4,hh);
  float lit=max(wave*.8,spk);
  float vig=exp(-dot(p,p)*1.2);
  vec3 col=coPal(pk,.55)*edge*(.4+1.1*lit)*vig;
  col+=coPal(pk,.7)*smoothstep(.0,-.3,hd)*lit*uP5*.7*vig;
  col+=coPal(pk,.3)*smoothstep(0.,-.4,hd)*.06*uP5*vig;
  return col;
}
@style {"id":"co-bokeh","label":"Soft Bokeh Brand","desc":"Big, slow out-of-focus discs of light in two brand-style colours drifting over a soft glow: elegant and calm behind speakers and logos.","events":[5,6,7,14,4],"weight":"medium","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Amount",0.5],["Size",0.5],["Speed",0.25],["Background glow",0.5],["Rims",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  vec3 col=coPal(pk,.25)*exp(-length(p*vec2(.8,1.2))*1.8)*uP4*.7;
  float t=uTime*mix(.02,.12,uP3);
  for(int l=0;l<3;l++){
    float fl=float(l);float sc=mix(2.2,4.5,fl/2.)/mix(.6,1.4,uP2);
    vec2 g=p*sc+vec2(t*(1.+fl*.5),sin(t+fl)*.3)+fl*3.7;
    vec2 id=floor(g),f=fract(g)-.5;
    vec2 h=h22(id+fl*11.);
    vec2 jp=(h-.5)*.35+.08*vec2(sin(uTime*.2+h.x*6.),cos(uTime*.17+h.y*6.));
    float r=mix(.18,.3,h.y);
    float d=length(f-jp);
    float disc=smoothstep(r,r-mix(.04,.12,fl/2.),d);
    float rim=smoothstep(r*.55,r,d)*disc;
    float on=step(h.x,mix(.25,.85,uP1));
    vec3 c=coPal(pk,mix(.5,.95,h.y))*mix(.35,.75,1.-fl/2.);
    if(h.x<.2)c=mix(c,vec3(1.),.3);
    col+=c*disc*on*(.55+.45*rim*uP5*2.)*(.7+.3*sin(uTime*.3+h.x*9.));
  }
  return col;
}
@style {"id":"co-circuit","label":"Circuit Traces","desc":"A dark circuit board of fine traces with round pads; pulses of light race along the traces like signals through a chip.","events":[5,14,10,6],"weight":"medium","params":[["Colours",1,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Scale",0.65],["Pulse speed",0.4],["Pulses",0.6],["Trace glow",0.4],["Pads",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  float sc=mix(20.,7.,uP1);
  vec2 g=p*sc;vec2 id=floor(g);vec2 f=fract(g)-.5;
  float h=h21(id);float h2=h21(id+17.);
  // Truchet tiles: every cell joins edge midpoints in pairs with a 45 degree jog, so traces always run on
  vec2 q=f;if(h<.5)q.x=-q.x;
  float d=min(min(sdSeg(q,vec2(-.5,0.),vec2(-.18,0.)),sdSeg(q,vec2(-.18,0.),vec2(0.,.18))),sdSeg(q,vec2(0.,.18),vec2(0.,.5)));
  d=min(d,min(min(sdSeg(q,vec2(.5,0.),vec2(.18,0.)),sdSeg(q,vec2(.18,0.),vec2(0.,-.18))),sdSeg(q,vec2(0.,-.18),vec2(0.,-.5))));
  // vias on some edge midpoints
  float pad=1e3;
  if(h21(id+vec2(.5,0.))>.8)pad=min(pad,length(f-vec2(-.5,0.)));
  if(h21(id+vec2(0.,.5))>.8)pad=min(pad,length(f-vec2(0.,.5)));
  pad-=.12;
  float fw=fwidth(g.x)*1.2;
  float tr=smoothstep(.045+fw,.045-fw,d);
  float pd=uP5>.5?smoothstep(fw,-fw,pad)*(1.-smoothstep(fw,-fw,pad+.065)*.75):0.;
  float lane=h21(floor(id/vec2(6.,3.))+3.);
  vec2 dir=lane<.5?vec2(1.,.3):vec2(-.3,1.);
  float pulse=pow(fract(dot(id+f,dir)*.08-uTime*mix(.1,.8,uP2)*(.6+lane)+lane*9.),24.)*step(lane,uP3);
  float vig=exp(-dot(p,p)*.9);
  vec3 col=coPal(pk,.42)*tr*.8*vig+coPal(pk,.5)*exp(-d*8.)*.12*uP4*vig;
  col+=coPal(pk,.75)*pd*vig;
  col+=coPal(pk,1.)*tr*pulse*1.4+coPal(pk,.8)*exp(-d*6.)*pulse*.5;
  return col;
}
@style {"id":"co-globe","label":"Globe Dots","desc":"A slowly turning globe made of dots with an atmosphere rim, glowing arcs looping between points on it: global reach without any real map.","events":[5,14,6,11,13],"weight":"heavy","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Size",0.6],["Spin",0.3],["Arcs",1,"toggle"],["Dot density",0.5],["Atmosphere",0.6]]}
vec3 coRotY(vec3 v,float a){float c=cos(a),s=sin(a);return vec3(c*v.x+s*v.z,v.y,-s*v.x+c*v.z);}
vec3 coTilt(vec3 v){float c=cos(.35),s=sin(.35);return vec3(v.x,c*v.y-s*v.z,s*v.y+c*v.z);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  int pk=opt(uP0,5);
  float R=mix(.25,.46,uP1);
  float ang=tmod(mix(.03,.4,uP2),TAU);
  float r=length(p);
  vec3 col=vec3(0.);
  // atmosphere
  col+=coPal(pk,.7)*exp(-max(r-R,0.)/.04)*smoothstep(R*.6,R,r)*.7*uP5;
  if(r<R){
    vec3 n=vec3(p,sqrt(max(R*R-r*r,0.)))/R;
    vec3 w=coRotY(coTilt(n),ang);
    float lat=asin(clamp(w.y,-1.,1.)),lon=atan(w.x,w.z);
    float rows=floor(mix(40.,90.,uP4));
    float li=floor((lat/PI+.5)*rows);float latc=((li+.5)/rows-.5)*PI;
    float cnt=max(floor(rows*2.*cos(latc)),1.);
    float lo=(lon/TAU+.5)*cnt;float loi=floor(lo);float lonc=((loi+.5)/cnt-.5)*TAU;
    vec3 cpt=vec3(cos(latc)*sin(lonc),sin(latc),cos(latc)*cos(lonc));
    float dd=length(w-cpt);
    float land=fbm(vec2(lonc*1.3,latc*2.)+vec2(3.,7.))*.6+fbm(cpt.xz*2.2+cpt.y)*.4;
    float isL=smoothstep(.5,.54,land);
    float ds=mix(.3,.55,isL)*PI/rows;
    float dotm=smoothstep(ds,ds*.55,dd);
    float shade=.35+.65*n.z;
    col+=coPal(pk,mix(.35,.95,isL))*dotm*shade*mix(.35,1.,isL);
    col+=coPal(pk,.15)*.2*shade;
  }
  col+=coPal(pk,.8)*exp(-abs(r-R)/.003)*.5;
  // arcs between points, lifted above the surface, drawn over time
  if(uP3>.5){
    for(int k=0;k<3;k++){
      float fk=float(k);float cyc=uTime*.12+fk*.33;float ep=floor(cyc);float ph=fract(cyc);
      vec2 h1=h22(vec2(ep,fk)),h2=h22(vec2(ep+.5,fk+9.));
      vec3 a=normalize(vec3(cos(h1.x*6.28)*.9,(h1.y-.5)*1.2,sin(h1.x*6.28)));
      vec3 b=normalize(vec3(cos(h2.x*6.28)*.9,(h2.y-.5)*1.2,sin(h2.x*6.28)));
      float best=1e3;vec3 prev;vec2 pv;
      float drawn=smoothstep(0.,.5,ph);float fade=1.-smoothstep(.75,1.,ph);
      for(int i=0;i<=12;i++){
        float t=float(i)/12.;
        float om=acos(clamp(dot(a,b),-1.,1.));
        vec3 v=(sin((1.-t)*om)*a+sin(t*om)*b)/max(sin(om),1e-3);
        v*=1.+.25*sin(PI*t)*om/PI*1.2;
        vec3 vs=coRotY(v,-ang);vs=vec3(vs.x,cos(.35)*vs.y+sin(.35)*vs.z,-sin(.35)*vs.y+cos(.35)*vs.z);
        vec2 sp=vs.xy*R;
        bool front=vs.z>0.||length(vs.xy)>1.;
        if(i>0&&t<=drawn+.001&&front)best=min(best,sdSeg(p,pv,sp));
        pv=sp;
      }
      col+=mix(coPal(pk,1.),vec3(1.),.4)*(smoothstep(px,-px,best-.0015)+exp(-best/.008)*.35)*fade;
    }
  }
  return col;
}
@style {"id":"co-waves","label":"Minimal Waves","desc":"A ribbon of fine parallel lines flowing in slow waves across the screen with a soft colour gradient: minimal, modern, easy under text.","events":[5,6,14,11,4],"weight":"light","params":[["Colours",0,{"steps":["Blue","Teal","Violet","Gold","Red"]}],["Lines",0.6],["Speed",0.3],["Wave height",0.5],["Line glow",0.4],["Position",0.45]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int pk=opt(uP0,5);
  float n=floor(mix(10.,30.,uP1));
  float t=tmod(mix(.05,.5,uP2),1000.);
  vec3 col=vec3(0.);
  float yc=mix(-.3,.3,uP5);
  for(int i=0;i<30;i++){if(float(i)>=n)break;
    float fi=float(i)/max(n-1.,1.);
    float ph=fi*1.2;
    float y=yc+(fi-.5)*.18*mix(.6,1.4,uP3)
      +sin(p.x*2.2+t*1.3+ph)*.08*uP3*2.*(.6+.4*fi)
      +sin(p.x*4.1-t*.9+ph*1.7)*.03*uP3*2.
      +sin(p.x*.9+t*.4)*.05;
    float d=abs(p.y-y);
    float fw=fwidth(p.y-y)+1e-4;
    float ln=smoothstep(fw*1.5,0.,d-.0006);
    float fade=smoothstep(A.x*.55,A.x*.2,abs(p.x+.1*sin(t*.3+fi*3.)));
    col+=coPal(pk,.45+.55*fi)*(ln*.8+exp(-d/.01)*.12*uP4)*fade;
  }
  return col;
}
