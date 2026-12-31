#!/bin/bash
# Checks the changed scripts of usability-misc in the tree TREE. The functions of
# dist-installer-cli run with fake commands, once from the script and once from
# STANDALONE, a standalone installer that was built from it. APT-SOURCES-TREE is
# the tree of anon-apt-sources-list, which has the debian.sources that the
# installer reads.
#
# Usage: test-usability-misc.sh TREE APT-SOURCES-TREE STANDALONE

TREE=$(cd "$1" && pwd)
APT_TREE=$(cd "$2" && pwd)
STANDALONE=$(readlink -f "$3")
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/../lib.sh"
WORK=$(mktemp -d /tmp/test-usability-misc.XXXXXX)
trap 'rm -rf -- "$WORK"; kill "${SERVER_PID:-0}" 2> /dev/null' EXIT
export LOG_FILE=$WORK/log
mkdir "$WORK/bin"

# --- scurl-download, against a local HTTP and a local HTTPS server

openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=localhost \
    -addext "subjectAltName=IP:127.0.0.1" -keyout "$WORK/key.pem" -out "$WORK/cert.pem" > /dev/null 2>&1
coproc SERVER { python3 "$HERE/serve.py" "$WORK/cert.pem" "$WORK/key.pem"; }
read -r -t 30 -u "${SERVER[0]}" HTTP_PORT HTTPS_PORT

download() {   # URL
    rm -rf "$WORK/dl"
    mkdir "$WORK/dl"
    (cd "$WORK/dl" && PATH="$HERE:$PATH" CURL_CA_BUNDLE="$WORK/cert.pem" \
        timeout 60 "$TREE/usr/bin/scurl-download" "$1" > /dev/null 2>&1)
}

download "https://127.0.0.1:$HTTPS_PORT/hello.txt"
check "scurl-download: an https:// URL is downloaded" test "$(cat "$WORK/dl/hello.txt" 2> /dev/null)" = hello
download "http://127.0.0.1:$HTTP_PORT/hello.txt"
http_status=$?
check "scurl-download: an http:// URL is refused (status $http_status)" test "$http_status" != 0
check "scurl-download: an http:// URL downloads nothing" test ! -e "$WORK/dl/hello.txt"
download "https://127.0.0.1:$HTTPS_PORT/redirect"
redirect_status=$?
check "scurl-download: a redirect from https:// to http:// fails (status $redirect_status)" \
    test "$redirect_status" != 0
check "scurl-download: a redirect from https:// to http:// downloads nothing" \
    bash -c 'test -z "$(find "$1" -type f -size +0)"' _ "$WORK/dl"

# --- functions of dist-installer-cli

extract() {   # FILE FUNCTION
    sed -n "/^$2() {/,/^}/p" "$1"
}

