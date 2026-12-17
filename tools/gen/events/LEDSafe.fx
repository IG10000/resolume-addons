@family {"family":"LEDSafe","fid":"IELS","name":"IM LED Safe","kind":"effect","group":"Utility","desc":"IMMINENCE: show-safety and calibration tools for LED walls: soft brightness limit, camera-safe moire softening, pixel pitch preview, gamma, black level, edge feather, colour temperature and safe-area guides."}
@common
// ---- LED Safe helpers (prefix ls) ----
// soft limit: straight up to L-k, then bends smoothly toward L (never above)
float lsSoft(float x,float L,float k){k=max(k,1e-3);float a=L-k;return x<a?x:a+k*(1.-exp(-(x-a)/k));}
// ordered-noise dither of about half a code value, breaks up banding on 8-bit outputs
vec3 lsDither(vec2 uv){float n=h21(uv*uRes+fract(uTime*3.7)*vec2(41.,17.))+h21(uv*uRes*1.37+vec2(9.,3.))-1.;return vec3(n)/255.;}
// rough colour of a black body at T kelvin (sRGB-ish), used for white balance
vec3 lsKelvin(float T){T=clamp(T,1000.,40000.)/100.;vec3 c;
  c.r=T<=66.?1.:clamp(1.292936*pow(T-60.,-.1332047),0.,1.);
  c.g=T<=66.?clamp(.3900816*log(T)-.6318414,0.,1.):clamp(1.1298909*pow(T-60.,-.0755148),0.,1.);
  c.b=T>=66.?1.:(T<=19.?0.:clamp(.5432068*log(T-10.)-1.1962541,0.,1.));
  return c;}
