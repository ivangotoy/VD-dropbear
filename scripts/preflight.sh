#!/usr/bin/env bash
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Release preflight: one command that fails if ANY release surface is out of
#  sync. Built because the update.json manifest silently stayed at v1.02 while
#  the module reached v1.06 (the ritual bumped module.prop and forgot the rest).
#  Run it before every release; a non-zero exit means DO NOT ship.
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
set -u
cd "$(dirname "$0")/.." || exit 2
ROOT=$(pwd)
fail=0
ok()   { printf '  \033[32mOK\033[0m   %s\n' "$1"; }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$1"; fail=1; }
info() { printf '  --   %s\n' "$1"; }

echo "VD Dropbear release preflight ($ROOT)"

# 1. Version alignment across EVERY surface (the recurring drift).
echo "[1] version surfaces aligned"
mp_v=$(sed -n 's/^version=//p'     module/module.prop)
mp_c=$(sed -n 's/^versionCode=//p' module/module.prop)
read uj_v uj_c  <<EOF
$(python3 -c "import json;d=json.load(open('module/update.json'));print(d['version'],d['versionCode'])" 2>/dev/null)
EOF
read bl_v bl_c  <<EOF
$(python3 -c "import json;d=json.load(open('module/vdlu/baseline.json'));print(d['version_name'],d['version'])" 2>/dev/null)
EOF
cl_v=$(grep -m1 -oE '## \[v[0-9.]+\]' CHANGELOG.md | grep -oE 'v[0-9.]+')
info "module.prop=$mp_v/$mp_c  update.json=$uj_v/$uj_c  baseline=$bl_v/$bl_c  CHANGELOG=$cl_v"
[ -n "$mp_v" ] && [ "$uj_v" = "$mp_v" ] && [ "$bl_v" = "$mp_v" ] && [ "$cl_v" = "$mp_v" ] \
  && ok "version_name consistent ($mp_v)" || bad "version_name drift (see above)"
[ "$mp_c" = "$uj_c" ] && [ "$mp_c" = "$bl_c" ] \
  && ok "versionCode consistent ($mp_c)" || bad "versionCode drift ($mp_c/$uj_c/$bl_c)"
case "$mp_c" in ''|*[!0-9]*) bad "versionCode not numeric" ;; esac

# 2. Committed binaries match their provenance (the gate the CI also runs).
echo "[2] committed binaries vs provenance"
if [ -f module/bin/PROVENANCE.json ]; then
  python3 - <<'PY' && ok "all bin sha256 match PROVENANCE.json" || bad "provenance MISMATCH"
import json,hashlib,os,sys
d=json.load(open('module/bin/PROVENANCE.json'))
want=[f'module/bin/{a}/{b}' for b,m in d['binaries'].items() for a in m['abi']]
want+=sorted({f'module/bin/{a}/PROVENANCE.json' for m in d['binaries'].values() for a in m['abi']})
gone=[p for p in want if not os.path.isfile(p)]
for p in gone: print('     missing:',p)
if gone: sys.exit(1)
bad=[f'{a}/{b}' for b,m in d['binaries'].items() for a,i in m['abi'].items()
     if hashlib.sha256(open(f'module/bin/{a}/{b}','rb').read()).hexdigest()!=i['sha256']]
# the copy beside each ABI's binaries must say the same
for a in sorted({a for m in d['binaries'].values() for a in m['abi']}):
    for b in json.load(open(f'module/bin/{a}/PROVENANCE.json'))['binaries']:
        raw=open(f"module/bin/{a}/{b['file']}",'rb').read()
        if hashlib.sha256(raw).hexdigest()!=b['sha256'] or len(raw)!=b['bytes']: bad.append(f"{a}/PROVENANCE.json: {b['file']}")
for x in bad: print('    ',x)
sys.exit(1 if bad else 0)
PY
elif [ -f .forgejo/module-ci.sh ]; then bad "module/bin/PROVENANCE.json is missing, the release build stops without it"
else info "no module/bin (slim build without committed bins)"; fi
# Naming-provenance audit over EVERY bundled binary (module/bin/ AND module/vdlu/verify/ per-ABI):
# each must be named in a PROVENANCE.json beside it. [2] hashes module/bin/ only, this
# adds the vdlu/verify/ verify binaries that the module/bin/ loop never reaches.
if [ -x .github/scripts/provenance-check.sh ]; then
  sh .github/scripts/provenance-check.sh module >/dev/null 2>&1 \
    && ok "every bundled binary (bin/ + vdlu/verify/) named in a PROVENANCE.json" \
    || bad "a bundled binary lacks naming provenance (see provenance-check.sh)"
fi

# fork: build() copies the updater's curl into the zip and refuses one that is not the one named there.
if [ -f .forgejo/vdlu/PROVENANCE.json ]; then
  python3 - <<'PY' && ok "the updater's curl matches .forgejo/vdlu/PROVENANCE.json" || bad "curl differs from .forgejo/vdlu/PROVENANCE.json (see above)"
