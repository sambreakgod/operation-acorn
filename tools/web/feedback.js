// Reports stay on this device until the tester chooses to share them.
window.OakFeedback=(()=>{
 const version="Acorn Outlaws • Beta 0.1",key="oak-feedback-01";
 const panel=document.createElement("dialog");
 panel.id="oak-feedback";
 panel.innerHTML=`<style>
 #oak-feedback{box-sizing:border-box;width:min(94vw,580px);max-height:92dvh;overflow:auto;background:#102d2d;color:#fff6da;border:2px solid #dfad56;border-radius:18px;padding:18px;font:16px/1.35 system-ui;text-align:left}
 #oak-feedback::backdrop{background:#031415c9}
 #oak-feedback header,#oak-feedback footer{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
 #oak-feedback header{justify-content:space-between;color:#ffce55}
 #oak-feedback :is(button,select,textarea){font:inherit;padding:10px;border:0;border-radius:9px;box-sizing:border-box}
 #oak-feedback button{background:#ffcf58;color:#182820;font-weight:bold;cursor:pointer}
 #oak-feedback button.secondary{color:#fff;background:#325653}
 #oak-feedback textarea{display:block;width:100%;margin:8px 0;min-height:86px;resize:vertical;color:#102d2d;background:#fff9eb;user-select:text;-webkit-user-select:text;touch-action:auto}
 #oak-feedback select{background:#e1f5df;color:#142525;margin:8px 0}
 #oak-feedback small{display:block;color:#c3ded5;margin:6px 0}
 </style><header><strong>Beta 0.1 · Feedback</strong><button class="secondary" id="dismiss">Close</button></header>
 <small id="context"></small>
 <select aria-label="Report type"><option>Bug</option><option>Crash or loading</option><option>Controls</option><option>Balance</option><option>Multiplayer</option><option>Suggestion</option></select>
 <label>What happened?<textarea maxlength="1500" placeholder="What did you try? What happened instead?"></textarea></label>
 <small>Draft stays on this device. Copy or share it with Sam. Leave out room codes and personal details.</small>
 <footer><button id="copyReport">Copy report</button><button id="shareReport">Share</button><button class="secondary" id="clearReport">Clear draft</button></footer><small role="status"></small>`;
 document.body.appendChild(panel);
 const get=s=>panel.querySelector(s),notes=get("textarea"),kind=get("select"),status=get("[role=status]");
 let context="";
 function save(){
  try{localStorage.setItem(key,JSON.stringify({context,type:kind.value,notes:notes.value}));status.textContent="Draft saved on this device."}
  catch{status.textContent="Storage unavailable. Copy before leaving."}
 }
 const build=()=>[version,context,kind.value,notes.value.trim()].join("\n");
 function setContext(value){context=value;get("#context").textContent=value}
 let current="";
 function open(where){
  if(panel.open)return;
  current=where+" · "+innerWidth+"×"+innerHeight+" · "+(navigator.maxTouchPoints?"Touch":"Desktop");
  status.textContent="";
  try{const old=JSON.parse(localStorage.getItem(key));if(old?.notes){notes.value=old.notes;kind.value=old.type;setContext(old.context);status.textContent="Previous draft restored. Clear to start a new report."}}catch{}
  if(!notes.value)setContext(current);
  panel.showModal();
 }
 notes.oninput=kind.onchange=save;
 get("#dismiss").onclick=()=>panel.close();
 panel.onclose=()=>document.getElementById("canvas")?.focus();
 for(const event of ["keydown","keyup","pointerdown","pointerup"])panel.addEventListener(event,e=>e.stopPropagation());
 get("#clearReport").onclick=()=>{notes.value="";kind.selectedIndex=0;setContext(current);try{localStorage.removeItem(key)}catch{}status.textContent="Draft cleared."};
 get("#copyReport").onclick=async()=>{
  if(!notes.value.trim()){notes.focus();return}
  try{await navigator.clipboard.writeText(build());status.textContent="Copied. Paste into your message to Sam."}
  catch{const manual=document.createElement("textarea");manual.readOnly=true;manual.value=build();status.replaceChildren("Select and copy this report manually.",manual);manual.focus();manual.select()}
 };
 get("#shareReport").hidden=!navigator.share;
 get("#shareReport").onclick=async()=>{
  if(!notes.value.trim()){notes.focus();return}
  try{await navigator.share({title:version,text:build()})}catch(e){if(e.name!=="AbortError")status.textContent="Sharing unavailable. Use Copy report."}
 };
 return {open};
})();
