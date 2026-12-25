// The sound of the broom, assets/sounds/sweep.wav: node tools/make_broom.mjs
// Hundreds of bristles rubbing together, soft: no knock, no separate scratch, almost nothing high.
import fs from'fs';const R=48000,PI=Math.PI;let sd=-1473517561;const rnd=()=>{sd|=0;sd=sd+0x6D2B79F5|0;let t=Math.imul(sd^sd>>>15,1|sd);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296},E=s=>new Float64Array(Math.round(s*R));
const bq=(x,k,f,q=.7)=>{const w=2*PI*f/R,c=Math.cos(w),a=Math.sin(w)/2/q,b=k=='low'?[(1-c)/2,1-c,(1-c)/2]:k=='high'?[(1+c)/2,-1-c,(1+c)/2]:[a,0,-a],A=1+a,y=new Float64Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b[0]*x[i]+b[1]*x1+b[2]*x2+2*c*y1-(1-a)*y2)/A;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v}return y};
const wav=(x,f)=>{const b=Buffer.alloc(44+x.length*2);b.write('RIFF');b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);x.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));fs.writeFileSync(f,b)};
const lin=(pts,t)=>{for(let i=1;i<pts.length;i++)if(t<=pts[i][0]){const[a,b]=[pts[i-1],pts[i]];return b[1]===a[1]?a[1]:a[1]+(b[1]-a[1])*(t-a[0])/(b[0]-a[0])}return pts.at(-1)[1]};
// One stroke. The faster the broom, the louder and the airier: the high part follows the speed more than the low one.
const MIX=[[450,.45,1],[850,.9,1.1],[1400,1,1.3],[2100,.5,1.6]];  // [Hz, how much, how it follows the speed]
const brush=(o,at,len,g)=>{const n=Math.round(len*R),s=Math.round(at*R),src=new Float64Array(n);
 for(let i=0;i<n;i++)src[i]=(rnd()*2-1)*(rnd()<.02?2.6:1);
 const speed=u=>lin([[0,0],[.3,.45],[.62,1],[.75,.95],[1,0]],u);
 for(const[f,k,p]of MIX){const z=bq(src,'band',f,.55);let e=0;for(const v of z)e+=v*v;e=Math.sqrt(e/n);let v=0;for(let i=0;i<n&&s+i<o.length;i++){v+=(speed(i/n)-v)*.0008;o[s+i]+=z[i]/e*k*Math.max(0,v)**p*g}}};
const rms=x=>{const w=Math.round(.06*R);let e=0,m=0;for(let i=0;i<x.length;i++){e+=x[i]**2;if(i>=w)e-=x[i-w]**2;m=Math.max(m,e/w)}return Math.sqrt(m)};
const LEVEL=-30;  // dB. The game plays effects 10 dB lower
// two quick strokes, then a long one: [when, how long, how strong]
const STROKES=[[.005,.32,.85],[.4,.34,.9],[.82,.6,1]];
const last=STROKES.at(-1),o=E(last[0]+last[1]+.08);STROKES.forEach(s=>brush(o,...s));
const z=bq(bq(bq(o,'low',2600),'low',3000),'high',110),q=Math.round(.03*R);for(let i=0;i<q;i++)z[z.length-1-i]*=i/q;
const g=10**(LEVEL/20)/rms(z);wav(z.map(v=>v*g),process.argv[2]||new URL('../assets/sounds/sweep.wav',import.meta.url));
