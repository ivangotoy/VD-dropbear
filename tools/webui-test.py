#!/usr/bin/env python3
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Drive the WebUI in a real browser against a mocked root-manager bridge.
#
#  Copyright (C) 2026  VD171
#  SPDX-License-Identifier: Apache-2.0
#
#  Site           : https://vd171.ru
#  Site           : https://vd.priv8.ru
#  Site           : https://vd171.github.io/VD-Modules/
#  Source         : https://github.com/VD171/VD-dropbear
#  GitHub         : @VD171 https://github.com/VD171
#  XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
#  XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
#  Telegram       : @VD_Priv8 https://t.me/VD_Priv8
#  Channel        : @Priv8_VD https://t.me/Priv8_VD
#  Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
#  E-mail         : vd.priv8@pm.me
# ======================================================================
"""Behaviour tests for module/webroot: failed reads, double taps, language races, updater config.

Usage: python3 tools/webui-test.py [webroot]    exit 0 = all passed, 1 = a failure, 3 = cannot run here
Needs the playwright python package and a Chrome or Chromium it can start.
"""
import asyncio, base64, functools, http.server, json, os, sys, threading
try:
    from playwright.async_api import async_playwright
except ImportError:
    print("webui-test: playwright is not installed"); sys.exit(3)
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "module", "webroot")
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(s,*a):pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(H,directory=ROOT))
threading.Thread(target=srv.serve_forever,daemon=True).start()
URL=f'http://127.0.0.1:{srv.server_port}/index.html'
KEYS="ENABLED START_IN_BFU PORT LISTEN_LOOPBACK LISTEN_ALL LISTEN_IPV4 LISTEN_IPV6 LISTEN_ADDRESSES HIDE_IDENT IDENT_STRING PASSWORD_AUTH PUBKEY_AUTH MAX_AUTH_TRIES LOGIN_SHELL HOME_DIR EXTRA_ENV PASS_ENV IDLE_TIMEOUT KEEPALIVE ALLOW_LOCAL_FORWARD ALLOW_REMOTE_FORWARD GATEWAY_PORTS RECEIVE_WINDOW HOSTKEY_TYPE".split()
MOCK='''
window.__log=[];window.__o=%s;
if(window.__o.fastwd){const st=window.setTimeout;window.setTimeout=(f,ms,...a)=>st(f,ms===60000?300:ms,...a)}
window.ksu={exec(cmd,opts,cb){const o=window.__o;window.__log.push(cmd);o.n=o.n||{};
 const m=/vddb-webui\\.sh ([a-z-]+)(?: '([^']*)')?(?: '([^']*)')?/.exec(cmd);let out='',rc=0,d=o.delay||5;
 if(m){const v=m[1];o.n[v]=(o.n[v]||0)+1;
  if(o.throwOnce&&o.throwOnce[v]){delete o.throwOnce[v];throw new Error('bridge is gone')}
  if(o.never&&o.never[v])return;
  if(v==='stop')o.stopped=1;
  if(o.err&&o.err[v]&&!(o.errFrom&&o.n[v]<o.errFrom[v])){out=o.err[v];rc=1}
  else if(v==='get-config')out=Object.entries(o.cfg).map(([k,x])=>k+"\\t"+btoa(x)).join("\\n");
  else if(v==='status'||v==='start'||v==='stop'||v==='restart')out="running="+(o.stopped?0:1)+"\\nenabled=1\\npid=9\\nport=2222\\nmode=AFU\\nce_ready=1\\nabi=arm64-v8a\\nsecret_dir=/data/misc_ce/0/vddropbear/secret\\nhostkey_fp=SHA256:4Jm0bqk3Zr8yVnXw2uP1sTf6dGh9LaEoCi5RtUyWxQk\\nversion=v1"+(o.st?"\\n"+o.st:"");
  else if(v==='list-keys')out=o.keys.map((k,i)=>(i+1)+"\\t"+btoa(k)).join("\\n");
  else if(v==='del-key'){if(m[3]&&atob(m[3])!==o.keys[+m[2]-1]){out='err: list changed';rc=1}else{o.keys.splice(+m[2]-1,1);out='ok'}}
  else if(v==='list-pw')out=btoa('root'); else out='ok';
  if(o.slow&&o.slow[v])d=o.slow[v];
  if(o.slowOnce&&o.slowOnce[v]){d=o.slowOnce[v];delete o.slowOnce[v]}
 } else if(/journal\\.json/.test(cmd))out=o.journal?JSON.stringify(o.journal):'__VDLU_ABSENT__';
 else if(/__VDLU_END__/.test(cmd)){if(o.vcfgfail)rc=1;else out=o.vcfg+"\\n__VDLU_END__"}
 else if(/cat > .*VDLUEOF/s.test(cmd)){d=80;const b=cmd.split("'VDLUEOF'\\n")[1].split("VDLUEOF")[0];setTimeout(()=>{o.vcfg=b},d-1)}
 if(o.block){const e=performance.now()+o.block;while(performance.now()<e);window[cb](rc,out,'');return}
 setTimeout(()=>window[cb]&&window[cb](rc,out,''),d)}};
'''
def opts(**k):
    cfg={x:'1' if x in('ENABLED','LISTEN_LOOPBACK','PUBKEY_AUTH') else '0' for x in KEYS}
    cfg.update(PORT='2222',HOME_DIR='/data/adb',HOSTKEY_TYPE='ed25519',LISTEN_ADDRESSES='',LOGIN_SHELL='',EXTRA_ENV='',IDENT_STRING='',RECEIVE_WINDOW='')
    o=dict(cfg=cfg,keys=['ssh-ed25519 A','ssh-ed25519 B','ssh-ed25519 C'],vcfg='profile=hardened\nsource=https://x/y\nauto_on_webui_open=0\nauto_on_reboot=1\nsilent_update=0\n');o.update(k);return o
