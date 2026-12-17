@family {"family":"IMAG","fid":"IEIM","name":"IM IMAG Looks","kind":"effect","group":"Camera Looks","desc":"IMMINENCE: broadcast-grade looks for the live camera on the big screens (IMAG). Faces stay readable and skin stays natural by default; every strong look sits behind an Amount control."}
@common
// ---- IMAG helpers (prefix img) ----
// soft skin-tone mask from YCbCr: 1 on natural skin of every tone, 0 elsewhere (used to protect faces)
float imgSkin(vec3 c){
  float cb=-.1687*c.r-.3313*c.g+.5*c.b+.5,cr=.5*c.r-.4187*c.g-.0813*c.b+.5;
  float m=smoothstep(.26,.31,cb)*smoothstep(.53,.49,cb)*smoothstep(.505,.535,cr)*smoothstep(.71,.665,cr);
  return m*smoothstep(.05,.14,luma(c))*smoothstep(.98,.9,luma(c));
}
vec3 imgSat(vec3 c,float s){float l=luma(c);return max(mix(vec3(l),c,s),0.);}
// gentle S-curve around mid grey (a = 0 none .. 1 full)
vec3 imgCurve(vec3 c,float a){vec3 x=clamp(c,0.,1.);return mix(c,x*x*(3.-2.*x),a);}
// broadcast highlight roll-off: values above k bend softly instead of clipping
vec3 imgKnee(vec3 c,float k){vec3 o=max(c-k,0.);return min(c,vec3(k))+o/(1.+o*2.5/max(1.-k,.05));}
// film grain at 24 frames a second: fine plus slightly clumped, mostly in the mid tones
float imgGrain(vec2 uv,float l){
  float f=floor(uTime*24.);
  float g=h21(uv*uRes+f*vec2(37.,91.))-.5;
  float g2=h21(floor(uv*uRes*.5)+f*vec2(13.,57.))-.5;
  return (g*.65+g2*.55)*(1.-abs(l-.45)*1.1);
}
// wide soft light from the clip's mipmaps
vec3 imgBloom(vec2 uv){return textureLod(uSrc,uv,2.5).rgb*.45+textureLod(uSrc,uv,4.).rgb*.35+textureLod(uSrc,uv,5.5).rgb*.2;}
float imgVig(vec2 uv,float a){vec2 q=(uv-.5)*vec2(aspect().x*.8,1.);return 1.-a*smoothstep(.25,.95,length(q)*1.05);}
@style {"id":"img-broadcast","label":"Clean Broadcast","desc":"A clean TV-style lift for the live camera: gentle contrast, crisp detail, soft highlight roll-off and true skin.","events":[1,5,7,11,12,13],"weight":"light","params":[["Contrast",0.35],["Sharpen",0.35],["Saturation",0.5],["Warmth",0.5],["Highlight roll-off",0.6],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  vec3 bl=textureLod(uSrc,uv,1.4).rgb;
  vec3 c=max(s+(s-bl)*uP1*1.4,0.);
  c=imgCurve(c,uP0*.55);
  float sk=imgSkin(s);
  c=imgSat(c,mix(1.,mix(.75,1.35,uP2),1.-sk*.7));
  c*=mix(vec3(.94,.985,1.07),vec3(1.06,1.,.92),uP3);
  c=imgKnee(c,mix(1.,.78,uP4));
  return mix(s,c,uP5);
}
@style {"id":"img-skinwarm","label":"Skin Safe Warm","desc":"A warm, flattering stage grade with soft glow; skin is detected and kept natural while the rest of the picture warms up.","events":[1,4,7,12,16],"weight":"light","params":[["Warmth",0.55],["Skin smoothing",0.3],["Glow",0.35],["Contrast",0.3],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float sk=imgSkin(s);
  vec3 b=textureLod(uSrc,uv,1.3).rgb;float det=length(s-b);
  vec3 sm=mix(s,b,sk*uP1*.75*smoothstep(.14,.03,det));
  float l=luma(sm);
  vec3 tone=mix(vec3(1.1,.98,.84),vec3(1.05,1.,.9),smoothstep(.1,.8,l));
  vec3 c=mix(sm,sm*tone,uP0*(1.-sk*.65));
  c+=vec3(.03,.015,0.)*uP0*(1.-l);
  vec3 bl=imgBloom(uv);
  c=screenB(c,bl*vec3(1.,.82,.62)*uP2*.45);
  c=imgCurve(c,uP3*.5);
  c=imgKnee(c,.85);
  return mix(s,c,uP4);
}
@style {"id":"img-film","label":"Film Concert","desc":"Concert-film look: soft film shoulder, warm red halation around the lights, cool shadows and fine 24 fps grain.","events":[1,2,16,7],"weight":"light","params":[["Halation",0.5],["Grain",0.35],["Fade",0.3],["Warm and cool",0.5],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  vec3 hb=textureLod(uSrc,uv,3.).rgb*.55+textureLod(uSrc,uv,4.8).rgb*.45;
  float hl=max(luma(hb)-.5,0.)*2.;
  vec3 c=s+vec3(1.,.32,.1)*hl*uP0*.55;
  c=aces(c*1.18);
  float l=luma(c);
  vec3 split=mix(vec3(.93,1.,1.06),vec3(1.06,1.,.92),smoothstep(.15,.7,l));
  c*=mix(vec3(1.),split,uP3*1.3);
  c=mix(c,c*.9+vec3(.05,.045,.04),uP2);
  c+=imgGrain(uv,l)*uP1*.14;
  return mix(s,max(c,0.),uP4);
}
@style {"id":"img-bw","label":"Black & White Drama","desc":"Rich black-and-white with a choice of lens filter, deep blacks, local contrast, a soft vignette and silver grain.","events":[1,7,16,11,13],"weight":"light","params":[["Filter",1,{"steps":["Neutral","Red (bright skin)","Green","Blue (moody)"]}],["Contrast",0.5],["Grain",0.3],["Vignette",0.4],["Tone",0.5],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;int f=opt(uP0,4);
  vec3 w=f==0?vec3(.2126,.7152,.0722):f==1?vec3(.55,.38,.07):f==2?vec3(.16,.74,.1):vec3(.12,.3,.58);
  float l=dot(s,w);
  float lb=dot(textureLod(uSrc,uv,4.).rgb,w);
  l+=(l-lb)*uP1*.7;
  l=clamp(l,0.,1.2);
  float lc=smoothstep(-.02,1.04,l);
  l=mix(l,lc*lc*(3.-2.*lc),uP1*.8);
  l*=imgVig(uv,uP3*.8);
  l+=imgGrain(uv,l)*uP2*.16;
  vec3 tint=uP4<.5?mix(vec3(.9,.97,1.08),vec3(1.),uP4*2.):mix(vec3(1.),vec3(1.08,.99,.88),uP4*2.-1.);
  vec3 c=max(l,0.)*tint;
  return mix(s,c,uP5);
}
@style {"id":"img-softglow","label":"Soft Glow Portrait","desc":"A diffusion-filter portrait look: highlights bloom softly, lines soften, contrast relaxes and detail stays sharp underneath.","events":[4,7,12,16,1],"weight":"light","params":[["Diffusion",0.5],["Glow threshold",0.45],["Warm glow",0.4],["Lift",0.25],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;
  vec3 b1=textureLod(uSrc,uv,2.).rgb,b2=textureLod(uSrc,uv,3.8).rgb,b3=textureLod(uSrc,uv,5.4).rgb;
  vec3 bl=b1*.45+b2*.35+b3*.2;
  float th=mix(.2,.8,uP1);
  vec3 br=max(bl-th,0.)/(1.-th);
  vec3 gc=mix(vec3(1.),vec3(1.,.84,.7),uP2);
  vec3 c=mix(s,bl,uP0*.18)+br*gc*uP0*.9;
  c=c*(1.-uP3*.08)+uP3*.06*gc;
  c=imgKnee(c,.88);
  return mix(s,c,uP4);
}
@style {"id":"img-duotone","label":"Duotone Stage","desc":"Two-colour stage grade from deep shadow colour to bright highlight colour, with skin pulled back toward natural; can swap colours every 4 bars.","events":[1,2,3,16,6],"weight":"light","params":[["Shadow colour",0.7],["Highlight colour",0.08],["Contrast",0.45],["Keep skin",0.6],["Swap on phrase",0,"toggle"],["Amount",0.9]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float sk=imgSkin(s);
  float ha=uP0,hb=uP1;
  if(uP4>.5){float ph=bphase(32.);float sw=smoothstep(.45,.55,abs(fract(uBeats/32.+.25)-.5)*2.);ha=mix(uP0,uP1,sw);hb=mix(uP1,uP0,sw);}
  float l=pow(clamp(luma(s),0.,1.),.7);float lc=smoothstep(-.03,1.03,l);l=mix(l,lc*lc*(3.-2.*lc),uP2);
  vec3 A=hsv(ha,.85,.5),B=hsv(hb,.6,1.05);
  vec3 d=mix(vec3(0.),A,smoothstep(0.,.32,l));
  d=mix(d,B,smoothstep(.28,.8,l));
  d=mix(d,vec3(1.,.98,.95),smoothstep(.88,1.1,l));
  vec3 nat=mix(imgSat(s,.8),d,.25);
  vec3 c=mix(d,nat,sk*uP3);
  return mix(s,c,uP5);
}
@style {"id":"img-spot","label":"Vignette Spot","desc":"A soft follow-spot pool of light on the performer: the edges fall into cool shadow and the pool breathes gently on the beat.","events":[1,7,12,16,5],"weight":"light","params":[["Size",0.45],["Softness",0.5],["Darkness",0.7],["Position X",0.5],["Position Y",0.55],["Beat breathe",0.3]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();
  vec2 q=(uv-vec2(uP3,uP4))*A;q.y*=.82;
  float r=length(q);
  float R=mix(.12,.62,uP0)*(1.+kick()*.05*uP5);
  float sf=mix(.04,.42,uP1);
  float m=smoothstep(R+sf,R-sf*.4,r);
  vec3 outside=imgSat(s,.55)*vec3(.88,.95,1.08)*mix(1.,.06,uP2);
  vec3 inside=s*1.06+vec3(.012,.008,.004);
  vec3 c=mix(outside,inside,m);
  c+=vec3(1.,.9,.75)*.035*exp(-abs(r-R)/max(sf*.6,.01))*uP2;
  return c;
}
@style {"id":"img-halo","label":"Halo Edge","desc":"A coloured light halo hugs the bright outlines of the performer and set, like a rim light, pulsing on the beat.","events":[1,2,3,16],"weight":"medium","params":[["Halo size",0.5],["Strength",0.55],["Colour",0.55],["Beat pulse",0.4],["Darken background",0.25],["Amount",1.0]]}
float imgL(vec2 uv,float lod){return luma(textureLod(uSrc,uv,lod).rgb);}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 px=1./uRes;
  float o1=mix(1.5,3.,uP0),o2=mix(5.,14.,uP0);
  float l1=mix(1.2,2.,uP0),l2=mix(3.,4.6,uP0);
  vec2 g1=vec2(imgL(uv+vec2(px.x*o1,0.),l1)-imgL(uv-vec2(px.x*o1,0.),l1),imgL(uv+vec2(0.,px.y*o1),l1)-imgL(uv-vec2(0.,px.y*o1),l1));
  vec2 g2=vec2(imgL(uv+vec2(px.x*o2,0.),l2)-imgL(uv-vec2(px.x*o2,0.),l2),imgL(uv+vec2(0.,px.y*o2),l2)-imgL(uv-vec2(0.,px.y*o2),l2));
  float bright=smoothstep(.15,.6,imgL(uv,3.));
  float thin=smoothstep(.04,.25,length(g1));
  float wide=smoothstep(.02,.18,length(g2));
  vec3 hc=hsv(uP2,.65,1.);
  float k=1.+kick()*uP3*1.2;
  vec3 c=s*mix(1.,.55,uP4*(1.-bright));
  c+=hc*(thin*.55+wide*.45)*(.35+.65*bright)*uP1*k;
  c+=hc*.08*wide*uP1*k;
  return mix(s,imgKnee(c,.9),uP5);
}
@style {"id":"img-bars","label":"Cinematic Bars","desc":"Widescreen letterbox (or pillarbox) bars with a cinema grade and fine grain; slide the bars in with the Bars control.","events":[1,7,11,16,5,6],"weight":"light","params":[["Ratio",0,{"steps":["2.39 : 1","2 : 1","1.85 : 1","4 : 3"]}],["Bars",1.0],["Grade",0.5],["Grain",0.25],["Picture shift",0.5]]}
vec3 fx(vec2 uv){
  int r=opt(uP0,4);float tr=r==0?2.39:r==1?2.:r==2?1.85:4./3.;
  float a=uRes.x/uRes.y;
  vec2 sh=vec2(0.,(uP4-.5)*.3);
  vec3 s=src(uv+sh).rgb;
  float l=luma(s);
  vec3 c=imgCurve(s,.35*uP2);
  c+=mix(vec3(-.015,.01,.03),vec3(.03,.01,-.025),smoothstep(.1,.75,l))*uP2*1.4;
  c=imgSat(c,mix(1.,.9,uP2));
  c+=imgGrain(uv,l)*uP3*.12;
  float px=1./uRes.y;float m=1.;
  if(tr>a){float h=(1.-a/tr)*.5*uP1;m=smoothstep(h-px,h+px,uv.y)*smoothstep(h-px,h+px,1.-uv.y);}
  else{float w=(1.-tr/a)*.5*uP1;float pxx=1./uRes.x;m=smoothstep(w-pxx,w+pxx,uv.x)*smoothstep(w-pxx,w+pxx,1.-uv.x);}
  return max(c,0.)*m;
}
@style {"id":"img-gate","label":"Grain & Gate","desc":"Projected-film texture: rounded gate edges, gentle weave and flicker, drifting dust, fine scratches and grain.","events":[1,16,7,4,19],"weight":"light","params":[["Grain",0.45],["Dust",0.35],["Scratches",0.3],["Gate",0.5],["Weave",0.2],["Warm print",0.35],["Amount",1.0]]}
vec3 fx(vec2 uv){
  float f=floor(uTime*24.);
  vec2 wv=vec2(vnoise(vec2(f*.31,1.7))-.5,vnoise(vec2(3.1,f*.27))-.5)*uP4*.006;
  vec2 u=uv+wv;
  vec3 s0=src(uv).rgb;vec3 s=src(u).rgb;
  float fl=1.+(vnoise(vec2(f*.6,9.))-.5)*.05*uP4;
  vec3 c=s*fl;
  float l=luma(c);
  c=mix(c,c*vec3(1.06,1.,.88)+vec3(.02,.012,0.),uP5);
  c+=imgGrain(uv,l)*uP0*.15;
  vec2 A=aspect();vec2 q=(u-.5)*A;
  float dust=0.;
  for(int i=0;i<3;i++){float fi=float(i);vec2 g=(u+vec2(fi*.37,fi*.71))*vec2(A.x,1.)*mix(5.,9.,fi*.5);
    vec2 id=floor(g);float hh=h21(id+f*vec2(1.3,2.1)+fi*11.);
    if(hh<.06*uP1){vec2 o=h22(id+f)*.8+.1;float d=length(fract(g)-o);dust+=smoothstep(.06,.01,d)*(.6+.4*h21(id+f+3.));}}
  c=mix(c,c*.25,clamp(dust,0.,1.));
  float sx=h11(floor(uTime*.7)*3.1)*A.x-A.x*.5;
  float scr=smoothstep(1.2/uRes.y,0.,abs(q.x-sx-sin(uv.y*3.+f*.1)*.004))*step(.5,h11(floor(uTime*.7)+.5));
  float sx2=h11(floor(uTime*1.3)*5.7)*A.x-A.x*.5;
  scr+=smoothstep(1./uRes.y,0.,abs(q.x-sx2))*.6*step(.6,h11(floor(uTime*1.3)+.2))*(.5+.5*vnoise(vec2(uv.y*20.,f)));
  c+=vec3(.25,.24,.22)*scr*uP2;
  vec2 b=A*.5-vec2(.012,.01);
  float gd=sdRB(q,b,mix(.0,.09,uP3));
  float gate=smoothstep(.0,-mix(.002,.05,uP3),gd);
  c*=gate*mix(1.,imgVig(uv,.45),uP3);
  return mix(s0,max(c,0.),uP6);
}
@style {"id":"img-tealorange","label":"Teal Orange","desc":"The blockbuster grade: cool teal shadows and backgrounds, warm glowing highlights, with skin protected so faces stay true.","events":[1,7,11,6,9],"weight":"light","params":[["Strength",0.55],["Contrast",0.4],["Saturation",0.5],["Protect skin",0.8],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;float sk=imgSkin(s);float l=luma(s);
  vec3 c=imgCurve(s,uP1*.6);
  vec3 tl=vec3(-.05,.03,.07),orn=vec3(.08,.025,-.07);
  c+=mix(tl,orn,smoothstep(.12,.72,l))*uP0*1.5;
  float warm=clamp((s.r-s.b)*2.,-1.,1.);
  vec3 ch=c+(warm>0.?vec3(.04,.01,-.04)*warm:vec3(-.04,.015,.04)*(-warm))*uP0;
  c=mix(c,ch,.8);
  c=imgSat(c,mix(.8,1.35,uP2));
  vec3 nat=imgCurve(s,uP1*.4);
  c=mix(c,mix(nat,c,.25),sk*uP3);
  return mix(s,imgKnee(max(c,0.),.9),uP4);
}
@style {"id":"img-poster","label":"Tour Poster","desc":"Screen-printed poster look: the picture breaks into a few flat ink tones with soft ink edges and paper grain.","events":[1,2,3,16,17],"weight":"light","params":[["Tones",2,{"ints":[3,8]}],["Palette",0,{"steps":["Own colours","Warm print","Cool print","Mono and gold"]}],["Ink edges",0.4],["Paper grain",0.4],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec3 b=textureLod(uSrc,uv,.8).rgb;
  float n=irange(uP0,3.,8.);int pm=opt(uP1,4);
  float l=luma(b);l=clamp((l-.04)*1.12,0.,1.);
  float q=l*(n-1.);float k=floor(q);float e=fract(q);float aa=max(fwidth(q),1e-3)*.75;
  float v=clamp((k+smoothstep(.5-aa,.5+aa,e))/(n-1.),0.,1.);
  vec3 c;
  if(pm==0){
    vec3 qc=clamp(b,0.,1.)*(n-1.);vec3 kc=floor(qc);vec3 ec=fract(qc);vec3 ac=max(fwidth(qc),vec3(1e-3))*.75;
    c=clamp((kc+smoothstep(.5-ac,.5+ac,ec))/(n-1.),0.,1.);
  }else if(pm==1){c=mix(mix(vec3(.09,.07,.16),vec3(.78,.22,.16),smoothstep(0.,.5,v)),vec3(.98,.9,.72),smoothstep(.45,1.,v));}
  else if(pm==2){c=mix(mix(vec3(.03,.08,.14),vec3(.1,.55,.6),smoothstep(0.,.5,v)),vec3(.88,.97,.92),smoothstep(.45,1.,v));}
  else{c=mix(mix(vec3(.05),vec3(.55),smoothstep(0.,.55,v)),gold(.9),smoothstep(.6,1.,v));}
  vec2 px=1./uRes;
  float gx=luma(textureLod(uSrc,uv+vec2(px.x*2.,0.),1.5).rgb)-luma(textureLod(uSrc,uv-vec2(px.x*2.,0.),1.5).rgb);
  float gy=luma(textureLod(uSrc,uv+vec2(0.,px.y*2.),1.5).rgb)-luma(textureLod(uSrc,uv-vec2(0.,px.y*2.),1.5).rgb);
  float ed=smoothstep(.06,.22,length(vec2(gx,gy)));
  c*=1.-ed*uP2*.75;
  vec2 A=aspect();
  float paper=fbm((uv-.5)*A*9.)*.7+vnoise(uv*uRes*.35)*.3;
  c*=1.-uP3*.18*(paper-.4);
  c+=imgGrain(uv,.45)*uP3*.06;
  return mix(s,max(c,0.),uP4);
}
