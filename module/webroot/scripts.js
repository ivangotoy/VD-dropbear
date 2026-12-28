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
function exec(cmd, opts = {}) {
  return new Promise((resolve, reject) => {
    if (typeof ksu === "undefined" || !ksu.exec) {
      reject(new Error(t("err_webui")));
      return;
    }
    const cb = "__vddb_" + Date.now() + "_" + Math.floor(Math.random() * 1e6);
    window[cb] = (errno, stdout, stderr) => {
      try { delete window[cb]; } catch (e) { window[cb] = undefined; }
      resolve({ errno: Number(errno) || 0, stdout: stdout || "", stderr: stderr || "" });
    };
    try { ksu.exec(cmd, JSON.stringify(opts), cb); }
    catch (e) { try { delete window[cb]; } catch (_) { window[cb] = undefined; } reject(e); }
  });
}
// shell single-quote: the quoting, not a charset assumption, protects the ksu.exec string
const shq = s => "'" + String(s).replace(/'/g, "'\\''") + "'";
// a non-zero exit with no "err..."-prefixed stdout (backend died before printing) is
// surfaced as an error string, so callers that check startsWith("err") see the failure
function apiErr(r){ return (r.errno && !(r.stdout || "").trim().startsWith("err"))
  ? "err: command failed (exit " + r.errno + (r.stderr ? ": " + r.stderr.trim() : "") + ")" : r.stdout; }
async function api(verb, arg, arg2) {
  const cmd = "sh " + SH + " " + verb + (arg ? " " + shq(arg) : "") + (arg2 ? " " + shq(arg2) : "");
  return apiErr(await exec(cmd));
}
async function apiIn(verb, b64, arg) {
  const cmd = "printf %s '" + b64 + "' | sh " + SH + " " + verb + (arg ? " " + shq(arg) : "");
  return apiErr(await exec(cmd));
}

/* ---- helpers ---- */
const $ = s => document.querySelector(s);
const enc = new TextEncoder(), dec = new TextDecoder();
function b64enc(str){ const u=enc.encode(str); let s=""; u.forEach(b=>s+=String.fromCharCode(b)); return btoa(s); }
function b64dec(b64){ const s=atob(b64); const u=new Uint8Array(s.length); for(let i=0;i<s.length;i++)u[i]=s.charCodeAt(i); return dec.decode(u); }
let _toastTimer;
function toast(msg, err){ const el=$("#toast"); el.textContent=msg; el.className="toast show"+(err?" err":""); clearTimeout(_toastTimer); _toastTimer=setTimeout(()=>el.className="toast",2200); }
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
let CFG = {};
let LAST_KEYS = null, LAST_PW = null;   // raw rows cached so relocalize() can re-render without a re-fetch

/* ---- rendering ---- */
function renderForm(){
  $("#toggles").innerHTML = TOGGLES.map(k=>{
    const lab=esc(t("set_"+k)), help=th("set_"+k+"_help");
    return `<div class="toggle"><div><div class="tl">${lab}</div>${help?`<div class="help">${esc(help)}</div>`:""}</div>
      <label class="sw"><input type="checkbox" role="switch" aria-label="${lab}" data-k="${k}" ${CFG[k]==="1"?"checked":""}><span class="track"></span></label>
    </div>`;
  }).join("");
  $("#fields").innerHTML = FIELDS.map(f=>{
    const [k,type,extra]=f; const v=esc(CFG[k]||""); const lab=esc(t("set_"+k)); const help=th("set_"+k+"_help");
    let ctl;
    if(type==="select") ctl=`<select data-k="${k}" data-cs>${extra.map(o=>`<option ${CFG[k]===o?"selected":""}>${o}</option>`).join("")}</select>`;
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
    else out[k]=el.value;
  });
  return out;
}

/* ---- status ---- */
function parseKV(txt){ const o={}; txt.split("\n").forEach(l=>{const i=l.indexOf("=");if(i>0)o[l.slice(0,i)]=l.slice(i+1);}); return o; }
let LAST_STATUS = null;
function renderStatus(s){
  if(!s){ $("#sMain").textContent=t("status_unavailable"); return; }
  const run=s.running==="1";
  $("#dot").className="dot "+(run?"on":"off");
  $("#sMain").textContent=run?t("status_running"):t("status_stopped");
  $("#sPid").textContent=s.pid||"-";
  $("#sPort").textContent=s.port||"-";
  $("#sMode").textContent=(s.mode||"-")+" ("+(s.mode==="BFU"?t("status_mode_bfu"):t("status_mode_afu"))+")";
  $("#sCe").textContent=s.ce_ready==="1"?t("yes"):t("no");
  $("#sAbi").textContent=s.abi||"-"; $("#abiPill").textContent=s.abi||"-";
  $("#sStore").textContent=s.secret_dir||"-";
  $("#sListen").textContent=(run&&s.listen)||"-";   // configured binds, shown while running
  $("#sFp").textContent=s.hostkey_fp||t("status_fp_none");
  $("#sLog").textContent=(!run&&s.last_log)||"-";   // log text: never markup
  $("#verLine").textContent=t("brand_sub")+(s.version?" · "+s.version:"");
}
// an "err..." reply from the backend, trimmed; "" for any other reply
function errOf(out){ out=(out||"").trim(); return out.startsWith("err")?out:""; }
async function refreshStatus(){
  try { const out=await api("status"), e=errOf(out); if(e) throw new Error(e); LAST_STATUS=parseKV(out); }
  catch(e){ LAST_STATUS=null; toast(e.message,true); }
  renderStatus(LAST_STATUS);
}

/* ---- config load/save ---- */
async function loadConfig(){
  const txt=await api("get-config");
  // a failed read keeps the form as it was: an empty form saved would blank every key
  if(errOf(txt)){ toast(errOf(txt),true); return; }
  CFG={};
  txt.split("\n").forEach(l=>{ const p=l.split("\t"); if(p[0]) CFG[p[0]]=p[1]?b64dec(p[1]):""; });
  renderForm();
}
async function saveConfig(){
  // never save a form the config was not loaded into (it would write ENABLED=0 and blank every key)
  if(!Object.keys(CFG).length){ await loadConfig(); return; }
  const data=collectForm();
  const blob=Object.entries(data).map(([k,v])=>k+"="+v).join("\n");
  const out=await apiIn("set-config",b64enc(blob));
  if(out.trim().startsWith("err")){ toast(out.trim(),true); return; }
  toast(t("toast_saving"));
  const r=errOf(await api("restart")); if(r) toast(r,true);
  await refreshStatus(); await loadConfig();
}

/* ---- keys ---- */
function renderKeys(rows){
  const ul=$("#keyList");
  if(!rows || !rows.length){ ul.innerHTML=`<li class="empty">${esc(t("keys_empty"))}</li>`; return; }
  ul.innerHTML=rows.map(r=>{ const p=r.split("\t"); const idx=p[0]; const key=b64dec(p[1]);
    const label=key.length>54?key.slice(0,28)+"…"+key.slice(-16):key;
    return `<li><span class="mono">${esc(label)}</span><button class="danger ghost" data-del="${esc(idx)}" data-line="${esc(p[1])}">${esc(t("btn_remove"))}</button></li>`;
  }).join("");
  // the listed line goes along: the backend removes line idx only while it still is that line (else it
  // answers "err: key list changed, reload" and the list is read again)
  ul.querySelectorAll("[data-del]").forEach(b=>b.onclick=async()=>{ const o=await api("del-key",b.dataset.del,b.dataset.line); if(o.trim().startsWith("err")){ toast(o.trim(),true); loadKeys(); return; } toast(t("toast_key_removed")); loadKeys(); });
}
async function loadKeys(){
  const txt=await api("list-keys"); if(errOf(txt)){ toast(errOf(txt),true); return; }
  LAST_KEYS=txt.split("\n").filter(Boolean); renderKeys(LAST_KEYS);
}
async function addKey(){
  const v=$("#newKey").value.trim(); if(!v){ toast(t("keys_paste"),true); return; }
  const out=await apiIn("add-key",b64enc(v));
  if(out.trim().startsWith("err")){ toast(out.trim(),true); return; }
  $("#newKey").value=""; toast(t("toast_key_added")); loadKeys();
}

/* ---- passwords ---- */
function renderPw(rows){
  const ul=$("#pwList");
  if(!rows || !rows.length){ ul.innerHTML=`<li class="empty">${esc(t("pw_empty"))}</li>`; return; }
  ul.innerHTML=rows.map(r=>{ const u=b64dec(r);
    return `<li><span class="mono">${esc(u)}</span><button class="danger ghost" data-u="${esc(u)}">${esc(t("btn_remove"))}</button></li>`;
  }).join("");
  ul.querySelectorAll("[data-u]").forEach(b=>b.onclick=async()=>{ const o=await api("del-pw",b.dataset.u); if(o.trim().startsWith("err")){ toast(o.trim(),true); return; } toast(t("toast_account_removed")); loadPw(); });
}
async function loadPw(){
  const txt=await api("list-pw"); if(errOf(txt)){ toast(errOf(txt),true); return; }
  LAST_PW=txt.split("\n").filter(Boolean); renderPw(LAST_PW);
}
function scorePw(p){
  let s=0; if(p.length>=8)s++; if(p.length>=12)s++; if(p.length>=16)s++;
  if(/[a-z]/.test(p)&&/[A-Z]/.test(p))s++; if(/[0-9]/.test(p))s++; if(/[^A-Za-z0-9]/.test(p))s++;
  return Math.min(s,5);
}
function updatePwMeter(){
  const p=$("#pwPass").value, p2=$("#pwPass2").value, sc=scorePw(p);
  const pct=[0,15,35,55,80,100][sc];
  const col=sc<=1?"var(--danger)":sc<=3?"var(--warn)":"var(--accent)";
  $("#pwBar").style.width=pct+"%"; $("#pwBar").style.background=col;
  $("#pwMeter").setAttribute("aria-valuenow",sc);
  let hint; if(p.length<12) hint=t("pw_hint_min");
  else if(p2&&p!==p2) hint=t("pw_hint_match");
  else hint=t("pw_s"+sc)+t("pw_hint_root");
  $("#pwHint").textContent=hint;
  $("#btnSetPw").disabled=!(p.length>=12 && p===p2);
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
  if(p.length<12||p!==p2){ toast(t("pw_check"),true); return; }
  if(!(window.crypto&&crypto.subtle)){ toast(t("pw_nocrypto"),true); return; }
  $("#btnSetPw").disabled=true;
  try{
    const spec=await pbkdf2Spec(p,iter);
    const out=await apiIn("set-pw",b64enc(spec),user);
    if(out.trim().startsWith("err")){ toast(out.trim(),true); return; }
    $("#pwPass").value=""; $("#pwPass2").value=""; updatePwMeter();
    toast(t("toast_pw_set",{user:user})); loadPw();
  }catch(e){ toast(String(e.message||e),true); }
  finally{ updatePwMeter(); }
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
// aria-labels the i18n engine cannot reach (it handles text/placeholder/title, not aria-label)
function syncAria(){
  const nav=$("#tabs"); if(nav) nav.setAttribute("aria-label", t("nav_sections"));
  const m=$("#pwMeter"); if(m) m.setAttribute("aria-label", t("pw_strength"));
}
function buildLangSel(){
  const sel=$("#langSel"); if(!sel) return;
  const cur=(function(){ try{ return localStorage.getItem((window.__WEBUI_NS||"webui")+"_i18n_last")||I18N.detect(); }catch(e){ return "en"; } })();
  sel.innerHTML=I18N.AVAILABLE.map(c=>`<option value="${c}" ${c===cur?"selected":""}>${esc(Shell.langLabel(c))}</option>`).join("");
  sel.onchange=()=>{ I18N.set(sel.value).then(relocalize); };
}
function relocalize(){
  I18N.apply();                               // static [data-i18n]
  if(Object.keys(CFG).length) renderForm();   // toggles/fields labels
  renderStatus(LAST_STATUS);                  // status strings
  renderKeys(LAST_KEYS); renderPw(LAST_PW);   // list rows (Remove, empty)
  updatePwMeter();                            // strength hint
  syncThemeUI();                              // theme name
  syncAria();                                 // localized aria-labels
}

/* ---- wire up ---- */
// a lifecycle verb answers with the status; an "err..." answer is shown, then the status is read again
async function lifecycle(verb){ const e=errOf(await api(verb)); if(e) toast(e,true); refreshStatus(); }
$("#btnStart").onclick=()=>{ toast(t("toast_starting")); $("#sMain").textContent="…"; lifecycle("start"); };
$("#btnStop").onclick=()=>{ toast(t("toast_stopping")); lifecycle("stop"); };
$("#btnRestart").onclick=()=>{ toast(t("toast_restarting")); lifecycle("restart"); };
$("#btnRefresh").onclick=refreshStatus;
$("#btnSave").onclick=saveConfig;
$("#btnReload").onclick=loadConfig;
$("#btnAddKey").onclick=addKey;
$("#btnSetPw").onclick=setPw;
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
  return exec(cmd).then(r=>{ if(r.errno===0) return r.stdout; throw new Error((r.stderr||"").trim()||("rc="+r.errno)); });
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
async function initVdlu(){
  if(typeof VDLU==="undefined") return;
  var opts={
    moduleDir:"/data/adb/modules/vddropbear",
    vdluDir:"/data/adb/vddropbear/vdlu",
    modid:"vddropbear",
    module:"VD Dropbear",
    exec:vdluExec,
    toast:m=>toast(m)
  };
  var dict=await loadVdluI18n(I18N && I18N.detect());
  if(dict) opts.i18n=dict;
  VDLU.init(opts);
  VDLU.mountUpdatesPanel("vdlu-updates");
  VDLU.onWebUIOpen();
}
// re-localize the Updates panel when the UI language changes
document.addEventListener("webui:i18n-applied", async function(){
  if(typeof VDLU==="undefined" || typeof VDLU.applyI18n!=="function") return;
  var dict=await loadVdluI18n(I18N && I18N.detect());
  VDLU.applyI18n(dict || {});
});

/* ---- init ---- */
I18N.primeFromCache();     // paint cached translation (no English flash) before anything renders
buildLangSel();
csEnhance($("#langSel")); csEnhance($("#pwUser"));   // themed dropdowns (native <select> breaks the theme)
syncThemeUI();
syncAria();
(async function init(){
  try{
    await refreshStatus();
    await loadConfig();
    await loadKeys();
    await loadPw();
    updatePwMeter();
  }catch(e){ toast(String(e.message||e),true); }
  try{ await initVdlu(); }catch(e){}
  I18N.init().then(relocalize);   // detect + fetch the device language, then re-render dynamic content
})();