res=[]
def ck(n,ok,info=''):
    res.append(ok);print(('PASS ' if ok else 'FAIL ')+n,info)
async def main():
  async with async_playwright() as p:
    try: b=await p.chromium.launch(channel='chrome',headless=True)
    except Exception:
        try: b=await p.chromium.launch(headless=True)
        except Exception as e: print('webui-test: no browser:',str(e).splitlines()[0]);return 3
    async def pg(o,lang='en-US',wait=500,ls=None):
        c=await b.new_context(locale=lang,viewport={'width':400,'height':800});q=await c.new_page();q.errs=[]
        q.on('pageerror',lambda e:q.errs.append(str(e)))
        q.bad=[];q.on('response',lambda r:r.status>=400 and q.bad.append(f'{r.status} {r.url}'))
        await q.add_init_script("window.__csp=[];document.addEventListener('securitypolicyviolation',e=>__csp.push(e.violatedDirective+' '+e.blockedURI))")
        await q.add_init_script(MOCK%json.dumps(o))
        if ls: await q.add_init_script('if(!sessionStorage.x){sessionStorage.x=1;'+''.join(f'localStorage.setItem({json.dumps(k)},{json.dumps(v)});' for k,v in ls.items())+'}')
        await q.goto(URL);await q.wait_for_timeout(wait);return q
    js=lambda q,s:q.evaluate(s)
    # 1 failed get-config must never be savable as an all-off config
    q=await pg(opts(err={'get-config':'err: boom'}))
    await js(q,"document.querySelector('#btnSave').click()");await q.wait_for_timeout(300)
    w=[x for x in await js(q,'__log') if 'set-config' in x]
    ck('failed config read cannot be saved back',not w,(base64.b64decode(w[0].split("'")[1]).decode()[:40].replace('\n',' ') if w else ''))
    # 2 failed list
    q=await pg(opts(err={'list-keys':'err: secret dir','list-pw':'err: secret dir'}))
    ck('failed key list is not shown as blank',(await js(q,"document.querySelector('#keyList').textContent.trim()"))!='')
    ck('failed password list has no phantom row',(await js(q,"document.querySelectorAll('#pwList button').length"))==0)
    # 3 two quick removes
    q=await pg(opts(slow={'del-key':60,'list-keys':60}))
    await js(q,"(()=>{const b=document.querySelectorAll('#keyList button');b[0].click();b[1].click()})()");await q.wait_for_timeout(700)
    k=await js(q,'__o.keys');ck('two quick Remove taps never delete an untouched key','ssh-ed25519 C' in k,k)
    # 4 double save
    q=await pg(opts(slow={'restart':150}))
    await js(q,"(()=>{const s=document.querySelector('#btnSave');s.click();s.click()})()");await q.wait_for_timeout(900)
    n=len([x for x in await js(q,'__log') if ' restart' in x]);ck('double tap on Save restarts once',n==1,n)
    # 5 unsaved edits survive a language change
    q=await pg(opts());await js(q,"document.querySelector('[data-k=PORT]').value='2022'")
    await js(q,"I18N.set('de').then(relocalize)");await q.wait_for_timeout(500)
    v=await js(q,"document.querySelector('[data-k=PORT]').value");ck('unsaved edit survives language change',v=='2022',v)
    # 6 VDLU panel back to English
    a=await js(q,"document.querySelector('[data-a=check]').textContent")
    await js(q,"I18N.set('en').then(relocalize)");await q.wait_for_timeout(600)
    e=await js(q,"document.querySelector('[data-a=check]').textContent");ck('Updates panel returns to English',e=='Check for updates',(a,e))
    # 7 language race: slow de then en
    q=await pg(opts());await q.route('**/lang/de.json',lambda r:asyncio.create_task(slow(r)))
    async def slow(r): await asyncio.sleep(.4);await r.continue_()
    await js(q,"(()=>{I18N.set('de').then(relocalize);setTimeout(()=>I18N.set('en').then(relocalize),50)})()");await q.wait_for_timeout(1000)
    e=await js(q,"document.documentElement.lang");ck('late German fetch cannot override English',e=='en',e)
    # 8 VDLU config: two quick toggles
    q=await pg(opts());await js(q,"(()=>{document.querySelector('[data-cfg=silent_update]').click();document.querySelector('[data-cfg=auto_on_webui_open]').click()})()")
    await q.wait_for_timeout(700);v=await js(q,'__o.vcfg');ck('two quick updater toggles both persist','silent_update=1' in v and 'auto_on_webui_open=1' in v,v.replace('\n',' '))
    # 9 VDLU unreadable config
    q=await pg(opts(vcfgfail=1));await js(q,"document.querySelector('[data-cfg=silent_update]').click()");await q.wait_for_timeout(500)
    v=await js(q,'__o.vcfg');ck('unreadable updater config is not wiped','source=' in v,v.replace('\n',' '))
    # 10 stale ERROR journal on retry
    q=await pg(opts(journal={'state':'ERROR','error':'old failure','target':5,'phase':'fetch'}));await js(q,"VDLU.startUpdate()");await q.wait_for_timeout(500)
    v=await js(q,"document.querySelector('#vdlu-toast').textContent");ck('Retry does not show the previous error','old failure' not in v,v)
    # 11 status failure clears the green dot
    q=await pg(opts());await js(q,"(()=>{__o.err={status:'err: x'};document.querySelector('#btnRefresh').click()})()");await q.wait_for_timeout(300)
    v=await js(q,"document.querySelector('#dot').className");ck('failed status clears the running dot','on' not in v.split(),v)
    # 12 slow backend must not hold the language
    q=await pg(opts(slow={'status':3000}),lang='de-DE',wait=1200)
    v=await js(q,"document.documentElement.lang");ck('slow backend does not hold back the language',v=='de',v)
    # 13 every language renders clean, no raw key, no horizontal overflow
    bad=[]
    q=await pg(opts())
    for l in await js(q,'I18N.AVAILABLE'):
        await js(q,f"I18N.set('{l}').then(relocalize)");await q.wait_for_timeout(220)
        r=await js(q,"""(()=>{const o=[];document.querySelectorAll('[role=tab]').forEach(t=>{t.click();const w=document.documentElement.scrollWidth-innerWidth;if(w>1)o.push(t.dataset.tab+'+'+w)});
         document.querySelectorAll('[data-i18n]').forEach(e=>{if(e.textContent===e.dataset.i18n)o.push('raw '+e.dataset.i18n)});return o})()""")
        if r: bad.append((l,r))
    ck('22 languages: no raw key, no horizontal overflow',not bad,bad)
    # 14 a refused start is explained in the user's language, and the status is still refreshed
    q=await pg(opts(err={'start':'err: disabled'}),lang='pt-BR',wait=900)
    await js(q,"document.querySelector('#btnStart').click()");await q.wait_for_timeout(300)
    v=await js(q,"[document.querySelector('#toast').textContent,I18N.t('err_disabled'),document.querySelector('#sMain').textContent]")
    ck('a refused start is explained and translated',v[0]==v[1] and v[2]!='…',v)
    # 15 Save carries every setting unchanged
    q=await pg(opts());await js(q,"document.querySelector('#btnSave').click()");await q.wait_for_timeout(400)
    w=[x for x in await js(q,'__log') if 'set-config' in x];sent=dict(l.split('=',1) for l in base64.b64decode(w[0].split("'")[1]).decode().split('\n'))
    ck('Save sends back exactly the settings it read',sent==opts()['cfg'],{k:(v,sent.get(k)) for k,v in opts()['cfg'].items() if sent.get(k)!=v})
    # 16 Stop pressed during a Save must still happen, after it
    q=await pg(opts(slow={'restart':200}))
    await js(q,"(()=>{document.querySelector('#btnSave').click();document.querySelector('#btnStop').click()})()");await q.wait_for_timeout(200)
    dis=await js(q,"document.querySelector('#btnRestart').disabled");await q.wait_for_timeout(700)
    l=[x.split()[-1] for x in await js(q,'__log') if x.endswith((' restart',' stop'))];ck('Stop during a Save is queued, never dropped',l==['restart','stop'],l)
    ck('busy buttons are disabled, then enabled again',dis and not await js(q,"document.querySelector('#btnRestart').disabled||document.querySelector('#btnSave').disabled"))
    # 17 typing during the restart is kept
    q=await pg(opts(slow={'restart':300}));await js(q,"document.querySelector('#btnSave').click()");await q.wait_for_timeout(100)
    await js(q,"document.querySelector('[data-k=HOME_DIR]').value='/typed'");await q.wait_for_timeout(700)
    v=await js(q,"document.querySelector('[data-k=HOME_DIR]').value");ck('text typed during a Save is kept',v=='/typed',v)
    # 18 an invalid port never reaches the backend
    q=await pg(opts());await js(q,"document.querySelector('[data-k=PORT]').value='99999';document.querySelector('#btnSave').click()");await q.wait_for_timeout(300)
    w=[x for x in await js(q,'__log') if 'set-config' in x];ck('an invalid port is refused',not w and '65535' in await js(q,"document.querySelector('#toast').textContent"))
    # 19 keys are checked before they are sent, and every pasted line counts
    good=['ssh-ed25519 '+base64.b64encode(b'\0\0\0\x0bssh-ed25519\0\0\0 '+bytes([i])*32).decode()+' u@h' for i in (1,2)]
    q=await pg(opts());n=lambda:js(q,"__log.filter(x=>/ add-key/.test(x)).length")
    async def put(v): await js(q,"(v=>{document.querySelector('#newKey').value=v;document.querySelector('#btnAddKey').click()})("+json.dumps(v)+")");await q.wait_for_timeout(250)
    await put('ssh-ed25519 lixo%%%');await put(good[0][:60]);a=await n();await put('\n'.join(good));ck('a broken key is refused, two pasted keys are both added',a==0 and await n()==2,(a,await n()))
    # 20 locking everybody out takes a second tap
    q=await pg(opts(keys=['ssh-ed25519 A']));rm="document.querySelector('#keyList button').click()";d=lambda:js(q,"__log.filter(x=>/ del-key/.test(x)).length")
    await js(q,rm);await q.wait_for_timeout(60);await js(q,rm);await q.wait_for_timeout(900);a=await d();await js(q,rm);await q.wait_for_timeout(200);ck('removing the last key asks for a second, deliberate tap',a==0 and await d()==1,(a,await d()))
    # 21 a manager that blocks the page during each command: the freezes must not add up
    c=await b.new_context();q=await c.new_page();q.errs=[]
    await q.add_init_script(MOCK%json.dumps(opts(block=150))+"window.__gap=0;(()=>{let l=performance.now();const f=()=>{const n=performance.now();__gap=Math.max(__gap,n-l);l=n;requestAnimationFrame(f)};requestAnimationFrame(f)})();")
    await q.goto(URL);await q.wait_for_timeout(3000);g=await js(q,'Math.round(__gap)');n=len(await js(q,'__log'))
    ck('blocking commands never freeze the page together',n>=4 and g<300,f'{n} commands of 150 ms, longest freeze {g} ms')
    # 22 nothing the page runs may inherit the manager's umask 0
    q=await pg(opts());await js(q,"document.querySelector('[data-cfg=silent_update]').click()");await q.wait_for_timeout(400)
    l=[x for x in await js(q,'__log') if not x.startswith('umask 022; ')];ck('every command sets a safe umask',not l,l[:2])
    # 23 every list opens next to its field and inside the screen, at the largest scale, both directions
    bad=[];seen=0
    for l in ('en-US','ar'):
        q=await pg(opts(),lang=l,wait=900)
        await js(q,"(()=>{const r=document.querySelector('[data-scale]');r.value='1.2';for(const t of['input','change'])r.dispatchEvent(new Event(t,{bubbles:true}))})()")
        for t in await js(q,"[...document.querySelectorAll('.cs-trigger')].map(x=>x.id)"):
            r=await js(q,"""async id=>{const w=()=>new Promise(f=>setTimeout(f,250)),t=document.getElementById(id),v=t.closest('[role=tabpanel],.panel,section[id]');
              const b=[...document.querySelectorAll('[role=tab],.tab')].find(b=>v&&(b.getAttribute('aria-controls')===v.id||'tab-'+b.dataset.tab===v.id||b.dataset.tab===v.id));if(b)b.click();
              t.scrollIntoView({block:'center'});await w();t.click();await w();const p=document.querySelector('.cs-panel');if(!p)return null;await Promise.all(p.getAnimations().map(a=>a.finished.catch(()=>0)));
              const a=t.getBoundingClientRect(),c=p.getBoundingClientRect();t.click();
              return {vis:a.width>0,x:Math.abs(a.left-c.left),w:Math.abs(a.width-c.width),gap:Math.min(Math.abs(c.top-a.bottom),Math.abs(a.top-c.bottom)),inside:c.left>=-1&&c.right<=innerWidth+1&&c.top>=-1&&c.bottom<=innerHeight+1}}""".replace('async id=>','(async id=>')+')('+json.dumps(t)+')')
            seen+=1
            if not r or not r['vis'] or r['x']>3 or r['gap']>14 or not r['inside']: bad.append((l,t,r))
    ck('lists open in place at 120% scale',seen>=6 and not bad,bad[:2] or seen)
    # 24 English picked on a phone in another language, and the scale, stay after the page is reopened
    q=await pg(opts(),lang='pt-BR',wait=900);n0=await js(q,"document.documentElement.lang")
    await js(q,"(()=>{const r=document.querySelector('[data-scale]');r.value='1.2';for(const t of['input','change'])r.dispatchEvent(new Event(t,{bubbles:true}))})()")
    await js(q,"document.querySelector('#langSel')._csTrig.click()");await q.wait_for_timeout(200)
    await js(q,"[...document.querySelectorAll('.cs-opt')].find(x=>x.textContent.trim()==='English').click()");await q.wait_for_timeout(500)
    await q.reload();await q.wait_for_timeout(900)
    r=await js(q,"[document.documentElement.lang,document.querySelector('#langSel')._csTrig.textContent,document.querySelector('[data-a=check]').textContent,getComputedStyle(document.documentElement).getPropertyValue('--ui-scale').trim()]")
    ck('English and the scale stay after reopening',n0.startswith('pt') and r[0]=='en' and r[1]=='English' and r[3]=='1.2',(n0,r))
    # 25 Restart with the daemon switched off says why nothing is running
    q=await pg(opts(st='running=0\nenabled=0'),lang='pt-BR',wait=900)
    await js(q,"document.querySelector('#btnRestart').click()")
    for _ in range(160):      # wait_for_function needs eval, which the page's policy forbids
        if await js(q,"!document.querySelector('#btnRestart').disabled"): break
        await q.wait_for_timeout(50)
    v=await js(q,"[document.querySelector('#toast').textContent,I18N.t('err_disabled')]");ck('Restart of a disabled daemon is explained',v[0]==v[1],v)
    # 26 an error, and a long message, stay on screen long enough to be read
    v=await js(q,"[toastMs('ok',false),toastMs(I18N.t('err_lockout'),true),toastMs(I18N.t('err_restored'),true),toastMs('x'.repeat(900),true)]")
    ck('errors and long messages stay readable',v[0]==2200 and v[1]>=6000 and v[2]>v[1] and v[3]==9000,v)
    # 27 a switch mirrors in right-to-left languages: on is toward the end of the line
    pos="""(()=>{const o=[];document.querySelector('.sw').closest('.tabpanel').classList.add('active');for(const on of [true,false]){const t=[...document.querySelectorAll('.sw input')].find(i=>i.checked===on);if(!t)return null;
      const c=getComputedStyle(t.nextElementSibling,'::before');o.push(parseFloat(c.left)+new DOMMatrix(c.transform).m41+10)}return o})()"""
    v=[]
    for l in ('en','ar'):
        q=await pg(opts(),lang=l,wait=900);await q.add_style_tag(content='*{transition:none!important}');await q.wait_for_timeout(100);v.append(await js(q,pos))
    ck('switches mirror in right-to-left',bool(v[0] and v[1]) and v[0][0]>23>v[0][1] and v[1][0]<23<v[1][1],v)
    T="document.querySelector('#toast').textContent"
    # 28 a bridge that throws fails that one command, and the next one still runs
    q=await pg(opts(throwOnce={'start':1}))
    await js(q,"document.querySelector('#btnStart').click()");await q.wait_for_timeout(300)
    a=await js(q,T);await js(q,"document.querySelector('#btnRestart').click()");await q.wait_for_timeout(400)
    v=await js(q,"[__o.n.restart||0,document.querySelector('#btnStart').disabled]");ck('a throwing bridge does not hold back the next command','bridge is gone' in a and v==[1,False],(a,v))
    # 29 a bridge that never answers is reported, and the buttons come back
    q=await pg(opts(never={'start':1},fastwd=1))
    await js(q,"document.querySelector('#btnStart').click()");await q.wait_for_timeout(900)
    v=await js(q,"["+T+",I18N.t('err_timeout'),document.querySelector('#btnStart').disabled]");ck('a silent bridge is reported in time',v[0]==v[1] and v[2] is False,v)
    # 30 an older status that answers late does not repaint a newer one
    q=await pg(opts(slowOnce={'status':700}),wait=60)
    await js(q,"document.querySelector('#btnStop').click()");await q.wait_for_timeout(1200)
    v=await js(q,"[document.querySelector('#sMain').textContent,I18N.t('status_stopped')]");ck('a late status does not overwrite a newer one',v[0]==v[1],v)
    # 31 what the restart said is not replaced by a later failure of the reload
    q=await pg(opts(err={'restart':'err: previous settings restored','get-config':'err: boom'},errFrom={'get-config':2}))
    await js(q,"document.querySelector('#btnSave').click()");await q.wait_for_timeout(600)
    v=await js(q,"["+T+",I18N.t('err_restored')]");ck('Save reports the restart, not the reload after it',v[0]==v[1],v)
    # 32 a restart that failed is reported as such, also with the daemon switched off
    q=await pg(opts(err={'restart':'err: start failed'},st='enabled=0'))
    await js(q,"document.querySelector('#btnRestart').click()");await q.wait_for_timeout(500)
    v=await js(q,"["+T+",I18N.t('err_start')]");ck('a failed restart is not reported as disabled',v[0]==v[1],v)
    # 33 up without one of its addresses: said after a start, and shown in the status
    q=await pg(opts(st='listen_missing=192.168.1.5:2222'))
    await js(q,"document.querySelector('#btnStart').click()");await q.wait_for_timeout(400)
    v=await js(q,"["+T+",document.querySelector('#sMissRow').hidden,document.querySelector('#sMiss').textContent,getComputedStyle(document.querySelector('#sMissRow')).display]")
    ck('a missing address is reported and shown','192.168.1.5:2222' in v[0] and v[1] is False and v[2]=='192.168.1.5:2222' and v[3]!='none',v)
    q=await pg(opts());v=await js(q,"getComputedStyle(document.querySelector('#sMissRow')).display");ck('no missing address, no row',v=='none',v)
    # 34 several taps on Stop while a restart runs make one stop
    q=await pg(opts(slow={'restart':300}))
    await js(q,"(()=>{document.querySelector('#btnRestart').click();const s=document.querySelector('#btnStop');s.click();s.click();s.click()})()");await q.wait_for_timeout(1000)
    v=await js(q,"__o.n.stop");ck('repeated Stop taps make one stop',v==1,v)
    # 35 the page declares its icon and asks for nothing that is not there
    q=await pg(opts())
    v=await js(q,"(async()=>{const l=document.querySelector('link[rel=icon]');if(!l)return 'no icon';const r=await fetch(l.href);return r.status+' '+(r.headers.get('content-type')||'')})()")
    ck('the page icon exists and nothing is missing',v.startswith('200 image/') and not q.bad,(v,q.bad))
    # 36 the policy is in the page too (some managers do not read config.json), it blocks inline code and the page itself never trips it
    q=await pg(opts(),lang='ar',wait=900)
    for x in range(await js(q,"document.querySelectorAll('.tabs button').length")):
        await js(q,f"document.querySelectorAll('.tabs button')[{x}].click()");await q.wait_for_timeout(60)
    v=await js(q,"""(async()=>{const own=[...__csp],m=document.querySelector('meta[http-equiv="Content-Security-Policy"]');const c=await (await fetch('config.json')).json();
      const s=document.createElement('script');s.textContent='window.__inline=1';document.body.appendChild(s);await new Promise(r=>setTimeout(r,100));
      return [!!m&&m.content===c.contentSecurityPolicy,own,window.__inline||0]})()""")
    ck('the policy is in the page, blocks inline code and is never tripped',v==[True,[],0],v)
    # 37 a phone held sideways: every open list stays on screen and its last option can be reached
    bad=[]
    for l in ('en-US','ar'):
        for h in (360,280):
            q=await pg(opts(),lang=l,wait=900);await q.set_viewport_size({'width':760,'height':h})
            v=await js(q,"""(async()=>{const w=()=>new Promise(r=>setTimeout(r,60)),out=[];let n=0;for(const tab of document.querySelectorAll('.tabs button')){tab.click();await w();
              for(const s of document.querySelectorAll('select')){
              const t=s._csTrig;if(!t||!t.offsetParent)continue;n+=s.id==='langSel';t.scrollIntoView({block:'center'});await w();t.click();await w();
              const p=document.querySelector('.cs-panel');if(!p){out.push(s.id+' did not open');continue}
              await Promise.all(p.getAnimations().map(a=>a.finished.catch(()=>0)));
              const b=p.getBoundingClientRect(),o=[...p.querySelectorAll('.cs-opt')].pop();o.scrollIntoView({block:'nearest'});await w();
              const e=o.getBoundingClientRect(),hit=document.elementFromPoint(e.left+e.width/2,e.top+e.height/2);
              if(b.top<0||b.bottom>innerHeight||!o.contains(hit))out.push([s.id,Math.round(b.top),Math.round(b.bottom),innerHeight]);
              t.click();await w()}}
              if(!n)out.push('language list never opened');return out})()""")
            if v: bad.append((l,h,v))
    ck('phone held sideways: every list fits and its last option is reachable',not bad,bad)
    # 38 on a phone, dragging a list past either end, or one too short to scroll, moves nothing behind it and keeps it open
    bad=[];c=await b.new_context(locale='pt-BR',viewport={'width':860,'height':390},is_mobile=True,has_touch=True);q=await c.new_page();q.errs=[]
    q.on('pageerror',lambda e:q.errs.append(str(e)));await q.add_init_script(MOCK%json.dumps(opts()));await q.goto(URL);await q.wait_for_timeout(900)
    cdp=await c.new_cdp_session(q);touch=lambda k,*p:cdp.send('Input.dispatchTouchEvent',{'type':'touch'+k,'touchPoints':[{'x':x,'y':y} for x,y in p]})
    for sel,end in (('langSel','bottom'),('langSel','top'),('pwUser','bottom'),('pwUser','top')):
        r=await js(q,"""(async([id,end])=>{const w=t=>new Promise(r=>setTimeout(r,t)),s=document.getElementById(id),t=s._csTrig;
          for(const x of document.querySelectorAll('.tabs button')){x.click();await w(60);if(t.offsetParent)break}
          t.scrollIntoView({block:'center'});await w(80);t.click();await w(350);const p=document.querySelector('.cs-panel');if(!p)return null;
          p.scrollTop=end==='top'?0:p.scrollHeight;await w(80);const r=p.getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2,scrollY]})("""+json.dumps([sel,end])+")")
        if not r: bad.append((sel,end,'did not open'));continue
        d=60 if end=='top' else -60
        for _ in range(2):
            await touch('Start',(r[0],r[1]))
            for n in range(1,9): await touch('Move',(r[0],r[1]+d*n/8));await q.wait_for_timeout(8)
            await touch('End');await q.wait_for_timeout(200)
        v=await js(q,"[!!document.querySelector('.cs-panel'),scrollY]")
        if not v[0] or abs(v[1]-r[2])>1: bad.append((sel,end,v,r[2]))
        if v[0]: await js(q,"document.getElementById('"+sel+"')._csTrig.click()");await q.wait_for_timeout(80)
    ck('dragging past the end of a list keeps it open and the page still',not bad,bad)
    ck('no uncaught page error',not q.errs,q.errs)
    await b.close()
rc=asyncio.run(main())
if rc: sys.exit(rc)
print(sum(res),'/',len(res));sys.exit(0 if all(res) else 1)
