@family {"family":"Reveals","fid":"IERV","name":"IM Event Reveal","kind":"effect","group":"Reveals & Drops","desc":"IMMINENCE: big-moment reveals for launches, galas and fashion: the clip opens out of black behind curtains, doors, shards, light and ink. Plays by itself when the clip starts (Auto play) or follows the Reveal slider."}
@common
// Every Reveals style: uP0 = Reveal (manual), uP1 = Auto play, uP2 = Length in beats when playing by itself.
float rvAmt(){
  if(uP1<.5)return clamp(uP0,0.,1.);
  float n=irange(uP2,1.,16.);
  return clamp(sinceLaunch()/(n*secPerBeat()),0.,1.);
}
float rvEase(float x){x=clamp(x,0.,1.);return x*x*x*(x*(x*6.-15.)+10.);}
float rvOut(float x){x=clamp(x,0.,1.);return 1.-(1.-x)*(1.-x)*(1.-x);}
// signed distance to a triangle (negative inside)
float rvTri(vec2 p,vec2 a,vec2 b,vec2 c){
  float d=min(min(sdSeg(p,a,b),sdSeg(p,b,c)),sdSeg(p,c,a));
  float s=sign((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x));
  float e0=s*((b.x-a.x)*(p.y-a.y)-(b.y-a.y)*(p.x-a.x));
  float e1=s*((c.x-b.x)*(p.y-b.y)-(c.y-b.y)*(p.x-b.x));
  float e2=s*((a.x-c.x)*(p.y-c.y)-(a.y-c.y)*(p.x-c.x));
  return (e0>=0.&&e1>=0.&&e2>=0.)?-d:d;
}
// jittered lattice vertex for the shard grid
vec2 rvVert(vec2 id,float c){return (id+(h22(id+17.3)-.5)*.62)*c;}
@style {"id":"rv-curtain","label":"Curtain Open","desc":"Heavy theatre velvet curtains with deep lit folds part from the middle and gather to the sides, leaving the clip on stage.","events":[7,4,6,16,8],"weight":"medium","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Colour",0,{"steps":["Deep red","Royal blue","Black velvet","Champagne"]}],["Fold depth",0.6],["Sheen",0.5]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float o=rvEase(r);
  int ci=opt(uP3,4);
  vec3 base=ci==0?vec3(.46,.035,.05):ci==1?vec3(.05,.08,.36):ci==2?vec3(.045,.04,.05):vec3(.66,.50,.30);
  float hw=A.x*.5;float y=uv.y;
  // inner edge of each curtain: meets slightly past the middle when closed, leaves the screen when open;
  // the lower part is drawn back further (tie-back bow) while it moves
  float edge=mix(-.012,hw+.16,o);
  edge+=sin(o*PI)*.10*exp(-pow(abs((y-.3)/.28),2.));
  edge+=sin(uTime*1.1+y*4.)*.004*sin(o*PI);
  float ax=abs(p.x);
  float cover=smoothstep(edge-px,edge+px,ax);
  // cloth across the remaining width: a fixed number of pleats that bunch up as it gathers
  float w=max(hw+.03-edge,.03);
  float u=clamp((hw+.03-ax)/w,0.,1.);
  float N=7.;
  float ph=u*N+(fbm(vec2(u*2.3+sign(p.x)*3.,y*1.6))-.5)*.7+y*.18;
  float comp=clamp((hw+.03)/w,1.,4.);
  float fold=mix(.35,1.,uP4)*min(comp*.6,1.6);
  float aa=clamp(w*uRes.y/(N*5.),0.,1.);
  float nx=cos(ph*TAU)*fold*aa;           // sideways tilt of the cloth surface
  float hgt=sin(ph*TAU)*aa;
  vec3 nrm=normalize(vec3(nx,.08,1.));
  vec3 L=normalize(vec3(-.35*sign(p.x),.45,1.));
  float dif=max(dot(nrm,L),0.);
  float graze=1.-nrm.z;                    // velvet: rims light up where the cloth turns away
  float ao=mix(1.,.35+.65*(.5+.5*hgt),uP4);
  // stage lighting: a warm pool high in the middle, falling off to the floor and the wings
  float pool=.55+.6*exp(-pow(abs((y-.62)/.5),2.))*exp(-pow(abs(p.x/(A.x*.6)),2.));
  vec3 cl=base*(.18+1.05*dif)*ao*pool;
  cl+=mix(base*1.6,vec3(1.,.9,.8)*.5,.25)*pow(graze,1.6)*1.8*uP5*pool;
  cl+=vec3(1.,.92,.8)*pow(max(dot(reflect(-L,nrm),vec3(0.,0.,1.)),0.),18.)*.12*uP5*aa;
  cl*=1.+(h21(floor(uv*uRes*.5))-.5)*.08;
  // the hem shadow at the leading edge and a soft shadow thrown onto the stage
  cl*=mix(.45,1.,smoothstep(0.,.03,ax-edge));
  cl*=mix(.6,1.,smoothstep(0.,.08,y));
  float sh=mix(1.,smoothstep(0.,.12,edge-ax),.55*(1.-o));
  vec3 stage=clip*sh*mix(.75,1.,o);
  return mix(stage,cl,cover);
}
@style {"id":"rv-slit","label":"Light Slit Open","desc":"A hot line of light draws across the black, then splits open into a widening window onto the clip, its edges burning bright.","events":[6,7,15,8],"weight":"light","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Direction",0,{"steps":["Horizontal","Vertical"]}],["Glow",0.6],["Colour",0.1],["Tint",0.35]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  bool hz=opt(uP3,2)==0;
  float d=hz?abs(p.y):abs(p.x);float al=hz?abs(p.x):abs(p.y);
  float half_=hz?.5:A.x*.5;float alHalf=hz?A.x*.5:.5;
  float lenT=rvOut(smoothstep(0.,.22,r));
  float openT=rvEase(smoothstep(.16,1.,r));
  float H=openT*(half_+.1);
  float L=lenT*alHalf*1.25;
  float lm=smoothstep(L,L-.12*max(lenT,.05),al);
  float inside=smoothstep(H+px,H-px,d)*step(.0001,openT);
  vec3 lc=mix(vec3(1.,.97,.92),hsv(uP5,.6,1.),uP6);
  float fade=1.-smoothstep(.8,1.,r);
  float e=abs(d-H);
  float core=exp(-e/.0022)+exp(-e/.007)*.5;
  float halo=exp(-e/mix(.015,.07,uP4));
  float streak=exp(-e/.0012)*exp(-al/(alHalf*1.4))*.6;
  float spark=exp(-length(p)/.04)*(1.-openT)*lenT*1.2;
  vec3 col=clip*inside*(1.+halo*.9*fade);
  col+=lc*((core*1.3+halo*.55*uP4+streak)*lm+spark)*fade;
  // a breath of light spilling into the black around the slit
  col+=lc*exp(-d/.25)*.06*lenT*fade*uP4;
  return col;
}
@style {"id":"rv-iris","label":"Iris Open","desc":"Brushed-metal camera aperture blades turn and open out of the centre, with a warm rim of light on the opening edge.","events":[6,7,15,8,4],"weight":"medium","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Blades",2,{"ints":[5,10]}],["Metal tone",0.45],["Edge glow",0.5]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float n=irange(uP3,5.,10.);float seg=TAU/n;
  float o=rvEase(r);
  float R=mix(-.01,length(A*.5)*1.08,o);
  vec2 q=rot(o*1.4+.3)*p;
  float a=atan(q.y,q.x);float k=floor(a/seg);
  float ca=(k+.5)*seg;vec2 nk=vec2(cos(ca),sin(ca));
  float dp=dot(q,nk)-R;                                 // outside the opening when > 0
  float cp=(k-.5)*seg;vec2 np=vec2(cos(cp),sin(cp));
  float dprev=dot(q,np)-R;                               // the previous blade's edge, carried past its corner
  float blade=dprev>0.?k-1.:k;
  float crease=dprev>0.?1.:smoothstep(0.,.004,abs(dprev));
  float cA=(blade+.5)*seg;vec2 bn=vec2(cos(cA),sin(cA)),bt=vec2(-bn.y,bn.x);
  float along=dot(q,bt),out_=dot(q,bn)-R;
  float hb=h11(mod(blade,n)+3.7);
  vec3 tone=mix(vec3(.16,.17,.19),vec3(.42,.36,.28),uP4);
  float brush=vnoise(vec2(along*90.,out_*3.)+hb*20.)*.5+vnoise(vec2(along*300.,out_*8.))*.25;
  float sweep=pow(.5+.5*cos(along*4.+hb*6.+o*3.),6.);
  vec3 metal=tone*(.45+.35*hb+.35*brush)+vec3(.9,.85,.78)*sweep*.25;
  metal*=.55+.45*smoothstep(0.,.25,out_);              // shade towards the opening
  metal*=mix(.35,1.,crease);                            // dark seam where blades overlap
  metal+=vec3(1.,.95,.85)*exp(-abs(dprev)/.0025)*step(dprev,0.)*step(0.,dp)*.25;
  float cover=smoothstep(-px,px,dp);
  vec3 rim=mix(vec3(1.,.8,.5),vec3(1.),.3)*(exp(-abs(dp)/.003)*.9+exp(-abs(dp)/mix(.01,.05,uP5))*.5)*uP5;
  float fade=1.-smoothstep(.85,1.,r);
  vec3 open=clip*mix(.55,1.,smoothstep(0.,.12,-dp)*(1.-.3*(1.-o))+o*.3);
  return mix(open,metal,cover)+rim*fade*step(.001,o);
}
@style {"id":"rv-shatter","label":"Shatter Reveal","desc":"A dark glass panel cracks from the centre and breaks into tumbling shards that fall away to reveal the clip.","events":[6,15,7,9,10],"weight":"heavy","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Shard size",0.45],["Glass",0,{"steps":["Smoke black","Deep blue","Frost white"]}],["Edge shine",0.6],["Crack glow",0.5]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float c=mix(.07,.18,uP3);
  float maxR=length(A*.5);
  float crackR=rvOut(smoothstep(0.,.22,r))*maxR*1.1;
  int gi=opt(uP4,3);
  vec3 gtint=gi==0?vec3(.035,.035,.04):gi==1?vec3(.01,.03,.08):vec3(.55,.6,.65);
  vec3 col=clip*mix(.5,1.,smoothstep(.2,1.,r));
  vec2 cell=floor(p/c);
  float best=1e3;vec3 shard=vec3(0.);float hit=0.;
  for(int j=0;j<9;j++){
    vec2 id=cell+vec2(float(j%3)-1.,float(j/3)-1.);
    vec2 v00=rvVert(id,c),v10=rvVert(id+vec2(1.,0.),c),v01=rvVert(id+vec2(0.,1.),c),v11=rvVert(id+vec2(1.,1.),c);
    bool diag=h21(id+5.1)>.5;
    for(int t=0;t<2;t++){
      vec2 a,b,cc;
      if(diag){a=v00;b=t==0?v10:v11;cc=t==0?v11:v01;}
      else{a=t==0?v00:v10;b=t==0?v10:v11;cc=v01;}
      vec2 C=(a+b+cc)/3.;
      float hs=h21(id*1.7+float(t)*9.3);
      float del=clamp(length(C)/maxR,0.,1.)*.42+hs*.12;
      float st=clamp((r-.24-del)/.34,0.,1.);
      if(st>=1.)continue;
      float e=st*st;
      vec2 dir=normalize(C+vec2(1e-4))+vec2(0.,-.6);
      float s=1.-e*.85;
      float ang=e*(hs-.5)*5.;
      vec2 lp=rot(-ang)*(p-C-dir*e*c*.9)/max(s,.05)+C;
      float d=rvTri(lp,a,b,cc);
      if(d<0.&&st<best){
        best=st;hit=1.;
        float crk=step(length(C)-c*.8,crackR);
        float ed=-d;
        vec2 g=(lp-C)/c;
        // one big sheet of glass: a soft diagonal reflection across the whole panel, tilting as a shard turns
        vec2 gp=rot(ang*.6)*(lp-C)+C;
        float sheen=exp(-pow(abs((gp.x*.8+gp.y*.55-.15)/.35),2.))*.8+exp(-pow(abs((gp.x*.8+gp.y*.55+.55)/.08),2.))*.35;
        float streak=vnoise(vec2(gp.x*3.,gp.y*60.))*.15;
        vec3 gc=gtint*(.8+streak)+mix(vec3(.5,.55,.6),gtint*2.,.3)*sheen*.35*(.4+uP5);
        gc+=vec3(.9,.95,1.)*pow(max(sin(ang*2.+hs*6.),0.),12.)*.5*uP5*step(.001,st);
        float fresh=exp(-max(crackR-length(C),0.)*3.);
        gc+=vec3(.85,.92,1.)*(exp(-ed/.0012)*.9+exp(-ed/.006)*.18)*crk*uP5*(.6+.4*step(.001,st));
        gc+=vec3(1.,.85,.6)*exp(-ed/.003)*crk*(1.-st)*uP6*fresh*1.4;
        gc*=1.-e*.6;
        shard=gc*fillAA(d);
        col=mix(col,gc,fillAA(d));
      }
    }
  }
  // an impact bloom at the centre while the glass first breaks
  col+=vec3(1.,.9,.75)*exp(-length(p)/.06)*sin(clamp(r/.25,0.,1.)*PI)*uP6*.8;
  return col;
}
@style {"id":"rv-assemble","label":"Particle Assemble","desc":"Thousands of glowing particles swirl in from everywhere and settle into place, building the clip dot by dot until it is whole.","events":[6,15,5,14,19],"weight":"heavy","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Particle size",0.4],["Swirl",0.55],["Spread",0.6],["Glow",0.6]]}
vec2 rvOff(vec2 h,float r,float spread,float sw,out float e){
  float del=clamp(length(h)*.55+(vnoise(h*4.)-.5)*.25,0.,.6);
  e=rvEase(clamp((r*1.35-del)/.75,0.,1.));
  vec2 d=(vec2(fbm(h*1.6+3.1),fbm(h*1.6+7.7))-.5)*2.4*spread+normalize(h+1e-4)*.35*spread;
  return rot((1.-e)*sw*3.)*d*(1.-e)*(1.-e);
}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float g=mix(.009,.024,uP3);
  float e0;
  vec2 h=p;
  h=p-rvOff(h,r,uP5,uP4,e0);
  h=p-rvOff(h,r,uP5,uP4,e0);
  vec2 id=floor(h/g);
  vec3 col=vec3(0.);float lod=log2(max(g*uRes.y,1.));
  for(int j=0;j<9;j++){
    vec2 cid=id+vec2(float(j%3)-1.,float(j/3)-1.);
    vec2 hc=(cid+.5)*g+(h22(cid)-.5)*g*.3;
    float e;vec2 P=hc+rvOff(hc,r,uP5,uP4,e);
    float hs=h21(cid+.7);
    float rad=g*mix(.2+.14*hs,.62,smoothstep(.6,1.,e));
    float d=length(p-P);
    vec2 suv=hc/A+.5;
    vec3 sc=textureLod(uSrc,suv,lod).rgb;
    float hot=1.-e;
    vec3 pc=(sc+.12*hot)*(1.+hot*1.6)+vec3(.9,.95,1.)*hot*.6*uP6;
    float core=smoothstep(rad,rad*.4,d);
    float halo=exp(-d/(g*.5))*mix(.25,.6,hot)*uP6;
    float vis=smoothstep(0.,.08,r)*step(hs*.25,r*2.);
    col+=pc*(core+halo)*vis;
  }
  float settle=smoothstep(.72,1.,r);
  return mix(col,clip,settle);
}
@style {"id":"rv-scan","label":"Scan Line Reveal","desc":"A bright scanning beam sweeps the screen and the clip builds behind it as a glowing hologram that settles into the real picture.","events":[6,5,14,10,15],"weight":"light","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Direction",0,{"steps":["Top down","Bottom up","Left to right","Right to left"]}],["Colour",0.53],["Grid",0.5],["Hologram",0.6]]}
vec3 fx(vec2 uv){
  float r=rvAmt();if(r>=1.)return src(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int dm=opt(uP3,4);
  float s=dm==0?1.-uv.y:dm==1?uv.y:dm==2?uv.x:1.-uv.x;
  float span=dm<2?1.:A.x;
  float f=mix(-.02,1.2,r);
  float behind=f-s;
  float bw=.2;
  float hb=smoothstep(0.,bw,behind);
  float jit=(h11(floor(uv.y*uRes.y*.25)+floor(uTime*24.))-.5)*.012*(1.-hb)*step(0.,behind)*uP6;
  vec2 suv=uv+(dm<2?vec2(jit,0.):vec2(0.,jit));
  vec3 clip=src(suv).rgb;
  vec3 tc=hsv(uP4,.65,1.);
  float lm=luma(clip);
  float ed=length(vec2(luma(src(suv+vec2(2./uRes.x,0.)).rgb)-lm,luma(src(suv+vec2(0.,2./uRes.y)).rgb)-lm))*6.;
  float lines=.75+.25*sin((dm<2?uv.y:uv.x)*uRes.y*1.2);
  vec3 holo=(tc*(lm*1.3+.06)+tc*ed*1.2+vec3(1.)*ed*.3)*lines;
  holo+=vec3(src(suv+vec2(.004,0.)).r,0.,src(suv-vec2(.004,0.)).b)*.25;
  vec3 built=mix(mix(clip,holo,uP6),clip,hb);
  float shown=smoothstep(-.002,.002,behind);
  // the grid waiting ahead of the beam
  vec2 gp=p*12.;vec2 gf=abs(fract(gp)-.5);
  float grid=max(smoothstep(.47,.5,gf.x),smoothstep(.47,.5,gf.y));
  float ahead=exp(-max(-behind,0.)/.12)*(1.-shown);
  vec3 col=built*shown+tc*grid*ahead*.35*uP5;
  float bd=abs(behind);
  vec3 beam=mix(tc,vec3(1.),.6)*(exp(-bd/.0025)*1.4+exp(-bd/.02)*.45)+tc*exp(-bd/.08)*.18;
  float fade=1.-smoothstep(.88,1.,r);
  col+=beam*fade*(dm<2?1.:1.);
  return col;
}
@style {"id":"rv-glowup","label":"Glow Fade Up","desc":"The clip rises out of black like stage lights coming up: highlights bloom in first, shadows last, pulling from soft focus to sharp.","events":[7,4,8,16,12],"weight":"light","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Warmth",0.5],["Bloom",0.6],["Focus pull",0.5]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  float o=r;
  float lod=pow(1.-o,1.6)*5.5*uP5;
  vec3 c=textureLod(uSrc,uv,lod).rgb;
  vec3 bl=textureLod(uSrc,uv,5.).rgb;
  float lead=clamp(luma(bl)*1.4+luma(c)*.6,0.,1.);
  float vis=clamp(pow(o,1.25)+lead*sin(o*PI)*.9,0.,1.);
  vec3 warm=mix(vec3(1.),vec3(1.18,.98,.76),uP3);
  float rise=sin(o*PI);
  vec3 col=c*vis*mix(warm,vec3(1.),o);
  vec3 hi=max(bl-.35,0.)+max(textureLod(uSrc,uv,3.).rgb-.5,0.)*.8;
  col+=hi*warm*rise*uP4*2.2*smoothstep(0.,.3,o);
  col+=bl*warm*rise*uP4*.25*smoothstep(0.,.3,o);
  return mix(col,clip,smoothstep(.82,1.,o));
}
@style {"id":"rv-blinds","label":"Diagonal Blinds","desc":"Glossy slats turn open in a wave across the screen like giant venetian blinds, light slicing between them onto the clip.","events":[7,8,5,6,4],"weight":"light","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Slats",8,{"ints":[6,30]}],["Angle",0,{"steps":["Diagonal up","Diagonal down","Horizontal","Vertical"]}],["Slat colour",1,{"steps":["Black gloss","Champagne gold","Pearl white"]}],["Stagger",0.6]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int am=opt(uP4,4);
  float ang=am==0?PI*.25:am==1?-PI*.25:am==2?0.:PI*.5;
  vec2 q=rot(ang)*p;
  float n=irange(uP3,6.,30.);
  float W=am<2?length(A):(am==2?1.:A.x);
  float sw=W/n;
  float t=q.y/sw;float v=fract(t)-.5;float k=floor(t);
  float ext=am<2?length(A)*.5:(am==2?A.x*.5:.5);
  float x01=clamp(q.x/(2.*ext)+.5,0.,1.);
  float st=uP6;
  float e=rvEase(clamp(r*(1.+st)-st*x01-h11(k)*.05*st,0.,1.));
  float th=e*PI*.5;
  float hw=.5*cos(th);
  float apx=1.5/(uRes.y*sw);
  float m=smoothstep(hw+apx,hw-apx,abs(v))*step(.0001,hw);
  int ci=opt(uP5,3);
  vec3 sc=ci==0?vec3(.03,.03,.035):ci==1?vec3(.62,.47,.26):vec3(.82,.8,.78);
  float vv=v/max(hw,1e-3);
  float curve=sqrt(max(1.-vv*vv*.85,0.));
  float lit=.35+.65*curve*mix(1.,.55,sin(th));
  float spec=pow(max(cos(th*1.6-.7+vv*.9),0.),30.)*(ci==0?.9:.6);
  vec3 slat=sc*lit+vec3(1.,.97,.9)*spec*.8+sc*.25*(vnoise(vec2(q.x*40.,k))-.5);
  slat*=mix(.6,1.,smoothstep(-.5,.2,vv));
  float shade=mix(1.,smoothstep(hw,hw+.3,abs(v)),1.-e);
  vec3 bk=clip*shade*mix(.6,1.,e);
  bk+=vec3(1.,.95,.85)*exp(-max(abs(v)-hw,0.)*sw/.006)*(1.-m)*sin(e*PI)*.25;
  return mix(bk,slat,m);
}
@style {"id":"rv-doors","label":"Shutter Doors","desc":"Heavy panelled metal doors glow at the seam, then slide apart with light pouring through the gap onto the clip.","events":[6,15,10,9,14],"weight":"medium","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Doors",0,{"steps":["Two doors","Four doors"]}],["Metal tone",0.45],["Seam light",0.58],["Detail",0.6]]}
vec3 rvDoor(vec2 lp,float side,float tone,float det){
  vec3 m=mix(vec3(.11,.12,.14),vec3(.3,.26,.21),tone);
  float br=vnoise(vec2(lp.x*4.,lp.y*260.))*.6+vnoise(vec2(lp.x*12.,lp.y*900.))*.4;
  vec3 c=m*(.75+.5*br);
  vec2 cs=vec2(.36,.27);
  vec2 g=lp/cs;vec2 f=(fract(g)-.5)*cs;
  float pnl=sdRB(f,cs*.5-.028,.012);
  float px=1.5/uRes.y;
  float bevel=smoothstep(-.012,0.,pnl)-smoothstep(0.,.004,pnl);
  c*=1.+det*(.25*smoothstep(.004,-.004,pnl)*(.5+f.y*1.5));
  c+=vec3(.9,.92,1.)*det*.18*smoothstep(.006,0.,abs(pnl+.006))*step(0.,f.y+f.x*.3);
  c*=1.-det*.55*smoothstep(px*2.,0.,abs(pnl-.003));
  vec2 bq=abs(f)-(cs*.5-.016);
  float bolt=length(abs(f)-(cs*.5-.014));
  c=mix(c,m*1.6+vec3(.25)*smoothstep(.006,0.,length(abs(f)-(cs*.5-.014)+.002)),det*smoothstep(.0065,.005,bolt));
  return c;
}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  bool four=opt(uP3,2)==1;
  float leak=smoothstep(0.,.18,r);
  float o=rvEase(smoothstep(.15,1.,r));
  float gx=o*(A.x*.5+.06),gy=four?o*(.5+.06):0.;
  vec3 lc=hsv(uP5,.45,1.);
  float dx=abs(p.x)-gx,dy=four?abs(p.y)-gy:-1.;
  // inside a door when past the gap on every axis that opens
  float dd=four?min(dx,dy):dx;
  float cover=smoothstep(-px,px,dd);
  vec2 lp=p-vec2(sign(p.x)*gx,four?sign(p.y)*gy:0.);
  vec3 door=rvDoor(lp+vec2(.0,.13),sign(p.x),uP4,uP6);
  float seamD=max(dd,0.);
  door*=mix(.55,1.,smoothstep(0.,.05,seamD));
  door+=lc*exp(-seamD/.01)*(.25+.6*leak)*(1.-o*.5);
  door*=.75+.35*smoothstep(-.6,.5,p.y);
  float fade=1.-smoothstep(.75,1.,r);
  float gap=max(-dd,0.);
  vec3 open=clip*(1.+lc*exp(-gap/.08)*.8*fade)+lc*exp(-gap/.02)*.6*fade;
  vec3 col=mix(open,door,cover);
  // the seam line before the doors move, and beams spilling out of it
  float sl=four?min(abs(p.x),abs(p.y)):abs(p.x);
  col+=lc*(exp(-sl/.0025)*1.2+exp(-sl/.03)*.35)*leak*(1.-o)*(1.-o);
  return col;
}
@style {"id":"rv-ink","label":"Ink Spread Reveal","desc":"Blots of ink bloom across the screen with feathered, wet edges and the clip appears inside them until the page is full.","events":[4,8,16,19,12],"weight":"medium","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Blots",3,{"ints":[1,7]}],["Roughness",0.6],["Backdrop",0,{"steps":["Black","Paper white","Deep ink blue"]}],["Edge darkness",0.6]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float n=irange(uP3,1.,7.);
  float diag=length(A);
  float nz=(fbm(p*5.+3.)-.5)*.6+(vnoise(p*28.)-.5)*.18;
  float field=-1e3;
  for(int i=0;i<7;i++){
    float fi=float(i);if(fi>=n)break;
    vec2 c=(h22(vec2(fi*3.1,7.7))-.5)*A*.75;if(i==0)c*=.25;
    float del=fi/max(n,1.)*.35;
    float t=clamp((r-del)/(1.-del),0.,1.);
    float R=pow(t,1.7)*diag*1.3;
    float d=length(p-c);
    float rough=uP4*(.25+.75*smoothstep(0.,.3,R))*min(R,.25);
    field=max(field,R-d+nz*rough*1.2+(fbm(vec2(atan(p.y-c.y,p.x-c.x)*2.,d*3.)+fi)-.5)*rough*.5);
  }
  float rev=smoothstep(-px,px,field);
  int bi=opt(uP5,3);
  float fib=vnoise(uv*uRes*.35)*.5+vnoise(uv*vec2(400.,60.))*.5;
  vec3 bg=bi==0?vec3(.012)+fib*.012:bi==1?vec3(.93,.90,.84)*(.92+.08*fib):vec3(.02,.04,.12)*(.8+.4*fib);
  vec3 ink=bi==1?vec3(.05,.05,.1):vec3(0.);
  float ring=exp(-max(field,0.)/.012)*rev;
  float fringe=exp(-max(-field,0.)/.006)*(1.-rev);
  vec3 inside=clip*(1.-ring*.75*uP6);
  inside=mix(inside,inside*vec3(.85,.9,1.),ring*uP6);
  vec3 outside=mix(bg,ink+bg*.3,fringe*uP6*(bi==0?.0:1.));
  outside+=vec3(.25,.3,.4)*fringe*uP6*(bi==0?.5:0.);
  return mix(outside,inside,rev);
}
@style {"id":"rv-unfold","label":"Box Unfold","desc":"The clip arrives on panels that swing down flat one after another on their hinges, with perspective and light catching each panel.","events":[6,15,14,5,10],"weight":"medium","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Panels",2,{"ints":[2,8]}],["Direction",0,{"steps":["Left to right","From centre","Top down"]}],["Shading",0.6],["Hinge glow",0.4]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  int dm=opt(uP4,3);
  float n=irange(uP3,2.,8.);
  // a = position along the unfolding direction (from 0), b = across; ext = length to cover, half-height across
  float a,b,ext,hb;
  if(dm==0){a=p.x+A.x*.5;b=p.y;ext=A.x;hb=.5;}
  else if(dm==1){a=abs(p.x);b=p.y;ext=A.x*.5;hb=.5;n=max(1.,floor(n*.5+.5));}
  else{a=.5-p.y;b=p.x;ext=1.;hb=A.x*.5;}
  float w=ext/n;
  float i=clamp(floor(a/w),0.,n-1.);
  float x0=i*w;
  float st=.55;
  float e=rvEase(clamp(r*(1.+st*1.4)-st*1.4*i/max(n-1.,1.),0.,1.));
  float th=(1.-e)*PI*.5*.985;
  float s=sin(th),c=cos(th);float kp=1.1;
  float dx=a-x0;
  float den=c-dx*s*kp;
  float u=den>1e-4?dx/den:1e3;
  float on=step(0.,u)*step(u,w);
  float bl=b*(1.+u*s*kp);
  on*=step(abs(bl),hb);
  float apx=1.5/uRes.y;
  float edgeA=smoothstep(0.,apx*2.,min(u,w-u)*c/(1.+u*s*kp));
  float edgeB=smoothstep(0.,apx*2.,(hb-abs(bl))/(1.+u*s*kp));
  vec2 sp;
  if(dm==0)sp=vec2(x0+u-A.x*.5,bl);
  else if(dm==1)sp=vec2(sign(p.x)*(x0+u),bl);
  else sp=vec2(bl,.5-(x0+u));
  vec2 suv=sp/A+.5;
  vec3 pc=src(suv).rgb;
  float sh=mix(1.,.25+.75*c,uP5)*(1.-uP5*.35*s*u/w);
  pc=pc*sh+vec3(1.,.97,.9)*pow(max(s*c*2.,0.),6.)*.25*uP5;
  float m=on*min(edgeA,edgeB);
  vec3 col=pc*m;
  float hg=exp(-abs(dx)/.004)*step(abs(b),hb)*s;
  col+=vec3(1.,.85,.6)*hg*uP6*(1.-m*.5);
  return col;
}
@style {"id":"rv-pixel","label":"Pixel Resolve","desc":"Big glowing blocks pop on at random, then split again and again into finer pixels until the clip is sharp.","events":[10,6,15,3,14],"weight":"light","params":[["Reveal",0.5],["Auto play",1,"toggle"],["Length (beats)",7,{"ints":[1,16]}],["Start size",0.55],["Block look",0,{"steps":["Square pixels","LED dots"]}],["Random pop",0.7],["Glow",0.4]]}
vec3 fx(vec2 uv){
  float r=rvAmt();vec3 clip=src(uv).rgb;if(r>=1.)return clip;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float maxB=mix(.06,.2,uP3);
  float Lv=max(ceil(log2(maxB*uRes.y/1.5)),1.);
  float s=clamp((r-.25)/.7,0.,1.);
  float lev=floor(s*Lv+.0001);
  float bs=maxB*exp2(-lev);
  vec2 id=floor(p/bs);vec2 f=(p/bs-id)-.5;
  vec2 cuv=((id+.5)*bs)/A+.5;
  vec3 bc=textureLod(uSrc,cuv,log2(max(bs*uRes.y,1.))).rgb;
  vec2 id0=floor(p/maxB);
  float hs=h21(id0+3.3);
  float pop=smoothstep(0.,.3,r);
  float vis=mix(smoothstep(0.,1.,pop),smoothstep(hs*.8,hs*.8+.12,pop*1.05),uP5);
  float sizePx=bs*uRes.y;
  float ledAmt=opt(uP4,2)==1?smoothstep(3.,10.,sizePx):0.;
  float dd=length(f)-.36;
  float led=mix(1.,smoothstep(.06,-.06,dd)*(1.15-length(f)*.5),ledAmt);
  float sq=1.-smoothstep(.42,.5,max(abs(f.x),abs(f.y)))*smoothstep(4.,12.,sizePx)*.35*(1.-ledAmt);
  vec3 col=bc*vis*led*sq;
  // freshly split blocks flash up a little and settle
  float lf=fract(s*Lv);
  col*=1.+(1.-lf)*.25*step(.001,lev)*uP6;
  col+=bc*exp(-length(f)*3.)*.25*uP6*vis;
  return mix(col,clip,smoothstep(.93,1.,r));
}
