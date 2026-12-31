#!/bin/bash
# Checks every claim of this bundle against the base commits.
#
# For the five repositories the script
#   1. applies the patches with "git am" to a clone of the base commit, once
#      for every number of applied patches (with the committer date set to
#      the author date, under the identity of the author), and compares
#      every commit, tree and subject with trees.json,
#   2. checks the author of every commit, that no message has a Co-authored-by
#      or Signed-off-by trailer, and that git format-patch gives back the
#      files in patches/ byte for byte,
#   3. runs the harness of the repository on every state: the cases that a
#      fix is for must fail before it and pass after it, and exactly those
#      named below,
#   4. checks the syntax, shellcheck, black and pylint results of the changed
#      files.
#
# The checkouts under QUBES_REPOS_DIR are only read. The script works in a
# temporary directory that it removes when it ends.
#
# QUBES_REPOS_DIR       directory with the five repositories at or after their
#                       base commits (default: the work/ directory next to
#                       this one)
# QUBES_CORE_ADMIN_DIR  directory with the qubes package of qubes-core-admin
#                       (default: _deps/qubes-core-admin in QUBES_REPOS_DIR)
#
# Needs: git, python3 (with jinja2 and lxml), bash, nft, ip, gpg, gpgv, wget,
# rpm, rpmbuild, shellcheck. The harnesses print SKIP, and the script says so,
# where a part needs root, unshare(1), a running systemd or dpkg-buildpackage
# that this host does not have. Optional: black, pylint.
#
# Exit status: 0 if every check gives the expected result, and then the last
# line of the output is "ALL CHECKS PASSED".

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:-$OUT/../work}"
CORE_ADMIN="${QUBES_CORE_ADMIN_DIR:-$REPOS_DIR/_deps/qubes-core-admin}"
RUN="$(mktemp -d /tmp/verify-bundle.XXXXXX)" || exit 1
mkdir "$RUN/tmp" "$RUN/home"
# gpg homes of the harnesses and everything git writes stay inside $RUN
export TMPDIR="$RUN/tmp" HOME="$RUN/home" LC_ALL=C PYTHONDONTWRITEBYTECODE=1

cleanup() {
    local pid
    for pid in $(ps -eo pid=,args= | awk -v run="$RUN" 'index($0, run) && $2 ~ /gpg-agent$/ { print $1 }'); do
        kill "$pid" 2> /dev/null
    done
    rm -rf "$RUN"
}
trap cleanup EXIT

AUTHOR='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
GIT_ID=(-c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com -c commit.gpgsign=false)
FAILURES=0

section() { printf '\n######## %s\n' "$*"; }
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); }
skip() { echo "SKIP: $*"; }
json() { python3 -c "import json; d=json.load(open('$OUT/trees.json')); $1"; }

for tool in git python3 bash nft ip gpg gpgv wget rpm rpmbuild shellcheck; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done

# clone_at NAME DIR N: clone of the base commit of NAME with its first N patches applied
clone_at() {
    local name="$1" dir="$2" count="$3" base patch i=0
    base="$(json "print(d['$name']['base_commit'])")"
    git clone -q --no-checkout "$REPOS_DIR/$name" "$RUN/$dir" || { fail "cannot clone $name"; return 1; }
    git -C "$RUN/$dir" checkout -q --detach "$base" || { fail "$name has no commit $base"; return 1; }
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$i" -lt "$count" ]] || break
        git -C "$RUN/$dir" "${GIT_ID[@]}" am -q --committer-date-is-author-date --whitespace=nowarn "$OUT/$patch" ||
            { fail "cannot apply $patch"; return 1; }
        i=$((i + 1))
    done
}

# clones_for NAME SHORT COUNT: clones SHORT-0 (base) to SHORT-COUNT (all patches)
clones_for() {
    local n
    for ((n = 0; n <= $3; n++)); do clone_at "$1" "$2-$n" "$n" || return 1; done
}

