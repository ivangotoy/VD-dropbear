#!/bin/sh
# VD Dropbear module test suite: POSIX sh, no dependencies beyond a POSIX userland
# (cases that run the WebUI page JS need node, those that run the whole page a Chrome or Chromium too; cases that run the fork's build and release code,
# workflow steps or the maintainer scripts need bash, python3, git, zip or unzip, as each case
# states; a case is reported as SKIP when a tool it needs is missing).
#   sh tests/run.sh
# Runs the real module scripts (common/vddropbear.sh, common/vddb-webui.sh, service.sh,
# action.sh, customize.sh, uninstall.sh) from a copy of module/ under $TMPDIR, against
# PATH stubs (getprop, pgrep, pkill), stub binaries in bin/x86_64 (vddropbear = a fake
# daemon script that records its argv/env, dropbearkey, toybox) and a fake root
# (VDDB_ROOT) holding data/adb, data/misc_ce/0 and dev. The repository tree is only read.
# Exit status is non-zero if any case fails.

REPO=$(cd "$(dirname "$0")/.." && pwd)
BASE=$(mktemp -d "${TMPDIR:-/tmp}/vddb-tests.XXXXXX") || { echo "mktemp failed"; exit 1; }
PASS=0 FAIL=0 SKIP=0 FAILED=""

# --- fake process helpers ------------------------------------------------------
# pids of live fake daemons of this run (comm vddropbear, cmdline under $BASE)
fake_pids() {
    for _d in /proc/[0-9]*; do
        [ "$(cat "$_d/comm" 2>/dev/null)" = vddropbear ] || continue
        tr '\0' ' ' < "$_d/cmdline" 2>/dev/null | grep -qF "${W:-$BASE}" || continue    # in a case: its own only
        echo "${_d#/proc/}"
    done | sort -n
}
kill_fakes() { for _p in $(fake_pids); do kill -9 "$_p" 2>/dev/null; done; }
cleanup() { kill_fakes; rm -rf "$BASE"; }
trap cleanup EXIT
trap 'exit 1' INT TERM

# wait_for <shell condition>: poll up to ~5 s
wait_for() {
    _n=0
    while [ "$_n" -lt 50 ]; do
        eval "$1" && return 0
        sleep 0.1; _n=$((_n + 1))
    done
    return 1
}

# --- per-case setup ------------------------------------------------------------
setup() {
    W=$(mktemp -d "$BASE/case.XXXXXX")
    MOD=$W/mod ROOT=$W/root STUB=$W/stub FAKE=$W/fake
    mkdir -p "$MOD" "$ROOT/data/adb" "$ROOT/data/misc_ce/0" "$ROOT/dev" "$STUB" "$FAKE"
    # module copy without the VDLU updater (vdlu/, webroot/vdlu.* and, in a built tree, their .sha256
    # companions: own cases below, so service.sh starts no update run here), with its own stub binaries
    (cd "$REPO/module" && tar -cf - --exclude=./bin --exclude=./vdlu --exclude='./webroot/vdlu.*' .) | (cd "$MOD" && tar -xf -)
    mkdir -p "$MOD/bin/x86_64"
    B=$MOD/bin/x86_64
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=true\n' > "$W/props"

    cat > "$STUB/getprop" <<EOF
#!/bin/sh
sed -n "s/^\$1=//p" "$W/props" | head -n1
EOF
    cat > "$STUB/pgrep" <<EOF
#!/bin/sh
[ "\$1" = -x ] && shift
for d in /proc/[0-9]*; do
    [ "\$(cat "\$d/comm" 2>/dev/null)" = "\$1" ] || continue
    tr '\\0' ' ' < "\$d/cmdline" 2>/dev/null | grep -qF "$BASE" || continue
    echo "\${d#/proc/}"
done | sort -n
EOF
    cat > "$STUB/pkill" <<EOF
#!/bin/sh
for p in \$("$STUB/pgrep" "\$@"); do kill "\$p" 2>/dev/null; done
EOF
    # fake daemon: records argv + env, spawns "\$sessions" session children (same comm, ppid = listener)
    cat > "$B/vddropbear" <<EOF
#!/bin/sh
if [ "\$1" = __session ]; then while :; do sleep 1; done; fi
# one listener per "port": an atomic lock dir owned by a live listener, like a bind
while ! mkdir "$FAKE/port" 2>/dev/null; do
    o=\$(cat "$FAKE/port/owner" 2>/dev/null)
    if [ -n "\$o" ] && [ "\$(cat /proc/\$o/comm 2>/dev/null)" = vddropbear ]; then
        echo "\$\$" >> "$FAKE/bind-failed"; exit 1
    fi
    [ -n "\$o" ] || { sleep 0.05; [ -n "\$(cat "$FAKE/port/owner" 2>/dev/null)" ] && continue; }
    rm -rf "$FAKE/port"
done
echo "\$\$" > "$FAKE/port/owner"
# like the real server: the file named by -P is written once the port is held
_a=""; for a in "\$@"; do [ "\$_a" != -P ] || echo "\$\$" > "\$a"; _a=\$a; done
for a in "\$@"; do printf '%s\n' "\$a"; done > "$FAKE/argv.\$\$"
env | grep -E '^(DROPBEAR_[A-Z_]*|HOME|PATH|SHELL|FOO|BAZ|PORT)=' > "$FAKE/env.\$\$"
echo "\$\$" >> "$FAKE/started"
n=\$(cat "$FAKE/sessions" 2>/dev/null || echo 0); i=0
while [ "\$i" -lt "\$n" ]; do "\$0" __session & echo "\$!" >> "$FAKE/session-pids"; i=\$((i + 1)); done
while :; do sleep 1; done
EOF
    # dropbearkey: like the real one it refuses to overwrite an existing file
    cat > "$B/dropbearkey" <<EOF
#!/bin/sh
echo "\$*" >> "$FAKE/keygen.log"
case "\$1" in
  -t) [ -e "\$4" ] && { echo "file exists" >&2; exit 1; }
      printf 'FAKEKEY %s\n' "\$2" > "\$4"; chmod 600 "\$4" ;;
  -y) echo "Public key portion is:"; echo "ssh-ed25519 AAAAexample"; echo "Fingerprint: sha256:FAKEFP" ;;
esac
EOF
    # toybox: setsid waits "$FAKE/setsid-delay" seconds first when that file exists (a slow launcher)
    cat > "$B/toybox" <<EOF
#!/bin/sh
c=\$1; shift
case "\$c" in
  sleep) exec sleep "\$@" ;;
  setsid) [ -s "$FAKE/setsid-delay" ] && sleep "\$(cat "$FAKE/setsid-delay")"; exec "\$@" ;;
  *) exit 1 ;;
esac
EOF
    for t in scp rsync sftp-server; do printf '#!/bin/sh\n' > "$B/$t"; done
    chmod 755 "$STUB"/* "$B"/*
    mkdir -p "$ROOT/data/adb/vddropbear/state"   # as customize.sh leaves it
    PATH="$STUB:$PATH" VDDB_ROOT=$ROOT
    export PATH VDDB_ROOT
    DATA=$ROOT/data/adb/vddropbear CE=$ROOT/data/misc_ce/0/vddropbear/secret DE=$DATA/secret
    WEBUI="$MOD/common/vddb-webui.sh"
}
teardown() { kill_fakes; }

# helpers on the fake root
cfg() { mkdir -p "$DATA"; printf '%s\n' "$@" > "$DATA/config"; }
b64() { printf '%s' "$1" | base64 | tr -d '\n'; }
webui() { sh "$WEBUI" "$@"; }
webui_in() { _v=$1; shift; b64 "$_v" | sh "$WEBUI" "$@"; }
listener() { cat "$FAKE/started" 2>/dev/null | tail -n1; }
last_argv() { cat "$FAKE/argv.$(listener)" 2>/dev/null; }
alive() { [ -n "$1" ] && fake_pids | grep -qx "$1"; }
mode_of() { ls -ld "$1" | cut -c1-10; }
# build_args in a subshell with the library sourced and the given config
args_for() { cfg "$@"; (MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_build_args | tr '\n' ' '); }

fail() { echo "    $*"; return 1; }
expect_eq() { [ "$1" = "$2" ] || fail "expected [$2] got [$1]"; }
expect_has() { case "$1" in *"$2"*) return 0 ;; esac; fail "missing [$2]"; }
expect_not() { case "$1" in *"$2"*) fail "unexpected [$2]"; return 1 ;; esac; return 0; }

# --- the whole page in a real browser --------------------------------------------
# page_run < JS: the page of the module copy in headless Chrome, its ksu.exec commands run by sh against the
# real backend on the fake root, real mouse clicks and keys (only typed text makes a number field "bad
# input": its value then reads as empty, https://html.spec.whatwg.org/multipage/input.html#number-state-(type=number)).
# No network: Chrome is driven over a pipe, every request is answered from the copy. The JS states what is
# expected with check(); a difference is printed and fails the case. SKIP without node or a browser.
page_run() {
    node -e "" >/dev/null 2>&1 || return 77
    CHROME=
    for _c in google-chrome-stable google-chrome chromium chromium-browser; do
        command -v "$_c" >/dev/null 2>&1 && { CHROME=$_c; break; }
    done
    [ -n "$CHROME" ] || return 77
    [ -f "$DATA/config" ] || cp "$MOD/common/config.default" "$DATA/config"
    cat > "$W/page.js" <<'JS'
const { spawn } = require("child_process"), fs = require("fs"), path = require("path"), crypto = require("crypto");
const { W, MOD, DATA, CE, FAKE, CHROME } = process.env;
const sleep = ms => new Promise(r => setTimeout(r, ms)), J = JSON.stringify;
const text = l => JSON.parse(fs.readFileSync(MOD + "/webroot/lang/" + l + ".json", "utf8"));
const EN = text("en");
const CMDS = [], REQS = [], CONSOLE = [];   // each command of the page {verb, cmd, done}, each request, each console line
const FAIL = {}, HOLD = {};                 // FAIL[verb]: this answer, the command is not run; HOLD[verb]: a promise the answer waits for
let br, sess, seq = 0, buf = "", closing = false, bad = 0, checks = 0;
const wait = {};
function send(method, params = {}, s = sess) {
  return new Promise((ok, no) => { const id = ++seq; wait[id] = { ok, no, method }; br.stdio[3].write(J({ id, method, params, sessionId: s }) + "\0"); });
}
// the browser's own temp files: a short path, a long $TMPDIR is over the limit of its socket's name
const TMP = fs.mkdtempSync("/tmp/vddb-page."); process.on("exit", () => fs.rmSync(TMP, { recursive: true, force: true }));
function die(m) { console.log("    could not run the page: " + (m && m.stack || m)); try { br.kill("SIGKILL"); } catch (e) {} process.exit(1); }
process.on("unhandledRejection", die);
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".svg": "image/svg+xml" };
function answer(m) {
  const r = m.params.request, u = new URL(r.url), f = path.join(MOD, "webroot", u.pathname); let b = null;
  REQS.push(r.url + " " + (r.postData || "") + J(r.headers));
  try { b = fs.readFileSync(f); } catch (e) {}
  send("Fetch.fulfillRequest", { requestId: m.params.requestId, responseCode: b ? 200 : 404,
    responseHeaders: [{ name: "Content-Type", value: TYPES[path.extname(f)] || "application/octet-stream" }], body: (b || Buffer.alloc(0)).toString("base64") }).catch(() => {});
}
// the manager's ksu.exec(command, options, callback name): run it, then call back with (code, stdout, stderr)
async function command(m) {
  const [cmd, cb] = JSON.parse(m.params.payload), verb = (/vddb-webui\.sh (\S+)/.exec(cmd) || [])[1], c = { verb, cmd, done: false };
  CMDS.push(c); let code = 0, out = "", err = "";
  if (FAIL[verb]) [code, out] = FAIL[verb];
  else code = await new Promise(r => {
    const p = spawn("sh", ["-c", cmd.split("/data/adb/modules/vddropbear").join(MOD)], { stdio: ["ignore", "pipe", "pipe"] });
    p.stdout.setEncoding("utf8").on("data", d => out += d); p.stderr.setEncoding("utf8").on("data", d => err += d); p.on("close", r);
  });
  if (HOLD[verb]) await HOLD[verb];
  await ev(`window[${J(cb)}]&&window[${J(cb)}](${code},${J(out)},${J(err)})`).catch(() => {});
  c.done = true;
}
async function ev(x) {
  const r = await send("Runtime.evaluate", { expression: x, returnByValue: true, awaitPromise: true });
  if (r.exceptionDetails) throw new Error((r.exceptionDetails.exception || {}).description || r.exceptionDetails.text);
  return r.result.value;
}
async function until(f, what, ms = 30000) {
  for (let t = Date.now(); Date.now() - t < ms; await sleep(40)) { try { if (typeof f === "string" ? await ev(f) : f()) return true; } catch (e) {} }
  if (what) throw new Error("waited in vain for " + what); return false;
}
// no command under way for half a second and Save free again: whatever was pressed is finished
async function quiet() {
  for (let t = Date.now(), n = Date.now(); Date.now() - n < 500; await sleep(40)) {
    if (CMDS.some(c => !c.done) || await ev('document.querySelector("#btnSave").disabled')) n = Date.now();
    if (Date.now() - t > 40000) throw new Error("the page does not come to rest");
  }
}
async function load() {
  const n = CMDS.length;
  await send("Page.navigate", { url: "https://webui.example.com/index.html" });
  for (const v of ["status", "list-keys", "list-pw", "get-config"]) await until(() => CMDS.slice(n).some(c => c.verb === v && c.done), v);
  await until('!!document.querySelector("#fields input") && !!localStorage.getItem("vddropbear_i18n_last")', "the form"); await quiet();
}
async function open() {
  br = spawn(CHROME, ["--headless=new", "--remote-debugging-pipe", "--no-sandbox", "--disable-gpu", "--disable-dev-shm-usage", "--no-first-run", "--no-default-browser-check",
    "--disable-background-networking", "--disable-component-update", "--disable-sync", "--lang=en-US", "--user-data-dir=" + W + "/chrome", ...(process.env.NO_HOSTS ? ["--host-resolver-rules=MAP * ~NOTFOUND"] : []), "about:blank"],
    { stdio: ["ignore", "ignore", "ignore", "pipe", "pipe"], env: { ...process.env, HOME: W, LANGUAGE: "en", TMPDIR: TMP } });
  br.on("error", die); br.on("exit", () => { if (!closing) die("the browser ended"); }); br.stdio[3].on("error", () => {});
  br.stdio[4].setEncoding("utf8").on("data", d => {
    buf += d;
    for (let i; (i = buf.indexOf("\0")) >= 0;) {
      const m = JSON.parse(buf.slice(0, i)), w = wait[m.id]; buf = buf.slice(i + 1);
      if (w) { delete wait[m.id]; m.error ? w.no(new Error(w.method + ": " + m.error.message)) : w.ok(m.result); }
      else if (m.method === "Fetch.requestPaused") answer(m);
      else if (m.method === "Runtime.bindingCalled") command(m);
      else if (m.method === "Runtime.consoleAPICalled") CONSOLE.push(J(m.params.args));
    }
  });
  const t = (await send("Target.getTargets", {}, undefined)).targetInfos.find(x => x.type === "page");
  sess = (await send("Target.attachToTarget", { targetId: t.targetId, flatten: true }, undefined)).sessionId;
  await send("Page.enable"); await send("Runtime.enable"); await send("Fetch.enable", { patterns: [{ urlPattern: "*" }] });
  await send("Emulation.setDeviceMetricsOverride", { width: 412, height: 892, deviceScaleFactor: 1, mobile: false });
  await send("Emulation.setLocaleOverride", { locale: "en-US" }).catch(() => {});
  await send("Runtime.addBinding", { name: "__mgr" });
  await send("Page.addScriptToEvaluateOnNewDocument", { source: `window.ksu={exec:(c,o,cb)=>__mgr(JSON.stringify([c,cb]))}; window.__toasts=[];
    document.addEventListener("DOMContentLoaded",()=>{const e=document.getElementById("toast"); new MutationObserver(()=>{ if(e.textContent) __toasts.push({text:e.textContent,err:/\\berr\\b/.test(e.className)}); }).observe(e,{childList:true}); });` });
  await load();
}
const el = s => `document.querySelector(${J(s)})`, fld = k => `[data-k=${k}]`, tab = n => click("#tabbtn-" + n);
async function click(s) {
  await ev(el(s) + '.scrollIntoView({block:"center",behavior:"instant"})'); await sleep(60);
  const [x, y] = await ev(`(()=>{const r=${el(s)}.getBoundingClientRect(); return [r.left+r.width/2,r.top+r.height/2];})()`);
  for (const type of ["mousePressed", "mouseReleased"]) await send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
}
// tap the field, clear it, then key by key (paste: in one piece)
async function type(s, v, paste) {
  await click(s); await ev(el(s) + ".select()");
  for (const type of ["keyDown", "keyUp"]) await send("Input.dispatchKeyEvent", { type, key: "Backspace", code: "Backspace", windowsVirtualKeyCode: 8 });
  if (paste) await send("Input.insertText", { text: v });
  else for (const c of v) { await send("Input.dispatchKeyEvent", { type: "keyDown", text: c, key: c, unmodifiedText: c }); await send("Input.dispatchKeyEvent", { type: "keyUp", key: c }); }
}
const val = s => ev(el(s) + ".value"), shown = s => ev(el(s) + ".textContent");
// what was typed is still in the field (the text of a bad input cannot be read, only that it is there)
const holds = (k, v) => ev(`(e=>e.value===${J(v)}||e.validity.badInput)(${el(fld(k))})`);
async function language(l) {
  await ev(`(s=>{s.value=${J(l)}; s.dispatchEvent(new Event("change",{bubbles:true}));})(${el("#langSel")})`);
  await until(`document.documentElement.lang===${J(l)}`, l); await quiet();
}
// press a button and wait until all is done: every message, and every line that is new on the open tab
const visible = () => ev('document.querySelector(".tabpanel.active").innerText.split("\\n").map(l=>l.trim()).filter(Boolean)');
async function press(s) {
  const n = CMDS.length, before = await visible(); await ev("__toasts.length=0"); await click(s);
  await until("__toasts.length>0", null, 3000); await quiet();
  const toasts = await ev("__toasts"), fresh = (await visible()).filter(l => !before.includes(l));
  return { toasts, said: [...toasts.map(t => t.text), ...fresh].join(" | "), verbs: CMDS.slice(n).map(c => c.verb) };
}
const read = f => { try { return fs.readFileSync(f, "utf8"); } catch (e) { return ""; } };
const config = () => read(DATA + "/config");
const conf = k => { const m = new RegExp("^" + k + "='?(.*?)'?$", "m").exec(config()); return m ? m[1] : "(none)"; };
const starts = () => read(FAKE + "/started").trim().split("\n").filter(Boolean);
const argv = () => " " + read(FAKE + "/argv." + starts().pop()).trim().split("\n").join(" ") + " ";
const rawKey = s => /(^|[\s|])(pw|err|set|toast|keys)_[A-Za-z_0-9]+/.test(s);
function check(what, got, want = true) {
  checks++; if (J(got) === J(want)) return;
  bad++; console.log("    " + what + ": expected " + J(want) + " got " + J(got));
}
async function page(run) {
  setTimeout(() => die("time over"), 170000).unref();
  await open(); await run(); if (!checks) throw new Error("nothing was checked");
  closing = true; const gone = new Promise(r => br.on("exit", r)); send("Browser.close", {}, undefined).catch(() => {});
  await Promise.race([gone, sleep(5000)]); try { br.kill("SIGKILL"); } catch (e) {}
  fs.rmSync(W + "/chrome", { recursive: true, force: true, maxRetries: 20, retryDelay: 100 });
  process.exit(bad ? 1 : 0);
}
// passwords: fill both fields, press the button when it can be pressed, wait for what the page says
const PASSWD = CE + "/passwd";
async function fillPw(p, p2 = p) { await type("#pwPass", p, true); await type("#pwPass2", p2, true); }
async function setPw(p, p2 = p) {
  await fillPw(p, p2); await ev("__toasts.length=0");
  const off = await ev(el("#btnSetPw") + ".disabled"), n = CMDS.length, hint = await shown("#pwHint"); await click("#btnSetPw");
  if (off) await sleep(300); else await until("__toasts.length>0", "an answer to Set password");
  await quiet();
  return { off, hint, toasts: await ev("__toasts"), sent: CMDS.slice(n).filter(c => c.verb === "set-pw").length };
}
// the stored line of an account is PBKDF2-HMAC-SHA256 of the password's UTF-8 bytes (node's own, not the page's)
function storedFor(user, p) {
  const l = read(PASSWD).split("\n").filter(x => x.startsWith(user + ":"));
  const m = l.length === 1 && /^[^:]+:pbkdf2-sha256\$600000\$([0-9a-f]{32})\$([0-9a-f]{64})$/.exec(l[0]);
  return !!m && crypto.pbkdf2Sync(Buffer.from(p, "utf8"), Buffer.from(m[1], "hex"), 600000, 32, "sha256").toString("hex") === m[2];
}
// a setting is named by its key or by its label in the page (without the unit)
const names = (s, k, ...langs) => [k, ...langs.map(l => l["set_" + k].replace(/\s*[(（].*$/, ""))].some(n => s.toLowerCase().includes(n.toLowerCase()));
JS
    cat >> "$W/page.js"
    MOD=$MOD DATA=$DATA CE=$CE FAKE=$FAKE W=$W CHROME=$CHROME node "$W/page.js" 2>&1
}

run_case() {
    _name=$1
    if ( setup; set +e; "$_name"; _rc=$?; teardown; exit $_rc ); then
        PASS=$((PASS + 1)); echo "PASS $_name"
    else
        _rc=$?
        if [ "$_rc" = 77 ]; then SKIP=$((SKIP + 1)); echo "SKIP $_name"
        else FAIL=$((FAIL + 1)); FAILED="$FAILED $_name"; echo "FAIL $_name"; fi
    fi
}

# --- cases: argv / config ------------------------------------------------------
t_args_default() {
    mkdir -p "$DATA"; cp "$MOD/common/config.default" "$DATA/config"
    a=$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_build_args | tr '\n' ' ')
    expect_eq "$a" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2222 -p [::1]:2222 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k "
}
t_args_binds() {
    a=$(args_for LISTEN_ALL=1)
    expect_has "$a" "-p 0.0.0.0:2222 -p [::]:2222 " || return 1
    a=$(args_for LISTEN_LOOPBACK=1 LISTEN_IPV6=0 PORT=2299)
    expect_has "$a" "-p 127.0.0.1:2299 -F" || return 1
    a=$(args_for LISTEN_LOOPBACK=0 'LISTEN_ADDRESSES=192.0.2.5,192.0.2.6:2200,fe80::1,[2001:db8::1],[2001:db8::2]:22')
    expect_has "$a" "-p 192.0.2.5:2222 -p 192.0.2.6:2200 -p [fe80::1]:2222 -p [2001:db8::1]:2222 -p [2001:db8::2]:22 -F" || return 1
    a=$(args_for LISTEN_LOOPBACK=0 LISTEN_ALL=0)
    expect_has "$a" "-p 127.0.0.1:2222 -F" || return 1
    a=$(args_for PASSWORD_AUTH=1 ALLOW_LOCAL_FORWARD=1 ALLOW_REMOTE_FORWARD=1 GATEWAY_PORTS=1 IDLE_TIMEOUT=60 KEEPALIVE=30 RECEIVE_WINDOW=65536 PASS_ENV=0)
    expect_eq "$a" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2222 -p [::1]:2222 -F -P $DATA/state/vddropbear.pid -T 3 -a -I 60 -K 30 -W 65536 "
}
t_config_normalise() {
    a=$(args_for PORT=abc HOSTKEY_TYPE=dsa "RECEIVE_WINDOW='1;x'" MAX_AUTH_TRIES=x)
    expect_eq "$a" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2222 -p [::1]:2222 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k " || return 1
    # a number field is checked by its characters: a port above 65535, a sign, blanks, an arithmetic
    # expression (mksh's test evaluates one, and with it a command substitution in an array index) and
    # an exponent take the default, never the argv, and so does an empty MAX_AUTH_TRIES (the server's own is 10)
    for p in 70000 0 +22 "' 22'" 1+1 "'2#11'" 9999999999; do
        a=$(args_for "PORT=$p" LISTEN_IPV6=0)
        expect_has "$a" "-p 127.0.0.1:2222 -F" || { fail "PORT=$p"; return 1; }
    done
    for v in +3 "' 3'" 1+1 "'2#11'" "'a[\$(touch $W/pwned)]'"; do
        a=$(args_for "MAX_AUTH_TRIES=$v" "IDLE_TIMEOUT=$v" "KEEPALIVE=$v")
        expect_eq "$a" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2222 -p [::1]:2222 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k " || { fail "value $v"; return 1; }
    done
    [ ! -e "$W/pwned" ] || { fail "a config number was evaluated by the shell"; return 1; }
    a=$(args_for "MAX_AUTH_TRIES=''" IDLE_TIMEOUT=1e3 KEEPALIVE=30)
    expect_eq "$a" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2222 -p [::1]:2222 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k -K 30 "
}
# A start logs each hand-edited config value it replaced with the default (key and value used, not the
# bad value); a status read logs nothing
t_config_fallback_logged() {
    cfg PORT=abc HOSTKEY_TYPE=dsa "RECEIVE_WINDOW='1;x'" KEEPALIVE=30
    sh "$MOD/action.sh" >/dev/null
    l=$(cat "$DATA/state/daemon.log")
    expect_has "$l" "config: PORT is not valid, using 2222" || return 1
    expect_has "$l" "config: HOSTKEY_TYPE is not valid, using ed25519" || return 1
    expect_has "$l" "config: RECEIVE_WINDOW is not valid, using the server default" || return 1
    expect_not "$l" "config: KEEPALIVE" || return 1
    expect_not "$l" "abc" || return 1
    n=$(wc -l < "$DATA/state/daemon.log"); webui status >/dev/null
    expect_eq "$(wc -l < "$DATA/state/daemon.log")" "$n"
}
# patch 0001 sends IDENT_STRING only when it follows the rule (SSH-2.0- and more, under 64 bytes, no
# space, no '-' after the prefix), else SSH-2.0-ssh: a start logs a custom identity it will not send;
# a valid one, an empty one and one with HIDE_IDENT=0 (not sent at all) log nothing
t_config_ident_fallback_logged() {
    _x=$(printf '%055d' 0 | tr 0 x)
    for v in "'SSH-2.0-a b'" SSH-2.0-a-b OpenSSH_9.9 SSH-2.0- "SSH-2.0-${_x}x"; do
        cfg "IDENT_STRING=$v"; rm -f "$DATA/state/daemon.log"
        webui restart >/dev/null
        expect_has "$(cat "$DATA/state/daemon.log" 2>/dev/null)" "config: IDENT_STRING is not valid, using SSH-2.0-ssh" || { fail "value $v"; return 1; }
    done
    for v in SSH-2.0-OpenSSH_9.9p2 "SSH-2.0-$_x" "''"; do
        cfg "IDENT_STRING=$v"; rm -f "$DATA/state/daemon.log"
        webui restart >/dev/null
        expect_not "$(cat "$DATA/state/daemon.log" 2>/dev/null)" "config: IDENT_STRING" || { fail "value $v"; return 1; }
    done
    cfg HIDE_IDENT=0 IDENT_STRING=bad; rm -f "$DATA/state/daemon.log"
    webui restart >/dev/null
    expect_not "$(cat "$DATA/state/daemon.log" 2>/dev/null)" "config: IDENT_STRING"
}
t_config_bfu_store() {
    a=$(args_for START_IN_BFU=1 HOSTKEY_TYPE=ecdsa)
    expect_has "$a" "-r $DE/hostkey_ecdsa "
}

# --- cases: WebUI backend --------------------------------------------------------
t_webui_config_roundtrip() {
    evil="x'; touch $W/pwned; echo '"
    out=$(webui_in "$(printf 'PORT=2299\nLOGIN_SHELL=%s\nNOT_A_KEY=1\nLISTEN_ADDRESSES=192.0.2.5' "$evil")" set-config)
    expect_eq "$out" ok || return 1
    [ ! -e "$W/pwned" ] || fail "config value executed" || return 1
    grep -q NOT_A_KEY "$DATA/config" && { fail "non-whitelisted key written"; return 1; }
    expect_eq "$(mode_of "$DATA/config")" "-rw-------" || return 1
    got=$(webui get-config | grep '^LOGIN_SHELL' | cut -f2 | base64 -d)
    [ ! -e "$W/pwned" ] || fail "config value executed on load" || return 1
    expect_eq "$got" "$evil" || return 1
    got=$(webui get-config | grep '^PORT' | cut -f2 | base64 -d)
    expect_eq "$got" 2299
}
# set-config refuses an IDENT_STRING the server would not send (patch 0001's rule) and writes nothing;
# a valid or empty one, and any value with HIDE_IDENT=0 (not sent at all), are saved. A hand-edited
# invalid value already in the config is still shown as written.
t_webui_ident_refused() {
    cfg "IDENT_STRING='SSH-2.0-a b'"
    expect_eq "$(webui get-config | grep '^IDENT_STRING' | cut -f2 | base64 -d)" "SSH-2.0-a b" || return 1
    _x=$(printf '%056d' 0 | tr 0 x)
    for v in 'SSH-2.0-a b' SSH-2.0-a-b OpenSSH_9.9 SSH-2.0- "SSH-2.0-$_x"; do
        for h in "" "HIDE_IDENT=1"; do
            out=$(webui_in "$(printf 'PORT=2300\n%s\nIDENT_STRING=%s' "$h" "$v")" set-config 2>/dev/null); rc=$?
            expect_eq "$out" "err: bad IDENT_STRING" || { fail "[$h] $v accepted"; return 1; }
            [ "$rc" != 0 ] || { fail "exit 0 for $v"; return 1; }
            expect_eq "$(cat "$DATA/config")" "IDENT_STRING='SSH-2.0-a b'" || return 1
        done
    done
    for v in SSH-2.0-OpenSSH_9.9p2 ''; do
        expect_eq "$(webui_in "$(printf 'PORT=2300\nIDENT_STRING=%s' "$v")" set-config)" ok || { fail "$v refused"; return 1; }
    done
    expect_eq "$(webui_in "$(printf 'HIDE_IDENT=0\nIDENT_STRING=bad')" set-config)" ok
}
t_webui_config_rejects_empty() {
    cfg PORT=2299
    out=$(webui_in "garbage" set-config); rc=$?
    expect_eq "$out" "err: no valid keys" || return 1
    [ "$rc" != 0 ] || fail "exit 0 on error" || return 1
    expect_eq "$(cat "$DATA/config")" PORT=2299
}
# F9: an out-of-range PORT is refused at save time instead of failing at bind
t_webui_port_range() {
    cfg PORT=2299
    for v in 0 65536 70000 99999999999999999999 22x; do
        out=$(webui_in "$(printf 'PORT=%s\nLISTEN_ALL=0' "$v")" set-config 2>/dev/null); rc=$?
        expect_eq "$out" "err: bad PORT" || { fail "PORT=$v accepted"; return 1; }
        [ "$rc" != 0 ] || { fail "exit 0 for PORT=$v"; return 1; }
    done
    expect_eq "$(cat "$DATA/config")" PORT=2299 || return 1
    expect_eq "$(webui_in "$(printf 'PORT=65535\nLISTEN_ALL=0')" set-config)" ok || return 1
    expect_eq "$(webui_in "$(printf 'PORT=\nLISTEN_ALL=0')" set-config)" ok
}
# set-config refuses a number the server would not run with (vddb_load_config takes the default instead of a
# sign, a fraction, an exponent, a unit or more than 9 digits, and of a MAX_AUTH_TRIES of 0): the error names
# the setting and nothing is written, not the good settings beside it either
t_webui_number_refused() {
    cfg PORT=2299 IDLE_TIMEOUT=600; r=0
    s=$(cat "$DATA/config")
    while read -r k v; do
        for e in "" "$(printf '\r')"; do
            out=$(webui_in "$(printf 'PORT=2300\n%s=%s%s\nHOME_DIR=/data' "$k" "$v" "$e")" set-config 2>/dev/null); rc=$?
            w=; [ "$(cat "$DATA/config")" = "$s" ] || { w=", config written"; printf '%s\n' "$s" > "$DATA/config"; }
            case "$rc:$out$w" in
                0:*|*", config written") ;;
                *":err: "*"$k"*) continue ;;
            esac
            fail "$k=$v${e:+ with CR}: [$out] exit $rc$w"; r=1
        done
    done <<'EOF'
IDLE_TIMEOUT 1.5
IDLE_TIMEOUT -300
IDLE_TIMEOUT 1000000000
KEEPALIVE 1e2
KEEPALIVE 256k
MAX_AUTH_TRIES 0
MAX_AUTH_TRIES 1.5
MAX_AUTH_TRIES 1000000000
RECEIVE_WINDOW 256k
RECEIVE_WINDOW -300
EOF
    ls "$DATA" | grep -q 'config\.new' && { fail "temp file left"; r=1; }
    return $r
}
# set-config takes every number the server runs with, as it is: 0 (off), leading zeros, up to 9 digits, a CR at
# the line end; an empty one means the default, and a payload without the numbers is a whole save as well
t_webui_number_saved() {
    while read -r k v o; do
        [ "$v" != - ] || v=
        expect_eq "$(webui_in "$(printf 'PORT=2299\n%s=%s\r\nLISTEN_IPV6=0' "$k" "$v")" set-config)" ok || { fail "$k=$v refused"; return 1; }
        expect_eq "$(. "$DATA/config"; eval "printf '%s' \"\$$k\"")" "$v" || { fail "$k=$v: not in the config"; return 1; }
        a=$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_build_args | tr '\n' ' ')
        case "$o" in
            no:*) expect_not "$a" " ${o#no:} " ;;
            *) expect_has "$a" " $o $v " ;;
        esac || { fail "$k=$v: argv $a"; return 1; }
    done <<'EOF'
IDLE_TIMEOUT 0 no:-I
IDLE_TIMEOUT - no:-I
IDLE_TIMEOUT 1 -I
IDLE_TIMEOUT 0600 -I
IDLE_TIMEOUT 999999999 -I
KEEPALIVE 0 no:-K
KEEPALIVE - no:-K
KEEPALIVE 000000030 -K
KEEPALIVE 999999999 -K
MAX_AUTH_TRIES 1 -T
MAX_AUTH_TRIES 010 -T
MAX_AUTH_TRIES 999999999 -T
RECEIVE_WINDOW - no:-W
RECEIVE_WINDOW 10485760 -W
EOF
    expect_eq "$(webui_in "MAX_AUTH_TRIES=" set-config)" ok || return 1
    expect_has "$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_build_args | tr '\n' ' ')" " -T 3 " || return 1
    expect_eq "$(webui_in "HOME_DIR=/data" set-config)" ok
}
t_webui_keys() {
    k1="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    k2="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg== two@example"
    expect_eq "$(webui_in "$k1" add-key)" ok || return 1
    expect_eq "$(webui_in "$k2" add-key)" ok || return 1
    expect_eq "$(webui_in "$k1" add-key)" ok || return 1
    expect_eq "$(grep -c . "$CE/authorized_keys")" 2 || return 1
    out=$(webui_in "not a key" add-key); rc=$?
    expect_eq "$out" "err: not a public key" || return 1
    [ "$rc" != 0 ] || fail "exit 0 on error" || return 1
    # a paste of several lines is refused whole and adds nothing; one trailing newline is no second line
    s=$(cksum < "$CE/authorized_keys")
    out=$(webui_in "$(printf '%s\nssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA4ODg4ODg4ODg4ODg4ODg4ODg4ODg4ODg4ODg4ODg4O x' "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example")" add-key); rc=$?
    expect_eq "$out" "err: one key per line" || return 1
    [ "$rc" != 0 ] || fail "exit 0 on error" || return 1
    expect_eq "$(cksum < "$CE/authorized_keys")" "$s" || { fail "a multi-line paste changed authorized_keys"; return 1; }
    expect_eq "$(webui_in "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example
" add-key)" ok || return 1
    expect_eq "$(tail -n 1 "$CE/authorized_keys")" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example" || return 1
    expect_eq "$(mode_of "$CE/authorized_keys")" "-rw-------" || return 1
    expect_eq "$(mode_of "$CE")" "drwx------" || return 1
    l=$(webui list-keys)
    expect_eq "$(printf '%s\n' "$l" | sed -n 2p | cut -f2 | base64 -d)" "$k2" || return 1
    expect_eq "$(webui del-key 1)" ok || return 1
    expect_eq "$(head -n1 "$CE/authorized_keys")" "$k2" || return 1
    out=$(webui del-key 'x;y'); expect_eq "$out" "err: bad index"
}
# del-key removes only a line list-keys shows: an index past the end, 0, a leading-zero index or one that
# names a blank or comment line answers "err: no such key" and leaves the file as it was
t_webui_del_key_no_such_key() {
    k1="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    mkdir -p "$CE"; chmod 700 "$CE"
    printf '# a comment\n\n%s\n' "$k1" > "$CE/authorized_keys"
    s=$(cksum < "$CE/authorized_keys")
    for i in 4 0 03 1 2; do
        out=$(webui del-key "$i"); rc=$?
        expect_eq "$out" "err: no such key" || { fail "index $i"; return 1; }
        [ "$rc" != 0 ] || { fail "index $i: exit 0"; return 1; }
        expect_eq "$(cksum < "$CE/authorized_keys")" "$s" || { fail "index $i changed the file"; return 1; }
    done
    expect_eq "$(webui del-key 3)" ok || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "# a comment" || return 1
    expect_eq "$(wc -l < "$CE/authorized_keys" | tr -d ' ')" 2 || return 1
    ls "$CE" | grep -q '\.tmp\.' && { fail "temp file left"; return 1; }
    return 0
}
# del-key with the listed line (base64, as list-keys gives it) removes line N only while it still is that
# line: a second Remove that carries an index the first one shifted, or a hand edit since the list was
# read, answers "err: key list changed, reload" and writes nothing; plain del-key N works as before
t_webui_del_key_stale() {
    k1="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    k2="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg== two@example"
    k3="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example"
    k4="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIERERERERERERERERERERERERERERERERERERERERERE four@example"
    mkdir -p "$CE"; chmod 700 "$CE"
    printf '%s\n%s\n%s\n%s\n' "$k1" "$k2" "$k3" "$k4" > "$CE/authorized_keys"
    l=$(webui list-keys)
    l2=$(printf '%s\n' "$l" | sed -n 2p | cut -f2); l3=$(printf '%s\n' "$l" | sed -n 3p | cut -f2)
    expect_eq "$(webui del-key 2 "$l2")" ok || return 1
    s=$(cksum < "$CE/authorized_keys")
    out=$(webui del-key 3 "$l3"); rc=$?
    expect_eq "$out" "err: key list changed, reload" || return 1
    [ "$rc" != 0 ] || { fail "exit 0"; return 1; }
    expect_eq "$(cksum < "$CE/authorized_keys")" "$s" || { fail "a stale index changed the file"; return 1; }
    expect_eq "$(webui del-key 9 "$l3")" "err: key list changed, reload" || return 1
    printf '# added by hand\n' | cat - "$CE/authorized_keys" > "$W/ak" && cat "$W/ak" > "$CE/authorized_keys"
    expect_eq "$(webui del-key 2 "$(b64 "$k1")")" ok || return 1
    expect_eq "$(webui del-key 2 "$l3")" ok || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "# added by hand
$k4" || return 1
    expect_eq "$(webui del-key 2)" ok || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "# added by hand"
}
# the page sends the listed line with del-key: two Remove clicks on one rendered list (the second carries an
# index the first shifted) remove only the first key; the second is refused, shown and the list read again
# (page JS against the real backend, needs node: else SKIP)
t_webui_page_del_key_stale() {
    node -e "" >/dev/null 2>&1 || return 77
    k1="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    k2="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg== two@example"
    k3="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example"
    k4="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIERERERERERERERERERERERERERERERERERERERERERE four@example"
    mkdir -p "$CE"; chmod 700 "$CE"
    printf '%s\n%s\n%s\n%s\n' "$k1" "$k2" "$k3" "$k4" > "$CE/authorized_keys"
    cat > "$W/k.js" <<'JS'
const cp = require("child_process");
const SH = process.argv[2]; const TOASTS = []; let LOADS = 0;
const t = k => k; const toast = (m, err) => TOASTS.push((err ? "E:" : "I:") + m);
async function loadKeys() { LOADS++; }
function exec(c) {
  try { return Promise.resolve({ errno: 0, stdout: cp.execSync(c, { encoding: "utf8", shell: "/bin/sh" }), stderr: "" }); }
  catch (e) { return Promise.resolve({ errno: e.status || 1, stdout: String(e.stdout || ""), stderr: String(e.stderr || "") }); }
}
const UL = { html: "", btns: [], querySelectorAll() { return this.btns; } };
Object.defineProperty(UL, "innerHTML", { get() { return this.html; }, set(v) {
  this.html = v;
  this.btns = (v.match(/<button[^>]*>/g) || []).map(b => { const d = {};
    for (const m of b.matchAll(/data-([a-z0-9]+)="([^"]*)"/g)) d[m[1]] = m[2]; return { dataset: d }; });
} });
const $ = s => UL; let CFG = null, LAST_KEYS, LAST_PW;
JS
    sed -n '/^const enc *=/p; /^function b64dec(/p; /^function esc(/p; /^const shq = /p; /^function apiErr(/,/r\.stdout; }$/p; /^async function api(/,/^}/p; /^const ERR_KEYS = /,/};$/p; /^function ok(/,/^}/p; /^function renderList(/,/^}/p; /^function canLogin(/,/^}/p; /^let _armed=/,/^}/p; /^async function delKey(/,/^}/p; /^const _busy=/p; /^function guard(/,/^}/p; /^function renderKeys(/,/^}/p' "$MOD/webroot/scripts.js" >> "$W/k.js"
    cat >> "$W/k.js" <<'JS'
(async () => {
  const rows = cp.execSync("sh " + SH + " list-keys", { encoding: "utf8" }).split("\n").filter(Boolean);
  renderKeys(rows);
  const b = UL.btns;
  await b[1].onclick(); await b[2].onclick();
  process.stdout.write(TOASTS.join("|") + " loads=" + LOADS);
})();
JS
    out=$(node "$W/k.js" "$WEBUI" 2>&1) || { fail "node run failed: $out"; return 1; }
    expect_eq "$out" "I:toast_key_removed|E:err_list loads=2" || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "$k1
$k3
$k4"
}
# F2: a key present only as a commented-out line is added again (it does not authenticate as a comment)
t_webui_add_key_commented() {
    k="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIERERERERERERERERERERERERERERERERERERERERERE four@example"
    mkdir -p "$CE"; printf '# %s\n' "$k" > "$CE/authorized_keys"
    expect_eq "$(webui_in "$k" add-key)" ok || return 1
    expect_eq "$(grep -cxF "$k" "$CE/authorized_keys")" 1 || return 1
    expect_eq "$(webui list-keys | cut -f2 | base64 -d)" "$k" || return 1
    expect_eq "$(webui_in "$k" add-key)" ok || return 1
    expect_eq "$(grep -cxF "$k" "$CE/authorized_keys")" 1
}
# lines with leading blanks, as the server reads them (svr-authpubkey.c): blanks then '#' is a comment, and a
# bare key after blanks is skipped (the first word is taken as the option list); blanks then an option list
# and a key is a key. list-keys lists only that one, add-key adds the two keys the server does not use and
# refuses the third as present
t_webui_keys_indented() {
    k1="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    k2="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg== two@example"
    k3="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example"
    mkdir -p "$CE"; chmod 700 "$CE"
    printf '  # %s\n  %s\n\trestrict %s\n \n' "$k1" "$k2" "$k3" > "$CE/authorized_keys"
    expect_eq "$(webui list-keys | cut -f1 | tr '\n' ' ')" "3 " || return 1
    expect_eq "$(webui_in "$k1" add-key)" ok || return 1
    expect_eq "$(webui_in "$k2" add-key)" ok || return 1
    expect_eq "$(webui_in "$k3" add-key)" "err: key already present (remove it first)" || return 1
    expect_eq "$(webui list-keys | cut -f1 | tr '\n' ' ')" "3 5 6 "
}
# a key already in a longer line (one with options) is refused, not appended: the server takes the
# first line that holds the key, so the second line would never apply; the file is left as it was
t_webui_add_key_inside_options_line() {
    k="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV five@example"
    mkdir -p "$CE"; printf 'from="192.0.2.1" %s\n' "$k" > "$CE/authorized_keys"
    out=$(webui_in "$k" add-key); rc=$?
    expect_eq "$out" "err: key already present (remove it first)" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 on error"; return 1; }
    expect_eq "$(cat "$CE/authorized_keys")" "from=\"192.0.2.1\" $k"
}
# add-key takes a restriction list the shipped Dropbear knows (svr-authpubkeyoptions.c: restrict,
# command="...", no-*-forwarding, no-pty, permitopen, permitlisten), listed verbatim; it refuses an
# option the server would ignore the whole line for, a command="..." whose escaped quotes made the
# server's line splitter before patch 0006 (svr-authpubkey.c: every '"' flipped its quote state) end the
# options at a space inside it (still refused: a server started before the update keeps that splitter),
# and the same key on another line in either direction; the same line again is a no-op.
# Made-up keys.
t_webui_add_key_options() {
    k1='restrict,command="uptime" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHd3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3 agent@example'
    k2='no-pty,permitopen="192.0.2.1:22",permitlisten="8022",command="echo \"a\" b \"c\"" ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQCZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmQ== nine@example'
    expect_eq "$(webui_in "$k1" add-key)" ok || return 1
    expect_eq "$(webui_in "$k2" add-key)" ok || return 1
    expect_eq "$(webui list-keys | cut -f2 | while read -r l; do printf '%s' "$l" | base64 -d; echo; done)" "$k1
$k2" || return 1
    expect_eq "$(webui_in "$k1" add-key)" ok || return 1
    expect_eq "$(grep -c . "$CE/authorized_keys")" 2 || return 1
    for b in 'from="192.0.2.1" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' 'restricted ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' \
             'permitlisten="70000" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' 'command="a",command="b" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' \
             'restrict,from="192.0.2.1" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' \
             'command="echo \"a b\"" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example' 'command="echo a\" b" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiI x@example'; do
        out=$(webui_in "$b" add-key); rc=$?
        expect_eq "$out" "err: unsupported key option" || { fail "[$b]"; return 1; }
        [ "$rc" != 0 ] || { fail "[$b] exit 0"; return 1; }
    done
    for d in 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHd3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3 other@example' 'no-pty ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQCZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmQ== nine@example'; do
        expect_eq "$(webui_in "$d" add-key)" "err: key already present (remove it first)" || { fail "[$d]"; return 1; }
    done
    expect_eq "$(grep -c . "$CE/authorized_keys")" 2 || return 1
    expect_eq "$(webui_in 'not a key' add-key)" "err: not a public key"
}
# add-key refuses a key whose blob is not base64 or does not start with the line's own key type (a
# broken paste or another type's key never authenticates), and leaves the file as it was; made-up keys
t_webui_add_key_blob_checked() {
    e=AAAAC3NzaC1lZDI1NTE5AAAAIGZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZm
    for b in "ssh-rsa $e x@example" "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBFpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlo= x@example" \
             "ssh-ed25519 AAAAexample1 x@example" "ssh-ed25519 ${e}== x@example" "ssh-ed25519 AAAA!C3Nz x@example" \
             'restrict ssh-ed25519 Zm9v x@example'; do
        out=$(webui_in "$b" add-key); rc=$?
        expect_eq "$out" "err: bad key data" || { fail "[$b]"; return 1; }
        [ "$rc" != 0 ] || { fail "[$b] exit 0"; return 1; }
    done
    [ ! -s "$CE/authorized_keys" ] || { fail "a refused key was written"; return 1; }
    for k in "ssh-ed25519 $e ok@example" \
             "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBFpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlpaWlo= ec@example" \
             "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIFtbW1tbW1tbW1tbW1tbW1tbW1tbW1tbW1tbW1tbW1tbAAAABHNzaDo= sk@example"; do
        expect_eq "$(webui_in "$k" add-key)" ok || { fail "[$k]"; return 1; }
    done
    expect_eq "$(grep -c . "$CE/authorized_keys")" 3
}
t_webui_passwords() {
    spec='pbkdf2-sha256$600000$00112233445566778899aabbccddeeff$0011223344556677889900112233445566778899001122334455667788990011'
    expect_eq "$(webui_in "$spec" set-pw root)" ok || return 1
    expect_eq "$(webui_in "$spec" set-pw shell)" ok || return 1
    expect_eq "$(webui_in "$spec" set-pw root)" ok || return 1
    expect_eq "$(grep -c '^root:' "$CE/passwd")" 1 || return 1
    expect_eq "$(mode_of "$CE/passwd")" "-rw-------" || return 1
    out=$(webui_in "$(printf 'pbkdf2-sha256$1$aa$bb\nevil:pbkdf2-sha256$1$aa$bb')" set-pw root)
    expect_eq "$out" "err: bad hash spec" || return 1
    expect_eq "$(webui_in "$spec" set-pw 'a;b')" "err: bad user" || return 1
    l=$(webui list-pw | while read -r u; do printf '%s' "$u" | base64 -d; echo; done | tr '\n' ' ')
    expect_eq "$l" "shell root " || return 1
    expect_eq "$(webui del-pw shell)" ok || return 1
    expect_eq "$(cut -d: -f1 "$CE/passwd")" root
}
# F3: a hand-edited file whose last line has no trailing newline
t_webui_unterminated_last_line() {
    mkdir -p "$CE"; chmod 700 "$CE"
    printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example\nssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIi two@example' > "$CE/authorized_keys"
    expect_eq "$(webui list-keys | wc -l | tr -d ' ')" 2 || return 1
    expect_eq "$(webui_in "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMw== three@example" add-key)" ok || return 1
    expect_eq "$(sed -n 2p "$CE/authorized_keys")" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIi two@example" || return 1
    expect_eq "$(sed -n 3p "$CE/authorized_keys")" "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMw== three@example" || return 1
    printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example\nssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIi two@example' > "$CE/authorized_keys"
    expect_eq "$(webui del-key 1)" ok || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIi two@example" || return 1
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    printf 'root:%s\nshell:%s' "$h" "$h" > "$CE/passwd"
    expect_eq "$(webui list-pw | wc -l | tr -d ' ')" 2 || return 1
    expect_eq "$(webui_in "$h" set-pw u0_a123)" ok || return 1
    expect_eq "$(cut -d: -f1 "$CE/passwd" | tr '\n' ' ')" "root shell u0_a123 " || return 1
    printf 'root:%s\nshell:%s' "$h" "$h" > "$CE/passwd"
    expect_eq "$(webui del-pw root)" ok || return 1
    expect_eq "$(cut -d: -f1 "$CE/passwd" | tr '\n' ' ')" "shell "
}
# WebUI status names the configured binds on one line: a hand-edited
# LISTEN_ADDRESSES that spans lines adds no status key
t_webui_status_listen() {
    cfg PORT=2299 LISTEN_LOOPBACK=1 "LISTEN_ADDRESSES='192.0.2.5'"
    expect_eq "$(webui status | sed -n 's/^listen=//p')" "loopback,192.0.2.5 port 2299" || return 1
    cfg PORT=2299 LISTEN_ALL=1 "LISTEN_ADDRESSES='192.0.2.5
running=1'"
    s=$(webui status)
    expect_eq "$(printf '%s\n' "$s" | grep -c '^running=')" 1 || return 1
    expect_has "$(printf '%s\n' "$s" | grep '^listen=')" "all-interfaces,192.0.2.5 running=1 port 2299"
}
# WebUI status names why the daemon is not running: while stopped it carries the last 3 daemon.log
# lines as one last_log line (CR dropped), and the page shows it as text, never as markup (needs node
# for the page half: else that half is skipped)
t_webui_status_last_log() {
    cfg ENABLED=0 PORT=2299
    expect_eq "$(webui start)" "err: disabled" || return 1
    s=$(webui status)
    expect_has "$s" "running=0" || return 1
    expect_has "$(printf '%s\n' "$s" | grep '^last_log=')" "disabled (ENABLED=0), not starting" || return 1
    printf 'one\r\ntwo <img src=x onerror=alert(1)>\nthree\n' >> "$DATA/state/daemon.log"
    s=$(webui status)
    expect_eq "$(printf '%s\n' "$s" | grep -c '^last_log=')" 1 || return 1
    expect_eq "$(printf '%s\n' "$s" | sed -n 's/^last_log=//p')" "one | two <img src=x onerror=alert(1)> | three" || return 1
    node -e "" >/dev/null 2>&1 || return 0
    printf 'const E = {}; const $ = q => (E[q] = E[q] || { set textContent(v) { this.t = v; }, set innerHTML(v) { this.h = v; }, set className(v) {} });\nconst t = k => k;\n' > "$W/r.js"
    sed -n '/^function parseKV(/p; /^function renderStatus(/,/^}/p' "$MOD/webroot/scripts.js" >> "$W/r.js"
    printf 'renderStatus(parseKV(process.argv[2]));\nprocess.stdout.write(JSON.stringify(E["#sLog"]));\n' >> "$W/r.js"
    out=$(node "$W/r.js" "$s") || { fail "node run failed"; return 1; }
    expect_eq "$out" '{"t":"one | two <img src=x onerror=alert(1)> | three"}' || return 1
    out=$(node "$W/r.js" "$(printf 'running=1\nlast_log=old')") || { fail "node run failed"; return 1; }
    expect_eq "$out" '{"t":"-"}'
}
# A3: the page shows a failed backend reply instead of acting on it: a failed status read is
# "status unavailable" with the error (not "stopped"), a failed config read, or one that lacks a setting,
# keeps the form, and Save is off and writes nothing (an empty form would write ENABLED=0 and blank every
# key), and an error from Start/Stop/Restart, from the restart after Save or from a key or account list
# read is shown, not listed as a row. The page's own buttons are pressed (page JS, needs node)
t_webui_page_errors() {
    node -e "" >/dev/null 2>&1 || return 77
    cat > "$W/p.js" <<'JS'
const SH = "backend"; const E = {}; const TOASTS = []; const CMDS = []; let R = {}; let RENDERED = 0;
const $ = q => (E[q] = E[q] || {});
const t = k => k;
const toast = (m, err) => TOASTS.push((err ? "E:" : "I:") + m);
const renderStatus = s => { E.status = s; };
const renderForm = () => { RENDERED++; };
const renderKeys = r => { E.keys = r; }; const renderPw = r => { E.pw = r; }; let LAST_KEYS, LAST_PW, LAST_STATUS;
let FORM = { ENABLED: "0", PORT: "" }; const collectForm = () => FORM;
const b64enc = s => Buffer.from(s).toString("base64");
const b64dec = s => Buffer.from(s, "base64").toString();
function exec(c) { const v = / backend (\S+)/.exec(c)[1]; CMDS.push(v); return Promise.resolve(R[v] || { errno: 0, stdout: "", stderr: "" }); }
let CFG = null;
JS
    sed -n '/^const shq = /p; /^function apiErr(/,/r\.stdout; }$/p; /^async function api(/,/^}/p; /^async function apiIn(/,/^}/p; /^const ERR_KEYS = /,/};$/p; /^function ok(/,/^}/p; /^const TOGGLES = /,/\];$/p; /^const FIELDS = /,/^\];/p; /^function parseKV(/p; /^let _statusSeq=/p; /^async function refreshStatus(/,/^}/p; /^function partialErr(/p; /^async function loadConfig(/,/^}/p; /^async function saveConfig(/,/^}/p; /^async function loadKeys(/,/^}/p; /^function canLogin(/,/^}/p; /^let _armed=/,/^}/p; /^async function loadPw(/,/^}/p; /^const _busy=/,/^}/p; /^function guard(/,/^}/p; /^const daemonAction=/,/^},"daemon",queue);/p; /^\$("#btn\(Start\|Stop\|Restart\|Save\|Reload\)")\.onclick=/p' "$MOD/webroot/scripts.js" >> "$W/p.js"
    cat >> "$W/p.js" <<'JS'
const fail = { errno: 1, stdout: "", stderr: "boom" };
const good = s => ({ errno: 0, stdout: s, stderr: "" });
const ALL = [...TOGGLES, ...FIELDS.map(f => f[0])];
const errs = () => TOASTS.splice(0).filter(m => m.startsWith("E:")).join("|");
const state = () => (CFG === null ? "none" : "read") + " rendered=" + RENDERED + " save-off=" + E["#btnSave"].disabled;
(async () => {
  const out = [];
  R = { status: fail }; await refreshStatus();
  out.push("status:" + JSON.stringify(E.status) + " " + errs());
  R = { "get-config": fail }; await E["#btnReload"].onclick();
  out.push("load:" + state() + " " + errs());
  R = { "get-config": good("ENABLED\t" + b64enc("1") + "\n") }; await E["#btnReload"].onclick();
  out.push("load-partial:" + state() + " " + errs());
  CMDS.length = 0; await E["#btnSave"].onclick();
  out.push("save-unloaded:" + CMDS.filter(v => v === "set-config").length); TOASTS.length = 0;
  FORM = Object.fromEntries(ALL.map(k => [k, k === "PORT" ? "2299" : "1"]));
  R = { "get-config": good(ALL.map(k => k + "\t" + b64enc(FORM[k]) + "\n").join("")), "set-config": good("ok\n"), restart: fail };
  await E["#btnReload"].onclick();
  out.push("load-whole:" + state() + " " + errs());
  CMDS.length = 0; await E["#btnSave"].onclick();
  out.push("save-restart:" + CMDS.filter(v => v === "set-config").length + " " + errs());
  for (const b of ["#btnStart", "#btnStop", "#btnRestart"]) {
    R = { start: fail, stop: fail, restart: fail, status: good("running=0\n") };
    TOASTS.length = 0; await E[b].onclick();
    out.push(b + ":" + errs());
  }
  R = { "list-keys": fail, "list-pw": fail }; await loadKeys(); await loadPw();
  out.push("lists:" + JSON.stringify([E.keys, E.pw]) + " " + errs());
  process.stdout.write(out.join("\n"));
})();
JS
    o=$(node "$W/p.js" 2>&1) || { fail "node run failed: $o"; return 1; }
    e='err: command failed (exit 1: boom)'
    expect_eq "$o" "status:null E:$e
load:none rendered=0 save-off=true E:$e
load-partial:none rendered=0 save-off=true E:err_config
save-unloaded:0
load-whole:read rendered=1 save-off=false 
save-restart:1 E:$e
#btnStart:E:$e
#btnStop:E:$e
#btnRestart:E:$e
lists:[null,null] E:$e|E:$e"
}
# Settings, interface scale: scale and percentage follow the knob while it is dragged ("input"), not only
# when it is let go ("change"). The real shell.js on a small stand-in for the DOM; needs node.
t_webui_scale_slider_live() {
    node -e "" >/dev/null 2>&1 || return 77
    cat > "$W/s.js" <<'JS'
Object.defineProperty(globalThis, 'localStorage', { value: { getItem: function () { return null; }, setItem: function () {} } });
var L = {}, css = {}, readout = {}, slider = { matches: function (q) { return q === 'input[data-scale]'; } };
globalThis.window = globalThis;
globalThis.document = { readyState: 'complete', documentElement: { style: { setProperty: function (k, v) { css[k] = v; } } },
  querySelectorAll: function (q) { return q === '[data-scale-readout]' ? [readout] : q === 'input[data-scale]' ? [slider] : []; },
  addEventListener: function (t, f) { (L[t] = L[t] || []).push(f); } };
(0, eval)(require('fs').readFileSync(process.argv[2], 'utf8'));
var out = ['input', 'change'].map(function (t, i) {
  slider.value = ['1.15', '0.9'][i]; (L[t] || []).forEach(function (f) { f({ target: slider }); });
  return css['--ui-scale'] + ' ' + readout.textContent;
});
console.log(out.join('|'));
JS
    expect_eq "$(node "$W/s.js" "$MOD/webroot/shell.js" 2>&1)" "1.15 115%|0.9 90%"
}
# An update broken off between index.html and scripts.js leaves the scripts.js of an older version, which
# stops at once without #scaleRange and #scaleVal (a dead page until the resume): the slider and the
# percentage have these ids, each once
t_webui_scale_ids_kept() {
    h=$(cat "$MOD/webroot/index.html")
    expect_eq "$(printf '%s\n' "$h" | grep -c 'id="scaleRange"')" 1 && expect_eq "$(printf '%s\n' "$h" | grep -c 'id="scaleVal"')" 1 || return 1
    printf '%s\n' "$h" | grep -q '<input type="range"[^>]* id="scaleRange" data-scale ' || { fail "#scaleRange is not the slider"; return 1; }
    printf '%s\n' "$h" | grep -q '<b id="scaleVal" [^>]*data-scale-readout>' || fail "#scaleVal is not the percentage"
}
# The updater checks at boot and when the WebUI opens, on by default (vdlu/config.default): the About tab
# does not say in any language that it reaches the internet "only when you use" it
t_webui_about_updater_text() {
    grep -q '^auto_on_reboot=1' "$REPO/module/vdlu/config.default" || { fail "the updater is off by default: say so in the About tab"; return 1; }
    en=$(sed -n 's/^  "about_callout": "\(.*\)",$/\1/p' "$MOD/webroot/lang/en.js")
    expect_eq "$en" "This WebUI runs on your device. Only its update features reach the internet." || return 1
    grep -qF "data-i18n=\"about_callout\">$en</span>" "$MOD/webroot/index.html" || { fail "index.html differs from en.js"; return 1; }
    n=0
    while IFS='|' read -r _l _x; do
        _s=$(sed -n 's/^  "about_callout": "\(.*\)",$/\1/p' "$MOD/webroot/lang/$_l.json")
        [ -n "$_s" ] || { fail "$_l: no about_callout"; return 1; }
        expect_not "$_s" "$_x" || { fail "$_l: $_s"; return 1; }
        n=$((n + 1))
    done <<'EOF'
ar|تستخدم
cs|používáš
de|nutzt
es|usas
fa|استفاده
fr|utilisez
hi|उपयोग
id|menggunakan
it|usi.
ja|使用
ko|사용
nl|gebruikt
pl|używasz
pt|você
ru|пользуетесь
sv|använder
th|ใช้งาน
tr|kullandı
uk|користуєтеся
vi|sử dụng
zh|使用
EOF
    expect_eq "$(sed -n 's/^  "about_callout": "\(.*\)",$/\1/p' "$MOD/webroot/lang/en.json")" "$en" || return 1
    expect_eq "$n" "$(ls "$MOD/webroot/lang/"*.json | grep -cv '/en\.json$')"
}
# F27: a WebUI argument reaches the backend as one literal word: a user name read back
# from a hand-edited passwd file is not run by the shell (page JS, needs node: else SKIP)
t_webui_args_quoted() {
    node -e "" >/dev/null 2>&1 || return 77
    printf 'const SH = process.argv[2]; let CMD = "";\nfunction exec(c) { CMD = c; return Promise.resolve({ errno: 0, stdout: "", stderr: "" }); }\n' > "$W/run.js"
    sed -n '/^const shq = /p; /^function apiErr(/,/r\.stdout; }$/p; /^async function api(/,/^}/p; /^async function apiIn(/,/^}/p' "$MOD/webroot/scripts.js" >> "$W/run.js"
    printf 'const [verb, arg, inp] = process.argv.slice(3);\n(inp ? apiIn(verb, inp, arg) : api(verb, arg)).then(() => process.stdout.write(CMD));\n' >> "$W/run.js"
    printf '#!/bin/sh\ncat > "%s/stdin"; for a in "$@"; do printf "[%%s]" "$a"; done > "%s/args"\n' "$W" "$W" > "$W/backend"
    evil="x\$(touch $W/pwned)';touch $W/pwned2;'y"
    cmd=$(node "$W/run.js" "$W/backend" del-pw "$evil" </dev/null) || { fail "node run failed"; return 1; }
    sh -c "$cmd" </dev/null 2>/dev/null
    [ ! -e "$W/pwned" ] && [ ! -e "$W/pwned2" ] || { fail "argument run by the shell: $cmd"; return 1; }
    expect_eq "$(cat "$W/args" 2>/dev/null)" "[del-pw][$evil]" || return 1
    cmd=$(node "$W/run.js" "$W/backend" set-pw "$evil" QUJD </dev/null) || { fail "node run failed"; return 1; }
    sh -c "$cmd" 2>/dev/null
    [ ! -e "$W/pwned" ] && [ ! -e "$W/pwned2" ] || { fail "argument run by the shell: $cmd"; return 1; }
    expect_eq "$(cat "$W/args" 2>/dev/null)" "[set-pw][$evil]" || return 1
    expect_eq "$(cat "$W/stdin")" QUJD
}
# F4: a failed rewrite reports an error, keeps the old file and leaves no temp file
t_webui_write_failure() {
    [ "$(id -u)" = 0 ] && return 77
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    expect_eq "$(webui_in "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example" add-key)" ok || return 1
    expect_eq "$(webui_in "$h" set-pw root)" ok || return 1
    k=$(cat "$CE/authorized_keys"); p=$(cat "$CE/passwd")
    chmod 500 "$CE"
    for v in "del-key 1" "del-pw root"; do
        out=$(webui_in "$h" $v 2>/dev/null); rc=$?
        expect_has "$out" "err: " || { chmod 700 "$CE"; return 1; }
        [ "$rc" != 0 ] || { chmod 700 "$CE"; fail "$v: exit 0 on error"; return 1; }
    done
    chmod 700 "$CE"
    # set-pw re-asserts the dir mode itself; make the current file unreadable instead
    chmod 000 "$CE/passwd"
    out=$(webui_in "$h" set-pw shell 2>/dev/null); rc=$?
    chmod 600 "$CE/passwd"
    expect_has "$out" "err: " || return 1
    [ "$rc" != 0 ] || { fail "set-pw: exit 0 on error"; return 1; }
    expect_eq "$(cat "$CE/authorized_keys")" "$k" || return 1
    expect_eq "$(cat "$CE/passwd")" "$p" || return 1
    expect_eq "$(ls "$CE" | grep -c tmp)" 0 || return 1
    chmod 500 "$DATA"
    out=$(webui_in "PORT=2299" set-config 2>"$W/err"); rc=$?
    chmod 700 "$DATA"
    expect_has "$out" "err: " || return 1
    [ "$rc" != 0 ] || { fail "set-config: exit 0 on error"; return 1; }
    expect_eq "$(cat "$W/err")" ""
}
# F5: switching START_IN_BFU in the WebUI moves the secrets to the other store. The secrets in use win;
# one that was in the target store is set aside on encrypted storage (.bak), never lost and never valid
# again by itself. Saving the same mode moves nothing; a start takes leftovers off DE storage.
t_bfu_toggle_moves_secrets() {
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    one="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    two="ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAIQAiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIiIg== two@example"
    expect_eq "$(webui_in "$one" add-key)" ok || return 1
    expect_eq "$(webui_in "$h" set-pw root)" ok || return 1
    printf 'FAKEKEY ed25519\n' > "$CE/hostkey_ed25519"; chmod 600 "$CE/hostkey_ed25519"
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)" ok || return 1
    for f in authorized_keys passwd hostkey_ed25519; do
        [ -f "$DE/$f" ] || { fail "$f not moved to DE"; return 1; }
        [ ! -e "$CE/$f" ] || { fail "$f left in CE"; return 1; }
        expect_eq "$(mode_of "$DE/$f")" "-rw-------" || return 1
    done
    expect_eq "$(mode_of "$DE")" "drwx------" || return 1
    expect_eq "$(webui list-keys | cut -f2 | base64 -d)" "$one" || return 1
    # a key waiting in the target store does not come back into use: it is set aside
    mkdir -p "$CE"; printf '%s\n' "$two" > "$CE/authorized_keys"
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "$one" || return 1
    expect_eq "$(cat "$CE/authorized_keys.bak")" "$two" || return 1
    [ ! -e "$DE/authorized_keys" ] || { fail "readable copy left on DE"; return 1; }
    [ -f "$CE/passwd" ] && [ ! -e "$DE/passwd" ] || { fail "passwd not moved back"; return 1; }
    # same mode saved again: nothing moves
    x="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0N x@example"
    printf '%s\n' "$x" > "$DE/authorized_keys"
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(cat "$DE/authorized_keys")" "$x" || return 1
    # a start: the keys in use stay, the leftover goes to encrypted storage
    sh "$MOD/action.sh" >/dev/null
    expect_eq "$(cat "$CE/authorized_keys")" "$one" || return 1
    [ ! -e "$DE/authorized_keys" ] || { fail "leftover key still readable on DE"; return 1; }
    expect_eq "$(cat "$CE/authorized_keys.bak")" "$x"
}
# F37: a START_IN_BFU switch whose secrets cannot be moved answers an error and changes
# nothing: the config keeps the old mode and every secret stays in the old store, none
# half-moved (CE locked, target store not writable, one file not copyable)
t_bfu_move_failure_reported() {
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(webui_in "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example" add-key)" ok || return 1
    expect_eq "$(webui_in "$h" set-pw root)" ok || return 1
    printf 'FAKEKEY ed25519\n' > "$CE/hostkey_ed25519"; chmod 600 "$CE/hostkey_ed25519"
    c=$(cat "$DATA/config")
    unchanged() {
        expect_eq "$(cat "$DATA/config")" "$c" || return 1
        for f in authorized_keys passwd hostkey_ed25519; do [ -f "$CE/$f" ] || { fail "$f gone from CE"; return 1; }; done
        [ -z "$(ls -A "$DE" 2>/dev/null)" ] || { fail "DE holds: $(ls -A "$DE")"; return 1; }
        [ -z "$(ls "$DATA" | grep config.new)" ] || fail "config temp left"
    }
    : > "$DE"
    out=$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config); rc=$?
    expect_eq "$out" "err: could not move the secrets" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 when the target store is not writable"; return 1; }
    rm -f "$DE"; unchanged || return 1
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=false\n' > "$W/props"
    out=$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config); rc=$?
    expect_eq "$out" "err: unlock the device first" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 with CE locked"; return 1; }
    unchanged || return 1
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=true\n' > "$W/props"
    [ "$(id -u)" = 0 ] && return 0
    chmod 000 "$CE/passwd"
    out=$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config); rc=$?
    chmod 600 "$CE/passwd"
    expect_eq "$out" "err: could not move the secrets" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 when passwd cannot be copied"; return 1; }
    rmdir "$DE" 2>/dev/null; unchanged
}
# U3: a START_IN_BFU switch whose rename into the target store fails (the last file), or whose
# config install fails after the renames, answers an error and changes nothing: the config keeps
# its mode, every secret stays in the old store, the target store holds only what it held before.
# The source removal after a completed move is logged when it fails. mv and rm are PATH stubs
# that fail for one destination (FAIL_MV / FAIL_RM) and leave a marker, else run the real tool.
fail_stubs() {
    for _t in mv rm; do
        _r=$(command -v "$_t") || { fail "no $_t"; return 1; }
        _v=$(echo "FAIL_$_t" | tr a-z A-Z)
        printf '#!/bin/sh\nfor a; do l=$a; done\nif [ -n "$%s" ] && [ "$l" = "$%s" ]; then : > "%s/%s-failed"; exit 1; fi\nexec %s "$@"\n' \
            "$_v" "$_v" "$W" "$_t" "$_r" > "$STUB/$_t"
        chmod 755 "$STUB/$_t"
    done
}
# The same for a rename that fails late, a secret's or the config's own: every secret in use stays in the
# old store and none of them in the target; a host key that was in the target is set aside on encrypted
# storage, never lost. A source that cannot be removed after the switch is logged.
t_bfu_rename_failure_reported() {
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    fail_stubs || return 1
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(webui_in "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example" add-key)" ok || return 1
    expect_eq "$(webui_in "$h" set-pw root)" ok || return 1
    printf 'FAKEKEY ed25519\n' > "$CE/hostkey_ed25519"; chmod 600 "$CE/hostkey_ed25519"
    mkdir -p "$DE"; chmod 700 "$DE"; printf 'KEPT ed25519\n' > "$DE/hostkey_ed25519"
    c=$(cat "$DATA/config")
    unchanged() {
        expect_eq "$(cat "$DATA/config")" "$c" || return 1
        for f in authorized_keys passwd hostkey_ed25519; do [ -f "$CE/$f" ] || { fail "$f gone from CE"; return 1; }; done
        expect_eq "$(cat "$CE/hostkey_ed25519")" "FAKEKEY ed25519" || return 1
        expect_eq "$(ls -A "$DE" | tr '\n' ' ')" "" || return 1
        expect_eq "$(cat "$CE/hostkey_ed25519.bak")" "KEPT ed25519" || return 1
        [ -z "$(ls "$DATA" | grep config.new)" ] || fail "config temp left"
    }
    out=$(FAIL_MV=$DE/passwd webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config); rc=$?
    [ -e "$W/mv-failed" ] || { fail "mv stub not reached"; return 1; }
    expect_eq "$out" "err: could not move the secrets" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 when a secret could not be renamed"; return 1; }
    unchanged || return 1
    rm -f "$W/mv-failed"
    out=$(FAIL_MV=$DATA/config webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config); rc=$?
    [ -e "$W/mv-failed" ] || { fail "mv stub not reached (config)"; return 1; }
    expect_eq "$out" "err: install failed" || return 1
    [ "$rc" != 0 ] || { fail "exit 0 when the config could not be installed"; return 1; }
    unchanged || return 1
    out=$(FAIL_RM=$CE/passwd webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)
    [ -e "$W/rm-failed" ] || { fail "rm stub not reached"; return 1; }
    expect_eq "$out" ok || return 1
    expect_eq "$(cat "$DE/passwd")" "root:$h" || return 1
    grep -q "could not remove $CE/passwd" "$DATA/state/daemon.log" || fail "failed source removal not logged"
}
# A hostkey_* file whose name holds a space (a hand-made backup) never makes a switch lose
# another secret: the host key in use survives a failed config install and is the one in use after a
# completed switch; the one that was in the target store is set aside, the odd one moves along.
t_bfu_move_odd_names() {
    fail_stubs || return 1
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    mkdir -p "$CE" "$DE"; chmod 700 "$CE" "$DE"
    printf 'FAKEKEY ce\n' > "$CE/hostkey_ed25519"; printf 'OLD ce\n' > "$CE/hostkey_ed25519 old"
    printf 'KEPT de\n' > "$DE/hostkey_ed25519"
    out=$(FAIL_MV=$DATA/config webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)
    expect_eq "$out" "err: install failed" || return 1
    expect_eq "$(cat "$CE/hostkey_ed25519" 2>/dev/null)" "FAKEKEY ce" || { fail "host key in use lost"; return 1; }
    expect_eq "$(cat "$CE/hostkey_ed25519 old" 2>/dev/null)" "OLD ce" || return 1
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(cat "$DE/hostkey_ed25519" 2>/dev/null)" "FAKEKEY ce" || return 1
    expect_eq "$(cat "$DE/hostkey_ed25519 old" 2>/dev/null)" "OLD ce" || return 1
    expect_eq "$(cat "$CE/hostkey_ed25519.bak" 2>/dev/null)" "KEPT de" || fail "host key of the target store lost"
}
# A START_IN_BFU switch with no secret to move yet (fresh install: the source store missing, or
# present and empty) answers ok and saves the new mode
t_bfu_switch_nothing_to_move() {
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)" ok || return 1
    expect_has "$(cat "$DATA/config")" "START_IN_BFU='1'" || return 1
    mkdir -p "$DE"; chmod 700 "$DE"
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config)" ok || return 1
    expect_has "$(cat "$DATA/config")" "START_IN_BFU='0'"
}
# R1: a temp file left in the target store by a killed earlier switch is never renamed into place: an old
# account or key in it must not become valid again
t_bfu_stale_temp_ignored() {
    mkdir -p "$CE" "$DE"; chmod 700 "$CE" "$DE"
    printf 'FAKEKEY ce\n' > "$CE/hostkey_ed25519"; printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example\n' > "$CE/authorized_keys"
    echo STALE > "$DE/hostkey_ed25519.new"; echo STALE > "$DE/passwd.new"
    cfg START_IN_BFU=0 PORT=2299
    expect_eq "$(webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config)" ok || return 1
    expect_eq "$(cat "$DE/hostkey_ed25519")" "FAKEKEY ce" || { fail "stale temp renamed over the host key"; return 1; }
    expect_eq "$(ls -A "$DE" | tr '\n' ' ')" "authorized_keys hostkey_ed25519 " || { fail "a stale temp came into use"; return 1; }
    [ ! -e "$CE/authorized_keys" ] || fail "authorized_keys not moved"
}
t_webui_status() {
    cfg PORT=2299
    s=$(webui status)
    expect_has "$s" "running=0" || return 1
    expect_has "$s" "port=2299" || return 1
    expect_has "$s" "mode=AFU" || return 1
    expect_has "$s" "abi=x86_64" || return 1
    expect_has "$s" "secret_dir=$CE" || return 1
    printf '%s\n' "$s" | grep -qx 'hostkey_fp=' || fail "hostkey_fp not empty" || return 1
    out=$(webui bogus); rc=$?
    expect_eq "$out" "err: unknown verb: bogus" || return 1
    [ "$rc" != 0 ] || fail "exit 0 on unknown verb"
}

# since v1.10 the page (apiErr) turns a non-zero exit into "err: command failed" and drops the
# reply: every data verb exits 0 on success, also when the last file line is a comment or blank
t_webui_verbs_exit_zero() {
    h='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
    rc_of() { "$@" >/dev/null 2>&1; echo $?; }
    expect_eq "$(rc_of webui_in "$(printf 'PORT=2299\nLISTEN_ALL=0')" set-config)" 0 || return 1
    expect_eq "$(rc_of webui_in "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example" add-key)" 0 || return 1
    expect_eq "$(rc_of webui_in "$h" set-pw root)" 0 || return 1
    printf '# a comment\n\n' >> "$CE/authorized_keys"; printf '# a comment\n' >> "$CE/passwd"
    for v in status get-config list-keys list-pw "del-key 1" "del-pw root"; do
        expect_eq "$(rc_of webui $v)" 0 || { fail "$v"; return 1; }
    done
}

# The "Without the WebUI" password recipe in docs/USER-GUIDE.md prints the line the WebUI would store:
# run with a made-up password and salt, its hash equals the page's own pbkdf2Spec() (scripts.js, in
# node, same salt), and set-pw accepts it. Needs python3 and node (else SKIP).
t_doc_pw_recipe_matches_page() {
    command -v python3 >/dev/null 2>&1 && node -e "" >/dev/null 2>&1 || return 77
    sed -n "s/^python3 -c '\(.*\)'\$/\1/p" "$REPO/docs/USER-GUIDE.md" > "$W/recipe.py"
    [ "$(wc -l < "$W/recipe.py")" = 1 ] || { fail "no single python3 recipe in USER-GUIDE.md"; return 1; }
    doc=$(python3 -I -c 'import getpass, os, sys; getpass.getpass = lambda *a: "made-up pass"; os.urandom = lambda n: bytes(range(n)); exec(open(sys.argv[1]).read())' "$W/recipe.py") \
        || { fail "recipe failed"; return 1; }
    sed -n '/^const enc *=/p; /^function hex(/p; /^async function pbkdf2Spec(/,/^}/p' "$MOD/webroot/scripts.js" > "$W/pg.js"
    printf '%s\n' 'crypto.getRandomValues = a => { a.forEach((_, i) => { a[i] = i; }); return a; };' \
        'pbkdf2Spec("made-up pass", 600000).then(s => process.stdout.write(s));' >> "$W/pg.js"
    page=$(node "$W/pg.js") || { fail "page hash failed"; return 1; }
    expect_has "$page" 'pbkdf2-sha256$600000$000102030405060708090a0b0c0d0e0f$' || return 1
    expect_eq "$doc" "root:$page" || return 1
    expect_eq "$(webui_in "${doc#root:}" set-pw root)" ok
}

# --- cases: the page in a browser ------------------------------------------------
# A password over 100 bytes is not taken: the server refuses it before it looks at the hash
# (DROPBEAR_MAX_PASSWORD_LEN 100, https://github.com/mkj/dropbear/blob/DROPBEAR_2026.95/src/sysoptions.h).
# Bytes count, not letters; the password that was there stays, and the page says that something is wrong, with
# an advice that is not false, in a language that has no text for it too
t_webui_page_pw_too_long() {
    page_run <<'JS'
page(async () => {
  await tab("pw"); const good = "Aa1!" + "x".repeat(96);
  await setPw(good); check("100 bytes: stored", storedFor("root", good)); const line = read(PASSWD);
  async function refused(what, p, T) {
    const r = await setPw(p);
    check(what + ": stored password unchanged", read(PASSWD) === line);
    if (read(PASSWD) !== line) fs.writeFileSync(PASSWD, line);
    check(what + ": no 'Password set'", r.toasts.filter(x => !x.err).map(x => x.text), []);
    check(what + ": the page says it is not taken (hint: " + r.hint + ")", r.toasts.some(x => x.err) || !r.hint.includes(T.pw_hint_root.trim()));
    check(what + ": no false advice", [T.pw_hint_min, T.pw_hint_match].includes(r.hint), false);
    check(what + ": no bare text key", rawKey(r.hint + "|" + r.toasts.map(x => x.text).join("|")), false);
  }
  await refused("101 letters", good + "x", EN);
  await refused("35 letters of 101 bytes", "€".repeat(33) + "a1", EN);
  await refused("60 Cyrillic letters, 120 bytes", "ж".repeat(60), EN);
  await language("de"); await refused("101 letters, German page", good + "x", text("de"));
  const next = "Bb2?" + "y".repeat(96); await setPw(next);
  check("100 bytes after a refusal: stored", storedFor("root", next));
});
JS
}
# 12 characters up to exactly 100 bytes are taken, also in letters of two, three or four bytes, for each
# account, and the stored hash is the one the server computes from the UTF-8 bytes
t_webui_page_pw_lengths() {
    page_run <<'JS'
page(async () => {
  await tab("pw");
  for (const [what, p, bytes] of [["12 letters", "abcdefghijkl", 12], ["99 letters", "Aa1!" + "x".repeat(95), 99], ["100 letters", "Aa1!" + "x".repeat(96), 100],
    ["50 letters of two bytes", "ж".repeat(50), 100], ["33 of three bytes and one", "€".repeat(33) + "a", 100], ["25 of four bytes", "😀".repeat(25), 100], ["blanks at both ends", "  twelve plus ", 14]]) {
    if (Buffer.byteLength(p) !== bytes) throw new Error("wrong sample " + what);
    fs.rmSync(PASSWD, { force: true }); const r = await setPw(p);
    check(what + ": answer", r.toasts, [{ text: "Password set for root", err: false }]);
    check(what + ": stored hash", storedFor("root", p));
  }
});
JS
}
# an empty or short password and two that differ: the hints of before, the button is off and nothing is sent
t_webui_page_pw_hints() {
    page_run <<'JS'
page(async () => {
  await tab("pw"); const MIN = "Use at least 12 characters.", DIFF = "Passwords do not match.", max = "Aa1!" + "x".repeat(96);
  check("fresh page", [await shown("#pwHint"), await ev(el("#btnSetPw") + ".disabled")], [MIN, true]);
  for (const [what, p, p2, hint] of [["empty", "", "", MIN], ["11 letters", "abcdefghijk", "abcdefghijk", MIN], ["one short, one long", "short", max, MIN],
    ["12 letters, last one differs", "abcdefghijkl", "abcdefghijkm", DIFF], ["100 bytes, 99 repeated", max, max.slice(1), DIFF]]) {
    const r = await setPw(p, p2);
    check(what, [r.hint, r.off, r.sent, read(PASSWD)], [hint, true, 0, ""]);
  }
  await fillPw("abcdefghijkl"); check("12 letters twice: button on", await ev(el("#btnSetPw") + ".disabled"), false);
  await fillPw("abcdefghijkl", ""); check("not repeated yet: button off", await ev(el("#btnSetPw") + ".disabled"));
});
JS
}
# the password never leaves the page in clear text (nor merely encoded): not in a command, a request, the
# console, the browser's storage, a message or a file; when it is taken, when the backend fails, when refused
t_webui_page_pw_not_leaked() {
    page_run <<'JS'
page(async () => {
  await tab("pw"); const said = [], used = ["Taken-pass-0001", "Failed-pass-0002", "Shrt-pw-003", "Long-pass-0004" + "z".repeat(90)];
  for (const p of used) {
    if (p.startsWith("Failed")) FAIL["set-pw"] = [1, "err: write failed\n"]; else delete FAIL["set-pw"];
    const r = await setPw(p); said.push(r.hint, J(r.toasts));
    if (p.startsWith("Taken")) check("taken", storedFor("root", p));
    if (p.startsWith("Failed")) check("failure shown", r.toasts.map(x => x.err), [true]);
  }
  const files = []; (function walk(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const f = d + "/" + e.name; if (e.isDirectory()) walk(f); else if (e.isFile()) files.push(f + read(f)); } })(process.env.VDDB_ROOT);
  const places = { commands: CMDS.map(c => c.cmd), "decoded commands": CMDS.flatMap(c => (c.cmd.match(/[A-Za-z0-9+\/]{12,}=*/g) || []).map(b => Buffer.from(b, "base64").toString())),
    requests: REQS, console: CONSOLE, storage: [await ev("JSON.stringify([Object.entries(localStorage),Object.entries(sessionStorage),document.cookie,location.href])")], messages: said, files };
  check("places searched hold something", CMDS.some(c => c.verb === "set-pw") && REQS.length > 3 && files.length > 1);
  for (const [k, v] of Object.entries(places)) for (const p of used)
    for (const [how, x] of [["clear", p], ["base64", Buffer.from(p).toString("base64").replace(/=+$/, "").slice(0, -1)], ["hex", Buffer.from(p).toString("hex")]])
      check(k + ": " + p.slice(0, 11) + " in " + how, v.some(s => s.includes(x)), false);
});
JS
}
# Set password whose answer is an error keeps the old password and what was typed; two taps in the same moment
# then store it once; after the page is opened again the account is listed and the fields are empty
t_webui_page_pw_failed_then_twice() {
    page_run <<'JS'
page(async () => {
  await tab("pw"); const old = "old password 1", next = "ж".repeat(50);
  await setPw(old); const line = read(PASSWD);
  FAIL["set-pw"] = [1, "err: write failed\n"]; const r = await setPw(next); delete FAIL["set-pw"];
  check("failure shown", r.toasts, [{ text: "err: write failed", err: true }]);
  check("old password stays", read(PASSWD) === line);
  check("typed text stays", [await val("#pwPass"), await val("#pwPass2"), await ev(el("#btnSetPw") + ".disabled")], [next, next, false]);
  const n = CMDS.length; await ev("__toasts.length=0; (b=>{b.click(); b.click();})(" + el("#btnSetPw") + ")");
  await until("__toasts.length>0", "an answer"); await quiet();
  check("two taps: one set-pw", CMDS.slice(n).filter(c => c.verb === "set-pw").length, 1);
  check("new password stored once", storedFor("root", next));
  await load(); await tab("pw");
  check("after a reload", [await ev('[...document.querySelectorAll("#pwList li .mono")].map(e=>e.textContent)'), await val("#pwPass"), await val("#pwPass2")], [["root"], "", ""]);
});
JS
}
# Save refuses a number the server would not run with: the message names the setting, the config stays as it
# was, no restart, and all that was typed stays in the form; put right, it is saved. Also in a language that
# has no text for it
t_webui_page_number_refused() {
    cfg PORT=2299 IDLE_TIMEOUT=600 KEEPALIVE=30
    page_run <<'JS'
page(async () => {
  await tab("settings"); await type(fld("HOME_DIR"), "/data/typed"); let was = config();
  async function refused(k, v, ...T) {
    await type(fld(k), v); const n = starts().length, r = await press("#btnSave"), w = k + " " + v;
    check(w + ": an error that names it (said: " + r.said + ")", names(r.said, k, EN, ...T) && !r.said.includes((T[0] || EN).toast_saving) && !rawKey(r.said));
    check(w + ": nothing written", config() === was); check(w + ": no restart", starts().length, n);
    check(w + ": typed values stay", [await holds(k, v), await val(fld("HOME_DIR"))], [true, "/data/typed"]);
    if (config() !== was) was = config();
  }
  for (const [k, v, good] of [["IDLE_TIMEOUT", "1.5", "600"], ["IDLE_TIMEOUT", "1000000000", "600"], ["KEEPALIVE", "-300", "30"], ["KEEPALIVE", "1e2", "30"], ["MAX_AUTH_TRIES", "0", "3"], ["RECEIVE_WINDOW", "256k", ""]]) {
    await refused(k, v); await type(fld(k), good);
  }
  await language("de"); await refused("IDLE_TIMEOUT", "1.5", text("de"));
  await type(fld("IDLE_TIMEOUT"), "900"); await press("#btnSave");
  check("put right: saved and used", [conf("IDLE_TIMEOUT"), conf("HOME_DIR"), argv().includes(" -I 900 ")], ["900", "/data/typed", true]);
});
JS
}
# a typing error in a number field, which the browser hands over as an empty value, is refused like any other
# wrong number: not saved as empty (which would switch the setting off without a word)
t_webui_page_number_typo() {
    cfg PORT=2299 IDLE_TIMEOUT=600 KEEPALIVE=30 MAX_AUTH_TRIES=2
    page_run <<'JS'
page(async () => {
  await tab("settings");
  for (const [k, v, good] of [["IDLE_TIMEOUT", "60-0", "600"], ["KEEPALIVE", "3-", "30"], ["MAX_AUTH_TRIES", "2e", "2"]]) {
    const was = config(), n = starts().length; await type(fld(k), v); const r = await press("#btnSave");
    check(k + " " + v + ": an error that names it (said: " + r.said + ")", names(r.said, k, EN) && !r.said.includes(EN.toast_saving));
    check(k + " " + v + ": the setting in the config", conf(k), good); check(k + " " + v + ": nothing written", config() === was);
    check(k + " " + v + ": no restart", starts().length, n); check(k + " " + v + ": the typed text stays", await holds(k, v));
    await type(fld(k), good);
  }
});
JS
}
# Save takes every number the server runs with: 0, leading zeros, 9 digits, and a field emptied on purpose
# (the default); after the page is opened again they are there
t_webui_page_number_saved() {
    cfg PORT=2299 IDLE_TIMEOUT=600 KEEPALIVE=30 MAX_AUTH_TRIES=2 RECEIVE_WINDOW=65536
    page_run <<'JS'
page(async () => {
  await tab("settings");
  async function save(what, v, args, not) {
    for (const k in v) await type(fld(k), v[k]);
    const r = await press("#btnSave"); check(what + ": answer", r.toasts, [{ text: "Saved, restarting…", err: false }]);
    for (const k in v) check(what + ": " + k + " in the config", conf(k), v[k]);
    for (const a of args) check(what + ": server got" + a + "(" + argv() + ")", argv().includes(a));
    for (const a of not) check(what + ": server got no" + a + "(" + argv() + ")", argv().includes(a), false);
  }
  await save("highest", { IDLE_TIMEOUT: "999999999", KEEPALIVE: "0045", MAX_AUTH_TRIES: "1", RECEIVE_WINDOW: "10485760" }, [" -I 999999999 ", " -K 0045 ", " -T 1 ", " -W 10485760 "], []);
  await load(); await tab("settings");
  check("after a reload", [Number(await val(fld("IDLE_TIMEOUT"))), Number(await val(fld("KEEPALIVE"))), await val(fld("MAX_AUTH_TRIES")), await val(fld("RECEIVE_WINDOW"))], [999999999, 45, "1", "10485760"]);
  await save("zero", { IDLE_TIMEOUT: "0", KEEPALIVE: "0" }, [], [" -I ", " -K "]);
  await save("emptied", { IDLE_TIMEOUT: "", KEEPALIVE: "", MAX_AUTH_TRIES: "", RECEIVE_WINDOW: "" }, [" -T 3 "], [" -I ", " -K ", " -W "]);
});
JS
}
# the port keeps its own check and message in the page: a typing error ("80-23", empty to the browser), 0, a
# sign, a fraction and 65536 are refused and stay in the form, 1 and 65535 are saved. A text the page's language
# lacks is shown in English (the German file loses this one here), one it has in that language
t_webui_page_port_checked() {
    cfg PORT=2299
    sed -n 's/^  "err_port": "\(.*\)",$/\1/p' "$MOD/webroot/lang/de.json" > "$W/de_port"
    page_run <<'JS'
page(async () => {
  await tab("settings"); const MSG = "The port must be between 1 and 65535."; let was = config();
  const refused = async (v, msg) => {
    await type(fld("PORT"), v); const r = await press("#btnSave");
    check("PORT " + v, [r.toasts, r.verbs, config() === was, await holds("PORT", v)], [[{ text: msg, err: true }], [], true, true]);
  };
  for (const v of ["80-23", "0", "65536", "-22", "1.5"]) await refused(v, MSG);
  for (const v of ["1", "65535"]) {
    await type(fld("PORT"), v); const r = await press("#btnSave");
    check("PORT " + v, [r.toasts.map(x => x.text), conf("PORT"), argv().includes(" -p 127.0.0.1:" + v + " ")], [["Saved, restarting…"], v, true]);
  }
  was = config(); const own = read(W + "/de_port").trim(), f = MOD + "/webroot/lang/de.json", de = text("de");
  check("the German file has the text", own.length > 0 && own !== MSG);
  await language("de"); await refused("65536", own);
  delete de.err_port; fs.writeFileSync(f, J(de)); await load(); await tab("settings"); await refused("65536", MSG);
});
JS
}
# a config edited by hand with numbers the server cannot use: the daemon starts with the defaults, the page
# opens with the whole form and no error, and with right numbers typed Save works
t_webui_page_hand_edited_number() {
    cfg PORT=2299 IDLE_TIMEOUT=1.5 KEEPALIVE=-300 MAX_AUTH_TRIES=1e2 RECEIVE_WINDOW=256k HOME_DIR=/data/mine
    s=$(cat "$DATA/config")
    expect_has "$(sh "$MOD/action.sh")" "VD Dropbear is running." || return 1
    wait_for '[ -n "$(last_argv)" ]' || { fail "daemon never started"; return 1; }
    a=" $(last_argv | tr '\n' ' ')"
    expect_has "$a" " 127.0.0.1:2299 " && expect_has "$a" " -T 3 " || return 1
    for o in -I -K -W; do expect_not "$a" " $o " || return 1; done
    page_run <<'JS' || return
page(async () => {
  check("running", await shown("#sMain"), "Running"); await tab("settings");
  check("settings in the form", await ev('new Set([...document.querySelectorAll("[data-k]")].map(e=>e.dataset.k)).size'), 24);
  check("the others as written", [await val(fld("PORT")), await val(fld("HOME_DIR"))], ["2299", "/data/mine"]);
  check("no error", (await ev("__toasts")).filter(x => x.err), []);
  check("opening the page writes nothing", conf("IDLE_TIMEOUT"), "1.5");
  for (const [k, v] of [["IDLE_TIMEOUT", "900"], ["KEEPALIVE", "30"], ["MAX_AUTH_TRIES", "4"], ["RECEIVE_WINDOW", "65536"]]) await type(fld(k), v);
  await press("#btnSave"); check("right numbers reach the server: " + argv(), argv().includes(" -T 4 ") && argv().includes(" -I 900 ") && argv().includes(" -K 30 ") && argv().includes(" -W 65536 "));
});
JS
}
# Save when the backend refuses (another start is under way) keeps what was typed; then two taps in the same
# moment save and restart once, and a number typed while the restart is still answering is kept
t_webui_page_save_failed_then_twice() {
    cfg PORT=2299 IDLE_TIMEOUT=600
    page_run <<'JS'
page(async () => {
  await tab("settings"); const was = config(); await type(fld("IDLE_TIMEOUT"), "900");
  FAIL["set-config"] = [1, "err: busy\n"]; const r = await press("#btnSave"); delete FAIL["set-config"];
  check("refused by the backend", [r.toasts, r.verbs, config() === was, await val(fld("IDLE_TIMEOUT"))], [[{ text: "Another start or stop is still running. Try again in a moment.", err: true }], ["set-config"], true, "900"]);
  let free; HOLD.restart = new Promise(x => free = x); const n = CMDS.length;
  await ev("(b=>{b.click(); b.click();})(" + el("#btnSave") + ")");
  await until(() => CMDS.slice(n).some(c => c.verb === "restart"), "restart"); await type(fld("KEEPALIVE"), "45"); free(); await quiet();
  check("two taps: one save, one restart", ["set-config", "restart"].map(v => CMDS.slice(n).filter(c => c.verb === v).length), [1, 1]);
  check("saved", [conf("IDLE_TIMEOUT"), conf("KEEPALIVE")], ["900", "0"]);
  check("typed during the restart", await val(fld("KEEPALIVE")), "45");
  delete HOLD.restart; await press("#btnSave"); check("saved next", [conf("KEEPALIVE"), argv().includes(" -I 900 -K 45 ")], ["45", true]);
});
JS
}

# --- cases: lifecycle ----------------------------------------------------------
t_action_start() {
    cfg PORT=2299 "EXTRA_ENV='FOO=bar;BAZ=q x'" HIDE_IDENT=1
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is running." || return 1
    wait_for '[ -s "$FAKE/started" ]' || { fail "daemon never started"; return 1; }
    p=$(listener)
    expect_has "$out" "pid    : $p" || return 1
    expect_has "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2299" || return 1
    expect_eq "$(mode_of "$CE/hostkey_ed25519")" "-rw-------" || return 1
    expect_eq "$(mode_of "$CE")" "drwx------" || return 1
    wait_for '[ -s "$FAKE/env.$p" ]' || return 1
    e=$(cat "$FAKE/env.$p")
    expect_has "$e" "DROPBEAR_AUTHKEYS=$ROOT/dev/vddropbear/authorized_keys" || return 1
    expect_has "$e" "DROPBEAR_PASSWD_FILE=$CE/passwd" || return 1
    expect_has "$e" "DROPBEAR_IDENT=SSH-2.0-" || return 1
    expect_has "$e" "FOO=bar" || return 1
    expect_has "$e" "BAZ=q x" || return 1
    expect_eq "$(readlink "$ROOT/dev/vddropbear/authorized_keys")" "$CE/authorized_keys" || return 1
    expect_eq "$(mode_of "$ROOT/dev/vddropbear")" "drwx------" || return 1
    [ ! -L "$DATA/bin/scp" ] && cmp -s "$DATA/bin/scp" "$B/scp" || fail "tools not copied"
}
# A started daemon's Action output names the host-key fingerprint (dropbearkey -y, as the WebUI status),
# so a manager without a WebUI can check the key an SSH client shows at its first connection
t_action_hostkey_fp() {
    cfg PORT=2299
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is running." || return 1
    expect_has "$out" "  hostkey: sha256:FAKEFP" || return 1
    expect_has "$(cat "$FAKE/keygen.log")" "-y -f $CE/hostkey_ed25519"
}
# Dropbear 2026.95 refuses a group/other-writable authorized_keys: a start puts the real file back to
# 0600 (the root owner half needs root, not checked here); a missing file is not created, and with
# public-key login off the file is left alone
t_authkeys_mode_reasserted() {
    cfg PORT=2299
    mkdir -p "$CE"; printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example\n' > "$CE/authorized_keys"; chmod 664 "$CE/authorized_keys"
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is running." || return 1
    expect_eq "$(mode_of "$CE/authorized_keys")" "-rw-------" || return 1
    expect_eq "$(cat "$CE/authorized_keys")" "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example" || return 1
    rm -f "$CE/authorized_keys"
    webui restart >/dev/null
    [ ! -e "$CE/authorized_keys" ] || { fail "missing keys file created"; return 1; }
    cfg PORT=2299 PUBKEY_AUTH=0
    : > "$CE/authorized_keys"; chmod 664 "$CE/authorized_keys"
    webui restart >/dev/null
    expect_eq "$(mode_of "$CE/authorized_keys")" "-rw-rw-r--"
}
# F7: an empty host key file (crash between create and write) is regenerated;
# dropbearkey (and the stub) refuse to overwrite an existing file
t_empty_hostkey_regenerated() {
    cfg PORT=2299
    mkdir -p "$CE"; : > "$CE/hostkey_ed25519"
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is running." || return 1
    [ -s "$CE/hostkey_ed25519" ] || fail "host key still empty"
}
# A host key dropbearkey fails to generate is logged with dropbearkey's own message, so Action's last
# log lines (and the WebUI's last_log) name why the start failed, not only "no host key". Made-up text.
t_hostkey_keygen_error_logged() {
    cfg PORT=2299
    printf '#!/bin/sh\necho "made-up keygen failure" >&2\nexit 1\n' > "$B/dropbearkey"; chmod 755 "$B/dropbearkey"
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "FAILED" || return 1
    expect_has "$out" "dropbearkey failed: made-up keygen failure" || return 1
    [ ! -s "$FAKE/started" ] || fail "started without a host key"
}
# F8: the daemon log is cut at start once it is over 1 MiB: its newest lines stay, in the same file (an open
# session keeps appending to it); a small log is left alone
t_log_rotated() {
    cfg PORT=2299
    mkdir -p "$DATA/state"
    awk 'BEGIN { for (i = 1; i <= 20000; i++) printf "line %06d of the daemon log, sixty bytes long, more or less\n", i }' > "$DATA/state/daemon.log"
    ln "$DATA/state/daemon.log" "$W/witness"
    sh "$MOD/action.sh" >/dev/null
    n=$(wc -c < "$DATA/state/daemon.log")
    [ "$n" -lt 1048576 ] || { fail "log not cut ($n bytes)"; return 1; }
    grep -q '^line 020000 ' "$W/witness" || { fail "the newest lines are gone, or the file was replaced"; return 1; }
    grep -q '^line 000001 ' "$W/witness" && { fail "the oldest lines were kept"; return 1; }
    webui restart >/dev/null
    grep -q '^line 020000 ' "$DATA/state/daemon.log" || fail "a small log was cut"
}
# F8b: the first start with no daemon.log yet must not print errors
t_start_without_log_quiet() {
    cfg PORT=2299
    mkdir -p "$CE"; printf 'FAKEKEY ed25519\n' > "$CE/hostkey_ed25519"
    rm -f "$DATA/state/daemon.log"
    err=$(sh "$MOD/action.sh" 2>&1 >/dev/null)
    expect_eq "$err" ""
}
# F10: EXTRA_ENV values are taken literally, not glob-expanded against the cwd
t_extra_env_no_glob() {
    cfg "EXTRA_ENV='FOO=*'"
    mkdir -p "$W/cwd"; : > "$W/cwd/FOO=expanded"
    (cd "$W/cwd" && sh "$MOD/action.sh" >/dev/null)
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "no start"; return 1; }
    expect_has "$(cat "$FAKE/env.$(listener)")" "FOO=*"
}
# An EXTRA_ENV pair whose name the shell cannot export (here 1X) is skipped and logged by its name:
# the daemon still starts with the other pairs and its argv split into separate arguments (a failed
# export ended the launcher in dash/ash, and in mksh left IFS=';', so the argv was one argument)
t_extra_env_bad_name_skipped() {
    cfg PORT=2299 "EXTRA_ENV='1X=madeupvalue;FOO=1'"
    sh "$MOD/action.sh" >/dev/null 2>&1
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "daemon never started"; return 1; }
    expect_has "$(cat "$FAKE/env.$(listener)")" "FOO=1" || return 1
    expect_has "$(last_argv)" "-p
127.0.0.1:2299
" || return 1
    expect_has "$(cat "$DATA/state/daemon.log")" "EXTRA_ENV: skipped '1X'" || return 1
    expect_not "$(cat "$DATA/state/daemon.log")" "madeupvalue"
}
# An EXTRA_ENV pair named DROPBEAR_* (the prefix reserved for the module) is skipped and logged by its
# name, never exported or recorded: the daemon keeps the module's own value (with PUBKEY_AUTH=0 the
# keys path names a file that does not exist). Made-up values.
t_extra_env_dropbear_name_skipped() {
    cfg PUBKEY_AUTH=0 "EXTRA_ENV='DROPBEAR_AUTHKEYS=/made/up/keys;DROPBEAR_MADE_UP=madeupvalue;FOO=1'"
    sh "$MOD/action.sh" >/dev/null 2>&1
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "daemon never started"; return 1; }
    _e=$(cat "$FAKE/env.$(listener)")
    expect_has "$_e" "DROPBEAR_AUTHKEYS=$CE/.pubkey-disabled" || return 1
    expect_not "$_e" "/made/up/keys" || return 1
    expect_not "$_e" "DROPBEAR_MADE_UP" || return 1
    expect_has "$_e" "FOO=1" || return 1
    _g=$(cat "$DATA/state/daemon.log")
    expect_has "$_g" "EXTRA_ENV: skipped 'DROPBEAR_AUTHKEYS'" || return 1
    expect_has "$_g" "EXTRA_ENV: skipped 'DROPBEAR_MADE_UP'" || return 1
    expect_not "$_g" "madeupvalue" || return 1
    expect_eq "$(cat "$DATA/state/extra_env")" "FOO=1"
}
# A DROPBEAR_* pair an older build exported and recorded, still configured, is not kept by a restart
# run from an SSH session of that daemon (its env carries the pair, -e): the module's own value
# replaces the pair's, a DROPBEAR_* name the module does not set is unset, and a recorded line equal
# to the module's own value does not unset it. With no vddropbear process left the record holds no
# DROPBEAR_* line. Made-up values.
t_extra_env_dropbear_name_stale() {
    _l=""; echo 1 > "$FAKE/sessions"   # every listener keeps one session open
    restart_with() { env "$@" sh "$WEBUI" restart >/dev/null 2>&1
        wait_for '[ "$(listener)" != "$_l" ] && [ -s "$FAKE/env.$(listener)" ]' || { fail "no restart ($*)"; return 1; }
        _l=$(listener); _e=$(cat "$FAKE/env.$_l"); }
    cfg "EXTRA_ENV='DROPBEAR_AUTHKEYS=/made/up/keys;DROPBEAR_MADE_UP=madeupvalue;FOO=1'"
    restart_with || return 1
    printf '%s\n' DROPBEAR_AUTHKEYS=/made/up/keys DROPBEAR_MADE_UP=madeupvalue \
        "DROPBEAR_PASSWD_FILE=$CE/passwd" FOO=1 > "$DATA/state/extra_env"
    restart_with DROPBEAR_AUTHKEYS=/made/up/keys DROPBEAR_MADE_UP=madeupvalue \
        "DROPBEAR_PASSWD_FILE=$CE/passwd" FOO=1 || return 1
    expect_has "$_e" "DROPBEAR_AUTHKEYS=$ROOT/dev/vddropbear/authorized_keys" || return 1
    expect_not "$_e" "/made/up/keys" || return 1
    expect_not "$_e" "DROPBEAR_MADE_UP" || { fail "recorded DROPBEAR_* pair inherited from an old session"; return 1; }
    expect_has "$_e" "DROPBEAR_PASSWD_FILE=$CE/passwd" || return 1
    expect_has "$_e" "FOO=1" || return 1
    webui stop >/dev/null
    wait_for '[ -z "$(fake_pids)" ]' || { fail "stop left processes"; return 1; }
    restart_with || return 1
    expect_eq "$(cat "$DATA/state/extra_env")" "FOO=1"
}
# A pair dropped from EXTRA_ENV is not kept by a restart run from an SSH session of an older daemon
# (its env carries the pair, -e), also after a restart from a clean env (the manager) in between;
# a name the module exports itself (HOME) stays, and the same name with another value (the
# platform's own) is kept. With no vddropbear process left (Stop ends the sessions) the record of
# dropped pairs is forgotten. Made-up values.
t_extra_env_dropped_not_inherited() {
    _l=""; echo 1 > "$FAKE/sessions"   # every listener keeps one session open
    restart_with() { env "$@" sh "$WEBUI" restart >/dev/null 2>&1
        wait_for '[ "$(listener)" != "$_l" ] && [ -s "$FAKE/env.$(listener)" ]' || { fail "no restart ($*)"; return 1; }
        _l=$(listener); _e=$(cat "$FAKE/env.$_l"); }
    cfg HOME_DIR=/data/adb "EXTRA_ENV='FOO=1;HOME=/data/adb'"
    restart_with || return 1
    expect_has "$_e" "FOO=1" || return 1
    cfg HOME_DIR=/data/adb "EXTRA_ENV=''"
    restart_with || return 1
    expect_not "$_e" "FOO=" || return 1
    restart_with FOO=1 HOME=/data/adb || return 1
    expect_not "$_e" "FOO=1" || { fail "dropped pair inherited from an old session"; return 1; }
    expect_has "$_e" "HOME=/data/adb" || return 1
    restart_with FOO=platform || return 1
    expect_has "$_e" "FOO=platform" || return 1
    [ -s "$DATA/state/extra_env" ] || { fail "no record while sessions live"; return 1; }
    webui stop >/dev/null
    wait_for '[ -z "$(fake_pids)" ]' || { fail "stop left processes"; return 1; }
    restart_with || return 1
    [ ! -e "$DATA/state/extra_env" ] || fail "record kept with no vddropbear process: $(cat "$DATA/state/extra_env")"
}
# A pair whose value changed and was then dropped is not kept by a restart from a session that
# still carries the first value (its daemon was started before the change). Made-up values.
t_extra_env_changed_then_dropped() {
    _l=""; echo 1 > "$FAKE/sessions"   # every listener keeps one session open
    restart_with() { env "$@" sh "$WEBUI" restart >/dev/null 2>&1
        wait_for '[ "$(listener)" != "$_l" ] && [ -s "$FAKE/env.$(listener)" ]' || { fail "no restart ($*)"; return 1; }
        _l=$(listener); _e=$(cat "$FAKE/env.$_l"); }
    cfg "EXTRA_ENV='FOO=1'"
    restart_with || return 1
    expect_has "$_e" "FOO=1" || return 1
    cfg "EXTRA_ENV='FOO=2'"
    restart_with || return 1
    expect_has "$_e" "FOO=2" || return 1
    cfg "EXTRA_ENV=''"
    restart_with FOO=1 || return 1
    expect_not "$_e" "FOO=1" || fail "first value of a changed, then dropped pair inherited from an old session"
}
# A multi-line EXTRA_ENV value (the config is sourced as shell) is not read back as other pairs:
# its second line (BAZ=platform) is no pair the module exported, so the platform's own BAZ with that
# value stays after the pair is dropped, and also while a record an older start wrote still holds
# that line. The env dump is line-based: FOO's second line shows as one more BAZ line. Made-up values.
t_extra_env_multiline_value() {
    _l=""
    restart_with() { env "$@" sh "$WEBUI" restart >/dev/null 2>&1
        wait_for '[ "$(listener)" != "$_l" ] && [ -s "$FAKE/env.$(listener)" ]' || { fail "no restart ($*)"; return 1; }
        _l=$(listener); _n=$(grep -c '^BAZ=platform$' "$FAKE/env.$_l" || :); }
    cfg "EXTRA_ENV='FOO=a
BAZ=platform'"
    restart_with BAZ=platform || return 1
    expect_eq "$_n" 2 || return 1
    cfg "EXTRA_ENV=''"
    restart_with BAZ=platform || return 1
    expect_eq "$_n" 1 || { fail "platform BAZ unset after a multi-line pair was dropped"; return 1; }
    rm -f "$DATA/state/extra_env"
    cfg "EXTRA_ENV='FOO=a
BAZ=platform'"
    printf 'FOO=a\nBAZ=platform\n' > "$DATA/state/extra_env"
    restart_with BAZ=platform || return 1
    expect_eq "$_n" 2 || fail "platform BAZ unset by a record an older start wrote"
}
# An EXTRA_ENV PATH applies to the daemon process only (Dropbear sets each login's PATH itself):
# the launcher's shell and action.sh's own commands (date for the log) are not looked up through
# it. Made-up trap directory.
t_extra_env_path_launcher() {
    mkdir -p "$W/trap"
    for t in sh date; do printf '#!/bin/sh\n: > "%s/trap-%s"\nexit 1\n' "$W" "$t" > "$W/trap/$t"; chmod 755 "$W/trap/$t"; done
    cfg PORT=2299 "EXTRA_ENV='PATH=$W/trap:$PATH'"
    _o=$(sh "$MOD/action.sh" 2>&1)
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "daemon never started: $(tail -n2 "$DATA/state/daemon.log")"; return 1; }
    expect_has "$(cat "$FAKE/env.$(listener)")" "PATH=$W/trap:" || return 1
    expect_has "$_o" "VD Dropbear is running." || return 1
    _m=$(ls "$W" | grep '^trap-' | tr '\n' ' ')
    expect_eq "$_m" ""
}
# With an EXTRA_ENV PATH the record of exported pairs is still written and a skipped pair still
# logged with its time: mv and date are not looked up through that PATH. Made-up trap directory.
t_extra_env_path_record() {
    mkdir -p "$W/trap"
    for t in mv date; do printf '#!/bin/sh\n: > "%s/trap-%s"\nexit 1\n' "$W" "$t" > "$W/trap/$t"; chmod 755 "$W/trap/$t"; done
    cfg "EXTRA_ENV='PATH=$W/trap:$PATH;1X=madeupvalue;FOO=1'"
    sh "$MOD/action.sh" >/dev/null 2>&1
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "daemon never started"; return 1; }
    expect_has "$(cat "$FAKE/env.$(listener)")" "FOO=1" || return 1
    expect_has "$(cat "$DATA/state/extra_env" 2>/dev/null)" "FOO=1" || return 1
    _m=$(ls "$W" | grep '^trap-' | tr '\n' ' ')
    expect_eq "$_m" ""
}
# An EXTRA_ENV PATH that holds none of the tools the start itself needs does not lead to a second daemon:
# a restart still finds the running one, stops it and starts exactly one. Made-up tool directory (the
# tools the fake daemon needs, no cat).
t_extra_env_path_record_held() {
    mkdir -p "$W/nocat"
    for t in env grep mkdir rm sleep tr; do ln -s "$(command -v "$t")" "$W/nocat/$t"; done
    cfg PORT=2299 "EXTRA_ENV='PATH=$W/nocat'"
    webui start >/dev/null
    wait_for '[ -n "$(listener)" ]' || { fail "no first daemon"; return 1; }
    first=$(listener)
    webui restart >/dev/null
    wait_for '[ "$(listener)" != "$first" ]' || { fail "no second start"; return 1; }
    expect_eq "$(cat "$FAKE/bind-failed" 2>/dev/null)" "" || { fail "a second daemon was launched beside the first"; return 1; }
    expect_eq "$(fake_pids | wc -l | tr -d ' ')" 1 || return 1
    expect_eq "$(cat "$DATA/state/vddropbear.pid")" "$(listener)"
}
# An EXTRA_ENV pair named like a config key (here PORT) reaches the sessions, but the daemon
# still listens on, reports and logs the configured port. Made-up values.
t_extra_env_config_name() {
    cfg PORT=2299 "EXTRA_ENV='PORT=3000'"
    _o=$(sh "$MOD/action.sh" 2>&1)
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "daemon never started"; return 1; }
    expect_has "$(cat "$FAKE/env.$(listener)")" "PORT=3000" || return 1
    expect_has "$(last_argv)" "127.0.0.1:2299" || return 1
    expect_not "$(last_argv)" "3000" || return 1
    expect_has "$_o" "port   : 2299" || return 1
    expect_has "$(cat "$DATA/state/daemon.log")" "spawned daemon (port 2299,"
}
# A restart run from an SSH session (daemon env passed on with -e) must not keep
# the old banner once HIDE_IDENT is off
t_ident_not_inherited() {
    cfg HIDE_IDENT=0
    DROPBEAR_IDENT=SSH-2.0-oldbanner sh "$MOD/action.sh" >/dev/null
    wait_for '[ -s "$FAKE/env.$(listener)" ]' || { fail "no start"; return 1; }
    expect_not "$(cat "$FAKE/env.$(listener)")" "DROPBEAR_IDENT"
}
t_action_restart_single_instance() {
    cfg PORT=2299
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -n "$(listener)" ]' || return 1
    p1=$(listener)
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is already running." && expect_has "$out" "pid    : $p1" || return 1
    expect_eq "$(listener)" "$p1" || { fail "Action replaced a running daemon"; return 1; }
    webui restart >/dev/null
    wait_for '[ "$(listener)" != "$p1" ]' || { fail "no new daemon"; return 1; }
    wait_for '! alive "$p1"' || { fail "old daemon still alive"; return 1; }
    expect_eq "$(fake_pids | wc -l | tr -d ' ')" 1
}
# Action with a running daemon names what that daemon listens on (its own arguments), not a config edited
# since the start, and reports a daemon that still runs after the config was switched off, saying so
t_action_running_reported() {
    cfg PORT=2299
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -s "$FAKE/argv.$(listener)" ]' || { fail "daemon never started"; return 1; }
    p=$(listener)
    cfg PORT=2399 LISTEN_ALL=1
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "  pid    : $p
  port   : 2299
  listen : 127.0.0.1:2299, [::1]:2299
" || { fail "$out"; return 1; }
    expect_not "$out" "disabled" || return 1
    cfg ENABLED=0 PORT=2399
    out=$(sh "$MOD/action.sh")
    alive "$p" || { fail "Action ended the daemon"; return 1; }
    expect_has "$out" "VD Dropbear is already running." || return 1
    expect_has "$out" "disabled in the config (ENABLED=0)" || return 1
    expect_has "$out" "  port   : 2299" || return 1
    expect_not "$out" "Nothing to launch"
}
# F2: start/stop/restart re-run the backend for status; the shipped file is not executable (0644)
t_webui_lifecycle_verbs() {
    cfg PORT=2299
    expect_eq "$(mode_of "$WEBUI")" "-rw-r--r--" || return 1
    s=$(webui start); rc=$?
    expect_eq "$rc" 0 || return 1
    expect_has "$s" "port=2299" || return 1
    wait_for '[ -n "$(listener)" ]' || { fail "start did not spawn"; return 1; }
    s=$(webui restart); expect_has "$s" "port=2299" || return 1
    s=$(webui stop); rc=$?
    expect_eq "$rc" 0 || return 1
    expect_has "$s" "running=0"
}
# F1: a restart replaces the listener only; open sessions (children with the same
# process name) survive it, status reports the listener, and WebUI Stop ends both.
t_restart_keeps_sessions() {
    cfg PORT=2299
    echo 1 > "$FAKE/sessions"
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -s "$FAKE/session-pids" ]' || { fail "no session spawned"; return 1; }
    l1=$(listener); s1=$(cat "$FAKE/session-pids")
    echo 0 > "$FAKE/sessions"
    webui restart >/dev/null
    wait_for '[ "$(listener)" != "$l1" ]' || { fail "no new listener"; return 1; }
    l2=$(listener)
    wait_for '! alive "$l1"' || { fail "old listener alive"; return 1; }
    alive "$s1" || { fail "restart killed the open session"; return 1; }
    webui restart >/dev/null
    wait_for '[ "$(listener)" != "$l2" ]' || { fail "no third listener"; return 1; }
    l3=$(listener)
    wait_for '! alive "$l2"' || { fail "second restart missed the listener"; return 1; }
    alive "$s1" || { fail "second restart killed the open session"; return 1; }
    expect_has "$(webui status)" "pid=$l3
" || return 1
    s=$(webui stop)
    expect_has "$s" "running=0" || return 1
    wait_for '[ -z "$(fake_pids)" ]' || fail "stop left processes"
}
# F1b: listener gone (killed, or a new daemon died at bind), its session orphaned:
# the orphan is not reported as the daemon and the next start does not signal it
t_orphaned_session_not_listener() {
    cfg PORT=2299
    echo 1 > "$FAKE/sessions"
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -s "$FAKE/session-pids" ]' || { fail "no session spawned"; return 1; }
    l1=$(listener); s1=$(cat "$FAKE/session-pids")
    echo 0 > "$FAKE/sessions"
    kill -9 "$l1"
    wait_for '! alive "$l1"' || return 1
    expect_has "$(webui status)" "running=0" || return 1
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ "$(listener)" != "$l1" ]' || { fail "no new listener"; return 1; }
    sleep 0.5
    alive "$s1" || fail "start signalled the orphaned session"
}
# F1c: overlapping starts (double tap on Restart, boot start meeting Action)
# converge on one listener, and status names it
t_overlapping_starts() {
    cfg PORT=2299
    for r in 1 2 3 4 5; do
        webui restart >/dev/null & a=$!
        webui restart >/dev/null & b=$!
        wait "$a" "$b"
        sleep 0.3
        n=$(fake_pids | wc -l | tr -d ' ')
        [ "$n" = 1 ] || { fail "round $r: $n listeners"; return 1; }
        p=$(fake_pids)
        expect_has "$(webui status)" "pid=$p
" || { fail "round $r: status does not name the listener"; return 1; }
    done
    webui restart >/dev/null
    sleep 0.3
    expect_eq "$(fake_pids | wc -l | tr -d ' ')" 1
}
# A2: overlapping starts run one at a time. Start A pauses between its stop's record compare
# and the rm (rm stub, record path only); start B, begun meanwhile, must not have its fresh
# record removed by A and must not launch a second daemon beside A's
t_overlap_drop_race() {
    cfg PORT=2299
    sh "$MOD/action.sh" >/dev/null 2>&1
    wait_for '[ -n "$(listener)" ]' || { fail "no first daemon"; return 1; }
    _r=$(command -v rm)
    printf '#!/bin/sh\nfor a; do l=$a; done\nif [ "$l" = "%s" ] && mkdir "%s/rm-paused" 2>/dev/null; then sleep 1; fi\nexec %s "$@"\n' "$DATA/state/vddropbear.pid" "$W" "$_r" > "$STUB/rm"; chmod 755 "$STUB/rm"
    webui restart >/dev/null 2>&1 & a=$!
    sleep 0.6
    webui restart >/dev/null 2>&1
    wait "$a"; sleep 0.3
    rm -f "$STUB/rm"
    [ -d "$W/rm-paused" ] || { fail "the rm stub never paused"; return 1; }
    expect_eq "$(cat "$FAKE/bind-failed" 2>/dev/null)" "" || { fail "a second daemon was launched beside the first"; return 1; }
    expect_eq "$(fake_pids | wc -l | tr -d ' ')" 1 || return 1
    expect_eq "$(cat "$DATA/state/vddropbear.pid" 2>/dev/null)" "$(listener)" || { fail "the record does not name the listener"; return 1; }
    [ ! -e "$DATA/state/start.lock" ] || fail "start.lock left behind"
}
# A2: a start waits while a live holder has the lock, and goes on once it is released; a lock
# whose holder is dead, or from an earlier boot, is taken over at once
t_start_lock_holder() {
    cfg PORT=2299
    b=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    sleep 30 & h=$!
    printf '%s %s\n' "$h" "$b" > "$DATA/state/start.lock"
    sh "$MOD/action.sh" >/dev/null 2>&1 & a=$!
    sleep 1.2
    n=$(listener)
    rm -f "$DATA/state/start.lock"
    wait "$a"
    [ -z "$n" ] || { kill "$h"; fail "the start did not wait for a live holder"; return 1; }
    [ -n "$(listener)" ] || { kill "$h"; fail "no start after the holder released the lock"; return 1; }
    sh -c 'exit 0' & d=$!; wait "$d"
    for l in "$d $b" "$h earlier-boot" "garbled"; do
        printf '%s\n' "$l" > "$DATA/state/start.lock"
        p1=$(listener); t0=$(date +%s)
        webui restart >/dev/null 2>&1
        t1=$(date +%s)
        [ $((t1 - t0)) -le 5 ] || { kill "$h"; fail "[$l] start waited $((t1 - t0)) s on a dead holder"; return 1; }
        [ "$(listener)" != "$p1" ] || { kill "$h"; fail "[$l] no new daemon"; return 1; }
        [ ! -e "$DATA/state/start.lock" ] || { kill "$h"; fail "[$l] lock not released"; return 1; }
    done
    kill "$h"
    expect_has "$(cat "$DATA/state/daemon.log")" "start lock: taking over from"
}
# A2: a lock that appears between two link attempts (the holder linked it in meanwhile) is held,
# not "cannot write": the start waits for it instead of going on unlocked beside the holder
t_start_lock_ln_race() {
    cfg PORT=2299
    b=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    sleep 30 & h=$!
    _l=$(command -v ln)
    printf '#!/bin/sh\nn=$(cat "%s/ln-n" 2>/dev/null || echo 0); echo $((n+1)) > "%s/ln-n"\ncase "$n" in 0) exit 1 ;; 1) for a; do d=$a; done; echo "%s %s" > "$d"; exit 1 ;; esac\nexec %s "$@"\n' "$W" "$W" "$h" "$b" "$_l" > "$STUB/ln"; chmod 755 "$STUB/ln"
    sh "$MOD/action.sh" >/dev/null 2>&1 & a=$!
    sleep 1.2
    n=$(listener)
    rm -f "$DATA/state/start.lock"
    wait "$a"; kill "$h"; rm -f "$STUB/ln"
    [ -z "$n" ] || { fail "the start went on unlocked beside the holder"; return 1; }
    [ -n "$(listener)" ] || { fail "no start after the holder released the lock"; return 1; }
    case "$(cat "$DATA/state/daemon.log")" in *"cannot write"*) fail "lock reported as not writable" ;; esac
}
# A2 / U5: a lock that cannot be written (full disk; here a state dir without write permission)
# does not hold the start back: it runs unlocked at once and the daemon still starts. The pid file is there
# already, as on a full disk: the stand-in for the server has no socket to be found by.
t_start_lock_unwritable() {
    [ "$(id -u)" = 0 ] && return 77
    cfg PORT=2299
    : >> "$DATA/state/daemon.log"; : > "$DATA/state/vddropbear.pid"
    chmod 555 "$DATA/state"
    t0=$(date +%s)
    sh "$MOD/action.sh" >/dev/null 2>&1
    t1=$(date +%s)
    chmod 755 "$DATA/state"
    [ $((t1 - t0)) -le 8 ] || { fail "start took $((t1 - t0)) s"; return 1; }
    wait_for '[ -n "$(listener)" ]' || { fail "no daemon started"; return 1; }
    expect_has "$(cat "$DATA/state/daemon.log")" "start lock: cannot write"
}
# F1: a stale pid record (daemon died at bind, pid reused by another process) is ignored
t_stale_pidfile() {
    cfg PORT=2299
    sleep 30 & other=$!
    echo "$other" > "$DATA/state/vddropbear.pid"
    expect_has "$(webui status)" "running=0" || { kill "$other"; return 1; }
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -n "$(listener)" ]' || { kill "$other"; fail "no start"; return 1; }
    kill -0 "$other" 2>/dev/null || { fail "stop killed an unrelated process"; return 1; }
    kill "$other"
    expect_eq "$(cat "$DATA/state/vddropbear.pid")" "$(listener)"
}
# F29: Action and WebUI start report the daemon once the launcher has exec'd it, not
# the state right after the background spawn (slow launcher: record not written yet)
t_slow_start_reported() {
    cfg PORT=2299
    echo 0.5 > "$FAKE/setsid-delay"
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "VD Dropbear is running." || return 1
    wait_for '[ -n "$(listener)" ]' || { fail "daemon never started"; return 1; }
    p1=$(listener)
    expect_has "$out" "pid    : $p1
" || return 1
    s=$(webui start)
    expect_has "$s" "running=1" || return 1
    wait_for '[ "$(listener)" != "$p1" ]' || { fail "start did not replace the daemon"; return 1; }
    expect_has "$s" "pid=$(listener)
"
}
# v1.13: a start from inside an app cgroup (manager Action/WebUI) moves the starting shell to the
# root cgroup before the fork, so the daemon is not frozen with the manager; elsewhere nothing is
# written; a move that fails is logged, prints nothing and still starts the daemon. The cgroup
# files sit under the fake root (VDDB_ROOT); the pid comes from the real /proc/self/stat.
t_freezer_escape() {
    cfg PORT=2299
    mkdir -p "$ROOT/sys/fs/cgroup" "$ROOT/proc/self"
    : > "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/apps/uid_10001/pid_4242" > "$ROOT/proc/self/cgroup"
    sh "$MOD/action.sh" > "$W/out" 2>"$W/err" & a=$!
    wait "$a"
    expect_eq "$(cat "$ROOT/sys/fs/cgroup/cgroup.procs")" "$a" || return 1
    grep -q "moved pid $a from an app cgroup" "$DATA/state/daemon.log" || { fail "move not logged"; return 1; }
    expect_has "$(cat "$W/out")" "VD Dropbear is running." || return 1
    : > "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/" > "$ROOT/proc/self/cgroup"
    webui stop >/dev/null
    sh "$MOD/action.sh" >/dev/null
    expect_eq "$(cat "$ROOT/sys/fs/cgroup/cgroup.procs")" "" || return 1
    rm -f "$ROOT/sys/fs/cgroup/cgroup.procs"; mkdir "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/apps/uid_10001/pid_4242" > "$ROOT/proc/self/cgroup"
    webui stop >/dev/null
    out=$(sh "$MOD/action.sh" 2>"$W/err")
    expect_has "$out" "VD Dropbear is running." || return 1
    expect_eq "$(cat "$W/err")" "" || return 1
    grep -q "freezer escape failed: the daemon stays in /apps/uid_10001/pid_4242" "$DATA/state/daemon.log" || fail "failed move not logged"
}
# R2: inside an app cgroup whose cgroup.procs is not writable the escape fails loudly in the log
# (rc 1) and prints nothing
t_freezer_escape_not_writable() {
    [ "$(id -u)" = 0 ] && return 77
    mkdir -p "$ROOT/sys/fs/cgroup" "$ROOT/proc/self" "$DATA/state"
    : > "$ROOT/sys/fs/cgroup/cgroup.procs"; chmod 444 "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/apps/uid_10001/pid_4242" > "$ROOT/proc/self/cgroup"
    out=$(MODDIR=$MOD sh -c '. "$MODDIR/common/vddropbear.sh"; vddb_escape_freezer; echo "rc=$?"' 2>&1)
    expect_eq "$out" "rc=1" || return 1
    grep -q "freezer escape failed: the daemon stays in /apps/uid_10001/pid_4242" "$DATA/state/daemon.log" || { fail "failed escape not logged"; return 1; }
    echo "0::/" > "$ROOT/proc/self/cgroup"; : > "$DATA/state/daemon.log"
    out=$(MODDIR=$MOD sh -c '. "$MODDIR/common/vddropbear.sh"; vddb_escape_freezer; echo "rc=$?"' 2>&1)
    expect_eq "$out" "rc=0" || return 1
    expect_eq "$(cat "$DATA/state/daemon.log")" ""
}
# U-cgroup: Android 12-14 (and later builds without app/system cgroup isolation) keep an app at
# /uid_<uid>/pid_<pid>, no /apps prefix: a start from there escapes too; the groups of uids below
# 10000 (init services, /system/uid_<n> system apps) are left alone
esc_out() { MODDIR=$MOD sh -c '. "$MODDIR/common/vddropbear.sh"; vddb_escape_freezer; echo "rc=$? pid=$$"' 2>&1; }
t_freezer_escape_uid_layout() {
    mkdir -p "$ROOT/sys/fs/cgroup" "$ROOT/proc/self" "$DATA/state"
    : > "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/uid_10001/pid_4242" > "$ROOT/proc/self/cgroup"
    out=$(esc_out)
    expect_eq "rc=0 pid=$(cat "$ROOT/sys/fs/cgroup/cgroup.procs")" "$out" || return 1
    expect_has "$out" "rc=0 pid=" || return 1
    grep -q "moved pid ${out#rc=0 pid=} from an app cgroup" "$DATA/state/daemon.log" || { fail "move not logged"; return 1; }
    for _g in /uid_0/pid_77 /uid_1000/pid_77 /system/uid_1000/pid_77 /uid_x/pid_77; do
        : > "$ROOT/sys/fs/cgroup/cgroup.procs"; : > "$DATA/state/daemon.log"
        echo "0::$_g" > "$ROOT/proc/self/cgroup"
        out=$(esc_out)
        expect_has "$out" "rc=0" || return 1
        expect_eq "$(cat "$ROOT/sys/fs/cgroup/cgroup.procs")$(cat "$DATA/state/daemon.log")" "" || { fail "($_g) escaped"; return 1; }
    done
    [ "$(id -u)" = 0 ] && return 0
    : > "$ROOT/sys/fs/cgroup/cgroup.procs"; chmod 444 "$ROOT/sys/fs/cgroup/cgroup.procs"
    echo "0::/uid_10001/pid_4242" > "$ROOT/proc/self/cgroup"
    out=$(esc_out)
    expect_has "$out" "rc=1" || return 1
    grep -q "freezer escape failed: the daemon stays in /uid_10001/pid_4242" "$DATA/state/daemon.log" || fail "failed escape not logged"
}
t_disabled_not_started() {
    cfg ENABLED=0
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "disabled in the config (ENABLED=0). Nothing to launch." || return 1
    [ ! -s "$FAKE/started" ] || fail "started while disabled"
}
# A failed start from the Action button prints the last daemon.log lines, which name the reason
t_action_failed_shows_log() {
    printf '#!/bin/sh\necho "made-up server error" >&2\nexit 1\n' > "$B/vddropbear"; chmod 755 "$B/vddropbear"
    out=$(sh "$MOD/action.sh")
    expect_has "$out" "FAILED" || return 1
    expect_has "$out" "last log lines:" || return 1
    expect_has "$out" "made-up server error"
}
# Saving with Enabled off (WebUI Save & restart) stops the running daemon
t_disable_stops_running() {
    cfg PORT=2299
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -n "$(listener)" ]' || return 1
    l1=$(listener)
    expect_eq "$(webui_in "$(printf 'ENABLED=0\nPORT=2299')" set-config)" ok || return 1
    s=$(webui restart)
    expect_has "$s" "running=0" || return 1
    wait_for '! alive "$l1"' || fail "disabled daemon still running"
}
# F6: logging without a state dir (install not run yet) must not print errors
t_log_without_state_dir() {
    cfg ENABLED=0
    rm -rf "$DATA/state"
    err=$( (MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_start) 2>&1 >/dev/null)
    expect_eq "$err" ""
}
t_service_afu_bfu() {
    sh "$MOD/service.sh"
    expect_eq "$(sed -n 's/^PORT=//p' "$DATA/config")" 2222 || return 1
    wait_for '[ -n "$(listener)" ]' || { fail "AFU start missing"; return 1; }
    expect_has "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519" || return 1
    kill_fakes; rm -f "$FAKE/started"
    cfg START_IN_BFU=1
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=false\n' > "$W/props"
    sh "$MOD/service.sh"
    wait_for '[ -n "$(listener)" ]' || { fail "BFU start missing"; return 1; }
    expect_has "$(last_argv | tr '\n' ' ')" "-r $DE/hostkey_ed25519"
}
# AFU boot with the storage still locked: the wait for the first unlock is logged (WebUI last_log and Action
# show it), nothing starts before it, and the server starts once the storage is unlocked, however late.
t_service_afu_giveup_logged() {
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=false\n' > "$W/props"
    sh "$MOD/service.sh"
    wait_for 'grep -q "AFU: waiting for the first unlock before starting" "$DATA/state/daemon.log" 2>/dev/null' \
        || { fail "the wait is not logged"; return 1; }
    sleep 1.5
    [ ! -s "$FAKE/started" ] || { fail "started while the storage was locked"; return 1; }
    printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=true\n' > "$W/props.new"; mv "$W/props.new" "$W/props"
    wait_for '[ -n "$(listener)" ]' || fail "not started after the unlock"
}
t_service_disabled() {
    cfg ENABLED=0
    sh "$MOD/service.sh"
    sleep 0.3
    [ ! -s "$FAKE/started" ] || fail "started while disabled"
}
# --- cases: a config with Windows line ends (F4) ----------------------------------
cfg_crlf() { mkdir -p "$DATA"; printf '%s\r\n' "$@" > "$DATA/config"; }
val() { webui get-config | sed -n "s/^$1	//p" | base64 -d; }
# every name, inode and content under the fake root
snapshot() { (cd "$ROOT" && find . -exec ls -di {} \; | sort -k 2; find . -type f -exec cksum {} +); }
# full_disk <command>: files can be created but take no byte (a size limit of 0, "File too large" for "No
# space left"). Temp files are hit too: Android's mksh writes a here-document to one.
full_disk() { ( trap '' XFSZ; ulimit -S -f 0; "$@" ) }
# daemon_first <line>: the fake daemon runs that line before anything else
daemon_first() { { printf '#!/bin/sh\n%s\n' "$1"; sed 1d "$B/vddropbear"; } > "$W/daemon.new"; cat "$W/daemon.new" > "$B/vddropbear"; }
# next_daemon <old pid>: another daemon than that one has started and recorded its argv and env
next_daemon() { _old=$1; wait_for '[ -n "$(listener)" ] && [ "$(listener)" != "$_old" ]'; }
# a start in the background (service.sh) has ended too: it holds the lock until then
settled() { wait_for '[ ! -e "$DATA/state/start.lock" ]'; }

# The shipped config saved by a Windows editor: the server starts at boot with the values of the file, none
# of which carries a CR, and the file stays as the user saved it; so does a start on a full disk
t_config_crlf_boot() {
    sed -e 's/^PORT=.*/PORT=2299/' -e 's/^KEEPALIVE=.*/KEEPALIVE=30/' -e "s/\$/$(printf '\r')/" "$MOD/common/config.default" > "$DATA/config"
    cp "$DATA/config" "$W/saved"
    daemon_first 'ulimit -S -f unlimited'
    sh "$MOD/service.sh" 2>/dev/null
    next_daemon "" || { fail "no server after the boot, daemon.log: [$(cat "$DATA/state/daemon.log" 2>/dev/null)]"; return 1; }
    a="-r $CE/hostkey_ed25519 -p 127.0.0.1:2299 -p [::1]:2299 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k -K 30 "
    expect_eq "$(last_argv | tr '\n' ' ')" "$a" || return 1
    expect_eq "$(grep '^DROPBEAR_HOME=' "$FAKE/env.$(listener)")" "DROPBEAR_HOME=/data/adb" || return 1
    cmp -s "$DATA/config" "$W/saved" || { fail "the user's file was rewritten"; return 1; }
    settled; webui stop >/dev/null; p=$(listener)
    full_disk sh "$MOD/action.sh" >/dev/null 2>&1
    next_daemon "$p" || { fail "no server on a full disk"; return 1; }
    expect_eq "$(last_argv | tr '\n' ' ')" "$a" || return 1
    cmp -s "$DATA/config" "$W/saved" || fail "the user's file was rewritten on a full disk"
}
# A running server and a config then saved with CR LF: Restart brings up the new settings and keeps the open
# session, and nothing says ENABLED=0; a real ENABLED=0 with CR LF still switches it off
t_config_crlf_restart() {
    cfg PORT=2299; echo 1 > "$FAKE/sessions"
    webui restart >/dev/null; next_daemon "" || { fail "no first start"; return 1; }
    wait_for '[ -s "$FAKE/session-pids" ]' || { fail "no session"; return 1; }
    p=$(listener); s1=$(cat "$FAKE/session-pids")
    cfg_crlf ENABLED=1 PORT=2399
    s=$(webui restart)
    expect_not "$(cat "$DATA/state/daemon.log")" "ENABLED=0" || return 1
    expect_has "$s" "running=1" || return 1
    expect_has "$s" "port=2399
" || return 1
    next_daemon "$p" || { fail "no new daemon"; return 1; }
    expect_has "$(last_argv)" "127.0.0.1:2399
" || return 1
    alive "$s1" || { fail "the open session was closed"; return 1; }
    p=$(listener)
    cfg_crlf ENABLED=0 PORT=2399
    expect_has "$(webui restart)" "running=0" || return 1
    ! alive "$p" || fail "ENABLED=0 with CR LF does not stop the server"
}
# What the page and a caller read from a file with CR LF, LF and unterminated lines mixed: every value without
# its line end, a value over two lines included; and reading it, on a full disk, changes no file
t_config_crlf_values() {
    printf '%s\r\n' '# edited on Windows' ENABLED=1 '' 'PORT=2299   # the port' 'LISTEN_LOOPBACK="0"' \
        "LISTEN_ADDRESSES='192.0.2.5," "192.0.2.6'" "HOME_DIR='/data/adb/my dir'" LOGIN_SHELL= > "$DATA/config"
    printf 'IDENT_STRING=SSH-2.0-example\nEXTRA_ENV="FOO=1;BAZ=q x"\r\nKEEPALIVE=30\r\nHOSTKEY_TYPE=ecdsa' >> "$DATA/config"
    s=$(snapshot)
    c=$(full_disk sh "$WEBUI" get-config 2>/dev/null); st=$(full_disk sh "$WEBUI" status 2>/dev/null)
    expect_eq "$(snapshot)" "$s" || { fail "a read changed the files"; return 1; }
    while IFS='|' read -r k v; do
        g=$(printf '%s\n' "$c" | sed -n "s/^$k	//p" | base64 -d | od -An -c | tr -s ' \n' ' ')
        expect_eq "$g" "$(printf "$v" | od -An -c | tr -s ' \n' ' ')" || { fail "$k"; return 1; }
    done <<'EOF'
ENABLED|1
PORT|2299
LISTEN_LOOPBACK|0
LISTEN_ADDRESSES|192.0.2.5,\n192.0.2.6
HOME_DIR|/data/adb/my dir
LOGIN_SHELL|
IDENT_STRING|SSH-2.0-example
EXTRA_ENV|FOO=1;BAZ=q x
KEEPALIVE|30
HOSTKEY_TYPE|ecdsa
EOF
    expect_has "$st" "enabled=1
port=2299
"
}
# rollback_flow <cfg|cfg_crlf>: how a new config, written that way, meets the last one that worked (config.good)
rollback_flow() {
    # like the real server on a port in use: it ends with its own message
    daemon_first "for p in \$(cat '$FAKE/refuse' 2>/dev/null); do case \" \$* \" in *\":\$p \"*) echo 'No listening ports available.' >&2; exit 1 ;; esac; done"
    k="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    cfg START_IN_BFU=1 PORT=2299 KEEPALIVE=30
    expect_eq "$(webui_in "$k" add-key)" ok || return 1
    expect_has "$(webui restart)" "running=1" || { fail "no first start"; return 1; }
    p=$(listener)
    # the new port cannot be had: the old one comes back, the other new settings stay
    echo 2399 > "$FAKE/refuse"
    $1 ENABLED=1 START_IN_BFU=1 PORT=2399 KEEPALIVE=45
    expect_eq "$(webui restart)" "err: previous settings restored" || return 1
    next_daemon "$p" || { fail "nothing serves after the roll back"; return 1; }
    a=$(last_argv | tr '\n' ' ')
    expect_has "$a" "-r $DE/hostkey_ed25519 -p 127.0.0.1:2299 -p [::1]:2299 -F" && expect_has "$a" " -K 45 " || return 1
    # neither port can be had: no roll back, the user's file and the secrets stay where they are
    echo 2399 2299 > "$FAKE/refuse"
    $1 ENABLED=1 START_IN_BFU=1 PORT=2399 KEEPALIVE=45; cp "$DATA/config" "$W/saved"
    expect_eq "$(webui restart)" "err: start failed" || return 1
    cmp -s "$DATA/config" "$W/saved" || { fail "the user's config was not put back"; return 1; }
    expect_eq "$(cat "$DE/authorized_keys" 2>/dev/null)" "$k" || { fail "the keys left their store"; return 1; }
    # it starts later, unchanged, and from then on is the config that worked: a passing failure keeps it
    p=$(listener); rm -f "$FAKE/refuse"
    expect_has "$(webui restart)" "running=1" || return 1
    next_daemon "$p" && expect_has "$(last_argv | tr '\n' ' ')" "-p 127.0.0.1:2399 " || return 1
    echo 2399 > "$FAKE/refuse"
    expect_eq "$(webui restart)" "err: start failed" || return 1
    cmp -s "$DATA/config" "$W/saved" || fail "a config that had worked was rolled back"
}
t_config_crlf_rollback() { rollback_flow cfg_crlf; }
t_config_rollback() { rollback_flow cfg; }
# A hand-written config with LF line ends reads as the shell reads it: quotes, comments, blanks, a value over
# two lines, a continued line, a variable of its own, the last of two lines, letters after a backslash, a value
# that ends in "r", no newline at the end. An empty file means the defaults.
t_config_lf_forms() {
    cat > "$DATA/config" <<'EOF'
# a comment with an apostrophe: it's fine
_own=2299
   PORT=$_own	# blanks before, a tab after

MAX_AUTH_TRIES=5
MAX_AUTH_TRIES=4
LISTEN_ADDRESSES="192.0.2.5,
2001:db8::1"
RECEIVE_WINDOW=65\
536
HOME_DIR=/data/adb/usr
LOGIN_SHELL='/data/a b/it'\''s'
EOF
    printf '%s\n' "EXTRA_ENV='FOO=c:\\new\\r;BAZ=a#b  \"ż\" '" >> "$DATA/config"
    printf 'HOSTKEY_TYPE=ecdsa' >> "$DATA/config"
    expect_eq "$(val PORT)" 2299 && expect_eq "$(val MAX_AUTH_TRIES)" 4 && expect_eq "$(val LISTEN_ADDRESSES)" "192.0.2.5,
2001:db8::1" && expect_eq "$(val RECEIVE_WINDOW)" 65536 && expect_eq "$(val HOME_DIR)" /data/adb/usr \
        && expect_eq "$(val LOGIN_SHELL)" "/data/a b/it's" && expect_eq "$(val EXTRA_ENV)" 'FOO=c:\new\r;BAZ=a#b  "ż" ' \
        && expect_eq "$(val HOSTKEY_TYPE)" ecdsa || return 1
    : > "$DATA/config"
    expect_has "$(webui status)" "enabled=1
port=2222
"
}
# An open quote, with either line end: the restart fails, daemon.log names the config, the running server and the
# file stay; at boot no server starts, for the same named reason
t_config_open_quote() {
    for w in cfg cfg_crlf; do
        cfg PORT=2299; webui restart >/dev/null; p=$(listener)
        alive "$p" || { fail "$w: no first start"; return 1; }
        $w PORT=2399 "HOME_DIR='/data/adb" KEEPALIVE=30; cp "$DATA/config" "$W/saved"; : > "$DATA/state/daemon.log"
        expect_eq "$(webui restart)" "err: start failed" || { fail "$w"; return 1; }
        grep -qi 'config.*syntax error' "$DATA/state/daemon.log" || { fail "$w: the log does not name it"; return 1; }
        alive "$p" && expect_eq "$(listener)" "$p" || { fail "$w: the running server did not stay"; return 1; }
        webui stop >/dev/null; : > "$DATA/state/daemon.log"
        sh "$MOD/service.sh" 2>/dev/null
        wait_for 'grep -qi "config.*syntax error" "$DATA/state/daemon.log"' || { fail "$w: no reason in the log after a boot"; return 1; }
        expect_eq "$(listener)" "$p" || { fail "$w: started with a config it cannot read"; return 1; }
        webui stop >/dev/null
        cmp -s "$DATA/config" "$W/saved" || { fail "$w: the file was rewritten"; return 1; }
    done
}
# A full disk with an LF config: status and get-config give the values and change no file, and a start works
t_config_full_disk() {
    daemon_first 'ulimit -S -f unlimited'
    cfg PORT=2299; webui start >/dev/null; next_daemon "" || { fail "no first start"; return 1; }
    webui stop >/dev/null; p=$(listener)
    cfg PORT=2399 "LISTEN_ADDRESSES='192.0.2.5'"
    s=$(snapshot)
    expect_has "$(full_disk sh "$WEBUI" status 2>/dev/null)" "port=2399
" || return 1
    expect_eq "$(full_disk sh "$WEBUI" get-config 2>/dev/null | sed -n 's/^LISTEN_ADDRESSES	//p' | base64 -d)" 192.0.2.5 || return 1
    expect_eq "$(snapshot)" "$s" || { fail "a read changed the files"; return 1; }
    full_disk sh "$MOD/action.sh" >/dev/null 2>&1
    next_daemon "$p" || { fail "no server on a full disk"; return 1; }
    expect_has "$(last_argv)" "192.0.2.5:2399
"
}
# Each read is of the file as it is now: an edit of the same size and time stamp counts at once, and reads in the
# same moment, one page beside another, all give the same whole answer
t_config_read_is_current() {
    cfg PORT=2299 KEEPALIVE=30; : > "$W/stamp"; touch -r "$W/stamp" "$DATA/config"
    expect_eq "$(val PORT)" 2299 || return 1
    cfg PORT=2399 KEEPALIVE=30; touch -r "$W/stamp" "$DATA/config"
    expect_eq "$(val PORT)" 2399 || return 1
    webui get-config > "$W/one"
    for i in 1 2 3 4 5 6; do webui get-config > "$W/read.$i" & done; wait
    for i in 1 2 3 4 5 6; do cmp -s "$W/one" "$W/read.$i" || { fail "read $i differs"; return 1; }; done
}

# --- cases: the login shell (F5) ---------------------------------------------------
# The paths are the test's own: the server gets LOGIN_SHELL as it is written, without the fake root.
mkshell() { mkdir -p "${1%/*}"; printf '#!/bin/sh\necho "this shell runs"\n' > "$1"; chmod 755 "$1"; }
bad_shells() { mkdir -p "$W/s/dir"; printf '#!/bin/sh\n' > "$W/s/noexec"; chmod 644 "$W/s/noexec"; }   # and $W/s/missing
unlocked() { printf 'ro.product.cpu.abi=x86_64\nsys.user.0.ce_available=%s\n' "$1" > "$W/props.new"; mv "$W/props.new" "$W/props"; }
session_shell() { sed -n 's/^DROPBEAR_SHELL=//p' "$FAKE/env.$(listener)"; }   # what patch 0004 runs; empty = the account's own

# set-config refuses a login shell that is no executable file, and writes nothing
t_webui_login_shell_refused() {
    bad_shells; cfg PORT=2299
    for f in missing noexec dir; do
        out=$(webui_in "$(printf 'PORT=2399\nLOGIN_SHELL=%s' "$W/s/$f")" set-config 2>/dev/null); rc=$?
        case "$out" in "err: "?*) ;; *) fail "$f: answer [$out], expected an error"; return 1 ;; esac
        [ "$rc" != 0 ] || { fail "$f: exit 0"; return 1; }
        expect_eq "$(cat "$DATA/config")" PORT=2299 || { fail "$f"; return 1; }
    done
    expect_eq "$(ls "$DATA" | grep config)" config
}
# Save on the page with such a shell: one error in words about the login shell, not the backend's "err: ...", and the
# config stays (page JS on the real backend, needs node)
t_webui_page_login_shell_refused() {
    node -e "" >/dev/null 2>&1 || return 77
    cfg PORT=2299 ENABLED=1
    cat > "$W/p.js" <<'JS'
const SH = process.argv[2]; const E = {}; const TOASTS = [];
const EN = JSON.parse(require("fs").readFileSync(process.argv[3], "utf8"));
const $ = q => (E[q] = E[q] || {});
const t = k => EN[k] || k;
const toast = (m, err) => { if (err) TOASTS.push(m); };
const renderStatus = () => {}, renderForm = () => {}, renderKeys = () => {}, renderPw = () => {}; let LAST_KEYS, LAST_PW, LAST_STATUS;
let FORM = {}; const collectForm = () => FORM;
const b64enc = s => Buffer.from(s).toString("base64");
const b64dec = s => Buffer.from(s, "base64").toString();
function exec(c) { const r = require("child_process").spawnSync("sh", ["-c", c], { encoding: "utf8" });
  return Promise.resolve({ errno: r.status, stdout: r.stdout, stderr: r.stderr }); }
let CFG = null;
JS
    sed -n '/^const shq = /p; /^function apiErr(/,/r\.stdout; }$/p; /^async function api(/,/^}/p; /^async function apiIn(/,/^}/p; /^const ERR_KEYS = /,/};$/p; /^function ok(/,/^}/p; /^const TOGGLES = /,/\];$/p; /^const FIELDS = /,/^\];/p; /^function parseKV(/p; /^let _statusSeq=/p; /^async function refreshStatus(/,/^}/p; /^function partialErr(/p; /^async function loadConfig(/,/^}/p; /^async function saveConfig(/,/^}/p; /^async function loadKeys(/,/^}/p; /^function canLogin(/,/^}/p; /^let _armed=/,/^}/p; /^async function loadPw(/,/^}/p; /^const _busy=/,/^}/p; /^function guard(/,/^}/p; /^const daemonAction=/,/^},"daemon",queue);/p; /^\$("#btn\(Start\|Stop\|Restart\|Save\|Reload\)")\.onclick=/p' "$MOD/webroot/scripts.js" >> "$W/p.js"
    cat >> "$W/p.js" <<'JS'
(async () => {
  await E["#btnReload"].onclick();
  if (CFG === null || TOASTS.length) { console.log("not loaded: " + TOASTS.join("|")); return; }
  FORM = Object.assign({}, CFG, { PORT: "2399", LOGIN_SHELL: process.argv[4] });
  await E["#btnSave"].onclick();
  console.log(TOASTS.length + " error: " + TOASTS.join("|"));
  process.exit(0);
})();
JS
    o=$(node "$W/p.js" "$WEBUI" "$MOD/webroot/lang/en.json" "$W/s/missing" 2>&1) || { fail "node run failed: $o"; return 1; }
    expect_has "$o" "1 error: " || { fail "the page said [$o]"; return 1; }
    expect_not "$o" "err: " || return 1
    printf '%s\n' "$o" | grep -qi shell || { fail "the page said [$o]"; return 1; }
    expect_eq "$(val PORT)" 2299
}
# A config that already holds such a path, storage unlocked, in both modes: the server starts, its sessions get the
# account's own shell (also when the start comes from a session that carries the old one), and daemon.log names LOGIN_SHELL
t_login_shell_unusable() {
    bad_shells; p=""
    for m in "0 missing" "1 missing" "0 noexec" "0 dir"; do
        cfg PORT=2299 "START_IN_BFU=${m% *}" "LOGIN_SHELL='$W/s/${m#* }'"; cp "$DATA/config" "$W/saved"
        rm -f "$DATA/state/daemon.log"
        expect_has "$(DROPBEAR_SHELL=$W/s/${m#* } sh "$WEBUI" restart)" "running=1" || { fail "$m"; return 1; }
        next_daemon "$p" || { fail "$m: no start"; return 1; }
        p=$(listener)
        expect_eq "$(session_shell)" "" || { fail "$m: every session is given a shell that cannot run"; return 1; }
        wait_for 'grep -q LOGIN_SHELL "$DATA/state/daemon.log"' || { fail "$m: daemon.log does not name LOGIN_SHELL"; return 1; }
        cmp -s "$DATA/config" "$W/saved" || { fail "$m: the config was rewritten"; return 1; }
    done
}
# Such a config does not keep the server from starting: at boot, by Action and by a restart, with no roll back
t_login_shell_unusable_starts() {
    cfg PORT=2299 "LOGIN_SHELL='$W/s/missing'"
    sh "$MOD/service.sh"; next_daemon "" || { fail "no start at boot"; return 1; }
    p=$(listener); settled
    expect_has "$(webui restart)" "running=1" || return 1
    next_daemon "$p" || { fail "no restart"; return 1; }
    webui stop >/dev/null; p=$(listener)
    expect_has "$(sh "$MOD/action.sh")" "VD Dropbear is running." || return 1
    next_daemon "$p" || { fail "no start by Action"; return 1; }
    expect_has "$(last_argv)" "127.0.0.1:2299
" || return 1
    expect_eq "$(val LOGIN_SHELL)" "$W/s/missing" || { fail "the page does not show the setting as written"; return 1; }
    expect_eq "$(cat "$DATA/config")" "PORT=2299
LOGIN_SHELL='$W/s/missing'"
}
# The page saves a shell that can run (also a link to one, a path with a blank and an apostrophe, a line with a CR),
# a blank one, and a form without the key
t_webui_login_shell_saved() {
    mkshell "$W/s/it's a/bash"; ln -s "$W/s/it's a/bash" "$W/s/link"
    for v in "$W/s/it's a/bash" "$W/s/link" ""; do
        expect_eq "$(webui_in "$(printf 'PORT=2299\nLOGIN_SHELL=%s' "$v")" set-config)" ok || { fail "[$v]"; return 1; }
        expect_eq "$(val LOGIN_SHELL)" "$v" || return 1
    done
    expect_eq "$(webui_in "$(printf 'LOGIN_SHELL=%s\r\nPORT=2299' "$W/s/link")" set-config)" ok || return 1
    expect_eq "$(val LOGIN_SHELL)" "$W/s/link" || return 1
    expect_eq "$(webui_in PORT=2299 set-config)" ok
}
# A start hands on a shell that can run and nothing for a blank or a relative one, also when the start comes from a
# session that carries another; daemon.log has no word about a shell that can run
t_login_shell_used() {
    mkshell "$W/s/a b/bash"; ln -s "$W/s/a b/bash" "$W/s/link"; p=""
    while IFS='|' read -r v e; do
        cfg PORT=2299 "LOGIN_SHELL='$v'"
        (cd "$W/s" && DROPBEAR_SHELL=/made/up/old sh "$WEBUI" restart) </dev/null >/dev/null
        next_daemon "$p" || { fail "[$v]: no start"; return 1; }
        p=$(listener)
        expect_eq "$(session_shell)" "$e" || { fail "[$v]"; return 1; }
        [ -z "$e" ] || expect_not "$(cat "$DATA/state/daemon.log")" LOGIN_SHELL || return 1
    done <<EOF
$W/s/a b/bash|$W/s/a b/bash
$W/s/link|$W/s/link
|
link|
EOF
}
# A shell on storage that opens at the first unlock (Termux). BFU: a boot with the storage locked hands the path on, so
# the same server uses it once the phone is unlocked, and so does a restart then. AFU: the server starts at the unlock,
# the shell there since the same moment, and uses it.
t_login_shell_locked_storage() {
    t=$ROOT/data/data/com.termux/files/usr/bin/bash
    cfg PORT=2299 START_IN_BFU=1 "LOGIN_SHELL=$t"; unlocked false
    sh "$MOD/service.sh"; next_daemon "" || { fail "BFU: no start"; return 1; }
    settled; p=$(listener)
    expect_eq "$(session_shell)" "$t" || { fail "BFU: the shell is given up before the unlock"; return 1; }
    mkshell "$t"; unlocked true
    expect_has "$(webui status)" "pid=$p
" || return 1
    expect_eq "$("$(session_shell)")" "this shell runs" || return 1
    n=$(wc -l < "$DATA/state/daemon.log")
    webui restart >/dev/null; next_daemon "$p" || { fail "no restart"; return 1; }
    expect_eq "$(session_shell)" "$t" || return 1
    expect_not "$(sed "1,${n}d" "$DATA/state/daemon.log")" LOGIN_SHELL || return 1
    webui stop >/dev/null; p=$(listener)
    rm -f "$t"; unlocked false; cfg PORT=2299 "LOGIN_SHELL=$t"
    sh "$MOD/service.sh"; sleep 0.5
    mkshell "$t"; unlocked true
    next_daemon "$p" || { fail "AFU: no start after the unlock"; return 1; }
    settled
    expect_eq "$(session_shell)" "$t"
}

# --- cases: the Action button as Magisk starts it (F11) -----------------------------
# Magisk (scripts/app_functions.sh, run_action): cd /data/adb/modules/<id> && sh ./action.sh
magisk_action() { (cd "$MOD" && sh ./action.sh); }
# the shipped tools say their name; tools_run: each one runs from another folder through its link in the data dir
name_tools() { for t in sftp-server scp rsync dropbearconvert; do printf '#!/bin/sh\necho "shipped %s"\n' "$t" > "$B/$t"; chmod 755 "$B/$t"; done; }
tools_run() {
    for t in sftp-server scp rsync dropbearconvert; do
        o=$(cd / && "$DATA/bin/$t" 2>/dev/null)
        [ "$o" = "shipped $t" ] || { fail "$t does not run, its link: $(readlink "$DATA/bin/$t")"; return 1; }
    done
}
# After such a start scp, sftp and rsync work, on a phone that never started before and on one that had them since the boot
t_action_magisk_tools() {
    name_tools; cfg PORT=2299
    expect_has "$(magisk_action)" "VD Dropbear is running." || return 1
    tools_run || return 1
    webui stop >/dev/null; p=$(listener)
    sh "$MOD/service.sh"; next_daemon "$p" || { fail "no start at boot"; return 1; }
    settled
    tools_run || return 1
    webui stop >/dev/null
    expect_has "$(magisk_action)" "VD Dropbear is running." || return 1
    tools_run
}
# Started by the absolute path (KernelSU and APatch, the boot, the page), from any folder: bin/ holds copies of the module's
# files, and a blank HOME_DIR gives the server the module's folder as HOME
t_action_absolute_paths() {
    name_tools; cfg PORT=2299 HOME_DIR=; p=""
    for c in "action.sh" "service.sh" "common/vddb-webui.sh start"; do
        for t in sftp-server scp rsync dropbearconvert; do rm -f "$DATA/bin/$t"; done
        (cd / && sh "$MOD/"$c) >/dev/null
        next_daemon "$p" || { fail "$c: no start"; return 1; }
        p=$(listener)
        for t in sftp-server scp rsync dropbearconvert; do [ ! -L "$DATA/bin/$t" ] && cmp -s "$DATA/bin/$t" "$B/$t" || { fail "$c: bin/$t is no copy of the module's"; return 1; }; done
        tools_run && expect_eq "$(sed -n 's/^HOME=//p' "$FAKE/env.$p")" "$MOD" || { fail "$c"; return 1; }
        settled
        webui stop >/dev/null
    done
}
# Action in Magisk with the server already up reports it and leaves server and tools alone
t_action_magisk_running() {
    name_tools; cfg PORT=2299
    sh "$MOD/service.sh"; next_daemon "" || { fail "no start at boot"; return 1; }
    p=$(listener); settled
    o=$(magisk_action)
    expect_has "$o" "VD Dropbear is already running." && expect_has "$o" "pid    : $p
" || return 1
    expect_eq "$(listener)" "$p" && tools_run
}

# --- cases: EXTRA_ENV names the server sets itself (F13) -----------------------------
# Dropbear sets USER, LOGNAME, HOME, SHELL and PATH of a session after the environment it was started with
# (svr-chansession.c, execchild), so such a pair never reaches one.
server_env() { tr '\0' '\n' < "/proc/$(listener)/environ"; }
# naming <file> <name>...: how many lines of the file hold every one of these names as a whole word
naming() {
    _nf=$1; shift
    awk -v want="$*" '{ s = $0; gsub(/[^A-Za-z0-9_]+/, " ", s); s = " " s " "; n = split(want, w, " "); f = 1
        for (i = 1; i <= n; i++) if (!index(s, " " w[i] " ")) f = 0; c += f } END { print c + 0 }' "$_nf"
}
# Each start writes one line that names the ones that are set, no other pair and no value; a status read writes none
t_extra_env_session_names_logged() {
    g=$DATA/state/daemon.log
    cfg PORT=2299 "EXTRA_ENV='PATH=$PATH:/madeupvalue/bin;FOO=1;HOME=/madeupvalue;SHELL=/madeupvalue/sh;USER=madeupvalue;LOGNAME=madeupvalue'"
    webui start >/dev/null; next_daemon "" || { fail "no start"; return 1; }
    wait_for '[ "$(naming "$g" PATH HOME SHELL USER LOGNAME)" -gt 0 ]'
    expect_eq "$(naming "$g" PATH HOME SHELL USER LOGNAME)" 1 || { fail "lines of daemon.log that name all five"; return 1; }
    webui status >/dev/null; webui get-config >/dev/null; sleep 0.3
    for n in PATH HOME SHELL USER LOGNAME; do expect_eq "$(naming "$g" $n)" 1 || { fail "lines that name $n"; return 1; }; done
    expect_eq "$(naming "$g" FOO)" 0 || { fail "FOO does reach a session"; return 1; }
    expect_not "$(cat "$g")" madeupvalue || return 1
    p=$(listener); webui restart >/dev/null; next_daemon "$p"
    wait_for '[ "$(naming "$g" PATH HOME SHELL USER LOGNAME)" = 2 ]' || { fail "the second start does not say it"; return 1; }
    : > "$g"; p=$(listener); cfg PORT=2299 "EXTRA_ENV='FOO=1;USER=madeupvalue'"
    webui restart >/dev/null; next_daemon "$p"
    wait_for '[ "$(naming "$g" USER)" = 1 ]' || { fail "USER alone is not named"; return 1; }
    for n in PATH HOME SHELL LOGNAME; do expect_eq "$(naming "$g" $n)" 0 || { fail "$n is not set but named"; return 1; }; done
}
# docs/CONFIGURATION.md: where it speaks of EXTRA_ENV it names the five, and HOME_DIR and LOGIN_SHELL to use instead
t_extra_env_session_names_doc() {
    awk 'function flush() { if (b ~ /EXTRA_ENV/) printf "%s ", b; b = "" }
        /^\|/ { flush(); b = $0; flush(); next } /^[ \t]*$/ { flush(); next } { b = b " " $0 } END { flush(); print "" }' \
        "$REPO/docs/CONFIGURATION.md" > "$W/doc"
    for n in PATH HOME SHELL USER LOGNAME HOME_DIR LOGIN_SHELL; do
        expect_eq "$(naming "$W/doc" $n)" 1 || { fail "nothing about $n beside EXTRA_ENV"; return 1; }
    done
}
# The five are still handed to the server as written; taken out of the config they are gone from the next start, also
# from one made in a session that carries them, and with them any word in the log
t_extra_env_session_names_handed() {
    echo 1 > "$FAKE/sessions"
    x="PATH=$PATH:/made/up/bin;HOME=/made/up;SHELL=/made/up/sh;USER=madeup;LOGNAME=madeup;FOO=1"
    cfg PORT=2299 "EXTRA_ENV='$x'"
    webui start >/dev/null; next_daemon "" || { fail "no start"; return 1; }
    e=$(server_env); _IFS=$IFS; IFS=';'
    for v in $x; do printf '%s\n' "$e" | grep -qxF "$v" || { IFS=$_IFS; fail "not handed on: $v"; return 1; }; done
    IFS=$_IFS
    cfg PORT=2299 "EXTRA_ENV='FOO=1'"; : > "$DATA/state/daemon.log"; p=$(listener)
    env SHELL=/made/up/sh USER=madeup LOGNAME=madeup HOME=/made/up FOO=1 sh "$WEBUI" restart >/dev/null
    next_daemon "$p" || { fail "no restart"; return 1; }
    expect_not "$(server_env)" madeup && expect_not "$(server_env)" /made/up && expect_has "$(server_env)" "FOO=1" || return 1
    sleep 0.3
    for n in PATH HOME SHELL USER LOGNAME; do expect_eq "$(naming "$DATA/state/daemon.log" $n)" 0 || { fail "$n in the log"; return 1; }; done
}
# Names that only look like the five, and a value that holds one, reach the server and are not named in the log
t_extra_env_near_names() {
    cfg PORT=2299 "EXTRA_ENV='MYPATH=1;PATHX=2;HOMEDIR=3;USERNAME=4;LOGNAME2=5;user=6;FOO=PATH=/x HOME=/y'"
    webui start >/dev/null; next_daemon "" || { fail "no start"; return 1; }
    e=$(server_env)
    for v in MYPATH=1 PATHX=2 HOMEDIR=3 USERNAME=4 LOGNAME2=5 user=6 'FOO=PATH=/x HOME=/y'; do
        printf '%s\n' "$e" | grep -qxF "$v" || { fail "not handed on: $v"; return 1; }
    done
    sleep 0.3
    for n in PATH HOME SHELL USER LOGNAME MYPATH PATHX HOMEDIR USERNAME LOGNAME2 user FOO; do expect_eq "$(naming "$DATA/state/daemon.log" $n)" 0 || { fail "$n in the log"; return 1; }; done
}
t_customize() {
    out=$(MODPATH=$MOD; ui_print() { echo "$1"; }; grep_prop() { sed -n "s/^$1=//p" "$2"; }
          set_perm() { :; }; set_perm_recursive() { :; }; . "$MOD/customize.sh")
    expect_has "$out" "Default config written" || return 1
    cmp -s "$DATA/config" "$MOD/common/config.default" || fail "config not seeded" || return 1
    expect_eq "$(mode_of "$DATA")" "drwx------" || return 1
    cfg PORT=2299
    out=$(MODPATH=$MOD; ui_print() { echo "$1"; }; grep_prop() { sed -n "s/^$1=//p" "$2"; }
          set_perm() { :; }; set_perm_recursive() { :; }; . "$MOD/customize.sh")
    expect_has "$out" "Existing config kept" || return 1
    expect_eq "$(cat "$DATA/config")" PORT=2299
}
t_uninstall() {
    cfg PORT=2299
    sh "$MOD/action.sh" >/dev/null
    wait_for '[ -n "$(listener)" ]' || return 1
    sh "$MOD/uninstall.sh"; rc=$?
    expect_eq "$rc" 0 || return 1
    wait_for '[ -z "$(fake_pids)" ]' || { fail "daemon survived uninstall"; return 1; }
    [ ! -e "$ROOT/dev/vddropbear" ] || fail "shim left behind" || return 1
    [ -f "$DATA/config" ] || fail "config removed"
}

# --- cases: build tooling (logic taken from the script text, nothing fetched) ---
# the flash-time integrity gate customize.sh sources (.vd/sha256-gate.sh), with companions made by
# upstream's .github/scripts/gen-sha256.sh, under the shell running this suite: a good tree
# passes, a changed file and a companion without its file abort the flash
gate_out() { (MODPATH=$1; . "$1/.vd/sha256-gate.sh") 2>&1; }
t_sha256_gate() {
    sh "$REPO/.github/scripts/gen-sha256.sh" "$MOD" > /dev/null || { fail "gen-sha256 failed"; return 1; }
    out=$(gate_out "$MOD"); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_has "$out" "integrity verified" || return 1
    cp "$MOD/common/vddropbear.sh" "$W/lib.sh"
    echo "# changed" >> "$MOD/common/vddropbear.sh"
    out=$(gate_out "$MOD"); rc=$?
    [ "$rc" != 0 ] || { fail "changed file passed the gate"; return 1; }
    expect_has "$out" "sha256 mismatch: common/vddropbear.sh.sha256" || return 1
    cp "$W/lib.sh" "$MOD/common/vddropbear.sh"; rm "$MOD/action.sh"
    out=$(gate_out "$MOD"); rc=$?
    [ "$rc" != 0 ] || { fail "companion without its file passed the gate"; return 1; }
    expect_has "$out" "sha256 mismatch: action.sh.sha256"
}

# F5: a file sha256sum fails on stops gen-sha256 with a non-zero status (it used to count only
# the last file of each find batch, leaving an empty companion and exit 0). The stub fails on its
# first call only, so the result does not depend on the order find lists the files in.
t_gen_sha256_failure() {
    _real=$(command -v sha256sum) || return 77
    mkdir -p "$W/p"; for _f in a b c d; do echo "$_f" > "$W/p/$_f"; done
    cat > "$STUB/sha256sum" <<EOF
#!/bin/sh
[ -e "$W/failed-once" ] || { : > "$W/failed-once"; echo "sha256sum: read error" >&2; exit 1; }
exec "$_real" "\$@"
EOF
    chmod 755 "$STUB/sha256sum"
    sh "$REPO/.github/scripts/gen-sha256.sh" "$W/p" > "$W/out" 2>&1; rc=$?
    [ -e "$W/failed-once" ] || { fail "stub not called"; return 1; }
    [ "$rc" != 0 ] || fail "a failed hash exited 0: $(tr '\n' ' ' < "$W/out")"
}
# build_zip <outdir> [touch -t stamp]: the real build() from .forgejo/module-ci.conf, run by bash as
# module-ci.sh build-user runs it (set -euo pipefail; forge https://forge.invalid, repo example/VD-dropbear), on a tar
# copy of the files it reads (all given that mtime when a stamp is passed); the zip lands in
# <outdir>/module.zip. VDLU_TEST_KEY=<id>: the conf's VDLU key is $W/keys/<id>.pub instead of the
# owner's; BUILD_EDIT: shell code run in the copy's module/ before the build.
build_zip() {
    rm -rf "$W/src"; mkdir -p "$W/src" "$1"; rm -f "$1/module.zip"   # zip(1) adds to an existing archive
    (cd "$REPO" && tar -cf - module LICENSE NOTICE THIRD-PARTY-NOTICES.md .forgejo/module-ci.conf .forgejo/vdlu \
        .github/scripts/gen-sha256.sh) | (cd "$W/src" && tar -xf -)
    if [ -n "${VDLU_TEST_KEY:-}" ]; then   # sign with a throwaway key: it replaces the owner's in the conf
        cp "$W/keys/$VDLU_TEST_KEY.pub" "$W/src/.forgejo/vdlu/"
        sed -i "s/^VDLU_KEY_ID=.*/VDLU_KEY_ID=$VDLU_TEST_KEY/" "$W/src/.forgejo/module-ci.conf"
    fi
    [ -z "${BUILD_EDIT:-}" ] || (cd "$W/src/module" && eval "$BUILD_EDIT") || { fail "BUILD_EDIT"; return 1; }
    [ -z "${2:-}" ] || find "$W/src" -exec touch -t "$2" {} +
    (cd "$W/src" && OUT=$1 SERVER_URL=https://forge.invalid REPOSITORY=example/VD-dropbear bash -c 'set -euo pipefail; . .forgejo/module-ci.conf; build') > "$W/build.log" 2>&1 \
        || { fail "build(): $(tail -n 2 "$W/build.log" | tr '\n' ' ')"; return 1; }
}
# F36: the fork zip carries a .sha256 companion for every file and none without its file, so
# the flash-time gate checks the real payload. Needs bash, python3, zip, unzip (else SKIP).
t_build_zip_sha256() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    build_zip "$W/out" || return 1
    mkdir -p "$W/flash"; (cd "$W/flash" && unzip -q "$W/out/module.zip") || { fail "unzip failed"; return 1; }
    (cd "$W/flash" && find . -type f | sed 's|^\./||') > "$W/files"
    grep -v '\.sha256$' "$W/files" | sed 's/$/.sha256/' | sort > "$W/want"
    grep '\.sha256$' "$W/files" | sort > "$W/have"
    [ -s "$W/want" ] || { fail "empty zip"; return 1; }
    expect_eq "$(cat "$W/have")" "$(cat "$W/want")" || return 1
    out=$(gate_out "$W/flash"); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_has "$out" "integrity verified" || return 1
    echo "# changed" >> "$W/flash/common/vddropbear.sh"
    out=$(gate_out "$W/flash"); rc=$?
    [ "$rc" != 0 ] || fail "changed file passed the gate"
}
# Every bin/<abi>/PROVENANCE.json entry for a shipped binary must give its real sha256 and size:
# build() stops on a wrong hash, a wrong size or a missing entry, or on a file in bin/<abi> that no
# PROVENANCE.json names, and makes no zip (the untouched tree builds). Needs bash, python3, zip, unzip (else SKIP).
t_build_per_abi_provenance_checked() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    build_zip "$W/ok" || return 1
    for _e in 'i["sha256"]="0"*64' 'i["bytes"]+=1' 'd["binaries"].remove(i)'; do
        BUILD_EDIT="python3 -I -c 'import json; q=\"bin/arm64-v8a/PROVENANCE.json\"; d=json.load(open(q)); i=[x for x in d[\"binaries\"] if x[\"file\"]==\"scp\"][0]; $_e; open(q,\"w\").write(json.dumps(d))'"
        rm -rf "$W/bad"; mkdir -p "$W/bad"
        if build_zip "$W/bad" >/dev/null; then fail "[$_e] build() passed"; return 1; fi
        expect_has "$(cat "$W/build.log")" "per-ABI provenance MISMATCH: module/bin/arm64-v8a/PROVENANCE.json (scp)" || return 1
        [ ! -e "$W/bad/module.zip" ] || { fail "[$_e] zip made"; return 1; }
    done
    # a file in bin/ or bin/<abi> that no PROVENANCE.json names (here an extra binary) does not ship unchecked
    for _f in bin/x86/extra bin/x86_64/tool.sha256 bin/extra; do
        rm -rf "$W/bad"; mkdir -p "$W/bad"
        if BUILD_EDIT="printf x > $_f" build_zip "$W/bad" >/dev/null; then fail "[$_f] build() passed"; return 1; fi
        expect_has "$(cat "$W/build.log")" "unchecked file in bin/: module/$_f" || return 1
        [ ! -e "$W/bad/module.zip" ] || { fail "[$_f] zip made"; return 1; }
    done
}
# U-zip: two builds of the same files give the same zip bytes, whatever the files' mtimes, the
# time of the build or its time zone. Needs bash, python3, zip, unzip (else SKIP).
t_build_zip_reproducible() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    build_zip "$W/out1" || return 1
    sleep 2
    (TZ=EST5; export TZ; build_zip "$W/out2" 200001020304.05) || return 1
    cmp -s "$W/out1/module.zip" "$W/out2/module.zip" || fail "zip bytes differ between two builds of one tree"
}
# The fork zip ships the VDLU updater fed only from this forge: engine, verifier binaries (as in
# vdlu/verify/PROVENANCE.json), the WebUI panel and its Updates tab, customize.sh's VDLU lines; the
# keyring holds only the owner's key, config.default points at this forge's feed with that key id
# pinned, and every ABI gets the static curl the engine fetches with (no tools download), named
# in that ABI's PROVENANCE.json; the maintainer's vdlu/RELEASE.md (upstream's feed URL) stays out, as in
# upstream's zip. Needs bash, python3, zip, unzip (else SKIP).
t_build_zip_vdlu_shipped() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    build_zip "$W/out" || return 1
    z=$W/out/module.zip; unzip -Z1 "$z" > "$W/list"
    for _f in vdlu/update.sh vdlu/vdlu-verify vdlu/config.default vdlu/verify/PROVENANCE.json webroot/vdlu.js webroot/vdlu.css \
        vdlu/keyring/ivangotoy-2026.pub licenses/curl-NOTICE; do
        grep -qx "$_f" "$W/list" || { fail "zip lacks $_f"; return 1; }
    done
    expect_eq "$(grep '^vdlu/keyring/.*\.pub$' "$W/list")" vdlu/keyring/ivangotoy-2026.pub || return 1
    grep -q 'baseline\.json' "$W/list" && { fail "build() zip holds upstream's baseline.json"; return 1; }
    grep -q '^vdlu/RELEASE\.md' "$W/list" && { fail "build() zip holds the maintainer's vdlu/RELEASE.md"; return 1; }
    mkdir -p "$W/x"; (cd "$W/x" && unzip -q "$z") || { fail "unzip"; return 1; }
    cmp -s "$W/x/vdlu/keyring/ivangotoy-2026.pub" "$REPO/.forgejo/vdlu/ivangotoy-2026.pub" || { fail "keyring key differs"; return 1; }
    python3 -I - "$W/x" "$z" "$REPO" > "$W/py" 2>&1 <<'PY' || { fail "$(tr '\n' ' ' < "$W/py")"; return 1; }
import hashlib, json, os, sys, zipfile
x, z, repo = sys.argv[1:]
zi = {i.filename: i for i in zipfile.ZipFile(z).infolist()}
v = json.load(open(os.path.join(x, "vdlu/verify/PROVENANCE.json")))
for abi, m in v["binaries"].items():
    p = f"vdlu/verify/{abi}/ed25519-mini"
    assert hashlib.sha256(open(os.path.join(x, p), "rb").read()).hexdigest() == m["sha256"], p
c = json.load(open(os.path.join(repo, ".forgejo/vdlu/PROVENANCE.json")))["files"]
for abi in ("arm64-v8a", "armeabi-v7a", "x86", "x86_64"):
    p = f"bin/{abi}/curl"
    assert hashlib.sha256(open(os.path.join(x, p), "rb").read()).hexdigest() == c[f"curl/{abi}/curl"]["sha256"], p
    assert (zi[p].external_attr >> 16) & 0o777 == 0o755, p + " mode"
    e = [b for b in json.load(open(os.path.join(x, f"bin/{abi}/PROVENANCE.json")))["binaries"] if b["file"] == "curl"]
    assert len(e) == 1 and e[0]["sha256"] == c[f"curl/{abi}/curl"]["sha256"], f"bin/{abi}/PROVENANCE.json does not name curl"
    assert e[0]["bytes"] == os.path.getsize(os.path.join(x, p)), f"bin/{abi}/PROVENANCE.json curl size"
PY
    sh "$REPO/.github/scripts/provenance-check.sh" "$W/x" > "$W/prov" 2>&1 || { fail "$(grep FAIL "$W/prov" | tr '\n' ' ')"; return 1; }
    c=$(cat "$W/x/vdlu/config.default")
    expect_has "$c" "
source=https://forge.invalid/example/VD-dropbear/raw/branch/main/.forgejo/vdlu-feed
" || return 1
    expect_eq "$(grep -c '^source=' "$W/x/vdlu/config.default")" 1 || return 1
    expect_eq "$(grep '^key_id=' "$W/x/vdlu/config.default")" key_id=ivangotoy-2026 || return 1
    expect_eq "$(grep '^profile=' "$W/x/vdlu/config.default")" profile=hardened || return 1
    grep -q -i -E 'github|tools_source' "$W/x/vdlu/config.default" && { fail "config.default names an upstream feed"; return 1; }
    grep -q '^set_perm "\$MODPATH/vdlu/update.sh"' "$W/x/customize.sh" || { fail "customize.sh lost its VDLU lines"; return 1; }
    grep -q 'VDLU flashless updater' "$W/x/customize.sh" || { fail "customize.sh lost its VDLU seed block"; return 1; }
    expect_eq "$(grep -c '^# fork: VDLU feed and key on every flash' "$W/x/customize.sh")" 1 || return 1
    h=$(cat "$W/x/webroot/index.html")
    for _x in 'data-tab="updates"' 'id="tab-updates"' 'src="vdlu.js"' 'href="vdlu.css"' 'data-tab="status"' 'data-tab="pw"'; do
        expect_has "$h" "$_x" || return 1
    done
}
# G4: flashing the fork zip over an install whose VDLU config and state came from another feed
# (upstream's: its source, key id, trusted profile, tools feed) leaves only this forge's feed and key:
# source/key_id from the zip's config.default, profile hardened, tools_source/pubkey_dir gone (also
# written with blanks around '=', which the WebUI still reads), the user's other keys kept; the
# pending transaction, the adopted curl and current.json go, current.json restarts from the zip's
# baseline.json; blobs stay. An install with no VDLU state (fork ci15) is seeded. The module copy
# gets vdlu/ with a config.default as build() writes it and customize.sh with the fork fragment
# build() appends (t_build_zip_vdlu_shipped checks the zip has it). Made-up values.
flash_mod() { (MODPATH=$MOD; ui_print() { echo "$1"; }; grep_prop() { sed -n "s/^$1=//p" "$2"; }
    set_perm() { :; }; set_perm_recursive() { :; }; . "$MOD/customize.sh") 2>&1; }
t_customize_vdlu_migrates() {
    cp -R "$REPO/module/vdlu" "$MOD/vdlu"
    printf '%s\n' profile=hardened source=https://forge.invalid/example/VD-dropbear/raw/branch/main/.forgejo/vdlu-feed \
        channel=stable auto_on_reboot=1 pubkey_dir=keyring key_id=ivangotoy-2026 > "$MOD/vdlu/config.default"
    echo '{"version":10099}' > "$MOD/vdlu/baseline.json"
    grep -q '^# fork: VDLU feed and key on every flash' "$MOD/customize.sh" || cat "$REPO/.forgejo/vdlu/customize-fork.sh" >> "$MOD/customize.sh"
    rm -f "$MOD/customize.sh.sha256"; find "$MOD/vdlu" -name '*.sha256' -exec rm -f {} +   # a built tree's companions
    out=$(flash_mod); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    V=$DATA/vdlu
    expect_eq "$(sort "$V/config" | tr '\n' ' ')" "auto_on_reboot=1 channel=stable key_id=ivangotoy-2026 profile=hardened source=https://forge.invalid/example/VD-dropbear/raw/branch/main/.forgejo/vdlu-feed " || return 1
    expect_eq "$(cat "$V/current.json")" '{"version":10099}' || return 1
    printf '%s\n' profile=trusted source=https://feed.example.invalid/VD-dropbear channel=stable auto_on_reboot=0 \
        auto_on_webui_open=0 pubkey_dir=keyring2 net_policy=wifi key_id=other-2026 \
        ' tools_source = https://feed.example.invalid/vdlu-tools' boot_retry_minutes=7 > "$V/config"
    mkdir -p "$V/staged/bin" "$V/tools/x86_64" "$V/blobs" "$V/.work"
    for _f in target.json plan.tsv plan.del journal.json cancel staged/bin/x tools/x86_64/curl blobs/ab current.json; do echo old > "$V/$_f"; done
    out=$(flash_mod); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(sort "$V/config" | tr '\n' ' ')" "auto_on_reboot=0 auto_on_webui_open=0 boot_retry_minutes=7 channel=stable key_id=ivangotoy-2026 net_policy=wifi profile=hardened source=https://forge.invalid/example/VD-dropbear/raw/branch/main/.forgejo/vdlu-feed " || return 1
    for _f in target.json plan.tsv plan.del journal.json cancel staged tools .work; do
        [ -e "$V/$_f" ] && { fail "$_f kept"; return 1; }
    done
    expect_eq "$(cat "$V/blobs/ab")" old || return 1
    expect_eq "$(cat "$V/current.json")" '{"version":10099}' || return 1
    rm "$MOD/vdlu/baseline.json"; echo old > "$V/current.json"
    out=$(flash_mod); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    [ ! -e "$V/current.json" ] || fail "current.json kept without a baseline"
}
# --- VDLU engine (module/vdlu/update.sh, vdlu-verify) on the host ----------------
# vdlu_setup: an installed module in $MD (module/vdlu from the tree, keyring = $W/keys/test-2026.pub)
# with its VDLU state dir $VD (config: hardened, source file://$W/feed, key_id test-2026). The
# bionic-linked vdlu/verify/<abi>/ed25519-mini cannot run here: vdlu-verify takes $MD/vdlu/ed25519-mini
# first, which is either a stub that accepts every signature (VERIFIER=stub, any shell: engine logic)
# or .forgejo/vdlu/ed25519-verify, the same CLI on openssl (VERIFIER=openssl: real signatures).
VSIG=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==
vdlu_setup() {
    MD=$W/installed VD=$W/vd
    mkdir -p "$MD" "$VD" "$W/keys" "$W/feed"
    cp -R "$REPO/module/vdlu" "$MD/vdlu"; rm -f "$MD/vdlu/keyring/"* "$MD/vdlu/baseline.json"
    if [ "${VERIFIER:-stub}" = openssl ]; then
        cp "$REPO/.forgejo/vdlu/ed25519-verify" "$MD/vdlu/ed25519-mini"
    else
        printf '#!/bin/sh\n[ -n "$ACCEPT_ONLY" ] && { cmp -s "$2" "$ACCEPT_ONLY" || exit 1; }\n[ -n "$SEEN_MSG" ] && cp "$2" "$SEEN_MSG"\nexit 0\n' > "$MD/vdlu/ed25519-mini"
        [ -f "$W/keys/test-2026.pub" ] || printf '%32s' x > "$W/keys/test-2026.pub"
    fi
    chmod 755 "$MD/vdlu/ed25519-mini"
    cp "$W/keys/test-2026.pub" "$MD/vdlu/keyring/test-2026.pub"
    printf '%s\n' profile=hardened "source=file://$W/feed" channel=stable key_id=test-2026 pubkey_dir=keyring \
        net_policy=any > "$VD/config"
    printf 'id=vddropbear\nversionCode=1\n' > "$MD/module.prop"
}
veng() { VDLU_DIR=$VD MODULE_DIR=$MD MODID=vddropbear sh "$MD/vdlu/update.sh" "$@"; }
# vcheck: `veng check` judged by its answer (engine 9 prints every outcome on stdout and exits 0):
# rc 4 = {"ok":false,"error":"busy"} (the lock is held), 0 = a check result ({"update":...}), 1 = anything
# else; out = stdout and stderr
vcheck() {
    out=$(veng check 2>"$W/vcheck.err"); rc=$?
    case "$rc:$out" in
        '0:{"ok":false,"error":"busy"}') rc=4 ;;
        '0:{"update":'*) rc=0 ;;
        *) rc=1 ;;
    esac
    out="$out $(cat "$W/vcheck.err")"
}
# vfeed <tree> <feed dir> <version> [delete path...]: manifest.json as vdlu-pack writes it (compact,
# sorted keys; key_id test-2026, sig $VSIG) + raw blobs/<sha256> for every file of <tree> (*.sh 0755)
vfeed() {
    _t=$1 _f=$2 _v=$3; shift 3
    mkdir -p "$_f/blobs"; _fl="" _sep=""
    for _p in $(cd "$_t" && find . -type f | sed 's|^\./||' | LC_ALL=C sort); do
        _h=$(sha256sum "$_t/$_p" | cut -d' ' -f1); _z=$(wc -c < "$_t/$_p" | tr -d ' ')
        case "$_p" in *.sh) _m=0755 ;; *) _m=0644 ;; esac
        cp "$_t/$_p" "$_f/blobs/$_h"
        _fl="$_fl$_sep{\"class\":\"live\",\"enc\":\"raw\",\"mode\":\"$_m\",\"path\":\"$_p\",\"sha256\":\"$_h\",\"size\":$_z}"; _sep=,
    done
    _d="" _sep=""; for _p; do _d="$_d$_sep\"$_p\""; _sep=,; done
    printf '{"built":"2026-01-01T00:00:00Z","channel":"stable","delete":[%s],"engine_min":3,"files":[%s],"key_id":"test-2026","module":"vddropbear","schema":1,"sig":"%s","version":%s,"version_name":"v%s"}\n' \
        "$_d" "$_fl" "$VSIG" "$_v" "$_v" > "$_f/manifest.json"
}
# vkey <id>: a throwaway ed25519 key, $W/keys/<id>.pem and its raw 32-byte public half <id>.pub
vkey() { mkdir -p "$W/keys"; openssl genpkey -algorithm ed25519 -out "$W/keys/$1.pem" 2>/dev/null \
    && openssl pkey -in "$W/keys/$1.pem" -pubout -outform DER | tail -c 32 > "$W/keys/$1.pub"; }
# vsign <manifest> <key file id> [key_id]: the vendored producer's vdlu-sign
vsign() { TMPDIR=$W sh "$REPO/.forgejo/vdlu/vdlu-sign" "$1" "$W/keys/$2.pem" "${3:-test-2026}" 2>/dev/null; }
# vdlu_tree <dir> <version>: a small module tree for a feed (a.txt, common/b.sh, gone.txt, module.prop)
vdlu_tree() {
    mkdir -p "$1/common"; echo "a $2" > "$1/a.txt"; printf '#!/bin/sh\necho b\n' > "$1/common/b.sh"
    echo gone > "$1/gone.txt"; printf 'id=vddropbear\nversionCode=%s\n' "$2" > "$1/module.prop"
}
# the engine applies a feed over file:// (stub verifier, any shell): changed file written, unchanged
# file skipped, deleted path removed, module.prop at the feed's version, journal DONE, current.json
t_vdlu_engine_applies_feed() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; rm "$W/v2/gone.txt"; vfeed "$W/v2" "$W/feed" 2 gone.txt
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2" || return 1
    [ ! -e "$MD/gone.txt" ] || { fail "deleted path kept"; return 1; }
    expect_eq "$(sed -n 's/^versionCode=//p' "$MD/module.prop")" 2 || return 1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' || return 1
    cmp -s "$VD/current.json" "$W/feed/manifest.json" || fail "current.json is not the applied manifest"
}
# the same with real signatures: the vendored vdlu-pack (--prev for delete[]) and vdlu-sign with a
# throwaway key, verified by the shipped vdlu-verify through the openssl verifier. Needs python3, openssl.
t_vdlu_engine_signed_feed() {
    for _t in python3 openssl gzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    vkey test-2026 || { fail "openssl ed25519 keygen"; return 1; }
    VERIFIER=openssl vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    python3 "$REPO/.forgejo/vdlu/vdlu-pack" "$W/v1" "$W/p1" vddropbear 1 2>/dev/null || { fail "pack v1"; return 1; }
    vdlu_tree "$W/v2" 2; rm "$W/v2/gone.txt"; head -c 9000 /dev/zero >> "$W/v2/a.txt"
    python3 "$REPO/.forgejo/vdlu/vdlu-pack" "$W/v2" "$W/feed" vddropbear 2 --prev "$W/p1/manifest.json" 2>/dev/null || { fail "pack v2"; return 1; }
    vsign "$W/feed/manifest.json" test-2026 || { fail "sign"; return 1; }
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_has "$out" "vdlu-verify: OK key_id=test-2026" || return 1
    cmp -s "$MD/a.txt" "$W/v2/a.txt" || { fail "a.txt not updated (gz blob)"; return 1; }
    [ ! -e "$MD/gone.txt" ] || fail "deleted path kept"
}
# V1: text placed next to the signature (between '"sig":"<sig>"' and the next '",') is not covered
# by it but is parsed by the engine: a feed that adds a files[] entry there (blanks before every
# comma) must be refused like any unsigned change, and so must one with a second "sig" field or a NUL
# byte. The stub verifier accepts only the message of the genuine manifest, so the canonical form is
# what is tested, in any shell.
t_vdlu_sig_cut_injection() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    SEEN_MSG=$W/genuine.msg sh "$MD/vdlu/vdlu-verify" "$W/feed/manifest.json" "$MD/vdlu/keyring" 2>/dev/null \
        || { fail "genuine manifest refused"; return 1; }
    ACCEPT_ONLY=$W/genuine.msg; export ACCEPT_ONLY
    cp "$W/feed/manifest.json" "$W/genuine.json"
    echo evil > "$W/evil"; _h=$(sha256sum "$W/evil" | cut -d' ' -f1); cp "$W/evil" "$W/feed/blobs/$_h"
    _inj=" ,\"files\":[{\"class\":\"live\" ,\"enc\":\"raw\" ,\"mode\":\"0644\" ,\"path\":\"a.txt\" ,\"sha256\":\"$_h\" ,\"size\":5}] ,\"zz\":\"q"
    sed "s|\"sig\":\"$VSIG\"|\"sig\":\"$VSIG\"$_inj\"|" "$W/genuine.json" > "$W/feed/manifest.json"
    grep -q '"zz":"q",' "$W/feed/manifest.json" || { fail "fixture not built"; return 1; }
    out=$(veng run 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "manifest with unsigned files[] accepted: $out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 1" || return 1
    sed "s|\"sig\":\"$VSIG\",|\"sig\":\"$VSIG\",\"sig\":\"$VSIG\",|" "$W/genuine.json" > "$W/feed/manifest.json"
    out=$(sh "$MD/vdlu/vdlu-verify" "$W/feed/manifest.json" "$MD/vdlu/keyring" 2>&1) && { fail "second sig field accepted"; return 1; }
    { cut -c1-9 "$W/genuine.json" | tr -d '\n'; printf '\000'; cut -c10- "$W/genuine.json"; } > "$W/feed/manifest.json"
    out=$(sh "$MD/vdlu/vdlu-verify" "$W/feed/manifest.json" "$MD/vdlu/keyring" 2>&1) && { fail "manifest with a NUL byte accepted"; return 1; }
    cp "$W/genuine.json" "$W/feed/manifest.json"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "genuine manifest refused: $out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# V4: every engine run rebuilds .ca-bundle.pem before taking the lock; rewriting it in place truncated
# the file a concurrent run's curl was reading. The rebuild must replace it by rename: a second link
# to the old bundle keeps its bytes.
t_vdlu_ca_bundle_replaced() {
    vdlu_setup
    echo keep > "$W/cab"; ln "$W/cab" "$VD/.ca-bundle.pem" || { fail "ln"; return 1; }
    veng status >/dev/null 2>&1
    expect_eq "$(cat "$W/cab")" keep
}
# V3: a lock directory without a pid yet belongs to a run that has just made it; a second run must
# report busy and leave it, not take it as stale. A pid-less lock older than a minute and a
# lock of a dead pid are still taken.
t_vdlu_lock_fresh_not_stolen() {
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    mkdir "$VD/lock.d"
    vcheck
    expect_eq "$rc" 4 || { fail "$out"; return 1; }
    [ -d "$VD/lock.d" ] || { fail "fresh lock removed"; return 1; }
    touch -t 202001010000 "$VD/lock.d"
    vcheck
    expect_eq "$rc" 0 || { fail "old pid-less lock not taken: $out"; return 1; }
    mkdir "$VD/lock.d"; sh -c 'echo $$ > "$1"' _ "$VD/lock.d/pid"
    vcheck
    expect_eq "$rc" 0 || fail "lock of a dead pid not taken: $out"
}
# V5: a run whose update check fails (manifest refused, or missing) ends in a terminal journal state
# (ERROR, with the reason), not in DIFFING, which the WebUI shows as a stuck resumable transaction;
# a feed behind the installed version ends in DONE.
t_vdlu_diff_failure_journal() {
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    printf x > "$W/other.msg"
    out=$(ACCEPT_ONLY=$W/other.msg veng run 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "refused manifest: exit 0"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"state":"ERROR"' || return 1
    expect_has "$(cat "$VD/journal.json")" 'manifest rejected' || return 1
    rm "$W/feed/manifest.json"
    out=$(veng run 2>&1); rc=$?
    expect_has "$(cat "$VD/journal.json")" '"state":"ERROR"' || return 1
    vfeed "$W/v2" "$W/feed" 2; veng run >/dev/null 2>&1 || { fail "update to v2"; return 1; }
    # the same version again (engine 11 answers 5, "up to date"): no refused manifest, nothing rewritten
    echo "a local" > "$MD/a.txt"; out=$(veng run 2>&1); rc=$?
    expect_has "$out" "up to date (feed 2 == installed 2)" || return 1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' || { fail "same version: $(cat "$VD/journal.json")"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a local" || return 1; echo "a 2" > "$MD/a.txt"
    vdlu_tree "$W/v1" 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1
    out=$(veng run 2>&1); rc=$?
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' || { fail "ahead: $(cat "$VD/journal.json")"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"target":2,' || return 1
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# V6: a saved target whose blob the feed no longer has (the feed moved on and pruned it) is not resumed
# forever: the failed fetch drops it when nothing was applied, and the next run takes the feed's
# current version.
t_vdlu_pruned_target_recovers() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    rm "$W/feed/blobs/$(sha256sum "$W/v2/a.txt" | cut -d' ' -f1)"
    out=$(veng run 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "missing blob: exit 0"; return 1; }
    rm -rf "$W/feed"; vdlu_tree "$W/v3" 3; vfeed "$W/v3" "$W/feed" 3
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 3"
}
# V7: the net_policy gate holds back downloads only: a saved target whose blobs are all fetched (here
# the apply was held by apply_busy_file) is applied on the next run with no allowed network (an https
# source, no route), instead of turning into DEFERRED (reboot-class files staged for the boot swap took
# the same path). Nothing is fetched by that run.
t_vdlu_fetched_target_applies_offline() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 1" || return 1
    rm "$W/busy"
    sed -i "s|^source=.*|source=https://feed.example.invalid/f|" "$VD/config"
    printf '#!/bin/sh\nexit 0\n' > "$STUB/ip"; printf '#!/bin/sh\necho curl called >> "%s/curl"\nexit 7\n' "$W" > "$STUB/curl"
    chmod 755 "$STUB/ip" "$STUB/curl"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2" || return 1
    [ ! -e "$W/curl" ] || fail "a download was attempted"
}
# V8: a cancel request left over from a run that had already passed its last safe point (here: one
# with nothing to do) does not cancel the next run.
t_vdlu_stale_cancel_cleared() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vfeed "$W/v1" "$W/feed" 1
    : > "$VD/cancel"
    out=$(veng run 2>&1)
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' || { fail "$out"; return 1; }
    rm -rf "$W/feed"; vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# B6: a saved target whose plan was lost or emptied (a crash) is never committed as installed over old files:
# the boot either finishes it from the saved target or leaves it open, and after the next run the file the
# release added is there. Control: a delete-only release held before its apply still ends DONE.
t_vdlu_lost_plan_not_done() {
    for _k in empty missing; do
        rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/v1" "$W/v2"; vdlu_setup
        vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
        vdlu_tree "$W/v2" 2; echo added > "$W/v2/added.txt"; vfeed "$W/v2" "$W/feed" 2
        echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"
        out=$(veng run 2>&1); rc=$?
        expect_eq "$rc" 0 || { fail "$_k: held run: $out"; return 1; }
        [ -f "$VD/target.json" ] || { fail "$_k: no saved target"; return 1; }
        rm "$W/busy"
        if [ "$_k" = empty ]; then : > "$VD/plan.tsv"; else rm -f "$VD/plan.tsv"; fi
        out=$(veng boot 2>&1)
        case "$(cat "$VD/journal.json")" in *'"state":"DONE"'*)
            expect_eq "$(cat "$MD/added.txt" 2>/dev/null)" added || { fail "$_k: lost plan committed as DONE"; return 1; } ;;
        esac
        out=$(veng run 2>&1); rc=$?
        case "$rc" in 0|5) ;; *) fail "$_k: next run: $out"; return 1 ;; esac
        expect_eq "$(cat "$MD/added.txt" 2>/dev/null)" added || { fail "$_k: added file never installed"; return 1; }
        expect_eq "$(cat "$MD/a.txt")" "a 2" || return 1
        [ ! -e "$VD/target.json" ] || { fail "$_k: target kept"; return 1; }
    done
    rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/v1"; vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    rm "$W/v1/gone.txt"; vfeed "$W/v1" "$W/feed" 2 gone.txt
    echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "delete-only held run: $out"; return 1; }
    rm "$W/busy"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "delete-only: $out"; return 1; }
    [ ! -e "$MD/gone.txt" ] || { fail "delete-only: deleted path kept"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"'
}
# A run broken off after the new module.prop is in place, whose plan is then lost: the other files are still
# old, so the feed's version is not "up to date". The next boot or run finishes it. Once it is finished, a
# file edited by hand is not overwritten by the same version.
t_vdlu_lost_plan_after_version() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; mkdir "$W/v1/webroot"; echo "p 1" > "$W/v1/webroot/page.js"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -); vfeed "$W/v1" "$W/feed" 1; cp "$W/feed/manifest.json" "$VD/current.json"
    rm -rf "$W/feed"; vdlu_tree "$W/v2" 2; mkdir "$W/v2/webroot"; echo "p 2" > "$W/v2/webroot/page.js"; vfeed "$W/v2" "$W/feed" 2
    printf '#!/bin/sh\n"%s" "$@" || exit 1\nfor d; do :; done\n[ "$d" != "%s/module.prop" ] || : > "%s/cancel"\n' \
        "$(command -v mv)" "$MD" "$VD" > "$W/mv"
    chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"
    out=$(veng run 2>&1); rm "$STUB/mv"
    expect_eq "$(sed -n 's/^versionCode=//p' "$MD/module.prop") $(cat "$MD/webroot/page.js")" "2 p 1" || { fail "not broken off after module.prop: $out"; return 1; }
    rm "$VD/plan.tsv"
    out=$(veng boot 2>&1; veng run 2>&1)
    expect_eq "$(cat "$MD/webroot/page.js")" "p 2" || { fail "$out"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' || return 1
    echo "by hand" > "$MD/webroot/page.js"
    vcheck; expect_has "$out" '"update":false' || return 1
    veng run >/dev/null 2>&1; veng boot >/dev/null 2>&1
    expect_eq "$(cat "$MD/webroot/page.js")" "by hand"
}
# B7: SIGTERM ends a run instead of only dropping its lock: the run (held on a blob read) stops with
# its lock released and nothing committed, and a resume then finishes the update.
t_vdlu_term_ends_run() {
    command -v mkfifo >/dev/null 2>&1 || return 77
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; echo c1 > "$W/v2/c1.txt"; echo c2 > "$W/v2/c2.txt"; vfeed "$W/v2" "$W/feed" 2
    _h1=$(sha256sum "$W/v2/c1.txt" | cut -d' ' -f1) _h2=$(sha256sum "$W/v2/c2.txt" | cut -d' ' -f1)
    rm "$W/feed/blobs/$_h1" "$W/feed/blobs/$_h2"; mkfifo "$W/feed/blobs/$_h1" "$W/feed/blobs/$_h2"
    veng run > "$W/run.out" 2>&1 & _job=$!
    wait_for '[ -s "$VD/lock.d/pid" ] && grep -q "\"state\":\"FETCHING\"" "$VD/journal.json" 2>/dev/null' \
        || { kill "$_job" 2>/dev/null; fail "run never reached its fetch"; return 1; }
    kill -TERM "$(cat "$VD/lock.d/pid")"
    cat "$W/v2/c2.txt" 2>/dev/null > "$W/feed/blobs/$_h2" & _w2=$!
    cat "$W/v2/c1.txt" 2>/dev/null > "$W/feed/blobs/$_h1" & _w1=$!
    wait "$_job"; rc=$?
    kill "$_w1" "$_w2" 2>/dev/null
    expect_not "$(cat "$VD/journal.json")" '"state":"DONE"' || { fail "the run went on after TERM (rc $rc)"; return 1; }
    [ ! -e "$VD/lock.d" ] || { fail "lock left behind"; return 1; }
    [ ! -e "$MD/c1.txt" ] && [ ! -e "$MD/c2.txt" ] || { fail "files applied after TERM"; return 1; }
    rm -f "$W/feed/blobs/$_h1" "$W/feed/blobs/$_h2"
    cp "$W/v2/c1.txt" "$W/feed/blobs/$_h1"; cp "$W/v2/c2.txt" "$W/feed/blobs/$_h2"
    out=$(veng resume 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "resume: $out"; return 1; }
    expect_eq "$(cat "$MD/c1.txt" "$MD/c2.txt" 2>/dev/null | tr '\n' ' ')" "c1 c2 " || return 1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"'
}
# G8 negatives on the engine (stub verifier, any shell): a manifest with a '..' or absolute file path
# or delete path, a tampered blob, and a feed older than the installed version are refused; the
# module tree is not changed.
t_vdlu_engine_refuses_bad_feeds() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2; cp "$W/feed/manifest.json" "$W/good.json"
    for _e in 's|"path":"a.txt"|"path":"../a.txt"|' 's|"path":"a.txt"|"path":"/tmp/a.txt"|' \
              's|"path":"a.txt"|"path":"common/../../a.txt"|' 's|"delete":\[\]|"delete":["../x"]|' 's|"delete":\[\]|"delete":["/x"]|'; do
        sed "$_e" "$W/good.json" > "$W/feed/manifest.json"
        cmp -s "$W/good.json" "$W/feed/manifest.json" && { fail "[$_e] fixture unchanged"; return 1; }
        out=$(veng run 2>&1); rc=$?
        [ "$rc" != 0 ] || { fail "[$_e] accepted"; return 1; }
        expect_has "$out" "unsafe" || return 1
        expect_eq "$(cat "$MD/a.txt")" "a 1" || return 1
    done
    cp "$W/good.json" "$W/feed/manifest.json"
    _h=$(sha256sum "$W/v2/a.txt" | cut -d' ' -f1); echo "a 666" > "$W/feed/blobs/$_h"
    out=$(veng run 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "tampered blob accepted"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 1" || return 1
    cp "$W/v2/a.txt" "$W/feed/blobs/$_h"
    veng run >/dev/null 2>&1 || { fail "good feed refused"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2" || return 1
    rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1
    out=$(veng run 2>&1); rc=$?
    expect_has "$out" "(installed 2, feed 1); downgrade blocked" || return 1
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# vdlu_js <out.js> <sed script>: a stand-in for the page around vdlu.js, its own state variables, and the
# functions the sed script picks out of the real file
vdlu_js() {
    cat > "$1" <<'JS'
var C = { vdluDir: '/vd', module: 'm', pollMs: 1000 }, I = {}, DEFAULT_I18N = {}, CMDS = [], TOASTS = [], CAT = '';
function ex(cmd) { CMDS.push(cmd); if (/^cat '/.test(cmd)) return CAT === null ? Promise.reject('rc=1') : Promise.resolve(CAT); return Promise.resolve(''); }
function toastMsg(m) { TOASTS.push(m); }
function stopPoll() {} function hideBanner() {} function hideToast() {} function startUpdate() {} function clearCheck() {}
JS
    sed -n '/^  var elToast = null, /p; /^  var pollTimer = null, /,/^  var srcEdits = /p' "$REPO/module/webroot/vdlu.js" >> "$1"
    echo 'running = true;' >> "$1"
    sed -n "$2" "$REPO/module/webroot/vdlu.js" >> "$1"
}
# B1/B2: the Updates panel never saves values it does not know: a save writes only what the user changed, on
# a fresh read of the config, so a missing profile= is not written as empty, a form shown after a failed read
# does not reset the rest, and nothing at all is written while the config cannot be read. Needs node.
t_vdlu_webui_config_safe() {
    node -e "" >/dev/null 2>&1 || return 77
    vdlu_js "$W/cfg.js" '/^  function T(k)/p; /^  function q(s)/p; /^  function truthy(/p; /^  function readConfigRaw() {/,/^  }/p; /^  function parseConfig(/,/^  }/p;
        /^  function readConfig() {/,/^  }/p; /^  function writeConfig(patch) {/,/^  }/p; /^  function paintSw(/p;
        /^  function fillPanelFromConfig(/,/^  }/p; /^  function doSaveSource() {/,/^  }/p'
    cat >> "$W/cfg.js" <<'JS'
var src = require('fs').readFileSync(process.argv[2], 'utf8'), fields, box;
ex = function (cmd) { CMDS.push(cmd);
  if (/^if \[ -e '\/vd\/config' \]/.test(cmd)) return CAT === null ? Promise.reject('rc=1') : Promise.resolve(CAT + '\n__VDLU_END__\n');
  return Promise.resolve(''); };
function mkpanel() {   // a fresh form as mountUpdatesPanel builds it
  var re = /data-cfg="(\w+)"[^>]*>((?:<option value="[^"]*">[^<]*<\/option>)*)<\/select>|<input[^>]*data-cfg="(\w+)"/g, m;
  fields = []; box = {};
  while ((m = re.exec(src))) {
    var opts = m[2] ? (m[2].match(/value="[^"]*"/g) || []).map(function (x) { return x.slice(7, -1); }) : null;
    fields.push((function (k, opts) {
      var v = opts ? opts[0] : '';
      return { getAttribute: function (a) { return a === 'data-cfg' ? k : null; }, k: k, options: (opts || []).map(function (x) { return { value: x }; }),
        get value() { return v; }, set value(x) { v = opts ? (opts.indexOf(x) >= 0 ? x : '') : x; } };
    })(m[1] || m[3], opts));
  }
  cfgCache = null; CMDS = []; srcEdits = {};
}
panelEl = {
  querySelectorAll: function (s) { return s === '.vdlu-fld [data-cfg]' ? fields : []; },
  querySelector: function (s) { var k = /data-cfg=(\w+)\]/.exec(s); if (k) return fields.filter(function (f) { return f.k === k[1]; })[0];
    return box[s] || (box[s] = {}); }
};
function written() { var w = CMDS.filter(function (c) { return /cat > /.test(c); }); return w.length ? w[w.length - 1] : 'NONE'; }
function settle() { return new Promise(function (r) { setTimeout(r, 20); }); }
var GOOD = 'source=file:///f\nauto_on_reboot=1\n';
(async function () {
  var out = {};
  mkpanel(); CAT = GOOD;                                     // a: no profile= line, one field changed
  fillPanelFromConfig(await readConfig()); srcEdits = { channel: 'canary' }; doSaveSource(); await settle(); out.a = written();
  mkpanel(); CAT = null;                                     // b: the read at mount failed, later works
  fillPanelFromConfig(await readConfig()); CAT = GOOD;
  srcEdits = { channel: 'canary' }; doSaveSource(); await settle(); out.b = written();
  mkpanel(); CAT = null;                                     // c: the config cannot be read at all
  fillPanelFromConfig(await readConfig()); srcEdits = { channel: 'canary' }; doSaveSource(); await settle(); out.c = written() + ' ' + srcEdits.channel;
  console.log(JSON.stringify(out));
})();
JS
    r=$(node "$W/cfg.js" "$REPO/module/webroot/vdlu.js") || { fail "node: $r"; return 1; }
    k() { printf '%s' "$r" | sed "s/.*\"$1\":\"//; s/\",\".*//; s/\"}\$//"; }
    for _c in a b; do
        expect_has "$(k $_c)" 'source=file:///f\nauto_on_reboot=1\nchannel=canary\n' || return 1
        expect_not "$(k $_c)" 'profile=' || return 1
        expect_not "$(k $_c)" 'net_policy=' || return 1
    done
    expect_eq "$(k c)" "NONE canary"
}
# B10: the page saves the VDLU config through a temp file and a rename, not by truncating and rewriting
# the live file (a crash mid-save left it empty: no source, no auto_on_reboot; a run reading it then
# saw it empty). The emitted commands run here: the old config's inode (a hard link kept as a witness)
# is not rewritten, the config holds the saved values and its comment, no temp file is left. Needs node.
t_vdlu_webui_config_replaced() {
    node -e "" >/dev/null 2>&1 || return 77
    mkdir -p "$W/vd"; printf '# mine\nsource=file:///old\nauto_on_reboot=1\n' > "$W/vd/config"; ln "$W/vd/config" "$W/witness"
    vdlu_js "$W/w.js" '/^  function q(s)/p; /^  function readConfigRaw() {/,/^  }/p; /^  function parseConfig(/,/^  }/p; /^  function writeConfig(patch) {/,/^  }/p'
    cat >> "$W/w.js" <<'JS'
C.vdluDir = process.argv[2];
ex = function (cmd) { return Promise.resolve(require('child_process').execFileSync('sh', ['-c', cmd]).toString()); };
writeConfig({ auto_on_reboot: '0' }).then(null, function (e) { console.log(e); process.exit(1); });
JS
    out=$(node "$W/w.js" "$W/vd" 2>&1) || { fail "node failed: $out"; return 1; }
    expect_eq "$(cat "$W/vd/config" | tr '\n' ' ')" "# mine source=file:///old auto_on_reboot=0 " || return 1
    expect_eq "$(cat "$W/witness" | tr '\n' ' ')" "# mine source=file:///old auto_on_reboot=1 " || { fail "config rewritten in place"; return 1; }
    expect_eq "$(ls "$W/vd")" config
}
# toast_js <out.js>: the toast functions of vdlu.js with a stand-in element for the toast
toast_js() {
    vdlu_js "$1" '/^  function T(k)/p; /^  function q(s)/p; /^  function esc(s)/p; /^  function phaseLabel(/p; /^  function stateLabel(/p;
        /^  function fmtBytes(/,/^  }/p; /^  function tr(name)/p; /^  function showToast()/p; /^  function ensureToast() {/,/^  }/p;
        /^  function staleTarget(/p; /^  function renderToast(/,/^  }/p; /^  function deferredWhy(/p; /^  function finishDeferred(/,/^  }/p; /^  function finishDone(/,/^  }/p'
    cat >> "$1" <<'JS'
function el() { return { style: {}, attrs: {}, children: [], classList: { s: new Set(), add: function () { for (var a of arguments) this.s.add(a); },
  remove: function () { for (var a of arguments) this.s.delete(a); }, toggle: function (c, on) { on ? this.s.add(c) : this.s.delete(c); } },
  setAttribute: function (k, v) { this.attrs[k] = v; }, set innerHTML(v) { this.html = v; this.children = []; }, get innerHTML() { return this.html || ''; },
  parts: {}, querySelector: function (q) { return this.parts[q] || (this.parts[q] = el()); }, appendChild: function (c) { this.children.push(c); }, addEventListener: function () {} }; }
var document = { createElement: el };
elToast = el();
function classes() { return Array.from(elToast.classList.s).join(' '); }
JS
}
# V10: the toast's blue "info" style (a deferred download) does not stick to later toasts. Needs node.
t_vdlu_webui_toast_info_cleared() {
    node -e "" >/dev/null 2>&1 || return 77
    toast_js "$W/t.js"
    printf '%s\n' "finishDeferred({ state: 'DEFERRED' }); var d = classes();" \
        "renderToast({ state: 'FETCHING', total: 2, done: 1 }, {}); console.log(d + '|' + classes());" >> "$W/t.js"
    expect_eq "$(node "$W/t.js")" "info|"
}
# B8: the toast shows an update check that is running or failed (the engine writes those diff-phase
# journals with target 0 before it knows the feed version) instead of hiding them as a stale
# placeholder; a target-0 journal that no run belongs to stays hidden. The ERROR journal is the engine's
# own (a run against a feed with no manifest). Needs node.
t_vdlu_webui_check_error_shown() {
    node -e "" >/dev/null 2>&1 || return 77
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    veng run >/dev/null 2>&1
    _j=$(cat "$VD/journal.json")
    expect_has "$_j" '"target":0,' || return 1
    expect_has "$_j" '"state":"ERROR"' || return 1
    toast_js "$W/t.js"
    printf '%s\n' "hideToast = function () { elToast.hidden = true; };" \
        "running = false; renderToast($_j, { kind: 'err', line: 'E' }); var a = elToast.hidden + ' ' + classes() + ' ' + tr('ttl').textContent;" \
        "running = true; elToast.hidden = true; renderToast({ target: 0, phase: 'diff', state: 'DIFFING' }, {}); var b = elToast.hidden;" \
        "running = false; elToast.hidden = false; renderToast({ target: 0, phase: 'commit', state: 'DONE' }, {}); console.log(a + '|' + b + '|' + elToast.hidden);" >> "$W/t.js"
    expect_eq "$(node "$W/t.js")" "false err updating m|false|true"
}
# B9: the page's first polls after it starts or resumes a run can read the journal the previous run
# left (here DONE at v2, or a cancelled fetch) before the new run writes its own; they do not end the
# new run on it ("v2 applied" while v3 is still being installed). The run's own journals are followed
# to its DONE. A journal that never changes although no engine runs any more is not shown as that
# version's success either: the page asks `check` what is true. Needs node.
t_vdlu_webui_previous_journal_skipped() {
    node -e "" >/dev/null 2>&1 || return 77
    toast_js "$W/t.js"
    vdlu_js "$W/p.js" '/^  function parseJournal(/,/^  }/p; /^  function readJournal() {/,/^  }/p; /^  function engineRunning() {/,/^  }/p;
        /^  function envPrefix()/p; /^  function engine()/p; /^  function isTerminal(/p; /^  function stopPoll()/p; /^  function startPoll() {/,/^  }/p;
        /^  function tick() {/,/^  }/p; /^  function onJournal(/,/^  }/p; /^  function explainDiff(/,/^  }/p; /^  function launch(/,/^  }/p;
        /^  function prepare(/,/^  }/p; /^  function doStartUpdate() {/,/^  }/p; /^  function resume() {/,/^  }/p'
    sed '1,/^running = true;/d' "$W/p.js" >> "$W/t.js"
    cat >> "$W/t.js" <<'JS'
var ENDS = [], ALIVE = true;
ex = function (cmd) {
  if (/lock\.d/.test(cmd)) return Promise.resolve(ALIVE ? 'R' : 'G');
  if (/journal\.json/.test(cmd)) return Promise.resolve(CAT);
  return Promise.resolve('');
};
function setInterval() { return 1; } function clearInterval() {}
function progressButtons() { return []; }
function ensureToolchain() { return Promise.resolve(); }
function check() { return Promise.resolve({ update: false, from: 3, to: 3 }); }
finishDone = function (j) { ENDS.push('done v' + j.target); stopPoll(); running = false; };
function finishError(j) { ENDS.push('error'); } finishDeferred = function () {}; function finishReboot() {} function noAnswer() { ENDS.push('no answer'); }
function finishCancelled() { ENDS.push('cancelled'); }
function later() { return new Promise(function (r) { setTimeout(r, 2); }); }
function ticks(n) { var p = later(); for (var i = 0; i < n; i++) p = p.then(function () { if (pollTimer) tick(); return later(); }); return p; }
function ends() { var e = ENDS.join(',') || 'none'; ENDS = []; return e; }
var R = [];
CAT = '{"target":2,"phase":"commit","state":"DONE","updated":"2026-01-01T00:00:00Z"}';
doStartUpdate().then(function () { return ticks(6); }).then(function () {
  R.push(ends());
  CAT = '{"target":3,"phase":"fetch","state":"FETCHING","total":2,"done":1,"updated":"2026-01-01T00:05:00Z"}';
  return ticks(1);
}).then(function () {
  CAT = '{"target":3,"phase":"commit","state":"DONE","updated":"2026-01-01T00:05:01Z"}';
  return ticks(1);
}).then(function () {
  R.push(ends());
  return doStartUpdate().then(function () { return ticks(6); });
}).then(function () {
  R.push(ends());
  ALIVE = false;
  return ticks(4);
}).then(function () {
  R.push(ends());
  ALIVE = true;
  CAT = '{"target":4,"phase":"fetch","state":"FETCHING","total":2,"done":1,"cancelled":true,"updated":"2026-01-01T00:06:00Z"}';
  running = false;
  return resume().then(later);
}).then(function () {
  R.push(ends());
  console.log(R.join('|'));
});
JS
    expect_eq "$(node "$W/t.js" 2>&1)" "none|done v3|none|done v0|none"
}
# V8 (page): a cancel request that came too late for its run (pressed after the run's last safe point, after
# the engine removed the cancel file with its lock) does not cancel the next run at its first file: the
# command that starts a run removes the file first. Needs node.
t_vdlu_webui_late_cancel_removed() {
    node -e "" >/dev/null 2>&1 || return 77
    vdlu_js "$W/t.js" '/^  function q(s)/p; /^  function envPrefix()/p; /^  function engine()/p; /^  function launch(/,/^  }/p'
    printf '%s\n' "function startPoll() {}" "C.moduleDir = process.argv[2]; C.vdluDir = process.argv[3]; launch('run'); console.log(CMDS[0]);" >> "$W/t.js"
    mkdir -p "$W/m/vdlu" "$W/v"; : > "$W/v/cancel"
    printf '#!/bin/sh\nif [ -e "$VDLU_DIR/cancel" ]; then echo cancelled; else echo "$1"; fi > "$VDLU_DIR/seen"\n' > "$W/m/vdlu/update.sh"
    node "$W/t.js" "$W/m" "$W/v" > "$W/start.sh" || { fail "node failed"; return 1; }
    sh "$W/start.sh" >/dev/null
    wait_for '[ -s "$W/v/seen" ]'
    expect_eq "$(cat "$W/v/seen")" run
}
# Two checks at once (the automatic one of the opening page and the button) share one engine run and both get
# its answer; the next check after it, also after a failed one, starts a new run. The real vdlu.js against a
# stand-in for the shell that writes and removes check.json; needs node.
t_vdlu_webui_checks_share_answer() {
    node -e "" >/dev/null 2>&1 || return 77
    cat > "$W/c.js" <<'JS'
globalThis.window = globalThis; globalThis.document = { createElement: function () { return {}; }, body: { appendChild: function () {} } };
(0, eval)(require('fs').readFileSync(process.argv[2], 'utf8'));
var file = '', runs = 0, busy = false, down = false;
VDLU.init({ modid: 'm', pollMs: 5, exec: function (c) {
  if (/\/config'/.test(c)) return Promise.resolve('source=file:///f\n');
  if (/ check >/.test(c)) {
    if (down) return Promise.reject('down');
    file = ''; runs++;                     // the engine: busy while another run holds the lock
    if (busy) file = '{"ok":false,"error":"busy"}';
    else { busy = true; var n = runs; setTimeout(function () { busy = false; file = '{"update":true,"run":' + n + '}'; }, 60); }
    return Promise.resolve('started');
  }
  if (/^cat .*check\.json/.test(c)) return Promise.resolve(file);
  if (/^rm -f .*check\.json/.test(c)) file = '';
  return Promise.resolve('');
} });
function one() { return VDLU.check().then(function (r) { return r.run || r.error; }, function (e) { return 'failed: ' + e; }); }
(async function () {
  var a = one(), b = new Promise(function (r) { setTimeout(r, 20); }).then(one), R = [];
  R.push((await Promise.all([a, b])).join(' '));
  R.push(await one());
  down = true; R.push(await one()); down = false;
  R.push(await one());
  console.log(R.join('|')); process.exit(0);
})();
JS
    expect_eq "$(node "$W/c.js" "$REPO/module/webroot/vdlu.js" 2>&1)" "1 1|2|failed: down|3"
}
# A language switch re-builds the Updates panel: back to English gives the English texts again (its
# dictionary is empty) with the saved values, and a panel whose config is still being read is filled when it
# arrives. The real vdlu.js on a stand-in for the panel (its fields and switches); needs node.
t_vdlu_webui_language_switch() {
    node -e "" >/dev/null 2>&1 || return 77
    cat > "$W/l.js" <<'JS'
var fs = require('fs');
function el() { var s = new Set(), L = {}, h = '';
  return { style: {}, options: [], parts: {}, fields: [], value: '', hidden: false,
    classList: { add: function (c) { s.add(c); }, remove: function (c) { s.delete(c); }, contains: function (c) { return s.has(c); },
      toggle: function (c, on) { (on === undefined ? !s.has(c) : on) ? s.add(c) : s.delete(c); } },
    addEventListener: function (t, f) { (L[t] = L[t] || []).push(f); }, fire: function (t) { (L[t] || []).forEach(function (f) { f({}); }); },
    getAttribute: function (k) { return k === 'data-cfg' ? this.k : null; }, setAttribute: function () {}, appendChild: function () {}, insertBefore: function () {},
    get innerHTML() { return h; },
    set innerHTML(v) { var me = this; h = v; me.fields = []; me.parts = {};
      v.replace(/<(input|select|span) class="([\w-]+)"[^>]*data-cfg="(\w+)"/g, function (_, t, c, k) { var f = el(); f.k = k; f.c = c; me.fields.push(f); });
      v.replace(/data-a="(\w+)"( hidden)?/g, function (_, a, hid) { (me.parts['[data-a=' + a + ']'] = el()).hidden = !!hid; }); },
    querySelectorAll: function (q) { return this.fields.filter(function (f) {
      return /^\.vdlu-sw/.test(q) ? f.c === 'vdlu-sw' : /^\.vdlu-num/.test(q) ? f.c === 'vdlu-num'
        : /^\.vdlu-fld/.test(q) ? f.c !== 'vdlu-sw' && !(/:not/.test(q) && f.c === 'vdlu-num') : false; }); },
    querySelector: function (q) { var m = /data-cfg=(\w+)/.exec(q); return (m ? this.fields.filter(function (f) { return f.k === m[1]; })[0] : this.parts[q]) || null; } };
}
globalThis.window = globalThis; globalThis.document = { createElement: el, body: el(), getElementById: el };
(0, eval)(fs.readFileSync(process.argv[2], 'utf8')); (0, eval)(fs.readFileSync(process.argv[3], 'utf8'));
var gate = null, CFG = 'source=file:///f\nnet_policy=any\nauto_on_webui_open=1\nboot_retry_minutes=5\n';
VDLU.init({ modid: 'm', toast: function () {}, exec: function (c) {
  if (/cat > /.test(c)) return new Promise(function () {});          // a save that has not finished
  if (/^if .*\/config'/.test(c)) { var A = CFG + '\n__VDLU_END__\n'; return gate ? gate.then(function () { return A; }) : Promise.resolve(A); }
  return Promise.resolve('');
} });
var P = el(), R = [];
function f(k) { return P.querySelector('[data-cfg=' + k + ']'); }
function show() { return [/data-a="check">([^<]*)</.exec(P.innerHTML)[1], f('source').value, f('net_policy').value, f('boot_retry_minutes').value,
  f('auto_on_webui_open').classList.contains('on') ? 'on' : 'off', P.querySelector('[data-a=save]').hidden ? '-' : 'save'].join(','); }
function later() { return new Promise(function (r) { setTimeout(r, 10); }); }
async function lang(d) { VDLU.applyI18n(d); VDLU.applyI18n(d); await later(); R.push(show()); }   // the page applies it more than once
(async function () {
  var open; gate = new Promise(function (r) { open = r; });
  VDLU.mountUpdatesPanel(P); VDLU.applyI18n(VDLU_I18N_DE); open(); gate = null; await later(); R.push(show());
  await lang({});
  await lang(VDLU_I18N_DE); await lang({});
  console.log(R.join('\n'));
})();
JS
    expect_eq "$(node "$W/l.js" "$REPO/module/webroot/vdlu.js" "$REPO/module/webroot/vdlu-i18n/de.js" 2>&1)" "Nach Updates suchen,file:///f,any,5,on,-
Check for updates,file:///f,any,5,on,-
Nach Updates suchen,file:///f,any,5,on,-
Check for updates,file:///f,any,5,on,-"
}
# The boot run starts from service.sh, after zygote: a .so it stages is swapped at the next boot. No
# translation of the Updates panel says that everything is applied before zygote without another reboot.
t_vdlu_webui_boot_text() {
    grep -q 'vdlu/update.sh" boot' "$REPO/module/service.sh" || { fail "the boot run is not in service.sh"; return 1; }
    n=0
    for _f in "$REPO/module/webroot/vdlu.js" "$REPO/module/webroot/vdlu-i18n/"*.js; do
        _s=$(sed -n "s/.*onRebootSub: '\(.*\)',\$/\1/p" "$_f")
        expect_has "$_s" "<code>.so</code>" && expect_not "$_s" "zygote" || { fail "${_f##*/}: $_s"; return 1; }
        n=$((n + 1))
    done
    expect_eq "$n" 22
}
# F1: the engine's lock records the boot it was taken in: a lock left by a run killed at power-off is
# taken after the reboot even when its pid now belongs to a live process; in the same boot that lock
# keeps other runs out (busy).
t_vdlu_lock_from_earlier_boot() {
    [ -r /proc/sys/kernel/random/boot_id ] || return 77
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    mkdir "$VD/lock.d"; echo $$ > "$VD/lock.d/pid"; cat /proc/sys/kernel/random/boot_id > "$VD/lock.d/boot"
    vcheck
    expect_eq "$rc" 4 || { fail "same boot: $out"; return 1; }
    echo 00000000-0000-0000-0000-000000000000 > "$VD/lock.d/boot"
    vcheck
    expect_eq "$rc" 0 || fail "lock of an earlier boot not taken: $out"
}
# F2: with no current.json (a zip without baseline.json, or the file removed) the downgrade check
# still holds: the installed module.prop's versionCode is the floor, so an older signed manifest
# (a replayed feed) is refused and the tree is kept.
t_vdlu_downgrade_without_current() {
    vdlu_setup
    vdlu_tree "$W/v5" 5; (cd "$W/v5" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v3" 3; vfeed "$W/v3" "$W/feed" 3
    out=$(veng run 2>&1); rc=$?
    expect_has "$out" "(installed 5, feed 3); downgrade blocked" || return 1
    expect_eq "$(cat "$MD/a.txt")" "a 5"
}
# V13/G3: over an https source the engine fetches with the curl the zip ships in bin/<abi>/ (found on
# its own PATH, as the zip has no other): the stub there records each call and serves the local feed.
t_vdlu_engine_https_bundled_curl() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    mkdir -p "$MD/bin/x86_64"
    cat > "$MD/bin/x86_64/curl" <<EOF
#!/bin/sh
o=""; u=""; p=""
for a in "\$@"; do [ "\$p" = -o ] && o=\$a; p=\$a; u=\$a; done
echo "\$u" >> "$W/curl.log"
cp "$W/feed/\${u#https://feed.example.invalid/f/}" "\$o"
EOF
    chmod 755 "$MD/bin/x86_64/curl"
    printf '#!/bin/sh\necho "1.1.1.1 via 192.0.2.1 dev wlan0 src 192.0.2.5"\n' > "$STUB/ip"; chmod 755 "$STUB/ip"
    sed -i 's|^source=.*|source=https://feed.example.invalid/f|' "$VD/config"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_eq "$(head -n 1 "$W/curl.log")" https://feed.example.invalid/f/manifest.json || return 1
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# The curl a host module ships in bin/<abi> is used as it is: no download of tools at an update. Without it
# the page fetches one. Needs node.
t_vdlu_webui_no_tools_download() {
    node -e "" >/dev/null 2>&1 || return 77
    vdlu_js "$W/tc.js" '/^  function T(k)/p; /^  function q(s)/p; /^  var _abi = null;/p; /^  function curAbi() {/,/^  }/p; /^  function readConfigRaw() {/,/^  }/p;
        /^  function parseConfig(/,/^  }/p; /^  function readConfig() {/,/^  }/p; /^  function ensureToolchain() {/,/^  }/p; /^  function prepareToolchain() {/,/^  }/p'
    cat >> "$W/tc.js" <<'JS'
var cp = require('child_process'), BOOT = [];
C.moduleDir = process.argv[2]; C.vdluDir = process.argv[3];
function bootstrapTool(abi) { BOOT.push(abi); return Promise.resolve(true); }
ex = function (cmd) {
  if (/^getprop /.test(cmd)) return Promise.resolve('x86_64\n');
  if (/\/config'/.test(cmd)) return Promise.resolve('source=https://feed.example.invalid/f\n\n__VDLU_END__\n');
  return Promise.resolve(cp.execSync(cmd, { shell: '/bin/sh', env: { PATH: '/nonexistent' } }).toString());
};
ensureToolchain().then(function () { console.log(BOOT.length ? 'download' : 'none'); });
JS
    mkdir -p "$W/m/bin/x86_64" "$W/v"
    printf '#!/bin/sh\n' > "$W/m/bin/x86_64/curl"; chmod 755 "$W/m/bin/x86_64/curl"
    expect_eq "$(node "$W/tc.js" "$W/m" "$W/v")" none || return 1
    rm "$W/m/bin/x86_64/curl"
    expect_eq "$(node "$W/tc.js" "$W/m" "$W/v")" download
}
# V3 (takeover): two runs that both judged the same stale lock (here a pid-less lock older than a minute)
# stale must not both take it. Run B is held (stub stat, the external command of the age check; cat is
# a builtin in mksh) right after judging it; meanwhile run A takes the lock over (here: the lock now
# holds this live shell's pid, this boot). B then goes on: it must report busy and leave A's
# lock in place.
t_vdlu_lock_takeover_single_winner() {
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    _stat=$(command -v stat)
    cat > "$STUB/stat" <<EOF
#!/bin/sh
"$_stat" "\$@"; rc=\$?
case "\$3" in
  */lock.d) if [ ! -e "$W/held" ]; then : > "$W/held"; i=0; while [ ! -e "$W/go" ] && [ \$i -lt 300 ]; do sleep 0.1; i=\$((i+1)); done; fi ;;
esac
exit \$rc
EOF
    chmod 755 "$STUB/stat"
    mkdir "$VD/lock.d"; touch -t 202001010000 "$VD/lock.d"
    (vcheck; printf '%s\n' "$out" > "$W/b.out"; echo "$rc" > "$W/b.rc") &
    i=0; while [ ! -e "$W/held" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i+1)); done
    [ -e "$W/held" ] || { fail "run B never judged the lock"; return 1; }
    rm -rf "$VD/lock.d"; mkdir "$VD/lock.d"; echo $$ > "$VD/lock.d/pid"
    cat /proc/sys/kernel/random/boot_id > "$VD/lock.d/boot" 2>/dev/null
    : > "$W/go"; wait
    expect_eq "$(cat "$W/b.rc")" 4 || { fail "run B: $(cat "$W/b.out")"; return 1; }
    expect_eq "$(cat "$VD/lock.d/pid" 2>/dev/null)" "$$"
}
# V9: a reboot-class file (system/...) is staged by a run and swapped in by the next boot. When the
# swapped-in file fails its hash check (here a stub sha256sum answers wrong once for it), the boot
# restores the file it replaced and resets the entry, so the following boot stages and swaps it again
# instead of failing on the staged file that is already gone.
t_vdlu_failed_swap_restaged() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; mkdir -p "$W/v1/system/lib"; echo old > "$W/v1/system/lib/x.so"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; mkdir -p "$W/v2/system/lib"; echo new > "$W/v2/system/lib/x.so"; vfeed "$W/v2" "$W/feed" 2
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"state":"PENDING_REBOOT"' || return 1
    _sha=$(command -v sha256sum)
    cat > "$STUB/sha256sum" <<EOF
#!/bin/sh
if [ "\$1" = "$MD/system/lib/x.so" ] && [ -e "$W/corrupt" ]; then rm -f "$W/corrupt"; echo "0000000000000000000000000000000000000000000000000000000000000000  \$1"; exit 0; fi
exec "$_sha" "\$@"
EOF
    chmod 755 "$STUB/sha256sum"; : > "$W/corrupt"
    out=$(veng boot 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "failed swap: exit 0"; return 1; }
    expect_eq "$(cat "$MD/system/lib/x.so")" old || return 1
    out=$(veng boot 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "next boot: $out"; return 1; }
    expect_eq "$(cat "$MD/system/lib/x.so")" new || return 1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"'
}
# V9 offline: the boot after a failed swap re-stages from the blob cache with no network (an https
# source, no route): the reset entry needs no download, so it is not deferred.
t_vdlu_failed_swap_restaged_offline() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; mkdir -p "$W/v1/system/lib"; echo old > "$W/v1/system/lib/x.so"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; mkdir -p "$W/v2/system/lib"; echo new > "$W/v2/system/lib/x.so"; vfeed "$W/v2" "$W/feed" 2
    veng run >/dev/null 2>&1 || { fail "stage run"; return 1; }
    _sha=$(command -v sha256sum)
    cat > "$STUB/sha256sum" <<EOF
#!/bin/sh
if [ "\$1" = "$MD/system/lib/x.so" ] && [ -e "$W/corrupt" ]; then rm -f "$W/corrupt"; echo "0000000000000000000000000000000000000000000000000000000000000000  \$1"; exit 0; fi
exec "$_sha" "\$@"
EOF
    chmod 755 "$STUB/sha256sum"; : > "$W/corrupt"
    veng boot >/dev/null 2>&1 && { fail "failed swap: exit 0"; return 1; }
    sed -i 's|^source=.*|source=https://feed.example.invalid/f|' "$VD/config"
    printf '#!/bin/sh\nexit 0\n' > "$STUB/ip"; printf '#!/bin/sh\necho curl called >> "%s/curl"\nexit 7\n' "$W" > "$STUB/curl"
    chmod 755 "$STUB/ip" "$STUB/curl"
    out=$(veng boot 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "offline boot: $out"; return 1; }
    expect_eq "$(cat "$MD/system/lib/x.so")" new || return 1
    [ ! -e "$W/curl" ] || fail "a download was attempted"
}
# a boot that dies between moving a staged reboot-class file in and recording it (power loss) leaves
# the entry staged with no staged file: the next boot finds the file already in place and finishes,
# instead of failing on the missing staged file at every boot
t_vdlu_swap_interrupted_finishes() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; mkdir -p "$W/v1/system/lib"; echo old > "$W/v1/system/lib/x.so"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; mkdir -p "$W/v2/system/lib"; echo new > "$W/v2/system/lib/x.so"; vfeed "$W/v2" "$W/feed" 2
    veng run >/dev/null 2>&1 || { fail "stage run"; return 1; }
    mv -f "$VD/staged/system/lib/x.so.vdlu-new" "$MD/system/lib/x.so" || { fail "no staged file"; return 1; }
    out=$(veng boot 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "boot after interrupted swap: $out"; return 1; }
    expect_eq "$(cat "$MD/system/lib/x.so")" new || return 1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"'
}
# a run killed while it saves a new plan (power loss mid-copy) must not leave a target with a cut plan:
# the next run would install the target with the cut-off files never written
t_vdlu_plan_save_interrupted() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; mkdir -p "$W/v2/z"; echo added > "$W/v2/z/added.txt"; vfeed "$W/v2" "$W/feed" 2
    _cp=$(command -v cp)
    cat > "$STUB/cp" <<EOF
#!/bin/sh
for _d; do :; done
case "\$_d" in "$VD"/plan.tsv*) if [ -e "$W/crash" ]; then rm -f "$W/crash"; for _s; do [ "\$_s" = "\$_d" ] && break; _src=\$_s; done; head -n 1 "\$_src" > "\$_d"; kill -9 \$PPID; exit 1; fi ;; esac
exec "$_cp" "\$@"
EOF
    chmod 755 "$STUB/cp"; : > "$W/crash"
    veng run >/dev/null 2>&1
    [ ! -e "$W/crash" ] || { rm -f "$STUB/cp"; fail "plan save not reached"; return 1; }
    rm -f "$STUB/cp"
    veng run >/dev/null 2>&1; veng run >/dev/null 2>&1
    expect_eq "$(cat "$MD/z/added.txt" 2>/dev/null)" added || return 1
    expect_eq "$(cat "$MD/a.txt")" "a 2"
}
# a boot whose backup of the file a staged swap replaces fails (here its rollback dir is blocked) must
# not swap: a failed post-swap check would then delete the live file with nothing to restore
t_vdlu_swap_backup_failure_kept() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; mkdir -p "$W/v1/system/lib"; echo old > "$W/v1/system/lib/x.so"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; mkdir -p "$W/v2/system/lib"; echo new > "$W/v2/system/lib/x.so"; vfeed "$W/v2" "$W/feed" 2
    veng run >/dev/null 2>&1 || { fail "stage run"; return 1; }
    mkdir -p "$VD/rollback/2"; : > "$VD/rollback/2/system"
    _sha=$(command -v sha256sum)
    cat > "$STUB/sha256sum" <<EOF
#!/bin/sh
if [ "\$1" = "$MD/system/lib/x.so" ] && [ -e "$W/corrupt" ]; then rm -f "$W/corrupt"; echo "0000000000000000000000000000000000000000000000000000000000000000  \$1"; exit 0; fi
exec "$_sha" "\$@"
EOF
    chmod 755 "$STUB/sha256sum"; : > "$W/corrupt"
    veng boot >/dev/null 2>&1 && { fail "swap without backup: exit 0"; return 1; }
    expect_eq "$(cat "$MD/system/lib/x.so" 2>/dev/null)" old
}
# V3 (takeover leftover): a lock.take directory, left by a run of an older version that was killed inside
# its takeover, does not keep a stale lock from being taken over.
t_vdlu_lock_take_leftover_cleared() {
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    mkdir "$VD/lock.d" "$VD/lock.take"; sh -c 'echo $$ > "$1"' _ "$VD/lock.d/pid"; touch -t 202001010000 "$VD/lock.take"
    vcheck
    expect_eq "$rc" 0 || { fail "$out"; return 1; }
    [ ! -e "$VD/lock.d" ] || fail "lock kept after the run"
}
# A1: the lock age checks work with a find that has no -mmin (toybox find before Android 8): a pid-less
# lock made just now is busy and kept; one older than two minutes is taken over, and so is the lock of a
# dead pid.
t_vdlu_lock_age_without_find_mmin() {
    vdlu_setup
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    _find=$(command -v find)
    cat > "$STUB/find" <<EOF
#!/bin/sh
for a; do case "\$a" in -mmin) echo "find: Unknown option '-mmin'" >&2; exit 1 ;; esac; done
exec "$_find" "\$@"
EOF
    chmod 755 "$STUB/find"
    mkdir "$VD/lock.d"
    vcheck
    expect_eq "$rc" 4 || { fail "fresh pid-less lock: $out"; return 1; }
    [ -d "$VD/lock.d" ] || { fail "fresh lock removed"; return 1; }
    touch -t 202001010000 "$VD/lock.d"
    vcheck
    expect_eq "$rc" 0 || { fail "old pid-less lock: $out"; return 1; }
    mkdir "$VD/lock.d"; sh -c 'echo $$ > "$1"' _ "$VD/lock.d/pid"
    vcheck
    expect_eq "$rc" 0 || fail "lock of a dead pid: $out"
}
# A3: the blob cache does not grow with every update: a DONE transaction leaves blobs/ empty (an older
# blob and a partial download included); a transaction waiting for the reboot keeps its blobs until
# the boot run finishes it.
t_vdlu_blobs_cleared_when_done() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2
    mkdir -p "$VD/blobs"; _o=0000000000000000000000000000000000000000000000000000000000000000
    echo old > "$VD/blobs/$_o"; echo part > "$VD/blobs/$_o.part"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "run v2: $out"; return 1; }
    expect_eq "$(cat "$MD/a.txt")" "a 2" || return 1
    expect_eq "$(ls -A "$VD/blobs" | tr '\n' ' ')" "" || return 1
    vdlu_tree "$W/v3" 3; echo "rule 3" > "$W/v3/x.rule"; rm -rf "$W/feed"; vfeed "$W/v3" "$W/feed" 3
    _h=$(sha256sum "$W/v3/x.rule" | cut -d' ' -f1)
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "run v3: $out"; return 1; }
    expect_has "$(cat "$VD/journal.json")" '"state":"PENDING_REBOOT"' || return 1
    [ -f "$VD/blobs/$_h" ] || { fail "pending transaction lost its blob"; return 1; }
    out=$(veng boot 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "boot: $out"; return 1; }
    expect_eq "$(cat "$MD/x.rule")" "rule 3" || return 1
    expect_eq "$(ls -A "$VD/blobs" | tr '\n' ' ')" ""
}
# B2: scripts/build-bundles.sh names openssh-portable's release tag as the project spells it
# (V_<major>_<minor>_P<n>), so the GitHub fallback archive URL (and its pin) can be used.
t_build_openssh_tag() {
    sed -n '/^OPENSSH_TAG=/p' "$REPO/scripts/build-bundles.sh" > "$W/tag.sh"
    [ -s "$W/tag.sh" ] || { fail "OPENSSH_TAG not found"; return 1; }
    expect_eq "$(OPENSSH_VERSION=9.9p2; . "$W/tag.sh"; echo "$OPENSSH_TAG")" V_9_9_P2 || return 1
    expect_eq "$(OPENSSH_VERSION=10.0p1; . "$W/tag.sh"; echo "$OPENSSH_TAG")" V_10_0_P1
}
# B3: scripts/build-bundles.sh patch_openssh() stops when one of its source fixes matched nothing
# (perl -pi exits 0 then), instead of building an sftp-server without it. Needs perl.
t_build_openssh_patch_checked() {
    command -v perl >/dev/null 2>&1 || return 77
    sed -n '/^patch_openssh() {/,/^}/p' "$REPO/scripts/build-bundles.sh" > "$W/po.sh"
    [ -s "$W/po.sh" ] || { fail "patch_openssh() not found"; return 1; }
    mkdir -p "$W/o/openbsd-compat"
    printf 'static void (* volatile ssh_bzero)(void *, size_t) = bzero;\n' > "$W/o/openbsd-compat/explicit_bzero.c"
    printf 'LIBOBJ= xcrypt.o getrrsetbyname.o other.o\n' > "$W/o/openbsd-compat/Makefile.in"
    printf '\tcopy->pw_gecos = xstrdup(pw->pw_gecos);\n' > "$W/o/misc.c"
    ( . "$W/po.sh"; patch_openssh "$W/o" ) 2>"$W/err" || { fail "matching tree refused: $(cat "$W/err")"; return 1; }
    expect_has "$(cat "$W/o/misc.c")" 'pw->pw_gecos == NULL' || return 1
    printf '\tcopy->pw_gecos = xstrdup_or_empty(pw->pw_gecos);\n' > "$W/o/misc.c"
    ( . "$W/po.sh"; patch_openssh "$W/o" ) 2>"$W/err" && { fail "unmatched pw_gecos fix passed"; return 1; }
    expect_has "$(cat "$W/err")" "pw_gecos fix did not apply"
}
# F12: scripts/build-bundles.sh fetch() must not reuse a partial download as a cached tarball
t_build_fetch_partial() {
    sed -n '/^fetch() {/,/^}/p' "$REPO/scripts/build-bundles.sh" > "$W/fetch.sh"
    [ -s "$W/fetch.sh" ] || { fail "fetch() not found"; return 1; }
    printf '#!/bin/sh\nwhile [ "$#" -gt 1 ]; do [ "$1" = -o ] && o=$2; shift; done\nprintf partial > "$o"; exit 18\n' > "$STUB/curl"
    chmod 755 "$STUB/curl"
    _h=$(printf complete | sha256sum | cut -d' ' -f1)
    ( . "$W/fetch.sh"; fetch https://example.invalid/a.tar.gz "$W/a.tar.gz" "$_h" ) && { fail "failed download reported ok"; return 1; }
    printf '#!/bin/sh\nwhile [ "$#" -gt 1 ]; do [ "$1" = -o ] && o=$2; shift; done\nprintf complete > "$o"\n' > "$STUB/curl"
    ( . "$W/fetch.sh"; fetch https://example.invalid/a.tar.gz "$W/a.tar.gz" "$_h" ) || { fail "retry failed"; return 1; }
    expect_eq "$(cat "$W/a.tar.gz")" complete
}
# build-bundles.sh fetch() refuses a tarball whose sha256 is not the pinned one, whether just
# downloaded or already cached, and leaves no file behind; the pinned bytes pass. Made-up bytes.
t_build_fetch_pinned() {
    sed -n '/^fetch() {/,/^}/p' "$REPO/scripts/build-bundles.sh" > "$W/fetch.sh"
    [ -s "$W/fetch.sh" ] || { fail "fetch() not found"; return 1; }
    _h=$(printf 'genuine tarball' | sha256sum | cut -d' ' -f1)
    printf '#!/bin/sh\nwhile [ "$#" -gt 1 ]; do [ "$1" = -o ] && o=$2; shift; done\nprintf "tampered tarball" > "$o"\n' > "$STUB/curl"
    chmod 755 "$STUB/curl"
    ( . "$W/fetch.sh"; fetch https://example.invalid/b.tar.gz "$W/b.tar.gz" "$_h" ) 2>/dev/null && { fail "tampered download accepted"; return 1; }
    [ -e "$W/b.tar.gz" ] || [ -e "$W/b.tar.gz.part" ] && { fail "tampered file left behind"; return 1; }
    printf 'tampered tarball' > "$W/b.tar.gz"
    ( . "$W/fetch.sh"; fetch https://example.invalid/b.tar.gz "$W/b.tar.gz" "$_h" ) 2>/dev/null && { fail "tampered cached copy accepted"; return 1; }
    printf '#!/bin/sh\nwhile [ "$#" -gt 1 ]; do [ "$1" = -o ] && o=$2; shift; done\nprintf "genuine tarball" > "$o"\n' > "$STUB/curl"
    ( . "$W/fetch.sh"; fetch https://example.invalid/b.tar.gz "$W/b.tar.gz" "$_h" ) || { fail "pinned bytes refused"; return 1; }
    expect_eq "$(cat "$W/b.tar.gz")" "genuine tarball" || return 1
    # one cached file, two accepted pins (the OpenSSH release tarball or its fallback archive): a
    # cached copy matching the second pin is reused without a download
    printf '#!/bin/sh\nexit 22\n' > "$STUB/curl"
    _h2=$(printf 'fallback archive' | sha256sum | cut -d' ' -f1); printf 'fallback archive' > "$W/c.tar.gz"
    ( . "$W/fetch.sh"; fetch https://example.invalid/c.tar.gz "$W/c.tar.gz" "$_h" "$_h2" ) || { fail "cached copy with the second pin refused"; return 1; }
    expect_eq "$(cat "$W/c.tar.gz")" "fallback archive" || return 1
    # sha256sum unavailable (fails with no output): the fetch fails and the cached copy is kept
    printf '#!/bin/sh\nexit 1\n' > "$STUB/sha256sum"; chmod 755 "$STUB/sha256sum"
    ( . "$W/fetch.sh"; fetch https://example.invalid/c.tar.gz "$W/c.tar.gz" "$_h" "$_h2" ) 2>/dev/null && { fail "fetch without sha256sum exited 0"; return 1; }
    [ -f "$W/c.tar.gz" ] || fail "cached copy deleted when it could not be hashed"
}

# F32: module-ci.sh release: cleanup() deletes only a release the forge still reports as a
# draft. Real: log/die/jget/api/cleanup and the publish statements (REQ= .. PUBLISHED=1), cut
# from .forgejo/module-ci.sh by sed ranges; stubbed: curl (fake forge at https://forge.invalid).
# Needs bash and python3 like the script itself (else SKIP).
t_release_cleanup_keeps_published() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    ci="$REPO/.forgejo/module-ci.sh"
    {
        echo 'set -euo pipefail'
        echo 'API=https://forge.invalid/api/v1/repos/example/mod RELEASE_ID=7 PUBLISHED=0 SRC_SHA=0123456789abcdef0123456789abcdef01234567'
        echo 'DRAFT_REQUESTED=0 TAG=v9.9-ci7 REQ={} CHECKED=0 VC=1 UPDATE_URL=https://forge.invalid/u UPDATE_JSON_PATH=u.json REL=/nonexistent'
        echo 'AUTH_DIR=$(mktemp -d) AUTH_H=$AUTH_DIR/header; : > "$AUTH_H"'
        sed -n '/^log() {/p; /^die() {/p; /^jget() {/,/^print(d)/p; /^api() {/,/^}/p; /^cleanup() {/,/^}/p' "$ci"
        echo 'trap cleanup EXIT'
        echo 'if [ "$1" = create ]; then RELEASE_ID=""'
        sed -n '/^DRAFT_REQUESTED=1$/,/^RELEASE_ID="\$(api POST \/releases /p' "$ci"
        echo 'elif [ "$1" = publish ]; then'
        sed -n '/^REQ="\$(python3 -I -c .import json,sys;print(json.dumps({"draft":False/,/^PUBLISHED=1$/p' "$ci"
        echo 'else die "upload failed"; fi'
    } > "$W/rel.sh"
    grep -q '^PUBLISHED=1$' "$W/rel.sh" && grep -q '^cleanup() {' "$W/rel.sh" || { fail "statements not found in module-ci.sh"; return 1; }
    # fake curl: logs "METHOD URL"; POST exits $POST_RC, PATCH $PATCH_RC; GET of the release answers draft=$DRAFT or fails (DRAFT=fail)
    cat > "$STUB/curl" <<EOF
#!/bin/sh
m=GET; for a in "\$@"; do [ "\$p" = -X ] && m=\$a; p=\$a; u=\$a; done
echo "\$m \$u" >> "$W/calls"
case "\$m" in
  POST) exit "\${POST_RC:-0}" ;;
  PATCH) exit "\${PATCH_RC:-0}" ;;
  GET) [ "\$DRAFT" = fail ] && exit 22; printf '{"id": 7, "draft": %s}' "\$DRAFT" ;;
esac
EOF
    chmod 755 "$STUB/curl"
    # (a) PATCH fails after the forge applied it (release now published): the run reads the
    # state back and goes on as published, no DELETE
    : > "$W/calls"; PATCH_RC=28 DRAFT=false TMPDIR=$W bash "$W/rel.sh" publish 2>"$W/err"; rc=$?
    expect_eq "$rc" 0 || { fail "(a) $(cat "$W/err")"; return 1; }
    grep -q '^PATCH ' "$W/calls" || { fail "(a) no PATCH sent"; return 1; }
    grep -q '^GET .*/releases/7$' "$W/calls" || { fail "(a) state not read back"; return 1; }
    grep -q '^DELETE ' "$W/calls" && { fail "(a) published release deleted"; return 1; }
    # (b) failure before publish, release still a draft: DELETE issued
    : > "$W/calls"; DRAFT=true TMPDIR=$W bash "$W/rel.sh" upload 2>"$W/err"; rc=$?
    [ "$rc" != 0 ] || { fail "(b) exit 0"; return 1; }
    grep -qx 'DELETE https://forge.invalid/api/v1/repos/example/mod/releases/7' "$W/calls" || { fail "(b) draft not deleted"; return 1; }
    # (c) PATCH fails and the state cannot be read: no DELETE, the id is logged for a manual check
    : > "$W/calls"; PATCH_RC=28 DRAFT=fail TMPDIR=$W bash "$W/rel.sh" publish 2>"$W/err"; rc=$?
    [ "$rc" != 0 ] || { fail "(c) exit 0"; return 1; }
    grep -q '^DELETE ' "$W/calls" && { fail "(c) release deleted with unknown state"; return 1; }
    grep -q 'release 7' "$W/err" || { fail "(c) release id not logged"; return 1; }
    # (d) PATCH succeeds: nothing deleted, exit 0
    : > "$W/calls"; DRAFT=false TMPDIR=$W bash "$W/rel.sh" publish 2>"$W/err"; rc=$?
    expect_eq "$rc" 0 || return 1
    grep -q '^DELETE ' "$W/calls" && { fail "(d) deleted after a good publish"; return 1; }
    # (e) the draft request failed or its reply was lost: no id to delete by, the tag is logged
    : > "$W/calls"; POST_RC=28 DRAFT=true TMPDIR=$W bash "$W/rel.sh" create 2>"$W/err"; rc=$?
    [ "$rc" != 0 ] || { fail "(e) exit 0"; return 1; }
    grep -q '^POST ' "$W/calls" || { fail "(e) no POST sent"; return 1; }
    grep -q '^DELETE ' "$W/calls" && { fail "(e) DELETE without a release id"; return 1; }
    grep -q 'unbound variable' "$W/err" && { fail "(e) unbound variable"; return 1; }
    grep -q 'the draft request for v9.9-ci7 failed or its reply was lost' "$W/err" || { fail "(e) tag not logged"; return 1; }
    return 0
}

# module-ci.sh release, end to end and offline: the real build() zip, a local bare repo as the
# forge's git side (file://) and a curl stub as its API, the asset store, the anonymous download
# and the raw update.json. Nothing is fetched from upstream (the source sha is the base sha).
# release_run <name>: runs the release step in $W/<name>; env knobs for the stub: PATCH_RC (exit
# of the publish PATCH after the forge applied it), ANON_OK_AT / POLL_OK_AT (attempt that first
# succeeds), REJECT_PUSH=1 (the forge refuses pushes once seeded), SEED_UPDATE_JSON (the
# .forgejo/update.json main holds at the base commit), SEED_DIR (more files for that commit),
# MAIN_AHEAD (files of a later commit on main, after the base), LATEST_BODY (body of the newest
# published release the forge lists; none when unset),
# RUN_NO (run number, 7), VKEY (the PEM file given as VDLU_SIGN_KEY, default the throwaway
# test-2026 key; "none" = no secret), HEAD_PENDING=1 (head -c goes on writing after the first
# line), PUSH_RACE (the release's first push to main: "foreign" = a commit lands on main just before
# it, "lost" = it lands but its reply is lost). The base commit holds the conf, .forgejo/vdlu/ and
# module/vdlu/vdlu-verify of the build.
# Sets RR (rc), RD (run dir).
release_setup() {
    for _t in bash python3 git zip unzip openssl gzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    vkey test-2026 || { fail "openssl ed25519 keygen"; return 1; }
    VDLU_TEST_KEY=test-2026 build_zip "$W/out" || return 1
    RTOKEN=tok-example-not-a-secret-1234 ATOKEN=auto-example-not-a-secret-5678   # ATOKEN: the forge's automatic token
    # what the release computes from module.prop and the conf (run number 7), as module-ci.sh does
    _c=$REPO/.forgejo/module-ci.conf
    RVC=$(( $(sed -n 's/^versionCode=//p' "$REPO/module/module.prop") + $(sed -n 's/^VERSION_CODE_OFFSET=//p' "$_c") ))
    RTAG=$(sed -n 's/^version=//p' "$REPO/module/module.prop" | sed -E 's/-(fork|ci)[0-9]+$//')-ci7
    case "$RTAG" in v*) ;; *) RTAG=v$RTAG ;; esac
    RZIP=$(sed -n 's/^ZIP_PREFIX=//p' "$_c")-$RTAG.zip
}
release_run() {
    RD=$W/$1; F=$RD/forge-state
    mkdir -p "$RD/forge/owner" "$RD/seed/.forgejo" "$RD/work/.ci-out" "$RD/job" "$RD/bin" "$RD/tmp" "$F"
    git init -q --bare "$RD/forge/owner/repo.git" && git init -q "$RD/seed" || { fail "fixture repos"; return 1; }
    mkdir -p "$RD/seed/module/vdlu"; cp -R "$W/src/.forgejo/module-ci.conf" "$W/src/.forgejo/vdlu" "$RD/seed/.forgejo/"
    cp "$W/src/module/vdlu/vdlu-verify" "$RD/seed/module/vdlu/"; echo "# changes" > "$RD/seed/CHANGELOG.md"
    [ -z "${SEED_DIR:-}" ] || cp -R "$SEED_DIR/." "$RD/seed/"
    [ -z "${SEED_UPDATE_JSON:-}" ] || printf '%s\n' "$SEED_UPDATE_JSON" > "$RD/seed/.forgejo/update.json"
    (cd "$RD/seed" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm seed \
        && git push -q "$RD/forge/owner/repo.git" HEAD:refs/heads/main) || { fail "fixture push"; return 1; }
    _base=$(git -C "$RD/seed" rev-parse HEAD)
    if [ -n "${MAIN_AHEAD:-}" ]; then   # main moved on after the dispatched (base) commit
        cp -R "$MAIN_AHEAD/." "$RD/seed/"
        (cd "$RD/seed" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm ahead \
            && git push -q "$RD/forge/owner/repo.git" HEAD:refs/heads/main) || { fail "fixture push (ahead)"; return 1; }
    fi
    [ "${REJECT_PUSH:-0}" = 1 ] && printf '#!/bin/sh\nexit 1\n' > "$RD/forge/owner/repo.git/hooks/pre-receive" \
        && chmod 755 "$RD/forge/owner/repo.git/hooks/pre-receive"
    cp "$W/out/module.zip" "$RD/work/.ci-out/module.zip"
    echo "fork main" > "$RD/work/.ci-out/desc"
    echo true > "$F/draft"
    cat > "$RD/bin/curl" <<EOF
#!/bin/sh
printf '%s\\n' "\$*" >> "$F/argv"
m=GET o="" att="" w="" mt=0 rt=0; prev=""
for a in "\$@"; do
    case "\$prev" in -X) m=\$a ;; -o) o=\$a ;; -w) w=\$a ;; --max-time) mt=\$a ;; --retry) rt=\$a ;; -F) att=\${a#attachment=@} ;; esac
    prev=\$a; u=\$a
done
echo "\$m \$u \$mt \$rt" >> "$F/calls"
env | grep -qF -e "$RTOKEN" -e "$ATOKEN" && echo curl >> "$F/envleak"
case "\$u" in
  */releases\\?*)
    if [ -n "\${LATEST_BODY:-}" ]; then python3 -I -c 'import json, os; print(json.dumps([{"id": 3, "tag_name": "v0-ci3", "draft": False, "body": os.environ["LATEST_BODY"]}]))'
    else printf '[]'; fi ;;
  */releases/tags/*|*/tags/*)
    if [ -n "\$w" ]; then printf 404; else printf '{"commit": {"sha": "$_base"}}'; fi ;;
  */releases) printf '{"id": 7}' ;;
  */releases/7/assets\\?name=*) cp "\$att" "$F/asset.zip"; printf '{"id": 9}' ;;
  */releases/7/assets/9) printf '{"browser_download_url": "https://forge.invalid/attachments/9"}' ;;
  https://forge.invalid/attachments/9) cp "$F/asset.zip" "\$o" ;;
  */releases/7)
    case "\$m" in
      PATCH) echo false > "$F/draft"; printf '{}'; exit "\${PATCH_RC:-0}" ;;
      DELETE) echo deleted > "$F/draft" ;;
      *) printf '{"id": 7, "draft": %s}' "\$(cat "$F/draft")" ;;
    esac ;;
  */releases/download/*)
    echo x >> "$F/anon"; [ "\$(wc -l < "$F/anon")" -ge "\${ANON_OK_AT:-1}" ] || exit 22
    cp "$F/asset.zip" "\$o" ;;
  */raw/branch/main/*)
    echo x >> "$F/poll"; [ "\$(wc -l < "$F/poll")" -ge "\${POLL_OK_AT:-1}" ] || { printf '{"versionCode": 1}'; exit 0; }
    git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json ;;
  *) echo "stub curl: unexpected \$u" >&2; exit 2 ;;
esac
EOF
    printf '#!/bin/sh\necho "sleep $*" >> "%s/sleeps"\n' "$F" > "$RD/bin/sleep"
    # setpriv records its argv and runs the command as this user (a kill is recorded, never run);
    # chown does nothing (the test user cannot give files away)
    cat > "$RD/bin/setpriv" <<EOF
#!/bin/sh
printf '%s\\n' "\$*" >> "$F/setpriv"
case " \$* " in *" kill "*) exit 0 ;; esac
while [ \$# -gt 0 ]; do case "\$1" in --*) shift ;; *) break ;; esac; done
exec "\$@"
EOF
    printf '#!/bin/sh\nexit 0\n' > "$RD/bin/chown"
    chmod 755 "$RD/bin/curl" "$RD/bin/sleep" "$RD/bin/setpriv" "$RD/bin/chown"
    # the tools the step runs record (in envleak) a token value in their environment; git's header
    # variable is how git_auth() gives git the release token
    for _t in git python3 openssl unzip; do
        printf '#!/bin/sh\nenv | grep -v "^GIT_CONFIG_VALUE_[0-9]*=" | grep -qF -e "%s" -e "%s" && echo %s >> "%s/envleak"\nexec "%s" "$@"\n' \
            "$RTOKEN" "$ATOKEN" "$_t" "$F" "$(command -v "$_t")" > "$RD/bin/$_t"
        chmod 755 "$RD/bin/$_t"
    done
    if [ -n "${PUSH_RACE:-}" ]; then
        _rg=$(command -v git)
        cat > "$RD/bin/git" <<EOF
#!/bin/sh
env | grep -v "^GIT_CONFIG_VALUE_[0-9]*=" | grep -qF -e "$RTOKEN" -e "$ATOKEN" && echo git >> "$F/envleak"
case " \$* " in *" push "*) [ -e "$F/raced" ] || {
    : > "$F/raced"
    if [ "$PUSH_RACE" = lost ]; then "$_rg" "\$@" || exit \$?; echo "stub git: push reply lost" >&2; exit 1; fi
    ( "$_rg" clone -q --branch main "$RD/forge/owner/repo.git" "$F/race" && cd "$F/race" && echo foreign > race.txt && "$_rg" add race.txt \\
      && "$_rg" -c user.name=t -c user.email=t@example.invalid commit -qm foreign && "$_rg" push -q origin HEAD:refs/heads/main ) >/dev/null 2>&1 || exit 3
} ;; esac
exec "$_rg" "\$@"
EOF
        chmod 755 "$RD/bin/git"
    fi
    if [ "${HEAD_PENDING:-0}" = 1 ]; then   # a writer still busy when a reader that stops at line 1 has gone
        cat > "$RD/bin/head" <<EOF
#!/bin/sh
[ "\$1" = -c ] || exec $(command -v head) "\$@"
# vdlu-verify measures the manifest with head -c: that call gets the real one
case "\$3" in */manifest.json) exec $(command -v head) "\$@" ;; esac
dd if="\$3" bs="\$2" count=1 2>/dev/null
exec awk 'BEGIN { s = sprintf("%1024s", ""); for (i = 0; i < 1024; i++) print s }'
EOF
        chmod 755 "$RD/bin/head"
    fi
    RR=0 _vk=${VKEY:-$W/keys/test-2026.pem}
    (if [ "$_vk" != none ]; then VDLU_SIGN_KEY=$(cat "$_vk"); export VDLU_SIGN_KEY; fi
     cd "$RD/job" && env PATH="$RD/bin:$PATH" TMPDIR="$RD/tmp" SERVER_URL="file://$RD/forge" REPOSITORY=owner/repo \
        BASE_SHA="$_base" RUN_NUMBER="${RUN_NO:-7}" RELEASE_TOKEN="$RTOKEN" FORGEJO_TOKEN="$ATOKEN" GITHUB_TOKEN="$ATOKEN" \
        bash "$REPO/.forgejo/module-ci.sh" release "$RD/work") \
        > "$RD/out.log" 2>&1 || RR=$?
    return 0
}
# F34: release mode end to end; its worst-case curl time (every bound x attempts, both
# polling loops at five attempts, plus one more read for a lost publish reply) stays within
# half the job's timeout-minutes, leaving the rest for the clone, the build and git transfers.
# Also: the released zip passes the flash gate and names this forge's update.json, its feed is one the
# engine of the live release (8) takes, and the token is in no argv and no output.
t_release_end_to_end() {
    release_setup || return $?
    ANON_OK_AT=5 POLL_OK_AT=5 release_run ok || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    u=$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)
    expect_has "$u" "\"versionCode\": $RVC" || return 1
    expect_has "$u" "\"zipUrl\": \"file://$RD/forge/owner/repo/releases/download/$RTAG/$RZIP\"" || return 1
    mkdir -p "$W/flashed"; (cd "$W/flashed" && unzip -q "$F/asset.zip") || { fail "asset unzip"; return 1; }
    expect_eq "$(sed -n 's/^versionCode=//p' "$W/flashed/module.prop")" "$RVC" || return 1
    # the managers' update check of the released zip goes to this forge's update.json, nowhere else
    expect_eq "$(sed -n 's/^updateJson=//p' "$W/flashed/module.prop")" "file://$RD/forge/owner/repo/raw/branch/main/.forgejo/update.json" || return 1
    out=$(gate_out "$W/flashed"); rc=$?
    expect_eq "$rc" 0 || { fail "released zip fails the flash gate: $out"; return 1; }
    grep -qF "$RTOKEN" "$F/argv" "$RD/out.log" && { fail "token in argv or output"; return 1; }
    sed -n 2p "$W/keys/test-2026.pem" > "$W/keyline"
    grep -qF -f "$W/keyline" "$F/argv" "$RD/out.log" && { fail "signing key in argv or output"; return 1; }
    [ -z "$(ls -A "$RD/tmp")" ] || { fail "temp files left (token/key dir): $(ls -A "$RD/tmp" | tr '\n' ' ')"; return 1; }
    # the VDLU feed lands in the same commit as update.json, signed for this versionCode, and is the
    # zip's vdlu/baseline.json
    _g="git --git-dir=$RD/forge/owner/repo.git"
    expect_eq "$($_g show --format= --name-only main | grep -c -e '^.forgejo/update.json$' -e '^.forgejo/vdlu-feed/manifest.json$')" 2 || return 1
    $_g show main:.forgejo/vdlu-feed/manifest.json > "$W/m.json"
    expect_has "$(cat "$W/m.json")" "\"version\":$RVC," || return 1
    expect_has "$(cat "$W/m.json")" '"key_id":"test-2026"' || return 1
    cmp -s "$W/m.json" "$W/flashed/vdlu/baseline.json" || { fail "baseline.json is not the feed's manifest"; return 1; }
    # what the engines on devices check before using a feed (validate_meta): engine 8 (the live
    # release's) and engine 9 both take schema 1, engine_min <= their version, channel stable, the
    # module id, and an integer version not below the installed module.prop versionCode
    python3 -I - "$W/m.json" "$RVC" > "$W/py" 2>&1 <<'PY' || { fail "manifest not usable by engine 8: $(cat "$W/py")"; return 1; }
import json, sys
m = json.load(open(sys.argv[1]))
bad = [k for k, ok in (("schema", m.get("schema") == 1), ("engine_min", type(m.get("engine_min")) is int and m["engine_min"] <= 8),
       ("channel", m.get("channel") == "stable"), ("module", m.get("module") == "vddropbear"),
       ("version", type(m.get("version")) is int and m["version"] == int(sys.argv[2]))) if not ok]
sys.exit("bad: " + " ".join(bad)) if bad else None
PY
    expect_eq "$(cat "$W/flashed/vdlu/baseline.json.sha256")" "$(cd "$W/flashed/vdlu" && sha256sum baseline.json)" || return 1
    tm=$(sed -n 's/^ *timeout-minutes: *\([0-9]*\).*/\1/p' "$REPO/.forgejo/workflows/module-release.yml")
    worst=$(awk -v s="$(cat "$F/sleeps" 2>/dev/null | awk '{t+=$2} END {print t+0}')" '
        { b = $3 * ($4 + 1) + ($4 > 0 ? 7 : 0); t += b; if ($1 == "GET" && $4 > 0 && b > g) g = b }
        END { print t + g + s }' "$F/calls")
    [ "$worst" -le $((tm * 60 / 2)) ] || { fail "worst-case curl time ${worst}s > half of timeout-minutes $tm"; return 1; }
}
# C2: the forge publishes the release but the reply to the publish PATCH is lost: the run reads
# the release back, sees it published, and still commits update.json
t_release_publish_reply_lost() {
    release_setup || return $?
    PATCH_RC=28 release_run lost || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    grep -q '^DELETE ' "$F/calls" && { fail "published release deleted"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $RVC"
}
# F35: a failure after the release is published names the tag and the exact recovery: the
# update.json to commit once the release passed its checks, else delete the release and its tag
t_release_failure_after_publish() {
    release_setup || return $?
    REJECT_PUSH=1 release_run push || return 1
    [ "$RR" != 0 ] || { fail "(push) exit 0"; return 1; }
    o=$(cat "$RD/out.log")
    expect_has "$o" "failure after publishing $RTAG" || return 1
    expect_has "$o" "commit .forgejo/update.json on main with the content below" || return 1
    expect_has "$o" "the VDLU feed .forgejo/vdlu-feed on main still serves the previous release" || return 1
    expect_has "$o" "\"versionCode\": $RVC," || return 1
    expect_has "$o" "\"zipUrl\": \"file://$RD/forge/owner/repo/releases/download/$RTAG/$RZIP\"" || return 1
    [ -z "$(ls -A "$RD/tmp")" ] || { fail "(push) temp files left (token/key dir)"; return 1; }
    ANON_OK_AT=9 release_run anon || return 1
    [ "$RR" != 0 ] || { fail "(anon) exit 0"; return 1; }
    o=$(cat "$RD/out.log")
    expect_has "$o" "the published release failed the check above: delete release $RTAG and tag $RTAG" || return 1
    expect_not "$o" "content below"
}
# main moves while the release runs: a commit that lands between the release's fetch of main and its
# push makes the push a non-fast-forward; the release fetches main again and commits update.json on
# the new tip, keeping the other commit. A push that landed but whose reply was lost is not redone.
t_release_update_push_race() {
    release_setup || return $?
    _g="git --git-dir=$W/foreign/forge/owner/repo.git"
    PUSH_RACE=foreign release_run foreign || return 1
    expect_eq "$RR" 0 || { fail "(foreign) $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$($_g show main:.forgejo/update.json)" "\"versionCode\": $RVC" || return 1
    expect_eq "$($_g show main:race.txt)" foreign || return 1
    expect_eq "$($_g log -1 --format=%s main~1)" foreign || return 1
    _g="git --git-dir=$W/lost/forge/owner/repo.git"
    PUSH_RACE=lost release_run lost || return 1
    expect_eq "$RR" 0 || { fail "(lost) $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$($_g show main:.forgejo/update.json)" "\"versionCode\": $RVC" || return 1
    expect_eq "$($_g log --format=%s main | grep -c '^update.json: ')" 1
}

# G6: the release's versionCode is above the one main's update.json published at the base commit:
# with that at the built versionCode + offset (a rerun of the same upstream version) it is one more;
# without it, the built + offset; an update.json whose versionCode is not an integer, or that is
# not JSON, stops the run before anything is published.
t_release_version_code_above_published() {
    release_setup || return $?
    SEED_UPDATE_JSON="{\"version\": \"v0-ci1\", \"versionCode\": $RVC}" release_run same || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $((RVC + 1))," || return 1
    expect_eq "$(unzip -p "$F/asset.zip" module.prop | sed -n 's/^versionCode=//p')" "$((RVC + 1))" || return 1
    SEED_UPDATE_JSON='{"version": "v0-ci1", "versionCode": 1}' release_run low || return 1
    expect_eq "$RR" 0 || { fail "(low) rc $RR: $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $RVC," || return 1
    _n=0
    for _j in '{"versionCode": "10018"}' '{"versionCode": 10018.0}' '{"versionCode": true}' 'versionCode=10018'; do
        _n=$((_n + 1)); SEED_UPDATE_JSON=$_j release_run "bad$_n" || return 1
        [ "$RR" != 0 ] || { fail "[$_j] exit 0"; return 1; }
        grep -q 'has no integer versionCode' "$RD/out.log" || { fail "[$_j] rc $RR: $(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
        grep -q '^POST ' "$F/calls" 2>/dev/null && { fail "[$_j] a release was created"; return 1; }
    done
    return 0
}
# R1 (tip): the versionCode floor and the feed's --prev come from main's tip, not the dispatched commit:
# main moved on after it (another release committed a newer update.json and feed).
t_release_floor_from_main_tip() {
    release_setup || return $?
    mkdir -p "$W/ahead/.forgejo/vdlu-feed"
    printf '{"version": "v0-ci2", "versionCode": %s}\n' "$((RVC + 5))" > "$W/ahead/.forgejo/update.json"
    printf '{"files":[{"path":"common/gone-at-tip.txt","sha256":"%064d"}],"delete":["old/carried.txt"]}\n' 0 > "$W/ahead/.forgejo/vdlu-feed/manifest.json"
    MAIN_AHEAD=$W/ahead release_run tip || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $((RVC + 6))," || return 1
    _d=$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/vdlu-feed/manifest.json | sed -n 's/.*"delete":\[\([^]]*\)\].*/\1/p')
    expect_eq "$_d" '"common/gone-at-tip.txt","old/carried.txt"'
}
# R1 (forge): the newest published release counts for the floor too (it was published but its
# update.json commit failed, so main does not name it); a newest release whose body has no
# "versionCode N" line stops the run before anything is created.
t_release_floor_from_published_release() {
    release_setup || return $?
    LATEST_BODY=$(printf 'Built by module-release #3.\nversionCode %s\nsha256 x' "$((RVC + 3))") release_run pub || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $((RVC + 4))," || return 1
    LATEST_BODY='a release made by hand' release_run nobody || return 1
    [ "$RR" != 0 ] || { fail "unreadable newest release: exit 0"; return 1; }
    grep -q 'versionCode' "$RD/out.log" || { fail "(nobody) rc $RR: $(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    grep -q '^POST ' "$F/calls" 2>/dev/null && { fail "a release was created"; return 1; }
    return 0
}
# The release reads the build's desc (head -c 200) through a reader that drains the pipe: a reader that
# exits after line 1 can leave head writing into a closed pipe, and under pipefail its SIGPIPE ended the
# release with status 141 and no error line (the coreutils of the CI image hit it at random). The head
# stub here goes on writing after the first line, so such a reader fails every time.
t_release_desc_read_whole() {
    release_setup || return $?
    HEAD_PENDING=1 release_run desc || return 1
    expect_eq "$RR" 0 || { fail "rc $RR: $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"versionCode\": $RVC," || return 1
    grep -qF '(fork main).' "$F/argv" || { fail "release body lacks the build's desc"; return 1; }
}
# module.prop in the zip is build-user data: one with many lines for a key (here 40000 more version=
# lines after the real one) is read by its first line, not ended by the SIGPIPE of a reader that quit
# early (status 141 and no error line under pipefail); the release takes the first value and goes on
t_release_prop_many_lines() {
    BUILD_EDIT='awk '"'"'BEGIN { for (i = 0; i < 40000; i++) print "version=v0-dup" }'"'"' >> module.prop' release_setup || return $?
    release_run prop || return 1
    expect_eq "$RR" 0 || { fail "rc $RR: $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    expect_has "$(git --git-dir="$RD/forge/owner/repo.git" show main:.forgejo/update.json)" "\"version\": \"$RTAG\"," || return 1
    expect_eq "$(unzip -p "$F/asset.zip" module.prop | grep -c '^version=')" 1
}
# G5: without the signing secret, with a key that is not the shipped key's private half, or with a
# PEM that is no key, the release stops before creating anything on the forge, and leaves no temp
# file (the 0600 token header and key file go with their directory).
t_release_vdlu_key_required() {
    release_setup || return $?
    vkey other-2026 || { fail "keygen"; return 1; }
    _p='PRIVATE KEY'; printf -- '-----BEGIN %s-----\nbm90IGEga2V5\n-----END %s-----\n' "$_p" "$_p" > "$W/keys/bad.pem"   # a PEM frame around no key
    _n=0
    for _k in none "$W/keys/other-2026.pem" "$W/keys/bad.pem"; do
        _n=$((_n + 1)); VKEY=$_k release_run "k$_n" || return 1
        [ "$RR" != 0 ] || { fail "[$_k] exit 0"; return 1; }
        grep -q 'VDLU_SIGN_KEY' "$RD/out.log" || { fail "[$_k] rc $RR: $(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
        grep -q '^POST ' "$F/calls" 2>/dev/null && { fail "[$_k] a release was created"; return 1; }
        [ -z "$(ls -A "$RD/tmp")" ] || { fail "[$_k] temp files left (token/key dir)"; return 1; }
    done
    return 0
}
# The release step runs vdlu-verify (upstream's file, from the dispatched commit) as the build user
# (setpriv --reuid=1000, recorded by the stub) with only PATH, TMPDIR and VDLU_KEYID_ALLOW, on copies:
# a verifier seeded in that commit sees no token and no file of AUTH_DIR (token header, signing key),
# and its exit status still decides (a verifier that fails stops the run before anything is created).
# The uid change itself is not shown here (setpriv is a stub on a non-root host).
t_release_vdlu_verify_build_user() {
    release_setup || return $?
    for _k in ok bad; do
        _rc=0; [ "$_k" = ok ] || _rc=1
        _p=$W/probe-$_k; mkdir -p "$W/seed-$_k/module/vdlu"
        cat > "$W/seed-$_k/module/vdlu/vdlu-verify" <<EOF
#!/bin/sh
{ echo "args \$0 \$*"; echo "env \$(env | cut -d= -f1 | grep -vxE 'PWD|OLDPWD|SHLVL|_' | sort | tr '\\n' ' ')"
  echo "tmp \$(ls -A "\$TMPDIR" | tr '\\n' ' ')"; env | grep -cF -e "$RTOKEN" -e "$ATOKEN"; } > "$_p"
exit $_rc
EOF
        SEED_DIR=$W/seed-$_k release_run "vv-$_k" || return 1
        [ -f "$_p" ] || { fail "($_k) seeded vdlu-verify not run: $(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
        grep -q -- '--reuid=1000 --regid=1000 --clear-groups sh .*/vdlu-verify ' "$F/setpriv" 2>/dev/null \
            || { fail "($_k) vdlu-verify not run through setpriv as uid 1000"; return 1; }
        expect_eq "$(sed -n 's/^env //p' "$_p")" "PATH TMPDIR VDLU_KEYID_ALLOW " || return 1
        expect_eq "$(sed -n 's/^tmp //p' "$_p")" "" || return 1
        expect_eq "$(tail -n 1 "$_p")" 0 || return 1
        grep -q "^args .* $RD/job/rel/vdlu/" "$_p" && { fail "($_k) vdlu-verify given the release's own files"; return 1; }
        if [ "$_k" = ok ]; then
            expect_eq "$RR" 0 || { fail "($_k) $(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
        else
            [ "$RR" != 0 ] && grep -q 'fails vdlu-verify' "$RD/out.log" || { fail "($_k) rc $RR"; return 1; }
            grep -q '^POST ' "$F/calls" 2>/dev/null && { fail "($_k) a release was created"; return 1; }
        fi
    done
    return 0
}
# The release token and the forge's automatic token (FORGEJO_TOKEN, GITHUB_TOKEN) are in no child's
# environment: curl and the recording git, python3, openssl and unzip of a whole release see neither
# value (git only as its GIT_CONFIG_VALUE_n header); and the Release step (its real run block, curl and
# bash stubbed) fetches module-ci.sh with no secret in curl's environment, while module-ci.sh gets them.
t_release_children_no_token() {
    release_setup || return $?
    release_run env || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 2 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    [ -s "$F/calls" ] && [ -s "$F/setpriv" ] || { fail "release ran no curl or no verifier"; return 1; }
    [ ! -s "$F/envleak" ] || { fail "a token value in the environment of: $(sort -u "$F/envleak" | tr '\n' ' ')"; return 1; }
    _s=$W/step; mkdir -p "$_s/bin"
    gh_step "$REPO/.forgejo/workflows/module-release.yml" "Release (script and config from the dispatched commit)" > "$_s/step.sh"
    grep -q 'module-ci.sh release' "$_s/step.sh" || { fail "Release step's run block not found"; return 1; }
    for _t in curl bash; do
        printf '#!/bin/sh\nn=$(env | grep -cE "^(RELEASE_TOKEN|VDLU_SIGN_KEY|FORGEJO_TOKEN|GITHUB_TOKEN)=")\necho "%s $n" >> "%s/calls"\n' "$_t" "$_s" > "$_s/bin/$_t"
        chmod 755 "$_s/bin/$_t"
    done
    (cd "$_s" && env PATH="$_s/bin:$PATH" RELEASE_TOKEN="$RTOKEN" VDLU_SIGN_KEY=pem FORGEJO_TOKEN="$ATOKEN" GITHUB_TOKEN="$ATOKEN" \
        SERVER_URL=https://forge.invalid REPOSITORY=owner/repo BASE_SHA=0123 RUN_NUMBER=7 sh -e step.sh) > "$_s/out.log" 2>&1 \
        || { fail "step: $(tail -n 2 "$_s/out.log" | tr '\n' ' ')"; return 1; }
    expect_eq "$(tr '\n' ' ' < "$_s/calls")" "curl 0 bash 4 "
}
# An environment entry whose name is no shell identifier (X-TOKEN=...) stays exported in bash and
# reaches every child: release mode drops it (its start block cut from module-ci.sh, then env records
# the child's environment); the other variables stay. Needs bash (else SKIP).
t_release_children_no_odd_env_name() {
    command -v bash >/dev/null 2>&1 || return 77
    XW=$BASE/release-xenv; rm -rf "$XW"; mkdir -p "$XW"
    { echo 'set -euo pipefail'; sed -n '/^# bash hands environment entries whose names are no shell identifier/,/^fi$/p' "$REPO/.forgejo/module-ci.sh"; echo 'env > "$XENV_OUT"'; } > "$XW/x.sh"
    (cd "$XW" && env 'X-TOKEN=fixture' 'A.B-TOKEN=fixture' XENV_OUT="$XW/env" bash "$XW/x.sh" release) > "$XW/err" 2>&1 \
        || { fail "$(tail -n 2 "$XW/err" | tr '\n' ' ')"; return 1; }
    grep -q '^XENV_OUT=' "$XW/env" || { fail "XENV_OUT missing in the child"; return 1; }
    expect_eq "$(grep -c -e '^X-TOKEN=' -e '^A\.B-TOKEN=' "$XW/env")" 0
}
# G8: end to end and offline. Release N (the build plus common/extra-n.txt) and N+1 (action.sh changed,
# extra-n.txt gone; same upstream version, so N+1 gets N's versionCode + 1) go through the real
# release step with a throwaway key; a device flashed with release N (its customize.sh) sees no update
# in feed N (the baseline matches the zip), then the shipped update.sh updates it from feed N+1 over
# file://: the tree is N+1's, extra-n.txt deleted, module.prop at N+1's versionCode. Feed N+1 re-signed
# by another key under the same key id is refused. Needs what the release cases need.
t_vdlu_release_feed_updates_device() {
    release_setup || return $?
    BUILD_EDIT='echo "only in N" > common/extra-n.txt' VDLU_TEST_KEY=test-2026 build_zip "$W/out" || return 1
    release_run relN || return 1
    expect_eq "$RR" 0 || { fail "release N: $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    cp "$F/asset.zip" "$W/N.zip"; mkdir -p "$W/seed1" "$W/fN"
    git --git-dir="$RD/forge/owner/repo.git" archive main .forgejo/update.json .forgejo/vdlu-feed | tar -x -C "$W/seed1"
    cp -R "$W/seed1/.forgejo/vdlu-feed/." "$W/fN/"
    BUILD_EDIT='echo "# N+1" >> action.sh' VDLU_TEST_KEY=test-2026 build_zip "$W/out" || return 1
    SEED_DIR=$W/seed1 RUN_NO=8 release_run relN1 || return 1
    expect_eq "$RR" 0 || { fail "release N+1: $(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    cp "$F/asset.zip" "$W/N1.zip"; mkdir -p "$W/fN1x" "$W/n1"
    git --git-dir="$RD/forge/owner/repo.git" archive main .forgejo/vdlu-feed | tar -x -C "$W/fN1x"
    FN1=$W/fN1x/.forgejo/vdlu-feed
    expect_eq "$(sed -n 's/.*"delete":\[\([^]]*\)\].*/\1/p' "$FN1/manifest.json")" '"common/extra-n.txt"' || return 1
    # the feed holds exactly the blobs N+1's manifest names: extra-n.txt's went with N
    _xh=$(printf 'only in N\n' | sha256sum | cut -d' ' -f1)
    ls "$W/fN/blobs" | grep -q "^$_xh" || { fail "feed N lacks extra-n.txt's blob"; return 1; }
    ls "$FN1/blobs" | grep -q "^$_xh" && { fail "feed N+1 kept extra-n.txt's blob"; return 1; }
    expect_eq "$(ls "$FN1/blobs" | sed 's/\.gz$//' | sort -u | tr '\n' ' ')" \
        "$(grep -o '"sha256":"[0-9a-f]*"' "$FN1/manifest.json" | cut -d'"' -f4 | sort -u | tr '\n' ' ')" || return 1
    (cd "$W/n1" && unzip -q "$W/N1.zip") || { fail "unzip N+1"; return 1; }
    MOD=$W/dev; mkdir -p "$MOD"; (cd "$MOD" && unzip -q "$W/N.zip") || { fail "unzip N"; return 1; }
    out=$(flash_mod); rc=$?
    expect_eq "$rc" 0 || { fail "flash N: $out"; return 1; }
    MD=$MOD VD=$DATA/vdlu
    cp "$REPO/.forgejo/vdlu/ed25519-verify" "$MD/vdlu/ed25519-mini"; chmod 755 "$MD/vdlu/ed25519-mini"
    sed -i "s|^source=.*|source=file://$W/fN|" "$VD/config"
    out=$(veng check 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "check N: $out"; return 1; }
    expect_has "$out" '{"update":false,' || return 1
    sed -i "s|^source=.*|source=file://$FN1|" "$VD/config"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "update to N+1: $out"; return 1; }
    expect_has "$out" "vdlu-verify: OK key_id=test-2026" || return 1
    [ ! -e "$MD/common/extra-n.txt" ] || { fail "extra-n.txt not deleted"; return 1; }
    expect_eq "$(sed -n 's/^versionCode=//p' "$MD/module.prop")" "$((RVC + 1))" || return 1
    cmp -s "$MD/action.sh" "$W/n1/action.sh" || { fail "action.sh is not N+1's"; return 1; }
    python3 -I - "$FN1/manifest.json" "$MD" > "$W/py" 2>&1 <<'PY' || { fail "$(tr '\n' ' ' < "$W/py")"; return 1; }
import hashlib, json, os, sys
m, d = json.load(open(sys.argv[1])), sys.argv[2]
bad = [f["path"] for f in m["files"] if not f["path"].startswith("vdlu/")
       and hashlib.sha256(open(os.path.join(d, f["path"]), "rb").read()).hexdigest() != f["sha256"]]
sys.exit("differ from N+1: " + " ".join(bad)) if bad else None
PY
    vkey other-2026 || { fail "keygen"; return 1; }
    mkdir -p "$W/fX"; cp -R "$FN1/." "$W/fX/"; vsign "$W/fX/manifest.json" other-2026 test-2026 || { fail "re-sign"; return 1; }
    sed -i "s|^source=.*|source=file://$W/fX|" "$VD/config"
    out=$(veng run 2>&1); rc=$?
    [ "$rc" != 0 ] || { fail "manifest signed by another key accepted"; return 1; }
    expect_has "$out" "SIGNATURE REJECTED"
}
# module-ci.sh build: whatever the build user started is killed after the build, failed or not.
# setpriv and chown are stubs: the stub records a kill and never runs it (here the test user may
# well be the build uid, and `kill -9 -- -1` would end this session). The kill gets no environment, so the
# stub logs beside itself. The script looks for processes the build user left: its copy has another
# BUILD_UID (ci_copy), one no process here has. Needs bash and git (else SKIP).
t_build_kills_build_user() {
    command -v bash >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || return 77
    cat > "$STUB/setpriv" <<'EOF'
#!/bin/sh
case " $* " in *" kill "*) echo "kill-requested $*" >> "$0.log"; exit 0 ;; esac
while [ $# -gt 0 ]; do case "$1" in --*) shift ;; *) break ;; esac; done
exec "$@"
EOF
    printf '#!/bin/sh\nexit 0\n' > "$STUB/chown"
    chmod 755 "$STUB/setpriv" "$STUB/chown"
    [ "$(PATH="$STUB:$PATH" command -v setpriv)" = "$STUB/setpriv" ] || { fail "setpriv stub not first on PATH, not run"; return 1; }
    for _k in ok failed; do
        _b=$W/build-$_k; mkdir -p "$_b/.forgejo"
        ci_copy "$_b/.forgejo/module-ci.sh" || return 1
        if [ "$_k" = ok ]; then
            printf 'build() { echo zip > "$OUT/module.zip"; }\n' > "$_b/.forgejo/module-ci.conf"
        else
            printf 'build() { echo "stub build failed" >&2; return 1; }\n' > "$_b/.forgejo/module-ci.conf"
        fi
        (cd "$_b" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm t) > /dev/null 2>&1
        : > "$STUB/setpriv.log"
        _rc=0
        (cd "$_b" && env $CI_NO_RUNNER PATH="$STUB:$PATH" SERVER_URL=https://forge.invalid \
            REPOSITORY=owner/repo BASE_SHA="$(git rev-parse HEAD)" bash .forgejo/module-ci.sh build "$_b") > "$_b/out.log" 2>&1 || _rc=$?
        if [ "$_k" = ok ]; then
            [ "$_rc" = 0 ] && [ -f "$_b/.ci-out/module.zip" ] || { fail "($_k) rc=$_rc: $(tail -n 2 "$_b/out.log" | tr '\n' ' ')"; return 1; }
        else
            [ "$_rc" != 0 ] && grep -q "stub build failed" "$_b/out.log" || { fail "($_k) rc=$_rc: $(tail -n 2 "$_b/out.log" | tr '\n' ' ')"; return 1; }
        fi
        grep -q "unbound variable" "$_b/out.log" && { fail "($_k) unbound variable"; return 1; }
        grep -q 'kill-requested .*--reuid=64999 .*kill -9 -- -1' "$STUB/setpriv.log" || { fail "($_k) build user's processes not killed"; return 1; }
    done
    return 0
}

# ci_copy <file>: module-ci.sh for a build test: its uid 1000 becomes 64999, and with $W/p there the
# script looks at the made-up processes of that folder ($W/p/<pid>/status) instead of /proc
ci_copy() {
    grep -qx 'BUILD_UID=1000' "$REPO/.forgejo/module-ci.sh" || { fail "BUILD_UID=1000 not found in module-ci.sh"; return 1; }
    sed 's/^BUILD_UID=1000$/BUILD_UID=64999/' "$REPO/.forgejo/module-ci.sh" > "$1"
    [ ! -d "$W/p" ] || { sed "s|/proc/\\[0-9\\]|$W/p/[0-9]|" "$1" > "$W/copy" && cat "$W/copy" > "$1"; }
}
# the tests may themselves run in a runner: its names are not handed to the build under test
CI_NO_RUNNER="-u GITHUB_ACTIONS -u FORGEJO_ACTIONS -u GITHUB_ENV -u GITHUB_PATH -u GITHUB_OUTPUT -u GITHUB_STATE -u GITHUB_STEP_SUMMARY
 -u FORGEJO_ENV -u FORGEJO_PATH -u FORGEJO_OUTPUT -u FORGEJO_STATE -u FORGEJO_STEP_SUMMARY"
# ci_build_stubs: setpriv and chown stubs for module-ci.sh build, as in t_build_kills_build_user (the
# kill is never run: it is noted in $STUB/setpriv.kills, and what $STUB/setpriv.kill holds is done instead;
# setpriv runs its command as this user)
ci_build_stubs() {
    cat > "$STUB/setpriv" <<'EOF'
#!/bin/sh
case " $* " in *" kill "*) echo kill >> "$0.kills"; [ ! -f "$0.kill" ] || . "$0.kill"; exit 0 ;; esac
while [ $# -gt 0 ]; do case "$1" in --*) shift ;; *) break ;; esac; done
exec "$@"
EOF
    printf '#!/bin/sh\nexit 0\n' > "$STUB/chown"
    chmod 755 "$STUB/setpriv" "$STUB/chown"
}
# ci_build <dir> <conf text>: module-ci.sh build on a commit of <dir> (a git work tree) that adds
# .forgejo/module-ci.sh and a conf holding <conf text>; CI_ENV: more words for env(1); sets CR (rc), log in <dir>.log
ci_build() {
    mkdir -p "$1/.forgejo"; ci_copy "$1/.forgejo/module-ci.sh" || return 1
    printf '%s\n' "$2" > "$1/.forgejo/module-ci.conf"
    (cd "$1" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm ci) > /dev/null 2>&1 \
        || { fail "fixture commit"; return 1; }
    CR=0
    (cd "$1" && env $CI_NO_RUNNER ${CI_ENV:-} PATH="$STUB:$PATH" SERVER_URL=https://forge.invalid REPOSITORY=owner/repo \
        BASE_SHA="$(git rev-parse HEAD)" bash .forgejo/module-ci.sh build "$1") > "$1.log" 2>&1 || CR=$?
}
# module-ci.sh build with an UPSTREAM_BRANCH upstream does not have (upstream renamed master to main):
# the step stops non-zero with its own error naming the branch, before build() runs, and leaves
# nothing in .ci-out; the same fixture naming upstream's real branch builds. Needs bash and git.
t_build_upstream_branch_missing() {
    command -v bash >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || return 77
    ci_build_stubs
    git init -q --bare "$W/up.git" && git init -q "$W/seed" || { fail "fixture repos"; return 1; }
    (cd "$W/seed" && echo up > up.txt && git add up.txt && git -c user.name=t -c user.email=t@example.invalid commit -qm up \
        && git push -q "$W/up.git" HEAD:refs/heads/main) > /dev/null 2>&1 || { fail "upstream fixture"; return 1; }
    for _br in main master; do
        git clone -q "$W/seed" "$W/b-$_br" > /dev/null 2>&1 || { fail "clone"; return 1; }
        ci_build "$W/b-$_br" "UPSTREAM_URL=file://$W/up.git
UPSTREAM_BRANCH=$_br
build() { echo zip > \"\$OUT/module.zip\"; }" || return 1
        _o=$W/b-$_br/.ci-out
        if [ "$_br" = main ]; then
            [ "$CR" = 0 ] && [ -f "$_o/module.zip" ] || { fail "(main) rc=$CR: $(tail -n 2 "$W/b-$_br.log" | tr '\n' ' ')"; return 1; }
            continue
        fi
        [ "$CR" != 0 ] || { fail "(master) exit 0"; return 1; }
        grep '^ERROR: ' "$W/b-$_br.log" | grep -q "'master'" || { fail "(master) no error naming the branch: $(tail -n 2 "$W/b-$_br.log" | tr '\n' ' ')"; return 1; }
        [ -z "$(ls -A "$_o" 2>/dev/null)" ] || { fail "(master) .ci-out not empty: $(ls -A "$_o" | tr '\n' ' ')"; return 1; }
    done
    return 0
}
# module-ci.sh build when upstream's branch holds a commit the dispatched commit does not contain: the
# step stops non-zero naming upstream's sha, never merges it, never runs build() and leaves no zip;
# upstream code reaches main only by a reviewed merge made by hand. Needs bash and git.
t_build_upstream_unmerged_stops() {
    command -v bash >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || return 77
    ci_build_stubs
    git init -q --bare "$W/up.git" && git init -q "$W/seed" || { fail "fixture repos"; return 1; }
    (cd "$W/seed" && echo up > up.txt && git add up.txt && git -c user.name=t -c user.email=t@example.invalid commit -qm up \
        && git push -q "$W/up.git" HEAD:refs/heads/main) > /dev/null 2>&1 || { fail "upstream fixture"; return 1; }
    git clone -q "$W/seed" "$W/b" > /dev/null 2>&1 || { fail "clone"; return 1; }
    (cd "$W/seed" && echo new > new.txt && git add new.txt && git -c user.name=t -c user.email=t@example.invalid commit -qm unreviewed \
        && git push -q "$W/up.git" HEAD:refs/heads/main) > /dev/null 2>&1 || { fail "upstream commit"; return 1; }
    _up=$(git -C "$W/seed" rev-parse HEAD)
    ci_build "$W/b" "UPSTREAM_URL=file://$W/up.git
UPSTREAM_BRANCH=main
build() { : > \"$W/build-ran\"; echo zip > \"\$OUT/module.zip\"; }" || return 1
    [ "$CR" != 0 ] || { fail "exit 0: unmerged upstream built"; return 1; }
    grep '^ERROR: ' "$W/b.log" | grep -q "${_up%"${_up#????????????}"}" || { fail "no error naming upstream: $(tail -n 2 "$W/b.log" | tr '\n' ' ')"; return 1; }
    [ ! -e "$W/build-ran" ] || { fail "build() ran"; return 1; }
    [ ! -e "$W/b/.ci-out/module.zip" ] || { fail "zip left"; return 1; }
    git -C "$W/b" merge-base --is-ancestor "$_up" HEAD 2>/dev/null && { fail "upstream merged"; return 1; }
    return 0
}
# ci_build_plain <name> <build() body>: ci_build on a fresh repo $W/<name> with no upstream
ci_build_plain() {
    command -v bash >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || return 77
    ci_build_stubs
    git init -q "$W/$1" || { fail "git init"; return 1; }
    ci_build "$W/$1" "build() { $2; }"
}
# ci_runner: the command files as forgejo-runner 13.3.0 makes them (act/runner/step.go: mode 0666, one folder,
# GITHUB_* and FORGEJO_* name the same files), in $W/act; CI_ENV names them to ci_build
ci_runner() {
    rm -rf "$W/act"; mkdir -p "$W/act"; chmod 755 "$W/act"; CI_ENV="GITHUB_ACTIONS=true FORGEJO_ACTIONS=true"
    for _f in ENV:envs.txt PATH:pathcmd.txt OUTPUT:outputcmd.txt STATE:statecmd.txt STEP_SUMMARY:SUMMARY.md; do
        : > "$W/act/${_f#*:}"; chmod 666 "$W/act/${_f#*:}"
        CI_ENV="$CI_ENV GITHUB_${_f%%:*}=$W/act/${_f#*:} FORGEJO_${_f%%:*}=$W/act/${_f#*:}"
    done
}
# ci_stopped <name> <text>: the build of $W/<name> stopped with an error holding <text>, before root wrote desc
ci_stopped() {
    [ "$CR" != 0 ] || { fail "($1) exit 0"; return 1; }
    grep '^ERROR: ' "$W/$1.log" | grep -qF -e "$2" || { fail "($1) no error with [$2]: $(tail -n 2 "$W/$1.log" | tr '\n' ' ')"; return 1; }
    [ ! -e "$W/$1/.ci-out/desc" ] || fail "($1) root went on and wrote desc"
}
# ci_passed <name>: it ended well
ci_passed() {
    [ "$CR" = 0 ] && [ -f "$W/$1/.ci-out/desc" ] && grep -q 'build done' "$W/$1.log" \
        || fail "($1) rc=$CR: $(tail -n 2 "$W/$1.log" | tr '\n' ' ')"
}
# ci_proc <pid> <state> <uid> <threads>: a made-up process in $W/p, the lines as in proc_pid_status(5)
ci_proc() {
    mkdir -p "$W/p/$1"
    printf 'Name:\tmade-up\nUmask:\t0022\nState:\t%s\nTgid:\t%s\nPid:\t%s\nPPid:\t1\nUid:\t%s\t%s\t%s\t%s\nGid:\t0\t0\t0\t0\nThreads:\t%s\n' \
        "$2" "$1" "$1" "$3" "$3" "$3" "$3" "$4" > "$W/p/$1/status"
}
# The runner hands what its command files hold to the next step, which has the secrets, and makes them with
# mode 0666: while the build user's code runs, others can neither read nor write any of them, and a good
# build in a runner ends well. Needs bash and git, as all of these (else SKIP).
t_build_command_files_closed() {
    ci_runner
    ci_build_plain b 'ls -l "'"$W"'/act" > "'"$W"'/seen"; echo zip > "$OUT/module.zip"' || return $?
    ci_passed b || return 1
    expect_eq "$(sed -n 's/^\(-[-rwx]*\).* \([^ ]*\)$/\2 \1/p' "$W/seen" | LC_ALL=C sort | tr '\n' ' ')" \
        "SUMMARY.md -rw------- envs.txt -rw------- outputcmd.txt -rw------- pathcmd.txt -rw------- statecmd.txt -rw------- "
}
# A command file that is not what it was when the build user has ended stops the step: another content,
# another mode, another file of the same content, none (another owner needs root and is not shown).
t_build_command_files_changed_stops() {
    _a=$W/act _n=0
    for _c in "echo BASH_ENV=/x >> $_a/envs.txt" "echo /x >> $_a/pathcmd.txt" "echo a=b >> $_a/outputcmd.txt" "echo a=b >> $_a/statecmd.txt" \
        "echo x >> $_a/SUMMARY.md" "chmod 644 $_a/envs.txt" "cp -p $_a/envs.txt $_a/n; mv -f $_a/n $_a/envs.txt" "rm -f $_a/pathcmd.txt"; do
        _n=$((_n + 1)); ci_runner
        ci_build_plain "c$_n" 'echo zip > "$OUT/module.zip"; '"$_c" || return $?
        ci_stopped "c$_n" "command files" || { echo "    after: $_c"; return 1; }
    done
}
# In a runner (either name says so) GITHUB_ENV and GITHUB_PATH must be there, and each command file must be a
# regular file of this user in a folder only this user can write: else the step stops before build() runs.
t_build_command_files_odd_stops() {
    _a=$W/act _n=0
    for _c in "CI_ENV='GITHUB_ACTIONS=true'" "CI_ENV='FORGEJO_ACTIONS=true'" 'CI_ENV="$CI_ENV GITHUB_ENV="' 'CI_ENV="$CI_ENV GITHUB_PATH="' \
        'rm $_a/envs.txt' 'rm $_a/pathcmd.txt; mkdir $_a/pathcmd.txt' 'mv $_a/envs.txt $_a/real; ln -s real $_a/envs.txt' \
        'CI_ENV="$CI_ENV GITHUB_OUTPUT=/proc/version"' 'chmod 775 $_a' 'chmod 757 $_a'; do
        case "$_c" in */proc/version*) [ "$(id -u)" != 0 ] || continue ;; esac   # for root it is its own file
        _n=$((_n + 1)); ci_runner; eval "$_c"; rm -f "$W/ran"
        ci_build_plain "o$_n" ': > "'"$W"'/ran"; echo zip > "$OUT/module.zip"' || return $?
        ci_stopped "o$_n" GITHUB_ || { echo "    with: $_c"; return 1; }
        [ ! -e "$W/ran" ] || { fail "build() ran with: $_c"; return 1; }
    done
}
# The kill runs as the build user, whose code can read its environment: only PATH is in it (the rest is the
# stub's own shell), not the forge's automatic token of the step.
t_build_kill_empty_env() {
    ci_build_stubs; echo 'env > "$0.env"' > "$STUB/setpriv.kill"; CI_ENV="GITHUB_TOKEN=made-up FORGEJO_TOKEN=made-up"
    ci_build_plain b 'echo zip > "$OUT/module.zip"' || return $?
    ci_passed b || return 1
    grep -q '_TOKEN=' "$STUB/setpriv.env" && { fail "the token of the step is in the environment of the kill"; return 1; }
    expect_eq "$(sed 's/=.*//' "$STUB/setpriv.env" | grep -vxE 'PWD|OLDPWD|SHLVL|_' | LC_ALL=C sort | tr '\n' ' ')" "PATH "
}
# A process of the build user that outlives every kill stops the step before root touches .ci-out, within
# seconds: a sleeping one, and one whose first thread has ended (State Z) while another thread runs on.
t_build_survivor_stops() {
    for _c in "S (sleeping):1" "Z (zombie):2"; do
        _n=s${_c##*:}; rm -rf "$W/p"; ci_proc 1 "S (sleeping)" 0 1; ci_proc 70 "${_c%:*}" 64999 "${_c##*:}"
        : > "$STUB/setpriv.kills"; _t=$(date +%s)
        ci_build_plain "$_n" 'echo zip > "$OUT/module.zip"' || return $?
        ci_stopped "$_n" 64999 || return 1
        [ "$(wc -l < "$STUB/setpriv.kills")" -gt 1 ] || { fail "($_n) killed only once"; return 1; }
        [ $(($(date +%s) - _t)) -le 15 ] || { fail "($_n) took more than 15 s"; return 1; }
    done
}
# The build user's code ended the killer first: the kill is tried again until nothing is left, and the build passes.
t_build_kill_tried_again() {
    ci_proc 70 "R (running)" 64999 1
    echo '[ "$(wc -l < "$0.kills")" -ge 3 ] || exit 137; rm -rf "'"$W"'/p/70"' > "$STUB/setpriv.kill"
    ci_build_plain b 'echo zip > "$OUT/module.zip"' || return $?
    [ ! -e "$W/p/70" ] || { fail "a process of the build user is left, killed $(wc -l < "$STUB/setpriv.kills") time(s), rc=$CR"; return 1; }
    ci_passed b
}
# A kill that never ran to its end (no such program: 127, itself killed: 137) proves nothing, also when no
# process is seen: one that forks all the time can slip through a look at /proc.
t_build_kill_never_ran_stops() {
    ci_proc 1 "S (sleeping)" 0 1
    for _c in 127 137; do
        echo "exit $_c" > "$STUB/setpriv.kill"
        ci_build_plain "k$_c" 'echo zip > "$OUT/module.zip"' || return $?
        ci_stopped "k$_c" 64999 || return 1
    done
}
# What has ended does not stop a good build: a zombie (pid 1 of the job container does not collect it), a dead
# process, one that is gone when it is looked at; nor do processes of others. The kill finds none (exit 1).
t_build_zombies_pass() {
    ci_proc 1 "S (sleeping)" 0 1; ci_proc 70 "Z (zombie)" 64999 1; ci_proc 71 "X (dead)" 64999 0; ci_proc 72 "R (running)" 6499 3
    ci_proc 73 "S (sleeping)" 164999 1; mkdir "$W/p/74"; ln -s gone "$W/p/74/status"
    echo 'exit 1' > "$STUB/setpriv.kill"
    ci_build_plain b 'echo zip > "$OUT/module.zip"' || return $?
    ci_passed b
}
# The errors behind the build keep their order: "build failed" first, also when the failed build left links or
# wrote to a command file; then .ci-out, then the files in it, then the missing zip.
t_build_checks_in_order() {
    ci_runner
    ci_build_plain q1 'echo x >> "'"$W"'/act/envs.txt"; rm -rf "$OUT"; ln -s "'"$W"'" "$OUT"; return 1' || return $?
    [ "$CR" != 0 ] && grep -qx 'ERROR: build failed' "$W/q1.log" || { fail "(q1) rc=$CR: $(tail -n 2 "$W/q1.log" | tr '\n' ' ')"; return 1; }
    ci_runner; mkdir "$W/e"; ln -s x "$W/e/desc"
    ci_build_plain q2 'rm -rf "$OUT"; ln -s "'"$W"'/e" "$OUT"' || return $?
    ci_stopped q2 ".ci-out is not a directory" || return 1
    ci_runner
    ci_build_plain q3 'ln -s x "$OUT/upstream-desc"' || return $?
    ci_stopped q3 "upstream-desc is not a regular file" || return 1
    ci_runner
    ci_build_plain q4 ':' || return $?
    ci_stopped q4 "build left no "
}
# The build step's results are read and written by root after the build user (who owned .ci-out)
# is gone: a link it left there must stop the step, not turn into root's write or read of the
# link's target. Needs bash and git (else SKIP). Here: .ci-out/desc links to another file.
t_build_out_desc_link() {
    echo keep > "$W/target"
    ci_build_plain b 'echo zip > "$OUT/module.zip"; ln -s "'"$W"'/target" "$OUT/desc"' || return $?
    expect_eq "$(cat "$W/target")" keep || { fail "root wrote through .ci-out/desc"; return 1; }
    [ "$CR" != 0 ] || fail "a desc link passed: exit 0"
}
# .ci-out/upstream-desc links to a file the build user may not read: its first line must not
# become the release description
t_build_out_upstream_desc_link() {
    echo private-line > "$W/private.txt"
    ci_build_plain b 'echo zip > "$OUT/module.zip"; ln -s "'"$W"'/private.txt" "$OUT/upstream-desc"' || return $?
    grep -q private-line "$W/b/.ci-out/desc" 2>/dev/null && { fail "the link target's line became the description"; return 1; }
    [ "$CR" != 0 ] || fail "an upstream-desc link passed: exit 0"
}
# .ci-out itself replaced by a link to another directory: nothing is written there
t_build_out_dir_link() {
    mkdir -p "$W/elsewhere"
    ci_build_plain b 'echo zip > "'"$W"'/elsewhere/module.zip"; rm -rf "$OUT"; ln -s "'"$W"'/elsewhere" "$OUT"' || return $?
    [ ! -e "$W/elsewhere/desc" ] || { fail "root wrote desc into the link's target directory"; return 1; }
    [ "$CR" != 0 ] || fail "a .ci-out link passed: exit 0"
}
# module-release.yml: the job builds the dispatched commit even when main has moved since. The
# steps whose run text clones or calls `module-ci.sh build` run against a local bare repo whose
# main has a commit after BASE_SHA; the fixture's .forgejo/module-ci.sh is a marker script that
# records which commit's copy ran. Run blocks are read without PyYAML. Needs python3 and git.
t_workflow_builds_dispatched_commit() {
    command -v python3 >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || return 77
    _wf=$W/workflow
    mkdir -p "$_wf/job" "$_wf/forge/owner" "$_wf/seed/.forgejo"
    git init -q --bare "$_wf/forge/owner/repo.git" && git init -q "$_wf/seed" || { fail "fixture repos"; return 1; }
    for _c in dispatched later-on-main; do
        printf '#!/bin/sh\necho "%s $*" >> "$MARKER_LOG"\n' "$_c" > "$_wf/seed/.forgejo/module-ci.sh"
        (cd "$_wf/seed" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm "$_c") || { fail "fixture commit"; return 1; }
        [ "$_c" = dispatched ] && _base=$(git -C "$_wf/seed" rev-parse HEAD)
    done
    git -C "$_wf/seed" push -q "$_wf/forge/owner/repo.git" HEAD:refs/heads/main || { fail "fixture push"; return 1; }
    python3 -I - "$REPO/.forgejo/workflows/module-release.yml" > "$_wf/steps.sh" <<'PY'
import re, sys
steps, cur = [], None
for l in open(sys.argv[1]).read().split("\n"):
    if re.match(r"^      - name:", l):
        cur = {"run": [], "in": False}; steps.append(cur); continue
    if cur is None:
        continue
    if re.match(r"^        run: \|\s*$", l):
        cur["in"] = True; continue
    m = re.match(r"^        run: (.+)$", l)
    if m:
        cur["run"].append(m.group(1)); continue
    if cur["in"]:
        if l.startswith("          ") or not l.strip():
            cur["run"].append(l[10:])
        else:
            cur["in"] = False
for st in steps:
    text = "\n".join(st["run"])
    if "git clone" in text or "module-ci.sh build" in text:
        print("(\n" + text + "\n)")
PY
    : > "$_wf/marker.log"
    (cd "$_wf/job" && env SERVER_URL="file://$_wf/forge" REPOSITORY=owner/repo BASE_SHA="$_base" \
        MARKER_LOG="$_wf/marker.log" sh "$_wf/steps.sh") > "$_wf/out.log" 2>&1 || { fail "steps failed: $(tail -n 2 "$_wf/out.log" | tr '\n' ' ')"; return 1; }
    expect_eq "$(git -C "$_wf/job/src" rev-parse HEAD)" "$_base" || return 1
    expect_eq "$(cat "$_wf/marker.log")" "dispatched build src"
}

# gh_step <workflow> <step name>: the run text of that step, read without PyYAML (python3)
gh_step() {
    python3 -I - "$1" "$2" <<'PY'
import re, sys
steps, cur = {}, None
for l in open(sys.argv[1]).read().split("\n"):
    m = re.match(r"^      - name: (.*)$", l)
    if m:
        cur = steps.setdefault(m.group(1).strip(), {"run": [], "in": False}); continue
    if cur is None:
        continue
    if re.match(r"^        run: \|\s*$", l):
        cur["in"] = True; continue
    m = re.match(r"^        run: (.+)$", l)
    if m:
        cur["run"].append(m.group(1)); continue
    if cur["in"]:
        if l.startswith("          ") or not l.strip():
            cur["run"].append(l[10:])
        else:
            cur["in"] = False
st = steps.get(sys.argv[2])
sys.exit(f"no step {sys.argv[2]!r}") if st is None or not st["run"] else print("\n".join(st["run"]))
PY
}
# T6: ci.yml "Validate JSON" fails on an invalid file that is not the last one checked. The step
# runs under bash -e like a GitHub run: block. Needs bash and python3.
t_ci_validate_json() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    gh_step "$REPO/.github/workflows/ci.yml" "Validate JSON" > "$W/step.sh" || { fail "step not found"; return 1; }
    mkdir -p "$W/r/module/vdlu"; echo '{"version": ' > "$W/r/module/update.json"; echo '{}' > "$W/r/module/vdlu/baseline.json"
    (cd "$W/r" && bash -e "$W/step.sh") > "$W/out" 2>&1 && { fail "invalid update.json passed: $(tr '\n' ' ' < "$W/out")"; return 1; }
    echo '{}' > "$W/r/module/update.json"
    (cd "$W/r" && bash -e "$W/step.sh") > "$W/out" 2>&1 || fail "valid files failed: $(tr '\n' ' ' < "$W/out")"
}

# T7: ci.yml "Release-workflow lint" runs the lint of the repository and fails when it fails (the parity
# checks that shared the step are gone since upstream v1.20). Needs bash and python3.
t_ci_workflow_lint_failure() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    gh_step "$REPO/.github/workflows/ci.yml" "Release-workflow lint" > "$W/step.sh" || { fail "step not found"; return 1; }
    mkdir -p "$W/g/.github/scripts"
    echo 'echo "linted $1"' > "$W/g/.github/scripts/release-workflow-lint.sh"
    (cd "$W/g" && bash -e "$W/step.sh") > "$W/out" 2>&1 || { fail "passing lint failed: $(tr '\n' ' ' < "$W/out")"; return 1; }
    expect_eq "$(cat "$W/out")" "linted ." || return 1
    echo 'echo "lint: drift"; exit 1' > "$W/g/.github/scripts/release-workflow-lint.sh"
    if (cd "$W/g" && bash -e "$W/step.sh") > "$W/out" 2>&1; then
        fail "failing lint passed: $(tr '\n' ' ' < "$W/out")"
    fi
}
# B11: ci.yml "Zip smoke test" fails when the assembled zip fails `unzip -t` (the test was not the
# step's last command, so bash -e let a broken zip pass). Needs bash, python3, zip, unzip.
t_ci_zip_smoke_failure() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    gh_step "$REPO/.github/workflows/ci.yml" "Zip smoke test (assemble + verify the flashable payload builds)" > "$W/step.sh" \
        || { fail "step not found"; return 1; }
    mkdir -p "$W/z/module" "$W/z/.github/scripts"
    cp "$REPO/.github/scripts/gen-sha256.sh" "$W/z/.github/scripts/"
    for _f in LICENSE NOTICE THIRD-PARTY-NOTICES.md; do echo "$_f" > "$W/z/$_f"; done
    printf 'id=x\nversion=v1.00\n' > "$W/z/module/module.prop"
    (cd "$W/z" && GITHUB_OUTPUT=$W/gho bash -e "$W/step.sh") > "$W/out" 2>&1 || { fail "good zip failed: $(tr '\n' ' ' < "$W/out")"; return 1; }
    printf '#!/bin/sh\necho "unzip: bad CRC" >&2; exit 2\n' > "$STUB/unzip"; chmod 755 "$STUB/unzip"
    rm -f "$W/z/VD-dropbear-v1.00.zip"
    if (cd "$W/z" && GITHUB_OUTPUT=$W/gho bash -e "$W/step.sh") > "$W/out" 2>&1; then
        fail "a zip failing unzip -t passed: $(tr '\n' ' ' < "$W/out")"
    fi
}
# pf_run <fixture dir>: scripts/preflight.sh copied into the fixture and run there by bash
pf_run() {
    mkdir -p "$1/scripts"; cp "$REPO/scripts/preflight.sh" "$1/scripts/"
    (cd "$1" && bash scripts/preflight.sh) 2>&1
}
# T3: preflight [6] reports a gen-doc-nav run that updated 10 pages as not idempotent (its match
# was a substring of "10 switcher(s), 0 footer(s)"), and judges the summary line the real
# gen-doc-nav.py prints. Needs bash and python3.
t_preflight_docnav_count() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/.github/scripts"
    echo 'import sys; print("gen-doc-nav: 10 switcher(s), 0 footer(s) updated", file=sys.stderr)' > "$W/pf/.github/scripts/gen-doc-nav.py"
    out=$(pf_run "$W/pf")
    expect_has "$out" "nav/footer not idempotent" || return 1
    echo 'import sys; print("gen-doc-nav: 0 switcher(s), 0 footer(s) updated", file=sys.stderr)' > "$W/pf/.github/scripts/gen-doc-nav.py"
    out=$(pf_run "$W/pf")
    expect_has "$out" "nav/footer already canonical" || return 1
    # the summary line of the real gen-doc-nav.py (since upstream v1.15.1 it counts banners first):
    # all counts 0 is canonical, any page updated is not
    _f=$(sed -n 's/.*\("gen-doc-nav: [^"]*updated"\).*/\1/p' "$REPO/.github/scripts/gen-doc-nav.py" | head -n 1)
    [ -n "$_f" ] || { fail "summary format not found in gen-doc-nav.py"; return 1; }
    for _c in 0 1; do
        printf 'import sys\nf = %s\nn = f.count("%%d")\nprint(f %% ((%s,) + (0,) * (n - 1)), file=sys.stderr)\n' "$_f" "$_c" > "$W/pf/.github/scripts/gen-doc-nav.py"
        out=$(pf_run "$W/pf")
        if [ "$_c" = 0 ]; then expect_has "$out" "nav/footer already canonical" || return 1
        else expect_has "$out" "nav/footer not idempotent" || return 1; fi
    done
}
# preflight [2] and [3] on the fork: only module/ holds bundled binaries that need a PROVENANCE.json beside
# them, and files that differ from upstream's signed baseline are listed, not a failure (the fork's release
# signs its own). In a tree without .forgejo/module-ci.sh the drift still fails. Needs bash, python3.
t_preflight_fork_baseline() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/module/vdlu" "$W/pf/module/bin" "$W/pf/.forgejo/vdlu/curl/x86" "$W/pf/.github/scripts"
    cp "$REPO/.github/scripts/provenance-check.sh" "$W/pf/.github/scripts/"
    printf 'version=v1.00\nversionCode=10000\n' > "$W/pf/module/module.prop"
    echo '{"binaries":{}}' > "$W/pf/module/bin/PROVENANCE.json"
    echo ELF > "$W/pf/.forgejo/vdlu/curl/x86/curl"; echo fork > "$W/pf/module/a.sh"
    echo '{"version":10000,"version_name":"v1.00","sig":"x","files":[{"path":"a.sh","sha256":"00"}]}' > "$W/pf/module/vdlu/baseline.json"
    : > "$W/pf/.forgejo/module-ci.sh"
    out=$(pf_run "$W/pf")
    expect_has "$out" "named in a PROVENANCE.json" && expect_not "$out" "lacks naming provenance" || return 1
    expect_has "$out" "1 file(s) differ from upstream's baseline" && expect_not "$out" "baseline stale/unsigned" || return 1
    rm "$W/pf/.forgejo/module-ci.sh"
    expect_has "$(pf_run "$W/pf")" "baseline stale/unsigned"
}
# preflight [3] on the fork names the files that differ from upstream's baseline under their count, and
# still does not fail for them. Needs bash, python3.
t_preflight_fork_drift_named() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/module/vdlu" "$W/pf/.forgejo"; : > "$W/pf/.forgejo/module-ci.sh"
    printf 'version=v1.00\nversionCode=10000\n' > "$W/pf/module/module.prop"; echo fork > "$W/pf/module/a.sh"
    echo '{"version":10000,"version_name":"v1.00","sig":"x","files":[{"path":"a.sh","sha256":"00"},{"path":"gone.sh","sha256":"00"}]}' > "$W/pf/module/vdlu/baseline.json"
    out=$(pf_run "$W/pf")
    expect_has "$out" "2 file(s) differ from upstream's baseline (the fork's release signs its own)
     - a.sh
     - gone.sh (missing)" || return 1
    expect_has "$out" "baseline signed + versionCode, file hashes checked" && expect_not "$out" "baseline stale/unsigned"
}
# preflight [2] on the fork: a curl that is not the one PROVENANCE.json names, or is missing, stops the release build, so
# it must stop here too. Needs bash, python3.
t_preflight_fork_curl() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/.forgejo/vdlu/curl/x86"; echo ELF > "$W/pf/.forgejo/vdlu/curl/x86/curl"
    printf '{"files":{"curl/x86/curl":{"sha256":"%s"},"vdlu-pack":{"sha256":"0"}}}\n' "$(sha256sum < "$W/pf/.forgejo/vdlu/curl/x86/curl" | cut -d' ' -f1)" > "$W/pf/.forgejo/vdlu/PROVENANCE.json"
    out=$(pf_run "$W/pf"); expect_has "$out" "the updater's curl matches .forgejo/vdlu/PROVENANCE.json" && expect_not "$out" "curl differs" || return 1
    echo x >> "$W/pf/.forgejo/vdlu/curl/x86/curl"
    out=$(pf_run "$W/pf"); expect_has "$out" "curl differs from .forgejo/vdlu/PROVENANCE.json" && expect_has "$out" "curl/x86/curl" || return 1
    rm "$W/pf/.forgejo/vdlu/curl/x86/curl"
    expect_has "$(pf_run "$W/pf")" "curl differs from .forgejo/vdlu/PROVENANCE.json"
}
# T5: preflight [8] flags a personal token handed to `gh release create` as GH_TOKEN (it looked at
# `token:` inputs only); the upstream release.yml (GH_TOKEN: github.token) still passes.
t_preflight_release_pat() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/.github/workflows"
    printf '%s\n' 'jobs:' '  r:' '    steps:' '      - name: publish' '        env:' \
        '          GH_TOKEN: ${{ secrets.MY_PAT }}' '        run: gh release create v1 x.zip' > "$W/pf/.github/workflows/rel.yml"
    out=$(pf_run "$W/pf")
    expect_has "$out" "custom release token in rel.yml" || return 1
    rm "$W/pf/.github/workflows/rel.yml"; cp "$REPO/.github/workflows/release.yml" "$W/pf/.github/workflows/"
    out=$(pf_run "$W/pf")
    expect_has "$out" "no draft, no PAT"
}
# repack-baseline.sh packs HEAD plus working changes (a temporary index) but took the 0755 modes from
# the real index: an executable not yet staged was packed 0644. The pack/sign tools are stubs; the
# pack stub records the modes it was given. Needs bash, python3 and git.
t_repack_baseline_modes() {
    for _t in bash python3 git; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    _r=$W/rb; mkdir -p "$_r/scripts" "$_r/module" "$_r/p"
    cp "$REPO/scripts/repack-baseline.sh" "$_r/scripts/"
    printf 'version=v1.00\nversionCode=10000\n' > "$_r/module/module.prop"
    for _f in LICENSE NOTICE THIRD-PARTY-NOTICES.md; do echo x > "$_r/$_f"; done
    (cd "$_r" && git init -q && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -qm seed) || { fail "fixture repo"; return 1; }
    printf '#!/bin/sh\necho new\n' > "$_r/module/new.sh"; chmod 755 "$_r/module/new.sh"
    printf '%s\n' 'import os, stat, sys' 'm = os.path.join(sys.argv[1], "new.sh")' \
        'open(sys.argv[-1], "w").write(oct(stat.S_IMODE(os.stat(m).st_mode)))' 'sys.exit(1)' > "$_r/p/pack"
    echo key > "$_r/p/key"; printf '#!/bin/sh\nexit 0\n' > "$_r/p/sign"; chmod 755 "$_r/p/sign"
    (cd "$_r" && VDLU_PACK="$_r/p/pack" VDLU_SIGN="$_r/p/sign" VDLU_KEY="$_r/p/key" \
        sh scripts/repack-baseline.sh --prev "$_r/p/mode") > "$W/out" 2>&1
    expect_eq "$(cat "$_r/p/mode" 2>/dev/null)" "0o755"
}
# T1: version.sh bump checks module/update.json before it writes anything: a missing update.json
# fails the bump with module.prop untouched (a rerun used to bump twice); a good one bumps both.
# B6: the two files change together or not at all. B7: a SUFFIX it cannot write safely is refused.
t_version_bump_atomic() {
    command -v bash >/dev/null 2>&1 || return 77
    _v=$W/vs; mkdir -p "$_v/.github/scripts" "$_v/module"
    cp "$REPO/.github/scripts/version.sh" "$_v/.github/scripts/"
    printf 'id=x\nversion=v1.13\nversionCode=10013\n' > "$_v/module/module.prop"
    (cd "$_v" && SCHEME=minor bash .github/scripts/version.sh bump) > "$W/out" 2>&1 && { fail "bump without update.json exited 0"; return 1; }
    expect_eq "$(cat "$_v/module/module.prop")" "$(printf 'id=x\nversion=v1.13\nversionCode=10013')" || return 1
    printf '{\n  "zipUrl": "https://example.invalid/v1.13/x-v1.13.zip"\n}\n' > "$_v/module/update.json"
    (cd "$_v" && SCHEME=minor bash .github/scripts/version.sh bump) > "$W/out" 2>&1 || { fail "bump failed: $(tr '\n' ' ' < "$W/out")"; return 1; }
    expect_has "$(cat "$_v/module/module.prop")" "versionCode=100014" || return 1
    expect_has "$(cat "$_v/module/update.json")" "x-v1.14.zip" || return 1
    # B6: an update.json the bump cannot write in place (here read-only) does not leave module.prop
    # bumped next to the old update.json: both are renamed into place, or neither changes
    chmod 444 "$_v/module/update.json"
    (cd "$_v" && SCHEME=minor bash .github/scripts/version.sh bump) > "$W/out" 2>&1
    _p=$(sed -n 's/^versionCode=//p' "$_v/module/module.prop"); _u=$(cat "$_v/module/update.json")
    case "$_p:$_u" in 100014:*x-v1.14.zip*|100015:*x-v1.15.zip*) : ;; *) fail "module.prop $_p next to update.json: $_u"; return 1 ;; esac
    expect_eq "$(ls "$_v/module" | grep -c '\.tmp\.')" 0 || return 1
    # B7: a SUFFIX with characters the bump writes unescaped (sed and JSON) is refused, nothing written
    chmod 644 "$_v/module/update.json"; _pp=$(cat "$_v/module/module.prop"); _uu=$(cat "$_v/module/update.json")
    (cd "$_v" && SCHEME=minor SUFFIX='-a&b"c' bash .github/scripts/version.sh bump) > "$W/out" 2>&1 && { fail "SUFFIX with & and \" accepted"; return 1; }
    expect_eq "$(cat "$_v/module/module.prop")" "$_pp" || return 1
    expect_eq "$(cat "$_v/module/update.json")" "$_uu"
}
# version.sh derives versionCode from the version name: its read of this repo's module.prop gives the
# versionCode module.prop holds (the fleet scheme, major*100000 + counter*100 + patch), and the minor
# scheme gives major*100000 + minor as its header states. Needs bash.
t_version_scheme_codes() {
    command -v bash >/dev/null 2>&1 || return 77
    _v=$W/vs; mkdir -p "$_v/.github/scripts" "$_v/module"
    cp "$REPO/.github/scripts/version.sh" "$_v/.github/scripts/"
    cp "$REPO/module/module.prop" "$_v/module/"
    out=$(cd "$_v" && bash .github/scripts/version.sh read 2>&1) || { fail "read: $out"; return 1; }
    expect_has "$out" "versionCode=$(sed -n 's/^versionCode=//p' "$REPO/module/module.prop")" || return 1
    printf 'id=x\nversion=v1.09\nversionCode=1\n' > "$_v/module/module.prop"
    out=$(cd "$_v" && SCHEME=minor bash .github/scripts/version.sh read 2>&1) || { fail "minor read: $out"; return 1; }
    expect_has "$out" "versionCode=100009"
}
# T2: tools/gen-update-json.sh refuses a module.prop without a numeric versionCode instead of
# writing an update.json that is not JSON and exiting 0; a good module.prop gives valid JSON.
t_gen_update_json_checks() {
    command -v python3 >/dev/null 2>&1 || return 77
    _g=$W/gu; mkdir -p "$_g/tools" "$_g/module"
    cp "$REPO/tools/gen-update-json.sh" "$_g/tools/"
    printf 'version=v1.13\n' > "$_g/module/module.prop"
    sh "$_g/tools/gen-update-json.sh" > "$W/out" 2>&1 && { fail "no versionCode exited 0"; return 1; }
    [ -e "$_g/module/update.json" ] && { fail "update.json written"; return 1; }
    printf 'versionCode=10013\n' > "$_g/module/module.prop"
    sh "$_g/tools/gen-update-json.sh" > "$W/out" 2>&1 && { fail "no version exited 0"; return 1; }
    [ -e "$_g/module/update.json" ] && { fail "update.json written without a version"; return 1; }
    printf 'version=v1.13\nversionCode=10013\n' > "$_g/module/module.prop"
    sh "$_g/tools/gen-update-json.sh" > "$W/out" 2>&1 || { fail "good module.prop failed"; return 1; }
    expect_eq "$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["versionCode"])' "$_g/module/update.json")" 10013
}
# T9: wiki-sync.yml's push paths cover every file gen_wiki.sh renders from: wiki.conf, the README
# taglines, and each English doc it takes from the repository root (docs/ holds no English copy)
# or adds through WIKI_EXTRA_DOCS. The lists come from wiki.conf and the tree. Needs python3.
t_wiki_sync_paths() {
    command -v python3 >/dev/null 2>&1 || return 77
    python3 -I - "$REPO" > "$W/out" 2>&1 <<'PY' || { fail "$(tr '\n' ' ' < "$W/out")"; return 1; }
import fnmatch, os, re, shlex, sys
root = sys.argv[1]
conf = {}
for l in open(os.path.join(root, ".github/scripts/wiki.conf")):
    m = re.match(r'^([A-Z_]+)=(.*)$', l.strip())
    if m:
        conf[m.group(1)] = " ".join(shlex.split(m.group(2)))
need = [".github/scripts/wiki.conf", ".github/scripts/gen_wiki.sh", "README.md"]
need += sorted(f for f in os.listdir(root) if re.match(r"README\.[a-z]{2}\.md$", f))[:1]
for b in (conf.get("WIKI_DOC_ORDER", "") + " " + conf.get("WIKI_EXTRA_DOCS", "")).split():
    if not os.path.exists(os.path.join(root, "docs", b + ".md")) and os.path.exists(os.path.join(root, b + ".md")):
        need.append(b + ".md")
pats, inp = [], False
for l in open(os.path.join(root, ".github/workflows/wiki-sync.yml")):
    if re.match(r"^    paths:\s*$", l):
        inp = True; continue
    if inp:
        m = re.match(r"^      - '([^']+)'\s*$", l)
        if m:
            pats.append(m.group(1)); continue
        if re.match(r"^      #", l):
            continue
        break
miss = [f for f in need if not any(fnmatch.fnmatchcase(f, p) for p in pats)]
sys.exit("not in wiki-sync paths: " + " ".join(miss)) if miss else print("ok", len(need), pats)
PY
}
# the ./configure command of scripts/build.sh with its backslash-continued lines joined; the flags are
# matched as whole words (" --disable-utmp "): --disable-utmpx alone must not pass for --disable-utmp
build_configure_cmd() {
    awk '/^[[:space:]]*\.\/configure /{f=1} f{printf "%s ", $0; if ($0 !~ /\\$/) exit}' "$REPO/scripts/build.sh"
}
# build.sh: Dropbear's configure enables utmp when the BUILD host has /var/run/utmp, so the same
# source gave different vddropbear bytes on different machines; the configure line disables it
t_build_configure_no_utmp() {
    _l=$(build_configure_cmd) && [ -n "$_l" ] || { fail "no configure line"; return 1; }
    expect_has " $_l " " --disable-utmp "
}
# Android 7-10: bionic gives root the login shell /system/bin/sh and there is no /etc/shells, so
# Dropbear's shell check (svr-auth.c) refused every login; patch 0005 accepts that shell on Android
t_dropbear_android_shell() {
    grep -q '^+#ifdef __ANDROID__' "$REPO/patches/0005-android-system-shell.patch" || { fail "patch 0005 missing"; return 1; }
    for _a in arm64-v8a armeabi-v7a x86 x86_64; do
        grep -a -F -q /system/bin/sh "$REPO/module/bin/$_a/vddropbear" || { fail "$_a vddropbear lacks /system/bin/sh"; return 1; }
    done
}
# build-bundles.sh: rsync's configure took the daemon's default group from the BUILD host's /etc/group
# (nobody or nogroup) and remsh from its PATH, so the same source gave different rsync bytes per host
t_build_rsync_host_probes_pinned() {
    _b=$(sed -n '/^  ( cd "\$RSRC"/,/^    make /p' "$REPO/scripts/build-bundles.sh")
    [ -n "$_b" ] || { fail "no rsync configure block"; return 1; }
    expect_has "$_b" "--with-nobody-group=nogroup" && expect_has "$_b" "ac_cv_prog_HAVE_REMSH=0"
}
# build.sh: Dropbear's configure turned wtmp on when the BUILD host had /var/log/wtmp, and lastlog is on
# with the NDK's /var/log/lastlog; Android has no /var/log, so the daemon only logged a failed open per
# PTY login/logout. Both are disabled, and the committed vddropbear binaries are built that way.
t_build_configure_no_wtmp_lastlog() {
    _l=$(build_configure_cmd) && [ -n "$_l" ] || { fail "no configure line"; return 1; }
    expect_has " $_l " " --disable-wtmp " && expect_has " $_l " " --disable-lastlog " || return 1
    for _a in arm64-v8a armeabi-v7a x86 x86_64; do
        ! grep -a -q -E '/var/log/(wtmp|lastlog)' "$REPO/module/bin/$_a/vddropbear" || { fail "$_a vddropbear still records wtmp/lastlog"; return 1; }
    done
}
# --- cases: a damaged zip or a full disk at flash time (F2) ----------------------
# flash_tools: $W/fl/unzip answers as the busybox unzip the root managers run (archival/unzip.c): it walks
# the central directory, reads flags, method, crc and sizes from each local header, and dies with exit 1 at the
# first entry it cannot unpack: what it wrote so far stays, a cut-short file too, and nothing after it
# is written (Info-ZIP's unzip goes on with the next file, so the host's own is no stand-in here).
# $W/fl/installer is the part of the managers' install_module (Magisk util_functions.sh, KernelSU and
# APatch installer.sh) that unpacks the zip and sources customize.sh; unzip's exit status is not looked at.
# $W/fl/whole.py <zip> <module dir>: silent when every file of the zip but META-INF is there with the zip's
# bytes and nothing else is, else it prints what is wrong. Returns 77 when a tool is missing.
flash_tools() {
    for _t in bash python3 zip unzip; do command -v "$_t" >/dev/null 2>&1 || return 77; done
    mkdir -p "$W/fl"
    cat > "$W/fl/unzip.py" <<'PY'
import fnmatch, os, struct, sys, zlib
def die(m):
    sys.stdout.flush(); sys.stderr.write("unzip: " + m + "\n"); sys.exit(1)
flags, base, src, want, skip = set(), None, None, [], []
args = sys.argv[1:]
while args:
    a = args.pop(0)
    if a.startswith("-") and len(a) > 1:
        for k, c in enumerate(a[1:], 2):
            if c == "d":
                base = a[k:] or (args.pop(0) if args else die("usage")); break
            if c not in "lnotpqxjvK": die("invalid option -- '%s'" % c)
            flags.add(c)
    elif src is None: src = a
    else: (skip if "x" in flags else want).append(a)
if src is None: die("usage")
try: b = open(src, "rb").read()
except OSError: die("can't open %s[.zip]" % src)
if base:
    try: os.mkdir(base)
    except OSError: pass
    try: os.chdir(base)
    except OSError as e: die("can't change directory to '%s': %s" % (base, e.strerror))
def take(p, n):
    if p + n > len(b): die("short read")
    return b[p:p + n]
listing, quiet = flags & {"l", "v"}, flags & {"q", "p", "t"}
if not quiet: print("Archive:  " + src)
end = b.rfind(b"PK\5\6")
if end < 0: die("short read")
cd, n, total = struct.unpack("<I", take(end + 16, 4))[0], 0, 0
while take(cd, 4) != b"PK\5\6":
    c = take(cd + 4, 42)
    nl, el, cl = struct.unpack("<3H", c[24:30])
    attr, off = struct.unpack("<2I", c[34:42])
    cd += 46 + nl + el + cl
    _, fl, method, tm, dt, crc, csize, usize, nl, el = struct.unpack("<5H3I2H", take(off + 4, 26))
    if fl & 8: crc, csize, usize = struct.unpack("<3I", c[12:24])
    if fl & 1: die("zip flag 1 (encryption) is not supported")
    if nl > 0xfff: die("bad archive")
    name = os.fsdecode(take(off + 30, nl))
    pos, mode = off + 30 + nl + el, attr >> 16 if c[1] == 3 else 0o666
    if any(fnmatch.fnmatchcase(name, p) for p in skip) or want and not any(fnmatch.fnmatchcase(name, p) for p in want): continue
    n += 1; total += usize
    if listing:
        print("%9u  %02u-%02u-%04u %02u:%02u   %s" % (usize, dt >> 5 & 15, dt & 31, (dt >> 9) + 1980, tm >> 11, tm >> 5 & 63, name)); continue
    if "t" in flags: fd = os.open("/dev/null", os.O_WRONLY)
    elif "p" in flags: fd = 1
    else:
        if "j" in flags: name = os.path.basename(name)
        if not name: continue
        try:
            if name.endswith("/"): os.makedirs(name, mode & 0o777, exist_ok=True); continue
            if os.path.dirname(name): os.makedirs(os.path.dirname(name), exist_ok=True)
            if os.path.lexists(name) and "o" not in flags: continue
            fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, mode & 0o777)
        except OSError as e: die("can't open '%s': %s" % (name, e.strerror))
        if not quiet: print("  inflating: " + name)
    def put(d):
        while d:
            try: d = d[os.write(fd, d):]
            except OSError as e: die("write error: " + e.strerror)
    if method == 0: put(take(pos, usize))   # the crc of a stored entry is not checked
    elif method == 8:
        z, got, size = zlib.decompressobj(-15), 0, 0
        for i in range(0, csize, 4096):
            try: d = z.decompress(b[pos + i:pos + min(i + 4096, csize)])
            except zlib.error: die("inflate error")
            got, size = zlib.crc32(d, got), size + len(d); put(d)
        if not z.eof: die("inflate error")
        if got != crc: die("crc error")
        if size != usize: sys.stderr.write("unzip: bad length\n")
    else: die("unsupported method %u" % method)
    if fd != 1: os.close(fd)
if listing and not quiet: print(" --------                     -------\n%9u                     %u files" % (total, n))
PY
    printf '#!/bin/sh\nexec "%s" -I "%s/fl/unzip.py" "$@"\n' "$(command -v python3)" "$W" > "$W/fl/unzip"
    chmod 755 "$W/fl/unzip"
    cat > "$W/fl/whole.py" <<'PY'
import os, sys, zipfile
z, d = zipfile.ZipFile(sys.argv[1]), sys.argv[2]
want = {i.filename for i in z.infolist() if not i.is_dir() and not i.filename.startswith("META-INF/")}
mark = "vdlu/flashed"    # what the installer leaves for the engine, not a file of the zip
have = {os.path.relpath(os.path.join(r, f), d) for r, _, fs in os.walk(d) for f in fs}
if mark in want: print("the zip itself holds", mark)
want.add(mark)
bad = [n for n in sorted((want & have) - {mark}) if z.read(n) != open(os.path.join(d, n), "rb").read()]
if want != have or bad:
    print("%d of %d files; missing %s, extra %s, different %s" % (len(want & have), len(want), sorted(want - have)[:3], sorted(have - want)[:3], bad[:3]))
PY
    cat > "$W/fl/installer" <<'EOF'
umask 022
ui_print() { echo "$1"; }
abort() { ui_print "$1"; rm -rf "$MODPATH"; exit 1; }
grep_prop() { sed -n "s/^$1=//p" "$2" | head -n 1; }
set_perm() { :; }
set_perm_recursive() { :; }
ZIPFILE=$FL_ZIP MODPATH=$FL_MOD
case "$FL_BY" in ksu) KSU=true; export ZIPFILE KSU ;; apatch) APATCH=true; export ZIPFILE APATCH ;; esac   # Magisk exports none
rm -rf "$MODPATH"; mkdir -p "$MODPATH"
unzip -o "$ZIPFILE" customize.sh -d "$MODPATH" >&2
unzip -o "$ZIPFILE" -x 'META-INF/*' -d "$MODPATH" >&2
[ -z "$FL_FREE" ] || rm -f "$FL_FREE"   # another process frees space in between
[ -f "$MODPATH/customize.sh" ] && . "$MODPATH/customize.sh"
echo "- Done (installer)"
exit 0
EOF
}
# flash_zip <zip> [magisk|ksu|apatch]: flashes <zip> into $W/flashed-mod; FO = its output, FR = its exit status
flash_zip() {
    FO=$(env -u ZIPFILE -u MODPATH FL_ZIP="$1" FL_MOD="$W/flashed-mod" FL_BY="${2:-magisk}" FL_FREE= PATH="$W/fl:$PATH" \
        sh "$W/fl/installer" 2>"$W/flash.err"); FR=$?
}
gate_said() { printf '%s\n' "$FO" | grep -iE 'sha256|integrity|abort|whole' | tr '\n' ' '; }
# flash_ok <label> <zip>: the last flash_zip installed the whole <zip> and says "integrity verified"
flash_ok() {
    expect_eq "$FR" 0 && expect_has "$FO" "integrity verified" && expect_eq "$(python3 -I "$W/fl/whole.py" "$2" "$W/flashed-mod")" "" \
        || { fail "[$1] $(gate_said)$(tail -n 1 "$W/flash.err")"; return 1; }
}
# flash_refused <label>: the last flash_zip was aborted: exit status not 0, no module left, nothing called verified
flash_refused() {
    case "$FR:$FO" in 0:*|*"integrity verified"*) ;; *) [ -e "$W/flashed-mod" ] || return 0 ;; esac
    fail "[$1] not refused: exit $FR, $(find "$W/flashed-mod" -type f 2>/dev/null | wc -l | tr -d ' ') files installed, service.sh $([ -f "$W/flashed-mod/service.sh" ] && echo there || echo missing); $(grep '^unzip: ' "$W/flash.err" | tail -n 1); the flash said: $(gate_said)"
}
# zip_damage <zip> <out> <entry> <data|crc|flags>: a copy with one byte changed: in the middle of the entry's
# data, or in the crc or the flags field of its local header
zip_damage() {
    python3 -I - "$@" <<'PY'
import struct, sys, zipfile
src, dst, name, what = sys.argv[1:]
b = bytearray(open(src, "rb").read()); i = zipfile.ZipFile(src).getinfo(name); h = i.header_offset
n, e = struct.unpack("<HH", b[h + 26:h + 30])
b[{"data": h + 30 + n + e + i.compress_size // 2, "crc": h + 14, "flags": h + 6}[what]] ^= 1
open(dst, "wb").write(b)
PY
}
# refuse_damaged <zip> <"entry:field">...: one flash of <zip> per damaged byte, each must be refused
refuse_damaged() {
    _z=$1 _bad=0; shift
    for _e; do
        zip_damage "$_z" "$W/bad.zip" "${_e%:*}" "${_e##*:}" || { fail "zip_damage $_e"; return 1; }
        flash_zip "$W/bad.zip"; flash_refused "$_e" || _bad=1
    done
    return $_bad
}
# a zip with one damaged byte in a file's data (a bad download): Magisk's unzip stops there and everything
# after it is missing. The flash is refused wherever the byte is: an early binary, service.sh in the
# middle, the last file of the zip. Needs bash, python3, zip, unzip (else SKIP).
t_gate_damaged_file_refused() {
    flash_tools || return $?
    build_zip "$W/out" || return 1
    flash_zip "$W/out/module.zip"; flash_ok "undamaged" "$W/out/module.zip" || return 1
    _last=$(unzip -Z1 "$W/out/module.zip" | grep -v -e '/$' -e '\.sha256$' | tail -n 1)
    refuse_damaged "$W/out/module.zip" bin/arm64-v8a/vddropbear:data service.sh:data "$_last:data"
}
# the damaged byte is in an entry's header: unzip stops before it creates that file, or after it wrote it whole,
# so every file on the disk matches its companion while the rest of the module is missing. Needs what the
# case above needs.
t_gate_damaged_header_refused() {
    flash_tools || return $?
    build_zip "$W/out" || return 1
    refuse_damaged "$W/out/module.zip" service.sh:flags service.sh.sha256:crc webroot/index.html:flags
}
# the zip as released (version set, signed baseline.json added by the release step) with one damaged byte is
# refused like the built one, also when the byte is in that baseline.json. Needs what the release cases need.
t_gate_damaged_release_refused() {
    flash_tools || return $?
    release_setup || return $?
    release_run rel || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    refuse_damaged "$F/asset.zip" service.sh:data vdlu/baseline.json:data
}
# the disk fills up while flashing: a real file system of a given size (tmpfs, in a user and mount namespace of
# its own). A flash that ends well has installed every file and verified it; any other one is aborted.
# Sizes: half the unpacked module; one page less than it needs, exactly that, one and two pages more; and
# half of it again on a disk that has room when the check starts (one page, 64 KiB), because
# another process deleted a file. Needs unshare with user namespaces and mount (else SKIP).
t_gate_full_disk_refused() {
    flash_tools || return $?
    mkdir -p "$W/disk"
    unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    build_zip "$W/out" || return 1
    # ondisk: the KiB the unpacked zip takes; ondisk <size KiB> <KiB a file of another process holds and frees>: a flash
    cat > "$W/fl/ondisk" <<'EOF'
D=$W/disk
mount -t tmpfs -o size="${1:-65536}k" none "$D" || exit 99
if [ "$#" = 0 ]; then
    unzip -o "$FL_ZIP" -x 'META-INF/*' -d "$D/m" >/dev/null 2>&1 || exit 99
    df -Pk "$D" | awk 'END { print $3 }'; exit 0
fi
mkdir -p "$D/root/data/adb"
[ "$2" = 0 ] || dd if=/dev/zero of="$D/cache" bs=1024 count="$2" 2>/dev/null
FL_FREE=$D/cache VDDB_ROOT=$D/root FL_MOD=$D/mod FL_BY=magisk; export FL_FREE VDDB_ROOT FL_MOD FL_BY
sh "$W/fl/installer" 2> "$W/flash.err"; rc=$?
[ "$rc" != 0 ] || { w=$(python3 -I "$W/fl/whole.py" "$FL_ZIP" "$D/mod"); [ -z "$w" ] || echo "NOT WHOLE: $w"; }
exit "$rc"
EOF
    ondisk() { env -u ZIPFILE -u MODPATH FL_ZIP="$W/out/module.zip" W="$W" PATH="$W/fl:$PATH" unshare -Urm sh "$W/fl/ondisk" "$@"; }
    _u=$(ondisk) && [ "$_u" -gt 1024 ] || { fail "size of the unpacked zip: [$_u]"; return 1; }
    FO=$(ondisk $((_u + 4096)) 0); FR=$?   # with room to spare this disk takes the zip
    expect_eq "$FR" 0 && expect_has "$FO" "integrity verified" && expect_not "$FO" "NOT WHOLE" || return 1
    _bad=0
    for _s in "$((_u / 2)) 0" "$((_u - 4)) 0" "$_u 0" "$((_u + 4)) 0" "$((_u + 8)) 0" "$((_u / 2)) 4" "$((_u / 2)) 64"; do
        FO=$(ondisk $_s); FR=$?
        [ "$FR" != 99 ] || { fail "mount"; return 1; }
        case "$FR:$FO" in
            0:*"NOT WHOLE"*) ;;
            0:*"integrity verified"*) continue ;;
            0:*|*"integrity verified"*) ;;
            *) continue ;;
        esac
        fail "[disk of ${_s% *} KiB for $_u KiB, ${_s#* } KiB freed after unzip] exit $FR: $(gate_said)"; _bad=1
    done
    return $_bad
}
# an undamaged zip, as built and as released (version set, signed baseline.json added), flashes on Magisk,
# KernelSU and APatch: every file there with its bytes, "integrity verified"; the build's check for orphan
# and uncovered files passes on both. Needs what the release cases need.
t_gate_good_zip_all_managers() {
    flash_tools || return $?
    release_setup || return $?
    release_run rel || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    unzip -Z1 "$F/asset.zip" | grep -qx vdlu/baseline.json || { fail "released zip has no baseline.json"; return 1; }
    for _z in "$W/out/module.zip" "$F/asset.zip"; do
        for _m in magisk ksu apatch; do flash_zip "$_z" "$_m"; flash_ok "$_m ${_z##*/}" "$_z" || return 1; done
        out=$(sh "$REPO/.github/scripts/zip-orphan-check.sh" "$_z" 2>&1) || { fail "$out"; return 1; }
    done
}
# a zip with the files of one ABI only: build() makes it from a tree and provenance files that name only that
# ABI; it flashes as verified. Needs bash, python3, zip, unzip (else SKIP).
t_gate_one_abi_zip() {
    flash_tools || return $?
    cat > "$W/prune.py" <<'PY'
import json, os, shutil
keep = "arm64-v8a"
for d in ("bin", "vdlu/verify"):
    for a in os.listdir(d):
        if os.path.isdir(f"{d}/{a}") and a != keep: shutil.rmtree(f"{d}/{a}")
p = json.load(open("bin/PROVENANCE.json"))
for m in p["binaries"].values(): m["abi"] = {keep: m["abi"][keep]}
json.dump(p, open("bin/PROVENANCE.json", "w"))
q = "../.forgejo/vdlu/PROVENANCE.json"; p = json.load(open(q))
p["files"] = {k: v for k, v in p["files"].items() if not k.startswith("curl/") or k.split("/")[1] == keep}
json.dump(p, open(q, "w"))
PY
    BUILD_EDIT="python3 -I '$W/prune.py'" build_zip "$W/out" || return 1
    expect_eq "$(unzip -Z1 "$W/out/module.zip" | sed -n 's|^bin/\([^/]*\)/$|\1|p')" arm64-v8a || return 1
    flash_zip "$W/out/module.zip"; flash_ok "arm64-v8a only" "$W/out/module.zip"
}
# a flash environment without `sha256sum -c` (an applet that knows no -c, or no sha256sum at all) still
# installs the whole undamaged zip, says that it was not checked and does not call it verified.
# Needs bash, python3, zip, unzip (else SKIP).
t_gate_no_sha256sum_check() {
    flash_tools || return $?
    build_zip "$W/out" || return 1
    printf '#!/bin/sh\nfor a; do case "$a" in --check|-c) echo "sha256sum: invalid option -- c" >&2; exit 1 ;; esac; done\nexec "%s" "$@"\n' \
        "$(command -v sha256sum)" > "$W/no-c"
    printf '#!/bin/sh\necho "sha256sum: not found" >&2; exit 127\n' > "$W/no-tool"
    for _k in no-c no-tool; do
        cp "$W/$_k" "$W/fl/sha256sum"; chmod 755 "$W/fl/sha256sum"
        flash_zip "$W/out/module.zip"
        expect_eq "$FR" 0 && expect_eq "$(python3 -I "$W/fl/whole.py" "$W/out/module.zip" "$W/flashed-mod")" "" \
            && expect_not "$FO" "integrity verified" || { fail "[$_k] $(gate_said)"; return 1; }
        printf '%s\n' "$FO" | grep -qiE 'skip|not checked|not verified' || { fail "[$_k] not said that nothing was checked: $FO"; return 1; }
    done
}
# file names with spaces flash as verified; with such a file changed, or missing while its companion is
# there, the flash is refused, and the good zip still flashes after that; the self tests of the gate and of
# zip-orphan-check.sh pass (the gate's one also has the dir that cannot be written to, unless run as
# root). Needs bash, python3, zip, unzip (else SKIP).
t_gate_spaces_and_self_tests() {
    flash_tools || return $?
    for _s in module/.vd/sha256-gate.sh .github/scripts/zip-orphan-check.sh; do
        cp "$REPO/$_s" "$W/st.sh"; chmod 755 "$W/st.sh"
        out=$(TMPDIR=$W sh "$W/st.sh" --self-test 2>&1); rc=$?
        expect_eq "$rc" 0 && expect_has "$out" "SELF-TEST OK" || { fail "$_s: $out"; return 1; }
    done
    BUILD_EDIT='mkdir "webroot/my dir" && echo one > "webroot/my dir/a  file.txt" && echo two > "webroot/ lead.txt"' build_zip "$W/out" || return 1
    flash_zip "$W/out/module.zip"; flash_ok "names with spaces" "$W/out/module.zip" || return 1
    for _k in changed missing; do
        python3 -I - "$W/out/module.zip" "$W/bad.zip" "webroot/my dir/a  file.txt" "$_k" <<'PY' || { fail "repack"; return 1; }
import sys, zipfile
src, dst, name, how = sys.argv[1:]
z = zipfile.ZipFile(src)
with zipfile.ZipFile(dst, "w") as o:
    for i in z.infolist():
        if i.filename != name: o.writestr(i, z.read(i))
        elif how == "changed": o.writestr(i, b"0ne\n")
PY
        flash_zip "$W/bad.zip"; flash_refused "$_k" || return 1
    done
    flash_zip "$W/out/module.zip"; flash_ok "the good zip after refused ones" "$W/out/module.zip"
}
# a phone that runs the release in the repo's own feed (its tree put together from .forgejo/vdlu-feed) takes the
# feed the release step makes from this tree: every file is the new release's (but vdlu/ and the other ABIs'
# bin/, which the engine leaves alone), versionCode too, and the next check finds nothing to do. The signature check is a stub that accepts all (the old feed is signed with the
# owner's key). Needs what the release cases need.
t_vdlu_feed_updates_published_release() {
    release_setup || return $?
    mkdir -p "$W/seed0/.forgejo" "$W/new"
    cp "$REPO/.forgejo/update.json" "$W/seed0/.forgejo/"; cp -R "$REPO/.forgejo/vdlu-feed" "$W/seed0/.forgejo/"
    SEED_DIR=$W/seed0 release_run rel || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    git --git-dir="$RD/forge/owner/repo.git" archive main .forgejo/vdlu-feed | tar -x -C "$W/new"
    _nf=$W/new/.forgejo/vdlu-feed
    vdlu_setup; cp "$MD/vdlu/ed25519-mini" "$W/accept-all"; rm -rf "$MD"; mkdir -p "$MD"
    python3 -I - "$REPO/.forgejo/vdlu-feed" "$MD" > "$W/py" 2>&1 <<'PY' || { fail "$(tail -n 1 "$W/py")"; return 1; }
import gzip, hashlib, json, os, sys
feed, d = sys.argv[1:]
for f in json.load(open(feed + "/manifest.json"))["files"]:
    p, b = os.path.join(d, f["path"]), os.path.join(feed, "blobs", f["sha256"])
    data = gzip.open(b + ".gz").read() if f["enc"] == "gz" else open(b, "rb").read()
    assert hashlib.sha256(data).hexdigest() == f["sha256"], f["path"]
    os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "wb").write(data); os.chmod(p, int(f["mode"], 8))
PY
    mkdir -p "$MD/vdlu/keyring"   # the feed never holds the keyring and the verifier: they come from the flash
    cp "$W/accept-all" "$MD/vdlu/ed25519-mini"; cp "$W/keys/test-2026.pub" "$MD/vdlu/keyring/"
    cp "$REPO/.forgejo/vdlu-feed/manifest.json" "$VD/current.json"
    sed -i "s|^source=.*|source=file://$_nf|" "$VD/config"
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 || { fail "update: $out"; return 1; }
    python3 -I - "$_nf/manifest.json" "$MD" > "$W/py" 2>&1 <<'PY' || { fail "$(tail -n 1 "$W/py")"; return 1; }
import hashlib, json, os, sys
m, d = json.load(open(sys.argv[1])), sys.argv[2]
mine = [f for f in m["files"] if not f["path"].startswith(("vdlu/", "bin/arm", "bin/x86/"))]
bad = [f["path"] for f in mine if not os.path.isfile(os.path.join(d, f["path"]))
       or hashlib.sha256(open(os.path.join(d, f["path"]), "rb").read()).hexdigest() != f["sha256"]]
sys.exit("not the new release's: " + " ".join(bad[:5])) if bad else None
PY
    expect_eq "$(sed -n 's/^versionCode=//p' "$MD/module.prop")" "$(sed -n 's/.*"version":\([0-9]*\),.*/\1/p' "$_nf/manifest.json")" || return 1
    out=$(veng check 2>&1); expect_has "$out" '{"update":false,'
}
# --- net_policy: which network the updater may load over -------------------------
# vnet_setup: version 1 installed, version 2 in an https feed, on a phone described by vnet. The stand-ins
# answer as Android does: `ip` with the rules and the per-network tables netd makes (RouteController.cpp,
# Android 8 and 16: the uids 0-99999 go into the VPN, the rule "fwmark 0x0/0xffff" names the network Android
# uses as the default one), `dumpsys connectivity` with that network's number, `curl` with the feed while there
# is a network. curl.log has "<default network> <url>" per request; $W/loud whatever else would send or wake.
vnet_setup() {
    rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/v1" "$W/v2"; rm -f "$W/curl.log" "$W/net.next" "$W/loud"; vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2; : > "$W/curl.log"
    sed -i 's|^source=.*|source=https://feed.example.invalid/f|' "$VD/config"
    cat > "$STUB/curl" <<EOF
#!/bin/sh
o=""; u=""; p=""
for a in "\$@"; do [ "\$p" = -o ] && o=\$a; p=\$a; u=\$a; done
. "$W/net"; echo "\$DEF \$u" >> "$W/curl.log"
[ "\$DEF" != none ] || { echo "curl: (6) Could not resolve host" >&2; exit 6; }
cp "$W/feed/\${u#https://feed.example.invalid/f/}" "\$o" 2>/dev/null || exit 22
EOF
    { printf '#!/bin/sh\nW="%s"\n' "$W"; cat <<'EOF'; } > "$STUB/ip"
. "$W/net"
bad() { echo "$1" >&2; exit 255; }
next() { [ ! -f "$W/net.next" ] || mv "$W/net.next" "$W/net"; }    # the phone changes right after this answer
trap next EXIT
NETS=$DEF; [ "$DEF" != none ] || NETS=""; NETS="$NETS $ALSO"; IFS_=""; for n in $NETS; do case "$n" in v4-*) IFS_="$IFS_ ${n#v4-}" ;; esac; IFS_="$IFS_ $n"; done
[ "$MODE" != get ] || { [ "$#" = 3 ] && [ "$1 $2" = "route get" ]; } || bad "Object \"$1\" is unknown, try \"ip help\"."
F=4 ONE="" DET=""
while :; do case "$1" in
    -4) F=4 ;; -6) F=6 ;; -o|-oneline) ONE=1 ;; -d|-details) DET=1 ;; -s|-N|-n) : ;; -f|-family) shift; [ "$1" != inet6 ] || F=6 ;;
    -*) bad "Option \"$1\" is unknown, try \"ip -help\"." ;; *) break ;; esac; shift; done
obj=$1; [ "$#" = 0 ] || shift
no() { _i=0; for _n in $NETS; do [ "$_n" != "$1" ] && [ "${_n#v4-}" != "$1" ] || { echo "$_i"; return; }; _i=$((_i + 1)); done; }
# the routes of one interface in its own table, as `table all` shows them
own() {
    _b=$(($(no "$1") * 32)) _t="table $1 "; case " $NETS " in *" v4-$1 "*) _six=1 ;; *) _six="" ;; esac
    case "$1:$F" in
        v4-*:4) echo "default dev $1 ${_t}proto static scope link" ;;
        v4-*:6) : ;;
        *:6) [ -z "$_six" ] || echo "default via fe80::1 dev $1 ${_t}proto static metric 1024 pref medium" ;;
        *) [ -n "$_six" ] || printf '%s\n' "default via 192.0.2.$((_b + 1)) dev $1 ${_t}proto static" "192.0.2.$_b/27 dev $1 ${_t}proto static scope link" ;;
    esac
}
vpn() { [ -z "$VPN" ] || if [ "$F" = 4 ]; then echo "default dev $VPN table $VPN proto static scope link"; else echo "unreachable default dev lo table $VPN proto static metric 1024 pref medium"; fi; }
main() { [ "$F" = 6 ] || for n in $IFS_; do own "$n" | sed -n "/^192/{s/table [^ ]* //;s/static/kernel/;s/\$/ src 192.0.2.$(($(no "$n") * 32 + 5))/;p;}"; done; }
if [ "$MODE" = 8 ]; then set -- 10500 11000 12000 13000 14000 15000 16000 17000 19000 21000 22000 "$@"; else set -- 11000 12000 13000 16000 17000 18000 19000 20000 23000 28000 31000 "$@"; fi
oif=$1 loc=$2 sec=$3 exp=$4 out=$5 l1=$6 l2=$7 l3=$8 imp=$9; shift 9; fall=$1 dfl=$2; shift 2
rules() {
    r() { printf '%s:\tfrom all %s\n' "$1" "$2"; }
    r 0 "lookup local"; r 10000 "fwmark 0xc0000/0xd0000 lookup legacy_system"
    for n in $IFS_; do r $oif "iif lo oif $n uidrange 0-0 lookup $n"; done
    [ -z "$VPN" ] || { r $loc "iif $VPN lookup local_network"; r $sec "fwmark 0x0/0x20000 iif lo uidrange 0-99999 lookup $VPN"; r $sec "fwmark 0xc00c8/0xcffff lookup $VPN"; }
    r $exp "fwmark 0x10063/0x1ffff iif lo lookup local_network"
    for n in $IFS_; do r $exp "fwmark 0x1006$((4 + $(no "$n")))/0x1ffff iif lo lookup $n"; done
    [ -z "$VPN" ] || r $exp "fwmark 0x100c8/0x1ffff iif lo uidrange 0-99999 lookup $VPN"
    for n in $IFS_; do r $out "iif lo oif $n lookup $n"; done
    [ -z "$VPN" ] || r $out "iif lo oif $VPN uidrange 0-99999 lookup $VPN"
    r $l1 "fwmark 0x0/0x10000 lookup legacy_system"; r $l2 "fwmark 0x0/0x10000 lookup legacy_network"; r $l3 "fwmark 0x0/0x10000 lookup local_network"
    for n in $IFS_; do r $imp "fwmark 0x6$((4 + $(no "$n")))/0x1ffff iif lo lookup $n"; done
    [ "$DEF" = none ] || for n in $IFS_; do [ "${n#v4-}" = "${DEF#v4-}" ] || continue; [ -z "$VPN" ] || r $fall "fwmark 0xc8/0xffff lookup $n"; r $dfl "fwmark 0x0/0xffff iif lo lookup $n"; done
    r 32000 unreachable
}
get() {
    a="" m=0 o="" u=0
    while [ "$#" -gt 0 ]; do case "$1" in to) a=$2; shift ;; mark) m=$2; shift ;; oif|dev) o=$2; shift ;; uid) u=$2; shift ;; from|iif|ipproto) shift ;; *) a=$1 ;; esac; [ "$#" = 0 ] || shift; done
    case "$a" in '') bad "need at least a destination address" ;; *:*) F=6 ;; esac
    id=$((m & 0xffff)); w=""
    if [ -n "$o" ]; then w=$o
    elif [ -n "$VPN" ] && [ "$u" -le 99999 ] && { [ $((m & 0x20000)) = 0 ] || [ "$id" = 200 ]; }; then w=$VPN
    elif [ "$id" != 0 ]; then for n in $NETS; do [ $((100 + $(no "$n"))) != "$id" ] || w=$n; done
    elif [ "$DEF" != none ]; then w=$DEF; fi
    [ "$w" != "$VPN" ] || [ "$F" = 4 ] || { echo "RTNETLINK answers: No route to host" >&2; exit 2; }
    [ "$F" = 4 ] || w=${w#v4-}
    x=""; [ -z "$w" ] || if [ "$w" = "$VPN" ]; then x="dev $w table $w src 192.0.2.250"; else
        x=$(own "$w" | sed -n '/^default/{s/^default //;s/ proto.*//;p;}'); s=192.0.2.$(($(no "$w") * 32 + 5)); [ "$F" = 4 ] || s=2001:db8::5; [ -z "$x" ] || x="$x src $s"; fi
    [ -n "$x" ] || { echo "RTNETLINK answers: Network is unreachable" >&2; exit 2; }
    [ $((m)) = 0 ] || x="$x mark $m"; [ -n "$ONE" ] && sep='\' || sep='
'
    printf '%s\n' "$a $x uid $u $sep    cache "
}
show() {
    t="" d="" only=""
    while [ "$#" -gt 0 ]; do case "$1" in table) t=$2; shift ;; dev|oif) d=$2; shift ;; default|0/0|0.0.0.0/0|::/0) only=1 ;; esac; [ "$#" = 0 ] || shift; done
    case " main all 0 $IFS_ $VPN " in *" ${t:-main} "*) : ;; *) bad "Error: argument \"$t\" is wrong: table id value is invalid" ;; esac
    case "$t" in ''|main) main ;; all|0) vpn; for n in $IFS_; do own "$n"; done; main ;; "$VPN") vpn | sed "s/ table $t / /" ;; *) own "$t" | sed "s/ table $t / /" ;; esac \
        | { [ -z "$only" ] && cat || grep default; } | { [ -z "$d" ] && cat || sed -n "s/ dev $d / /p"; }
}
links() { # addr|link [name]
    k=$1; shift; want=""; for a; do case "$a" in show|list|ls|dev|up) : ;; *) want=$a ;; esac; done
    case " $IFS_ $VPN lo " in *" ${want:-lo} "*) : ;; *) echo "Device \"$want\" does not exist." >&2; exit 1 ;; esac
    i=0; for n in lo $IFS_ $VPN; do
        i=$((i + 1)); [ -z "$want" ] || [ "$n" = "$want" ] || continue
        case "$n" in lo) f=LOOPBACK h="link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00" ;; wlan*|eth*|usb*|seth*) f=BROADCAST,MULTICAST h="link/ether 02:00:00:00:00:00 brd ff:ff:ff:ff:ff:ff" ;; v4-*|"$VPN") f=POINTOPOINT,NOARP h="link/none" ;; *) f=NOARP h="link/rawip" ;; esac
        echo "$i: $n: <$f,UP,LOWER_UP> mtu 1500 qdisc noqueue state UNKNOWN group default qlen 1000"; echo "    $h"
        [ -z "$DET" ] || case "$n" in tun*|v4-*) echo "    tun" ;; wg*) echo "    wireguard" ;; esac
        [ "$k" = link ] || case "$n" in lo) echo "    inet 127.0.0.1/8 scope host lo" ;; "$VPN") echo "    inet 192.0.2.250/32 scope global $n" ;; *) echo "    inet 192.0.2.$(($(no "$n") * 32 + 5))/27 scope global $n" ;; esac
    done | if [ -n "$ONE" ]; then awk '/^[0-9]/{if(l!="")print l; l=$0; next} {l=l "\\" $0} END{print l}'; else cat; fi
}
case "$obj" in
    ru|rul|rule|rules) case "$*" in *table\ *|*lookup\ *) rules | grep " lookup ${*##* }\$" ;; *) rules ;; esac ;;
    r|ro|rou|rout|route) case "$1" in g|ge|get) shift; get "$@" ;; *) show "$@" ;; esac ;;
    l|li|lin|link) links link "$@" ;; a|ad|add|addr|address) links addr "$@" ;;
    *) bad "Object \"$obj\" is unknown, try \"ip help\"." ;;
esac
exit 0
EOF
    { printf '#!/bin/sh\n. "%s/net"\n' "$W"; cat <<'EOF'; } > "$STUB/dumpsys"
[ "$1" = connectivity ] && [ "$MODE" != get ] || { echo "Can't find service: $1" >&2; exit 0; }
kind() { case "$1" in *wlan*) echo WIFI ;; eth*|usb*) echo ETHERNET ;; *) echo CELLULAR ;; esac; }
nai() { echo "  NetworkAgentInfo{network{$1}  handle{$(($1 * 4294967296 + 3405697037))}  ni{$2 CONNECTED extra: } created everValidated lastValidated  lp{{InterfaceName: $3 LinkAddresses: [ ] DnsAddresses: [ ] MTU: 1500 Routes: [ 0.0.0.0/0 -> 0.0.0.0 $3 ]}}  nc{[ Transports: $4 Capabilities: INTERNET&TRUSTED&VALIDATED ]}}"; }
echo "Active default network: $([ "$DEF" = none ] && echo none || echo 100)"; echo; echo "Current Networks:"
i=100; [ "$DEF" != none ] || { DEF=""; i=101; }
for n in $DEF $ALSO; do nai $i "$(kind "$n")" "${n#v4-}" "$(kind "$n")"; i=$((i + 1)); done
[ -z "$VPN" ] || nai 200 VPN "$VPN" "${DEF:+$(kind "$DEF")|}VPN"
EOF
    for _t in ping ping6 nc wget nslookup svc; do printf '#!/bin/sh\necho "%s $*" >> "%s/loud"\nexit 1\n' "$_t" "$W" > "$STUB/$_t"; chmod 755 "$STUB/$_t"; done
    chmod 755 "$STUB/curl" "$STUB/ip" "$STUB/dumpsys"
    [ -z "${VNET_V6:-}" ] || sed -i '/^own() {/a\
    case "$1" in wlan0|rmnet_data1) [ "$F" = 4 ] || echo "default via fe80::1 dev $1 table $1 proto static metric 1024 pref medium"; return ;; esac' "$STUB/ip"
}
# vnet <default network|none> [vpn|-] [other networks that are up|-] [mode] [file]: v4-X = X with IPv6 only and
# the 464XLAT interface v4-X; mode 16 or 8 = the rules of that Android, get = an `ip` that knows nothing but
# `ip route get <address>` and no connectivity service to ask
vnet() {
    [ "${2:--}" = - ] && _vp="" || _vp=$2; [ "${3:--}" = - ] && _al="" || _al=$3
    printf 'DEF=%s\nVPN=%s\nALSO="%s"\nMODE=%s\n' "$1" "$_vp" "$_al" "${4:-16}" > "$W/${5:-net}"
}
vpolicy() { sed -i "s/^net_policy=.*/net_policy=$1/" "$VD/config"; }
# what came of it, for the policy $1: "loaded" (version 2 is in), "waits" (nothing loaded or changed, the page is
# told what it waits for), or what is there instead
vnet_result() {
    _s=$(sed -n 's/.*"state":"\([A-Z_]*\)".*/\1/p' "$VD/journal.json" 2>/dev/null); _b=$(grep -c /blobs/ "$W/curl.log")
    case "$_s:$(cat "$MD/a.txt"):$_b" in
        "DONE:a 2:"[1-9]*) echo loaded; return ;;
        "DEFERRED:a 1:0") grep -q "\"current\":\"waiting for $1 network\"" "$VD/journal.json" && { echo waits; return; } ;;
    esac
    echo "$_s, $(cat "$MD/a.txt"), $_b files loaded"
}
# vnet_rows: one fresh phone per line "<policy> <default network> <vpn> <others up> <mode> <expected>"; every
# line that came out otherwise is told
vnet_rows() {
    _wrong=""
    while read -r _po _de _vn _ot _mo _want; do
        [ -n "$_po" ] || continue
        vnet_setup; vpolicy "$_po"; vnet "$_de" "$_vn" "$_ot" "$_mo"; veng run > "$W/o" 2>&1 < /dev/null
        _got=$(vnet_result "$_po"); [ "$_got" = "$_want" ] || _wrong="$_wrong
      policy $_po, default $_de, vpn $_vn, also up $_ot, ip $_mo: expected $_want, got $_got"
    done
    [ -z "$_wrong" ] || fail "$_wrong"
}
# F1: "Wi-Fi only" loads nothing over mobile data when a VPN runs on top of it, on old and new Android, on an
# IPv6-only mobile network, and when Wi-Fi is up but Android uses mobile data; neither when the VPN goes down
# while the network is looked at, nor in the wait after a boot. Wi-Fi below the VPN then finishes the update.
t_vdlu_net_wifi_only_vpn_over_mobile() {
    vnet_rows <<'EOF' || return 1
wifi rmnet_data1 tun0 - 16 waits
wifi rmnet_data1 tun0 - 8 waits
wifi v4-rmnet_data1 tun0 - 16 waits
wifi ccmni0 wg0 - 16 waits
wifi rmnet_data1 tun0 wlan0 16 waits
EOF
    vnet_setup; vpolicy wifi; vnet rmnet_data1 tun0; vnet rmnet_data1 - - 16 net.next
    veng run > "$W/o" 2>&1; expect_eq "VPN goes down: $(vnet_result wifi)" "VPN goes down: waits" || return 1
    vnet wlan0 tun0; veng run > "$W/o" 2>&1; expect_eq "Wi-Fi: $(vnet_result wifi)" "Wi-Fi: loaded" || return 1
    vnet_setup; vpolicy wifi; vnet_boot "none" "rmnet_data1 tun0" "wlan0 tun0"
    expect_eq "boot: $(vnet_result wifi); $(vnet_over)" "boot: loaded; none wlan0"
}
# F1: "mobile data only" loads over mobile data with a VPN on top too
t_vdlu_net_mobile_only_vpn_over_mobile() {
    vnet_rows <<'EOF'
mobile rmnet_data1 tun0 - 16 loaded
mobile rmnet_data1 tun0 - 8 loaded
mobile v4-rmnet_data1 tun0 - 16 loaded
mobile ccmni0 wg0 wlan0 16 loaded
EOF
}
# F1: the mobile data interface of Unisoc phones, seth_lte0, is mobile data
t_vdlu_net_unisoc_is_mobile() {
    vnet_rows <<'EOF'
wifi seth_lte0 - - 16 waits
wifi v4-seth_lte0 - - 16 waits
wifi seth_lte0 tun0 - 16 waits
mobile seth_lte0 - - 16 loaded
mobile seth_lte0 tun0 - 16 loaded
EOF
}
# F1: a tunnel and no way to learn what is below it: with "Wi-Fi only" and "mobile data only" the update waits.
# Once the phone can tell, the next run finishes it.
t_vdlu_net_unknown_below_vpn_waits() {
    vnet_rows <<'EOF' || return 1
wifi rmnet_data1 tun0 - get waits
wifi wlan0 tun0 - get waits
mobile rmnet_data1 tun0 - get waits
EOF
    vnet rmnet_data1 tun0; veng run > "$W/o" 2>&1; expect_eq "$(vnet_result mobile)" loaded
}
# vnet_boot <network>...: `boot` with the wait switched on, started on the first network ("<default> [vpn]"); each
# sleep of the engine brings the next one. vnet_over: the networks requests went over, each once, in order.
vnet_boot() {
    printf '%s\n' boot_retry_minutes=1 boot_retry_interval=5 >> "$VD/config"; vnet $1; shift; _i=0; for _p; do _i=$((_i + 1)); vnet ${_p% *} "$(case "$_p" in *' '*) echo "${_p#* }" ;; *) echo - ;; esac)" - 16 "net.s$_i"; done
    printf '#!/bin/sh\nn=$(($(cat "%s/slept" 2>/dev/null || echo 0) + 1)); echo $n > "%s/slept"\n[ ! -f "%s/net.s$n" ] || mv "%s/net.s$n" "%s/net"\n' "$W" "$W" "$W" "$W" "$W" > "$STUB/sleep"
    chmod 755 "$STUB/sleep"; rm -f "$W/slept"
    # mksh has a sleep of its own, which no PATH replaces: the engine calls the stand-in by its path
    sed "s#^\([[:space:]]*\)sleep \"#\1\"$STUB/sleep\" \"#" "$MD/vdlu/update.sh" > "$W/boot.sh"
    grep -qF "\"$STUB/sleep\" \"\$interval\"" "$W/boot.sh" || { fail "the wait of the engine was not found"; return 1; }
    VDLU_DIR=$VD MODULE_DIR=$MD MODID=vddropbear sh "$W/boot.sh" boot > "$W/o" 2>&1; rm -f "$STUB/sleep"
}
vnet_over() { cut -d' ' -f1 "$W/curl.log" | uniq | tr '\n' ' ' | sed 's/ $//'; }
# net_policy=any loads over whatever has a route, also when nobody can tell what it is
t_vdlu_net_any_loads_everywhere() {
    vnet_rows <<'EOF'
any wlan0 - - 16 loaded
any rmnet_data1 - - 16 loaded
any seth_lte0 - - 16 loaded
any v4-rmnet_data1 tun0 - 16 loaded
any wlan0 tun0 rmnet_data1 8 loaded
any rmnet_data1 tun0 - get loaded
EOF
}
# Wi-Fi, Ethernet, USB and Bluetooth tethering, IPv6-only Wi-Fi (v4-wlan0) too, count as Wi-Fi, below a VPN as well and with mobile data
# up beside them; "mobile data only" waits there. A VPN that goes down while the network is looked at does no harm.
t_vdlu_net_wifi_kinds() {
    vnet_rows <<'EOF' || return 1
wifi wlan0 - - 16 loaded
wifi v4-wlan0 - - 16 loaded
wifi eth0 - - 16 loaded
wifi usb0 - - 16 loaded
wifi bt-pan - - 16 loaded
wifi wlan0 tun0 - 16 loaded
wifi v4-wlan0 tun0 - 16 loaded
wifi eth0 tun0 - 8 loaded
wifi usb0 wg0 - 16 loaded
wifi wlan0 tun0 rmnet_data1 16 loaded
wifi wlan0 tun0 rmnet_data1 8 loaded
mobile wlan0 - rmnet_data1 16 waits
mobile v4-wlan0 - - 16 waits
mobile wlan0 tun0 rmnet_data1 16 waits
EOF
    vnet_setup; vpolicy wifi; vnet wlan0 tun0; vnet wlan0 - - 16 net.next
    veng run > "$W/o" 2>&1; expect_eq "$(vnet_result wifi)" loaded
}
# mobile data without a VPN: "Wi-Fi only" waits, also when Wi-Fi is up but not the network Android uses, and
# "mobile data only" loads. Looking at the network asks for nothing but the manifest and wakes nothing. A second run
# there still waits; after a restart on Wi-Fi the boot run finishes the update.
t_vdlu_net_mobile_kinds() {
    vnet_rows <<'EOF' || return 1
mobile rmnet_data1 - - 16 loaded
mobile ccmni0 - - 8 loaded
mobile v4-rmnet_data1 - - 16 loaded
wifi ccmni0 - - 16 waits
wifi v4-rmnet_data1 - - 16 waits
wifi rmnet_data1 - wlan0 16 waits
wifi rmnet_data1 - - 8 waits
EOF
    expect_eq "$(cat "$W/curl.log")" "rmnet_data1 https://feed.example.invalid/f/manifest.json" || return 1
    [ ! -e "$W/loud" ] || { fail "sent or woke something: $(cat "$W/loud")"; return 1; }
    veng run > "$W/o" 2>&1; expect_eq "again: $(vnet_result wifi)" "again: waits" || return 1
    vnet wlan0; veng boot > "$W/o" 2>&1; expect_eq "boot on Wi-Fi: $(vnet_result wifi)" "boot on Wi-Fi: loaded"
}
# no route: nothing is loaded, whatever the policy, and the next run with a route finishes the update. A boot
# without a route waits, asks nothing over a network the policy does not allow, and finishes on the one it does.
t_vdlu_net_no_route() {
    for _pol in any wifi mobile; do
        [ "$_pol" = mobile ] && { _held=wlan0 _good=rmnet_data1; } || { _held=rmnet_data1 _good=wlan0; }
        vnet_setup; vpolicy wifi; [ "$_pol" != mobile ] || vpolicy mobile
        vnet "$_held"; veng run > "$W/o" 2>&1; vpolicy "$_pol"
        vnet none; veng run > "$W/o" 2>&1; expect_eq "$_pol, no route: $(vnet_result "$_pol")" "$_pol, no route: waits" || return 1
        vnet "$_good"; veng run > "$W/o" 2>&1; expect_eq "$_pol, route back: $(vnet_result "$_pol")" "$_pol, route back: loaded" || return 1
    done
    vnet_setup; vpolicy wifi; vnet_boot none none rmnet_data1 wlan0
    expect_eq "boot: $(vnet_result wifi); $(vnet_over)" "boot: loaded; none wlan0"
}
# an `ip` that knows only `ip route get <address>` still tells Wi-Fi from mobile data; without any `ip` the
# network counts as Wi-Fi
t_vdlu_net_old_or_no_ip() {
    vnet_rows <<'EOF' || return 1
wifi wlan0 - - get loaded
wifi v4-wlan0 - - get loaded
wifi rmnet_data1 - - get waits
mobile rmnet_data1 - - get loaded
EOF
    mkdir "$W/cmds"; _ifs=$IFS; IFS=:; for _d in $PATH; do [ "$_d" = "$STUB" ] || ln -s "$_d"/* "$W/cmds/" 2>/dev/null; done; IFS=$_ifs; rm -f "$W/cmds/ip"
    for _r in any:loaded wifi:loaded mobile:waits; do
        vnet_setup; vpolicy "${_r%:*}"; vnet wlan0 - - get; rm "$STUB/ip"
        (PATH=$STUB:$W/cmds; export PATH; ! command -v ip >/dev/null 2>&1 || exit 9; veng run > "$W/o" 2>&1; exit 0) || { fail "still an ip on PATH"; return 1; }
        expect_eq "no ip, ${_r%:*}:$(vnet_result "${_r%:*}")" "no ip, $_r" || return 1
    done
}
# never held back: the check for an update on a network the policy does not allow, and a file:// source
t_vdlu_net_check_and_file_source_free() {
    vnet_setup; vpolicy wifi; vnet rmnet_data1 tun0
    vcheck; expect_has "$out" '{"update":true,"from":1,"to":2,' || return 1
    expect_eq "$(grep -c /blobs/ "$W/curl.log")" 0 || return 1
    for _n in rmnet_data1 none; do
        vnet_setup; vpolicy wifi; vnet "$_n"; sed -i "s|^source=.*|source=file://$W/feed|" "$VD/config"
        out=$(veng run 2>&1); rc=$?
        expect_eq "$rc" 0 || { fail "$_n: $out"; return 1; }
        expect_eq "$_n: $(cat "$MD/a.txt")" "$_n: a 2" || return 1
    done
}
# --- cases: what a hasty repair of these faults would break -------------------------
# A line with a blank before the Windows line end (PORT=2299 <CR><LF>), or continued with a backslash, is read
# too. A repair that takes the CR out of the values only after the shell has read the file leaves the CR as a command
# word there: the setting then counts for that one command and is lost without a word.
t_config_crlf_blank_before_end() {
    printf '%s \r\n' ENABLED=1 PORT=2299 "HOME_DIR='/data/adb/x'" KEEPALIVE=30 > "$DATA/config"
    printf 'RECEIVE_WINDOW=65\\\r\n536\r\n' >> "$DATA/config"
    for e in PORT=2299 HOME_DIR=/data/adb/x KEEPALIVE=30 RECEIVE_WINDOW=65536; do
        g=$(val "${e%%=*}")
        [ "$g" = "${e#*=}" ] || { fail "${e%%=*} is read as [$g], the file says [${e#*=}]"; return 1; }
    done
    webui restart >/dev/null 2>&1; next_daemon "" || { fail "no server with this config"; return 1; }
    case "$(last_argv)" in *"127.0.0.1:2299"*) ;; *) fail "the server does not listen on the port of the file"; return 1 ;; esac
}

# A config with LF line ends reads as before, blanks at a line's end included: an escaped blank at the end of a value,
# and blanks at the end of the first line of a quoted value over two lines. A repair that trims all white space at the
# line ends, not only the CR, changes both.
t_config_lf_blanks_kept() {
    nl='
'
    printf '%s\n' 'HOME_DIR=/data/adb/a\ ' "EXTRA_ENV='FOO=one  " "two'" PORT=2299 > "$DATA/config"
    g=$(val HOME_DIR; echo .); [ "$g" = "/data/adb/a ." ] || { fail "HOME_DIR is read as [${g%.}], the file says [/data/adb/a ]"; return 1; }
    g=$(val EXTRA_ENV); [ "$g" = "FOO=one  ${nl}two" ] || { fail "EXTRA_ENV is read as [$g], blanks inside its quotes are gone"; return 1; }
    g=$(val PORT); [ "$g" = 2299 ] || { fail "PORT is read as [$g]"; return 1; }
}

# A config whose first line ends in LF and later ones in CR LF (lines from Windows added below what the page wrote)
# starts the server with its values. A repair that looks at the first line only to tell a Windows file misses it.
t_config_crlf_below_lf() {
    printf "# VD Dropbear configuration, written by the WebUI. KEY='value'.\n" > "$DATA/config"
    printf '%s\r\n' ENABLED=1 PORT=2299 >> "$DATA/config"
    g=$(val PORT); [ "$g" = 2299 ] || { fail "PORT is read as [$(printf '%s' "$g" | tr '\r' '~')], ~ is a CR"; return 1; }
    g=$(val ENABLED); [ "$g" = 1 ] || { fail "ENABLED is read as [$(printf '%s' "$g" | tr '\r' '~')], ~ is a CR"; return 1; }
    sh "$MOD/service.sh" 2>/dev/null
    next_daemon "" || { fail "no server after the boot"; return 1; }
}

# With the storage unlocked, a login shell whose whole folder is gone (Termux uninstalled) is not handed on either: the
# start uses the account's own shell and names LOGIN_SHELL in daemon.log. A repair that takes a missing folder for storage
# that is still locked hands the dead path on.
t_login_shell_folder_gone() {
    unlocked true; p=""
    for m in 0 1; do
        cfg PORT=2299 START_IN_BFU=$m "LOGIN_SHELL=$W/data/data/com.termux/files/usr/bin/bash"
        rm -f "$DATA/state/daemon.log"
        webui restart >/dev/null 2>&1; next_daemon "$p" || { fail "START_IN_BFU=$m: the server does not start"; return 1; }
        p=$(listener)
        [ -z "$(session_shell)" ] || { fail "START_IN_BFU=$m: every session is given [$(session_shell)], which is not there"; return 1; }
        wait_for 'grep -q LOGIN_SHELL "$DATA/state/daemon.log"' || { fail "START_IN_BFU=$m: daemon.log does not name LOGIN_SHELL"; return 1; }
    done
}

# With a config that holds a login shell that is not there, reading it (status, get-config, which the page asks for
# again and again) writes nothing to daemon.log; only a start names the setting. A repair that logs while it loads the
# config adds a line for each read.
t_login_shell_read_no_log() {
    cfg PORT=2299 "LOGIN_SHELL=$W/s/missing"
    webui restart >/dev/null 2>&1; next_daemon "" || { fail "the server does not start"; return 1; }
    settled; sleep 0.3
    a=$(wc -l < "$DATA/state/daemon.log")
    for i in 1 2 3; do webui status >/dev/null 2>&1; webui get-config >/dev/null 2>&1; done
    b=$(wc -l < "$DATA/state/daemon.log")
    [ "$a" = "$b" ] || { fail "six reads added $((b - a)) lines to daemon.log: $(tail -n 1 "$DATA/state/daemon.log")"; return 1; }
}

# A login shell on locked storage is handed on whatever folder it is in, not only Termux's: with START_IN_BFU=1 and a
# boot before the first unlock, the running server uses it once the phone is unlocked. A repair that knows only
# com.termux gives any other shell up until the next restart.
t_login_shell_locked_any_app() {
    unlocked false; p=""
    for t in "$ROOT/data/data/com.example.shell/files/bash" "$ROOT/data/media/0/bin/zsh"; do
        cfg PORT=2299 START_IN_BFU=1 "LOGIN_SHELL=$t"
        sh "$MOD/service.sh" 2>/dev/null; next_daemon "$p" || { fail "no server before the unlock"; return 1; }
        settled; p=$(listener)
        [ "$(session_shell)" = "$t" ] || { fail "locked storage: the server is started with the shell [$(session_shell)], not [$t]"; return 1; }
        webui stop >/dev/null 2>&1
    done
}

# Started as Magisk does it (cd <module> && sh ./action.sh) with a blank HOME_DIR, the server gets the module's folder
# as HOME by its full path, as from every other start. A repair of the tool links alone leaves HOME=".".
t_action_magisk_blank_home() {
    cfg PORT=2299 HOME_DIR=
    (cd "$MOD" && sh ./action.sh) >/dev/null 2>&1
    next_daemon "" || { fail "the server does not start"; return 1; }
    h=$(sed -n 's/^HOME=//p' "$FAKE/env.$(listener)")
    [ "$h" = "$MOD" ] || { fail "HOME of the server is [$h], expected [$MOD]"; return 1; }
    [ ! -L "$DATA/bin/scp" ] && cmp -s "$DATA/bin/scp" "$B/scp" || { fail "bin/scp is no copy of the module's"; return 1; }
}

# Action called by another relative path (cd /data/adb/modules && sh vddropbear/action.sh, as from a root shell) leaves
# links that work from any folder. A repair that knows only the folder "." leaves them relative.
t_action_other_relative_call() {
    printf '#!/bin/sh\necho "shipped scp"\n' > "$B/scp"; chmod 755 "$B/scp"
    cfg PORT=2299
    (cd "${MOD%/*}" && sh "${MOD##*/}/action.sh") >/dev/null 2>&1
    next_daemon "" || { fail "the server does not start"; return 1; }
    [ "$(cd / && "$DATA/bin/scp" 2>/dev/null)" = "shipped scp" ] || { fail "scp does not run, its link names [$(readlink "$DATA/bin/scp")]"; return 1; }
}

# Called by an absolute path that leads through a link, bin/ gets the copies and HOME names the path as it was called, as
# before. A repair that resolves every module path (readlink -f, pwd -P) changes them.
t_action_path_as_called() {
    ln -s "$MOD" "$W/through" || { fail "no symlink"; return 1; }
    cfg PORT=2299 HOME_DIR=
    (cd / && sh "$W/through/action.sh") >/dev/null 2>&1
    next_daemon "" || { fail "the server does not start"; return 1; }
    [ ! -L "$DATA/bin/scp" ] && cmp -s "$DATA/bin/scp" "$B/scp" || { fail "bin/scp is no copy of the module's, called by [$W/through]"; return 1; }
    h=$(sed -n 's/^HOME=//p' "$FAKE/env.$(listener)"); [ "$h" = "$W/through" ] || { fail "HOME of the server is [$h]"; return 1; }
}

# A value over two lines whose second line reads PATH=... or USER=... sets neither, so daemon.log names neither, while
# a real SHELL pair beside it is named. A repair that takes EXTRA_ENV apart by lines names pairs that are not there.
t_extra_env_name_inside_value() {
    nl='
'
    cfg PORT=2299 "EXTRA_ENV='FOO=one${nl}PATH=/made/up${nl}USER=madeup;SHELL=/made/up/sh'"
    webui restart >/dev/null 2>&1; next_daemon "" || { fail "the server does not start"; return 1; }
    settled
    wait_for 'grep -qw SHELL "$DATA/state/daemon.log"' || { fail "SHELL is set and daemon.log does not name it"; return 1; }
    for n in PATH USER HOME LOGNAME; do
        ! grep -qw "$n" "$DATA/state/daemon.log" || { fail "$n is not set by EXTRA_ENV, daemon.log says: $(grep -w "$n" "$DATA/state/daemon.log" | head -n 1)"; return 1; }
    done
}

# the damaged byte is in the header of what the release step adds to the zip: refused as well. Needs what the
# release cases need.
t_gate_damaged_baseline_header_refused() {
    flash_tools || return $?
    release_setup || return $?
    release_run rel || return 1
    expect_eq "$RR" 0 || { fail "$(tail -n 3 "$RD/out.log" | tr '\n' ' ')"; return 1; }
    refuse_damaged "$F/asset.zip" vdlu/baseline.json:flags vdlu/baseline.json:crc vdlu/baseline.json.sha256:flags
}

# The same input gives the same zip, byte for byte, in whatever order the file system hands out the names:
# build() runs twice on the same files, created in opposite order, with a find that lists in opposite order.
t_build_zip_any_file_order() {
    command -v zip >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    _rf=$(command -v find)
    cat > "$STUB/find" <<STUB_EOF
#!/bin/sh
o=\$(mktemp "$W/find.XXXXXX") || exit 1; z=
for a; do case "\$a" in -print0|*'\\0'*) z=-z ;; esac; done
"$_rf" "\$@" > "\$o"; rc=\$?
LC_ALL=C sort \$z \$FIND_ORDER "\$o"; exit \$rc
STUB_EOF
    chmod 755 "$STUB/find"
    cat > "$W/refill" <<'STUB_EOF'
cd "$1" && mv module "$2" && mkdir module && cd "$2" || exit 1
find . ! -type d | while IFS= read -r f; do mkdir -p "$1/module/${f%/*}" && cp -pP "$f" "$1/module/$f" || exit 1; done
STUB_EOF
    export W; FIND_ORDER=; export FIND_ORDER
    BUILD_EDIT='sh "$W/refill" "$W/src" "$W/m1"'; build_zip "$W/out1" || { fail "build()"; return 1; }
    FIND_ORDER=-r
    BUILD_EDIT='sh "$W/refill" "$W/src" "$W/m2"'; build_zip "$W/out2" || { fail "build()"; return 1; }
    cmp -s "$W/out1/module.zip" "$W/out2/module.zip" && return 0
    python3 -I - "$W/out1/module.zip" "$W/out2/module.zip" <<'PY'
import sys, zipfile
a, b = (zipfile.ZipFile(p) for p in sys.argv[1:])
print("two builds of the same files differ:", "entries in another order or other names" if a.namelist() != b.namelist()
      else " ".join([n for n in a.namelist() if a.read(n) != b.read(n)][:5]) or "zip headers only")
PY
    return 1
}

# Magisk, KernelSU and APatch source customize.sh in their busybox, whose tools take fewer options than the
# GNU ones of a build host (find has no -printf). An undamaged zip must flash as verified with only these.
# The options are those of busybox 1.36.1, https://github.com/mirror/busybox/tree/1_36_1 (findutils/find.c,
# findutils/grep.c, findutils/xargs.c, coreutils/*.c); only tools of that busybox are in PATH.
# Not looked at: what the shell itself takes (sh of the host is used).
t_gate_busybox_options() {
    flash_tools || return $?
    build_zip "$W/out" || { fail "build()"; return 1; }
    # N: links to the host's tools; N2, before it in PATH: the ones that refuse options
    N=$W/links N2=$W/narrow; mkdir "$N" "$N2"
    for t in [ awk basename cat chmod chown cmp cp cut date dd df diff dirname du echo env expr false grep egrep fgrep head id \
        ln ls md5sum mkdir mktemp mv od paste printf ps pwd readlink realpath rm rmdir sed seq sh sha1sum sha256sum sha512sum sleep sort \
        stat tac tail tar tee test touch tr true uname uniq wc which xargs comm find; do
        p=$(PATH=/usr/bin:/bin:$PATH command -v "$t")
        case "$p" in /*) ;; *) p=/usr/bin/$t ;; esac
        [ ! -x "$p" ] || ln -s "$p" "$N/$t"
    done
    # <tool> <short options, a colon after each that takes a value> <long options>
    while read -r t short long; do
        p=$(readlink "$N/$t") || continue
        cat > "$N2/$t" <<STUB_EOF
#!$(command -v python3) -I
import os, sys
T, S, L, a = "$t", "$short", "$long".split(), sys.argv[1:]
def no(o):
    sys.stderr.write("%s: unrecognized option: %s (busybox)\\n" % (T, o))
    open("$W/refused", "a").write("%s %s\\n" % (T, o)); sys.exit(1)
i = 0
while i < len(a):
    x = a[i]; i += 1
    if T == "find":
        if x in ("-name", "-iname", "-path", "-wholename", "-ipath", "-regex"): i += 1
        elif x == "-exec":
            while i < len(a) and a[i] not in (";", "+"): i += 1
        elif x[:1] == "-" and x[1:] not in L and x not in ("-H", "-L") and not x[1:].isdigit(): no(x)
        continue
    if x == "--": break
    if x[:2] == "--":
        if x[2:].split("=")[0] not in L: no(x)
    elif x[:1] == "-" and len(x) > 1:
        for k, c in enumerate(x[1:], 2):
            if c == ":" or c not in S: no("-" + c)
            if S[S.index(c) + 1:][:1] == ":":
                if k == len(x): i += 1
                break
    elif T == "xargs": break
os.execv("$p", ["$p"] + a)
STUB_EOF
        chmod 755 "$N2/$t"
    done <<'STUB_EOF'
find - follow xdev depth a o and or not print print0 prune quit delete empty exec executable type perm mtime atime ctime mmin amin cmin newer inum samefile user group size context links mindepth maxdepth
sort ngMucszbrdfimS:T:o:k:t:hV
comm 123
grep lnqvscFiHhe:f:LorRm:wxA:B:C:EzaI color
wc lwmcL
sha256sum scwbt
tr Ccds
uniq cduf:s:w:iz
xargs trn:s:e:E:px0I:i:P:a: no-run-if-empty
STUB_EOF
    "$N2/find" "$W/out" -printf x >/dev/null 2>&1 && { fail "the narrow find takes -printf"; return 1; }
    : > "$W/refused"
    _p=$PATH; PATH=$N2:$N; flash_zip "$W/out/module.zip"; PATH=$_p
    flash_ok "undamaged, busybox options only" "$W/out/module.zip" && return 0
    [ ! -s "$W/refused" ] || { echo "busybox does not know:"; sort -u "$W/refused"; }
    return 1
}

# Settings: the numbers at the edge of the rule of vddb_load_config.
# RECEIVE_WINDOW has no limit of 9 digits there: 1073741824 reaches the server today (-W; it runs with its largest
# window, https://raw.githubusercontent.com/mkj/dropbear/DROPBEAR_2026.95/src/common-runopts.c), so page and
# set-config must save it. MAX_AUTH_TRIES 00 is 0 there and becomes 3, so both must refuse it like 0.
t_webui_page_number_edges() {
    cfg PORT=2299 MAX_AUTH_TRIES=2; s=$(cat "$DATA/config")
    a=$(webui_in "$(printf 'PORT=2299\nMAX_AUTH_TRIES=00')" set-config)
    case "$a" in *MAX_AUTH_TRIES*) ;; *) fail "set-config MAX_AUTH_TRIES=00: not refused [$a]"; return 1 ;; esac
    [ "$(cat "$DATA/config")" = "$s" ] || { fail "set-config MAX_AUTH_TRIES=00: config written"; return 1; }
    a=$(webui_in "$(printf 'PORT=2299\nMAX_AUTH_TRIES=2\nRECEIVE_WINDOW=1073741824')" set-config)
    [ "$a" = ok ] || { fail "set-config RECEIVE_WINDOW=1073741824: refused [$a]"; return 1; }
    cfg PORT=2299 MAX_AUTH_TRIES=2
    page_run <<'JS'
page(async () => {
  await tab("settings"); const was = config();
  await type(fld("MAX_AUTH_TRIES"), "00"); let r = await press("#btnSave");
  check("page, MAX_AUTH_TRIES 00: an error that names it (said: " + r.said + ")", names(r.said, "MAX_AUTH_TRIES", EN) && !r.said.includes(EN.toast_saving));
  check("page, MAX_AUTH_TRIES 00: nothing written", config() === was);
  await type(fld("MAX_AUTH_TRIES"), "2"); await type(fld("RECEIVE_WINDOW"), "1073741824"); r = await press("#btnSave");
  check("page, RECEIVE_WINDOW 1073741824: answer", r.toasts, [{ text: EN.toast_saving, err: false }]);
  check("page, RECEIVE_WINDOW 1073741824: in the config", conf("RECEIVE_WINDOW"), "1073741824");
  check("page, RECEIVE_WINDOW 1073741824: server got it", argv().includes(" -W 1073741824 "));
});
JS
}

# Settings: a language switch while a number field holds a typing error ("60-0", empty to the browser). The page
# reads the form for this too (relocalize -> collectForm), so a refusal of the typing error belongs to Save only:
# the switch must still translate the whole page and keep the other typed values.
t_webui_page_language_with_typo() {
    cfg PORT=2299 IDLE_TIMEOUT=600
    page_run <<'JS'
page(async () => {
  await tab("settings"); const de = text("de"), label = k => ev(`document.querySelector('[data-k=${k}]').closest(".field").querySelector(".lab").textContent`);
  if (de.set_IDLE_TIMEOUT === EN.set_IDLE_TIMEOUT || de.keys_empty === EN.keys_empty) throw new Error("the sample texts are the same in both languages");
  await type(fld("HOME_DIR"), "/data/typed"); await type(fld("IDLE_TIMEOUT"), "60-0");
  if (!(await ev(el(fld("IDLE_TIMEOUT")) + ".validity.badInput"))) throw new Error("the browser takes 60-0 as a number");
  await language("de");
  check("label of the setting", await label("IDLE_TIMEOUT"), de.set_IDLE_TIMEOUT);
  check("the empty key list", await shown("#keyList"), de.keys_empty);
  check("the password hint", await shown("#pwHint"), de.pw_hint_min);
  check("the other typed value", await val(fld("HOME_DIR")), "/data/typed");
});
JS
}

# names the updater has never heard of: a mobile data interface (cell0, made up) and a VPN that is not called tun or
# wg (ipsec0, as Android names its own) with no way to learn what is below it; neither counts as Wi-Fi
t_vdlu_net_unknown_names() {
    vnet_rows <<'EOF'
any cell0 - - 16 loaded
wifi cell0 - - 16 waits
wifi cell0 tun0 - 16 waits
wifi rmnet_data1 ipsec0 - get waits
mobile rmnet_data1 ipsec0 - 16 loaded
wifi wlan0 ipsec0 - 16 loaded
EOF
}
# networks with IPv6 only and no 464XLAT interface: below the VPN 1.1.1.1 has no route, only the IPv6 address has one
# (VNET_V6: wlan0 and rmnet_data1 of the stand-in are such networks)
t_vdlu_net_ipv6_only_below_vpn() {
    VNET_V6=1; vnet_setup; vnet wlan0
    ! "$STUB/ip" route get 1.1.1.1 >/dev/null 2>&1 && expect_has "$("$STUB/ip" route get 2606:4700:4700::1111)" "dev wlan0" || { fail "the stand-in is not IPv6-only"; return 1; }
    vnet_rows <<'EOF'
any wlan0 - - 16 loaded
wifi wlan0 - - 16 loaded
wifi wlan0 tun0 - 16 loaded
wifi wlan0 tun0 - 8 loaded
mobile rmnet_data1 tun0 - 16 loaded
wifi rmnet_data1 tun0 - 16 waits
EOF
}

# --- the listener's real sockets, a system without awk, keys with restrictions ------
# real_daemon: the stand-in for the server binds real sockets as Dropbear does (SO_REUSEADDR, IPv6 only on
# [::], a bind that fails is skipped, the pid file is written after the binds) and notes its pid in $FAKE/started
# With an address:port in $FAKE/forward it has one open session: a fork with the same command line that gives up the
# server's sockets, listens there (ssh -R) and notes its pid in $FAKE/session
real_daemon() {
    _py=$(command -v python3) || return 77
    cat > "$B/vddropbear" <<EOF
#!$_py
import os, signal, socket, sys
a = sys.argv[1:]; held = []; pidfile = a[a.index("-P") + 1]
for i, x in enumerate(a):
    if x != "-p": continue
    h, p = a[i + 1].rsplit(":", 1); six = h.startswith("[")
    s = socket.socket(socket.AF_INET6 if six else socket.AF_INET)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if six: s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    try: s.bind((h.strip("[]"), int(p))); s.listen(5); held.append(s)
    except OSError as e: s.close(); print("Failed listening on '%s': %s" % (a[i + 1], e), file=sys.stderr, flush=True)
if not held: sys.exit("No listening ports available.")
open(pidfile, "w").write("%d\n" % os.getpid())
if os.path.exists("$FAKE/forward") and os.fork() == 0:
    for s in held: s.close()
    f = open("$FAKE/forward").read().strip(); os.unlink("$FAKE/forward"); h, p = f.rsplit(":", 1); six = h.startswith("[")
    s = socket.socket(socket.AF_INET6 if six else socket.AF_INET); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if six: s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    s.bind((h.strip("[]"), int(p))); s.listen(5)
    open("$FAKE/session", "w").write("%d\n" % os.getpid())
    while True: signal.pause()
open("$FAKE/started", "a").write("%d\n" % os.getpid())
signal.signal(signal.SIGTERM, lambda *_: (os.path.exists(pidfile) and os.unlink(pidfile), os._exit(0)))
while True: signal.pause()
EOF
    # two free ports, the second one taken on 127.0.0.1 by $BLOCK until that is killed
    cat > "$W/block.py" <<'EOF'
import signal, socket, sys
a = socket.socket(); a.bind(("", 0)); b = socket.socket(); b.bind(("127.0.0.1", 0)); b.listen(1)
open(sys.argv[1], "w").write("%d %d\n" % (a.getsockname()[1], b.getsockname()[1])); a.close(); signal.pause()
EOF
    "$_py" "$W/block.py" "$W/ports" & BLOCK=$!
    wait_for '[ -s "$W/ports" ]' || { fail "no ports"; return 1; }
    read -r P1 P2 < "$W/ports"
}
missing() { webui "${1:-status}" | sed -n 's/^listen_missing=//p'; }
starts() { wc -l < "$FAKE/started" 2>/dev/null | tr -d ' '; }
# no_awk: a PATH with the tools the scripts use, as this run finds them, but no awk (Android 7 and 8)
no_awk() {
    mkdir -p "$W/noawk"
    for _t in sh base64 basename cat chmod chown cmp cp cut date dirname env find grep gzip head id ip ln ls mkdir mktemp mv od printf \
        readlink realpath rm rmdir sed sha256sum sleep sort stat sync tail touch tr uname wc; do
        _IFS=$IFS; IFS=:; for _d in $PATH; do [ -x "$_d/$_t" ] && { ln -s "$_d/$_t" "$W/noawk/$_t"; break; }; done; IFS=$_IFS
    done
    PATH="$STUB:$W/noawk"
    [ -z "$(sh -c 'command -v awk')" ] || { fail "awk is still there"; return 1; }
}
# LISTEN_ALL=1 with an address on the same port: 0.0.0.0 serves it, so its own failed bind is not reported and the
# server is started once at boot and recorded as good. The wildcard of one port or family covers no other.
t_listen_wildcard_covers_address() {
    real_daemon || return $?
    cfg "PORT=$P1" START_IN_BFU=1 LISTEN_LOOPBACK=0 LISTEN_ALL=1 LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.1
    sh "$MOD/service.sh"
    wait_for '[ -s "$FAKE/started" ]' || { fail "no start"; return 1; }
    sleep 7   # the first retry comes after 5 s
    _r=0
    expect_eq "$(missing)" "" || { fail "served by 0.0.0.0, reported as missing"; _r=1; }
    expect_eq "$(starts)" 1 || { fail "the server was started again"; _r=1; }
    [ -f "$DATA/config.good" ] || { fail "config.good was not written"; _r=1; }
    [ ! -e "$DATA/state/boot-retry" ] || { fail "the boot retry goes on"; _r=1; }
    webui stop > /dev/null
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 LISTEN_ALL=1 LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.1"
    expect_eq "$(missing restart)" "127.0.0.1:$P2" || { fail "another port"; _r=1; }
    if [ -n "$(cat /proc/net/if_inet6 2>/dev/null)" ]; then
        cfg "PORT=$P2" LISTEN_LOOPBACK=0 LISTEN_ALL=1 LISTEN_IPV4=0 LISTEN_ADDRESSES=127.0.0.1
        expect_eq "$(missing restart)" "127.0.0.1:$P2" || { fail "only [::] is held"; _r=1; }
    fi
    kill "$BLOCK"; return $_r
}
# the boot retry still does its work: an address that cannot be bound is named by the status and tried again; once it
# is free it is bound, the config is recorded as good and the retry ends
t_boot_retry_binds_missing() {
    real_daemon || return $?
    printf '#!/bin/sh\necho "1: lo    inet 127.0.0.1/8 scope host lo"\n' > "$STUB/ip"; chmod 755 "$STUB/ip"
    cfg "PORT=$P1" START_IN_BFU=1 LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2"
    sh "$MOD/service.sh"
    wait_for '[ -e "$DATA/state/boot-retry" ]' || { fail "no retry"; return 1; }
    expect_eq "$(missing)" "127.0.0.1:$P2" || return 1
    [ ! -f "$DATA/config.good" ] || { fail "recorded as good"; return 1; }
    kill "$BLOCK"; wait_for '[ ! -e "$DATA/state/boot-retry" ]' || wait_for '[ ! -e "$DATA/state/boot-retry" ]' || { fail "not bound"; return 1; }
    expect_eq "$(missing)" "" || return 1
    expect_eq "$(starts)" 2 || return 1
    [ -f "$DATA/config.good" ] || fail "not recorded as good"
}
# without awk (Android 7 and 8) an address that is bound is not called missing, one that is not still is, and the
# listener is found by its socket when the pid file is lost
t_no_awk_listener() {
    real_daemon || return $?; no_awk || return 1; _r=0
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.1
    expect_eq "$(missing restart)" "" || { fail "a bound address"; _r=1; }
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=127.0.0.1,192.0.2.9"
    expect_eq "$(missing restart)" "192.0.2.9:$P1" || { fail "an address that is not there"; _r=1; }
    rm "$DATA/state/vddropbear.pid"
    expect_has "$(webui status)" "pid=$(listener)
" || { fail "pid file lost"; _r=1; }
    kill "$BLOCK"; return $_r
}
# without awk the updater says so, in its output and in the journal the page reads, and leaves a pending update as it
# is (it took target.json for damaged and dropped it); status needs no awk; with awk the update is finished
t_vdlu_no_awk() {
    vdlu_setup; _path=$PATH; _r=0
    vdlu_tree "$W/v2" 2; mkdir "$W/v2/system"; echo x > "$W/v2/system/x"; vfeed "$W/v2" "$W/feed" 2
    no_awk || return 1
    for _v in check run resume boot; do
        rm -f "$VD/journal.json"
        out=$(veng $_v 2>&1) && { fail "$_v: exit 0"; _r=1; }
        expect_has "$out" "no awk" || { fail "$_v: $out"; _r=1; }
        case $_v in run|resume) expect_has "$(cat "$VD/journal.json" 2>&1)" '"state":"ERROR"' && expect_has "$(veng status 2>/dev/null)" '"error":"no awk' || { fail "$_v: journal"; _r=1; } ;; esac
    done
    PATH=$_path; veng run >/dev/null 2>&1
    expect_has "$(cat "$VD/journal.json")" '"state":"PENDING_REBOOT"' || return 1
    s=$(cat "$VD/journal.json" "$VD/target.json" "$VD/plan.tsv" | cksum)
    PATH="$STUB:$W/noawk"; for _v in run boot; do veng $_v >/dev/null 2>&1; done; PATH=$_path
    expect_eq "$(cat "$VD/journal.json" "$VD/target.json" "$VD/plan.tsv" 2>&1 | cksum)" "$s" || { fail "the pending update was changed"; return 1; }
    veng boot >/dev/null 2>&1
    expect_has "$(cat "$VD/journal.json")" '"state":"DONE"' && expect_eq "$(cat "$MD/system/x")" x && return $_r
}
# Keys tab: "Add key" takes a key with restrictions before it (the user guide's own example; blanks and escaped quotes
# inside command="..."), alone or among several; an incomplete key is refused also behind restrictions and nothing is
# added; an option the server does not know is named by the backend. The page's addKey() against the real backend.
t_webui_page_add_key_options() {
    node -e "" >/dev/null 2>&1 || return 77
    cat > "$W/p.js" <<'JS'
const cp = require("child_process"), SH = process.argv[2], TOASTS = [], BOX = { value: process.argv[3] };
const $ = q => q === "#newKey" ? BOX : {};
const t = k => k, toast = (m, err) => TOASTS.push((err ? "E:" : "I:") + m);
const loadKeys = async () => {}, b64enc = s => Buffer.from(s).toString("base64");
async function exec(c) { const r = cp.spawnSync("sh", ["-c", c], { encoding: "utf8" }); return { errno: r.status, stdout: r.stdout, stderr: r.stderr }; }
JS
    sed -n '/^const shq = /p; /^function apiErr(/,/r\.stdout; }$/p; /^async function api(/,/^}/p; /^async function apiIn(/,/^}/p; /^const ERR_KEYS = /,/};$/p; /^function ok(/,/^}/p; /^function validKey(/,/^}/p; /^async function addKey(/,/^}/p' "$MOD/webroot/scripts.js" >> "$W/p.js"
    echo 'addKey().catch(e => toast(e.message, true)).then(() => process.stdout.write(TOASTS.join("|")));' >> "$W/p.js"
    b=AAAAC3NzaC1lZDI1NTE5AAAAI; r=0; : > "$W/want"
    k1="ssh-ed25519 ${b}BERERERERERERERERERERERERERERERERERERERERER one@example"
    k2="restrict,command=\"uptime\" ssh-ed25519 ${b}DMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz job@host"
    k3="command=\"echo \\\"a\\\" b \\\"c\\\"\",no-pty ssh-ed25519 ${b}ERERERERERERERERERERERERERERERERERERERERERE three@example"
    k4="command=\"ls -l /data\" ssh-ed25519 ${b}FVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVVV four@example"
    k5="ssh-ed25519 ${b}GZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZm five@example"
    k6="ssh-ed25519 ${b}Hd3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3 six@example"
    add() { # what the page says, the paste, the lines that are new in authorized_keys
        [ -z "$3" ] || printf '%s\n' "$3" >> "$W/want"
        expect_eq "$(node "$W/p.js" "$WEBUI" "$2" 2>&1)" "$1" || { fail "[$2]"; r=1; }
        expect_eq "$(cat "$CE/authorized_keys" 2>/dev/null)" "$(cat "$W/want")" || { fail "[$2]: authorized_keys"; cat "$CE/authorized_keys" > "$W/want"; r=1; }
    }
    add I:toast_key_added "$k1" "$k1"
    add I:toast_key_added "$k2" "$k2"
    add I:toast_key_added "$k3" "$k3"
    add I:toast_key_added "# mine
$k4
$k5" "$k4
$k5"
    for k in "ssh-ed25519 ${b}Hd3d3 six@example" "restrict ssh-ed25519 ${b}Hd3d3 six@example" 'restrict,command="uptime"' "command=\"uptime $k6" "$k6
restrict ssh-ed25519 ${b}Hd3d3"; do add E:keys_invalid "$k" ""; done
    add "E:err: unsupported key option" "from=\"192.0.2.1\" $k6" ""
    return $r
}

# forward_session <address:port>: restart the server with the config as it is, one session with that remote forward open
forward_session() {
    rm -f "$FAKE/session"; echo "$1" > "$FAKE/forward"
    webui restart > "$W/restart.out"
    wait_for '[ -s "$FAKE/session" ]' || { fail "no session with the forward $1: $(cat "$W/restart.out")"; return 1; }
    S=$(cat "$FAKE/session")
}
status_pid() { webui status | sed -n 's/^running=//p;s/^pid=//p' | tr '\n' ' '; }
# A session with a remote forward (ssh -R) owns a listening socket too and outlives the listener: it is not the server,
# also when it forwards the server's own port on another address. With the listener gone the status says stopped and
# Action starts the server; a port that cannot be bound is not recorded as good, and the last one that worked is back.
t_remote_forward_not_listener() {
    real_daemon || return $?; _r=0
    row() { # forward, config...
        _f=$1; shift; cfg "PORT=$P1" ALLOW_REMOTE_FORWARD=1 "$@"
        forward_session "$_f" || { _r=1; return; }
        _l=$(listener); kill -9 "$_l"; wait_for '! alive "$_l"'
        expect_eq "$(status_pid)" "0  " || { fail "$_f with $*: the session $S is taken for the server"; _r=1; }
        out=$(sh "$MOD/action.sh" 2>&1)
        [ "$(listener)" != "$_l" ] && expect_eq "$(status_pid)" "1 $(listener) " || { fail "$_f with $*: Action: $out"; _r=1; }
        alive "$S" || { fail "$_f with $*: the session was ended"; _r=1; }
        webui stop > /dev/null
    }
    row 127.0.0.1:0 LISTEN_IPV6=0
    row "127.0.0.1:$P1" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.2
    if [ -n "$(cat /proc/net/if_inet6 2>/dev/null)" ]; then
        row "[::1]:$P1" LISTEN_IPV6=0
        row "[::]:$P1" LISTEN_ALL=1 LISTEN_IPV6=0
        row "127.0.0.1:$P1" LISTEN_IPV4=0
    fi
    cfg "PORT=$P1" ALLOW_REMOTE_FORWARD=1 LISTEN_IPV6=0
    forward_session 127.0.0.1:0 || return 1
    cfg "PORT=$P2" ALLOW_REMOTE_FORWARD=1 LISTEN_IPV6=0
    webui restart > "$W/restart.out"
    alive "$S" || { fail "the session did not outlive the restart"; return 1; }
    ! grep -q "^PORT=$P2" "$DATA/config.good" || { fail "PORT=$P2 is taken, recorded as good"; _r=1; }
    expect_eq "$(status_pid)" "1 $(listener) " || { fail "after the restart"; _r=1; }
    alive "$(listener)" && expect_has "$(tr '\0' ' ' < "/proc/$(listener)/cmdline")" "-p 127.0.0.1:$P1 " || { fail "not back on the port that worked"; _r=1; }
    kill "$BLOCK"; return $_r
}
# The pid file is lost while the server runs and an older session with a remote forward is open: the server is found,
# whatever it listens on.
t_lost_pidfile_finds_listener() {
    real_daemon || return $?; _r=0
    row() { # config...
        cfg "PORT=$P1" ALLOW_REMOTE_FORWARD=1 LISTEN_IPV6=0
        forward_session 127.0.0.1:0 || { _r=1; return; }
        cfg "PORT=$P1" ALLOW_REMOTE_FORWARD=1 "$@"
        webui restart > /dev/null; rm -f "$DATA/state/vddropbear.pid"
        alive "$S" && alive "$(listener)" || { fail "$*: session or server not there"; _r=1; }
        expect_eq "$(status_pid)" "1 $(listener) " || { fail "$*: the session is $S"; _r=1; }
        webui stop > /dev/null
        [ -z "$(fake_pids)" ] || { fail "$*: Stop left $(fake_pids | tr '\n' ' ')"; _r=1; kill_fakes; }
    }
    row LISTEN_IPV6=0
    row LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=127.0.0.2,127.0.0.3:$P1"
    row LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=192.0.2.9,127.0.0.1:$P2,127.0.0.2"
    row LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=localhost
    row LISTEN_ALL=1 LISTEN_IPV6=0
    if [ -n "$(cat /proc/net/if_inet6 2>/dev/null)" ]; then
        row LISTEN_IPV4=0
        row LISTEN_ALL=1
        row LISTEN_ALL=1 LISTEN_IPV4=0
        row LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=[2001:db8::9]:$P1,0:0:0:0:0:0:0:1"
    fi
    kill "$BLOCK"
    # an address as the kernel lists it in /proc/net/tcp6, against python's own reading of it
    for _a in ::1 :: 2001:db8::5 2001:db8:0:1:: 1:2:3:4:5:6:7:8 2001:DB8::a00:1 fe80::12:3%wlan0 ::2:3:4:5:6:7:8 192.0.2.9; do
        expect_eq "$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; _vddb_hex "$_a" 2222)" "$("$_py" -c '
import socket, struct, sys
a = sys.argv[1].split("%")[0]; b = socket.inet_pton(socket.AF_INET6 if ":" in a else socket.AF_INET, a)
print("".join("%08X" % x for x in struct.unpack("<%dI" % (len(b) // 4), b)) + ":08AE")' "$_a")" || { fail "$_a"; _r=1; }
    done
    for _a in localhost cafe "" 1:2:3 1::2::3 ::ffff:192.0.2.9 192.0.2; do
        expect_eq "$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; _vddb_hex "$_a" 2222 2>&1)" ":08AE" || { fail "[$_a]"; _r=1; }
    done
    return $_r
}

# --- the key and the account list: a full disk, two changes at once -----------------
KA="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
KB="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0NDQ0N two@example"
KC="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMzMz three@example"
KD="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIERERERERERERERERERERERERERERERERERERERERERE four@example"
PW='pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011'
# keys / accounts: write the list, one argument per line; users: the accounts as the page lists them, sorted
keys() { mkdir -p "$CE"; chmod 700 "$CE"; printf '%s\n' "$@" > "$CE/authorized_keys"; chmod 600 "$CE/authorized_keys"; }
accounts() { mkdir -p "$CE"; chmod 700 "$CE"; for _u; do printf '%s:%s\n' "$_u" "$PW"; done > "$CE/passwd"; chmod 600 "$CE/passwd"; }
users() { webui list-pw | while read -r _u; do printf '%s' "$_u" | base64 -d; echo; done | sort | tr '\n' ' '; }
# listed <key>: how often the page lists that line
listed() { webui list-keys | cut -f2 | grep -cxF "$(b64 "$1")"; }
# disk_left <n> <command>: a disk that takes n blocks of 512 bytes per file and not a byte more, for root too. A write
# that does not fit whole is cut and the next one fails, as with "No space left" (https://man7.org/linux/man-pages/man2/write.2.html)
disk_left() { _n=$1; shift; ( trap '' XFSZ; ulimit -S -f "$_n"; "$@" ) }
# secrets: names, modes and contents in the store
secrets() { (cd "$CE" && ls -lA | sed 1d | cut -c1-10 && ls -A && cksum ./*) | tr '\n' ' '; }
# refused <blocks left> <stdin> <verb> [argument...]: "err: write failed", a failure exit, and the store is as it was
refused() {
    _b=$1 _in=$2; shift 2; _s=$(secrets)
    _out=$(b64 "$_in" | disk_left "$_b" sh "$WEBUI" "$@" 2>/dev/null) && { fail "$1 ${2:-}, $_b blocks left: exit 0"; r=1; }
    expect_eq "$_out" "err: write failed" || { fail "$1 ${2:-}, $_b blocks left: the answer"; r=1; }
    expect_eq "$(secrets)" "$_s" || { fail "$1 ${2:-}, $_b blocks left: the store was changed"; r=1; }
}
# filler <n>: a comment line of n bytes, its line end counted but not printed
filler() { printf '#%0*d' "$(($1 - 2))" 0; }

# F55: the last key or account of the list is removed on a full disk, or on one where the rest of the list does not
# fit by one byte: an error, and every key and account is still there
t_full_disk_last_line_kept() {
    r=0
    keys "$KA" "$KB"; accounts root shell
    refused 0 x del-key 2 "$(b64 "$KB")"
    keys "$KA" "$KB"; accounts root shell
    refused 0 x del-key 2
    refused 0 x del-pw shell
    keys "$(filler $((512 - ${#KA})))" "$KA" "$KB"
    { filler $((507 - ${#PW})); echo; printf '%s:%s\n' root "$PW" shell "$PW"; } > "$CE/passwd"
    expect_eq "$(sed '$d' "$CE/authorized_keys" | wc -c | tr -d ' ') $(sed '$d' "$CE/passwd" | wc -c | tr -d ' ')" "513 513" || return 1
    refused 1 x del-key 3
    refused 1 x del-pw shell
    return $r
}
# F55: a key that does not fit whole is not added in part: an error, and the list is as it was, also when its last line
# has no line end. With space again the same key is added.
t_full_disk_key_not_cut() {
    r=0
    keys "$(filler $((511 - ${#KA} - ${#KB})))" "$KA"   # 513 bytes with the new line
    refused 1 "$KB" add-key
    { filler $((510 - ${#KA})); echo; printf '%s' "$KA"; } > "$CE/authorized_keys"   # 510 bytes: the line end fits, the key does not
    refused 1 "$KB" add-key
    printf '%s' "$KA" > "$CE/authorized_keys"
    refused 0 "$KB" add-key
    expect_eq "$(webui_in "$KB" add-key)" ok || r=1
    expect_eq "$(listed "$KA") $(listed "$KB")" "1 1" || { fail "with space again"; r=1; }
    return $r
}
# On a full disk every other change is refused whole too. The server restarts there with both keys, and with space again
# the same removal works.
t_full_disk_change_refused() {
    r=0; cfg PORT=2299; daemon_first 'ulimit -S -f unlimited'
    keys "$KA" "$KB"; accounts root shell
    webui start > /dev/null; next_daemon "" || { fail "no server"; return 1; }
    p=$(listener)
    refused 0 x del-key 1 "$(b64 "$KA")"
    refused 0 x del-pw root
    refused 0 "$PW" set-pw tester
    refused 0 "$PW" set-pw root
    refused 0 "$PW" set-pw shell
    disk_left 0 sh "$WEBUI" restart > /dev/null 2>&1
    next_daemon "$p" || { fail "no server after a restart on the full disk"; return 1; }
    expect_eq "$(cat "$(sed -n 's/^DROPBEAR_AUTHKEYS=//p' "$FAKE/env.$(listener)")")" "$KA
$KB" || { fail "the keys the server reads"; r=1; }
    expect_eq "$(webui del-key 1 "$(b64 "$KA")") $(webui del-pw root)" "ok ok" || r=1
    expect_eq "$(cat "$CE/authorized_keys") $(users)" "$KB shell " || r=1
    return $r
}
# The only key and the only account can be removed on a full disk: an empty list is left, 0600, and no other file
t_full_disk_only_one_removed() {
    r=0
    keys "$KA"; accounts root
    expect_eq "$(disk_left 0 sh "$WEBUI" del-key 1 "$(b64 "$KA")" 2>/dev/null)" ok || r=1
    expect_eq "$(disk_left 0 sh "$WEBUI" del-pw root 2>/dev/null)" ok || r=1
    expect_eq "$(webui list-keys)$(webui list-pw)" "" || r=1
    expect_eq "$(cat "$CE/authorized_keys" "$CE/passwd" | wc -c | tr -d ' ') $(ls -A "$CE" | tr '\n' ' ')" "0 authorized_keys passwd " || r=1
    expect_eq "$(mode_of "$CE/authorized_keys") $(mode_of "$CE/passwd")" "-rw------- -rw-------" || r=1
    printf '%s' "$KA" > "$CE/authorized_keys"
    expect_eq "$(disk_left 0 sh "$WEBUI" del-key 1 2>/dev/null)$(wc -c < "$CE/authorized_keys" | tr -d ' ')" ok0 || { fail "a line without a line end"; r=1; }
    expect_eq "$(webui_in "$KB" add-key)$(listed "$KB")" ok1 || r=1
    return $r
}
# A new list that fits to the last byte is written, one byte more is refused
t_change_fills_the_disk() {
    r=0
    fits() { # file, stdin, verb...
        _f=$CE/$1 _in=$2; shift 2
        expect_eq "$(b64 "$_in" | disk_left 1 sh "$WEBUI" "$@" 2>/dev/null)" ok || { fail "$1 ${2:-} with exactly the space it needs"; r=1; }
        expect_eq "$(wc -c < "$_f" | tr -d ' ')" 512 || { fail "$1 ${2:-}: the size of the list"; r=1; }
    }
    accounts root
    keys "$(filler $((511 - ${#KA})))" "$KA" "$KB"; fits authorized_keys x del-key 3
    keys "$KB" "$(filler $((511 - ${#KA})))" "$KA"; fits authorized_keys x del-key 1
    keys "$KB" "$(filler $((512 - ${#KA})))" "$KA"; refused 1 x del-key 1
    keys "$(filler $((510 - ${#KA} - ${#KB})))" "$KA"; fits authorized_keys "$KB" add-key
    expect_eq "$(listed "$KB")" 1 || r=1
    n=$((512 - 14 - ${#PW} * 2))   # beside the two specs: "root:", "tester:" and two line ends
    { filler $n; echo; printf 'root:%s\n' "$PW"; } > "$CE/passwd"; fits passwd "$PW" set-pw tester
    expect_eq "$(users)" "root tester " || r=1
    { filler $((n + 1)); echo; printf 'root:%s\n' "$PW"; } > "$CE/passwd"; refused 1 "$PW" set-pw tester
    { filler $((506 - ${#PW})); echo; printf '%s:%s\n' root "$PW" shell "$PW"; } > "$CE/passwd"; fits passwd x del-pw shell
    return $r
}
# Comments, blank lines, blanks at the ends of a line, backslashes and the order stay, byte for byte; a last line without
# a line end gets one; the file is 0600 after each of the four verbs
t_change_keeps_other_lines() {
    r=0; t=$(printf '\t'); c="$KC  "; mkdir -p "$CE"; chmod 700 "$CE"
    top="# my keys \\n \\

  # indented
$KB
$t"
    same() { # file, what it holds now
        printf '%s\n' "$2" > "$W/want"
        cmp "$W/want" "$CE/$1" || { fail "$1: other lines were changed"; r=1; }
        expect_eq "$(mode_of "$CE/$1")" "-rw-------" || r=1
    }
    printf '%s\n%s\n%s' "$top" "$KA" "$c" > "$CE/authorized_keys"; chmod 644 "$CE/authorized_keys"
    expect_eq "$(webui del-key 6)" ok || r=1
    same authorized_keys "$top
$c"
    printf '%s\n%s' "$top" "$c" > "$CE/authorized_keys"; chmod 644 "$CE/authorized_keys"
    expect_eq "$(webui_in "$KA" add-key)" ok || r=1
    same authorized_keys "$top
$c
$KA"
    top="# accounts \\n

shell:$PW"
    printf '%s\nroot:%s\n # end' "$top" "$PW" > "$CE/passwd"; chmod 644 "$CE/passwd"
    expect_eq "$(webui del-pw root)" ok || r=1
    same passwd "$top
 # end"
    printf '%s\nroot:%s\n # end' "$top" "$PW" > "$CE/passwd"; chmod 644 "$CE/passwd"
    expect_eq "$(webui_in "$PW" set-pw root)" ok || r=1
    same passwd "$top
 # end
root:$PW"
    return $r
}

# hold_lock: a live process ($HOLDER) has the start lock, as a start or a save half way through. Who waits for it does so
# for 40 s: the limits of 20 s below tell that from a slow machine.
hold_lock() { sleep 60 & HOLDER=$!; printf '%s %s\n' "$HOLDER" "$(cat /proc/sys/kernel/random/boot_id)" > "$DATA/state/start.lock"; }
# slow <seconds> <tools> <file>...: each of those tools (of mv, chmod, tail) leaves $W/slow and takes so much longer on
# one of those files: two changes started together are both half way through at the same moment
slow() {
    _s=$1 _k=$2; shift 2; _c=""; for _f; do _c="$_c${_c:+|}*'$_f'*"; done
    for _t in $_k; do
        _p=$(PATH=${PATH#*:}; command -v "$_t")
        printf '#!/bin/sh\ncase "$*" in %s) : > "%s/slow"; sleep %s ;; esac\nexec %s "$@"\n' "$_c" "$W" "$_s" "$_p" > "$STUB/$_t"
        "$(PATH=${PATH#*:}; command -v chmod)" 755 "$STUB/$_t"
    done
}
# no_lock_left <what>: nothing of the lock is left behind
no_lock_left() { [ -z "$(ls "$DATA/state" | grep '^start\.lock')" ] || { fail "$1: the lock was not given back"; r=1; }; }

# F58: while a start or a save has the lock, no key and no account is changed; the change then goes by what the lists
# hold after the wait
t_change_waits_and_reads_again() {
    r=0; keys "$KA" "$KB" "$KC"; accounts root shell; s=$(secrets)
    hold_lock
    webui del-key 2 "$(b64 "$KB")" > "$W/a1" & p1=$!
    webui_in "$KD" add-key > "$W/a2" & p2=$!
    webui_in "$PW" set-pw tester > "$W/a3" & p3=$!
    webui del-pw shell > "$W/a4" & p4=$!
    sleep 1.5
    expect_eq "$(secrets)" "$s" || { fail "changed while another had the lock"; r=1; }
    expect_eq "$(cat "$W/a1" "$W/a2" "$W/a3" "$W/a4")" "" || { fail "answered while another had the lock"; r=1; }
    # what the holder does: key 1 goes, key D comes with another comment, one account more
    keys "$KB" "$KC" "${KD% *} other@example"; accounts root shell extra
    rm -f "$DATA/state/start.lock"; wait $p1 $p2 $p3 $p4; kill "$HOLDER"
    expect_eq "$(cat "$W/a1")" "err: key list changed, reload" || { fail "del-key"; r=1; }
    expect_eq "$(cat "$W/a2")" "err: key already present (remove it first)" || { fail "add-key"; r=1; }
    expect_eq "$(cat "$W/a3" "$W/a4" | tr '\n' ' ')" "ok ok " || { fail "set-pw and del-pw"; r=1; }
    expect_eq "$(cat "$CE/authorized_keys")" "$KB
$KC
${KD% *} other@example" || r=1
    expect_eq "$(users)" "extra root tester " || r=1
    return $r
}
# F58: two changes in the same moment: what was answered with ok is so afterwards, nothing else is lost
t_two_changes_same_moment() {
    r=0; mkdir -p "$CE"; slow 0.4 "mv chmod tail" "$CE/authorized_keys" "$CE/passwd"
    a=$(b64 "$KA"); b=$(b64 "$KB"); reload="err: key list changed, reload"
    gone_if_ok() { # answer, key
        case "$1:$(listed "$2")" in "ok:0"|"$reload:1") ;; *) fail "two removals: answer [$1], ${2##* } is listed $(listed "$2") times"; r=1 ;; esac
    }
    keys "$KA" "$KB" "$KC"
    webui del-key 1 "$a" > "$W/a1" & webui del-key 2 "$b" > "$W/a2"; wait $!
    gone_if_ok "$(cat "$W/a1")" "$KA"; gone_if_ok "$(cat "$W/a2")" "$KB"
    expect_has "$(cat "$W/a1" "$W/a2")" ok || r=1
    expect_eq "$(listed "$KC")" 1 || r=1

    keys "$KA" "$KB" "$KC"
    webui del-key 1 "$a" > "$W/a1" & webui del-key 1 "$a" > "$W/a2"; wait $!
    expect_eq "$(sort "$W/a1" "$W/a2" | tr '\n' ' ')" "$reload ok " || { fail "the same key removed twice"; r=1; }
    expect_eq "$(listed "$KA") $(listed "$KB") $(listed "$KC")" "0 1 1" || r=1

    keys "$KA" "$KB"
    webui del-key 1 "$a" > "$W/a1" & webui_in "$KD" add-key > "$W/a2"; wait $!
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')$(listed "$KA") $(listed "$KB") $(listed "$KD")" "ok ok 0 1 1" || { fail "a removal beside an add"; r=1; }

    keys "$KB"
    webui_in "$KD" add-key > "$W/a1" & webui_in "$KD" add-key > "$W/a2"; wait $!
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')$(listed "$KB") $(listed "$KD")" "ok ok 1 1" || { fail "the same key added twice"; r=1; }

    accounts root shell
    webui_in "$PW" set-pw tester > "$W/a1" & webui del-pw root > "$W/a2"; wait $!
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')$(users)" "ok ok shell tester " || { fail "set-pw beside del-pw"; r=1; }
    return $r
}
# F58: a key or an account is changed while a save moves the store (START_IN_BFU), each of the two first: the store in
# use afterwards has the change, and the other one holds no list
t_change_beside_store_switch() {
    r=0; cfg START_IN_BFU=0 PORT=2299; keys "$KA" "$KB"; accounts root shell
    slow 1 mv "$DATA/config"
    webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config > "$W/a1" & p1=$!
    wait_for '[ -e "$W/slow" ]' || { fail "the save did not get there"; return 1; }
    webui del-key 1 "$(b64 "$KA")" > "$W/a2" & p2=$!
    webui_in "$KD" add-key > "$W/a3" & p3=$!
    webui_in "$PW" set-pw tester > "$W/a4" & p4=$!
    wait $p1 $p2 $p3 $p4
    expect_eq "$(cat "$W/a1" "$W/a2" "$W/a3" "$W/a4" | tr '\n' ' ')" "ok ok ok ok " || r=1
    expect_eq "$(listed "$KA") $(listed "$KB") $(listed "$KD") $(users)" "0 1 1 root shell tester " || { fail "the save first: keys A B D and the accounts in use"; r=1; }
    [ -s "$DE/authorized_keys" ] && [ ! -e "$CE/authorized_keys" ] && [ ! -e "$CE/passwd" ] || { fail "the save first: a list is left in the old store"; r=1; }

    rm -f "$W/slow"; mkdir -p "$DE"; chmod 700 "$DE"; keys "$KA" "$KB"; accounts root shell
    mv "$CE/authorized_keys" "$CE/passwd" "$DE/"; cfg START_IN_BFU=1 PORT=2299
    slow 1 "mv chmod" "$DE/authorized_keys"
    webui del-key 1 "$(b64 "$KA")" > "$W/a1" & p1=$!
    wait_for '[ -e "$W/slow" ]' || { fail "the removal did not get there"; return 1; }
    webui_in "$(printf 'START_IN_BFU=0\nPORT=2299')" set-config > "$W/a2"; wait $p1
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')$(listed "$KA") $(listed "$KB") $(users)" "ok ok 0 1 root shell " || { fail "the removal first: keys A B and the accounts in use"; r=1; }
    [ ! -e "$DE/authorized_keys" ] && [ ! -e "$DE/passwd" ] || { fail "the removal first: a list is left readable before the unlock"; r=1; }
    return $r
}
# F58: Save pressed twice with START_IN_BFU changed: the second save finds the store moved already and leaves it there
t_two_saves_same_moment() {
    r=0; cfg START_IN_BFU=0 PORT=2299; keys "$KA" "$KB"; accounts root shell
    slow 1 mv "$DATA/config"
    webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config > "$W/a1" & p1=$!
    wait_for '[ -e "$W/slow" ]' || { fail "the save did not get there"; return 1; }
    webui_in "$(printf 'START_IN_BFU=1\nPORT=2299')" set-config > "$W/a2"; wait $p1
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')" "ok ok " || r=1
    expect_eq "$(listed "$KA") $(listed "$KB") $(users)" "1 1 root shell " || { fail "keys A B and the accounts after the two saves"; r=1; }
    return $r
}
# Two different keys added in the same moment are both there, each on its own line
t_two_adds_same_moment() {
    mkdir -p "$CE"; slow 0.4 "mv chmod tail" "$CE/authorized_keys"; r=0
    keys "$KA"
    webui_in "$KB" add-key > "$W/a1" & webui_in "$KC" add-key > "$W/a2"; wait $!
    expect_eq "$(cat "$W/a1" "$W/a2" | tr '\n' ' ')$(listed "$KA") $(listed "$KB") $(listed "$KC")" "ok ok 1 1 1" || r=1
    return $r
}
# The lists and the status are read at once while a start or a save has the lock
t_reads_never_wait() {
    r=0; cfg PORT=2299; keys "$KA" "$KB"; accounts root shell; hold_lock
    t0=$(date +%s)
    expect_eq "$(listed "$KA") $(listed "$KB") $(users)" "1 1 root shell " || r=1
    expect_has "$(webui status)" "port=2299
" || r=1
    t1=$(date +%s); [ $((t1 - t0)) -le 20 ] || { fail "the reads took $((t1 - t0)) s"; r=1; }
    kill -0 "$HOLDER" && expect_eq "$(cut -d' ' -f1 "$DATA/state/start.lock")" "$HOLDER" || { fail "the lock was taken from its holder"; r=1; }
    kill "$HOLDER"; return $r
}
# Whatever a change answers, the lock is free afterwards, and the restart the page calls next does not wait
t_change_gives_lock_back() {
    cfg PORT=2299; fail_stubs || return 1; r=0
    row() { # answer (its start), stdin, verb...
        _w=$1 _in=$2; shift 2
        case "$(b64 "$_in" | sh "$WEBUI" "$@" 2>/dev/null)" in "$_w"*) ;; *) fail "$*: not [$_w]"; r=1 ;; esac
        no_lock_left "$* ($_w)"
    }
    row "err: no keys" x del-key 1
    row ok x del-pw root
    row ok "$KA" add-key
    row ok "$KA" add-key
    row "err: key already present (remove it first)" "${KA% *} other@example" add-key
    row "err: not a public key" "not a key" add-key
    row "err: bad key data" "ssh-ed25519 AAAA one@example" add-key
    row "err: no such key" x del-key 7
    row "err: key list changed, reload" x del-key 1 "$(b64 "$KB")"
    row "err: bad index" x del-key x
    row ok "$PW" set-pw root
    row "err: bad hash spec" x set-pw root
    row "err: bad user" "$PW" set-pw "a b"
    row "err: bad user" x del-pw ""
    FAIL_MV=$CE/authorized_keys; export FAIL_MV; row "err: " x del-key 1
    FAIL_MV=$CE/passwd; row "err: " x del-pw root; row "err: " "$PW" set-pw shell; unset FAIL_MV
    # the lock can be written, the list cannot
    keys "$KA" "$(filler 600)" "$KB"; { filler 600; echo; printf 'root:%s\n' "$PW"; } > "$CE/passwd"
    refused 1 x del-key 1; no_lock_left "del-key, disk full"
    refused 1 "$PW" set-pw shell; no_lock_left "set-pw, disk full"
    disk_left 1 sh "$WEBUI" del-pw root > /dev/null 2>&1; no_lock_left "del-pw, disk full"
    b64 "$KC" | disk_left 1 sh "$WEBUI" add-key > /dev/null 2>&1; no_lock_left "add-key, disk full"
    t0=$(date +%s); out=$(webui restart); t1=$(date +%s)
    expect_has "$out" "running=1" || r=1
    [ $((t1 - t0)) -le 20 ] || { fail "the restart took $((t1 - t0)) s"; r=1; }
    return $r
}
# A lock whose holder is dead or from an earlier boot, or that names nobody, and a lock that cannot be written: every
# change is made at once
t_change_with_dead_lock() {
    r=0; b=$(cat /proc/sys/kernel/random/boot_id); sh -c 'exit 0' & d=$!; wait $d
    four() { # what, the lock before each change
        keys "$KA" "$KB"; accounts root shell
        for _i in 1 2 3 4; do
            [ -z "$2" ] || printf '%s\n' "$2" > "$DATA/state/start.lock"
            t0=$(date +%s)
            case $_i in 1) out=$(webui del-key 1 "$(b64 "$KA")") ;; 2) out=$(webui_in "$KC" add-key) ;; 3) out=$(webui_in "$PW" set-pw tester) ;; 4) out=$(webui del-pw root) ;; esac
            t1=$(date +%s)
            expect_eq "$out" ok && [ $((t1 - t0)) -le 20 ] || { fail "$1, change $_i: $((t1 - t0)) s"; r=1; }
        done
        expect_eq "$(cat "$CE/authorized_keys") $(users)" "$KB
$KC shell tester " || { fail "$1"; r=1; }
    }
    four "a dead holder" "$d $b"
    four "an earlier boot" "$$ earlier-boot"
    four "no holder" garbled
    rm -f "$DATA/state/start.lock"; [ "$(id -u)" != 0 ] || return $r
    chmod 555 "$DATA/state"; four "a lock that cannot be written" ""; chmod 755 "$DATA/state"
    return $r
}
# A key and an account are changed while the server starts: both changes are made, one server runs
t_change_beside_start() {
    r=0; cfg PORT=2299; keys "$KA" "$KB"; accounts root shell; echo 1 > "$FAKE/setsid-delay"
    webui restart > "$W/a1" & p1=$!
    sleep 0.4
    webui del-key 1 "$(b64 "$KA")" > "$W/a2" & p2=$!
    webui_in "$PW" set-pw tester > "$W/a3"; wait $p1 $p2
    expect_has "$(cat "$W/a1")" "running=1" || r=1
    expect_eq "$(cat "$W/a2" "$W/a3" | tr '\n' ' ')$(cat "$CE/authorized_keys") $(users)" "ok ok $KB root shell tester " || r=1
    # one server launched, by what the servers of this case recorded: fake_pids also sees one that a case before left behind
    wait_for '[ -s "$FAKE/started" ]'
    expect_eq "$(wc -l < "$FAKE/started" | tr -d ' ') $(cat "$FAKE/bind-failed" 2>/dev/null)" "1 " || { fail "servers launched"; r=1; }
    no_lock_left "all three"
    return $r
}
# lock_waits [seconds]: the stand-in toybox notes in $W/waits who asks it for a pause and for how long: who waits for the
# lock does. With seconds a pause takes no time until its caller has asked for that many in all; the one after that lasts
# until $W/free is there: a long wait without the time it takes.
lock_waits() {
    { printf '#!/bin/sh\n[ "$1" != sleep ] || echo "$PPID $2" >> "%s/waits"\n' "$W"
      [ -z "${1:-}" ] || cat <<EOF
if [ "\$1" = sleep ]; then
    awk -v p=\$PPID '\$1 == p { t += \$2 } END { exit t > $1 - 0.01 }' "$W/waits" && exit 0
    while [ -d "$W" ] && [ ! -e "$W/free" ]; do sleep 0.1; done; exit 0
fi
EOF
      sed 1d "$B/toybox"; } > "$W/toybox.new"; cat "$W/toybox.new" > "$B/toybox"
}
# waited <n> <seconds>: n processes have asked for that much and more
waited() { [ "$(awk -v s="$2" '{ t[$1] += $2 } END { for (p in t) if (t[p] > s - 0.01) n++; print n + 0 }' "$W/waits" 2>/dev/null)" = "$1" ]; }

# F55: a list that is there but cannot be read is not taken for an empty one: a key or an account added is an error, and
# the list stays. Root reads every file: SKIP there.
t_change_unreadable_list() {
    [ "$(id -u)" != 0 ] || return 77
    r=0; keys "$KA" "$KB"; accounts root shell; s=$(secrets)
    chmod 000 "$CE/authorized_keys" "$CE/passwd"
    a=$(webui_in "$KC" add-key 2>/dev/null); b=$(webui_in "$PW" set-pw root 2>/dev/null)
    chmod 600 "$CE"/*
    case "$a" in err:*) ;; *) fail "add-key: [$a]"; r=1 ;; esac
    case "$b" in err:*) ;; *) fail "set-pw: [$b]"; r=1 ;; esac
    expect_eq "$(secrets)" "$s" || { fail "the lists were changed"; r=1; }
    return $r
}
# F55: letters that take more than one byte, in a key's comment or a comment line, do not stand in the way of the four
# changes, and stay. Needs a UTF-8 locale in which this sh counts letters, not bytes (else SKIP).
t_change_comment_not_ascii() {
    for l in C.UTF-8 C.utf8 en_US.UTF-8 en_US.utf8; do LC_ALL=$l; export LC_ALL; [ "$(sh -c 'x=é; echo ${#x}' 2>/dev/null)" != 1 ] || break; done
    [ "$(sh -c 'x=é; echo ${#x}' 2>/dev/null)" = 1 ] || return 77
    r=0; ku="${KC% *} Zoë-Müller@example"
    holds() { # what, answer, file, content
        expect_eq "$2" ok || { fail "$1"; r=1; }
        printf '%s\n' "$4" | cmp -s - "$CE/$3" || { fail "$1: the list is not what it should be"; r=1; }
    }
    keys "$KA" "$KB" "$ku"
    holds "a key removed beside such a comment" "$(webui del-key 1 "$(b64 "$KA")" 2>/dev/null)" authorized_keys "$KB
$ku"
    holds "a key with such a comment removed" "$(webui del-key 2 "$(b64 "$ku")" 2>/dev/null)" authorized_keys "$KB"
    holds "a key with such a comment added" "$(webui_in "$ku" add-key 2>/dev/null)" authorized_keys "$KB
$ku"
    holds "a key added after it" "$(webui_in "$KA" add-key 2>/dev/null)" authorized_keys "$KB
$ku
$KA"
    printf '# Zoë\nroot:%s\n' "$PW" > "$CE/passwd"
    holds "an account added below such a comment" "$(webui_in "$PW" set-pw shell 2>/dev/null)" passwd "# Zoë
root:$PW
shell:$PW"
    holds "an account removed below such a comment" "$(webui del-pw root 2>/dev/null)" passwd "# Zoë
shell:$PW"
    return $r
}
# F55: while a list is changed no copy of a key or a password hash is outside the store: with START_IN_BFU=0 they belong on
# encrypted storage, and the module's data folder is readable before the first unlock. Each tool that copies, moves,
# compares or removes looks there before it does its work, so a copy is seen that is gone afterwards.
t_change_no_copy_outside_store() {
    r=0; cfg START_IN_BFU=0; keys "$KA" "$KB"; accounts root shell
    for t in cp mv ln rm cmp dd sync chmod; do
        p=$(PATH=${PATH#*:}; command -v "$t") || continue
        printf '#!/bin/sh\ngrep -rqF -e "%s" -e @example "%s" 2>/dev/null && : > "%s/seen"\nexec "%s" "$@"\n' "${PW##*\$}" "$DATA" "$W" "$p" > "$STUB/$t"
    done
    "$p" 755 "$STUB"/*   # chmod is the last of them
    inside() { # verb, answer
        expect_eq "$2" ok || { fail "$1"; r=1; }
        [ ! -e "$W/seen" ] || { fail "$1: the list was in ${DATA#"$ROOT"} meanwhile"; r=1; }
        rm -f "$W/seen"
    }
    inside del-key "$(webui del-key 1 "$(b64 "$KA")")"
    inside add-key "$(webui_in "$KC" add-key)"
    inside set-pw "$(webui_in "$PW" set-pw tester)"
    inside del-pw "$(webui del-pw root)"
    return $r
}
# F55: on a disk that is really full (a tmpfs of one or three pages is the store) a key that does not fit leaves the list
# as it was, and no other file: no page is free for a list that needs one more, or there is room for one new list but not
# for a second writing of it over the old one. Needs unshare with user namespaces and mount (else SKIP).
t_full_disk_store_of_pages() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    r=0; g=$(getconf PAGESIZE 2>/dev/null) || g=4096
    keys "$(filler $((g - 8 - ${#KA} - ${#KB})))" "$KA" "$KB"   # 6 bytes less than a page
    cp "$CE/authorized_keys" "$W/before"; { cat "$W/before"; printf '%s\n' "$KC"; } > "$W/after"
    expect_eq "$(wc -c < "$W/before" | tr -d ' ')" $((g - 6)) || return 1
    cat > "$W/ondisk" <<'EOF'
mount -t tmpfs -o "size=$1,mode=700" none "$CE" || exit 99
cat "$W/before" > "$CE/authorized_keys" && chmod 600 "$CE/authorized_keys" && cmp -s "$W/before" "$CE/authorized_keys" || exit 99
a=$(printf '%s' "$2" | base64 | tr -d '\n' | sh "$WEBUI" add-key 2>/dev/null)
case "$a" in
    ok) cmp -s "$W/after" "$CE/authorized_keys" || echo "[ok], but the list is not the old one and the key" ;;
    err:*) cmp -s "$W/before" "$CE/authorized_keys" || echo "[$a], but the list was changed: $(wc -c < "$CE/authorized_keys") bytes of $(wc -c < "$W/before")" ;;
    *) echo "the answer: [$a]" ;;
esac
[ "$(ls -A "$CE")" = authorized_keys ] || echo "another file is left: $(ls -A "$CE" | tr '\n' ' ')"
EOF
    for n in 1 3; do
        out=$(W=$W CE=$CE WEBUI=$WEBUI unshare -Urm sh "$W/ondisk" $((n * g)) "$KC" 2>&1); rc=$?
        [ "$rc" != 99 ] || { fail "the store was not made: $out"; return 1; }
        [ -z "$out" ] || { fail "a store of $n pages: $out"; r=1; }
    done
    return $r
}
# F58: a change that is ended while it waits for the lock (TERM, or HUP: the manager app or the shell is closed) is over: it is
# not made once the lock is free. A suite started with nohup hands on that HUP is ignored, which a shell cannot take back:
# python3 does (else SKIP).
t_change_ended_while_waiting() {
    _py=$(command -v python3) || return 77
    r=0; lock_waits; hup='import os, signal, sys; signal.signal(signal.SIGHUP, signal.SIG_DFL); os.execvp("sh", ["sh"] + sys.argv[1:])'
    for s in TERM HUP; do
        keys "$KA" "$KB"; accounts root shell; _s=$(secrets); rm -f "$W/waits"; hold_lock
        "$_py" -c "$hup" "$WEBUI" del-key 1 "$(b64 "$KA")" > "$W/a1" & p1=$!
        "$_py" -c "$hup" "$WEBUI" del-pw root > "$W/a2" & p2=$!
        wait_for 'waited 2 0.1' || { fail "$s: the changes do not wait for the lock"; r=1; }
        kill -"$s" $p1 $p2; rm -f "$DATA/state/start.lock"; { wait $p1 $p2; } 2>/dev/null; kill "$HOLDER"
        expect_eq "$(secrets)" "$_s" || { fail "ended by $s while they waited, and made afterwards: keys $(listed "$KA") $(listed "$KB"), accounts $(users)"; r=1; }
    done
    return $r
}
# F58: a start with a roll back has the lock for about 18 s: for so long no list is changed and nothing is answered, and then
# each of the four changes is made. The 18 s are those the waiting asks for, not those it takes.
t_change_waits_long() {
    r=0; lock_waits 18; keys "$KA" "$KB"; accounts root shell; s=$(secrets); hold_lock
    webui del-key 1 "$(b64 "$KA")" > "$W/a1" & p1=$!
    webui_in "$KC" add-key > "$W/a2" & p2=$!
    webui_in "$PW" set-pw tester > "$W/a3" & p3=$!
    webui del-pw root > "$W/a4" & p4=$!
    _i=0; while [ $_i -lt 6 ] && ! wait_for 'waited 4 18 || [ -s "$W/a1" ] || [ -s "$W/a2" ] || [ -s "$W/a3" ] || [ -s "$W/a4" ]'; do _i=$((_i + 1)); done
    expect_eq "$(cat "$W/a1" "$W/a2" "$W/a3" "$W/a4")" "" || { fail "answered while another had the lock"; r=1; }
    waited 4 18 || { fail "not all four wait for 18 s: $(awk '{ t[$1] += $2 } END { for (p in t) printf "%s ", t[p] }' "$W/waits")"; r=1; }
    expect_eq "$(secrets)" "$s" || { fail "a list was changed while another had the lock"; r=1; }
    rm -f "$DATA/state/start.lock"; : > "$W/free"; wait $p1 $p2 $p3 $p4; kill "$HOLDER"
    expect_eq "$(cat "$W/a1" "$W/a2" "$W/a3" "$W/a4" | tr '\n' ' ')" "ok ok ok ok " || r=1
    expect_eq "$(cat "$CE/authorized_keys") $(users)" "$KB
$KC shell tester " || { fail "the lists afterwards"; r=1; }
    return $r
}
# F58: a verb whose input has not come yet (add-key in a root shell, nothing typed) does not hold the lock: a restart
# beside it is done at once, and the verb does its work when the input comes
t_no_lock_before_input() {
    r=0; cfg ENABLED=0; keys "$KA"; accounts root   # with ENABLED=0 a restart takes the lock and starts no server
    printf '#!/bin/sh\n[ "$1" != -d ] || : > "%s/reads"\nexec "%s" "$@"\n' "$W" "$(command -v base64)" > "$STUB/base64"; chmod 755 "$STUB/base64"
    for v in add-key "set-pw tester" set-config; do
        rm -f "$W/in" "$W/reads"; mkfifo "$W/in"
        sh "$WEBUI" $v < "$W/in" > "$W/a1" & p1=$!
        exec 3> "$W/in"; wait_for '[ -e "$W/reads" ]'
        webui restart > "$W/a2" 3>&- & p2=$!
        wait_for '[ -s "$W/a2" ]' || wait_for '[ -s "$W/a2" ]' || { fail "$v waits for its input: a restart beside it is not done after 10 s"; r=1; }
        expect_eq "$(cat "$W/a1")" "" || { fail "$v did not wait for its input"; r=1; }
        case $v in add-key) b64 "$KC" ;; set-config) b64 ENABLED=0 ;; *) b64 "$PW" ;; esac >&3
        exec 3>&-; wait $p1 $p2
        expect_eq "$(cat "$W/a1") $(head -n 1 "$W/a2")" "ok running=0" || { fail "$v and the restart"; r=1; }
    done
    expect_eq "$(listed "$KC") $(users)" "1 root tester " || r=1
    return $r
}

# --- a port with a leading zero ------------------------------------------------------
# zero_ports: free ports on 127.0.0.1: $PD with an 8 or 9 in it (no octal number), $PO of the digits 0-7 only; $PH, whose
# octal digits $PX are a port of their own, which $BLOCK2 holds. The server reads a port as a decimal number (getaddrinfo:
# strtoul(p, &ep, 10), https://android.googlesource.com/platform/bionic/+/refs/heads/main/libc/dns/net/getaddrinfo.c)
zero_ports() {
    cat > "$W/zero.py" <<'EOF'
import random, signal, socket, sys
def take(p):
    s = socket.socket()
    try: s.bind(("127.0.0.1", p)); return s
    except OSError: s.close()
def find(ok):
    while True:
        p = random.randrange(20000, 27000); s = ok(p) and take(p)
        if s: s.close(); return p
odd = lambda p: bool(set("89") & set(str(p)))
d = find(odd); o = find(lambda p: not odd(p)); b = None
while not b: h = find(lambda p: p not in (d, o)); b = take(int("%o" % h))
b.listen(1); open(sys.argv[1], "w").write("%d %d %d %o\n" % (d, o, h, h)); signal.pause()
EOF
    "$_py" "$W/zero.py" "$W/zero" & BLOCK2=$!
    wait_for '[ -s "$W/zero" ]' || { fail "no ports"; return 1; }
    read -r PD PO PH PX < "$W/zero"
}
# PORT0: the server listens on its address with a port written 08022: nothing is missing, the start at boot is the only
# one and is recorded as good
t_port_leading_zero_boot() {
    real_daemon || return $?; zero_ports || return 1; r=0
    printf '#!/bin/sh\necho "1: lo    inet 127.0.0.1/8 scope host lo"\n' > "$STUB/ip"; chmod 755 "$STUB/ip"
    cfg "PORT=0$PD" START_IN_BFU=1 LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.1
    sh "$MOD/service.sh" 2>/dev/null
    wait_for '[ -s "$FAKE/started" ]' || { fail "no start"; kill "$BLOCK" "$BLOCK2"; return 1; }
    sleep 7   # the first retry comes after 5 s
    expect_eq "$(missing 2>/dev/null)" "" || { fail "it listens on 127.0.0.1, PORT=0$PD"; r=1; }
    expect_eq "$(starts)" 1 || { fail "the server was started again"; r=1; }
    [ -f "$DATA/config.good" ] && [ ! -e "$DATA/state/boot-retry" ] || { fail "not recorded as good, or the boot retry goes on"; r=1; }
    kill "$BLOCK" "$BLOCK2"; return $r
}
# PORT0: the same for more zeros, for a port that would be another one as an octal number, and for a port in
# LISTEN_ADDRESSES; one that is missing is named although its digits, read as octal, are a port that is held. The
# server is found by such a port when the pid file is lost.
t_port_leading_zero_addresses() {
    real_daemon || return $?; zero_ports || return 1; r=0
    row() { # missing addresses, their ports without leading zeros; config...
        _w=$1; shift; cfg LISTEN_LOOPBACK=0 "$@"
        expect_eq "$(missing restart 2>/dev/null | sed 's/:0*/:/g')" "$_w" || { fail "missing with $*"; r=1; }
    }
    row "" "PORT=0$PO" LISTEN_ADDRESSES=127.0.0.1
    row "" "PORT=00$PD" LISTEN_ADDRESSES=127.0.0.1
    row "" "PORT=$P1" "LISTEN_ADDRESSES=127.0.0.1:0$PO,127.0.0.2:0$PD"
    row "127.0.0.1:$PX" "PORT=$PH" "LISTEN_ADDRESSES=127.0.0.1,127.0.0.1:0$PX"
    row "192.0.2.9:$PD" "PORT=0$PD" LISTEN_ADDRESSES=127.0.0.1,192.0.2.9
    found() {
        cfg LISTEN_LOOPBACK=0 "$@"; webui restart > /dev/null 2>&1; rm -f "$DATA/state/vddropbear.pid"
        expect_eq "$(status_pid 2>/dev/null)" "1 $(listener) " || { fail "pid file lost with $*"; r=1; }
        kill_fakes
    }
    found "PORT=0$PD" LISTEN_ADDRESSES=127.0.0.1
    [ -z "$(cat /proc/net/if_inet6 2>/dev/null)" ] || found "PORT=$P1" "LISTEN_ADDRESSES=[::1]:0$PO"
    kill "$BLOCK" "$BLOCK2"; return $r
}
# The smallest and the largest port, 8022 and an empty one (2222): an address is missing only when it cannot be bound
# (tried before with python), and the forms of an address are read as python reads them
t_port_edges_as_before() {
    real_daemon || return $?; r=0
    o=127.83.$(($$ % 250 + 1)).$(($(od -An -N1 -tu1 /dev/urandom) % 250 + 1))   # an address of this run's own
    for p in 1 8022 65535 ""; do
        n=${p:-2222}
        w=$("$_py" -c 'import socket, sys
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try: s.bind((sys.argv[2], int(sys.argv[1]))); s.listen(1)
except OSError: print("%s:%s," % (sys.argv[2], sys.argv[1]), end="")' "$n" "$o")
        cfg "PORT=$p" LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=127.0.0.1:$P1,$o,192.0.2.9"
        expect_eq "$(missing restart)" "${w}192.0.2.9:$n" || { fail "PORT=[$p]"; r=1; }
        for a in 192.0.2.9 0.0.0.0 :: ::1 2001:db8::5 1:2:3:4:5:6:7:8; do
            expect_eq "$(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; _vddb_hex "$a" "$n")" "$("$_py" -c '
import socket, struct, sys
b = socket.inet_pton(socket.AF_INET6 if ":" in sys.argv[1] else socket.AF_INET, sys.argv[1])
print("".join("%08X" % x for x in struct.unpack("<%dI" % (len(b) // 4), b)) + ":%04X" % int(sys.argv[2]))' "$a" "$n")" || { fail "$a port $n"; r=1; }
        done
    done
    kill "$BLOCK"; return $r
}
# PORT0: only the port is decimal: in an IPv4 address a number with a leading zero is octal, as the server reads it
# (inet_aton, in the same getaddrinfo.c). On 127.0.0.010 it listens on 127.0.0.8, and nothing is missing.
t_port_leading_zero_octal_address() {
    real_daemon || return $?; r=0
    for p in "$P1" "0$P1"; do
        cfg "PORT=$p" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.010
        m=$(missing restart 2>/dev/null)
        grep -q " 0800007F:$(printf %04X "$P1") 00000000:0000 0A " /proc/net/tcp || { fail "the stand-in does not listen on 127.0.0.8"; r=1; break; }
        expect_eq "$m" "" || { fail "PORT=$p: it listens there, reported as missing"; r=1; }
    done
    kill "$BLOCK"; return $r
}
# PORT0: a server started before the module was updated has the leading zero in its command line; with its pid file lost it
# is found all the same
t_port_leading_zero_running_server() {
    real_daemon || return $?; r=0
    cfg "PORT=0$P1" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.1
    "$B/vddropbear" -p "127.0.0.1:0$P1" -F -P "$DATA/state/vddropbear.pid" 2>/dev/null &
    wait_for '[ -s "$FAKE/started" ]' || { fail "no server"; kill "$BLOCK"; return 1; }
    rm "$DATA/state/vddropbear.pid"
    expect_eq "$(status_pid)" "1 $(listener) " || { fail "-p 127.0.0.1:0$P1 without a pid file"; r=1; }
    expect_eq "$(missing)" "" || r=1
    kill "$BLOCK"; return $r
}

# --- the words of "listening on", the variables of one session ----------------------
# says [verb]: "listen" and "listen_missing" of the status, each in [ ]
says() { webui "${1:-status}" > "$W/says"; printf '[%s][%s]' "$(sed -n 's/^listen=//p' "$W/says")" "$(sed -n 's/^listen_missing=//p' "$W/says")"; }
# acts: the addresses Action lists; all it printed is in $W/act
acts() { sh "$MOD/action.sh" > "$W/act"; sed -n 's/^  listen : //p' "$W/act"; }
# F36: the status names an address the server could not bind only as missing, after a restart and when polled; its
# neighbours stay (the same address on another port, one that begins alike, an IPv6 one nobody judges)
t_status_listen_without_unbound() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.11:$P2,192.0.2.9,[2001:db8::9],127.0.0.2"
    w="[loopback,127.0.0.11:$P2,[2001:db8::9],127.0.0.2 port $P1][127.0.0.1:$P2,192.0.2.9:$P1]"
    expect_eq "$(says restart)" "$w" || { fail "the answer of restart"; r=1; }
    expect_eq "$(says)" "$w" || { fail "status"; r=1; }
    kill "$BLOCK"; return $r
}
# F36: so does Action, when it starts the server and when it finds it running; both times the sentence names them
t_action_listen_without_unbound() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.11:$P2,192.0.2.9,127.0.0.2"
    for s in "VD Dropbear is running." "VD Dropbear is already running."; do
        expect_eq "$(acts)" "127.0.0.1:$P1, 127.0.0.11:$P2, 127.0.0.2:$P1" || { fail "$s"; r=1; }
        grep -qxF "$s" "$W/act" || { fail "Action does not say: $s"; r=1; }
        expect_eq "$(grep -cxF "It could not listen on 127.0.0.1:$P2,192.0.2.9:$P1: that address is not on the device right now." "$W/act")" 1 || { fail "$s The sentence"; r=1; }
    done
    kill "$BLOCK"; return $r
}
# F36: an address that is there again while the server still runs without it is not named: nobody listens there yet
t_listen_back_but_not_bound() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2"
    webui restart > /dev/null; kill "$BLOCK"; wait "$BLOCK" 2>/dev/null
    expect_eq "$(says)" "[loopback port $P1][127.0.0.1:$P2]" || { fail "status"; r=1; }
    expect_eq "$(acts)" "127.0.0.1:$P1" || { fail "Action"; r=1; }
    return $r
}
# F37: "all interfaces" with both families off: the text names what the server is bound to, the loopback of the safety net
# or the addresses beside it
t_listen_text_all_families_off() {
    real_daemon || return $?; r=0
    row() { # listen, listen_missing, addresses
        cfg "PORT=$P1" LISTEN_ALL=1 LISTEN_IPV4=0 LISTEN_IPV6=0 "LISTEN_ADDRESSES=$3"
        expect_eq "$(says restart)" "[$1 port $P1][$2]" || { fail "with the addresses [$3]; bound: $(acts)"; r=1; }
        expect_eq "$(says)" "[$1 port $P1][$2]" || r=1
    }
    row loopback "" ""
    row 127.0.0.2 "" 127.0.0.2
    row "127.0.0.2:$P2" "192.0.2.9:$P1" "192.0.2.9,127.0.0.2:$P2"
    kill "$BLOCK"; return $r
}
# F37: the loopback switch with both families off binds nothing beside an address: the text does not name it
t_listen_text_loopback_families_off() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV4=0 LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.2
    expect_eq "$(says restart)" "[127.0.0.2 port $P1][]" || { fail "bound: $(acts)"; r=1; }
    kill "$BLOCK"; return $r
}
# Everything is bound: the texts of the status and of Action, for each kind of address; one that 0.0.0.0 serves on the
# same port counts as bound
t_listen_text_all_bound() {
    real_daemon || return $?; r=0
    row() { # status, Action, config...
        _s=$1 _w=$2; shift 2; cfg "PORT=$P1" "$@"
        expect_eq "$(says restart)" "[$_s port $P1][]" || { fail "status with $*"; r=1; }
        expect_eq "$(acts)" "$_w" || { fail "Action with $*"; r=1; }
        expect_not "$(cat "$W/act")" "could not listen" || { fail "Action with $*"; r=1; }
    }
    row loopback "127.0.0.1:$P1" LISTEN_IPV6=0
    row loopback "127.0.0.1:$P1" LISTEN_LOOPBACK=0
    row loopback "127.0.0.1:$P1" LISTEN_IPV4=0 LISTEN_IPV6=0
    row "loopback,127.0.0.2:$P2" "127.0.0.1:$P1, 127.0.0.2:$P2" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.2:$P2"
    row "127.0.0.2,127.0.0.3:$P2" "127.0.0.2:$P1, 127.0.0.3:$P2" LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=127.0.0.2,127.0.0.3:$P2"
    row all-interfaces,127.0.0.1 "0.0.0.0:$P1, 127.0.0.1:$P1" LISTEN_ALL=1 LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.1
    kill "$BLOCK"; return $r
}
# One family on is enough for "all-interfaces"
t_listen_text_all_one_family() {
    real_daemon || return $?; r=0
    row() { # config...
        cfg "PORT=$P1" LISTEN_ALL=1 "$@"
        expect_eq "$(says restart)" "[all-interfaces port $P1][]" || { fail "$*"; r=1; }
    }
    row LISTEN_IPV6=0
    if [ -n "$(cat /proc/net/if_inet6 2>/dev/null)" ]; then row LISTEN_IPV4=0; row LISTEN_IPV4=1; fi
    kill "$BLOCK"; return $r
}
# Addresses nobody judges, IPv6 and link-local with its interface, are named although nothing listens there
t_listen_unjudged_named() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=[2001:db8::9]:$P2,2001:db8::a,fe80::9%wlan0"
    expect_eq "$(says restart)" "[loopback,[2001:db8::9]:$P2,2001:db8::a,fe80::9%wlan0 port $P1][]" || r=1
    expect_eq "$(acts)" "127.0.0.1:$P1, [2001:db8::9]:$P2, [2001:db8::a]:$P1, [fe80::9%wlan0]:$P1" || r=1
    expect_not "$(cat "$W/act")" "could not listen" || r=1
    kill "$BLOCK"; return $r
}
# A phone whose /proc/net cannot be read (here: the scripts look where there is none) judges nothing: an address the
# server does listen on stays named
t_listen_proc_net_unreadable() {
    real_daemon || return $?; r=0
    for f in "$MOD/action.sh" "$MOD"/common/*.sh; do sed 's#/proc/net/#/proc/no-net/#g' "$f" > "$W/f" && cat "$W/f" > "$f"; done
    cfg "PORT=$P1" LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.2
    webui restart > /dev/null
    expect_has "$(says)" "[loopback,127.0.0.2 port $P1][" || { fail "status"; r=1; }
    expect_eq "$(acts)" "127.0.0.1:$P1, 127.0.0.2:$P1" || { fail "Action"; r=1; }
    kill "$BLOCK"; return $r
}
# The server is stopped (never started, Stop, killed with its pid file left behind): the configured addresses, none missing
t_listen_text_stopped() {
    real_daemon || return $?; r=0
    rows() {
        while read -r _s _c; do
            cfg "PORT=$P1" $_c
            expect_eq "$(says)" "[$_s port $P1][]" || { fail "$1: $_c"; r=1; }
        done <<'ROWS'
loopback LISTEN_LOOPBACK=1
all-interfaces LISTEN_ALL=1 LISTEN_IPV4=0 LISTEN_IPV6=0
loopback,192.0.2.9 LISTEN_IPV4=0 LISTEN_IPV6=0 LISTEN_ADDRESSES=192.0.2.9
all-interfaces,192.0.2.9:22 LISTEN_ALL=1 LISTEN_ADDRESSES=192.0.2.9:22
ROWS
    }
    up() { cfg "PORT=$P1" LISTEN_IPV6=0 LISTEN_ADDRESSES=192.0.2.9; expect_eq "$(missing restart)" "192.0.2.9:$P1" || r=1; }
    rows "never started"
    up; webui stop > /dev/null; rows "after Stop"
    up; p=$(listener); kill -9 "$p"; wait_for '! alive "$p"'; [ -s "$DATA/state/vddropbear.pid" ] || { fail "no pid file left"; r=1; }
    rows killed
    kill "$BLOCK"; return $r
}
# An address that was missing and is bound by a restart is named again, by both, also when the pid file is lost then
t_listen_bound_again() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2"
    expect_eq "$(missing restart)" "127.0.0.1:$P2" || r=1
    kill "$BLOCK"; wait "$BLOCK" 2>/dev/null
    w="[loopback,127.0.0.1:$P2 port $P1][]"
    expect_eq "$(says restart)" "$w" || { fail "after the restart"; r=1; }
    rm "$DATA/state/vddropbear.pid"
    expect_eq "$(says)" "$w" || { fail "pid file lost"; r=1; }
    expect_eq "$(acts)" "127.0.0.1:$P1, 127.0.0.1:$P2" || { fail "Action"; r=1; }
    expect_not "$(cat "$W/act")" "could not listen" || r=1
    return $r
}
# The config was edited since the start, to another port or to other addresses: Action lists those of the running server
t_action_listen_edited_since() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.2
    webui restart > /dev/null; p=$(listener)
    row() {
        cfg "$@"
        expect_eq "$(acts)" "127.0.0.1:$P1, 127.0.0.2:$P1" || { fail "$*"; r=1; }
        expect_eq "$(sed -n 's/^  p[a-z]* *: //p' "$W/act" | tr '\n' ' ')" "$p $P1 " || { fail "pid and port with $*"; r=1; }
    }
    row "PORT=$P2" LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.2
    row "PORT=$P1" LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.3
    row "PORT=$P1" LISTEN_ALL=1 LISTEN_IPV4=0 LISTEN_IPV6=0
    kill "$BLOCK"; return $r
}
# F36: the config was edited since the start: Action judges the addresses the server was started with. The one it could not
# bind stays unlisted, one that only the new config names was never tried and is not called missing
t_action_missing_edited_since() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.2"
    expect_eq "$(missing restart)" "127.0.0.1:$P2" || r=1
    cfg "PORT=$P1" LISTEN_IPV6=0 LISTEN_ADDRESSES=127.0.0.3
    expect_eq "$(acts)" "127.0.0.1:$P1, 127.0.0.2:$P1" || r=1
    expect_not "$(grep 'could not listen on' "$W/act")" 127.0.0.3 || r=1
    kill "$BLOCK"; return $r
}
# F36: loopback is off and every address the edited config names is missing: the status names neither them nor loopback,
# where nobody listens
t_status_listen_no_loopback_made_up() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=127.0.0.2
    expect_eq "$(says restart)" "[127.0.0.2 port $P1][]" || r=1
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 LISTEN_ADDRESSES=192.0.2.9
    l=$(says); expect_has "$l" "][192.0.2.9:$P1]" || r=1
    expect_not "${l%%]*}" loopback && expect_not "${l%%]*}" 192.0.2.9 || r=1
    kill "$BLOCK"; return $r
}
# F36: a missing address with its port does not hide the same address on PORT, which is its beginning
t_status_listen_same_address_other_port() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.1"
    expect_eq "$(says restart)" "[127.0.0.1 port $P1][127.0.0.1:$P2]" || r=1
    kill "$BLOCK"; return $r
}
# F37: /proc/net cannot be read and the server listens on every interface: nobody can judge that, it stays named
t_listen_all_proc_net_unreadable() {
    real_daemon || return $?; r=0
    sed -i 's#/proc/net/#/proc/no-net/#g' "$MOD/action.sh" "$MOD"/common/*.sh
    cfg "PORT=$P1" LISTEN_ALL=1 LISTEN_IPV6=0
    expect_has "$(says restart)" "[all-interfaces port $P1][" || r=1
    grep -qx running=1 "$W/says" || { fail "no start"; r=1; }
    kill "$BLOCK"; return $r
}
# F37: a family is off with every value but 1 (vddb_build_args), also with none or a word written by hand
t_listen_text_family_off_values() {
    real_daemon || return $?; r=0
    for v in "" no 00; do
        cfg "PORT=$P1" LISTEN_ALL=1 "LISTEN_IPV4=$v" "LISTEN_IPV6=$v"
        expect_eq "$(says restart)" "[loopback port $P1][]" || { fail "families [$v]; bound: $(acts)"; r=1; }
    done
    kill "$BLOCK"; return $r
}
# The page polls the status: with an address missing it writes no line to the log and does not wait
t_status_listen_quiet() {
    real_daemon || return $?; r=0
    cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES=127.0.0.1:$P2,127.0.0.2"
    webui restart > /dev/null; cp "$DATA/state/daemon.log" "$W/log"
    printf '#!/bin/sh\necho "$*" >> "%s"\nexec "%s" "$@"\n' "$W/slept" "$(command -v sleep)" > "$STUB/sleep"; chmod 755 "$STUB/sleep"
    for i in 1 2 3; do expect_eq "$(missing)" "127.0.0.1:$P2" || r=1; done
    cmp "$W/log" "$DATA/state/daemon.log" || { fail "a status read writes to the log"; r=1; }
    [ ! -e "$W/slept" ] || { fail "a status read waits: sleep $(tr '\n' ' ' < "$W/slept")"; r=1; }
    kill "$BLOCK"; return $r
}

# What Dropbear sets for one session, some only when they apply (svr-chansession.c execchild, svr-agentfwd.c, svr-x11fwd.c
# at https://github.com/mkj/dropbear/tree/DROPBEAR_2026.95/src). The server is started with -e: what its environment
# holds of them reaches every later login that has none of its own.
# in_session <command>: run it as in an SSH session with a terminal, a forced command, an agent and X11
in_session() {
    env TERM=madeup-term DISPLAY=madeup:10.0 SSH_TTY=/dev/pts/madeup "SSH_CONNECTION=192.0.2.1 50000 192.0.2.2 madeup" "SSH_CLIENT=192.0.2.1 50000 madeup" \
        "SSH_ORIGINAL_COMMAND=restart madeup
madeup" SSH_PUBKEYINFO=madeup@example.com SSH_AUTH_SOCK=/tmp/madeup/auth LANG=en_US.UTF-8 "$@"
}
SESSION_NAMES="TERM DISPLAY SSH_TTY SSH_CONNECTION SSH_CLIENT SSH_ORIGINAL_COMMAND SSH_PUBKEYINFO SSH_AUTH_SOCK"
# server_has: the names of that list the running server was started with
server_has() { for _n in $SESSION_NAMES; do server_env | grep -q "^$_n=" && printf '%s ' "$_n"; done; }
# restarted <command>: run it and wait for the new server
restarted() { p=$(listener); "$@" > "$W/answer" 2>&1; next_daemon "$p" || { fail "no new server: $*"; return 1; }; }
# F40: whoever starts the server from a session, none of them reaches it; LANG does
t_session_env_not_handed_on() {
    r=0; cfg PORT=2299 START_IN_BFU=1
    row() {
        restarted in_session sh "$@" || { r=1; return; }
        expect_eq "$(server_has)" "" || { fail "$*: variables of the session"; r=1; }
        expect_not "$(server_env)" madeup || { fail "$*: values of the session"; r=1; }
        expect_has "$(server_env)" "LANG=en_US.UTF-8" || { fail "$*"; r=1; }
    }
    row "$MOD/action.sh"
    row "$WEBUI" restart
    row "$WEBUI" start
    webui stop > /dev/null; row "$MOD/service.sh"; settled
    return $r
}
# F40: a name of the list that the owner drops from EXTRA_ENV is gone, also when the session that restarts the server
# has a value of its own for it
t_session_env_dropped_wish() {
    echo 1 > "$FAKE/sessions"
    cfg PORT=2299 "EXTRA_ENV='TERM=xterm-wish;FOO=1'"
    restarted in_session sh "$WEBUI" restart && expect_has "$(server_env)" "TERM=xterm-wish" || return 1
    cfg PORT=2299 "EXTRA_ENV='FOO=1'"
    restarted in_session sh "$WEBUI" restart || return 1
    expect_has "$(server_env)" "FOO=1" && expect_eq "$(server_env | grep '^TERM=')" ""
}
# F40: only a pair of that very name is the owner's wish, not a name inside a value or one that looks alike
t_session_env_name_inside_value() {
    cfg PORT=2299 "EXTRA_ENV='FOO=one TERM=x;BAZ=two
DISPLAY=y;MYTERM=1;SSH_TTYS=2'"
    restarted in_session sh "$WEBUI" restart || return 1
    e=$(server_env)
    for v in "FOO=one TERM=x" "BAZ=two
DISPLAY=y" MYTERM=1 SSH_TTYS=2; do expect_has "$e" "$v" || return 1; done
    expect_not "$e" madeup || fail "$(printf '%s\n' "$e" | grep madeup | tr '\n' ' ')"
}
# F40: an entry without a value sets nothing (docs/CONFIGURATION.md: it is skipped), so it is no wish that keeps the value
# of the session
t_session_env_name_without_value() {
    cfg PORT=2299 "EXTRA_ENV='TERM;FOO=1;SSH_AUTH_SOCK'"
    restarted in_session sh "$WEBUI" restart || return 1
    expect_has "$(server_env)" "FOO=1" && expect_eq "$(server_has)" ""
}
# F40: started from a terminal that is no SSH session (adb shell, a terminal app): its variables do not reach the server either
t_session_env_no_ssh_session() {
    unset $SESSION_NAMES; cfg PORT=2299
    restarted env TERM=madeup-term DISPLAY=madeup:0 sh "$MOD/action.sh" && expect_eq "$(server_has)" ""
}
# A name of the list in EXTRA_ENV, an empty value too, reaches the server as the owner wrote it: at a first start, and
# from a session with other values, with the same ones and after a change; dropped, it is gone from a session that has it
t_session_env_wish_reaches() {
    unset $SESSION_NAMES; echo 1 > "$FAKE/sessions"; r=0
    wish() { # when, TERM, command...
        _w=$1 _t=$2; shift 2; restarted "$@" || { r=1; return; }
        expect_eq "$(server_env | grep -E '^(TERM|DISPLAY|SSH_AUTH_SOCK)=' | sort | tr '\n' ' ')" "DISPLAY= SSH_AUTH_SOCK=/made/up/wish TERM=$_t " || { fail "$_w"; r=1; }
    }
    cfg PORT=2299 "EXTRA_ENV='TERM=xterm-wish;DISPLAY=;SSH_AUTH_SOCK=/made/up/wish'"
    wish "first start" xterm-wish sh "$MOD/action.sh"
    wish "from a session" xterm-wish in_session sh "$WEBUI" restart
    wish "from a later session" xterm-wish env TERM=xterm-wish DISPLAY= SSH_AUTH_SOCK=/made/up/wish sh "$WEBUI" restart
    cfg PORT=2299 "EXTRA_ENV='TERM=other=wish;DISPLAY=;SSH_AUTH_SOCK=/made/up/wish'"
    wish changed other=wish env TERM=xterm-wish DISPLAY= SSH_AUTH_SOCK=/made/up/wish sh "$WEBUI" restart
    cfg PORT=2299
    restarted env TERM=other=wish DISPLAY= SSH_AUTH_SOCK=/made/up/wish sh "$WEBUI" restart || return 1
    expect_eq "$(server_has)" "" || { fail "dropped"; r=1; }
    return $r
}
# Every other variable of the one who starts the server stays, names that look like the list too; a start without any of
# the list adds none
t_session_env_others_stay() {
    unset $SESSION_NAMES; cfg PORT=2299; r=0
    set -- LANG=en_US.UTF-8 ANDROID_ROOT=/system BOOTCLASSPATH=/made/up.jar TERMINFO=/made/up/ti MYTERM=1 term=2 DISPLAY_X=3 XDISPLAY=4 SSH_TTYS=5 SSH_ASKPASS=/made/up/ask SSH=6 "FOO=TERM=x y"
    for c in action.sh "common/vddb-webui.sh restart"; do
        restarted env "$@" sh "$MOD/"$c || return 1
        for v; do server_env | grep -qxF "$v" || { fail "$c: $v is gone"; r=1; }; done
        expect_eq "$(server_has)" "" || { fail "$c"; r=1; }
    done
    return $r
}
# The session that restarts the server gets the status of the new one and keeps its own variables
t_session_restart_answers() {
    cfg PORT=2299; webui start > /dev/null; next_daemon "" || { fail "no start"; return 1; }
    restarted in_session sh -c 'env | grep madeup > "$2.a"; sh "$1" restart; env | grep madeup > "$2.b"' sh "$WEBUI" "$W/env" || return 1
    expect_has "$(cat "$W/answer")" "running=1
pid=$(listener)
" || return 1
    expect_eq "$(grep -c madeup "$W/env.a")" 9 && cmp "$W/env.a" "$W/env.b"
}

# --- the way back of the updater ---------------------------------------------------
# wb_start <"" | staged>: v1 is installed, the feed is at v2: a.txt, common/srv.sh (the big one, v2 is smaller),
# module.prop and webroot/z.js changed, common/new.sh is new; with "staged" sepolicy.rule, swapped in at boot, too.
# wb_tools: a cp that ends as the real ones do when the disk is full or the power goes. The destination is emptied
# first and a cut file stays, in each of them:
#   full     busybox, and the toybox of Android 10 and older: message, exit 1
#            https://github.com/mirror/busybox/blob/1_36_1/libbb/copy_file.c
#   toybox   the toybox of Android 11 to 16: nothing said and exit 0 (xsendfile_len lets a failed write pass)
#            https://android.googlesource.com/platform/external/toybox/+/refs/heads/android14-release/lib/xwrap.c
#   power    the run is gone in the middle of the copy
# Which copy ends so is said by a file that holds one of these words: $W/arm the write of webroot/z.js, the last file
# (an update that fails there goes back), $W/back the way back of the big file or of the swapped one, $W/save the
# saving of the big file and, the disk being full, the write that follows it.
wb_start() {
    rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/v1" "$W/v2"; rm -f "$W/arm" "$W/back" "$W/save"; vdlu_setup
    for _v in 1 2; do
        vdlu_tree "$W/v$_v" $_v; mkdir "$W/v$_v/webroot"; echo "z $_v" > "$W/v$_v/webroot/z.js"
        { echo '#!/bin/sh'; head -c $((60000 / _v)) /dev/zero | tr '\0' '#'; echo; echo "echo served $_v"; } > "$W/v$_v/common/srv.sh"
        [ "$1" != staged ] || echo "allow a b c $_v" > "$W/v$_v/sepolicy.rule"
    done
    echo new > "$W/v2/common/new.sh"
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    vfeed "$W/v1" "$W/feed" 1; cp "$W/feed/manifest.json" "$VD/current.json"
    rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
}
wb_tools() {
    MD=$W/installed VD=$W/vd; _cp=$(command -v cp)
    cat > "$STUB/cp" <<EOF
#!/bin/sh
s= d=; for a; do s=\$d; d=\$a; done
short() {
    head -c \$((\$(wc -c < "\$s") / 2)) "\$s" > "\$d"
    case "\$1" in
        toybox) exit 0 ;;
        power) : > "$W/gone"; kill -9 \$PPID \$(cat "$VD/lock.d/pid"); exit 1 ;;
    esac
    echo "cp: write error: No space left on device" >&2; exit 1
}
case "\$s>\$d" in
    *">$MD/webroot/z.js"*)
        if [ -s "$W/arm" ]; then
            [ ! -e "$W/cancel-then" ] || : > "$VD/cancel"
            [ ! -s "$W/stop" ] || cat "$W/stop" > "$W/left"
            short "\$(cat "$W/arm")"
        fi ;;
    "$VD/rollback/"*/srv.sh*">"*|"$VD/rollback/"*/sepolicy.rule*">"*) [ ! -s "$W/back" ] || short "\$(cat "$W/back")" ;;
    "$MD/common/srv.sh>$VD/rollback/"*|"$VD/blobs/"*">$MD/common/srv.sh"*) [ ! -s "$W/save" ] || short "\$(cat "$W/save")" ;;
esac
"$_cp" "\$@"; rc=\$?
[ ! -s "$W/left" ] || . "$W/tick"
exit \$rc
EOF
    chmod 755 "$STUB/cp"
}
# wb_misread <file> <value>: the stand-in sha256sum misreads <file> once, as soon as it holds what <value> holds
wb_misread() {
    _sha=$(command -v sha256sum)
    cat > "$STUB/sha256sum" <<EOF
#!/bin/sh
if [ "\$1" = "$1" ] && [ -e "$W/misread" ] && cmp -s "$1" "$2"; then
    rm -f "$W/misread"; echo "0000000000000000000000000000000000000000000000000000000000000000  \$1"; exit 0
fi
exec "$_sha" "\$@"
EOF
    chmod 755 "$STUB/sha256sum"
}
wb_run() { veng "$1" > "$W/run.out" 2>&1; }
wb_state() { veng status 2>/dev/null | sed -n 's/^[^[]*"state":"\([A-Z_]*\)".*/\1/p'; }
# wb_whole <when>: every module file is the whole old one or the whole new one; only what is new in v2 may be absent
wb_whole() {
    _w=0
    for _f in $(cd "$W/v2" && find . -type f | sed 's|^\./||' | LC_ALL=C sort); do
        cmp -s "$MD/$_f" "$W/v1/$_f" || cmp -s "$MD/$_f" "$W/v2/$_f" && continue
        if [ -e "$MD/$_f" ]; then fail "$1: $_f is cut: $(wc -c < "$MD/$_f") bytes, the old one has $(wc -c < "$W/v1/$_f"), the new one $(wc -c < "$W/v2/$_f")"
        elif [ -e "$W/v1/$_f" ]; then fail "$1: $_f is gone"
        else continue; fi
        _w=1
    done
    return $_w
}
# wb_old <when>: every file of v1 is there as it was, what is new in v2 is not
wb_old() {
    _w=0
    for _f in $(cd "$W/v1" && find . -type f | sed 's|^\./||'); do cmp -s "$MD/$_f" "$W/v1/$_f" || { fail "$1: $_f is not the old one"; _w=1; }; done
    [ ! -e "$MD/common/new.sh" ] || { fail "$1: common/new.sh, new in this version, is still there"; _w=1; }
    return $_w
}
wb_list() { (cd "$1" && find . -type f ! -path './vdlu/*' | LC_ALL=C sort | while IFS= read -r _f; do cksum "$_f"; done); }
# wb_told <when>: `status` calls a changed file applied when it is the new one, and only then
wb_told() {
    _w=0; veng status 2>/dev/null | tr '{' '\n' > "$W/items"
    for _f in a.txt common/srv.sh common/new.sh module.prop webroot/z.js sepolicy.rule; do
        [ -e "$W/v2/$_f" ] || continue
        _s=$(sed -n "s|^\"path\":\"$_f\".*\"st\":\"\([a-z]*\)\".*|\1|p" "$W/items")
        if cmp -s "$MD/$_f" "$W/v2/$_f"; then [ "$_s" = applied ] || { fail "$1: $_f is the new one, the plan says [$_s]"; _w=1; }
        else [ -n "$_s" ] && [ "$_s" != applied ] || { fail "$1: $_f is not the new one, the plan says [$_s]"; _w=1; }; fi
    done
    return $_w
}
# wb_ends <run|boot> <times> <tree> <when>: with room again, that many runs or boots end DONE with exactly the files of
# <tree>, whole in between as well, and no temporary file left
wb_ends() {
    _i=0; rm -f "$W/arm" "$W/back" "$W/save"
    while [ "$_i" -lt "$2" ]; do
        _i=$((_i + 1)); wb_run "$1"; wb_whole "$4, $1 $_i after it" || return 1
        [ "$(wb_state)" != DONE ] || [ -e "$VD/target.json" ] || break
    done
    expect_eq "$(wb_state)" DONE || { fail "$4, $1 $_i after it: $(tail -n 2 "$W/run.out")"; return 1; }
    expect_eq "$(wb_list "$MD")" "$(wb_list "$3")" || { fail "$4, $1 $_i after it: not the files of ${3##*/}"; return 1; }
}

# An update that fails at its last file goes back while the disk is full (both answers of cp), or the power goes in the
# middle of a file: each module file is whole at once, before any other run, `status` names what stayed new, the run
# says ERROR, a second one on the still full disk does no harm, and with room the next runs (after a power cut: boots)
# finish the update and leave no temporary file.
t_vdlu_way_back_cut_copy() {
    wb_tools; _r=0
    for how in full toybox power; do
        wb_start; echo full > "$W/arm"; echo $how > "$W/back"; rm -f "$W/gone"
        wb_run run; verb=run
        wb_whole "$how" || { _r=1; continue; }
        if [ $how = power ]; then
            [ ! -e "$W/gone" ] || verb=boot
        else
            expect_eq "$(wb_state)" ERROR && wb_told "$how" || { fail "$how: $(cat "$W/run.out")"; _r=1; continue; }
            wb_run run; wb_whole "$how, still full" && expect_eq "$(wb_state)" ERROR || { _r=1; continue; }
        fi
        wb_ends $verb 3 "$W/v2" "$how" || _r=1
    done
    return $_r
}
# The same on the way back of the swap at boot: the file swapped in is misread once and the old one is put back.
t_vdlu_swap_back_cut_copy() {
    wb_tools; wb_misread "$MD/sepolicy.rule" "$W/v2/sepolicy.rule"; _r=0
    for how in full toybox power; do
        wb_start staged; rm -f "$W/gone"
        wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "$(cat "$W/run.out")"; return 1; }
        echo $how > "$W/back"; : > "$W/misread"
        wb_run boot
        [ ! -e "$W/misread" ] || { fail "$how: the swap was not checked"; return 1; }
        wb_whole "$how" || { _r=1; continue; }
        if [ $how != power ]; then
            expect_eq "$(wb_state)" ERROR && wb_told "$how" || { fail "$how: $(cat "$W/run.out")"; _r=1; continue; }
        fi
        wb_ends boot 3 "$W/v2" "$how" || _r=1
    done
    return $_r
}
# The disk is full while the old file is saved; there is room again, and the next run fails later on and goes back: the
# cut copy is not put back as if it were the old file. The toybox of a phone does not say that its copy is cut.
t_vdlu_way_back_from_cut_save() {
    wb_tools; _r=0
    for how in full toybox; do
        wb_start; echo $how > "$W/save"
        wb_run run; wb_whole "$how, first run" && expect_eq "$(wb_state)" ERROR || { fail "$how: $(cat "$W/run.out")"; return 1; }
        rm "$W/save"; echo full > "$W/arm"
        wb_run run; wb_whole "$how, second run" && expect_eq "$(wb_state)" ERROR || { _r=1; continue; }
        wb_ends run 3 "$W/v2" "$how" || _r=1
    done
    return $_r
}
# The same on a disk that is really full (a tmpfs of 4 MiB in a user and mount namespace of its own, other data on it),
# whatever tool the engine copies with: from too little room for the downloads to room for all, and around the
# two limits: the old big file cannot be saved or can (628 and 632 KiB free), the last file does not fit or does (828 and 832). Each module file is whole after the run, and once the other data
# is gone the update ends. Needs unshare with user namespaces and mount (else SKIP).
t_vdlu_way_back_full_disk() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    wb_start
    for _v in 1 2; do
        { echo '#!/bin/sh'; head -c $((_v == 1 ? 204800 : 20480)) /dev/zero | tr '\0' '#'; echo; echo "echo served $_v"; } > "$W/v$_v/common/srv.sh"
        head -c $((_v == 1 ? 102400 : 307200)) /dev/zero | tr '\0' "$_v" > "$W/v$_v/webroot/z.js"
    done
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; cp "$W/feed/manifest.json" "$VD/current.json"
    rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
    cat > "$W/ondisk" <<'EOF'
D=$W/disk; mount -t tmpfs -o size=4m none "$D" || exit 99
cp -R "$W/installed" "$D/m" && cp -R "$W/vd" "$D/vd" || exit 99
MODULE_DIR=$D/m VDLU_DIR=$D/vd MODID=vddropbear; export MODULE_DIR VDLU_DIR MODID
free() { df -Pk "$D" | awk 'END { print $4 }'; }
state() { sed -n 's/^[^[]*"state":"\([A-Z_]*\)".*/\1/p' "$D/vd/journal.json"; }
whole() {
    for f in a.txt common/b.sh common/srv.sh gone.txt module.prop webroot/z.js; do
        cmp -s "$D/m/$f" "$W/v1/$f" || cmp -s "$D/m/$f" "$W/v2/$f" || echo "$1: $f is cut or gone, $(cat "$D/m/$f" 2>/dev/null | wc -c) bytes"
    done
}
head -c $((($(free) - $1) * 1024)) /dev/zero > "$D/other"
sh "$D/m/vdlu/update.sh" run > "$W/run.out" 2>&1
s=$(state); whole "after the run"
rm "$D/other"
for i in 1 2 3; do [ "$(state)" = DONE ] || sh "$D/m/vdlu/update.sh" run > "$W/run.out" 2>&1; done
whole "with room again"
[ "$(state)" = DONE ] && cmp -s "$D/m/webroot/z.js" "$W/v2/webroot/z.js" || echo "with room again: $(state), $(tail -n 1 "$W/run.out")"
for f in $(cd "$D/m" && find . -type f ! -path './vdlu/*'); do [ -e "$W/v2/$f" ] || echo "with room again: $f is left"; done
echo "$s" > "$W/first"
EOF
    _r=0 _s=
    for _k in 400 624 628 632 740 824 828 832 836; do
        out=$(W=$W unshare -Urm sh "$W/ondisk" $_k 2>&1); rc=$?
        [ "$rc" != 99 ] || { fail "mount"; return 1; }
        [ -z "$out" ] || { fail "$_k KiB free: $out"; _r=1; }
        _s="$_s $(cat "$W/first")"
    done
    expect_has "$_s" ERROR && expect_has "$_s" DONE || { fail "the steps do not reach both ends"; return 1; }
    return $_r
}
# The power goes after any single step of the way back (each cp, mv, rm, ln and chmod), and the next run fails at the
# same file and goes back again: then every old file is there, also one the first way back had already dealt with (its
# saved copy is still needed: without it the file would pass for new in this version and be removed). With the cause
# gone, one run finishes the update.
t_vdlu_way_back_power_any_step() {
    wb_tools
    for _t in mv rm ln chmod; do
        printf '#!/bin/sh\n"%s" "$@"; rc=$?\n[ ! -s "%s/left" ] || . "%s/tick"\nexit $rc\n' "$(command -v $_t)" "$W" "$W" > "$W/$_t"
    done
    chmod 755 "$W/mv" "$W/rm" "$W/ln" "$W/chmod"; "$_cp" -p "$W/mv" "$W/rm" "$W/ln" "$W/chmod" "$STUB/"
    # after the command: one step less is left, and with none left the run is gone
    cat > "$W/tick" <<EOF
n=\$((\$(cat "$W/left") - 1)); echo \$n > "$W/left"
[ \$n -gt 0 ] || { : > "$W/left"; kill -9 \$PPID \$(cat "$VD/lock.d/pid" 2>/dev/null); }
EOF
    step=0
    while :; do
        step=$((step + 1)); [ "$step" -lt 80 ] || { fail "no end"; return 1; }
        : > "$W/left"; wb_start; echo full > "$W/arm"; echo $step > "$W/stop"
        wb_run run; _more=1; [ ! -s "$W/left" ] || _more=0
        : > "$W/left"; rm -f "$W/stop"
        wb_whole "after step $step" || return 1
        [ $_more = 1 ] || break
        wb_run run
        wb_old "after step $step, back again" && expect_eq "$(wb_state)" ERROR || return 1
        rm "$W/arm"; wb_ends run 2 "$W/v2" "after step $step" || return 1
    done
    [ "$step" -gt 6 ] || fail "only $step steps seen"
}
# With room, an update whose check at the end finds a file damaged after it was written goes back as it did: the old
# files with their mode, time and group, the new file removed, nothing left over, ERROR with the reason, no file told as applied;
# the next run installs the version, and the one after a newer one.
t_vdlu_way_back_as_saved() {
    wb_start
    chmod 0600 "$MD/a.txt"; chmod 0750 "$MD/common/srv.sh"
    for _g in $(id -G); do [ "$_g" = "$(id -g)" ] || chgrp "$_g" "$MD/a.txt" 2>/dev/null; done
    for _f in a.txt common/srv.sh; do touch -t 202001020304 "$MD/$_f" "$W/then"; done
    meta() { ls -ln "$MD/a.txt" "$MD/common/srv.sh" "$MD/module.prop"; for _f in a.txt common/srv.sh; do [ "$MD/$_f" -nt "$W/then" ] || [ "$MD/$_f" -ot "$W/then" ] || echo "$_f: its time"; done; }
    _m=$(meta); _l=$(wb_list "$MD")
    printf '#!/bin/sh\n"%s" "$@" || exit 1\nfor d; do :; done\n[ "$d" != "%s/webroot/z.js" ] || [ ! -e "%s/damage" ] || { rm "%s/damage"; echo x >> "%s/a.txt"; }\n' \
        "$(command -v mv)" "$MD" "$W" "$W" "$MD" > "$W/mv"; chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"
    : > "$W/damage"
    out=$(veng run 2>&1); rc=$?
    [ ! -e "$W/damage" ] && [ "$rc" != 0 ] || { fail "exit $rc: $out"; return 1; }
    expect_eq "$(wb_state)" ERROR && expect_has "$(veng status 2>/dev/null)" "commit verify failed: a.txt" || return 1
    expect_eq "$(wb_list "$MD")" "$_l" && wb_told "gone back" || return 1
    expect_eq "$(meta)" "$_m" || return 1
    wb_ends run 1 "$W/v2" "gone back" || return 1
    vdlu_tree "$W/v3" 3; rm -rf "$W/feed"; vfeed "$W/v3" "$W/feed" 3 common/new.sh common/srv.sh webroot/z.js
    out=$(veng run 2>&1); rc=$?
    expect_eq "$rc" 0 && expect_eq "$(wb_state)" DONE && expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v3")" || fail "$out"
}
# SELinux: a file that is put back has the label the live file had, both ways back. A stand-in keeps the label in a
# user attribute and does what the kernel and Android's tools do: a file that is made has the label of its folder, a
# rename keeps it, writing over a file keeps it, and `cp -a` of toybox does not copy it (it is mode, owner and time,
# https://android.googlesource.com/platform/external/toybox/+/refs/heads/android14-release/toys/posix/cp.c).
# Needs setfattr and a file system with user attributes (else SKIP).
t_vdlu_way_back_label() {
    _sf=$(command -v setfattr) && _gf=$(command -v getfattr) || return 77
    : > "$W/probe"; setfattr -n user.ctx -v x "$W/probe" 2>/dev/null || return 77
    wb_start staged
    _sys=u:object_r:system_file:s0 _own=u:object_r:system_lib_file:s0 _st=u:object_r:adb_data_file:s0
    setfattr -n user.ctx -v $_sys "$MD"; setfattr -n user.ctx -v $_st "$VD"; setfattr -n user.ctx -v $_own "$MD/sepolicy.rule"
    cat > "$W/ctx" <<EOF
own() { "$_gf" --only-values -n user.ctx "\$1" 2>/dev/null; }
label() { ( f=\$1; while :; do c=\$(own "\$f"); [ -z "\$c" ] || { printf '%s\n' "\$c"; exit 0; }; [ "\$f" != "$W" ] && [ "\$f" != / ] || exit 1; f=\${f%/*}; [ -n "\$f" ] || exit 1; done ) }
stamp() { [ -n "\$(own "\$1")" ] || { c=\$(label "\$1") && "$_sf" -n user.ctx -v "\$c" "\$1"; }; }
EOF
    cat > "$STUB/stat" <<EOF
#!/bin/sh
. "$W/ctx"
[ "\$1 \$2" = "-c %C" ] || exec "$(command -v stat)" "\$@"
[ -e "\$3" ] && label "\$3"
EOF
    cat > "$STUB/chcon" <<EOF
#!/bin/sh
[ -e "\$2" ] && exec "$_sf" -n user.ctx -v "\$1" "\$2"
exit 1
EOF
    cat > "$STUB/mv" <<EOF
#!/bin/sh
. "$W/ctx"
s= d=; for a; do s=\$d; d=\$a; done
[ ! -f "\$s" ] || stamp "\$s"
exec "$(command -v mv)" "\$@"
EOF
    cat > "$STUB/cp" <<EOF
#!/bin/sh
. "$W/ctx"
s= d=; for a; do s=\$d; d=\$a; done
if [ -s "$W/arm" ]; then case "\$d" in "$MD/webroot/z.js"*) exit 1 ;; esac; fi
[ ! -d "\$d" ] || d=\$d/\${s##*/}
c=; [ ! -e "\$d" ] || c=\$(label "\$d")
"$(command -v cp)" "\$@"; rc=\$?
[ ! -f "\$d" ] || { "$_sf" -x user.ctx "\$d" 2>/dev/null; [ -n "\$c" ] || c=\$(label "\$d"); "$_sf" -n user.ctx -v "\$c" "\$d"; }
exit \$rc
EOF
    chmod 755 "$STUB"/*
    label_of() { stat -c %C "$MD/$1"; }
    expect_eq "$(label_of a.txt) $(label_of sepolicy.rule)" "$_sys $_own" || { fail "stand-in"; return 1; }
    echo x > "$W/arm"; wb_run run; wb_old "gone back" || { fail "$(cat "$W/run.out")"; return 1; }
    for _f in a.txt common/srv.sh module.prop; do expect_eq "$(label_of $_f)" $_sys || { fail "$_f, gone back"; return 1; }; done
    rm "$W/arm"; wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || return 1
    wb_misread "$MD/sepolicy.rule" "$W/v2/sepolicy.rule"; : > "$W/misread"
    wb_run boot
    cmp -s "$MD/sepolicy.rule" "$W/v1/sepolicy.rule" || { fail "not put back: $(cat "$W/run.out")"; return 1; }
    expect_eq "$(label_of sepolicy.rule)" $_own || { fail "sepolicy.rule, put back"; return 1; }
    wb_ends boot 1 "$W/v2" "put back" && expect_eq "$(label_of sepolicy.rule)" $_own
}
# A file swapped in at boot arrives damaged (not only misread) while the disk is full, so the old one may not fit back:
# with room again a later boot puts the whole new one there; the damaged one is never taken for installed.
t_vdlu_swap_damaged_full_disk() {
    wb_tools
    printf '#!/bin/sh\n"%s" "$@" || exit 1\nfor d; do :; done\n[ "$d" != "%s/sepolicy.rule" ] || [ ! -e "%s/damage" ] || { rm "%s/damage"; echo damaged > "$d"; }\n' \
        "$(command -v mv)" "$MD" "$W" "$W" > "$W/mv"; chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"
    for how in full toybox; do
        wb_start staged; wb_run run
        echo $how > "$W/back"; : > "$W/damage"
        wb_run boot
        [ ! -e "$W/damage" ] && expect_eq "$(wb_state)" ERROR || { fail "$how: $(cat "$W/run.out")"; return 1; }
        rm "$W/back"; _i=0
        while [ $_i -lt 3 ] && [ "$(wb_state)" != DONE ]; do _i=$((_i + 1)); wb_run boot; done
        expect_eq "$(wb_state)" DONE && expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v2")" || { fail "$how: $(cat "$W/run.out")"; return 1; }
    done
}
# Cancel and the way back. A cancel that comes in the very moment the update fails: the way back is still made whole,
# and the next run is not cancelled. A run cancelled halfway, then resumed and failing: what was written before the
# cancel goes back too, from the copies the first run saved; and when the feed has moved on by then, two runs bring the
# newer version.
t_vdlu_way_back_and_cancel() {
    wb_tools; wb_start
    echo full > "$W/arm"; : > "$W/cancel-then"
    wb_run run; rm "$W/cancel-then"
    wb_old "cancel in the way back" && expect_eq "$(wb_state)" ERROR || return 1
    wb_ends run 1 "$W/v2" "cancel in the way back" || return 1
    wb_start
    printf '#!/bin/sh\n"%s" "$@" || exit 1\nfor d; do :; done\n[ "$d" != "%s/common/srv.sh" ] || : > "%s/cancel"\n' "$(command -v mv)" "$MD" "$VD" > "$W/mv"
    chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"
    wb_run run; rc=$?; rm "$STUB/mv"
    expect_eq "$rc $(cat "$MD/a.txt") $(sed -n 's/^versionCode=//p' "$MD/module.prop")" "0 a 2 1" || { fail "not cancelled halfway: $(cat "$W/run.out")"; return 1; }
    wb_whole "cancelled" || return 1
    echo full > "$W/arm"; wb_run resume
    wb_old "resumed" && expect_eq "$(wb_state)" ERROR || return 1
    rm -rf "$W/feed" "$W/v3"; cp -R "$W/v2" "$W/v3"; vdlu_tree "$W/v3" 3; echo "z 3" > "$W/v3/webroot/z.js"; vfeed "$W/v3" "$W/feed" 3
    rm "$W/arm"; wb_run run; wb_run run
    expect_eq "$(wb_state)" DONE && expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v3")" || fail "$(cat "$W/run.out")"
}
# wb_mv <file> <command>: from now on the stand-in mv runs the command each time that module file was put in its place
wb_mv() {
    printf '#!/bin/sh\n"%s" "$@"; rc=$?\nfor d; do :; done\n[ "$d" != "%s" ] || { %s; }\nexit $rc\n' "$(PATH=${PATH#*:}; command -v mv)" "$MD/$1" "$2" > "$W/mv"
    chmod 755 "$W/mv"; "$_cp" -p "$W/mv" "$STUB/mv"
}
# wb_cut <pattern> <word file>: one more copy ("from>to") that the stand-in cp cuts in silence, as toybox does, while
# that file ($W/arm, $W/save) holds a word
wb_cut() {
    { sed '/^case "\$s>\$d" in$/q' "$STUB/cp"; printf '    %s) [ ! -s "%s" ] || short toybox ;;\n' "$1" "$2"; sed '1,/^case "\$s>\$d" in$/d' "$STUB/cp"; } > "$W/cp"
    cat "$W/cp" > "$STUB/cp"
}
# One saved file does not fit back: it alone stays the new, whole one, and `status` says so. Every other file goes back,
# those after it in the plan too (module.prop would go on naming the version that is not installed), and what is new in
# this version goes. With room the update ends.
t_vdlu_way_back_one_does_not_fit() {
    wb_tools; wb_start; _r=0; echo full > "$W/arm"; echo full > "$W/back"
    wb_run run
    expect_eq "$(wb_state)" ERROR || { fail "$(cat "$W/run.out")"; return 1; }
    cmp -s "$MD/common/srv.sh" "$W/v2/common/srv.sh" || { fail "common/srv.sh is not the new, whole one"; _r=1; }
    for _f in a.txt module.prop webroot/z.js; do cmp -s "$MD/$_f" "$W/v1/$_f" || { fail "$_f fits back and is not the old one"; _r=1; }; done
    [ ! -e "$MD/common/new.sh" ] || { fail "common/new.sh, new in this version, is still there"; _r=1; }
    wb_told "one does not fit" || _r=1
    wb_ends run 3 "$W/v2" "one does not fit" || _r=1
    return $_r
}
# Two events: the big old file does not fit back, and the power goes after any single step of that way back (each cp, mv, rm,
# ln and chmod). The next run, the disk still full, goes back again. Each module file is whole at both moments: a saved
# copy that was used up the first time would make its file pass for new in this version, and the second way back removes it.
t_vdlu_way_back_full_disk_and_power() {
    wb_tools
    for _t in mv rm ln chmod; do
        printf '#!/bin/sh\n"%s" "$@"; rc=$?\n[ ! -s "%s/left" ] || . "%s/tick"\nexit $rc\n' "$(command -v $_t)" "$W" "$W" > "$W/$_t"
    done
    chmod 755 "$W/mv" "$W/rm" "$W/ln" "$W/chmod"; "$_cp" -p "$W/mv" "$W/rm" "$W/ln" "$W/chmod" "$STUB/"
    cat > "$W/tick" <<EOF
n=\$((\$(cat "$W/left") - 1)); echo \$n > "$W/left"
[ \$n -gt 0 ] || { : > "$W/left"; kill -9 \$PPID \$(cat "$VD/lock.d/pid" 2>/dev/null); }
EOF
    step=0
    while :; do
        step=$((step + 1)); [ "$step" -lt 80 ] || { fail "no end"; return 1; }
        : > "$W/left"; wb_start; echo full > "$W/arm"; echo full > "$W/back"; echo $step > "$W/stop"
        wb_run run; _more=1; [ ! -s "$W/left" ] || _more=0
        : > "$W/left"; rm -f "$W/stop"
        wb_whole "gone after step $step" || return 1
        [ $_more = 1 ] || break
        wb_run run
        wb_whole "gone after step $step, back again" && expect_eq "$(wb_state)" ERROR || return 1
    done
    [ "$step" -gt 6 ] || fail "only $step steps seen"
}
# A file swapped in at boot that fails its check, with room on the disk: the old one comes back as it was saved, with its
# mode, owner, group and time, not with the mode of the new version and the time of the boot; the next boots end the update
t_vdlu_swap_back_as_saved() {
    wb_misread "$W/installed/sepolicy.rule" "$W/v2/sepolicy.rule"; wb_start staged; f=$MD/sepolicy.rule; _r=0
    for _g in $(id -G); do [ "$_g" = "$(id -g)" ] || chgrp "$_g" "$f" 2>/dev/null; done
    chmod 0600 "$f"; touch -t 202001020304 "$f" "$W/then"; _m=$(ls -ln "$f")
    wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT && expect_eq "$(ls -ln "$f")" "$_m" || { fail "before the boot"; return 1; }
    : > "$W/misread"; wb_run boot
    [ ! -e "$W/misread" ] || { fail "the swap was not checked"; return 1; }
    cmp -s "$f" "$W/v1/sepolicy.rule" || { fail "not put back"; return 1; }
    expect_eq "$(ls -ln "$f")" "$_m" || _r=1
    [ ! "$f" -nt "$W/then" ] && [ ! "$f" -ot "$W/then" ] || { fail "put back with another time"; _r=1; }
    wb_ends boot 3 "$W/v2" "put back" || _r=1
    return $_r
}
# A run cancelled halfway is resumed on a disk so full that the plan's flattened manifest is cut, and awk says so: the
# version of the update is not known then, its saved copies are not found, and a way back that goes on would remove the
# live files. The run ends with ERROR, each file is whole, and with room it is finished.
t_vdlu_way_back_version_not_read() {
    wb_tools; wb_start; _r=0; _awk=$(command -v awk)
    wb_mv common/srv.sh ": > \"$VD/cancel\""; wb_run run; rm "$STUB/mv"
    expect_eq "$(cat "$MD/a.txt")" "a 2" || { fail "not cancelled halfway: $(cat "$W/run.out")"; return 1; }
    cat > "$STUB/awk" <<EOF
#!/bin/sh
for a; do :; done
if [ "\$a" = "$VD/target.json" ]; then
    echo >> "$W/reads"
    [ "\$(wc -l < "$W/reads")" -lt 2 ] || { : > "$W/cut"; "$_awk" "\$@" | head -n 3; exit 2; }
fi
exec "$_awk" "\$@"
EOF
    chmod 755 "$STUB/awk"; echo full > "$W/arm"
    wb_run run
    [ -e "$W/cut" ] || { fail "the manifest was not cut"; return 1; }
    [ -s "$VD/target.json" ] || { fail "the update was dropped"; _r=1; }
    wb_whole "resumed on the full disk" || _r=1
    expect_eq "$(wb_state)" ERROR || _r=1
    rm "$STUB/awk"; [ $_r = 1 ] || wb_ends run 3 "$W/v2" "resumed on the full disk" || _r=1
    return $_r
}
# An update waits for the reboot (every live file checked) when a live file is damaged and cannot be written again: way
# back, and the power goes right after a.txt is the old one again. The boots after it finish the update: a.txt is not taken
# for a file the user changed since, and kept.
t_vdlu_way_back_settled_cut_off() {
    wb_tools; wb_start staged; wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "$(cat "$W/run.out")"; return 1; }
    : > "$MD/webroot/z.js"; echo full > "$W/arm"
    wb_run boot
    wb_mv a.txt ": > \"$W/gone\"; kill -9 \$PPID \$(cat \"$VD/lock.d/pid\")"; wb_run boot; rm "$STUB/mv"
    [ -e "$W/gone" ] && expect_eq "$(cat "$MD/a.txt")" "a 1" || { fail "the way back was not cut off after a.txt: $(cat "$W/run.out")"; return 1; }
    wb_ends boot 3 "$W/v2" "settled, cut off"
}
# Half applied (cancelled after the big file), and target.json is damaged: its copy is put in its place, but the full disk
# cuts that in silence, and the update fails later on. Each file is whole, and with room the update ends.
t_vdlu_target_restored_cut() {
    wb_tools; wb_start; wb_mv common/srv.sh ": > \"$VD/cancel\""; wb_run run; rm "$STUB/mv"
    expect_eq "$(cat "$MD/a.txt")" "a 2" || { fail "not cancelled halfway: $(cat "$W/run.out")"; return 1; }
    wb_cut "*\">$VD/target.json.tmp\"" "$W/arm"
    head -c 100 "$VD/target.bak" > "$VD/target.json"; echo full > "$W/arm"
    wb_run run; wb_whole "target cut" || return 1
    wb_ends run 3 "$W/v2" "target cut"
}
# A new file has the content of one that is installed, and is taken from there: the full disk cuts that copy in silence. With
# room the update ends: the cut copy is not kept as the download.
t_vdlu_copy_from_live_cut() {
    wb_tools; wb_start; cp "$W/v1/common/srv.sh" "$W/v2/common/copy.sh"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
    wb_cut "\"$MD/common/srv.sh>$VD/blobs/\"*" "$W/save"; echo full > "$W/save"
    wb_run run; wb_whole "copy cut" || return 1
    wb_ends run 3 "$W/v2" "copy cut"
}

# A copy that does not fit is not left behind, cut, wherever the updater copies: each of its copies in turn is cut, with
# the message and exit 1 of busybox and in silence as toybox does. After that run no file of the updater holds the cut
# half (it takes the room others need, and at its real name it passes for the whole one); with room the update ends.
t_vdlu_no_cut_copy_left() {
    _cp=$(command -v cp) _r=0
    cat > "$STUB/cp" <<EOS
#!/bin/sh
s= d=; for a; do s=\$d; d=\$a; done
case "\$d" in \$(cat "$W/where" 2>/dev/null))
    head -c \$((\$(wc -c < "\$s") / 2)) "\$s" > "\$d"; echo "\$d" >> "$W/cut"; "$_cp" "\$d" "$W/half.\$(wc -l < "$W/cut" | tr -d ' ')"
    [ "\$(cat "$W/how")" = full ] || exit 0
    echo "cp: write error: No space left on device" >&2; exit 1 ;;
esac
exec "$_cp" "\$@"
EOS
    chmod 755 "$STUB/cp"
    for _c in "save run rollback/2/common/srv.sh" "stage run staged/sepolicy.rule" "deleted boot rollback/2/gone.txt" \
        "live run blobs/" "bak run target.bak" "restore run target.json" "baseline run current.json" "manifest run .work/manifest.json" \
        "record boot current.json" "plan run plan.tsv" "target run target.json"; do
        set -- $_c
        for how in full toybox; do
            rm -f "$W/where" "$W/cut"; wb_start staged; echo $how > "$W/how"
            case $1 in
                deleted) rm -rf "$W/feed" "$W/v2/gone.txt"; vfeed "$W/v2" "$W/feed" 2 gone.txt; veng run >/dev/null 2>&1 ;;
                live) "$_cp" "$W/v1/common/srv.sh" "$W/v2/common/copy.sh"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
                    _b=$W/feed/blobs/$(sha256sum "$W/v2/common/copy.sh" | cut -d' ' -f1); mv "$_b" "$W/blob" ;;
                bak) veng run >/dev/null 2>&1; rm "$VD/target.bak" ;;
                restore) veng run >/dev/null 2>&1; head -c 100 "$VD/target.bak" > "$VD/target.json" ;;
                record) veng run >/dev/null 2>&1 ;;
                baseline) mv "$VD/current.json" "$MD/vdlu/baseline.json" ;;
            esac
            echo "$VD/$3*" > "$W/where"; [ $1 != live ] || echo "$VD/blobs/${_b##*/}" > "$W/where"
            wb_run $2; rm "$W/where"
            [ -s "$W/cut" ] || { fail "$1, $how: nothing was cut"; return 1; }
            _n=0
            for _f in $(cat "$W/cut"); do
                _n=$((_n + 1)); [ ! -e "$_f" ] || ! cmp -s "$_f" "$W/half.$_n" || { fail "$1, $how: ${_f#"$VD/"} is left, cut"; _r=1; }
            done
            wb_whole "$1, $how" || _r=1
            [ $1 != live ] || mv "$W/blob" "$_b"
            [ -e "$W/v2/gone.txt" ] || rm -f "$W/v1/gone.txt"
            wb_run run; wb_run boot; wb_ends run 3 "$W/v2" "$1, $how" || _r=1
        done
    done
    return $_r
}
# The same for what the updater writes with awk: the plan and the journal
t_vdlu_no_cut_text_left() {
    wb_start; _awk=$(command -v awk) _r=0
    cat > "$STUB/awk" <<EOS
#!/bin/sh
case "\$(readlink /proc/\$\$/fd/1)" in "$VD/"*.n|"$VD/"*.tmp) if [ -e "$W/full" ]; then "$_awk" "\$@" | head -c 40; : > "$W/cut"; exit 2; fi ;; esac
exec "$_awk" "\$@"
EOS
    chmod 755 "$STUB/awk"
    : > "$W/full"; wb_run run; rm "$W/full"
    [ -e "$W/cut" ] || { fail "nothing was cut"; return 1; }
    for _f in plan.tsv.n journal.json.tmp; do [ ! -e "$VD/$_f" ] || { fail "$_f is left, cut"; _r=1; }; done
    wb_whole "text cut" && wb_ends run 3 "$W/v2" "text cut" || _r=1
    return $_r
}
# Every run writes the certificates of the system anew into one file. On a disk that is really full (a tmpfs of 1 MiB; cat is
# built into mksh, no stand-in is asked) the new one is cut: the whole one from before stays, and no other file. Needs unshare
# with user namespaces and mount (else SKIP).
t_vdlu_ca_bundle_full_disk() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    vdlu_setup; mkdir "$W/ca"; echo "made up 1" > "$W/ca/1"
    sed -i "s|/apex/com.android.conscrypt/cacerts|$W/ca|" "$MD/vdlu/update.sh"
    cat > "$W/ondisk" <<'EOS'
D=$W/disk; mount -t tmpfs -o size=1m none "$D" && cp -R "$W/vd" "$D/vd" || exit 99
MODULE_DIR=$W/installed VDLU_DIR=$D/vd MODID=vddropbear; export MODULE_DIR VDLU_DIR MODID
for size in 10 1400000 20; do
    head -c $size /dev/zero | tr '\0' x > "$W/ca/2"
    [ $size = 1400000 ] || cat "$W/ca/1" "$W/ca/2" > "$W/bundle"
    sh "$W/installed/vdlu/update.sh" status > /dev/null 2>&1
    cmp -s "$D/vd/.ca-bundle.pem" "$W/bundle" || echo "$size bytes: $(wc -c < "$D/vd/.ca-bundle.pem") in the file, it should be $(wc -c < "$W/bundle")"
    [ "$(ls -A "$D/vd" | grep -c ca-bundle)" = 1 ] || echo "$size bytes: $(ls -A "$D/vd" | grep ca-bundle)"
done
EOS
    out=$(W=$W unshare -Urm sh "$W/ondisk" 2>&1); rc=$?
    [ "$rc" != 99 ] || { fail "mount"; return 1; }
    [ -z "$out" ] || fail "$out"
}
# rb_disk <KiB> [<shell text>]: v1 is installed and v2 in the feed on a disk that is really full (a tmpfs of 8 MiB in a user
# and mount namespace of its own): other data leaves that much room at the moment the old webroot/z.js, the last file, is
# saved, and it does not fit. Each file must be the old one again, what is new in v2 gone, no cut copy left; with room
# the update ends. The text runs right after the update that fails ($D/vd is the updater's folder).
rb_disk() {
    cat > "$W/ondisk" <<'EOS'
D=$W/disk; mount -t tmpfs -o size=8m none "$D" || exit 99
cp -R "$W/installed" "$D/m" && cp -R "$W/vd" "$D/vd" && mkdir "$D/bin" || exit 99
MODULE_DIR=$D/m VDLU_DIR=$D/vd MODID=vddropbear; export MODULE_DIR VDLU_DIR MODID
state() { sed -n 's/^[^[]*"state":"\([A-Z_]*\)".*/\1/p' "$D/vd/journal.json"; }
cat > "$D/bin/cp" <<EOT
#!/bin/sh
case "\$*" in *"$D/vd/rollback/2/webroot/z.js"*) [ -e "$D/other" ] || head -c \$(((\$(df -Pk "$D" | awk 'END { print \$4 }') - $1) * 1024)) /dev/zero > "$D/other" ;; esac
exec "$(command -v cp)" "\$@"
EOT
chmod 755 "$D/bin/cp"
PATH=$D/bin:$PATH sh "$D/m/vdlu/update.sh" run > "$W/run.out" 2>&1
[ "$(state)" = ERROR ] && [ -e "$D/other" ] || echo "the update did not fail at webroot/z.js: $(state)"
for f in $(cd "$W/v1" && find . -type f); do cmp -s "$D/m/$f" "$W/v1/$f" || echo "$f is not the old one"; done
for f in $(cd "$W/v2" && find . -type f); do [ -e "$W/v1/$f" ] || [ ! -e "$D/m/$f" ] || echo "$f, new in this version, is still there"; done
for f in $(find "$D/m" "$D/vd" -name '*tmp'); do echo "${f#"$D/"} is left"; done
eval "$2"
rm "$D/other"
for i in 1 2 3; do [ "$(state)" = DONE ] || sh "$D/m/vdlu/update.sh" boot > "$W/run.out" 2>&1; done
[ "$(state)" = DONE ] || echo "with room again: $(state), $(tail -n 1 "$W/run.out")"
for f in $(cd "$W/v2" && find . -type f); do cmp -s "$D/m/$f" "$W/v2/$f" || echo "with room again: $f is not the new one"; done
EOS
    out=$(W=$W unshare -Urm sh "$W/ondisk" "$1" "$2" 2>&1); rc=$?
    [ "$rc" != 99 ] || { fail "mount"; return 1; }
    [ -z "$out" ] || fail "$out"
}
# rb_trees <file> <KiB in v1> <KiB in v2>...: these module files in both versions (0 = not in that one), installed and in the feed
rb_trees() {
    wb_start
    while [ $# -ge 3 ]; do
        for _v in 1 2; do
            [ $_v = 1 ] && _z=$2 || _z=$3
            rm -f "$W/v$_v/$1"; [ "$_z" = 0 ] || head -c $((_z * 1024)) /dev/zero | tr '\0' $_v > "$W/v$_v/$1"
        done
        shift 3
    done
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; cp "$W/feed/manifest.json" "$VD/current.json"
    rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
}
# An update replaced small files and then cannot save a big one: the room that was free before is there for the way back.
# Needs unshare with user namespaces and mount (else SKIP), as the next one.
t_vdlu_way_back_room_of_cut_save() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    rb_trees webroot/z.js 600 8; rb_disk 400
}
# With too little room for a big old file the way back first does what frees some: a file that is new in this version goes,
# wherever it stands in the plan, and a later file whose new one is bigger is put back. The downloads stay: the updater of
# an earlier version, flashed back, does not load them again.
t_vdlu_way_back_frees_first() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    _r=0; _kept='[ -n "$(ls "$D/vd/blobs")" ] || echo "the downloads are gone"'
    rb_trees common/a.sh 900 4 common/c.sh 0 300 webroot/z.js 1200 8
    rb_disk 700 "$_kept" || { fail "^ a new file"; _r=1; }
    rb_trees common/a.sh 900 4 common/c.sh 8 500 webroot/z.js 1200 8
    rb_disk 450 "$_kept" || { fail "^ a later file"; _r=1; }
    # a.sh fits only when b.sh is back, and that only when the new c.sh is gone: new files have to go first
    rb_trees common/a.sh 900 4 common/b.sh 500 900 common/c.sh 0 300 webroot/z.js 1200 8
    rb_disk 350 "$_kept" || { fail "^ one after the other"; _r=1; }
    return $_r
}

# --- cases: a value the server cannot use that the save does not change ------------
# A setting whose KEY comes alone stays as it is, byte for byte, also when the server cannot use it, and keeps no other
# setting from being saved; the server goes on with its default. The same value sent as KEY=VALUE is refused as before.
t_webui_save_untouched_unusable() {
    r=0
    while IFS='|' read -r k v o; do
        cfg HOME_DIR=/data/one "$k='$v'"
        expect_eq "$(webui_in "$(printf 'HOME_DIR=/data/two\nHIDE_IDENT\n%s' "$k")" set-config)" "ok" || { fail "$k=$v, untouched"; r=1; continue; }
        expect_eq "$(val HOME_DIR)" /data/two && expect_has "$(cat "$DATA/config")" "$k='$v'" || { fail "$k=$v"; r=1; }
        a=" $(MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_build_args | tr '\n' ' ')"
        case "$o" in no:*) expect_not "$a" " ${o#no:} " ;; *) expect_has "$a" " $o " ;; esac || { fail "$k=$v: argv"; r=1; }
        s=$(cat "$DATA/config")
        expect_eq "$(webui_in "$(printf 'HOME_DIR=/data/three\n%s=%s' "$k" "$v")" set-config)" "err: bad $k" && expect_eq "$(cat "$DATA/config")" "$s" || { fail "$k=$v, sent"; r=1; }
    done <<'EOF'
PORT|70000|-p 127.0.0.1:2222
PORT|a[1]|-p 127.0.0.1:2222
MAX_AUTH_TRIES|0|-T 3
MAX_AUTH_TRIES|1e2|-T 3
IDLE_TIMEOUT|10m|no:-I
KEEPALIVE| 30 |no:-K
RECEIVE_WINDOW|256k|no:-W
IDENT_STRING|SSH-2.0-a b|-T 3
LOGIN_SHELL|/made/up/shell|-T 3
EOF
    return $r
}
# HIDE_IDENT and IDENT_STRING are judged together as soon as the save changes one of them, by sending it or by leaving it
# out (it gets its default, on); switched off, or with both untouched, the identity is not judged
t_webui_save_pair_judged() {
    r=0
    for p in "0 HIDE_IDENT=1 bad" "0 - bad" "1 HIDE_IDENT=1 bad" "1 HIDE_IDENT=0 ok" "0 HIDE_IDENT ok" "1 HIDE_IDENT ok"; do
        set -- $p; cfg PORT=2299 "HIDE_IDENT=$1" "IDENT_STRING='SSH-2.0-a b'"; s=$(cat "$DATA/config")
        out=$(webui_in "$(printf 'PORT=2300\n%s\nIDENT_STRING' "$2")" set-config)
        if [ $3 = ok ]; then expect_eq "$out" ok && expect_eq "$(val PORT) $(val IDENT_STRING)" "2300 SSH-2.0-a b"
        else expect_eq "$out" "err: bad IDENT_STRING" && expect_eq "$(cat "$DATA/config")" "$s"; fi || { fail "$p"; r=1; }
    done
    return $r
}

# --- cases: Save on a page that is open for a while, values over lines, "%" in an answer (F20, F21, F22) ------
# page_in <plain|decoding> < JS: page_run with a manager that hands an answer to the page as the real ones do, and
# with the data folder mapped too. plain = evaluateJavascript (KernelSU after v3.3.2,
# https://github.com/tiann/KernelSU/blob/main/manager/app/src/main/java/me/weishu/kernelsu/ui/webui/WebViewInterface.kt);
# decoding = loadUrl("javascript: ..."), where the browser decodes every %xx of the script before it runs (KernelSU
# v3.3.2, same file at that tag; APatch,
# https://github.com/bmax121/APatch/blob/main/app/src/main/java/me/bmax/apatch/ui/webui/WebViewInterface.kt).
# Both join the lines of the output, without the last line end. Call manager() before anything else.
page_in() {
    { printf 'const BACK = "%s";\n' "$1"; cat <<'JS'; cat; } | page_run
async function manager() {
  await send("Page.setBypassCSP", { enabled: true });   // the app's own loadUrl is not bound by the page's policy
  await send("Page.addScriptToEvaluateOnNewDocument", { source: `{ let n = 0; const J = JSON.stringify; window.ksu = { exec: (c, o, cb) => {
    const k = "__answer" + (n++);
    window[k] = (code, out, err) => { delete window[k]; const cut = s => s.replace(/\\n$/, "");
      const js = "(function() { try { " + cb + "(" + code + ", " + J(cut(out)) + ", " + J(cut(err)) + "); } catch(e) { console.error(e); } })();";
      if (${J(BACK)} === "decoding") location.href = "javascript: " + js; else (0, eval)(js); };
    __mgr(J([c.split("/data/adb/vddropbear").join(${J(DATA)}), k])); } }; }` });
  await load();
}
JS
}
# for the page's JS: what a setting is worth in the config file, over the shipped defaults, read by a plain shell; a
# hand edit of that file over SSH; the settings as the form shows them; a switch
FORM_JS='
const { execFileSync } = require("child_process");
const worth = k => execFileSync("sh", ["-c", ". \"$1\"; . \"$2\"; eval \"printf %s. \\\"\\$$3\\\"\"", "sh", MOD + "/common/config.default", DATA + "/config", k], { encoding: "utf8" }).slice(0, -1);
const worths = o => Object.fromEntries(Object.keys(o).map(k => [k, worth(k)]));
const quoted = v => "\x27" + v.replace(/\x27/g, "\x27\\\x27\x27") + "\x27";
const byHand = o => fs.writeFileSync(DATA + "/config", Object.entries(o).map(([k, v]) => k + "=" + quoted(v) + "\n").join(""));
const inForm = k => ev("(e=>e.type===\"checkbox\"?(e.checked?\"1\":\"0\"):e.value)(" + el(fld(k)) + ")");
const form = async o => { const r = {}; for (const k in o) r[k] = await inForm(k); return r; };
const flip = k => click(fld(k) + " + .track");
const backend = v => execFileSync("sh", [MOD + "/common/vddb-webui.sh", v], { encoding: "utf8" });
const saved = r => r.toasts.some(x => x.text === EN.toast_saving);
'
page_form() { { printf '%s\n' "$FORM_JS"; cat; } | page_run; }

# F20: the config is changed over SSH while the page is open. Save writes what the user changed in the form (a setting
# changed on both sides: what he typed) and nothing else, and the form then shows what the config holds
t_webui_page_save_keeps_hand_edit() {
    cfg PORT=2222 LISTEN_ALL=1 PASSWORD_AUTH=1 IDLE_TIMEOUT=600 HOME_DIR=/data/one
    page_form <<'JS'
page(async () => {
  await tab("settings");
  const hand = { PORT: "8022", LISTEN_ALL: "0", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300", KEEPALIVE: "15", HOME_DIR: "/data/two", EXTRA_ENV: "TERM=xterm", HOSTKEY_TYPE: "ecdsa" };
  byHand(hand); await flip("ALLOW_LOCAL_FORWARD"); await type(fld("IDLE_TIMEOUT"), "900");
  const want = { ...hand, ALLOW_LOCAL_FORWARD: "1", IDLE_TIMEOUT: "900" }, r = await press("#btnSave");
  check("saved (said: " + r.said + ")", saved(r));
  check("the config after the save", worths(want), want);
  check("the form after the save", await form(want), want);
  check("the server: password login off, the port of the hand edit (" + argv() + ")", [" -s ", " -p 127.0.0.1:8022 ", " -K 15 ", " -I 900 "].filter(a => !argv().includes(a)), []);
});
JS
}
# F20: Save with nothing changed in the form restarts the server and leaves every value of the config, after a restart
# from the shell in between, and again after a second hand edit on the same page
t_webui_page_save_untouched_form() {
    cfg PORT=2299 PASSWORD_AUTH=1 LISTEN_ALL=1 IDLE_TIMEOUT=600
    page_form <<'JS'
page(async () => {
  await tab("settings");
  for (const hand of [{ PORT: "8022", PASSWORD_AUTH: "0", LISTEN_ALL: "0", IDLE_TIMEOUT: "300", GATEWAY_PORTS: "1", IDENT_STRING: "SSH-2.0-example" },
                      { PORT: "8023", PASSWORD_AUTH: "0", LISTEN_ALL: "0", IDLE_TIMEOUT: "0", GATEWAY_PORTS: "0", IDENT_STRING: "" }]) {
    byHand(hand); backend("restart"); const n = starts().length, r = await press("#btnSave"), w = "PORT " + hand.PORT + ": ";
    check(w + "one restart (said: " + r.said + ")", [saved(r), starts().length], [true, n + 1]);
    check(w + "the config", worths(hand), hand); check(w + "the form", await form(hand), hand);
    check(w + "the server (" + argv() + ")", argv().includes(" -p 127.0.0.1:" + hand.PORT + " ") && argv().includes(" -s "));
  }
});
JS
}
# F20: what is typed counts as changed, and the rest as not changed, also when the page was painted again in between
# (another language, the status read again), and when the hand edit and the typing come while a save is restarting
t_webui_page_save_after_repaint() {
    cfg PORT=2299 PASSWORD_AUTH=1 IDLE_TIMEOUT=600
    page_form <<'JS'
page(async () => {
  await tab("settings"); await type(fld("HOME_DIR"), "/data/typed"); await flip("PASS_ENV"); await language("de");
  byHand({ PORT: "8022", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300" });
  await tab("status"); await press("#btnRefresh"); await tab("settings"); await language("fr"); await press("#btnSave");
  let want = { PORT: "8022", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300", HOME_DIR: "/data/typed", PASS_ENV: "0" };
  check("typed before the repaint", worths(want), want); check("the form", await form(want), want);
  let free; HOLD.restart = new Promise(x => free = x); const n = CMDS.length; await click("#btnSave");
  await until(() => CMDS.slice(n).some(c => c.verb === "restart"), "restart");
  want = { ...want, PORT: "8023", IDLE_TIMEOUT: "120" }; byHand(want); await type(fld("KEEPALIVE"), "45"); free(); await quiet(); delete HOLD.restart;
  check("typed during the restart stays", await inForm("KEEPALIVE"), "45");
  await press("#btnSave"); want.KEEPALIVE = "45";
  check("typed and edited during the restart", worths(want), want); check("the form after it", await form(want), want);
});
JS
}
# F20: HIDE_IDENT=1 with an identity the server would not send is refused when one of the two comes from the form and
# the other was written over SSH after the page was opened; the hand edit stays
t_webui_page_save_pair_hand_edit() {
    cfg PORT=2299 HIDE_IDENT=0
    page_form <<'JS'
page(async () => {
  async function refused(what) {
    const was = config(), n = starts().length, r = await press("#btnSave");
    check(what + ": an error that names it (said: " + r.said + ")", names(r.said, "IDENT_STRING", EN) && !saved(r));
    check(what + ": the config stays", config(), was); check(what + ": no restart", starts().length, n);
  }
  await tab("settings"); byHand({ PORT: "2299", HIDE_IDENT: "0", IDENT_STRING: "SSH-2.0-a b" });
  await flip("HIDE_IDENT"); await refused("HIDE_IDENT switched on");
  byHand({ PORT: "2299", HIDE_IDENT: "0", IDENT_STRING: "" }); await load(); await tab("settings");
  byHand({ PORT: "2299", HIDE_IDENT: "1", IDENT_STRING: "" });
  await type(fld("IDENT_STRING"), "SSH-2.0-a b"); await refused("IDENT_STRING typed");
});
JS
}
# Save refuses a pair of settings that do not go together, and a login shell that is none, when only one setting is
# changed: the message names it, config and form stay, no restart; put right, it is saved
t_webui_page_save_one_refused() {
    cfg PORT=2299 HIDE_IDENT=0 "IDENT_STRING='SSH-2.0-a b'" HOME_DIR=/data/mine
    page_form <<'JS'
page(async () => {
  await tab("settings");
  async function refused(what, k, now) {
    const was = config(), n = starts().length, r = await press("#btnSave");
    check(what + ": an error that names it (said: " + r.said + ")", names(r.said, k, EN) && !saved(r));
    check(what + ": the config stays", config(), was); check(what + ": no restart", starts().length, n);
    check(what + ": the form stays", await form(now), now);
  }
  async function taken(what, want) { const r = await press("#btnSave"); check(what + " (said: " + r.said + ")", [saved(r), worths(want)], [true, want]); }
  await flip("HIDE_IDENT"); await refused("HIDE_IDENT on", "IDENT_STRING", { HIDE_IDENT: "1", IDENT_STRING: "SSH-2.0-a b" });
  await type(fld("IDENT_STRING"), "SSH-2.0-example"); await taken("a good identity", { HIDE_IDENT: "1", IDENT_STRING: "SSH-2.0-example" });
  const long = "SSH-2.0-" + "x".repeat(55);   // 63 bytes, the most patch 0001 sends
  await type(fld("IDENT_STRING"), long + "x", true); await refused("64 bytes", "IDENT_STRING", { HIDE_IDENT: "1", IDENT_STRING: long + "x" });
  await type(fld("IDENT_STRING"), long, true); await taken("63 bytes", { IDENT_STRING: long });
  await type(fld("LOGIN_SHELL"), "/made/up/shell"); await refused("no such shell", "LOGIN_SHELL", { LOGIN_SHELL: "/made/up/shell" });
  await type(fld("LOGIN_SHELL"), ""); await flip("HIDE_IDENT"); await type(fld("IDENT_STRING"), "any words");
  await taken("not hidden: any identity", { HIDE_IDENT: "0", IDENT_STRING: "any words", LOGIN_SHELL: "", HOME_DIR: "/data/mine", PORT: "2299" });
});
JS
}
# START_IN_BFU changed on the page, alone, moves the secrets, both ways; a save of another setting in between leaves
# them and the mode where they are
t_webui_page_bfu_moves_secrets() {
    k="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    expect_eq "$(webui_in "$k" add-key)" ok || return 1
    expect_eq "$(webui_in 'pbkdf2-sha256$600000$00112233$0011223344556677889900112233445566778899001122334455667788990011' set-pw root)" ok || return 1
    cfg PORT=2299 IDLE_TIMEOUT=600; webui restart >/dev/null
    page_form <<'JS'
page(async () => {
  await tab("settings"); const DE = DATA + "/secret", names = ["authorized_keys", "hostkey_ed25519", "passwd"];
  const holds = d => names.filter(f => fs.existsSync(d + "/" + f)), was = names.map(f => read(CE + "/" + f));
  async function at(what, want, dir, other) {
    const r = await press("#btnSave"); check(what + ": saved without an error", r.toasts, [{ text: EN.toast_saving, err: false }]);
    check(what + ": config", worths(want), want); check(what + ": in the store", names.map(f => read(dir + "/" + f)), was); check(what + ": in the other store", holds(other), []);
    check(what + ": the server's host key", argv().includes(" -r " + dir + "/hostkey_ed25519 "));
    check(what + ": keys and accounts listed", await ev('["#keyList","#pwList"].map(s=>document.querySelectorAll(s+" li .mono").length)'), [1, 1]);
  }
  check("before", holds(CE), names);
  await flip("START_IN_BFU"); await at("on", { START_IN_BFU: "1", PORT: "2299", IDLE_TIMEOUT: "600" }, DE, CE);
  await type(fld("KEEPALIVE"), "30"); await at("another setting", { START_IN_BFU: "1", KEEPALIVE: "30", IDLE_TIMEOUT: "600" }, DE, CE);
  await flip("START_IN_BFU"); await at("off", { START_IN_BFU: "0", PORT: "2299", KEEPALIVE: "30" }, CE, DE);
});
JS
}
# a config the page could not read, or not whole, is never saved over; once Reload has read it, Save works
t_webui_page_save_never_read() {
    cfg PORT=2299 IDLE_TIMEOUT=600 HOME_DIR=/data/mine
    page_form <<'JS'
page(async () => {
  const was = config();
  for (const [what, a] of [["failed", [1, ""]], ["cut short", [0, "ENABLED\tMQ==\nPORT\tMjI5OQ==\n"]]]) {
    FAIL["get-config"] = a; const n = CMDS.length; await send("Page.navigate", { url: "https://webui.example.com/index.html?" + n });
    for (const v of ["get-config", "status"]) await until(() => CMDS.slice(n).some(c => c.verb === v && c.done), v);
    await until('!!localStorage.getItem("vddropbear_i18n_last")', "the language"); await sleep(500); await tab("settings"); await click("#btnSave"); await sleep(700);
    check(what + ": no save, no restart", CMDS.slice(n).filter(c => ["set-config", "restart"].includes(c.verb)).length, 0); check(what + ": the config", config(), was);
  }
  delete FAIL["get-config"]; await click("#btnReload"); await until('!!document.querySelector("#fields input")', "the form"); await quiet();
  await type(fld("KEEPALIVE"), "30"); const r = await press("#btnSave"), want = { PORT: "2299", IDLE_TIMEOUT: "600", HOME_DIR: "/data/mine", KEEPALIVE: "30" };
  check("after Reload (said: " + r.said + ")", [saved(r), worths(want)], [true, want]);
});
JS
}
# what is typed and not saved stays through the buttons of the Status tab, another language and a save that failed;
# Reload drops it and shows the config
t_webui_page_typed_kept() {
    cfg PORT=2299 IDLE_TIMEOUT=600 HOME_DIR=/data/mine
    page_form <<'JS'
page(async () => {
  await tab("settings"); const typed = { HOME_DIR: "/data/typed", IDLE_TIMEOUT: "900", GATEWAY_PORTS: "1", HIDE_IDENT: "0" }, was = config();
  await type(fld("HOME_DIR"), typed.HOME_DIR); await type(fld("IDLE_TIMEOUT"), typed.IDLE_TIMEOUT); await flip("GATEWAY_PORTS"); await flip("HIDE_IDENT");
  await tab("status"); for (const b of ["#btnRefresh", "#btnStart", "#btnRestart", "#btnStop"]) { await press(b); check(b, await form(typed), typed); }
  await language("de"); check("another language", await form(typed), typed);
  await tab("settings"); FAIL["set-config"] = [1, "err: install failed\n"]; const r = await press("#btnSave"); delete FAIL["set-config"];
  check("a save that failed", [r.toasts.some(x => x.err), config() === was, await form(typed)], [true, true, typed]);
  await press("#btnReload"); const old = { HOME_DIR: "/data/mine", IDLE_TIMEOUT: "600", GATEWAY_PORTS: "0", HIDE_IDENT: "1" };
  check("Reload", await form(old), old);
});
JS
}
# a saved port the server cannot have: the last one that worked is back, in the config and in the form, and the next
# save of another setting does not bring the refused one back, nor what a roll back had set aside (config.failed)
t_webui_page_save_rolled_back() {
    daemon_first "for p in \$(cat '$FAKE/refuse' 2>/dev/null); do case \" \$* \" in *\":\$p \"*) echo 'No listening ports available.' >&2; exit 1 ;; esac; done"
    cfg PORT=2299 IDLE_TIMEOUT=600; webui restart >/dev/null; next_daemon "" || { fail "no first start"; return 1; }
    echo 2399 > "$FAKE/refuse"
    page_form <<'JS'
page(async () => {
  await tab("settings"); await type(fld("PORT"), "2399"); await type(fld("KEEPALIVE"), "45"); const r = await press("#btnSave");
  check("the page says so (said: " + r.said + ")", r.toasts.filter(x => x.err).map(x => x.text), [EN.err_restored]);
  let want = { PORT: "2299", KEEPALIVE: "45", IDLE_TIMEOUT: "600" }; check("rolled back: config", worths(want), want); check("rolled back: form", await form(want), want);
  fs.unlinkSync(FAKE + "/refuse"); fs.writeFileSync(DATA + "/config.failed", "PORT='2399'\nKEEPALIVE='45'\n");
  await type(fld("IDLE_TIMEOUT"), "900"); await press("#btnSave"); want.IDLE_TIMEOUT = "900";
  check("next save: config", worths(want), want); check("next save: form", await form(want), want);
  check("next save: server (" + argv() + ")", argv().includes(" -p 127.0.0.1:2299 ")); check("nothing set aside", fs.existsSync(DATA + "/config.failed"), false);
});
JS
}
# F20: Save waits for a start that is under way; what is edited over SSH in that time is kept: the config is read when it
# is written, not when Save is tapped
t_webui_page_save_waits_hand_edit() {
    cfg PORT=2299 PASSWORD_AUTH=1 IDLE_TIMEOUT=600; lock_waits; hold_lock
    page_form <<'JS'
page(async () => {
  await tab("settings"); await flip("ALLOW_LOCAL_FORWARD"); const n = CMDS.length; await click("#btnSave"); await until(() => fs.existsSync(W + "/waits"), "a save that waits");
  check("the save waits", CMDS.slice(n).filter(c => c.verb === "set-config").map(c => c.done), [false]);
  const hand = { PORT: "8022", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300" }; byHand(hand); fs.unlinkSync(DATA + "/state/start.lock"); await quiet();
  const want = { ...hand, ALLOW_LOCAL_FORWARD: "1" }; check("the config after the save", worths(want), want); check("the form", await form(want), want);
});
JS
    _rc=$?; kill "$HOLDER"; return $_rc
}
# F20: the form after a save during which the user typed: his field and the focus stay, every other one shows the config,
# the drop-down too. A config the shell cannot read when Save is tapped (an open quote) is not saved over; after Reload the
# page shows the defaults, a save writes what it shows, and the next one again only what was changed
t_webui_page_save_typing_and_broken_file() {
    cfg PORT=2299 PASSWORD_AUTH=1 IDLE_TIMEOUT=600
    page_form <<'JS'
page(async () => {
  await tab("settings");
  let free; HOLD.restart = new Promise(x => free = x); const n = CMDS.length; await click("#btnSave"); await until(() => CMDS.slice(n).some(c => c.verb === "restart"), "restart");
  byHand({ PORT: "8022", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300", HOSTKEY_TYPE: "ecdsa" }); await type(fld("KEEPALIVE"), "45"); free(); await quiet(); delete HOLD.restart;
  let want = { PORT: "8022", PASSWORD_AUTH: "0", IDLE_TIMEOUT: "300", HOSTKEY_TYPE: "ecdsa", KEEPALIVE: "45" };
  check("the form after a save with typing in between", await form(want), want); check("the focus", await ev("document.activeElement.dataset.k"), "KEEPALIVE");
  check("the drop-down", await ev(el(fld("HOSTKEY_TYPE")) + ".parentNode.querySelector('.cs-trigger').textContent"), "ecdsa");
  await press("#btnSave"); check("the next save", worths(want), want);
  const broken = "PORT=8022\nHOME_DIR='/data/adb\nPASSWORD_AUTH=0\n"; fs.writeFileSync(DATA + "/config", broken);
  await flip("GATEWAY_PORTS"); let r = await press("#btnSave"); check("broken meanwhile", [r.toasts, config() === broken], [[{ text: EN.err_config, err: true }], true]);
  await click("#btnReload"); await quiet(); await flip("GATEWAY_PORTS"); r = await press("#btnSave"); want = { PORT: "2222", PASSWORD_AUTH: "0", GATEWAY_PORTS: "1", ENABLED: "1", HOME_DIR: "/data/adb" };
  check("written anew", [saved(r), worths(want)], [true, want]);
  byHand({ ...want, PORT: "8023" }); await flip("PASS_ENV"); await press("#btnSave"); check("and after it only what is changed", [worth("PORT"), worth("PASS_ENV")], ["8023", "0"]);
});
JS
}
# F20: a number written by hand that the server cannot use, in a setting the user did not touch, before or after the page was
# opened: it keeps no other setting from being saved and stays as it is. Changed in the form to another one that cannot be
# used it is refused by name, nothing is written, no restart. Put right, also to the value the server used in its
# place, it is saved
t_webui_page_save_untouched_bad_number() {
    cfg PORT=2299
    page_form <<'JS'
page(async () => {
  await tab("settings");
  for (const [k, v, bad, good] of [["IDLE_TIMEOUT", "1.5", "2.5", "0"], ["RECEIVE_WINDOW", "256k", "128k", ""], ["MAX_AUTH_TRIES", "abc", "0", "3"], ["MAX_AUTH_TRIES", "0", "00", "3"]]) {
    byHand({ PORT: "2299", [k]: v }); if (k !== "IDLE_TIMEOUT") { await load(); await tab("settings"); }
    await flip("GATEWAY_PORTS"); let n = starts().length, r = await press("#btnSave");
    check(k + " " + v + ": saved (said: " + r.said + ")", [saved(r), worth("GATEWAY_PORTS"), worth(k)], [true, "1", v]); check(k + ": restarted", starts().length, n + 1);
    await type(fld(k), bad); const was = config(); n = starts().length; r = await press("#btnSave");
    check(k + " " + bad + ": an error that names it (said: " + r.said + ")", names(r.said, k, EN) && !saved(r)); check(k + ": the config", config(), was); check(k + ": no restart", starts().length, n);
    await type(fld(k), good); const g = await press("#btnSave");
    check(k + ": put right (said: " + g.said + ")", [saved(g), worth(k)], [true, good]);
  }
});
JS
}
# F20: password login is switched off over SSH while the page is open, then key login in the form: nobody could log in after
# that save, so it asks for the second tap; a save of another setting afterwards does not
t_webui_page_save_lockout_hand_edit() {
    keys "$KA"; accounts root; cfg PORT=2299 PASSWORD_AUTH=1 PUBKEY_AUTH=1
    page_form <<'JS'
page(async () => {
  await tab("settings"); byHand({ PORT: "2299", PASSWORD_AUTH: "0", PUBKEY_AUTH: "1" }); await flip("PUBKEY_AUTH");
  const was = config(), r = await press("#btnSave"); check("first tap: the warning", r.toasts, [{ text: EN.err_lockout, err: true }]); check("first tap: the config", config(), was);
  await sleep(900); const s = await press("#btnSave"); check("second tap: saved", [saved(s), worth("PUBKEY_AUTH"), worth("PASSWORD_AUTH")], [true, "0", "0"]);
  await flip("PUBKEY_AUTH"); await press("#btnSave"); await flip("GATEWAY_PORTS"); const g = await press("#btnSave"); check("another setting: no warning", g.toasts, [{ text: EN.toast_saving, err: false }]);
});
JS
}
# After an update without a flash the store can still hold a line for system, which the next start takes out: it is no way
# to log in. A save, the last key and the last other account ask for the second tap; the line itself goes without one
t_webui_page_lockout_not_by_system() {
    r=0
    for u in system u0_system; do
        keys "$KA"; accounts "$u"; cfg PORT=2299 PASSWORD_AUTH=1 PUBKEY_AUTH=1
        page_form <<'JS' || { fail "beside a key: $u"; r=1; }
page(async () => {
  const warned = [{ text: EN.err_lockout, err: true }], K = () => read(CE + "/authorized_keys");
  await tab("settings"); await flip("PUBKEY_AUTH"); const was = config(), a = await press("#btnSave"); check("key login off: the warning", a.toasts, warned); check("the config", config(), was);
  await flip("PUBKEY_AUTH"); await tab("keys"); const k = K(), b = await press("#keyList button"); check("the last key: the warning", b.toasts, warned); check("the key", K(), k);
  await tab("pw"); const c = await press("#pwList button"); check("the account itself: no warning", c.toasts, [{ text: EN.toast_account_removed, err: false }]);
});
JS
        rm -f "$CE/authorized_keys"; accounts root "$u"
        page_form <<'JS' || { fail "beside root: $u"; r=1; }
page(async () => {
  const warned = [{ text: EN.err_lockout, err: true }], P = () => read(CE + "/passwd"), of = u => `#pwList [data-u="${u}"]`, other = P().split("\n")[1].split(":")[0];
  await tab("pw"); const p = P(), a = await press(of("root")); check("root: the warning", a.toasts, warned); check("root stays", P(), p);
  const b = await press(of(other)); check("the other one: no warning", b.toasts, [{ text: EN.toast_account_removed, err: false }]); check("root is left", P(), p.split("\n")[0] + "\n");
});
JS
    done
    return $r
}
# F21: a config written by hand whose last line has no line end (printf, some editors): after a save each setting of it holds
# and so does the one changed in the form, also one that is named in a line of another value
t_webui_page_save_no_last_line_end() {
    printf "PORT=2299\nEXTRA_ENV='FOO=one\nGATEWAY_PORTS=1'\nKEEPALIVE=30" > "$DATA/config"
    page_form <<'JS'
page(async () => {
  await tab("settings"); await flip("GATEWAY_PORTS"); await flip("GATEWAY_PORTS"); await type(fld("IDLE_TIMEOUT"), "900"); await flip("ALLOW_LOCAL_FORWARD");
  const r = await press("#btnSave"), want = { PORT: "2299", EXTRA_ENV: "FOO=one\nGATEWAY_PORTS=1", KEEPALIVE: "30", IDLE_TIMEOUT: "900", ALLOW_LOCAL_FORWARD: "1", GATEWAY_PORTS: "0" };
  check("saved (said: " + r.said + ")", saved(r)); check("the config", worths(want), want);
  await flip("GATEWAY_PORTS"); await press("#btnSave"); want.GATEWAY_PORTS = "1"; check("a setting named in a line of the value", worths(want), want);
});
JS
}
# F21: a value the user did not touch stays byte for byte: a byte that is no UTF-8, a CR inside a line, blank lines at its end
t_webui_page_save_bytes_kept() {
    printf "PORT=2299\nEXTRA_ENV='FOO=caf\351;BAZ=a\rb\nQUX=2\n\n\n'\n" > "$DATA/config"
    bytes() { sh -c '. "$1"; printf %s. "$EXTRA_ENV"' sh "$DATA/config" | od -An -tx1 | tr -d ' \n'; }
    _b=$(bytes)
    page_form <<'JS' || return
page(async () => { await tab("settings"); await flip("ALLOW_LOCAL_FORWARD"); const r = await press("#btnSave"); check("saved (said: " + r.said + ")", [saved(r), worth("ALLOW_LOCAL_FORWARD")], [true, "1"]); });
JS
    expect_eq "$(bytes)" "$_b" || fail "EXTRA_ENV was changed"
}

# F21: a value written by hand over lines, the closing quote on a line of its own, stays as it is when another setting
# is saved, and the server gets the same addresses and environment; one that is changed in the form is saved as the
# field shows it, and the other still stays
t_webui_page_multiline_kept() {
    cfg PORT=2299 LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES='192.0.2.5
192.0.2.6
'" "EXTRA_ENV='FOO=line one
BAZ=line two;PORT=1'"
    page_form <<'JS'
page(async () => {
  const two = { LISTEN_ADDRESSES: "192.0.2.5\n192.0.2.6\n", EXTRA_ENV: "FOO=line one\nBAZ=line two;PORT=1" };
  const got = () => [argv().match(/ -p \S+/g), read(FAKE + "/env." + starts().pop()).split("\n").filter(l => /^(FOO|BAZ)=/.test(l)).sort()];
  const binds = [[" -p 192.0.2.5:2299", " -p 192.0.2.6:2299"], ["BAZ=line two", "FOO=line one"]];
  check("the test reads what was written", worths(two), two); backend("restart"); check("the server before", got(), binds);
  await tab("settings"); await flip("ALLOW_LOCAL_FORWARD"); let r = await press("#btnSave");
  check("saved (said: " + r.said + ")", [saved(r), worth("ALLOW_LOCAL_FORWARD")], [true, "1"]);
  check("another setting saved: the values", worths(two), two); check("another setting saved: the server", got(), binds);
  fs.writeFileSync(DATA + "/config", "PORT=2299\nLISTEN_LOOPBACK=0\nLISTEN_ADDRESSES=" + quoted(two.LISTEN_ADDRESSES) + "\nEXTRA_ENV=" + quoted(two.EXTRA_ENV) + "\n");
  await load(); await tab("settings"); await click(fld("EXTRA_ENV")); await ev(`(e=>{e.focus(); e.setSelectionRange(e.value.length,e.value.length);})(${el(fld("EXTRA_ENV"))})`);
  await send("Input.insertText", { text: ";QUX=3" }); const field = await inForm("EXTRA_ENV"); check("the test typed at the end", field.endsWith("PORT=1;QUX=3"));
  await press("#btnSave"); check("changed in the form: as the field shows it", worth("EXTRA_ENV"), field);
  check("the other value", worth("LISTEN_ADDRESSES"), two.LISTEN_ADDRESSES);
});
JS
}
# F21: no line of such a value becomes a setting, whatever stands in it, and quotes, "=", "%", backslash, an empty line
# and letters outside ASCII in it stay: through another language, two saves on the same page, and when the value was
# written while the page was open
t_webui_page_multiline_setting_lines() {
    cfg PORT=2299 IDLE_TIMEOUT=600
    page_form <<'JS'
page(async () => {
  const lines = "FOO=it's \"a\" \\n 50% %41\nENABLED=0\nPORT=1\n\n# ж=ü\n  HIDE_IDENT=0 \nBAZ=x\\";
  const base = { ENABLED: "1", PORT: "2299", HIDE_IDENT: "1", IDLE_TIMEOUT: "600" };
  let want = { ...base, EXTRA_ENV: lines }; byHand(want); await load(); await tab("settings");
  await language("de"); await type(fld("KEEPALIVE"), "30"); await press("#btnSave"); want.KEEPALIVE = "30"; check("first save", worths(want), want);
  await type(fld("IDLE_TIMEOUT"), "900"); await press("#btnSave"); want.IDLE_TIMEOUT = "900"; check("second save", worths(want), want);
  check("the server runs on its port (" + argv() + ")", [await ev(el("#dot") + ".className"), argv().includes(" -p 127.0.0.1:2299 ")], ["dot on", true]);
  want = { ...base, EXTRA_ENV: "BAZ=1\n" + lines, HOME_DIR: "/data/a\nPASSWORD_AUTH=1" }; byHand(want);
  await flip("GATEWAY_PORTS"); await press("#btnSave"); want.GATEWAY_PORTS = "1"; want.PASSWORD_AUTH = "0"; check("written while the page was open", worths(want), want);
});
JS
}
# set-config with all 24 settings in one call, none at its default: each one is stored as sent, whatever the order
t_webui_config_all_keys() {
    mkshell "$W/s/a b/bash"
    cat > "$W/all" <<EOF
ENABLED=0
START_IN_BFU=1
PORT=65535
LISTEN_LOOPBACK=0
LISTEN_ALL=1
LISTEN_IPV4=0
LISTEN_IPV6=0
LISTEN_ADDRESSES=192.0.2.5:2200,[2001:db8::5]:22,[fe80::1%22]
HIDE_IDENT=0
IDENT_STRING=it's "any" words
PASSWORD_AUTH=1
PUBKEY_AUTH=0
MAX_AUTH_TRIES=7
LOGIN_SHELL=$W/s/a b/bash
HOME_DIR=/data/50% \\n \$HOME \`x\` é ж
EXTRA_ENV= A=PORT=1;ENABLED=1;B='q' "r" 
PASS_ENV=0
IDLE_TIMEOUT=0600
KEEPALIVE=30
ALLOW_LOCAL_FORWARD=1
ALLOW_REMOTE_FORWARD=1
GATEWAY_PORTS=1
RECEIVE_WINDOW=65536
HOSTKEY_TYPE=ecdsa
EOF
    for o in cat "sort -r"; do
        rm -f "$DATA/config"
        expect_eq "$(webui_in "$($o "$W/all")" set-config)" ok || { fail "$o"; return 1; }
        n=0
        while IFS= read -r l; do
            expect_eq "$(val "${l%%=*}")" "${l#*=}" && expect_eq "$(. "$DATA/config"; eval "printf '%s' \"\$${l%%=*}\"")" "${l#*=}" || { fail "$o: ${l%%=*}"; return 1; }
            n=$((n + 1))
        done < "$W/all"
        expect_eq "$n" 24 || return 1
        expect_eq "$(mode_of "$DATA/config")" "-rw-------" || return 1
    done
}
# quotes, blanks at both ends, "=", "%", backslash, "$" and letters outside ASCII typed on the page arrive in the config
# as typed, are shown again after the page is opened anew, and stay when another setting is saved
t_webui_page_special_characters() {
    cfg PORT=2299
    page_form <<'JS'
page(async () => {
  await tab("settings");
  const want = { HOME_DIR: "/data/it's \"my\" dir\\n 50% %41 é", EXTRA_ENV: "  FOO=a=b 'c' \"d\";BAZ=$HOME `x` \\ ж€😀 %22  ", LISTEN_ADDRESSES: "[fe80::1%25]:2222, 192.0.2.5" };
  for (const k in want) await type(fld(k), want[k], true);
  check("the test typed", await form(want), want); await press("#btnSave"); check("saved", worths(want), want); check("the form", await form(want), want);
  await load(); await tab("settings"); check("opened anew", await form(want), want);
  await flip("GATEWAY_PORTS"); await press("#btnSave"); check("another setting saved", [worth("GATEWAY_PORTS"), worths(want)], ["1", want]);
  await language("ar"); await press("#btnSave"); check("saved in another language", worths(want), want);
});
JS
}
# several lines pasted into one field are one value, as the field shows it: none of them becomes a setting
t_webui_page_pasted_lines() {
    cfg PORT=2299
    page_form <<'JS'
page(async () => {
  await tab("settings"); await type(fld("EXTRA_ENV"), "FOO=1\nPORT=1\nENABLED=0\nBAZ=2", true); await type(fld("HOME_DIR"), "/data/x\r\nPASSWORD_AUTH=1", true);
  const typed = { EXTRA_ENV: await inForm("EXTRA_ENV"), HOME_DIR: await inForm("HOME_DIR") }; check("something is in the field", typed.EXTRA_ENV.includes("ENABLED=0"));
  const r = await press("#btnSave"), rest = { PORT: "2299", ENABLED: "1", PASSWORD_AUTH: "0" };
  check("saved (said: " + r.said + ")", saved(r)); check("the values", worths(typed), typed); check("the settings named in them", worths(rest), rest);
  check("the server (" + argv() + ")", argv().includes(" -p 127.0.0.1:2299 ") && argv().includes(" -s "));
});
JS
}

# Addresses and log lines with a "%" as the page must show them, on the manager named: %22 and %0a end the text of an
# answer that is decoded, %25 and %41 become another letter, a lone % and letters outside ASCII must stay beside them
PERCENT_JS='
const ADDR = ["[fe80::1%22]:2222", "[fe80::1%0a]:2222", "[fe80::1%25wlan0]:2222,%2541,50%", "\u00e9\u0436\u20ac-%41%5c,%d0%b6,%e9,%"];
const write = v => fs.writeFileSync(DATA + "/config", "PORT=2222\nLISTEN_ADDRESSES=\x27" + v + "\x27\n");
const backend = v => require("child_process").execFileSync("sh", [MOD + "/common/vddb-webui.sh", v], { encoding: "utf8" });
const known = () => until("[\"Running\",\"Stopped\"].includes(document.querySelector(\"#sMain\").textContent)", null, 4000);
async function listens() {
  for (const v of ADDR) { write(v); backend("restart"); await load(); await known();
    check(BACK + ", " + v + ": state and addresses", [await shown("#sMain"), await shown("#sListen")], ["Running", "loopback," + v + " port 2222"]); }
}
async function logs() {
  write("192.0.2.5"); backend("stop");
  for (const v of ["A%22B", "A%0aB", "A%25B 50% %41", "\u00e9\u0436\u20ac-%5c %e9"]) {
    const l = ["one 100%", "EXTRA_ENV: skipped \x27" + v + "\x27, not a name the shell can export", "three"]; fs.writeFileSync(DATA + "/state/daemon.log", l.join("\n") + "\n"); await load(); await known();
    check(BACK + ", " + v + ": state and log", [await shown("#sMain"), await shown("#sLog")], ["Stopped", l.join(" | ")]); }
}
'
page_percent() { { printf '%s\n' "$PERCENT_JS"; cat; } | page_in "$1"; }
# F22: the Status tab on a manager that decodes: the addresses the server listens on
t_webui_page_percent_listen() {
    page_percent decoding <<'JS'
page(async () => { await manager(); await listens(); });
JS
}
# F22: the last lines of the log while the server is stopped, on the same manager
t_webui_page_percent_log() {
    page_percent decoding <<'JS'
page(async () => { await manager(); await logs(); });
JS
}
# F22: with such an address "Save & restart", Restart and Stop come to an end there and show the state
t_webui_page_percent_save() {
    cfg PORT=2222 "LISTEN_ADDRESSES='[fe80::1%22]:2222'"
    page_percent decoding <<'JS'
page(async () => {
  await manager(); await tab("settings");
  for (const [b, state] of [["#btnSave", "Running"], ["#btnRestart", "Running"], ["#btnStop", "Stopped"]]) {
    if (b === "#btnSave") await click("[data-k=GATEWAY_PORTS] + .track"); else await tab("status");
    const n = CMDS.length; await ev("__toasts.length=0"); await click(b); await until(() => CMDS.length > n, "a command");
    const ends = await until(() => CMDS.slice(n).every(c => c.done), null, 20000) && await until('!document.querySelector("#btnSave").disabled', null, 15000);
    check(b + ": comes to an end", ends); if (!ends) return;
    await quiet(); check(b + ": state, no error", [await shown("#sMain"), (await ev("__toasts")).filter(x => x.err)], [state, []]);
  }
  check("saved", [conf("GATEWAY_PORTS"), conf("LISTEN_ADDRESSES")], ["1", "[fe80::1%22]:2222"]);
});
JS
}
# F22: the source address of the updater (Updates tab), text of the user too, is shown as its config has it on both
# managers, and a switch moved there leaves it as it is
t_webui_page_percent_updater_source() {
    cp "$REPO"/module/webroot/vdlu.* "$MOD/webroot/" || return 1; mkdir -p "$DATA/vdlu"; r=0
    for m in plain decoding; do
        printf 'profile=hardened\nsource=https://192.0.2.1/my%%20feed/50%%25\nauto_on_webui_open=0\nsilent_update=0\n' > "$DATA/vdlu/config"
        page_percent $m <<'JS'
page(async () => {
  await manager(); await tab("updates"); const src = "https://192.0.2.1/my%20feed/50%25", f = () => read(DATA + "/vdlu/config").split("\n");
  await until('!!document.querySelector("[data-cfg=source]") && !!document.querySelector("[data-cfg=source]").value', null, 5000);
  check(BACK + ": the field", await val("[data-cfg=source]"), src);
  await click("[data-cfg=silent_update]"); await until(() => f().some(l => /^silent_update=(1|true)$/.test(l)), "the switch in the updater's config", 10000);
  check(BACK + ": its config", f().filter(l => l.startsWith("source=")), ["source=" + src]);
});
JS
        _rc=$?; [ "$_rc" != 77 ] || return 77; [ "$_rc" = 0 ] || r=1
    done
    return $r
}
# the same texts on a manager that does not decode: they must not be decoded a second time
t_webui_page_percent_plain() {
    page_percent plain <<'JS'
page(async () => { await manager(); await listens(); await logs(); });
JS
}
# the other texts of the user on a manager that decodes: settings, a key's comment, an account name edited by hand;
# a save of another setting leaves the settings
t_webui_page_percent_lists() {
    mkdir -p "$CE"; k="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER"
    printf '%s 50%%25 %%22 é%%\n' "$k" > "$CE/authorized_keys"; printf 'a%%22b%%:x\n' > "$CE/passwd"; chmod 600 "$CE"/*
    cfg PORT=2222 "HOME_DIR='/data/%22 %0a 50% ж'" "EXTRA_ENV='FOO=%25;BAZ=%41é'"
    page_percent decoding <<'JS'
page(async () => {
  await manager(); await tab("settings"); const want = ["/data/%22 %0a 50% ж", "FOO=%25;BAZ=%41é"], got = async () => [await val(fld("HOME_DIR")), await val(fld("EXTRA_ENV"))];
  check("the form", await got(), want); check("the key", (await shown("#keyList .mono")).endsWith("50%25 %22 é%")); check("the account", await shown("#pwList .mono"), "a%22b%");
  await type(fld("KEEPALIVE"), "30"); const r = await press("#btnSave");
  check("saved", [r.toasts, conf("KEEPALIVE"), conf("HOME_DIR"), conf("EXTRA_ENV")], [[{ text: EN.toast_saving, err: false }], "30", ...want]); check("the form after it", await got(), want);
});
JS
}
# F22: a server started from the page hands nothing on to its sessions that changes what "vddb-webui.sh status" prints there
t_webui_page_session_status() {
    daemon_first "[ \"\$1\" = __session ] || cat /proc/self/environ > '$FAKE/environ'"
    cfg PORT=2299 "LISTEN_ADDRESSES='[fe80::1%22]:2222'"
    page_form <<'JS' || return
page(async () => { await press("#btnRestart"); check("running", await shown("#sMain"), "Running"); });
JS
    [ -s "$FAKE/environ" ] || { fail "the server's environment was not noted"; return 1; }
    s=$(webui status); e=$(tr '\0' '\n' < "$FAKE/environ" | grep '^VD[A-Z_]*=' | grep -v '^VDDB_ROOT=')
    expect_eq "$(for v in $e; do export "$v"; done; webui status)" "$s" || fail "with what the server hands on: $(echo $e)"
}
# F22: a command that fails without a word is a failure for the page, on both managers: the status is unavailable, not
# "Stopped", and a switch of the Updates tab that could not be written is not "saved". Root writes everywhere: SKIP there.
t_webui_page_silent_failure() {
    [ "$(id -u)" != 0 ] || return 77
    cp "$REPO"/module/webroot/vdlu.* "$MOD/webroot/" || return 1; mkdir -p "$DATA/vdlu"; r=0; cfg PORT=2299
    printf 'source=https://192.0.2.1/feed\nauto_on_webui_open=0\nsilent_update=0\n' > "$DATA/vdlu/config"
    for m in plain decoding; do
        page_in $m <<'JS'
page(async () => {
  await manager(); const f = MOD + "/common/vddb-webui.sh"; fs.renameSync(f, f + ".off"); const r = await press("#btnRefresh"); fs.renameSync(f + ".off", f);
  check(BACK + ": the status", await shown("#sMain"), EN.status_unavailable); check(BACK + ": an error is shown", r.toasts.some(x => x.err));
  await click("#btnRefresh"); await until('document.querySelector("#sMain").textContent==="Stopped"', null, 4000); check(BACK + ": after it", await shown("#sMain"), "Stopped");
  await tab("updates"); await quiet();
  const flips = async () => (await press("[data-cfg=silent_update]")).toasts.map(x => /saved/i.test(x.text));
  fs.chmodSync(DATA + "/vdlu", 0o500); const no = await flips(); fs.chmodSync(DATA + "/vdlu", 0o700);
  check(BACK + ": a write that failed, one that did not: 'saved'", [no, await flips()], [[false], [true]]);
});
JS
        _rc=$?; [ "$_rc" != 77 ] || return 77; [ "$_rc" = 0 ] || r=1
    done
    return $r
}
# F22: a hand edit the shell complains about (a blank after the comma, no quotes) puts a %22 into the error output: the
# answer reaches both managers
t_webui_page_percent_error_output() {
    r=0
    for m in plain decoding; do
        cfg PORT=2298
        page_percent $m <<'JS'
page(async () => {
  await manager(); await known(); fs.writeFileSync(DATA + "/config", "PORT=2299\nLISTEN_ADDRESSES=192.0.2.5, [fe80::1%22]\n");
  check("the shell complains", require("child_process").spawnSync("sh", [MOD + "/common/vddb-webui.sh", "status"], { encoding: "utf8" }).stderr.includes("%22"));
  await click("#btnRefresh"); await until('document.querySelector("#sPort").textContent==="2299"', null, 5000);
  check(BACK + ": the status", [await shown("#sMain"), await shown("#sPort")], ["Stopped", "2299"]);
});
JS
        _rc=$?; [ "$_rc" != 77 ] || return 77; [ "$_rc" = 0 ] || r=1
    done
    return $r
}
# the addresses the server could not listen on are named, in their row and in the message, on both managers
t_webui_page_listen_missing() {
    r=0
    for m in plain decoding; do
        cfg PORT=2222 LISTEN_ADDRESSES=192.0.2.5,192.0.2.6:2200
        page_percent $m <<'JS'
page(async () => {
  await manager(); const a = "192.0.2.5:2222,192.0.2.6:2200", r = await press("#btnRestart");
  check(BACK + ": the message", r.toasts.filter(x => x.err).map(x => x.text), [EN.err_partial.replace("${addrs}", a)]);
  check(BACK + ": the row", [await shown("#sMain"), await shown("#sMiss"), await ev(el("#sMissRow") + ".hidden")], ["Running", a, false]);
});
JS
        _rc=$?; [ "$_rc" != 77 ] || return 77; [ "$_rc" = 0 ] || r=1
    done
    return $r
}
# "vddb-webui.sh status" in a root shell: the same lines, readable, nothing encoded, with "%" and letters outside ASCII
t_webui_status_root_shell() {
    cfg PORT=2299 PASSWORD_AUTH=1 "LISTEN_ADDRESSES='[fe80::1%22]:2222,50%,é%0aж'"
    mkdir -p "$DATA/state"; printf 'one %%22\ntwo 100%% é\r\nthree %%0a\n' > "$DATA/state/daemon.log"
    v=$(sed -n 's/^version=//p' "$MOD/module.prop")
    want() { printf '%s\n' "running=$1" "pid=$2" enabled=1 port=2299 mode=AFU ce_ready=1 abi=x86_64 "secret_dir=$CE" password_auth=1 pubkey_auth=1 listen_missing= "version=$v" \
        "listen=loopback,[fe80::1%22]:2222,50%,é%0aж port 2299" "hostkey_fp=$3" "last_log=$4"; }
    expect_eq "$(webui status)" "$(want 0 "" "" "one %22 | two 100% é | three %0a")" || { fail stopped; return 1; }
    s=$(webui restart)
    expect_eq "$s" "$(want 1 "$(listener)" sha256:FAKEFP "")" || { fail "the answer of restart"; return 1; }
    expect_eq "$(webui status)" "$s" || fail running
}
# a text of the page that a language lacks is shown in English; five are so today, no other may become so
t_webui_page_texts_in_every_language() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(node -e '
const fs = require("fs"), d = process.argv[1], L = fs.readdirSync(d).filter(f => f.endsWith(".json")), t = f => JSON.parse(fs.readFileSync(d + "/" + f, "utf8")), en = Object.keys(t("en.json"));
const old = ["err_number", "err_tries", "pw_hint_max", "status_last_log", "status_listen"];
console.log(L.length + " languages" + L.map(f => { const x = t(f); return en.filter(k => !x[k] && !old.includes(k)).map(k => " " + f + ":" + k).join(""); }).join(""));' "$MOD/webroot/lang")" "22 languages"
}

# --- the release against a forge that fails ---------------------------------------
# forge_run <name>: release_run with the real curl and the real git against a forge on the loopback, so what
# fails is an answer or a connection, however the step asks. The forge starts without a release, or with those in
# $W/releases.json (forge_notes, forge_keep), creates the tag when a draft is published, shows a draft and takes
# a push only with the token, and serves the repo with git http-backend. FAULTS, one per line, the first that
# fits is used up:
#   <when> <skip> <count> <kind> <method> <regex on the path>
# when: any, or public = once the release is published; skip: so many fitting requests are answered well first;
# count: a number or all. Kinds: 404, 502, 503 (an error page, nothing done), old (update.json as it was before),
# othertag (another commit), cut (half of the right answer, then the connection ends), reset (done, but the
# connection is reset without an answer), hang (no answer at all), down (done and answered, then the next
# connection is refused: the forge listens again half a second after that try), resetdown (reset, then down).
# With a hang in FAULTS curl and git wait 1 s instead of their own bound once the release is public;
# forge_seconds counts the real bounds. sleep is cut to 0.6 s and noted.
# Leaves $F/http: "<method> <path> <kind or status> <curl's --max-time, - for git>" for each request.
# Fails when a token is in an argv, in a child's environment or in the log, or a temp file is left.
# 77 without what release_setup needs, curl and git http-backend.
forge_setup() {
    command -v curl >/dev/null 2>&1 && [ -x "$(git --exec-path 2>/dev/null)/git-http-backend" ] || return 77
    release_setup || return $?
    cat > "$W/forge.py" <<'PY'
import http.server, json, os, re, socket, struct, subprocess, sys, threading, time
F, ROOT, TOKEN = sys.argv[1:4]
GITDIR, STATE = ROOT + "/owner/repo.git", F + "/releases.json"
API, lock, up = "/api/v1/repos/owner/repo", threading.RLock(), threading.Event()
rels = json.load(open(STATE)) if os.path.exists(STATE) else []
faults = [l.strip().split(None, 5) for l in open(F + "/faults") if l.strip()]
for f in faults:
    f[1] = int(f[1]); f[2] = 10**9 if f[2] == "all" else int(f[2])

def git(*a):
    return subprocess.run(["git", "--git-dir=" + GITDIR, *a], capture_output=True)

def listen(port=0):
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("127.0.0.1", port)); s.listen(64)
    return s

def down():
    global sock
    if os.path.exists(F + "/tried"):
        os.remove(F + "/tried")
    up.clear(); sock.shutdown(socket.SHUT_RDWR); sock.close()
    def back():
        global sock
        end = time.time() + 20
        while not os.path.exists(F + "/tried") and time.time() < end:
            time.sleep(0.02)
        time.sleep(0.5); sock = listen(PORT); up.set()
    threading.Thread(target=back, daemon=True).start()

class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def body(self):
        if "chunked" in self.headers.get("Transfer-Encoding", ""):
            b = b""
            while True:
                n = int(self.rfile.readline().split(b";")[0], 16)
                b += self.rfile.read(n); self.rfile.readline()
                if n == 0:
                    return b
        return self.rfile.read(int(self.headers.get("Content-Length") or 0))
    def fault(self):
        for f in faults:
            if f[0] == "public" and not os.path.exists(F + "/public") or f[2] < 1:
                continue
            if f[4] != self.command or not re.search(f[5], self.path):
                continue
            if f[1] > 0:
                f[1] -= 1
                return None
            f[2] -= 1
            return f[3]
    def answer(self, kind, body):
        """(status, headers, body) of a forge that is well; kind only for a wrong value"""
        m, (p, _, q) = self.command, self.path.partition("?")
        js = lambda c, v: (c, {"Content-Type": "application/json"}, json.dumps(v).encode() + b"\n")
        gone = js(404, {"message": "The target couldn't be found."})
        auth = self.headers.get("Authorization") == "token " + TOKEN
        if p.startswith("/owner/repo.git/"):
            env = {"PATH": os.environ["PATH"], "GIT_PROJECT_ROOT": ROOT, "GIT_HTTP_EXPORT_ALL": "1", "PATH_INFO": p, "QUERY_STRING": q,
                   "REQUEST_METHOD": m, "CONTENT_TYPE": self.headers.get("Content-Type", ""), "CONTENT_LENGTH": str(len(body)),
                   "HTTP_CONTENT_ENCODING": self.headers.get("Content-Encoding", ""), "GIT_PROTOCOL": self.headers.get("Git-Protocol", ""),
                   "REMOTE_ADDR": "127.0.0.1"}
            if auth:
                env["REMOTE_USER"] = "owner"
            head, _, out = subprocess.run(["git", "http-backend"], input=body, capture_output=True, env=env).stdout.partition(b"\r\n\r\n")
            h = dict(l.split(": ", 1) for l in head.decode().split("\r\n") if l)
            return int(h.pop("Status", "200").split()[0]), h, out
        if p.startswith(API):
            p = p[len(API):]
            if m != "GET" and not auth:
                return js(401, {"message": "token is required"})
            if p == "/releases" and m == "POST":
                r = json.loads(body); r.update(id=len(rels) + 7, assets={}); rels.append(r)
                return js(201, {"id": r["id"], "draft": r["draft"], "tag_name": r["tag_name"]})
            if p == "/releases":
                n = int((re.search(r"limit=(\d+)", q) or [0, 30])[1])
                return js(200, [{k: r[k] for k in ("id", "tag_name", "draft", "body")} for r in reversed(rels) if auth or not r["draft"]
                                if not ("draft=false" in q and r["draft"])][:n])
            g = re.fullmatch(r"/tags/([^/]+)", p)
            if g:
                sha = git("rev-parse", "-q", "--verify", "refs/tags/" + g[1] + "^{commit}").stdout.decode().strip()
                if kind == "othertag":
                    sha = "f" * 40
                return js(200, {"name": g[1], "commit": {"sha": sha}}) if sha else gone
            g = re.fullmatch(r"/releases/tags/([^/]+)", p)
            r = next((r for r in rels if (g and r["tag_name"] == g[1]) or re.match("/releases/%s(/|$)" % r["id"], p)), None)
            if r is None or (r["draft"] and not auth):
                return gone
            if "/assets" in p and m == "POST":
                name = re.search(r"name=([^&]+)", q)[1]
                bound = b"--" + re.search(r"boundary=(\S+)", self.headers["Content-Type"])[1].encode()
                data = body.split(bound)[1].split(b"\r\n\r\n", 1)[1][:-2]
                open(F + "/asset.zip", "wb").write(data); r["assets"]["9"] = name
                return js(201, {"id": 9, "name": name})
            if "/assets/" in p:
                return js(200, {"id": 9, "browser_download_url": "http://127.0.0.1:%d/attachments/9" % PORT})
            if m == "DELETE":
                rels.remove(r)
                return 204, {}, b""
            if m == "PATCH":
                r.update(json.loads(body))
                if not r["draft"]:
                    git("update-ref", "refs/tags/" + r["tag_name"], r["target_commitish"]); open(F + "/public", "w").close()
            return js(200, {"id": r["id"], "draft": r["draft"], "tag_name": r["tag_name"]})
        g = re.fullmatch(r"/owner/repo/releases/download/([^/]+)/([^/]+)", p)
        if p == "/attachments/9" or g and any(r["tag_name"] == g[1] and not r["draft"] and g[2] in r["assets"].values() for r in rels):
            return 200, {"Content-Type": "application/zip"}, open(F + "/asset.zip", "rb").read()
        g = re.fullmatch(r"/owner/repo/raw/branch/main/(.+)", p)
        if g:
            r = git("show", ("main~1:" if kind == "old" else "main:") + g[1])
            if kind == "old" and r.returncode:
                return 200, {}, b'{"versionCode": 1}\n'
            if r.returncode == 0:
                return 200, {}, r.stdout
        return gone
    def do(self):
        body = self.body()
        bound = self.headers.get("X-Bound", "-")
        with lock:
            k = self.fault()
            if k in ("404", "502", "503"):
                st, h, out = int(k), {"Content-Type": "text/html"}, b"<html><body><h1>%s</h1></body></html>\n" % k.encode()
            elif k != "hang":
                st, h, out = self.answer(k, body)
                json.dump(rels, open(STATE + ".new", "w")); os.replace(STATE + ".new", STATE)
            with open(F + "/http", "a") as f:
                f.write("%s %s %s %s\n" % (self.command, self.path, k or st, bound))
            if k in ("down", "resetdown"):
                down()
        self.close_connection = True
        if k == "hang":
            self.connection.settimeout(5)
            try: self.connection.recv(1)
            except OSError: pass
            return
        if k in ("reset", "resetdown"):
            self.connection.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack("ii", 1, 0))
            return
        self.send_response(st)
        for n, v in h.items():
            self.send_header(n, v)
        if st != 204:
            self.send_header("Content-Length", str(len(out)))
        self.send_header("Connection", "close"); self.end_headers()
        self.wfile.write(out[:len(out) // 2] if k == "cut" else out)
    do_GET = do_POST = do_PATCH = do_DELETE = do_PUT = do_HEAD = do

def serve(c, a):
    try: H(c, a, None)
    except OSError: pass
    finally: c.close()

def watch():   # an interrupted suite removes its folder: end with it
    while os.path.isdir(F):
        time.sleep(1)
    os._exit(0)

sock = listen(); PORT = sock.getsockname()[1]; up.set()
threading.Thread(target=watch, daemon=True).start()
with open(F + "/port.new", "w") as f:
    f.write(str(PORT))
os.replace(F + "/port.new", F + "/port")
while True:
    up.wait()
    try: c, a = sock.accept()
    except OSError:
        time.sleep(0.01); continue
    threading.Thread(target=serve, args=(c, a), daemon=True).start()
PY
}
forge_run() {
    _fb=$W/$1/fbin _fs=$W/$1/forge-state _hang=0
    mkdir -p "$_fb" "$_fs"; printf '%s\n' "${FAULTS:-}" > "$_fs/faults"; : > "$_fs/http"
    [ ! -f "$W/releases.json" ] || mv "$W/releases.json" "$_fs/"
    case "${FAULTS:-}" in *hang*) _hang=1 ;; esac
    cat > "$_fb/curl" <<EOF
#!/bin/sh
printf 'curl %s\\n' "\$*" >> "$_fs/argv"
env | grep -qF -e "$RTOKEN" -e "$ATOKEN" && echo curl >> "$_fs/envleak"
b=none p="" i=\$#
while [ "\$i" -gt 0 ]; do
    a=\$1; shift; i=\$((i - 1))
    case "\$p" in -m|--max-time) b=\$a; [ $_hang = 0 ] || [ ! -e "$_fs/public" ] || a=1 ;; esac
    p=\$a; set -- "\$@" "\$a"
done
: > "$_fs/tried"
exec "$(command -v curl)" -q -H "X-Bound: \$b" "\$@"
EOF
    cat > "$_fb/git" <<EOF
#!/bin/sh
# no personal or system settings: http.postBuffer decides whether a push sends its probe first (forge_late)
GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null; export GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM
printf 'git %s\\n' "\$*" >> "$_fs/argv"
case " \$* " in *" fetch "*|*" pull "*|*" clone "*|*" ls-remote "*|*" push "*)
    : > "$_fs/tried"; echo "\${GIT_HTTP_LOW_SPEED_LIMIT:-0} \${GIT_HTTP_LOW_SPEED_TIME:-0}" >> "$_fs/lowspeed"
    [ $_hang = 0 ] || [ ! -e "$_fs/public" ] || { GIT_HTTP_LOW_SPEED_TIME=1; export GIT_HTTP_LOW_SPEED_TIME; } ;;
esac
exec "$W/$1/bin/git" "\$@"
EOF
    cat > "$_fb/sleep" <<EOF
#!/bin/sh
echo "sleep \$*" >> "$_fs/sleeps"
case "\$1" in 0|0.*|.*) exec "$(command -v sleep)" "\$1" ;; esac
exec "$(command -v sleep)" 0.6
EOF
    chmod 755 "$_fb"/*
    python3 -I "$W/forge.py" "$_fs" "$W/$1/forge" "$RTOKEN" > "$_fs/server.log" 2>&1 & _fp=$!
    wait_for '[ -s "$_fs/port" ]' || { fail "the forge did not start: $(tail -n 1 "$_fs/server.log")"; return 1; }
    # bash reads BASH_ENV first: the step finds the forge's address and the commands above, before release_run's
    printf 'PATH="%s:$PATH" SERVER_URL=http://127.0.0.1:%s; export no_proxy=127.0.0.1 NO_PROXY=127.0.0.1\n' \
        "$_fb" "$(cat "$_fs/port")" > "$_fs/bashenv"
    _frc=0; BASH_ENV=$_fs/bashenv release_run "$1" || _frc=1
    kill "$_fp" 2>/dev/null; wait "$_fp" 2>/dev/null
    [ "$_frc" = 0 ] || return 1
    [ ! -s "$_fs/server.log" ] || { fail "($1) the forge stumbled: $(tail -n 1 "$_fs/server.log")"; return 1; }
    [ ! -s "$_fs/envleak" ] || { fail "($1) a token in the environment of: $(sort -u "$_fs/envleak" | tr '\n' ' ')"; return 1; }
    grep -qF -e "$RTOKEN" -e "$ATOKEN" "$_fs/argv" "$RD/out.log" && { fail "($1) a token in an argv or in the log"; return 1; }
    [ -z "$(ls -A "$RD/tmp")" ] || { fail "($1) temp files left (token/key dir)"; return 1; }
}
forge_keep() { cp "$F/releases.json" "$W/"; }   # the next forge_run finds the releases of this one
fgit() { git --git-dir="$RD/forge/owner/repo.git" "$@" 2>/dev/null; }
# what phones are offered: the versionCode of update.json and of the feed on main
fvc() { fgit show main:.forgejo/update.json | sed -n 's/.*"versionCode": *\([0-9]*\).*/\1/p'; }
ffeed() { fgit show main:.forgejo/vdlu-feed/manifest.json | sed -n 's/.*"version":\([0-9]*\),.*/\1/p'; }
fdelete() { fgit show main:.forgejo/vdlu-feed/manifest.json | sed -n 's/.*"delete":\[\([^]]*\)\].*/\1/p'; }
flog() { grep -e '^ERROR' -e '^fatal' -e 'Error: ' -e 'failure' -e 'recovery' "$RD/out.log" | tail -n 3 | cut -c1-200 | tr '\n' ' '; }
# forge_out <label> <versionCode>: the release is public and phones are offered it
forge_out() {
    [ "$RR" = 0 ] && [ -e "$F/public" ] && [ "$(fvc)" = "$2" ] && [ "$(ffeed)" = "$2" ] && return 0
    fail "($1) rc $RR, public: $([ -e "$F/public" ] && echo yes || echo no), expected $2 on main, there: update.json $(fvc), feed $(ffeed): $(flog)"
}
# forge_nothing <label>: the run ended with an error and left nothing on the forge: no draft, no tag, no push
forge_nothing() {
    [ "$RR" != 0 ] || { fail "($1) exit 0, versionCode $(fvc) went out"; return 1; }
    [ -z "$(grep '^[A-Z]* /api/' "$F/http" | grep -v '^GET ')" ] && [ -z "$(fgit tag)" ] && ! grep -q 'git-receive-pack' "$F/http" \
        || { fail "($1) rc $RR, but the forge was written to: $(grep -v '^GET ' "$F/http" | tr '\n' ' ')"; return 1; }
}
# forge_once <label>: each POST, PATCH and DELETE of the API reached the forge once at most
forge_once() {
    _d=$(grep '^\(POST\|PATCH\|DELETE\|PUT\) /api/' "$F/http" | cut -d' ' -f1,2 | sort | uniq -d)
    [ -z "$_d" ] || fail "($1) sent more than once: $_d"
}
forge_met() { grep -q "$2" "$F/http" || fail "($1) the fault was not met: $2"; }
# forge_seconds: how long the step would have waited: the pauses, and the bound of every request without an answer
forge_seconds() {
    _ls=$(awk '$1 < 1 || $2 < 1 { bad = 1 } $2 > m { m = $2 } END { print bad ? 999999 : m + 0 }' "$F/lowspeed")
    { cat "$F/sleeps" 2>/dev/null; awk -v g="$_ls" '$3 == "hang" || $3 ~ /^reset/ { print "wait", $4 == "-" ? g : $4 == "none" ? 999999 : $4 }' "$F/http"
      echo "backoff $(grep -c '^GET ' "$F/http")"; } | awk '{ t += $2 } END { print t + 0 }'
}
# forge_way_out <label>: a run that ended after the publish says what is public, how update.json and the feed get
# in line (the content to commit, or a new dispatch), and never to delete the release
forge_way_out() {
    [ "$RR" != 0 ] || { fail "($1) exit 0"; return 1; }
    [ -e "$F/public" ] || { fail "($1) not published: $(flog)"; return 1; }
    _l=$(grep -iE 'delete (the |this |that )?(published |public )?(release|tag)' "$RD/out.log" | grep -viE "(not|never|n't) delete")
    [ -z "$_l" ] || { fail "($1) tells to delete a good release: $_l"; return 1; }
    grep -qi 'publi[cs]' "$RD/out.log" || { fail "($1) does not say what is public: $(flog)"; return 1; }
    grep -qF "\"versionCode\": $RVC" "$RD/out.log" && grep -qi -e '\.forgejo/vdlu-feed' -e 'dispatch' "$RD/out.log" \
        || { fail "($1) names no way to bring update.json and the feed in line: $(flog)"; return 1; }
}
FETCH='info/refs.service=git-upload-pack' PUSH='info/refs.service=git-receive-pack' ANONZIP='^/owner/repo/releases/download/'

# F15: one fetch of main that fails after the publish (the forge answers 502, refuses or resets the
# connection, or never answers) is made again: phones are offered the release that is public.
t_release_fetch_failed_once() {
    forge_setup || return $?
    _bad=0
    for _k in 502 down reset hang; do
        case "$_k" in down) FAULTS="public 0 1 down GET $ANONZIP" ;; *) FAULTS="public 0 1 $_k GET $FETCH" ;; esac
        forge_run "f-$_k" || return 1
        forge_met "$_k" " $_k " || return 1
        forge_out "$_k" "$RVC" || _bad=1
    done
    return $_bad
}
# F15: two events at once: another commit lands on main just before the push, or the push lands and its reply is
# lost, and the fetch after it fails: the other commit stays, and there is one commit for the release, not two.
t_release_fetch_failed_after_push_refused() {
    forge_setup || return $?
    _bad=0
    for _k in foreign lost; do
        FAULTS="public 1 1 502 GET $FETCH" PUSH_RACE=$_k forge_run "$_k" || return 1
        forge_met "$_k" ' 502 ' || return 1
        forge_out "$_k" "$RVC" || { _bad=1; continue; }
        expect_eq "$(fgit log --format=%s main | grep -c '^update.json: ')" 1 || _bad=1
        [ "$_k" = lost ] || expect_eq "$(fgit show main:race.txt)" foreign || _bad=1
    done
    return $_bad
}
# F15, stays: a push the forge refuses four times goes through at the fifth; refused five times, the run
# ends with the recovery in the log.
t_release_push_refused_to_the_limit() {
    forge_setup || return $?
    FAULTS="public 0 4 503 GET $PUSH" forge_run four || return 1
    forge_out four "$RVC" || return 1
    expect_eq "$(grep -c "$PUSH 503 " "$F/http")" 4 || return 1
    FAULTS="public 0 5 503 GET $PUSH" forge_run five || return 1
    forge_way_out five || return 1
    expect_eq "$(fvc)" ""
}
# F15, stays: a fetch that never works again (502), or a repo that is really gone (404), ends the run after a bounded
# time, for the 404 with no long wait; the log has the recovery; the next dispatch releases one versionCode higher.
t_release_fetch_never_works() {
    forge_setup || return $?
    for _k in 502 404; do
        FAULTS="public 0 all $_k GET $FETCH" forge_run "never-$_k" || return 1
        forge_way_out "$_k" || return 1
        expect_eq "$(fvc)" "" || return 1
        _w=600; [ "$_k" = 502 ] || _w=60
        [ "$(forge_seconds)" -le "$_w" ] || { fail "($_k) waited $(forge_seconds) s"; return 1; }
        forge_keep; FAULTS="" RUN_NO=8 forge_run "again-$_k" || return 1
        forge_out "again after $_k" "$((RVC + 1))" || return 1
    done
}

# F16: the first read after the publish (the tag) meets one 503 with its page, a refused connection, an
# answer cut in the middle, a reset or no answer: it is read again, and nothing of the failed answer is taken.
t_release_read_failed_once() {
    forge_setup || return $?
    _bad=0
    for _k in 503 down cut reset hang; do
        case "$_k" in down) FAULTS='any 0 1 down PATCH /releases/' ;; *) FAULTS="public 0 1 $_k GET /api/.*/tags/" ;; esac
        forge_run "r-$_k" || return 1
        forge_met "$_k" " $_k " || return 1
        forge_out "$_k" "$RVC" && forge_once "$_k" || _bad=1
    done
    return $_bad
}
# F16: two events at once: the forge publishes, the reply is lost, and the read that clears it up fails once.
t_release_publish_reply_lost_read_failed() {
    forge_setup || return $?
    _bad=0
    for _k in 503 down cut; do
        FAULTS='any 0 1 resetdown PATCH /releases/'
        [ "$_k" = down ] || FAULTS="any 0 1 reset PATCH /releases/
public 0 1 $_k GET /api/.*/releases/"
        forge_run "l-$_k" || return 1
        forge_met "$_k" "$_k " || return 1
        grep -q '^DELETE ' "$F/http" && { fail "($_k) the published release was deleted"; return 1; }
        forge_out "$_k" "$RVC" && forge_once "$_k" || _bad=1
    done
    return $_bad
}
# F16: the forge answers 503 for good once the release is public: to the read of the tag, to the download without
# a token, or to all of the API after a lost publish reply. The release is good: the log never tells to delete it.
t_release_good_release_not_condemned() {
    forge_setup || return $?
    _bad=0
    for _k in tag download reply; do
        case "$_k" in
            tag) FAULTS='public 0 all 503 GET /api/' ;;
            download) FAULTS="public 0 all 503 GET $ANONZIP" ;;
            reply) FAULTS='any 0 1 reset PATCH /releases/
public 0 all 503 GET /api/' ;;
        esac
        forge_run "g-$_k" || return 1
        grep -q '^DELETE ' "$F/http" && { fail "($_k) the published release was deleted"; return 1; }
        forge_way_out "$_k" || _bad=1
    done
    return $_bad
}
# F16, stays: a tag that is really missing (404) or is at another commit ends the run with no long wait and
# with main as it was.
t_release_tag_really_wrong() {
    forge_setup || return $?
    for _k in 404 othertag; do
        FAULTS="public 0 all $_k GET /api/.*/tags/" forge_run "$_k" || return 1
        forge_met "$_k" " $_k " || return 1
        [ "$RR" != 0 ] || { fail "($_k) exit 0"; return 1; }
        expect_eq "$(fvc)$(fgit log --format=%s main)" seed || return 1
        [ "$(forge_seconds)" -le 60 ] || { fail "($_k) waited $(forge_seconds) s"; return 1; }
        forge_once "$_k" || return 1
    done
}
# F15: two, then four fetches of main in a row fail after the publish: a later one of the five attempts brings
# update.json and the feed onto main.
t_release_fetch_failed_in_a_row() {
    forge_setup || return $?
    _bad=0
    for _k in 2 4; do
        FAULTS="public 0 $_k 502 GET $FETCH" forge_run "row-$_k" || return 1
        expect_eq "$(grep -c "$FETCH 502 " "$F/http")" "$_k" || return 1
        forge_out "$_k in a row" "$RVC" || _bad=1
    done
    return $_bad
}
# F16: the forge publishes, the reply is lost, and the next 1 to 8 reads of the release get 503. Whichever read is the
# first good one, the step's own or the one of cleanup, the run goes on to its end or says how update.json and the feed
# get in line; it never deletes the release or says to. The eight runs go side by side.
t_release_publish_reply_lost_late_read() {
    forge_setup || return $?
    late() {
        FAULTS="any 0 1 reset PATCH /releases/
public 0 $1 503 GET /api/.*/releases/" forge_run "late-$1" || return 1
        forge_met "$1" ' 503 ' || return 1
        grep -q '^DELETE ' "$F/http" && { fail "($1) the published release was deleted"; return 1; }
        if [ "$RR" = 0 ]; then forge_out "$1 x 503" "$RVC"; else forge_way_out "$1 x 503"; fi
    }
    for _k in 1 2 3 4 5 6 7 8; do ( late $_k && : > "$W/good$_k" ) > "$W/said$_k" 2>&1 & done
    wait
    cat "$W"/said?; expect_eq "$(ls "$W" | grep -c '^good')" 8
}
# F16, stays: when the published tag is missing (404) or at another commit the release is wrong: the log says to delete
# it, and does not offer its update.json for main.
t_release_tag_wrong_says_delete() {
    forge_setup || return $?
    _bad=0
    for _k in 404 othertag; do
        FAULTS="public 0 all $_k GET /api/.*/tags/" forge_run "say-$_k" || return 1
        forge_met "$_k" " $_k " || return 1
        [ "$RR" != 0 ] && grep -q "delete release $RTAG and tag $RTAG" "$RD/out.log" || { fail "($_k) rc $RR, does not say to delete the release: $(flog)"; _bad=1; }
        ! grep -q '"versionCode"' "$RD/out.log" || { fail "($_k) offers update.json of the wrong release"; _bad=1; }
    done
    return $_bad
}
# F16, stays: a POST, PATCH or DELETE that fails, or whose reply is lost, is never sent again; a draft goes only
# after the forge has said that it is one.
t_release_writes_sent_once() {
    forge_setup || return $?
    for _k in '503 POST /releases$' 'reset POST /releases$' 'reset POST /assets' '503 PATCH /releases/' 'hold PATCH /releases/'; do
        FAULTS="any 0 all $_k
any 0 all 503 DELETE /releases/"
        # hold: the publish is refused and the state of the release cannot be read
        case "$_k" in hold*) FAULTS='any 0 all 503 PATCH /releases/
any 0 all 503 GET /api/.*/releases/[0-9]*$' ;; esac
        forge_run "w-$(printf '%s' "$_k" | tr -cd 'a-zA-Z0-9')" || return 1
        [ "$RR" != 0 ] && [ ! -e "$F/public" ] || { fail "($_k) rc $RR, or public"; return 1; }
        forge_once "$_k" || return 1
        case "$_k" in
            *' /releases$'|hold*) _w=0 ;;
            *) _w=1 ;;
        esac
        expect_eq "$(grep -c '^DELETE ' "$F/http")" "$_w" || { fail "($_k) DELETE requests"; return 1; }
        expect_eq "$(fgit log --format=%s main)" seed || return 1
    done
}
# F16, stays: the reads that already wait for a late value: the download without a token and update.json fail
# four times, each time in another way, and are right at the fifth.
t_release_late_answers() {
    forge_setup || return $?
    _u='^/owner/repo/raw/branch/main/'
    FAULTS="public 0 1 503 GET $ANONZIP
public 0 1 cut GET $ANONZIP
public 0 1 reset GET $ANONZIP
public 0 1 404 GET $ANONZIP
public 0 1 503 GET $_u
public 0 1 cut GET $_u
public 0 2 old GET $_u" forge_run late || return 1
    forge_out late "$RVC" || return 1
    expect_eq "$(grep -c "$_u\|^GET /owner/repo/raw/" "$F/http")" 5
}
# F16, stays: a forge that answers nothing at all once the release is public (after a good or a lost publish
# reply, or only to git): the step ends by itself within half of the job's timeout-minutes; a JSON read is
# bounded by 60 s, a write and a zip transfer by 600 s.
t_release_dead_forge_ends_in_time() {
    forge_setup || return $?
    _tm=$(sed -n 's/^ *timeout-minutes: *\([0-9]*\).*/\1/p' "$REPO/.forgejo/workflows/module-release.yml")
    for _k in all reply git; do
        case "$_k" in
            all) FAULTS='public 0 all hang GET /' ;;
            reply) FAULTS='any 0 1 reset PATCH /releases/
public 0 all hang GET /' ;;
            git) FAULTS='public 0 all hang GET /owner/repo.git/' ;;
        esac
        forge_run "h-$_k" || return 1
        forge_met "$_k" ' hang ' || return 1
        [ "$RR" != 0 ] || { fail "($_k) exit 0"; return 1; }
        [ "$(forge_seconds)" -le $((_tm * 30)) ] || { fail "($_k) $(forge_seconds) s of $((_tm * 60))"; return 1; }
        _l=$(awk '$2 ~ /^\/api\// && (($1 == "GET" && ($4 == "none" || $4 > 60)) || ($1 != "GET" && $4 != 600))' "$F/http")
        [ -z "$_l" ] || { fail "($_k) time bounds: $_l"; return 1; }
        forge_once "$_k" || return 1
    done
}

# --- what a run that failed after the publish says about main ----------------------
# forge_says <label> <main|old|unknown>: what the log tells the owner once the release is out, in whatever words:
#   main     update.json and the feed are on main, only the public address is late: look again later; nothing to
#            dispatch or to commit, no word that main still has the previous release
#   old      main still has the previous release: commit update.json (its content is there) or dispatch again
#   unknown  the log says that it does not know, and where to look; it claims neither of the two
forge_says() {
    python3 -I - "$RD/out.log" "$RTAG" "$RVC" "$2" > "$F/says" 2>&1 <<'PY' || { fail "($1) $(cat "$F/says")"; return 1; }
import re, sys
log, tag, vc, want = open(sys.argv[1]).read(), *sys.argv[2:]
has = lambda rx, s: re.search(rx, s, re.I)
end = log.partition("==> published " + tag + "\n")[2] or sys.exit("the log has no 'published'")
# the lines of the step itself, without those of git and curl and without the update.json printed for the owner
said = [re.sub(r"\w+://\S+", "the address", l) for l in end.splitlines()
        if l.startswith("ERROR") or not has(r"^([\s{}]|(fatal|error|curl|remote|send-pack|warning|hint):)", l)]
OPEN = (r"\b(if|unless|whether|when|once|until|may|might|either)\b|not (be )?known?\b|unknown|unclear|unsure"
        r"|cannot|can't|could not|not certain|did not (say|tell|answer)")
NOT = r"\b(not|no|never|nothing|neither|nor|needless|without)\b|n't\b"
def claims(is_claim):   # unknown: a condition anywhere in the line makes it no claim; else only one in the same clause
    return [l for l in said if (want != "unknown" or not has(OPEN, l)) and any(is_claim(c) for c in re.split(r"[;:,.] | \(", l))]
is_old = lambda c: (has(r"feed|update\.json|\bmain\b", c) and not has(OPEN + r"|address|answer|no longer", c)
                    and has(r"still (serve|name|hold|ha[sv]|show|offer|carr)|(previous|old|earlier) (release|one|version|feed)", c))
is_main = lambda c: (has(r"\b(is|are|now|already|both|landed|arrived|stand)\b.*\b(on|in) main\b|\breached main\b|\bpush .*(went|gone|got) through"
                         r"|\bmain( \S+){0,3} (holds?|has|have|serves?|names?|carries|contains?|got)\b", c)
                     and not has(OPEN + "|" + NOT, c) and not is_old(c))
old, main = claims(is_old), claims(is_main)
act = [s for l in said for s in re.split(r"[;:.] ", l) if not has(NOT, s)
       and has(r"dispatch (the workflow|it|again)|next dispatch publishes|new dispatch|\bcommit \S*update\.json|content below", s)]
bad = []
if want != "old" and old: bad.append("says that main still has the previous release: " + old[0])
if want != "main" and main: bad.append("says that the release is on main: " + main[0])
if want == "main":
    if not has("feed", " ".join(main)) or not has(r"update\.json|both", " ".join(main)): bad.append("does not say that update.json and the feed are on main")
    if not has("address", " ".join(said)): bad.append("does not name the public address that is late")
    if not any(has(r"\blater\b|\bwait|\b(look|check|try|read|open)\b.* again|minutes|hour", l) for l in said): bad.append("does not say to look again later")
    if act: bad.append("advises a needless release or commit: " + act[0])
if want == "old":
    if not old: bad.append("does not say that main still has the previous release")
    if not has("dispatch", " ".join(act)) or not has("commit", " ".join(act)): bad.append("does not advise to commit update.json or to dispatch again")
    if '"versionCode": %s,' % vc not in end or '"zipUrl": ' not in end: bad.append("does not show the update.json to commit")
if want == "unknown":
    ask = [l for l in said if not has("unless it answers", l)]
    if not any(has(OPEN, l) and has(r"push|\bmain\b|feed", l) for l in ask): bad.append("does not say that it does not know what main has")
    if not any(has(r"\b(look|see|check|open|compare|read|git|if|when|once)\b.*(\bmain\b|update\.json|address)", l) for l in ask): bad.append("does not say how to see it")
if has(r"delete (the |this |that )?(published |public )?(release|tag)", end) and not has(r"(not|never|n't) delete", end): bad.append("tells to delete a good release")
sys.exit("; ".join(bad)) if bad else None
PY
}
# forge_beside <function> <case>...: the cases side by side; fails when one of them does, with what each printed
forge_beside() {
    _fn=$1; shift
    for _k in "$@"; do ( $_fn "$_k" && : > "$W/good-$_k" ) > "$W/said-$_k" 2>&1 & done
    wait
    cat "$W"/said-*; expect_eq "$(ls "$W" | grep -c '^good-')" $#
}
# forge_late <case>: a run whose release is public and whose log has to say what main has, after a failure of:
#   old, 503, hang   the push goes well, the public address of update.json stays at the old one, fails or is silent
#   seen             the reply of the push is lost, the next fetch finds the commit on main; the address stays old
#   last             four pushes are refused, the fifth lands and its reply is lost; the address stays old
#   lasthang         the same, the address never answers
#   under            as last, and another commit lands on top of it in the same moment
#   fetches          the first push lands, its reply is lost, and the four fetches after it fail; then git works again
#   dead, deadhang   the same, but nothing works again (502, or no answer at all); dead: the address still answers, the old one
#   cut              the push gets no answer and does not land, and nothing answers after it
# The first POST of a push with this much in it is git's probe of four bytes, the second one carries the commit.
# Sets _pushes: how many pushes the step sends.
forge_late() {
    _raw='^/owner/repo/raw/' _land='git-receive-pack$' _pushes=1
    _lost="public 1 1 reset POST $_land"
    _four="public 0 4 503 GET $PUSH
$_lost"
    _old="public 0 all old GET $_raw"
    _dead="public 1 all hang GET $FETCH
public 1 all hang GET /api/
public 0 all hang GET $_raw"
    case "$1" in
        old|503|hang) FAULTS="public 0 all $1 GET $_raw" ;;
        seen) FAULTS="$_lost
$_old" ;;
        last|under) _pushes=5 FAULTS="$_four
$_old" ;;
        lasthang) _pushes=5 FAULTS="$_four
public 0 all hang GET $_raw" ;;
        fetches) FAULTS="$_lost
public 1 4 502 GET $FETCH
$_old" ;;
        dead) FAULTS="$_lost
public 1 all 502 GET $FETCH
public 1 all 502 GET /api/
$_old" ;;
        deadhang) FAULTS="$_lost
$_dead" ;;
        cut) FAULTS="public 1 1 hang POST $_land
$_dead" ;;
    esac
    if [ "$1" = under ]; then
        mkdir -p "$W/$1/forge/owner/repo.git/hooks"
        cat > "$W/$1/forge/owner/repo.git/hooks/post-receive" <<EOF
#!/bin/sh
[ -e "$W/$1/forge-state/public" ] || exit 0
c=\$(git -c user.name=t -c user.email=t@example.invalid commit-tree -p main -m foreign 'main^{tree}') && git update-ref refs/heads/main "\$c"
EOF
        chmod 755 "$W/$1/forge/owner/repo.git/hooks/post-receive"
    fi
    forge_run "$1" || return 1
    # the situation is there: public, the run failed, and main has what the case says
    _want=$RVC; [ "$1" != cut ] || _want=""
    [ "$RR" != 0 ] && [ -e "$F/public" ] && [ "$(fvc)" = "$_want" ] && [ "$(ffeed)" = "$_want" ] \
        || { fail "($1) rc $RR, expected a failed run and '$_want' on main, there: $(fvc), feed $(ffeed): $(flog)"; return 1; }
    [ "$1" != under ] || expect_eq "$(fgit log -1 --format=%s main)" foreign
}

# F44: the release and its feed are on main, only the public address does not show it yet (it answers the old
# update.json, an error or nothing): the log says so and advises to look again later, not to release once more.
t_release_address_late_says_on_main() {
    forge_setup || return $?
    late() { forge_late "$1" && forge_says "$1" main; }
    forge_beside late old 503 hang seen
}
# F44: the push landed but the forge's reply to it was lost, and the step has no attempt left to find out on its way:
# the log says what main really has, also when another commit is already on top.
t_release_push_reply_lost_says_on_main() {
    forge_setup || return $?
    late() { forge_late "$1" && forge_says "$1" main; }
    forge_beside late last under fetches
}
# F44: no answer to the push and none to any read of main after it: nobody can know whether it landed (it did, or
# it did not). The log says that, and how to see it, and claims neither.
t_release_push_unknown_says_so() {
    forge_setup || return $?
    late() { forge_late "$1" && forge_says "$1" unknown; }
    forge_beside late dead deadhang cut
}
# F44, stays: the push was refused to the last, also with another commit on main in the same moment, or no push was
# ever sent because no fetch worked: main still has the previous release, and the log says so with today's advice.
t_release_push_refused_says_old() {
    forge_setup || return $?
    old() {
        _race="" FAULTS="public 0 all 503 GET $PUSH"
        case "$1" in
            moved) _race=foreign ;;
            nofetch) FAULTS="public 0 all 502 GET $FETCH" ;;
            silent) FAULTS="public 0 all hang GET $FETCH
public 0 all hang GET ^/owner/repo/raw/" ;;
        esac
        PUSH_RACE=$_race SEED_UPDATE_JSON="{\"version\": \"v0-ci1\", \"versionCode\": $((RVC - 1))}" forge_run "$1" || return 1
        [ "$RR" != 0 ] && [ -e "$F/public" ] || { fail "($1) rc $RR: $(flog)"; return 1; }
        expect_eq "$(fvc)" "$((RVC - 1))" || return 1
        [ "$1" != moved ] || expect_eq "$(fgit log -1 --format=%s main)" foreign || return 1
        forge_says "$1" old
    }
    forge_beside old refused moved nofetch silent
}
# F44: all five fetches of main after the publish fail, so no push is ever sent; then git works again. main still has the
# previous release and the log says so: the step's own HEAD being in main proves nothing, it is main's old commit
t_release_never_pushed_says_old() {
    forge_setup || return $?
    _o=$((RVC - 1))
    FAULTS="public 0 5 502 GET $FETCH" SEED_UPDATE_JSON="{\"version\": \"v0-ci1\", \"versionCode\": $_o}" forge_run never || return 1
    [ "$RR" != 0 ] && [ -e "$F/public" ] && [ "$(fvc)" = "$_o" ] && [ "$(grep -c "$FETCH 502 " "$F/http")" = 5 ] \
        || { fail "not reached: rc $RR, main $(fvc): $(flog)"; return 1; }
    forge_says never old
}
# F44, stays: finding out what main has only reads and takes a bounded time, also when nothing answers: the run
# fails, no write and no push is sent once more, main has one commit of the release, and the step ends within half
# of the job's timeout-minutes.
t_release_finding_out_only_reads() {
    forge_setup || return $?
    _tm=$(sed -n 's/^ *timeout-minutes: *\([0-9]*\).*/\1/p' "$REPO/.forgejo/workflows/module-release.yml")
    reads() {
        forge_late "$1" && forge_once "$1" || return 1
        expect_eq "$(grep -c "^GET .*$PUSH" "$F/http")" "$_pushes" || { fail "($1) pushes"; return 1; }
        _c=1; [ "$1" != cut ] || _c=0
        expect_eq "$(fgit log --format=%s main | grep -c '^update.json: ')" "$_c" || return 1
        [ "$(forge_seconds)" -le $((_tm * 30)) ] || fail "($1) $(forge_seconds) s of $((_tm * 60))"
    }
    forge_beside reads hang lasthang deadhang cut
}
# F44, stays: the other ends of a run say what they said: a failure before the publish, a publish nobody can
# confirm, a published release that could not be checked; and a run that goes well at the last read, after a lost
# publish reply, speaks of no failure.
t_release_other_ends_say_as_before() {
    forge_setup || return $?
    ends() {
        case "$1" in
            draft) FAULTS='any 0 1 503 POST /assets' ;;
            asked) FAULTS='any 0 all 503 PATCH /releases/
any 0 all 503 GET /api/.*/releases/[0-9]*$' ;;
            unchecked) FAULTS='public 0 all 503 GET /api/' ;;
            well) FAULTS='any 0 1 reset PATCH /releases/
public 0 4 old GET ^/owner/repo/raw/' ;;
        esac
        forge_run "$1" || return 1
        [ "$1" = well ] || [ "$RR" != 0 ] || { fail "($1) exit 0"; return 1; }
        o=$(cat "$RD/out.log")
        case "$1" in
            draft) expect_has "$o" 'failure before publish: deleting draft release 7' && expect_not "$o" 'vdlu-feed on main' && expect_not "$o" '"versionCode"' ;;
            asked) expect_has "$o" "failure: release 7 not deleted (draft state 'unreadable'): check it by hand" \
                && expect_has "$o" "release $RTAG may be public, the forge did not say" ;;
            unchecked) expect_has "$o" 'nothing wrong was seen in it, .forgejo/update.json on main still names the previous release' \
                && expect_has "$o" "and tag $RTAG is at $(fgit rev-parse main), commit .forgejo/update.json on main with the content below" \
                && expect_has "$o" 'the VDLU feed .forgejo/vdlu-feed on main still serves the previous release' && expect_has "$o" "\"versionCode\": $RVC," ;;
            well) forge_out well "$RVC" && expect_has "$o" 'the publish reply was lost, but release 7 is published: continuing' \
                && expect_not "$o" '==> failure' && expect_not "$o" '==> recovery' ;;
        esac || { fail "($1) see above"; return 1; }
    }
    forge_beside ends draft asked unchecked well
}

# forge_notes <text> [text of the release before it]: the forge's newest published release has these notes, byte for byte
forge_notes() {
    python3 -I - "$W/releases.json" "$@" <<'PY'
import json, sys
json.dump([{"id": i, "tag_name": "v0-ci%d" % i, "draft": False, "assets": {}, "target_commitish": "main", "body": b}
           for i, b in enumerate(reversed(sys.argv[2:]), 1)], open(sys.argv[1], "w"))
PY
}
# F17: notes edited on the forge's page come back with CR LF line ends (a browser sends a textarea so,
# https://html.spec.whatwg.org/multipage/form-elements.html#textarea-wrapping-transformation), with text the owner
# wrote before and after: the number is found, and the next release is one higher.
t_release_notes_edited() {
    forge_setup || return $?
    _num=$((RVC + 3)) _bad=0
    for _k in before-after first-line mixed; do
        case "$_k" in
            before-after) forge_notes "$(printf 'Fixes the start at boot.\r\n\r\nBuilt by module-release #3 from 0123456789ab (fork main).\r\nversionCode %s\r\nsha256 x\r\n\r\nThanks to all testers.\r\n' "$_num")" ;;
            first-line) forge_notes "$(printf 'versionCode %s\r\nsha256 x\r\n' "$_num")" ;;
            mixed) forge_notes "$(printf 'Added by hand.\r\nBuilt by module-release #3.\nversionCode %s\r\nsha256 x\nMore text.' "$_num")" ;;
        esac
        forge_run "n-$_k" || return 1
        forge_out "$_k" "$((_num + 1))" || _bad=1
    done
    return $_bad
}
# F17: notes that name two different numbers say nothing for sure: the run stops before anything is published,
# whichever comes first and whatever the line ends.
t_release_notes_two_numbers() {
    forge_setup || return $?
    _bad=0
    for _k in low-first high-first crlf; do
        case "$_k" in
            low-first) forge_notes "$(printf 'versionCode %s\nsha256 x\nversionCode %s\n' "$((RVC + 3))" "$((RVC + 9))")" ;;
            high-first) forge_notes "$(printf 'versionCode %s\nsha256 x\nversionCode %s\n' "$((RVC + 9))" "$((RVC + 3))")" ;;
            crlf) forge_notes "$(printf 'versionCode %s\r\nsha256 x\r\nversionCode %s\r\n' "$((RVC + 3))" "$((RVC + 9))")" ;;
        esac
        forge_run "t-$_k" || return 1
        forge_nothing "$_k" || _bad=1
    done
    return $_bad
}
# F17, stays: notes without a number stop the run before anything is published, also when they were edited, and
# also when the release before has one.
t_release_notes_no_number() {
    forge_setup || return $?
    _i=0
    for _line in '' 'versionCode' 'versionCode soon' 'see the changelog'; do
        _i=$((_i + 1))
        forge_notes "$(printf 'Edited.\r\n%s\r\nsha256 x\r\n' "$_line")" "versionCode $RVC"
        forge_run "z$_i" || return 1
        forge_nothing "[$_line]" || return 1
        grep '^ERROR' "$RD/out.log" | grep -q versionCode || { fail "[$_line] $(flog)"; return 1; }
    done
}
# F17, stays: the same number twice is one number, and one on the last line without a line end counts.
t_release_notes_same_number() {
    forge_setup || return $?
    forge_notes "$(printf 'versionCode %s\nsha256 x\nversionCode %s' "$((RVC + 3))" "$((RVC + 3))")"
    forge_run twice || return 1
    forge_out twice "$((RVC + 4))" || return 1
    forge_notes "$(printf 'Added by hand.\r\nversionCode %s' "$((RVC + 3))")"
    forge_run last || return 1
    forge_out last "$((RVC + 4))"
}
# F17, stays: the versionCode never goes down or repeats: the notes one below, at and one above the number of
# update.json on main, which is the one the build has too.
t_release_notes_number_limits() {
    forge_setup || return $?
    _m=$RVC
    for _k in -1 0 1; do
        forge_notes "$(printf 'Built by module-release #3.\nversionCode %s\nsha256 x' "$((_m + _k))")"
        SEED_UPDATE_JSON="{\"version\": \"v0-ci3\", \"versionCode\": $_m}" forge_run "m$_k" || return 1
        [ "$_k" = 1 ] && _w=$((_m + 2)) || _w=$((_m + 1))
        forge_out "notes at $_k" "$_w" || return 1
    done
}
# F17: only a line that is nothing but "versionCode N" names the number: with other text on the line the run stops before
# anything is published, and a sentence that names an older number beside the line is no second number.
t_release_notes_number_in_a_sentence() {
    forge_setup || return $?
    _num=$((RVC + 3)) _i=0 _bad=0
    for _line in "versionCode $_num (beta)" "Built with versionCode $_num"; do
        _i=$((_i + 1)); forge_notes "$(printf 'Edited.\r\n%s\r\nsha256 x\r\n' "$_line")"
        forge_run "s$_i" || return 1
        forge_nothing "[$_line]" || _bad=1
    done
    forge_notes "$(printf 'Repairs what versionCode %s broke.\r\nversionCode %s\r\nsha256 x\r\n' "$((_num - 1))" "$_num")"
    forge_run both || return 1
    forge_out "a line and a sentence" "$((_num + 1))" || _bad=1
    return $_bad
}

# forge_feed <dir> "<files>" "<delete[]>": a feed as main holds it, its manifest naming these paths
forge_feed() {
    rm -rf "$1"; mkdir -p "$1/.forgejo/vdlu-feed"
    python3 -I - "$1/.forgejo/vdlu-feed/manifest.json" "$2" "$3" <<'PY'
import json, sys
json.dump({"schema": 1, "module": "vddropbear", "version": 1, "files": [{"path": p, "sha256": "0" * 64, "size": 1, "mode": "0644", "enc": "raw", "class": "live"}
           for p in sys.argv[2].split()], "delete": sys.argv[3].split()}, open(sys.argv[1], "w"))
PY
}
forge_build() { BUILD_EDIT=$1 VDLU_TEST_KEY=test-2026 build_zip "$W/out"; }
# forge_kind <label> <path>: the run stopped before it published anything, and the error names the path and asks for another name
forge_kind() {
    forge_nothing "$1" || return 1
    grep -F "$2" "$RD/out.log" | grep -qi 'name' || fail "($1) no line names $2 and asks for another name: $(flog)"
}
# F18: main's feed has webroot/help as a file, the release has it as a folder (one or two levels down): it stops
# before anything is published. The folder under another name goes out with the versionCode the first try had.
t_release_file_to_folder_stops() {
    forge_setup || return $?
    _bad=0; forge_feed "$W/s" 'action.sh webroot/help' ''
    for _p in webroot/help webroot/help/en; do
        forge_build "mkdir -p $_p; echo page > $_p/index.html" || return 1
        SEED_DIR=$W/s forge_run "k-$(basename "$_p")" || return 1
        forge_kind "$_p/index.html" webroot/help || _bad=1
    done
    forge_build 'mkdir webroot/guide; echo page > webroot/guide/index.html' || return 1
    SEED_DIR=$W/s forge_run renamed || return 1
    forge_out renamed "$RVC" && expect_eq "$(fdelete)" '"webroot/help"' || _bad=1
    return $_bad
}
# F18: the other way round: webroot/help is a folder in main's feed and a file in the release.
t_release_folder_to_file_stops() {
    forge_setup || return $?
    _bad=0; forge_build 'echo help > webroot/help' || return 1
    for _p in webroot/help/index.html webroot/help/en/index.html; do
        forge_feed "$W/s" "action.sh $_p" ''
        SEED_DIR=$W/s forge_run "k-$(echo "$_p" | tr / -)" || return 1
        forge_kind "$_p" webroot/help || _bad=1
    done
    return $_bad
}
# F19: the path was deleted by an earlier release (delete[] of the feed) and comes back as the other kind: a phone
# would delete the new folder. The feed that counts is the one on main's tip, also when main moved after the dispatch.
t_release_deleted_path_other_kind_stops() {
    forge_setup || return $?
    _bad=0; forge_build 'mkdir webroot/help; echo page > webroot/help/index.html' || return 1
    forge_feed "$W/s" action.sh 'common/old.txt webroot/help'
    SEED_DIR=$W/s forge_run back-as-folder || return 1
    forge_kind back-as-folder webroot/help || _bad=1
    forge_feed "$W/s0" action.sh ''
    SEED_DIR=$W/s0 MAIN_AHEAD=$W/s forge_run tip || return 1
    forge_kind tip webroot/help || _bad=1
    forge_build 'echo help > webroot/help' || return 1
    forge_feed "$W/s" action.sh 'webroot/help/en/index.html'
    SEED_DIR=$W/s forge_run back-as-file || return 1
    forge_kind back-as-file webroot/help || _bad=1
    return $_bad
}
# F18, stays: names that only begin alike are no change of kind, whichever is the earlier one, in files and in delete[].
t_release_alike_names_go_out() {
    forge_setup || return $?
    forge_build 'echo help > webroot/help' || return 1
    forge_feed "$W/s" 'action.sh webroot/help.html webroot/helpers/x webroot/help-en/index.html' 'help/index.html webroot/hel/p webroot/help2/x'
    SEED_DIR=$W/s forge_run file || return 1
    forge_out file "$RVC" || return 1
    expect_eq "$(fdelete)" '"help/index.html","webroot/hel/p","webroot/help-en/index.html","webroot/help.html","webroot/help2/x","webroot/helpers/x"' || return 1
    forge_build 'echo page > webroot/help.html; mkdir webroot/helpers; echo x > webroot/helpers/x' || return 1
    forge_feed "$W/s" 'action.sh webroot/help' 'webroot/helper'
    SEED_DIR=$W/s forge_run folder || return 1
    forge_out folder "$RVC" || return 1
    expect_eq "$(fdelete)" '"webroot/help","webroot/helper"'
}
# F18 and F19, stay: a deleted file that comes back as a file leaves delete[]; a folder gains, loses or loses all of its
# files; the rest of delete[] is carried on; the first release without a feed goes out with an empty one.
t_release_delete_list_kept() {
    forge_setup || return $?
    forge_build 'echo back > common/back.txt; mkdir webroot/guide; echo new > webroot/guide/new.html; echo kept > webroot/guide/kept.html' || return 1
    forge_run first || return 1
    forge_out first "$RVC" || return 1
    expect_eq "$(fdelete)" '' || return 1
    forge_feed "$W/s" 'action.sh common/gone.txt extras/a extras/b/c webroot/guide/kept.html webroot/guide/old.html' \
        'common/back.txt common/long-gone.txt webroot/guide/older.html'
    SEED_DIR=$W/s forge_run next || return 1
    forge_out next "$RVC" || return 1
    expect_eq "$(fdelete)" '"common/gone.txt","common/long-gone.txt","extras/a","extras/b/c","webroot/guide/old.html","webroot/guide/older.html"'
}
# --- cases: the updater's part of the page with the real engine behind it (F24, F32, F34) ----------------------
# upd_setup: version 1 is installed and its last run ended in DONE; the feed has version 2 (a.txt and module.prop change,
# common/b.sh and gone.txt stay, new1.txt and new2.txt are new) behind https. Stand-ins: `ip` (Wi-Fi) and `curl`, which
# gives the feed's files and records each request in $W/curl.log. While $W/hold-manifest or $W/hold-blobs is there, that
# download goes on as on a dead slow line (a name in hold-blobs: only the file with that sha256); --max-time ends it with 28
# as in curl. While $W/kill-check is there, whoever asks for the manifest is killed, and the shell that started it too.
upd_setup() {
    vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -); vfeed "$W/v1" "$W/feed" 1
    veng run >/dev/null 2>&1; grep -q '"target":1,.*"state":"DONE"' "$VD/journal.json" || { fail "setup: version 1 not DONE"; return 1; }
    sed -i 's|"updated":"[^"]*"|"updated":"2026-01-01T00:00:00Z"|' "$VD/journal.json"    # that run was long ago
    rm -rf "$W/feed"; vdlu_tree "$W/v2" 2; echo n1 > "$W/v2/new1.txt"; echo n2 > "$W/v2/new2.txt"; vfeed "$W/v2" "$W/feed" 2
    sed -i 's|^source=.*|source=https://feed.example.com/f|' "$VD/config"
    printf '#!/bin/sh\necho "1.1.1.1 via 192.0.2.1 dev wlan0 src 192.0.2.5"\n' > "$STUB/ip"
    cat > "$STUB/curl" <<EOF
#!/bin/sh
m=0; while [ \$# -gt 1 ]; do case "\$1" in -o) o=\$2; shift ;; --max-time) m=\$2; shift ;; esac; shift; done
echo "\$1" >> "$W/curl.log"; i=0
case "\$1" in
*/manifest.json)
    if [ -e "$W/kill-check" ]; then
        p=\$(cat "$VD/lock.d/pid"); s=\$(cat "/proc/\$p/stat"); s=\${s##*) }; set -- \$s
        tr '\\0' ' ' < "/proc/\$2/cmdline" | grep -qF "$W" && kill -9 "\$2"
        kill -9 "\$p"; exit 1
    fi
    while [ -e "$W/hold-manifest" ]; do sleep 0.05; i=\$((i + 1)); [ "\$m" = 0 ] || [ \$i -lt \$((m * 20)) ] || exit 28; done ;;
*)  while [ -e "$W/hold-blobs" ]; do case "\$1" in *"\$(cat "$W/hold-blobs" 2>/dev/null)"*) sleep 0.05 ;; *) break ;; esac; done ;;
esac
cp "$W/feed/\${1#https://feed.example.com/f/}" "\$o" 2>/dev/null || exit 22
EOF
    chmod 755 "$STUB/ip" "$STUB/curl"
}
# upd_at <journal state> <n> <command>: the command runs once, right after the engine wrote that state for the nth time; the
# engine waits for its end. It makes $W/reached when the case may go on
upd_at() {
    cat > "$STUB/mv" <<EOF
#!/bin/sh
"$(PATH=${PATH#"$STUB:"}; command -v mv)" "\$@" || exit 1
for d; do :; done
[ "\$d" = "$VD/journal.json" ] && [ ! -e "$W/reached" ] && grep -q '"state":"$1"' "\$d" || exit 0
echo x >> "$W/writes"; [ "\$(wc -l < "$W/writes")" -ge $2 ] || exit 0
$3
exit 0
EOF
    chmod 755 "$STUB/mv"
}
# upd_die_at <journal state> <n>: there the engine is killed (signal 9): its lock and its journal stay
upd_die_at() { upd_at "$1" "$2" "p=\$(cat '$VD/lock.d/pid'); kill -9 \$p; : > '$W/reached'"; }
# upd_each <function> <name...>: the function once for each name, all at the same time, each in a folder of its own
upd_each() {
    _f=$1 _top=$W; shift; mkdir "$_top/each"
    for _k; do
        ( W=$_top/each/$_k STUB=$_top/each/$_k/stub; mkdir -p "$STUB"; PATH=$STUB:$PATH; export PATH
          "$_f" "$_k" > "$W/said" 2>&1 || : > "$W/bad" ) &
    done
    wait; _r=0
    for _k; do [ ! -e "$_top/each/$_k/bad" ] || { echo "    $_k:"; cat "$_top/each/$_k/said"; _r=1; }; done
    return $_r
}
# upd_page [ms between two polls] < case.js: the real vdlu.js on a small page, every command it issues in a real shell
# against the installed engine in $MD and $VD; prints what the case said
upd_page() {
    cat > "$W/page.js" <<'JS'
var cp = require('child_process'), fs = require('fs');
function plain(s) { return String(s).replace(/<[^>]*>/g, '').replace(/&gt;/g, '>').replace(/&lt;/g, '<').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&'); }
function el(tag) {
  var cls = new Set(), on = {}, own = '';
  var e = { tagName: String(tag || 'div').toUpperCase(), attrs: {}, children: [], parentNode: null, style: {}, hidden: false, value: '',
    classList: { add: function () { for (var c of arguments) cls.add(c); }, remove: function () { for (var c of arguments) cls.delete(c); },
      contains: function (c) { return cls.has(c); }, toggle: function (c, y) { (y === undefined ? !cls.has(c) : y) ? cls.add(c) : cls.delete(c); } },
    addEventListener: function (t, f) { (on[t] = on[t] || []).push(f); }, fire: function (t) { (on[t] || []).forEach(function (f) { f({ preventDefault: function () {} }); }); },
    setAttribute: function (k, v) { e.attrs[k] = String(v); }, removeAttribute: function (k) { delete e.attrs[k]; }, getAttribute: function (k) { return k in e.attrs ? e.attrs[k] : null; },
    appendChild: function (c) { c.parentNode = e; e.children.push(c); return c; }, removeChild: function (c) { e.children.splice(e.children.indexOf(c), 1); },
    insertBefore: function (c, b) { c.parentNode = e; var i = e.children.indexOf(b); e.children.splice(i < 0 ? e.children.length : i, 0, c); return c; },
    get firstChild() { return e.children[0] || null; }, get options() { return e.querySelectorAll('option'); },
    all: function () { return e.children.reduce(function (a, c) { return a.concat(c, c.all()); }, []); },
    querySelectorAll: function (q) { return e.all().filter(function (x) { return q.split(',').some(function (s) { return fits(x, s.trim()); }); }); },
    querySelector: function (q) { return e.querySelectorAll(q)[0] || null; },
    get text() { return e.hidden || e.tagName === 'BUTTON' ? '' : e.children.reduce(function (a, c) { return a + c.text; }, own); } };
  Object.defineProperty(e, 'className', { get: function () { return Array.from(cls).join(' '); }, set: function (v) { cls.clear(); String(v).split(/\s+/).forEach(function (c) { if (c) cls.add(c); }); } });
  Object.defineProperty(e, 'textContent', { get: function () { return own; }, set: function (v) { own = String(v); e.children = []; } });
  Object.defineProperty(e, 'innerHTML', { get: function () { return own; }, set: function (v) { own = ''; e.children = []; parse(e, String(v)); } });
  return e;
}
function parse(root, html) {
  var at = root, re = /<(\/?)([a-z]\w*)((?:\s+[\w-]+(?:="[^"]*")?)*)\s*\/?>|([^<]+)/gi, m;
  while ((m = re.exec(html))) {
    if (m[4]) { var s = el('#text'); s.textContent = plain(m[4]); at.appendChild(s); continue; }
    if (m[1]) { if (at !== root) at = at.parentNode; continue; }
    var c = el(m[2]); m[3].replace(/([\w-]+)(?:="([^"]*)")?/g, function (_, k, v) { v = plain(v || ''); c.attrs[k] = v;
      if (k === 'class') c.className = v; else if (k === 'hidden') c.hidden = true; else if (k === 'value' || k === 'id') c[k] = v; });
    at.appendChild(c); if (!/^(input|br|img)$/i.test(m[2])) at = c;
  }
}
function fits(x, sel) {
  var ps = sel.split(/\s+/), last = ps.pop();
  var ok = (last.match(/:not\([^)]*\)|\[[^\]]*\]|[.#]?[\w-]+/g) || []).every(function (p) {
    if (/^:not/.test(p)) return !fits(x, p.slice(5, -1));
    var a = /^\[([\w-]+)(?:=["']?([^"'\]]*)["']?)?\]$/.exec(p); if (a) return a[2] === undefined ? a[1] in x.attrs : x.attrs[a[1]] === a[2];
    return p[0] === '.' ? x.classList.contains(p.slice(1)) : p[0] === '#' ? x.id === p.slice(1) : x.tagName === p.toUpperCase(); });
  if (!ok || !ps.length) return ok;
  for (var u = x.parentNode; u; u = u.parentNode) if (fits(u, ps.join(' '))) return true;
  return false;
}
var body = el('body');
globalThis.window = globalThis;
globalThis.document = { createElement: el, body: body, documentElement: { lang: 'en' }, getElementById: function (i) { return body.all().filter(function (x) { return x.id === i; })[0] || null; } };
(0, eval)(fs.readFileSync(process.env.PAGE, 'utf8'));
// ASK: a case answers a command in the shell's place. POLLS: how often the page read the journal since it started the run
var MD = process.env.MD, VD = process.env.VD, W = process.env.W, POLL = Number(process.env.POLL), ASK = null, POLLS = 0, OUT = [];
function shell(cmd) { return new Promise(function (ok, no) { cp.execFile('sh', ['-c', cmd], function (e, out, err) { e ? no(err || 'rc=' + e.code) : ok(out); }); }); }
// the polls here are up to 50 times as fast as on a phone, the engine is not: a start answers when the engine has its lock
function start(cmd) { var p = lockPid(), j = rd(VD + '/journal.json');
  return shell(cmd).then(function (o) { return until(function () { return (lockPid() && lockPid() !== p) || rd(VD + '/journal.json') !== j; }, 5000).then(function () { return o; }); }); }
function exec(cmd) { if (/journal\.json/.test(cmd)) POLLS++; return (ASK && ASK(cmd)) || (/update\.sh' (run|resume) /.test(cmd) ? start(cmd) : shell(cmd)); }
function lockPid() { return rd(VD + '/lock.d/pid').trim(); }
function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
var now = Date.now;                       // the real clock: a case may stop the one of the page
async function until(f, ms) { for (var e = now() + (ms || 20000); now() < e; await wait(5)) if (f()) return true; return false; }
function shown() { var t = document.getElementById('vdlu-toast'); return t && !t.hidden ? t : null; }
function line() { var t = shown(); return t ? t.text.replace(/\s+/g, ' ').replace(/^.*?VD Dropbear( → v\d+)?/, '').trim() : ''; }   // the message without its title
function button(re) { var t = shown(); return (t && t.querySelectorAll('button').filter(function (b) { return re.test(b.textContent); })[0]) || null; }
function press(re) { var b = button(re); if (b) b.fire('click'); return !!b; }
function there(f) { return fs.existsSync(f); }
function rd(f) { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } }
function journal() { try { return JSON.parse(rd(VD + '/journal.json')); } catch (e) { return {}; } }
function hold(what, only) { fs.writeFileSync(W + '/hold-' + what, only || ''); }
function go(what) { fs.rmSync(W + '/hold-' + what, { force: true }); }
function sha(f) { return JSON.parse(rd(W + '/feed/manifest.json')).files.filter(function (x) { return x.path === f; })[0].sha256; }
function inPlace(f) { return rd(MD + '/' + f) === rd(W + '/v2/' + f) && rd(W + '/v1/' + f) !== rd(W + '/v2/' + f); }   // the update has put this file in place
function sw(p, k) { return p.querySelector('[data-cfg=' + k + ']'); }
function state(s) { var c = s.classList.contains('on'), a = s.getAttribute('aria-checked') === 'true'; return c === a ? (c ? 'on' : 'off') : 'on and off'; }
function say(s) { OUT.push(s); }
function end() { process.stdout.write(OUT.concat('').join('\n'), function () { process.exit(0); }); }
function bye(s) { say(s); end(); }
process.on('unhandledRejection', function (e) { bye('script error: ' + (e && e.stack || e)); });
process.on('uncaughtException', function (e) { bye('script error: ' + (e && e.stack || e)); });
setTimeout(function () { bye('no end, the page shows: ' + line()); }, 45000).unref();
VDLU.init({ moduleDir: MD, vdluDir: VD, modid: 'vddropbear', module: 'VD Dropbear', pollMs: POLL, exec: exec, toast: function () {} });
JS
    cat >> "$W/page.js"
    PAGE=$REPO/module/webroot/vdlu.js MD=$MD VD=$VD W=$W POLL=${1:-20} node "$W/page.js" 2>&1
}

# F24: Cancel while files are being downloaded: nothing of the update is in place, so 0 of 6 are applied
t_vdlu_page_cancel_in_download() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page <<'JS'
(async function () {
  hold('blobs', sha('new1.txt')); VDLU.startUpdate(); await until(function () { return /new1/.test(line()); });
  press(/^Cancel$/); await until(function () { return /^Cancelling/.test(line()); }); go('blobs');
  await until(function () { return /^Cancelled/.test(line()); });
  say(Object.keys({ 'a.txt': 1, 'module.prop': 1, 'new1.txt': 1, 'new2.txt': 1 }).filter(inPlace).length + ' in place'); bye((/^Cancelled\D*(\d+\/\d+)/.exec(line()) || [0, line()])[1]);
})();
JS
)" "0 in place
0/6"
}
# F24: Cancel while files are being put in place: only those that are there count, not the one that waits for the reboot
# (staged), the unchanged ones and the downloaded ones
t_vdlu_page_cancel_in_apply() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    mkdir -p "$W/v2/app/zygisk"; echo so > "$W/v2/app/zygisk/x.so"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
    : > "$W/hold-apply"; upd_at APPLYING 4 ": > '$W/reached'; while [ -e '$W/hold-apply' ]; do sleep 0.05; done"    # nothing, a.txt, x.so, module.prop
    expect_eq "$(upd_page <<'JS'
(async function () {
  VDLU.startUpdate(); await until(function () { return there(W + '/reached') && /^Applying.*module/.test(line()); });
  press(/^Cancel$/); await until(function () { return there(VD + '/cancel'); }); go('apply');
  await until(function () { return /^Cancelled/.test(line()); });
  say(['a.txt', 'app/zygisk/x.so', 'module.prop', 'new1.txt', 'new2.txt'].filter(inPlace).join(' ')); say(there(VD + '/staged/app/zygisk/x.so.vdlu-new') ? 'one waits' : 'none waits');
  bye((/^Cancelled\D*(\d+\/\d+)/.exec(line()) || [0, line()])[1]);
})();
JS
)" "a.txt module.prop
one waits
2/7"
}
# F24: only the number after a cancel says how many files are in place: the bar stays where the download was. And the
# message follows a change of the language, as every other one does
t_vdlu_page_cancelled_bar_and_language() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page <<'JS'
(async function () {
  hold('blobs', sha('new1.txt')); VDLU.startUpdate(); await until(function () { return /new1/.test(line()); });
  press(/^Cancel$/); await until(function () { return there(VD + '/cancel'); }); go('blobs');
  if (!await until(function () { return /^Cancelled/.test(line()); })) return bye('not cancelled: ' + line());
  var j = journal(), want = Math.round(j.done / j.total * 100) + '%', w = shown().querySelector('.vdlu-bar i').style.width;
  say(w === want ? 'the bar stays' : 'the bar: ' + w + ', the journal: ' + want);
  (0, eval)(rd(process.env.PAGE.replace(/vdlu\.js$/, 'vdlu-i18n/de.js'))); var d = VDLU_I18N_DE;
  VDLU.applyI18n(d); await wait(100);
  bye(d.cancelled && line().indexOf(d.cancelled) === 0 && line().indexOf(d.applied) > 0 && line().indexOf(d.resumable) > 0 ? 'in German' : line());
})();
JS
)" "the bar stays
in German"
}
# F24: a cancelled journal without its list of files, or with one that cannot be read: how many are in place is not known, so
# no number is given for it; the message and "Resume" are there all the same
upd_no_items() {
    upd_setup || return 1
    case $1 in missing) _i=undefined ;; null) _i=null ;; text) _i='"x"' ;; object) _i='{}' ;; entries) _i='[null,5,{}]' ;; esac
    expect_eq "$({ echo "var ITEMS = $_i, LAX = $([ $1 = entries ] && echo true || echo false);"; cat <<'JS'
(async function () {
  hold('blobs', sha('new1.txt')); VDLU.startUpdate(); await until(function () { return /new1/.test(line()); });
  ASK = function (cmd) { return /journal\.json/.test(cmd) && shell(cmd).then(function (o) {
    try { var j = JSON.parse(o); } catch (e) { return o; }
    j.items = ITEMS; return j.cancelled ? JSON.stringify(j) : o; }); };
  press(/^Cancel$/); await until(function () { return there(VD + '/cancel'); }); go('blobs');
  await until(function () { return /^Cancelled/.test(line()); }, 5000);
  bye(/^Cancelled/.test(line()) && button(/^Resume$/) && (LAX || !/\d\s*\//.test(line())) ? 'good' : line());
})();
JS
    } | upd_page)" good
}
t_vdlu_page_cancel_without_items() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_no_items missing null text object entries
}
# F24, stays: the numbers and the bar while it runs count what is downloaded or unchanged, "?" until the total is known
t_vdlu_page_progress_numbers() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page <<'JS'
(async function () {
  function show() { say(line() + ' ' + shown().querySelector('.vdlu-bar i').style.width); }
  hold('manifest'); hold('blobs', sha('a.txt')); VDLU.startUpdate();
  await until(function () { return /^Analyzing/.test(line()); }); show(); go('manifest');
  await until(function () { return /a\.txt/.test(line()); }); show(); hold('blobs', sha('new1.txt'));
  await until(function () { return /new1/.test(line()); }); show(); go('blobs');
  await until(function () { return button(/^OK$/i); }); bye(line());
})();
JS
)" "Analyzing 0/? 0%
Downloading 2/6 · a.txt 33%
Downloading 4/6 · new1.txt · 32 B 67%
v2 applied · all verified"
}
# F24, stays: Resume after a cancel goes on where it was, on the same page and on one opened later: no finished file is downloaded twice
upd_resume() {
    upd_setup || return 1
    _js='(async function () {
      hold("blobs", sha("new1.txt")); VDLU.startUpdate(); await until(function () { return /new1/.test(line()); });
      press(/^Cancel$/); await until(function () { return there(VD + "/cancel"); }); go("blobs");
      await until(function () { return /^Cancelled/.test(line()); });'
    _go='press(/^Resume$/); await until(function () { return button(/^OK$/i); }); bye(line() + (inPlace("a.txt") && inPlace("new2.txt") ? "" : ", files missing")); })();'
    if [ "$1" = same ]; then out=$(echo "$_js $_go" | upd_page)
    else
        echo "$_js end(); })();" | upd_page || return 1
        out=$(echo "(async function () { await VDLU.onWebUIOpen(); $_go" | upd_page)
    fi
    expect_eq "$out" "v2 applied · all verified" || return 1
    # the file that Cancel met on its way may be asked for a second time, no other one
    expect_eq "$(grep /blobs/ "$W/curl.log" | sort -u | grep -c .) $(grep /blobs/ "$W/curl.log" | sort | uniq -d | grep -v "$(sha256sum < "$W/v2/new1.txt" | cut -d' ' -f1)")" "4 "
}
t_vdlu_page_resume_after_cancel() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_resume same later
}

# F32: the updater is killed while it compares, and the check that is to say what is true now hangs on a dead line: after 100
# polls the page has long said that the run failed and offers to go on. Closed by the user, that message stays closed when
# the check answers after all.
t_vdlu_page_killed_check_hangs() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_die_at DIFFING 1
    expect_eq "$(upd_page 100 <<'JS'
(async function () {
  hold('manifest'); VDLU.startUpdate(); await until(function () { return there(W + '/reached'); });
  if (!await until(function () { return button(/^(Resume|Retry)$/); }, 12000)) return bye('after 100 polls: ' + line());
  say(/^(Error|Offline|No response)/.test(line()) ? 'an error' : line());
  await until(function () { return there(W + '/curl.log'); }, 10000);
  press(/^Close$/); go('manifest'); await until(function () { return !there(VD + '/lock.d'); }); await wait(1500);
  bye(line() || 'closed');
})();
JS
)" "an error
closed"
}
# F32: the same, and the check is killed as well (the phone is short of memory): it never answers. Going on from there works
t_vdlu_page_killed_check_killed() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_die_at DIFFING 1; : > "$W/kill-check"
    expect_eq "$(upd_page 100 <<'JS'
(async function () {
  VDLU.startUpdate(); await until(function () { return there(W + '/reached'); });
  if (!await until(function () { return button(/^(Resume|Retry)$/); }, 12000)) return bye('after 100 polls: ' + line());
  await until(function () { return /manifest/.test(rd(W + '/curl.log')); }, 3000); await wait(300);
  fs.unlinkSync(W + '/kill-check'); press(/^(Resume|Retry)$/); await until(function () { return button(/^OK$/i); }); bye(line());
})();
JS
)" "v2 applied · all verified"
}
# F32: a long wait, and the update ends properly in the moment in which the page asks whether it is still alive: it is
# shown as applied, not as an error and not as "nothing new"
upd_ended() {
    upd_setup || return 1
    expect_eq "$({ echo "var WHAT = '$1';"; cat <<'JS'
(async function () {
  hold(WHAT); VDLU.startUpdate(); await until(function () { return (WHAT === 'blobs' ? /^Downloading/ : /^Analyzing/).test(line()); });
  var met = false;
  ASK = function (cmd) { if (met || !/lock\.d/.test(cmd)) return null;
    var t = now(); met = true; Date.now = function () { return t; }; go(WHAT);      // for the page it is one moment
    return until(function () { return journal().state === 'DONE' && !there(VD + '/lock.d'); }).then(function () { setTimeout(function () { Date.now = now; }, 500); return shell(cmd); }); };
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line());
})();
JS
    } | upd_page)" "v2 applied · all verified"
}
t_vdlu_page_ended_same_moment() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_ended blobs manifest
}
# F32: the same with a file that waits for the reboot: that end is shown, not an error
t_vdlu_page_ended_for_reboot_same_moment() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    mkdir -p "$W/v2/app/zygisk"; echo so > "$W/v2/app/zygisk/x.so"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2
    expect_eq "$(upd_page <<'JS'
Object.defineProperty(globalThis, 'localStorage', { value: { getItem: function () { return null; }, setItem: function () {} } });    // the page asks it here, node warns
(async function () {
  hold('blobs'); VDLU.startUpdate(); await until(function () { return /^Downloading/.test(line()); });
  var met = false;
  ASK = function (cmd) { if (met || !/lock\.d/.test(cmd)) return null;
    var t = now(); met = true; Date.now = function () { return t; }; go('blobs');      // for the page it is one moment
    return until(function () { return journal().state === 'PENDING_REBOOT' && !there(VD + '/lock.d'); }).then(function () { setTimeout(function () { Date.now = now; }, 500); return shell(cmd); }); };
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); say(journal().state);
  bye(/^v2 applied \(live\)/.test(line()) ? 'applied' : line());
})();
JS
)" "PENDING_REBOOT
applied"
}
# F32: the updater is killed right after it removed its journal (a stale plan dropped), its lock stays, and the check that
# is to say what is true now hangs: an error after at most 100 polls, no endless wait
t_vdlu_page_journal_gone_check_hangs() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page 100 <<'JS'
(async function () {
  hold('blobs'); VDLU.startUpdate(); if (!await until(function () { return /^Downloading/.test(line()); })) return bye('no download');
  hold('manifest'); process.kill(Number(lockPid()), 'SIGKILL'); fs.unlinkSync(VD + '/journal.json');
  bye(await until(function () { return button(/^(Resume|Retry)$/); }, 12000) ? 'an error' : 'after 100 polls: ' + line());
})();
JS
)" "an error"
}
# F32, stays: killed in any state its journal can have, with the lock left behind, also after "Cancel": an error with "Resume"
# after about 20 polls, not much earlier (while comparing: what a new check says, after about 5), and going on finishes the update
upd_killed() {
    upd_setup || return 1
    case $1 in FETCHING|APPLYING) upd_die_at "$1" 3 ;; cancel) upd_die_at FETCHING 2 ;; *) upd_die_at "$1" 1 ;; esac
    expect_eq "$({ echo "var AT = '$1', MIN = $([ $1 = DIFFING ] && echo 0 || echo 12), MAX = $([ $1 = DIFFING ] && echo 30 || echo 60);"; cat <<'JS'
(async function () {
  VDLU.startUpdate(); await until(function () { return there(W + '/reached'); }); var n = POLLS;
  if (AT === 'cancel') press(/^Cancel$/);
  await until(function () { return button(/^(Resume|Retry)$/); }); n = POLLS - n;
  say(line().split(' ')[0] + ' ' + (button(/^Resume$/) || AT === 'DIFFING' ? 'to go on' : 'no Resume') + (n < MIN || n > MAX ? ' after ' + n + ' polls' : ''));
  if (AT === 'DIFFING') await until(function () { return there(W + '/curl.log') && !there(VD + '/lock.d'); }, 10000);    // the new check has ended
  press(/^(Resume|Retry)$/); await until(function () { return button(/^OK$/i); }); bye(line());
})();
JS
    } | upd_page)" "Error to go on
v2 applied · all verified"
}
t_vdlu_page_killed_any_state() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_killed DIFFING PLANNED FETCHING FETCHED APPLYING APPLIED_LIVE cancel
}
# F32, stays: a run that works is never called dead: one long file, a long comparison, a lock without its pid yet, a phone on
# which every command is slow, a question for the lock that fails. It ends as applied
upd_slow() {
    upd_setup || return 1
    expect_eq "$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  var what = AT === 'comparing' ? 'manifest' : 'blobs', asked = 0;
  if (AT === 'phone') ASK = function (cmd) { return wait(150).then(function () { return shell(cmd); }); };
  hold(what); VDLU.startUpdate(); await until(function () { return /^(Downloading|Analyzing)/.test(line()) && there(W + '/curl.log') && (what === 'manifest' || /blobs/.test(rd(W + '/curl.log'))); });
  if (AT === 'no-pid') ['pid', 'boot', 'start'].forEach(function (f) { fs.rmSync(VD + '/lock.d/' + f, { force: true }); });
  if (AT === 'question') ASK = function (cmd) { return /lock\.d/.test(cmd) && ++asked < 3 ? Promise.reject('rc=1') : null; };
  var n = POLLS; await until(function () { return POLLS - n > (AT === 'phone' ? 35 : 70) || button(/^(OK|Resume|Retry|Close)$/i); });
  say(/^(Downloading|Analyzing)/.test(line()) && button(/^Cancel$/) ? 'works' : line()); go(what);
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line());
})();
JS
    } | upd_page)" "works
v2 applied · all verified"
}
t_vdlu_page_slow_run_not_dead() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_slow file comparing no-pid phone question
}
# F32, stays: the lock left behind names a pid that lives again: it is another process (it started at another time), or
# the lock is from before a reboot. And: the first answer about the lock fails or never comes, the next one counts
upd_gone() {
    upd_setup || return 1; upd_die_at FETCHING 2
    sleep 60 & _o=$!
    _t=$(cat "/proc/$_o/stat"); _t=${_t##*) }; set -- "$1" $_t; _t=${21}
    expect_eq "$({ echo "var AT = '$1', OTHER = '$_o', SINCE = '$_t';"; cat <<'JS'
(async function () {
  var asked = 0; VDLU.startUpdate(); await until(function () { return there(W + '/reached') && /^Downloading/.test(line()); });
  if (AT === 'other' || AT === 'reboot') fs.writeFileSync(VD + '/lock.d/pid', OTHER + '\n');
  if (AT === 'reboot') { fs.writeFileSync(VD + '/lock.d/start', SINCE + '\n'); fs.writeFileSync(VD + '/lock.d/boot', '00000000-0000-0000-0000-000000000000\n'); }
  if (AT === 'fails') ASK = function (cmd) { return /lock\.d/.test(cmd) && !asked++ ? Promise.reject('rc=1') : null; };
  if (AT === 'lost') ASK = function (cmd) { return /lock\.d/.test(cmd) && !asked++ ? new Promise(function () {}) : null; };
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line().split(' ')[0] + (button(/^Resume$/) ? ', Resume' : ''));
})();
JS
    } | upd_page)" "Error, Resume"; _x=$?
    kill "$_o" 2>/dev/null; return $_x
}
t_vdlu_page_gone_pid_lives_again() {
    node -e "" >/dev/null 2>&1 || return 77
    [ -r /proc/sys/kernel/random/boot_id ] || return 77
    upd_each upd_gone other reboot fails lost
}
# F32, stays: killed while comparing and the check with it; the user starts the update again. When the page gives up on that old
# check (180 polls), the update that is running now is not touched
t_vdlu_page_new_run_not_touched() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_die_at DIFFING 1; : > "$W/kill-check"
    expect_eq "$(upd_page <<'JS'
(async function () {
  VDLU.startUpdate(); await until(function () { return button(/^(Resume|Retry)$/); });
  await until(function () { return /manifest/.test(rd(W + '/curl.log')); }, 3000); await wait(300);
  fs.unlinkSync(W + '/kill-check'); hold('blobs'); press(/^(Resume|Retry)$/); await until(function () { return /^Downloading/.test(line()); });
  var n = POLLS; await until(function () { return POLLS - n > 250 || !/^Downloading/.test(line()); });
  say(line().split(' ')[0]); go('blobs'); await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line());
})();
JS
)" "Downloading
v2 applied · all verified"
}
# F32: the same, and the new update has ended well when the page gives up on the old check: "applied" stays
t_vdlu_page_new_verdict_stays() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_die_at DIFFING 1; : > "$W/kill-check"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var asked = now(); ASK = function (cmd) { if (/^cat .*check\.json/.test(cmd)) asked = now(); return null; };
  VDLU.startUpdate(); if (!await until(function () { return button(/^(Resume|Retry)$/); })) return bye('no error: ' + line());
  await until(function () { return /manifest/.test(rd(W + '/curl.log')); }, 3000); await wait(300);
  fs.unlinkSync(W + '/kill-check'); press(/^(Resume|Retry)$/);
  await until(function () { return /^v2 applied/.test(line()); }); say(line());
  await until(function () { return now() - asked > 1000; }, 25000); await wait(200); bye(line());      // the old check is asked for no more
})();
JS
)" "v2 applied · all verified
v2 applied · all verified"
}

# F32: the check that is to say what is true now is only slow: a loaded phone takes 90 polls for it (vdlu.js, pollCheckFile).
# Until it has answered the page shows no error and offers nothing, then the answer. killed: the updater was killed while it
# compared. followed: the page is opened beside an update started in an earlier page, by an updater before 13: that one drops
# its journal when it finds nothing new. (A run of the boot that finds nothing is passed over: t_vdlu_page_opened_idle_boot_diffing)
upd_slow_check() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1
    [ "$1" = followed ] || upd_die_at DIFFING 1
    expect_eq "$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  var asked = 0; ASK = function (cmd) { if (/update\.sh\S* check /.test(cmd)) { asked = now(); hold('manifest'); } return null; };
  if (AT === 'followed') {
    hold('manifest'); shell("VDLU_DIR='" + VD + "' MODULE_DIR='" + MD + "' MODID=vddropbear sh '" + MD + "/vdlu/update.sh' run >/dev/null 2>&1 &");
    await until(function () { return there(W + '/curl.log'); }); VDLU.onWebUIOpen();
    if (!await until(function () { return /^Analyzing/.test(line()); })) return bye('the run is not followed: ' + line());
    process.kill(Number(rd(VD + '/lock.d/pid')), 'SIGKILL'); fs.unlinkSync(VD + '/journal.json'); go('manifest');
  } else VDLU.startUpdate();
  if (!await until(function () { return asked; })) return bye('no check: ' + line());
  if (await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }, 75 * POLL)) return bye('after ' + Math.round((now() - asked) / POLL) + ' polls, the check still runs: ' + line());
  go('manifest'); await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line());
})();
JS
    } | upd_page 100)" "Up to date · nothing new"
}
t_vdlu_page_slow_check_waited() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_slow_check killed followed
}
# F32, stays: a check that hangs, or that is killed as well, does not keep the page waiting for good: an error with "Retry" or
# "Resume" before the page has asked 250 times for the answer (a check that lives takes up to 90 polls)
upd_dead_check() {
    upd_setup || return 1; upd_die_at DIFFING 1; : > "$W/$1"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var asked = 0; ASK = function (cmd) { if (/^cat .*check\.json/.test(cmd)) asked++; return null; };
  VDLU.startUpdate(); if (!await until(function () { return /manifest/.test(rd(W + '/curl.log')); })) return bye('no check: ' + line());
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i) || asked > 250; }, 23000);
  bye(/^(Error|Offline|No response)/.test(line()) && button(/^(Resume|Retry)$/) ? 'an error' : 'asked ' + asked + ' times: ' + line());
})();
JS
)" "an error"
}
t_vdlu_page_dead_check_ends() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_dead_check hold-manifest kill-check
}
# F32: "Retry" does what it says. slow: the check takes long and then says that there is an update; "Retry" is pressed as soon as
# the page offers it. hung: the same after the page gave that check up; the check ends a little later. In both the
# update is installed, whether the page offers "Retry" while the check holds the updater's lock or only after it
upd_retry() {
    upd_setup || return 1; upd_die_at DIFFING 1
    expect_eq "$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  hold('manifest'); VDLU.startUpdate(); if (!await until(function () { return there(W + '/reached') && /manifest/.test(rd(W + '/curl.log')); })) return bye('no check: ' + line());
  var ended = await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }, AT === 'slow' ? 75 * POLL : 22000);
  if (AT === 'hung' && !ended) return bye('no error: ' + line());
  var n = POLLS, pressed = press(/^(Resume|Retry)$/), held = there(VD + '/lock.d');
  if (pressed) await until(function () { return POLLS - n > 10; }, 2000);
  go('manifest');
  if (!pressed) { await until(function () { return button(/^(Resume|Retry)$/); }); held = false; if (!press(/^(Resume|Retry)$/)) return bye('no Retry: ' + line()); }
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); });
  bye(line() + (inPlace('a.txt') ? '' : ', not installed, Retry was pressed ' + (held ? 'while the check ran' : 'after the check')));
})();
JS
    } | upd_page $2)" "v2 applied · all verified"
}
t_vdlu_page_retry_slow_check() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_retry slow 100
}
t_vdlu_page_retry_hung_check() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_retry hung 20
}
# F32: a phone on which each command of the page takes 5.5 polls (5 to 7 s): the page gives a poll up after 15, so two commands fit
# into one and three do not. A killed update ends in the error there too, before 300 polls (about 150 are needed)
UPD_LAZY="ASK = function (cmd) { return Promise.all([/update\\.sh' (run|resume) /.test(cmd) ? start(cmd) : shell(cmd), wait(5.5 * POLL)]).then(function (r) { return r[0]; }); };"
upd_lazy_killed() {
    upd_setup || return 1
    case $1 in FETCHING) upd_die_at "$1" 2 ;; *) upd_die_at "$1" 1 ;; esac
    expect_eq "$({ printf '%s\n' "$UPD_LAZY"; cat <<'JS'
(async function () {
  VDLU.startUpdate(); if (!await until(function () { return there(W + '/reached'); })) return bye('not killed');
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }, 300 * POLL);
  bye(button(/^(Resume|Retry)$/) ? line().split(' ')[0] + ' to go on' : 'after 300 polls: ' + line());
})();
JS
    } | upd_page 80)" "Error to go on"
}
t_vdlu_page_killed_slow_phone() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_lazy_killed FETCHING DIFFING
}
# F32, stays: on that phone the update ends properly in the moment in which the page asks whether it is still alive: applied
t_vdlu_page_ended_slow_phone() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$({ printf '%s\n' "$UPD_LAZY"; cat <<'JS'
(async function () {
  var lazy = ASK, met = false; hold('blobs'); VDLU.startUpdate(); await until(function () { return /^Downloading/.test(line()); });
  ASK = function (cmd) { if (met || !/lock\.d/.test(cmd)) return lazy(cmd);
    met = true; go('blobs'); return until(function () { return journal().state === 'DONE' && !there(VD + '/lock.d'); }).then(function () { return lazy(cmd); }); };
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }, 30000); say(met ? 'asked' : 'never asked'); bye(line());
})();
JS
    } | upd_page 80)" "asked
v2 applied · all verified"
}
# "Check", then "Update now" before the updater of that check has its lock (a loaded phone): the wait before the start finds
# no lock twice, yet the check lives and its answer is shown, not "Check failed".
t_vdlu_page_check_slow_to_lock() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    cat > "$STUB/getprop" <<EOT
#!/bin/sh
case "\$(tr '\\0' ' ' < /proc/\$PPID/cmdline)" in *update.sh*check*) : > "$W/started"; sleep 0.6 ;; *update.sh*run*) sleep 0.6 ;; esac
echo x86_64
EOT
    expect_eq "$(upd_page 100 <<'JS'
(async function () {
  var p = el(); body.appendChild(p); await VDLU.mountUpdatesPanel(p); var box = p.querySelector('[data-a=result]');
  p.querySelector('[data-a=check]').fire('click'); if (!await until(function () { return there(W + '/started'); }) || there(VD + '/lock.d')) return bye('setup: no check, or it has its lock already');
  p.querySelector('[data-a=run]').fire('click');
  await until(function () { return box.text && !/Searching/.test(box.text); }, 15000); bye(box.text.trim().replace(/v1.*/, ''));
})();
JS
)" "Update available"
}

# The updater was killed while it compared and a slow check is asked for the reason. No run is left that could stop:
# Cancel ends the wait, and does not say "Cancelling" until the check answers.
t_vdlu_page_cancel_while_reason_asked() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_die_at DIFFING 1
    expect_eq "$(upd_page 100 <<'JS'
(async function () {
  hold('manifest'); VDLU.startUpdate(); if (!await until(function () { return there(W + '/reached') && /manifest/.test(rd(W + '/curl.log')); })) return bye('setup: no check');
  if (!press(/^Cancel$/)) return bye('setup: no Cancel');
  var ended = await until(function () { return button(/^(Resume|Retry)$/i); }, 30 * POLL); say(ended ? 'ended' : 'still there: ' + line());
  go('manifest'); bye(there(VD + '/cancel') ? 'a cancel request left for the next run' : 'nothing left');
})();
JS
)" "ended
nothing left"
}

# "Update now" waits for the page's own check, then every command fails at once (root is gone): "Starting" has an end.
t_vdlu_page_wait_ends_without_bridge() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page 30 <<'JS'
(async function () {
  var p = el(); body.appendChild(p); await VDLU.mountUpdatesPanel(p); hold('manifest');
  p.querySelector('[data-a=check]').fire('click'); if (!await until(function () { return there(W + '/curl.log'); })) return bye('setup: no check'); await wait(200);
  p.querySelector('[data-a=run]').fire('click'); await wait(500); if (!/^Starting/.test(line())) return bye('setup: ' + line());
  ASK = function () { return Promise.reject('rc=1'); };
  var ended = await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }, 400 * POLL); go('manifest'); bye(ended ? 'ended' : 'still there: ' + line());
})();
JS
)" "ended"
}

# F32, stays: while a run works, a poll is one command; the question for the lock comes with every 20th at most
t_vdlu_page_one_command_per_poll() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_page 50 <<'JS'
(async function () {
  var n = 0; hold('blobs'); VDLU.startUpdate(); await until(function () { return /^Downloading/.test(line()); });
  ASK = function () { n++; return null; }; var t = now(), r = POLLS;
  await until(function () { return POLLS - r >= 60 || !/^Downloading/.test(line()); }); var most = Math.ceil((now() - t) / POLL * 1.05) + 4;
  say(line().split(' ')[0] + ', ' + (n <= most ? 'one each' : n + ' commands, ' + most + ' at most')); ASK = null; go('blobs');
  await until(function () { return button(/^(OK|Resume|Retry|Close)$/i); }); bye(line());
})();
JS
)" "Downloading, one each
v2 applied · all verified"
}

# F34. boot_setup: the module with its real service.sh and the real updater, no server, a feed that is behind the installed
# version. boot_asks: does a boot with this config look for an update (on), or not (off)? The boot has ended when it
# answers: descriptor 9 stays open until its last process is gone.
boot_setup() {
    upd_setup || return 1
    mv "$MD/vdlu" "$MOD/vdlu"; mkdir -p "$DATA"; mv "$VD" "$DATA/vdlu"; MD=$MOD VD=$DATA/vdlu; cfg ENABLED=0
    printf '%s\n' profile=hardened source=https://feed.example.com/f channel=stable key_id=test-2026 pubkey_dir=keyring \
        net_policy=any boot_retry_minutes=0 > "$W/base"
}
boot_asks() {
    rm -f "$W/curl.log" "$VD/journal.json"
    : "$( { sh "$MOD/service.sh" 9>&1 >/dev/null 2>&1 </dev/null; } )"
    if grep -q '/manifest.json$' "$W/curl.log" 2>/dev/null; then echo on; else echo off; fi
}
# boot_switch < lines: for each line (a printf format, "-" = nothing) a config with it: the switch "On reboot" shows what the boot
# does, and showing it leaves the config as it is. SEEN = the boot's answers
boot_switch() {
    _n=10; SEEN=""; mkdir -p "$W/c"
    while IFS= read -r _l; do
        _n=$((_n + 1)); [ "$_l" != - ] || _l=""
        printf '%s' "$_l" > "$W/c/$_n.line"; { cat "$W/base"; printf "$_l${_l:+\n}"; } > "$W/c/$_n.cfg"
        cp "$W/c/$_n.cfg" "$VD/config"; _b=$(boot_asks); echo "$_b" > "$W/c/$_n.boot"; SEEN="$SEEN$_b "
    done
    out=$(upd_page <<'JS'
(async function () {
  for (var f of fs.readdirSync(W + '/c').filter(function (f) { return /\.cfg$/.test(f); }).sort()) {
    var n = W + '/c/' + f.slice(0, -4), p = el(); fs.copyFileSync(n + '.cfg', VD + '/config');
    await VDLU.mountUpdatesPanel(p); var s = state(sw(p, 'auto_on_reboot')), b = rd(n + '.boot').trim();
    if (s !== b) say('[' + rd(n + '.line') + '] shown ' + s + ', the boot: ' + b);
    if (rd(VD + '/config') !== rd(n + '.cfg')) say('[' + rd(n + '.line') + '] the config was written');
  }
  end();
})();
JS
)
    expect_eq "$out" ""
}
# F34: a word instead of 1, written by hand: no boot looks for an update, so the switch is off
t_vdlu_page_boot_switch_words() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1
    boot_switch <<'EOF' || return 1
auto_on_reboot=1
auto_on_reboot=true
auto_on_reboot=yes
auto_on_reboot=on
auto_on_reboot=TRUE
EOF
    expect_eq "$SEEN" "on off off off off "
}
# F34: blanks around the key or the value, a line end from Windows, and the key twice where only one of the lines counts at the boot
t_vdlu_page_boot_switch_blanks_twice() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1
    boot_switch <<'EOF' || return 1
auto_on_reboot= 1
auto_on_reboot=1\040
auto_on_reboot=1\t
 auto_on_reboot=1
auto_on_reboot =1
auto_on_reboot=1\r
auto_on_reboot=1\nauto_on_reboot=true
auto_on_reboot=1\n auto_on_reboot=0
auto_on_reboot=1\nauto_on_reboot=
auto_on_reboot=0\n auto_on_reboot=1
EOF
    expect_eq "$SEEN" "off off off off off off off on on off "
}
# F34: a tap whose save fails (no answer from the phone) leaves the switch at what the boot does with the config as it is
t_vdlu_page_boot_switch_failed_save() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; _r=0
    for _v in 1 0 true; do
        { cat "$W/base"; echo "auto_on_reboot=$_v"; } > "$VD/config"; _b=$(boot_asks)
        expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(); await VDLU.mountUpdatesPanel(p); ASK = function () { return Promise.reject('rc=1'); };
  sw(p, 'auto_on_reboot').fire('click'); await wait(200); bye(state(sw(p, 'auto_on_reboot')));
})();
JS
)" "$_b" || { fail "auto_on_reboot=$_v"; _r=1; }
    done
    return $_r
}
# F34: the same after another switch was saved on that page: the known config is then the one of that save
t_vdlu_page_boot_switch_failed_after_saved() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; echo auto_on_reboot=1 >> "$VD/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(); await VDLU.mountUpdatesPanel(p); say(state(sw(p, 'auto_on_reboot')));
  sw(p, 'silent_update').fire('click'); if (!await until(function () { return /^silent_update=1$/m.test(rd(VD + '/config')); }, 5000)) return bye('not saved');
  await wait(200); ASK = function () { return Promise.reject('rc=1'); };
  sw(p, 'auto_on_reboot').fire('click'); await wait(200); bye(state(sw(p, 'auto_on_reboot')));
})();
JS
)" "on
on" && expect_eq "$(grep auto_on_reboot "$VD/config")" auto_on_reboot=1
}
# F34: a Windows line end after the 1: no boot looks for an update (t_vdlu_page_boot_switch_blanks_twice). The managers read
# the output line by line and drop that line end on its way to the page (libsu, readLine): the switch is off all the same
t_vdlu_page_boot_switch_line_end_dropped() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; printf 'auto_on_reboot=1\r\n' >> "$VD/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  ASK = function (cmd) { return shell(cmd).then(function (o) { return o.replace(/\r\n?/g, '\n'); }); };
  var p = el(); await VDLU.mountUpdatesPanel(p); bye(state(sw(p, 'auto_on_reboot')));
})();
JS
)" off
}
# F34, stays: showing the panel leaves a config with Windows line ends as it is, the first save in it cleans it
t_vdlu_page_config_line_ends_cleaned() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; sed -i 's/$/\r/' "$VD/config"; cp "$VD/config" "$W/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(), c = rd(VD + '/config'); await VDLU.mountUpdatesPanel(p); say(rd(VD + '/config') === c ? 'as it was' : 'written by showing it');
  sw(p, 'silent_update').fire('click'); if (!await until(function () { return /^silent_update=1$/m.test(rd(VD + '/config')); }, 5000)) return bye('not saved');
  c = rd(VD + '/config'); bye(/\r|\n\n/.test(c) ? JSON.stringify(c) : 'clean');
})();
JS
)" "as it was
clean" && { grep -q "$(printf '\r')" "$W/config" || fail "fixture: no line end of Windows"; }
}
# F34, stays: on for 1, off for 0, nothing, no such key, a comment and values that only look like 1; of two lines the last one
t_vdlu_page_boot_switch_values() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1
    boot_switch <<'EOF' || return 1
auto_on_reboot=1
auto_on_reboot=0
auto_on_reboot=
-
#auto_on_reboot=1
auto_on_reboot=10
auto_on_reboot=1x
auto_on_reboot=01
auto_on_reboot=2
auto_on_reboot="1"
auto_on_reboot=false
auto_on_reboot=0\nauto_on_reboot=1
auto_on_reboot=1\nauto_on_reboot=0
auto_on_reboot=0\nauto_on_reboot=
my_auto_on_reboot=1
EOF
    expect_eq "$SEEN" "on off off off off off off off off off off on off off off "
}
# F34, stays: a tap writes 1 or 0, once, and leaves the rest of the config; the next boot does what the switch then shows
t_vdlu_page_boot_switch_tap() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; _r=0
    while IFS= read -r _l; do
        { cat "$W/base"; printf "$_l${_l:+\n}"; } > "$VD/config"
        s=$(upd_page <<'JS'
(async function () {
  var p = el(); await VDLU.mountUpdatesPanel(p); var s = sw(p, 'auto_on_reboot'), old = state(s), c = rd(VD + '/config');
  s.fire('click'); await until(function () { return rd(VD + '/config') !== c; }); await wait(100); bye(state(s) + (state(s) === old ? ' as before' : ''));
})();
JS
)
        case $s in on) _w=1 ;; *) _w=0 ;; esac
        expect_eq "$(grep auto_on_reboot "$VD/config")" "auto_on_reboot=$_w" && expect_eq "$(grep -v auto_on_reboot "$VD/config")" "$(cat "$W/base")" \
            && expect_eq "$(boot_asks)" "$s" || { fail "after [$_l]"; _r=1; }
    done <<'EOF'
auto_on_reboot=1
auto_on_reboot=0
auto_on_reboot=true

 auto_on_reboot=1
auto_on_reboot=1\nauto_on_reboot=0
EOF
    return $_r
}
# F34: after every save from the page the switch "On reboot" shows what the boot does with the file as it now is. other, number,
# source: another switch, a number and the source are saved in a config with Windows line ends, which the save drops:
# off before, on after. dropped: the same with a manager that drops these line ends on the way to the page. edited: the
# config was changed by hand (0 to 1) since the page was opened
boot_saved() {
    { cat "$W/base"; [ "$1" = edited ] && echo auto_on_reboot=0 || echo auto_on_reboot=1; } > "$VD/config"
    [ "$1" = edited ] || sed -i 's/$/\r/' "$VD/config"
    s=$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  if (AT === 'dropped') ASK = function (cmd) { return shell(cmd).then(function (o) { return o.replace(/\r\n?/g, '\n'); }); };
  var p = el(), said = ''; VDLU._config.toast = function (m) { said = m; };
  await VDLU.mountUpdatesPanel(p); var s = sw(p, 'auto_on_reboot'); say(state(s));
  if (AT === 'edited') fs.writeFileSync(VD + '/config', rd(VD + '/config').replace('auto_on_reboot=0', 'auto_on_reboot=1'));
  if (AT === 'number') { sw(p, 'boot_retry_interval').value = '10'; sw(p, 'boot_retry_interval').fire('change'); }
  else if (AT === 'source') { sw(p, 'source').value = 'https://feed.example.com/f/'; sw(p, 'source').fire('input'); p.querySelector('[data-a=save]').fire('click'); }
  else sw(p, 'silent_update').fire('click');
  await until(function () { return said; }); if (!/saved/.test(said) || /\r/.test(rd(VD + '/config'))) return bye('not saved: ' + said);
  await until(function () { return state(s) === 'on'; }, 2000); await wait(100); bye(state(s));
})();
JS
    } | upd_page | tr '\n' ' ')
    _b=$(boot_asks)
    expect_eq "$s, the boot: $_b" "off on , the boot: on" || fail "saved: $1"
}
t_vdlu_page_boot_switch_after_other_save() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; _r=0
    for _k in other number source dropped edited; do boot_saved "$_k" || _r=1; done
    return $_r
}
# F34, stays: when the save of another setting fails (the file cannot be written), the config is as it was and so is the switch
t_vdlu_page_boot_switch_other_save_failed() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; echo auto_on_reboot=1 >> "$VD/config"; cp "$VD/config" "$W/lf"; sed 's/$/\r/' "$W/lf" > "$W/crlf"
    mkdir "$VD/config.tmp"                                    # the new file is written there first
    expect_eq "$(upd_page <<'JS'
(async function () {
  var said; VDLU._config.toast = function (m) { said = m; };
  for (var c of ['lf', 'crlf']) for (var k of ['silent_update', 'boot_retry_interval', 'source']) {
    fs.copyFileSync(W + '/' + c, VD + '/config'); var p = el(); await VDLU.mountUpdatesPanel(p);
    var s = sw(p, 'auto_on_reboot'), f = sw(p, k), old = state(s); said = '';
    if (k === 'silent_update') f.fire('click'); else { f.value = k === 'source' ? 'https://feed.example.com/g' : '10'; f.fire(k === 'source' ? 'input' : 'change'); }
    if (k === 'source') p.querySelector('[data-a=save]').fire('click');
    await until(function () { return said; }); await wait(100);
    say(c + ' ' + k + ': ' + said + ', ' + old + ' ' + state(s) + (rd(VD + '/config') === rd(W + '/' + c) ? '' : ', the config was written'));
  }
  end();
})();
JS
)" "lf silent_update: save failed, on on
lf boot_retry_interval: save failed, on on
lf source: save failed, on on
crlf silent_update: save failed, off off
crlf boot_retry_interval: save failed, off off
crlf source: save failed, off off"
}
# F34, stays: a tap on "On reboot" while another setting is being saved: that save ends while the tap is still under way, with the
# old value in the file. The switch stays where the user put it, before and after its own save
t_vdlu_page_boot_switch_tap_beside_save() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; echo auto_on_reboot=1 >> "$VD/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(), asked = 0, free = 0; await VDLU.mountUpdatesPanel(p); var s = sw(p, 'auto_on_reboot'); say(state(s));
  ASK = function (cmd) { if (!/config\.tmp/.test(cmd)) return null; var n = ++asked; return until(function () { return free >= n; }).then(function () { return shell(cmd); }); };
  sw(p, 'silent_update').fire('click'); await until(function () { return asked === 1; }); s.fire('click'); free = 1;
  if (!await until(function () { return asked === 2; })) return bye('no second save');
  await wait(300); say((/^silent_update=1$/m.test(rd(VD + '/config')) && /^auto_on_reboot=1$/m.test(rd(VD + '/config')) ? 'the other is saved: ' : 'not saved: ') + state(s));
  free = 2; await until(function () { return /^auto_on_reboot=0$/m.test(rd(VD + '/config')); }, 5000); await wait(200); bye(state(s));
})();
JS
)" "on
the other is saved: off
off" && expect_eq "$(grep auto_on_reboot "$VD/config")" auto_on_reboot=0
}
# F34: a tap while the panel is built anew (a change of the language) and its read of the config is still on the way: that
# read is from before the tap, its answer does not put the switch back while the tap is being saved
t_vdlu_page_boot_switch_tap_beside_read() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; echo auto_on_reboot=1 >> "$VD/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(), read = 0, write = false, free = 0; await VDLU.mountUpdatesPanel(p); say(state(sw(p, 'auto_on_reboot')));
  ASK = function (cmd) {
    if (/config\.tmp/.test(cmd)) { write = true; return until(function () { return free > 1; }).then(function () { return shell(cmd); }); }
    if (read++) return null;
    return shell(cmd).then(function (o) { return until(function () { return free > 0; }).then(function () { return o; }); }); };
  var built = VDLU.mountUpdatesPanel(p), s = sw(p, 'auto_on_reboot'); await until(function () { return read; });
  s.fire('click'); if (!await until(function () { return write; })) return bye('no save');
  free = 1; await built; await wait(100); say('the tap is under way: ' + state(s));
  free = 2; await until(function () { return /^auto_on_reboot=0$/m.test(rd(VD + '/config')); }, 5000); await wait(200); bye(state(s));
})();
JS
)" "on
the tap is under way: off
off"
}
# F34: the page comes with an update, the updater only with a flash. upd_old_engine <version>: what counts of the updaters of v1.21
# (engine 11) and older: `boot` looks for an update without asking auto_on_reboot, so a boot does whenever service.sh
# starts it: when any line begins with auto_on_reboot=1
upd_old_engine() {
    cat > "$MD/vdlu/update.sh" <<EOF
#!/bin/sh
ENGINE_VERSION=$1            # same-version is NEVER applied over the installed tree
EOF
    cat >> "$MD/vdlu/update.sh" <<'EOF'
cfg() { # key default
	local v
	v=$(grep -E "^$1=" "$VDLU_DIR/config" 2>/dev/null | tail -n1 | cut -d= -f2-)
	[ -n "$v" ] && printf '%s' "$v" || printf '%s' "$2"
}
dl_manifest() { curl -fsSL -o "$VDLU_DIR/manifest.tmp" "$(cfg source "")/manifest.json"; }
do_diff() { dl_manifest || { echo "VDLU: manifest download failed" >&2; return 2; }; return 5; }
cmd_boot() { do_diff 1; }
cmd_check() { do_diff 0; printf '{"update":false,"from":1,"to":1}\n'; }
case "$1" in
	check)  cmd_check ;;
	boot)   cmd_boot ;;
	*) echo "usage: update.sh {check|run|resume|boot|status|cancel|install-tool <abi>}" >&2; exit 64 ;;
esac
EOF
}
# F34: with such an updater the switch is on for every line that begins with auto_on_reboot=1
t_vdlu_page_boot_switch_old_updater() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; _r=0
    for _v in 11 9; do
        upd_old_engine $_v; rm -rf "$W/c"
        boot_switch <<'EOF' && expect_eq "$SEEN" "on on on on on on on " || { fail "engine $_v"; _r=1; }
auto_on_reboot=1\040
auto_on_reboot=1\t
auto_on_reboot=1\r
auto_on_reboot=10
auto_on_reboot=1x
auto_on_reboot=1\nauto_on_reboot=0
auto_on_reboot=1\nauto_on_reboot=true
EOF
    done
    return $_r
}
# F34, stays: the lines that every updater reads the same way
t_vdlu_page_boot_switch_old_updater_same() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; upd_old_engine 11
    boot_switch <<'EOF' && expect_eq "$SEEN" "on off off off off off off on on "
auto_on_reboot=1
auto_on_reboot=0
auto_on_reboot=
-
auto_on_reboot=true
 auto_on_reboot=1
auto_on_reboot= 1
auto_on_reboot=0\nauto_on_reboot=1
auto_on_reboot=1\nauto_on_reboot=
EOF
}
# F34: with such an updater also after another setting was saved, and after a tap whose save fails
t_vdlu_page_boot_switch_old_updater_after_save() {
    node -e "" >/dev/null 2>&1 || return 77
    boot_setup || return 1; upd_old_engine 11; { cat "$W/base"; echo auto_on_reboot=1x; } > "$VD/config"
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(), said = ''; VDLU._config.toast = function (m) { said = m; }; await VDLU.mountUpdatesPanel(p); var s = sw(p, 'auto_on_reboot'); say(state(s));
  sw(p, 'silent_update').fire('click'); await until(function () { return said; }); await wait(200); say(said + ' ' + state(s));
  ASK = function () { return Promise.reject('rc=1'); }; said = ''; s.fire('click'); await until(function () { return said; }); await wait(200); bye(said + ' ' + state(s));
})();
JS
)" "on
saved on
save failed on" && expect_eq "$(boot_asks)" on
}
# F34, stays: the switch for the check when the page opens shows what the opening page does: also for true, yes, on and blanks
upd_open_switch() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1
    case $1 in blanks) _l=' auto_on_webui_open = 1 ' ;; none) _l="" ;; twice) _l='auto_on_webui_open=0
auto_on_webui_open=1' ;; *) _l="auto_on_webui_open=$1" ;; esac
    printf '%s\n' "$_l" >> "$VD/config"; cp "$VD/config" "$W/config"
    case $1 in 1|true|yes|ON|blanks|twice) _w=on ;; *) _w=off ;; esac
    expect_eq "$(upd_page <<'JS'
(async function () {
  var p = el(); await VDLU.mountUpdatesPanel(p); var s = state(sw(p, 'auto_on_webui_open')); await VDLU.onWebUIOpen();
  bye(s + ' ' + (await until(function () { return /manifest/.test(rd(W + '/curl.log')); }, s === 'on' ? 20000 : 1500) ? 'on' : 'off'));
})();
JS
)" "$_w $_w" && { cmp -s "$W/config" "$VD/config" || fail "the config was written"; }
}
t_vdlu_page_open_switch() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_open_switch 1 true yes ON blanks twice 0 false 2 none
}

# --- the mode of a file, by the updater --------------------------------------------
# vm_start [rule]: v1 is installed and has the modes of a phone: 0644 after the flash, doc.txt 0755. The feed is at v2:
# a.txt and module.prop are changed (with "rule" z.rule too, swapped in at boot), the other files are not. v2 names 0755
# for applet and common/b.sh (that one as v1 did) and 0644 for doc.txt. The feed has the blobs of the changed files only,
# so an update that loads an unchanged one fails. module.prop (with "rule" z.rule) is the last file.
VM_OLD='755 ./doc.txt ' VM_NEW='755 ./applet 755 ./common/b.sh '
vm_start() {
    rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/f1" "$W/v1" "$W/v2"; vdlu_setup
    for _v in 1 2; do
        vdlu_tree "$W/v$_v" $_v; echo 'echo applet' > "$W/v$_v/applet"; echo doc > "$W/v$_v/doc.txt"; echo same > "$W/v$_v/early.rule"
        [ "$1" != rule ] || echo "rule $_v" > "$W/v$_v/z.rule"
    done
    (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -)
    find "$MD" -type d -exec chmod 0755 {} +; find "$MD" -type f -exec chmod 0644 {} +
    chmod 0755 "$MD/doc.txt" "$MD/vdlu/ed25519-mini"; vm_feeds
}
# vm_feeds: both manifests again from the trees, v1 as the installed one
vm_feeds() {
    rm -rf "$W/f1" "$W/feed"
    vfeed "$W/v1" "$W/f1" 1; vm_name "$W/f1" doc.txt=0755; cp "$W/f1/manifest.json" "$VD/current.json"
    vfeed "$W/v2" "$W/feed" 2; vm_name "$W/feed" applet=0755
    for _b in "$W/f1/blobs/"*; do rm -f "$W/feed/blobs/${_b##*/}"; done
}
# vm_name <feed> <path>=<mode>...: what that manifest names for these files
vm_name() {
    _mf=$1/manifest.json; shift
    for _p; do
        sed -i "s|\"mode\":\"[0-7]*\",\"path\":\"${_p%=*}\"|\"mode\":\"${_p#*=}\",\"path\":\"${_p%=*}\"|" "$_mf"
        grep -q "\"mode\":\"${_p#*=}\",\"path\":\"${_p%=*}\"" "$_mf" || fail "fixture: $_p"
    done
}
# vm_modes: the module files that are not 0644
vm_modes() { (cd "$MD" && find . -type f ! -path './vdlu/*' | LC_ALL=C sort | xargs stat -c '%a %n' | grep -v '^644 ' | tr '\n' ' '); }
# vm_stamp <dir>: mode, time of the content and time of the last change of any kind (a chmod counts), of all in it
vm_stamp() { find "$1" | LC_ALL=C sort | xargs stat -c '%n %a %y %z'; }
# vm_through <when>: the update is through: no transaction open, exactly the files of v2, each with the mode v2 names
vm_through() {
    [ ! -e "$VD/target.json" ] || { fail "$1: still open: $(tail -n 2 "$W/run.out")"; return 1; }
    expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v2")" || { fail "$1: not the files of v2"; return 1; }
    expect_eq "$(vm_modes)" "$VM_NEW" || { fail "$1: the modes"; return 1; }
}
# vm_hook: $W/act = <what>:<path>, once, when that module file is moved into place: fail (the move is refused), cancel
# (the user cancels right after it), damage (a.txt is damaged right after it, which the check at the end finds)
vm_hook() {
    MD=$W/installed VD=$W/vd
    cat > "$W/mv" <<EOF
#!/bin/sh
for d; do :; done
a=\$(cat "$W/act" 2>/dev/null)
[ "\$d" = "$MD/\${a#*:}" ] && rm "$W/act" || a=
case "\$a" in fail:*) echo "mv: cannot move to '\$d': No space left on device" >&2; exit 1 ;; esac
"$(command -v mv)" "\$@" || exit 1
case "\$a" in cancel:*) : > "$VD/cancel" ;; damage:*) echo x >> "$MD/a.txt" ;; esac
exit 0
EOF
    chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"
}

# F42: a release that corrects only modes delivers them, more rights and less, also to a file that has had another mode
# than its feed since the flash. None of these files is loaded, and the boot after it leaves the modes.
t_vdlu_mode_only_change_delivered() {
    vm_start; wb_run run; rc=$?
    expect_eq "$rc" 0 && expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
    vm_through "after the update" || return 1
    wb_run boot; vm_through "after the next boot"
}
# F42: the same when a file of the release waits for the reboot: after the boot the modes are there. A newer version that
# replaces the waiting one brings its own modes, not those of the one that never came.
t_vdlu_mode_with_file_for_reboot() {
    vm_start rule; wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "$(cat "$W/run.out")"; return 1; }
    wb_run boot; expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
    vm_through "after the boot" || return 1
    vm_start rule; wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || return 1
    cp -R "$W/v2" "$W/v3"; echo "rule 3" > "$W/v3/z.rule"; printf 'id=vddropbear\nversionCode=3\n' > "$W/v3/module.prop"
    vfeed "$W/v3" "$W/feed" 3; vm_name "$W/feed" applet=0644 doc.txt=0600
    wb_run run; wb_run boot
    expect_eq "$(wb_state)" DONE && expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v3")" || { fail "v3: $(cat "$W/run.out")"; return 1; }
    expect_eq "$(vm_modes)" '755 ./common/b.sh 600 ./doc.txt ' || fail "the modes of v3"
}
# F42: the power goes after any single step of the update (each cp, mv, rm, chmod and sync since it is a transaction, the
# swap at boot and the last clearing up too): after the next boots the files and the modes are those of the release.
t_vdlu_mode_power_any_step() {
    vm_start rule; cp -Rp "$MD" "$W/snap-m"; cp -Rp "$VD" "$W/snap-d"
    for _t in cp mv rm chmod sync; do
        printf '#!/bin/sh\n"%s" "$@"; rc=$?\n[ ! -s "%s/left" ] || . "%s/tick"\nexit $rc\n' "$(command -v $_t)" "$W" "$W" > "$W/t-$_t"
    done
    chmod 755 "$W"/t-*; for _t in cp mv rm sync chmod; do cp -p "$W/t-$_t" "$STUB/$_t"; done
    cat > "$W/tick" <<EOF
if [ -e "$W/on" ] || [ -e "$VD/target.json" ]; then
    : > "$W/on"; n=\$((\$(cat "$W/left") - 1)); echo \$n > "$W/left"
    [ \$n -gt 0 ] || { : > "$W/left"; kill -9 \$PPID \$(cat "$VD/lock.d/pid" 2>/dev/null); }
fi
EOF
    step=0
    while :; do
        step=$((step + 1)); [ "$step" -lt 200 ] || { fail "no end"; return 1; }
        : > "$W/left"; rm -rf "$MD" "$VD" "$W/on"; cp -Rp "$W/snap-m" "$MD"; cp -Rp "$W/snap-d" "$VD"
        echo $step > "$W/left"; wb_run boot
        [ ! -s "$W/left" ] || break
        wb_run boot; [ ! -e "$VD/target.json" ] || wb_run boot
        vm_through "the power went after step $step" || return 1
    done
    : > "$W/left"; vm_through "never cut" || return 1
    [ "$step" -gt 20 ] || fail "only $step steps seen"
}
# F42: an update that was cancelled (after its first file, and in the same moment as its last one), failed, or went back
# after the check at the end, and then goes through at the next run: the modes are those of the release.
t_vdlu_mode_after_second_try() {
    vm_hook; _r=0
    for _a in cancel:a.txt cancel:module.prop fail:module.prop damage:module.prop; do
        vm_start; echo $_a > "$W/act"; wb_run run
        [ ! -e "$W/act" ] || { fail "$_a: not reached: $(cat "$W/run.out")"; return 1; }
        wb_run run; vm_through "$_a" || _r=1
    done
    return $_r
}
# Stays (F42): a mode that differs is by itself no reason for an update. The installed version in the feed, and an older
# one: `check` says so, run and boot write nothing in the module (no file, no mode) and load nothing. On a phone as it was
# flashed, and after an update of the engine when the modes were changed by hand.
t_vdlu_mode_differs_up_to_date() {
    for _k in flashed updated; do
        vm_start; _i=1
        if [ $_k = updated ]; then _i=2; wb_run run; expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
        else rm -rf "$W/feed"; cp -R "$W/f1" "$W/feed"; vm_name "$W/feed" applet=0755; fi
        chmod 0755 "$MD/a.txt"; chmod 0600 "$MD/applet"; chmod 0700 "$MD/common/b.sh"; rm -f "$W/feed/blobs/"*
        vm_stamp "$MD" > "$W/stamp"
        for _v in $_i $((_i - 1)); do
            sed -i "s|\"version\":[0-9]*|\"version\":$_v|" "$W/feed/manifest.json"; _e=; [ $_v = $_i ] || _e='"ahead":true,'
            expect_eq "$(veng check 2>/dev/null)" "{\"update\":false,$_e\"from\":$_i,\"to\":$_v}" || { fail "$_k, feed $_v"; return 1; }
            for _c in run boot boot; do
                wb_run $_c
                expect_eq "$(vm_stamp "$MD" | diff "$W/stamp" - | grep '^>')" "" || { fail "$_k, feed $_v, $_c: the module was written to"; return 1; }
                [ ! -e "$VD/target.json" ] && expect_eq "$(ls -A "$VD/blobs")" "" || { fail "$_k, feed $_v, $_c: $(cat "$W/run.out")"; return 1; }
            done
        done
    done
}
# Stays (F42): with the installed version in the feed, check, run and boot start as many processes for a module of over a
# hundred files as for a small one, all modes being different. In a PID namespace of its own the numbers are given one after
# the other from 1 on (https://lwn.net/Articles/531419), so the next one tells how many there were. Needs unshare with user
# and PID namespaces (else SKIP).
t_vdlu_mode_no_process_per_file() {
    unshare -Urpf --mount-proc true 2>/dev/null || return 77
    vm_start
    many() { VDLU_DIR=$VD MODULE_DIR=$MD MODID=vddropbear unshare -Urpf --mount-proc sh -c 'sh "$MODULE_DIR/vdlu/update.sh" "$1" > "$2" 2>&1; sh -c "echo \$\$"; :' _ "$1" "$W/run.out"; }
    counts() { for _c in check run boot; do echo "$_c $(many $_c)"; expect_has "$(cat "$W/run.out")" "up to date"; done; }
    rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; many boot > /dev/null
    _few=$(counts); mkdir "$W/v1/many"; _i=0
    while [ $_i -lt 120 ]; do _i=$((_i + 1)); echo $_i > "$W/v1/many/$_i.sh"; done
    cp -R "$W/v1/many" "$MD/many"; chmod 0644 "$MD/many/"*; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; cp "$W/feed/manifest.json" "$VD/current.json"
    expect_eq "$(counts)" "$_few"
}
# Stays (F42): the numbers. Only modes and module.prop change: the release is offered, one file to load and no reboot,
# also when the mode of a reboot file differs; the journal counts every file, and all but module.prop as done from the
# start; module.prop is all that is loaded.
t_vdlu_mode_numbers() {
    vm_start; cp "$W/v1/a.txt" "$W/v2/a.txt"; vm_feeds; vm_name "$W/feed" early.rule=0755
    _n=$(find "$W/v2" -type f | wc -l | tr -d ' ')
    count() { sed -n 's/.*\("total":[0-9]*,"done":[0-9]*\),.*/\1/p' "$VD/journal.json"; }
    expect_eq "$(ls "$W/feed/blobs")" "$(sha256sum "$W/v2/module.prop" | cut -d' ' -f1)" || { fail "fixture"; return 1; }
    expect_eq "$(veng check 2>/dev/null)" '{"update":true,"from":1,"to":2,"fetch":1,"reboot":false}' || return 1
    : > "$VD/cancel"; wb_run run
    expect_has "$(cat "$VD/journal.json")" '"cancelled":true' && expect_eq "$(count)" "\"total\":$_n,\"done\":$((_n - 1))" || return 1
    expect_eq "$(veng check 2>/dev/null)" '{"update":true,"from":1,"to":2,"fetch":1,"reboot":false}' || return 1
    wb_run run
    expect_eq "$(wb_state)" DONE && expect_eq "$(count)" "\"total\":$_n,\"done\":$_n" || { fail "$(cat "$W/run.out")"; return 1; }
    expect_eq "$(veng check 2>/dev/null)" '{"update":false,"from":2,"to":2}'
}
# Stays (F42): as long as the update is not through, no file that is still the old one has a new mode: a download that
# fails, a cancel after the first file, a file that cannot be written, a check at the end that fails, a swap at boot that fails.
t_vdlu_mode_old_until_through() {
    vm_hook; _r=0
    for _a in download cancel:a.txt fail:module.prop damage:module.prop swap; do
        if [ $_a = swap ]; then vm_start rule; else vm_start; fi
        case $_a in
            download) rm "$W/feed/blobs/$(sha256sum "$W/v2/module.prop" | cut -d' ' -f1)" ;;
            swap) wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || return 1; wb_misread "$MD/z.rule" "$W/v2/z.rule"; : > "$W/misread" ;;
            *) echo $_a > "$W/act" ;;
        esac
        if [ $_a = swap ]; then wb_run boot; else wb_run run; fi
        [ ! -e "$W/act" ] && [ ! -e "$W/misread" ] && [ -e "$VD/target.json" ] || { fail "$_a: not reached: $(cat "$W/run.out")"; return 1; }
        case $_a in cancel:*) expect_has "$(cat "$VD/journal.json")" '"cancelled":true' ;; *) expect_eq "$(wb_state)" ERROR ;; esac || { fail "$_a"; return 1; }
        expect_eq "$(vm_modes)" "$VM_OLD" || { fail "$_a: the modes"; _r=1; }
    done
    return $_r
}
# Stays (F42): the modes an update leaves alone, though the release names 0755 for each: an unchanged reboot file, the
# updater's own folder, what a symlink in the place of a file points to (outside the module and in it), a file the user
# edited while the update waited for the reboot (its text stays too). A file the installer has pruned is not made.
t_vdlu_mode_left_alone() {
    vm_start rule
    for _v in 1 2; do
        for _f in customize.sh inner.txt link.txt notes.txt; do echo "$_f" > "$W/v$_v/$_f"; done
        mkdir "$W/v$_v/vdlu"; cp "$MD/vdlu/config.default" "$W/v$_v/vdlu/config.default"
    done
    vm_feeds; vm_name "$W/feed" early.rule=0755 inner.txt=0755 link.txt=0755 notes.txt=0755 vdlu/config.default=0755
    echo link.txt > "$W/outside.txt"; ln -s "$W/outside.txt" "$MD/link.txt"; echo inner.txt > "$MD/kept.txt"; ln -s kept.txt "$MD/inner.txt"
    echo notes.txt > "$MD/notes.txt"; chmod 0600 "$W/outside.txt" "$MD/kept.txt" "$MD/notes.txt"
    _s=$(vm_stamp "$MD/vdlu")
    wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "$(cat "$W/run.out")"; return 1; }
    echo "by hand" > "$MD/notes.txt"
    wb_run boot; expect_eq "$(wb_state)" DONE && cmp -s "$MD/z.rule" "$W/v2/z.rule" || { fail "$(cat "$W/run.out")"; return 1; }
    expect_eq "$(stat -c %a "$MD/early.rule")" 644 || { fail "early.rule"; return 1; }
    expect_eq "$(vm_stamp "$MD/vdlu")" "$_s" || { fail "vdlu/"; return 1; }
    [ -L "$MD/link.txt" ] && [ -L "$MD/inner.txt" ] || { fail "a symlink is gone"; return 1; }
    expect_eq "$(stat -c %a "$W/outside.txt" "$MD/kept.txt" | tr '\n' ' ')" "600 600 " || { fail "behind a symlink"; return 1; }
    expect_eq "$(cat "$MD/notes.txt") $(stat -c %a "$MD/notes.txt")" "by hand 600" || { fail "the edited file"; return 1; }
    [ ! -e "$MD/customize.sh" ] || fail "the pruned file was made"
}
# F42: a folder of the module is a symlink to one outside of it: no update writes through it (contained), and the mode of
# the unchanged file behind it stays too. Needs realpath -m, by which the updater sees that (else SKIP).
t_vdlu_mode_behind_linked_folder() {
    realpath -m / >/dev/null 2>&1 || return 77
    vm_start; mv "$MD/common" "$W/outside"; ln -s "$W/outside" "$MD/common"; chmod 0600 "$W/outside/b.sh"
    wb_run run; expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
    expect_eq "$(stat -c %a "$W/outside/b.sh")" 600
}
# F42: an unchanged service.sh, of the class soft by the feed's word or derived when the feed names none, gets the mode
# of the release as every file that does not wait for the reboot
t_vdlu_mode_class_soft() {
    _r=0
    for _k in named derived; do
        vm_start; for _d in "$W/v1" "$W/v2" "$MD"; do echo 'echo boot' > "$_d/service.sh"; done
        chmod 0644 "$MD/service.sh"; vm_feeds
        _c=; [ $_k = derived ] || _c='"class":"soft",'
        sed -i "s|\"class\":\"live\",\(\"enc\":\"raw\",\"mode\":\"0755\",\"path\":\"service.sh\"\)|$_c\1|" "$W/feed/manifest.json"
        expect_has "$(cat "$W/feed/manifest.json")" "{$_c\"enc\":\"raw\",\"mode\":\"0755\",\"path\":\"service.sh\"" || return 1
        wb_run run; expect_eq "$(wb_state)" DONE || { fail "$_k: $(cat "$W/run.out")"; return 1; }
        grep -q '"path":"service.sh","sha256":"[0-9a-f]*","class":"soft"' "$VD/journal.json" || { fail "$_k: the class is not soft"; return 1; }
        expect_eq "$(stat -c %a "$MD/service.sh")" 755 || { fail "class $_k"; _r=1; }
    done
    return $_r
}
# F42: the power goes right after the last file is in place and damages target.json and its copy: the next boot finishes
# that version from the feed with no file left to write, and the modes are those of the release
t_vdlu_mode_target_lost() {
    vm_start
    cat > "$W/mv" <<EOF
#!/bin/sh
for d; do :; done
"$(command -v mv)" "\$@" || exit 1
[ "\$d" != "$MD/module.prop" ] || { : > "$W/cut"; kill -9 \$PPID \$(cat "$VD/lock.d/pid"); }
EOF
    chmod 755 "$W/mv"; mv "$W/mv" "$STUB/mv"; wb_run run; rm "$STUB/mv"
    [ -e "$W/cut" ] && [ -s "$VD/target.json" ] && cmp -s "$MD/module.prop" "$W/v2/module.prop" || { fail "the cut was not reached: $(cat "$W/run.out")"; return 1; }
    for _f in target.json target.bak; do head -c 200 "$VD/$_f" > "$W/half"; cat "$W/half" > "$VD/$_f"; done
    wb_run boot
    expect_has "$(cat "$W/run.out")" "finishing the interrupted update to 2" && expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
    vm_through "after the boot"
}
# Stays (F42): a mode that cannot be set does not fail the update (chmod says so, goes on with the next file and ends with 1:
# https://github.com/landley/toybox/blob/0.8.11/toys/posix/chmod.c). And a feed that names write rights for group and
# others does not bring them: after the next boot no file has them, nor a setuid, setgid or sticky bit.
t_vdlu_mode_refused_or_too_open() {
    vm_start
    cat > "$W/chmod" <<EOF
#!/bin/sh
m= o= r=0
for a; do
    case "\$a" in -*) o="\$o \$a"; continue ;; esac
    if [ -z "\$m" ]; then m=\$a; continue; fi
    case "\$a" in applet|*/applet) echo "chmod: \$a: Operation not permitted" >&2; r=1 ;; *) "$(command -v chmod)" \$o "\$m" "\$a" || r=1 ;; esac
done
exit \$r
EOF
    chmod 755 "$W/chmod"; mv "$W/chmod" "$STUB/chmod"
    wb_run run; rc=$?
    expect_eq "$rc" 0 && expect_eq "$(wb_state)" DONE && expect_eq "$(wb_list "$MD")" "$(wb_list "$W/v2")" || { fail "$(cat "$W/run.out")"; return 1; }
    expect_eq "$(veng check 2>/dev/null)" '{"update":false,"from":2,"to":2}' || return 1
    rm "$STUB/chmod"
    vm_start; vm_name "$W/feed" a.txt=0666 applet=0777 common/b.sh=0775 doc.txt=0664
    wb_run run; expect_eq "$(wb_state)" DONE || { fail "$(cat "$W/run.out")"; return 1; }
    wb_run boot
    expect_eq "$(find "$MD" -type f -perm /7022)" ""
}

# --- cases: storage that is open without Android's word for it --------------------------
# Android sets sys.user.0.ce_available after vold has prepared every folder of the user
# (https://android.googlesource.com/platform/frameworks/base/+/refs/tags/android-14.0.0_r1/services/core/java/com/android/server/pm/UserDataPreparer.java);
# vold makes misc_ce/0/vold on the way there
# (https://android.googlesource.com/platform/system/vold/+/refs/tags/android-14.0.0_r1/vold_prepare_subdirs.cpp).
# Without the key a listing holds encoded names only (https://docs.kernel.org/filesystems/fscrypt.html).
# ce_state <property> <open|locked|empty|none>: the property, and what a listing of misc_ce/0 shows. One of the encoded
# names has "vold" in it. What the module itself has there stays, but for "none".
ce_state() {
    _u=$ROOT/data/misc_ce/0
    rm -rf "$_u/vold" "$_u/storaged" "$_u/Avold5kT0qLw2ZxN8rYcHg" "$_u/3RzVQkW8bYtL0mXeD2aHcA"
    case $2 in
        open) mkdir -p "$_u/vold" "$_u/storaged" ;;
        locked) mkdir -p "$_u/Avold5kT0qLw2ZxN8rYcHg" "$_u/3RzVQkW8bYtL0mXeD2aHcA" ;;
        empty) mkdir -p "$_u" ;;
        none) rm -rf "$ROOT/data/misc_ce/0" ;;
    esac
    unlocked "$1"
}
# ready [<shell text>]: the answer of the library in a shell of its own, after that text; an error message counts too
ready() { MODDIR=$MOD sh -c '. "$MODDIR/common/vddropbear.sh"; '"${1:-:}"'; if vddb_ce_ready; then echo yes; else echo no; fi' 2>&1; }
boot() { sh "$MOD/service.sh" </dev/null >/dev/null 2>&1; }
waits() { grep -q "waiting for the first unlock" "$DATA/state/daemon.log" 2>/dev/null; }
# booted <old pid>: the boot has started another daemon than that one; no, once it says that it waits for the storage
booted() { _old=$1; wait_for '[ "$(listener)" != "$_old" ] || waits'; [ "$(listener)" != "$_old" ]; }
# end_boot: ends a service.sh that still waits for the storage, and its sleep
end_boot() {
    _e=""
    for _d in /proc/[0-9]*; do
        case "$(tr '\0' ' ' 2>/dev/null < "$_d/cmdline")" in *"$MOD/service.sh"*) _e="$_e ${_d#/proc/}" ;; esac
    done 2>/dev/null
    for _q in $_e; do
        _e="$_e $(grep -l "^PPid:[[:space:]]*$_q\$" /proc/[0-9]*/status 2>/dev/null | sed 's#^/proc/##;s#/status$##' | tr '\n' ' ')"
    done
    [ -z "$_e" ] || kill -9 $_e 2>/dev/null
    return 0
}
# count_asked: from now on asked prints how often the property was asked for
count_asked() { sed "1a echo \"\$1\" >> \"$W/asked\"" "$STUB/getprop" > "$W/getprop.new"; cat "$W/getprop.new" > "$STUB/getprop"; }
asked() { grep -c ce_available "$W/asked" 2>/dev/null; }

# The property is not set, the folder vold shows: the storage is open; the property alone is enough, as before
t_ce_ready_by_folder() {
    r=0
    while read -r _w _p _f; do
        [ "$_p" != - ] || _p=""
        ce_state "$_p" "$_f"
        expect_eq "$(ready)" "$_w" || { fail "property [$_p], folder $_f"; r=1; }
    done <<'ROWS'
yes true open
yes true locked
yes true none
yes - open
yes false open
ROWS
    return $r
}
# Before the first unlock the answer is no: encoded names, an empty folder, none; nor is another name or a file taken for it
t_ce_ready_not_before_unlock() {
    r=0; u=$ROOT/data/misc_ce/0
    for f in locked empty none; do for p in "" false; do
        ce_state "$p" $f; expect_eq "$(ready)" no || { fail "property [$p], folder $f"; r=1; }
    done; done
    ce_state "" empty; mkdir "$u/voldx" "$u/xvold" "$u/vol" "$u/Vold"
    expect_eq "$(ready)" no || { fail "names that look alike"; r=1; }
    ce_state "" empty; : > "$u/vold"
    expect_eq "$(ready)" no || { fail "a file named vold"; r=1; }
    return $r
}
# Nobody can tell: no, without a word on stderr. With set -f, which stays on; with a folder that cannot be listed, although
# its vold could be asked for by name; without getprop on a locked phone. The property is enough in the first two.
t_ce_ready_cannot_tell() {
    r=0; ce_state "" open
    expect_eq "$(ready 'set -f')" no || { fail "set -f"; r=1; }
    expect_eq "$(MODDIR=$MOD sh -c '. "$MODDIR/common/vddropbear.sh"; set -f; vddb_ce_ready; echo /*')" "/*" || { fail "set -f is off afterwards"; r=1; }
    unlocked true; expect_eq "$(ready 'set -f')" yes || { fail "set -f, the property is there"; r=1; }
    if [ "$(id -u)" != 0 ]; then
        chmod 311 "$ROOT/data/misc_ce/0"
        [ -d "$ROOT/data/misc_ce/0/vold" ] || { fail "vold cannot be asked for by name"; r=1; }
        expect_eq "$(ready)" yes || { fail "not to be listed, the property is there"; r=1; }
        unlocked ""; expect_eq "$(ready)" no || { fail "not to be listed"; r=1; }
        chmod 755 "$ROOT/data/misc_ce/0"
    fi
    mv "$STUB/getprop" "$W/getprop.away"
    for f in locked none; do
        ce_state "" $f; expect_eq "$(ready)" no || { fail "no getprop, folder $f"; r=1; }
    done
    return $r
}
# Before the unlock the name itself is never asked for: an f2fs of an old kernel remembers "not there" for it
# (https://github.com/torvalds/linux/blob/v4.14/fs/f2fs/namei.c#L328). Shown by the shell's own trace, in which a pattern
# without a match stays as it is written.
t_ce_ready_never_by_name() {
    r=0
    for f in locked none; do
        ce_state "" $f; ready 'set -x' > "$W/trace"
        grep -q getprop "$W/trace" || { fail "no trace: $(cat "$W/trace")"; return 1; }
        expect_eq "$(tail -n 1 "$W/trace")" no || r=1
        expect_not "$(sed 's#Avold5kT0qLw2ZxN8rYcHg##g' "$W/trace")" vold || { fail "folder $f: $(cat "$W/trace")"; r=1; }
    done
    return $r
}
# One shell asks again and again: each answer is that of the moment, nothing on the storage is written, no property is set
t_ce_ready_nothing_kept() {
    r=0
    for t in setprop resetprop; do printf '#!/bin/sh\necho "%s $*" >> "%s/setprop"\n' "$t" "$W" > "$STUB/$t"; chmod 755 "$STUB/$t"; done
    MODDIR=$MOD; . "$MOD/common/vddropbear.sh"
    while read -r _w _p _f; do
        [ "$_p" != - ] || _p=""
        ce_state "$_p" "$_f"; s=$(snapshot)
        if vddb_ce_ready; then g=yes; else g=no; fi
        expect_eq "$g" "$_w" || { fail "property [$_p], folder $_f"; r=1; }
        expect_eq "$(snapshot)" "$s" || { fail "property [$_p], folder $_f: something was written"; r=1; }
    done <<'ROWS'
no - locked
yes - open
no - locked
yes true locked
no - none
yes - open
no - empty
ROWS
    [ ! -e "$W/setprop" ] || { fail "$(cat "$W/setprop")"; r=1; }
    return $r
}
# No screen lock, or unlocked before service.sh runs, and the property never comes: the server starts at the boot, also at
# the first one after the install (no config, no store), and nothing says that it waits
t_boot_open_without_property() {
    r=0; ce_state "" open
    for b in first later; do
        [ $b = first ] || cfg PORT=2299 START_IN_BFU=0
        p=$(listener); rm -f "$DATA/state/daemon.log"; boot
        if booted "$p"; then
            settled; expect_has "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519 " || r=1
            ! waits || { fail "$b boot: it waited"; r=1; }
        else
            fail "$b boot: the storage is open, no server; daemon.log: $(cat "$DATA/state/daemon.log" 2>/dev/null)"; r=1
        fi
        end_boot; webui stop > /dev/null
    done
    return $r
}
# Locked at the boot, opened later, the property never comes: nothing starts before, the server does within the next polls
t_boot_opens_later_without_property() {
    ce_state "" locked; count_asked; cfg PORT=2299; boot
    wait_for waits || { fail "the wait is not logged"; end_boot; return 1; }
    n=$(asked); wait_for '[ "$(asked)" -ge $((n + 2)) ]' || { fail "no poll"; end_boot; return 1; }
    [ ! -s "$FAKE/started" ] && [ ! -e "$FAKE/keygen.log" ] || { fail "started while the storage was locked"; end_boot; return 1; }
    ce_state "" open; n=$(asked)
    # the first poll that begins from now on finds it open: after three more there is a server, or never
    for i in 1 2 3 4; do wait_for '[ -n "$(listener)" ] || [ "$(asked)" -ge $((n + 3)) ]' && break; done
    next_daemon "" || { fail "the storage is open since three polls, no server"; end_boot; return 1; }
    settled; end_boot
    expect_has "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519 "
}
# Before the first unlock a boot that waits, the page's status and lists and a refused switch of the store leave the CE store
# alone: no key is made, nothing is written, and no tool is even called for a path in it. The DE store stays too.
t_ce_locked_nothing_tried() {
    r=0; count_asked; mkdir -p "$DE" "$W/watch"; echo "made-up leftover" > "$DE/authorized_keys"
    for t in mkdir chmod chown cp mv rm ln touch; do
        printf '#!/bin/sh\ncase "$*" in *misc_ce*) echo "%s $*" >> "%s/tried" ;; esac\nexec %s "$@"\n' $t "$W" "$(command -v $t)" > "$W/watch/$t"
    done
    chmod 755 "$W/watch"/*; path=$PATH
    ce_list() { (cd "$ROOT/data/misc_ce" && find . -exec ls -di {} \; | sort -k 2); }
    for f in locked none; do
        cfg PORT=2299 START_IN_BFU=0; ce_state "" $f; rm -f "$DATA/state/daemon.log"; s=$(ce_list)
        PATH=$W/watch:$path
        boot; wait_for waits || { fail "$f: the wait is not logged"; r=1; }
        n=$(asked); wait_for '[ "$(asked)" -ge $((n + 2)) ]' || { fail "$f: no poll"; r=1; }
        expect_has "$(webui status)" "ce_ready=0" || { fail "$f: status"; r=1; }
        webui list-keys > /dev/null; webui list-pw > /dev/null
        expect_eq "$(webui_in "$(printf 'PORT=2299\nSTART_IN_BFU=1')" set-config)" "err: unlock the device first" || { fail "$f"; r=1; }
        end_boot; PATH=$path
        expect_eq "$(cat "$DATA/config")" "PORT=2299
START_IN_BFU=0" || { fail "$f: the config"; r=1; }
        [ ! -e "$W/tried" ] || { fail "$f: tried in the CE store: $(cat "$W/tried")"; r=1; }
        expect_eq "$(ce_list)" "$s" || { fail "$f: written in the CE store"; r=1; }
        [ ! -e "$FAKE/keygen.log" ] && [ ! -s "$FAKE/started" ] || { fail "$f: a key or a server was made"; r=1; }
    done
    expect_eq "$(cat "$DE/authorized_keys")" "made-up leftover" || r=1
    return $r
}
# An Action before the first unlock, on a store in which nothing can be made without the key: no server, no key, exit 1
t_action_storage_locked() {
    [ "$(id -u)" = 0 ] && return 77
    r=0; cfg PORT=2299; ce_state "" locked; chmod 555 "$ROOT/data/misc_ce/0"; s=$(ls -A "$ROOT/data/misc_ce/0")
    out=$(sh "$MOD/action.sh"); rc=$?
    expect_eq "$rc" 1 && expect_has "$out" FAILED || r=1
    [ ! -s "$FAKE/started" ] || { fail "a server was started"; r=1; }
    expect_eq "$(ls -A "$ROOT/data/misc_ce/0")" "$s" || r=1
    chmod 755 "$ROOT/data/misc_ce/0"; return $r
}
# ce_says: what each part of the module takes the storage for. boot: started or waits; status: ce_ready; save: the switch of
# the store; page: a login shell that is not there is refused; action: such a shell is named by the start
ce_says() {
    p=$(listener); rm -rf "$DE"; rm -f "$DATA/state/daemon.log"; cfg PORT=2299
    boot; if booted "$p"; then settled; printf 'boot=started '; else printf 'boot=waits '; fi
    end_boot; webui stop > /dev/null
    printf 'status=%s ' "$(webui status | sed -n 's/^ce_ready=//p')"
    printf 'save=%s ' "$(webui_in "$(printf 'PORT=2299\nSTART_IN_BFU=1')" set-config)"
    cfg PORT=2299 START_IN_BFU=1
    printf 'page=%s ' "$(webui_in "$(printf 'PORT=2299\nSTART_IN_BFU=1\nLOGIN_SHELL=%s' "$W/s/missing")" set-config)"
    cfg PORT=2299 START_IN_BFU=1 "LOGIN_SHELL=$W/s/missing"; p=$(listener); rm -f "$DATA/state/daemon.log"
    sh "$MOD/action.sh" > /dev/null; next_daemon "$p" || printf 'action did not start '
    if grep -q LOGIN_SHELL "$DATA/state/daemon.log"; then echo action=named; else echo action=silent; fi
    webui stop > /dev/null
}
CE_OPEN="boot=started status=1 save=ok page=err: bad LOGIN_SHELL action=named"
CE_SHUT="boot=waits status=0 save=err: unlock the device first page=ok action=silent"
# The boot, the page and the Action all say the same: with the property, as before; before the unlock; by the folder alone
t_ce_all_say_open_by_property() { ce_state true none; expect_eq "$(ce_says)" "$CE_OPEN"; }
t_ce_all_say_locked() { ce_state "" none; expect_eq "$(ce_says)" "$CE_SHUT"; }
t_ce_all_say_open_by_folder() { ce_state "" open; expect_eq "$(ce_says)" "$CE_OPEN"; }
# All of them ask vddb_ce_ready and nothing else: with another answer put in its place they follow that one, whatever the
# property and the folder say
t_ce_one_way_of_asking() {
    r=0; echo "vddb_ce_ready() { [ -e \"$W/is-open\" ]; }" >> "$MOD/common/vddropbear.sh"
    ce_state true open; expect_eq "$(ce_says)" "$CE_SHUT" || { fail "vddb_ce_ready says no"; r=1; }
    : > "$W/is-open"
    ce_state "" locked; expect_eq "$(ce_says)" "$CE_OPEN" || { fail "vddb_ce_ready says yes"; r=1; }
    return $r
}
# The secrets move between the stores, both ways, as soon as the storage is open, also without the property; before that
# the switch is refused and nothing moves
t_ce_move_without_property() {
    one="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBERERERERERERERERERERERERERERERERERERERERER one@example"
    r=0; cfg START_IN_BFU=0 PORT=2299; mkdir -p "$CE"; echo "$one" > "$CE/authorized_keys"
    at() { # property folder, the switch, its answer, the store with the key, the one without it
        ce_state "$1" "$2"
        expect_eq "$(webui_in "$(printf 'START_IN_BFU=%s\nPORT=2299' "$3")" set-config)" "$4" || { fail "$2: START_IN_BFU=$3"; r=1; }
        expect_eq "$(cat "$5/authorized_keys" 2>/dev/null)" "$one" && [ ! -e "$6/authorized_keys" ] || { fail "$2: START_IN_BFU=$3: the key is not in $5 alone"; r=1; }
    }
    at "" locked 1 "err: unlock the device first" "$CE" "$DE"
    at "" open 1 ok "$DE" "$CE"
    [ $r = 0 ] || return 1
    at "" locked 0 "err: unlock the device first" "$DE" "$CE"
    at "" open 0 ok "$CE" "$DE"
    return $r
}
# What an earlier switch left on the DE store goes to the encrypted one once that is open, by the property as by the
# folder, and stays where it is before
t_ce_leftovers_without_property() {
    r=0; cfg PORT=2299 START_IN_BFU=0; mkdir -p "$CE" "$DE"; echo "made-up key in use" > "$CE/authorized_keys"
    row() { # moved or not, property, folder
        ce_state "$2" "$3"; rm -f "$CE/passwd.bak"; echo "made-up leftover" > "$DE/passwd"
        (MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config; vddb_clear_de_leftovers)
        [ ! -e "$DE/passwd" ] || echo "on DE: $(cat "$DE/passwd")" > "$W/where"
        [ ! -e "$CE/passwd.bak" ] || echo "on CE: $(cat "$CE/passwd.bak")" >> "$W/where"
        expect_eq "$(cat "$W/where")" "$1: made-up leftover" || { fail "property [$2], folder $3"; r=1; }
        rm -f "$W/where"
    }
    row "on DE" "" locked
    row "on CE" true empty
    row "on CE" "" open
    return $r
}

# --- cases: an Action beside another start ----------------------------------------------
# start_underway <what the key maker does then> <command...>: that start has the lock, sees no server and waits in the
# middle, where it makes the host key, until somebody else tries to get the lock ($W/waiter). Its pid is in $UNDER.
start_underway() {
    rm -f "$W/midway" "$W/waiter" "$CE/hostkey_ed25519" "$DE/hostkey_ed25519"
    [ -e "$W/ln" ] || { command -v ln > "$W/ln"; cp "$B/dropbearkey" "$W/dropbearkey"; }
    printf '#!/bin/sh\nfor a; do l=$a; done\n[ "$l" != "%s" ] || [ ! -e "%s/midway" ] || : > "%s/waiter"\nexec %s "$@"\n' \
        "$DATA/state/start.lock" "$W" "$W" "$(cat "$W/ln")" > "$STUB/ln"; chmod 755 "$STUB/ln"
    { printf '#!/bin/sh\nif [ "$1" = -t ] && [ ! -e "%s/midway" ]; then\n: > "%s/midway"; n=0\n' "$W" "$W"
      printf 'while [ ! -e "%s/waiter" ] && [ $n -lt 300 ]; do sleep 0.1; n=$((n + 1)); done\n%s\nfi\n' "$W" "$1"
      sed 1d "$W/dropbearkey"; } > "$B/dropbearkey"
    shift; "$@" > /dev/null 2>&1 & UNDER=$!
    wait_for '[ -e "$W/midway" ]' || { fail "the first start did not begin"; return 1; }
}
met() { [ -e "$W/waiter" ] || { fail "nobody waited for the lock"; return 1; }; }
count() { cat "$FAKE/started" 2>/dev/null | wc -l | tr -d ' '; }
# action_runs <text>: that is what an Action says of the server that runs now
action_runs() {
    printf '%s\n' "$1" | grep -q '^VD Dropbear is .*running\.$' && expect_has "$1
" "  pid    : $(listener)
" || { fail "Action says: $1"; return 1; }
}

# Action finds the server stopped while a start of the page or of the boot is on its way: it leaves the server of that start
# alone, reports it as running, ends with 0 and gives the lock back
t_action_leaves_started_server() {
    r=0; cfg PORT=2299 START_IN_BFU=1
    for c in "$WEBUI start" "$MOD/service.sh"; do
        n=$(count); start_underway : sh $c || return 1
        out=$(sh "$MOD/action.sh"); rc=$?; wait "$UNDER"; met || return 1
        expect_eq "$(($(count) - n))" 1 || { fail "${c##*/}: the port was closed and the server replaced"; r=1; }
        expect_eq "$rc" 0 || r=1
        action_runs "$out" || r=1
        alive "$(listener)" || { fail "${c##*/}: no server"; r=1; }
        settled || { fail "${c##*/}: start.lock left behind"; r=1; }
        webui stop > /dev/null
    done
    return $r
}
# Whoever asks for a restart gets one, also when another start was on its way: Restart and Start of the page, the boot
t_restart_beside_a_start() {
    r=0; cfg PORT=2299 START_IN_BFU=1
    for c in "$WEBUI restart" "$WEBUI start" "$MOD/service.sh"; do
        n=$(count); start_underway : sh "$WEBUI" start || return 1
        sh $c > /dev/null 2>&1; wait "$UNDER"; settled; met || return 1
        expect_eq "$(($(count) - n))" 2 || { fail "$c: the server was not replaced"; r=1; }
        expect_eq "$(fake_pids)" "$(listener)" || r=1
        webui stop > /dev/null
    done
    return $r
}
# The start before it failed: Action starts the server
t_action_after_failed_start() {
    cfg PORT=2299 START_IN_BFU=1
    start_underway 'echo "made-up keygen failure" >&2; exit 1' sh "$WEBUI" start || return 1
    out=$(sh "$MOD/action.sh"); rc=$?; wait "$UNDER"; met || return 1
    expect_has "$(cat "$DATA/state/daemon.log")" "made-up keygen failure" || return 1
    expect_eq "$rc" 0 && expect_eq "$(count)" 1 && action_runs "$out" && { alive "$(listener)" || fail "no server"; }
}
# The start before it came up and its server died before Action has the lock: Action starts it again
t_action_after_server_died() {
    cfg PORT=2299 START_IN_BFU=1; c=$(command -v cp)
    # the first start copies its config to config.good once its server is up, with the lock still held
    cat > "$W/cp.new" <<EOF
#!/bin/sh
case "\$*" in *config.good.new*) if [ ! -e "$W/died" ]; then
    p=\$(cat "$FAKE/started"); echo "\$p" > "$W/died"; kill -9 "\$p"
    while [ "\$(cat "/proc/\$p/comm" 2>/dev/null)" = vddropbear ]; do sleep 0.1; done
fi ;; esac
exec $c "\$@"
EOF
    chmod 755 "$W/cp.new"; mv "$W/cp.new" "$STUB/cp"
    start_underway : sh "$WEBUI" start || return 1
    out=$(sh "$MOD/action.sh"); rc=$?; wait "$UNDER"; met || return 1
    [ -s "$W/died" ] || { fail "the first server did not die"; return 1; }
    expect_eq "$rc" 0 && expect_eq "$(count)" 2 && action_runs "$out" && { alive "$(listener)" || fail "no server"; }
}

# --- cases: the entries of LISTEN_ADDRESSES are text ------------------------------------
# text_files: a folder with files that the entries below would match as patterns
text_files() { mkdir "$W/files"; for _f in 1 2 : 7:22 192.0.2.9 192.0.2.9:2200; do : > "$W/files/$_f"; done; }
# in_files <on|off> <function...>: called in that folder with file name matching on or off; what it prints is in $W/said, and
# whether matching is on afterwards is the answer
in_files() { (
    cd "$W/files"; MODDIR=$MOD; . "$MOD/common/vddropbear.sh"; vddb_load_config
    [ "$1" = on ] || set -f
    shift; "$@" > "$W/said"
    case $- in *f*) echo off ;; *) echo on ;; esac
); }
# vddb_build_args: each entry becomes one -p, as written, and the caller's matching stays as it was
t_listen_args_text() {
    r=0; text_files
    while read -r v w; do
        cfg PORT=2299 LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES='$v'"
        for m in on off; do
            expect_eq "$(in_files $m vddb_build_args)" $m || { fail "$v: matching afterwards"; r=1; }
            expect_eq "$(sed -n '/^-p$/{n;p;}' "$W/said" | tr '\n' ' ')" "$w " || { fail "$v, matching $m"; r=1; }
        done
    done <<'ROWS'
[::1] [::1]:2299
[2001:db8::7]:22 [2001:db8::7]:22
* *:2299
? ?:2299
[12] [12]:2299
192.0.2.?:2200 192.0.2.?:2200
192.0.2.5,[::1],*,[2001:db8::7]:22 192.0.2.5:2299 [::1]:2299 *:2299 [2001:db8::7]:22
ROWS
    return $r
}
# A start from such a folder gives the server the entries as written, by Action and by the page
t_listen_start_text() {
    text_files; cfg PORT=2299 LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES='[::1],*,[2001:db8::7]:22'"
    for c in "$MOD/action.sh" "$WEBUI restart"; do
        p=$(listener); (cd "$W/files" && sh $c > /dev/null); next_daemon "$p" || { fail "$c: no start"; return 1; }
        expect_has "$(last_argv | tr '\n' ' ')" "-p [::1]:2299 -p *:2299 -p [2001:db8::7]:22 -F " || { fail "$c"; return 1; }
    done
}
# vddb_missing_binds and the page's status: an entry that is no address is not judged, and no file is named in its place; an
# address that is missing still is
t_listen_missing_text() {
    r=0; text_files; cfg PORT=2299; webui restart > /dev/null; next_daemon "" || { fail "no start"; return 1; }
    while read -r v w; do
        [ "$w" != - ] || w=""
        cfg PORT=2299 "LISTEN_ADDRESSES='$v'"
        for m in on off; do
            expect_eq "$(in_files $m vddb_missing_binds)" $m || { fail "$v: matching afterwards"; r=1; }
            expect_eq "$(cat "$W/said")" "$w" || { fail "$v, matching $m"; r=1; }
        done
        s=$(cd "$W/files" && webui status)
        expect_eq "$(printf '%s\n' "$s" | sed -n 's/^listen_missing=//p')" "$w" || { fail "$v: status"; r=1; }
        expect_eq "$(printf '%s\n' "$s" | sed -n 's/^listen=//p')" "loopback,$v port 2299" || { fail "$v: status"; r=1; }
    done <<'ROWS'
192.0.2.? -
* -
[::1],[2001:db8::7]:22 -
192.0.2.?,192.0.2.10 192.0.2.10:2299
ROWS
    return $r
}
# vddb_listen_summary without the missing ones: the others as written, and the caller's matching stays as it was
t_listen_summary_text() {
    r=0; text_files; cfg PORT=2299 "LISTEN_ADDRESSES='[::1],192.0.2.10,*,192.0.2.?'"
    for m in on off; do
        expect_eq "$(in_files $m vddb_listen_summary 192.0.2.10:2299)" $m || { fail "matching was $m before"; r=1; }
        expect_eq "$(cat "$W/said")" "loopback,[::1],*,192.0.2.? port 2299" || { fail "matching $m"; r=1; }
        expect_eq "$(in_files $m vddb_listen_summary)" $m || { fail "without an argument: matching was $m before"; r=1; }
        expect_eq "$(cat "$W/said")" "loopback,[::1],192.0.2.10,*,192.0.2.? port 2299" || { fail "without an argument, matching $m"; r=1; }
    done
    return $r
}
# Action, called in such a folder, judges the addresses of the server's own command line as text (it is read under VDDB_ROOT
# first): none that only a file's name spells is called missing
t_action_listen_text() {
    real_daemon || return $?
    r=0; text_files; : > "$W/files/192.0.2.9:$P1"
    cfg "PORT=$P1" LISTEN_IPV6=0; webui restart > /dev/null; p=$(listener); mkdir -p "$ROOT/proc/$p"
    printf '%s\0' vddropbear -p "127.0.0.1:$P1" -p "192.0.2.?:$P1" -p "[::1]:$P1" -p "*:$P1" -F > "$ROOT/proc/$p/cmdline"
    expect_eq "$(cd "$W/files" && acts)" "127.0.0.1:$P1, 192.0.2.?:$P1, [::1]:$P1, *:$P1" || r=1
    expect_not "$(cat "$W/act")" "could not listen" || { fail "$(grep 'could not' "$W/act")"; r=1; }
    kill "$BLOCK"; return $r
}

# --- cases: the lists of the store in use, a field typed in while its answer is on the way (F46, F47) -----------
# two_stores: a key and an account in the store for after the first unlock, others in the one for before it
two_stores() { keys "$KA"; accounts root; ( CE=$DE; keys "$KC" "$KD"; accounts shell tester ); }
# for the page's JS: both lists as they are shown (a key by its comment, a list without rows by its text), what each store
# holds; byHandTo(0 or 1): both stores as at first and START_IN_BFU changed in the config by hand (a save on the page would
# carry the secrets over, t_bfu_toggle_moves_secrets; a start clears the store before the unlock when it is not used);
# held(verb): the next answer to that verb waits: .ran = its command has ended, .go() = hand the answer over
STORES_JS='
const LISTS = `JSON.stringify(["#keyList","#pwList"].map(s=>[...document.querySelectorAll(s+" li")].map(e=>{const m=e.querySelector(".mono"); return m?m.textContent.split(" ").pop():e.textContent.trim();})))`;
const lists = async () => JSON.parse(await ev(LISTS)), listsAre = l => LISTS + "===" + J(J(l));
const IN_CE = [["one@example"], ["root"]], IN_DE = [["three@example", "four@example"], ["shell", "tester"]];
const FILES = [CE, DATA + "/secret"].flatMap(d => ["authorized_keys", "passwd"].map(f => [d + "/" + f, read(d + "/" + f)]));
const byHandTo = (bfu, more) => { FILES.forEach(([f, v]) => fs.writeFileSync(f, v, { mode: 0o600 })); byHand({ PORT: "2299", ...more, START_IN_BFU: bfu }); };
const errors = r => r.toasts.filter(x => x.err).map(x => x.text);
const plain = r => r.toasts.map(x => x.text);
const held = v => { const h = { ran: false }; HOLD[v] = { then: ok => { h.ran = true; h.go = ok; delete HOLD[v]; } }; return h; };
'
page_stores() { { printf '%s\n' "$STORES_JS"; cat; } | page_form; }

# F46: START_IN_BFU is changed by hand while the page is open and then another setting is saved there: the lists show what the
# store in use holds, both ways, also when the restart after it fails; and after the page itself switched the store
t_webui_page_lists_after_save() {
    two_stores; cfg PORT=2299
    page_stores <<'JS'
page(async () => {
  check("opened", await lists(), IN_CE); await tab("settings"); const save = async () => { await flip("GATEWAY_PORTS"); return press("#btnSave"); };
  byHandTo("1"); let r = await save(); check("1 by hand: said", plain(r), [EN.toast_saving]); check("1 by hand", await lists(), IN_DE);
  await flip("START_IN_BFU"); r = await press("#btnSave"); check("off on the page: said", plain(r), [EN.toast_saving]);
  check("off on the page: carried over and listed", [read(CE + "/authorized_keys") === FILES[2][1], await lists()], [true, IN_DE]);
  byHandTo("0"); await save(); check("0 by hand", await lists(), IN_CE);
  FAIL.restart = [1, "err: start failed\n"]; byHandTo("1"); r = await save(); delete FAIL.restart;
  check("the restart failed: said", errors(r), [EN.err_start]); check("the restart failed", await lists(), IN_DE);
});
JS
}
# F46: the save is written, and the config cannot be read back after it: the lists are those of the store in use all the same
t_webui_page_lists_after_save_unread_config() {
    two_stores; cfg PORT=2299
    page_stores <<'JS'
page(async () => {
  await tab("settings"); byHandTo("1"); await flip("GATEWAY_PORTS"); const h = held("restart"); await ev("__toasts.length=0"); await click("#btnSave"); await until(() => h.ran, "the restart");
  FAIL["get-config"] = [1, ""]; h.go(); await quiet(); delete FAIL["get-config"];
  check("the test saved, and the page says that something failed", [worth("GATEWAY_PORTS"), (await ev("__toasts")).some(x => x.err)], ["1", true]); check("the lists", await lists(), IN_DE);
});
JS
}
# F46: START_IN_BFU is changed by hand while the page is open. Restart and Start make the server take the other store, and
# the lists show what it holds; nothing new is said
t_webui_page_lists_after_restart() {
    two_stores; cfg PORT=2299
    page_stores <<'JS'
page(async () => {
  check("opened", await lists(), IN_CE); let bfu = "0";
  for (const [b, msg] of [["#btnRestart", EN.toast_restarting], ["#btnStart", EN.toast_starting]]) for (let i = 0; i < 2; i++) {
    bfu = bfu === "1" ? "0" : "1"; byHandTo(bfu); const r = await press(b);
    check(b + ", START_IN_BFU=" + bfu + ": said", plain(r), [msg]);
    check(b + ", START_IN_BFU=" + bfu + ": the server's store", argv().includes(" -r " + (bfu === "1" ? DATA + "/secret" : CE) + "/"));
    check(b + ", START_IN_BFU=" + bfu, await lists(), bfu === "1" ? IN_DE : IN_CE);
  }
});
JS
}
# F46: the same when the server does not come up, or is switched off in the config: the store in use is another one all the same
t_webui_page_lists_after_failed_start() {
    daemon_first "echo 'No listening ports available.' >&2; exit 1"
    sed 's/^  sleep) .*/  sleep) exec sleep 0.02 ;;/' "$B/toybox" > "$W/toybox.new"; cat "$W/toybox.new" > "$B/toybox"    # nothing comes up here: no long wait for it
    two_stores; cfg PORT=2299
    page_stores <<'JS'
page(async () => {
  let bfu = "0";
  for (const [b, on, msg] of [["#btnRestart", "1", EN.err_start], ["#btnStart", "1", EN.err_start], ["#btnRestart", "0", EN.err_disabled], ["#btnStart", "0", EN.err_disabled]]) {
    bfu = bfu === "1" ? "0" : "1"; byHandTo(bfu, { ENABLED: on }); const r = await press(b), w = b + ", ENABLED=" + on + ", START_IN_BFU=" + bfu;
    check(w + ": said", errors(r), [msg]); check(w, await lists(), bfu === "1" ? IN_DE : IN_CE);
  }
});
JS
}
# F46: a list that cannot be read after a save, a restart or a start says so as when the page is opened: not empty, not the
# rows of before; the other list is right, and the next time it can be read it is there again
lists_unread() {
    two_stores; cfg PORT=2299
    { echo "const BUTTONS = '$1'.split(' ');"; cat <<'JS'
page(async () => {
  if (EN.status_unavailable === EN.keys_empty || EN.status_unavailable === EN.pw_empty) throw new Error("the sample texts are the same");
  let bfu = "0"; await tab(BUTTONS[0] === "#btnSave" ? "settings" : "status");
  const go = async b => { bfu = bfu === "1" ? "0" : "1"; byHandTo(bfu); if (b === "#btnSave") await flip("GATEWAY_PORTS"); return press(b); };
  for (const b of BUTTONS) for (const [i, v] of ["list-keys", "list-pw"].entries()) {
    FAIL[v] = [1, ""]; const r = await go(b); delete FAIL[v]; const want = (bfu === "1" ? IN_DE : IN_CE).slice(); want[i] = [EN.status_unavailable];
    check(b + ", " + v + " failed", await lists(), want); check(b + ", " + v + " failed: an error is shown", errors(r).length > 0);
    await go(b); check(b + ", " + v + " works again", await lists(), bfu === "1" ? IN_DE : IN_CE);
  }
});
JS
    } | page_stores
}
t_webui_page_lists_unread_after_save() { lists_unread "#btnSave"; }
t_webui_page_lists_unread_after_restart() { lists_unread "#btnRestart #btnStart"; }
# F46: text in the fields of the Keys tab and of the accounts that is not sent yet stays through a save after which another
# store is in use, a restart and a start
t_webui_page_lists_typed_kept() {
    two_stores; cfg PORT=2299
    page_stores <<'JS'
page(async () => {
  const key = "ssh-ed25519 AAAA half a key\n# and a note", pw = "typed password 1";
  await tab("keys"); await type("#newKey", key, true); await tab("pw"); await ev(`(s=>{s.value="shell"; s.dispatchEvent(new Event("change",{bubbles:true}));})(${el("#pwUser")})`); await fillPw(pw);
  const now = async () => [await val("#newKey"), await val("#pwUser"), await val("#pwPass"), await val("#pwPass2"), await ev(el("#btnSetPw") + ".disabled")], typed = [key, "shell", pw, pw, false];
  check("the test typed", await now(), typed);
  await tab("settings"); byHandTo("1"); await flip("GATEWAY_PORTS"); await press("#btnSave"); check("saved, the other store: the lists", await lists(), IN_DE); check("saved, the other store", await now(), typed);
  await tab("status"); for (const [b, bfu] of [["#btnRestart", "0"], ["#btnStart", "1"]]) { byHandTo(bfu); await press(b); check(b, await now(), typed); }
});
JS
}
# F46: the lists are asked for when the page opens, and those answers come only after START_IN_BFU was changed by
# hand and a save has read the lists again: the newer ones stay, also when the late answer is a failure, and through a change of the language
lists_late() {
    two_stores; cfg PORT=2299
    { echo "const FAILED = $1;"; cat <<'JS'
page(async () => {
  const h = [held("list-keys"), held("list-pw")], n = CMDS.length; if (FAILED) FAIL["list-keys"] = FAIL["list-pw"] = [1, ""];
  await send("Page.navigate", { url: "https://webui.example.com/index.html?late" }); await until(() => h.every(x => x.ran), "both reads"); delete FAIL["list-keys"]; delete FAIL["list-pw"];
  await until(() => ["status", "get-config"].every(v => CMDS.slice(n).some(c => c.verb === v && c.done)), "the other answers"); await until('!!document.querySelector("#fields input") && !document.querySelector("#btnSave").disabled', "the form");
  check("nothing listed yet", (await lists()).flat().some(x => IN_CE.flat().includes(x)), false);
  await tab("settings"); byHandTo("1"); await flip("GATEWAY_PORTS"); await click("#btnSave"); await until(listsAre(IN_DE), "the lists after the save"); await until('!document.querySelector("#btnSave").disabled', "the end of the save");
  h.forEach(x => x.go()); await quiet(); check("after the late answers", await lists(), IN_DE);
  await language("de"); check("in another language", await lists(), IN_DE);
});
JS
    } | page_stores
}
t_webui_page_lists_late_answer() { lists_late false; }
t_webui_page_lists_late_failure() { lists_late true; }

# F47: the next key is pasted while the first one is being added: in its place, or below it. The box keeps it, and the next
# tap adds it
t_webui_page_key_pasted_meanwhile() {
    { printf 'const K = %s;\n' "[\"$KA\",\"$KB\",\"$KC\",\"$KD\"]"; cat <<'JS'
page(async () => {
  await tab("keys"); const stored = () => read(CE + "/authorized_keys").split("\n").filter(Boolean);
  for (const [what, first, next, before, after] of [["in its place", K[0], K[1], K.slice(0, 1), K.slice(0, 2)], ["below it", K[2], K[2] + "\n" + K[3], K.slice(0, 3), K]]) {
    await type("#newKey", first, true); await ev("__toasts.length=0"); const h = held("add-key"); await click("#btnAddKey"); await until(() => h.ran, "add-key");
    await type("#newKey", next, true); h.go(); await until("__toasts.length>0", "an answer"); await quiet();
    check(what + ": said", await ev("__toasts"), [{ text: EN.toast_key_added, err: false }]); check(what + ": stored", stored(), before); check(what + ": the box", await val("#newKey"), next);
    await type("#newKey", next, true); await press("#btnAddKey"); check(what + ": the next tap", [stored(), await val("#newKey")], [after, ""]);
  }
});
JS
    } | page_stores
}
# F47, stays: "added" empties a box that was not touched, with all its lines; a key that is refused leaves it, by the page,
# by the backend, in a paste whose first key was added, and what was typed in the meantime too
t_webui_page_key_box_after_answer() {
    { printf 'const K = %s;\n' "[\"$KA\",\"$KB\",\"$KC\"]"; cat <<'JS'
page(async () => {
  await tab("keys"); const add = async v => { await type("#newKey", v, true); return press("#btnAddKey"); }, n = () => read(CE + "/authorized_keys").split("\n").filter(Boolean).length;
  let r = await add("# mine\n" + K[0] + "\n\n" + K[1] + "  \n"); check("two keys and a note", [plain(r)[0], n(), await val("#newKey")], [EN.toast_key_added, 2, ""]);
  const half = K[2].slice(0, 40), twice = K[2] + "\nrestrict " + K[0];
  r = await add(half); check("not a whole key", [errors(r), n(), await val("#newKey")], [[EN.keys_invalid], 2, half]);
  r = await add(twice); check("the second one refused", [errors(r).length, n(), await val("#newKey")], [1, 3, twice]);
  await type("#newKey", "restrict " + K[1], true); await ev("__toasts.length=0"); const h = held("add-key"); await click("#btnAddKey"); await until(() => h.ran, "add-key");
  await type("#newKey", half, true); h.go(); await until("__toasts.length>0", "an answer"); await quiet(); check("refused, typed meanwhile", [(await ev("__toasts")).map(x => x.err), n(), await val("#newKey")], [[true], 3, half]);
});
JS
    } | page_stores
}
# F47: the same for the password of an account: the next account and its password, typed while the first one is being stored,
# stay and can be stored; a first field typed anew stays when the second one is not yet
t_webui_page_pw_typed_meanwhile() {
    page_stores <<'JS'
page(async () => {
  await tab("pw"); const one = "first password 1", two = "second password 2", three = "third password 3", off = () => ev(el("#btnSetPw") + ".disabled");
  const user = u => ev(`(s=>{s.value=${J(u)}; s.dispatchEvent(new Event("change",{bubbles:true}));})(${el("#pwUser")})`);
  const during = async (p, f) => { await fillPw(p); await ev("__toasts.length=0"); const h = held("set-pw"); await click("#btnSetPw"); await until(() => h.ran, "set-pw"); await f(); h.go(); await until("__toasts.length>0", "an answer"); await quiet(); };
  await during(one, async () => { await user("shell"); await fillPw(two); });
  check("the first one", [await ev("__toasts"), storedFor("root", one)], [[{ text: EN.toast_pw_set.replace("${user}", "root"), err: false }], true]);
  check("the fields", [await val("#pwUser"), await val("#pwPass"), await val("#pwPass2"), await off()], ["shell", two, two, false]);
  await fillPw(two); await ev("__toasts.length=0"); await click("#btnSetPw"); await until("__toasts.length>0", "an answer"); await quiet(); check("the second one", [storedFor("root", one), storedFor("shell", two)], [true, true]);
  await during(one, () => type("#pwPass", three, true)); check("only the first field", [await val("#pwPass"), await off()], [three, true]);
});
JS
}
# F47, stays: fields nobody touched are empty after "Password set", the hint and the button are those of empty fields
t_webui_page_pw_emptied() {
    page_run <<'JS'
page(async () => {
  await tab("pw"); const p = "first password 1", r = await setPw(p); check("stored", [r.toasts.map(x => x.err), storedFor("root", p)], [[false], true]);
  check("the fields", [await val("#pwPass"), await val("#pwPass2"), await shown("#pwHint"), await ev(el("#btnSetPw") + ".disabled")], ["", "", EN.pw_hint_min, true]);
});
JS
}

# --- cases: the update message closed with x, a page opened during a run (F26, F29) -----------------------------
# for the case's JS. LOUD: the last progress shown, RESUME: the last message that offered "Resume" (the page reports each
# message to onState once it is painted); over(): the updater has ended with that version and gave its lock back
UPD_SEEN="var LOUD = '', RESUME = ''; Object.defineProperty(globalThis, 'localStorage', { value: { getItem: function () { return null; }, setItem: function () {} } });
VDLU.init({ onState: function (j, o) { if (shown() && !o.kind) LOUD = line(); if (button(/^Resume\$/)) RESUME = line(); } });
var ENDED = /^(OK|Resume|Retry|Close)\$/i;
function x() { shown().querySelector('[data-r=close]').fire('click'); }
function engine(verb) { return shell(\"VDLU_DIR='\" + VD + \"' MODULE_DIR='\" + MD + \"' MODID=vddropbear sh '\" + MD + \"/vdlu/update.sh' \" + verb + ' >/dev/null 2>&1 &'); }
function over(v) { return journal().target === v && /^(DONE|ERROR|PENDING_REBOOT)\$/.test(journal().state) && !there(VD + '/lock.d'); }
function polls(n) { var p = POLLS; return until(function () { return POLLS - p >= n; }, 5000); }"
upd_seen() { { printf '%s\n' "$UPD_SEEN"; cat; } | upd_page "$@"; }
# upd_with_so: the feed's version 2 brings a file that is swapped in at the next boot too
upd_with_so() { mkdir -p "$W/v2/app/zygisk"; echo so > "$W/v2/app/zygisk/x.so"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 2; }

# F26: closed with x the message stays closed through every step of the run, a change of the language too, and how the run
# ended is shown again, whichever end that is. starting: closed before the updater has said a word
upd_closed() {
    upd_setup || return 1
    case $1 in reboot) upd_with_so ;; deferred) vpolicy mobile ;; esac
    out=$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  hold('manifest'); if (AT !== 'deferred') hold('blobs', sha('new1.txt'));
  if (AT === 'error') fs.unlinkSync(W + '/feed/blobs/' + sha('new2.txt'));
  VDLU.startUpdate(); if (AT !== 'starting' && !await until(function () { return /^Analyzing/.test(line()); })) return bye('setup: ' + line());
  x(); LOUD = ''; await until(function () { return journal().state === 'DIFFING'; }); await polls(5); VDLU.applyI18n({}); go('manifest');
  if (AT !== 'deferred') { if (!await until(function () { return /new1/.test(rd(VD + '/journal.json').split('"items"')[0]); })) return bye('setup: no download'); await polls(5); }
  if (AT === 'cancelled') fs.writeFileSync(VD + '/cancel', '');
  say(LOUD || line() ? 'back: ' + (LOUD || line()) : 'stays closed'); go('blobs');
  await until(function () { return button(ENDED); }); if (LOUD) say('back: ' + LOUD); bye(line());
})();
JS
    } | upd_seen)
    case $1 in done|starting) _w='v2 applied · all verified' ;; reboot) _w='v2 applied (live)' ;; error) _w='Error · fetch failed' ;; cancelled) _w='Cancelled · ' ;; deferred) _w='Download deferred · ' ;; esac
    case "$out" in "stays closed
$_w"*) ;; *) fail "expected [stays closed, $_w...] got [$out]" ;; esac
}
t_vdlu_page_closed_stays_closed() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_closed done starting reboot error cancelled deferred
}
# F26: "Update now" during the run brings the closed message back, and no second run is started
t_vdlu_page_closed_update_now() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1
    expect_eq "$(upd_seen <<'JS'
(async function () {
  var p = el(), runs = 0; body.appendChild(p); await VDLU.mountUpdatesPanel(p); var now2 = p.querySelector('[data-a=run]');
  ASK = function (cmd) { if (/update\.sh' (run|resume) /.test(cmd)) runs++; return null; };
  hold('blobs', sha('new1.txt')); now2.fire('click'); if (!await until(function () { return /new1/.test(line()); })) return bye('setup: ' + line());
  x(); say(line() || 'closed'); now2.fire('click'); await until(function () { return line(); }, 2000); await polls(3); say(line().split(' ')[0]);
  go('blobs'); await until(function () { return button(ENDED); }); say(line()); bye(runs + ' run');
})();
JS
)" "closed
Downloading
v2 applied · all verified
1 run"
}
# F26: the message closed with x is that of a run that has ended, or the offer to go on with an earlier one: "Update now"
# starts the next run, and its progress is shown
upd_closed_end() {
    upd_setup || return 1
    if [ "$1" = offer ]; then
        upd_page <<'JS' || return 1
(async function () {
  hold('blobs', sha('new1.txt')); VDLU.startUpdate(); await until(function () { return /new1/.test(line()); });
  press(/^Cancel$/); await until(function () { return there(VD + '/cancel'); }); go('blobs'); await until(function () { return /^Cancelled/.test(line()); }); end();
})();
JS
    fi
    expect_eq "$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  var p = el(), f = W + '/feed/manifest.json'; body.appendChild(p); await VDLU.mountUpdatesPanel(p);
  if (AT === 'offer') await VDLU.onWebUIOpen(); else { fs.renameSync(f, f + '.off'); p.querySelector('[data-a=run]').fire('click'); await until(function () { return button(ENDED); }); fs.renameSync(f + '.off', f); }
  say(line().split(' ')[0]); if (!shown()) return end(); x(); say(line() || 'closed'); LOUD = '';
  hold('blobs', sha('new2.txt')); p.querySelector('[data-a=run]').fire('click'); await until(function () { return /new2/.test(line()); }, 8000);
  say(/^Downloading/.test(line()) ? 'Downloading' : 'journal: ' + journal().state + ', the page shows: ' + (line() || 'nothing')); go('blobs'); await until(function () { return button(ENDED); }); bye(line());
})();
JS
    } | upd_seen)" "$([ "$1" = offer ] && echo Pending || echo Error)
closed
Downloading
v2 applied · all verified"
}
t_vdlu_page_closed_end_update_now() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_closed_end verdict offer
}

# F29: a page opened during a run, closed and opened again during the same one, follows it and shows its end; "Resume" is
# never offered. boot: the run of the boot, with "on open" switched on; user: the one this page's first visit started;
# comparing: both visits before the version is known
upd_opened() {
    upd_setup || return 1; _at=Downloading; [ "$1" != comparing ] || _at=Analyzing
    [ "$1" != boot ] || echo auto_on_webui_open=1 >> "$VD/config"
    _js="var AT = '$1', STEP = /^$_at/;"
    out=$({ echo "$_js"; cat <<'JS'
(async function () {
  hold(AT === 'comparing' ? 'manifest' : 'blobs');
  if (AT === 'boot') { engine('boot'); await until(function () { return journal().state === 'FETCHING'; }); await VDLU.onWebUIOpen(); } else VDLU.startUpdate();
  await until(function () { return STEP.test(line()); }, 8000); bye('first: ' + (STEP.test(line()) ? 'follows' : line()) + (RESUME && ', offered: ' + RESUME));
})();
JS
    } | upd_seen
    { echo "$_js"; cat <<'JS'
(async function () {
  await VDLU.onWebUIOpen(); await until(function () { return STEP.test(line()); }, 8000); await polls(25);
  say('again: ' + (STEP.test(line()) ? 'follows' : line())); go('manifest'); go('blobs');
  await until(function () { return button(ENDED); }); bye(line() + (RESUME && ', offered: ' + RESUME));
})();
JS
    } | upd_seen)
    expect_eq "$out" "first: follows
again: follows
v2 applied · all verified"
}
t_vdlu_page_opened_in_run() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened boot user comparing
}
# F29: the page is opened and reads that files are being downloaded; until it asks for the lock the run has ended. Its end is
# shown, no "Pending update ... resumable"
upd_opened_ended() {
    upd_setup || return 1; [ "$1" != reboot ] || upd_with_so
    out=$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  hold('blobs', sha('new1.txt')); if (AT === 'error') fs.unlinkSync(W + '/feed/blobs/' + sha('new2.txt')); engine('run');
  if (!await until(function () { return journal().state === 'FETCHING' && journal().current === 'new1.txt'; })) return bye('setup: no download');
  var met = false; ASK = function (cmd) { if (met || !/lock\.d/.test(cmd)) return null;
    met = true; go('blobs'); return until(function () { return over(2); }).then(function () { return shell(cmd); }); };
  await VDLU.onWebUIOpen(); await until(function () { return button(ENDED); }, 3000); say(met ? journal().state : 'never asked'); bye(line());
})();
JS
    } | upd_seen)
    case $1 in done) _w='DONE
v2 applied · all verified' ;; error) _w='ERROR
Error · fetch failed' ;; reboot) _w='PENDING_REBOOT
v2 applied (live)' ;; esac
    case "$out" in "$_w"*) ;; *) fail "expected [$_w] got [$out]" ;; esac
}
t_vdlu_page_opened_ended_same_moment() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_ended done error reboot
}
# F29: the page is opened when the run has its lock and has not written its first word: the journal is still that of the run
# before (done, cancelled, failed) or there is none. The run is followed to its end, "Resume" is not offered for it
upd_opened_early() {
    upd_setup || return 1; _f=$(PATH=${PATH#"$STUB:"}; command -v find)
    case $1 in
    none) rm "$VD/journal.json" ;;
    cancelled) : > "$W/hold-blobs"; ( veng run >/dev/null 2>&1 & ); wait_for 'grep -q "\"state\":\"FETCHING\"" "$VD/journal.json"' || { fail "setup: no download"; return 1; }
        : > "$VD/cancel"; rm "$W/hold-blobs"; wait_for '[ ! -e "$VD/lock.d" ]'; grep -q '"cancelled":true' "$VD/journal.json" || { fail "setup: not cancelled"; return 1; } ;;
    failed) mv "$W/feed/blobs" "$W/feed/off"; veng run >/dev/null 2>&1; mv "$W/feed/off" "$W/feed/blobs"; grep -q '"state":"ERROR"' "$VD/journal.json" || { fail "setup: not failed"; return 1; } ;;
    esac
    printf '#!/bin/sh\ncase "$*" in *vdlu-tmp*) : > "%s/reached"; while [ -e "%s/hold-find" ]; do sleep 0.05; done ;; esac\nexec "%s" "$@"\n' "$W" "$W" "$_f" > "$STUB/find"; chmod 755 "$STUB/find"
    expect_eq "$(upd_seen <<'JS'
(async function () {
  hold('find'); engine('run'); if (!await until(function () { return there(W + '/reached'); }) || !lockPid()) return bye('setup: no run');
  await VDLU.onWebUIOpen(); await polls(3); go('find');
  if (!await until(function () { return over(2); })) return bye('setup: the run did not end');
  await until(function () { return /^v2/.test(line()); }, 3000); bye((line() || 'nothing is shown') + (RESUME && ', offered: ' + RESUME));
})();
JS
)" "v2 applied · all verified"
}
t_vdlu_page_opened_before_first_word() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_early done none cancelled failed
}
# F29: version 2 waits for the reboot and the user updates to version 3: all of it is downloaded while the journal still speaks of
# version 2 (update.sh, supersede_pending). A page opened in that time follows the run and shows its end
t_vdlu_page_opened_over_pending() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_setup || return 1; upd_with_so; veng run >/dev/null 2>&1
    grep -q '"target":2,.*"state":"PENDING_REBOOT"' "$VD/journal.json" || { fail "setup: nothing waits"; return 1; }
    vdlu_tree "$W/v3" 3; mkdir -p "$W/v3/app/zygisk"; echo so3 > "$W/v3/app/zygisk/x.so"; rm -rf "$W/feed"; vfeed "$W/v3" "$W/feed" 3; rm "$W/curl.log"
    expect_eq "$(upd_seen <<'JS'
(async function () {
  hold('blobs'); engine('run'); if (!await until(function () { return /blobs/.test(rd(W + '/curl.log')); })) return bye('setup: no download');
  say(journal().state + ' v' + journal().target); await VDLU.onWebUIOpen(); go('blobs');
  if (!await until(function () { return over(3); })) return bye('setup: the run did not end');
  await until(function () { return /^v3/.test(line()); }, 3000); bye((/^v3 applied/.exec(line()) || [line() || 'nothing is shown'])[0] + (RESUME && ', offered: ' + RESUME));
})();
JS
)" "PENDING_REBOOT v2
v3 applied"
}
# F29, stays: a run that is dead is offered to go on with, and that works; a check that has the lock is no run: nothing is
# shown for it, neither while it works nor after it
upd_opened_no_run() {
    upd_setup || return 1; case $1 in dead*) upd_die_at FETCHING 3 ;; unread) sed -i 's/"phase":"diff"/"phase":"commit"/' "$VD/journal.json" ;; esac
    expect_eq "$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  if (AT === 'unread') {   // an earlier update is told in the journal, whose reads get no answer; the next command does
    var lost = 0; ASK = function (c) { return /journal\.json/.test(c) && !/lock\.d/.test(c) && lost++ < 2 ? Promise.reject('timeout') : null; };
    await VDLU.onWebUIOpen(); await wait(40 * POLL); return bye((lost ? '' : 'setup: nothing lost, ') + (line() || 'nothing'));
  }
  if (AT === 'dead-check') {
    engine('run'); if (!await until(function () { return there(W + '/reached'); })) return bye('setup: not killed');
    var p = lockPid(); hold('manifest'); engine('check'); if (!await until(function () { return lockPid() && lockPid() !== p; })) return bye('setup: no check');
    await VDLU.onWebUIOpen(); say(line().replace(/ ·.*/, '')); go('manifest'); await until(function () { return !there(VD + '/lock.d'); }); await wait(40 * POLL); return bye(line().replace(/ ·.*/, ''));
  }
  if (AT === 'dead') {
    engine('run'); if (!await until(function () { return there(W + '/reached'); })) return bye('setup: not killed');
    await VDLU.onWebUIOpen(); say(line().replace(/ ·.*/, '')); press(/^Resume$/); await until(function () { return button(/^OK$/i); }); return bye(line());
  }
  hold('manifest'); engine('check'); if (!await until(function () { return there(W + '/curl.log') && lockPid(); })) return bye('setup: no check');
  await VDLU.onWebUIOpen(); await wait(40 * POLL); say(line() || 'nothing'); go('manifest'); await until(function () { return !there(VD + '/lock.d'); }); await wait(40 * POLL); bye(line() || 'nothing');
})();
JS
    } | upd_seen)" "$(case $1 in check) printf 'nothing\nnothing' ;; unread) echo nothing ;; dead-check) printf 'Pending update\nPending update' ;; *) printf 'Pending update\nv2 applied · all verified' ;; esac)"
}
# the boot finds nothing new, or no network, and leaves no journal: a page opened before its first word says nothing of it,
# also when it reads the boot's last word before the journal goes (slow: that word stays for a while)
upd_opened_idle_boot() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; _f=$(PATH=${PATH#"$STUB:"}; command -v find)
    case $1 in none*) rm "$VD/journal.json" ;; esac
    case $1 in *offline*) printf '#!/bin/sh\nexit 6\n' > "$STUB/curl"; chmod 755 "$STUB/curl" ;; esac
    case $1 in *slow) _r=$(PATH=${PATH#"$STUB:"}; command -v rm); printf '#!/bin/sh\ncase "$*" in *journal.json*) sleep 1 ;; esac\nexec "%s" "$@"\n' "$_r" > "$STUB/rm"; chmod 755 "$STUB/rm" ;; esac
    printf '#!/bin/sh\ncase "$*" in *vdlu-tmp*) : > "%s/reached"; while [ -e "%s/hold-find" ]; do sleep 0.05; done ;; esac\nexec "%s" "$@"\n' "$W" "$W" "$_f" > "$STUB/find"; chmod 755 "$STUB/find"
    expect_eq "$(upd_seen <<'JS'
(async function () {
  hold('find'); engine('boot'); if (!await until(function () { return there(W + '/reached'); }) || !lockPid()) return bye('setup: no run');
  await VDLU.onWebUIOpen(); say(line()); await polls(3); go('find');
  var end = '', look = function () { if (/^(Error|Up to date|Pending)/.test(line())) end = line(); };
  if (!await until(function () { look(); return !there(VD + '/lock.d'); })) return bye('setup: the run did not end');
  var p = POLLS; await until(function () { look(); return POLLS - p >= 16; }, 5000);
  bye((end || line() || 'nothing is shown') + (RESUME ? ', offered: ' + RESUME : ''));
})();
JS
)" "Starting…
nothing is shown"
}
t_vdlu_page_opened_idle_boot() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_idle_boot done none done-offline none-offline done-offline-slow none-offline-slow
}
t_vdlu_page_opened_without_run() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_no_run dead check dead-check unread
}
# the same when the page is opened a moment later, while the boot asks the feed
upd_opened_idle_diffing() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1
    case $1 in none*) rm "$VD/journal.json" ;; esac
    case $1 in *offline*) printf '#!/bin/sh\nwhile [ -e "%s/hold-manifest" ]; do sleep 0.05; done\nexit 6\n' "$W" > "$STUB/curl"; chmod 755 "$STUB/curl" ;; esac
    expect_eq "$(upd_seen <<'JS'
(async function () {
  hold('manifest'); engine('boot'); if (!await until(function () { return journal().state === 'DIFFING' && lockPid(); })) return bye('setup: no run');
  await VDLU.onWebUIOpen(); await polls(3); go('manifest');
  var end = '', look = function () { if (/^(Error|Up to date|Pending|No response)/.test(line())) end = line(); };
  if (!await until(function () { look(); return !there(VD + '/lock.d'); })) return bye('setup: the run did not end');
  var p = POLLS; await until(function () { look(); return POLLS - p >= 16; }, 5000);
  bye(end || line() || 'nothing is shown');
})();
JS
)" "nothing is shown"
}
t_vdlu_page_opened_idle_boot_diffing() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_idle_diffing done none done-offline none-offline
}
# "Update now" pressed beside such a boot run gets its answer; cancelled again, nothing is started
upd_now_beside_idle() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; _f=$(PATH=${PATH#"$STUB:"}; command -v find)
    case $1 in offline) printf '#!/bin/sh\nexit 6\n' > "$STUB/curl"; chmod 755 "$STUB/curl" ;; esac
    printf '#!/bin/sh\ncase "$*" in *vdlu-tmp*) : > "%s/reached"; while [ -e "%s/hold-find" ]; do sleep 0.05; done ;; esac\nexec "%s" "$@"\n' "$W" "$W" "$_f" > "$STUB/find"; chmod 755 "$STUB/find"
    _o=$({ echo "var AT = '$1';"; cat <<'JS'
(async function () {
  hold('find'); engine('boot'); if (!await until(function () { return there(W + '/reached'); }) || !lockPid()) return bye('setup: no run');
  await VDLU.onWebUIOpen(); VDLU.startUpdate(); if (AT === 'cancel') press(/^Cancel$/); await polls(3); say('after the press: ' + (line() || 'nothing is shown')); go('find');
  var end = '', look = function () { if (/^(Error|Up to date|Pending|No response|Cancelled|v\d+ applied)/.test(line())) end = line(); };
  if (!await until(function () { look(); return !there(VD + '/lock.d'); })) return bye('setup: the run did not end');
  var p = POLLS; await until(function () { look(); return POLLS - p >= 40; }, 8000); await wait(60 * POLL); look();
  bye(end ? 'an answer: ' + end : 'no answer, the page shows: ' + (line() || 'nothing'));
})();
JS
    } | upd_seen)
    expect_has "$_o" "an answer: $(case $1 in online) echo "Up to date" ;; offline) echo Error ;; *) echo Cancelled ;; esac)"
}
t_vdlu_page_update_now_beside_idle_boot() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_now_beside_idle online offline cancel
}
# upd_boot_offline: both automatic switches are on, and the first request for the feed waits for hold-manifest and ends without network
upd_boot_offline() {
    upd_setup || return 1; printf 'auto_on_webui_open=1\nauto_on_reboot=1\n' >> "$VD/config"
    mv "$STUB/curl" "$STUB/curl.real"; : > "$W/offline"
    printf '#!/bin/sh\nif [ -e "%s/offline" ]; then while [ -e "%s/hold-manifest" ]; do sleep 0.05; done; rm -f "%s/offline"; exit 6; fi\nexec "%s/curl.real" "$@"\n' "$W" "$W" "$W" "$STUB" > "$STUB/curl"; chmod 755 "$STUB/curl"
}
# for the cases' JS. beside(): the page is open beside a boot run that has no plan yet; BEGUN: what the page itself started
UPD_BESIDE="var BEGUN = ''; ASK = function (c) { var m = /update\.sh' (check|run|resume) /.exec(c); if (m) BEGUN += ' ' + m[1]; return null; };
async function beside() { hold('manifest'); engine('boot'); if (!await until(function () { return journal().state === 'DIFFING' && lockPid(); })) return false;
  await VDLU.onWebUIOpen(); return await polls(3) && !!button(/^Cancel\$/); }
function told() { return line().replace(/ · .*/, '') || 'nothing is shown'; }
function phone() { return (/versionCode=\d+/.exec(rd(MD + '/module.prop')) || ['?'])[0]; }
function asked() { return there(VD + '/cancel'); }"
# Cancel pressed beside a boot run that then ends for want of network: the page starts nothing by itself, though its own
# check would find the update by now, and says nothing; "Update now" pressed after the Cancel starts it
upd_cancel_beside_idle() {
    upd_boot_offline || return 1
    _o=$({ echo "$UPD_BESIDE var AT = '$1';"; cat <<'JS'
(async function () {
  if (!await beside()) return bye('setup: no run'); press(/^Cancel$/); if (!await until(asked)) return bye('setup: no request');
  if (AT === 'now') VDLU.startUpdate();
  go('manifest'); await until(function () { return AT === 'now' ? /^v2 applied/.test(line()) : !shown(); }, 9000); if (AT === 'only') await until(function () { return BEGUN || shown(); }, 2000);
  bye('the end: ' + told() + ', started by the page:' + (BEGUN || ' nothing') + ', on the phone: ' + phone());
})();
JS
    } | upd_seen)
    case $1 in now) expect_eq "$_o" "the end: v2 applied, started by the page: run, on the phone: versionCode=2" ;; *) expect_eq "$_o" "the end: nothing is shown, started by the page: nothing, on the phone: versionCode=1" ;; esac
}
t_vdlu_page_cancel_beside_idle_boot() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_cancel_beside_idle only now
}
# "Update now" pressed after Cancel, and the boot run gets a plan: the request is taken back, the message offers Cancel again,
# the update is installed. slow: the Cancel has not reached the phone yet when "Update now" is pressed. own: nor when the boot
# run ends for want of network and the page starts a run of its own: that one is not cancelled by it. after: the same, and
# "Update now" is pressed only when the message has gone away
upd_now_after_cancel() {
    case $1 in own|after) upd_boot_offline ;; *) upd_setup && echo auto_on_reboot=1 >> "$VD/config" ;; esac || return 1
    _o=$({ echo "$UPD_BESIDE var AT = '$1';"; cat <<'JS'
(async function () {
  if (!await beside()) return bye('setup: no run');
  var count = ASK, sent = 0, done = 0, pressed = 0, OWN = AT === 'own' || AT === 'after';
  var late = function () { return AT === 'plan' || (OWN && / run/.test(BEGUN) && lockPid()) || (pressed && now() - pressed > 1000); };   // the first command gets there only now
  var ends = async function () { go('manifest'); await until(function () { return !there(W + '/offline'); }); hold('manifest'); };
  ASK = function (c) { count(c); if (!/^(umask 022; touch|rm -f) '[^']*\/cancel'$/.test(c)) return null;
    sent++; return (sent === 1 ? until(late) : Promise.resolve()).then(function () { return shell(c); }).then(function (o) { done++; return o; }); };
  press(/^Cancel$/); if (AT === 'plan' && !await until(asked)) return bye('setup: no request');
  if (AT === 'after') { await ends(); if (!await until(function () { return !shown() || button(ENDED); })) return bye('setup: the page does not end'); }
  pressed = now(); VDLU.startUpdate(); say('after Update now: ' + told() + (button(/^Cancel$/) ? ', with Cancel' : ', no Cancel'));
  if (AT === 'own') await ends();
  await until(function () { return done >= (AT === 'after' ? 1 : 2); }, 3000); if (OWN) await until(function () { return BEGUN && lockPid(); }, 5000);
  go('manifest'); await until(function () { return button(ENDED); });
  bye('the end: ' + told() + ', on the phone: ' + phone());
})();
JS
    } | upd_seen)
    expect_eq "$_o" "after Update now: Starting…, with Cancel
the end: v2 applied, on the phone: versionCode=2"
}
t_vdlu_page_update_now_takes_cancel_back() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_now_after_cancel plan slow own after
}
# Cancel, "Update now", Cancel: the third press counts, also when the phone is slower with each command than with the next one,
# and when the first Cancel fails after the third press (failed)
upd_cancel_again() {
    case $1 in failed) upd_boot_offline ;; *) upd_setup && echo auto_on_reboot=1 >> "$VD/config" ;; esac || return 1
    _o=$({ echo "$UPD_BESIDE var AT = '$1';"; cat <<'JS'
(async function () {
  if (!await beside()) return bye('setup: no run');
  var count = ASK, sent = 0, done = 0;
  ASK = function (c) { count(c); if (!/^(umask 022; touch|rm -f) '[^']*\/cancel'$/.test(c)) return null;
    var n = ++sent; return wait(AT === 'quick' ? 0 : 600 - 200 * n).then(function () { if (AT === 'failed' && n === 1) { done++; throw 'rc=1'; } return shell(c).then(function (o) { done++; return o; }); }); };
  press(/^Cancel$/); VDLU.startUpdate(); if (!press(/^Cancel$/)) return bye('no Cancel to press after Update now: ' + told());
  say('after the third press: ' + told());
  await until(function () { return done >= 3; }, 5000); await polls(2); go('manifest');
  await until(function () { return button(ENDED); });
  bye('the end: ' + told() + ', on the phone: ' + phone());
})();
JS
    } | upd_seen)
    expect_eq "$_o" "after the third press: Cancelling…
the end: Cancelled, on the phone: versionCode=1"
}
t_vdlu_page_cancel_again_after_update_now() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_cancel_again quick slow failed
}
# Cancel pressed when the boot run has just given up for want of network and waits to try again; a check then drops the request
# with its lock, and the boot run installs the update later: the page has not said "Cancelled"
t_vdlu_page_cancel_beside_retrying_boot() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_boot_offline || return 1; printf 'boot_retry_minutes=5\nboot_retry_interval=5\n' >> "$VD/config"; : > "$W/hold-retry"
    printf '#!/bin/sh\n[ "$1" = 5 ] || exec "%s" "$@"\n: > "%s/waits"; while [ -e "%s/hold-retry" ]; do "%s" 0.05; done\n' "$(command -v sleep)" "$W" "$W" "$(command -v sleep)" > "$STUB/sleep"; chmod 755 "$STUB/sleep"
    _o=$({ echo "$UPD_BESIDE"; cat <<'JS'
(async function () {
  if (!await beside()) return bye('setup: no run');
  var old = rd(VD + '/journal.json'), count = ASK, said = '';   // until the page looks again it knows the run as it was
  ASK = function (c) { count(c); return /journal\.json/.test(c) ? Promise.resolve(/lock\.d/.test(c) ? 'RB' : old) : null; };
  await polls(2); go('manifest'); if (!await until(function () { return there(W + '/waits') && !lockPid(); })) return bye('setup: the boot run does not wait');
  press(/^Cancel$/); if (!await until(asked)) return bye('setup: no request');
  engine('check'); if (!await until(function () { return !asked() && !lockPid(); })) return bye('setup: the check left the request');
  ASK = count; await until(function () { return !shown() || button(ENDED); }, 9000); said = told();
  go('retry'); await until(function () { return over(2); });
  bye('the page: ' + said + ', started by the page:' + (BEGUN || ' nothing') + ', later on the phone: ' + phone() + ', the page: ' + told());
})();
JS
    } | upd_seen)
    expect_eq "$_o" "the page: nothing is shown, started by the page: nothing, later on the phone: versionCode=2, the page: nothing is shown"
}
# the first read of the journal is lost beside a run without a word yet: the old end on the phone is not told as its end
upd_opened_lost_read() {
    upd_setup || return 1; rm -rf "$W/feed"; vfeed "$W/v1" "$W/feed" 1; _f=$(PATH=${PATH#"$STUB:"}; command -v find)
    case $1 in
        applied) sed -i 's/"phase":"diff"/"phase":"commit"/' "$VD/journal.json" ;;
        failed) sed -i 's/"phase":"diff"/"phase":"apply"/; s/"state":"DONE"/"state":"ERROR"/; s/"error":null/"error":"apply failed: a.txt (rolled back)"/' "$VD/journal.json" ;;
    esac
    printf '#!/bin/sh\ncase "$*" in *vdlu-tmp*) : > "%s/reached"; while [ -e "%s/hold-find" ]; do sleep 0.05; done ;; esac\nexec "%s" "$@"\n' "$W" "$W" "$_f" > "$STUB/find"; chmod 755 "$STUB/find"
    expect_eq "$(upd_seen <<'JS'
(async function () {
  hold('find'); engine('boot'); if (!await until(function () { return there(W + '/reached'); }) || !lockPid()) return bye('setup: no run');
  var lost = 0; ASK = function (c) { return /journal\.json/.test(c) && !/lock\.d/.test(c) && !lost++ ? Promise.reject('timeout') : null; };
  await VDLU.onWebUIOpen(); await polls(6);
  var seen = line(), alive = there(VD + '/lock.d'); go('find'); await until(function () { return !there(VD + '/lock.d'); });
  if (!lost || !alive) return bye('setup: ' + (lost ? 'the run was over' : 'no read was lost'));
  bye('while the boot run works the page says: ' + (/applied|^Error/.test(seen) ? seen : 'nothing of the old update (' + (seen || 'nothing') + ')'));
})();
JS
)" "while the boot run works the page says: nothing of the old update (Starting…)"
}
t_vdlu_page_opened_lost_read() {
    node -e "" >/dev/null 2>&1 || return 77
    upd_each upd_opened_lost_read applied failed
}

# --- cases: the bundled tools for the accounts shell and system ----------------------
# These accounts cannot walk /data/adb. The server hands them one folder, bin/ in the data folder: it holds copies of the
# module's tools, for a link leads back to /data/adb/modules, which is closed to them.
# tl_make [<bytes>]: two versions of the three shipped tools in $W/t1 and $W/t2, of the same size and time, each says its name
# and version; the module holds v1. tl_ship <v>: the module holds v, put there by rename as an update does it.
TLS="sftp-server scp rsync"
tl_make() {
    for v in 1 2; do
        mkdir -p "$W/t$v"
        for t in $TLS; do
            printf '#!/bin/sh\necho "%s v%s"\nexit\n#' "$t" $v > "$W/t$v/$t"
            head -c $((${1:-4096} - $(wc -c < "$W/t$v/$t"))) /dev/zero | tr '\0' '#' >> "$W/t$v/$t"
            chmod 755 "$W/t$v/$t"; touch -t 202001020304 "$W/t$v/$t"
        done
    done
    tl_ship 1
}
tl_ship() { for t in $TLS; do cp -p "$W/t$1/$t" "$B/$t.new" && mv "$B/$t.new" "$B/$t"; done; }
# tl_link: the step of a start that fills bin/, alone; its pid is in $W/main
tl_link() { W=$W MODDIR=$MOD sh -c 'echo $$ > "$W/main"; . "$MODDIR/common/vddropbear.sh"; vddb_link_tools' > "$W/said" 2>&1; }
# tl_begin <how>: bin/ before a start: "none", "v1" copies, "links" of the version before, "gone": links to what is not there,
# "other": links to files that are not the module's
tl_begin() {
    rm -rf "${DATA:?}/bin" "${W:?}/other"; [ "$1" != none ] || return 0
    mkdir -p "$DATA/bin" "$W/other"
    for t in $TLS; do
        echo "not the module's" > "$W/other/$t"
        case "$1" in
            v1) cp -p "$W/t1/$t" "$DATA/bin/$t" ;;
            links) ln -s "$B/$t" "$DATA/bin/$t" ;;
            gone) ln -s "$W/nowhere/$t" "$DATA/bin/$t" ;;
            other) ln -s "$W/other/$t" "$DATA/bin/$t" ;;
        esac
    done
}
# tl_only <when>: nothing but the three tools is in bin/. tl_are <v> <when>: and each is a whole copy of version v, 0755
tl_only() { expect_eq "$(ls -A "$DATA/bin" | LC_ALL=C sort | tr '\n' ' ')" "rsync scp sftp-server " || fail "$1: what is in bin/"; }
tl_are() {
    for t in $TLS; do
        [ ! -L "$DATA/bin/$t" ] || { fail "$2: bin/$t is a link, closed to the accounts shell and system"; return 1; }
        cmp -s "$DATA/bin/$t" "$W/t$1/$t" || { fail "$2: bin/$t is not v$1 of the tool"; return 1; }
        expect_eq "$(mode_of "$DATA/bin/$t")" "-rwxr-xr-x" || { fail "$2: the mode of bin/$t"; return 1; }
    done
    tl_only "$2"
}
# tl_linked <when>: each is a link to the module's own file
tl_linked() {
    for t in $TLS; do expect_eq "$(readlink "$DATA/bin/$t")" "$B/$t" || { fail "$1: the link bin/$t"; return 1; }; done
    tl_only "$1"
}
# tl_say <v> <when>: each runs from another folder, as root's sessions call them. tl_module <v> <when>: the module's own are untouched
tl_say() { for t in $TLS; do expect_eq "$(cd / && "$DATA/bin/$t" 2>&1)" "$t v$1" || { fail "$2: bin/$t"; return 1; }; done; }
tl_module() { for t in $TLS; do cmp -s "$B/$t" "$W/t$1/$t" || { fail "$2: the module's own $t was changed"; return 1; }; done; }
# tl_start <script and verb>: a start from another folder, and its server is there
tl_start() {
    p=$(listener); (cd / && sh "$MOD/"$1) >/dev/null 2>&1
    next_daemon "$p" || { fail "$1: no server"; return 1; }
    settled
}

# After every kind of start, on a phone that never had one and on one with the links of the version before, bin/ holds whole
# copies of the tools the module ships, files of their own (no hard links), and no trace of one it does not ship
t_tools_are_copies() {
    tl_make; cfg PORT=2299
    for c in "action.sh" "service.sh" "common/vddb-webui.sh start" "common/vddb-webui.sh restart"; do
        for b in none links; do
            tl_begin $b; tl_start "$c" || return 1
            tl_are 1 "$c, before: $b" && tl_say 1 "$c, before: $b" && tl_module 1 "$c, before: $b" || return 1
            for t in $TLS; do expect_eq "$(ls -l "$DATA/bin/$t" | awk '{ print $2 }')" 1 || { fail "$c: bin/$t is a hard link"; return 1; }; done
            webui stop >/dev/null
        done
    done
}
# The module got new tools of the same size and time: the next start brings them, and a session that has the old one open reads
# the old one to its end. A start that finds them the same writes none of them.
t_tools_new_version() {
    r=0; tl_make; cfg PORT=2299; tl_begin v1; tl_ship 2
    exec 9< "$DATA/bin/scp"
    tl_start action.sh || return 1
    tl_are 2 "after the update" || r=1
    cmp -s - "$W/t1/scp" <&9 || { fail "a session that runs the old scp gets another file"; r=1; }
    exec 9<&-
    for t in $TLS; do touch -t 202001020304 "$DATA/bin/$t"; done
    n=$(cd "$DATA/bin" && ls -di $TLS); tl_start "common/vddb-webui.sh restart" || return 1
    expect_eq "$(cd "$DATA/bin" && ls -di $TLS)" "$n" || { fail "the same tools were made anew"; r=1; }
    for t in $TLS; do [ ! "$DATA/bin/$t" -nt "$W/t1/$t" ] || { fail "the same $t was written again"; r=1; }; done
    return $r
}
# While they are replaced each tool is there, whole, old or new, and can be run by every account, before and after each single
# command; so it is when the phone goes off after any of them, and the next start ends the work and leaves nothing else in bin/
t_tools_replaced_whole() {
    tl_make; tl_ship 2; _cmp=$(command -v cmp)
    cat > "$W/look" <<EOF
for t in $TLS; do
    f="$DATA/bin/\$t"
    if [ ! -x "\$f" ]; then echo "bin/\$t is missing or does not run"
    elif ! "$_cmp" -s "\$f" "$W/t1/\$t" && ! "$_cmp" -s "\$f" "$W/t2/\$t"; then echo "bin/\$t is neither the old nor the new one"
    elif [ ! -L "\$f" ]; then case "\$(ls -l "\$f")" in -rwxr-xr-x*) ;; *) echo "bin/\$t is closed to others" ;; esac; fi
done
EOF
    # $W/left holds "look", or the number of commands after which the phone goes off
    for c in cp mv ln rm cat dd cmp chmod; do
        cat > "$W/s-$c" <<EOF
#!/bin/sh
l=\$(head -n 1 "$W/left")
[ "\$l" != look ] || . "$W/look" >> "$W/bad"
"$(command -v $c)" "\$@"; rc=\$?
case "\$l" in
    look) . "$W/look" >> "$W/bad"; echo $c >> "$W/seen" ;;
    [1-9]*) echo \$((l - 1)) > "$W/left"; [ \$l != 1 ] || kill -9 \$PPID \$(head -n 1 "$W/main") 2>/dev/null ;;
esac
exit \$rc
EOF
    done
    chmod 755 "$W"/s-*; mkdir "$W/steps"; for c in cp mv ln rm cat dd cmp chmod; do mv "$W/s-$c" "$W/steps/$c"; done
    for b in v1 links; do
        tl_begin $b; : > "$W/bad"; : > "$W/seen"; echo look > "$W/left"
        (PATH=$W/steps:$PATH; tl_link)
        [ -s "$W/seen" ] || { fail "no command seen"; return 1; }
        [ ! -s "$W/bad" ] || { fail "before: $b, meanwhile: $(sort -u "$W/bad" | tr '\n' ' ')"; return 1; }
        tl_are 2 "before: $b" || return 1
        step=0
        while :; do
            step=$((step + 1)); [ "$step" -lt 80 ] || { fail "no end"; return 1; }
            tl_begin $b; echo $step > "$W/left"
            { (PATH=$W/steps:$PATH; tl_link); } 2>/dev/null
            o=$(. "$W/look"); [ -z "$o" ] || { fail "before: $b, off after step $step: $o"; return 1; }
            [ "$(cat "$W/left")" = 0 ] || break
            tl_link; tl_are 2 "before: $b, the start after one cut off at step $step" || return 1
        done
        [ "$step" -gt 9 ] || { fail "only $step steps seen"; return 1; }
    done
    tl_module 2 "at the end"
}
# A step of it fails: the disk is full from the first byte or in the middle of a tool, the copy is cut and cp says nothing (toybox
# of Android 11 to 16: xsendfile_len of its lib/xwrap.c, see wb_tools), chmod or mv fails. An old copy stays as it is; with no copy
# the link of before is there, to the module's own file and no other, so that root has its tools. No other file is left, and
# none behind a link is touched. With the cause gone the next start makes the copies.
t_tools_step_fails() {
    tl_make; tl_ship 2; r=0; mkdir "$W/toybox" "$W/chmod" "$W/mv"
    printf '#!/bin/sh\ns= d=; for a; do s=$d; d=$a; done\ncase "$d" in "%s"/*) echo x >> "%s"; head -c 2000 "$s" > "$d"; exit 0 ;; esac\nexec "%s" "$@"\n' \
        "$DATA/bin" "$W/hit" "$(command -v cp)" > "$W/toybox/cp"
    for c in chmod mv; do
        printf '#!/bin/sh\nfor d; do :; done\ncase "$d" in "%s"/*) echo x >> "%s"; echo "%s: $d: Operation not permitted" >&2; exit 1 ;; esac\nexec "%s" "$@"\n' \
            "$DATA/bin" "$W/hit" $c "$(command -v $c)" > "$W/$c/$c"
    done
    chmod 755 "$W/toybox/cp" "$W/chmod/chmod" "$W/mv/mv"
    for k in full cut toybox chmod mv; do
        for b in v1 none links gone other; do
            tl_begin $b; : > "$W/hit"
            case $k in
                full) disk_left 0 tl_link ;;
                cut) disk_left 2 tl_link ;;
                *) (PATH=$W/$k:$PATH; tl_link) ;;
            esac
            if [ $b = v1 ]; then tl_are 1 "$k, before: $b" && tl_say 1 "$k, before: $b" || r=1
            else tl_linked "$k, before: $b" && tl_say 2 "$k, before: $b" || r=1; fi
            tl_module 2 "$k, before: $b" || return 1
            [ $b != other ] || for t in $TLS; do expect_eq "$(cat "$W/other/$t")" "not the module's" || { fail "$k: written through a link"; r=1; }; done
            tl_link; tl_are 2 "$k, before: $b, the next start" || r=1
            [ $r = 0 ] || return 1
            case $k in toybox|chmod|mv) [ -s "$W/hit" ] || { fail "$k, before: $b: that step was not reached"; return 1; } ;; esac
        done
    done
}
# On a disk that is really full (a tmpfs is the data folder, 128 KiB a tool): no room for one more leaves the old copies; room for
# one more is enough to replace all three, one after the other; on a phone with none each is a copy or the link, and runs.
# Needs unshare with user namespaces and mount (else SKIP).
t_tools_full_disk() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    tl_make 131072; tl_ship 2; r=0
    # <old copies: 1 or 0> <KiB free>: per tool what it is then, and what else is in bin/
    cat > "$W/ondisk" <<'EOF'
mount -t tmpfs -o size=2m none "$DATA" && mkdir "$DATA/bin" || exit 99
[ "$1" = 0 ] || cp -p "$W/t1/"* "$DATA/bin/" || exit 99
a=$(df -Pk "$DATA" | awk 'END { print $4 }')
dd if=/dev/zero of="$DATA/fill" bs=1024 count=$((a - $2)) 2>/dev/null
[ "$(df -Pk "$DATA" | awk 'END { print $4 }')" = "$2" ] || exit 99
(. "$MODDIR/common/vddropbear.sh"; vddb_link_tools) >/dev/null 2>&1
for t in sftp-server scp rsync; do
    f=$DATA/bin/$t
    if [ -L "$f" ]; then w=link; [ "$(readlink "$f")" = "$MODDIR/bin/x86_64/$t" ] || w="link to $(readlink "$f")"
    elif cmp -s "$f" "$W/t1/$t"; then w=v1; elif cmp -s "$f" "$W/t2/$t"; then w=v2; else w=broken; fi
    case "$(cd / && "$f" 2>&1)" in "$t v"[12]) ;; *) w="$w, does not run" ;; esac
    echo "$w"
done | sort | tr '\n' ' '
ls -A "$DATA/bin" | grep -vxE 'sftp-server|scp|rsync'
exit 0
EOF
    while read -r o f want; do
        out=$(W=$W DATA=$DATA MODDIR=$MOD unshare -Urm sh "$W/ondisk" $o $f 2>&1 < /dev/null); rc=$?
        [ "$rc" = 0 ] || { fail "the disk was not made: $out"; return 1; }
        expect_eq "$out" "$want " || { fail "old copies: $o, $f KiB free"; r=1; }
    done <<EOF
1 64 v1 v1 v1
1 128 v2 v2 v2
0 192 link link v2
0 64 link link link
EOF
    return $r
}
# The server starts on a full disk as before and root has its tools; with space again the next start makes the copies
t_tools_start_on_full_disk() {
    tl_make; cfg PORT=2299; daemon_first 'ulimit -S -f unlimited'
    tl_start action.sh || return 1
    webui stop >/dev/null; tl_begin none; p=$(listener)
    disk_left 0 sh "$MOD/action.sh" >/dev/null 2>&1
    next_daemon "$p" || { fail "no server on the full disk"; return 1; }
    settled
    tl_say 1 "on the full disk" && tl_only "on the full disk" || return 1
    tl_start "common/vddb-webui.sh restart" && tl_are 1 "with space again"
}
# When the server starts, whoever starts it, the data folder is 0700, bin/ is 0755 and the copies are in it: on a phone without the
# folder, and with wider or narrower modes from before (the umask of the managers is 0, that of the page 077)
t_tools_folder_modes() {
    tl_make
    daemon_first "{ ls -ld '$DATA' '$DATA/bin' | cut -c1-10; for t in $TLS; do [ ! -L '$DATA/bin/'\$t ] && cmp -s '$DATA/bin/'\$t '$W/t1/'\$t || echo no copy of \$t; done; } | tr '\\n' ' ' > '$W/then'"
    for c in "action.sh" "service.sh" "common/vddb-webui.sh start" "common/vddb-webui.sh restart"; do
        for m in "" "777 777" "755 700" "750 750"; do
            if [ -z "$m" ]; then rm -rf "${W:?}/root/data/adb/vddropbear"; [ "$c" = service.sh ] || cfg PORT=2299
            else mkdir -p "$DATA/bin"; chmod "${m% *}" "$DATA"; chmod "${m#* }" "$DATA/bin"; fi
            rm -f "$W/then"; (umask 0; tl_start "$c") || return 1
            expect_eq "$(cat "$W/then")" "drwx------ drwxr-xr-x " || { fail "$c, modes before: ${m:-no folder}"; return 1; }
            expect_eq "$(mode_of "$DATA") $(mode_of "$DATA/bin")" "drwx------ drwxr-xr-x" || { fail "$c, modes before: ${m:-no folder}, after the start"; return 1; }
            webui stop >/dev/null
        done
    done
}
# Stays: a start changes the mode of nothing else in the data folder (config, state, secrets, updater), opens /data/adb to nobody and
# makes no new folder outside its own
t_tools_other_modes_kept() {
    tl_make; cfg PORT=2299 START_IN_BFU=1; chmod 700 "$ROOT/data/adb"
    mkdir -p "$DE" "$DATA/vdlu/blobs"; chmod 700 "$DE"; chmod 750 "$DATA/vdlu"; echo auto_on_reboot=0 > "$DATA/vdlu/config"; echo x > "$DATA/vdlu/blobs/x"
    echo made-up > "$DE/passwd"; echo made-up > "$DE/authorized_keys"; chmod 600 "$DATA/config" "$DE"/* "$DATA/vdlu/config"
    others() { (cd "$DATA" && find . -name bin -prune -o ! -name . ! -name '*.lock' -exec ls -ld {} + | awk '{ print substr($1, 1, 10), $NF }' | LC_ALL=C sort -k 2); }
    tl_start "common/vddb-webui.sh start" && tl_start "common/vddb-webui.sh restart" || return 1
    chmod 755 "$DATA/state"; chmod 644 "$DATA/state"/*; chmod 750 "$DATA/vdlu"   # whatever those starts made of them
    chmod 700 "$DE"; chmod 600 "$DE"/* "$DATA"/config* "$DATA/vdlu/config"
    s=$(others); expect_has "$s" "-rw------- ./secret/passwd" && expect_has "$s" "-rw------- ./config" && expect_has "$s" "-rw------- ./secret/hostkey_ed25519" || return 1
    for c in "action.sh" "service.sh" "common/vddb-webui.sh restart"; do
        [ "$c" = "common/vddb-webui.sh restart" ] || webui stop >/dev/null
        chmod 755 "$DATA"; tl_start "$c" || return 1
        others > "$W/now"; printf '%s\n' "$s" > "$W/was"
        expect_eq "$(diff "$W/was" "$W/now" | grep '^[-+<>]')" "" || { fail "$c"; return 1; }
        expect_eq "$(mode_of "$ROOT/data/adb")" "drwx------" || { fail "$c: /data/adb"; return 1; }
        expect_eq "$(cd "$ROOT" && find . -path ./data/adb/vddropbear -prune -o -path ./data/misc_ce/0/vddropbear -prune -o -type d ! -name . -print | LC_ALL=C sort | tr '\n' ' ')" \
            "./data ./data/adb ./data/misc_ce ./data/misc_ce/0 ./dev ./dev/vddropbear " || { fail "$c: a new folder"; return 1; }
    done
}
# Removing the module takes bin/ along, copies or links; the config and the secrets stay as they were, byte and mode
t_uninstall_tools() {
    tl_make; r=0
    kept() { (cd "$ROOT/data" && find adb/vddropbear misc_ce \( -name bin -o -name state \) -prune -o -type f -exec ls -l {} + -exec cksum {} +); }
    for b in v1 links none; do
        cfg PORT=2299 START_IN_BFU=1; mkdir -p "$DE" "$CE"; tl_begin $b
        for d in "$DE" "$CE"; do for f in hostkey_ed25519 authorized_keys passwd; do echo "made-up $f" > "$d/$f"; chmod 600 "$d/$f"; done; done
        s=$(kept); o=$(sh "$MOD/uninstall.sh" 2>&1); rc=$?
        expect_eq "$rc $o" "0 " || { fail "before: $b"; r=1; }
        [ ! -e "$DATA/bin" ] || { fail "before: $b: bin/ is left: $(ls -A "$DATA/bin" | tr '\n' ' ')"; r=1; }
        expect_eq "$(kept)" "$s" && expect_has "$s" "adb/vddropbear/secret/passwd" || { fail "before: $b: the owner's files"; r=1; }
        tl_module 1 "before: $b" || r=1
    done
    return $r
}
# The patch that hands the folder to the session of such an account: one patch, named in patches/README.md as every other, for the
# two files; it opens the very folder the start fills, before root is given up, not through a link, looks at the folder above it, and
# gives the session number 1000. The paths of a root session stay as they were. What it does no test shows without a compiler.
t_dropbear_tools_patch() {
    d=$(sed -n 's/^#define SFTPSERVER_PATH "\(.*\)\/sftp-server"$/\1/p' "$REPO/patches/localoptions.h")
    expect_eq "$d" /data/adb/vddropbear/bin || return 1
    for n in DEFAULT_PATH DEFAULT_ROOT_PATH; do
        expect_eq "$(sed -n "s/^#define $n //p" "$REPO/patches/localoptions.h")" "\"$d:/system/bin:/system/xbin:/data/adb/ksu/bin:/sbin\"" || { fail "$n"; return 1; }
    done
    for f in "$REPO"/patches/*.patch; do
        grep -qF "\`${f##*/}\`" "$REPO/patches/README.md" || { fail "patches/README.md does not name ${f##*/}"; return 1; }
    done
    f=$(grep -l '^+.*/proc/self/fd/' "$REPO"/patches/*.patch)
    [ -f "$f" ] || { fail "no patch, or more than one, gives a session the tools by descriptor: [$f]"; return 1; }
    expect_eq "$(sed -n 's/^+++ b\/\([^ 	]*\).*/\1/p' "$f" | LC_ALL=C sort | tr '\n' ' ')" "src/svr-auth.c src/svr-chansession.c " || return 1
    for n in auth chansession; do
        awk -v n="src/svr-$n.c" '/^--- /{ next } /^[+][+][+] /{ on = index($2, n); next } on' "$f" > "$W/$n"
        sed -n 's/^+//p' "$W/$n" > "$W/$n.new"
    done
    grep -qF -e "\"$d\"" -e SFTPSERVER_PATH "$W/auth.new" || { fail "svr-auth.c does not open $d"; return 1; }
    for n in O_PATH O_DIRECTORY O_CLOEXEC O_NOFOLLOW '".."'; do expect_has "$(cat "$W/auth.new")" "$n" || { fail "svr-auth.c"; return 1; }; done
    for n in F_DUPFD 1000 /proc/self/fd/ SFTPSERVER_PATH DEFAULT_PATH; do expect_has "$(cat "$W/chansession.new")" "$n" || { fail "svr-chansession.c"; return 1; }; done
    o=$(grep -n '^+.*O_PATH' "$W/auth" | head -n 1 | cut -d: -f1); g=$(grep -n '^ .*setgid(ses\.authstate\.pw_gid)' "$W/auth" | head -n 1 | cut -d: -f1)
    [ -n "$g" ] && [ "$o" -lt "$g" ] || { fail "the folder is not opened before the first setgid"; return 1; }
    expect_not "$(cat "$W/auth" "$W/chansession" | grep '^[-+]')" DEFAULT_ROOT_PATH
}

# --- the lists of the page at another interface scale ----------------------------------
# drop_page < case.js: the real cs-dropdown.js on a stand-in for the layout: <body> has the zoom Z, the window is W x H, the
# button lies where the case puts it, all in pixels of the screen. Inside <body> a CSS px is Z pixels of the screen: style.top
# and offsetHeight are in CSS px, innerHeight is not. getBoundingClientRect answers in pixels of the screen (NEW: Chrome 128
# and later) or divided by the zoom (older WebViews), https://developer.chrome.com/release-notes/128 (Standardized CSS zoom),
# https://github.com/w3c/csswg-drafts/pull/9699. The sizes are those of the language list in Chrome 159: an option is 37.5
# CSS px high, the frame of the list 10. Its largest height is read from cs-dropdown.css
drop_page() {
    cat > "$W/drop.js" <<'JS'
var fs = require('fs'), WEB = process.env.WEB, css = fs.readFileSync(WEB + '/cs-dropdown.css', 'utf8'), OUT = [], BAD = 0;
var rule = (/\.cs-panel\s*\{([^}]*)\}/.exec(css) || [])[1] || '', CAP = Number((/max-height:\s*(\d+)px/.exec(rule) || [])[1]);
function say(s) { OUT.push(s); }
function end() { console.log(OUT.concat(BAD ? BAD + ' wrong' : 'all right').join('\n')); process.exit(0); }
process.on('uncaughtException', function (e) { console.log('script error: ' + (e && e.stack || e)); process.exit(0); });
if (!/position:\s*fixed/.test(rule) || !/overflow-y:\s*auto/.test(rule) || !CAP || !/zoom:\s*var\(--ui-scale\)/.test(fs.readFileSync(WEB + '/theme.css', 'utf8')))
  throw new Error('the page is laid out in another way than this stand-in');
var Z = 1, NEW = true, W = 412, H = 892, RTL = false, T = null;    // T: the button on the screen {top, height, left, width}
function node(tag) {
  var cls = new Set(), on = {}, e = { tagName: tag.toUpperCase(), attrs: {}, kids: [], style: {}, dataset: {}, options: [], labels: [], isConnected: true, textContent: '', disabled: false,
    classList: { add: function (c) { cls.add(c); }, remove: function (c) { cls.delete(c); }, contains: function (c) { return cls.has(c); } },
    addEventListener: function (t, f) { (on[t] = on[t] || []).push(f); },
    fire: function (t) { (on[t] || []).forEach(function (f) { f({ type: t, stopPropagation: function () {}, preventDefault: function () {} }); }); },
    setAttribute: function (k, v) { e.attrs[k] = String(v); }, getAttribute: function (k) { return k in e.attrs ? e.attrs[k] : null; }, removeAttribute: function (k) { delete e.attrs[k]; },
    appendChild: function (c) { e.kids.push(c); c.up = e; return c; }, insertBefore: function (c) { return e.appendChild(c); },
    remove: function () { if (e.up) e.up.kids = e.up.kids.filter(function (c) { return c !== e; }); },
    contains: function (c) { return c === e || e.kids.indexOf(c) >= 0; }, focus: function () {}, scrollIntoView: function () {},
    querySelector: function (q) { return e.kids.filter(function (c) { return c.classList.contains(q.slice(1)); })[0] || null; },
    getBoundingClientRect: function () { var r = screenOf(e), d = NEW ? 1 : Z;
      return { left: r.left / d, top: r.top / d, width: r.width / d, height: r.height / d, right: (r.left + r.width) / d, bottom: (r.top + r.height) / d }; },
    get offsetWidth() { return Math.round(screenOf(e, true).width / Z); }, get offsetHeight() { return Math.round(screenOf(e, true).height / Z); },
    get clientHeight() { return e.offsetHeight - 2; }, get scrollHeight() { return Math.max(e.clientHeight, Math.round(whole(e)) - 2); } };
  if (NEW) e.currentCSSZoom = Z;                                  // Chrome 128 brought this too
  Object.defineProperty(e, 'className', { get: function () { return Array.from(cls).join(' '); }, set: function (v) { cls.clear(); String(v).split(/\s+/).forEach(function (c) { if (c) cls.add(c); }); } });
  return e;
}
function whole(p) { return p.kids.length * 37.5 + 10; }            // the height of a list in CSS px with all its options
function px(v, none) { if (v == null || v === '') return none; if (!/^-?[\d.]+px$/.test(v)) throw new Error('a length this stand-in does not know: ' + v); return parseFloat(v); }
// where an element lies on the screen; still = without the first frame of the entrance, which moves the list and makes it smaller
function screenOf(e, still) {
  if (e === body) return { left: 0, top: 0, width: W, height: H };
  if (!e.classList.contains('cs-panel')) return T;
  var s = e.style, h = Math.min(whole(e), px(s.maxHeight, CAP)), w = Math.max(Math.min(160, px(s.maxWidth, Math.min(0.86 * W, 420))), px(s.minWidth, 0));
  var r = { left: px(s.left, 0) * Z, top: px(s.top, 0) * Z, width: w * Z, height: h * Z };
  return still || s.animation === 'none' ? r : { left: r.left + 0.01 * r.width, top: r.top + 12 * Z + 0.01 * r.height, width: 0.98 * r.width, height: 0.98 * r.height };
}
var body = node('body'), root = node('html');
root.getAttribute = function (k) { return k === 'dir' ? (RTL ? 'rtl' : 'ltr') : null; };
Object.defineProperty(root, 'clientHeight', { get: function () { return H; } }); Object.defineProperty(root, 'clientWidth', { get: function () { return W; } });
globalThis.window = globalThis; globalThis.addEventListener = function () {};
Object.defineProperty(globalThis, 'innerHeight', { get: function () { return H; } }); Object.defineProperty(globalThis, 'innerWidth', { get: function () { return W; } });
globalThis.getComputedStyle = function (e) { return { zoom: e === body ? String(Z) : '1' }; };
globalThis.MutationObserver = function () { this.observe = this.disconnect = function () {}; };
globalThis.document = { readyState: 'complete', body: body, documentElement: root, activeElement: null, createElement: node, querySelectorAll: function () { return []; }, addEventListener: function () {} };
(0, eval)(fs.readFileSync(WEB + '/cs-dropdown.js', 'utf8'));
// open(n): a list of n options opens at the button T; where it then lies on the screen
function open(n) {
  var sel = node('select'); sel.parentNode = node('label'); sel.selectedIndex = 0;
  for (var i = 0; i < n; i++) sel.options.push({ value: 'o' + i, textContent: 'option ' + i, disabled: false });
  csEnhance(sel); sel._csTrig.fire('click'); var p = body.kids.filter(function (c) { return c.classList.contains('cs-panel'); }).pop();
  if (!p || p.kids.length !== n) throw new Error('no list, or not all of its options');
  var r = screenOf(p, true); csClose();
  return { top: r.top, bottom: r.top + r.height, left: r.left, right: r.left + r.width, height: r.height, width: r.width, all: whole(p) * Z };
}
// button(at): the button, 43 CSS px high and 200 wide, near the top, in the middle or near the bottom of the window
function button(at) { var h = 43 * Z; T = { height: h, top: at === 'top' ? 6 : at === 'middle' ? (H - h) / 2 : H - 6 - h, left: 33, width: Math.min(200 * Z, W - 66) }; }
function round(x) { return Math.round(x * 100) / 100; }
// what is wrong with the place of an open list, '' if nothing is; half a pixel is left for rounding. It opens below when it fits
// there, else on the side with more room. "Cut": lower than its full height and than all but 16 CSS px of that side
function wrong(r) {
  var above = T.top, below = H - T.top - T.height, up = r.bottom <= T.top + 0.5, full = Math.min(r.all, CAP * Z), w = [];
  if (r.top < -0.5 || r.bottom > H + 0.5) w.push('outside the screen');
  if (r.left < -0.5 || r.right > W + 0.5) w.push('outside at the side');
  if (!up && r.top < T.top + T.height - 0.5) w.push('over its button');
  if (up ? below > full + 16 * Z : above > below + 0.5 && r.height < full - 0.5) w.push('on the wrong side');
  if (r.height < Math.min(full, Math.max(above, below) - 16 * Z) - 0.5) w.push('cut');
  return w.join(', ');
}
function judge(r, what) { var w = wrong(r); if (w) { BAD++; say(what + ': ' + w + ', ' + round(r.top) + ' to ' + round(r.bottom) + ' of ' + H); } }
function each(scales, sizes, n) {
  [true, false].forEach(function (k) { scales.forEach(function (z) { sizes.forEach(function (s) { ['top', 'middle', 'bottom'].forEach(function (at) {
    NEW = k; Z = z; W = s[0]; H = s[1]; button(at); judge(open(n), (k ? 'new' : 'old') + ' WebView, ' + Math.round(z * 100) + ' %, ' + W + 'x' + H + ', button ' + at); }); }); }); });
}
JS
    cat >> "$W/drop.js"
    WEB=$REPO/module/webroot node "$W/drop.js" 2>&1
}
# P1: a long list (22 languages) in a low window lies whole on the screen, on the side with more room, and scrolls: over 100 %
t_dropdown_long_scale_over() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
each([1.05, 1.1, 1.2, 1.5, 2], [[360, 480], [640, 320]], 22); end();
JS
)" "all right"
}
# P1: the same under 100 %
t_dropdown_long_scale_under() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
each([0.8, 0.85, 0.95], [[360, 480], [640, 320], [640, 240]], 22); end();
JS
)" "all right"
}
# P1: a short list (the 3 accounts), and a long one in a high window: nothing is cut, and it opens below its button when it fits there
t_dropdown_short_or_high_window() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
each([0.8, 0.85, 1.1, 1.2, 1.5], [[360, 640], [412, 892]], 3); each([0.8, 0.85, 1.1, 1.2, 1.5], [[412, 892]], 22); end();
JS
)" "all right"
}
# P1: a window lower than the list and its button, and only a part of the page visible (keyboard open, enlarged by hand): the list
# lies in what is visible and shows at least one option
t_dropdown_little_room() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
function seen(r, x, y, w, h, what) {
  if (r.top < y - 0.5 || r.bottom > y + h + 0.5 || r.left < x - 0.5 || r.right > x + w + 0.5 || r.height < 37.5 * Z) { BAD++; say(what + ': ' + round(r.top) + ' to ' + round(r.bottom) + ', ' + round(r.left) + ' to ' + round(r.right)); } }
[true, false].forEach(function (k) { [0.85, 1, 1.2].forEach(function (z) { NEW = k; Z = z; var on = (k ? 'new' : 'old') + ' WebView, ' + z * 100 + ' %, ';
  [100, 120, 140].forEach(function (h) { ['top', 'middle', 'bottom'].forEach(function (at) { delete globalThis.visualViewport; W = 640; H = h; button(at); seen(open(22), 0, 0, W, H, on + 'window ' + h + ', button ' + at); }); });
  [[0, 0, 412, 360], [0, 300, 412, 360], [120, 400, 206, 446]].forEach(function (v) { [10, v[3] / 2, v[3] - 60].forEach(function (at) {
    W = 412; H = 892; globalThis.visualViewport = { offsetLeft: v[0], offsetTop: v[1], width: v[2], height: v[3] }; T = { top: v[1] + at, height: 43 * z, left: v[0] + 20, width: 120 };
    seen(open(22), v[0], v[1], v[2], v[3], on + 'visible from ' + v[1] + ', button at ' + at); }); }); }); });
end();
JS
)" "all right"
}
# P1: a button at the edge of the screen, in a language written from the left and from the right: the list stays inside there too
t_dropdown_at_the_side() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
[false, true].forEach(function (rtl) { [true, false].forEach(function (k) { [0.8, 0.85, 1, 1.2, 2].forEach(function (z) { ['left', 'right'].forEach(function (at) {
  RTL = rtl; NEW = k; Z = z; W = 360; H = 640; T = { top: 100, height: 43 * z, width: 60 * z, left: at === 'left' ? 10 : W - 10 - 60 * z };
  judge(open(22), 'text from the ' + (rtl ? 'right' : 'left') + ', ' + (k ? 'new' : 'old') + ' WebView, ' + z * 100 + ' %, button at the ' + at); }); }); }); });
end();
JS
)" "all right"
}
# P1, stays: at 100 % the list lies where it always did, the same in old and new WebViews: 4 px from its button, 260 px high, in a
# low window up to 8 px from the edge. The places of the button and of the list are those of the language list in Chrome 159
t_dropdown_full_size_as_before() {
    node -e "" >/dev/null 2>&1 || return 77
    expect_eq "$(drop_page <<'JS'
[[412, 892, 5.66, 43.95], [412, 892, 426.66, 464.95], [412, 892, 847.66, 885.95], [640, 320, 140.53, 178.83], [640, 320, 275.53, 313.83]].forEach(function (c) {
  var at = [true, false].map(function (k) { NEW = k; W = c[0]; H = c[1]; T = { top: c[2], height: c[3] - c[2], left: 33, width: W - 81 };
    var r = open(22); return round(r.top) + ' to ' + round(r.bottom) + ', left ' + round(r.left); });
  say(H + ', button ' + c[2] + ': ' + at[0] + (at[1] === at[0] ? '' : ', in an old WebView ' + at[1])); });
end();
JS
)" "892, button 5.66: 47.95 to 307.95, left 33
892, button 426.66: 468.95 to 728.95, left 33
892, button 847.66: 583.66 to 843.66, left 33
320, button 140.53: 182.83 to 312, left 33
320, button 275.53: 11.53 to 271.53, left 33
all right"
}

# --- the Updates tab when the language changes -----------------------------------------
# upd_lang < case.js: upd_page with a panel p that is mounted and filled, and a config with a value for each field. HOLD: the
# saves wait in HELD until the case lets them through (ok) or fails them (fail). DEAF: reads of the config get no answer.
# When a field in which the user is typing goes away with the old panel, Chrome (159, measured) sends it its change event first
LANG_JS='
(0, eval)(rd(process.env.PAGE.replace(/vdlu\.js$/, "vdlu-i18n/de.js")));
var HOLD = false, HELD = [], DEAF = false, READS = 0, SAID = [], FOCUS = null, base = el(), DE = VDLU_I18N_DE, EN = VDLU.i18n;
var p = Object.create(base, { innerHTML: { get: function () { return base.innerHTML; }, set: function (h) { var f = FOCUS; FOCUS = null; if (f) f.fire("change"); base.innerHTML = h; } } });
VDLU._config.toast = function (m) { SAID.push(m); };
ASK = function (cmd) {
  if (/config\.tmp/.test(cmd)) return !HOLD ? null : new Promise(function (ok, no) { HELD.push({ ok: function () { shell(cmd).then(ok, no); }, fail: function () { no("rc=1"); } }); });
  if (!/__VDLU_END__/.test(cmd)) return null;
  return DEAF ? new Promise(function () {}) : shell(cmd).then(function (o) { setImmediate(function () { READS++; }); return o; }); };
function put(k, v, event) { var f = sw(p, k); f.value = v; f.fire(event); }
function vals() { return [].map.call(arguments, function (k) { return sw(p, k).value; }).join(" ") + (p.querySelector("[data-a=save]").hidden ? "" : ", Save"); }
function a(name) { return p.querySelector("[data-a=" + name + "]"); }
// the language changes; the new panel has read the config, or (busy) a save is under way and it cannot yet
async function lang(d, busy) {
  var n = READS; VDLU.applyI18n(d); if (a("check").children[0].textContent !== d.checkBtn || DE.checkBtn === EN.checkBtn) bye("the panel is not in the new language");
  if (!busy && !await until(function () { return READS > n; })) bye("the new panel did not read the config"); }
async function held(n) { if (!await until(function () { return HELD.length >= n; })) bye("no save"); }
async function said(n) { if (!await until(function () { return SAID.length >= n; })) bye("no message"); return SAID[n - 1]; }
'
lang_setup() { upd_setup && printf 'auto_on_webui_open=1\nauto_on_reboot=1\nsilent_update=0\nboot_retry_minutes=5\n' >> "$VD/config"; }
upd_lang() {
    { printf '%s\n' "$LANG_JS" '(async function () { await VDLU.mountUpdatesPanel(p);'; cat; echo '})();'; } | upd_page
}
# P2: a source that is typed and two lists that are changed, not saved: they are there after a change of the language and after
# the next one, Save too, and Save then writes them
t_vdlu_page_language_typed_text() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  put('source', 'https://feed.example.com/g', 'input'); put('channel', 'canary', 'change'); put('net_policy', 'wifi', 'change');
  await lang(DE); say(vals('source', 'channel', 'net_policy')); await lang(EN); say(vals('source', 'channel', 'net_policy'));
  a('save').fire('click'); say(await said(1)); await lang(DE); bye(vals('source', 'channel', 'net_policy'));
JS
)" "https://feed.example.com/g canary wifi, Save
https://feed.example.com/g canary wifi, Save
source saved
https://feed.example.com/g canary wifi" \
        && expect_eq "$(grep -e ^source= -e ^channel= -e ^net_policy= "$VD/config" | tr '\n' ' ')" "source=https://feed.example.com/g channel=canary net_policy=wifi "
}
# P2: the save of the source fails while the language changes: what was typed is there again, with Save
t_vdlu_page_language_typed_save_failed() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  put('source', 'https://feed.example.com/g', 'input'); put('net_policy', 'wifi', 'change'); HOLD = true; a('save').fire('click'); await held(1);
  await lang(DE, true); var n = READS; HELD[0].fail(); say(await said(1) === DE.saveFail ? 'failed' : SAID[0]); await until(function () { return READS > n; }); say(vals('source', 'net_policy'));
  await lang(EN); bye(vals('source', 'net_policy'));
JS
)" "failed
https://feed.example.com/g wifi, Save
https://feed.example.com/g wifi, Save"
}
# P2: a number: one in which the user is still typing when the new language arrives (its file is loaded meanwhile), and one
# whose save has failed: that one is the old number, as without a change of the language
t_vdlu_page_language_number() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  FOCUS = sw(p, 'boot_retry_minutes'); put('boot_retry_minutes', '45', 'input'); await lang(DE, true);
  await said(1); await until(function () { return vals('boot_retry_minutes') === '45'; }, 5000); say(vals('boot_retry_minutes'));
  HOLD = true; put('boot_retry_minutes', '60', 'change'); await held(1); HELD[0].fail(); await said(2); say(vals('boot_retry_minutes')); await lang(EN); bye(vals('boot_retry_minutes'));
JS
)" "45
45
45" && expect_eq "$(grep ^boot_retry_minutes= "$VD/config")" boot_retry_minutes=45
}
# P2: values that are on their way into the file when the language changes: they are not saved yet, and the new panel shows them,
# not the old ones, as it does for a switch
t_vdlu_page_language_values_being_saved() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  HOLD = true; put('source', 'https://feed.example.com/g', 'input'); put('net_policy', 'wifi', 'change'); a('save').fire('click'); await held(1);
  await lang(DE, true); say(vals('source', 'net_policy').replace(', Save', '')); HELD[0].ok(); await said(1); await lang(EN); say(vals('source', 'net_policy'));
  put('boot_retry_minutes', '45', 'change'); await held(2); await lang(DE, true); say(vals('boot_retry_minutes')); HELD[1].ok(); await said(2); await lang(EN); bye(vals('boot_retry_minutes'));
JS
)" "https://feed.example.com/g wifi
https://feed.example.com/g wifi
45
45"
}
# P2: each switch after a save that failed, then a change of the language: it shows the old state, which is what the file says
t_vdlu_page_language_switch_save_failed() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  HOLD = true; var n = 0;
  for (var k of ['auto_on_webui_open', 'auto_on_reboot', 'silent_update']) {
    var s = [state(sw(p, k))]; sw(p, k).fire('click'); s.push(state(sw(p, k))); await held(++n); HELD[n - 1].fail(); await said(n); s.push(state(sw(p, k)));
    await lang(n % 2 ? DE : EN); say(k + ': ' + s.concat(state(sw(p, k))).join(' '));
  }
  end();
JS
)" "auto_on_webui_open: on off on on
auto_on_reboot: on off on on
silent_update: off on off off" && expect_eq "$(grep -e ^auto_on -e ^silent "$VD/config" | tr '\n' ' ')" "auto_on_webui_open=1 auto_on_reboot=1 silent_update=0 "
}
# P2: each switch whose save is still under way when the language changes: it stays where the user put it; when the save has
# worked it stays so, when it has failed and the config is read again it shows the old state
t_vdlu_page_language_switch_being_saved() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  HOLD = true; var n = 0;
  for (var k of ['auto_on_webui_open', 'auto_on_reboot', 'silent_update']) for (var how of ['fail', 'ok']) {
    var s = [state(sw(p, k))]; sw(p, k).fire('click'); await held(++n); await lang(n % 2 ? DE : EN, true); s.push(state(sw(p, k)));
    var r = READS; HELD[n - 1][how](); await said(n); await until(function () { return READS > r; }); say(k + ' ' + how + ': ' + s.concat(state(sw(p, k))).join(' '));
  }
  end();
JS
)" "auto_on_webui_open fail: on off on
auto_on_webui_open ok: on off off
auto_on_reboot fail: on off on
auto_on_reboot ok: on off off
silent_update fail: off on off
silent_update ok: off on on" && expect_eq "$(grep -e ^auto_on -e ^silent "$VD/config" | tr '\n' ' ')" "auto_on_webui_open=0 auto_on_reboot=0 silent_update=1 "
}
# P2: the same when the phone does not answer the read after the failed save: the page has said that the save failed, so the
# switch shows the old state at once and not only when an answer comes (a read is given up after 60 s)
t_vdlu_page_language_switch_failed_no_read() {
    node -e "" >/dev/null 2>&1 || return 77
    lang_setup || return 1
    expect_eq "$(upd_lang <<'JS'
  HOLD = true; sw(p, 'auto_on_reboot').fire('click'); await held(1); await lang(DE, true); say(state(sw(p, 'auto_on_reboot')));
  DEAF = true; HELD[0].fail(); say(await said(1) === DE.saveFail ? 'failed' : SAID[0]); await until(function () { return state(sw(p, 'auto_on_reboot')) === 'on'; }, 2000); bye(state(sw(p, 'auto_on_reboot')));
JS
)" "off
failed
on"
}

# --- the updater: damaged downloads, saved copies, a flash in between, the wait after a boot -----
# fl_trees [rule] [abis]: the module in versions 1 to 4 ($W/v1 ...) and a feed of each ($W/f1 ...). a.txt, common/b.sh,
# module.prop, webroot/y.js and webroot/z.js (the last live file) differ in each, gone.txt never does, common/new.sh is new
# in 3. With "rule" a.rule and z.rule, swapped in at boot; with "abis" a program for two ABIs (the phone here is x86_64).
fl_trees() {
    for _v in 1 2 3 4; do
        _d=$W/v$_v; vdlu_tree "$_d" $_v; printf '#!/bin/sh\necho b %s\n' $_v > "$_d/common/b.sh"
        mkdir "$_d/webroot"; echo "y $_v" > "$_d/webroot/y.js"; echo "z $_v" > "$_d/webroot/z.js"
        [ $_v -lt 3 ] || echo "new in 3" > "$_d/common/new.sh"
        case " $* " in *" rule "*) echo "a $_v" > "$_d/a.rule"; echo "z $_v" > "$_d/z.rule" ;; esac
        case " $* " in *" abis "*) for _a in arm64-v8a x86_64; do mkdir -p "$_d/bin/$_a"; echo "$_a $_v" > "$_d/bin/$_a/tool"; done ;; esac
        vfeed "$_d" "$W/f$_v" $_v
    done
}
fl_feed() { rm -rf "$W/feed"; cp -R "$W/f$1" "$W/feed"; }
# fl_put <version> <module folder>: the files of that version, of the ABIs only the one of this phone
fl_put() { (cd "$W/v$1" && tar -cf - .) | (cd "$2" && tar -xf -); rm -rf "$2/bin/arm64-v8a"; }
# fl_phone: a phone with version 1 where the managers have it, its record in place; the feed is at 3
fl_phone() {
    fl_off; rm -rf "$ROOT/data/adb/modules" "$ROOT/data/adb/modules_update" "$DATA/vdlu" "$W/installed" "$W/vd"
    vdlu_setup; mkdir -p "$ROOT/data/adb/modules"
    mv "$MD" "$ROOT/data/adb/modules/vddropbear"; mv "$VD" "$DATA/vdlu"; MD=$ROOT/data/adb/modules/vddropbear VD=$DATA/vdlu
    fl_put 1 "$MD"; cp "$W/f1/manifest.json" "$VD/current.json"; fl_feed 3
}
# fl_flash <version> [nobase]: what Magisk, KernelSU and APatch do with a zip while the phone runs: it goes to
# modules_update, its customize.sh runs (the module's own, with the lines the build adds), module.prop is copied into the
# running old tree. https://github.com/topjohnwu/Magisk/blob/master/scripts/util_functions.sh (install_module),
# https://github.com/tiann/KernelSU/blob/main/userspace/ksud/src/installer.sh,
# https://github.com/bmax121/APatch/blob/main/apd/assets/installer.sh
# fl_reboot: the flashed tree takes the place of the old one, and a lock is from the boot before
# (one with no pid counts as taken for two minutes, which are over)
fl_flash() {
    NEW=$ROOT/data/adb/modules_update/vddropbear; rm -rf "$NEW"; mkdir -p "$NEW"
    cp -R "$MOD/common" "$MOD/.vd" "$MOD/customize.sh" "$NEW/"; cp -R "$MD/vdlu" "$NEW/vdlu"; rm -f "$NEW/vdlu/flashed" "$NEW/vdlu/baseline.json"
    grep -q '^# fork: VDLU feed and key on every flash' "$NEW/customize.sh" || cat "$REPO/.forgejo/vdlu/customize-fork.sh" >> "$NEW/customize.sh"
    grep -E '^(profile|source|channel|key_id|pubkey_dir|net_policy)=' "$VD/config" > "$NEW/vdlu/config.default"
    [ "${2:-}" = nobase ] || cp "$W/f$1/manifest.json" "$NEW/vdlu/baseline.json"
    fl_put "$1" "$NEW"; find "$NEW" -name '*.sha256' -exec rm -f {} +
    (MODPATH=$NEW; ui_print() { echo "$1"; }; grep_prop() { sed -n "s/^$1=//p" "$2"; }
     set_perm() { :; }; set_perm_recursive() { :; }; . "$NEW/customize.sh") > "$W/flash.out" 2>&1 || { fail "the flash: $(tail -n 2 "$W/flash.out")"; return 1; }
    rm -f "$NEW/customize.sh"; : > "$MD/update"; cp -af "$NEW/module.prop" "$MD/module.prop"
}
# fl_blind: the updater in the old tree is one from before the rule that it waits (flash_waits): it does not see the flash
fl_blind() { rm -f "$MD/update"; }
fl_reboot() { rm -rf "$MD"; mv "$ROOT/data/adb/modules_update/vddropbear" "$MD"; fl_newboot; }
fl_newboot() {
    [ -d "$VD/lock.d" ] || return 0
    echo 00000000-0000-0000-0000-000000000000 > "$VD/lock.d/boot"; [ -s "$VD/lock.d/pid" ] || touch -t 202001010000 "$VD/lock.d"
}
# fl_at <file> <what>: from now on, when the updater moves that file (of the module, or an absolute path) into place:
# refuse = it cannot; cut = the power goes right after it, once; cancel = the user cancels right after it, once;
# damage = gone.txt is damaged right after it, once. $W/at tells that it came to that. fl_off: no more of it.
fl_at() {
    case "$1" in /*) _p=$1 ;; *) _p=$MD/$1 ;; esac
    _mv=$(PATH=${PATH#*:}; command -v mv); fl_off
    case "$2" in
        refuse) _do=": > \"$W/at\"; echo 'mv: No space left on device' >&2; exit 1" ;;
        cut) _do="[ -e \"$W/at\" ] || { \"$_mv\" \"\$@\"; : > \"$W/at\"; kill -9 \$PPID \$(cat \"$VD/lock.d/pid\"); exit 1; }" ;;
        cancel) _do="[ -e \"$W/at\" ] || { : > \"$W/at\"; : > \"$VD/cancel\"; }" ;;
        damage) _do="[ -e \"$W/at\" ] || { : > \"$W/at\"; echo x >> \"$MD/gone.txt\"; }" ;;
    esac
    printf '#!/bin/sh\nfor d; do :; done\n[ "$d" != "%s" ] || { %s; }\nexec "%s" "$@"\n' "$_p" "$_do" "$_mv" > "$W/mv.new"
    chmod 755 "$W/mv.new"; "$_mv" "$W/mv.new" "$STUB/mv"
}
fl_off() { rm -f "$STUB/mv" "$W/at"; }
# fl_met <when>: it came to that, and the stand-in is gone
fl_met() { [ -e "$W/at" ] || { fail "$1: not reached: $(tail -n 2 "$W/run.out")"; return 1; }; fl_off; }
# fl_is <version> <when>: every module file is the one of that version, and nothing that is new in a later one is there.
# If not, it tells for each file the versions whose content it has.
fl_is() {
    _o="" _w=0
    for _f in $(cd "$W/v4" && find . -type f | sed 's|^\./||' | LC_ALL=C sort); do
        _h=; for _v in 1 2 3 4; do ! cmp -s "$MD/$_f" "$W/v$_v/$_f" 2>/dev/null || _h=$_h$_v; done
        [ -n "$_h" ] || { [ -e "$MD/$_f" ] && _h=damaged || _h=missing; }
        _o="$_o $_f:$_h"; _want=$1; [ -e "$W/v$1/$_f" ] || _want=missing
        case "$_f" in bin/arm64-v8a/*) _want=missing ;; esac
        case "$_h" in *"$_want"*) ;; *) _w=1 ;; esac
    done
    [ $_w = 0 ] || fail "$2: not the files of version $1:$_o"
}
fl_blob() { sha256sum "$W/v$1/$2" | cut -d' ' -f1; }
# fl_ends <version> <when>: that update is through
fl_ends() { expect_eq "$(wb_state)" DONE || { fail "$2: $(tail -n 2 "$W/run.out")"; return 1; }; [ ! -e "$VD/target.json" ] || { fail "$2: still begun"; return 1; }; fl_is "$1" "$2"; }

# U2: a file that was downloaded and is then damaged on the phone (emptied or cut by a power cut, gone) is loaded again by
# the next run, that file only, and the update goes through; a file that waits for the reboot too
t_vdlu_damaged_download_fetched_again() {
    fl_trees rule; _r=0
    for _k in "emptied run a.txt" "cut boot common/b.sh" "gone run module.prop" "emptied boot z.rule"; do
        set -- $_k; fl_phone; wt_net wifi; echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"; wb_run run; rm "$W/busy"
        _b=$VD/blobs/$(fl_blob 3 "$3"); expect_eq "$(wb_state)" DEFERRED && [ -s "$_b" ] || { fail "$_k: not downloaded: $(cat "$W/run.out")"; return 1; }
        case $1 in emptied) : > "$_b" ;; cut) head -c 3 "$_b" > "$W/half"; cat "$W/half" > "$_b" ;; gone) rm "$_b" ;; esac
        : > "$W/req"; wb_run "$2"
        case "$2:$(wb_state)" in run:PENDING_REBOOT|boot:DONE) ;; *) fail "$_k: $(wb_state), $(tail -n 1 "$W/run.out")"; _r=1; continue ;; esac
        expect_eq "$(grep blobs/ "$W/req" | sed 's|.*blobs/||')" "$(fl_blob 3 "$3")" || { fail "$_k: what was loaded"; _r=1; }
        [ $2 = boot ] || wb_run boot; fl_ends 3 "$_k" || _r=1
    done
    return $_r
}
# U2: a damaged download is not loaded again over a network the policy does not allow, whatever its row says ("fetched",
# or "pending" after a way back): the update waits, and goes through on an allowed one. A whole one still needs no network.
t_vdlu_damaged_download_waits_for_network() {
    fl_trees; _r=0
    for _k in "fetched damaged" "pending damaged" "pending whole"; do
        set -- $_k; fl_phone; wt_net wifi; sed -i 's/^net_policy=.*/net_policy=wifi/' "$VD/config"
        echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"; wb_run run; rm "$W/busy"
        _b=$VD/blobs/$(fl_blob 3 a.txt); expect_eq "$(wb_state)" DEFERRED && [ -s "$_b" ] || { fail "$_k: not downloaded"; return 1; }
        awk -F'\t' -v s="$1" 'BEGIN { OFS = FS } $7 == "a.txt" { $2 = s } { print }' "$VD/plan.tsv" > "$W/plan" && cat "$W/plan" > "$VD/plan.tsv"
        [ $2 = whole ] || : > "$_b"
        echo mobile > "$W/net"; : > "$W/req"; wb_run run
        expect_eq "$(grep -c blobs/ "$W/req")" 0 || { fail "$_k: loaded over mobile data"; _r=1; }
        if [ $2 = whole ]; then fl_ends 3 "$_k" || _r=1; continue; fi
        expect_eq "$(wb_state)" DEFERRED && expect_has "$(cat "$VD/journal.json")" "waiting for wifi network" && fl_is 1 "$_k, mobile data" \
            || { fail "$_k: $(tail -n 1 "$W/run.out")"; _r=1; continue; }
        echo wifi > "$W/net"; wb_run run; fl_ends 3 "$_k, Wi-Fi" || _r=1
    done
    return $_r
}
# U5: a file that is the same in both versions fails the check at the end, is whole again at the next run, and that run
# fails at a later file: the way back leaves it where it is. Its row says skipped: this update did not write it.
t_vdlu_unchanged_file_survives_way_back() {
    fl_trees; fl_phone
    fl_at module.prop damage; wb_run run; fl_met "the first run" || return 1
    expect_has "$(cat "$VD/journal.json")" "commit verify failed: gone.txt" || return 1
    cp "$W/v1/gone.txt" "$MD/gone.txt"; fl_at webroot/z.js refuse; wb_run run; fl_met "the second run" || return 1
    expect_eq "$(wb_state)" ERROR || return 1; _r=0
    fl_is 1 "after the way back" || _r=1
    veng status 2>/dev/null | tr '{' '\n' > "$W/items"
    expect_eq "$(sed -n 's|^"path":"gone.txt".*"st":"\([a-z]*\)".*|\1|p' "$W/items")" skipped || { fail "the row of gone.txt"; _r=1; }
    wb_run run; fl_ends 3 "the third run" || _r=1
    return $_r
}
# U5: the way back leaves a file the record names with this very content, also when a row says "applied" and has no saved
# copy (the updaters before this one wrote such rows); what has a copy is the old one again.
t_vdlu_way_back_keeps_recorded() {
    fl_trees; _r=0
    fl_phone; fl_at module.prop cut; wb_run run; fl_met "cut" || return 1; fl_newboot
    awk -F'\t' 'BEGIN { OFS = FS } $7 == "gone.txt" { $2 = "applied" } { print }' "$VD/plan.tsv" > "$W/plan" && cat "$W/plan" > "$VD/plan.tsv"
    fl_at webroot/z.js refuse; wb_run run; fl_met "second run" || return 1
    cmp -s "$MD/gone.txt" "$W/v1/gone.txt" || { fail "gone.txt, the same in both versions, was removed"; _r=1; }
    for _f in a.txt common/b.sh module.prop webroot/y.js webroot/z.js; do cmp -s "$MD/$_f" "$W/v1/$_f" || { fail "$_f is not the old one"; _r=1; }; done
    return $_r
}
# U5: a file that is new in the version goes away with it, with a record and without one (a zip that is no release has no
# baseline.json): the root manager would run a boot-completed.sh in the old version.
t_vdlu_way_back_new_files_gone() {
    fl_trees; printf '#!/bin/sh\necho 3\n' > "$W/v3/boot-completed.sh"; rm -rf "$W/f3"; vfeed "$W/v3" "$W/f3" 3; _r=0
    for _k in record "no record"; do
        fl_phone; [ "$_k" = record ] || rm "$VD/current.json"
        fl_at webroot/z.js damage; wb_run run; fl_met "$_k" || return 1
        expect_has "$(cat "$VD/journal.json")" "rolled back" || { fail "$_k: no way back"; return 1; }
        for _f in common/new.sh boot-completed.sh; do [ ! -e "$MD/$_f" ] || { fail "$_k: $_f of version 3 is in version 1"; _r=1; }; done
    done
    return $_r
}
# U4: the copies an earlier update to the same version saved are not used by a new one. Update 1 to 3 (it fails and goes
# back, or goes through), then version 2 (by a flash, or its folder is put back by hand), then the update to 3 fails: the
# files are those of 2. Also when the power goes in the moment the new plan is saved. After that the update goes through.
t_vdlu_copies_of_earlier_update_dropped() {
    fl_trees; _r=0
    for _k in "fails flash whole" "through flash whole" "fails hand whole" "through hand whole" "through hand cut"; do
        set -- $_k; fl_phone
        [ $1 = through ] || fl_at webroot/z.js refuse
        wb_run run; [ $1 = through ] || fl_met "$_k" || return 1
        [ $1 = through ] && _is=3 || _is=1; fl_is $_is "$_k, the first update" || return 1
        [ -e "$VD/rollback/3/a.txt" ] || { fail "$_k: no saved copy to begin with"; return 1; }
        if [ $2 = flash ]; then fl_flash 2 && fl_reboot || return 1
        else rm -rf "$MD/common" "$VD/target.json" "$VD/target.bak" "$VD"/plan.* "$VD/journal.json"; fl_put 2 "$MD"; cp "$W/f2/manifest.json" "$VD/current.json"; fi
        if [ $3 = cut ]; then fl_at "$VD/target.json" cut; wb_run run; fl_met "$_k, the plan" || return 1; fl_newboot; fi
        fl_at webroot/z.js refuse; wb_run boot; fl_met "$_k, the second update" || return 1
        fl_is 2 "$_k, the second update went back" || _r=1
        wb_run run; fl_ends 3 "$_k, with room again" || _r=1
    done
    return $_r
}
# U4: an update that is taken up again keeps its copies, also when its plan was lost and is made again. And with no flash
# in between it is never dropped: cut off after module.prop, taken up (the journal then says "from 3"), the way back cut
# off after module.prop is the old one again, and once more no room: version 1, whole. With room: version 3, offline too.
t_vdlu_resumed_update_keeps_copies() {
    fl_trees
    fl_phone; fl_at module.prop cut; wb_run run; fl_met "cut off" || return 1; fl_newboot; rm "$VD/plan.tsv"
    fl_at webroot/z.js refuse; wb_run run; fl_met "plan lost" || return 1
    cmp -s "$VD/rollback/3/a.txt" "$W/v1/a.txt" || { fail "plan lost: the saved copy of a.txt is gone"; return 1; }
    wb_run run; wb_run run; fl_ends 3 "plan lost, with room" || return 1
    fl_phone; fl_at module.prop cut; wb_run run; fl_met "cut off" || return 1; fl_newboot
    fl_at webroot/z.js refuse; sed "s|^for d.*|&\n[ ! -e \"$W/at\" ] \|\| [ \"\$d\" != \"$MD/module.prop\" ] \|\| { \"$_mv\" \"\$@\"; : > \"$W/back\"; kill -9 \$PPID \$(cat \"$VD/lock.d/pid\"); exit 1; }|" "$STUB/mv" > "$W/mv.new"
    cat "$W/mv.new" > "$STUB/mv"; wb_run boot; fl_met "way back" || return 1; fl_newboot
    [ -e "$W/back" ] && cmp -s "$MD/module.prop" "$W/v1/module.prop" || { fail "the way back was not cut off after module.prop"; return 1; }
    fl_at webroot/z.js refuse; wb_run boot; fl_met "third run" || return 1
    fl_is 1 "no room three times" || return 1
    mv "$W/feed" "$W/feed.off"; wb_run boot; fl_ends 3 "with room, no feed"
}

# U3: version 2 is flashed, and before the reboot the page updates the old tree to 3. After the reboot the record says 3
# while 2 is installed: `check` offers 3, run and boot install it with the file that is new in it, and version 4 after it
# is whole too. Whatever is started first in the flashed tree.
t_vdlu_flash_update_before_reboot() {
    fl_trees; _r=0
    for _k in check run boot; do
        fl_phone; fl_flash 2 || return 1; fl_blind
        wb_run run; fl_ends 3 "$_k: the old tree" || return 1
        fl_reboot; fl_is 2 "$_k: the reboot" || return 1
        if [ $_k = check ]; then expect_has "$(veng check 2>/dev/null)" '{"update":true,"from":2,"to":3,' || _r=1; wb_run run
        else wb_run $_k; fi
        fl_ends 3 "$_k first after the reboot" || _r=1
        fl_feed 4; wb_run run; fl_ends 4 "$_k: the version after it" || _r=1
    done
    return $_r
}
# U4: version 2 is flashed, the update of the old tree to 3 is cut off halfway (the reboot itself does it), and the reboot
# brings 2: the half update is not taken up over the flashed files. The boot run installs 3 whole; with auto_on_reboot=0
# it leaves 2 whole, and the update by hand installs 3.
t_vdlu_flash_over_half_update() {
    fl_trees; _r=0
    for _k in "a.txt 1" "common/b.sh 0" "common/new.sh 1" "module.prop 0" "webroot/y.js 1" "webroot/y.js 0"; do
        set -- $_k; fl_phone; fl_flash 2 || return 1; fl_blind; echo "auto_on_reboot=$2" >> "$VD/config"
        fl_at "$1" cut; wb_run run; fl_met "$_k" || return 1
        fl_reboot; fl_is 2 "$_k: the reboot" || return 1; wb_run boot
        if [ "$2" = 0 ]; then
            fl_is 2 "cut off after $1, auto_on_reboot=0, boot" || _r=1
            [ ! -e "$VD/target.json" ] || { fail "$_k: an update is still begun"; _r=1; }
            wb_run run
        fi
        fl_ends 3 "cut off after $1, auto_on_reboot=$2" || _r=1
    done
    return $_r
}
# U3/U4: version 2 is flashed and the update of the old tree to 3 waits for the reboot, which brings 2. Nothing waits any
# more then: the boot run makes 3 of it, the files for the reboot too; with auto_on_reboot=0 `check` offers 3, the page
# is not told to reboot, and the update by hand and the boot after it bring 3.
t_vdlu_flash_waiting_for_reboot() {
    fl_trees rule; _r=0
    for _k in 1 0; do
        fl_phone; fl_flash 2 || return 1; fl_blind; echo "auto_on_reboot=$_k" >> "$VD/config"
        wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "the old tree: $(cat "$W/run.out")"; return 1; }
        fl_reboot; wb_run boot
        if [ $_k = 0 ]; then
            fl_is 2 "auto_on_reboot=0, the first boot" || _r=1
            expect_not "$(veng status 2>/dev/null)" PENDING_REBOOT || _r=1
            expect_has "$(veng check 2>/dev/null)" '{"update":true,"from":2,"to":3,' || _r=1
            wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || _r=1; wb_run boot
        fi
        fl_ends 3 "auto_on_reboot=$_k" || _r=1
    done
    return $_r
}
# fl_clean <when>: nothing of an update made before the flash is left, the record is the one the flashed zip brought
fl_clean() {
    _w=0
    for _f in target.json target.bak plan.tsv plan.del journal.json repair; do [ ! -e "$VD/$_f" ] || { fail "$1: $_f is still there"; _w=1; }; done
    for _f in staged rollback; do [ -z "$(find "$VD/$_f" -type f 2>/dev/null)" ] || { fail "$1: files are still in $_f/"; _w=1; }; done
    if [ -e "$MD/vdlu/baseline.json" ]; then cmp -s "$MD/vdlu/baseline.json" "$VD/current.json" || { fail "$1: current.json is not baseline.json"; _w=1; }
    else [ ! -e "$VD/current.json" ] || { fail "$1: there is a record without a baseline.json"; _w=1; }; fi
    return $_w
}
# fl_dirty: version 2 flashed, the old tree half at 3 (a file staged, live files written and saved), then the reboot
fl_dirty() { fl_phone; fl_flash 2 "${1:-}" || return 1; fl_blind; fl_at webroot/y.js cut; wb_run run; fl_met "half update" || return 1; [ -s "$VD/staged/a.rule.vdlu-new" ] && [ -s "$VD/rollback/3/a.txt" ] || { fail "fixture"; return 1; }; fl_reboot; }
# U3/U4: the installer leaves the empty file vdlu/flashed in the flashed tree, not in the running one. The first of check,
# run, resume and boot clears up and removes it; status and cancel take no lock and touch nothing, nor does a start that
# finds the lock taken. The downloads and the config stay, and `check` answers as on a phone that never had another tree.
t_vdlu_flash_mark_every_verb() {
    fl_trees rule; _r=0
    fl_phone; rm -rf "$MD"; mkdir -p "$MD"; cp -R "$REPO/module/vdlu" "$MD/vdlu"; cp "$W/keys/test-2026.pub" "$MD/vdlu/keyring/"; printf '#!/bin/sh\nexit 0\n' > "$MD/vdlu/ed25519-mini"; chmod 755 "$MD/vdlu/ed25519-mini"
    fl_put 2 "$MD"; cp "$W/f2/manifest.json" "$VD/current.json"; _plain=$(veng check 2>/dev/null)
    fl_dirty || return 1; cp -Rp "$MD" "$W/snap-m"; cp -Rp "$VD" "$W/snap-d"
    [ -f "$MD/vdlu/flashed" ] && [ ! -s "$MD/vdlu/flashed" ] || { fail "the flashed tree has no empty file vdlu/flashed"; return 1; }
    for _k in check run resume boot status cancel busy; do
        rm -rf "$MD" "$VD"; cp -Rp "$W/snap-m" "$MD"; cp -Rp "$W/snap-d" "$VD"; echo auto_on_reboot=0 >> "$VD/config"; cp "$VD/config" "$W/config"; ls "$VD/blobs" > "$W/blobs"
        if [ $_k = busy ]; then
            rm -rf "$VD/lock.d"; mkdir "$VD/lock.d"; echo $$ > "$VD/lock.d/pid"; cat /proc/sys/kernel/random/boot_id > "$VD/lock.d/boot"
            expect_eq "$(veng check 2>/dev/null)" '{"ok":false,"error":"busy"}' || _r=1
        else veng $_k > "$W/out" 2>"$W/run.out"; fi
        cmp -s "$VD/config" "$W/config" || { fail "$_k: the config was changed"; _r=1; }
        case $_k in
            status|cancel|busy) [ -e "$MD/vdlu/flashed" ] && [ -e "$VD/target.json" ] && [ -e "$VD/rollback/3/a.txt" ] || { fail "$_k: something was cleared"; _r=1; }; continue ;;
        esac
        [ ! -e "$MD/vdlu/flashed" ] || { fail "$_k: vdlu/flashed is still there"; _r=1; }
        case $_k in
            run) wb_run boot; fl_ends 3 "run, and the boot after it" || _r=1 ;;
            *) fl_is 2 "$_k" || _r=1; rm -f "$VD/cancel"; [ $_k != resume ] || expect_not "$(cat "$VD/journal.json" 2>/dev/null)" '"target":3' && rm -f "$VD/journal.json" || _r=1
               fl_clean "$_k" || _r=1; expect_eq "$(ls "$VD/blobs")" "$(cat "$W/blobs")" || { fail "$_k: the downloads"; _r=1; } ;;
        esac
        [ $_k != check ] || expect_eq "$(sed 's/"fetch":[0-9]*/"fetch":N/' "$W/out")" "$(printf '%s' "$_plain" | sed 's/"fetch":[0-9]*/"fetch":N/')" || _r=1
    done
    return $_r
}
# U3/U4: the power goes after any single step of that clearing up (each cp, mv, rm, ln, mkdir, chmod and sync): vdlu/flashed goes last,
# so it is still there or everything is done, and the next boot brings version 3 whole. The same when the copy of the
# record is cut in the middle, by the power or in silence by a full disk.
t_vdlu_flash_clean_up_power_any_step() {
    fl_trees rule; fl_dirty || return 1
    [ -e "$MD/vdlu/flashed" ] || { fail "the installer left no vdlu/flashed"; return 1; }
    cp -Rp "$MD" "$W/snap-m"; cp -Rp "$VD" "$W/snap-d"; _cp=$(PATH=${PATH#*:}; command -v cp)
    cat > "$W/tick" <<EOF
if [ -e "$MD/vdlu/flashed" ] || [ ! -e "$W/last" ]; then
    [ -e "$MD/vdlu/flashed" ] || : > "$W/last"
    n=\$((\$(cat "$W/left") - 1)); echo \$n > "$W/left"
    [ \$n -gt 0 ] || { : > "$W/left"; kill -9 \$PPID \$(cat "$VD/lock.d/pid" 2>/dev/null); }
fi
EOF
    for _t in cp mv rm ln mkdir chmod sync; do
        printf '#!/bin/sh\n' > "$W/t-$_t"
        [ $_t != cp ] || cat >> "$W/t-cp" <<EOF
s= d=; for a; do s=\$d; d=\$a; done
case "\$d" in "$VD/current.json"*) if [ -s "$W/half" ]; then
    h=\$(cat "$W/half"); : > "$W/half"; head -c 100 "\$s" > "\$d"; [ \$h != power ] || kill -9 \$PPID \$(cat "$VD/lock.d/pid"); exit 0
fi ;; esac
EOF
        printf '"%s" "$@"; rc=$?\n[ ! -s "%s/left" ] || . "%s/tick"\nexit $rc\n' "$(PATH=${PATH#*:}; command -v $_t)" "$W" "$W" >> "$W/t-$_t"
    done
    chmod 755 "$W"/t-*; for _t in mv rm ln mkdir sync chmod cp; do "$_cp" -p "$W/t-$_t" "$STUB/$_t"; done
    : > "$W/left"; step=0 _half="power silent" _r=0
    while :; do
        rm -rf "$MD" "$VD" "$W/last"; cp -Rp "$W/snap-m" "$MD"; cp -Rp "$W/snap-d" "$VD"; : > "$W/half"
        if [ -n "$_half" ]; then _k="the record is cut (${_half%% *})"; echo ${_half%% *} > "$W/half"; case "$_half" in *" "*) _half=${_half#* } ;; *) _half= ;; esac
        else step=$((step + 1)); [ $step -lt 120 ] || { fail "no end"; return 1; }; _k="the power went after step $step"; echo $step > "$W/left"; fi
        wb_run boot; _more=1; [ ! -s "$W/left" ] || _more=0; : > "$W/left"
        [ ! -s "$W/half" ] || { fail "the record was not copied"; return 1; }
        case "$_k" in *silent*) ;; *) [ $_more = 0 ] || [ -e "$MD/vdlu/flashed" ] || fl_clean "$_k, vdlu/flashed is gone" || return 1 ;; esac
        [ $_more = 1 ] || break
        fl_newboot; wb_run boot; [ ! -e "$MD/vdlu/flashed" ] || { fail "$_k: vdlu/flashed is still there"; return 1; }
        fl_is 3 "$_k" && [ ! -e "$VD/target.json" ] || { fail "$_k: $(tail -n 2 "$W/run.out")"; return 1; }
    done
    [ -e "$W/last" ] || { fail "vdlu/flashed was never removed"; return 1; }
    fl_ends 3 "never cut" || return 1
    [ "$step" -gt 6 ] || fail "only $step steps seen"
}
# U3: the flashed zip has no baseline.json: there is no record then, and every file the tree lacks is loaded, those of
# other ABIs stay away. Also when the update is stopped and its plan is lost: the plan made again knows it as well.
t_vdlu_flash_without_baseline() {
    fl_trees abis; _r=0
    for _k in "whole boot" "whole run" "lost run"; do
        set -- $_k; fl_phone; fl_flash 2 nobase || return 1; fl_blind; wb_run run; fl_ends 3 "$_k: the old tree" || return 1
        fl_reboot; rm "$MD/webroot/y.js"    # one more file that is not there
        out=$(veng check 2>/dev/null); expect_has "$out" '{"update":true,"from":2,"to":3,' || _r=1
        [ ! -e "$VD/current.json" ] || { fail "$_k: a record without a baseline"; _r=1; }
        if [ $1 = lost ]; then
            : > "$VD/cancel"; wb_run run; [ -s "$VD/target.json" ] && expect_has "$(cat "$VD/journal.json")" '"cancelled":true' || { fail "$_k: not stopped"; return 1; }
            rm "$VD/plan.tsv"
        fi
        wb_run $2; fl_ends 3 "$_k" || _r=1
    done
    return $_r
}
# U3/U4: phones with an updater of engine 10 to 13. Those of 10 and 11 write no target.bak and no plan.count, 10 no more than
# the pid into the lock. An update they have begun is finished as before when no zip was flashed; between a flash and the
# reboot it is dropped with everything else, through the first start of the flashed tree.
t_vdlu_flash_over_old_engines() {
    fl_trees rule; _r=0
    for _k in "10 begun" "13 begun" "10 flash" "11 flash" "13 flash"; do
        set -- $_k; fl_phone; [ $2 = begun ] || { fl_flash 2 && fl_blind; } || return 1
        fl_at webroot/y.js cut; wb_run run; fl_met "$_k" || return 1
        [ $1 = 13 ] || rm -f "$VD/target.bak" "$VD/plan.count" "$VD/plan.settled" "$VD/lock.d/start"
        [ $1 = 10 ] && rm -f "$VD/lock.d/boot"
        if [ $2 = flash ]; then fl_reboot; [ $1 = 10 ] && rm -f "$VD/lock.d/boot"; wb_run boot
        else wb_run boot; fi
        fl_ends 3 "engine $_k" || _r=1
    done
    return $_r
}
# U6: a row of the plan cannot be written while the files are put in place (full disk): the file it is about is put back
# and the update goes back, whole. Only that row, every row from there on, and the row of a file that waits for the
# reboot. With room again the update goes through.
t_vdlu_row_not_written_goes_back() {
    fl_trees rule; _r=0; _awk=$(PATH=${PATH#*:}; command -v awk)
    cat > "$STUB/awk" <<EOF
#!/bin/sh
case "\$(readlink /proc/\$\$/fd/1)" in "$DATA/vdlu/plan.tsv"?*) ;; *) exec "$_awk" "\$@" ;; esac
"$_awk" "\$@" > "$W/rows"; rc=\$?
if [ -s "$W/norow" ] && { [ -e "$W/all" ] || grep -q "\$(cat "$W/norow")" "$W/rows"; }; then
    : > "$W/at"; [ ! -e "$W/then" ] || : > "$W/all"; head -c 40 "$W/rows"; echo "awk: No space left on device" >&2; exit 2
fi
cat "$W/rows"; exit \$rc
EOF
    chmod 755 "$STUB/awk"; _tab=$(printf '\t')
    for _k in "common/b.sh applied" "common/new.sh applied" "common/b.sh applied then" "z.rule staged"; do
        set -- $_k; : > "$W/norow"; rm -f "$W/all" "$W/then"; fl_phone; [ -z "${3:-}" ] || : > "$W/then"
        printf '%s\n' "^[a-z]*$_tab$2$_tab.*$_tab$1\$" > "$W/norow"
        wb_run run; fl_met "$_k" || return 1
        expect_eq "$(wb_state)" ERROR || { fail "$_k: $(tail -n 1 "$W/run.out")"; _r=1; }
        fl_is 1 "the row of $1 cannot be written${3:+, nor any after it}" || _r=1
        : > "$W/norow"; _i=0
        while [ $_i -lt 3 ] && [ "$(wb_state)" != DONE ]; do _i=$((_i + 1)); wb_run boot; done
        fl_ends 3 "$_k, with room again" || _r=1
    done
    return $_r
}
# U6: the way back starts with removing the updater's own scratch files, so that the old files find more room: when the
# first of them is copied back, less than half of what lay in .work when the update failed is left
t_vdlu_way_back_clears_scratch() {
    fl_trees; fl_phone; fl_at webroot/z.js refuse; _cp=$(PATH=${PATH#*:}; command -v cp)
    _size="cat \"$VD/.work/\"* 2>/dev/null | wc -c"
    sed "s#^for d.*#&\n[ \"\$d\" != \"$MD/webroot/z.js\" ] || $_size > \"$W/before\"#" "$STUB/mv" > "$W/mv.new"; cat "$W/mv.new" > "$STUB/mv"
    printf '#!/bin/sh\ncase "$*" in *"%s/rollback/3/"*" %s/"*) [ ! -s "%s/before" ] || [ -s "%s/after" ] || %s > "%s/after" ;; esac\nexec "%s" "$@"\n' "$VD" "$MD" "$W" "$W" "$_size" "$W" "$_cp" > "$W/cp.new"
    chmod 755 "$W/cp.new"; "$_cp" -p "$W/cp.new" "$STUB/cp"
    wb_run run; fl_met "the update" || return 1; fl_is 1 "gone back" || return 1
    [ -s "$W/before" ] && [ -s "$W/after" ] || { fail "the way back was not seen"; return 1; }
    _b=$(($(cat "$W/before"))) _a=$(($(cat "$W/after"))); [ $_b -gt 1000 ] || { fail "fixture: $_b bytes"; return 1; }
    [ $((_a * 2)) -lt $_b ] || { fail "$_b bytes of scratch files when it failed, still $_a when the first file is put back"; return 1; }
    rm "$STUB/cp"; wb_run run; fl_ends 3 "with room again"
}
# U6, on a disk that is really full (a tmpfs of a fixed size): an update fails for room and the power goes in its way back;
# then (filled) others take what was left, to the last byte. The next boot may leave versions mixed, each file whole, but
# it does not take the healthy target.json for damaged and does not forget the update. With room again it goes through from
# what is on the phone, with no feed. Needs unshare with user namespaces and mount (else SKIP).
t_vdlu_full_disk_begun_update_kept() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    vdlu_setup
    for _v in 1 3; do
        mkdir -p "$W/v$_v"; printf 'id=vddropbear\nversionCode=%s\n' $_v > "$W/v$_v/module.prop"
        for _f in a b c d; do head -c 49152 /dev/zero | tr '\0' $_v > "$W/v$_v/$_f.bin"; echo $_f >> "$W/v$_v/$_f.bin"; done
    done
    head -c 49152 /dev/zero | tr '\0' n > "$W/v3/aa.bin"
    cp -R "$W/v1/." "$MD/"; vfeed "$W/v1" "$W/f1" 1; cp "$W/f1/manifest.json" "$VD/current.json"; vfeed "$W/v3" "$W/feed" 3
    echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"; wb_run run; rm "$W/busy"
    expect_eq "$(wb_state)" DEFERRED || { fail "$(cat "$W/run.out")"; return 1; }
    cat > "$W/ondisk" <<'EOS2'
D=$W/disk; mount -t tmpfs -o size=8m none "$D" || exit 99
cp -R "$W/installed" "$D/m" && cp -R "$W/vd" "$D/vd" && mkdir "$W/bin.$1.$2.$3" || exit 99
MODULE_DIR=$D/m VDLU_DIR=$D/vd MODID=vddropbear; export MODULE_DIR VDLU_DIR MODID
B=$W/bin.$1.$2.$3 when="$1, room $2, $3"
used() { df -Pk "$D" | awk 'END { print $3 }'; }
state() { sed -n 's/^[^[]*"state":"\([A-Z_]*\)".*/\1/p' "$D/vd/journal.json"; }
which() { for f in a.bin aa.bin b.bin c.bin d.bin module.prop; do
    if cmp -s "$D/m/$f" "$W/v1/$f" 2>/dev/null; then o=1; elif cmp -s "$D/m/$f" "$W/v3/$f" 2>/dev/null; then o=3; elif [ -e "$D/m/$f" ]; then o=cut; else o=missing; fi
    printf '%s:%s ' $f $o; done; }
# one: loaded and put in place in one run, so no scratch file of an earlier run is there to be written again
s=$(($(used) + $2)); case $3 in *one) grep -v apply_busy_file "$D/vd/config" > "$W/config"; rm -rf "$D/vd"; mkdir "$D/vd"; cp "$W/config" "$D/vd/config"; cp "$W/f1/manifest.json" "$D/vd/current.json" ;; esac
# the power goes before the first step of the way back (the new file is removed), or right before b.bin is put back
printf '#!/bin/sh\nfor d; do :; done\n[ "%s $d" != "first %s/aa.bin" ] || [ -e "%s/cut" ] || { : > "%s/cut"; kill -9 $PPID $(cat "%s/lock.d/pid"); exit 1; }\nexec "%s" "$@"\n' $1 "$D/m" "$B" "$B" "$D/vd" "$(command -v rm)" > "$B/rm"
printf '#!/bin/sh\nfor d; do :; done\nif [ "%s $d" = "mid %s/b.bin" ]; then [ ! -e "%s/b1" ] || [ -e "%s/cut" ] || { : > "%s/cut"; kill -9 $PPID $(cat "%s/lock.d/pid"); exit 1; }; : > "%s/b1"; fi\nexec "%s" "$@"\n' $1 "$D/m" "$B" "$B" "$B" "$D/vd" "$B" "$(command -v mv)" > "$B/mv"
chmod 755 "$B/rm" "$B/mv"
mount -o remount,size=${s}k,uid=0,gid=0 none "$D" || exit 99
{ PATH=$B:$PATH sh "$D/m/vdlu/update.sh" run > "$W/run.out" 2>&1; } 2>/dev/null
[ -e "$B/cut" ] || { echo "$when: the way back was not cut off: $(tail -n 2 "$W/run.out")"; exit 0; }
[ -s "$D/vd/target.json" ] || echo "$when: no begun update to look at"
rm -rf "$D/vd/lock.d"
case $3 in filled*) false ;; esac || cat /dev/zero > "$D/other" 2>/dev/null
sh "$D/m/vdlu/update.sh" boot > "$W/run.out" 2>&1
t=$(which); case "$t" in *cut*|a.bin:missing*|*[bcd].bin:missing*|*prop:missing*) echo "$when, next boot: $t" ;; esac
grep damaged "$W/run.out" | sed "s/^/$when, next boot: /"
[ -s "$D/vd/target.json" ] || echo "$when, next boot: the begun update is forgotten: $t"
rm -rf "$D/other" "$D/vd/lock.d"; mount -o remount,size=$(($(used) + 600))k,uid=0,gid=0 none "$D"
mv "$W/feed" "$W/feed.off"
for i in 1 2 3; do [ "$(state)" = DONE ] || sh "$D/m/vdlu/update.sh" boot > "$W/run.out" 2>&1; done
mv "$W/feed.off" "$W/feed"
t=$(which); [ "$(state) $t" = "DONE a.bin:3 aa.bin:3 b.bin:3 c.bin:3 d.bin:3 module.prop:3 " ] || echo "$when, with room again: $(state) $t$(tail -n 1 "$W/run.out")"
exit 0
EOS2
    _r=0
    for _k in "first 200 left" "first 200 filled-one" "mid 260 left-one" "mid 260 filled" "mid 260 filled-one"; do
        out=$(W=$W unshare -Urm sh "$W/ondisk" $_k 2>&1); rc=$?
        [ "$rc" = 0 ] || { fail "$_k: the disk was not made: $out"; return 1; }
        [ -z "$out" ] || { fail "$out"; _r=1; }
    done
    return $_r
}

# wt_net <wifi|mobile|none>: an https feed. `curl` serves $W/<path of the url>, `ip` shows the route of the network named in
# $W/net. $W/req: "<network> <path>" per request. $W/bad: lines "<exit code of curl> <part of the path>", as long as they are
# there; 18 leaves half of the file. $W/took: seconds each request takes, by the clock below. $W/onreq is run before each answer.
wt_net() {
    echo "$1" > "$W/net"; : > "$W/req"; rm -f "$W/bad" "$W/took" "$W/onreq"
    sed -i 's|^source=.*|source=https://feed.example.com/feed|' "$VD/config"
    cat > "$STUB/curl" <<EOF
#!/bin/sh
W="$W" MD="$MD" VD="$VD"
for a; do [ "\$p" != -o ] || o=\$a; p=\$a; u=\$a; done
u=\${u#https://feed.example.com/}; net=\$(cat "\$W/net"); echo "\$net \$u" >> "\$W/req"
[ ! -s "\$W/took" ] || "\$W/clock" "\$(cat "\$W/took")" 0
[ ! -s "\$W/onreq" ] || . "\$W/onreq"
[ "\$net" != none ] || { echo "curl: (6) Could not resolve host" >&2; exit 6; }
[ ! -s "\$W/bad" ] || while read -r c m; do case "\$u" in *"\$m"*)
    [ "\$c" != 18 ] || head -c \$((\$(wc -c < "\$W/\$u") / 2)) "\$W/\$u" > "\$o"
    echo "curl: (\$c) made up" >&2; exit "\$c" ;; esac; done < "\$W/bad"
[ -f "\$W/\$u" ] || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
cat "\$W/\$u" > "\$o"
EOF
    printf '#!/bin/sh\ncase "$(cat "%s/net")" in none) ;; mobile) echo "192.0.2.1 dev rmnet_data0 src 192.0.2.5" ;; *) echo "192.0.2.1 dev wlan0 src 192.0.2.5" ;; esac\n' "$W" > "$STUB/ip"
    chmod 755 "$STUB/curl" "$STUB/ip"
}
# wt_phone <network> [config line]...: version 1, the https feed at 3, the wait of the boot run on: 1 minute, every 5 seconds
wt_phone() {
    fl_phone; wt_net "$1"; shift; rm -f "$W"/s[0-9]* "$W"/w[0-9]* "$W/slept" "$W/held" "$W/nap" "$W/endless"
    printf '%s\n' boot_retry_interval=5 boot_retry_minutes=1 "$@" >> "$VD/config"
}
# wt_boot: `boot` with a sleep that takes no time. What happens in the n-th wait is the shell text in $W/s<n> ($W, $MD, $VD;
# page <verb> is the updater started by the page; the feed is asked after wait 1, 3 and 7 as long as the network stays and
# each request fails); $W/w<n> is what `status` said then, $W/slept the seconds asked for, one
# line per wait, $W/held a wait in which the lock was held. The clock the updater can ask (date +%s, /proc/uptime, and
# /proc/timer_list, which stands still in deep sleep) goes on by what is slept and by $W/took; $W/nap: seconds of deep
# sleep in each wait. mksh has a sleep of its own, so the updater is started from a copy that calls the stand-in by its path.
wt_boot() {
    _date=$(PATH=${PATH#*:}; command -v date); echo "0 0 $("$_date" +%s)" > "$W/time"; : > "$W/slept"; rm -f "$W/endless"
    cat > "$W/clock" <<EOF
#!/bin/sh
read -r up nap base < "$W/time"; up=\$((up + \$1)); nap=\$((nap + \$2)); echo "\$up \$nap \$base" > "$W/time"
echo "\$((up + nap + 100)).00 1.00" > "$W/uptime"; echo "now at \$((up + 100))000000000 nsecs" > "$W/timer_list"
EOF
    chmod 755 "$W/clock"; "$W/clock" 0 0
    printf '#!/bin/sh\n[ "$*" = +%%s ] || exec "%s" "$@"\nread -r up nap base < "%s/time"; echo $((base + up + nap))\n' "$_date" "$W" > "$STUB/date"
    cat > "$STUB/sleep" <<EOF
#!/bin/sh
W="$W" MD="$MD" VD="$VD"
page() { VDLU_DIR=\$VD MODULE_DIR=\$MD MODID=vddropbear sh "\$MD/vdlu/update.sh" "\$@" > "\$W/page.out" 2> "\$W/page.err"; }
echo "\$1" >> "\$W/slept"; n=\$(wc -l < "\$W/slept" | tr -d ' ')
[ "\$n" -lt 40 ] || { : > "\$W/endless"; kill -9 \$PPID; exit 1; }
nap=0; [ ! -s "\$W/nap" ] || nap=\$(cat "\$W/nap")
"\$W/clock" "\$1" "\$nap"
[ ! -e "\$VD/lock.d" ] || echo "wait \$n" >> "\$W/held"
page status; cat "\$W/page.out" > "\$W/w\$n"
[ ! -s "\$W/s\$n" ] || . "\$W/s\$n"
EOF
    chmod 755 "$STUB/date" "$STUB/sleep"
    sed "/^[[:space:]]*#/!s#\(^\|[[:space:];&|({]\)sleep \([\"\$0-9]\)#\1\"$STUB/sleep\" \2#g; s#/proc/uptime#$W/uptime#g; s#/proc/timer_list#$W/timer_list#g" "$MD/vdlu/update.sh" > "$W/boot.sh"
    grep -qF "\"$STUB/sleep\" " "$W/boot.sh" || { fail "the wait of the updater was not found"; return 1; }
    wt_engine > "$W/run.out" 2>&1; rc=$?
    rm -f "$STUB/date" "$STUB/sleep"
    [ ! -e "$W/endless" ] || { fail "the boot run waits without an end"; return 1; }
}
wt_engine() { VDLU_DIR=$VD MODULE_DIR=$MD MODID=vddropbear sh "$W/boot.sh" boot; }
wt_waits() { wc -l < "$W/slept" | tr -d ' '; }
# wt_waited <n> <when>: it waited that often, and held no lock while it did
wt_waited() { expect_eq "$(wt_waits)" "$1" || { fail "$2: how often the boot run waited; $(tail -n 1 "$W/run.out")"; return 1; }; [ ! -e "$W/held" ] || { fail "$2: the lock was held in $(head -n 1 "$W/held")"; return 1; }; }
# wt_begin <how>: an update to 3 is begun and not finished: deferred (Wi-Fi only, on mobile data), noroute, killed (the
# power goes in the download). The network is gone after it.
wt_begin() {
    case $1 in
        deferred) sed -i 's/^net_policy=.*/net_policy=wifi/' "$VD/config"; echo mobile > "$W/net"; wb_run run; expect_eq "$(wb_state)" DEFERRED || return 1 ;;
        noroute) printf 'case "$u" in *manifest.json) echo none > "$W/net" ;; esac\n' > "$W/onreq"; wb_run run; expect_eq "$(wb_state)" DEFERRED || return 1 ;;
        killed) printf 'case "$u" in *blobs/*) kill -9 $PPID $(cat "$VD/lock.d/pid"); exit 28 ;; esac\n' > "$W/onreq"; wb_run run; fl_newboot ;;
    esac
    echo none > "$W/net"; : > "$W/req"; rm -f "$W/onreq"
    [ -s "$VD/target.json" ] || { fail "$1: no update was begun: $(tail -n 2 "$W/run.out")"; return 1; }
}

# U1: an update was begun before the reboot (it waits for Wi-Fi, for any network, or the power went in the download), and
# at boot there is no network yet: the boot run waits as it does with nothing begun, asks nothing over a network the
# policy does not allow, and finishes on the first allowed one. With auto_on_reboot=0 too: that only stops the look for new ones.
t_vdlu_boot_waits_for_begun_update() {
    fl_trees; _r=0
    for _k in "nothing 1" "deferred 1" "deferred 0" "noroute 1" "killed 1" "killed 0"; do
        set -- $_k; wt_phone wifi "auto_on_reboot=$2"
        if [ $1 = nothing ]; then echo none > "$W/net"; else wt_begin $1 || return 1; fi
        _n=2; [ $1 != deferred ] || { _n=3; echo 'echo mobile > "$W/net"' > "$W/s2"; }
        echo 'echo wifi > "$W/net"' > "$W/s$_n"; wt_boot || return 1
        wt_waited $_n "$_k" && fl_ends 3 "$_k" || { _r=1; continue; }
        expect_eq "$(grep -c '^mobile' "$W/req")" 0 || { fail "$_k: asked over mobile data"; _r=1; }
    done
    return $_r
}
# U1: at boot the transfer of the manifest or of a file is lost, or cut short (18), or the clock is not set yet (60), or
# the certificates are not there yet (77): tried again until it is there. With auto_on_reboot=0 the file of a begun update.
# option off: the mark of an update an earlier boot waited for does not make this boot look for one
t_vdlu_boot_old_mark_option_off() {
    fl_trees; wt_phone wifi auto_on_reboot=0; mkdir -p "$VD/.work"; : > "$VD/.work/begun"; : > "$W/req"
    wt_boot || return 1; expect_eq "$(cat "$W/req")" ""
}
t_vdlu_boot_waits_lost_transfer() {
    fl_trees; _r=0
    for _k in "6 manifest" "7 blobs" "18 manifest" "18 blobs" "28 blobs" "35 blobs" "52 blobs" "56 manifest" "56 blobs" "60 manifest" "60 blobs" "77 manifest" "77 blobs" "56 blobs begun"; do
        set -- $_k; wt_phone wifi
        [ -z "${3:-}" ] || { wt_begin deferred || return 1; echo wifi > "$W/net"; echo auto_on_reboot=0 >> "$VD/config"; }
        echo "$1 $2" > "$W/bad"; echo 'rm "$W/bad"' > "$W/s2"; wt_boot || return 1
        wt_waited 3 "curl ends with $_k" && fl_ends 3 "$_k" || _r=1
    done
    # option off, and planning again loses the manifest as well: the update is still begun
    wt_phone wifi auto_on_reboot=0; wt_begin deferred || return 1; echo wifi > "$W/net"
    echo "28 blobs" > "$W/bad"; echo 'echo "6 manifest" > "$W/bad"' > "$W/s2"; echo 'rm "$W/bad"' > "$W/s4"; wt_boot || return 1
    wt_waited 7 "blobs, then the manifest" && fl_ends 3 "blobs, then the manifest" || _r=1
    # the same, and the page looks for updates in the last wait
    wt_phone wifi auto_on_reboot=0; wt_begin deferred || return 1; echo wifi > "$W/net"
    echo "28 blobs" > "$W/bad"; echo 'echo "6 manifest" > "$W/bad"' > "$W/s2"; echo 'rm "$W/bad"; page check' > "$W/s7"; wt_boot || return 1
    expect_has "$(cat "$W/page.out")" '"update":true' && fl_ends 3 "blobs, then the manifest, then a check" || _r=1
    return $_r
}
# U1: at boot the certificate store of the system is still empty, so curl ends with 77, and it is filled during the second
# wait: the boot run hands curl the certificates that are there now, not the bundle it made at its start
t_vdlu_boot_waits_for_certificates() {
    fl_trees; wt_phone wifi; mkdir "$W/ca"; sed -i "s|/apex/com.android.conscrypt/cacerts|$W/ca|g" "$MD/vdlu/update.sh"
    echo 'c=; q=; for a; do [ "$q" != --cacert ] || c=$a; q=$a; done; grep -q "made up" "$c" 2>/dev/null || { echo "curl: (77) error setting certificate file" >&2; exit 77; }' > "$W/onreq"
    echo 'echo "made up" > "$W/ca/1"' > "$W/s2"; wt_boot || return 1
    wt_waited 3 "no certificates yet" && fl_ends 3 "the certificates are there"
}
# Stays (U1): what waiting cannot mend is not waited for: an error of the server, a file curl cannot write, a wrong
# signature, a download with other content, a full disk (its answer of the plan is a 6, as "no such host" of curl), a module that
# is busy, a file that cannot be put in its place after the look at the feed had failed for the network.
t_vdlu_boot_waits_not_for() {
    fl_trees; _r=0
    for _k in "22 manifest" "22 blobs" "23 manifest" "23 blobs" signature content plan busy "after offline"; do
        set -- $_k; wt_phone wifi
        case "$_k" in
            2*) echo "$1 $2" > "$W/bad" ;;
            signature) printf '#!/bin/sh\nexit 1\n' > "$MD/vdlu/ed25519-mini" ;;
            content) echo other > "$W/feed/blobs/$(fl_blob 3 a.txt)" ;;
            plan) printf '#!/bin/sh\nfor d; do :; done\ncase "$d" in "%s/plan.tsv"*) echo "cp: No space left on device" >&2; exit 1 ;; esac\nexec "%s" "$@"\n' "$VD" "$(command -v cp)" > "$W/cp.new"; chmod 755 "$W/cp.new"; mv "$W/cp.new" "$STUB/cp" ;;
            busy) echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy" ;;
            after*) fl_at a.txt cancel; wb_run run; fl_met "$_k" || return 1
                sed -i 's/"phase":"apply","state":"[A-Z_]*"/"phase":"fetch","state":"ERROR"/; s/"cancelled":true/"cancelled":false/' "$VD/journal.json"
                expect_eq "$(wb_state)" ERROR || return 1; echo "6 manifest" > "$W/bad"; fl_at webroot/z.js refuse ;;
        esac
        wt_boot; _b=$?; rm -f "$STUB/cp"; [ $_b = 0 ] || return 1
        [ "$1" != after ] || fl_met "$_k" || return 1
        wt_waited 0 "$_k" && fl_is 1 "$_k" || _r=1
        [ ! -d "$VD/lock.d" ] || { fail "$_k: the lock is still held"; _r=1; }
        fl_feed 3
    done
    # the same after a wait: the network is there now, and the server says no
    wt_phone none; echo 'echo wifi > "$W/net"; echo "22 blobs" > "$W/bad"' > "$W/s1"; wt_boot || return 1
    wt_waited 1 "22 after a wait" || _r=1
    return $_r
}
# Stays (U1): `check` and `run` answer at once and as before: offline for a network that is not there, not for 18, 60 and 77
t_vdlu_page_answers_as_before() {
    fl_trees; _r=0
    while read -r _c _check _run; do
        wt_phone wifi; echo "$_c manifest" > "$W/bad"
        expect_eq "$(veng check 2>/dev/null)" "{\"ok\":false,\"error\":\"$_check\"}" || { fail "check, curl ends with $_c"; _r=1; }
        wb_run run; expect_eq "$(wb_state)" ERROR && expect_has "$(cat "$VD/journal.json")" "\"error\":\"$_run\"" || { fail "run, curl ends with $_c"; _r=1; }
        expect_eq "$(grep -c manifest "$W/req")" 2 || { fail "$_c: asked again"; _r=1; }
    done <<'EOF'
6 offline offline
56 offline offline
18 check_failed manifest download failed
22 check_failed manifest download failed
60 check_failed manifest download failed
77 check_failed manifest download failed
EOF
    return $_r
}
# U1: while it waits the boot run holds nothing and says nothing that is not so: no lock, `check` of the page is answered,
# and `status` tells how the last attempt ended (or idle), never that something is going on.
t_vdlu_boot_wait_is_quiet() {
    fl_trees; _r=0
    for _k in manifest blobs begun; do
        wt_phone wifi
        case $_k in begun) wt_begin deferred || return 1 ;; *) echo "56 $_k" > "$W/bad" ;; esac
        echo 'page check; cat "$W/page.out" > "$W/checked"; echo "56 manifest" > "$W/bad"' > "$W/s2"; echo 'echo wifi > "$W/net"; rm -f "$W/bad"' > "$W/s4"
        _w=7; [ $_k != begun ] || _w=4    # the network comes back: no failed request before it
        wt_boot || return 1; wt_waited $_w "$_k" || { _r=1; continue; }
        expect_not "$(cat "$W/checked")" busy || { fail "$_k: the check of the page"; _r=1; }
        _n=0; while [ $_n -lt $_w ]; do _n=$((_n + 1))
            _s=$(sed -n 's/^[^[]*"state":"\([A-Za-z_]*\)".*/\1/p' "$W/w$_n")
            case "$_s" in idle|ERROR|DEFERRED) ;; *) fail "$_k: in wait $_n status says $_s"; _r=1 ;; esac
        done
        case $_k in begun) _s=DEFERRED ;; blobs) _s="fetch failed" ;; *) _s=state ;; esac; expect_has "$(cat "$W/w1")" "$_s" || { fail "$_k: how the first attempt ended"; _r=1; }
        fl_ends 3 "$_k" || _r=1
    done
    return $_r
}
# U1: with auto_on_reboot=0 the boot run waits only for an update that is begun. The owner flashes meanwhile, the installer
# drops that update: the boot run does not look for another one.
t_vdlu_boot_wait_flash_option_off() {
    fl_trees; wt_phone wifi auto_on_reboot=0; wt_begin deferred || return 1
    sed -i 's/^net_policy=.*/net_policy=any/' "$VD/config"
    mkdir "$W/newtree"; cp -R "$MD/vdlu" "$W/newtree/vdlu"; cp "$W/f2/manifest.json" "$W/newtree/vdlu/baseline.json"; cp "$VD/config" "$W/newtree/vdlu/config.default"
    cat > "$W/flash" <<EOF
MODPATH=$W/newtree VDDB_ROOT=$ROOT; ui_print() { :; }
. "$REPO/.forgejo/vdlu/customize-fork.sh"
cp "$W/v2/module.prop" "$MD/module.prop"; rm -f "$W/bad"; : > "$W/req"; : > "$W/flashed"
EOF
    echo 'echo wifi > "$W/net"; echo "28 blobs" > "$W/bad"' > "$W/s2"; echo 'sh "$W/flash"' > "$W/s4"
    wt_boot || return 1; [ -e "$W/flashed" ] || { fail "not flashed: $(wt_waits) waits, $(tail -n 1 "$W/run.out")"; return 1; }
    [ ! -s "$W/req" ] || { fail "it asked the feed: $(head -n 1 "$W/req")"; return 1; }
}
# U1: the boot run waits and meanwhile the user starts the update from the page. What came of it is the user's: an update
# that waits for the reboot is not swapped into the running session, a cancelled one and one that failed in the module's
# files are not taken up, a cancel is not run over; the boot run ends. With nothing begun before the boot, and with a begun one.
t_vdlu_boot_wait_user_decides() {
    fl_trees rule; _r=0
    for _b in nothing begun; do for _k in reboot cancelled failed cancel; do
        wt_phone wifi; if [ $_b = begun ]; then wt_begin noroute || return 1; else echo none > "$W/net"; fi
        case $_k in
            reboot) echo 'echo wifi > "$W/net"; page run; page status; cat "$W/page.out" > "$W/user"' > "$W/s1" ;;
            cancel) echo ': > "$VD/cancel"; echo wifi > "$W/net"; page status; cat "$W/page.out" > "$W/user"' > "$W/s1" ;;
            *) [ $_k = cancelled ] && fl_at common/b.sh cancel || fl_at webroot/z.js refuse
               echo 'echo wifi > "$W/net"; page run; page status; cat "$W/page.out" > "$W/user"; rm -f "'"$STUB"'/mv"' > "$W/s1" ;;
        esac
        wt_boot || return 1; wt_waited 1 "$_b, $_k" || { _r=1; continue; }
        _u=$(cat "$W/user"); case $_k in reboot) _s='"state":"PENDING_REBOOT"' ;; cancelled) _s='"cancelled":true' ;; failed) _s='"phase":"apply","state":"ERROR"' ;; cancel) _s=state ;; esac
        expect_has "$_u" "$_s" || { fail "$_b, $_k: the run of the user"; return 1; }
        [ $_k = cancel ] || expect_eq "$(veng status 2>/dev/null)" "$_u" || { fail "$_b, $_k: the boot run went on with it"; _r=1; }
        cmp -s "$MD/a.rule" "$W/v1/a.rule" || { fail "$_b, $_k: a.rule was swapped into the running session"; _r=1; }
        [ $_k != cancel ] || fl_is 1 "$_b, $_k" || _r=1
        [ $_k != cancel ] || expect_eq "$(grep -c '^wifi' "$W/req")" 0 || { fail "$_b, $_k: it asked the feed"; _r=1; }
    done; done
    return $_r
}
# U1: the boot run goes on waiting when the user's run ended for the network as well (no allowed one, a file lost), and
# when another run holds the lock in the moment it comes back; it finishes when both are over.
t_vdlu_boot_wait_goes_on() {
    fl_trees; _r=0
    for _b in nothing begun; do for _k in deferred lost busy; do
        wt_phone wifi; if [ $_b = begun ]; then wt_begin noroute || return 1; else echo none > "$W/net"; fi
        _u='page run; page status; cat "$W/page.out" > "$W/user"'
        case $_k in
            deferred) echo 'sed -i "s/^net_policy=.*/net_policy=wifi/" "$VD/config"; echo mobile > "$W/net"; '"$_u" > "$W/s1"; _s=DEFERRED ;;
            lost) echo 'echo wifi > "$W/net"; echo "56 blobs" > "$W/bad"; '"$_u" > "$W/s1"; _s='"phase":"fetch","state":"ERROR"' ;;
            busy) echo 'echo wifi > "$W/net"; mkdir "$VD/lock.d"; echo '$$' > "$VD/lock.d/pid"; cat /proc/sys/kernel/random/boot_id > "$VD/lock.d/boot"' > "$W/s1" ;;
        esac
        echo 'rm -rf "$W/held" "$W/bad"; [ ! -d "$VD/lock.d" ] || rm -r "$VD/lock.d"; echo wifi > "$W/net"' > "$W/s2"
        _n=2; [ $_k != lost ] || _n=3
        wt_boot || return 1; wt_waited $_n "$_b, $_k" || { _r=1; continue; }
        [ $_k = busy ] || expect_has "$(cat "$W/user")" "$_s" || { fail "$_b, $_k: the run of the user"; return 1; }
        fl_ends 3 "$_b, $_k" || _r=1
    done; done
    return $_r
}
# U1: what the user changes in the config while the boot run waits counts when it comes back: the source, the interval, the
# minutes (0 = no more waiting) and auto_on_reboot=0 (nothing begun: no look for updates, the feed is not even asked).
t_vdlu_boot_wait_reads_config_again() {
    fl_trees; _r=0
    wt_phone none; echo 'sed -i "s|^source=.*|source=https://feed.example.com/f4|" "$VD/config"; echo wifi > "$W/net"' > "$W/s1"; wt_boot || return 1
    wt_waited 1 source && fl_ends 4 "source of version 4" || _r=1
    wt_phone none; echo 'echo boot_retry_interval=7 >> "$VD/config"' > "$W/s1"; echo 'echo wifi > "$W/net"' > "$W/s3"; wt_boot || return 1
    expect_eq "$(tr '\n' ' ' < "$W/slept")" "5 7 7 " || { fail "the interval"; _r=1; }; fl_ends 3 interval || _r=1
    wt_phone none; echo 'echo boot_retry_minutes=0 >> "$VD/config"' > "$W/s2"; wt_boot || return 1
    [ "$(wt_waits)" -le 3 ] || { fail "boot_retry_minutes=0 since wait 2, it waited $(wt_waits) times"; _r=1; }
    wt_phone none; echo 'echo auto_on_reboot=0 >> "$VD/config"; echo wifi > "$W/net"' > "$W/s2"; wt_boot || return 1
    wt_waited 2 auto_on_reboot=0 && fl_is 1 auto_on_reboot=0 || _r=1; expect_eq "$(grep -c '^wifi' "$W/req")" 0 || { fail "auto_on_reboot=0: the feed was asked"; _r=1; }
    wt_phone none auto_on_reboot=0; wt_boot || return 1
    wt_waited 0 "auto_on_reboot=0 from the start" && expect_eq "$(cat "$W/req")" "" || _r=1
    return $_r
}
# U1: the boot run comes back from waiting and is killed while it asks the feed again: `status` does not go on telling that
# it works. With nothing begun, after a file was lost, and with an update begun before the boot.
t_vdlu_boot_wait_killed_in_second_look() {
    fl_trees; _r=0
    for _k in manifest blobs begun; do
        wt_phone wifi; case $_k in begun) wt_begin deferred || return 1 ;; *) echo "56 $_k" > "$W/bad" ;; esac
        echo 'echo wifi > "$W/net"; rm -f "$W/bad"; echo ": > \"\$W/killed\"; kill -9 \$PPID \$(cat \"\$VD/lock.d/pid\"); exit 7" > "$W/onreq"' > "$W/s1"
        wt_boot || return 1; [ -e "$W/killed" ] || { fail "$_k: it did not ask again"; _r=1; continue; }; rm "$W/killed"
        # a begun update whose files are being loaded says so to the page, which finds out by itself that the run is gone
        _s=$(wb_state); case "$_k:$_s" in *:|*:ERROR|*:DEFERRED|begun:FETCHING) ;; *) fail "$_k: status says $_s"; _r=1 ;; esac
        wt_net wifi; rm -f "$W/s1"; wt_boot || return 1; fl_ends 3 "$_k, the next boot" || _r=1
    done
    return $_r
}
# U1: how long: boot_retry_minutes of the time the phone is awake. One minute, every 5 seconds: about 12 waits when an
# attempt takes no time, a few when each request takes 10 or 20 seconds, and deep sleep does not count. Then the boot run ends: a
# begun update stays begun, the module as it was, no lock is left.
t_vdlu_boot_wait_budget() {
    fl_trees; _r=0
    while read -r _k _took _nap _min _max; do
        wt_phone wifi; case $_k in begun) wt_begin deferred || return 1 ;; none) echo none > "$W/net" ;; *) echo "28 $_k" > "$W/bad" ;; esac
        [ $_took = 0 ] || echo $_took > "$W/took"; [ $_nap = 0 ] || echo $_nap > "$W/nap"
        wt_boot || { _r=1; continue; }; _n=$(wt_waits)
        [ "$_n" -ge $_min ] && [ "$_n" -le $_max ] || { fail "$_k, a request takes $_took s, deep sleep $_nap s: $_n waits, expected $_min to $_max"; _r=1; }
        fl_is 1 "$_k" && [ ! -d "$VD/lock.d" ] || _r=1; [ $_k != begun ] || [ -s "$VD/target.json" ] || { fail "$_k: the begun update is gone"; _r=1; }
    done <<'EOF'
none 0 0 10 13
begun 0 0 10 13
blobs 0 0 10 13
none 0 3600 10 13
manifest 20 0 1 4
blobs 10 0 1 3
EOF
    return $_r
}

# The feed does not answer and the network stays: each failed request makes the wait for the next one twice as long, up to
# 15 minutes of the clock on the wall (deep sleep counts, so an update is never later than that), and the last wait always
# ends in a request. A network that was away is asked over at the next look, and the waits begin anew. Seconds since the
# start of the boot run at which the feed was asked; each wait is one minute.
t_vdlu_boot_wait_grows() {
    fl_trees; _r=0
    while read -r _min _nap _away _want; do
        wt_phone wifi boot_retry_interval=60 boot_retry_minutes=$_min
        echo "7 manifest" > "$W/bad"; : > "$W/at"; [ $_nap = 0 ] || echo $_nap > "$W/nap"
        echo 'read -r _u _n _ < "$W/time"; echo $((_u + _n)) >> "$W/at"' > "$W/onreq"
        [ $_away = 0 ] || { echo 'echo none > "$W/net"' > "$W/s$_away"; echo 'echo wifi > "$W/net"' > "$W/s$((_away + 2))"; }
        wt_boot || { _r=1; continue; }
        expect_eq "$(uniq "$W/at" | tr '\n' ' ')" "$_want " || { fail "$_min minutes, deep sleep $_nap s, network away at wait $_away: when it asked"; _r=1; }
        expect_eq "$(wt_waits)" "$_min" && fl_is 1 "$_min $_nap $_away" || { fail "$_min $_nap $_away: waits"; _r=1; }
        [ ! -e "$W/held" ] || { fail "$_min $_nap $_away: the lock was held in $(head -n 1 "$W/held")"; _r=1; }
    done <<'EOF'
39 0 0 0 60 180 420 900 1800 2340
9 0 0 0 60 180 420 540
6 600 0 0 660 1320 1980 2640 3960
12 0 8 0 60 180 420 600 660 720
EOF
    # the feed answers again in the longest wait: loaded at the next request
    wt_phone wifi boot_retry_interval=60 boot_retry_minutes=39; echo "7 manifest" > "$W/bad"; echo 'rm "$W/bad"' > "$W/s16"
    wt_boot || return 1; wt_waited 30 "the feed is back" && fl_ends 3 "the feed is back" || _r=1
    return $_r
}

# The same with intervals 900 is no multiple of: never more than 15 minutes between two requests, and an interval of
# more than that stays as it is.
t_vdlu_boot_wait_at_most_15_minutes() {
    fl_trees; _r=0
    while read -r _int _min _want; do
        wt_phone wifi boot_retry_interval=$_int boot_retry_minutes=$_min
        echo "7 manifest" > "$W/bad"; : > "$W/at"; echo 'read -r _u _n _ < "$W/time"; echo $((_u + _n)) >> "$W/at"' > "$W/onreq"
        wt_boot || { _r=1; continue; }
        expect_eq "$(uniq "$W/at" | tr '\n' ' ')" "$_want " || { fail "every $_int s, $_min minutes: when it asked"; _r=1; }
    done <<'EOF'
250 50 0 250 750 1500 2250 3000
600 60 0 600 1200 1800 2400 3000 3600
1200 60 0 1200 2400 3600
EOF
    return $_r
}
# The feed does not answer and the next request is minutes away. The user cancels in that time, or starts the update and
# cancels it, and the page looks for updates after it: the boot run has read the cancel by then and ends, it does not
# install the update when the feed is back. It reads it at the next look, holds no lock in the waits and asks nothing for it.
t_vdlu_boot_wait_cancel_between_requests() {
    fl_trees; _r=0
    for _k in cancel cancelled; do
        wt_phone wifi boot_retry_interval=60 boot_retry_minutes=39; echo "7 manifest" > "$W/bad"
        case $_k in
            cancel) echo ': > "$VD/cancel"; : > "$W/req"' > "$W/s4" ;;
            cancelled) fl_at common/b.sh cancel; echo 'rm "$W/bad"; page run; page status; cat "$W/page.out" > "$W/user"; rm -f "'"$STUB"'/mv"; echo "7 manifest" > "$W/bad"; : > "$W/req"' > "$W/s4" ;;
        esac
        echo 'rm -f "$W/bad"; page check' > "$W/s5"
        wt_boot || { _r=1; continue; }
        [ $_k = cancel ] || expect_has "$(cat "$W/user")" '"cancelled":true' || { fail "$_k: the run of the user"; return 1; }
        wt_waited 4 "$_k" || { _r=1; continue; }
        if [ $_k = cancel ]; then fl_is 1 "$_k" || _r=1; else expect_eq "$(veng status 2>/dev/null)" "$(cat "$W/user")" || { fail "$_k: the boot run went on with it"; _r=1; }; fi
        expect_eq "$(cat "$W/req")" "" || { fail "$_k: it asked the feed after the cancel"; _r=1; }
    done
    return $_r
}

# A flashed version waits for the reboot, which replaces the whole tree: until then the updater leaves the old tree as it
# is, whatever starts it, and says why. After the reboot the update goes through. The mark of a flash that is gone (no
# modules_update/<id> beside it) stops nothing.
t_vdlu_flash_waits_updater_waits() {
    fl_trees; _r=0
    for _k in check run resume boot; do
        fl_phone; fl_flash 2 || return 1; rm -rf "$W/old"; cp -Rp "$MD" "$W/old"
        if [ $_k = check ]; then expect_eq "$(veng check 2>/dev/null)" '{"ok":false,"error":"reboot"}' || _r=1
        else wb_run $_k; fi
        diff -r "$W/old" "$MD" > "$W/diff" || { fail "$_k: the running module was changed: $(head -n 3 "$W/diff")"; _r=1; }
        [ ! -e "$VD/target.json" ] || { fail "$_k: an update is begun"; _r=1; }
        case $_k in run|resume) expect_eq "$(wb_state)" DEFERRED && expect_has "$(cat "$VD/journal.json")" '"current":"waiting for the reboot"' || { fail "$_k: what it says"; _r=1; } ;; esac
        fl_reboot; fl_is 2 "$_k: the reboot" || _r=1; wb_run boot; fl_ends 3 "$_k: after the reboot" || _r=1
    done
    fl_phone; : > "$MD/update"; wb_run run; fl_ends 3 "a mark without a flashed tree" || _r=1
    return $_r
}
# The page then says that the reboot is awaited
t_vdlu_page_flash_waits() {
    upd_setup || return 1; mkdir -p "${MD%/*}_update/${MD##*/}"; : > "$MD/update"
    expect_eq "$(upd_seen <<'JS'
(async function () {
  await VDLU.startUpdate(); if (!await until(function () { return button(/^(OK|Close)$/i); })) return bye('no end: ' + line());
  bye(line());
})();
JS
)" "Download deferred · Awaiting reboot"
}
# An update waits for the reboot, the feed has a newer one, and there is no room for the plan of that: the waiting one
# stays whole and the boot installs it, offline too. With room the newer one takes its place.
t_vdlu_newer_feed_no_room_keeps_waiting() {
    fl_trees rule; _r=0; _cp=$(PATH=${PATH#*:}; command -v cp)
    for _k in plan.tsv plan.del target.json target.bak; do
        fl_phone; wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "$(cat "$W/run.out")"; return 1; }
        fl_feed 4; rm -f "$W/at"
        printf '#!/bin/sh\nfor d; do :; done\n[ "$d" != "%s" ] || { : > "%s"; printf x > "$d"; exit 1; }\nexec "%s" "$@"\n' "$VD/$_k.tmp" "$W/at" "$_cp" > "$W/cp.new"
        chmod 755 "$W/cp.new"; "$_cp" -p "$W/cp.new" "$STUB/cp"; wb_run run; rm "$STUB/cp"
        [ -e "$W/at" ] || { fail "$_k: not reached: $(tail -n 2 "$W/run.out")"; return 1; }
        expect_eq "$(wb_state)" PENDING_REBOOT && cmp -s "$VD/target.json" "$W/f3/manifest.json" || { fail "$_k: the waiting update is forgotten"; _r=1; continue; }
        [ -z "$(ls "$VD"/*.tmp 2>/dev/null)" ] || { fail "$_k: left behind: $(ls "$VD"/*.tmp)"; _r=1; }
        if [ $_k = target.json ]; then wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT && wb_run boot && fl_ends 4 "$_k, with room" || _r=1
        else mv "$W/feed" "$W/feed.off"; wb_run boot; fl_ends 3 "$_k, the boot" || _r=1; rm -rf "$W/feed.off"; fi
    done
    return $_r
}
# `check` tells how many files are still to be loaded: one that was damaged on the phone counts, a whole one does not
t_vdlu_check_counts_damaged_download() {
    fl_trees; fl_phone; echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"; wb_run run; rm "$W/busy"
    expect_eq "$(wb_state)" DEFERRED && expect_has "$(veng check 2>/dev/null)" '"fetch":0,' || return 1
    _b=$VD/blobs/$(fl_blob 3 a.txt); head -c 3 "$_b" > "$W/half"; cat "$W/half" > "$_b"
    expect_has "$(veng check 2>/dev/null)" '"fetch":1,' || return 1
    rm "$_b"; expect_has "$(veng check 2>/dev/null)" '"fetch":1,'
}
# preflight [2] on the fork: the release build stops without module/bin/PROVENANCE.json or the folder of an ABI named in
# it, so preflight does too, and names what is missing. Elsewhere no bin/ is a slim build. Needs bash, python3.
t_preflight_fork_bin_missing() {
    command -v bash >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || return 77
    mkdir -p "$W/pf/module/bin/x86" "$W/pf/.forgejo"; : > "$W/pf/.forgejo/module-ci.sh"; echo ELF > "$W/pf/module/bin/x86/tool"
    _h=$(sha256sum < "$W/pf/module/bin/x86/tool" | cut -d' ' -f1)
    printf '{"binaries":{"tool":{"abi":{"x86":{"sha256":"%s"}}}}}\n' "$_h" > "$W/pf/module/bin/PROVENANCE.json"
    printf '{"binaries":[{"file":"tool","sha256":"%s","bytes":4}]}\n' "$_h" > "$W/pf/module/bin/x86/PROVENANCE.json"
    expect_has "$(pf_run "$W/pf")" "all bin sha256 match PROVENANCE.json" || return 1
    mv "$W/pf/module/bin/x86" "$W/x86"
    out=$(pf_run "$W/pf" | sed -n '/^\[2\]/,/^\[3\]/{/^\[3\]/!p;}'); expect_has "$out" "provenance MISMATCH" && expect_has "$out" "missing: module/bin/x86/tool" && expect_not "$out" Traceback || return 1
    mv "$W/x86" "$W/pf/module/bin/x86"; rm "$W/pf/module/bin/PROVENANCE.json"
    expect_has "$(pf_run "$W/pf")" "module/bin/PROVENANCE.json is missing" || return 1
    rm "$W/pf/.forgejo/module-ci.sh"; expect_has "$(pf_run "$W/pf")" "no module/bin (slim build"
}

# --- cases: an entry of LISTEN_ADDRESSES without an address (S2) ----------------------------------
# Dropbear takes "-p :PORT", "-p []:PORT" and "-p PORT" for every interface, and so it does without any -p (split_address_port
# in common-runopts.c, addportandaddress in svr-runopts.c, dropbear_listen in netio.c,
# https://github.com/mkj/dropbear/tree/DROPBEAR_2026.95/src).
# NO_ADDR: such values, each after its "|"; before it the binds of the other entries with PORT=2299
NO_ADDR='|:2200
|[]
|[]:2200
|:2200,[]
|[] :2200
192.0.2.10:2299|192.0.2.10 :2200
192.0.2.5:2299 192.0.2.6:22|192.0.2.5,:2200,192.0.2.6:22
[2001:db8::1]:2299|[]:22, [2001:db8::1]'
# binds: what the last server was told to listen on, in one line; open_binds: those of them that mean every interface
binds() { last_argv | sed -n '/^-p$/{n;p;}' | tr '\n' ' ' | sed 's/ $//'; }
open_binds() { last_argv | sed -n '/^-p$/{n;p;}' | grep -E '^(\[\])?(:.*)?$|^[0-9]+$'; [ -n "$(binds)" ] || echo "no -p at all"; }
# started_with <config...>: another server than the last one runs with that config
started_with() { cfg "$@"; _was=$(listener); webui restart > /dev/null; next_daemon "$_was" || fail "no start with $*"; }

# Such an entry is skipped at the start and the others are used, beside the loopback and without it
t_listen_no_address_skipped() {
    r=0
    while IFS='|' read -r w v; do
        started_with PORT=2299 LISTEN_IPV6=0 "LISTEN_ADDRESSES='$v'" || { r=1; continue; }
        expect_eq "$(open_binds)" "" || { fail "[$v]: every interface is open with LISTEN_ALL=0"; r=1; }
        expect_eq "$(binds)" "127.0.0.1:2299${w:+ $w}" || { fail "[$v]"; r=1; }
        [ -n "$w" ] || continue
        started_with PORT=2299 LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES='$v'" || { r=1; continue; }
        expect_eq "$(binds)" "$w" || { fail "[$v], loopback off"; r=1; }
    done <<ROWS
$NO_ADDR
ROWS
    return $r
}
# The start says so in one line of the log, more than the same start without the entry writes; a status read says nothing
t_listen_no_address_logged() {
    r=0; started_with PORT=2299 || return 1; g=$DATA/state/daemon.log
    lines() { : > "$g"; started_with PORT=2299 "LISTEN_ADDRESSES='$1'" || return 1; wc -l < "$g" | tr -d ' '; }
    n=$(lines 192.0.2.5) || return 1
    for v in ":2200,192.0.2.5" "192.0.2.5,[]" "[]:2200,192.0.2.5"; do
        expect_eq "$(lines "$v")" $((n + 1)) || { fail "[$v]: lines in the log of a start"; r=1; }
        c=$(cksum < "$g"); webui status > /dev/null; expect_eq "$(cksum < "$g")" "$c" || { fail "[$v]: a status read writes to the log"; r=1; }
    done
    return $r
}
# Nothing is left to listen on: the server gets what an empty LISTEN_ADDRESSES gives it with the same switches (the
# loopback), never a command line without an address; so does the start at boot
t_listen_no_address_left() {
    r=0
    for s in "LISTEN_LOOPBACK=0" "LISTEN_IPV4=0 LISTEN_IPV6=0" "LISTEN_ALL=1 LISTEN_IPV4=0 LISTEN_IPV6=0"; do
        started_with PORT=2299 $s LISTEN_ADDRESSES= || return 1
        w=$(binds); expect_eq "$w" 127.0.0.1:2299 || return 1
        for v in ":2200" "[]" "[]:2200" ":2200, []"; do
            started_with PORT=2299 $s "LISTEN_ADDRESSES='$v'" || { r=1; continue; }
            expect_eq "$(binds)" "$w" && expect_eq "$(open_binds)" "" || { fail "$s, [$v]"; r=1; }
        done
    done
    webui stop > /dev/null; cfg PORT=2299 LISTEN_LOOPBACK=0 START_IN_BFU=1 LISTEN_ADDRESSES=:2200; p=$(listener)
    sh "$MOD/service.sh"; next_daemon "$p" || { fail "no start at boot"; return 1; }; settled
    expect_eq "$(binds)" 127.0.0.1:2299 || { fail "at boot"; r=1; }
    return $r
}
# The server of the older version still runs after an update without a flash and holds such an entry on every interface: the
# status names it until the next start, also after the config was edited
t_listen_no_address_still_open() {
    real_daemon || return $?; kill "$BLOCK"; r=0; e=$MOD/common/vddropbear.sh; cp "$e" "$W/engine"
    for v in ":$P2" "[]:$P2"; do
        grep -v '_la="$(vddb_addresses)"' "$W/engine" > "$e"; cfg "PORT=$P1" LISTEN_IPV6=0 "LISTEN_ADDRESSES='$v,127.0.0.2'"
        webui restart > /dev/null; cat "$W/engine" > "$e"
        expect_eq "$(says)" "[loopback,127.0.0.2,$v port $P1][]" || { fail "[$v]"; r=1; }
        cfg "PORT=$P1" LISTEN_IPV6=0; expect_eq "$(says)" "[loopback,$v port $P1][]" || { fail "[$v], taken out of the config"; r=1; }
        expect_eq "$(says restart)" "[loopback port $P1][]" || { fail "[$v], after the next start"; r=1; }
    done
    return $r
}
# Every other entry is used as written, and a save takes it: host names, any address, a zone, with and without a port, a
# blank after the comma or at the end
t_listen_entries_as_before() {
    r=0
    while IFS='|' read -r v w; do
        started_with PORT=2299 LISTEN_LOOPBACK=0 "LISTEN_ADDRESSES='$v'" || { r=1; continue; }
        expect_eq "$(binds)" "$w" || { fail "[$v]"; r=1; }
        cfg PORT=2299
        expect_eq "$(webui_in "LISTEN_ADDRESSES=$v" set-config)" ok && expect_eq "$(val LISTEN_ADDRESSES)" "$v" || { fail "[$v]: the save"; r=1; }
    done <<'ROWS'
localhost|localhost:2299
phone.example.com:2200|phone.example.com:2200
::|[::]:2299
[::]:22|[::]:22
0.0.0.0|0.0.0.0:2299
0.0.0.0:22|0.0.0.0:22
fe80::1%wlan0|[fe80::1%wlan0]:2299
[fe80::1%wlan0]:22|[fe80::1%wlan0]:22
[2001:db8::1]|[2001:db8::1]:2299
[2001:db8::1]:22|[2001:db8::1]:22
192.0.2.1:22|192.0.2.1:22
192.0.2.1, 192.0.2.2:22,  2001:db8::1, |192.0.2.1:2299 192.0.2.2:22 [2001:db8::1]:2299
|127.0.0.1:2299
ROWS
    return $r
}
# A save that brings such an entry in is refused as other bad values are: named, a failure exit, nothing written
t_webui_no_address_refused() {
    r=0; cfg PORT=2299 LISTEN_ADDRESSES=192.0.2.5; s=$(cat "$DATA/config")
    while IFS='|' read -r _w v; do
        out=$(webui_in "$(printf 'PORT\nLISTEN_ADDRESSES=%s' "$v")" set-config) && { fail "[$v]: exit 0"; r=1; }
        expect_eq "$out" "err: bad LISTEN_ADDRESSES" || { fail "[$v]"; r=1; }
        expect_eq "$(cat "$DATA/config")" "$s" || { fail "[$v]: the config was changed"; r=1; printf '%s\n' "$s" > "$DATA/config"; }
        expect_eq "$(ls "$DATA" | grep -c 'config\.new')" 0 || r=1
    done <<ROWS
$NO_ADDR
ROWS
    return $r
}
# A config that has such an entry already: another setting is saved, the entry stays as it is written
t_webui_no_address_untouched() {
    r=0
    while IFS='|' read -r _w v; do
        cfg PORT=2299 HOME_DIR=/data/one "LISTEN_ADDRESSES='$v'"
        expect_eq "$(webui_in "$(printf 'HOME_DIR=/data/two\nPORT=2300\nLISTEN_ADDRESSES')" set-config)" ok || { fail "[$v]"; r=1; }
        expect_eq "$(val HOME_DIR) $(val PORT) $(val LISTEN_ADDRESSES)" "/data/two 2300 $v" || r=1
    done <<ROWS
$NO_ADDR
ROWS
    return $r
}
# The page says it as it does for the other bad values: an error that names the setting, no restart, the text stays in the
# field; mended it is saved. With such an entry in the config already another setting is saved from the page.
t_webui_page_no_address_refused() {
    cfg PORT=2299
    page_form <<'JS'
page(async () => {
  await tab("settings"); const k = "LISTEN_ADDRESSES";
  for (const v of [":2200", "192.0.2.10 :2200", "[]"]) {
    const was = config(), n = starts().length; await type(fld(k), v); const r = await press("#btnSave");
    check(v + ": an error that names it (said: " + r.said + ")", names(r.said, k, EN) && r.toasts.some(x => x.err) && !saved(r));
    check(v + ": no name of a text shown", rawKey(r.said), false);
    check(v + ": config, server and field as they were", [config() === was, starts().length, await inForm(k)], [true, n, v]);
  }
  await type(fld(k), "192.0.2.10:2200"); let r = await press("#btnSave"); check("mended (said: " + r.said + ")", [saved(r), worth(k)], [true, "192.0.2.10:2200"]);
  byHand({ PORT: "2299", [k]: "192.0.2.10 :2200" }); await load(); await tab("settings"); await type(fld("KEEPALIVE"), "30"); r = await press("#btnSave");
  check("in the config already, another setting (said: " + r.said + ")", [saved(r), worth("KEEPALIVE"), worth(k)], [true, "30", "192.0.2.10 :2200"]);
});
JS
}
# Action lists what the server was told to listen on, so a skipped entry is not among it; the status names the others
t_action_no_address_not_listed() {
    r=0
    row() { # entries, what Action lists, config...
        _v=$1 _w=$2; shift 2; started_with PORT=2299 LISTEN_IPV6=0 "LISTEN_ADDRESSES='$_v'" "$@" || { r=1; return; }
        expect_eq "$(acts)" "$_w" || { fail "Action with [$_v] $*"; r=1; }
    }
    row ":2200,192.0.2.5" "127.0.0.1:2299, 192.0.2.5:2299"
    expect_has "$(says)" 192.0.2.5 || { fail "status"; r=1; }
    row "192.0.2.5 :2200,[2001:db8::1]" "192.0.2.5:2299, [2001:db8::1]:2299" LISTEN_LOOPBACK=0
    s=$(says); expect_has "$s" 192.0.2.5 && expect_has "$s" "[2001:db8::1]" || { fail "status"; r=1; }
    row "[]" "127.0.0.1:2299" LISTEN_LOOPBACK=0
    return $r
}

# --- cases: secrets in the arguments of processes (S3) --------------------------------------------
# The mksh of a phone has no printf of its own (toybox has it:
# https://android.googlesource.com/platform/system/core/+/refs/heads/main/shell_and_utilities/README.md), so each printf there is
# a program, and its arguments can be read in /proc by others.
# phone_shell: $PHONE is such a shell: the sh of this run, else the mksh in PATH; SKIP without one
phone_shell() {
    for _s in sh mksh; do
        PHONE=$(command -v "$_s") || continue
        case "$("$PHONE" -c 'echo "$KSH_VERSION"; type printf' 2>/dev/null)" in *builtin*) ;; *MIRBSD*) return 0 ;; esac
    done
    return 77
}
# spy <shell>: $W/spy holds the tools of this PATH, each of which notes its command line in $W/args, in one line, before it runs; its sh
# is that shell. spied <command>: run with them.
spy() {
    mkdir -p "$W/spy"; _tr=$(command -v tr)
    for _t in sh awk base64 basename cat chmod chown cksum cmp cp cut date dd dirname echo env expr find getprop grep egrep fgrep gzip head id ip ln ls md5sum \
        mkdir mkfifo mktemp mv nl od paste pgrep pkill printf ps readlink realpath rm rmdir sed seq sha1sum sha256sum sleep sort stat sync tac tail tee test \
        touch toybox busybox tr uname uniq uudecode wc xargs xxd; do
        _r=""; _IFS=$IFS; IFS=:; for _d in $PATH; do [ -x "$_d/$_t" ] && { _r=$_d/$_t; break; }; done; IFS=$_IFS
        [ "$_t" != sh ] || _r=$1
        [ -n "$_r" ] || continue
        { echo '#!/bin/sh'; echo "a=\$(echo \"$_t \$*\" | \"$_tr\" '\\n' ' '); echo \"\$a\" >> \"$W/args\""; echo "exec \"$_r\" \"\$@\""; } > "$W/spy/$_t"
    done
    chmod 755 "$W/spy"/*; : > "$W/args"
}
spied() { ( PATH="$W/spy:$PATH"; export PATH; "$@" ) }
# in_args <what> <text...>: fails when one of the texts stands in a noted command line, as it is or in base64, and names the
# programs. The notes start anew.
in_args() {
    _what=$1 _bad=0; shift
    [ -s "$W/args" ] || { fail "$_what: no command was noted"; return 1; }
    while IFS= read -r _l; do
        printf '%s\n' "$_l"
        printf '%s\n' "$_l" | grep -oE '[A-Za-z0-9+/]{16,}=*' | while read -r _x; do
            printf '%s ' "${_l%% *}"; printf '%s' "$_x" | base64 -d 2>/dev/null | tr '\0\n' '  '; echo
        done
    done < "$W/args" > "$W/args.all"
    for _x; do
        grep -aF -- "$_x" "$W/args.all" > "$W/args.hit" || continue
        fail "$_what: [$_x] in the arguments of: $(cut -d' ' -f1 "$W/args.hit" | sort | uniq -c | tr -s ' \n' ' ')"; _bad=1
    done
    : > "$W/args"; return $_bad
}
H1=11112222333344445555666677778888aaaabbbbccccddddeeeeffff00001111
H2=99992222333344445555666677778888aaaabbbbccccddddeeeeffff00009999
# secret_walk <shell>: every verb, Action and the start at boot with keys, hashes and an EXTRA_ENV; each of them must work too
secret_walk() {
    spy "$1"; r=0; _ka=${KA#* }; _ka=${_ka% *}; _kb=${KB#* }; _kb=${_kb% *}; _s='pbkdf2-sha256$600000$00112233445566778899aabbccddeeff$'
    b64 "$_s$H1" > "$W/h1"; b64 "$_s$H2" > "$W/h2"; b64 "$KA" > "$W/k1"; b64 "$KB" > "$W/k2"
    b64 "$(printf 'PORT=2299\nSTART_IN_BFU=1\nPASSWORD_AUTH=1\nEXTRA_ENV=FOO=made-up-token;BAZ=other-made-up')" > "$W/c1"
    step() { # answer (its beginning), stdin, arguments of the shell
        _a=$1 _f=$2; shift 2; _o=$(spied "$W/spy/sh" "$@" < "$_f" 2>/dev/null); _n=${1##*/}; [ "$#" = 1 ] || _n="$2 ${3:-}"
        case "$_o" in "$_a"*) ;; *) fail "$_n: it did not work: $_o"; r=1 ;; esac
        in_args "$_n" "$H1" "$H2" "$_ka" "$_kb" made-up-token other-made-up || r=1
    }
    step ok "$W/c1" "$WEBUI" set-config
    step ok "$W/k1" "$WEBUI" add-key
    step ok "$W/k2" "$WEBUI" add-key
    step ok "$W/h1" "$WEBUI" set-pw root
    step ok "$W/h2" "$WEBUI" set-pw shell
    step ENABLED /dev/null "$WEBUI" get-config
    step 1 /dev/null "$WEBUI" list-keys
    step "" /dev/null "$WEBUI" list-pw
    step running= /dev/null "$WEBUI" status
    step running=1 /dev/null "$WEBUI" restart
    step "VD Dropbear" /dev/null "$MOD/action.sh"
    step ok /dev/null "$WEBUI" del-key 2
    step ok /dev/null "$WEBUI" del-pw shell
    step running=0 /dev/null "$WEBUI" stop
    _p=$(listener); spied "$W/spy/sh" "$MOD/service.sh" < /dev/null > /dev/null 2>&1; next_daemon "$_p" || { fail "no start at boot"; r=1; }
    settled; in_args "the start at boot" "$H1" "$_ka" made-up-token other-made-up || r=1
    grep -q '^FOO=made-up-token$' "$FAKE/env.$(listener)" && grep -qF "$H1" "$DE/passwd" && grep -qF "$_ka" "$DE/authorized_keys" || { fail "the secrets did not arrive"; r=1; }
    ! cat "$FAKE"/argv.* | grep -qF -e "$H1" -e "$_ka" -e made-up || { fail "in the arguments of the server"; r=1; }
    return $r
}
# No hash, key or EXTRA_ENV value in the arguments of any program that the module's scripts start, in the shell of a phone
t_secrets_not_in_arguments() { phone_shell || return $?; secret_walk "$PHONE"; }
# The same in the sh of this run, whose printf may be its own: the other programs (sed, grep, cut, ...)
t_secrets_not_in_arguments_sh() { secret_walk "$(command -v sh)"; }

# page_commands <what> <text...>: the commands in $W/cmd.<n>, as the page handed them to the manager, are read by the shell of a
# phone from its input, as the managers do it with libsu (https://github.com/topjohnwu/libsu); a stand-in is behind them, so only
# what the page itself builds is judged
page_commands() {
    spy "$PHONE"; [ -s "$W/cmd.0" ] || { fail "no command of the page"; return 1; }
    echo 'cat > /dev/null' > "$W/backend"
    for _c in "$W"/cmd.*; do spied "$W/spy/sh" < "$_c" > /dev/null 2>&1; done
    in_args "$@"
}
# keep(verbs): what the page sent for them, one file each
KEEP_JS='
let kept = 0;
const keep = (...verbs) => { for (const v of verbs) { const l = CMDS.filter(c => c.verb === v); check("the page sent " + v, l.length > 0);
  for (const c of l) fs.writeFileSync(W + "/cmd." + kept++, c.cmd.split("/data/adb/modules/vddropbear/common/vddb-webui.sh").join(W + "/backend") + "\n"); } };
'
page_kept() { { printf '%s\n' "$KEEP_JS"; cat; } | page_form; }
# The commands that the page builds for Set password, for Save with an EXTRA_ENV and for Add key
t_webui_page_secrets_not_in_arguments() {
    phone_shell || return $?; cfg PORT=2299
    KEY=$KA; export KEY
    page_kept <<'JS' || return $?
page(async () => {
  await tab("pw"); const r = await setPw("Made-up-pass-01"); check("the password is set", [r.sent, storedFor("root", "Made-up-pass-01")], [1, true]);
  await tab("settings"); await type(fld("EXTRA_ENV"), "FOO=made-up-token", true); check("saved", saved(await press("#btnSave")));
  await tab("keys"); await type("#newKey", process.env.KEY, true); await press("#btnAddKey"); check("the key is added", read(CE + "/authorized_keys"), process.env.KEY + "\n");
  keep("set-pw", "set-config", "add-key");
});
JS
    _k=${KA#* }; page_commands "commands of the page" "$(sed -n 's/^root:.*\$//p' "$CE/passwd")" "${_k% *}" made-up-token
}
# The command of Remove on a key: the line it names is a key line too
t_webui_page_key_line_not_in_arguments() {
    phone_shell || return $?; cfg PORT=2299; keys "$KA" "$KB"
    page_kept <<'JS' || return $?
page(async () => {
  await tab("keys"); await click("#keyList li:nth-child(2) button"); await until(() => !read(CE + "/authorized_keys").includes("two@example"), "the removal"); await quiet();
  check("the other key stays", read(CE + "/authorized_keys").trim().endsWith("one@example")); keep("del-key");
});
JS
    _k=${KB#* }; page_commands "Remove on a key" "${_k% *}"
}

# shells: a folder for each shell found here, in which it is called sh: the sh of this run, mksh, dash, busybox ash
shells() {
    mkdir -p "$W/shells/sh"; ln -s "$(command -v sh)" "$W/shells/sh/sh"
    for _s in mksh dash busybox; do
        _r=$(command -v "$_s") || continue
        mkdir -p "$W/shells/$_s"; _x=""; [ $_s != busybox ] || _x=" ash"
        { echo '#!/bin/sh'; echo "exec \"$_r\"$_x \"\$@\""; } > "$W/shells/$_s/sh"; chmod 755 "$W/shells/$_s/sh"
    done
    ls "$W/shells"
}
# Texts that a printf, an echo or a print could change: a backslash, a percent sign, a leading "-", "\n" as two letters,
# nothing at all, blanks at both ends. In every shell the config, the key list, the account list and the record of EXTRA_ENV
# hold them byte for byte, the page reads them so, and what Dropbear is told is the same.
t_same_bytes_in_every_shell() {
    r=0; e='-n \n %s 50%% \\ \c \0101 \x41;BAZ=-e a\tb%d ' c='-n \n %s \c 5% \\ -'
    for s in $(shells); do
        webui stop > /dev/null; rm -rf "$DATA/config" "$DATA/state/extra_env" "$CE"; p=$(listener); _path=$PATH; PATH="$W/shells/$s:$PATH"
        expect_eq "$(webui_in "$(printf '%s\n' PORT=2299 'HOME_DIR=-n \n %s' LOGIN_SHELL= 'IDENT_STRING=SSH-2.0-a\n%s' LISTEN_ADDRESSES=192.0.2.5 "EXTRA_ENV=FOO=$e")" set-config)" ok || { fail "$s: save"; r=1; }
        expect_eq "$(. "$DATA/config"; printf '[%s]' "$HOME_DIR" "$LOGIN_SHELL" "$IDENT_STRING" "$EXTRA_ENV")" "[-n \\n %s][][SSH-2.0-a\\n%s][FOO=$e]" || { fail "$s: the config"; r=1; }
        expect_eq "$(val HOME_DIR)|$(val LOGIN_SHELL)|$(val EXTRA_ENV)" "-n \\n %s||FOO=$e" || { fail "$s: get-config"; r=1; }
        keys '-n' '-e \n' '' '# 50% \n \\ %s' "$KC $c" '%d \0101' "$KB"; printf '%s\n' '#-n \n %s \c' '-e:\n%s' > "$CE/passwd"
        expect_eq "$(webui_in "$KA $c" add-key) $(webui del-key 7) $(webui_in "$PW" set-pw root) $(webui_in "$PW" set-pw shell) $(webui del-pw shell)" "ok ok ok ok ok" || { fail "$s: the lists"; r=1; }
        printf '%s\n' '-n' '-e \n' '' '# 50% \n \\ %s' "$KC $c" '%d \0101' "$KA $c" | cmp - "$CE/authorized_keys" || { fail "$s: the keys: $(cat "$CE/authorized_keys")"; r=1; }
        printf '%s\n' '#-n \n %s \c' '-e:\n%s' "root:$PW" | cmp - "$CE/passwd" || { fail "$s: the accounts: $(cat "$CE/passwd")"; r=1; }
        expect_eq "$(webui list-keys | cut -f2 | while read -r x; do printf '%s' "$x" | base64 -d; printf '\n'; done)" "$(sed '/^$/d;/^#/d' "$CE/authorized_keys")" || { fail "$s: list-keys"; r=1; }
        expect_eq "$(webui list-pw | while read -r x; do printf '%s' "$x" | base64 -d; printf '\n'; done)" "-e
root" || { fail "$s: list-pw"; r=1; }
        webui restart > /dev/null; next_daemon "$p" || { fail "$s: no start"; r=1; }
        expect_eq "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519 -p 127.0.0.1:2299 -p [::1]:2299 -p 192.0.2.5:2299 -F -P $DATA/state/vddropbear.pid -e -s -T 3 -j -k " || { fail "$s: the arguments of the server"; r=1; }
        printf 'FOO=%s\n' "$e" | tr ';' '\n' | cmp - "$DATA/state/extra_env" || { fail "$s: the record of EXTRA_ENV"; r=1; }
        expect_eq "$(sed -n 's/^FOO=//p' "$FAKE/env.$(listener)")" "${e%%;*}" || { fail "$s: the server's environment"; r=1; }
        PATH=$_path
    done
    return $r
}
# printf in a shell that has read the module's library prints what the program printf prints, with every format the scripts
# use, whoever answers there
t_printf_in_every_shell() {
    cat > "$W/p.sh" <<'EOF'
MODDIR=$1; . "$MODDIR/common/vddropbear.sh"
p() { printf "$@"; echo "|$?"; }
for v in '' a '-n' '-e x' '-' '--' '\n' 'a\nb' '\' '\\' 'a\' '\c' '\0101' '%' '%s' '50%%' '%d\t' ' a  b ' '*' "it's" 'é' 'a
b
'; do
    p %s "$v"; p '%s\n' "$v"; p '%s.' "$v"; p "'%s'" "$v"; p '%s\n' "$v" "" "$v"; p '%s=%s\n' KEY "$v"; p "%s='%s'\n" KEY "$v"
    p '%s\t%s\n' "$v" "$v"; p '%s:%s\n' "$v" "$v"; p '%s port %s' "$v" 2222; p '%s\n' -F -P "$v"
done
p '%s\n'; p %s; p '\r'; p '\t'; p 'CONFIG_BAD\t\n'; p '%04X' 22; p '%04X' 65535; p '%02X%02X%02X%02X' 9 2 0 192
p '\\000\\000\\000\\%03o' 11; p "$(printf '\\000\\000\\000\\%03o' 11)%s" ssh-ed25519
EOF
    r=0; _r=""; _IFS=$IFS; IFS=:; for _d in $PATH; do [ -x "$_d/printf" ] && { _r=$_d/printf; break; }; done; IFS=$_IFS
    [ -n "$_r" ] || return 77
    { echo "printf() { \"$_r\" \"\$@\"; }"; sed 1d "$W/p.sh"; } > "$W/want.sh"; sh "$W/want.sh" > "$W/want" 2>/dev/null
    [ "$(wc -l < "$W/want")" -gt 200 ] || { fail "nothing to compare with"; return 1; }
    for s in $(shells); do
        "$W/shells/$s/sh" "$W/p.sh" "$MOD" > "$W/got" 2>/dev/null
        cmp -s "$W/want" "$W/got" || { fail "$s differs:"; diff -a "$W/want" "$W/got" | head -n 6 | od -An -c; r=1; }
    done
    return $r
}

# --- cases: a save over a config the shell cannot read, and the store of the secrets (S4) ------------
# broken <START_IN_BFU>: a config with an open quote. whole_form <START_IN_BFU>: what the page sends then: every setting as
# it shows it, with that switch
broken() { cfg "START_IN_BFU=$1" PORT=2299 PASSWORD_AUTH=1 "HOME_DIR='/data/adb"; }
whole_form() {
    webui get-config | while IFS="$(printf '\t')" read -r k v; do
        case "$k" in CONFIG_BAD) ;; START_IN_BFU) echo "$k=$1" ;; PORT) echo "$k=2299" ;; *) printf '%s=%s\n' "$k" "$(printf %s "$v" | base64 -d)" ;; esac
    done
}
# in_de <function...>: the helpers for the lists, on the store that can be read before the first unlock. stores: every file
# of both stores with its content
in_de() { ( CE=$DE; "$@" ); }
stores() { (cd "$ROOT/data" && find . -type f -path '*secret/*' -exec cksum {} + 2>/dev/null | sort -k 3); }
hostkey() { mkdir -p "$1"; chmod 700 "$1"; echo "FAKEKEY $2" > "$1/hostkey_ed25519"; chmod 600 "$1/hostkey_ed25519"; }

# The lists are in the DE store alone and the config is damaged: a save with START_IN_BFU off moves them, and the host key,
# to the encrypted store, and nothing that can be read before the first unlock stays; the server then uses them there. The
# encrypted store holds no list when it is missing, when only a host key is in it, and when the lists are empty.
t_broken_config_bfu_off_moves() {
    r=0
    for f in "authorized_keys passwd" authorized_keys passwd; do for c in missing hostkey empty; do
        webui stop > /dev/null; rm -rf "$CE" "$DE"; hostkey "$DE" de; w="$f on DE, the encrypted store: $c"
        case $f in *keys*) in_de keys "$KA" "$KB" ;; esac
        case $f in *passwd*) in_de accounts root shell ;; esac
        case $c in hostkey) hostkey "$CE" ce ;; empty) mkdir -p "$CE"; chmod 700 "$CE"; : > "$CE/authorized_keys"; : > "$CE/passwd" ;; esac
        rm -rf "$W/was"; cp -r "$DE" "$W/was"; broken 1
        expect_eq "$(webui_in "$(whole_form 0)" set-config)" ok || { fail "$w: the answer"; r=1; }
        expect_eq "$(ls -A "$DE" 2>/dev/null | tr '\n' ' ')" "" || { fail "$w: still readable before the unlock"; r=1; continue; }
        for x in hostkey_ed25519 $f; do cmp "$W/was/$x" "$CE/$x" && expect_eq "$(mode_of "$CE/$x")" "-rw-------" || { fail "$w: $x"; r=1; }; done
        p=$(listener); expect_has "$(webui restart)" "mode=AFU" || r=1
        next_daemon "$p" && expect_has "$(last_argv | tr '\n' ' ')" "-r $CE/hostkey_ed25519 " || { fail "$w: the server's host key"; r=1; }
    done; done
    return $r
}
# The same config saved with START_IN_BFU on: the DE store is in use before and after, so its lists, the only ones there are,
# stay in use; none is set aside
t_broken_config_bfu_on_keeps_lists() {
    r=0
    for b in 1 0; do
        rm -rf "$CE" "$DE"; hostkey "$DE" de; in_de keys "$KA"; in_de accounts root; s=$(stores); broken $b
        expect_eq "$(webui_in "$(whole_form 1)" set-config)" ok || { fail "START_IN_BFU=$b in the damaged file: the answer"; r=1; }
        expect_eq "$(stores)" "$s" || { fail "START_IN_BFU=$b in the damaged file: the stores"; r=1; }
        expect_eq "$(listed "$KA") $(users)" "1 root " || { fail "START_IN_BFU=$b in the damaged file: locked out"; r=1; }
    done
    return $r
}
# That move fails (storage locked, the encrypted store cannot be written, the config cannot be replaced): the save says so,
# and the stores and the damaged file are as they were
t_broken_config_move_fails() {
    r=0; fail_stubs || return 1
    row() { # what, answer
        hostkey "$DE" de; in_de keys "$KA"; in_de accounts root; broken 1; f=$(whole_form 0); s=$(stores); c=$(cat "$DATA/config")
        out=$(webui_in "$f" set-config) && { fail "$1: exit 0"; r=1; }
        expect_eq "$out" "$2" || { fail "$1"; r=1; }
        expect_eq "$(stores)" "$s" || { fail "$1: the stores"; r=1; }
        expect_eq "$(cat "$DATA/config")" "$c" && expect_eq "$(ls "$DATA" | grep -c 'config\.new')" 0 || { fail "$1: the config"; r=1; }
        rm -rf "$DE" "${CE%/*}"
    }
    unlocked false; row "locked" "err: unlock the device first"; unlocked true
    : > "${CE%/*}"; row "the encrypted store cannot be made" "err: could not move the secrets"
    FAIL_MV=$CE/passwd; export FAIL_MV; row "the last file cannot be put in place" "err: could not move the secrets"
    FAIL_MV=$DATA/config; row "the config cannot be replaced" "err: install failed"
    unset FAIL_MV; return $r
}
# Lists in both stores, or in none: a save over a damaged config takes the encrypted store for the one in use, as before.
# Off: nothing moves. On: its lists go to the DE store, and those that were there are set aside on encrypted storage.
t_broken_config_both_or_none() {
    r=0
    save() { broken 1; expect_eq "$(webui_in "$(whole_form "$1")" set-config)" ok || { fail "$2: the answer"; r=1; }; }
    both() { rm -rf "$CE" "$DE"; two_stores; hostkey "$CE" ce; hostkey "$DE" de; }
    both; s=$(stores); save 0 "both, off"; expect_eq "$(stores)" "$s" || { fail "both, off: the stores"; r=1; }
    both; cp -r "$CE" "$W/ce"; cp -r "$DE" "$W/de"; save 1 "both, on"
    for x in authorized_keys passwd hostkey_ed25519; do cmp "$W/ce/$x" "$DE/$x" && cmp "$W/de/$x" "$CE/$x.bak" && [ ! -e "$CE/$x" ] || { fail "both, on: $x"; r=1; }; done
    rm -rf "$CE" "$DE"; keys "$KA"; in_de accounts root; s=$(stores); save 0 "a key here, an account there"
    expect_eq "$(stores)" "$s" || { fail "a key here, an account there: the stores"; r=1; }
    for b in 0 1; do
        rm -rf "$CE" "$DE"; save $b "none, $b"; expect_eq "$(stores)" "" || { fail "none, $b: the stores"; r=1; }
        rm -rf "$CE" "$DE"; hostkey "$CE" ce; save $b "a host key only, $b"
        [ $b = 1 ] && d=$DE || d=$CE
        expect_eq "$(cat "$d/hostkey_ed25519" 2>/dev/null)" "FAKEKEY ce" || { fail "a host key only, $b"; r=1; }
    done
    return $r
}
# START_IN_BFU switched off by hand, in a file that can be read or one that cannot: the only keys and accounts are never set
# aside, whatever follows (a restart, Action, a save of another setting, a boot): one of the two stores has them in their place
t_bfu_off_by_hand_keeps_lists() {
    r=0
    there() { # what
        for x in authorized_keys passwd; do
            cmp -s "$W/was/$x" "$CE/$x" || cmp -s "$W/was/$x" "$DE/$x" || { fail "$1: $x is in no store: $(stores | sed 's/.* //' | tr '\n' ' ')"; r=1; }
        done
    }
    for how in "cfg START_IN_BFU=0 PORT=2299 PASSWORD_AUTH=1" "broken 0"; do
        webui stop > /dev/null; rm -rf "$CE" "$DE"; hostkey "$DE" de; in_de keys "$KA"; in_de accounts root; rm -rf "$W/was"; cp -r "$DE" "$W/was"
        $how; webui restart > /dev/null; there "$how: a restart"
        sh "$MOD/action.sh" > /dev/null; there "$how: Action"
        expect_eq "$(webui_in "$(whole_form 0 | sed 's/^KEEPALIVE=.*/KEEPALIVE=30/')" set-config)" ok || r=1; there "$how: a save"
        webui restart > /dev/null; there "$how: a restart after it"
        webui stop > /dev/null; p=$(listener); sh "$MOD/service.sh"; next_daemon "$p" || { fail "$how: no start at boot"; r=1; }; settled; there "$how: a boot"
    done
    return $r
}

# --- cases: links that leave the page (W1) ---------------------------------------------------------
# A WebView loads a link with target="_blank", or a window.open, in place of the page as long as the app does not support several
# windows (https://developer.android.com/reference/android/webkit/WebSettings#setSupportMultipleWindows(boolean)): the site
# would then have the manager's ksu object. Chrome opens a window instead; both count as "got out" here.
# am_does <line>: the stand-in for Android's am notes its arguments, one [ ] each, and does that. The real one prints what went
# wrong on stderr; "unable to resolve" ends with exit code 0 in Android 14 and with 1 in Android 15 (runStartActivity in
# https://android.googlesource.com/platform/frameworks/base/+/refs/tags/android-14.0.0_r1/services/core/java/com/android/server/am/ActivityManagerShellCommand.java
# and the same file at android-15.0.0_r1).
am_does() { { echo '#!/bin/sh'; echo "{ printf '[%s]' \"\$@\"; echo; } >> \"$W/am\""; echo "$1"; } > "$STUB/am"; chmod 755 "$STUB/am"; }
# watch(): from now on OUT gets every window that opens; a new window is held before it loads anything and is closed. That is
# asked of the browser itself (whole), as the page's session does not see new windows.
# gone(): those, and the addresses the page itself asked for outside its own; viewed(): the addresses am was told to view
LINKS_JS='
const OUT = [], HOME = "https://webui.example.com/";
async function watch() {
  const whole = (method, params) => br.stdio[3].write(J({ id: ++seq, method, params }) + "\0");
  let b = ""; br.stdio[4].on("data", d => { b += d; for (let i; (i = b.indexOf("\0")) >= 0;) { const m = JSON.parse(b.slice(0, i)); b = b.slice(i + 1);
    if (m.method === "Target.attachedToTarget" && m.params.waitingForDebugger) { if (m.params.targetInfo.type === "page") OUT.push("a window"); whole("Target.closeTarget", { targetId: m.params.targetInfo.targetId }); } } });
  whole("Target.setAutoAttach", { autoAttach: true, waitForDebuggerOnStart: true, flatten: true });
  await ev("window.__same=1");
}
const gone = () => [...OUT, ...REQS.map(r => r.split(" ")[0]).filter(u => /^https?:/.test(u) && !u.startsWith(HOME)).map(u => "the page: " + u)];
const same = async () => await ev("window.__same===1&&!!document.querySelector(\"#btnSave\")").catch(() => false);
const amCalls = () => read(W + "/am").split("\n").filter(Boolean);
const viewed = () => amCalls().map(l => { const a = l.slice(1, -1).split("]["), at = k => a[a.indexOf(k) + 1]; return a[0] === "start" && a.includes("-a") && at("-a") === "android.intent.action.VIEW" && a.includes("-d") ? at("-d") : "not the start of a view: " + l; });
const reset = () => { OUT.length = 0; REQS.length = 0; fs.rmSync(W + "/am", { force: true }); };
// put a link (or other markup) at the top of the tab that is open
const put = html => ev(`(p=>{const d=document.createElement("div"); d.className="made"; d.innerHTML=${J(html)}; p.prepend(d);})(document.querySelector(".tabpanel.active"))`);
// a press of another kind than click(): another button, or keys held (2 = Ctrl, 8 = Shift)
async function pressed(s, button, modifiers = 0) {
  await ev(el(s) + ".scrollIntoView({block:\"center\",behavior:\"instant\"})"); await sleep(60);
  const [x, y] = await ev(`(()=>{const r=${el(s)}.getBoundingClientRect(); return [r.left+r.width/2,r.top+r.height/2];})()`);
  for (const type of ["mousePressed", "mouseReleased"]) await send("Input.dispatchMouseEvent", { type, x, y, button, buttons: { left: 1, right: 2, middle: 4 }[button], clickCount: 1, modifiers });
}
// something came of it: am was called, or it got out; then the page is at rest
const settle = async () => { await until(() => amCalls().length || gone().length, null, 2000); await quiet(); };
'
# page_links < JS: page_form with these; the browser finds no host, or it would look up each link that is pressed
page_links() { am_does :; NO_HOSTS=1; export NO_HOSTS; { printf '%s\n' "$LINKS_JS"; cat; } | page_form; }

# A tap on each link to a website, or to a mail address, that the page has: the phone's browser gets its address, once, the page
# stays, and nothing is said to have failed
t_webui_page_links_leave_by_browser() {
    page_links <<'JS'
page(async () => {
  await watch(); let all = 0;
  for (const n of ["status", "about"]) {
    await tab(n); await quiet();
    const l = await ev(`[...document.querySelectorAll("a[href]")].filter(a=>/^(https?|mailto):/.test(a.href)&&a.getClientRects().length).map((a,i)=>(a.dataset.t=${J(n)}+i,[a.dataset.t,a.href]))`); all += l.length;
    for (const [id, addr] of l) {
      reset(); await ev("__toasts.length=0"); await click(`[data-t=${id}]`); await until(() => amCalls().length || gone().length, null, 2000); await until(() => CMDS.every(c => c.done), "the command");
      check(n + ", " + addr + ": given to am, got out, page still there, errors", [viewed(), gone(), await same(), await ev("__toasts.filter(x=>x.err).length")], [[addr], [], true, 0]);
    }
  }
  check("links were found", all > 15);
});
JS
}
# The same for a tap on the picture or the text inside a link, and for a link that a script adds later
t_webui_page_links_inner_and_added() {
    page_links <<'JS'
page(async () => {
  await watch(); await tab("about");
  const row = '#tab-about a[href="https://github.com/VD171/VD-dropbear"]';
  for (const s of [" svg", " .lbl", " .val"]) { reset(); await click(row + s); await settle(); check("a tap on" + s, [viewed(), gone(), await same()], [["https://github.com/VD171/VD-dropbear"], [], true]); }
  await put('<a id="late" href="http://example.com/late" target="_blank"><b>late</b></a>');
  for (const s of ["#late", "#late b"]) { reset(); await click(s); await settle(); check("added later, " + s, [viewed(), gone(), await same()], [["http://example.com/late"], [], true]); }
});
JS
}
# The address goes through the shell as text: one argument, nothing in it is run
t_webui_page_link_address_quoted() {
    page_links <<'JS'
page(async () => {
  await watch(); await tab("about");
  const L = ["https://example.com/it's/a;b&c?x=1&y=$HOME#z", "https://example.com/#';touch${IFS}" + W + "/ran1;'", "https://example.com/#$(touch${IFS}" + W + "/ran2)",
    "https://example.com/50%25/%41?a=%27%20b", "mailto:it's$(touch " + W + "/ran3)@example.com?subject=a&body=b;c", "https://example.com/*?[a]#\\"];
  for (const [i, a] of L.entries()) {
    await put('<a target="_blank">x</a>'); const h = await ev(`(e=>{e.id="q${i}"; e.href=${J(a)}; return e.href;})(document.querySelector(".made a"))`);
    reset(); await click("#q" + i); await settle(); check(h, [viewed(), gone(), await same()], [[h], [], true]);
  }
  check("nothing was run", fs.readdirSync(W).filter(f => f.startsWith("ran")), []);
});
JS
}
# Nothing opens: am says so with exit code 1 or with 0, am is missing, or the manager's bridge is: the page says so and shows the
# address, and stays. A browser that was open already (a "Warning" of am) is no failure.
t_webui_page_link_not_opened() {
    export STUB
    page_links <<'JS'
page(async () => {
  await watch(); await tab("about"); const f = process.env.STUB + "/am", stub = read(f), am = t => fs.writeFileSync(f, stub + t + "\n");
  const no = 'echo "Starting: Intent { act=android.intent.action.VIEW dat=https://example.com/... }"; echo "Error: Activity not started, unable to resolve Intent { act=android.intent.action.VIEW dat=https://example.com/... flg=0x10000000 }" >&2; exit ';
  async function tap(n) {
    const a = "https://example.com/made-up/page" + n; await put(`<a id="x${n}" href="${a}" target="_blank">x</a>`); reset(); const r = await press("#x" + n);
    return { a, said: r.said, err: r.toasts.some(x => x.err), text: r.said + " " + await ev("document.body.innerText"), left: [gone(), await same()] };
  }
  am('echo "Warning: Activity not started, its current task has been brought to the front" >&2'); let r = await tap(0); const good = r.said.split(r.a).join("");
  check("open already (said: " + r.said + "): given to am, an error, got out, page still there", [viewed(), r.err, ...r.left], [[r.a], false, [], true]);
  async function failed(n, what) { r = await tap(n);
    check(what + " (said: " + r.said + "): the address is shown, other words than when it opens, a text's name, got out, page still there", [r.text.includes(r.a), r.said.split(r.a).join("") !== good, rawKey(r.said), ...r.left], [true, true, false, [], true]); }
  am(no + "1"); await failed(1, "exit code 1"); am(no + "0"); await failed(2, "exit code 0"); fs.rmSync(f); await failed(3, "no am");
  await ev("ksu.exec=()=>{throw new Error('made up')}"); await failed(4, "no bridge");
});
JS
}
# Enter on a link, the middle button, Ctrl and Shift with a click, and a form: none loads the site in the page or in a window of
# the WebView; Enter opens the browser as a tap does
t_webui_page_links_no_other_way() {
    page_links <<'JS'
page(async () => {
  await watch(); await tab("about");
  await put('<a id="x" href="https://example.com/x" target="_blank">x</a><br><a id="y" href="https://example.com/y">y</a><form action="https://example.com/form"><button id="go">go</button></form>');
  reset(); await click("#go"); await settle(); check("a form", [gone(), await same()], [[], true]);
  for (const s of ["#x", "#y"]) {
    for (const [what, b, m] of [["the middle button", "middle", 0], ["Ctrl and a click", "left", 2], ["Shift and a click", "left", 8]]) { reset(); await pressed(s, b, m); await settle(); check(what + " on " + s, [gone(), await same()], [[], true]); }
    reset(); await ev(el(s) + ".focus()"); const key = { key: "Enter", code: "Enter", windowsVirtualKeyCode: 13 };
    await send("Input.dispatchKeyEvent", { type: "keyDown", text: "\r", ...key }); await send("Input.dispatchKeyEvent", { type: "keyUp", ...key });
    await until(() => amCalls().length || gone().length, null, 2000); await sleep(300); check("Enter on " + s, [viewed(), gone(), await same()], [["https://example.com/" + s[1]], [], true]);
  }
});
JS
}
# No script of the page opens a window, loads another address or sends a form itself, and the page's policy lets no form go
t_webui_scripts_open_nothing() {
    r=0
    for f in "$REPO"/module/webroot/*.js; do
        x=$(grep -nE 'window\.open *\(|location(\.href)? *= *[^= ]|location\.(assign|replace) *\(|\.submit *\(' "$f" | cut -c1-120)
        expect_eq "$x" "" || { fail "${f##*/}"; r=1; }
    done
    expect_has "$(sed -n 's/.*Content-Security-Policy" content="//p' "$REPO/module/webroot/index.html")" "form-action 'none'" || r=1
    return $r
}
# What does not leave the page is left alone: a link to a place in it, the tabs and buttons. Links stay links: each has its
# address, and a long press (the context menu) works on it and opens nothing
t_webui_page_links_stay_links() {
    cfg PORT=2299
    page_links <<'JS'
page(async () => {
  await watch(); await tab("about");
  const L = await ev('[...document.querySelectorAll("a")].map(a=>a.getAttribute("href")||"none")'), H = read(MOD + "/webroot/index.html").replace(/<!--[\s\S]*?-->/g, "");
  check("links were found", L.length > 15); check("links with their addresses", L, [...H.matchAll(/<a\s[^>]*href="([^"]*)"/g)].map(m => m[1]));
  await put('<a id="in" href="#tab-about">in</a>'); reset(); await click("#in"); await quiet(); check("a link inside the page", [await ev("location.hash"), viewed(), gone(), await same()], ["#tab-about", [], [], true]);
  reset(); await tab("settings"); await flip("GATEWAY_PORTS"); const r = await press("#btnSave"); check("switch and button", [saved(r), worth("GATEWAY_PORTS"), viewed(), await same()], [true, "1", [], true]);
  await tab("about"); await ev('window.__menu=[]; window.addEventListener("contextmenu",e=>__menu.push([!!e.target.closest("a"),e.defaultPrevented]))'); reset();
  await pressed('#tab-about a[href="https://vd171.ru"]', "right"); await until("__menu.length>0", "the menu of a long press"); await quiet();
  check("a long press", [await ev("__menu"), viewed(), gone(), await same()], [[[true, false]], [], [], true]);
});
JS
}

# --- cases: no password login as the Android account system (S1) ----------------------------------
# /data belongs to system, so its session can put a folder of its own in the place of the module's: no password login for it.
# mixed <store>: a password file there with lines for uid 1000 (system, and u0_system, u00_system: the user number is read with
# strtoul, https://android.googlesource.com/platform/bionic/+/refs/tags/android-16.0.0_r1/libc/bionic/grp_pwd.cpp) between
# others that stay, some of them alike; the last line has no line end. What is to be left of it is in $W/want.
mixed() {
    mkdir -p "$1"; chmod 700 "$1"; _cr=$(printf '\r')
    cat > "$W/lines" <<EOF
+# accounts: root, system \\n 50% \\
-system:$PW
+root:$PW
+
+#system:$PW
-u0_system:$PW
+u10_system:$PW
+system2:$PW
+	# Zoë  
-u00_system:$PW
-system:$PW$_cr
+extra:$PW$_cr
+u0_systemd:$PW
+my_system:$PW
-system:pbkdf2-sha256\$1\$aa\$bb
+shell:$PW  
EOF
    { sed 's/^.//' "$W/lines"; printf '  # the end'; } > "$1/passwd"; chmod 600 "$1/passwd"
    { sed -n 's/^+//p' "$W/lines"; printf '  # the end'; } > "$W/want"
}
# seeing_daemon [line]: the fake daemon keeps the password file as it finds it, in $FAKE/seen; the line comes before that
seeing_daemon() { daemon_first "${1:-:}; rm -f '$FAKE/seen'; cat \"\$DROPBEAR_PASSWD_FILE\" > '$FAKE/seen' 2>/dev/null"; }
# start_by <script and verb>: a start, and another server than the last one runs. named: the lines of the log that name system
start_by() { _was=$(listener); sh "$MOD/"$1 < /dev/null > /dev/null 2>&1; next_daemon "$_was" && settled || { fail "$1: no server"; return 1; }; }
named() { sed "s#$BASE##g" "$DATA/state/daemon.log" 2>/dev/null | grep -cw system; }
# is <file> <wanted file> <what>: the same bytes; says which accounts are there
is() { cmp -s "$1" "$2" || { fail "$3: not the lines that are to be there; accounts: $(sed 's/:.*//;/^[[:blank:]]*#/d;/^$/d' "$1" 2>/dev/null | tr '\n' ' ')"; r=1; }; }
# pw_login <on or off> <what>: whether the last server was told to take passwords (-s: it takes none)
pw_login() { case "$1: $(last_argv | tr '\n' ' ')" in on:*" -s "*) ;; on:*|off:*" -s "*) return 0 ;; esac; fail "$2: the password login is not $1"; r=1; }
STARTS="service.sh
action.sh
common/vddb-webui.sh start
common/vddb-webui.sh restart"

# set-pw takes no password for uid 1000, whatever name of it is used: an error, and the store is as it was
t_set_pw_system_refused() {
    r=0
    for u in system u0_system u00_system u0000_system; do
        rm -rf "$CE"
        out=$(webui_in "$PW" set-pw $u) && { fail "$u: exit 0"; r=1; }
        expect_has "$out" "err: " || { fail "$u: the answer is [$out]"; r=1; }
        [ ! -s "$CE/passwd" ] || { fail "$u: an account was written"; r=1; }
        mixed "$CE"; s=$(secrets)
        out=$(webui_in "$PW" set-pw $u) && { fail "$u, there already: exit 0"; r=1; }
        expect_has "$out" "err: " || { fail "$u, there already: the answer is [$out]"; r=1; }
        expect_eq "$(secrets)" "$s" || { fail "$u, there already: the store was changed"; r=1; }
    done
    return $r
}
# The accounts that are not uid 1000 get their password as before, also those whose names are alike
t_set_pw_names_like_system() {
    r=0
    for u in root shell u10_system u1_system u0_systemd system2 my_system u_system u0system u0_a123; do
        rm -rf "$CE"; expect_eq "$(webui_in "$PW" set-pw $u)" ok || { fail "$u"; r=1; }
        expect_eq "$(cat "$CE/passwd")" "$u:$PW" || r=1
    done
    return $r
}
# The page offers root and shell, not system: in its source, and in a browser if there is one
t_webui_page_offers_accounts() {
    r=0
    o=$(tr '\n' ' ' < "$MOD/webroot/index.html" | sed 's/.*<select id="pwUser"//;s/<\/select>.*//' | grep -o '<option[^>]*>' | sed 's/.*value="\([^"]*\)".*/\1/' | tr '\n' ' ')
    expect_eq "$o" "root shell " || { fail "index.html"; r=1; }
    page_run <<'JS'
page(async () => {
  await tab("pw"); check("the page offers", await ev('[...document.querySelector("#pwUser").options].map(o=>o.value)'), ["root", "shell"]);
  check("chosen", await val("#pwUser"), "root");
});
JS
    case $? in 0|77) ;; *) r=1 ;; esac
    return $r
}
# As long as a line for system is there it is listed, and can be removed, each name for itself; nothing else changes
t_system_line_listed_and_removed() {
    r=0; mixed "$CE"
    names() { webui list-pw | while read -r x; do printf '%s' "$x" | base64 -d; echo; done | grep -xE 'system|u0+_system' | tr '\n' ' '; }
    expect_eq "$(names)" "system u0_system u00_system system system " || r=1
    expect_eq "$(webui del-pw u0_system) $(names)" "ok system u00_system system system " || r=1
    expect_eq "$(webui del-pw system) $(names)" "ok u00_system " || r=1
    expect_eq "$(webui del-pw u00_system) $(names)" "ok " || r=1
    echo >> "$W/want"; is "$CE/passwd" "$W/want" "after the three"
    expect_eq "$(mode_of "$CE/passwd")" "-rw-------" || r=1
    return $r
}
# The same on the page: its row is there, and Remove takes it out
t_webui_page_system_line_removed() {
    cfg PORT=2299; accounts root system
    page_run <<'JS'
page(async () => {
  const rows = () => ev('[...document.querySelectorAll("#pwList li .mono")].map(e=>e.textContent)');
  await tab("pw"); check("listed", await rows(), ["root", "system"]);
  await click("#pwList li:nth-child(2) button"); await until(() => !/^system:/m.test(read(PASSWD)), "the removal"); await quiet();
  check("removed", await rows(), ["root"]); check("the other one stays", /^root:/.test(read(PASSWD)));
});
JS
}
# Each kind of start takes the lines for system out of the store it uses, before its server is there, and says so in one line of
# the log. The other lines stay byte for byte, the file is 0600, passwords are taken as before; the next start leaves the file alone.
t_system_line_taken_out() {
    r=0; seeing_daemon
    row() { # store, start, config...
        _d=$1 _c=$2; shift 2; cfg PORT=2299 "$@"; _w="$_c, $*"
        rm -rf "$CE" "$DE"; mixed "$_d"; chmod 644 "$_d/passwd"; n=$(named)
        start_by "$_c" || { r=1; return; }
        is "$FAKE/seen" "$W/want" "$_w: what the server finds"
        is "$_d/passwd" "$W/want" "$_w: afterwards"
        expect_eq "$(mode_of "$_d/passwd")" "-rw-------" || { fail "$_w: the mode"; r=1; }
        expect_eq "$(ls -ln "$_d/passwd" | awk '{ print $3 }')" "$(id -u)" || { fail "$_w: the owner"; r=1; }
        expect_eq "$(($(named) - n))" 1 || { fail "$_w: lines about it in the log"; r=1; }
        case "$*" in *PASSWORD_AUTH=1*) pw_login on "$_w" ;; *) pw_login off "$_w" ;; esac
        expect_eq "$(ls -A "$_d" | tr '\n' ' ')" "hostkey_ed25519 passwd " || { fail "$_w: what else is in the store"; r=1; }
        touch -t 202001020304 "$_d/passwd"; l=$(ls -lin "$_d/passwd"); n=$(named)
        start_by "common/vddb-webui.sh restart" || r=1
        expect_eq "$(ls -lin "$_d/passwd") $(($(named) - n))" "$l 0" || { fail "$_w: the start after it wrote again"; r=1; }
        webui stop > /dev/null
    }
    while IFS= read -r c; do row "$CE" "$c" PASSWORD_AUTH=1; done <<EOF
$STARTS
EOF
    row "$DE" service.sh PASSWORD_AUTH=1 START_IN_BFU=1
    row "$DE" action.sh PASSWORD_AUTH=1 START_IN_BFU=1
    row "$CE" "common/vddb-webui.sh start" PASSWORD_AUTH=0
    ! grep -qF -e "${PW##*\$}" -e '$aa$bb' "$DATA/state/daemon.log" || { fail "a hash is in the log"; r=1; }
    return $r
}
# The line for system is the first, the last without a line end, or the only one
t_system_line_at_the_edges() {
    r=0; seeing_daemon; cfg PORT=2299 PASSWORD_AUTH=1; mkdir -p "$CE"; chmod 700 "$CE"
    row() { # what, the file, what is left
        printf '%s' "$2" > "$CE/passwd"; chmod 600 "$CE/passwd"; printf '%s' "$3" > "$W/want"
        start_by "common/vddb-webui.sh restart" || { r=1; return; }
        [ -e "$CE/passwd" ] || [ -n "$3" ] || : > "$CE/passwd"   # nothing left: an empty file or none
        is "$FAKE/seen" "$W/want" "$1: what the server finds"; is "$CE/passwd" "$W/want" "$1"
    }
    nl='
'
    row "the last, no line end" "root:$PW${nl}system:$PW" "root:$PW$nl"
    row "the first, the other without a line end" "system:$PW${nl}root:$PW" "root:$PW"
    row "the only one" "system:$PW$nl" ""
    row "the only one, no line end" "u0_system:$PW" ""
    return $r
}
# No line for system: no kind of start writes the file, not even with the same content; one that is not there is not made; the
# server is told what it was told before, and the log says nothing of it
t_no_system_line_not_written() {
    r=0; seeing_daemon; mixed "$CE"; cp "$W/want" "$W/others"
    row() { # what, start, config...
        _w="$1, $2, $3"; cfg PORT=2299 "$3"
        case "$1" in none) rm -f "$CE/passwd" ;; empty) : > "$CE/passwd" ;; others) cat "$W/others" > "$CE/passwd" ;; esac
        : > "$W/want"; [ "$1" = none ] || { touch -t 202001020304 "$CE/passwd"; cp "$CE/passwd" "$W/want"; }
        l=$(ls -lin "$CE/passwd" 2>&1)
        start_by "$2" || { r=1; return; }
        is "$FAKE/seen" "$W/want" "$_w: what the server finds"
        expect_eq "$(ls -lin "$CE/passwd" 2>&1)" "$l" || { fail "$_w: the file was written"; r=1; }
        [ "$1" = none ] || is "$CE/passwd" "$W/want" "$_w"
        pw_login "$([ "$3" = PASSWORD_AUTH=1 ] && echo on || echo off)" "$_w"
        expect_eq "$(sed -n 's/^DROPBEAR_PASSWD_FILE=//p' "$FAKE/env.$(listener)")" "$CE/passwd" || { fail "$_w"; r=1; }
        webui stop > /dev/null
    }
    while IFS= read -r c; do row others "$c" PASSWORD_AUTH=1; done <<EOF
$STARTS
EOF
    for f in none empty; do row $f service.sh PASSWORD_AUTH=1; row $f "common/vddb-webui.sh restart" PASSWORD_AUTH=0; done
    row others action.sh PASSWORD_AUTH=0
    expect_eq "$(named)" 0 || { fail "the log speaks of system"; r=1; }
    return $r
}
# kept_whole <what>: the lines could not be taken out: the file is whole, and the server that runs takes no password, but keys
kept_whole() {
    is "$FAKE/seen" "$W/before" "$1: what the server finds"; pw_login off "$1"
    expect_eq "$(cat "$FAKE/keys" 2>/dev/null)" "$KA" || { fail "$1: the keys the server reads"; r=1; }
    ! grep -qE '^PASSWORD_AUTH=.?0' "$DATA/config" || { fail "$1: the config was changed"; r=1; }
}
# On a full disk the lines cannot be taken out. A line in the log says so, where there is room for one. With space again the
# next start takes them out, and passwords are taken as the config says.
t_system_line_full_disk() {
    r=0; cfg PORT=2299 PASSWORD_AUTH=1; keys "$KA"
    seeing_daemon "ulimit -S -f unlimited; cat \"\$DROPBEAR_AUTHKEYS\" > '$FAKE/keys'"
    start_by action.sh || return 1; webui stop > /dev/null   # the host key is there
    for b in 0 8; do   # not a byte; 4 KiB per file: the log fits, the list does not
        for c in "common/vddb-webui.sh restart" service.sh; do
            mixed "$CE"; { filler 9000; echo; cat "$CE/passwd"; } > "$W/before"; cat "$W/before" > "$CE/passwd"
            { filler 9000; echo; cat "$W/want"; } > "$W/left"
            : > "$DATA/state/daemon.log"; rm -f "$FAKE/keys"
            disk_left $b start_by "$c" || { r=1; continue; }
            is "$CE/passwd" "$W/before" "$c, $b blocks left"; kept_whole "$c, $b blocks left"
            expect_eq "$(ls -A "$CE" | tr '\n' ' ')" "authorized_keys hostkey_ed25519 passwd " || { fail "$c, $b blocks left: what else is in the store"; r=1; }
            [ $b = 0 ] || [ "$(named)" -gt 0 ] || { fail "$c: the log says nothing of system"; r=1; }
            start_by "common/vddb-webui.sh restart" || { r=1; continue; }
            is "$CE/passwd" "$W/left" "$c, with space again"; pw_login on "$c, with space again"
            webui stop > /dev/null
        done
    done
    return $r
}
# The same when the store cannot be written at all. Needs unshare with user namespaces and mount (else SKIP).
t_system_line_read_only() {
    mkdir "$W/disk"; unshare -Urm mount -t tmpfs -o size=64k none "$W/disk" 2>/dev/null || return 77
    r=0; cfg PORT=2299 PASSWORD_AUTH=1; keys "$KA"; mixed "$CE"; cp "$CE/passwd" "$W/before"; echo FAKEKEY > "$CE/hostkey_ed25519"
    seeing_daemon "cat \"\$DROPBEAR_AUTHKEYS\" > '$FAKE/keys'"
    cat > "$W/ondisk" <<'EOF'
cp -Rp "$CE" "$W/store" && mount -t tmpfs -o mode=700 none "$CE" && cp -p "$W/store/"* "$CE/" && mount -o remount,bind,ro "$CE" || exit 99
! touch "$CE/x" 2>/dev/null || exit 99
sh "$MOD/common/vddb-webui.sh" restart > /dev/null 2>&1
cat "$CE/passwd" > "$W/left"
EOF
    W=$W CE=$CE MOD=$MOD unshare -Urm sh "$W/ondisk" > "$W/said" 2>&1; rc=$?
    [ "$rc" != 99 ] || { fail "the store was not made: $(cat "$W/said")"; return 1; }
    next_daemon "" || { fail "no server"; return 1; }
    is "$W/left" "$W/before" "the file"; kept_whole "a store that is read-only"
    [ "$(named)" -gt 0 ] || { fail "the log says nothing of system"; r=1; }
    return $r
}
# The store moves (START_IN_BFU), by the page and back, by hand, over old files in the other store, and back after a start that
# failed: no server finds a line for system again, and the other lines come along
t_system_line_store_moves() {
    r=0; seeing_daemon 'case "$*" in *:2300*) exit 1 ;; esac'
    save() { expect_eq "$(webui_in "$(printf '%s\n' PASSWORD_AUTH=1 "$@")" set-config)" ok || { fail "save $*"; r=1; }; }
    look() { # what, store in use
        start_by "common/vddb-webui.sh restart" || { r=1; return; }
        is "$FAKE/seen" "$W/want" "$1: what the server finds"; is "$2/passwd" "$W/want" "$1"
    }
    cfg PORT=2299 PASSWORD_AUTH=1; mixed "$CE"
    save START_IN_BFU=1 PORT=2299; look "moved to DE" "$DE"
    save START_IN_BFU=0 PORT=2299; look "moved back to CE" "$CE"
    mixed "$DE"; save START_IN_BFU=1 PORT=2299; look "over an old file on DE" "$DE"
    mixed "$CE"; save START_IN_BFU=0 PORT=2299; look "over an old file on CE" "$CE"
    mixed "$DE"; cfg PORT=2299 PASSWORD_AUTH=1 START_IN_BFU=1; look "1 by hand" "$DE"
    mixed "$CE"; cfg PORT=2299 PASSWORD_AUTH=1 START_IN_BFU=0; look "0 by hand" "$CE"
    webui stop > /dev/null; mixed "$CE"; start_by action.sh || r=1; mixed "$CE"; _was=$(listener)
    save START_IN_BFU=1 PORT=2300
    expect_eq "$(webui restart)" "err: previous settings restored" || { fail "the start that fails"; r=1; }
    next_daemon "$_was" || { fail "no server after the start that failed"; r=1; }
    is "$FAKE/seen" "$W/want" "after a start that failed: what the server finds"; is "$CE/passwd" "$W/want" "after a start that failed"
    [ ! -e "$DE/passwd" ] || { fail "after a start that failed: a password file is left on DE"; r=1; }
    return $r
}
# Three starts at the same moment: one server is left, it finds no line for system, the other lines are there, and the log says it once
t_system_line_starts_same_moment() {
    r=0; cfg PORT=2299 PASSWORD_AUTH=1; seeing_daemon; mixed "$CE"; slow 0.4 "mv cp chmod" "$CE/passwd"
    webui restart > /dev/null 2>&1 & p1=$!
    webui start > /dev/null 2>&1 & p2=$!
    sh "$MOD/action.sh" > /dev/null 2>&1; wait $p1 $p2
    expect_eq "$(fake_pids)" "$(listener)" || { fail "servers"; r=1; }
    is "$FAKE/seen" "$W/want" "what the server finds"; is "$CE/passwd" "$W/want" "afterwards"
    expect_eq "$(named)" 1 || { fail "lines about it in the log"; r=1; }
    no_lock_left "all three"; return $r
}
# pw_beside_start <accounts before>: shell gets a new password while a start is half way through, begun before and after it: it is
# there afterwards, and root keeps his
pw_beside_start() {
    r=0; cfg PORT=2299 PASSWORD_AUTH=1; new="pbkdf2-sha256\$600000\$aabbccdd\$${H2}"; printf 'root:%s\nshell:%s\n' "$PW" "$new" > "$W/want"
    accounts $1; start_underway : sh "$WEBUI" restart || return 1
    expect_eq "$(webui_in "$new" set-pw shell)" ok || r=1
    wait "$UNDER"; settled; met || r=1; is "$CE/passwd" "$W/want" "set while a start has the lock"
    slow 1 "mv cp chmod" "$CE/passwd"
    accounts $1; rm -f "$W/slow"; n=$(count); webui restart > /dev/null 2>&1 & p1=$!
    wait_for '[ -e "$W/slow" ] || [ "$(count)" -gt "$n" ]' || { fail "the start did not begin"; r=1; }
    expect_eq "$(webui_in "$new" set-pw shell)" ok || r=1
    wait $p1; is "$CE/passwd" "$W/want" "the start first"
    accounts $1; rm -f "$W/slow"; webui_in "$new" set-pw shell > "$W/a1" & p1=$!
    wait_for '[ -e "$W/slow" ]' || { fail "set-pw did not begin"; r=1; }
    webui restart > /dev/null 2>&1; wait $p1
    expect_eq "$(cat "$W/a1")" ok || r=1; is "$CE/passwd" "$W/want" "set-pw first"
    return $r
}
t_set_pw_beside_start() { pw_beside_start "root shell"; }
# The same when that start has a line for system to take out: neither change undoes the other
t_set_pw_beside_start_system_line() { pw_beside_start "root system shell"; }

# No text names system beside shell as an account to log in with, in any language ("`shell`, `system`", "`shell` and `system`"); shell
# is still named. In patches/README.md the row of patch 0007 may say that /data/adb is closed to both.
t_docs_no_system_password() {
    r=0; bad=""
    for f in "$REPO"/README*.md "$REPO/SECURITY.md" "$REPO"/docs/*.md "$REPO"/docs/*/*.md; do
        case "${f##*/}" in README*|CONFIGURATION.md) grep -qF '`shell`' "$f" || { fail "${f#"$REPO"/} does not name shell"; r=1; } ;; esac
        # as one line: a sentence may be broken anywhere, in a quote with "> "
        ! sed 's/^> *//' "$f" | tr -s '\n ' '  ' | LC_ALL=C grep -qE '`shell`( ?[^] .;:()`[]+ ?|, )`system`' || bad="$bad ${f#"$REPO"/}"
    done
    [ -z "$bad" ] || { fail "system is named as an account in $(echo $bad | wc -w | tr -d ' ') files:$bad"; r=1; }
    ! grep -F '`system`' "$REPO/patches/README.md" | grep -qF "password account of theirs" || { fail "patches/README.md: a password account of system"; r=1; }
    return $r
}
# SECURITY.md says in one sentence that system gets no password login, and why: /data is that account's
t_docs_system_why() {
    sed 's/^> *//;s/^$/./' "$REPO/SECURITY.md" | tr -s '\n ' '  ' | sed 's/[.] /.\
/g' | grep -F '`system`' | grep -i password | grep -qF /data || fail "SECURITY.md: no sentence names system, the password and /data"
}
# The changelog: an entry newer than v1.21 says it, and the one about sftp no longer promises it to system;
# the entries of v1.21 and before stay
t_changelog_system_password() {
    r=0; c=$REPO/CHANGELOG.md
    # one entry per line
    sed '/^## \[v1[.]21\]/,$d' "$c" | sed 's/^- /\
/;s/^###.*//' | awk 'NF { l = l " " $0; next } l != "" { print l; l = "" } END { print l }' > "$W/new"
    grep -F '`system`' "$W/new" | grep -v sftp | grep -qi password || { fail "no new entry names system and the password"; r=1; }
    ! grep -F '`sftp`' "$W/new" | tr -s ' ' | grep -qE 'accounts? `shell` and `system`' || { fail "new entry: sftp for system"; r=1; }
    sed -n '/^## \[v1[.]21\]/,$p' "$c" > "$W/old"
    grep -qF 'or a lower-privilege Android account (`shell`, `system`).' "$W/old" && grep -qF 'the accounts Android resolves (`root`, `shell`, `system`,' "$W/old" || { fail "an old entry was changed"; r=1; }
    return $r
}

# --- downloads: their size, Cancel in the middle, a slow line --------------------------------------
# dl_server <curl|wget>: a feed on 127.0.0.1 that serves $W/feed, and that one real program to load it with ("wget": there
# is no curl on PATH). $W/how says how a file is sent, $W/how.manifest how the manifest is: good (also without that word),
#   flood    8 MiB, announced             endless  8 MiB, their length not announced
#   drip     1000 bytes and more: 2 bytes a second       still    the same: the head of the answer, then nothing
#   slow     1000 bytes and more: 100 bytes a second, to the end          pour     the same: 20000 bytes a second
# $W/asked: a line for each request; $W/sent: "<name> <bytes the connection took>" when it is over. The server ends with the
# case, by itself when that was killed. 77 without python3, curl or GNU wget (the options the updater gives wget are its).
dl_server() {
    dl_tools "$1" || return 77
    unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY; TOOL=$1
    [ "$1" != wget ] || dl_no_curl
    cat > "$W/dl.py" <<'PY'
import http.server, os, select, socket, sys, threading, time
W, END, lock = sys.argv[1], time.time() + 150, threading.Lock()

def word(name):
    try:
        with open(W + "/" + name) as f: return f.read().strip()
    except OSError:
        return "good"

def note(name, line):
    with lock, open(W + "/" + name, "a") as f: f.write(line + "\n")

def watch():
    while time.time() < END and os.path.isdir(W): time.sleep(0.5)
    os._exit(0)

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def put(self, b):
        self.wfile.write(b); self.wfile.flush(); self.n += len(b)
    def do_GET(self):
        name, self.n = self.path.rsplit("/", 1)[1], 0
        note("asked", name)
        self.connection.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, 65536)
        try: self.send(name, word("how.manifest" if name == "manifest.json" else "how"))
        except OSError: pass
        note("sent", "%s %d" % (name, self.n)); self.close_connection = True
    def send(self, name, how):
        try:
            with open(W + "/feed" + self.path[2:], "rb") as f: b = f.read()
        except OSError:
            self.send_error(404); return
        many = how in ("flood", "endless")
        self.send_response(200)
        if how != "endless": self.send_header("Content-Length", str(8 << 20 if many else len(b)))
        self.end_headers(); self.wfile.flush()
        if many:
            for _ in range(128): self.put(b"x" * 65536)
        elif len(b) < 1000 or how == "good": self.put(b)
        elif how == "still":
            while not (select.select([self.connection], [], [], 1)[0] and not self.connection.recv(1)): pass
        else:
            k, t = {"drip": (1, 0.5), "slow": (25, 0.25), "pour": (5000, 0.25)}[how]
            for i in range(0, len(b), k): self.put(b[i:i + k]); time.sleep(t)

s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H); s.daemon_threads = True
threading.Thread(target=watch, daemon=True).start()
with open(W + "/port.new", "w") as f: f.write(str(s.server_address[1]))
os.rename(W + "/port.new", W + "/port"); s.serve_forever()
PY
    python3 -I "$W/dl.py" "$W" 2>/dev/null & DL_SRV=$!
    trap 'dl_kill; kill "$DL_SRV" 2>/dev/null' EXIT
    dl_within 20 '[ -s "$W/port" ]' || { fail "setup: the server did not start"; return 1; }
    PORT=$(cat "$W/port"); dl_wifi
}
dl_tools() {
    for _t in python3 gzip "$1"; do command -v "$_t" >/dev/null 2>&1 || return 1; done
    [ "$1" != wget ] || wget --version 2>/dev/null | grep -q '^GNU Wget'
}
dl_wifi() { printf '#!/bin/sh\necho "1.1.1.1 via 192.0.2.1 dev wlan0 src 192.0.2.5"\n' > "$STUB/ip"; chmod 755 "$STUB/ip"; }
# dl_no_curl: every command of PATH but curl
dl_no_curl() {
    mkdir "$W/cmds"; _ifs=$IFS; IFS=:; for _d in $PATH; do [ "$_d" = "$STUB" ] || ln -s "$_d"/* "$W/cmds/" 2>/dev/null; done; IFS=$_ifs
    rm -f "$W/cmds/curl"; PATH=$STUB:$W/cmds; export PATH; hash -r 2>/dev/null; return 0
}
# dl_within <seconds> <shell condition>: asked again and again for that long
dl_within() {
    _end=$(($(date +%s) + $1))
    until eval "$2"; do [ "$(date +%s)" -lt "$_end" ] || return 1; sleep 0.1; done
}
# dl_left: the processes of the updater under test and the downloads from this server, "<pid>:<name>"
dl_left() {
    for _d in /proc/[0-9]*; do
        case "$({ tr '\0' ' ' < "$_d/cmdline"; } 2>/dev/null)" in *"127.0.0.1:$PORT/f/"*|*"$MD/vdlu/update.sh"*) echo "${_d#/proc/}:$(cat "$_d/comm" 2>/dev/null)" ;; esac
    done
}
dl_kill() { for _p in $(dl_left); do kill -9 "${_p%%:*}" 2>/dev/null; done; }
# dl_phone: version 1 is installed; the feed has the files of $W/v2 as version 2
dl_phone() {
    rm -rf "$W/installed" "$W/vd" "$W/feed" "$W/v1"; rm -f "$W/asked" "$W/sent" "$W/how" "$W/how.manifest" "$W/rc"; vdlu_setup
    vdlu_tree "$W/v1" 1; (cd "$W/v1" && tar -cf - .) | (cd "$MD" && tar -xf -); vfeed "$W/v2" "$W/feed" 2
    sed -i "s|^source=.*|source=http://127.0.0.1:${PORT:-1}/f|" "$VD/config"
}
# dl_big [bytes]: $W/v2 with b.bin, which comes after a.txt and before module.prop
dl_big() { rm -rf "$W/v2"; vdlu_tree "$W/v2" 2; head -c "${1:-100000}" /dev/zero | tr '\0' y > "$W/v2/b.bin"; }
dl_sha() { sha256sum "$W/v2/$1" | cut -d' ' -f1; }
# dl_gz <path>: that file of the feed is sent packed
dl_gz() {
    _h=$(dl_sha "$1"); gzip -9 -n -c "$W/v2/$1" > "$W/feed/blobs/$_h.gz"; rm "$W/feed/blobs/$_h"
    sed "s|\"enc\":\"raw\",\(\"mode\":\"[0-7]*\",\"path\":\"$1\"\)|\"enc\":\"gz\",\1|" "$W/feed/manifest.json" > "$W/m.json"
    ! cmp -s "$W/m.json" "$W/feed/manifest.json" || { fail "setup: $1 is not packed"; return 1; }
    mv "$W/m.json" "$W/feed/manifest.json"
}
# dl_begin <verb>: the updater in the background; $W/rc gets its exit code
dl_begin() { rm -f "$W/rc"; ( veng "$1" > "$W/run.out" 2>&1; echo $? > "$W/rc.new"; mv "$W/rc.new" "$W/rc" ) & }
# dl_in_big <verb> <how>: begun, and b.bin is being sent that way
dl_in_big() {
    echo "$2" > "$W/how"; dl_begin "$1"
    dl_within 20 'grep -qs "$(dl_sha b.bin)" "$W/asked"' || { fail "setup: b.bin was not asked for: $(tail -n 2 "$W/run.out")"; return 1; }
}
# dl_through <when>: a run with a feed that is well ends with version 2 in place
dl_through() {
    echo good > "$W/how"; wb_run run
    expect_eq "$(wb_state)" DONE && diff -r "$W/v2" "$MD" 2>/dev/null | grep -v '^Only in .*: vdlu$' > "$W/diff"
    [ -e "$W/diff" ] && [ ! -s "$W/diff" ] || { fail "$1, the next run: $(tail -n 2 "$W/run.out") $(cat "$W/diff" 2>/dev/null)"; return 1; }
    rm "$W/diff"
}
# dl_cancelled <when>: what a cancel between a.txt and b.bin leaves: exit 0, the journal, the answer, no lock, no request
dl_cancelled() {
    _j=$(cat "$VD/journal.json"); _w=0
    expect_eq "$(cat "$W/rc")" 0 && expect_has "$(cat "$W/run.out")" "VDLU: canceled at safe point (resumable)" || _w=1
    for _s in '"target":2,"from":1,"phase":"fetch","state":"FETCHING","total":5,"done":3,"current":"","bytes":4,' '"cancelled":true,"error":null,' \
        '"path":"a.txt","sha256":"'"$(dl_sha a.txt)"'","class":"live","st":"fetched"' '"path":"b.bin","sha256":"'"$(dl_sha b.bin)"'","class":"live","st":"pending"'; do expect_has "$_j" "$_s" || _w=1; done
    [ ! -e "$VD/lock.d" ] || { fail "the lock is still there"; _w=1; }
    [ ! -e "$VD/cancel" ] || { fail "the cancel request is still there"; _w=1; }
    [ -z "$(ls "$VD/blobs" | grep part)" ] || { fail "left behind: $(ls "$VD/blobs" | grep part)"; _w=1; }
    expect_eq "$(cat "$MD/a.txt") $(sed -n 's/^versionCode=//p' "$MD/module.prop")" "a 1 1" || _w=1
    [ $_w = 0 ] || fail "$1"
}

# dl_bound <curl|wget>: files of 0, 4 and 300000 bytes, and one of 300000 that is sent packed. The feed sends 8 MiB for each,
# announced or not: no transfer goes far beyond the signed size (1 MiB is for the buffers on the way), nothing is installed.
dl_bound() {
    dl_server "$1" || return $?; _r=0
    for _k in "0 raw" "4 raw" "300000 raw" "300000 gz"; do for _how in flood endless; do
        set -- $_k; rm -rf "$W/v2"; vdlu_tree "$W/v2" 2; head -c $1 /dev/zero | tr '\0' y > "$W/v2/0.bin"
        dl_phone; [ $2 = raw ] || dl_gz 0.bin || return 1
        echo $_how > "$W/how"; wb_run run
        grep -qs "$(dl_sha 0.bin)" "$W/asked" || { fail "$_k: 0.bin was not asked for: $(tail -n 2 "$W/run.out")"; return 1; }
        dl_within 10 '[ "$(wc -l < "$W/sent")" -eq "$(wc -l < "$W/asked")" ]' || { fail "$_k, $_how: a transfer goes on after the run"; _r=1; continue; }
        _most=$(sed -n "s/^$(dl_sha 0.bin)[.gz]* //p" "$W/sent" | sort -n | tail -n 1)
        [ "$_most" -le $(($1 + 1048576)) ] || { fail "signed size $1, $2, $_how: $TOOL took $_most bytes, $(grep -c "^$(dl_sha 0.bin)" "$W/sent") times"; _r=1; }
        expect_eq "$(wb_state)" ERROR && [ ! -e "$MD/0.bin" ] || { fail "$_k, $_how: not refused"; _r=1; }
    done; done
    return $_r
}
# the size that the manifest signs for a file limits its download, also when that is 0 (0 is "no limit" for curl:
# https://github.com/curl/curl/blob/curl-8_11_1/docs/cmdline-opts/max-filesize.md)
t_vdlu_download_bound_by_signed_size() { dl_bound curl; }
# the way without curl has the same limit
t_vdlu_download_bound_by_signed_size_wget() { dl_bound wget; }

# dl_loads <curl|wget>: the feed vdlu-pack makes of an empty file, tiny ones, some on both sides of its limits for packing,
# and random ones; then files whose packed form is larger than they are: an empty one, one byte, random ones.
dl_loads() {
    dl_server "$1" || return $?
    rm -rf "$W/v2"; vdlu_tree "$W/v2" 2; : > "$W/v2/empty"; printf x > "$W/v2/one"
    for _n in 4095 4096 65536 200000; do head -c $_n /dev/urandom > "$W/v2/random.$_n"; head -c $_n /dev/zero > "$W/v2/zero.$_n"; done
    { head -c 8800 /dev/urandom; head -c 1200 /dev/zero; } > "$W/v2/just"; { head -c 9200 /dev/urandom; head -c 800 /dev/zero; } > "$W/v2/not"
    dl_phone; rm -rf "$W/feed"; python3 "$REPO/.forgejo/vdlu/vdlu-pack" "$W/v2" "$W/feed" vddropbear 2 2>/dev/null || { fail "setup: vdlu-pack"; return 1; }
    sed -i "s|\"key_id\":\"\"|\"key_id\":\"test-2026\"|; s|\"sig\":\"\"|\"sig\":\"$VSIG\"|" "$W/feed/manifest.json"
    [ -e "$W/feed/blobs/$(dl_sha just).gz" ] && [ -e "$W/feed/blobs/$(dl_sha not)" ] || { fail "setup: not on both sides of the limit"; return 1; }
    dl_through "a feed of vdlu-pack" || return 1
    dl_phone; for _f in empty one random.4095 random.200000; do
        dl_gz $_f || return 1
        [ "$(wc -c < "$W/feed/blobs/$(dl_sha $_f).gz")" -gt "$(wc -c < "$W/v2/$_f")" ] || { fail "setup: $_f is not larger packed"; return 1; }
    done
    dl_through "files that are larger packed"
}
# Stays: every feed vdlu-pack can make is loaded, and so is a file that is a little larger packed than it is
t_vdlu_every_feed_still_loads() { dl_loads curl; }
t_vdlu_every_feed_still_loads_wget() { dl_loads wget; }
# Stays: a packed file that unpacks to more than its signed size is refused, though the packed one is small and its
# content has the signed sha256; with the right size it is taken
t_vdlu_unpacked_size_still_checked() {
    dl_big 50000; dl_phone; dl_gz b.bin || return 1; sed -i "s|^source=.*|source=file://$W/feed|" "$VD/config"
    cp "$W/feed/manifest.json" "$W/right.json"; sed -i 's|"size":50000|"size":1000|' "$W/feed/manifest.json"
    ! cmp -s "$W/right.json" "$W/feed/manifest.json" || { fail "setup: the size is not changed"; return 1; }
    wb_run run; expect_eq "$(wb_state)" ERROR && expect_has "$(cat "$VD/journal.json")" '"error":"fetch failed: b.bin"' || return 1
    [ ! -e "$MD/b.bin" ] && [ -z "$(ls "$VD/blobs" | grep "$(dl_sha b.bin)")" ] || { fail "it was kept"; return 1; }
    cp "$W/right.json" "$W/feed/manifest.json"; dl_through "the right size"
}
# dl_manifest_limit <curl|wget>: a manifest of 2 MiB is loaded and gets as far as its signature (a wrong one here), one of a
# byte more does not, and of one of 8 MiB no more than its limit is taken
dl_manifest_limit() {
    dl_server "$1" || return $?; _r=0; rm -rf "$W/v2"; vdlu_tree "$W/v2" 2; dl_phone
    printf '#!/bin/sh\nexit 1\n' > "$MD/vdlu/ed25519-mini"; cp "$W/feed/manifest.json" "$W/m.json"; _z=$(wc -c < "$W/m.json")
    for _n in 2097152 2097153; do
        { cat "$W/m.json"; head -c $((_n - _z)) /dev/zero | tr '\0' ' '; } > "$W/feed/manifest.json"
        veng check > "$W/run.out" 2>&1; expect_has "$(cat "$W/run.out")" '{"ok":false,"error":"check_failed"}' || _r=1
        if [ $_n = 2097152 ]; then expect_has "$(cat "$W/run.out")" "manifest signature rejected"; else expect_has "$(cat "$W/run.out")" "manifest download failed"; fi || { fail "a manifest of $_n bytes"; _r=1; }
    done
    cp "$W/m.json" "$W/feed/manifest.json"
    for _how in flood endless; do
        rm "$W/sent" "$W/asked"; echo $_how > "$W/how.manifest"; veng check > "$W/run.out" 2>&1
        expect_has "$(cat "$W/run.out")" "manifest download failed" || _r=1
        dl_within 10 '[ -s "$W/sent" ]' || { fail "$_how: the transfer goes on after the check"; _r=1; continue; }
        _n=$(sed 's/.* //' "$W/sent"); [ "$_n" -le 3145728 ] || { fail "$_how: $_n bytes of a manifest were taken"; _r=1; }
    done
    return $_r
}
# Stays: the manifest keeps its own limit
t_vdlu_manifest_limit_stays() { dl_manifest_limit curl; }
t_vdlu_manifest_limit_stays_wget() { dl_manifest_limit wget; }

# dl_cancel <run|resume|boot> <drip|still>: Cancel while b.bin is being sent. Within 10 seconds (a few, and a loaded machine)
# the run ends as with a cancel between two files, no process of it is left, and the next run finishes the update.
dl_cancel() {
    _when="$TOOL, $1, $2"; dl_phone; printf '%s\n' boot_retry_interval=5 boot_retry_minutes=1440 >> "$VD/config"
    if [ $1 = resume ]; then echo "apply_busy_file=$W/busy" >> "$VD/config"; : > "$W/busy"; echo good > "$W/how"; wb_run run; rm "$W/busy"
        expect_eq "$(wb_state)" DEFERRED || return 1; rm "$VD/blobs/$(dl_sha b.bin)" "$W/asked"; fi
    dl_in_big $1 $2 || return 1
    [ ! -e "$W/rc" ] || { fail "setup: $_when: it is over already: $(tail -n 2 "$W/run.out")"; return 1; }
    veng cancel > /dev/null 2>&1
    if ! dl_within 10 '[ -e "$W/rc" ]'; then
        veng run > "$W/second" 2>&1; _c=$?
        fail "$_when: 10 s after Cancel it still loads b.bin (journal: $(wb_state)), another run: exit $_c, $(tail -n 1 "$W/second")"; dl_kill; return 1
    fi
    if [ $1 = resume ]; then expect_eq "$(cat "$W/rc")" 0 && expect_has "$(cat "$VD/journal.json")" '"cancelled":true,"error":null,' && [ ! -e "$VD/lock.d" ] || { fail "$_when"; return 1; }
    else dl_cancelled "$_when" || return 1; fi
    dl_within 10 '[ -z "$(dl_left)" ]' || { fail "$_when: still there after the run: $(dl_left | tr '\n' ' ')"; dl_kill; return 1; }
    dl_through "$_when"
}
dl_cancel_one() { dl_server "$DL_TOOL" && dl_big && dl_cancel ${1%_*} ${1#*_}; }
# Cancel ends a download that drips or stands still, whoever began it. The kinds run at the same time
t_vdlu_cancel_ends_download() { dl_tools curl || return 77; DL_TOOL=curl; upd_each dl_cancel_one run_drip run_still resume_drip boot_drip; }
t_vdlu_cancel_ends_download_wget() { dl_tools wget || return 77; DL_TOOL=wget; upd_each dl_cancel_one run_drip run_still; }
# an update waits for the reboot and a newer version is being loaded in its place: Cancel ends that download too, and
# the waiting one is still whole: the boot installs it, though the feed is gone
t_vdlu_cancel_ends_download_of_newer() {
    dl_server curl || return $?
    rm -rf "$W/v2"; vdlu_tree "$W/v2" 2; echo "allow a b c 2" > "$W/v2/sepolicy.rule"; dl_phone
    wb_run run; expect_eq "$(wb_state)" PENDING_REBOOT || { fail "setup: $(tail -n 2 "$W/run.out")"; return 1; }
    mv "$W/v2" "$W/waiting"; dl_big; echo "a 3" > "$W/v2/a.txt"; sed -i 's/=2$/=3/' "$W/v2/module.prop"; rm -rf "$W/feed"; vfeed "$W/v2" "$W/feed" 3
    dl_in_big run drip || return 1; veng cancel > /dev/null 2>&1
    dl_within 10 '[ -e "$W/rc" ]' || { fail "10 s after Cancel it still loads b.bin"; dl_kill; return 1; }
    [ ! -e "$VD/lock.d" ] || { fail "the lock is still there"; return 1; }
    dl_within 10 '[ -z "$(dl_left)" ]' || { fail "still there after the run: $(dl_left | tr '\n' ' ')"; return 1; }
    rm -rf "$W/feed"; wb_run boot
    expect_eq "$(wb_state) $(cat "$MD/a.txt") $(cat "$MD/sepolicy.rule" 2>/dev/null)" "DONE a 2 allow a b c 2" || fail "the boot: $(tail -n 2 "$W/run.out")"
}
# Stays: what a cancel between two files does. dl_cancelled asks for the same after one in the middle of a file
t_vdlu_cancel_between_files() {
    dl_wifi; dl_big; dl_phone; sed -i "s|^source=.*|source=file://$W/feed|" "$VD/config"
    printf '#!/bin/sh\n"%s" "$@" || exit 1\nfor d; do :; done\n[ "$d" != "%s" ] || : > "%s/cancel"\n' "$(command -v mv)" "$VD/blobs/$(dl_sha a.txt)" "$VD" > "$W/mv.new"
    chmod 755 "$W/mv.new"; mv "$W/mv.new" "$STUB/mv"; veng run > "$W/run.out" 2>&1; echo $? > "$W/rc"; rm "$STUB/mv"
    dl_cancelled "between two files" && dl_through "between two files"
}
# Stays: Cancel while the manifest is being loaded: nothing is installed, the journal says cancelled, the lock is free
t_vdlu_cancel_while_manifest_loads() {
    dl_server curl || return $?; dl_big 300; dl_phone; [ "$(wc -c < "$W/feed/manifest.json")" -ge 1000 ] || { fail "setup: a small manifest"; return 1; }
    echo slow > "$W/how.manifest"; dl_begin run
    dl_within 20 '[ -s "$W/asked" ]' || { fail "setup: no request"; return 1; }
    [ "$(wb_state)" = DIFFING ] || [ -z "$(wb_state)" ] || { fail "setup: $(wb_state)"; return 1; }
    veng cancel > /dev/null 2>&1; dl_within 40 '[ -e "$W/rc" ]' || { fail "it does not end"; return 1; }
    expect_eq "$(cat "$W/rc") $(cat "$MD/a.txt")" "0 a 1" && expect_has "$(cat "$VD/journal.json")" '"cancelled":true,"error":null,' || return 1
    [ ! -e "$VD/lock.d" ] && [ ! -e "$VD/cancel" ] || { fail "the lock or the request is still there"; return 1; }
    rm "$W/how.manifest"; dl_through "after it"
}
# dl_killed <TERM|KILL>: the updater alone gets that signal while b.bin is being written. Within 10 seconds nothing of it runs
# any more (a download that goes on would write into the files of the next run), and the next run finishes the update.
dl_killed() {
    dl_server "$DL_TOOL" && dl_big 3000000 || return 1; dl_phone; dl_in_big run pour || return 1
    dl_within 20 '[ "$(dl_part)" -gt 0 ]' || { fail "setup: nothing is written"; return 1; }
    kill -$1 "$(cat "$VD/lock.d/pid")"
    if ! dl_within 10 '[ -z "$(dl_left)" ]'; then
        _z=$(dl_part); dl_within 5 '[ "$(dl_part)" -gt "$_z" ]' && _z="its file still grows" || _z="its file does not grow"
        fail "$TOOL, $1: 10 s later there is still $(dl_left | sed 's/.*://' | tr '\n' ' '), $_z"; return 1
    fi
    [ $1 = KILL ] || [ ! -e "$VD/lock.d" ] || { fail "$TOOL, $1: the lock is still there"; return 1; }
    dl_through "$TOOL, $1"
}
dl_part() { cat "$VD/blobs/"*.part 2>/dev/null | wc -c; }
# an update killed in the middle of a file leaves no process behind that goes on writing
t_vdlu_killed_download_leaves_nothing() { dl_tools curl || return 77; DL_TOOL=curl; upd_each dl_killed TERM KILL; }
t_vdlu_killed_download_leaves_nothing_wget() { dl_tools wget || return 77; DL_TOOL=wget; upd_each dl_killed TERM KILL; }
# Stays: a cancel left by a run that was killed ends neither the boot run after it nor the one the page starts (its command
# removes the request first, t_vdlu_webui_late_cancel_removed), not even while they load a file
t_vdlu_old_cancel_spares_new_download() { dl_tools curl || return 77; upd_each dl_old_cancel boot run; }
dl_old_cancel() {
    dl_server curl && dl_big || return 1; dl_phone; dl_in_big run drip || return 1
    kill -9 "$(cat "$VD/lock.d/pid")"; dl_kill; dl_within 10 '[ -e "$W/rc" ]' || { fail "setup: it is not dead"; return 1; }
    veng cancel > /dev/null 2>&1; [ -e "$VD/cancel" ] && [ -d "$VD/lock.d" ] || { fail "setup: no request, or no lock left"; return 1; }
    # a smaller b.bin, so that it is through soon: the update begun with the other one is dropped
    dl_big 1200; rm -rf "$W/feed" "$VD/target.json" "$VD/target.bak" "$VD/plan.tsv"; vfeed "$W/v2" "$W/feed" 2; echo slow > "$W/how"
    [ $1 = boot ] || rm -f "$VD/cancel"
    wb_run $1; expect_eq "$(wb_state) $(cat "$MD/a.txt")" "DONE a 2" && cmp -s "$MD/b.bin" "$W/v2/b.bin" || { fail "$1: $(tail -n 2 "$W/run.out")"; return 1; }
}
# dl_slow <curl|wget>: 1200 bytes at 100 bytes a second are loaded at the first try. And curl is not told to give up what is
# only slow: for a file no --max-time, no --speed-limit above 1, no --speed-time below 60, which 12 seconds cannot show.
dl_slow() {
    dl_server "$1" || return $?; dl_big 1200; dl_phone; echo slow > "$W/how"; : > "$W/wrong"
    if [ "$1" = curl ]; then
        cat > "$STUB/curl.new" <<EOF
#!/bin/sh
q=; for a; do
    case "\$q" in -m|--max-time) t=\$a ;; -Y|--speed-limit) [ "\$a" -le 1 ] || t="\$q \$a" ;; -y|--speed-time) [ "\$a" -ge 60 ] || t="\$q \$a" ;; esac
    q=\$a; case "\$a" in */blobs/*) u=\$a ;; esac
done
[ -z "\$u" ] || [ -z "\$t" ] || echo "\$t" >> "$W/wrong"
exec "$(command -v curl)" "\$@"
EOF
        chmod 755 "$STUB/curl.new"; mv "$STUB/curl.new" "$STUB/curl"
    fi
    wb_run run; expect_eq "$(wb_state)" DONE && cmp -s "$MD/b.bin" "$W/v2/b.bin" || { fail "a slow file: $(tail -n 2 "$W/run.out")"; return 1; }
    expect_eq "$(grep -c "$(dl_sha b.bin)" "$W/asked")" 1 || { fail "b.bin was asked for more than once"; return 1; }
    [ ! -s "$W/wrong" ] || fail "curl gives up a slow file: $(sort -u "$W/wrong" | tr '\n' ' ')"
}
# Stays: a slow connection that works is not cut off
t_vdlu_slow_download_not_cut() { dl_slow curl; }
t_vdlu_slow_download_not_cut_wget() { dl_slow wget; }
# dl_answers <curl|wget> < rows "<exit code> <manifest|blobs> <error of check> <error in the journal>": a stand-in for the program ends so.
# The manifest is asked for once (exit 2), a file three times (exit 1); with the network back the next run finishes.
dl_answers() {
    _r=0; dl_wifi; [ $1 = curl ] || dl_no_curl; rm -rf "$W/v2"; vdlu_tree "$W/v2" 2
    cat > "$STUB/$1" <<EOF
#!/bin/sh
o= q= u=; for a; do case "\$q" in -o|-O) o=\$a ;; esac; q=\$a; case "\$a" in http://*) u=\$a ;; esac; done
echo "\$u" >> "$W/req"; c=0 k=none; [ ! -s "$W/bad" ] || read -r c k < "$W/bad"
case "\$u" in *"\$k"*) exit \$c ;; esac
f=$W/feed/\${u#http://feed.example.com/f/}
if [ "\$o" = - ]; then cat "\$f"; else cat "\$f" > "\$o"; fi
EOF
    chmod 755 "$STUB/$1"
    while read -r _c _k _check _err; do
        dl_phone; sed -i 's|^source=.*|source=http://feed.example.com/f|' "$VD/config"; echo "$_c $_k" > "$W/bad"
        [ $_k = blobs ] || expect_eq "$(veng check 2>/dev/null)" "{\"ok\":false,\"error\":\"$_check\"}" || { fail "$1 ends with $_c: check"; _r=1; }
        : > "$W/req"; veng run > "$W/run.out" 2>&1; _x=$?; _n=1 _e=2; [ $_k = manifest ] || _n=3 _e=1
        expect_eq "exit $_x, asked $(grep -c "$_k" "$W/req") times, $(wb_state)" "exit $_e, asked $_n times, ERROR" && expect_has "$(cat "$VD/journal.json")" "\"error\":\"$_err\"" || { fail "$1 ends with $_c, $_k"; _r=1; }
        [ ! -e "$VD/lock.d" ] || { fail "$1 ends with $_c, $_k: the lock is still there"; _r=1; }
        rm "$W/bad"; dl_through "$1 ended with $_c, $_k" || _r=1
    done
    return $_r
}
# Stays: how a download that fails is answered, and how often it is tried
t_vdlu_failed_download_answers() {
    dl_answers curl <<'EOF'
7 manifest offline offline
28 manifest offline offline
22 manifest check_failed manifest download failed
7 blobs - fetch failed: a.txt
18 blobs - fetch failed: a.txt
22 blobs - fetch failed: a.txt
EOF
}
# The same without curl (4 is "network failure", 8 "the server answered with an error": wget's manual, Exit Status). And a
# boot run whose file is lost with 4 waits and tries again
t_vdlu_failed_download_answers_wget() {
    dl_answers wget <<'EOF' || return 1
4 manifest offline offline
8 manifest check_failed manifest download failed
4 blobs - fetch failed: a.txt
8 blobs - fetch failed: a.txt
EOF
    dl_phone; sed -i 's|^source=.*|source=http://feed.example.com/f|' "$VD/config"; printf '%s\n' boot_retry_interval=5 boot_retry_minutes=1 >> "$VD/config"
    echo "4 blobs" > "$W/bad"; dl_begin boot; dl_within 20 '[ "$(wb_state)" = ERROR ] && [ ! -e "$VD/lock.d" ]' || { fail "boot: $(tail -n 2 "$W/run.out")"; return 1; }
    rm "$W/bad"; dl_within 30 '[ -e "$W/rc" ]' || { fail "boot: it does not end"; return 1; }
    expect_eq "$(cat "$W/rc") $(wb_state) $(cat "$MD/a.txt")" "0 DONE a 2" || fail "boot: $(tail -n 2 "$W/run.out")"
}

# How a download ended reaches the updater whole, also when its look at Cancel, once a second, falls into the middle of it. The
# updater runs with an echo that writes such a number and, more than a second later, the end of its line
t_vdlu_download_end_read_whole() {
    dl_server curl || return $?; dl_big 300; dl_phone; mv "$MD/vdlu/update.sh" "$W/engine"
    { echo 'echo() { case "$*" in 0) printf 0; sleep 1.3; printf "\n" ;; *) command echo "$@" ;; esac; }'; cat "$W/engine"; } > "$MD/vdlu/update.sh"
    dl_through "the end comes in two parts"
}

# The key_id of a manifest is shown before its signature is checked: "\n" and "\c" in it are shown as they are and make no
# line of their own, which the page could take for the answer. The updater runs with an echo that reads them, as mksh's does
t_vdlu_unsigned_key_id_no_answer() {
    vdlu_setup; vdlu_tree "$W/v2" 2; vfeed "$W/v2" "$W/feed" 2; _r=0; mv "$W/feed/manifest.json" "$W/m.json"; mv "$MD/vdlu/update.sh" "$W/engine"
    { echo 'echo() { command printf "%b\n" "$*"; }'; cat "$W/engine"; } > "$MD/vdlu/update.sh"
    for _end in '' '\c'; do
        _id='x\n{\0042update\0042:false,\0042from\0042:9,\0042to\0042:9}\n'$_end
        ID=$_id awk '{ i = index($0, "\"key_id\":\"test-2026\""); print substr($0, 1, i + 9) ENVIRON["ID"] substr($0, i + 19) }' "$W/m.json" > "$W/feed/manifest.json"
        out=$(veng check 2>&1)
        expect_has "$out" "VDLU: manifest key_id '$_id' not in allowed" || _r=1
        expect_eq "$(printf '%s\n' "$out" | grep '^{')" '{"ok":false,"error":"check_failed"}' || _r=1
    done
    return $_r
}

CASES="t_args_default t_args_binds t_config_normalise t_config_fallback_logged t_config_ident_fallback_logged t_config_bfu_store
t_webui_config_roundtrip t_webui_ident_refused t_webui_config_rejects_empty t_webui_port_range t_webui_number_refused t_webui_number_saved t_webui_keys t_webui_del_key_no_such_key t_webui_del_key_stale t_webui_page_del_key_stale t_webui_add_key_commented t_webui_keys_indented t_webui_add_key_inside_options_line t_webui_add_key_options t_webui_add_key_blob_checked t_webui_passwords t_webui_unterminated_last_line t_webui_args_quoted t_webui_page_errors t_webui_scale_slider_live t_webui_scale_ids_kept t_webui_about_updater_text t_webui_write_failure t_bfu_toggle_moves_secrets t_bfu_move_failure_reported t_bfu_rename_failure_reported t_bfu_move_odd_names t_bfu_switch_nothing_to_move t_bfu_stale_temp_ignored t_webui_status t_webui_status_listen t_webui_status_last_log t_webui_verbs_exit_zero t_doc_pw_recipe_matches_page t_webui_page_pw_too_long t_webui_page_pw_lengths t_webui_page_pw_hints t_webui_page_pw_not_leaked t_webui_page_pw_failed_then_twice t_webui_page_number_refused t_webui_page_number_typo t_webui_page_number_saved t_webui_page_port_checked t_webui_page_hand_edited_number t_webui_page_save_failed_then_twice
t_action_start t_action_hostkey_fp t_authkeys_mode_reasserted t_empty_hostkey_regenerated t_hostkey_keygen_error_logged t_log_rotated t_start_without_log_quiet t_extra_env_no_glob t_extra_env_bad_name_skipped t_extra_env_dropbear_name_skipped t_extra_env_dropbear_name_stale t_extra_env_dropped_not_inherited t_extra_env_changed_then_dropped t_extra_env_config_name t_extra_env_multiline_value t_extra_env_path_launcher t_extra_env_path_record t_extra_env_path_record_held t_ident_not_inherited t_action_restart_single_instance t_action_running_reported t_webui_lifecycle_verbs t_restart_keeps_sessions t_orphaned_session_not_listener t_overlapping_starts t_overlap_drop_race t_start_lock_holder t_start_lock_ln_race t_start_lock_unwritable t_stale_pidfile t_slow_start_reported t_freezer_escape t_freezer_escape_not_writable t_freezer_escape_uid_layout t_disabled_not_started t_action_failed_shows_log t_disable_stops_running t_log_without_state_dir t_service_afu_bfu t_service_afu_giveup_logged
t_service_disabled t_customize t_uninstall t_sha256_gate t_gen_sha256_failure t_build_zip_sha256 t_build_per_abi_provenance_checked t_build_zip_reproducible t_build_zip_vdlu_shipped t_customize_vdlu_migrates t_vdlu_engine_applies_feed t_vdlu_engine_signed_feed t_vdlu_sig_cut_injection t_vdlu_ca_bundle_replaced t_vdlu_lock_fresh_not_stolen t_vdlu_diff_failure_journal t_vdlu_pruned_target_recovers t_vdlu_fetched_target_applies_offline t_vdlu_stale_cancel_cleared t_vdlu_lost_plan_not_done t_vdlu_lost_plan_after_version t_vdlu_term_ends_run t_vdlu_engine_refuses_bad_feeds t_vdlu_webui_config_safe t_vdlu_webui_config_replaced t_vdlu_webui_toast_info_cleared t_vdlu_webui_check_error_shown t_vdlu_webui_previous_journal_skipped t_vdlu_webui_late_cancel_removed t_vdlu_webui_checks_share_answer t_vdlu_webui_language_switch t_vdlu_webui_boot_text t_vdlu_lock_from_earlier_boot t_vdlu_downgrade_without_current t_vdlu_lock_takeover_single_winner t_vdlu_lock_take_leftover_cleared t_vdlu_lock_age_without_find_mmin t_vdlu_blobs_cleared_when_done t_vdlu_failed_swap_restaged t_vdlu_failed_swap_restaged_offline t_vdlu_engine_https_bundled_curl t_vdlu_webui_no_tools_download t_build_fetch_partial t_build_fetch_pinned t_build_openssh_tag t_build_openssh_patch_checked t_release_cleanup_keeps_published t_release_end_to_end t_release_publish_reply_lost t_release_failure_after_publish t_release_update_push_race t_release_version_code_above_published t_release_floor_from_main_tip t_release_floor_from_published_release t_release_vdlu_key_required t_release_vdlu_verify_build_user t_release_children_no_token t_release_children_no_odd_env_name t_release_desc_read_whole t_release_prop_many_lines t_vdlu_release_feed_updates_device t_build_kills_build_user t_build_upstream_branch_missing t_build_upstream_unmerged_stops t_build_out_desc_link t_build_out_upstream_desc_link t_build_out_dir_link t_workflow_builds_dispatched_commit t_ci_validate_json t_ci_workflow_lint_failure t_ci_zip_smoke_failure t_preflight_docnav_count t_preflight_fork_baseline t_preflight_fork_drift_named t_preflight_fork_curl t_preflight_release_pat t_repack_baseline_modes t_version_bump_atomic t_version_scheme_codes t_gen_update_json_checks t_wiki_sync_paths t_build_configure_no_utmp t_dropbear_android_shell t_build_rsync_host_probes_pinned t_build_configure_no_wtmp_lastlog t_vdlu_swap_interrupted_finishes t_vdlu_plan_save_interrupted t_vdlu_swap_backup_failure_kept t_config_crlf_boot t_config_crlf_restart t_config_crlf_values t_config_crlf_rollback t_config_rollback t_config_lf_forms t_config_open_quote t_config_full_disk t_config_read_is_current t_webui_login_shell_refused t_webui_page_login_shell_refused t_login_shell_unusable t_login_shell_unusable_starts t_webui_login_shell_saved t_login_shell_used t_login_shell_locked_storage t_action_magisk_tools t_action_absolute_paths t_action_magisk_running t_extra_env_session_names_logged t_extra_env_session_names_doc t_extra_env_session_names_handed t_extra_env_near_names t_vdlu_net_wifi_only_vpn_over_mobile t_vdlu_net_mobile_only_vpn_over_mobile t_vdlu_net_unisoc_is_mobile t_vdlu_net_unknown_below_vpn_waits t_vdlu_net_any_loads_everywhere t_vdlu_net_wifi_kinds t_vdlu_net_mobile_kinds t_vdlu_net_no_route t_vdlu_net_old_or_no_ip t_vdlu_net_check_and_file_source_free t_gate_damaged_file_refused t_gate_damaged_header_refused t_gate_damaged_release_refused t_gate_full_disk_refused t_gate_good_zip_all_managers t_gate_one_abi_zip t_gate_no_sha256sum_check t_gate_spaces_and_self_tests t_vdlu_feed_updates_published_release
t_config_crlf_blank_before_end t_config_lf_blanks_kept t_config_crlf_below_lf t_login_shell_folder_gone t_login_shell_read_no_log t_login_shell_locked_any_app t_action_magisk_blank_home t_action_other_relative_call t_action_path_as_called t_extra_env_name_inside_value t_gate_damaged_baseline_header_refused t_build_zip_any_file_order t_gate_busybox_options t_webui_page_number_edges t_webui_page_language_with_typo t_vdlu_net_unknown_names t_vdlu_net_ipv6_only_below_vpn
t_listen_wildcard_covers_address t_boot_retry_binds_missing t_no_awk_listener t_vdlu_no_awk t_webui_page_add_key_options
t_remote_forward_not_listener t_lost_pidfile_finds_listener
t_full_disk_last_line_kept t_full_disk_key_not_cut t_full_disk_change_refused t_full_disk_only_one_removed t_change_fills_the_disk t_change_keeps_other_lines
t_change_waits_and_reads_again t_two_changes_same_moment t_change_beside_store_switch t_two_saves_same_moment t_two_adds_same_moment t_reads_never_wait
t_change_gives_lock_back t_change_with_dead_lock t_change_beside_start t_port_leading_zero_boot t_port_leading_zero_addresses t_port_edges_as_before
t_vdlu_way_back_cut_copy t_vdlu_swap_back_cut_copy t_vdlu_way_back_from_cut_save t_vdlu_way_back_full_disk
t_vdlu_way_back_power_any_step t_vdlu_way_back_as_saved t_vdlu_way_back_label t_vdlu_swap_damaged_full_disk t_vdlu_way_back_and_cancel
t_webui_page_save_keeps_hand_edit t_webui_page_save_untouched_form t_webui_page_save_after_repaint t_webui_page_save_pair_hand_edit t_webui_page_save_one_refused t_webui_page_bfu_moves_secrets t_webui_page_save_never_read t_webui_page_typed_kept t_webui_page_save_rolled_back t_webui_page_multiline_kept t_webui_page_multiline_setting_lines t_webui_config_all_keys t_webui_page_special_characters t_webui_page_pasted_lines t_webui_page_percent_listen t_webui_page_percent_log t_webui_page_percent_save t_webui_page_percent_updater_source t_webui_page_percent_plain t_webui_page_percent_lists t_webui_page_listen_missing t_webui_status_root_shell t_webui_page_texts_in_every_language
t_release_fetch_failed_once t_release_fetch_failed_after_push_refused t_release_push_refused_to_the_limit t_release_fetch_never_works t_release_read_failed_once t_release_publish_reply_lost_read_failed t_release_good_release_not_condemned t_release_tag_really_wrong t_release_writes_sent_once t_release_late_answers t_release_dead_forge_ends_in_time t_release_notes_edited t_release_notes_two_numbers t_release_notes_no_number t_release_notes_same_number t_release_notes_number_limits t_release_file_to_folder_stops t_release_folder_to_file_stops t_release_deleted_path_other_kind_stops t_release_alike_names_go_out t_release_delete_list_kept
t_change_unreadable_list t_change_comment_not_ascii t_change_no_copy_outside_store t_full_disk_store_of_pages t_change_ended_while_waiting t_change_waits_long t_no_lock_before_input
t_port_leading_zero_octal_address t_port_leading_zero_running_server
t_vdlu_way_back_one_does_not_fit t_vdlu_way_back_full_disk_and_power t_vdlu_swap_back_as_saved t_vdlu_way_back_version_not_read t_vdlu_way_back_settled_cut_off t_vdlu_target_restored_cut t_vdlu_copy_from_live_cut
t_webui_page_save_waits_hand_edit t_webui_page_save_typing_and_broken_file t_webui_page_save_untouched_bad_number t_webui_page_save_lockout_hand_edit t_webui_page_lockout_not_by_system t_webui_page_save_no_last_line_end t_webui_page_save_bytes_kept t_webui_page_session_status t_webui_page_silent_failure t_webui_page_percent_error_output
t_release_fetch_failed_in_a_row t_release_publish_reply_lost_late_read t_release_tag_wrong_says_delete t_release_notes_number_in_a_sentence
t_vdlu_no_cut_copy_left t_vdlu_no_cut_text_left t_vdlu_ca_bundle_full_disk t_vdlu_way_back_room_of_cut_save t_vdlu_way_back_frees_first
t_webui_save_untouched_unusable t_webui_save_pair_judged
t_vdlu_page_cancel_in_download t_vdlu_page_cancel_in_apply t_vdlu_page_cancel_without_items t_vdlu_page_progress_numbers t_vdlu_page_resume_after_cancel
t_vdlu_page_killed_check_hangs t_vdlu_page_killed_check_killed t_vdlu_page_ended_same_moment t_vdlu_page_killed_any_state t_vdlu_page_slow_run_not_dead t_vdlu_page_gone_pid_lives_again t_vdlu_page_new_run_not_touched
t_vdlu_page_boot_switch_words t_vdlu_page_boot_switch_blanks_twice t_vdlu_page_boot_switch_failed_save t_vdlu_page_boot_switch_values t_vdlu_page_boot_switch_tap t_vdlu_page_open_switch
t_status_listen_without_unbound t_action_listen_without_unbound t_listen_back_but_not_bound t_listen_text_all_families_off t_listen_text_loopback_families_off
t_listen_text_all_bound t_listen_text_all_one_family t_listen_unjudged_named t_listen_proc_net_unreadable t_listen_text_stopped t_listen_bound_again t_action_listen_edited_since t_status_listen_quiet
t_session_env_not_handed_on t_session_env_dropped_wish t_session_env_name_inside_value t_session_env_wish_reaches t_session_env_others_stay t_session_restart_answers
t_vdlu_mode_only_change_delivered t_vdlu_mode_with_file_for_reboot t_vdlu_mode_power_any_step t_vdlu_mode_after_second_try t_vdlu_mode_differs_up_to_date t_vdlu_mode_no_process_per_file t_vdlu_mode_numbers t_vdlu_mode_old_until_through t_vdlu_mode_left_alone t_vdlu_mode_refused_or_too_open
t_release_address_late_says_on_main t_release_push_reply_lost_says_on_main t_release_push_unknown_says_so t_release_push_refused_says_old t_release_finding_out_only_reads t_release_other_ends_say_as_before
t_vdlu_page_cancelled_bar_and_language t_vdlu_page_ended_for_reboot_same_moment t_vdlu_page_journal_gone_check_hangs t_vdlu_page_new_verdict_stays t_vdlu_page_boot_switch_failed_after_saved t_vdlu_page_boot_switch_line_end_dropped t_vdlu_page_config_line_ends_cleaned
t_action_missing_edited_since t_status_listen_no_loopback_made_up t_status_listen_same_address_other_port t_listen_all_proc_net_unreadable t_listen_text_family_off_values t_session_env_name_without_value t_session_env_no_ssh_session
t_vdlu_mode_behind_linked_folder t_vdlu_mode_class_soft t_vdlu_mode_target_lost t_release_never_pushed_says_old
t_vdlu_page_slow_check_waited t_vdlu_page_dead_check_ends t_vdlu_page_retry_slow_check t_vdlu_page_retry_hung_check t_vdlu_page_killed_slow_phone t_vdlu_page_ended_slow_phone t_vdlu_page_check_slow_to_lock t_vdlu_page_cancel_while_reason_asked t_vdlu_page_wait_ends_without_bridge t_vdlu_page_one_command_per_poll t_vdlu_page_boot_switch_after_other_save
t_vdlu_page_boot_switch_other_save_failed t_vdlu_page_boot_switch_tap_beside_save t_vdlu_page_boot_switch_tap_beside_read t_vdlu_page_boot_switch_old_updater t_vdlu_page_boot_switch_old_updater_same t_vdlu_page_boot_switch_old_updater_after_save
t_ce_ready_by_folder t_ce_ready_not_before_unlock t_ce_ready_cannot_tell t_ce_ready_never_by_name t_ce_ready_nothing_kept t_boot_open_without_property t_boot_opens_later_without_property t_ce_locked_nothing_tried t_action_storage_locked t_ce_all_say_open_by_property t_ce_all_say_locked t_ce_all_say_open_by_folder t_ce_one_way_of_asking t_ce_move_without_property t_ce_leftovers_without_property t_action_leaves_started_server t_restart_beside_a_start t_action_after_failed_start t_action_after_server_died t_listen_args_text t_listen_start_text t_listen_missing_text t_listen_summary_text t_action_listen_text
t_webui_page_lists_after_save t_webui_page_lists_after_save_unread_config t_webui_page_lists_after_restart t_webui_page_lists_after_failed_start t_webui_page_lists_unread_after_save t_webui_page_lists_unread_after_restart t_webui_page_lists_typed_kept t_webui_page_lists_late_answer t_webui_page_lists_late_failure t_webui_page_key_pasted_meanwhile t_webui_page_key_box_after_answer t_webui_page_pw_typed_meanwhile t_webui_page_pw_emptied t_vdlu_page_closed_stays_closed t_vdlu_page_closed_update_now t_vdlu_page_closed_end_update_now t_vdlu_page_opened_in_run t_vdlu_page_opened_ended_same_moment t_vdlu_page_opened_before_first_word t_vdlu_page_opened_over_pending t_vdlu_page_opened_without_run t_vdlu_page_opened_idle_boot_diffing t_vdlu_page_update_now_beside_idle_boot t_vdlu_page_cancel_beside_idle_boot t_vdlu_page_update_now_takes_cancel_back t_vdlu_page_cancel_again_after_update_now t_vdlu_page_cancel_beside_retrying_boot t_vdlu_page_opened_lost_read t_vdlu_page_opened_idle_boot
t_tools_are_copies t_tools_new_version t_tools_replaced_whole t_tools_step_fails t_tools_full_disk t_tools_start_on_full_disk t_tools_folder_modes t_tools_other_modes_kept t_uninstall_tools t_dropbear_tools_patch
t_dropdown_long_scale_over t_dropdown_long_scale_under t_dropdown_short_or_high_window t_dropdown_little_room t_dropdown_at_the_side t_dropdown_full_size_as_before t_vdlu_page_language_typed_text t_vdlu_page_language_typed_save_failed t_vdlu_page_language_number t_vdlu_page_language_values_being_saved t_vdlu_page_language_switch_save_failed t_vdlu_page_language_switch_being_saved t_vdlu_page_language_switch_failed_no_read
t_vdlu_damaged_download_fetched_again t_vdlu_damaged_download_waits_for_network t_vdlu_unchanged_file_survives_way_back t_vdlu_way_back_keeps_recorded t_vdlu_way_back_new_files_gone t_vdlu_copies_of_earlier_update_dropped t_vdlu_resumed_update_keeps_copies t_vdlu_flash_update_before_reboot t_vdlu_flash_over_half_update t_vdlu_flash_waiting_for_reboot t_vdlu_flash_mark_every_verb t_vdlu_flash_clean_up_power_any_step t_vdlu_flash_without_baseline t_vdlu_flash_over_old_engines t_vdlu_row_not_written_goes_back t_vdlu_way_back_clears_scratch t_vdlu_full_disk_begun_update_kept t_vdlu_boot_waits_for_begun_update t_vdlu_boot_waits_lost_transfer t_vdlu_boot_old_mark_option_off t_vdlu_boot_waits_for_certificates t_vdlu_boot_waits_not_for t_vdlu_page_answers_as_before t_vdlu_boot_wait_is_quiet t_vdlu_boot_wait_user_decides t_vdlu_boot_wait_flash_option_off t_vdlu_boot_wait_goes_on t_vdlu_boot_wait_reads_config_again t_vdlu_boot_wait_killed_in_second_look t_vdlu_boot_wait_budget t_vdlu_boot_wait_grows t_vdlu_boot_wait_at_most_15_minutes t_vdlu_boot_wait_cancel_between_requests t_vdlu_flash_waits_updater_waits t_vdlu_page_flash_waits t_vdlu_newer_feed_no_room_keeps_waiting t_vdlu_check_counts_damaged_download t_preflight_fork_bin_missing
t_listen_no_address_skipped t_listen_no_address_logged t_listen_no_address_left t_listen_no_address_still_open t_listen_entries_as_before t_webui_no_address_refused t_webui_no_address_untouched
t_webui_page_no_address_refused t_action_no_address_not_listed t_secrets_not_in_arguments t_secrets_not_in_arguments_sh t_webui_page_secrets_not_in_arguments t_webui_page_key_line_not_in_arguments
t_same_bytes_in_every_shell t_printf_in_every_shell t_broken_config_bfu_off_moves t_broken_config_bfu_on_keeps_lists t_broken_config_move_fails t_broken_config_both_or_none
t_bfu_off_by_hand_keeps_lists t_webui_page_links_leave_by_browser t_webui_page_links_inner_and_added t_webui_page_link_address_quoted t_webui_page_link_not_opened t_webui_page_links_no_other_way
t_webui_scripts_open_nothing t_webui_page_links_stay_links
t_set_pw_system_refused t_set_pw_names_like_system t_webui_page_offers_accounts t_system_line_listed_and_removed t_webui_page_system_line_removed t_system_line_taken_out t_system_line_at_the_edges t_no_system_line_not_written t_system_line_full_disk
t_system_line_read_only t_system_line_store_moves t_system_line_starts_same_moment t_set_pw_beside_start t_set_pw_beside_start_system_line t_docs_no_system_password t_docs_system_why t_changelog_system_password
t_vdlu_download_bound_by_signed_size t_vdlu_download_bound_by_signed_size_wget t_vdlu_every_feed_still_loads t_vdlu_every_feed_still_loads_wget t_vdlu_unpacked_size_still_checked t_vdlu_manifest_limit_stays t_vdlu_manifest_limit_stays_wget t_vdlu_cancel_ends_download t_vdlu_cancel_ends_download_wget t_vdlu_cancel_ends_download_of_newer t_vdlu_cancel_between_files t_vdlu_cancel_while_manifest_loads t_vdlu_killed_download_leaves_nothing t_vdlu_killed_download_leaves_nothing_wget t_vdlu_old_cancel_spares_new_download t_vdlu_slow_download_not_cut t_vdlu_slow_download_not_cut_wget t_vdlu_failed_download_answers t_vdlu_failed_download_answers_wget t_vdlu_unsigned_key_id_no_answer t_vdlu_download_end_read_whole
t_build_command_files_closed t_build_command_files_changed_stops t_build_command_files_odd_stops t_build_kill_empty_env t_build_survivor_stops t_build_kill_tried_again t_build_kill_never_ran_stops t_build_zombies_pass t_build_checks_in_order"

for c in $CASES; do run_case "$c"; done
echo "summary: pass=$PASS fail=$FAIL skip=$SKIP${FAILED:+ failed:$FAILED}"
[ "$FAIL" = 0 ]
