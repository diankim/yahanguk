const R=(x,y,w,h,c='s2')=>`<rect class="vg-${c}" x="${x}" y="${y}" width="${w}" height="${h}"/>`;
const P=(d,c='s2')=>`<path class="vg-${c}" d="${d}"/>`;
const smoke=(x,y)=>`<path class="vg-smoke" d="M${x} ${y}c-4 -6 4 -10 0 -16s4 -10 0 -16"/>`;
const lamp=(x,y)=>`<circle class="vg-glow" cx="${x}" cy="${y}" r="7"/><rect class="vg-gold" x="${x-2.5}" y="${y-3}" width="5" height="6" rx="1.5"/>`;
const man=(x,y,s=1,load=0)=>`<g class="vg-ppl"><circle cx="${x}" cy="${y-13*s}" r="${2.4*s}"/><path d="M${x-2.5*s} ${y}l1 -9 ${-1*s} 0 ${2.5*s} -2 ${2.5*s} 2 -1 0 1 9z"/>${load?`<rect x="${x+2*s}" y="${y-11*s}" width="${4*s}" height="${5*s}"/>`:''}</g>`;
const flags=(x1,y1,x2,y2,n=7)=>{let s=`<path class="vg-rope" d="M${x1} ${y1}Q${(x1+x2)/2} ${Math.max(y1,y2)+8} ${x2} ${y2}"/>`;for(let i=1;i<n;i++){const t=i/n,x=x1+(x2-x1)*t,y=y1+(y2-y1)*t+8*4*t*(1-t);s+=`<path class="vg-flag${(i%5)+1}" d="M${x-3} ${y}h6l-3 6z"/>`}return s};
const dead=(x1,y1,x2,y2)=>`<path class="vg-dead" d="M${x1} ${y1}Q${(x1+x2)/2} ${Math.max(y1,y2)+14} ${x2} ${y2}"/>`;
const tower=(x,y,h,w=16)=>P(`M${x} ${y}v${-h}l${w/2} -9l${w/2} 9v${h}z`,'s3')+R(x+w/2-2,y-h+8,4,6,'s1');
const V = {
 구름성:{sc:'#7f93a8',n:3,draw(st){
  let s=P('M0 150V70Q90 30 170 64Q240 20 330 58Q420 14 520 52Q590 30 640 60V150z','s1')+P('M0 150V96Q120 70 230 92Q330 74 420 94Q520 70 640 90V150z','s15');
  s+=P('M200 150V118Q300 104 400 112Q520 100 640 116V150z','s2');
  const T=[[300,118,46],[340,116,62],[392,114,40],[470,112,70],[520,114,44],[580,116,52]];
  T.forEach(([x,y,h])=>s+=tower(x,y,h));
  s+=P('M430 112v-34h18v34z','s3')+P('M428 78l11 -10 11 10z','s3');
  s+=st>=2?`<circle class="vg-gold" cx="439" cy="86" r="3"/>`:`<circle class="vg-s1" cx="439" cy="86" r="3"/>`;
  if(st<3) s+=dead(348,58,478,48)+dead(478,48,588,70); else s+=flags(348,58,478,48)+flags(478,48,588,70);
  if(st>=1) s+=smoke(308,72)+smoke(478,42)+smoke(528,70);
  if(st>=2) T.forEach(([x,y,h])=>s+=lamp(x+8,y-h+11));
  if(st>=3) s+=man(370,145)+man(410,145,1,1)+man(552,145)+man(600,145,.9);
  return s+R(0,145,640,5,'s3');}},
 대추샘:{sc:'#c08a3a',n:4,draw(st){
  let s=P('M0 150V96Q100 70 200 92Q300 64 400 90Q500 66 640 88V150z','s1')+P('M0 150V116Q140 98 260 114Q380 96 500 112Q580 104 640 110V150z','s15');
  s+=R(300,96,190,40,'s2')+P('M370 136v-26a25 25 0 0 1 50 0v26z','s1')+P('M342 96a22 22 0 0 1 44 0z','s2')+P('M430 96a18 18 0 0 1 36 0z','s2');
  s+=R(312,104,10,10,'s1')+R(460,104,10,10,'s1');
  s+=P('M560 136v-30h30v30z M556 106l19 -12 19 12z','s3')+(st>=1?'':P('M566 112l8 8 -6 4z','s1'));
  s+=P('M240 138a26 6 0 0 1 52 0z','s3')+(st>=4?P('M244 136a22 4 0 0 1 44 0z','waterf'):P('M244 136a22 4 0 0 1 44 0z','dry'));
  const palm=(x,h,on)=>P(`M${x-1.5} 140v-${h}h3v${h}z`,'s3')+(on?P(`M${x} ${140-h}c-12 -2 -20 4 -22 10c8 -6 16 -6 22 -8zM${x} ${140-h}c12 -2 20 4 22 10c-8 -6 -16 -6 -22 -8zM${x} ${140-h}c-6 -10 -16 -12 -20 -8c8 0 14 2 20 8zM${x} ${140-h}c6 -10 16 -12 20 -8c-8 0 -14 2 -20 8z`,'s3'):P(`M${x} ${140-h}l-8 10M${x} ${140-h}l9 9`,'s3')+`<path class="vg-dead" d="M${x} ${140-h}l-10 12M${x} ${140-h}l11 11"/>`);
  s+=palm(256,44,st>=4)+palm(520,52,st>=4)+palm(618,40,st>=4);
  if(st>=1) s+=smoke(350,92)+smoke(452,92);
  if(st>=2) s+=lamp(395,108)+lamp(330,118)+lamp(470,118)+lamp(575,112);
  if(st>=3){ s+=P('M498 140c0-8 4-12 10-12h12l4-8 4 2-3 8v10h-3v-6h-14v6h-3z','ppl')+man(486,145,1,1)+man(420,145)+man(276,145); }
  if(st>=4) s+=flags(320,92,470,92,8)+`<path class="vg-water" d="M246 134q10 -3 20 0t20 0"/>`;
  return s+R(0,145,640,5,'s3');}},
 밤울림골:{sc:'#6a4c8c',n:3,draw(st){
  let s=P('M0 0H640V30Q600 44 560 34Q520 50 470 36Q420 52 370 34Q320 48 270 32Q230 44 200 30V0z','s15');
  s+=P('M300 34l4 16 4 -16zM420 40l3 12 3 -12zM530 38l4 18 4 -18zM610 34l3 12 3 -12z','s15');
  s+=P('M0 150V70Q120 60 220 72Q320 56 420 70Q520 58 640 68V150z','s1');
  const door=(x,y)=>P(`M${x} ${y}v-22a10 10 0 0 1 20 0v22z`,'s3');
  [[300,104],[352,100],[430,104],[492,98],[560,104]].forEach(([x,y])=>{s+=door(x,y); if(st>=2) s+=`<path class="vg-gold" d="M${x+4} ${y}v-18a6 6 0 0 1 12 0v18z" opacity=".75"/>`;});
  s+=R(200,118,440,8,'s3')+R(200,126,440,6,'s2');
  s+=st>=3?R(200,119,440,5,'waterf')+`<path class="vg-water" d="M220 121h30M300 121h40M400 121h30M480 121h50M580 121h30"/>`:R(200,121,440,2,'dry');
  if(st>=1) s+=smoke(362,70)+smoke(502,68);
  if(st>=2) s+=lamp(330,64)+lamp(460,60)+lamp(600,62);
  if(st>=3) s+=man(340,145)+man(380,145,1,1)+man(520,145)+P('M410 116h40l-4 6h-32z','s3');
  return s+R(0,140,640,10,'s3');}},
 너울끝섬:{sc:'#2f7f9a',n:3,draw(st){
  let s=P('M0 150V108Q160 102 320 108Q480 102 640 106V150z','s1');
  s+=P('M260 116Q340 92 440 96Q520 92 600 116z','s2');
  const hut=(x,y)=>R(x,y-16,24,14,'s3')+P(`M${x-4} ${y-16}l16 -12 16 12z`,'s3')+`<path class="vg-rope" d="M${x+3} ${y-2}v14M${x+21} ${y-2}v14"/>`;
  s+=hut(300,108)+hut(350,104)+hut(470,102)+hut(540,106);
  s+=st>=3?R(400,112,70,4,'s3')+`<path class="vg-rope" d="M410 116v12M440 116v12M466 116v12"/>`:R(400,118,70,4,'s2')+`<path class="vg-dead" d="M400 116h70"/>`;
  s+=st>=3?`<path class="vg-water" d="M220 132q12 -3 24 0t24 0M500 136q12 -3 24 0t24 0M300 140q12 -3 24 0t24 0"/>`:`<path class="vg-dead" d="M220 132h50M500 136h50M300 140h50"/>`;
  s+=P('M590 116v-36h3v36z','s3')+P('M591 80c-12 -2 -20 4 -22 10c8 -6 16 -6 22 -8zM591 80c12 -2 20 4 22 10c-8 -6 -16 -6 -22 -8z','s3');
  if(st>=1) s+=smoke(312,80)+smoke(482,74);
  if(st>=2) s+=lamp(312,88)+lamp(362,84)+lamp(482,82)+lamp(552,86);
  if(st>=3) s+=man(420,112)+man(452,112,1,1)+P('M240 124h40l-6 6h-28z','s3')+`<path class="vg-rope" d="M258 124v-16l12 12z"/>`+P('M258 108l12 12h-12z','s2');
  return s+R(0,146,640,4,'s3');}},
};
export const VILLAGE_SC = Object.fromEntries(Object.entries(V).map(([k, v]) => [k, v.sc]));
export function villageArt(name, st, wide) {
  const v = V[name]; if (!v) return '';
  const s = Math.max(0, Math.min(v.n, Number(st) || 0));
  return `<svg class="vg-art${s ? '' : ' off'}" viewBox="${wide ? '120 0 520 150' : '200 0 440 150'}" preserveAspectRatio="xMidYMax slice" aria-hidden="true" style="--sc:${v.sc}">${v.draw(s)}</svg>`;
}