# check_trees NAME DIR: every commit, tree and subject after a patch is the one in trees.json
check_trees() {
    local name="$1" dir="$2" want got n count
    count="$(json "print(len(d['$name']['commits']))")"
    for ((n = 1; n <= count; n++)); do
        want="$(json "print(d['$name']['commits'][$n - 1]['tree'])")"
        got="$(git -C "$RUN/$dir" rev-parse "HEAD~$((count - n))^{tree}")"
        if [[ "$want" == "$got" ]]; then
            ok "$name: tree after patch $n is $got"
        else
            fail "$name: tree after patch $n is $got, trees.json has $want"
        fi
        want="$(json "print(d['$name']['commits'][$n - 1]['commit'])")"
        got="$(git -C "$RUN/$dir" rev-parse "HEAD~$((count - n))")"
        [[ "$want" == "$got" ]] || fail "$name: commit after patch $n is $got, trees.json has $want"
        want="$(json "print(d['$name']['commits'][$n - 1]['subject'])")"
        got="$(git -C "$RUN/$dir" log -1 --format=%s "HEAD~$((count - n))")"
        [[ "$want" == "$got" ]] || fail "$name: subject of patch $n is '$got', trees.json has '$want'"
    done
    want="$(json "print(d['$name']['head_tree'])")"
    got="$(git -C "$RUN/$dir" rev-parse 'HEAD^{tree}')"
    if [[ "$want" == "$got" ]]; then ok "$name: head tree $got"; else fail "$name: head tree $got, trees.json has $want"; fi
    want="$(json "print(d['$name']['head_commit'])")"
    got="$(git -C "$RUN/$dir" rev-parse HEAD)"
    if [[ "$want" == "$got" ]]; then ok "$name: head commit $got"; else fail "$name: head commit $got, trees.json has $want"; fi
}

# check_authors NAME DIR: author of every commit, and no Co-authored-by or Signed-off-by
check_authors() {
    local name="$1" dir="$2" base bad=0 who
    base="$(json "print(d['$name']['base_commit'])")"
    who="$(git -C "$RUN/$dir" log --format='%an <%ae>' "$base..HEAD" | sort -u)"
    [[ "$who" == "$AUTHOR" ]] || { fail "$name: authors are $who"; bad=1; }
    if git -C "$RUN/$dir" log --format=%B "$base..HEAD" | grep -qiE '^(co-authored-by|signed-off-by):'; then
        fail "$name: a commit message has a Co-authored-by or Signed-off-by trailer"
        bad=1
    fi
    [[ "$bad" -eq 0 ]] && ok "$name: every commit is by $AUTHOR and has no Co-authored-by or Signed-off-by trailer"
}

# check_patch_files NAME DIR: format-patch of the applied patches gives the files in patches/
check_patch_files() {
    local name="$1" dir="$2" base
    base="$(json "print(d['$name']['base_commit'])")"
    mkdir "$RUN/fp-$dir"
    git -C "$RUN/$dir" format-patch -q --zero-commit --no-signature -o "$RUN/fp-$dir" "$base..HEAD"
    if diff -r "$RUN/fp-$dir" "$OUT/patches/$name" > /dev/null; then
        ok "$name: git format-patch gives back the files in patches/ byte for byte"
    else
        fail "$name: git format-patch differs from patches/$name"
    fi
}

# run_harness LABEL HARNESS DIR EXPECTED: the cases of the harness that fail are
# the ones in EXPECTED (names, sorted, each followed by ;)
run_harness() {
    local label="$1" harness="$2" dir="$3" want="$4" log got passed
    log="$RUN/log-$RANDOM"
    QUBES_CORE_ADMIN_DIR="$CORE_ADMIN" python3 -W ignore "$harness" "$RUN/$dir" > "$log" 2> "$log.err"
    if grep -q Traceback "$log.err" || ! grep -qE '^(PASS|FAIL) ' "$log"; then
        fail "$label: the harness did not run"
        tail -n 5 "$log.err"
        return
    fi
    if grep -q '^SKIP' "$log"; then
        skip "$label: $(grep '^SKIP' "$log" | head -n 1)"
        return
    fi
    got="$(sed -n 's/^FAIL //p' "$log" | sort | tr '\n' ';')"
    passed="$(grep -c '^PASS' "$log")"
    if [[ "$got" == "$want" ]]; then
        ok "$label: $(grep -c '^FAIL' "$log") cases fail, $passed pass, as expected"
        sed -n 's/^FAIL /      fails: /p' "$log" | sort
    else
        fail "$label: failing cases are '$got', expected '$want'"
    fi
}

