#!/usr/bin/env bash
# Generic KernelSU module release pipeline (this repo's own copy; it started from the copy other module repos share).
#
#   module-ci.sh build <workdir>    no forge token: check that upstream is merged, build the zip
#                                   (the build runs as an unprivileged user)
#   module-ci.sh release <workdir>  forge token: version + updateJson into the zip,
#                                   [signed VDLU feed + baseline] -> draft -> upload ->
#                                   download back and verify -> publish ->
#                                   commit update.json [+ the VDLU feed]
# The release step runs this script and the config as fetched from the dispatched
# commit, never the copies in the build workspace. A failure before publish
# deletes the draft once the forge confirms it is still one (a lost reply to the
# draft request is logged instead). A failure after the
# publish logs the recovery: the update.json to commit (nothing when main has it and only its public
# address is late), or, only when the published tag or zip was seen to be wrong, the release to delete.
# Upstream reaches main only by a reviewed merge made by hand: the build stops when upstream's
# branch holds a commit the dispatched commit does not contain, and the release builds and
# tags exactly the dispatched commit.
#
# Per-repo settings: .forgejo/module-ci.conf (sourced shell)
#   UPSTREAM_URL, UPSTREAM_BRANCH   upstream that must already be merged into main ("" = none)
#   ZIP_PREFIX                      release zip name prefix
#   VERSION_CODE_FLOOR              lowest versionCode allowed to release
#   VERSION_CODE_OFFSET             added to the built versionCode (default 0)
#   UPDATE_JSON_PATH                update.json path in main (default .forgejo/update.json)
#   SYNC_ROOT_PROP                  fork-owned module.prop in main kept at the released version
#   CHANGELOG_PATH                  changelog file in the tree ("" = none)
#   build()                         runs in the tree, leaves the module zip at "$OUT/module.zip"
#   prebuilt()                      instead of the upstream check + build: puts an upstream release zip at
#                                   "$OUT/module.zip" and a one-line source note in "$OUT/upstream-desc"
#   VDLU_FEED_PATH, VDLU_KEY_ID     VDLU feed dir in main ("" = none) and the key id that signs it:
#                                   the release packs the released zip's tree into a signed
#                                   manifest.json + blobs/ (key: env VDLU_SIGN_KEY, PEM), ships the
#                                   manifest as vdlu/baseline.json and commits the feed with update.json
#   release_files()                 optional, release step: writes extra fork-only files for the
#                                   update.json commit (in-app update feeds) and lists them in
#                                   RELEASE_FILES; sees VERSION VC TAG ZIP_NAME ZIP_URL ZIP_SHA ZIP_SIZE
#                                   BUILT_VERSION SRC_SHA BODY CHANGELOG_URL UPDATE_URL
set -euo pipefail
# git has no timeout of its own: a fetch/clone/push whose server stops sending fails after
# 60 s below 1 KiB/s instead of holding the runner until the job timeout (values set by the
# caller are kept)
export GIT_HTTP_LOW_SPEED_LIMIT="${GIT_HTTP_LOW_SPEED_LIMIT:-1024}" GIT_HTTP_LOW_SPEED_TIME="${GIT_HTTP_LOW_SPEED_TIME:-60}"

