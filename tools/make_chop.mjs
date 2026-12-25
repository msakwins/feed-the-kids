// The sound of cutting, assets/sounds/chop_*.wav: one chop of a knife on a wooden board, node tools/make_chop.mjs
// Wood swallows sound: the higher a note, the sooner it dies, and nothing rings. Its balance is that of real ones.
import fs from'fs';const R=48000,PI=Math.PI;let sd=7;const rnd=()=>{sd|=0;sd=sd+0x6D2B79F5|0;let t=Math.imul(sd^sd>>>15,1|sd);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296},rng=(a,b)=>a+(b-a)*rnd(),E=s=>new Float64Array(Math.round(s*R));
const bq=(x,k,f,q=.7)=>{const w=2*PI*f/R,c=Math.cos(w),a=Math.sin(w)/2/q,b=k=='low'?[(1-c)/2,1-c,(1-c)/2]:k=='high'?[(1+c)/2,-1-c,(1+c)/2]:[a,0,-a],A=1+a,y=new Float64Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b[0]*x[i]+b[1]*x1+b[2]*x2+2*c*y1-(1-a)*y2)/A;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v}return y};
const pk=x=>x.reduce((m,v)=>Math.max(m,Math.abs(v)),1e-9);
const wav=(x,f)=>{const b=Buffer.alloc(44+x.length*2);b.write('RIFF');b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);x.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));fs.writeFileSync(f,b)};
// the board: [Hz, how much]. How long each lasts comes from the wood: LOSS
const BOARD=[[190,.42],[330,.2],[470,.3],[610,.55],[790,.85],[1010,1],[1290,.85],[1700,.5]],LOSS=.1;
const chop=(up=1)=>{const o=E(.18),n=o.length;
 for(const[f,a]of BOARD){const h=f*up*rng(.98,1.02),d=1/(PI*h*LOSS),w=2*PI*h/R,s=BOARD.findIndex(x=>x[0]==f)%2?-1:1;for(let i=0;i<n;i++){const t=i/R;o[i]+=s*a*Math.sin(w*i)*Math.min(1,t/.0006)*Math.exp(-t/d)}}
 // the edge of the knife that bites the fibres, and the little air around, both dull
 const b=E(.18),r=E(.18);for(let i=0;i<n;i++){const t=i/R;b[i]=(rnd()*2-1)*Math.min(1,t/.0004)*Math.exp(-t/.0035);r[i]=(rnd()*2-1)*Math.min(1,t/.006)*Math.exp(-t/.022)}
 const c=bq(bq(b,'band',1350*up,.6),'low',2700),e=bq(bq(r,'band',420,.6),'low',900),m=pk(o),k=pk(c),l=pk(e);for(let i=0;i<n;i++)o[i]=o[i]/m+c[i]/k*.6+e[i]/l*.05;
 const z=bq(bq(o,'low',3200),'high',110),q=Math.round(.04*R);for(let i=0;i<q;i++)z[n-1-i]*=i/q;const g=.2/pk(z);return z.map(v=>v*g)};
const ups=[1,1.05,.97,1.03,.95,1.02];ups.forEach((u,i)=>wav(chop(u),new URL(`../assets/sounds/chop_${i+1}.wav`,import.meta.url)));
