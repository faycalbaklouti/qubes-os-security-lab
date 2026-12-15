#!/bin/bash
# K1a end-to-end test of qubes-yubikey-dom0 (yk-auth) in a real Qubes OS 4.3 dom0.
# Run as root in dom0 under: flock /root/e2e/LOCK bash run.sh
# Uses a dedicated PAM service only (/etc/pam.d/e2e-k1a-yktest); system-auth,
# login, lightdm and the screen locker are not touched.
set -u
D=/root/e2e/K1a
USBVM=e2e-k1a-usb
SVC=e2e-k1a-yktest
KEY=0123456789abcdef0123456789abcdef01234567
NK=$(printf '12345678901234567890' | base32)
DNF="dnf -y -q --disablerepo=* --repofrompath=k1a41,$D/repo41"
say() { echo; echo "### $*"; }

usb() { qvm-run -q -u root -p "$USBVM" "$1"; }
token_none() { usb 'rm -f /usr/local/etc/e2e-*'; }
token_yk()   { token_none; usb "echo $KEY > /usr/local/etc/e2e-yk-key"; }
token_nk()   { token_none; usb "echo $NK > /usr/local/etc/e2e-nk-secret"; }
token_nkreply() { token_none; usb "echo $1 > /usr/local/etc/e2e-nk-reply"; }
reset_cfg() { rm -rf /etc/qubes/yk-keys; cp -a $D/yk/pristine /etc/qubes/yk-keys; sed -i "s/^sys-usb$/$USBVM/" /etc/qubes/yk-keys/vm; }
pam() { # prints granted/denied; full pamtester output goes to the log
    local out rc
    out=$(printf '%s\n' "$1" | timeout 60 pamtester -v "$SVC" user authenticate 2>&1); rc=$?
    echo "    pamtester: $(echo "$out" | tail -1)" >&2
    [ $rc -eq 0 ] && echo granted || echo denied
}
row() { printf '%-4s %-62s %s\n' "$1" "$2" "$3"; }

cases() {
    reset_cfg; token_none;                                                  row Y1 "shipped key file (comment only), no YubiKey" "$(pam x)"
    reset_cfg; token_none; echo abc >> /etc/qubes/yk-keys/yk-secret-key.hex;          row Y2 "key 'abc' (odd length), no YubiKey" "$(pam x)"
    reset_cfg; token_none; echo 0xINVALIDHEX >> /etc/qubes/yk-keys/yk-secret-key.hex; row Y3 "key '0xINVALIDHEX', no YubiKey" "$(pam x)"
    reset_cfg; token_none; echo secret >> /etc/qubes/yk-keys/login-pass;              row Y4 "shipped key file, login-pass set, right password, no YubiKey" "$(pam secret)"
    reset_cfg; token_yk;   echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex;         row Y5 "valid key, YubiKey present" "$(pam x)"
    reset_cfg; token_yk;   echo $KEY | sed 's/../& /g' >> /etc/qubes/yk-keys/yk-secret-key.hex; row Y6 "valid key in 'AA BB CC' form, YubiKey present" "$(pam x)"
    reset_cfg; token_none; echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex;         row Y7 "valid key, no YubiKey" "$(pam x)"
    reset_cfg; token_yk;   echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; echo secret >> /etc/qubes/yk-keys/login-pass; row Y8 "valid key, YubiKey present, login-pass, right password" "$(pam secret)"
    reset_cfg; token_yk;   echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; echo secret >> /etc/qubes/yk-keys/login-pass; row Y9 "valid key, YubiKey present, login-pass, wrong password" "$(pam wrong)"
    reset_cfg; token_nkreply 00000000; echo '!!!!' > /etc/qubes/yk-keys/nk-hotp-secret; row N1 "NitroKey secret invalid, USB qube replies 00000000" "$(pam x)"
    reset_cfg; token_none; echo '!!!!' > /etc/qubes/yk-keys/nk-hotp-secret;          row N2 "NitroKey secret invalid, no reply" "$(pam x)"
    reset_cfg; token_nk;   echo "$NK" > /etc/qubes/yk-keys/nk-hotp-secret;           row N3 "NitroKey valid secret, right OTP (counter 1)" "$(pam x)"
    row N3b "dom0 counter after N3" "$(grep -v '^#' /etc/qubes/yk-keys/nk-hotp-counter 2>/dev/null)"
    row N4 "NitroKey valid secret, next OTP (counter 2)" "$(pam x)"
    reset_cfg; token_nkreply 12345678; echo "$NK" > /etc/qubes/yk-keys/nk-hotp-secret; row N5 "NitroKey valid secret, wrong OTP" "$(pam x)"
    say "CLI transcript: shipped key file, no YubiKey"
    reset_cfg; token_none
    echo '$ grep -v "^#" /etc/qubes/yk-keys/yk-secret-key.hex | wc -c'; grep -v '^#' /etc/qubes/yk-keys/yk-secret-key.hex | wc -c
    echo '$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"'
    echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
}

