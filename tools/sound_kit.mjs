export const R=48000,TAU=Math.PI*2;
let seed=11;export const reseed=n=>seed=n;
export const rnd=()=>((seed=(seed*1103515245+12345)%2147483648)/2147483648);
export const rng=(a,b)=>a+rnd()*(b-a);
export const E=s=>new Float32Array(Math.max(1,Math.round(s*R)));
export const noise=s=>E(s).map(()=>rnd()*2-1);
export const env=(b,f)=>{for(let i=0;i<b.length;i++)b[i]*=f(i/R);return b};
export function bq(x,kind,hz,q=.707,db=0){const w=TAU*Math.min(hz,R*.46)/R,c=Math.cos(w),al=Math.sin(w)/(2*q),A=10**(db/40);let b0,b1,b2,a0=1+al,a1=-2*c,a2=1-al;
 if(kind=='low'){b0=b2=(1-c)/2;b1=1-c}else if(kind=='high'){b0=b2=(1+c)/2;b1=-1-c}else if(kind=='band'){b0=al;b1=0;b2=-al}else{b0=1+al*A;b1=-2*c;b2=1-al*A;a0=1+al/A;a2=1-al/A}
 const y=new Float32Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b0*x[i]+b1*x1+b2*x2-a1*y1-a2*y2)/a0;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v}return y}
