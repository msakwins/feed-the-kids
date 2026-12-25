// The trolley's wheels on the mosaic floor: assets/sounds/roll.wav, node tools/make_trolley.mjs
// A soft low roll, the grain of the floor, and a round double bump when it crosses a tile. It loops.
import fs from'fs';const R=48000,TAU=2*Math.PI,LEN=2.4,N=Math.round(LEN*R);
let sd=5;const rnd=()=>(sd=(sd*1103515245+12345)%2147483648)/2147483648,rng=(a,b)=>a+rnd()*(b-a);
const rms=x=>Math.sqrt(x.reduce((s,v)=>s+v*v,0)/x.length);
// one tiny knock. body: what rings [Hz, how strong, seconds]; push: seconds it pushes (long = rubber)
const knock=(o,at,g,body,push)=>{const n=Math.round(.16*R),s=Math.round(at*R);for(const[f,a,d]of body){const w=TAU*f*rng(.98,1.02)/R,k=g*a*Math.exp(-((f*push)**2)*2);for(let i=0;i<n;i++)o[(s+i)%N]+=k*Math.sin(w*i)*Math.min(1,i/R/push/1.5)*Math.exp(-i/R/d)}};
// the roll itself, as loud from start to end. curve: [Hz, how strong] points; it closes on itself
const smooth=curve=>{const o=new Float64Array(N),at=f=>{let i=0;while(i<curve.length-2&&curve[i+1][0]<f)i++;const[x,p]=curve[i],[y,q]=curve[i+1];return p+(q-p)*Math.max(0,Math.min(1,(f-x)/(y-x)))};
 for(let k=Math.ceil(curve[0][0]*LEN);k<curve.at(-1)[0]*LEN;k++){const w=TAU*k/N,c=2*Math.cos(w),g=at(k/LEN),ph=rnd()*TAU;let y1=g*Math.sin(ph-w),y2=g*Math.sin(ph-2*w);for(let i=0;i<N;i++){const y=c*y1-y2;o[i]+=y;y2=y1;y1=y}}
 const W=Math.round(.04*R);for(let r=0;r<2;r++){let e=0;const m=new Float64Array(N);for(let i=-W;i<W;i++)e+=o[(i+N)%N]**2;for(let i=0;i<N;i++){m[i]=Math.sqrt(e/W/2);e+=o[(i+W)%N]**2-o[(i-W+N)%N]**2}for(let i=0;i<N;i++)o[i]/=m[i]}return o};
// the floor under the wheel: very many tiny knocks, never at the same pace nor as strong
const floor=(many,body,push,uneven=.6)=>{const o=new Float64Array(N),n=Math.round(many*LEN);for(let i=0;i<n;i++)knock(o,(i+rng(-.9,.9)+2)/n*LEN,1-uneven+uneven*2*rnd()**2,body.map(([f,a,d])=>[f*rng(.8,1.25),a,d]),push);const r=rms(o);return o.map(v=>v/r)};
// front wheels, then back wheels
const bumps=(o,many,g,body,push=.0014)=>{for(let i=0;i<many;i++){const t=(i+.3)/many*LEN;knock(o,t,g,body,push);knock(o,t+.13,g*.65,body.map(([f,a,d])=>[f*1.08,a,d]),push)}return o};
const DEEP=[[100,0],[160,.9],[240,1],[340,.4],[560,0]];
const SOFT=[[200,1,.012],[320,.7,.009],[480,.3,.006]];
const BUMP=[[185,1,.065],[285,.5,.04]];
const low=smooth(DEEP),grain=floor(130,SOFT,.0012);
const roll=bumps(low.map((v,i)=>v*.45+grain[i]*.5),5,2.6,BUMP,.0024);
const lp=(x,hz)=>{const a=1-Math.exp(-TAU*hz/R);let y=0;for(let r=0;r<2;r++)for(let i=0;i<x.length;i++){y+=a*(x[i]-y);if(r)x[i]=y}return x};
const wav=(x,f)=>{const b=Buffer.alloc(44+x.length*2);b.write('RIFF');b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);for(let i=0;i<x.length;i++)b.writeInt16LE(Math.round(x[i]*32767),44+i*2);fs.writeFileSync(f,b)};
const LEVEL=-36; // dB. The game plays effects 10 dB lower
const x=lp(Float32Array.from(roll),2600),g=10**(LEVEL/20)/rms(x);
wav(x.map(v=>v*g),new URL('../assets/sounds/roll.wav',import.meta.url));
