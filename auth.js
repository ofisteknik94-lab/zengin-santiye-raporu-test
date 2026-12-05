(function(){
 const BASE='https://lzhbzbsksojknkxyzkxe.supabase.co';
 const KEY='sb_publishable_238g3aqIUfyBTgbhA6OQ2g_HiFIiZyN';
 const STORE='zengin_auth_session_v1',ADMIN='ofisteknik94@gmail.com';
 let session=null,resolveGate,rejectGate;
 try{session=JSON.parse(localStorage.getItem(STORE)||'null')}catch(_){}
 const gatePromise=new Promise((res,rej)=>{resolveGate=res;rejectGate=rej});
 function persist(){if(session)localStorage.setItem(STORE,JSON.stringify(session));else localStorage.removeItem(STORE)}
 function headers(){return {'apikey':KEY,'Authorization':'Bearer '+(session?.access_token||KEY),'Content-Type':'application/json'}}
 async function auth(path,body){const r=await fetch(BASE+'/auth/v1/'+path,{method:'POST',headers:{'apikey':KEY,'Content-Type':'application/json'},body:JSON.stringify(body)});const j=await r.json().catch(()=>({}));if(!r.ok)throw Error(j.msg||j.message||j.error_description||'Giriş yapılamadı');return j}
 async function refresh(){if(!session?.refresh_token)return false;try{session=await auth('token?grant_type=refresh_token',{refresh_token:session.refresh_token});persist();return true}catch(_){session=null;persist();return false}}
 async function valid(){if(!session?.access_token)return false;if(session.expires_at&&Date.now()/1000>session.expires_at-60)return await refresh();return true}
 function showLogin(error=''){
  let el=document.getElementById('zengin-auth-gate');if(!el){el=document.createElement('div');el.id='zengin-auth-gate';el.innerHTML='<div class="auth-card"><div class="auth-brand">ZENGİN İZOLASYON</div><h2>Güvenli giriş</h2><p>Devam etmek için hesabınızla giriş yapın.</p><form id="zengin-auth-form"><label>E-posta</label><input id="za-email" type="email" autocomplete="username" required><label>Şifre</label><input id="za-pass" type="password" autocomplete="current-password" required><button type="submit">Giriş yap</button><div id="za-error" role="alert"></div></form></div>';document.body.appendChild(el);el.querySelector('form').onsubmit=async e=>{e.preventDefault();const b=el.querySelector('button');b.disabled=true;el.querySelector('#za-error').textContent='Kontrol ediliyor…';try{session=await auth('token?grant_type=password',{email:el.querySelector('#za-email').value.trim(),password:el.querySelector('#za-pass').value});session.expires_at=Math.floor(Date.now()/1000)+(session.expires_in||3600);persist();await authorize()}catch(err){el.querySelector('#za-error').textContent=err.message;b.disabled=false}}}
  el.querySelector('#za-error').textContent=error;
 }
 async function authorize(){
  // Şantiye şeflerinin kullandığı günlük rapor formu giriş gerektirmez.
  // Aylık İcmal ve yönetim ekranları kullanıcı doğrulamasını korur.
  const path=location.pathname;
  const isForemanForm=(path.endsWith('/')||path.endsWith('/index.html')) &&
    !path.endsWith('/icmal.html') && !path.endsWith('/liste-yonetimi.html');
  if(isForemanForm){
   const gate=document.getElementById('zengin-auth-gate');if(gate)gate.remove();
   document.body.classList.add('zengin-authenticated');
   resolveGate?.(null);
   return;
  }
  if(!await valid()){showLogin();return}
  const email=(session.user?.email||'').toLowerCase();
  if(location.pathname.endsWith('/icmal.html')||location.pathname.endsWith('icmal.html')||location.pathname.endsWith('/liste-yonetimi.html')){
   if(email!==ADMIN){session=null;persist();showLogin('Bu ekran yalnızca yönetici hesabına açıktır.');return}
  }
  const el=document.getElementById('zengin-auth-gate');if(el)el.remove();
  document.body.classList.add('zengin-authenticated');
  resolveGate?.(session);
 }
 function start(){const css=document.createElement('style');css.textContent='#zengin-auth-gate{position:fixed;inset:0;z-index:99999;background:#f2f5f8;display:grid;place-items:center;padding:20px;font-family:system-ui}#zengin-auth-gate .auth-card{width:min(100%,420px);background:white;border:1px solid #dce4eb;border-radius:18px;padding:26px;box-shadow:0 12px 40px #17365318}#zengin-auth-gate .auth-brand{font-weight:850;color:#173653;letter-spacing:.4px}#zengin-auth-gate h2{margin:18px 0 6px;color:#172534}#zengin-auth-gate p{color:#657586;font-size:13px}#zengin-auth-gate label{display:block;font-weight:700;font-size:13px;margin:14px 0 5px}#zengin-auth-gate input{width:100%;padding:13px;border:1px solid #cbd6df;border-radius:10px;font:inherit}#zengin-auth-gate button{width:100%;margin-top:18px;padding:13px;background:#173653;color:white;border:0;border-radius:10px;font-weight:750}#zengin-auth-gate #za-error{color:#a3332a;font-size:13px;margin-top:10px}';document.head.appendChild(css);const p=location.pathname;const isForeman=(p.endsWith('/')||p.endsWith('/index.html'))&&!p.endsWith('/icmal.html')&&!p.endsWith('/liste-yonetimi.html');if(!isForeman)showLogin();authorize()}
 window.zenginAuth={get session(){return session},headers,requireUser:()=>gatePromise,requireAdmin:()=>gatePromise,logout(){session=null;persist();location.reload()}};
 if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',start);else start();
})();