for entry in "dist-installer-cli:$TREE/usr/bin/dist-installer-cli" "dist-installer-cli-standalone:$STANDALONE"; do
    label=${entry%%:*}
    file=${entry#*:}

    # check_hash
    extract "$file" check_hash > "$WORK/check_hash.sh"
    cat > "$WORK/check_hash_env.sh" <<'EOF'
log() { :; }
log_run() { shift; "$@"; }
run_as_target_user() { "$@"; }
target_user=''
checkhash=(sha512sum --check --strict --warn)
guest_file=Whonix-XFCE-18.0.0.0.Intel_AMD64
guest_file_ext=ova
EOF
    run_check_hash() {   # LIST-NAME
        bash -c 'source "$1"; source "$2"; check_hash "$3"' _ "$WORK/check_hash_env.sh" "$WORK/check_hash.sh" "$WORK/hash/$1" > /dev/null 2>&1
    }
    rm -rf "$WORK/hash"
    mkdir "$WORK/hash"
    (
        cd "$WORK/hash" || exit
        printf '%s\n' old-release > Whonix-XFCE-17.0.0.0.Intel_AMD64.ova
        printf '%s\n' new-release > Whonix-XFCE-18.0.0.0.Intel_AMD64.ova
        sha512sum Whonix-XFCE-17.0.0.0.Intel_AMD64.ova > replayed
        sha512sum Whonix-XFCE-18.0.0.0.Intel_AMD64.ova > good
        sha512sum --binary Whonix-XFCE-18.0.0.0.Intel_AMD64.ova > good-binary
        printf '%s  %s\n' "$(sha512sum < Whonix-XFCE-17.0.0.0.Intel_AMD64.ova | cut -d' ' -f1)" \
            Whonix-XFCE-18.0.0.0.Intel_AMD64.ova > wrong-hash
        : > empty
    )
    run_check_hash good
    check "$label check_hash: a list that names the file with its checksum passes" test "$?" = 0
    run_check_hash good-binary
    check "$label check_hash: a list in binary mode passes" test "$?" = 0
    run_check_hash replayed
    check "$label check_hash: a list that names only an older image fails" test "$?" != 0
    run_check_hash wrong-hash
    check "$label check_hash: a wrong checksum fails" test "$?" != 0
    run_check_hash empty
    check "$label check_hash: an empty list fails" test "$?" != 0

    # get_pattern_sources_deb822_debian
    extract "$file" get_pattern_sources_deb822_debian > "$WORK/deb822.sh"
    DEBIAN_SOURCES=$APT_TREE/etc/apt/sources.list.d/debian.sources
    match() {   # FILE TYPES URIS SUITES COMPONENTS
        bash -c 'source "$1"; get_pattern_sources_deb822_debian "$2" "$3" "$4" "$5" "$6"' _ \
            "$WORK/deb822.sh" "$1" "$2" "$3" "$4" "$5" > /dev/null 2>&1
    }
    match "$DEBIAN_SOURCES" "" 'deb\.debian\.org' "" ""
    check "$label deb822: the enabled stanza of deb.debian.org matches" test "$?" = 0
    match "$DEBIAN_SOURCES" "" '\.onion' "" ""
    check "$label deb822: the disabled onion stanzas do not match" test "$?" != 0
    match "$DEBIAN_SOURCES" "deb" "" '-fasttrack' ""
    check "$label deb822: the disabled fasttrack stanza does not match" test "$?" != 0
    printf '%s\n' 'Types: deb' 'URIs: tor+http://example.onion/debian' 'Suites: trixie' 'Enabled: yes' > "$WORK/enabled.sources"
    match "$WORK/enabled.sources" "" '\.onion' "" ""
    check "$label deb822: an enabled onion stanza matches" test "$?" = 0
    printf '%s\n' 'Types: deb' 'URIs: tor+http://example.onion/debian' 'Suites: trixie' 'Enabled: NO' > "$WORK/disabled.sources"
    match "$WORK/disabled.sources" "" '\.onion' "" ""
    check "$label deb822: Enabled: NO does not match" test "$?" != 0
    printf '%s\n' 'Types: deb' 'URIs: tor+http://example.onion/debian' 'Suites: trixie' 'Enabled: false' > "$WORK/false.sources"
    match "$WORK/false.sources" "" '\.onion' "" ""
    check "$label deb822: Enabled: false does not match" test "$?" != 0
    printf '%s\n' 'Types: deb' 'URIs: tor+http://example.onion/debian' 'Suites: trixie' > "$WORK/default.sources"
    match "$WORK/default.sources" "" '\.onion' "" ""
    check "$label deb822: a stanza without Enabled matches" test "$?" = 0

    # install_oracle_repository_debian
    extract "$file" install_oracle_repository_debian \
        | sed "s|/usr/share/keyrings/|$WORK/keyrings/|g" > "$WORK/oracle_debian.sh"
    cat > "$WORK/oracle_debian_env.sh" <<'EOF'
log() { :; }
run_as_target_user() { "$@"; }
root_cmd() { printf 'root_cmd %s\n' "$*" >> "$LOG_FILE"; "$@"; }
write_sources_debian() { :; }
oracle_found=''
use_deb822_sources=no
oracle_pgp='key bytes'
EOF
    run_oracle_debian() {
        : > "$LOG_FILE"
        bash -c 'source "$1"; source "$2"; log_dir_cur=$3; install_oracle_repository_debian' _ \
            "$WORK/oracle_debian_env.sh" "$WORK/oracle_debian.sh" "$WORK/logdir" > /dev/null 2>&1
    }
    rm -rf "$WORK/keyrings" "$WORK/logdir"
    mkdir "$WORK/keyrings" "$WORK/logdir"
    run_oracle_debian
    check "$label oracle (Debian): a missing key is installed as oracle-virtualbox-2016.asc" \
        test -s "$WORK/keyrings/oracle-virtualbox-2016.asc"
    : > "$WORK/keyrings/oracle-virtualbox-2016.asc"
    run_oracle_debian
    check "$label oracle (Debian): an installed key is not written again" \
        bash -c '! grep -q "tee" "$1"' _ "$LOG_FILE"

    # install_oracle_repository_fedora
    extract "$file" install_oracle_repository_fedora > "$WORK/oracle_fedora.sh"
    cat > "$WORK/oracle_fedora_env.sh" <<'EOF'
log() { :; }
dnf() { printf 'dnf %s\n' "$*" >> "$LOG_FILE"; [ "$1" = repolist ] && echo virtualbox; true; }
root_cmd() { printf 'root_cmd %s\n' "$*" >> "$LOG_FILE"; "$@"; }
EOF
    : > "$LOG_FILE"
    bash -c 'source "$1"; source "$2"; install_oracle_repository_fedora' _ \
        "$WORK/oracle_fedora_env.sh" "$WORK/oracle_fedora.sh" > /dev/null 2>&1
    check "$label oracle (Fedora): dnf config-manager runs with root_cmd" \
        grep -qx 'root_cmd dnf config-manager --set-enabled virtualbox' "$LOG_FILE"
done

# --- avoid-needless-polkit-agent

mkdir -p "$WORK/polkit/autostart" "$WORK/polkit/state"
sed -e "s|/etc/xdg/autostart|$WORK/polkit/autostart|g" \
    -e "s|/var/lib/usability-misc|$WORK/polkit/state|g" \
    "$TREE/usr/libexec/usability-misc/avoid-needless-polkit-agent" > "$WORK/polkit/script"
cat > "$WORK/bin/package-installed-check" <<'EOF'
#!/bin/sh
[ "$USS_INSTALLED" = yes ]
EOF
cat > "$WORK/bin/get-kernel-param" <<'EOF'
#!/bin/sh
echo "$BOOT_ROLE"
EOF
chmod +x "$WORK/bin/package-installed-check" "$WORK/bin/get-kernel-param"
AUTOSTART=$WORK/polkit/autostart/polkit-mate-authentication-agent-1.desktop
DISABLED=$WORK/polkit/state/polkit-mate-authentication-agent-1.desktop.disabled-by-security-misc
boot() {   # user-sysmaint-split installed (yes or no), boot role
    USS_INSTALLED=$1 BOOT_ROLE=$2 PATH="$WORK/bin:$PATH" bash "$WORK/polkit/script" > /dev/null 2>&1
}
touch "$AUTOSTART"
boot yes user
check "polkit agent, user session with user-sysmaint-split: the autostart file is moved away" \
    test ! -e "$AUTOSTART" -a -e "$DISABLED"
boot yes sysmaint
check "polkit agent, sysmaint session: the autostart file is put back" test -e "$AUTOSTART" -a ! -e "$DISABLED"
boot yes user
boot no user
check "polkit agent: after the removal of user-sysmaint-split the autostart file is put back" \
    test -e "$AUTOSTART" -a ! -e "$DISABLED"
rm -f "$DISABLED"
touch "$AUTOSTART"
boot no user
check "polkit agent: without user-sysmaint-split and without a moved file nothing changes" \
    test -e "$AUTOSTART" -a ! -e "$DISABLED"

finish