import json,hashlib,os,sys
def sha(p): return hashlib.sha256(open(p,'rb').read()).hexdigest() if os.path.isfile(p) else 'missing'
bad=[k for k,v in json.load(open('.forgejo/vdlu/PROVENANCE.json'))['files'].items() if k.startswith('curl/') and sha('.forgejo/vdlu/'+k)!=v['sha256']]
for x in bad: print('    ',x)
sys.exit(1 if bad else 0)
PY
fi

# service.sh repeats these because the feed never updates vdlu/: the two must not drift apart.
for kv in $(sed -n 's/^    for _kv in \(.*\); do$/\1/p' module/service.sh); do
  grep -qxF "$kv" module/vdlu/config.default || bad "service.sh repairs the updater config with $kv, config.default says otherwise"
done

# 3. baseline.json IS a fresh pack of the current tree: signed, versionCode matches module.prop,
#    and every listed file's raw sha256 matches the committed tree (module/<path>, with a repo-root
#    fallback for the notices CI copies into module/). A baseline that lags the tree would ship an OTA
#    manifest mismatching the zip (a broken or reverting update), so this FAILS until repack-baseline.sh
#    is re-run. Expected RED on a dev tree with staged, not-yet-repacked changes (re-pack at release prep).
#    fork: with .forgejo/module-ci.sh present the drift is only listed. The baseline here is upstream's,
#    for upstream's bytes; the fork's build() drops it and its release packs and signs its own.
echo "[3] baseline.json signed + versionCode + per-file tree-hash"
python3 - <<'PY' && ok "baseline signed + versionCode, file hashes checked" || bad "baseline stale/unsigned (re-run scripts/repack-baseline.sh before release)"
import json,sys,hashlib,os
d=json.load(open('module/vdlu/baseline.json'))
mp=dict((k.strip(),v.strip()) for k,v in
        (l.rstrip('\n').split('=',1) for l in open('module/module.prop') if '=' in l))
errs=[]
d.get('sig') or errs.append('baseline unsigned')
str(d.get('version'))==mp.get('versionCode') or errs.append(f"versionCode {d.get('version')} != module.prop {mp.get('versionCode')}")
drift=[]
for e in d.get('files',[]):
    p=e['path']; h=None
    for cand in (f'module/{p}', p):
        if os.path.exists(cand): h=hashlib.sha256(open(cand,'rb').read()).hexdigest(); break
    if h is None: drift.append(f'{p} (missing)')
    elif h!=e.get('sha256'): drift.append(p)
fork=os.path.exists('.forgejo/module-ci.sh')
drift and not fork and errs.append(f'{len(drift)} file(s) differ from the signed baseline (re-pack):')
for x in errs: print('   ',x)
if drift and fork: print(f'    {len(drift)} file(s) differ from upstream\'s baseline (the fork\'s release signs its own)')
for x in drift[:30]: print('     -',x)
sys.exit(1 if errs else 0)
PY

# 4. Zero broken relative markdown links (excl. third-party build artifacts).
echo "[4] markdown links resolve"
python3 - <<'PY' && ok "0 broken relative links" || bad "broken relative links (see list)"
import re,os,urllib.parse,sys
pat=re.compile(r'\[([^\]]*)\]\(([^)]+)\)'); code=re.compile(r'`[^`]*`'); b=[]
for dp,_,fn in os.walk('.'):
    if '/.git' in dp or '/build' in dp: continue
    for f in (x for x in fn if x.endswith('.md')):
        p=os.path.join(dp,f)
        for i,l in enumerate(open(p,encoding='utf-8',errors='replace'),1):
            for _,t in pat.findall(code.sub('',l)):
                if re.match(r'^(https?:|mailto:|#)',t): continue
                q=urllib.parse.unquote(t.split('#')[0])
                if q and not os.path.exists(os.path.join(dp,q)): b.append(f'{p}:{i} -> {t}')
for x in b[:20]: print('   ',x)
sys.exit(1 if b else 0)
PY

# 5. No legacy `in` Indonesian language code (migrated to ISO `id`).
echo "[5] no legacy 'in' language code"
hits=$(grep -rlE 'README\.in\.md|docs/in/|\]\(in/|wiki/in-|^  in\) printf|"hi", "in"|hi in it' \
         README*.md docs/ .github/scripts/ 2>/dev/null | grep -v '/build/' | wc -l | tr -d ' ')
[ "$hits" = 0 ] && ok "0 legacy 'in' code refs" || { bad "$hits file(s) still use legacy 'in' code"; }

# 6. The canonical nav/footer generator is idempotent on the current tree.
echo "[6] gen-doc-nav idempotent"
if [ -f .github/scripts/gen-doc-nav.py ]; then
  out=$(python3 .github/scripts/gen-doc-nav.py . 2>&1)
  echo "$out" | grep -qE '^gen-doc-nav: (0 [a-z]+\(s\), )*0 [a-z]+\(s\) updated$' \
    && ok "nav/footer already canonical ($out)" || bad "nav/footer not idempotent ($out), commit the regen"