# bash hands environment entries whose names are no shell identifier (X-TOKEN=...) to every child
# and cannot unset them: release mode starts once more with those entries removed (names only, never
# values, in argv); MCI_ENV_CLEAN stops a second round
if [ "${1:-}" = release ] && [ -z "${MCI_ENV_CLEAN:-}" ]; then
    MCI_UNSET=()
    while IFS= read -r -d '' e; do
        [[ "${e%%=*}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || MCI_UNSET+=("--unset=${e%%=*}")
    done < "/proc/$$/environ"
    [ "${#MCI_UNSET[@]}" -eq 0 ] || exec env "${MCI_UNSET[@]}" MCI_ENV_CLEAN=1 "$BASH" "$0" "$@"
fi
MODE="${1:?mode}"; WORK="$(cd "${2:?workdir}" && pwd)"
: "${SERVER_URL:?}" "${REPOSITORY:?}" "${BASE_SHA:?}"
BUILD_UID=1000
OUT="$WORK/.ci-out"
export GIT_AUTHOR_NAME="Ivan Angelov" GIT_AUTHOR_EMAIL="ivangotoy@gmail.com"
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

log() { printf '==> %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
# the first value; the second sed reads to the end, so the first never dies of SIGPIPE (pipefail)
prop_get() { sed -n "s/^$1=//p" "$2" | sed -n 1p | tr -d '\r'; }
sha() { sha256sum "$1" | cut -d' ' -f1; }
sedq() { printf '%s' "$1" | sed 's/[\\|&]/\\&/g'; }  # text for the replacement of a s|...|...| command
jget() { python3 -I -c 'import json,sys;d=json.load(sys.stdin)
for k in sys.argv[1].split("."): d=d[int(k)] if k.isdigit() else d[k]
print(d)' "$1"; }
load_conf() {
    UPSTREAM_URL="" UPSTREAM_BRANCH="" ZIP_PREFIX="${REPOSITORY#*/}" VERSION_CODE_FLOOR=0 VERSION_CODE_OFFSET=0
    UPDATE_JSON_PATH=".forgejo/update.json" SYNC_ROOT_PROP="" CHANGELOG_PATH="" VDLU_FEED_PATH="" VDLU_KEY_ID=""
    . "$1"
}
# upstream's branch into FETCH_HEAD; a branch upstream no longer has (renamed or deleted) stops the
# run here, naming it, before anything is built or published
fetch_upstream() {
    git fetch -q "$UPSTREAM_URL" "$UPSTREAM_BRANCH" \
        || die "cannot fetch branch '$UPSTREAM_BRANCH' of $UPSTREAM_URL: set UPSTREAM_BRANCH in module-ci.conf to a branch upstream has"
}

if [ "$MODE" = build-user ]; then
    # unprivileged part of the build step
    cd "$WORK"; load_conf .forgejo/module-ci.conf
    if declare -F prebuilt >/dev/null; then prebuilt; else build; fi
    exit 0
fi

if [ "$MODE" = build ]; then
    # the job workspace (the cwd) also holds the release step's rel/ and downloaded module-ci.sh, written by
    # root after the build: its mode and owner tell whether the build user (uid $BUILD_UID) could plant links there
    log "job workspace $(pwd): $(stat -c '%a %U:%G' . 2>/dev/null || echo 'stat failed')"
    cd "$WORK"; load_conf .forgejo/module-ci.conf
    rm -rf "$OUT"; mkdir -p "$OUT"
    git checkout -q -B main "$BASE_SHA"
    printf '.ci-out/\n.ci-home/\n' >> .git/info/exclude
    DESC=""
    if ! declare -F prebuilt >/dev/null && [ -n "$UPSTREAM_URL" ]; then
        # upstream commits are third-party code that ships as root scripts and binaries: they reach
        # main only by a reviewed merge made by hand, never by this build
        fetch_upstream
        UP_SHA="$(git rev-parse FETCH_HEAD)"
        UP_NAME="${UPSTREAM_URL#https://github.com/}"; UP_NAME="${UP_NAME%.git}"
        git merge-base --is-ancestor "$UP_SHA" HEAD \
            || die "upstream $UP_NAME $UPSTREAM_BRANCH ${UP_SHA:0:12} is not merged into $BASE_SHA: review and merge it on main by hand, then dispatch again"
        log "upstream $UP_SHA already merged"
        DESC="$UP_NAME@$UPSTREAM_BRANCH ${UP_SHA:0:12}"
    fi
    mkdir -p "$WORK/.ci-home"
    chown -R "$BUILD_UID:$BUILD_UID" "$WORK" "$OUT"
    # The runner makes its command files with mode 0666 and hands what they hold (variables, PATH entries) to
    # the next step, which has the secrets: they are closed to the build user, and after him must be what they
    # were. FORGEJO_* names the same files (forgejo-runner 13.3.0, act/runner/step.go).
    CMD_FILES=() CMD_STATE=""
    cmd_state() { stat -c '%n %d:%i %a %u:%g' -- "${CMD_FILES[@]}" && sha256sum -- "${CMD_FILES[@]}"; }
    for v in GITHUB_ENV GITHUB_PATH GITHUB_OUTPUT GITHUB_STATE GITHUB_STEP_SUMMARY; do
        f="${!v:-}"
        if [ -z "$f" ]; then
            case "$v:${GITHUB_ACTIONS:-}:${FORGEJO_ACTIONS:-}:" in
                GITHUB_ENV*:true:*|GITHUB_PATH*:true:*) die "the runner names no $v: its command files cannot be closed to the build user" ;;
            esac
            continue
        fi
        [ -f "$f" ] && [ ! -L "$f" ] && [ -O "$f" ] || die "$v: $f is not a regular file of this user"
        d="$(dirname -- "$f")"
        [ -O "$d" ] && [ $((0$(stat -L -c %a -- "$d") & 022)) = 0 ] || die "$v: others can write in the folder of $f"
        chmod 0600 -- "$f"
        CMD_FILES+=("$f")
    done
    [ "${#CMD_FILES[@]}" = 0 ] || CMD_STATE="$(cmd_state)"
    log "building $BASE_SHA as uid $BUILD_UID"
    # The build user gets exactly the variables below. The signing secrets go by environment only,
    # never as argv (an `env -i NAME=value` argv is readable in /proc by other local users): take
    # the export off every other variable (not unset: the caller may export a name this script uses,
    # such as WORK, OUT or BUILD_UID), export these with the builtin, and let env(1) drop by name
    # whatever bash cannot un-export (names that are not identifiers, exported functions).
    (   keep=" PATH JAVA_HOME JAVA_HOME_21 JAVA_HOME_26 SIGN_KEYSTORE_B64 SIGN_KEY_ALIAS SIGN_STORE_PASSWORD SIGN_KEY_PASSWORD SERVER_URL REPOSITORY BASE_SHA GIT_HTTP_LOW_SPEED_LIMIT GIT_HTTP_LOW_SPEED_TIME "
        drop=()
        for v in $(compgen -e); do
            case "$keep" in *" $v "*) ;; *) export -n "$v" 2>/dev/null || drop+=(-u "$v") ;; esac
        done
        while IFS= read -r -d '' e; do
            [[ "${e%%=*}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || drop+=(-u "${e%%=*}")
        done < "/proc/$BASHPID/environ"
        export PATH GIT_HTTP_LOW_SPEED_LIMIT GIT_HTTP_LOW_SPEED_TIME HOME="$WORK/.ci-home" LANG=C.UTF-8 GRADLE_USER_HOME=/ci/gradle \
            JAVA_HOME="${JAVA_HOME:-}" JAVA_HOME_21="${JAVA_HOME_21:-}" JAVA_HOME_26="${JAVA_HOME_26:-}" \
            ANDROID_HOME=/opt/android-sdk ANDROID_SDK_ROOT=/opt/android-sdk \
            SIGN_KEYSTORE_B64="${SIGN_KEYSTORE_B64:-}" SIGN_KEY_ALIAS="${SIGN_KEY_ALIAS:-}" \
            SIGN_STORE_PASSWORD="${SIGN_STORE_PASSWORD:-}" SIGN_KEY_PASSWORD="${SIGN_KEY_PASSWORD:-}" \
            SERVER_URL="$SERVER_URL" REPOSITORY="$REPOSITORY" BASE_SHA="$BASE_SHA" OUT="$OUT"
        exec env ${drop[@]+"${drop[@]}"} setpriv --reuid="$BUILD_UID" --regid="$BUILD_UID" --clear-groups \
            bash "$WORK/.forgejo/module-ci.sh" build-user "$WORK"
    ) || build_rc=$?
    # nothing the build user started outlives the build, whether it failed or not. The kill runs as the build
    # user: his code can read its environment (so it gets none) and can end it first. So it is tried until
    # it ran to its end (not 126, 127 or ended by a signal) and /proc shows nothing of him that still runs:
    # a look alone can miss a process that forks all the time.
    build_left() {
        local s l lines state
        for s in /proc/[0-9]*/status; do
            # one read of the whole file; a process that is gone by now does not count
            mapfile -t lines 2>/dev/null < "$s" || continue
            state=""
            for l in "${lines[@]}"; do
                case "$l" in
                    State:*) state="${l#State:?}" ;;
                    Uid:*) [[ "$l" =~ [[:space:]]$BUILD_UID([[:space:]]|$) ]] || break ;;
                    # Z or X has ended (pid 1 of the job container collects no zombies), but a process whose
                    # first thread ended while others run shows Z too
                    Threads:*) [[ "$state" != [ZX]* ]] || [ "${l#Threads:?}" -gt 1 ] || break; return 0 ;;
                esac
            done
        done
        return 1
    }
    ended=""
    # With the "--": the kill of procps-ng 4.0.4 (Ubuntu) refuses "-9 -1"
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        kill_rc=0
        env -i PATH="$PATH" setpriv --reuid="$BUILD_UID" --regid="$BUILD_UID" --clear-groups kill -9 -- -1 || kill_rc=$?
        [ "$kill_rc" -ge 126 ] || build_left || { ended=1; break; }
        sleep 0.3
    done
    [ -n "$ended" ] || die "cannot end every process of the build user (uid $BUILD_UID, last kill: exit $kill_rc): nothing of this build is used"
    [ "${build_rc:-0}" = 0 ] || die "build failed"
    [ -z "${CMD_STATE:-}" ] || [ "$(cmd_state 2>&1)" = "$CMD_STATE" ] || die "the runner's command files were changed during the build"
    # OUT belonged to the build user until the kill above: a link left in it would turn the read
    # and the write below into root's read or write of any file. Only a real directory and,
    # for each name, nothing or a regular file are used.
    [ -d "$OUT" ] && [ ! -L "$OUT" ] || die "$OUT is not a directory"
    for f in module.zip upstream-desc desc; do
        [ ! -L "$OUT/$f" ] && { [ ! -e "$OUT/$f" ] || [ -f "$OUT/$f" ]; } || die "$OUT/$f is not a regular file"
    done
    [ -f "$OUT/module.zip" ] || die "build left no $OUT/module.zip"
    [ -f "$OUT/upstream-desc" ] && DESC="$(head -n1 "$OUT/upstream-desc")"
    printf '%s\n' "$DESC" > "$OUT/desc"
    log "build done"
    exit 0
