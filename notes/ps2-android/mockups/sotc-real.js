
// SHADOW OF THE COLOSSUS, the launcher's script on the phone (2026-12-23). Layout and motion are the mock-up's; the rows are real.
const A=window.Android||{frame:n=>'sotc-frames/'+(n=='logo'?'logo.png':'frame_'+n+'.jpg'),get:k=>0,set:(k,v)=>{},play:m=>{},info:w=>'(on the phone)',snd:n=>false,saves:()=>'{"states":[],"card":[],"copies":[]}'};
const img=k=>A.frame(k);
const $=q=>document.querySelector(q),$$=q=>[...document.querySelectorAll(q)],S=$('#s');
function fit(){const k=Math.min(innerWidth/2340,innerHeight/1080);S.style.transform='scale('+k+')'}fit();onresize=fit;
// living backdrop: the title's own frames, cross-faded
const BG=['bg02000','bg02100','bg02800','bg02900','bg03000'].map(img);let bi=0,flip=0;
$('#bgA').src=BG[0];$('#bgB').src=BG[1];$('#logo').src=img('logo');
setInterval(()=>{bi=(bi+1)%BG.length;const a=$('#bgA'),b=$('#bgB');if(flip){a.src=BG[bi];a.style.opacity=1;b.style.opacity=0}else{b.src=BG[bi];b.style.opacity=1;a.style.opacity=0}flip^=1},6000);
const MAP=img('map');$('#card .map').style.backgroundImage='url('+MAP+')';$('#pload .mapimg').src=MAP;
// dust in the light (our own design)
const D=$('#dust').getContext('2d'),P=[...Array(70)].map((_,i)=>({x:(i*331)%2340,y:(i*197)%1080,r:1+(i%4)*.7,v:.12+(i%5)*.05,a:.12+(i%6)*.05,p:i}));
(function dust(t){D.clearRect(0,0,2340,1080);for(const p of P){p.x+=p.v*1.4;p.y-=p.v*.5+Math.sin((t/1700)+p.p)*.12;if(p.x>2360)p.x=-10;if(p.y<-10)p.y=1090;
  D.beginPath();D.fillStyle='rgba(255,255,244,'+(p.a*(.6+.4*Math.sin(t/900+p.p)))+')';D.arc(p.x,p.y,p.r,0,7);D.fill()}requestAnimationFrame(dust)})(0);
// film grain of the game's Options screen
const G=$$('canvas.grain').map(c=>c.getContext('2d'));
setInterval(()=>{if(page!='opt')return;for(const g of G){const d=g.createImageData(1170,540);for(let i=0;i<d.data.length;i+=4){const v=Math.random()*Math.random()*120|0;d.data[i]=d.data[i+1]=d.data[i+2]=v;d.data[i+3]=255}g.putImageData(d,0,0)}},90);
// SOUNDS: the game's own when the files are in the app's folder (move/ok/back.wav); a soft made tone while a file is missing.
let AC;function tone(f,d,v){try{AC=AC||new AudioContext();const o=AC.createOscillator(),g=AC.createGain();o.type='sine';o.frequency.value=f;g.gain.setValueAtTime(v||.05,AC.currentTime);g.gain.exponentialRampToValueAtTime(.0001,AC.currentTime+d);o.connect(g).connect(AC.destination);o.start();o.stop(AC.currentTime+d)}catch(e){}}
const snd=n=>{if(A.get('navsound')==1)return;if(!(A.snd&&A.snd(n)))tone(n=='ok'?660:n=='back'?330:880,n=='move'?.09:.3,.04)};
// MENUS. Continue / New Game / Load Game open the game's confirm box (the mock-up's load page) and start the game on the second press.
const MAIN=[['Continue','the newest auto-save','continue'],['New Game','','title'],['Load Game','','title'],['Scene Select'],['Options']];
$('#menu').innerHTML=MAIN.map((m,i)=>'<div class="m" style="transition-delay:'+(1.1+i*.16)+'s,'+(1.1+i*.16)+'s,0s">'+m[0]+(m[1]?'<small>'+m[1]+'</small>':'')+'</div>').join('');
const R=['I','II','III','IV','V','VI','VII','VIII','IX','X','XI','XII','XIII','XIV','XV','XVI'];
$('#num').innerHTML='';   // the mock-up lit the colossi already beaten: shown again when the save is really read
// OPTIONS: real settings (Settings.kt keys) in the game's Options layout; left/right or X changes one.
const OPT=[[150,170,'Look',['Crisp','Soft','Sharp'],'look'],[150,300,'Edges',['Off','On'],'edges'],[150,430,'Frame Smoothing',['On','Off'],'smooth'],[150,560,'Game Sound',['On','Muted'],'sound'],
           [1150,170,'Menu Sounds',['On','Off'],'navsound'],[1150,300,'Auto-Save',['Off','1 Min','3 Min','5 Min','10 Min'],'autosave'],[1150,430,'Picture Shape',['4:3'],'shape'],[150,760,'Return',[],'']];
