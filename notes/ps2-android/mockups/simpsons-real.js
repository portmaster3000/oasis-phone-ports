
// THE SIMPSONS: HIT & RUN, the launcher's script on the phone (2026-12-23). Layout and motion are the mock-up's; the channels are real.
const A=window.Android||{frame:n=>'simpsons-frames/frame_'+n+'.jpg',get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
$('#tv').src=img('menu');$('#logo').src=img('logo');
function noise(c,a){const x=c.getContext('2d'),d=x.createImageData(c.width,c.height);for(let i=0;i<d.data.length;i+=4){const v=Math.random()*255;d.data[i]=d.data[i+1]=d.data[i+2]=v;d.data[i+3]=a}x.putImageData(d,0,0)}
setInterval(()=>noise($('#snow'),255),80);
// SOUNDS: the game's own when the files are in the app's folder; a made tone while a file is missing.
let AC;function tone(f,d,v,ty){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type=ty||'square';o.frequency.setValueAtTime(f,AC.currentTime);g.gain.setValueAtTime(v||.04,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?520:n=='back'?300:180,n=='move'?.06:.2,.05,n=='move'?'sawtooth':'square')};
// CHANNELS. Main: [name, text or ()=>text, action]. Options: [name, [choices], Settings.kt key]; X changes one, triangle goes back.
const NY='Not built yet.';
const PG={main:[['CONTINUE',()=>'Newest auto-save: '+A.info('quick'),'continue'],['NEW GAME',"Opens the game's own title menu. Your saves are not touched.",'title'],['LOAD GAME','Pick a save here. It starts straight from the launcher.','load'],['MEMORY CARD',"What is on this app's memory card.",'card'],
  ['LEVELS','Start at any level or mission. '+NY],['OPTIONS','Picture and sound on this phone.','opt'],['CHEATS',NY]],
 opt:[['LOOK',['Crisp','Soft','Sharp'],'look'],['EDGES',['Off','On'],'edges'],['SMOOTH FRAMES',['On','Off'],'smooth'],['GAME SOUND',['On','Muted'],'sound'],['MENU SOUNDS',['On','Off'],'navsound'],['AUTO-SAVE',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave']]};
// LOAD GAME and MEMORY CARD are pages of the launcher (his word 2026-12-25: they must not just open the game). Read from the phone each time
// the page opens: our saved states (start straight from one) and the saves on the card image (read only; the game itself loads those).
function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  const L=J.states.map(s=>['SAVED '+s.t.toUpperCase(),'Starts right where this was saved ('+Math.round(s.kb/1024)+' MB).','state:'+s.f]);
  J.card.forEach(c=>L.push([(c.title||c.n).toUpperCase(),'On the memory card, saved '+c.t+'. The game reads this one itself: it opens at its title.','title']));
  if(!L.length)L.push(['NO SAVES YET','Save in the game first: saving stays in the game.']);
  const C=J.card.map(c=>[(c.title||c.n).toUpperCase(),c.n+' \u00b7 '+c.files+' files \u00b7 '+c.kb+' KB \u00b7 '+c.t]);
  if(!C.length)C.push(['EMPTY CARD','Nothing saved on it yet.']);
  C.push(['CARD COPIES',J.copies.length?J.copies.length+' kept, newest '+J.copies[0].t+'. A copy is made before every start.':'None yet.']);
  PG.load=L;PG.card=C}
let from=0;
const isSet=r=>Array.isArray(r[1]),val=r=>isSet(r)?r[1][Math.min(A.get(r[2]),r[1].length-1)]:typeof r[1]=='function'?r[1]():r[1];
let page='boot',sel=0,built='';
// SMOOTH MENUS (his rule): the channel list is built once per page; a move only changes the highlight, the name and the line under it.
function paint(){S.className='alt';const M=PG[page];if(!M)return;const r=M[sel];$('#name').textContent=r[0];$('#name').style.fontSize=r[0].length>11?Math.floor(74*11/r[0].length)+'px':'';$('#desc').textContent=page=='opt'?val(r)+'   \u2715 change   \u25b3 back':val(r);
  const box=$('#list');if(built!=page){box.innerHTML=M.map((m,i)=>'<div class="ch" data-i="'+i+'"><b>'+(i+1)+'</b>'+m[0]+'</div>').join('');built=page}
  [...box.children].forEach((e,i)=>e.classList.toggle('on',i==sel));$('#d1').style.transform='rotate('+(sel*52-100)+'deg)';
  $('#sg1').textContent=A.info('card');$('#sg2').textContent='Copies: '+A.info('copies')}
function burst(){const b=$('#burst');noise(b,255);b.style.transition='none';b.style.opacity=.75;setTimeout(()=>{b.style.transition='opacity .25s';b.style.opacity=0},70)}
function move(d){const M=PG[page];sel=(sel+d+M.length)%M.length;snd('move');burst();paint()}
function ok(){const r=PG[page][sel];if(isSet(r)){const n=r[1].length;A.set(r[2],(A.get(r[2])+1)%n);snd('move');paint();return}
  const a=r[2];if(a=='opt'||a=='load'||a=='card'){snd('ok');if(a!='opt')dyn();from=sel;page=a;sel=0;burst();paint();return}if(a){snd('ok');setTimeout(()=>A.play(a),350);return}snd('move')}
function back(){if(page!='main'&&PG[page]){page='main';sel=from;snd('back');burst();paint()}}
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[];
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#boot').style.display='none';page='main';paint()}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach(im=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=1400});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}if(k=='up'||k=='left')move(-1);if(k=='down'||k=='right')move(1);if(k=='ok')ok();if(k=='back')back()}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();const c=e.target.closest('.ch');if(c){const i=+c.dataset.i;if(i==sel)ok();else{sel=i;burst();snd('move');paint()}}else if(e.target.closest('#name,#desc,#tv'))ok();else back()};
const Q=new URLSearchParams(location.search);
if(Q.get('p')){booted=true;$('#boot').style.display='none';page=Q.get('p');sel=+Q.get('sel')||0;paint()}else boot();