fi

[ "$MODE" = release ] || die "unknown mode $MODE"
: "${RELEASE_TOKEN:?}" "${RUN_NUMBER:?}"
# no child of the release step gets a token in its environment: the release token stays a shell
# variable (the header file and git_auth() below), and the forge's automatic token (FORGEJO_TOKEN,
# GITHUB_TOKEN, in every step's environment) is not used here at all
for v in $(compgen -e); do case "$v" in *TOKEN*) export -n "$v" ;; esac; done
API="$SERVER_URL/api/v1/repos/$REPOSITORY"
# The token never goes into argv: curl reads the header from a 0600 file that is removed
# on exit, git gets it through GIT_CONFIG_* environment variables
AUTH_DIR="$(mktemp -d)"
trap 'rm -rf "$AUTH_DIR"' EXIT
AUTH_H="$AUTH_DIR/header"
(umask 077; printf 'Authorization: token %s\n' "$RELEASE_TOKEN" > "$AUTH_H")
auth() { printf 'Authorization: token %s' "$RELEASE_TOKEN"; }
# The VDLU signing key (env VDLU_SIGN_KEY, PEM) the same way: the builtin printf writes it to a 0600
# file in AUTH_DIR, then the variable is dropped, so no process started from here sees it
VDLU_KEY="$AUTH_DIR/vdlu.pem"
(umask 077; printf '%s\n' "${VDLU_SIGN_KEY:-}" > "$VDLU_KEY")
unset VDLU_SIGN_KEY
# Only reads are retried: a retried POST/PATCH/DELETE can repeat a change the forge made.
# Time bounds: the release step must end (and run cleanup) well inside the job's
# timeout-minutes, so the small JSON reads, which are retried or looped, get 60 s per
# attempt; writes (a lost reply is worse than a slow one) and zip transfers keep 600 s.
# A read is tried four times on a 5xx, 408 or 429 answer, a refused or broken connection and a timeout;
# not with curl's --retry, which leaves the body of a failed try in the pipe. Only a good answer is
# printed; $AUTH_DIR/head keeps the headers of the last try.
api() {
    local m="$1" p="$2" pause rc body; shift 2
    case "$m" in GET|HEAD) ;; *)
        curl -sS --connect-timeout 30 --max-time 600 --fail-with-body -X "$m" -H "@$AUTH_H" "$@" "$API$p"
        return ;;
    esac
    for pause in 1 2 4 0; do
        rc=0; : > "$AUTH_DIR/head"
        body="$(curl -sS --connect-timeout 30 --max-time 60 --fail-with-body -D "$AUTH_DIR/head" -X "$m" -H "@$AUTH_H" "$@" "$API$p")" || rc=$?
        [ "$rc" != 0 ] || { printf '%s\n' "$body"; return 0; }
        [ "$rc" != 22 ] || grep -qE '^HTTP/[0-9.]+ (5|408|429)' "$AUTH_DIR/head" || break
        [ "$pause" = 0 ] || sleep "$pause"
    done
    return "$rc"
}
http_code() { curl -sS --connect-timeout 30 --max-time 60 -o /dev/null -w '%{http_code}' -H "@$AUTH_H" "$API$1"; }
git_auth() {
    (n="${GIT_CONFIG_COUNT:-0}"
     export GIT_CONFIG_COUNT=$((n + 1)) "GIT_CONFIG_KEY_$n=http.extraHeader" "GIT_CONFIG_VALUE_$n=$(auth)"
     git "$@")
}

