// The sounds made with sound_kit.mjs, after those of make_sounds.mjs: assets/sounds/*.wav
//   node tools/make_more_sounds.mjs
import fs from 'node:fs';
import * as Kit from './sound_kit.mjs';
const { R, TAU, E, rng, rnd, noise, bq, env, mix, norm, fade, N } = Kit;
const OUT = new URL('../assets/sounds/', import.meta.url);

// --- tools ---
const nz=(o,at,len,kind,hz,q,g,dec,att=.002)=>mix(o,env(bq(noise(len),kind,hz,q),t=>Math.min(1,t/att)*Math.exp(-Math.max(0,t-att)/dec)),g,at);
const sl=(o,at,len,a,b,g,dec=len/3,h=0,att=.003)=>{let p=0;const n=Math.round(len*R),f=Math.round(at*R);for(let i=0;i<n&&f+i<o.length;i++){const t=i/R,u=t/len;p+=TAU*a*(b/a)**u/R;o[f+i]+=(Math.sin(p)+h*Math.sin(2*p)+h*.5*Math.sin(3*p))*g*Math.min(1,t/att,(len-t)/.01)*Math.exp(-t/dec)}};
const md=(o,at,hz,parts,g=1,dk=1)=>{for(const[r,a,d]of parts){const f=hz*r*rng(.994,1.006);if(f>R*.44)continue;const n=Math.round(Math.min(d*dk*6,4)*R),s=Math.round(at*R),ph=rng(0,.6);for(let i=0;i<n&&s+i<o.length;i++){const t=i/R;o[s+i]+=a*g*Math.sin(TAU*f*t+ph)*Math.min(1,t/.0006)*Math.exp(-t/(d*dk))}}};
const CHINA=[[1,.7,.1],[1.47,.45,.08],[2.09,.5,.075],[2.83,.35,.055],[3.71,.28,.04],[4.6,.18,.03],[5.9,.1,.02]],GLASS=[[1,.8,.28],[1.02,.3,.24],[2.32,.45,.2],[4.25,.25,.12],[6.63,.12,.07]],
 STEEL=[[1,.6,.16],[1.34,.4,.14],[1.93,.5,.13],[2.61,.4,.1],[3.42,.35,.08],[4.47,.25,.06],[6.1,.18,.04],[8.2,.1,.025]],SHEET=[[1,.8,.14],[1.61,.6,.1],[2.27,.55,.1],[2.9,.4,.08],[3.88,.4,.06],[5.3,.3,.04],[7.1,.2,.03]],
 WOOD=[[1,1,.032],[2.42,.45,.018],[4.1,.25,.01],[6.3,.12,.006]],BOARD=[[1,1,.045],[1.8,.5,.03],[2.9,.35,.018],[4.4,.2,.01]],PLAST=[[1,1,.028],[1.7,.55,.02],[2.8,.4,.014],[4.3,.22,.008]],BELL=[[.5,.25,.9],[1,.8,.8],[1.19,.3,.6],[1.5,.25,.5],[2,.5,.45],[2.74,.25,.3],[3.8,.18,.18],[5.4,.1,.08]],
 DESK=[[1,.9,.55],[2.01,.3,.4],[2.98,.45,.25],[5.43,.25,.13],[8.9,.12,.05]];
