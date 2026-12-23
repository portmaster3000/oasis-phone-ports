
// OKAMI, the launcher's script on the phone (2026-12-23). Layout and motion are the mock-up's; the rows are real.
// On the phone the two scroll-roller cut-outs are files/launcher/frame_rollL.png and frame_rollR.png.
const A=window.Android||{frame:n=>'okami-frames/'+(n.startsWith('roll')?n+'.png':'frame_'+n+'.jpg'),get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
const PAPER=img('paper');
$('#paper').src=PAPER;$('#village').src=img('village');$('#art').src=img('title');$('#bt').style.backgroundImage='url('+img('bandT')+')';$('#bb').style.backgroundImage='url('+img('bandB')+')';
$('#save').style.backgroundImage='url('+PAPER+')';const RL=img('rollL'),RR=img('rollR');$$('img[data-s]').forEach(i=>i.src=i.dataset.s=='rollL.png'?RL:RR);
// petals (drawn by us)
const C=$('#pet').getContext('2d'),P=[...Array(34)].map((_,i)=>({x:(i*397)%2340,y:(i*211)%1080,r:(i*37)%360,s:10+(i%5)*3,v:1.2+(i%4)*.5,w:(i%7)*.9}));
(function pet(t){C.clearRect(0,0,2340,1080);for(const p of P){p.y+=p.v;p.x+=Math.sin((t||0)/900+p.w)*1.4-.6;p.r+=1.6;if(p.y>1100){p.y=-20;p.x=(p.x+613)%2340}if(p.x<-20)p.x=2350;
  C.save();C.translate(p.x,p.y);C.rotate(p.r*Math.PI/180);C.scale(1,.45+.4*Math.abs(Math.sin(p.r/40)));C.beginPath();C.moveTo(0,-p.s);C.quadraticCurveTo(p.s*.9,0,0,p.s);C.quadraticCurveTo(-p.s*.9,0,0,-p.s);C.fillStyle='rgba(236,150,176,.82)';C.fill();C.strokeStyle='rgba(150,70,95,.6)';C.lineWidth=1.5;C.stroke();C.restore()}requestAnimationFrame(pet)})();
// SOUNDS: the game's own when the files are in the app's folder; a made tone while a file is missing.
let AC;function tone(f,d,v,ty){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type=ty||'sine';o.frequency.setValueAtTime(f,AC.currentTime);g.gain.setValueAtTime(v||.06,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?440:n=='back'?240:880,n=='move'?.09:.22,.05,n=='move'?'sine':'triangle')};
// Title rows: [label, action]. 'continue' and 'title' start the game.
const M=[['Continue','continue'],['New Game','title'],['Load','load'],['Scene Select','scenes'],['Options','options']];
const SC=[['Scenes','Starting at a scene is not built yet. Your save is not touched.']];
// Options: real settings (Settings.kt keys); X or left/right changes one.
const OP=[['Look',['Crisp','Soft','Sharp'],'look'],['Edges',['Off','On'],'edges'],['Smooth Frames',['On','Off'],'smooth'],['Game Sound',['On','Muted'],'sound'],['Menu Sounds',['On','Off'],'navsound'],
  ['Auto-Save',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave'],['Picture Shape',['4:3'],'shape']];
// LOAD inside the launcher (his word 2026-12-25: Load and the memory card must be pages here, not a jump into the game; only saving stays in the game).
// Read from the phone when the page opens: our saved states (start straight from one) and the saves on the card image (read only: the game loads those itself).
let LD=[];function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  LD=J.states.map(s=>['Saved '+s.t,'Starts right where this was saved.','state:'+s.f]);J.card.forEach(c=>LD.push([c.title||c.n,'On the memory card, saved '+c.t+'. The game loads this one itself: it opens at its title.','title']));
  if(!LD.length)LD.push(['No saves yet','Save in the game first: saving stays in the game.']);LD=LD.slice(0,6)}
const val=m=>m[1][Math.min(A.get(m[2]),m[1].length-1)];
let page='boot',sel=0,stat=false,built='';
// SMOOTH MENUS (his rule): rows are built once per page; a move only changes the highlight and one value.
function rows(el,list,f){const h=list.map(f);const c=[...el.children];if(built!=page||c.length!=h.length){el.innerHTML=h.map((x,i)=>'<div class="row'+(i==sel?' on':'')+'"><span>'+x+'</span><i></i></div>').join('');return}
  c.forEach((e,i)=>{e.classList.toggle('on',i==sel);const s=e.firstChild;if(s.innerHTML!=h[i])s.innerHTML=h[i]})}
function paint(){S.className=page=='scenes'||page=='load'?'sc':page=='options'?'op':'';
  if(page=='title')rows($('#rows'),M,m=>m[0]);if(page=='scenes'){rows($('#srows'),SC,m=>m[0]);$('#stext').textContent=SC[sel][1]}if(page=='load'){rows($('#srows'),LD,m=>m[0]);$('#stext').textContent=LD[sel][1]}if(page=='options')rows($('#orows'),OP,m=>m[0]+'<em>'+val(m)+'</em>');
  const changed=built!=page;built=page;
  const name=page=='title'?M[sel][0]:page=='scenes'?'Scenes':page=='load'?'Load':'Options';
  if(paint.n!=name){paint.n=name;$('#vert').innerHTML=[...name.toUpperCase()].map((c,i)=>'<span style="animation-delay:'+(stat?0:i*.07)+'s;'+(stat?'animation-duration:0s':'')+'">'+(c==' '?'&nbsp;':c)+'</span>').join('');
    $('#seal').style.top=(170+name.length*74)+'px'}
  $('#hint').textContent=page=='title'?'':'\u2715 choose     \u25b3 back';
  $('#sv1').textContent=A.info('card');$('#sv2').textContent='Newest auto-save: '+A.info('quick');$('#sv3').textContent='Card copies: '+A.info('copies');
  if(stat)$$('.row i').forEach(e=>e.style.animationDuration='0s')}
function len(){return page=='title'?M.length:page=='scenes'?SC.length:page=='load'?LD.length:OP.length}
function change(d){if(page!='options')return;const m=OP[sel],n=m[1].length;if(n>1)A.set(m[2],(A.get(m[2])+d+n)%n);snd('move');paint()}
function move(d){const n=len();if(n<2)return;sel=(sel+d+n)%n;snd('move');paint()}
function ok(){if(page=='title'){const a=M[sel][1];snd('ok');if(a=='scenes'||a=='options'||a=='load'){if(a=='load')dyn();page=a;sel=0;paint()}else setTimeout(()=>A.play(a),350);return}
  if(page=='options')return change(1);if(page=='load'&&LD[sel][2]){const a=LD[sel][2];snd('ok');setTimeout(()=>A.play(a),350);return}snd('move')}
function back(){if(page!='title'){sel=page=='scenes'?3:page=='load'?2:4;page='title';snd('back');paint()}}
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[];
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#boot').style.display='none';page='title';paint()}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach(im=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=1500});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}if(k=='up')move(-1);if(k=='down')move(1);if(k=='left')change(-1);if(k=='right')change(1);if(k=='ok')ok();if(k=='back')back()}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();const r=e.target.closest('.row');if(r){const i=[...r.parentNode.children].indexOf(r);if(i==sel)ok();else{sel=i;snd('move');paint()}}else back()};
const Q=new URLSearchParams(location.search);
if(Q.get('p')){stat=true;booted=true;$('#boot').style.display='none';$$('*').forEach(e=>{e.style.transitionDuration='0s';e.style.transitionDelay='0s'});page=Q.get('p');sel=+Q.get('sel')||0;paint()}else boot();