say "environment"
date -u; uname -r; cat /etc/qubes-release; xl info | grep -E '^xen_(major|minor|extra)'
rpm -q qubes-core-dom0 pam openssl xxd
echo "USB-role qube: $USBVM ($(qvm-prefs $USBVM template), netvm='$(qvm-prefs $USBVM netvm)')"
test -e /etc/pam.d/$SVC && { echo "ERROR $SVC exists"; exit 1; }
rpm -q qubes-yubikey-dom0 pamtester

say "install pamtester (Fedora 41 package) and the shipped qubes-yubikey-dom0 1.3.1-1.fc41 from yum.qubes-os.org r4.3 (signature checked)"
$DNF --setopt=k1a41.gpgcheck=1 install pamtester qubes-yubikey-dom0-1.3.1-1.fc41 || exit 1
rpm -q pamtester qubes-yubikey-dom0; rpm -qi qubes-yubikey-dom0 | grep -E '^(Signature|Build Host)'
sha256sum /usr/bin/yk-auth
rm -rf $D/yk/pristine; cp -a /etc/qubes/yk-keys $D/yk/pristine
printf 'auth include yubikey\nauth required pam_deny.so\naccount required pam_permit.so\n' > /etc/pam.d/$SVC
echo "/etc/pam.d/$SVC:"; cat /etc/pam.d/$SVC; echo "/etc/pam.d/yubikey:"; cat /etc/pam.d/yubikey

say "BEFORE (stock yk-auth)"
cases; echo "(vm file used: $(grep -v "^#" /etc/qubes/yk-keys/vm | tr -d "\n"))"

say "install patched build (same spec, upstream da8f9e3 + patch f4dd1e1)"
dnf -y -q --disablerepo='*' install --nogpgcheck $D/out41/qubes-yubikey-dom0-1.3.1-1.e2epatched.fc41.noarch.rpm || exit 1
rpm -q qubes-yubikey-dom0; sha256sum /usr/bin/yk-auth

say "AFTER (patched yk-auth)"
cases; echo "(vm file used: $(grep -v "^#" /etc/qubes/yk-keys/vm | tr -d "\n"))"

say "restore dom0"
rm -f /etc/pam.d/$SVC
dnf -y -q --disablerepo='*' remove qubes-yubikey-dom0 pamtester
rm -rf /etc/qubes/yk-keys $D/yk/pristine
token_none
rpm -qa | sort > $D/yk/rpm-qa.after.txt
diff $D/base/rpm-qa.txt $D/yk/rpm-qa.after.txt && echo "rpm -qa: identical to the state before the test"
(cd /etc/pam.d && sha256sum *) | diff $D/base/pam.d.sha - && echo "/etc/pam.d: identical to the state before the test"
ls /etc/qubes/yk-keys 2>&1 | head -1
ls /etc/pam.d/*.rpmsave /etc/pam.d/*.rpmnew 2>/dev/null || echo "no .rpmsave/.rpmnew in /etc/pam.d"