const tap=(o,at,g,hz=4000,d=.0025)=>nz(o,at,.02,'low',hz,.7,g,d,.0004);
const thump=(o,at,hz,g,d=.05)=>{sl(o,at,d*5,hz*1.6,hz,g,d);nz(o,at,d*2,'low',hz*5,.7,g*.5,d*.35,.001)};
const drop=(o,at,f,g)=>{const d=Math.min(.06,14/f);sl(o,at,d*5,f,f*rng(1.15,1.5),g,d,0,.0015)};
const room=(o,g=.16,size=.62)=>{const src=bq(bq(o,'high',180),'low',5200);for(const[d,a]of[[.0067,.5],[.0113,.42],[.0171,.36],[.0237,.28],[.0311,.2]])mix(o,src,g*a*1.6,d);const w=new Float32Array(o.length);for(const c of[1116,1277,1422,1617]){const l=new Float32Array(c);let q=0;for(let i=0;i<o.length;i++){const y=l[i%c];q=y*.65+q*.35;l[i%c]=src[i]+q*size;w[i]+=y*.25}}mix(o,w,g*1.5);return o};
const loop=(s,f)=>{const x=.5,l=f(s+x),o=E(s),n=Math.round(x*R);for(let i=0;i<o.length;i++){const u=Math.min(1,i/n);o[i]=l[i]*Math.sqrt(u)+(i<n?l[o.length+i]*Math.sqrt(1-u):0)}return o};
const grains=(o,rate,lo,hi,g,dlo,dhi,pow=3)=>{const s=o.length/R;for(let i=0;i<rate*s;i++){const at=rng(0,s-.03),hz=lo*(hi/lo)**rnd(),d=rng(dlo,dhi);nz(o,at,Math.min(.03,d*6),'band',hz,rng(1,4),g*(.06+rnd()**pow),d,.0003)}return o};
const slow=(s,a,b,n=5)=>{const c=Array.from({length:n},()=>[Math.round(rng(1,9))/s,rng(0,6)]);return t=>{let y=0;for(const[f,p]of c)y+=Math.sin(TAU*f*t+p);return a+b*y/n}};
const mar=[[1,.9,.22],[3.93,.22,.05],[9.4,.06,.012]],kal=[[1,1,.3],[5.4,.12,.03],[2,.12,.12]];
const pop=(o,at,f,g=1)=>{sl(o,at,.06,f*.55,f*1.25,g,.022);};
const say=(o,at,len,f0,f1,g,F=[700,1200,2600],breath=.1)=>{const n=E(len);let p=0;for(let i=0;i<n.length;i++){const u=i/n.length,t=i/R;p+=(f0+(f1-f0)*u)*(1+.012*Math.sin(TAU*6*t))/R;const x=p%1;n[i]=(x<.45?Math.sin(Math.PI*x/.45)**2:0)-.25+(rnd()*2-1)*breath}
 const v=E(len);F.forEach((f,i)=>mix(v,bq(n,'band',f,7),[1,.6,.25][i]));mix(v,bq(n,'low',f0*1.4),.35);env(v,t=>Math.min(1,t/.02,Math.max(0,(len-t)/.06)));mix(o,norm(v),g,at)};


/** Soft soles on tiles: the heel, then the sole that rolls down. */
const step=(o,k)=>{const f=rng(.92,1.08);thump(o,.002,78*f,.8,.02);nz(o,0,.09,'low',430*f,.6,1,.014,.004);nz(o,.045+.01*rnd(),.12,'low',900*f,.5,.2,.02,.014);nz(o,.01,.05,'band',2100*f,.8,.02,.01,.004)};

// --- Files ---

/** How loud the loudest 50 ms are, with little weight for what is very low. */
function loudness(x) {
  let low = 0, most = 0;
  const y = x.map((v) => { low += (v - low) * 0.02; return v - low; });
  const n = 2400;
  for (let s = 0; s + 600 < y.length; s += 600) {
    let e = 0;
    for (let i = s; i < s + n && i < y.length; i++) e += y[i] * y[i];
    most = Math.max(most, e / n);
  }
  return Math.sqrt(most);
}

/** Brings a sound to a loudness in decibels; what sticks out is rounded off. */
function level(x, db) {
  for (let k = 0; k < 4; k++) {
    const g = 10 ** (db / 20) / loudness(x);
    for (let i = 0; i < x.length; i++) {
      const v = x[i] * g, a = Math.abs(v);
      x[i] = a < 0.35 ? v : Math.sign(v) * (0.35 + 0.4 * Math.tanh((a - 0.35) / 0.4));
    }
  }
  return x;
}

