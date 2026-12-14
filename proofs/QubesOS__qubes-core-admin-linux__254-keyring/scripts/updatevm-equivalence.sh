#!/bin/bash
# R1-254-REWORK: does keyring.asc hold exactly the keys of the repositories that the UpdateVM's dnf uses?
# For each qubes-dom0-update command line: qubes-dom0-update's own option loop builds UPDATEVM_OPTS, the key
# export writes keyring.asc (the rework's qubes-export-repo-keys, or export_repo_keys() of bd41250), and the
# UpdateVM's real qubes-download-dom0-updates.sh (release4.3) runs on a copy of the dom0 files made the way
# qubes-dom0-update makes it. A dnf5 wrapper records dnf's repository configuration (--dump-repo-config) for
# the command that script runs. No network here, so that command itself does nothing.
# Run as root in a Fedora container with /w holding the scripts under test and /p qubes-release-4.3-6.
set -u
echo "container: $(. /etc/os-release; echo "$PRETTY_NAME"), $(rpm -q dnf5 rpm)"
sha256sum /w/qubes-dom0-update /w/qubes-export-repo-keys /w/qubes-dom0-update.bd41250 /w/qubes-download-dom0-updates.sh

D=/var/lib/qubes/dom0-updates
K=/etc/pki/rpm-gpg
mkdir -p "$K" /etc/yum/vars "$D" /tmp/bin
rm -f /etc/yum.repos.d/*.repo
for k in qubes-4.3-primary qubes-4.3-unstable qubes-4.4-primary qubes-4.4-unstable fedora-41-test; do
    echo "KEY-$k" > "$K/RPM-GPG-KEY-$k"
done
# dom0 gets $releasever from qubes-release ("system-release(releasever) = 4.3") in its RPM database, and
# the UpdateVM from the copy of that database: register the real qubes-release package in place of
# fedora-release (database only, no files)
rpm -e --nodeps --justdb $(rpm -q --whatprovides 'system-release(releasever)')
rpm -i --nodeps --justdb --replacefiles --nosignature /p/orig-qubes-release-4.3-6.fc41.noarch.rpm
echo "system-release(releasever) provided by: $(rpm -q --whatprovides 'system-release(releasever)')"
# the dom0 repositories in the shape of qubes-release's qubes-dom0.repo and fedora.repo
cat > /etc/yum.repos.d/qubes-dom0.repo <<'EOF'
[fedora]
name=fedora
baseurl=file:///nonexistent/fedora/41
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-test
[qubes-dom0-current]
name=qubes-dom0-current
baseurl=file:///nonexistent/r$releasever/current
enabled=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
[qubes-dom0-current-testing]
name=qubes-dom0-current-testing
baseurl=file:///nonexistent/r$releasever/current-testing
enabled=0
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
[qubes-dom0-unstable]
name=qubes-dom0-unstable
baseurl=file:///nonexistent/r$releasever/unstable
enabled=0
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable
EOF

# UpdateVM side: fakeroot passes through; dnf5 records the configuration of every call except --help
# probes and "clean", which the script runs without the forwarded options
printf '#!/bin/sh\nexec "$@"\n' > /tmp/bin/fakeroot
cat > /tmp/bin/dnf5 <<'EOF'
#!/bin/bash
case " $* " in *" --help "*) exec /usr/bin/dnf5 "$@" ;; esac
[ "$1" = clean ] && exec /usr/bin/dnf5 "$@"
echo "$*" > /tmp/updatevm-cmdline
/usr/bin/dnf5 "$@" --dump-repo-config='*' > /tmp/updatevm-dump.txt 2>/tmp/updatevm-dump.err
exit 0
EOF
chmod 755 /tmp/bin/fakeroot /tmp/bin/dnf5

# enabled repositories -> their key file names, from a --dump-repo-config output
repo_keys() {
    awk '/^======== /{id=$2; gsub(/"/, "", id)} $1=="enabled"{en[id]=$3}
         $1=="gpgkey"{sub(/^[^=]*= */, ""); k[id]=$0}
         END{for (i in en) if (en[i]=="1") { n=split(k[i], a, /[ ,]+/); for (j=1;j<=n;j++) if (a[j]!="") print a[j] } }' |
        sed 's,.*/RPM-GPG-KEY-,,' | sort -u | tr '\n' ' '
}
updatevm_keys() {  # run the UpdateVM script with UPDATEVM_OPTS, as qubes-dom0-update's CMD does
    rm -rf "$D/etc" "$D/usr/lib/sysimage/rpm" /tmp/updatevm-dump.txt /tmp/updatevm-cmdline
    (cd / && tar -c -- usr/lib/sysimage/rpm etc/yum/vars etc/yum.repos.d etc/yum.conf etc/dnf/dnf.conf etc/pki/rpm-gpg/RPM-GPG-KEY-* 2>/dev/null) |
        tar -C "$D" -x
    sed -Ei "s,^([[:space:]]*gpgkey[[:space:]]*=[[:space:]]*file://)(/etc/pki/rpm-gpg/RPM-GPG-KEY-),\\1$D\\2," "$D"/etc/yum.repos.d/*.repo
    PATH=/tmp/bin:$PATH bash /w/qubes-download-dom0-updates.sh --doit --nogui "${UPDATEVM_OPTS[@]}" >/dev/null 2>&1
    if [ -s /tmp/updatevm-dump.txt ]; then repo_keys < /tmp/updatevm-dump.txt
    else echo "(no dump: $(head -c 300 /tmp/updatevm-dump.err 2>/dev/null))"; fi
}
keyring_keys() { if [ -e /tmp/keyring.asc ]; then sed 's/^KEY-//' /tmp/keyring.asc | sort -u | tr '\n' ' '; else echo "(not written)"; fi; }

sed -n '/^PKGS=()$/,/^done$/p' /w/qubes-dom0-update > /tmp/args-rework.sh
sed -n '/^PKGS=()$/,/^done$/p' /w/qubes-dom0-update.bd41250 > /tmp/args-bd41250.sh
sed -n '/^export_repo_keys() {$/,/^}$/p' /w/qubes-dom0-update.bd41250 > /tmp/fn-bd41250.sh
UPDATES_KEYRING=/tmp/keyring.asc
pass=0 fail=0
check() {
    local which rows args=( "$@" )
    echo; echo "--- qubes-dom0-update $*"
    for which in bd41250 rework; do
        rm -f /tmp/keyring.asc
        # qubes-dom0-update's option loop shifts the arguments away
        set -- "${args[@]}"
        . "/tmp/args-$which.sh"
        UPDATEVM_OPTS=( "--exclude=qubes-template-*" "${UPDATEVM_OPTS[@]}" )
        if [ "$which" = bd41250 ]; then
            ( . /tmp/fn-bd41250.sh; export_repo_keys ) 2>/dev/null
        else
            bash /w/qubes-export-repo-keys /tmp/keyring.asc "${UPDATEVM_OPTS[@]}" 2>/dev/null
        fi
        k=$(keyring_keys)
        if [ "$which" = bd41250 ]; then
            u=$(updatevm_keys)
            echo "  UpdateVM's dnf:  $(cat /tmp/updatevm-cmdline 2>/dev/null | sed 's,/var/lib/qubes/dom0-updates,<D>,g')"
            echo "  its repositories' keys:  $u"
        fi
        if [ "$k" = "$u" ]; then rows="match"; [ "$which" = rework ] && pass=$((pass + 1))
        else rows="MISMATCH"; [ "$which" = rework ] && fail=$((fail + 1)); fi
        printf '  keyring.asc, %-8s %-40s %s\n' "$which:" "$k" "$rows"
    done
}
# the judge's cases, qubes-dist-upgrade's calls and other option forms
check -y
check --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
check --clean --best --allowerasing --enablerepo=qubes-dom0-current-testing -y --action=update --releasever=4.4 qubes-release
check --repo=qubes-dom0-unstable
check --repoid=qubes-dom0-unstable
check --setopt=qubes-dom0-unstable.enabled=1
check --enablerepo=qubes-dom0-unstable
check --enablerepo=qubes-dom0-unstable --setopt=qubes-dom0-unstable.enabled=0
check --disablerepo=qubes-dom0-current --enablerepo=qubes-dom0-unstable
check --disablerepo=fedora --enablerepo=qubes-dom0-current-testing -y
check --setvar=releasever=4.4 -y
check --action=install --allowerasing pipewire pipewire-pulseaudio
check --allowerasing --action=swap pipewire pulseaudio
check --best --allowerasing -y --downloadonly --action=distro-sync
check -- --releasever=4.4 qubes-release
echo; echo "rework: $pass of $((pass + fail)) command lines match the UpdateVM's dnf"
