@family {"family":"Cuts","fid":"IECU","name":"IM Event Cuts","kind":"mixer","group":"Transitions","desc":"IMMINENCE: fast, punchy cuts between two clips for concerts, sport and TV: a single safe flash, zoom blur, whip pan, glitch, push, spin, luma key and sliding stripes."}
@common
vec2 cuM(vec2 uv){vec2 m=mod(uv,2.);return mix(m,2.-m,step(1.,m));}
float cuEdge(float pr){return smoothstep(0.,.06,pr)*smoothstep(1.,.94,pr);}
vec2 cuDir(int k){return k==0?vec2(-1.,0.):k==1?vec2(1.,0.):k==2?vec2(0.,1.):vec2(0.,-1.);}
@style {"id":"cu-flash","label":"Flash Cut (safe)","desc":"The old clip burns up into one bright flash and the new clip comes out of it: a single flash per cut, softened with Safe flash on.","events":[1,3,9,10,11,18],"weight":"light","params":[["Flash level",0.85],["Flash length",0.35],["Colour",0,{"steps":["White","Warm white","Cool white"]}],["Burn",0.5],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec3 base=pr<.5?TA(uv).rgb:TB(uv).rgb;
  float w=mix(.05,.22,uP1);
  float env=exp(-pow(abs((pr-.5)/w),2.))*cuEdge(pr);
  bool safe=uP4>.5;
  float lv=safe?min(uP0,.85):uP0;
  int ck=opt(uP2,3);
  vec3 fc=ck==0?vec3(1.):ck==1?vec3(1.,.87,.68):vec3(.82,.9,1.);
  vec3 burn=base*(1.+env*uP3*3.)+max(base-.5,0.)*env*uP3*2.;
  return mix(burn,fc,clamp(env*lv,0.,1.));
}
@style {"id":"cu-zoom","label":"Zoom Blur Cut","desc":"The old clip rushes toward you in a streaking zoom blur and the new clip lands out of the blur, snapping sharp.","events":[1,3,9,10,2],"weight":"medium","params":[["Zoom",0.6],["Blur",0.6],["Direction",0,{"steps":["Zoom in","Zoom out"]}],["Flash",0.25]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  bool outw=opt(uP2,2)==1;
  bool isA=pr<.5;
  float t=isA?pr*2.:(1.-pr)*2.;
  float t2=t*t;
  float zA=1.+t2*uP0*2.5;
  float z=isA?zA:1.+t2*uP0*1.2;
  if(outw)z=isA?1./(1.+t2*uP0*.8):1./(1.+t2*uP0*1.5);
  float bl=t2*uP1*.35;
  vec3 col=vec3(0.);float ws=0.;
  float j=h21(uv*uRes)*.8;
  for(int i=0;i<10;i++){
    float f=(float(i)+j)/10.;
    vec2 q=p/z*(1.-bl*f*(outw?-1.:1.));
    vec2 s=cuM(q/A+.5);
    float wgt=1.-f*.5;
    col+=(isA?TA(s).rgb:TB(s).rgb)*wgt;ws+=wgt;
  }
  col/=ws;
  col+=vec3(1.,.97,.94)*exp(-pow(abs((pr-.5)/.07),2.))*uP3*.7;
  return col*(1.+t2*.25);
}
@style {"id":"cu-whip","label":"Whip Pan","desc":"A fast camera whip: the old clip flies off sideways in a long smear and the new clip slides in from the other side.","events":[1,9,11,10,3],"weight":"medium","params":[["Direction",0,{"steps":["To the left","To the right","Up","Down"]}],["Blur",0.7],["Streaks",0.3]]}
vec3 cuWhipAt(vec2 uv,vec2 d,float s){
  vec2 q=uv+d*s;
  // inside the old clip while the shifted point is still within it, otherwise the new clip one screen further on
  bool inA=all(greaterThanEqual(q,vec2(0.)))&&all(lessThanEqual(q,vec2(1.)));
  return inA?TA(q).rgb:TB(clamp(q-d,0.,1.)).rgb;
}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  int dk=opt(uP0,4);
  vec2 d=-cuDir(dk);
  float s=ease3(pr);
  float v=pr<.5?12.*pr*pr:12.*(1.-pr)*(1.-pr);
  float spread=v*uP1*.12;
  vec3 col=vec3(0.);float ws=0.;
  float j=h21(uv*uRes+3.)-.5;
  for(int i=0;i<14;i++){
    float f=(float(i)+j)/13.-.5;
    float wgt=1.-abs(f)*1.2;
    col+=cuWhipAt(uv,d,s+f*spread)*wgt;ws+=wgt;
  }
  col/=ws;
  float lum=luma(col);
  col+=col*smoothstep(.3,.8,lum)*v*uP2*1.2;
  return col;
}
@style {"id":"cu-glitch","label":"Glitch Cut","desc":"The picture breaks into jumping data blocks, torn rows and split colour, and the new clip takes over block by block.","events":[10,3,2,15,6],"weight":"light","params":[["Block size",0.5],["Colour split",0.5],["Tear",0.5],["Jumps",4,{"ints":[4,16]}]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  float env=sin(pr*PI);
  float steps=irange(uP3,4.,16.);
  float sd=floor(pr*steps);
  vec2 bs=vec2(mix(.03,.22,uP0)*mix(.6,2.5,h11(sd+.2)),mix(.02,.1,uP0)*mix(.5,1.5,h11(sd+.9)));
  vec2 g=floor((uv+h22(vec2(sd,4.)))/bs);
  float hb=h21(g+sd*2.3);
  float k=smoothstep(.1,.9,pr);
  float useB=step(hb,k*1.1-.05+(h21(g*1.3)-.5)*.2);
  float row=floor(uv.y*mix(25.,70.,h11(sd+3.)));
  float tr=step(.8,h11(row+sd*7.))*env*uP2;
  vec2 off=vec2((h11(row*1.3+sd)-.5)*.09*tr,0.);
  off+=(h22(g+sd*1.9)-.5)*vec2(.08,.015)*env*step(.7,h21(g+sd));
  vec2 u2=clamp(uv+off,0.,1.);
  float cs=.012*env*uP1;
  vec3 a=vec3(TA(clamp(u2+vec2(cs,0.),0.,1.)).r,TA(u2).g,TA(clamp(u2-vec2(cs,0.),0.,1.)).b);
  vec3 b=vec3(TB(clamp(u2+vec2(cs,0.),0.,1.)).r,TB(u2).g,TB(clamp(u2-vec2(cs,0.),0.,1.)).b);
  vec3 col=mix(a,b,useB);
  float post=step(.85,h21(g+sd*5.))*env*uP1;
  col=mix(col,floor(col*5.)/5.,post);
  col+=vec3(.5,.85,1.)*tr*.1*step(.5,fract(uv.y*uRes.y*.5));
  return mix(pr<.5?TA(uv).rgb:TB(uv).rgb,col,smoothstep(0.,.08,pr)*smoothstep(1.,.92,pr));
}
@style {"id":"cu-push","label":"Push Slide","desc":"The new clip pushes the old one off screen with a clean eased slide, a light seam and a soft shadow between them.","events":[5,11,14,9,6],"weight":"light","params":[["Direction",0,{"steps":["To the left","To the right","Up","Down"]}],["Easing",0,{"steps":["Smooth","Snappy","Bounce"]}],["Seam light",0.4],["Motion blur",0.4]]}
vec3 cuPushAt(vec2 uv,vec2 d,float s){
  vec2 q=uv+d*s;
  bool inA=all(greaterThanEqual(q,vec2(0.)))&&all(lessThanEqual(q,vec2(1.)));
  return inA?TA(q).rgb:TB(cuM(q-d)).rgb;
}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  int dk=opt(uP0,4);vec2 d=-cuDir(dk);
  int ek=opt(uP1,3);
  float s;
  if(ek==0)s=ease3(pr);
  else if(ek==1){float x=pr;s=x<.5?16.*x*x*x*x*x:1.-pow(-2.*x+2.,5.)/2.;}
  else{float x=pr-1.;s=1.+2.70158*x*x*x+1.70158*x*x;}
  float v=1.-abs(pr*2.-1.);
  float spread=v*v*uP3*.06;
  vec3 col=vec3(0.);float ws=0.;
  for(int i=0;i<5;i++){
    float f=float(i)/4.-.5;
    col+=cuPushAt(uv,d,s+f*spread);ws+=1.;
  }
  col/=ws;
  // the seam: where the old clip's edge is now
  vec2 q=uv+d*s;
  float along=dot(q,d);
  float sd=d.x+d.y>0.?along-1.:along;
  float px=1.5/uRes.y;
  float fe=cuEdge(pr);
  float seam=exp(-abs(sd)/.0025)*.8+exp(-abs(sd)/.02)*.2;
  float shadow=exp(-max(-sd,0.)/.05)*step(sd,0.)*.4;
  col*=1.-shadow*fe*uP2*1.5;
  col+=vec3(1.,.97,.93)*seam*uP2*fe;
  return col;
}
@style {"id":"cu-spin","label":"Spin Cut","desc":"The old clip spins away in a whirl of rotational blur and the new clip spins in out of it and settles square.","events":[3,2,9,17,10],"weight":"medium","params":[["Turns",0.4],["Zoom",0.5],["Blur",0.6],["Direction",0,{"steps":["Clockwise","Anticlockwise"]}]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec2 A=aspect();vec2 p=(uv-.5)*A;
  float T=mix(.25,2.,uP0)*TAU*(opt(uP3,2)==0?-1.:1.);
  float e=ease3(pr);
  bool isA=pr<.5;
  float ang=isA?e*T:(e-1.)*T;
  float sn=sin(pr*PI);float zm=1.+sn*sn*mix(.2,1.6,uP1);
  float v=1.-abs(pr*2.-1.);
  float spread=v*v*uP2*.5;
  vec3 col=vec3(0.);float ws=0.;
  float j=h21(uv*uRes+7.)-.5;
  for(int i=0;i<10;i++){
    float f=(float(i)+j)/9.-.5;
    vec2 q=rot(ang+f*spread)*p/zm;
    vec2 s=cuM(q/A+.5);
    float wgt=1.-abs(f);
    col+=(isA?TA(s).rgb:TB(s).rgb)*wgt;ws+=wgt;
  }
  col/=ws;
  return col*(1.+v*v*.2);
}
@style {"id":"cu-luma","label":"Luma Cut","desc":"The new clip cuts in through the light of the picture, brightest or darkest parts first, with a fine glowing line on the key edge.","events":[1,11,3,16,19],"weight":"light","params":[["Order",0,{"steps":["Bright first","Dark first"]}],["Key from",0,{"steps":["Old clip","New clip"]}],["Softness",0.15],["Edge glow",0.5],["Colour",0.55]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  vec3 a=TA(uv).rgb,b=TB(uv).rgb;
  vec3 kc=opt(uP1,2)==0?TAl(uv,1.).rgb:TBl(uv,1.).rgb;
  float k=luma(kc);
  if(opt(uP0,2)==0)k=1.-k;
  k=clamp(k,0.,1.);
  float s=mix(.01,.3,uP2);
  float x=pr*(1.+s)-k;
  float m=clamp(x/s,0.,1.);
  vec3 col=mix(a,b,m);
  float line=exp(-abs(x-s*.5)/(s*.25+.004))*(1.-step(1.,m))*step(0.,x)+exp(-abs(x)/.01)*.5;
  col+=mix(vec3(1.),hsv(uP4,.65,1.),.6)*line*uP3*cuEdge(pr)*.8;
  return col;
}
@style {"id":"cu-stripes","label":"Stripes Cut","desc":"Bands of the new clip slide in from alternate sides, pushing the old picture out stripe by stripe with a bright leading edge.","events":[9,11,1,5,14],"weight":"light","params":[["Stripes",3,{"ints":[3,16]}],["Direction",0,{"steps":["Horizontal bands","Vertical bands"]}],["Stagger",0.6],["Edge light",0.4]]}
vec3 fx(vec2 uv){
  float pr=prog();if(pr<=0.)return TA(uv).rgb;if(pr>=1.)return TB(uv).rgb;
  bool vert=opt(uP1,2)==1;
  float n=irange(uP0,3.,16.);
  float a=vert?uv.x:uv.y;float x=vert?uv.y:uv.x;
  float k=floor(a*n);
  float st=uP2;
  float e=ease3(clamp(pr*(1.+st)-st*k/max(n-1.,1.),0.,1.));
  bool fromLow=mod(k,2.)<.5;
  float xx=fromLow?x:1.-x;
  vec3 col;float sd;
  if(xx<e){float bx=xx+1.-e;bx=fromLow?bx:1.-bx;col=vert?TB(vec2(uv.x,bx)).rgb:TB(vec2(bx,uv.y)).rgb;}
  else{float ax=xx-e;ax=fromLow?ax:1.-ax;col=vert?TA(vec2(uv.x,ax)).rgb:TA(vec2(ax,uv.y)).rgb;}
  sd=xx-e;
  float fe=cuEdge(pr)*step(.001,e)*step(e,.999);
  col+=vec3(1.,.97,.92)*(exp(-abs(sd)/.003)*.9+exp(-max(-sd,0.)/.04)*step(sd,0.)*.2)*uP3*fe;
  // thin dark gaps between the bands while they move
  float g=abs(fract(a*n)-.5);
  col*=1.-smoothstep(.49,.5,g)*.6*fe;
  return col;
}