REL="$(pwd)/rel"
rm -rf "$REL"; mkdir -p "$REL"
git_auth clone -q --branch main "$SERVER_URL/$REPOSITORY.git" "$REL/repo"
cd "$REL/repo"
git cat-file -e "$BASE_SHA^{commit}" && git merge-base --is-ancestor "$BASE_SHA" HEAD || die "base $BASE_SHA not in main"
git show "$BASE_SHA:.forgejo/module-ci.conf" > "$REL/module-ci.conf"
# main's tip in this clone (BASE_SHA or later): what was last published there, update.json and the
# VDLU feed, is read from it, since main may have moved on since the dispatched commit
MAIN_SHA="$(git rev-parse HEAD)"
load_conf "$REL/module-ci.conf"
if [ -n "$VDLU_FEED_PATH" ]; then
    [[ "$VDLU_KEY_ID" =~ ^[A-Za-z0-9._-]+$ ]] || die "VDLU_FEED_PATH needs VDLU_KEY_ID in module-ci.conf"
    grep -q -- '-----BEGIN PRIVATE KEY-----' "$VDLU_KEY" || die "secret VDLU_SIGN_KEY is not set (or not a PEM private key): nothing published"
fi

# build results are data owned by the build user: regular files only, checked before use
regular() { [ -f "$1" ] && [ ! -L "$1" ] || die "$1 is not a regular file"; }
regular "$OUT/desc"; regular "$OUT/module.zip"
# the build built the dispatched commit (it stops when upstream is not merged), so the release tags
# exactly that commit; nothing the build user wrote decides it
SRC_SHA="$BASE_SHA"
# sed reads to the end: a reader that quits after line 1 can leave head writing into a closed pipe, and
# its SIGPIPE ends the run under pipefail with no error line
DESC="$(head -c 200 "$OUT/desc" | sed -n 1p | tr -cd '[:print:]')"
cp "$OUT/module.zip" "$REL/module.zip"

# version and updateJson inside the zip
unzip -p "$REL/module.zip" module.prop > "$REL/built.prop" || die "zip has no module.prop at its root"
BUILT_VERSION="$(prop_get version "$REL/built.prop")"
BUILT_VC="$(prop_get versionCode "$REL/built.prop")"
case "$BUILT_VC" in ''|*[!0-9]*) die "built versionCode '$BUILT_VC' is not a number" ;; esac
VERSION="$(printf '%s' "$BUILT_VERSION" | sed -E 's/-(fork|ci)[0-9]+$//')-ci$RUN_NUMBER"
VC=$((BUILT_VC + VERSION_CODE_OFFSET))
# a release never reuses or lowers the published versionCode (managers and VDLU's hardened profile
# refuse a lower one): the update.json on main's tip names the last release committed there
LAST_VC=0
if git cat-file -e "$MAIN_SHA:$UPDATE_JSON_PATH" 2>/dev/null; then
    LAST_VC="$(git show "$MAIN_SHA:$UPDATE_JSON_PATH" | python3 -I -c 'import json, sys
v = json.load(sys.stdin)["versionCode"]
sys.exit(1) if type(v) is not int or v < 0 else print(v)')" \
        || die "$UPDATE_JSON_PATH at $MAIN_SHA has no integer versionCode"
fi
# a release published by a run that failed before its update.json commit is not on main: the newest
# published release on the forge counts too (its body records "versionCode N"; unreadable = stop)
PUB_VC="$(api GET "/releases?draft=false&pre-release=false&limit=1" | python3 -I -c 'import json, re, sys
rs = json.load(sys.stdin)
if not rs:
    print(0); sys.exit(0)
n = {int(v) for v in re.findall(r"^versionCode ([0-9]+)\r?$", rs[0].get("body") or "", re.M)}
sys.exit(1) if len(n) != 1 else print(n.pop())')" \
    || die "the newest published release on the forge records no versionCode, or two different ones (or the release list is unreadable): nothing published"
[ "$PUB_VC" -le "$LAST_VC" ] || LAST_VC=$PUB_VC
[ "$VC" -gt "$LAST_VC" ] || VC=$((LAST_VC + 1))
[ "$VC" -ge "$VERSION_CODE_FLOOR" ] || die "versionCode $VC is below the floor $VERSION_CODE_FLOOR"
TAG="$(printf '%s' "$VERSION" | sed -E 's/[^A-Za-z0-9._-]+/-/g; s/-+/-/g; s/^-//; s/-$//')"
case "$TAG" in v*) ;; *) TAG="v$TAG" ;; esac
ZIP_NAME="$ZIP_PREFIX-$TAG.zip"
UPDATE_URL="$SERVER_URL/$REPOSITORY/raw/branch/main/$UPDATE_JSON_PATH"
ZIP_URL="$SERVER_URL/$REPOSITORY/releases/download/$TAG/$ZIP_NAME"
CHANGELOG_URL=""
if [ -n "$CHANGELOG_PATH" ] && git cat-file -e "$SRC_SHA:$CHANGELOG_PATH" 2>/dev/null; then
    CHANGELOG_URL="$SERVER_URL/$REPOSITORY/raw/commit/$SRC_SHA/$CHANGELOG_PATH"
