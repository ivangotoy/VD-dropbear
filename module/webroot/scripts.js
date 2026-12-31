/*
 * ======================================================================
 *  VD Dropbear  ::  standalone, configurable rooted SSH daemon
 *  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
 *
 *  Copyright (C) 2026  VD171
 *  SPDX-License-Identifier: Apache-2.0
 *
 *  Site           : https://vd171.ru
 *  Site           : https://vd.priv8.ru
 *  Site           : https://vd171.github.io/VD-Modules/
 *  Source         : https://github.com/VD171/VD-dropbear
 *  GitHub         : @VD171 https://github.com/VD171
 *  XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
 *  XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
 *  Telegram       : @VD_Priv8 https://t.me/VD_Priv8
 *  Channel        : @Priv8_VD https://t.me/Priv8_VD
 *  Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
 *  E-mail         : vd.priv8@pm.me
 * ======================================================================
 */
"use strict";
const SH = "/data/adb/modules/vddropbear/common/vddb-webui.sh";

/* ---- i18n shortcuts (window.I18N from i18n.js) ---- */
function t(k, v){ return window.I18N ? I18N.t(k, v) : k; }
function th(k){ var s = t(k); return s === k ? "" : s; }   // optional string: "" when the key is absent

/* ---- ksu.exec bridge (KernelSU / APatch / WebUI-X compatible) ---- */
// Some managers block the page until the command returns. Commands are therefore launched one at a
// time, each only after the page has painted, so several in a row never freeze it in one go.
// (the timeout covers a hidden page, where animation frames do not fire)
function afterPaint(){
  return new Promise(done=>{ const t=setTimeout(done,100); requestAnimationFrame(()=>setTimeout(()=>{ clearTimeout(t); done(); },0)); });
}
// Some managers (APatch, KernelSU up to v3.3.2) hand the answer over in a javascript: URL, where the browser
// decodes every %xx before the script runs. So each % of the output travels as %25, and the exit code follows on a
// last line of its own as %25<code>: it arrives as %25<code> or as %<code>, which tells if the answer was decoded.
// The output is read to its end: a command that leaves a job in the background starts it as a program of its own.
const carried = cmd => "{ { ( " + cmd + "\n) 3>&-; echo \"\n%$?\"; } 2>&1 >&3 | sed 's/%/%25/g' >&2; } 3>&1 | sed 's/%/%25/g'";
function arrived(errno, stdout, stderr){
  const m=/(?:^|\n)\n?%(25)?(\d+)\n?$/.exec(stdout), plain=s=>m&&m[1]?s.replace(/%25/g,"%"):s;
  return { errno: m?Number(m[2]):Number(errno)||0, stdout: plain(m?stdout.slice(0,m.index):stdout), stderr: plain(stderr) };
}
let _launch=Promise.resolve();
function exec(cmd, opts = {}) {
  return new Promise((resolve, reject) => {
    if (typeof ksu === "undefined" || !ksu.exec) { reject(new Error(t("err_webui"))); return; }
    // (the chain itself never rejects: one failed launch must not hold back every later command)
    _launch=_launch.then(afterPaint).then(()=>{
      const cb = "__vddb_" + Date.now() + "_" + Math.floor(Math.random() * 1e6);
      let wd;
      const end = fn => v => { clearTimeout(wd); delete window[cb]; fn(v); };
      const fail = end(reject);
      try {
        window[cb] = (errno, stdout, stderr) => end(resolve)(arrived(errno, stdout || "", stderr || ""));
        ksu.exec("umask 022; " + carried(cmd), JSON.stringify(opts), cb);   // the manager runs commands with umask 0
      } catch (e) { fail(e); return; }
      // a bridge that never calls back must surface as an error, not hang the caller. Armed after the
      // launch, so the time a blocking manager takes is not counted
      if (window[cb]) wd = setTimeout(() => {
        window[cb] = () => { delete window[cb]; };   // a late answer is dropped quietly
        const e=new Error(t("err_timeout")); e.timeout=true; reject(e);
      }, 60000);
    });
  });
}
// shell single-quote: the quoting, not a charset assumption, protects the ksu.exec string
const shq = s => "'" + String(s).replace(/'/g, "'\\''") + "'";
// a non-zero exit with no "err..."-prefixed stdout (backend died before printing) is
// surfaced as an error string, so callers that check startsWith("err") see the failure
function apiErr(r){ return (r.errno && !(r.stdout || "").trim().startsWith("err"))
  ? "err: command failed (exit " + r.errno + (r.stderr ? ": " + r.stderr.trim() : "") + ")" : r.stdout; }
async function api(verb, ...args) {
  const cmd = "sh " + SH + " " + verb + args.map(a => " " + shq(a)).join("");
  return apiErr(await exec(cmd));
}
// (echo is part of every shell; printf is a program on Android, and others can read the arguments of a program)
async function apiIn(verb, b64, arg) {
  const cmd = "echo '" + b64 + "' | sh " + SH + " " + verb + (arg ? " " + shq(arg) : "");
  return apiErr(await exec(cmd));
}

// every backend failure is an "err: <reason>" line: turn it into a throw, so no caller can
// mistake it for data. The reasons a user can act on are translated.
const ERR_KEYS = { "disabled": "err_disabled", "start failed": "err_start", "bad port": "err_port",
  "previous settings restored": "err_restored", "not a public key": "keys_invalid",
  "bad PORT": "err_port", "bad LOGIN_SHELL": "err_shell", "bad LISTEN_ADDRESSES": "set_LISTEN_ADDRESSES_help", "bad key data": "keys_invalid", "key list changed, reload": "err_list",
  "list changed": "err_list", "busy": "err_busy", "could not move the secrets": "err_move", "unlock the device first": "err_move", "config unreadable": "err_config",
  "bad MAX_AUTH_TRIES": "err_tries", "bad IDLE_TIMEOUT": "err_number", "bad KEEPALIVE": "err_number", "bad RECEIVE_WINDOW": "err_number" };
function ok(out){
  const s=out.trim(); if(!s.startsWith("err")) return out;
  const r=s.replace(/^err:\s*/,""), k=ERR_KEYS[r], name=t("set_"+r.slice(4));   // name: the setting of a "bad <KEY>"
  throw new Error(k?(k.endsWith("_help")?name+": ":"")+t(k,{name}):s);   // the help of a setting does not name it
}

/* ---- helpers ---- */
const $ = s => document.querySelector(s);
const enc = new TextEncoder(), dec = new TextDecoder();
function b64enc(str){ const u=enc.encode(str); let s=""; u.forEach(b=>s+=String.fromCharCode(b)); return btoa(s); }
function b64dec(b64){ try{ const s=atob(b64); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++)u[i]=s.charCodeAt(i); return dec.decode(u); }catch(e){ return ""; } }   // a malformed backend token degrades to empty, never throws mid-render
let _toastTimer;
// An error stays as long as a confirmation stays armed, and a long message long enough to be read.
function toastMs(msg, err){ return Math.min(9000, Math.max(err?6000:2200, 1200+String(msg).length*45)); }
function toast(msg, err){ const el=$("#toast"); el.textContent=msg; el.className="toast show"+(err?" err":""); clearTimeout(_toastTimer); _toastTimer=setTimeout(()=>el.className="toast",toastMs(msg,err)); }
// A link that leaves the page opens in the phone's browser: the site would load in this WebView, where every page has the
// manager's root shell (ksu). Enter on a link is a click too, the middle button an auxclick; button 2 is the long press menu.
function leave(e){
  const a=e.target.closest&&e.target.closest("a[href]");
  if(!a || e.button===2 || !/^(https?|mailto):/.test(a.href) || a.href.split("#")[0]===location.href.split("#")[0]) return;
  e.preventDefault();
  const failed=()=>toast(a.href+": "+t("status_unavailable"),true);
  // am of Android 14 ends with 0 when nothing opens and prints "Error:"; a "Warning:" is no failure
  exec("am start -a android.intent.action.VIEW -d "+shq(a.href)).then(r=>{ if(r.errno || /^Error/m.test(r.stdout+"\n"+r.stderr)) failed(); },failed);
}
["click","auxclick"].forEach(n=>document.addEventListener(n,leave,true));
function esc(s){ return (s||"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c])); }
function hex(u8){ return Array.from(u8).map(b=>b.toString(16).padStart(2,"0")).join(""); }

/* ---- config schema (labels + help come from i18n: set_<KEY> / set_<KEY>_help) ---- */
const TOGGLES = ["ENABLED","START_IN_BFU","LISTEN_LOOPBACK","LISTEN_ALL","LISTEN_IPV4","LISTEN_IPV6",
  "HIDE_IDENT","PUBKEY_AUTH","PASSWORD_AUTH","PASS_ENV","ALLOW_LOCAL_FORWARD","ALLOW_REMOTE_FORWARD","GATEWAY_PORTS"];
const FIELDS = [
  ["PORT","number"], ["LISTEN_ADDRESSES","text"], ["IDENT_STRING","text"], ["MAX_AUTH_TRIES","number"],
  ["LOGIN_SHELL","text"], ["HOME_DIR","text"], ["EXTRA_ENV","text"], ["IDLE_TIMEOUT","number"],
  ["KEEPALIVE","number"], ["RECEIVE_WINDOW","text"], ["HOSTKEY_TYPE","select",["ed25519","ecdsa"]],
];
let CFG = null;                          // null until a config was read: the form must never be saved before that
let SHOWN;                               // the form as it stood when it was filled from CFG: a field that differs was changed by the user
// last data read, cached so relocalize() can re-render without a re-fetch.
// undefined = still loading, null = the read failed
let LAST_KEYS, LAST_PW, LAST_STATUS;

/* ---- rendering ---- */
function renderForm(vals=CFG){
  $("#toggles").innerHTML = TOGGLES.map(k=>{
    const lab=esc(t("set_"+k)), help=th("set_"+k+"_help");
    return `<div class="toggle"><div><div class="tl">${lab}</div>${help?`<div class="help">${esc(help)}</div>`:""}</div>
      <label class="sw"><input type="checkbox" role="switch" aria-label="${lab}" data-k="${k}" ${vals[k]==="1"?"checked":""}><span class="track"></span></label>
    </div>`;
  }).join("");
  $("#fields").innerHTML = FIELDS.map(f=>{
    const [k,type,extra]=f; const v=esc(vals[k]||""); const lab=esc(t("set_"+k)); const help=th("set_"+k+"_help");
    let ctl;
    if(type==="select") ctl=`<select data-k="${k}" data-cs>${extra.map(o=>`<option ${vals[k]===o?"selected":""}>${o}</option>`).join("")}</select>`;
    else ctl=`<input type="${type}" data-k="${k}" value="${v}">`;
    return `<label class="field"><span class="lab">${lab}</span>${ctl}${help?`<div class="help">${esc(help)}</div>`:""}</label>`;
  }).join("");
  // theme the dynamically-built selects: the canonical auto-enhance only catches selects present at load
  $("#fields").querySelectorAll("select[data-cs]").forEach(s=>csEnhance(s));
}
function collectForm(){
  const out={};
  document.querySelectorAll("[data-k]").forEach(el=>{
    const k=el.dataset.k;
    if(el.type==="checkbox") out[k]=el.checked?"1":"0";
    else out[k]=el.validity.badInput?"?":el.value;   // a typing error in a number field reads as "": not empty, but no number either
  });
  return out;
}

/* ---- status ---- */
function parseKV(txt){ const o={}; txt.split("\n").forEach(l=>{const i=l.indexOf("=");if(i>0)o[l.slice(0,i)]=l.slice(i+1);}); return o; }
function renderStatus(s){
  if(s===undefined) return;
  if(!s){
    $("#dot").className="dot"; $("#sMain").textContent=t("status_unavailable");
    ["#sPid","#sPort","#sMode","#sCe","#sStore","#sFp","#sListen","#sLog"].forEach(x=>$(x).textContent="-");
    $("#sMissRow").hidden=true;
    return;
  }
  const run=s.running==="1";
  $("#dot").className="dot "+(run?"on":"off");
  $("#sMain").textContent=run?t("status_running"):t("status_stopped");
  $("#sPid").textContent=s.pid||"-";
  $("#sPort").textContent=s.port||"-";
  $("#sMode").textContent=(s.mode||"-")+" ("+(s.mode==="BFU"?t("status_mode_bfu"):t("status_mode_afu"))+")";
  $("#sCe").textContent=s.ce_ready==="1"?t("yes"):t("no");
  $("#sAbi").textContent=s.abi||"-"; $("#abiPill").textContent=s.abi||"-";
  $("#sStore").textContent=s.secret_dir||"-";
  $("#sFp").textContent=s.hostkey_fp||t("status_fp_none");
  $("#sListen").textContent=(run&&s.listen)||"-";   // where it listens, shown while running
  $("#sLog").textContent=(!run&&s.last_log)||"-";   // log text: never markup
  $("#sMiss").textContent=s.listen_missing||"-"; $("#sMissRow").hidden=!s.listen_missing;
  $("#verLine").textContent=t("brand_sub")+(s.version?" · "+s.version:"");
}
// Only the newest read may paint: an older one that answers late would show a state that is gone.
let _statusSeq=0, _keysSeq=0, _pwSeq=0;
async function refreshStatus(){
  const n=++_statusSeq; let s, err;
  try { s=parseKV(ok(await api("status"))); } catch(e){ s=null; err=e; }
  if(n!==_statusSeq) return;
  LAST_STATUS=s; if(err) toast(err.message,true);
  renderStatus(LAST_STATUS);
}
// Up, but without one of the addresses asked for: the daemon is not reachable there.
function partialErr(){ return LAST_STATUS && LAST_STATUS.running==="1" && LAST_STATUS.listen_missing ? new Error(t("err_partial",{addrs:LAST_STATUS.listen_missing})) : null; }

/* ---- config load/save ---- */
// sent: the form as it was saved. A field typed in since then is newer and stays, the others show the config.
// peek: only return what the config holds now
async function loadConfig(sent,peek){
  const txt=ok(await api("get-config")), cfg={};
  txt.split("\n").forEach(l=>{ const p=l.split("\t"); if(p[0]) cfg[p[0]]=p[1]?b64dec(p[1]):""; });
  // a partial answer must not become a form: saving it would overwrite the real config
  if([...TOGGLES,...FIELDS.map(f=>f[0])].some(k=>!(k in cfg))) throw new Error(t("err_config"));
  if(peek) return cfg;
  const now=sent?collectForm():{}, typed=Object.keys(now).filter(k=>now[k]!==sent[k]);
  CFG=cfg;
  if(!typed.length) renderForm();
  else document.querySelectorAll("[data-k]").forEach(el=>{   // in place: a new form would take the focus from the field in use
    const k=el.dataset.k; if(typed.includes(k)) return;
    if(el.type==="checkbox") el.checked=cfg[k]==="1";
    else { el.value=cfg[k]; if(el.selectedIndex===-1) el.selectedIndex=0; csSync(el); }
  });
  SHOWN=collectForm(); typed.forEach(k=>{ SHOWN[k]=sent[k]; });
  if("CONFIG_BAD" in cfg) SHOWN={};   // a file the shell cannot read has no values to keep: Save writes the whole form
}
async function saveConfig(){
  if(!CFG) throw new Error(t("err_config"));
  // only what the user changed is sent as KEY=VALUE; a KEY alone keeps the value the config has when it is written
  const sent=collectForm(), changed={}, port=Number(sent.PORT);
  Object.keys(sent).forEach(k=>{ if(sent[k]!==SHOWN[k]) changed[k]=sent[k]; });
  if("PORT" in changed && !(Number.isInteger(port) && port>=1 && port<=65535)) throw new Error(t("err_port"));
  // the config may have been edited since it was read: the warning is about what the save leaves
  if(canLogin(CFG,LAST_KEYS,LAST_PW) && !confirmLockout("save",Object.assign(await loadConfig(null,true),changed),LAST_KEYS,LAST_PW)) return;
  const blob=Object.keys(sent).map(k=>k in changed?k+"="+changed[k]:k).join("\n");
  try{ ok(await apiIn("set-config",b64enc(blob))); }
  catch(e){   // without a word from the backend the save may be done, and the secret store with it is another one
    if(e.timeout||e.message.startsWith("err: command failed")) await Promise.all([loadKeys(),loadPw()]);
    throw e;
  }
  toast(t("toast_saving"));
  let err; try{ ok(await api("restart")); } catch(e){ err=e; }
  // the secret store follows START_IN_BFU, so the lists are read again too, whatever became of the restart
  await Promise.all([refreshStatus(),loadKeys(),loadPw()]);
  // a failure here must not take the place of what the restart said
  try{ await loadConfig(sent); } catch(e){ if(!err) err=e; }
  err=err||partialErr();
  if(err) throw err;
}

/* ---- keys ---- */
// shared list painter: loading (undefined) keeps the placeholder, a failed read says so
function renderList(sel,rows,emptyKey,row){
  if(rows===undefined) return;
  const msg=rows===null?t("status_unavailable"):t(emptyKey);
  $(sel).innerHTML=(rows&&rows.map(row).join(""))||`<li class="empty">${esc(msg)}</li>`;
}
function renderKeys(rows){
  renderList("#keyList",rows,"keys_empty",r=>{
    const p=r.split("\t"), key=b64dec(p[1]||""); if(!key) return "";
    const label=key.length>54?key.slice(0,28)+"…"+key.slice(-16):key;
    return `<li><span class="mono">${esc(label)}</span><button class="danger ghost" data-del="${esc(p[0])}" data-b64="${esc(p[1])}">${esc(t("btn_remove"))}</button></li>`;
  });
  $("#keyList").querySelectorAll("[data-del]").forEach(b=>b.onclick=guard(()=>delKey(b.dataset.del,b.dataset.b64),"keys"));
}
async function loadKeys(){
  const n=++_keysSeq; let rows, err;
  try{ rows=ok(await api("list-keys")).split("\n").filter(Boolean); } catch(e){ rows=null; err=e; }
  if(n!==_keysSeq) return;
  LAST_KEYS=rows; if(err) toast(err.message,true);
  renderKeys(LAST_KEYS);
}
// true when somebody could still log in with this configuration and these credentials
// (a list that could not be read counts as non-empty: no warning on a guess; a line for system goes at the next start)
function canLogin(cfg,keys,pw){
  pw=pw&&pw.filter(r=>!/^(system|u0+_system)$/.test(b64dec(r)));
  return (cfg.PUBKEY_AUTH==="1" && !(keys&&!keys.length)) || (cfg.PASSWORD_AUTH==="1" && !(pw&&!pw.length));
}
// a change that would lock everybody out needs a second tap within a few seconds
let _armed=null, _armedAt=0;
function confirmLockout(id,cfg,keys,pw){
  if(!CFG || !canLogin(CFG,LAST_KEYS,LAST_PW) || canLogin(cfg,keys,pw)) return true;
  if(_armed===id){
    if(Date.now()-_armedAt<800) return false;   // an accidental double tap is not a confirmation
    _armed=null; return true;
  }
  _armed=id; _armedAt=Date.now(); setTimeout(()=>{ if(_armed===id) _armed=null; },6000);
  toast(t("err_lockout"),true); return false;
}
async function delKey(idx,b64){
  if(!confirmLockout("key"+idx+b64,CFG,(LAST_KEYS||[]).slice(1),LAST_PW)) return;
  // the line goes in as in apiIn(): not as an argument
  try{ ok(apiErr(await exec("echo "+shq(b64)+" | sh "+SH+" del-key "+shq(idx)+" -"))); toast(t("toast_key_removed")); }
  finally{ await loadKeys(); }
}
// An OpenSSH public key is "<type> <base64>": the blob is a chain of length-prefixed fields that
// starts with the same type and ends exactly at the last byte. A key cut short by a bad paste fails.
// Restrictions may stand before it, up to the first blank outside quotes; the backend judges those.
function validKey(line){
  const types=/^(ssh-(ed25519|rsa)|ecdsa-sha2-nistp\d+|sk-(ssh-ed25519|ecdsa-sha2-nistp256)@openssh\.com)$/;
  let [type,b64]=line.split(/\s+/);
  if(!types.test(type)) [type,b64]=line.replace(/^(?:[^\s"]|"(?:[^"\\]|\\.)*")+\s+/,"").split(/\s+/);
  if(!types.test(type)||!b64) return false;
  let raw; try{ raw=atob(b64); }catch(e){ return false; }
  let p=0,n=0,first="";
  while(p+4<=raw.length){
    let len=0; for(let i=0;i<4;i++) len=len*256+raw.charCodeAt(p+i);
    if(!n) first=raw.substr(p+4,len);
    p+=4+len; n++;
  }
  return p===raw.length && n>1 && first===type && (type!=="ssh-ed25519"||raw.length===51);
}
// the box is emptied only while it still holds what was sent: text put in meanwhile is the next key
async function addKey(){
  const text=$("#newKey").value, lines=text.split("\n").map(l=>l.trim()).filter(l=>l&&l[0]!=="#");
  if(!lines.length){ toast(t("keys_paste"),true); return; }
  if(!lines.every(validKey)) throw new Error(t("keys_invalid"));
  try{ for(const l of lines) ok(await apiIn("add-key",b64enc(l))); if($("#newKey").value===text) $("#newKey").value=""; toast(t("toast_key_added")); }
  finally{ await loadKeys(); }
}

/* ---- passwords ---- */
function renderPw(rows){
  renderList("#pwList",rows,"pw_empty",r=>{
    const u=b64dec(r); if(!u) return "";
    return `<li><span class="mono">${esc(u)}</span><button class="danger ghost" data-u="${esc(u)}">${esc(t("btn_remove"))}</button></li>`;
  });
  $("#pwList").querySelectorAll("[data-u]").forEach(b=>b.onclick=guard(()=>delPw(b.dataset.u),"pw"));
}
async function loadPw(){
  const n=++_pwSeq; let rows, err;
  try{ rows=ok(await api("list-pw")).split("\n").filter(Boolean); } catch(e){ rows=null; err=e; }
  if(n!==_pwSeq) return;
  LAST_PW=rows; if(err) toast(err.message,true);
  renderPw(LAST_PW);
}
async function delPw(user){
  if(!confirmLockout("pw"+user,CFG,LAST_KEYS,(LAST_PW||[]).filter(r=>b64dec(r)!==user))) return;
  try{ ok(await api("del-pw",user)); toast(t("toast_account_removed")); }
  finally{ await loadPw(); }
}
function scorePw(p){
  let s=0; if(p.length>=8)s++; if(p.length>=12)s++; if(p.length>=16)s++;
  if(/[a-z]/.test(p)&&/[A-Z]/.test(p))s++; if(/[0-9]/.test(p))s++; if(/[^A-Za-z0-9]/.test(p))s++;
  return Math.min(s,5);
}
const pwTooLong=p=>enc.encode(p).length>100;   // the server refuses more (DROPBEAR_MAX_PASSWORD_LEN, in bytes)
function updatePwMeter(){
  const p=$("#pwPass").value, p2=$("#pwPass2").value, sc=scorePw(p);
  const pct=[0,15,35,55,80,100][sc];
  const col=sc<=1?"var(--danger)":sc<=3?"var(--warn)":"var(--accent)";
  $("#pwBar").style.width=pct+"%"; $("#pwBar").style.background=col;
  $("#pwMeter").setAttribute("aria-valuenow",sc);
  let hint; if(p.length<12) hint=t("pw_hint_min");
  else if(p2&&p!==p2) hint=t("pw_hint_match");
  else if(pwTooLong(p)) hint=t("pw_hint_max");
  else hint=t("pw_s"+sc)+t("pw_hint_root");
  $("#pwHint").textContent=hint;
  $("#btnSetPw").disabled=!(p.length>=12 && !pwTooLong(p) && p===p2);
}
const PW_ITERATIONS=600000; // OWASP 2023 floor for PBKDF2-HMAC-SHA256; fixed, not user-tunable. The server reads the stored count per hash, so older hashes keep verifying.
async function pbkdf2Spec(password, iterations){
  const salt=crypto.getRandomValues(new Uint8Array(16));
  const key=await crypto.subtle.importKey("raw",enc.encode(password),"PBKDF2",false,["deriveBits"]);
  const bits=await crypto.subtle.deriveBits({name:"PBKDF2",hash:"SHA-256",salt,iterations},key,256);
  return "pbkdf2-sha256$"+iterations+"$"+hex(salt)+"$"+hex(new Uint8Array(bits));
}
async function setPw(){
  const user=$("#pwUser").value.trim(), p=$("#pwPass").value, p2=$("#pwPass2").value;
  const iter=PW_ITERATIONS;
  if(!/^[A-Za-z0-9_]+$/.test(user)){ toast(t("pw_invalid_user"),true); return; }
  if(p.length<12||pwTooLong(p)||p!==p2){ toast(t("pw_check"),true); return; }
  if(!(window.crypto&&crypto.subtle)){ toast(t("pw_nocrypto"),true); return; }
  $("#btnSetPw").disabled=true;
  try{
    const spec=await pbkdf2Spec(p,iter);
    ok(await apiIn("set-pw",b64enc(spec),user));
    if($("#pwPass").value===p) $("#pwPass").value="";   // as with a key: a password typed meanwhile is the next one
    if($("#pwPass2").value===p2) $("#pwPass2").value="";
    toast(t("toast_pw_set",{user:user})); await loadPw();
  }finally{ updatePwMeter(); }
}

/* ---- interface controls (theme/scale/language via window.Shell + window.I18N) ---- */
const THEME_GLYPH = { auto:"☼", dark:"☾", light:"☀" };
function syncThemeUI(){
  const mode = Shell.getTheme();
  const g = THEME_GLYPH[mode] || "☾";
  const name = t("theme_"+mode);
  const hb=$("#themeBtn"); if(hb){ hb.textContent=g; hb.setAttribute("aria-label", t("theme_title")+": "+name); }
  const sb=$("#themeCycle"); if(sb){ sb.textContent=g+" "+name; }
}
function buildLangSel(){
  const sel=$("#langSel"); if(!sel) return;
  const cur=I18N.detect();
  sel.innerHTML=I18N.AVAILABLE.map(c=>`<option value="${c}" ${c===cur?"selected":""}>${esc(Shell.langLabel(c))}</option>`).join("");
  sel.onchange=()=>{ I18N.set(sel.value).then(relocalize); };
}
function relocalize(){
  I18N.apply();                               // static [data-i18n]
  if(CFG) renderForm(collectForm());          // toggles/fields labels, keeping unsaved edits
  renderStatus(LAST_STATUS);                  // status strings
  renderKeys(LAST_KEYS); renderPw(LAST_PW);   // list rows (Remove, empty)
  updatePwMeter();                            // strength hint
  syncThemeUI();                              // theme name
}

/* ---- wire up ---- */
// one action at a time per group: a second tap is ignored until the first one has finished AND
// repainted, so it can never act on a stale list or restart the daemon twice. The buttons of a busy
// daemon group are disabled so that shows, except Stop: it is never dropped, it waits its turn.
const _busy=new Map(), _waiting=new Set();
function lockDaemonUI(on){
  ["#btnStart","#btnRestart","#btnRefresh","#btnReload"].forEach(x=>$(x).disabled=on);
  $("#btnSave").disabled=on||!CFG;   // no config read, nothing safe to save
}
function guard(fn,group,queue){
  const g=group||fn;
  return async function(){
    if(_busy.has(g)){
      if(!queue || _waiting.has(fn)) return;      // one waiting Stop is enough
      _waiting.add(fn); try{ while(_busy.has(g)) await _busy.get(g); } finally{ _waiting.delete(fn); }
    }
    let done; _busy.set(g,new Promise(r=>done=r));
    if(g==="daemon") lockDaemonUI(true);
    try{ await fn.apply(this,arguments); }
    catch(e){ toast(String(e&&e.message||e),true); }
    finally{ _busy.delete(g); if(g==="daemon") lockDaemonUI(false); done(); }
  };
}
const daemonAction=(verb,msg,queue)=>guard(async()=>{
  toast(t(msg)); $("#sMain").textContent="…";
  let err; try{ ok(await api(verb)); } catch(e){ err=e; }
  // a start reads the config anew, and with it which secret store is in use: the lists go with it
  await Promise.all([refreshStatus(),...(verb==="stop"?[]:[loadKeys(),loadPw()])]);
  // a restart with the daemon switched off only stops it: say why nothing is running
  if(!err && verb==="restart" && LAST_STATUS && LAST_STATUS.enabled!=="1") err=new Error(t("err_disabled"));
  if(!err && verb!=="stop") err=partialErr();
  if(err) throw err;
},"daemon",queue);
$("#btnStart").onclick=daemonAction("start","toast_starting");
$("#btnStop").onclick=daemonAction("stop","toast_stopping",true);
$("#btnRestart").onclick=daemonAction("restart","toast_restarting");
$("#btnRefresh").onclick=guard(refreshStatus,"daemon");
$("#btnSave").onclick=guard(saveConfig,"daemon");
$("#btnReload").onclick=guard(()=>loadConfig(),"daemon");
$("#btnAddKey").onclick=guard(addKey,"keys");
$("#btnSetPw").onclick=guard(setPw,"pw");
["#pwPass","#pwPass2"].forEach(s=>$(s).addEventListener("input",updatePwMeter));
$("#themeBtn").onclick=()=>{ Shell.cycleTheme(); syncThemeUI(); };
$("#themeCycle").onclick=()=>{ Shell.cycleTheme(); syncThemeUI(); };

/* ---- tabs (ARIA tablist: roving tabindex + arrow/Home/End keyboard nav) ---- */
const tabBtns=Array.from(document.querySelectorAll("#tabs [role=tab]"));
function selectTab(b,focus){
  const tgt=b.dataset.tab;
  tabBtns.forEach(x=>{ const on=x===b;
    x.classList.toggle("active",on); x.setAttribute("aria-selected",on?"true":"false"); x.tabIndex=on?0:-1; });
  document.querySelectorAll(".tabpanel").forEach(p=>p.classList.toggle("active",p.id==="tab-"+tgt));
  if(focus) b.focus();
}
tabBtns.forEach((b,i)=>{
  b.onclick=()=>selectTab(b);
  b.onkeydown=e=>{
    let j=null;
    if(e.key==="ArrowRight"||e.key==="ArrowDown") j=(i+1)%tabBtns.length;
    else if(e.key==="ArrowLeft"||e.key==="ArrowUp") j=(i-1+tabBtns.length)%tabBtns.length;
    else if(e.key==="Home") j=0; else if(e.key==="End") j=tabBtns.length-1;
    if(j!==null){ e.preventDefault(); selectTab(tabBtns[j],true); }
  };
});

/* ---- VDLU flashless updater ---- */
function vdluExec(cmd){
  return exec(cmd).then(r=>{ if(r.errno===0) return r.stdout; throw new Error((r.stderr||"").trim()||("rc="+r.errno)); },
    e=>{ throw e.timeout?"timeout":e; });   // the widget's own signal for "the answer was lost, not the command"
}
// VDLU panel translations: load the active language dict on demand (each file sets a global
// window.VDLU_I18N_<UPPER>), passed to VDLU.init({i18n}). English is the widget built-in default.
function loadVdluI18n(lang){
  return new Promise(function(resolve){
    if(!lang || lang==="en") return resolve(null);
    var g = (lang==="pt") ? "VDLU_I18N_PT_BR" : "VDLU_I18N_"+lang.toUpperCase();
    if(typeof window[g]!=="undefined") return resolve(window[g]);
    var s=document.createElement("script");
    s.src="vdlu-i18n/"+(lang==="pt"?"pt-BR":lang)+".js";
    s.onload=function(){ resolve(typeof window[g]!=="undefined"?window[g]:null); };
    s.onerror=function(){ resolve(null); };
    document.head.appendChild(s);
  });
}
let vdluLang=null;   // language the panel shows, null until it is mounted
async function initVdlu(){
  if(typeof VDLU==="undefined") return;
  const lang=I18N.detect(), dict=await loadVdluI18n(lang);
  VDLU.init({
    moduleDir:"/data/adb/modules/vddropbear",
    vdluDir:"/data/adb/vddropbear/vdlu",
    modid:"vddropbear",
    module:"VD Dropbear",
    exec:vdluExec,
    toast:m=>toast(m),
    i18n:dict||VDLU.i18n
  });
  VDLU.mountUpdatesPanel("vdlu-updates");
  VDLU.onWebUIOpen();
  vdluLang=lang;
  syncVdluLang();   // the language may have changed while the dictionary was loading
}
// Follow the page language, which i18n.js sets before it dispatches. The event fires several times
// per switch: rebuild the panel only on a real change, and only for the language still on screen.
async function syncVdluLang(){
  const lang=document.documentElement.lang;
  if(vdluLang===null || lang===vdluLang) return;
  const dict=await loadVdluI18n(lang);
  if(lang!==document.documentElement.lang || lang===vdluLang) return;
  vdluLang=lang;
  VDLU.applyI18n(dict||VDLU.i18n);
}
document.addEventListener("webui:i18n-applied", syncVdluLang);

/* ---- init ---- */
I18N.primeFromCache();     // paint cached translation (no English flash) before anything renders
buildLangSel();
csEnhance($("#langSel")); csEnhance($("#pwUser"));   // themed dropdowns (native <select> breaks the theme)
syncThemeUI();
updatePwMeter();
I18N.init().then(relocalize);   // independent of the backend: a slow bridge must not hold the language back
refreshStatus(); loadKeys(); loadPw();
guard(loadConfig,"daemon")();
initVdlu().catch(e=>toast(String(e&&e.message||e),true));