else info "no gen-doc-nav.py"; fi

# 7. Scripts parse.
echo "[7] scripts parse"
sherr=0
for s in module/common/*.sh module/*.sh module/.vd/*.sh module/vdlu/update.sh module/vdlu/vdlu-verify scripts/*.sh .github/scripts/*.sh; do
  [ -f "$s" ] || continue; sh -n "$s" 2>/dev/null || { bad "sh -n failed: $s"; sherr=1; }
done
[ "$sherr" = 0 ] && ok "all shell scripts pass sh -n"
if command -v node >/dev/null; then
  jserr=0
  for j in module/webroot/*.js module/webroot/lang/*.js module/webroot/vdlu-i18n/*.js; do
    [ -f "$j" ] || continue
    node --check "$j" 2>/dev/null || { bad "JS syntax error: $j"; jserr=1; }
  done
  [ "$jserr" = 0 ] && ok "all webroot JS parses (node --check)"
else
  info "node not found, skipped webroot JS check"
fi
if command -v python3 >/dev/null; then
  jsonerr=0
  for jq in module/webroot/lang/*.json module/webroot/config.json; do
    [ -f "$jq" ] || continue
    python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$jq" 2>/dev/null || { bad "invalid JSON: $jq"; jsonerr=1; }
  done
  [ "$jsonerr" = 0 ] && ok "all lang/*.json + config.json valid"
  # a string the page asks for but English lacks would show its raw key name in every language
  miss=$(python3 - <<'PY'
import json,re
w='module/webroot/'; en=json.load(open(w+'lang/en.json'))
js=open(w+'scripts.js').read(); html=open(w+'index.html').read()
used=set(re.findall(r'\bt\("([a-z][A-Za-z0-9_]+)"\s*[,)]',js))|set(re.findall(r'data-i18n(?:-ph|-title|-aria)?="([^"]+)"',html))
used|=set(re.findall(r'"((?:toast|err|keys|pw)_[a-z_]{2,})"',js))
used={k for k in used if not k.endswith('_')}|{'set_'+k for k in re.findall(r'"([A-Z][A-Z0-9_]+)"',js.split('const TOGGLES')[1].split('];\nlet CFG')[0])}
print(' '.join(sorted(k for k in used if not en.get(k))))
PY
)
  [ -z "$miss" ] && ok "every string the page uses exists in English" || bad "missing strings: $miss"
fi

# A rollback must never leave the daemon more open than a config the user chose to run.
rb=$(sh tools/rollback-test.sh 2>&1) && ok "start logic tests (rollback, retry at boot)" || { bad "start logic tests:"; echo "$rb" | grep -v '^ok'; }

# The page itself, in a real browser: syntax checks cannot see a wrong flow.
python3 tools/webui-test.py >"${TMPDIR:-/tmp}/vddb-webui-test.$$" 2>&1; ui=$?
case "$ui" in
  0) ok "WebUI behaviour tests ($(tail -1 "${TMPDIR:-/tmp}/vddb-webui-test.$$") passed)" ;;
  3) info "WebUI behaviour tests skipped ($(tail -1 "${TMPDIR:-/tmp}/vddb-webui-test.$$"))" ;;
  *) bad "WebUI behaviour tests:"; grep -v '^PASS' "${TMPDIR:-/tmp}/vddb-webui-test.$$" ;;
esac
rm -f "${TMPDIR:-/tmp}/vddb-webui-test.$$"

# 8. Every GitHub release must be authored by github-actions[bot], never a human
#    (auditability). Two ways it
#    regresses: `draft: true` (then a human clicks "Publish" in the UI and the release
#    is attributed to them) or a PAT on the release step (attributed to that user).
#    The default GITHUB_TOKEN publishing a non-draft release authors it as the bot.
echo "[8] release workflow = github-actions[bot]"
rel_bad=0
for wf in .github/workflows/*.yml .github/workflows/*.yaml; do
  [ -f "$wf" ] || continue
  grep -qE 'action-gh-release|gh release create' "$wf" || continue
  grep -qE '^[[:space:]]*draft:[[:space:]]*true' "$wf" \
    && { bad "draft: true in $(basename "$wf") (a UI publish attributes the release to a human)"; rel_bad=1; }
  grep -iE '^[[:space:]]*(token|GH_TOKEN|GITHUB_TOKEN):' "$wf" | grep -ivE 'github\.token|secrets\.GITHUB_TOKEN' | grep -q . \
    && { bad "custom release token in $(basename "$wf") (a PAT attributes the release to a user; use the default GITHUB_TOKEN)"; rel_bad=1; }
done
[ "$rel_bad" = 0 ] && ok "release workflow publishes direct as github-actions[bot] (no draft, no PAT)"

echo
[ "$fail" = 0 ] && { echo "PREFLIGHT: PASS, safe to release"; exit 0; } \
                || { echo "PREFLIGHT: FAIL, fix the above before releasing"; exit 1; }
