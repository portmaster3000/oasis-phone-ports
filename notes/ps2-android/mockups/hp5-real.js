
// HARRY POTTER AND THE ORDER OF THE PHOENIX, the launcher's script on the phone (2026-12-23). Layout and motion are the mock-up's; the rows are real.
const A=window.Android||{frame:n=>'hp5-frames/frame_'+n+'.jpg',get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
const TI=img('title');
$('#paper').src=img('paper');$('#front').src=img('front');$('#hand').src=img('hand');$('#timg').src=TI;$('#title .bl').style.backgroundImage='url('+TI+')';
// dust in the lamp light (our own design)
const C=$('#dust').getContext('2d'),P=[...Array(50)].map((_,i)=>({x:(i*331)%2340,y:(i*173)%1080,r:1+(i%3),v:.2+(i%5)*.1}));
(function dust(t){C.clearRect(0,0,2340,1080);for(const p of P){p.y-=p.v;p.x+=Math.sin((t||0)/1500+p.r*p.x)*.3;if(p.y<-5)p.y=1085;C.fillStyle='rgba(240,235,215,'+(.12+.1*p.r)+')';C.beginPath();C.arc(p.x,p.y,p.r,0,7);C.fill()}requestAnimationFrame(dust)})();
// SOUNDS: the game's own when the files are in the app's folder; a made tone while a file is missing.
let AC;function tone(f,d,v,ty){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type=ty||'triangle';o.frequency.setValueAtTime(f,AC.currentTime);g.gain.setValueAtTime(v||.05,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?520:n=='back'?220:1200,n=='move'?.04:.2,.05)};
// A row: [label, value text, action] or [label, [choices], Settings.kt key]. Actions 'continue' and 'title' start the game.
const NY='not built yet';
// LOAD inside the launcher (his word 2026-12-25: Load and the memory card must be pages here, not a jump into the game; only saving stays in the game).
// Read from the phone when the page opens: our saved states (start straight from one) and the saves on the card image (read only: the game loads those itself).
let LD=[];function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  LD=J.states.map(s=>['Saved '+s.t,'Starts right where this was saved.','state:'+s.f]);J.card.forEach(c=>LD.push([c.title||c.n,'On the memory card, saved '+c.t+'. The game loads this one itself: it opens at its title.','title']));
  if(!LD.length)LD.push(['No saves yet','Save in the game first: saving stays in the game.']);LD=LD.slice(0,6)}
const PG={load:['Saved adventures',[]],menu:['Daily Prophet',[['Continue Adventure','','continue'],['New Adventure','','title'],['Load Adventure','','load'],['Scenes','','scenes'],['Options','','options'],['Cheats',NY]]],
 scenes:['Special edition',[['Start at a scene',NY]]],
 options:['Public notice',[['Look',['Crisp','Soft','Sharp'],'look'],['Edges',['Off','On'],'edges'],['Smooth Frames',['On','Off'],'smooth'],['Game Sound',['On','Muted'],'sound'],['Menu Sounds',['On','Off'],'navsound'],
  ['Auto-Save',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave']]]};   // six rows fit the slip; Picture Shape (locked at 4:3) is left out
const isSet=r=>Array.isArray(r[1]),val=r=>isSet(r)?r[1][Math.min(A.get(r[2]),r[1].length-1)]:r[1];
let page='boot',sel=0,built='';
// SMOOTH MENUS (his rule): rows are built once per page; a move only changes the highlight, one value, and slides the pointing hand.
function paint(){S.className=page=='title'||page=='boot'?'':'in';const g=PG[page];if(!g)return;$('#hd').textContent=g[0];
  $('#hs').innerHTML=page=='menu'?'Newest auto-save: '+A.info('quick'):page=='options'?'':'Your save is never touched.';
  const box=$('#rows');if(built!=page){box.innerHTML=g[1].map((r,i)=>'<div class="r" data-i="'+i+'"><span>'+r[0]+'</span><em style="top:0"></em></div>').join('');built=page}
  [...box.children].forEach((e,i)=>{e.classList.toggle('on',i==sel);const v=val(g[1][i]),m=e.lastChild;if(m.textContent!=v)m.textContent=v});
  $('#hand').style.top=(186+sel*92-40)+'px';
  $('#foot').innerHTML=(page=='menu'?'Memory card: '+A.info('card')+' &nbsp; ':'')+' &nbsp; &#10005; choose &nbsp; &nbsp; &#9651; back'}
function change(d){const r=PG[page][1][sel];if(!isSet(r))return false;const n=r[1].length;if(n>1)A.set(r[2],(A.get(r[2])+d+n)%n);snd('move');paint();return true}
function move(d){const g=PG[page];if(!g||g[1].length<2)return;sel=(sel+d+g[1].length)%g[1].length;snd('move');paint()}
function ok(){if(page=='title'){page='menu';sel=0;snd('ok');paint();return}const r=PG[page][1][sel];if(change(1))return;const a=r[2];
  if(a=='continue'||a=='title'||(a&&a.startsWith('state:'))){snd('ok');setTimeout(()=>A.play(a),350);return}if(PG[a]){if(a=='load'){dyn();PG.load[1]=LD.map(s=>[s[0],s[2]=='title'?'on the card':s[2]?'start here':'',s[2]])}snd('ok');page=a;sel=0;paint();return}snd('move')}
function back(){if(page=='scenes'){page='menu';sel=3}else if(page=='load'){page='menu';sel=2}else if(page=='options'){page='menu';sel=4}else if(page=='menu'){page='title'}else return;snd('back');paint()}
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[];
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#boot').style.display='none';page='title';paint()}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach(im=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=1500});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}if(k=='up')move(-1);if(k=='down')move(1);if(k=='left'&&PG[page])change(-1);if(k=='right'&&PG[page])change(1);if(k=='ok')ok();if(k=='back')back()}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();if(page=='title')return ok();const r=e.target.closest('.r');if(r){const i=+r.dataset.i;if(i==sel)ok();else{sel=i;snd('move');paint()}}else back()};
const Q=new URLSearchParams(location.search);
if(Q.get('p')){booted=true;$('#boot').style.display='none';$$('*').forEach(e=>{e.style.transitionDuration='0s'});page=Q.get('p');sel=+Q.get('sel')||0;paint()}else boot();