fi
log "version $VERSION versionCode $VC tag $TAG"
# the update.json main gets once the release is published (cleanup() prints it for a manual fix)
python3 -I - "$REL/update.json" "$VERSION" "$VC" "$ZIP_URL" "$CHANGELOG_URL" <<'PY'
import json, sys
path, version, vc, zip_url, changelog = sys.argv[1:]
with open(path, "w") as f:
    f.write(json.dumps({"version": version, "versionCode": int(vc), "zipUrl": zip_url, "changelog": changelog}, indent=2) + "\n")
PY

python3 -I - "$REL/module.zip" "$REL/$ZIP_NAME" "$VERSION" "$VC" "$UPDATE_URL" <<'PY'
import hashlib, sys, zipfile
src, dst, version, vc, url = sys.argv[1:]
zin = zipfile.ZipFile(src)
lines, seen = [], set()
for line in zin.read("module.prop").decode().splitlines():
    k = line.split("=", 1)[0]
    if k in ("version", "versionCode", "updateJson"):
        if k in seen:
            continue
        seen.add(k)
        line = f"{k}=" + {"version": version, "versionCode": vc, "updateJson": url}[k]
    lines.append(line)
for k, v in (("version", version), ("versionCode", vc), ("updateJson", url)):
    if k not in seen:
        lines.append(f"{k}={v}")
prop = ("\n".join(lines) + "\n").encode()
# install-time checks that pin module.prop (module.prop.sha256, verify scripts listing
# its sha256) are updated by replacing the old hash wherever an entry holds it
old_h = hashlib.sha256(zin.read("module.prop")).hexdigest().encode()
new_h = hashlib.sha256(prop).hexdigest().encode()
with zipfile.ZipFile(dst, "w") as zout:
    for info in zin.infolist():
        data = zin.read(info)
        if info.filename == "module.prop":
            data = prop
        elif old_h in data:
            data = data.replace(old_h, new_h)
            print(f"==> module.prop hash updated in {info.filename}", file=sys.stderr)
        zi = zipfile.ZipInfo(info.filename, info.date_time)
        zi.compress_type, zi.external_attr, zi.create_system = info.compress_type, info.external_attr, info.create_system
        zout.writestr(zi, data, compresslevel=9 if info.compress_type == zipfile.ZIP_DEFLATED else None)
# every <file>.sha256 entry must hold the hash of <file>
z = zipfile.ZipFile(dst)
names = set(z.namelist())
for n in names:
    if n != "module.prop" and old_h != new_h and old_h in z.read(n):
        sys.exit(f"{n} still holds the old module.prop hash")
for n in names:
    if n.endswith(".sha256") and n[:-7] in names:
        want = z.read(n).decode().split()[0].strip()
        got = hashlib.sha256(z.read(n[:-7])).hexdigest()
        if want != got:
            sys.exit(f"sidecar {n} does not match {n[:-7]}")