# findings_not_worse DIR_BEFORE DIR_AFTER ARGS...: no more findings than before
findings_not_worse() {
    local before="$1" after="$2" b a
    shift 2
    b="$(cd "$RUN/$before" && shellcheck "$@" 2>&1 | grep -c '^In ')"
    a="$(cd "$RUN/$after" && shellcheck "$@" 2>&1 | grep -c '^In ')"
    if [[ "$a" -le "$b" ]]; then ok "shellcheck $*: $b findings before, $a after"; else fail "shellcheck $*: $b findings before, $a after"; fi
}

section "qubes-core-admin-addon-bridge-device"
N=qubes-core-admin-addon-bridge-device
clones_for $N ad 6 || true
if [[ -d "$RUN/ad-6" ]]; then
    check_trees $N ad-6
    check_authors $N ad-6
    check_patch_files $N ad-6
    run_harness 'qubes-core-admin-addon-bridge-device: base' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-0 'ask-to-attach: 0 bridge attached at spawn;ask-to-attach: the bridge is not attached when the user refuses;ask-to-attach: the user is asked once and the bridge is attached after confirming;ask-to-attach: the user is not asked about a bridge that is not published;assign: the required mode is accepted for a bridge;check_ip: an IPv6 address is refused;check_mac: hyphens, mixed separators and a trailing newline are refused;check_netmask: a netmask is accepted;check_netmask: a prefix length and a host mask are refused;check_netmask: an address that is not a netmask is refused;device-pre-attach: a gateway without an address is refused with QubesValueError, writing nothing;device-pre-attach: a netmask without an address is refused with QubesValueError, writing nothing;device-pre-attach: an IPv6 address and netmask is refused with QubesValueError, writing nothing;device-pre-attach: an UnknownDevice is refused;device-pre-attach: an address without a netmask is refused with QubesValueError, writing nothing;domain-qdb-create: both bridges named br0 get their addresses;interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend;required: a backend qube that does not exist stops the start;required: a bridge that dom0 does not publish stops the start;required: a bridge that never appears stops the start;spawn: an assigned bridge that dom0 does not publish is not attached;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 1 (attach only bridges that the backend publishes)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-1 'ask-to-attach: 0 bridge attached at spawn;ask-to-attach: the bridge is not attached when the user refuses;ask-to-attach: the user is asked once and the bridge is attached after confirming;assign: the required mode is accepted for a bridge;check_ip: an IPv6 address is refused;check_mac: hyphens, mixed separators and a trailing newline are refused;check_netmask: a netmask is accepted;check_netmask: a prefix length and a host mask are refused;check_netmask: an address that is not a netmask is refused;device-pre-attach: a gateway without an address is refused with QubesValueError, writing nothing;device-pre-attach: a netmask without an address is refused with QubesValueError, writing nothing;device-pre-attach: an IPv6 address and netmask is refused with QubesValueError, writing nothing;device-pre-attach: an address without a netmask is refused with QubesValueError, writing nothing;domain-qdb-create: both bridges named br0 get their addresses;interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend;required: a backend qube that does not exist stops the start;required: a bridge that dom0 does not publish stops the start;required: a bridge that never appears stops the start;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 2 (ask before attaching ask-to-attach bridges)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-2 'assign: the required mode is accepted for a bridge;check_ip: an IPv6 address is refused;check_mac: hyphens, mixed separators and a trailing newline are refused;check_netmask: a netmask is accepted;check_netmask: a prefix length and a host mask are refused;check_netmask: an address that is not a netmask is refused;device-pre-attach: a gateway without an address is refused with QubesValueError, writing nothing;device-pre-attach: a netmask without an address is refused with QubesValueError, writing nothing;device-pre-attach: an IPv6 address and netmask is refused with QubesValueError, writing nothing;device-pre-attach: an address without a netmask is refused with QubesValueError, writing nothing;domain-qdb-create: both bridges named br0 get their addresses;interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend;required: a backend qube that does not exist stops the start;required: a bridge that dom0 does not publish stops the start;required: a bridge that never appears stops the start;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 3 (stop the start when a required bridge is missing)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-3 'check_ip: an IPv6 address is refused;check_mac: hyphens, mixed separators and a trailing newline are refused;check_netmask: a netmask is accepted;check_netmask: a prefix length and a host mask are refused;check_netmask: an address that is not a netmask is refused;device-pre-attach: a gateway without an address is refused with QubesValueError, writing nothing;device-pre-attach: a netmask without an address is refused with QubesValueError, writing nothing;device-pre-attach: an IPv6 address and netmask is refused with QubesValueError, writing nothing;device-pre-attach: an address without a netmask is refused with QubesValueError, writing nothing;domain-qdb-create: both bridges named br0 get their addresses;interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 4 (validate bridge ip options before writing to qubesdb)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-4 'domain-qdb-create: both bridges named br0 get their addresses;interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;list-attached: a bridge of dom0 (no backenddomain element) is listed with its backend;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 5 (track dom0 bridges and same-named bridges of two backends)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-5 'interfaces: a bridge does not have the interface of a block device;interfaces: denying block devices does not match a bridge;interfaces: the encoding of a bridge is not read back as a block device;'
    run_harness 'qubes-core-admin-addon-bridge-device: after patch 6 (do not give a bridge the interface of a block device)' "$OUT/harnesses/qubes-core-admin-addon-bridge-device/harness.py" ad-6 ''
    python3 -m py_compile "$RUN/ad-6/qubesbridgedevice/__init__.py" && ok "ad: qubesbridgedevice/__init__.py compiles"
    if command -v black > /dev/null; then
        (cd "$RUN/ad-6" && black -l 80 --check qubesbridgedevice > /dev/null 2>&1) && ok "ad: black -l 80 is clean" || fail "ad: black -l 80 reports a change"
    else skip "ad: black is not installed"; fi
    if command -v pylint > /dev/null; then
        (cd "$RUN/ad-6" && PYTHONPATH="$CORE_ADMIN" pylint --rcfile=.pylintrc qubesbridgedevice 2>&1 | grep -q 'rated at 10.00/10') && ok "ad: pylint rates 10.00/10" || fail "ad: pylint is below 10.00/10"
    else skip "ad: pylint is not installed"; fi
