#!/bin/bash
# check.sh CHECKOUT BASE_COMMIT DEPS_DIR REPOS_DIR
#
# Runs the real usr/bin/torbrowser, i2pbrowser and mullvadbrowser of CHECKOUT
# as an unprivileged user in a private mount namespace. The namespace has
# overlays on /etc, /usr/local and /usr/libexec, so nothing on the host
# changes. A stub msgcollector records the dialogs, and a stub of the browser
# starter records its arguments and its environment.
# The parts of start-i2p-browser are cut out of the file and run as they are.

SRC="$(cd "$1" && pwd)"
BASE="$2"
DEPS="$(cd "$3" && pwd)"
REPOS="$(cd "$4" && pwd)"
source "$(dirname "$0")/../common/lib.sh"

T="$(mktemp -d /tmp/check-tb-starter.XXXXXX)"
chmod 755 "$T"
trap 'rm -rf "$T"' EXIT
STUBS="$T/stubs"
LOG="$T/log"
mkdir -p "$STUBS"

cat > "$STUBS/systemctl" << 'EOF'
#!/bin/sh
exit 0
EOF
cat > "$STUBS/firejail" << 'EOF'
#!/bin/sh
printf '%s\n' "$@" > "$LOG/firejail-args"
exit 0
EOF
chmod 755 "$STUBS"/*
ln -s "$SRC/usr/bin/torbrowser" "$STUBS/torbrowser"

# the browser starter: records what it gets
STARTER_BODY='#!/bin/sh
printf "%s\n" "$@" > "$LOG/starter-args"
printf "%s" "${LC_ALL-UNSET}" > "$LOG/starter-lc"
exit "${STARTER_EXIT:-0}"
'

# tbrun [VAR=value ...] -- PROGRAM ARGS...
#   NS_PREP is not passed on. It is run as root in the namespace before the
#   program starts, which runs as nobody with only the other VARs set.
tbrun() {
    local vars=() ns_prep=true
    while [[ "$1" != -- ]]; do
        case "$1" in
            NS_PREP=*) ns_prep="${1#NS_PREP=}" ;;
            *) vars+=("$1") ;;
        esac
        shift
    done
    shift
    local program="$STUBS/$1"
    shift
    rm -rf "$LOG"
    mkdir -p "$LOG"
    chmod 777 "$LOG"
    local up
    up="$(mktemp -d "$T/up.XXXXXX")"
    chmod 755 "$up"
    unshare --mount env "UP=$up" "STUBS=$STUBS" "DEPS=$DEPS" "LOG=$LOG" "NS_PREP=$ns_prep" bash -c '
        set -e
        for d in /etc /usr/local /usr/libexec; do
            n="${d//\//_}"
            mkdir -p "$UP/u$n" "$UP/w$n"
            mount -t overlay overlay -o "lowerdir=$d,upperdir=$UP/u$n,workdir=$UP/w$n" "$d"
        done
        mkdir -p /usr/libexec/msgcollector
        printf "#!/bin/sh\nfor a in \"\$@\"; do printf \"ARG: %%s\\n\" \"\$a\"; done >> \"\$LOG/msgcollector\"\n" > /usr/libexec/msgcollector/msgcollector
        printf "#!/bin/sh\ncat\n" > /usr/libexec/msgcollector/br_add.py
        chmod 755 /usr/libexec/msgcollector/*
        eval "$NS_PREP"
        exec setpriv --reuid=65534 --regid=65534 --clear-groups env -i \
            PATH="$STUBS:/usr/bin:/bin" HELPER_SCRIPTS_PATH="$DEPS/helper-scripts" \
            LOG="$LOG" "$@"
    ' bash "${vars[@]}" "$program" "$@"
}

# new_home NAME: a home folder with a browser starter stub, owned by nobody
new_home() {
    local h="$T/$1" browser="${2:-.tb/tor-browser}" runner="${3:-start-tor-browser}"
    mkdir -p "$h/$browser/Browser"
    printf '%s' "$STARTER_BODY" > "$h/$browser/Browser/$runner"
    chmod 755 "$h/$browser/Browser/$runner"
    chown -R 65534:65534 "$h"
    printf '%s' "$h"
}

starter_args() { cat "$LOG/starter-args" 2> /dev/null | tr '\n' '|'; }

URL='https://example.invalid/<b>SPOOFED</b><a href="https://phish.invalid">CLICK</a>&x=1'

# --- the error dialog does not show markup from the URL
H="$(new_home home)"
tbrun HOME="$H" STARTER_EXIT=2 -- torbrowser "$URL" > /dev/null 2>&1
MSG="$(cat "$LOG/msgcollector" 2> /dev/null)"
lacks "exit-dialog-has-no-markup-from-the-url" '<b>SPOOFED</b>' "$MSG"
contains "exit-dialog-shows-the-url-as-text" '&lt;b&gt;SPOOFED&lt;/b&gt;' "$MSG"
contains "exit-dialog-escapes-ampersand" '&amp;x=1' "$MSG"
contains "exit-dialog-names-the-exit-code" 'exited with code: <code>2</code>' "$MSG"

# --- options
tbrun HOME="$H" -- torbrowser --profile /tmp/another-profile https://example.org/ > /dev/null 2>&1
equal "option-profile-is-not-passed-on" "" "$(starter_args)"
tbrun HOME="$H" -- torbrowser --profile /tmp/another-profile https://example.org/ > /dev/null 2>&1
contains "refused-option-is-named-in-the-dialog" '<code>--profile</code>' "$(cat "$LOG/msgcollector" 2> /dev/null)"
for opt in --new-instance --headless --start-debugger-server -P -no-remote --; do
    tbrun HOME="$H" -- torbrowser "$opt" https://example.org/ > /dev/null 2>&1
    equal "option-${opt}-is-not-passed-on" "" "$(starter_args)"
done
tbrun HOME="$H" -- torbrowser https://example.org/ > /dev/null 2>&1
equal "url-reaches-the-starter" "--verbose|--allow-remote|https://example.org/|" "$(starter_args)"
tbrun HOME="$H" -- torbrowser --new-tab https://example.org/?a=1\&b=2 > /dev/null 2>&1
equal "new-tab-reaches-the-starter" "--verbose|--allow-remote|--new-tab|https://example.org/?a=1&b=2|" "$(starter_args)"
for opt in --new-window --private-window --start --lang=ar; do
    tbrun HOME="$H" -- torbrowser "$opt" https://example.org/ > /dev/null 2>&1
    equal "option-${opt}-reaches-the-starter" "--verbose|--allow-remote|${opt}|https://example.org/|" "$(starter_args)"
done
tbrun HOME="$H" -- torbrowser > /dev/null 2>&1
equal "no-argument-reaches-the-starter" "--verbose|--allow-remote|" "$(starter_args)"

# --- the path of the starter
HS="$(new_home "home with space")"
tbrun HOME="$HS" -- torbrowser https://example.org/ > /dev/null 2>&1
equal "home-with-a-space-starts-the-browser" "--verbose|--allow-remote|https://example.org/|" "$(starter_args)"

# --- user.js
JS_PREP='mkdir -p /etc/torbrowser.d /usr/local/etc/torbrowser.d
echo "// from etc" > /etc/torbrowser.d/user.js
echo "// from usr-local" > /usr/local/etc/torbrowser.d/user.js'
mkdir -p "$H/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profile.default"
chown -R 65534:65534 "$H"
tbrun HOME="$H" NS_PREP="$JS_PREP" -- torbrowser https://example.org/ > /dev/null 2>&1
equal "user-js-in-usr-local-wins" "// from usr-local" "$(cat "$H/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profile.default/user.js" 2> /dev/null)"
rm -f "$H/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profile.default/user.js"
tbrun HOME="$H" NS_PREP='mkdir -p /etc/torbrowser.d; echo "// from etc" > /etc/torbrowser.d/user.js' -- torbrowser https://example.org/ > /dev/null 2>&1
equal "user-js-in-etc-is-used-alone" "// from etc" "$(cat "$H/.tb/tor-browser/Browser/TorBrowser/Data/Browser/profile.default/user.js" 2> /dev/null)"

# --- tb_skip_functions
rm -f "$LOG/starter-args"
tbrun HOME="$H" tb_skip_functions=tb_start_tor_browser -- torbrowser > /dev/null 2>&1
equal "skipped-function-does-not-run-without-argument" "" "$(starter_args)"
tbrun HOME="$H" tb_skip_functions=tb_start_tor_browser -- torbrowser https://example.org/ > /dev/null 2>&1
equal "skipped-function-does-not-run-with-an-url" "" "$(starter_args)"
tbrun HOME="$H" tb_skip_functions=" tb_start_tor_browser " -- torbrowser https://example.org/ > /dev/null 2>&1
equal "skipped-function-with-spaces-does-not-run-with-an-url" "" "$(starter_args)"
tbrun HOME="$H" tb_skip_functions="tb_start_tor_browser other_function" -- torbrowser https://example.org/ > /dev/null 2>&1
equal "skipped-function-in-a-list-does-not-run-with-an-url" "" "$(starter_args)"
tbrun HOME="$H" tb_skip_functions="other_function" -- torbrowser https://example.org/ > /dev/null 2>&1
equal "function-that-is-not-listed-runs-with-an-url" "--verbose|--allow-remote|https://example.org/|" "$(starter_args)"

# --- firejail
for variant in whonix kicksecure; do
    tbrun HOME="$H" tb_hardening=true tb_firejail_bin="$STUBS/firejail" \
        NS_PREP="touch /etc/resolv.conf.$variant; ln -sf resolv.conf.$variant /etc/resolv.conf" \
        -- torbrowser https://example.org/ > /dev/null 2>&1
    contains "firejail-keeps-resolv.conf.$variant" $'--private-etc=resolv.conf.'"$variant"$'\n' "$(cat "$LOG/firejail-args" 2> /dev/null)"
done
tbrun HOME="$H" tb_hardening=true tb_firejail_bin="$STUBS/firejail" \
    NS_PREP='rm -f /etc/resolv.conf; echo "nameserver 127.0.0.1" > /etc/resolv.conf' \
    -- torbrowser https://example.org/ > /dev/null 2>&1
contains "firejail-keeps-a-plain-resolv.conf" $'--private-etc=resolv.conf\n' "$(cat "$LOG/firejail-args" 2> /dev/null)"

# --- LC_ALL
HM="$(new_home home-mullvad .mullvadbrowser/mullvad-browser start-mullvad-browser)"
ln -s "$SRC/usr/bin/mullvadbrowser" "$STUBS/mullvadbrowser"
ln -s "$SRC/usr/bin/i2pbrowser" "$STUBS/i2pbrowser"
tbrun HOME="$HM" LC_ALL=fr_FR.UTF-8 -- mullvadbrowser https://example.org/ > /dev/null 2>&1
equal "mullvadbrowser-starts-the-browser-with-the-original-LC_ALL" "fr_FR.UTF-8" "$(cat "$LOG/starter-lc" 2> /dev/null)"
tbrun HOME="$HM" -- mullvadbrowser https://example.org/ > /dev/null 2>&1
equal "mullvadbrowser-starts-the-browser-without-LC_ALL-if-it-had-none" "UNSET" "$(cat "$LOG/starter-lc" 2> /dev/null)"
tbrun HOME="$H" LC_ALL=fr_FR.UTF-8 -- torbrowser https://example.org/ > /dev/null 2>&1
equal "torbrowser-starts-the-browser-with-the-original-LC_ALL" "fr_FR.UTF-8" "$(cat "$LOG/starter-lc" 2> /dev/null)"
rm "$STUBS/torbrowser"
for wrapper in i2pbrowser mullvadbrowser; do
    cat > "$STUBS/torbrowser" << 'EOF'
#!/bin/sh
printf '%s' "${OLD_LC_ALL-UNSET}" > "$LOG/old-lc-all"
EOF
    chmod 755 "$STUBS/torbrowser"
    tbrun HOME="$H" LC_ALL=fr_FR.UTF-8 -- "$wrapper" > /dev/null 2>&1
    equal "$wrapper-exports-OLD_LC_ALL" "fr_FR.UTF-8" "$(cat "$LOG/old-lc-all" 2> /dev/null)"
    tbrun HOME="$H" -- "$wrapper" > /dev/null 2>&1
    equal "$wrapper-exports-an-empty-OLD_LC_ALL-if-LC_ALL-was-unset" "" "$(cat "$LOG/old-lc-all" 2> /dev/null)"
done
ln -sf "$SRC/usr/bin/torbrowser" "$STUBS/torbrowser"

# --- start-i2p-browser, the parts that are cut out of the file
I2P="$SRC/usr/share/tb-profile-i2p/start-i2p-browser"
D="$T/i2p,&\\x/Browser"
mkdir -p "$D"
printf 'Name=Tor Browser\nIcon=old\nExec=old\n' > "$D/start-tor-browser.desktop"
(
    cd "$D" || exit 2
    sed -n '/^cp start-tor-browser.desktop/,/^sed -i -e "s,^Exec/p' "$I2P" > "$T/desktop-part.sh"
    bash "$T/desktop-part.sh" > /dev/null 2>&1
    echo "rc=$?" > "$T/desktop-rc"
)
DESKTOP="$(cat "$T/i2p,&\\x/start-i2p-browser.desktop" 2> /dev/null)"
contains "desktop-file-icon-has-the-folder-as-it-is" "Icon=$D/browser/icons/mozicon128.png"$'\n' "$DESKTOP"
contains "desktop-file-exec-has-the-folder-as-it-is" "Exec=sh -c '\"$D/start-i2p-browser\" --detach" "$DESKTOP"
equal "desktop-file-has-three-lines" "3" "$(printf '%s\n' "$DESKTOP" | grep -c .)"

CTRL_PART="$T/ctrl-part.sh"
{
    sed -n '/^function setControlPortPasswd/,/^}/p' "$I2P"
    echo 'cd "$T"'
    sed -n '/^setControlPortPasswd /p' "$I2P"
    echo 'printf "%s" "${TOR_CONTROL_PASSWD-UNSET}"'
} > "$CTRL_PART"
equal "control-password-with-a-space-is-kept" '"secret" x' "$(TOR_CONTROL_PASSWD='"secret" x' bash "$CTRL_PART" 2> /dev/null | tail -n 1)"
equal "default-control-password-is-dropped" "UNSET" "$(env -u TOR_CONTROL_PASSWD bash "$CTRL_PART" 2> /dev/null | tail -n 1)"
equal "quoted-control-password-is-kept" '"pass"' "$(TOR_CONTROL_PASSWD='"pass"' bash "$CTRL_PART" 2> /dev/null | tail -n 1)"

# --- the profile of the i2p browser
PREFS="$(python3 - "$SRC/usr/share/tb-profile-i2p/profile.i2p/user.js" << 'PY'
import json, re, sys
prefs = {}
for line in open(sys.argv[1]):
    m = re.match(r'\s*user_pref\("([^"]+)",\s*(.*)\);\s*$', line)
    if m:
        prefs[m.group(1)] = json.loads(m.group(2))
for key, want in [("network.proxy.type", 1), ("network.proxy.http", "127.0.0.1"),
                  ("network.proxy.http_port", 8118), ("network.proxy.ssl", "127.0.0.1"),
                  ("network.proxy.ssl_port", 8118), ("network.proxy.socks", ""),
                  ("network.proxy.socks_port", 0)]:
    print("%s=%s" % (key, "ok" if prefs.get(key) == want and type(prefs.get(key)) is type(want) else "bad"))
print("network.proxy.no_proxies_on=%s" % ("ok" if isinstance(prefs.get("network.proxy.no_proxies_on"), str)
      and "127.0.0.2" in prefs["network.proxy.no_proxies_on"] else "bad"))
PY
)"
for key in network.proxy.type network.proxy.http network.proxy.http_port network.proxy.ssl network.proxy.ssl_port \
    network.proxy.socks network.proxy.socks_port network.proxy.no_proxies_on; do
    contains "i2p-profile-$key-is-set" "$key=ok" "$PREFS"
done

CONSOLE_BIND="$(grep -o '::1,127.0.0.2' "$REPOS/anon-apps-config/var/lib/i2p/i2p-config/clients.config.d/00-net.i2p.router.web.RouterConsoleRunner-clients.config")"
equal "router-console-listens-on-127.0.0.2" "::1,127.0.0.2" "$CONSOLE_BIND"
contains "start-page-links-the-router-console-on-its-address" 'href="http://127.0.0.2:7657/home"' "$(cat "$SRC/usr/share/doc/homepage/i2pbrowser/i2p-diffs.html")"

# --- syntax and shellcheck
for f in usr/bin/torbrowser usr/bin/i2pbrowser usr/bin/mullvadbrowser usr/share/tb-profile-i2p/start-i2p-browser; do
    ok "bash-syntax-$(basename "$f")" bash -n "$SRC/$f"
    git -C "$SRC" show "$BASE:$f" > "$T/base-$(basename "$f")"
    shellcheck_new "shellcheck-no-new-findings-$(basename "$f")" bash "$T/base-$(basename "$f")" "$SRC/$f"
done