PY
# VDLU (conf VDLU_FEED_PATH): the feed for exactly this zip, signed, and its manifest in the zip
vdlu_feed() {
    local d="$REL/vdlu" f
    rm -rf "$d"; mkdir -p "$d/bin" "$d/tree" "$d/final"
    # the producer and the verifier from the dispatched commit (never from the build workspace); the
    # zip is build-user data and nothing in it runs here
    for f in vdlu-pack vdlu-sign ed25519-verify; do git show "$BASE_SHA:.forgejo/vdlu/$f" > "$d/bin/$f"; done
    git show "$BASE_SHA:module/vdlu/vdlu-verify" > "$d/bin/vdlu-verify"
    cp "$d/bin/ed25519-verify" "$d/bin/ed25519-mini"; chmod 0755 "$d/bin/"*
    vdlu_tree "$REL/$ZIP_NAME" "$d/tree"
    local kr="$d/tree/vdlu/keyring"
    [ "$(find "$kr" -name '*.pub' | wc -l)" = 1 ] && [ -f "$kr/$VDLU_KEY_ID.pub" ] \
        || die "the zip's vdlu/keyring must hold exactly $VDLU_KEY_ID.pub"
    openssl pkey -in "$VDLU_KEY" -pubout -outform DER 2>/dev/null | tail -c 32 > "$d/key.pub" || die "VDLU_SIGN_KEY is not a usable key"
    cmp -s "$d/key.pub" "$kr/$VDLU_KEY_ID.pub" || die "VDLU_SIGN_KEY is not the private half of vdlu/keyring/$VDLU_KEY_ID.pub"
    local modid prev=()
    modid="$(prop_get id "$d/tree/module.prop")"
    if git cat-file -e "$MAIN_SHA:$VDLU_FEED_PATH/manifest.json" 2>/dev/null; then
        git show "$MAIN_SHA:$VDLU_FEED_PATH/manifest.json" > "$d/prev.json"; prev=(--prev "$d/prev.json")
    fi
    python3 -I "$d/bin/vdlu-pack" "$d/tree" "$d/feed" "$modid" "$VC" \
        --version-name "$VERSION" --channel stable "${prev[@]}" >&2 || die "vdlu-pack failed"
    # delete[] of earlier releases stays, so a device that skipped a release still removes its deletions.
    # The engine on the phones cannot turn a file into a folder or back, and would delete a new folder
    # whose name is in delete[]: such a release stops here
    if [ -f "$d/prev.json" ]; then
        python3 -I - "$d/feed/manifest.json" "$d/prev.json" <<'PY' || die "no feed for this release (see above): nothing published"
import json, sys
m, prev = json.load(open(sys.argv[1])), json.load(open(sys.argv[2]))
now = {f["path"] for f in m["files"]}
gone = {p for p in prev.get("delete", []) if isinstance(p, str)}
old = {f["path"] for f in prev.get("files", [])} | gone
folders = lambda paths: {p[:i] for p in paths for i, c in enumerate(p) if c == "/"}
both = sorted(now & folders(old) | old & folders(now))
if both:
    sys.exit("a file in one release and a folder in another, give it another name: " + ", ".join(both))
m["delete"] = sorted(set(m["delete"]) | gone - now)
open(sys.argv[1], "w").write(json.dumps(m, sort_keys=True, separators=(",", ":"), ensure_ascii=False) + "\n")
PY
    fi
    TMPDIR="$AUTH_DIR" sh "$d/bin/vdlu-sign" "$d/feed/manifest.json" "$VDLU_KEY" "$VDLU_KEY_ID" >&2 \
        || die "vdlu-sign failed"
    # the device's check: the dispatched commit's vdlu-verify, the zip's keyring, only this key id.
    # vdlu-verify is upstream's file: it runs as the build user with an empty environment, on copies in
    # a directory of its own, so it reaches neither AUTH_DIR (token header, signing key) nor a token;
    # only its exit status is used
    local v="$REL/vdlu-verify"
    rm -rf "$v"; mkdir -m 0700 "$v" "$v/tmp"
    cp "$d/bin/vdlu-verify" "$d/bin/ed25519-mini" "$d/feed/manifest.json" "$v/"; cp -R "$kr" "$v/keyring"
    chown -R "$BUILD_UID:$BUILD_UID" "$v"
    env -i PATH="$PATH" TMPDIR="$v/tmp" VDLU_KEYID_ALLOW="$VDLU_KEY_ID" \
        setpriv --reuid="$BUILD_UID" --regid="$BUILD_UID" --clear-groups sh "$v/vdlu-verify" "$v/manifest.json" "$v/keyring" >&2 \
        || die "the signed manifest fails vdlu-verify with the shipped key"
    python3 -I - "$d/feed/manifest.json" "$VC" "$modid" <<'PY' || die "signed manifest: wrong version or module"
import json, sys
m = json.load(open(sys.argv[1]))
sys.exit(0 if m["version"] == int(sys.argv[2]) and m["module"] == sys.argv[3] else 1)
PY
    # vdlu-pack leaves vdlu/baseline.json and *.sha256 out of the manifest, so adding them changes no
    # file it covers
    python3 -I - "$REL/$ZIP_NAME" "$d/feed/manifest.json" <<'PY' || die "baseline.json not added to the zip"
import hashlib, os, sys, zipfile
zp, mp = sys.argv[1:]
data = open(mp, "rb").read()
add = {"vdlu/baseline.json": data,
       "vdlu/baseline.json.sha256": (hashlib.sha256(data).hexdigest() + "  baseline.json\n").encode()}
zin = zipfile.ZipFile(zp)
when = zin.getinfo("module.prop").date_time
with zipfile.ZipFile(zp + ".new", "w") as zout:
    for info in zin.infolist():
        if info.filename not in add:
            zout.writestr(info, zin.read(info), compresslevel=9 if info.compress_type == zipfile.ZIP_DEFLATED else None)
    for name, b in add.items():
        zi = zipfile.ZipInfo(name, when)
        zi.compress_type, zi.external_attr, zi.create_system = zipfile.ZIP_DEFLATED, 0o100644 << 16, 3
        zout.writestr(zi, b, compresslevel=9)
os.replace(zp + ".new", zp)
PY
    # the signed files[] is what a pack of the final zip gives: the baseline matches the shipped bytes
    vdlu_tree "$REL/$ZIP_NAME" "$d/final"
    python3 -I "$d/bin/vdlu-pack" "$d/final" "$d/check" "$modid" "$VC" >/dev/null 2>&1 || die "re-pack failed"
    python3 -I - "$d/feed/manifest.json" "$d/check/manifest.json" "$d/final/vdlu/baseline.json" <<'PY' || die "the signed manifest does not match the final zip"
import json, sys
a, b = json.load(open(sys.argv[1])), json.load(open(sys.argv[2]))
sys.exit(0 if a["files"] == b["files"] and open(sys.argv[1], "rb").read() == open(sys.argv[3], "rb").read() else 1)
PY
    log "VDLU feed: version $VC, $(find "$d/feed/blobs" -type f | wc -l) blobs, signed by $VDLU_KEY_ID"
}
# vdlu_tree <zip> <dir>: the zip's files with their zip modes; build-user data, so only relative
# names without '..', regular files and directories
vdlu_tree() {
    python3 -I - "$1" "$2" <<'PY' || die "unsafe or unreadable zip entries"
import os, stat, sys, zipfile
z, out = zipfile.ZipFile(sys.argv[1]), sys.argv[2]
for i in z.infolist():
    n, mode = i.filename, i.external_attr >> 16
    parts = n.rstrip("/").split("/")
    if n.startswith("/") or "\\" in n or any(p in ("", ".", "..") for p in parts):
        sys.exit("unsafe entry name: " + n)
    dst = os.path.join(out, *parts)
    if i.is_dir():
        os.makedirs(dst, exist_ok=True); continue
    if mode and not stat.S_ISREG(mode):
        sys.exit("not a regular file: " + n)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "wb") as f:
        f.write(z.read(i))
    os.chmod(dst, 0o755 if mode & 0o111 else 0o644)