fi

section "qubes-core-agent-linux-addon-bridge-device"
N=qubes-core-agent-linux-addon-bridge-device
clones_for $N ag 7 || true
if [[ -d "$RUN/ag-7" ]]; then
    check_trees $N ag-7
    check_authors $N ag-7
    check_patch_files $N ag-7
    run_harness 'qubes-core-agent-linux-addon-bridge-device: base' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-0 'deb: network-manager ships the pre-up.d hook;deb: the package depends on nftables and iproute2;deb: the systemd package enables qubes-publish-bridges.service;harden-bridge: DHCPv6 is rate limited;harden-bridge: ICMPv6 rules match the upper protocol, not the first header;harden-bridge: VLAN tagged frames (802.1Q and 802.1ad) are dropped;harden-bridge: a failed ip command makes it exit non-zero;harden-bridge: br-dev, lan0 and dmz0 are all in the forward set;harden-bridge: nothing is set up after a failed ip command;harden-bridge: router redirects (137) are dropped with RS and RA;harden-bridge: the forward rule does not match the name prefix br-;make install: harden-bridge is linked into pre-up.d;publish-bridge: --all exits non-zero when a bridge was not hardened;publish-bridge: when hardening fails on an up event, lan0 is not published;publish-bridge: when hardening fails, lan0 is not published;publish-bridge: when hardening is missing, lan0 is not published;rpm: network-manager ships the pre-up.d hook;rpm: the package requires nftables and iproute;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 1 (stop harden-bridge on the first failed step)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-1 'deb: network-manager ships the pre-up.d hook;deb: the package depends on nftables and iproute2;deb: the systemd package enables qubes-publish-bridges.service;harden-bridge: DHCPv6 is rate limited;harden-bridge: ICMPv6 rules match the upper protocol, not the first header;harden-bridge: VLAN tagged frames (802.1Q and 802.1ad) are dropped;harden-bridge: br-dev, lan0 and dmz0 are all in the forward set;harden-bridge: router redirects (137) are dropped with RS and RA;harden-bridge: the forward rule does not match the name prefix br-;make install: harden-bridge is linked into pre-up.d;publish-bridge: --all exits non-zero when a bridge was not hardened;publish-bridge: when hardening fails on an up event, lan0 is not published;publish-bridge: when hardening fails, lan0 is not published;publish-bridge: when hardening is missing, lan0 is not published;rpm: network-manager ships the pre-up.d hook;rpm: the package requires nftables and iproute;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 2 (publish only bridges that were hardened)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-2 'deb: network-manager ships the pre-up.d hook;deb: the package depends on nftables and iproute2;deb: the systemd package enables qubes-publish-bridges.service;harden-bridge: DHCPv6 is rate limited;harden-bridge: ICMPv6 rules match the upper protocol, not the first header;harden-bridge: VLAN tagged frames (802.1Q and 802.1ad) are dropped;harden-bridge: br-dev, lan0 and dmz0 are all in the forward set;harden-bridge: router redirects (137) are dropped with RS and RA;harden-bridge: the forward rule does not match the name prefix br-;make install: harden-bridge is linked into pre-up.d;rpm: network-manager ships the pre-up.d hook;rpm: the package requires nftables and iproute;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 3 (filter icmpv6 by the upper protocol and drop vlan frames)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-3 'deb: network-manager ships the pre-up.d hook;deb: the package depends on nftables and iproute2;deb: the systemd package enables qubes-publish-bridges.service;harden-bridge: br-dev, lan0 and dmz0 are all in the forward set;harden-bridge: the forward rule does not match the name prefix br-;make install: harden-bridge is linked into pre-up.d;rpm: network-manager ships the pre-up.d hook;rpm: the package requires nftables and iproute;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 4 (block routing between all hardened bridges)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-4 'deb: network-manager ships the pre-up.d hook;deb: the package depends on nftables and iproute2;deb: the systemd package enables qubes-publish-bridges.service;make install: harden-bridge is linked into pre-up.d;rpm: network-manager ships the pre-up.d hook;rpm: the package requires nftables and iproute;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 5 (depend on nftables and iproute)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-5 'deb: network-manager ships the pre-up.d hook;deb: the systemd package enables qubes-publish-bridges.service;make install: harden-bridge is linked into pre-up.d;rpm: network-manager ships the pre-up.d hook;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 6 (harden bridges before networkmanager brings them up)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-6 'deb: the systemd package enables qubes-publish-bridges.service;'
    run_harness 'qubes-core-agent-linux-addon-bridge-device: after patch 7 (enable qubes-publish-bridges.service in the debian package)' "$OUT/harnesses/qubes-core-agent-linux-addon-bridge-device/harness.py" ag-7 ''
    bash -n "$RUN/ag-7/network/harden-bridge" && bash -n "$RUN/ag-7/network/publish-bridge" && ok "ag: bash -n on both scripts"
    (cd "$RUN/ag-7" && shellcheck -x -e SC1117 network/harden-bridge network/publish-bridge) && ok "ag: shellcheck is clean" || fail "ag: shellcheck reports findings"
