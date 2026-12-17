# Sourced by the SG11398 scripts in dom0 of the bare-metal test host.
# Throwaway qubes: the backend (vault), client A (the compromised client),
# client B (another client of the same backend); one template per build.
D=/root/e2e/SG11398B
V=e2e-sg11398-vault
A=e2e-sg11398-cla
B=e2e-sg11398-clb
tpl() { echo "e2e-sg11398-$1"; }
say() { echo; echo "### $*"; }

header() {
    echo "date: $(date -u +%FT%TZ)  dom0 boot_id: $(cat /proc/sys/kernel/random/boot_id)"
    echo "dom0: $(uname -r), $(xl info | awk '/^xen_version/{print "Xen " $3}'), KSM run=$(cat /sys/kernel/mm/ksm/run)"
    echo "dom0 packages: $(rpm -q qubes-core-dom0 qubes-gpg-split-dom0 | tr '\n' ' ')"
}

# Point the three qubes at the templates of two builds (backend, clients).
use_builds() {
    qvm-shutdown --wait --quiet "$V" "$A" "$B" 2>/dev/null
    qvm-prefs "$V" template "$(tpl "$1")"
    qvm-prefs "$A" template "$(tpl "$2")"
    qvm-prefs "$B" template "$(tpl "$2")"
    qvm-start --quiet "$V" "$A" "$B"
    allow_clients
    for q in "$V" "$A" "$B"; do
        printf '%-8s %s\n' "$(role "$q"):" "$(qvm-run -q -p "$q" 'rpm -q qubes-gpg-split gnupg2 | tr "\n" " "; sha256sum /usr/lib/qubes-gpg-split/gpg-server /usr/bin/qubes-gpg-client /usr/bin/qubes-gpg-client-wrapper | cut -c1-12 | tr "\n" " "')"
    done
}

role() {
    case "$1" in
        "$V") echo backend ;;
        "$A") echo "client A" ;;
        "$B") echo "client B" ;;
        *) echo "$1" ;;
    esac
}

# A fresh backend keyring: its own key and the third party's public key,
# with no trust set for the third party key.
vault_reset() {
    qvm-run -q -p "$V" 'gpgconf --kill all; rm -rf ~/.gnupg; gpg --batch --pinentry-mode loopback --passphrase "" --quick-gen-key "Vault Owner <vault@e2e.test>" default default never 2>/dev/null; gpg --batch --import 2>/dev/null' < "$D/third-party.pub"
    OWN=$(qvm-run -q -p "$V" 'gpg --with-colons -k vault@e2e.test | awk -F: "\$1==\"fpr\"{print \$10; exit}"')
    allow_clients
}

# The backend asks the user once per client and keeps the answer in /run,
# which a restart empties; answer that ahead of time.
allow_clients() {
    qvm-run -q -u root -p "$V" "mkdir -p /run/qubes-gpg-split; for c in $A $B; do touch -d '+1 day' /run/qubes-gpg-split/stat.\$c; done; chown -R user: /run/qubes-gpg-split"
}

# What another client sees: client B checks the third party's signature.
verify_b() {
    echo '$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"'
    qvm-run -q -p "$B" 'qubes-gpg-client --status-fd 1 --verify < ~/signed-by-third-party.asc 2>/dev/null | grep -E "GOODSIG|TRUST_"; echo "(exit ${PIPESTATUS[0]})"'
}

# The backend's own view of the third party key (field 2: validity).
vault_view() {
    echo '$ [backend] gpg --with-colons --list-keys <third party key> | grep ^pub'
    qvm-run -q -p "$V" "gpg --batch --with-colons --list-keys $TP 2>/dev/null | grep ^pub"
}