function optHtml(){return '<div class="o" style="left:150px;top:80px;color:rgba(255,255,255,.35);font-size:24px">PICTURE AND SOUND</div><div class="o" style="left:1150px;top:80px;color:rgba(255,255,255,.35);font-size:24px">THIS PHONE &nbsp; the wider picture and cheats are not built yet</div>'+
 OPT.map(o=>'<div class="o" style="left:'+o[0]+'px;top:'+o[1]+'px"><span>'+o[2]+'</span>'+(o[3].length?'<div class="v">'+o[3].map((v,j)=>'<span'+(j==Math.min(A.get(o[4]),o[3].length-1)?' style="color:#fff"':'')+'>'+v+'</span>').join('')+'</div>':'')+'</div>').join('')}
$('#opts').innerHTML=optHtml();
// LOAD inside the launcher (his word 2026-12-25: Load and the memory card must be pages here, not a jump into the game; only saving stays in the game).
// Read from the phone when the page opens: our saved states (start straight from one) and the saves on the card image (read only: the game loads those itself).
let LD=[],CARD=[];
function dyn(){let J={states:[],card:[],copies:[]};try{J=JSON.parse(A.saves())}catch(e){}
  LD=J.states.map(s=>['saved '+s.t,'Start right where this was saved?','state:'+s.f]);J.card.forEach(c=>LD.push([c.title||c.n,'On the memory card, saved '+c.t+'.<br>The game loads this one itself: open its title menu?','title']));
  if(!LD.length)LD.push(['no saves yet','Save in the game first: saving stays in the game.']);CARD=J.card}
let page='boot',sel=0,sub=0;
function paint(){S.className=(page=='boot'?'':'up ')+'s'+(page=='main'?sel:'x');
  $$('.m').forEach((e,i)=>e.classList.toggle('on',i==sel));
  $('#pload').classList.toggle('show',page=='load'||page=='scn');$('#popt').classList.toggle('show',page=='opt');
  $$('#opts .o').forEach((e,i)=>e.classList.toggle('on',i-2==sub));
  $('#cardbox').innerHTML='MEMORY CARD &nbsp;<i>this app\'s own</i><br>'+A.info('card');
  $('#boxh').textContent=page=='scn'?'SCENE SELECT':'START';
  $('#slots').innerHTML=page=='scn'?'<div class="slot on">colossus '+R[sub]+'</div>':sel==2?LD.map((s,i)=>'<div class="slot'+(i==sub?' on':'')+'">'+s[0]+'</div>').join(''):'<div class="slot on">'+MAIN[sel][0].toLowerCase()+'</div>';
  const dim='<span style="color:rgba(255,255,255,.55)">';
  $('#loadmsg').innerHTML=page=='scn'?'Starting at a colossus is not built yet.<br>'+dim+'Your save is not touched.</span>'
   :sel==2?LD[sub][1]:sel==0?'Newest auto-save: '+A.info('quick')+'<br>'+dim+'Start from it?</span>':'Open the game\'s own title menu?<br>'+dim+(sel==2?'Choose Load there.':'Your saves are not touched.')+'</span>';
  $('#det').innerHTML=page=='scn'?'<div class="h">Scene Select</div><div class="hs">Start at any colossus. Your save is not touched.</div><div id="tiles">'+R.map((r,i)=>'<div class="tile'+(i==sub?' on':'')+'">'+r+'</div>').join('')+'</div>'
   :'<div class="h">memory card</div><div class="hs">this app\'s own card</div><div class="kv"><i>Card</i>'+A.info('card')+'</div><div class="kv"><i>Copies</i>'+A.info('copies')+'</div>'+CARD.map(c=>'<div class="kv"><i>Save</i>'+(c.title||c.n)+' \u00b7 '+c.kb+' KB</div>').join('')+'<div class="kv"><i>Disc</i>'+A.info('disc')+'</div>';
  $('#pload').classList.toggle('scn',page=='scn');
  if(page=='main'){const e=$$('.m')[sel],b=$('#beam'),r=e.getBoundingClientRect(),s=S.getBoundingClientRect(),k=s.width/2340;
    b.style.top=((r.top-s.top)/k+34)+'px';b.classList.remove('go');void b.offsetWidth;b.classList.add('go')}}