fi

section "qubes-tunnel"
N=qubes-tunnel
clones_for $N tn 4 || true
if [[ -d "$RUN/tn-4" ]]; then
    check_trees $N tn-4
    check_authors $N tn-4
    check_patch_files $N tn-4
    run_harness 'qubes-tunnel: base' "$OUT/harnesses/qubes-tunnel/harness.py" tn-0 '10_wg.example: PostUp is removed from the config;10_wg.example: PreUp, PreDown, PostDown, SaveConfig and Table are removed from the config;10_wg.example: postup in lower case is removed from the config;10_wg.example: set_dns() passes every DNS server of wg-quick;rpm %preun on upgrade: the service stays enabled;tunnel-restrict-firewall: ip6tables drops input from qtunnel;tunnel-restrict-firewall: iptables drops input from qtunnel;'
    run_harness 'qubes-tunnel: after patch 1 (filter postup and similar from wireguard configs)' "$OUT/harnesses/qubes-tunnel/harness.py" tn-1 '10_wg.example: set_dns() passes every DNS server of wg-quick;rpm %preun on upgrade: the service stays enabled;tunnel-restrict-firewall: ip6tables drops input from qtunnel;tunnel-restrict-firewall: iptables drops input from qtunnel;'
    run_harness 'qubes-tunnel: after patch 2 (drop input from the wireguard interface too)' "$OUT/harnesses/qubes-tunnel/harness.py" tn-2 '10_wg.example: set_dns() passes every DNS server of wg-quick;rpm %preun on upgrade: the service stays enabled;'
    run_harness 'qubes-tunnel: after patch 3 (pass all wireguard dns servers to qtunnel-connect)' "$OUT/harnesses/qubes-tunnel/harness.py" tn-3 'rpm %preun on upgrade: the service stays enabled;'
    run_harness 'qubes-tunnel: after patch 4 (keep qubes-tunnel.service enabled on upgrade)' "$OUT/harnesses/qubes-tunnel/harness.py" tn-4 ''
    sh -n "$RUN/tn-4/qtunnel-setup" && sh -n "$RUN/tn-4/tunnel-restrict-firewall" && bash -n "$RUN/tn-4/qtunnel-connect" && ok "tn: sh -n and bash -n"
    findings_not_worse tn-0 tn-4 -s sh qtunnel-setup tunnel-restrict-firewall
