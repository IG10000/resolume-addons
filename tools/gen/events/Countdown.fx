@family {"family":"Countdown","fid":"IECD","name":"IM Countdown","kind":"source","group":"Countdowns","desc":"IMMINENCE: show countdowns that start when the clip is launched: big numbers, ring and bar timers, a flip clock, neon, gold, a midnight clock and more. Count by seconds, beats, bars or minutes."}
@common
// ---------------- Countdown helpers (cd*) ----------------
// arc of a circle (centre c, radius r) running counter-clockwise from angle a0 to a1 (a1 > a0): distance to the stroke centre
float cdArc(vec2 p,vec2 c,float r,float a0,float a1){
  vec2 q=p-c;float t=mod(atan(q.y,q.x)-a0,TAU);
  if(t<=a1-a0)return abs(length(q)-r);
  return min(length(p-c-r*vec2(cos(a0),sin(a0))),length(p-c-r*vec2(cos(a1),sin(a1))));
}
// IMMINENCE geometric stroke digits: centre-line distance, glyph 0.5 wide and 1 tall centred on 0 (caller subtracts the stroke)
float cdSix(vec2 p){return min(abs(length(p-vec2(0.,-.2))-.235),cdArc(p,vec2(.33,-.1),.565,1.86,3.1416));}
float cdGlyph(vec2 p,int n){
  const float X=.2,H=.44;
  if(n==0)return abs(sdRB(p,vec2(X,H),.19));
  if(n==1)return min(sdSeg(p,vec2(.035,-H),vec2(.035,H)),sdSeg(p,vec2(.035,H),vec2(-.13,.29)));
  if(n==2)return min(cdArc(p,vec2(0.,.235),.205,-.7,2.8),min(sdSeg(p,vec2(.157,.103),vec2(-X,-H)),sdSeg(p,vec2(-X,-H),vec2(X+.01,-H))));
  if(n==3)return min(cdArc(p,vec2(0.,.23),.205,-1.5708,2.62),cdArc(p,vec2(0.,-.21),.23,-2.62,1.5708));
  if(n==4)return min(min(sdSeg(p,vec2(.1,H),vec2(-X-.01,-.15)),sdSeg(p,vec2(-X-.01,-.15),vec2(X+.02,-.15))),sdSeg(p,vec2(.1,H),vec2(.1,-H)));
  if(n==5)return min(min(sdSeg(p,vec2(X,H),vec2(-.13,H)),sdSeg(p,vec2(-.13,H),vec2(-.15,-.01))),cdArc(p,vec2(0.,-.2),.24,-2.5,2.25));
  if(n==6)return cdSix(p);
  if(n==7)return min(sdSeg(p,vec2(-X,H),vec2(X,H)),sdSeg(p,vec2(X,H),vec2(-.05,-H)));
  if(n==8)return min(abs(length(p-vec2(0.,.245))-.19),abs(length(p-vec2(0.,-.2))-.24));
  return cdSix(-p);
}
const float CDADV=.64;
// how many glyphs a value needs (tm: minutes and seconds as m:ss)
int cdLen(float v,bool tm){v=max(floor(v+.001),0.);if(tm){return (v>=600.?2:1)+2;}return v>=100.?3:(v>=10.?2:1);}
float cdWide(float v,bool tm){return float(cdLen(v,tm))*CDADV+(tm?.26:0.);}
// digit k (0 = leftmost) of the value as it is shown
int cdDigitOf(float v,bool tm,int k){
  v=max(floor(v+.001),0.);int n=cdLen(v,tm);
  if(tm){float m=floor(v/60.),s=v-m*60.;int nm=n-2;
    if(k<nm)return int(mod(floor(m/pow(10.,float(nm-1-k))),10.));
    return k==nm?int(floor(s/10.)):int(mod(s,10.));}
  return int(mod(floor(v/pow(10.,float(n-1-k))),10.));
}
// centre-line distance to the whole number, centred, glyph height 1
float cdNumD(vec2 p,float v,bool tm){
  int n=cdLen(v,tm);float W=cdWide(v,tm);float x=-W*.5;float d=1e3;
  if(abs(p.y)>.75||abs(p.x)>W*.5+.4)return max(abs(p.y)-.5,abs(p.x)-W*.5);
  for(int i=0;i<4;i++){if(i>=n)break;
    if(tm&&i==n-2){float cx=x+.13;d=min(d,min(length(p-vec2(cx,.17)),length(p-vec2(cx,-.17)))-.012);x+=.26;}
    d=min(d,cdGlyph(p-vec2(x+CDADV*.5,0.),cdDigitOf(v,tm,i)));x+=CDADV;}
  return d;
}
// picture-space distance (centre line) to a number centred at c with glyph height S
float cdAt(vec2 p,vec2 c,float S,float v,bool tm){return cdNumD((p-c)/S,v,tm)*S;}
// The count. by: 0 seconds, 1 beats, 2 bars, 3 minutes (shown as m:ss, ticking each second). loopOn: restart after zero.
// num = value shown, ph = 0..1 inside the current tick, tickS = seconds per tick, left = share of the count still to go
// (smooth, 1 -> 0), after = ticks since zero was reached (-1 before).
void cdCount(int by,float startN,bool loopOn,out float num,out float ph,out float tickS,out float left,out float after){
  float e;float T=startN;
  if(by==1||by==2){
    float bl=by==2?4.:1.;tickS=secPerBeat()*bl;
    float launchB=uBeats-sinceLaunch()/secPerBeat();
    float st=floor(launchB/bl+.5)*bl;
    e=max((uBeats-st)/bl,0.);
  }else{tickS=1.;e=sinceLaunch();if(by==3)T=startN*60.;}
  if(loopOn){float P=T+3.;e=mod(e,P);}
  float i=floor(e);ph=fract(e);
  num=max(T-i,0.);left=clamp(1.-e/T,0.,1.);
  after=e>=T?e-T:-1.;
  if(after>=0.)ph=fract(after);
}
// standard control reading: uP0 count by, uP1 start at (1..60), uP2 at zero
void cdStd(out float num,out float ph,out float tickS,out float left,out float after,out bool tm){
  int by=opt(uP0,4);tm=by==3;
  cdCount(by,irange(uP1,1.,60.),opt(uP2,2)==1,num,ph,tickS,left,after);
}
float cdEaseOut(float x){x=clamp(x,0.,1.);return 1.-pow(1.-x,3.);}
float cdBack(float x){x=clamp(x,0.,1.);float c=1.7;return 1.+(c+1.)*pow(x-1.,3.)+c*pow(x-1.,2.);}
// a soft star sparkle (4 points) at distance q
float cdSpark(vec2 q,float s){q=abs(q)/max(s,1e-4);return exp(-length(q)*3.)+.6*exp(-q.x*q.y*90.-(q.x+q.y)*1.2);}
@style {"id":"cd-big","label":"Big Numbers","desc":"Huge clean numbers that land with a soft bloom and leave a fading ghost of the last one; counts from Start at when the clip is launched.","events":[18,7,9,17,6,13],"weight":"light","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Size",0.6],["Glow",0.5],["Colour",0.58],["Colour amount",0.15],["Beat punch",0.3]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  float S0=mix(.32,.8,uP3);
  float W=cdWide(num,tm);float S=min(S0,A.x*.86/W);
  float land=cdEaseOut(ph*tk/.35);
  float sc=S*mix(1.12,1.,land)*(1.+.035*kick()*uP7);
  float w=.075;
  float d=cdAt(p,vec2(0.,.0),sc,num,tm)-w*sc;
  float px=1.5/uRes.y;
  float ink=smoothstep(px,-px,d);
  // the number that just left, blown up and fading
  float prev=num+1.;bool showPrev=after<0.&&num<irange(uP1,1.,60.)*(tm?60.:1.);
  if(after>=0.&&after<1.){prev=1.;showPrev=true;}
  float gh=0.;
  if(showPrev){float g=cdEaseOut(ph*tk/.6);float Sp=min(S0,A.x*.86/cdWide(prev,tm))*mix(1.,1.7,g);
    float dp=cdAt(p,vec2(0.),Sp,prev,tm)-w*Sp;gh=exp(-max(dp,0.)/(.004+.03*g))*(1.-g)*.55;}
  vec3 tint=mix(vec3(1.),hsv(uP5,.65,1.),uP6);
  vec3 tint2=mix(vec3(1.,.97,.92),hsv(uP5+.05,.5,1.),uP6);
  float halo=exp(-max(d,0.)/(.015+.05*uP4))*(.18+.4*uP4)+exp(-max(d,0.)/.005)*.3;
  float fresh=1.-land;
  // anamorphic streak through the number
  float streak=exp(-abs(p.y)*55.)*exp(-abs(p.x)/(.3+.4*uP4))*(.12+.35*fresh)*uP4;
  vec3 col=tint*ink*mix(.92,1.,land)+tint2*halo*(1.-ink)*(.6+.6*fresh)+tint*streak+tint2*gh*.6;
  // floor reflection
  float ry=-.5*S-.06;
  if(p.y<ry){vec2 rp=vec2(p.x,2.*ry-p.y);float rd=cdAt(rp,vec2(0.),sc,num,tm)-w*sc;
    col+=tint*smoothstep(px*3.,-px*3.,rd)*.14*exp(-(ry-p.y)*9.);}
  if(after>=0.){float b=exp(-after*tk*1.2);col+=tint2*b*(exp(-length(p)*3.)*.35+halo*.4);}
  return col;
}
@style {"id":"cd-ring","label":"Ring Timer","desc":"A glowing ring that drains smoothly around the number, with a bright head and minute ticks; traffic colours turn green to amber to red, ideal as a speaker timer.","events":[18,5,9,6,14],"weight":"light","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Colours",0,{"steps":["Traffic","Ice blue","Gold","White"]}],["Ring width",0.4],["Glow",0.5],["Ticks",1,"toggle"],["Size",0.6]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  float R=mix(.25,.44,uP7);float rw=mix(.008,.035,uP4);
  int cm=opt(uP3,4);
  vec3 c=cm==0?(left>.5?vec3(.15,1.,.45):left>.2?vec3(1.,.72,.1):vec3(1.,.16,.12)):cm==1?vec3(.35,.8,1.):cm==2?gold(.8):vec3(1.);
  if(cm==0){vec3 g=vec3(.15,1.,.45),am=vec3(1.,.72,.1),rd=vec3(1.,.16,.12);c=mix(rd,mix(am,g,smoothstep(.45,.55,left)),smoothstep(.17,.23,left));}
  float r=length(p);float a=atan(p.x,p.y);float t=fract(a/TAU+1.);// 0 at top, clockwise
  float dr=abs(r-R);
  float track=smoothstep(rw+px,rw-px,dr);
  float on=step(t,left);
  // arc ends rounded: distance along the ring
  float ang=left*TAU;vec2 head=R*vec2(sin(ang),cos(ang));
  float arcD=on>.5?dr:min(length(p-head),length(p-vec2(0.,R)));
  if(left<=0.)arcD=1e3;
  float arc=smoothstep(rw+px,rw-px,arcD);
  float hg=exp(-length(p-head)/(.02+.03*uP5))*step(.001,left);
  float gl=exp(-max(arcD-rw,0.)/(.01+.04*uP5))*(.3+.5*uP5);
  float urg=left<.1&&left>0.?.5+.5*cos(ph*TAU):1.;
  vec3 col=vec3(.07)*track*(1.-arc)+c*arc*(.85+.15*urg)+c*gl*(1.-arc)+vec3(1.)*hg*.8;
  // ticks: 60 small marks outside the ring, every fifth longer
  if(uP6>.5){float n=60.;float ti=floor(t*n+.5);float ta=ti/n*TAU;vec2 tp=vec2(sin(ta),cos(ta));
    float big=mod(ti,5.)<.5?1.:0.;float r0=R+rw+.02,r1=r0+mix(.012,.028,big);
    float td=sdSeg(p,tp*r0,tp*r1)-mix(.0015,.003,big);
    float lit=step(ti/n,left+.001);
    col+=mix(vec3(.18),c,lit)*smoothstep(px,-px,td)*(.6+.4*big);}
  // number
  float S=min(R*.95,R*1.45/cdWide(num,tm));float land=cdEaseOut(ph*tk/.3);
  float d=cdAt(p,vec2(0.,0.),S*mix(1.08,1.,land),num,tm)-.07*S;
  col+=vec3(1.)*smoothstep(px,-px,d)+c*exp(-max(d,0.)/.012)*.25*(1.-smoothstep(px,-px,d));
  if(after>=0.){float b=exp(-after*tk*1.5);col+=c*exp(-dr/.05)*b*.8;}
  return col;
}
@style {"id":"cd-flip","label":"Flip Clock","desc":"Graphite split-flap cards, one per digit: the top flap falls on each tick to show the next number, with a hinge, soft shading and shadows.","events":[18,7,17,13,6],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Cards",0,{"steps":["Graphite","Ivory","Midnight"]}],["Size",0.55],["Flip speed",0.5],["Digit glow",0.3]]}
// one card: local q (card units, height 1 centred), digit shown, card colours
vec3 cdCardFace(vec2 q,int dg,vec3 cc,vec3 dc,float px){
  float d=(cdGlyph(q/.78,dg)-.085)*.78;
  float ink=smoothstep(px,-px,d);
  vec3 bg=cc*mix(.82,1.12,smoothstep(-.5,.5,q.y));
  return mix(bg,dc,ink);
}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  float startN=irange(uP1,1.,60.)*(tm?60.:1.);
  float prev=after>=0.?(after<1.?1.:0.):min(num+1.,startN);
  // number of digit slots: from the start value (leading zeros, like a real flip clock)
  int n=cdLen(startN,tm);
  int cs=opt(uP3,3);
  vec3 cc=cs==0?vec3(.16,.16,.17):cs==1?vec3(.86,.83,.76):vec3(.07,.10,.20);
  vec3 dc=cs==1?vec3(.08,.08,.09):vec3(.96,.95,.92);
  float S=mix(.3,.7,uP4);float cw=S*.74,gap=S*.08;
  float colon=tm?S*.22:0.;
  float Wt=float(n)*cw+float(n-1)*gap+colon;
  if(Wt>A.x*.9){float k=A.x*.9/Wt;S*=k;cw*=k;gap*=k;colon*=k;Wt*=k;}
  float px=1.5/uRes.y;
  float fd=mix(.7,.25,uP5);
  float f=clamp(ph*tk/fd,0.,1.);f=f*f*(3.-2.*f);
  vec3 col=vec3(0.);
  float x0=-Wt*.5;
  // which slot is this pixel in
  float lx=p.x-x0;float slotW=cw+gap;
  float ci=-1.;float cx=0.;
  for(int i=0;i<4;i++){if(i>=n)break;
    float xs=float(i)*slotW+(tm&&i>=n-2?colon:0.);
    if(lx>=xs-gap*.5&&lx<xs+cw+gap*.5){ci=float(i);cx=x0+xs+cw*.5;}
  }
  // colon dots
  if(tm){float xc=x0+float(n-2)*slotW-gap*.5+colon*.5;
    float dd=min(length(p-vec2(xc,S*.17)),length(p-vec2(xc,-S*.17)))-S*.04;
    col+=dc*smoothstep(px,-px,dd)*.9;}
  if(ci<0.)return col;
  int k=int(ci);
  vec2 q=(p-vec2(cx,0.))/S;// card units: height 1
  vec2 hb=vec2(cw/S*.5,.5);
  float cd=sdRB(q,hb,.07);
  int dNew=cdDigitOf(num,tm,k+cdLen(num,tm)-n);if(k<n-cdLen(num,tm))dNew=0;
  int dOld=cdDigitOf(prev,tm,k+cdLen(prev,tm)-n);if(k<n-cdLen(prev,tm))dOld=0;
  bool flips=dNew!=dOld;
  float a=flips?f*PI:PI;
  float pxq=px/S;
  vec3 face;
  // static halves
  if(q.y>=0.)face=cdCardFace(q,dNew,cc,dc,pxq);
  else face=cdCardFace(q,(flips&&a<PI-.001)?dOld:dNew,cc,dc,pxq);
  float inCard=smoothstep(pxq,-pxq,cd);
  vec3 outc=face*inCard;
  // the falling flap
  if(flips&&a<PI-.001){
    float ca=cos(a);float sa=sin(a);
    if(a<PI*.5){
      // old top half folding down toward the viewer
      if(q.y>=0.&&q.y<=.5*ca){float yy=q.y/max(ca,1e-3);float xx=q.x/(1.+.12*sa*yy*2.);
        vec2 fq=vec2(xx,yy);float fdd=sdRB(fq,hb,.07);
        vec3 fc=cdCardFace(fq,dOld,cc,dc,pxq)*mix(1.,.55,sa);
        outc=mix(outc,fc,smoothstep(pxq,-pxq,fdd)*step(0.,fq.y));}
      // shade on the revealed top as the flap lifts off
      else if(q.y>=0.)outc*=mix(1.,.65,sa*(1.-q.y));
    }else{
      // new bottom half unfolding below the hinge
      float ac=-ca;
      if(q.y<0.&&q.y>=-.5*ac){float yy=q.y/max(ac,1e-3);float xx=q.x/(1.+.12*sa*(-yy)*2.);
        vec2 fq=vec2(xx,yy);float fdd=sdRB(fq,hb,.07);
        vec3 fc=cdCardFace(fq,dNew,cc,dc,pxq)*mix(1.,.6,sa);
        outc=mix(outc,fc,smoothstep(pxq,-pxq,fdd));}
      else if(q.y<0.)outc*=mix(1.,.7,sa*(1.+q.y));
    }
  }
  // hinge gap and side notches
  float hinge=smoothstep(.006+pxq,.006-pxq,abs(q.y));
  outc*=1.-.85*hinge*inCard;
  float notch=smoothstep(pxq,-pxq,length(vec2(abs(q.x)-hb.x,q.y))-.025);
  outc*=1.-notch*.9;
  // top edge highlight
  outc+=vec3(1.)*exp(-abs(cd)/.006)*.08*step(0.,q.y)*inCard;
  // digit glow
  float gd=(cdGlyph(q/.78,dNew)-.085)*.78;
  outc+=dc*exp(-max(gd,0.)/.05)*.25*uP6*inCard*(cs==1?0.:1.);
  col+=outc;
  if(after>=0.)col+=dc*exp(-after*tk*2.)*.15*inCard;
  return col;
}
@style {"id":"cd-rocket","label":"Rocket Count","desc":"The number rides on a roaring exhaust cone with shock diamonds that grows as zero gets closer, a shock ring on every tick; at zero it lifts off in a streak of light.","events":[18,6,9,15],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Plume",0.6],["Size",0.5],["Flame colour",0,{"steps":["Fire","Plasma blue","Gold"]}],["Shock rings",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  int fc=opt(uP5,3);
  float S=mix(.22,.48,uP4);S=min(S,A.x*.7/cdWide(num,tm));
  float lift=after>=0.?after*tk:0.;
  float rise=lift*lift*.5;
  vec2 c=vec2(0.,.16+rise);
  float heat=mix(.55,1.,1.-left)*(.5+.6*uP3);
  if(after>=0.)heat=1.3*(.5+.6*uP3);
  float t=uTime;
  vec3 c1,c2,c3;
  if(fc==0){c1=vec3(1.,.96,.85);c2=vec3(1.,.55,.12);c3=vec3(.7,.12,.03);}
  else if(fc==1){c1=vec3(.88,.96,1.);c2=vec3(.3,.6,1.);c3=vec3(.35,.08,.7);}
  else{c1=vec3(1.,.97,.86);c2=gold(.78);c3=gold(.3)*.8;}
  // exhaust cone below the number: y grows downward from the nozzle
  vec2 nz=vec2(0.,c.y-S*.6);
  float yd=nz.y-p.y;
  float len=.35+.75*heat;
  vec3 col=vec3(0.);
  if(yd>-.03){
    float y=max(yd,0.);
    float wd=.025+y*(.28+.22*heat)+.02*heat;
    float xn=p.x+(fbm(vec2(y*6.-t*5.,p.x*4.))-.5)*y*.25;
    float r=abs(xn)/wd;
    float tb=fbm(vec2(xn*9.,y*5.-t*8.));
    float body=exp(-r*r*1.6)*exp(-y/len)*(.6+1.1*tb)*1.5;
    float coreW=.012+y*.05;
    float core=exp(-pow(abs(p.x)/coreW,2.))*exp(-y/(len*.35));
    float diam=pow(.5+.5*cos(y*55.-t*2.),6.)*exp(-pow(abs(p.x)/(coreW*1.4),2.))*exp(-y/(len*.5));
    float fl=(body*heat+core*.8+diam*.6)*smoothstep(-.03,.01,yd);
    col=c3*smoothstep(0.,.35,fl)*.9+c2*smoothstep(.2,.9,fl)+c1*smoothstep(.75,1.5,fl)+c1*diam*.4;
    // smoke rolling out at the bottom of the plume
    float sm=fbm(vec2(p.x*3.+t*.15*sign(p.x),p.y*2.5-t*.3))*smoothstep(len*.6,len*1.3,y)*exp(-abs(p.x)/(.3+.3*heat));
    col+=vec3(.22,.2,.19)*sm*heat*.6;
  }
  // warm light on everything near the nozzle
  col+=c2*exp(-length((p-nz)*vec2(1.,1.6))*5.)*.25*heat;
  // shock ring every tick
  float tt=ph*tk;
  float ring=exp(-abs(length(p-c)-S*.62-tt*.55)/(.003+.01*tt))*exp(-tt*2.5)*uP6*step(after,-.5);
  col+=c2*ring*.9+c1*ring*.3;
  // number, lit from below
  float land=cdEaseOut(tt/.25);
  float sc=S*mix(1.12,1.,land);
  float d=cdAt(p,c,sc,num,tm)-.08*sc;
  float ink=smoothstep(px,-px,d);
  vec3 nc=mix(vec3(1.),c1,.4)+c2*.25*smoothstep(c.y,c.y-S*.5,p.y)*heat;
  col=mix(col,nc,ink)+c2*exp(-max(d,0.)/.03)*.3*heat*(1.-ink);
  // lift-off streak
  if(after>=0.){float st=exp(-abs(p.x)/(.008+.03*exp(-lift)))*smoothstep(c.y+.1,c.y-.2,p.y)*exp(-lift*.5);col+=c1*st;}
  return col;
}
@style {"id":"cd-beat8","label":"Beat Count 8-to-1","desc":"Counts down 8, 7, 6 ... 1 locked to the music's phrase: each number slams in on its beat with a shock ring and a row of beat dots; the 1 lands with a burst.","events":[18,3,9,2,1],"weight":"light","params":[["Length",1,{"steps":["4","8","16"]}],["Count by",0,{"steps":["Beats","Bars"]}],["Sync",0,{"steps":["Phrase grid","From launch"]}],["Colour",0.55],["Size",0.6],["Slam",0.6],["Dots",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float L=opt(uP0,3)==0?4.:opt(uP0,3)==1?8.:16.;
  float bl=opt(uP1,2)==1?4.:1.;
  float bt=uBeats;
  if(opt(uP2,2)==1){float launchB=uBeats-sinceLaunch()/secPerBeat();bt=uBeats-floor(launchB+.5);}
  float u=bt/bl;float i=floor(mod(u,L));float ph=fract(u);
  float num=L-i;
  float S=mix(.3,.85,uP4);S=min(S,A.x*.8/cdWide(num,false));
  float slam=pow(1.-clamp(ph*bl*secPerBeat()/.18,0.,1.),2.);
  float sc=S*(1.+.45*slam*uP5);
  vec3 c=hsv(uP3+num*.015,.75,1.);
  float last=num<1.5?1.:0.;
  float d=cdAt(p+vec2(0.,-.04),vec2(0.),sc,num,false)-.085*sc;
  float ink=smoothstep(px,-px,d);
  vec3 col=mix(c,vec3(1.),.75)*ink;
  col+=c*exp(-max(d,0.)/(.02+.03*slam))*(.4+.8*slam)*(1.-ink);
  // shock ring from the number
  float rr=ph*(.6+.6*last);float ring=exp(-abs(length(p)-S*.4-rr)/(.004+.01*ph))*(1.-ph)*(.6+last);
  col+=c*ring;
  // dots: beats still to come
  if(uP6>.5){float n=min(L,16.);float sp=min(.06,A.x*.8/n);float y=-.5*S-.09;
    float k=floor((p.x+sp*n*.5)/sp);float xc=-sp*n*.5+(k+.5)*sp;
    if(k>=0.&&k<n){float dd=length(p-vec2(xc,y))-sp*.18;float lit=step(k,num-1.);
      float cur=step(abs(k-(num-1.)),.1);
      col+=mix(vec3(.12),mix(c,vec3(1.),.4*cur),lit)*smoothstep(px,-px,dd)*(1.+cur*slam)+c*exp(-max(dd,0.)/.01)*lit*.25;}}
  // burst on the 1
  if(last>.5){float a=atan(p.y,p.x);float rays=pow(max(cos(a*12.+uTime),0.),30.)*exp(-length(p)*2.5)*(1.-ph);
    col+=mix(c,vec3(1.),.5)*rays*1.2+c*exp(-length(p)*4.)*.3*(1.-ph);}
  return col;
}
@style {"id":"cd-neon","label":"Ten to One Neon","desc":"Bent-glass neon numbers with a white-hot core and coloured halo; each new number ignites softly while the last one cools off, with a faint reflection below.","events":[18,17,3,7],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Neon colour",0,{"steps":["Hot pink","Cyan","Lime","Amber","Violet"]}],["Change colour each number",0,"toggle"],["Size",0.6],["Glow",0.6]]}
vec3 cdNeonC(int k){return k==0?vec3(1.,.18,.62):k==1?vec3(.1,.85,1.):k==2?vec3(.55,1.,.2):k==3?vec3(1.,.6,.1):vec3(.62,.3,1.);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  int k=opt(uP3,5);if(uP4>.5)k=int(mod(float(k)+num,5.));
  vec3 c=cdNeonC(k);
  float S=mix(.3,.8,uP5);S=min(S,A.x*.82/cdWide(num,tm));
  float tw=.032;// tube radius in glyph units
  vec2 o=vec2(0.,.05);
  float d=abs(cdAt(p,o,S,num,tm))-tw*S;
  // ignition: a gentle ramp with one soft dip (no fast flicker)
  float tt=ph*tk;
  float ig=smoothstep(0.,.12,tt)*(1.-.45*exp(-pow((tt-.2)/.05,2.)))*smoothstep(0.,.35,tt+.2);
  if(after>=0.)ig=1.;
  float tube=smoothstep(px,-px,d);
  float coreL=exp(-max(abs(cdAt(p,o,S,num,tm)),0.)/(S*tw*.45));
  float halo=exp(-max(d,0.)/(.01+.025*uP6))*(.55+.4*uP6)+exp(-max(d,0.)/(.06+.08*uP6))*.25*uP6;
  vec3 col=(c*tube*.85+vec3(1.,.97,.95)*coreL*tube*.9+c*halo)*ig;
  // unlit glass of the tube (dim) when cold
  col+=vec3(.06,.06,.07)*tube*(1.-ig);
  // the last number cooling off
  float prev=after>=0.?(after<1.?1.:-1.):num+1.;
  if(prev>=0.&&after<1.&&num<irange(uP1,1.,60.)*(tm?60.:1.)+.5){
    float cool=exp(-tt*4.);int kp=opt(uP3,5);if(uP4>.5)kp=int(mod(float(kp)+prev,5.));
    float dp=abs(cdAt(p,o,min(mix(.3,.8,uP5),A.x*.82/cdWide(prev,tm)),prev,tm))-tw*S;
    col+=mix(cdNeonC(kp),vec3(1.,.45,.15),.5)*(smoothstep(px,-px,dp)*.8+exp(-max(dp,0.)/.015)*.3)*cool*(1.-tube);}
  // reflection on a glossy floor
  float fy=-.5*S-.02+o.y;
  if(p.y<fy){vec2 rp=vec2(p.x+.004*sin(p.y*90.+uTime*2.),2.*fy-p.y);float rd=abs(cdAt(rp,o,S,num,tm))-tw*S;
    col+=c*(exp(-max(rd,0.)/.02)*.5)*ig*.35*exp(-(fy-p.y)*6.);}
  // soft wall wash
  col+=c*exp(-length((p-o)*vec2(.6,1.))*2.6)*.12*ig*uP6;
  return col;
}
@style {"id":"cd-gold","label":"Gold Count","desc":"Thick polished gold numbers with a bevel that catches a moving light, twinkling glints and drifting gold dust, for galas and New Year.","events":[18,7,4,17],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Size",0.6],["Shine",0.6],["Glints",0.6],["Gold dust",0.5],["Metal",0,{"steps":["Yellow gold","Rose gold","Platinum"]}]]}
vec3 cdMetal(int m,float t){
  if(m==1)return mix(vec3(.35,.14,.1),vec3(1.,.78,.68),smoothstep(0.,1.,t))+vec3(.2,.1,.08)*smoothstep(.8,1.,t);
  if(m==2)return mix(vec3(.25,.27,.3),vec3(.97,.98,1.),smoothstep(0.,1.,t));
  return gold(t);}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  int m=opt(uP7,3);
  float S=mix(.3,.85,uP3);S=min(S,A.x*.84/cdWide(num,tm));
  float land=cdEaseOut(ph*tk/.3);float sc=S*mix(1.12,1.,land);
  float w=.095;
  vec2 o=vec2(0.,.02);
  float d=cdAt(p,o,sc,num,tm)-w*sc;
  float ink=smoothstep(px,-px,d);
  vec3 col=vec3(0.);
  // dust behind
  float dust=0.;
  for(int l=0;l<3;l++){float fl=float(l);vec2 g=p*(14.+fl*9.)+vec2(fl*7.3,uTime*(.15+fl*.08));vec2 id=floor(g),f=fract(g)-.5;
    vec2 h=h22(id+fl*13.);vec2 jp=(h-.5)*.6;float tw=.5+.5*sin(uTime*(1.5+h.x*3.)+h.y*20.);
    dust+=smoothstep(.09,0.,length(f-jp))*step(.7,h.x)*tw*(1.-fl*.25);}
  col+=cdMetal(m,.7)*dust*uP6*.6;
  if(ink>0.){
    // bevel: normal from the distance gradient near the edge
    float e=.002;
    float dx=cdAt(p+vec2(e,0.),o,sc,num,tm)-cdAt(p-vec2(e,0.),o,sc,num,tm);
    float dy=cdAt(p+vec2(0.,e),o,sc,num,tm)-cdAt(p-vec2(0.,e),o,sc,num,tm);
    vec2 g=normalize(vec2(dx,dy)+1e-6);
    float depth=clamp(-d/(w*sc),0.,1.);
    float bev=1.-smoothstep(0.,.75,depth);
    vec3 n=normalize(vec3(-g*bev*1.3,1.));
    float la=uTime*.6;vec3 L=normalize(vec3(cos(la),sin(la)*.6+.4,.9));
    float dif=dot(n,L)*.5+.5;
    float spec=pow(max(dot(reflect(-L,n),vec3(0.,0.,1.)),0.),24.);
    // sweeping sheen across the face
    float sweep=exp(-pow((p.x-p.y*.4)-(fract(uTime*.18)*3.-1.5)*A.x*.5,2.)*60.)*uP4;
    float t=clamp(dif*.85+.1+p.y/sc*.18+sweep*.5,0.,1.);
    vec3 mc=cdMetal(m,t)+vec3(1.,.95,.85)*(spec*(.4+.8*uP4)+sweep*.5);
    col=mix(col,mc*(1.+.15*(1.-land)),ink);
  }
  col+=cdMetal(m,.6)*exp(-max(d,0.)/.025)*.3*(1.-ink);
  // glints that sit on the edges of the numbers
  float gl=0.;
  for(int i=0;i<5;i++){float fi=float(i);float tt=uTime*.7+fi*1.37;float ci=floor(tt);float lf=fract(tt);
    vec2 h=h22(vec2(ci,fi*3.1));vec2 gp=o+(h-.5)*vec2(cdWide(num,tm),1.)*sc;
    float near=exp(-abs(cdAt(gp,o,sc,num,tm)-w*sc)/.01);
    gl+=cdSpark(p-gp,.012+.01*h.y)*sin(lf*PI)*near;}
  col+=vec3(1.,.97,.88)*gl*uP5*1.2;
  if(after>=0.){float b=exp(-after*tk);col+=cdMetal(m,.9)*b*(exp(-length(p)*2.)*.3);}
  return col;
}
@style {"id":"cd-clock","label":"Midnight Clock","desc":"An elegant clock face whose hands close in on twelve as the count runs out, with a small digital count below; at zero the hands meet and the face glows.","events":[18,7,13,17],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Finish",1,{"steps":["Silver","Gold","Night blue"]}],["Size",0.65],["Ticking",0,{"steps":["Sweep","Tick"]}],["Show number",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  int fsh=opt(uP3,3);
  vec3 mc=fsh==0?vec3(.88,.9,.95):fsh==1?gold(.85):vec3(.55,.7,1.);
  float R=mix(.22,.46,uP4);
  // remaining time in seconds (continuous or ticking)
  float rem=uP5>.5?num:max(num-ph,0.);
  if(opt(uP0,4)==1||opt(uP0,4)==2)rem*=tk;
  if(after>=0.)rem=0.;
  float r=length(p);float a=atan(p.x,p.y);
  // face
  float face=smoothstep(R+px,R-px,r);
  vec3 col=vec3(.02,.025,.04)*face*0.;
  float rim=exp(-abs(r-R)/.004)+exp(-abs(r-R*1.03)/.002)*.6;
  col+=mc*rim*.9;
  col+=mc*exp(-abs(r-R)/.05)*.08;
  // ticks
  float n=60.;float ti=floor(fract(a/TAU+1.)*n+.5);float ta=ti/n*TAU;vec2 tp=vec2(sin(ta),cos(ta));
  float big=mod(ti,5.)<.5?1.:0.;
  float td=sdSeg(p,tp*R*mix(.94,.84,big),tp*R*.95)-R*mix(.004,.012,big);
  col+=mc*smoothstep(px,-px,td)*mix(.55,1.,big);
  // hands: the clock reads 12:00 minus the time left
  float sa=-rem/60.*TAU,ma=-rem/3600.*TAU,ha=-rem/43200.*TAU;
  vec2 hs=vec2(sin(sa),cos(sa)),hm=vec2(sin(ma),cos(ma)),hh=vec2(sin(ha),cos(ha));
  float dH=sdSeg(p,-hh*R*.08,hh*R*.5)-R*.022;
  float dM=sdSeg(p,-hm*R*.1,hm*R*.78)-R*.014;
  float dS=sdSeg(p,-hs*R*.18,hs*R*.88)-R*.005;
  vec3 sc=fsh==2?vec3(1.,.75,.3):vec3(1.,.25,.18);
  // soft shadows of the hands
  float sh=exp(-max(sdSeg(p-vec2(.006,-.008),vec2(0.),hm*R*.78)-R*.014,0.)/.01)*.5;
  col*=1.-sh*.5*face;
  col+=vec3(1.)*smoothstep(px,-px,dH)*.95+mc*exp(-max(dH,0.)/.01)*.15;
  col+=vec3(1.)*smoothstep(px,-px,dM)+mc*exp(-max(dM,0.)/.01)*.15;
  col+=sc*smoothstep(px,-px,dS)+sc*exp(-max(dS,0.)/.008)*.3;
  col+=mc*smoothstep(px,-px,r-R*.03);
  // glass reflection arc
  col+=vec3(1.)*smoothstep(.02,0.,abs(r-R*.82))*smoothstep(.0,.6,cos(a+.9))*.05*face;
  // digital count below
  if(uP6>.5){float S=R*.24;float d=cdAt(p,vec2(0.,-R*.42),S,num,tm)-.08*S;col+=mix(mc,vec3(1.),.4)*smoothstep(px,-px,d)*.9;}
  if(after>=0.){float b=exp(-after*tk*.8);
    float rays=pow(max(cos(a*24.),0.),8.)*smoothstep(R,R*1.6,r)*exp(-(r-R)*4.);
    col+=mc*(face*.25+rays*.8+exp(-abs(r-R)/.03)*.6)*b;}
  return col;
}
@style {"id":"cd-bar","label":"Progress Bar to Zero","desc":"A wide bar that drains toward zero with a bright leading edge and segment marks, the time left above it; traffic colours make it a clean speaker or stage timer.","events":[18,5,14,11,9],"weight":"light","params":[["Count by",3,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",4,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Colours",0,{"steps":["Traffic","Ice blue","Gold","White"]}],["Bar height",0.4],["Position",0.35],["Segments",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  int cm=opt(uP3,4);
  vec3 g=vec3(.15,1.,.45),am=vec3(1.,.72,.1),rd=vec3(1.,.16,.12);
  vec3 c=cm==0?mix(rd,mix(am,g,smoothstep(.45,.55,left)),smoothstep(.17,.23,left)):cm==1?vec3(.35,.8,1.):cm==2?gold(.8):vec3(1.);
  float hw=A.x*.4;float hh=mix(.012,.05,uP4);float y=mix(-.32,.3,uP5);
  vec2 q=p-vec2(0.,y);
  float track=sdRB(q,vec2(hw,hh),hh);
  float trk=smoothstep(px,-px,track);
  float xe=-hw+2.*hw*left;
  float fillD=max(track,q.x-xe);
  float fil=smoothstep(px,-px,fillD);
  vec3 col=vec3(.08)*trk+vec3(.15)*exp(-abs(track)/.002)*.6;
  float gr=mix(.75,1.15,smoothstep(-hh,hh,q.y));
  col=mix(col,c*gr,fil);
  if(uP6>.5){float segN=cm==0?20.:20.;float sx=fract((q.x+hw)/(2.*hw)*segN);float sd=min(sx,1.-sx)*2.*hw/segN;
    col*=1.-.75*smoothstep(.0025+px,.0025-px,sd)*trk;}
  // leading edge
  float edge=exp(-abs(q.x-xe)/.006)*exp(-max(abs(q.y)-hh,0.)/.01)*step(.001,left);
  col+=vec3(1.)*edge*.9+c*exp(-length((q-vec2(xe,0.))*vec2(1.,2.))/.03)*.5*step(.001,left);
  col+=c*exp(-max(fillD,0.)/.02)*.18*(1.-fil);
  // urgent pulse in the last tenth
  if(left<.1&&left>0.)col+=c*exp(-max(track,0.)/.015)*(.5+.5*cos(ph*TAU))*.3;
  // the time left above the bar, left aligned
  float S=mix(.12,.2,uP4);float W=cdWide(num,tm)*S;
  float d=cdAt(p,vec2(-hw+W*.5,y+hh+S*.75),S,num,tm)-.07*S;
  col+=vec3(1.)*smoothstep(px,-px,d)+c*exp(-max(d,0.)/.01)*.2;
  if(after>=0.){float b=.5+.5*cos(after*tk*PI*1.2);col+=c*exp(-max(track,0.)/.02)*b*.6*exp(-after*tk*.3);}
  return col;
}
@style {"id":"cd-burst","label":"Number Burst","desc":"Each number shatters into glowing shards and a ring of sparks as the next one assembles out of light; colours shift with every number.","events":[18,3,17,6,2],"weight":"medium","params":[["Count by",0,{"steps":["Seconds","Beats","Bars","Minutes"]}],["Start at",9,{"ints":[1,60]}],["At zero",0,{"steps":["Hold","Loop"]}],["Size",0.6],["Burst",0.6],["Colour",0.62],["Colour shift",0.5]]}
vec3 fx(vec2 uv){
  vec2 A=aspect();vec2 p=(uv-.5)*A;float px=1.5/uRes.y;
  float num,ph,tk,left,after;bool tm;cdStd(num,ph,tk,left,after,tm);
  float startN=irange(uP1,1.,60.)*(tm?60.:1.);
  float S0=mix(.3,.8,uP3);
  float S=min(S0,A.x*.82/cdWide(num,tm));
  vec3 c=hsv(uP5+num*.07*uP6,.7,1.);
  float tt=ph*tk;
  float as=cdEaseOut(tt/.4);
  // new number assembles: thin outline first, then fills
  float d=cdAt(p,vec2(0.),S,num,tm);
  float fillD=d-.08*S*as;
  float ink=smoothstep(px,-px,fillD);
  float outline=exp(-abs(d-.08*S)/.004)*(1.-as)*1.5;
  vec3 col=mix(c,vec3(1.),.65)*ink+c*outline+c*exp(-max(fillD,0.)/.03)*.35*(1.-ink);
  // the previous number shattering: triangle shards fly out from the centre, spin and fade
  float prev=after>=0.?(after<1.?1.:-1.):num+1.;
  if(prev>=0.&&prev<=startN&&tt<1.1){
    float sp=min(S0,A.x*.82/cdWide(prev,tm));
    float e=cdEaseOut(tt/.9);
    float k=1.+e*1.6*uP4;
    float cs=sp*.14;
    vec2 qs=p/k;vec2 id0=floor(qs/cs);
    vec3 acc=vec3(0.);
    for(int j=0;j<9;j++){
      vec2 id=id0+vec2(float(j%3)-1.,float(j/3)-1.);
      vec2 h=h22(id+prev*7.);vec2 ctr=(id+.5)*cs;
      vec2 mv=ctr*k+(h-.5)*cs*3.*e*uP4+vec2(0.,-.12*e*e*uP4);
      vec2 lp=rot((h.y-.5)*5.*e*uP4)*(p-mv);
      // half of the square, split along a diagonal chosen per cell
      float tri=h.x>.5?lp.x+lp.y:lp.x-lp.y;
      float sz=cs*.5*(1.-.35*e);
      if(max(abs(lp.x),abs(lp.y))<sz){
        float side=step(0.,tri);
        float dp=cdAt(ctr+lp,vec2(0.),sp,prev,tm)-.08*sp;
        float a=smoothstep(px*2.,-px*2.,dp)*(1.-e)*mix(1.,.6,side);
        acc=max(acc,hsv(uP5+prev*.07*uP6,.7,1.)*a*(1.+.6*(1.-side)*sin(e*9.+h.y*6.)));}
    }
    col+=acc*(1.-ink);
  }
  // spark ring
  float bu=tt*.8;
  float sparks=0.;
  float an=atan(p.y,p.x);float k=floor((an/TAU+.5)*48.);float ka=(k+.5)/48.*TAU-PI;
  float hk=h11(k+num*13.);float rr=S*.4+bu*(.5+hk*.7);
  vec2 sp3=vec2(cos(ka),sin(ka))*rr;
  sparks=exp(-length(p-sp3)/(.004+.004*hk))*exp(-tt*2.)*step(.3,hk);
  col+=mix(c,vec3(1.),.5)*sparks*2.*uP4;
  if(after>=0.){float b=exp(-after*tk*1.2);col+=c*exp(-length(p)*3.)*.3*b;}
  return col;
}