function change(d){const o=OPT[sub];if(page!='opt'||!o[3].length)return false;const n=o[3].length;if(n>1){A.set(o[4],(A.get(o[4])+d+n)%n);$('#opts').innerHTML=optHtml()}snd('move');paint();return true}
function move(d){const n=page=='main'?MAIN.length:page=='load'&&sel==2?LD.length:page=='opt'?OPT.length:page=='scn'?16:1;if(n<2)return;if(page=='main')sel=(sel+d+n)%n;else sub=(sub+d+n)%n;snd('move');paint()}
function ok(){if(page=='main'){snd('ok');sub=0;dyn();page=['load','load','load','scn','opt'][sel];paint();return}
  if(page=='load'){snd('ok');const a=sel==2?LD[sub][2]:MAIN[sel][2];if(!a){snd('move');return}$('#white').style.transition='opacity .6s';$('#white').style.opacity=1;setTimeout(()=>{A.play(a);setTimeout(()=>{page='main';paint();$('#white').style.opacity=0},1500)},700);return}
  if(page=='opt'){if(!change(1))back();return}snd('move')}
function back(){if(page!='main'){snd('back');page='main';paint()}}
// BOOT: the game's own boot as a film under this page when the app has it, else its stills; then the white the title comes out of.
const V=!!(window.Android&&A.bootVideo&&A.bootVideo());let booted=false,bt=[];
function clear(on){document.documentElement.style.background=document.body.style.background=S.style.background=$('#boot').style.background=on?'transparent':'';[...S.children].forEach(e=>{if(e.id!='boot')e.style.visibility=on?'hidden':''})}
function endBoot(){if(booted)return;booted=true;bt.forEach(clearTimeout);if(V){clear(false);A.bootEnd()}$('#white').style.opacity=1;setTimeout(()=>{$('#boot').style.display='none';page='main';paint();$('#white').style.transition='opacity 2.6s';$('#white').style.opacity=0},V?0:700)}
function boot(){if(V){clear(true);return}const I=$$('#boot img');I.forEach(i=>i.src=img(i.dataset.k));let t=300;I.forEach((im,i)=>{bt.push(setTimeout(()=>{I.forEach(x=>x.style.opacity=0);im.style.opacity=1},t));t+=i?1900:2600});bt.push(setTimeout(endBoot,t))}
function act(k){if(!booted){endBoot();return}const side=page=='scn';
  if(k=='up')move(-1);if(k=='down')move(1);if(k=='left'){if(side)move(-1);else change(-1)}if(k=='right'){if(side)move(1);else change(1)}if(k=='ok')ok();if(k=='back')back()}
onkeydown=e=>{const m={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',Enter:'ok',' ':'ok',Backspace:'back',Escape:'back'}[e.key];if(m){e.preventDefault();act(m)}};
S.onclick=e=>{if(!booted)return endBoot();const m=e.target.closest('.m');if(m&&page=='main'){sel=$$('.m').indexOf(m);paint();ok()}else if(page=='load'&&e.target.closest('#loadmsg'))ok();else if(page!='main')back()};
const Q=new URLSearchParams(location.search);
if(Q.get('p')){booted=true;$('#boot').style.display='none';$$('*').forEach(e=>{e.style.transitionDuration='0s';e.style.transitionDelay='0s'});page={main:'main',load:'load',options:'opt',scenes:'scn'}[Q.get('p')]||'main';if(page=='main')sel=+Q.get('sel')||0;else sub=+Q.get('sel')||0;paint()}else boot();