fi

section "qubes-app-split-git"
N=qubes-app-split-git
clones_for $N sg 3 || true
if [[ -d "$RUN/sg-3" ]]; then
    check_trees $N sg-3
    check_authors $N sg-3
    check_patch_files $N sg-3
    run_harness 'qubes-app-split-git: base' "$OUT/harnesses/qubes-app-split-git/harness.py" sg-0 'fetch: a commit that holds the content of a signed tag is refused;fetch: a signed tag and its commit are stored;git.Fetch: a branch name is refused;git.Fetch: a file of a private branch is refused;git.Fetch: a short id is refused;git.Fetch: a staged file is refused;git.Fetch: an id in upper case is refused;git.Fetch: an id without a newline gives the tag;list: a commit that the tag does not name is refused;verify_tag: a signed tag followed by a second signature block is rejected;verify_tag: a signed tag followed by other data is rejected;verify_tag: a tag without the end of the signature is rejected;'
    run_harness 'qubes-app-split-git: after patch 1 (reject data after the signature of a tag)' "$OUT/harnesses/qubes-app-split-git/harness.py" sg-1 'fetch: a commit that holds the content of a signed tag is refused;fetch: a signed tag and its commit are stored;git.Fetch: a branch name is refused;git.Fetch: a file of a private branch is refused;git.Fetch: a short id is refused;git.Fetch: a staged file is refused;git.Fetch: an id in upper case is refused;git.Fetch: an id without a newline gives the tag;list: a commit that the tag does not name is refused;'
    run_harness 'qubes-app-split-git: after patch 2 (serve only object ids from git.fetch)' "$OUT/harnesses/qubes-app-split-git/harness.py" sg-2 'fetch: a commit that holds the content of a signed tag is refused;list: a commit that the tag does not name is refused;'
    run_harness 'qubes-app-split-git: after patch 3 (check the tag object before listing or fetching it)' "$OUT/harnesses/qubes-app-split-git/harness.py" sg-3 ''
    python3 -m py_compile "$RUN/sg-3/git-remote-qrexec" && sh -n "$RUN/sg-3/qubes-rpc/git.Fetch" && ok "sg: git-remote-qrexec compiles, git.Fetch passes sh -n"
    (cd "$RUN/sg-3" && shellcheck qubes-rpc/git.Fetch) && ok "sg: shellcheck of git.Fetch is clean" || fail "sg: shellcheck of git.Fetch reports findings"