PY
}
[ -z "$VDLU_FEED_PATH" ] || vdlu_feed
ZIP="$REL/$ZIP_NAME"
unzip -tq "$ZIP" >/dev/null || die "zip test failed"
[ "$(unzip -p "$ZIP" module.prop | prop_get updateJson /dev/stdin)" = "$UPDATE_URL" ] || die "updateJson not set"
ZIP_SHA="$(sha "$ZIP")"
log "zip $ZIP_NAME sha256 $ZIP_SHA"

RELEASE_ID="" PUBLISHED=0 DRAFT_REQUESTED=0 CHECKED=0
cleanup() {
    rc=$?
    if [ "$rc" -ne 0 ] && [ -z "$RELEASE_ID" ] && [ "$DRAFT_REQUESTED" = 1 ]; then
        # a rejected request, or one the forge applied with its reply lost: no id to delete by
        log "failure: the draft request for $TAG failed or its reply was lost; the forge may hold that draft: check it by hand"
    fi
    # PUBLISHED: 0 = not asked for, asked = the publish was sent, 1 = the forge has confirmed it
    if [ "$rc" -ne 0 ] && [ -n "$RELEASE_ID" ] && [ "$PUBLISHED" != 1 ]; then
        # a publish PATCH whose reply was lost may still have been applied: delete only a confirmed draft
        draft="$(api GET "/releases/$RELEASE_ID" | jget draft || true)"
        if [ "$draft" = True ]; then
            PUBLISHED=0
            log "failure before publish: deleting draft release $RELEASE_ID"
            api DELETE "/releases/$RELEASE_ID" >/dev/null || true
        else
            log "failure: release $RELEASE_ID not deleted (draft state '${draft:-unreadable}'): check it by hand"
        fi
    fi
    if [ "$rc" -ne 0 ] && [ "$PUBLISHED" != 0 ]; then
        # the release is public (asked: or may be): say how to bring the update feed in line with it.
        # CHECKED: 1 = tag and zip are right, bad = one was seen to be wrong, 0 = the forge did not say
        # pushed (asked only with CHECKED=1): what the loop below knows about main
        if [ "$CHECKED" = 1 ] && [ "$pushed" = 1 ]; then
            log "failure after publishing $TAG: $UPDATE_JSON_PATH${VDLU_FEED_PATH:+ and the VDLU feed $VDLU_FEED_PATH} are on main, only the public address was not seen to answer versionCode $VC yet"
            log "nothing to dispatch or to commit: look at $UPDATE_URL again later"
        elif [ "$CHECKED" = 1 ] && [ "$pushed" = unknown ]; then
            log "failure after publishing $TAG: it is not known whether the push of $UPDATE_JSON_PATH${VDLU_FEED_PATH:+ and the VDLU feed $VDLU_FEED_PATH} reached main: the forge did not say"
            log "look at $UPDATE_JSON_PATH on main once the forge answers: if it names versionCode $VC, nothing is left to do; if not, commit it with the content below, or dispatch the workflow again (it releases under a new tag, with a new feed)"
            cat "$REL/update.json" >&2
        elif [ "$CHECKED" != bad ]; then
            if [ "$CHECKED" = 1 ]; then
                log "failure after publishing $TAG: the push to main did not go through, $UPDATE_URL did not confirm versionCode $VC"
                log "recovery: unless it answers $VC by now, commit $UPDATE_JSON_PATH on main with the content below, or dispatch the workflow again (it releases under a new tag)"
            else
                [ "$PUBLISHED" = 1 ] || [ "$draft" = False ] || log "release $TAG may be public, the forge did not say: if its page still shows a draft, nothing is public: dispatch the workflow again"
                log "failure after publishing $TAG: the forge failed before the published release was checked; nothing wrong was seen in it, $UPDATE_JSON_PATH on main still names the previous release"
                log "recovery: once the zipUrl below downloads with the sha256 in the release notes and tag $TAG is at $SRC_SHA, commit $UPDATE_JSON_PATH on main with the content below, or dispatch the workflow again (it releases under a new tag)"
            fi
            [ -z "${VDLU_FEED_PATH:-}" ] || log "the VDLU feed $VDLU_FEED_PATH on main still serves the previous release (its files were in this runner's workspace): the next dispatch publishes a new one"
            cat "$REL/update.json" >&2
        else
            log "failure after publishing $TAG: the published release failed the check above: delete release $TAG and tag $TAG by hand ($UPDATE_JSON_PATH on main still names the previous release)"
        fi
    fi
    rm -rf "$AUTH_DIR"
    exit "$rc"
}
trap cleanup EXIT

# draft release, upload, download back, verify
[ "$(http_code "/releases/tags/$TAG")" = 404 ] || die "release $TAG exists (or the check failed)"
[ "$(http_code "/tags/$TAG")" = 404 ] || die "tag $TAG exists (or the check failed)"
BODY="$(printf 'Built by module-release #%s from %s (%s).\nversionCode %s\nsha256 %s  %s\nupdateJson %s' \
    "$RUN_NUMBER" "${SRC_SHA:0:12}" "${DESC:-fork main}" "$VC" "$ZIP_SHA" "$ZIP_NAME" "$UPDATE_URL")"