function save(name, x, db) {
  const y = bq(level(x, db), 'low', 14500);
  const n = Math.floor(y.length / 1.5); // 48000 to 32000 a second
  const d = Buffer.alloc(44 + n * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + n * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(32000, 24); d.writeUInt32LE(64000, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) {
    const p = i * 1.5, k = p | 0, f = p - k;
    d.writeInt16LE(Math.round((y[k] * (1 - f) + (y[k + 1] || 0) * f) * 32767), 44 + i * 2);
  }
  fs.writeFileSync(new URL(name + '.wav', OUT), d);
}

/** `variants`: as many files, name_1, name_2… */
function sound(name, seconds, db, make, variants = 0) {
  for (let v = 1; v <= (variants || 1); v++) {
    Kit.reseed(165 + v * 7);
    const out = E(seconds);
    make(out);
    save(name + (variants ? '_' + v : ''), fade(out, 0.02), db);
  }
}

function looped(name, seconds, db, make) {
  Kit.reseed(172);
  save(name, loop(seconds, make), db);
}

// --- The sounds ---

sound('sizzle_in', 1.4, -16, o=>{const x=env(bq(bq(noise(1.4),'high',2600),'low',11000),t=>Math.min(1,t/.012)*(.75*Math.exp(-t/.16)+.3*Math.exp(-t/.55)));mix(o,x,.7);const g=grains(E(1.4),330,2000,10000,1,.0007,.003,3);mix(o,env(g,t=>Math.exp(-t/.4)));thump(o,0,150,.3,.03);room(o,.1)});
looped('peel', 2.4, -19, s=>{const m=slow(s,.8,.5),o=env(bq(noise(s),'band',1700,.5),t=>.3*m(t));let p=0;mix(o,E(s).map((_,i)=>{p+=TAU*98*(1+.004*Math.sin(TAU*5/s*i/R))/R;return .12*Math.sin(p)+.09*Math.sin(2*p)+.06*Math.sin(3*p)+.03*Math.sin(5*p)}));for(let t=.02;t<s-.2;t+=rng(.05,.14)){thump(o,t,rng(110,210),rng(.1,.45),.025);nz(o,t,.05,'band',rng(700,1600),1,.3,.01)}return room(o,.12)});
looped('boil', 3, -18, s=>{const o=bq(noise(s),'low',220).map(x=>x*.35);const P=['F3','A3','C4','D4','F4','A4'];for(let t=.03;t<s-.15;t+=rng(.05,.17)){const f=N(P[rnd()*6|0]);sl(o,t,.12,f*.8,f*1.9,rng(.2,.7),.035)}return o});
sound('glass', .9, -17, o=>{tap(o,.001,.35,9000,.001);md(o,.002,2350,GLASS,.7,.8);thump(o,.001,320,.15,.012);md(o,.09,2390,GLASS,.12,.6);room(o,.16)});
sound('lever', .45, -15, o=>{md(o,.002,560,WOOD,.8);md(o,.07,N('E5'),mar,.5,.5)});
sound('tool', .45, -15, o=>{tap(o,.001,.9,5000,.002);md(o,.002,520,STEEL,.6,.45);thump(o,.002,130,.6,.025);md(o,.06,690,STEEL,.2,.4);room(o,.18)});
sound('step', .26, -24, step, 8);
sound('strike', 2.4, -16, o=>{const w=(at,len)=>{let p=0;const n=Math.round(len*R),f=Math.round(at*R);for(let i=0;i<n;i++){const t=i/R,tr=.5+.5*Math.sin(TAU*34*t);p+=TAU*(2550+170*tr)/R;o[f+i]+=(.22+.3*tr)*Math.sin(p)*Math.min(1,t/.012,(len-t)/.03)+.05*tr*(rnd()*2-1)}};w(.005,.24);w(.33,.52);for(const t of[1,1.25,1.5,1.63,1.76,2])for(let i=0;i<9;i++){const at=t+rng(0,.03);nz(o,at,.06,'band',rng(900,2600),1.6,rng(.2,.6),.009,.0006)}room(o,.24,.75)});
sound('small_coin', .45, -21, o=>md(o,.002,N('A5'),kal,.8,.5));
sound('end', 2.8, -17, o=>['F4','A4','C5','F5','A5','F5','A5','C6'].forEach((n,i)=>md(o,.004+[0,.12,.24,.36,.48,.72,.84,.96][i],N(n),i>5?kal:mar,.8,i>5?1.8:1.2)));
// The extinguisher blows as long as it is pressed.
looped('spray', 2, -21, (s) => { const o = env(bq(noise(s), 'band', 2600, 0.8), (t) => 0.9 + 0.1 * Math.sin(TAU * 3 * t)); return mix(o, bq(noise(s), 'low', 500), 0.25); });