fi

section "securedrop-workstation-keyring"
N=securedrop-workstation-keyring
clones_for $N kr 3 || true
if [[ -d "$RUN/kr-3" ]]; then
    check_trees $N kr-3
    check_authors $N kr-3
    check_patch_files $N kr-3
    run_harness 'securedrop-workstation-keyring: base' "$OUT/harnesses/securedrop-workstation-keyring/harness.py" kr-0 'check-signing-key-expiry.py: expired subkey is rejected;check-signing-key-expiry.py: revoked key is rejected;check-signing-key-expiry.py: revoked subkey is rejected;check-signing-key-expiry.py: rotated key whose valid signing subkey expires within 180 days is rejected;check-signing-key-expiry.py: subkey that expires within 180 days is rejected;keys.yml: a revoked key is rejected;keys.yml: a revoked subkey is rejected;keys.yml: an expired subkey is rejected;make prepare: no numbered copy is left;make prepare: the second download replaces the keys file;upgrade: one timer runs the purge and the import;upgrade: the key is installed afterwards;'
    run_harness 'securedrop-workstation-keyring: after patch 1 (import the new key only after the old one is gone)' "$OUT/harnesses/securedrop-workstation-keyring/harness.py" kr-1 'check-signing-key-expiry.py: expired subkey is rejected;check-signing-key-expiry.py: revoked key is rejected;check-signing-key-expiry.py: revoked subkey is rejected;check-signing-key-expiry.py: rotated key whose valid signing subkey expires within 180 days is rejected;check-signing-key-expiry.py: subkey that expires within 180 days is rejected;keys.yml: a revoked key is rejected;keys.yml: a revoked subkey is rejected;keys.yml: an expired subkey is rejected;make prepare: no numbered copy is left;make prepare: the second download replaces the keys file;'
    run_harness 'securedrop-workstation-keyring: after patch 2 (overwrite the downloaded qubes keys file)' "$OUT/harnesses/securedrop-workstation-keyring/harness.py" kr-2 'check-signing-key-expiry.py: expired subkey is rejected;check-signing-key-expiry.py: revoked key is rejected;check-signing-key-expiry.py: revoked subkey is rejected;check-signing-key-expiry.py: rotated key whose valid signing subkey expires within 180 days is rejected;check-signing-key-expiry.py: subkey that expires within 180 days is rejected;keys.yml: a revoked key is rejected;keys.yml: a revoked subkey is rejected;keys.yml: an expired subkey is rejected;'
    run_harness 'securedrop-workstation-keyring: after patch 3 (check subkeys and revocation of the signing key)' "$OUT/harnesses/securedrop-workstation-keyring/harness.py" kr-3 ''
    python3 -m py_compile "$RUN/kr-3/scripts/check-signing-key-expiry.py" && ok "kr: check-signing-key-expiry.py compiles"
    sed -e 's/@VERSION@/0.3.0/; s/@REL@/1/; s/@CHANGELOG@/* Thu Dec 31 2026 A - 0.3.0-1\n- x/' "$RUN/kr-3/rpm_spec/securedrop-workstation-keyring.spec.in" > "$RUN/kr.spec"
    rpmspec -P "$RUN/kr.spec" > /dev/null && ok "kr: rpmspec parses the spec" || fail "kr: rpmspec cannot parse the spec"
fi

section "result"
if [[ "$FAILURES" -eq 0 ]]; then
    echo "ALL CHECKS PASSED"
    exit 0
fi
echo "$FAILURES CHECKS FAILED"
exit 1