REQ="$(python3 -I -c 'import json,sys;print(json.dumps({"tag_name":sys.argv[1],"target_commitish":"main","name":sys.argv[2],"body":sys.argv[3],"draft":True}))' "$TAG" "$ZIP_PREFIX $VERSION" "$BODY")"
DRAFT_REQUESTED=1
RELEASE_ID="$(api POST /releases -H 'Content-Type: application/json' -d "$REQ" | jget id)"
log "draft release $RELEASE_ID, uploading $ZIP_NAME"
ASSET_ID="$(api POST "/releases/$RELEASE_ID/assets?name=$ZIP_NAME" -F "attachment=@$ZIP" | jget id)"
ASSET_URL="$(api GET "/releases/$RELEASE_ID/assets/$ASSET_ID" | jget browser_download_url)"
log "downloading back $ASSET_URL"
curl -sSL --connect-timeout 30 --max-time 600 --fail-with-body -H "@$AUTH_H" -o "$REL/back.zip" "$ASSET_URL"
[ "$(sha "$REL/back.zip")" = "$ZIP_SHA" ] || die "downloaded asset sha256 differs"
unzip -tq "$REL/back.zip" >/dev/null || die "downloaded asset fails zip test"

# publish at the built commit
REQ="$(python3 -I -c 'import json,sys;print(json.dumps({"draft":False,"target_commitish":sys.argv[1]}))' "$SRC_SHA")"
PUBLISHED=asked
if ! api PATCH "/releases/$RELEASE_ID" -H 'Content-Type: application/json' -d "$REQ" >/dev/null; then
    # the forge may have applied the publish and lost the reply: go on once it reports the release published
    [ "$(api GET "/releases/$RELEASE_ID" | jget draft || true)" = False ] || die "publish of release $RELEASE_ID failed, or its state cannot be read"
    log "the publish reply was lost, but release $RELEASE_ID is published: continuing"
fi
PUBLISHED=1
if ! TAG_SHA="$(api GET "/tags/$TAG" | jget commit.sha)"; then
    ! grep -qE '^HTTP/[0-9.]+ 404' "$AUTH_DIR/head" || CHECKED=bad
    die "published tag $TAG is missing or cannot be read"
fi
[ "$TAG_SHA" = "$SRC_SHA" ] || { CHECKED=bad; die "published tag $TAG points at $TAG_SHA, expected $SRC_SHA"; }
# bad unless a try met a forge that failed (5xx, 408, 429, a refused or broken connection, a timeout)
anon=bad
for i in 1 2 3 4 5; do
    rc=0; : > "$AUTH_DIR/head"
    curl -fsSL --connect-timeout 30 --max-time 180 -D "$AUTH_DIR/head" -o "$REL/anon.zip" "$ZIP_URL" || rc=$?
    [ "$rc" != 0 ] || break
    [ "$rc" = 22 ] && ! grep -qE '^HTTP/[0-9.]+ (5|408|429)' "$AUTH_DIR/head" || anon=0
    sleep 5
done
[ "$rc" = 0 ] || { CHECKED=$anon; die "anonymous download of $ZIP_URL failed"; }
[ "$(sha "$REL/anon.zip")" = "$ZIP_SHA" ] || { CHECKED=bad; die "anonymous download of $ZIP_URL differs"; }
CHECKED=1
log "published $TAG"

# update.json (and the fork-owned module.prop) in main. main can move between the fetch and the push
# (a push to main while the release ran): the push is then refused, so fetch again and redo the
# commit on the new tip, a bounded number of times; a fetch that fails takes one of these attempts too.
# pushed: 0 = main does not have it, 1 = main has it, unknown = a push failed and main was not read
# since: up to three more attempts then only read main, for what cleanup() says
pushed=0
for attempt in 1 2 3 4 5 6 7 8; do
    [ "$attempt" -le 5 ] || [ "$pushed" = unknown ] || break
    if ! git_auth fetch -q origin main; then
        log "fetch of main failed (attempt $attempt)"; sleep 5; continue
    fi
    git checkout -q -B main FETCH_HEAD
    mkdir -p "$(dirname "$UPDATE_JSON_PATH")"
    cp "$REL/update.json" "$UPDATE_JSON_PATH"
    git add -- "$UPDATE_JSON_PATH"
    if [ -n "$VDLU_FEED_PATH" ]; then
        # the feed is this release's pack whole: blobs no longer referenced by its manifest go
        rm -rf "$VDLU_FEED_PATH"; mkdir -p "$(dirname "$VDLU_FEED_PATH")"
        cp -R "$REL/vdlu/feed" "$VDLU_FEED_PATH"
        git add -A -- "$VDLU_FEED_PATH"
    fi
    if declare -F release_files >/dev/null; then
        RELEASE_FILES="" ZIP_SIZE="$(stat -c %s "$ZIP")"
        release_files
        for f in $RELEASE_FILES; do git add -- "$f"; done
    fi
    if [ -n "$SYNC_ROOT_PROP" ]; then
        sed -i -E "s|^version=.*|version=$(sedq "$VERSION")|; s|^versionCode=.*|versionCode=$VC|; s|^updateJson=.*|updateJson=$(sedq "$UPDATE_URL")|" "$SYNC_ROOT_PROP"
        git add -- "$SYNC_ROOT_PROP"
    fi
    # an earlier push whose reply was lost may have landed: main then already holds these files
    if git diff --cached --quiet; then pushed=1; break; fi
    pushed=0
    [ "$attempt" -le 5 ] || break
    git commit -q -m "update.json: $VERSION (versionCode $VC)"
    pushed=unknown
    if git_auth push -q origin HEAD:refs/heads/main; then pushed=1; break; fi
    log "push of update.json refused, or its reply lost (attempt $attempt): fetching main again"
done
[ "$pushed" = 1 ] && [ "$attempt" -le 5 ] || die "no push of update.json was confirmed in five attempts"
got=""
for i in 1 2 3 4 5; do
    got="$(curl -fsS --connect-timeout 30 --max-time 60 "$UPDATE_URL" | jget versionCode || true)"
    [ "$got" = "$VC" ] && break; sleep 5
done
[ "$got" = "$VC" ] || die "$UPDATE_URL answers versionCode '$got', expected $VC"
log "done: $UPDATE_URL -> $TAG"
