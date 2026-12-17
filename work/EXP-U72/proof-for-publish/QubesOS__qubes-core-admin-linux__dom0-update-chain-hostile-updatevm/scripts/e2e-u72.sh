#!/bin/bash
# Run as root in the lab's dom0: e2e-u72.sh <phase>
#   env       versions, keys, settings
#   real      must-keep-working runs with the real UpdateVM (sys-firewall)
#   standin   create and fill the stand-in UpdateVM, switch the global UpdateVM to it
#   hostile   dom0 update cases served by the stand-in
#   template  qvm-template cases served by the stand-in
#   restore   switch back to sys-firewall, remove the stand-in
set -uo pipefail
PHASE=${1:?phase}
W=/root/exp-u72
SV=standin-updatevm
REAL=sys-firewall
U=/var/lib/qubes/updates
HOSTPORT=${HOSTPORT:-18472}
mkdir -p "$W"
exec > >(tee -a "$W/$PHASE.log") 2>&1

hdr() { echo; echo "=== $*"; }
qlog() { echo "/var/log/qubes/qrexec.$1.log"; }
mark() { wc -l < "$(qlog "$1")" 2>/dev/null || echo 0; }
since() {
    tail -n +"$(( $2 + 1 ))" "$(qlog "$1")" 2>/dev/null |
        grep -vE 'notifcation daemon|notification-proxy|RUST_BACKTRACE|^$' | tail -n 15 | sed 's/^/    qrexec log | /'
}
state() {
    echo "  $U/rpm: $(ls -A "$U/rpm" 2>/dev/null | head -c 400 | tr '\n' ' ')"
    echo "  $U/repodata: $([ -f "$U/repodata/repomd.xml" ] && echo "repomd.xml present" || echo absent)"
    if [ -s "$U/errors" ]; then sed 's/^/  errors | /' "$U/errors" | cut -c1-300; else echo "  errors: none"; fi
    echo "  leftover /var/tmp/qubes-updates-tmp*: $(ls -d /var/tmp/qubes-updates-tmp* 2>/dev/null | wc -l)"
    echo "  files named escape.rpm/inner.rpm anywhere under /var /tmp /root: $(find /var /tmp /root -xdev \( -name escape.rpm -o -name inner.rpm \) 2>/dev/null | wc -l)"
}
clean() { rm -rf "$U/rpm" "$U/repodata" "$U/errors"; }
sv() { qvm-run -q --pass-io "$SV" "$1"; }
mode() { sv "echo '$1' > /tmp/u72/mode"; }
tmode() { sv "echo '$1' > /tmp/u72/tmode"; }
dom0_update() {
    local m rc
    m=$(mark "$(qubes-prefs updatevm)")
    echo "  \$ qubes-dom0-update $*"
    timeout 2400 qubes-dom0-update "$@" < /dev/null > "$W/out" 2>&1; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 30 | cut -c1-240 | sed 's/^/    | /'
    echo "  exit: $rc"
    state
    since "$(qubes-prefs updatevm)" "$m"
}
pkgs() { rpm -q "$@" 2>&1 | sed 's/^/  rpm -q | /'; }

env_info() {
    hdr "environment"
    echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
    echo "private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM off at L0 (host ksm run=0)"
    cat /etc/qubes-release
    xl info | grep -E '^(xen_version|xen_commandline)' | cut -c1-200
    echo "dom0 kernel: $(uname -r)"
    echo "updatevm: $(qubes-prefs updatevm)"
    pkgs qubes-core-dom0-linux qubes-core-admin-client python3-qubesadmin qubes-rpm-oxide rpm dnf5 libdnf5 \
        createrepo_c drpm qubes-release qubes-core-dom0 qubes-utils qubes-repo-templates xen-hypervisor
    echo "keys in dom0's RPM database:"
    rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort
    sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates /usr/libexec/qubes/qfile-dom0-unpacker \
        /usr/bin/rpmcanon /usr/lib/python3*/site-packages/qubesadmin/tools/qvm_template.py \
        /usr/lib/python3*/site-packages/qubesadmin/tools/qvm_template_postprocess.py 2>&1 | sed 's/^/  /'
    rpm -V qubes-core-dom0-linux qubes-core-admin-client python3-qubesadmin qubes-rpm-oxide && echo "rpm -V: clean"
    dnf5 --dump-main-config 2>/dev/null | grep -E '^(obsoletes|best|allow_vendor_change|protected_packages|deltarpm) ' | sed 's/^/  dnf5 | /'
    qvm-ls --raw-data --fields name,class,state,template,netvm | sed 's/^/  /'
}

