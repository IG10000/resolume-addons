@family {"family":"Atmos","fid":"IEAT","name":"IM Atmos","kind":"effect","group":"Atmosphere","desc":"IMMINENCE: atmosphere on your clip: haze, god rays from the bright parts, bloom, rolling fog, dreamy diffusion, lit dust, rain on glass, heat shimmer, golden hour and moonlight."}
@common
// ---- Atmos helpers (prefix at) ----
vec3 atLod(vec2 uv,float l){return textureLod(uSrc,clamp(uv,0.,1.),l).rgb;}
// fine grain, a touch stronger in the mids (filmic)
vec3 atGrain(vec3 c,float a){float g=h21(gl_FragCoord.xy+fract(uTime*7.3)*vec2(97.,61.))-.5;return c+g*a*(.3+c*(1.-c)*2.);}
// soft highlight glow: bright parts of the clip spread over a few mip levels (cheap wide bloom)
vec3 atBloom(vec2 uv,float thr,float size){
  vec3 b=vec3(0.);float wsum=0.;
  for(int i=0;i<4;i++){float l=2.+float(i)*mix(.6,1.3,size);float w=1./(1.+float(i)*.6);
    vec3 c=atLod(uv,l);b+=max(c-thr,0.)/(1.-thr+1e-3)*w;wsum+=w;}
  return b/wsum;
}
@style {"id":"at-haze","label":"Haze Layer","desc":"A soft drifting haze settles over the clip, thicker higher up and lit by the bright parts of the picture, like a hazer in a dark room.","events":[1,16,19,4,7],"weight":"medium","params":[["Amount",0.6],["Drift",0.3],["Texture",0.55],["Light scatter",0.6],["Height",0.5],["Tint",0.58],["Tint amount",0.2]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;
  float t=uTime*mix(.02,.25,uP1);
  float n=fbm(p*vec2(1.3,2.2)*mix(.6,1.8,uP2)+vec2(t,-t*.4));
  float n2=fbm(p*3.+vec2(-t*1.3,t*.2)+n);
  float hz=mix(.55,1.,mix(n,n2,.4)*mix(.3,1.,uP2)+(1.-mix(.3,1.,uP2))*.6);
  float h=mix(1.,smoothstep(-.2,.9,uv.y*1.2+(uP4-.5)),.8);
  float amt=uP0*hz*h;
  // light scatters into the haze from nearby bright areas (wide mip blur)
  vec3 sc=atLod(uv,5.)*.6+atLod(uv,7.)*.4;
  vec3 tint=hsv(uP5,uP6,1.);
  vec3 air=(sc*mix(.4,2.6,uP3)+vec3(.07))*tint;
  vec3 c=mix(s,s*(1.-amt*.3)+air,clamp(amt*1.15,0.,1.));
  return atGrain(c,.02);
}
@style {"id":"at-rays","label":"Light Rays from Bright","desc":"The bright parts of the clip throw volumetric god rays outward from a light point you place, like stage light cutting through smoke.","events":[1,12,16,19,7],"weight":"heavy","params":[["Light X",0.5],["Light Y",0.95],["Length",0.6],["Threshold",0.25],["Intensity",0.5],["Tint",0.1],["Tint amount",0.25]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float k=kick();
  vec2 L=vec2(uP0,uP1);
  float len=mix(.15,.75,uP2);
  vec2 d=(uv-L)*len/24.;
  vec2 q=uv-d*h21(gl_FragCoord.xy+fract(uTime)*17.);   // dither hides the steps
  float thr=mix(.08,.8,uP3);
  vec3 acc=vec3(0.);float dec=1.;
  for(int i=0;i<24;i++){
    q-=d;
    vec3 c=atLod(q,2.5);
    float b=smoothstep(thr,thr+.2,max(c.r,max(c.g,c.b)));
    acc+=c*b*dec;dec*=.93;
  }
  acc/=24.*.3;
  vec3 tint=mix(vec3(1.),hsv(uP5,1.,1.),uP6);
  // rays build up away from the light point, so the source itself (often a face) is not burned out
  float away=smoothstep(.02,.3,length((uv-L)*aspect()));
  return atGrain(screenB(s,acc*tint*mix(.2,2.,uP4)*away*(1.+k*.25)),.015);
}
@style {"id":"at-bloom","label":"Soft Bloom","desc":"Highlights bloom into a soft wide glow with an optional anamorphic streak, the expensive-camera look for any clip.","events":[1,4,7,8,11],"weight":"medium","params":[["Threshold",0.3],["Amount",0.55],["Size",0.5],["Streak",0.25],["Warmth",0.55],["Beat glow",0.3]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float k=kick();
  float thr=mix(.12,.9,uP0);
  vec3 b=atBloom(uv,thr,uP2);
  // anamorphic streak: wide horizontal taps on a mid mip level
  vec3 st=vec3(0.);
  for(int i=-4;i<=4;i++){float o=float(i)*.035;vec3 c=atLod(uv+vec2(o,0.),3.);st+=max(c-thr,0.)*exp(-abs(float(i))*.45);}
  st/=3.2;
  vec3 warm=mix(vec3(.75,.85,1.15),vec3(1.15,.95,.75),uP4);
  vec3 add=(b*mix(.3,3.,uP1)+st*vec3(.6,.8,1.2)*uP3*2.)*warm*(1.+k*uP5);
  return atGrain(screenB(s,add),.012);
}
@style {"id":"at-fog","label":"Fog Roll","desc":"Low fog rolls across the bottom of the picture, thick at the floor and wisping upward, lit by the colours of the clip.","events":[1,4,16,12,19],"weight":"medium","params":[["Height",0.4],["Density",0.6],["Speed",0.3],["Brightness",0.5],["Lit by clip",0.5],["Tint",0.6],["Tint amount",0.15]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;float k=kick();
  float t=uTime*mix(.02,.3,uP2);
  float H=mix(.12,.6,uP0);
  vec2 q=vec2(p.x*1.4,uv.y*3.);
  vec2 w=warp(q+vec2(t*1.5,0.),t,1.2);
  float n=fbm(w+vec2(t,0.))*.65+fbm(w*2.3-vec2(t*1.7,0.))*.35;
  float edge=H+(n-.5)*H*.9;
  float dens=smoothstep(edge+.06,edge-.12,uv.y)*mix(.4,1.,uP1);
  dens*=.6+.6*n;
  dens=clamp(dens,0.,1.);
  vec3 lit=atLod(vec2(uv.x,uv.y+.15),6.)*1.6;
  vec3 tint=hsv(uP5,uP6,1.);
  vec3 fogc=mix(vec3(.55),lit,uP4)*tint*mix(.3,1.2,uP3)*(1.+k*.15);
  vec3 c=mix(s,fogc+s*.25,dens);
  return atGrain(c,.015);
}
@style {"id":"at-dreamy","label":"Dreamy Diffusion","desc":"A diffusion-filter look: highlights halate softly, shadows lift a touch and edges melt, while faces stay sharp underneath.","events":[4,12,16,8,17],"weight":"medium","params":[["Amount",0.5],["Glow size",0.5],["Halation",0.4],["Shadow lift",0.3],["Warmth",0.55]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  float gs=mix(2.,5.,uP1);
  vec3 b1=atLod(uv,gs),b2=atLod(uv,gs+1.5);
  vec3 bl=b1*.6+b2*.4;
  // diffusion: the blurred image, weighted by brightness, glows over the sharp one
  float hl=smoothstep(.12,.7,luma(bl));
  vec3 c=mix(s,screenB(s,bl*1.2),uP0*(.4+.6*hl));
  // halation: a warm red-orange rim around strong highlights, like film
  vec3 hb=max(atLod(uv,gs+.8)-.3,0.)*2.5;
  c+=hb*vec3(1.,.35,.15)*uP2*.8;
  c=c*(1.-uP3*.12)+uP3*.06*vec3(.9,.92,1.);
  c*=mix(vec3(.94,.98,1.06),vec3(1.06,1.,.92),uP4);
  return atGrain(c,.015);
}
@style {"id":"at-dustlight","label":"Dust in Light","desc":"Specks of dust float only where the clip is lit, glittering in the bright parts and vanishing in the shadows.","events":[1,12,16,19,4],"weight":"medium","params":[["Amount",0.6],["Size",0.5],["Drift",0.3],["Light needed",0.25],["Brightness",0.55],["Haze",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;
  vec3 lt=atLod(uv,3.5);
  float lm=max(lt.r,max(lt.g,lt.b));float th=mix(.04,.6,uP3);
  float lit=smoothstep(th,th+.2,lm);
  float t=uTime*mix(.01,.15,uP2);
  vec3 dust=vec3(0.);
  for(int l=0;l<3;l++){
    float fl=float(l);float z=fl/2.;
    float sc=mix(55.,16.,z)/mix(.6,1.6,uP1);
    vec2 q=p*sc+vec2(sin(t*3.+fl)*1.5+t*sc*.4,t*sc*(.3+fl*.15))+fl*9.;
    q+=vec2(vnoise(q*.25+t*4.),vnoise(q*.25-t*3.+5.))*.8;
    vec2 id=floor(q);vec2 f=fract(q)-.5;
    vec2 jt=(h22(id+fl*7.)-.5)*.5;
    float h=h21(id+fl*3.1);
    if(h>mix(.04,.4,uP0))continue;
    float d=length(f-jt)/sc;
    float r=mix(.0008,.004,z)*mix(.6,1.6,uP1);
    float tw=.6+.4*sin(uTime*(1.5+h*5.)+h*60.);
    vec2 fw=abs(f);float win=(1.-smoothstep(.3,.5,fw.x))*(1.-smoothstep(.3,.5,fw.y));
    dust+=(smoothstep(r+1.5/uRes.y,r-1.5/uRes.y,d)+exp(-d/(r*2.))*.3)*tw*mix(.5,1.,z)*win;
  }
  vec3 lc=normalize(lt+1e-3)*1.4;
  vec3 c=s+lc*lit*(dust*mix(.6,3.,uP4)+uP5*.12*fbm(p*2.+t*2.));
  return atGrain(c,.012);
}
@style {"id":"at-rain","label":"Rain on Glass","desc":"The clip seen through a rainy window: drops bend the light, fresh drops slide down leaving trails, and the glass behind is soft and misted.","events":[16,19,4,12],"weight":"heavy","params":[["Rain",0.5],["Blur behind",0.35],["Drop size",0.5],["Slide speed",0.4],["Mist",0.35]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float ds=mix(.6,1.6,uP2);
  vec2 n=vec2(0.);float cover=0.;
  // still drops
  for(int l=0;l<2;l++){
    float fl=float(l);
    float sc=mix(10.,18.,fl)/ds;
    vec2 q=p*sc+fl*13.;
    vec2 id=floor(q);vec2 f=fract(q)-.5;
    float h=h21(id+fl*5.);
    if(h<mix(.15,.75,uP0)){
      vec2 c=(h22(id+fl*9.)-.5)*.5;
      float life=fract(uTime*.07*(.5+h)+h*5.);
      float r=mix(.12,.3,h21(id+2.))*smoothstep(0.,.1,life)*(1.-smoothstep(.8,1.,life));
      vec2 d=f-c;float l2=length(d);
      float m=smoothstep(r,r*.7,l2);
      n+=d/max(r,1e-3)*m*.9;cover=max(cover,m);
    }
  }
  // sliding drops with trails: one per column, running down
  float cw=mix(.04,.09,uP2);
  float col=floor((p.x+A.x*.5)/cw);
  float hc=h11(col*1.7);
  if(hc<mix(.1,.55,uP0)){
    float sp=mix(.05,.35,uP3)*(.5+hc);
    float y0=.7-mod(uTime*sp+hc*3.,1.6);
    float wob=sin(p.y*30.+hc*20.)*.004;
    float xc=-A.x*.5+(col+.5)*cw+(hc-.5)*cw*.4+wob;
    vec2 d=vec2((p.x-xc)/(cw*.45),(p.y-y0)/(cw*.6));
    float r=.5*ds*.7;float l2=length(d);
    float m=smoothstep(r,r*.6,l2);
    n+=d*m*.8;cover=max(cover,m);
    // the trail of tiny drops above it
    float ty=p.y-y0;
    if(ty>0.&&ty<.35){
      float tc=fract(ty*45.)-.5;float tx=(p.x-xc)/(cw*.2);
      float tm=smoothstep(.3,.1,length(vec2(tx,tc)))*step(.5,h11(floor(ty*45.)+col))*(1.-ty/.35);
      n+=vec2(tx,tc)*tm*.3;cover=max(cover,tm*.8);
      cover=max(cover,smoothstep(.4,.1,abs(tx))*.35*(1.-ty/.35));
    }
  }
  float bl=mix(1.,5.,uP1);
  vec3 back=atLod(uv,bl);
  back=mix(back,back*.85+vec3(.07,.08,.09),uP4);
  vec3 thru=atLod(uv-n*.06/A,.5)*1.05;
  vec3 c=mix(back,thru,clamp(cover,0.,1.));
  // a tiny bright edge where drops catch the light
  c+=vec3(.9,.95,1.)*clamp(dot(n,vec2(-.6,.8)),0.,1.)*cover*.12;
  return atGrain(c,.015);
}
@style {"id":"at-heat","label":"Heat Shimmer","desc":"Rising heat ripples the picture like air above a desert road, strongest near the bottom, with a faint warm haze.","events":[1,2,16,19,20],"weight":"light","params":[["Strength",0.45],["Speed",0.45],["Ripple size",0.5],["Height",0.55],["Heat tint",0.25]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float t=uTime*mix(.2,1.6,uP1);
  float sc=mix(14.,4.,uP2);
  float zone=smoothstep(mix(.2,1.1,uP3),0.,uv.y);
  vec2 q=p*sc*vec2(1.,1.6)+vec2(0.,-t);
  vec2 off=vec2(vnoise(q)-.5,vnoise(q+vec2(5.2,1.3)-vec2(0.,t*.3))-.5);
  off+=.5*vec2(vnoise(q*2.1+3.)-.5,vnoise(q*2.1+9.)-.5);
  off*=mix(0.,.018,uP0)*zone;
  vec3 c=vec3(src(uv+off*vec2(1.,.6)).r,src(uv+off*vec2(1.,.6)*1.08).g,src(uv+off*vec2(1.,.6)*1.16).b);
  c=mix(c,c*vec3(1.08,1.,.9)+vec3(.03,.015,0.),uP4*zone);
  return c;
}
@style {"id":"at-golden","label":"Golden Hour","desc":"A warm low-sun grade with a soft sun glow and flare from the side, while skin tones stay natural.","events":[4,12,16,17,8],"weight":"light","params":[["Mix",0.7],["Warmth",0.55],["Sun position",0.85],["Sun glow",0.5],["Flare",0.35],["Contrast",0.4]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;
  float l=luma(s);
  // split tone: warm highlights, gently warmer mids, shadows kept clean
  vec3 g=s;
  g=mix(g,g*vec3(1.12,1.,.8),smoothstep(.25,.9,l)*uP1*1.2);
  g=mix(g,g*vec3(1.04,1.,.94),uP1);
  g=mix(vec3(l),g,1.05);
  float ct=mix(.9,1.2,uP5);
  g=clamp((g-.5)*ct+.5,0.,1.5);
  vec2 sun=vec2(mix(-A.x*.55,A.x*.55,uP2),.32);
  float d=length(p-sun);
  vec3 sunc=vec3(1.,.72,.38);
  vec3 glw=sunc*(exp(-d/.25)*.55+exp(-d/.07)*.4)*uP3;
  // flare: ghosts along the line through the centre and a soft horizontal streak
  vec2 ax=-sun;float fl=0.;
  for(int i=1;i<=3;i++){vec2 gp=sun+ax*(.6+float(i)*.45);fl+=smoothstep(.06+float(i)*.02,0.,length(p-gp))*(.25/float(i));}
  fl+=exp(-abs(p.y-sun.y)/.01)*exp(-abs(p.x-sun.x)/.5)*.4;
  vec3 c=screenB(g,glw+sunc*fl*uP4);
  return atGrain(mix(s,c,uP0),.015);
}
@style {"id":"at-moon","label":"Moonlight Wash","desc":"Turns the clip into a cool night scene: deep blue shadows, silvery highlights and a soft moon glow from above.","events":[16,4,12,19,1],"weight":"light","params":[["Mix",0.75],["Darkness",0.45],["Blue",0.6],["Moon glow",0.45],["Moon position",0.3],["Silver highlights",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  vec3 s=src(uv).rgb;
  float l=luma(s);
  vec3 g=mix(vec3(l),s,.35);
  g*=mix(1.,.45,uP1);
  vec3 blue=vec3(.55,.75,1.15);
  g=mix(g,g*blue,uP2);
  g+=vec3(.0,.01,.03)*uP2;
  // silvery highlights
  g=mix(g,vec3(.85,.92,1.)*l*1.1,smoothstep(.55,.95,l)*uP5);
  vec2 moon=vec2(mix(-A.x*.45,A.x*.45,uP4),.36);
  float d=length(p-moon);
  vec3 mg=vec3(.7,.82,1.)*(exp(-d/.3)*.35+exp(-d/.06)*.25)*uP3;
  vec3 c=screenB(g,mg);
  return atGrain(mix(s,c,uP0),.02);
}