export const mix=(o,x,g=1,at=0)=>{const f=Math.round(at*R);for(let i=Math.max(0,-f);i<x.length&&f+i<o.length;i++)o[f+i]+=x[i]*g;return o};
export const peak=x=>{let p=0;for(const v of x)p=Math.max(p,Math.abs(v));return p};
export const norm=(x,g=1)=>{const p=peak(x)||1;for(let i=0;i<x.length;i++)x[i]*=g/p;return x};
export const fade=(x,s)=>{const n=Math.min(x.length,Math.round(s*R));for(let i=0;i<n;i++)x[x.length-1-i]*=i/n;return x};
export const N=n=>{const[,l,s,o]=n.match(/([A-G])([#b]?)(\d)/);return 440*2**(({C:0,D:2,E:4,F:5,G:7,A:9,B:11}[l]+({'#':1,b:-1}[s]||0)-9+(o-4)*12)/12)};
// --- instruments: each gives a mono buffer about 1 at its loudest ---
function string(hz,len,{bright=3500,t60=2,pos=.13,seedless}={}){const D=R/hz-.5,n=Math.floor(D-.2),fr=D-n,ap=(1-fr)/(1+fr),line=new Float32Array(n);
 let ex=bq(noise((n+8)/R),'low',bright).slice(0,n);const k=Math.max(1,Math.round(n*pos));for(let i=0;i<n;i++)line[i]=ex[i]-ex[(i+n-k)%n];
 const g=10**(-3/(hz*t60)),o=E(len);let p=0,last=0,ax=0,ay=0;for(let i=0;i<o.length;i++){const a=line[p];o[i]=a;const f=g*(.5*a+.5*last);last=a;const y=ap*f+ax-ap*ay;ax=f;ay=y;line[p]=y;p=(p+1)%n}return o}
const body=(x,list)=>{for(const[h,q,d]of list)x=bq(x,'peak',h,q,d);return x};
const memo=new Map(),M=(k,f)=>{if(!memo.has(k))memo.set(k,f());return memo.get(k)};
export const guitar=(hz,len,o={})=>M('g'+[hz|0,len.toFixed(2),o.bright],()=>{let x=string(hz,len+.05,{bright:o.bright||3200,t60:o.t60||1.6,pos:.16});x=body(x,[[115,1.5,5],[230,1.6,5],[420,1.2,3],[2600,.9,2]]);return norm(fade(bq(x,'high',75),.05))});
export const ubass=(hz,len)=>M('b'+[hz|0,len.toFixed(2)],()=>{const x=string(hz,len+.08,{bright:700,t60:1.5,pos:.25});norm(x);mix(x,env(E(len+.08),()=>1).map((_,i)=>Math.sin(TAU*hz*i/R)*Math.min(1,i/R/.008)*Math.exp(-i/R/.45)),.55);const t=noise(.03);mix(x,env(bq(t,'low',900),t=>Math.exp(-t/.006)),.35);return norm(fade(bq(x,'low',1600),.07))});
export const ebass=(hz,len)=>M('eb'+[hz|0,len.toFixed(2)],()=>{const x=norm(string(hz,len+.05,{bright:2200,t60:2.2,pos:.2}));mix(x,E(len+.05).map((_,i)=>Math.sin(TAU*hz*i/R)*Math.min(1,i/R/.005)*Math.exp(-i/R/.8)),.7);return norm(fade(bq(x,'low',2400),.04))});
export const pizz=(hz,len=.5)=>M('p'+[hz|0,len],()=>{const o=E(len);for(let k=0;k<4;k++){const x=norm(string(hz*(1+rng(-.0025,.0025)),len,{bright:1900,t60:hz<200?.7:.42,pos:.2}));mix(o,x,.5,rng(0,.01))}return norm(fade(body(o,[[280,1.2,4],[520,1.2,3]]),.08))});
function add(hz,len,at,rel,h,{vib=0,vr=5.4,scoop=0,vibin=.16}={}){const o=E(len+rel);let ph=0;const H=h.length;for(let i=0;i<o.length;i++){const t=i/R;const v=vib*Math.sin(TAU*vr*t)*Math.min(1,Math.max(0,(t-vibin)/.2));ph+=TAU*hz*(1+v-scoop*Math.exp(-t/.025))/R;const e=Math.min(1,t/at)*(t>len?Math.max(0,1-(t-len)/rel):1);const s=e*e*(3-2*e);let y=0;for(let k=0;k<H;k++)if(h[k]&&hz*(k+1)<R*.42)y+=h[k]*(e<1?e**(k*.35):1)*Math.sin(ph*(k+1));o[i]=y*s}return o}
export const clar=(hz,len)=>M('c'+[hz|0,len.toFixed(2)],()=>{const lo=hz<420;const x=add(hz,len,.028,.06,lo?[1,.04,.62,.05,.34,.06,.2,.05,.1,.03,.05]:[1,.12,.34,.09,.14,.05,.05,.03],{vib:.0035,scoop:.018});mix(x,env(bq(noise(len),'band',hz*2.2,1),t=>Math.min(1,t/.02)*(.35+.65*Math.exp(-t/.03))),.045);return norm(x)});
export const flute=(hz,len)=>M('f'+[hz|0,len.toFixed(2)],()=>{const x=add(hz,len,.05,.1,[1,.28,.12,.04,.015],{vib:.005,vr:5});mix(x,env(bq(noise(len),'band',hz*2,.8),t=>Math.min(1,t/.02)*Math.min(1,(len-t)/.05)*(.6+Math.exp(-t/.03))),.09);return norm(x)});
export const brass=(hz,len,v=1)=>M('br'+[hz|0,len.toFixed(2),v],()=>{const o=E(len+.07);for(const d of[.9972,1,1.0031]){let p=rng(0,6);for(let i=0;i<o.length;i++){const t=i/R;p+=TAU*hz*d*(1-.012*Math.exp(-t/.02))/R;const e=Math.min(1,t/.022)*(t>len?Math.max(0,1-(t-len)/.07):1);const b=(.5+.5*Math.exp(-t/.12))*e*v;let y=0;for(let k=1;k<16&&hz*k<12000;k++)y+=Math.sin(p*k)/k**.75*Math.exp(-k*hz/(900+4200*b));o[i]+=y*e}}return norm(o)});
export const strs=(hz,len)=>M('st'+[hz|0,len.toFixed(2)],()=>{const o=E(len+.18);for(const d of[.9955,.9982,1.0012,1.0046]){let p=rng(0,6),r=rng(4.8,6);for(let i=0;i<o.length;i++){const t=i/R;p+=TAU*hz*d*(1+.003*Math.sin(TAU*r*t))/R;const e=Math.min(1,t/.07)*(t>len?Math.max(0,1-(t-len)/.18):1);let y=0;for(let k=1;k<12&&hz*k<9000;k++)y+=Math.sin(p*k)/k*Math.exp(-k*hz/3800);o[i]+=y*e}}return norm(o)});
export const rhodes=(hz,len)=>M('r'+[hz|0,len.toFixed(2)],()=>norm(E(len+.15).map((_,i)=>{const t=i/R,e=Math.min(1,t/.002)*Math.exp(-t/1.1)*(t>len?Math.max(0,1-(t-len)/.15):1);return e*(Math.sin(TAU*hz*t+(1.1*Math.exp(-t/.35)+.25)*Math.sin(TAU*hz*t))+.16*Math.exp(-t/.05)*Math.sin(TAU*hz*14*t))*(1+.12*Math.sin(TAU*4.6*t))})));
export const vibes=(hz,len=1.6)=>M('v'+[hz|0,len],()=>norm(fade(E(len).map((_,i)=>{const t=i/R;return Math.min(1,t/.0015)*(Math.sin(TAU*hz*t)*Math.exp(-t/.8)*(1+.22*Math.sin(TAU*5.2*t))+.22*Math.sin(TAU*hz*4*t)*Math.exp(-t/.16)+.06*Math.sin(TAU*hz*9.9*t)*Math.exp(-t/.03))}),.2)));
export const xylo=(hz)=>M('x'+(hz|0),()=>norm(E(.5).map((_,i)=>{const t=i/R;return Math.min(1,t/.0008)*(Math.sin(TAU*hz*t)*Math.exp(-t/.09)+.35*Math.sin(TAU*hz*3*t)*Math.exp(-t/.035)+.1*Math.sin(TAU*hz*6.1*t)*Math.exp(-t/.012))})));
export const organ=(hz,len)=>M('o'+[hz|0,len.toFixed(2)],()=>{const o=E(len+.03);for(let i=0;i<o.length;i++){const t=i/R,l=Math.sin(TAU*6.6*t),e=Math.min(1,t/.006)*(t>len?Math.max(0,1-(t-len)/.03):1);const p=TAU*hz*t+.09*l*Math.min(4,hz/400);o[i]=e*(1+.13*l)*(.55*Math.sin(p*.5)+Math.sin(p)+.7*Math.sin(p*1.5)+.55*Math.sin(p*2)+.22*Math.sin(p*3)+.2*Math.sin(p*4)+.5*Math.exp(-t/.05)*Math.sin(p*3))}return norm(o)});
// drums
export const kick=()=>M('kick',()=>{let p=0;const o=E(.35).map((_,i)=>{const t=i/R;p+=TAU*(50+95*Math.exp(-t/.022))/R;return Math.sin(p)*Math.exp(-t/.11)});mix(o,env(bq(noise(.02),'low',3500),t=>Math.exp(-t/.003)),.35);return norm(o)});
export const snare=(k=0)=>M('sn'+k,()=>{const o=E(.28).map((_,i)=>{const t=i/R;return .5*Math.sin(TAU*195*t)*Math.exp(-t/.045)+.25*Math.sin(TAU*330*t)*Math.exp(-t/.03)});mix(o,env(bq(bq(noise(.28),'high',900),'peak',3800,.8,5),t=>Math.exp(-t/.065)),.55);return norm(fade(o,.03))});
export const brush=(k=0)=>M('bh'+k,()=>norm(env(bq(bq(noise(.2),'high',1500),'low',7500),t=>Math.min(1,t/.012)*Math.exp(-t/.045))));
export const hat=(k=0,open=0)=>M('h'+k+open,()=>{const o=E(open?.4:.09);for(const h of[3230,4170,5430,6790,8120,9870])for(let i=0;i<o.length;i++)o[i]+=.12*Math.sign(Math.sin(TAU*h*i/R));mix(o,noise(open?.4:.09),.7);return norm(fade(env(bq(o,'high',7200),t=>Math.exp(-t/(open?.12:.022))),.02))});
export const ride=(k=0)=>M('ri'+k,()=>{const o=E(1);for(const h of[2090,2970,3790,4610,5870,7330,9050])mix(o,E(1).map((_,i)=>Math.sin(TAU*h*(1+k*.001)*i/R+h)*Math.exp(-i/R/.3)),.12);mix(o,env(bq(noise(1),'high',6000),t=>.4*Math.exp(-t/.012)+.12*Math.exp(-t/.25)));return norm(fade(o,.1))});
export const crash=()=>M('cr',()=>{const o=env(bq(noise(2.6),'high',2800),t=>Math.min(1,t/.003)*(.7*Math.exp(-t/.18)+.5*Math.exp(-t/.8)));for(const h of[1370,2130,3310,4470,5930])mix(o,E(2.6).map((_,i)=>Math.sin(TAU*h*i/R)*Math.exp(-i/R/.6)),.05);return norm(fade(o,.3))});
export const rim=()=>M('rim',()=>norm(E(.12).map((_,i)=>{const t=i/R;return Math.sin(TAU*1720*t)*Math.exp(-t/.009)+.6*Math.sin(TAU*510*t)*Math.exp(-t/.014)})));
export const shaker=(k=0)=>M('sh'+k,()=>norm(env(bq(noise(.12),'band',7000,.8),t=>Math.min(1,t/.02)*Math.exp(-t/.028))));
export const timp=hz=>M('ti'+(hz|0),()=>norm(E(1).map((_,i)=>{const t=i/R;return Math.min(1,t/.002)*(Math.sin(TAU*hz*t*(1+.04*Math.exp(-t/.03)))*Math.exp(-t/.35)+.4*Math.sin(TAU*hz*1.5*t)*Math.exp(-t/.2)+.2*Math.sin(TAU*hz*2*t)*Math.exp(-t/.12))})));
export const chick=(k=0)=>M('ck'+k,()=>norm(env(bq(bq(noise(.06),'band',2400,.9),'high',900),t=>Math.min(1,t/.002)*Math.exp(-t/.012))));
// --- a stereo mix with a room ---
export class Desk{constructor(len){this.L=E(len);this.Rr=E(len);this.S=E(len)}
 put(at,x,g=1,pan=0,wet=.15){const f=Math.round(at*R),l=g*Math.cos((pan+1)*Math.PI/4)*1.2,r=g*Math.sin((pan+1)*Math.PI/4)*1.2,s=g*wet;for(let i=Math.max(0,-f);i<x.length&&f+i<this.L.length;i++){const v=x[i];this.L[f+i]+=v*l;this.Rr[f+i]+=v*r;this.S[f+i]+=v*s}}
 cut(at,s=.03){const a=Math.round(at*R),n=Math.round(s*R);for(const b of[this.L,this.Rr,this.S])for(let i=a;i<b.length;i++)b[i]*=Math.max(0,1-(i-a)/n)}
 room(size=.8,g=1){const send=bq(bq(this.S,'high',220),'low',7000);const run=off=>{const o=new Float32Array(send.length);for(const c of[1557,1617,1491,1422,1277,1356,1188,1116]){const n=Math.round((c*1.09+off)*1),l=new Float32Array(n);let q=0;for(let i=0;i<o.length;i++){const y=l[i%n];q=y*.75+q*.25;l[i%n]=send[i]+q*size;o[i]+=y*.125}}let x=o;for(const a of[225,556,441,341]){const n=a+off,l=new Float32Array(n),y=new Float32Array(x.length);for(let i=0;i<x.length;i++){const b=l[i%n];y[i]=b-x[i];l[i%n]=x[i]+b*.5}x=y}return x};
  mix(this.L,run(0),g);mix(this.Rr,run(23),g);return this}}