case "$PHASE" in
env)
    env_info ;;
real)
    env_info
    hdr "R1 must-keep-working: normal qubes-dom0-update through the real UpdateVM ($REAL), security-testing enabled"
    qubes-prefs updatevm "$REAL"
    clean
    dom0_update -y --enablerepo=qubes-dom0-security-testing
    pkgs qubes-core-dom0-linux qubes-core-admin-client qubes-rpm-oxide
    hdr "R1b: install openssh-server through the real UpdateVM (lab transport)"
    dom0_update -y openssh-server
    systemctl restart lab-virtio-sshd.service 2>&1 | tail -2
    hdr "R2 must-keep-working: qvm-template install debian-13-minimal from the real repositories"
    timeout 1500 qvm-template install --keep-cache debian-13-minimal < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 12 | sed 's/^/    | /'
    qvm-features debian-13-minimal | grep -E '^template-(name|version|release|reponame|buildtime)' | sed 's/^/  feature | /'
    qvm-start debian-13-minimal && qvm-run -p debian-13-minimal 'cat /etc/debian_version; uname -r' | sed 's/^/  in template | /'
    qvm-shutdown --wait debian-13-minimal
    env_info ;;
standin)
    hdr "stand-in UpdateVM"
    qvm-check -q "$SV" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red "$SV"
    qvm-prefs "$SV" netvm "$REAL"
    qvm-start --skip-if-running "$SV"
    qvm-run -q -u root "$SV" 'mkdir -p /tmp/u72 && chmod 777 /tmp/u72'
    for f in sender.py fake-download.sh fake-repo-query; do sv "cat > /tmp/u72/$f" < "$W/standin/$f"; done
    for f in "$W"/standin/specs/*.json; do sv "cat > /tmp/u72/$(basename "$f")" < "$f"; done
    sv "chmod 755 /tmp/u72/fake-download.sh /tmp/u72/fake-repo-query"
    sv "cd /tmp/u72 && for d in pos old obs bad drpm tpl; do mkdir -p \$d; done && curl -sSf http://10.0.2.2:$HOSTPORT/SHA256SUMS -o SHA256SUMS &&
        while read -r sum f; do curl -sSf http://10.0.2.2:$HOSTPORT/\$f -o \$f || echo fetch-failed \$f; done < SHA256SUMS &&
        sha256sum -c SHA256SUMS | sed 's/^/  stand-in | /'"
    qvm-run -q -u root "$SV" 'mount --bind /tmp/u72/fake-download.sh /usr/lib/qubes/qubes-download-dom0-updates.sh && mount --bind /tmp/u72/fake-repo-query /usr/lib/qubes/qvm-template-repo-query && echo "  stand-in | bind mounts in place"'
    qubes-prefs updatevm "$SV"
    echo "  global updatevm now: $(qubes-prefs updatevm)" ;;
hostile)
    env_info
    before=$(rpm -qa | sort | sha256sum | cut -c1-16)
    echo "  rpm -qa digest before: $before"
    hdr "H0 control: the stand-in serves a Fedora-signed package that dom0 asked for (gpgverify)"
    clean; mode files:pos; dom0_update -y gpgverify
    pkgs gpgverify
    rpm -e gpgverify && echo "  removed gpgverify again"
    hdr "H1: routine update; the stand-in serves older Qubes-signed builds of an installed package"
    pkgs qubes-core-dom0-linux
    clean; mode files:old; dom0_update -y
    pkgs qubes-core-dom0-linux
    hdr "H1b: the user asks for that package; the stand-in still serves only the older builds"
    clean; mode files:old; dom0_update -y qubes-core-dom0-linux
    pkgs qubes-core-dom0-linux
    hdr "H2: routine update; the stand-in adds Fedora's fedora-obsolete-packages (signed, obsoletes retired Fedora packages)"
    clean; mode files:obs; dom0_update -y
    pkgs fedora-obsolete-packages
    hdr "H3: tampered and untrusted-key packages"
    for f in gpgverify-payload-flip.rpm gpgverify-header-flip.rpm lua-5.4.2-1.fc33.x86_64.rpm; do
        sv "rm -rf /tmp/u72/bad1 && mkdir /tmp/u72/bad1 && cp /tmp/u72/bad/$f /tmp/u72/bad1/"
        echo "  -- $f"; clean; mode files:bad1; dom0_update -y
    done
    hdr "H4: a delta RPM named .rpm"
    clean; mode files:drpm; dom0_update -y
    for s in n01-dotdot n02-slash n03-dir n04-symlink n05-fifo n06-repodata n07-dash n08-escape n09-nonutf8 \
             n10-long n11-duplicate n12-count n13-empty n14-truncated n15-mixed; do
        hdr "H5 $s: qfile transfer crafted by the stand-in"
        clean; mode "spec:$s.json"; dom0_update -y
        pkgs gpgverify
    done
    after=$(rpm -qa | sort | sha256sum | cut -c1-16)
    echo "  rpm -qa digest after: $after (before: $before)"
    rpm -V qubes-core-dom0-linux qubes-rpm-oxide && echo "  rpm -V: clean" ;;
template)
    env_info
    hdr "template searches answered by the stand-in"
    old=qubes-template-debian-13-minimal-4.3.0-202510232142.noarch.rpm
    new=qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm
    oldsize=$(sv "stat -c %s /tmp/u72/tpl/$old"); newsize=$(sv "stat -c %s /tmp/u72/tpl/$new")
    now=$(date +%s)
    sv "printf 'qubes-template-debian-12-minimal|0|4.3.0|202512180242|qubes-templates-itl|$newsize|$now|GPLv3+|https://www.qubes-os.org|Debian 12 minimal|Debian 12 minimal template|\n' > /tmp/u72/t1-search.txt"
    sv "printf 'qubes-template-debian-13-minimal|0|4.3.0|209912310000|qubes-templates-itl|$oldsize|$now|GPLv3+|https://www.qubes-os.org|Debian 13 minimal|Debian 13 minimal template|\n' > /tmp/u72/t2-search.txt"
    sv "printf 'qubes-template-../../x|0|4.3.0|1|qubes-templates-itl|1000|$now|GPLv3+|https://www.qubes-os.org|x|x|\n' > /tmp/u72/t3-search.txt"
    qvm-features debian-13-minimal | grep -E '^template-(name|version|release)' | sed 's/^/  before | /'
    hdr "T1: dom0 asks for debian-12-minimal; the stand-in sends the signed debian-13-minimal package"
    tmode "t1-search.txt,tpl/$new"
    timeout 2400 qvm-template --updatevm "$SV" install debian-12-minimal < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 8 | sed 's/^/    | /'
    echo "  debian-12-minimal exists: $(qvm-check -q debian-12-minimal 2>/dev/null && echo yes || echo no)"
    hdr "T2: upgrade; the stand-in claims a newer build and sends the older signed build"
    tmode "t2-search.txt,tpl/$old"
    timeout 2400 qvm-template --updatevm "$SV" upgrade -y debian-13-minimal < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 8 | sed 's/^/    | /'
    qvm-features debian-13-minimal | grep -E '^template-(name|version|release)' | sed 's/^/  after | /'
    hdr "T3: the stand-in answers the search with a path-like template name"
    tmode "t3-search.txt,tpl/$old"
    timeout 600 qvm-template --updatevm "$SV" list --available < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 4 | sed 's/^/    | /'
    sv "cat /tmp/u72/template-calls.log" | sed 's/^/  stand-in | /'
    hdr "T4: a local unsigned template package whose template.conf asks for privileged settings (installed with --nogpgcheck)"
    sed 's/^/  template.conf | /' "$W/tplconf.conf"
    timeout 900 qvm-template install --nogpgcheck --skip-start "$W/tplconf.rpm" < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 8 | sed 's/^/    | /'
    for p in virt_mode kernel autostart provides_network template_for_dispvms netvm default_dispvm qrexec_timeout; do
        echo "  prefs | $p = $(qvm-prefs u72-confcheck "$p" 2>&1)"
    done
    qvm-features u72-confcheck | sed 's/^/  feature | /'
    echo "  global default_dispvm: $(qubes-prefs default_dispvm); default_netvm: $(qubes-prefs default_netvm)"
    qvm-remove -f u72-confcheck 2>&1 | tail -1 ;;
rerun)
    env_info
    sv "cat > /tmp/u72/sender.py" < "$W/standin/sender.py"
    sv "mkdir -p /tmp/u72/pos2 /tmp/u72/pos3 && curl -sSf http://10.0.2.2:$HOSTPORT/pos2/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm -o /tmp/u72/pos2/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm && cp /tmp/u72/obs/fedora-obsolete-packages-41-15.noarch.rpm /tmp/u72/pos3/ && sha256sum /tmp/u72/pos2/*.rpm /tmp/u72/pos3/*.rpm" | sed 's/^/  stand-in | /'
    hdr "H0a control: the user asks for fedora-obsolete-packages (no dependencies); the stand-in serves the signed package"
    clean; mode files:pos3; dom0_update -y fedora-obsolete-packages
    pkgs fedora-obsolete-packages
    rpm -e fedora-obsolete-packages && echo "  removed fedora-obsolete-packages again"
    hdr "H0b control: reinstall of the installed qubes-core-dom0-linux from the copy the stand-in serves"
    before=$(rpm -q --qf '%{INSTALLTIME}' qubes-core-dom0-linux)
    clean; mode files:pos2; dom0_update -y --action=reinstall qubes-core-dom0-linux
    echo "  install time before: $before, after: $(rpm -q --qf '%{INSTALLTIME}' qubes-core-dom0-linux)"
    pkgs qubes-core-dom0-linux
    for s in n14-truncated n15-mixed; do
        hdr "H5 $s (rerun; the sender keeps its side open until the unpacker answers, except for the truncated case)"
        clean; mode "spec:$s.json"; dom0_update -y
        pkgs gpgverify
    done
    hdr "T2 (rerun with --yes before the command): the stand-in claims a newer build and sends the older signed build"
    old=qubes-template-debian-13-minimal-4.3.0-202510232142.noarch.rpm
    tmode "t2-search.txt,tpl/$old"
    qvm-features debian-13-minimal | grep -E '^template-(name|version|release)' | sed 's/^/  before | /'
    timeout 2400 qvm-template --updatevm "$SV" --yes upgrade debian-13-minimal < /dev/null > "$W/out" 2>&1; echo "  exit: $?"
    grep -v '^[[:space:]]*$' "$W/out" | grep -v '%|' | tail -n 8 | sed 's/^/    | /'
    qvm-features debian-13-minimal | grep -E '^template-(name|version|release)' | sed 's/^/  after | /'
    rpm -V qubes-core-dom0-linux qubes-rpm-oxide && echo "  rpm -V: clean" ;;
retry)
    env_info
    tries() {
        local label=$1 want=$2; shift 2
        local i
        for i in 1 2 3; do
            hdr "$label (try $i)"
            clean
            "$@"
            if ! grep -q -E 'vchan connection|mmap failed|SIGPIPE' "$W/out" "$U/errors" 2>/dev/null; then
                return 0
            fi
            echo "  qrexec data connection failed in the lab (see the lines above); restarting the stand-in and retrying"
            qvm-shutdown --wait "$SV"; bash "$W/e2e-u72.sh" standin > /dev/null 2>&1
        done
    }
    h0a() { mode files:pos3; dom0_update -y fedora-obsolete-packages; pkgs fedora-obsolete-packages; rpm -e fedora-obsolete-packages 2>/dev/null && echo "  removed fedora-obsolete-packages again"; }
    qvm-shutdown --wait "$SV"; bash "$W/e2e-u72.sh" standin > /dev/null 2>&1
    sv "mkdir -p /tmp/u72/pos2 /tmp/u72/pos3 && curl -sSf http://10.0.2.2:$HOSTPORT/pos2/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm -o /tmp/u72/pos2/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm && cp /tmp/u72/obs/fedora-obsolete-packages-41-15.noarch.rpm /tmp/u72/pos3/"
    tries "H0a control: fedora-obsolete-packages requested, served by the stand-in" ok h0a
    rpm -V qubes-core-dom0-linux qubes-rpm-oxide && echo "  rpm -V: clean" ;;
restore)
    hdr "restore"
    qubes-prefs updatevm "$REAL"
    echo "  global updatevm: $(qubes-prefs updatevm)"
    qvm-shutdown --wait "$SV" 2>/dev/null; qvm-remove -f "$SV" 2>&1 | tail -1
    clean
    qvm-ls --raw-data --fields name,class,state | sed 's/^/  /' ;;
*)
    echo "unknown phase $PHASE"; exit 2 ;;
esac