@style {"id":"ls-limit","label":"Brightness Limit","desc":"Caps the brightest parts of the picture with a soft knee, so the wall never blinds the room or the cameras; can keep colours true or limit each channel.","events":[1,4,5,7,11,12,13],"weight":"light","params":[["Limit",0.8],["Knee",0.3],["Mode",0,{"steps":["Keep colour","Each channel"]}],["Show limited areas",0,"toggle"],["Dither",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=max(src(uv).rgb,0.);
  float L=mix(.2,1.,uP0);float k=L*mix(.02,.6,uP1);
  vec3 c;
  if(opt(uP2,2)==0){float m=max(max(s.r,s.g),s.b);float mm=lsSoft(m,L,k);c=s*(m>1e-4?mm/m:1.);}
  else c=vec3(lsSoft(s.r,L,k),lsSoft(s.g,L,k),lsSoft(s.b,L,k));
  if(uP3>.5){
    float over=smoothstep(L-k,L,max(max(s.r,s.g),s.b));
    vec2 q=uv*uRes;float z=step(.5,fract((q.x+q.y)/16.-uTime*.25));
    c=mix(c,mix(c,vec3(.5),.6),over*z);
  }
  if(uP4>.5)c+=lsDither(uv);
  return max(c,0.);
}
@style {"id":"ls-camsafe","label":"Camera Safe","desc":"Finds very fine, high-contrast detail that makes moire stripes on camera and softens only that, so the wall films cleanly while big shapes stay sharp.","events":[1,5,7,9,11,12,13],"weight":"light","params":[["Strength",0.65],["Detail size",0.4],["Overall softening",0.15],["Show softened areas",0,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 px=mix(1.,2.5,uP1)/uRes;
  float l0=luma(s);
  float a=luma(textureLod(uSrc,uv+vec2(px.x,0.),0.).rgb),b=luma(textureLod(uSrc,uv-vec2(px.x,0.),0.).rgb);
  float c2=luma(textureLod(uSrc,uv+vec2(0.,px.y),0.).rgb),d=luma(textureLod(uSrc,uv-vec2(0.,px.y),0.).rgb);
  float lap=abs(a+b+c2+d-4.*l0);
  vec3 bl=textureLod(uSrc,uv,mix(1.,2.5,uP1)).rgb;
  float hf=abs(l0-luma(textureLod(uSrc,uv,mix(.8,2.,uP1)).rgb))+lap*.5;
  float m=smoothstep(.03,.16,hf)*uP0;
  vec3 soft=mix(s,textureLod(uSrc,uv,.75).rgb,uP2);
  vec3 c=mix(soft,bl,m);
  if(uP3>.5)c=mix(c,vec3(1.,.55,.1)*(.3+luma(c)),m*.6);
  return c;
}
@style {"id":"ls-pitch","label":"Pixel Pitch Preview","desc":"Shows how the content will look on a real LED wall of a chosen resolution: visible LED dots, cabinet seams, and how it blends from further away.","events":[5,14,1,6,15],"weight":"light","params":[["Wall pixels across",0.45],["LED size",0.55],["Viewing distance",0.2],["Cabinet lines",0,{"steps":["None","Every 64 px","Every 128 px","Every 192 px"]}],["Look",0,{"steps":["Round LEDs","Square pixels"]}]]}
vec3 fx(vec2 uv){
  float W=floor(mix(48.,960.,uP0*uP0));float H=max(floor(W*uRes.y/uRes.x+.5),1.);
  vec2 G=vec2(W,H);vec2 g=uv*G;vec2 id=floor(g);vec2 f=fract(g)-.5;
  float P=uRes.x/W;
  float lod=max(log2(P)-.5,0.);
  vec3 cc=textureLod(uSrc,(id+.5)/G,lod).rgb;
  float aa=1.5/P;
  float r=mix(.15,.5,uP1);
  float dotm=opt(uP4,2)==0?smoothstep(r+aa,r-aa,length(f)):smoothstep(r+aa,r-aa,max(abs(f.x),abs(f.y)));
  float area=opt(uP4,2)==0?min(PI*r*r,1.):min(4.*r*r,1.);
  vec3 led=cc*dotm*min(1./max(area,.1),2.2);
  led+=cc*exp(-length(f)/max(r*.9,.05))*.12;
  float far=clamp(uP2+smoothstep(4.,2.,P),0.,1.);
  vec3 c=mix(led,textureLod(uSrc,uv,lod+uP2*2.).rgb*mix(area*1.1,1.,uP2),far);
  int cm=opt(uP3,4);
  if(cm>0){float n=cm==1?64.:cm==2?128.:192.;vec2 e=abs(fract(g/n+.5)-.5)*n*P;float ln=min(e.x,e.y);
    c=mix(c,vec3(.35),smoothstep(1.5,0.,ln)*.8);}
  return c;
}
@style {"id":"ls-gamma","label":"Gamma Fix","desc":"Corrects gamma, overall gain and the balance of red, green and blue so content matches the wall or the cameras, with optional dither.","events":[1,5,11,12,13,14],"weight":"light","params":[["Gamma",0.5],["Gain",0.5],["Red",0.5],["Green",0.5],["Blue",0.5],["Dither",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=max(src(uv).rgb,0.);
  float g=exp2((uP0-.5)*2.);
  vec3 c=pow(s,vec3(1./g));
  vec3 bal=vec3(exp2((uP2-.5)*.8),exp2((uP3-.5)*.8),exp2((uP4-.5)*.8));
  c*=exp2((uP1-.5)*2.)*bal;
  if(uP5>.5)c+=lsDither(uv);
  return max(c,0.);
}
@style {"id":"ls-black","label":"Black Level","desc":"Lifts or crushes the black level with a soft toe and brings back shadow detail that LED walls lose at low brightness, with dither against banding.","events":[1,5,11,12,16,19],"weight":"light","params":[["Black level",0.5],["Toe softness",0.5],["Shadow detail",0.25],["True black floor",1,"toggle"],["Dither",1,"toggle"]]}
vec3 fx(vec2 uv){
  vec3 s=max(src(uv).rgb,0.);
  float b=(uP0-.5)*.24;
  vec3 c=s;
  c=c+uP2*1.2*c*pow(max(1.-c,0.),vec3(6.))*smoothstep(0.,.02,c);
  if(b<0.){float k=-b;float t=k*mix(.12,.9,uP1)+1e-3;
    c=t*log(1.+exp(clamp((c-k)/t,-30.,30.)))/(1.-k);
  }else{c=b+c*(1.-b);}
  if(uP3>.5)c*=smoothstep(.0015,.006,luma(s));
  if(uP4>.5)c+=lsDither(uv)*step(.004,luma(s));
  return max(c,0.);
}
@style {"id":"ls-feather","label":"Edge Feather","desc":"Fades each edge of the picture smoothly to black, for soft screen edges, blending LED into set pieces or overlapping projectors.","events":[1,4,5,12,16,19],"weight":"light","params":[["Left",0.1],["Right",0.1],["Top",0.0],["Bottom",0.0],["Curve",1,{"steps":["Linear","Smooth","Projector blend (gamma)"]}],["Roundness",0.0]]}
float lsRamp(float x,int cv){x=clamp(x,0.,1.);return cv==0?x:cv==1?x*x*(3.-2.*x):pow(x,1./2.2);}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;int cv=opt(uP4,3);
  float px=1./uRes.y;
  float l=uP0*.5,r=uP1*.5,t=uP2*.5,b=uP3*.5;
  float m=lsRamp(l>px?uv.x/l:1.,cv)*lsRamp(r>px?(1.-uv.x)/r:1.,cv)*lsRamp(t>px?(1.-uv.y)/t:1.,cv)*lsRamp(b>px?uv.y/b:1.,cv);
  if(uP5>0.){vec2 A=aspect();vec2 q=(uv-.5)*A;float rr=uP5*.4;float d=sdRB(q,A*.5,rr);m*=smoothstep(0.,-mix(.002,.08,uP5),d);}
  return s*m;
}
@style {"id":"ls-temp","label":"Colour Temperature","desc":"White balance in kelvin, from warm tungsten to cool daylight, plus a green-magenta tint, keeping the brightness the same.","events":[1,4,5,11,12,16],"weight":"light","params":[["Temperature",0.5],["Tint",0.5],["Keep brightness",1,"toggle"],["Amount",1.0]]}
vec3 fx(vec2 uv){
  vec3 s=max(src(uv).rgb,0.);
  float T=uP0<.5?mix(2700.,6500.,uP0*2.):mix(6500.,12000.,uP0*2.-1.);
  vec3 k=lsKelvin(T)/lsKelvin(6500.);
  vec3 tn=vec3(1.+(uP1-.5)*.25,1.-(uP1-.5)*.35,1.+(uP1-.5)*.25);
  vec3 c=s*k*tn;
  if(uP2>.5){float a=luma(s),b=luma(c);c*=a/max(b,1e-4);}
  return mix(s,max(c,0.),uP3);
}
@style {"id":"ls-safearea","label":"Safe Area Guide","desc":"Lines over the picture for lining up content: action- and title-safe boxes, thirds, centre cross, social crop frames and panel columns.","events":[5,11,14,6,1,13],"weight":"light","params":[["Action safe",0.5],["Title safe",1,"toggle"],["Thirds",1,"toggle"],["Centre cross",1,"toggle"],["Crop guide",0,{"steps":["None","9:16 vertical","1:1 square","4:5 portrait","4:3"]}],["Panel columns",0,{"ints":[0,24]}],["Opacity",0.75]]}
float lsLine(float d){float px=1./uRes.y;return smoothstep(1.4*px,.3*px,abs(d));}
vec3 fx(vec2 uv){
  vec3 s=src(uv).rgb;vec2 A=aspect();vec2 p=(uv-.5)*A;
  float as=mix(.9,.97,uP0);
  vec3 c=s;float o=uP6;
  float da=sdBox(p,A*.5*as);c=mix(c,vec3(.2,1.,.45),lsLine(da)*o);
  if(uP1>.5){float dt=sdBox(p,A*.5*(as-.05));c=mix(c,vec3(1.,.78,.2),lsLine(dt)*o);}
  if(uP2>.5){float g=min(min(abs(p.x-A.x/6.),abs(p.x+A.x/6.)),min(abs(p.y-1./6.),abs(p.y+1./6.)));c=mix(c,vec3(1.),lsLine(g)*o*.45);}
  if(uP3>.5){float cr=min(max(abs(p.x),abs(p.y)-.04)*0.+sdBox(p,vec2(.04,0.)),sdBox(p,vec2(0.,.04)));c=mix(c,vec3(1.),lsLine(cr)*o);
    c=mix(c,vec3(1.),lsLine(length(p)-.012)*o*.7);}
  int cg=opt(uP4,5);
  if(cg>0){float r=cg==1?9./16.:cg==2?1.:cg==3?.8:4./3.;vec2 hb=vec2(r*.5,.5);if(hb.x>A.x*.5){hb*=A.x*.5/hb.x;}
    float dc=sdBox(p,hb);c=mix(c,c*.45,step(0.,dc)*o);c=mix(c,vec3(.2,.85,1.),lsLine(dc)*o);}
  float n=irange(uP5,0.,24.);
  if(n>.5){float w=A.x/n;float e=abs(fract(p.x/w+(mod(n,2.)>.5?.5:0.)+.5)-.5)*w;c=mix(c,vec3(.6),lsLine(e)*o*.6*step(abs(p.x),A.x*.5-.002));}
  return c;
}
