Title: [low priority] yk-auth: refuse login when the key cannot be used

When `yk-secret-key.hex` is still the shipped comment-only file, or holds a key that isn't valid hex, `yk-auth` accepts the login with no YubiKey. openssl prints nothing for such a key, `ykchalresp` prints nothing without a YubiKey, and the two empty strings compare equal. The NitroKey3 path has the same gap: with an invalid `nk-hotp-secret` the expected OTP is `00000000`, so the USB qube only has to print that.

This needs an unfinished or mistyped setup. If `login-pass` is set, that password is still required.

`yk-auth` now exits 1 when the expected YubiKey response is empty or the NitroKey3 HMAC isn't 64 hex characters. Valid setups behave as before.

Reproducer in dom0 with the package installed and the shipped key file, no YubiKey:

```
$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
exit status 0        # 1 with this change
```

Tested on Qubes OS 4.3.2 (Xen 4.19.6) on real hardware. I installed the shipped qubes-yubikey-dom0 1.3.1-1.fc41, then an RPM built from this branch with the package's spec, and ran `pamtester` against a test PAM service (`auth include yubikey` + `auth required pam_deny.so`). The token qube was a throwaway qube in which small scripts stood in for `ykchalresp` (HMAC-SHA1 of the challenge) and `nitropy` (HOTP); no physical YubiKey or NitroKey was used. Log and scripts: <PROOF_URL>

| Case (no token unless noted) | 1.3.1 | This PR |
|---|---|---|
| Shipped key file | granted | denied |
| Key `abc` or `0xINVALIDHEX` | granted | denied |
| Shipped key file, `login-pass` set, right password | granted | denied |
| Invalid NitroKey secret, USB qube prints `00000000` | granted | denied |
| Valid key + token (also `AA BB CC` form), with and without `login-pass` | granted | granted |
| Valid NitroKey secret + right OTP, counter advances | granted | granted |
| Valid key without token, wrong password, wrong OTP | denied | denied |

### Traces

All from one run on Qubes OS 4.3.2 on real hardware (`run.sh` below). Raw log: <PROOF_URL>/run.log

<details><summary>Environment and install of the shipped package (1.3.1-1.fc41)</summary>

````text
### environment
Sat Dec 12 08:57:20 AM UTC 2026
6.18.64-1.qubes.fc41.x86_64
Qubes release 4.3.2 (R4.3)
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
qubes-core-dom0-4.3.53-1.fc41.noarch
pam-1.6.1-8.fc41.x86_64
openssl-3.2.6-2.fc41.x86_64
xxd-9.1.1914-1.fc41.x86_64
USB-role qube: e2e-k1a-usb (fedora-44-xfce, netvm='')
package qubes-yubikey-dom0 is not installed
package pamtester is not installed

### install pamtester (Fedora 41 package) and the shipped qubes-yubikey-dom0 1.3.1-1.fc41 from yum.qubes-os.org r4.3 (signature checked)
Package             Arch   Version       Repository      Size
Installing:
 pamtester          x86_64 0.1.2-27.fc41 k1a41       30.2 KiB
 qubes-yubikey-dom0 noarch 1.3.1-1.fc41  k1a41        5.9 KiB

Transaction Summary:
 Installing:         2 packages

[1/4] Verify package files              100% |   0.0   B/s |   2.0   B |  00m00s
[2/4] Prepare transaction               100% |   9.0   B/s |   2.0   B |  00m00s
[3/4] Installing qubes-yubikey-dom0-0:1 100% | 252.3 KiB/s |   7.3 KiB |  00m00s
[4/4] Installing pamtester-0:0.1.2-27.f 100% | 107.5 KiB/s |  32.0 KiB |  00m00s
pamtester-0.1.2-27.fc41.x86_64
qubes-yubikey-dom0-1.3.1-1.fc41.noarch
Signature   : RSA/SHA256, Sun 18 Aug 2024 02:11:30 PM UTC, Key ID 1c3d9b627f3fada4
Build Host  : reproducible
890efd4988b11ae9eb80f48d17933e0e2876ac0f85e763d7222c1691b8aa33ae  /usr/bin/yk-auth
/etc/pam.d/e2e-k1a-yktest:
auth include yubikey
auth required pam_deny.so
account required pam_permit.so
/etc/pam.d/yubikey:
auth [success=done default=ignore] pam_exec.so expose_authtok quiet /usr/bin/yk-auth
````
</details>
<details><summary>Before: shipped yk-auth, all cases (Y = YubiKey, N = NitroKey3)</summary>

````text
### BEFORE (stock yk-auth)
    pamtester: Password: <redacted> successfully authenticated
Y1   shipped key file (comment only), no YubiKey                    granted
    pamtester: Password: <redacted> successfully authenticated
Y2   key 'abc' (odd length), no YubiKey                             granted
    pamtester: Password: <redacted> successfully authenticated
Y3   key '0xINVALIDHEX', no YubiKey                                 granted
    pamtester: Password: <redacted> successfully authenticated
Y4   shipped key file, login-pass set, right password, no YubiKey   granted
    pamtester: Password: <redacted> successfully authenticated
Y5   valid key, YubiKey present                                     granted
    pamtester: Password: <redacted> successfully authenticated
Y6   valid key in 'AA BB CC' form, YubiKey present                  granted
    pamtester: Password: <redacted> Authentication failure
Y7   valid key, no YubiKey                                          denied
    pamtester: Password: <redacted> successfully authenticated
Y8   valid key, YubiKey present, login-pass, right password         granted
    pamtester: Password: <redacted> Authentication failure
Y9   valid key, YubiKey present, login-pass, wrong password         denied
    pamtester: Password: <redacted> successfully authenticated
N1   NitroKey secret invalid, USB qube replies 00000000             granted
    pamtester: Password: <redacted> Authentication failure
N2   NitroKey secret invalid, no reply                              denied
    pamtester: Password: <redacted> successfully authenticated
N3   NitroKey valid secret, right OTP (counter 1)                   granted
N3b  dom0 counter after N3                                          2
    pamtester: Password: <redacted> successfully authenticated
N4   NitroKey valid secret, next OTP (counter 2)                    granted
    pamtester: Password: <redacted> Authentication failure
N5   NitroKey valid secret, wrong OTP                               denied

### CLI transcript: shipped key file, no YubiKey
$ grep -v "^#" /etc/qubes/yk-keys/yk-secret-key.hex | wc -c
0
$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
Yubikey core error: no yubikey present
MAC parameter error "hexkey:"
MAC parameter error "hexkey:"
exit status 0
(vm file used: e2e-k1a-usb)
````
</details>
<details><summary>After: patched build, all cases (same table, includes the regression cases Y5, Y6, Y8, N3, N4)</summary>

````text
### install patched build (same spec, upstream da8f9e3 + patch f4dd1e1)
Package                         Arch   Version                 Repository        Size
Downgrading:
 qubes-yubikey-dom0             noarch 1.3.1-1.e2epatched.fc41 @commandline   6.1 KiB
   replacing qubes-yubikey-dom0 noarch 1.3.1-1.fc41            k1a41          5.9 KiB

Transaction Summary:
 Replacing:          1 package
 Downgrading:        1 package

[1/4] Verify package files              100% |   0.0   B/s |   1.0   B |  00m00s
[2/4] Prepare transaction               100% |  13.0   B/s |   2.0   B |  00m00s
[3/4] Downgrading qubes-yubikey-dom0-0: 100% | 277.3 KiB/s |   7.5 KiB |  00m00s
[4/4] Removing qubes-yubikey-dom0-0:1.3 100% |  45.0   B/s |   9.0   B |  00m00s
Warning: skipped OpenPGP checks for 1 package from repository: @commandline
qubes-yubikey-dom0-1.3.1-1.e2epatched.fc41.noarch
abef54af19e0ce3742201cea5f9c3fb8a505c34f9876d4a39a6a2fc1e9cd0766  /usr/bin/yk-auth

### AFTER (patched yk-auth)
    pamtester: Password: <redacted> Authentication failure
Y1   shipped key file (comment only), no YubiKey                    denied
    pamtester: Password: <redacted> Authentication failure
Y2   key 'abc' (odd length), no YubiKey                             denied
    pamtester: Password: <redacted> Authentication failure
Y3   key '0xINVALIDHEX', no YubiKey                                 denied
    pamtester: Password: <redacted> Authentication failure
Y4   shipped key file, login-pass set, right password, no YubiKey   denied
    pamtester: Password: <redacted> successfully authenticated
Y5   valid key, YubiKey present                                     granted
    pamtester: Password: <redacted> successfully authenticated
Y6   valid key in 'AA BB CC' form, YubiKey present                  granted
    pamtester: Password: <redacted> Authentication failure
Y7   valid key, no YubiKey                                          denied
    pamtester: Password: <redacted> successfully authenticated
Y8   valid key, YubiKey present, login-pass, right password         granted
    pamtester: Password: <redacted> Authentication failure
Y9   valid key, YubiKey present, login-pass, wrong password         denied
    pamtester: Password: <redacted> Authentication failure
N1   NitroKey secret invalid, USB qube replies 00000000             denied
    pamtester: Password: <redacted> Authentication failure
N2   NitroKey secret invalid, no reply                              denied
    pamtester: Password: <redacted> successfully authenticated
N3   NitroKey valid secret, right OTP (counter 1)                   granted
N3b  dom0 counter after N3                                          2
    pamtester: Password: <redacted> successfully authenticated
N4   NitroKey valid secret, next OTP (counter 2)                    granted
    pamtester: Password: <redacted> Authentication failure
N5   NitroKey valid secret, wrong OTP                               denied

### CLI transcript: shipped key file, no YubiKey
$ grep -v "^#" /etc/qubes/yk-keys/yk-secret-key.hex | wc -c
0
$ echo -n anything | /usr/bin/yk-auth; echo "exit status $?"
Yubikey core error: no yubikey present
MAC parameter error "hexkey:"
MAC parameter error "hexkey:"
exit status 1
(vm file used: e2e-k1a-usb)
````
</details>
<details><summary>dom0 restored afterwards</summary>

````text
### restore dom0
Package             Arch   Version                 Repository        Size
Removing:
 pamtester          x86_64 0.1.2-27.fc41           k1a41         30.2 KiB
 qubes-yubikey-dom0 noarch 1.3.1-1.e2epatched.fc41 @commandline   6.1 KiB

Transaction Summary:
 Removing:           2 packages

[1/3] Prepare transaction               100% |  11.0   B/s |   2.0   B |  00m00s
[2/3] Removing qubes-yubikey-dom0-0:1.3 100% | 310.0   B/s |   9.0   B |  00m00s
>>> [RPM] /etc/qubes/yk-keys/vm saved as /etc/qubes/yk-keys/vm.rpmsave          
[3/3] Removing pamtester-0:0.1.2-27.fc4 100% |  42.0   B/s |  12.0   B |  00m00s
rpm -qa: identical to the state before the test
/etc/pam.d: identical to the state before the test
ls: cannot access '/etc/qubes/yk-keys': No such file or directory
no .rpmsave/.rpmnew in /etc/pam.d
````
</details>
<details><summary>Test script run in dom0 (run.sh)</summary>

````bash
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
````
</details>
<details><summary>Token stand-ins installed in the throwaway USB-role qube</summary>

````sh
#!/bin/sh
# Runs as root in the throwaway USB-role qube. Installs software stand-ins
# for the token tools that dom0's yk-auth calls through qvm-run.
set -e
mkdir -p /usr/local/bin /usr/local/etc
cat > /usr/local/bin/ykchalresp <<'S'
#!/usr/bin/python3
# Stand-in for ykchalresp(1): "ykchalresp -2 -x <hex challenge>".
# Answers like a YubiKey programmed for HMAC-SHA1 challenge-response
# (fixed 64-byte challenge) whose secret is in /usr/local/etc/e2e-yk-key.
# No key file = no YubiKey plugged in.
import hashlib, hmac, sys
try:
    key = bytes.fromhex(open("/usr/local/etc/e2e-yk-key").read().strip())
except FileNotFoundError:
    sys.exit("Yubikey core error: no yubikey present")
print(hmac.new(key, bytes.fromhex(sys.argv[3]), hashlib.sha1).hexdigest())
S
cat > /usr/local/bin/nitropy <<'S'
#!/usr/bin/python3
# Stand-in for "nitropy nk3 secrets get loginxs": prints the HOTP
# (SHA-256, 8 digits) of /usr/local/etc/e2e-nk-secret and advances the
# counter, or prints the fixed string in /usr/local/etc/e2e-nk-reply
# (a sys-usb that answers whatever it wants).
import base64, hashlib, hmac, os, struct
E = "/usr/local/etc/"
if os.path.exists(E + "e2e-nk-reply"):
    print(open(E + "e2e-nk-reply").read().strip()); raise SystemExit
if not os.path.exists(E + "e2e-nk-secret"):
    raise SystemExit("no device")
key = base64.b32decode(open(E + "e2e-nk-secret").read().strip())
c = int(open(E + "e2e-nk-counter").read()) if os.path.exists(E + "e2e-nk-counter") else 1
h = hmac.new(key, struct.pack(">Q", c), hashlib.sha256).digest()
o = h[-1] & 0xf
print("%08d" % ((struct.unpack(">I", h[o:o+4])[0] & 0x7fffffff) % 10**8))
open(E + "e2e-nk-counter", "w").write(str(c + 1))
S
chmod 0755 /usr/local/bin/ykchalresp /usr/local/bin/nitropy
command -v ykchalresp nitropy python3
````
</details>
<details><summary>Supporting: same cases in a Fedora 41 container, and shellcheck</summary>

````text
=== base (upstream da8f9e3)
Y1 shipped key file (comment only), no YubiKey             expected=denied  got=granted MISMATCH
Y2 key 'abc' (odd length), no YubiKey                      expected=denied  got=granted MISMATCH
Y3 key '0xINVALIDHEX', no YubiKey                          expected=denied  got=granted MISMATCH
Y4 shipped key file, login-pass set, right password, no YubiKey expected=denied  got=granted MISMATCH
Y5 valid key, YubiKey present                              expected=granted got=granted ok
Y6 valid key in 'AA BB CC' form, YubiKey present           expected=granted got=granted ok
Y7 valid key, no YubiKey                                   expected=denied  got=denied  ok
Y8 valid key, YubiKey present, login-pass, right password  expected=granted got=granted ok
Y9 valid key, YubiKey present, login-pass, wrong password  expected=denied  got=denied  ok
N1 NitroKey secret invalid, sys-usb replies 00000000       expected=denied  got=granted MISMATCH
N2 NitroKey secret invalid, no reply                       expected=denied  got=denied  ok
N3 NitroKey valid secret, right OTP (counter 1)            expected=granted got=granted ok
N3b dom0 counter advanced to 2                             expected=2       got=2       ok
N4 NitroKey valid secret, next OTP (counter 2)             expected=granted got=granted ok
N5 NitroKey valid secret, wrong OTP                        expected=denied  got=denied  ok
openssl: OpenSSL 3.2.6 30 Sep 2025 (Library: OpenSSL 3.2.6 30 Sep 2025)
pam: pam-1.6.1-8.fc41.x86_64
pamtester: pamtester-0.1.2-27.fc41.x86_64
exit=1
=== work (patched)
Y1 shipped key file (comment only), no YubiKey             expected=denied  got=denied  ok
Y2 key 'abc' (odd length), no YubiKey                      expected=denied  got=denied  ok
Y3 key '0xINVALIDHEX', no YubiKey                          expected=denied  got=denied  ok
Y4 shipped key file, login-pass set, right password, no YubiKey expected=denied  got=denied  ok
Y5 valid key, YubiKey present                              expected=granted got=granted ok
Y6 valid key in 'AA BB CC' form, YubiKey present           expected=granted got=granted ok
Y7 valid key, no YubiKey                                   expected=denied  got=denied  ok
Y8 valid key, YubiKey present, login-pass, right password  expected=granted got=granted ok
Y9 valid key, YubiKey present, login-pass, wrong password  expected=denied  got=denied  ok
N1 NitroKey secret invalid, sys-usb replies 00000000       expected=denied  got=denied  ok
N2 NitroKey secret invalid, no reply                       expected=denied  got=denied  ok
N3 NitroKey valid secret, right OTP (counter 1)            expected=granted got=granted ok
N3b dom0 counter advanced to 2                             expected=2       got=2       ok
N4 NitroKey valid secret, next OTP (counter 2)             expected=granted got=granted ok
N5 NitroKey valid secret, wrong OTP                        expected=denied  got=denied  ok
openssl: OpenSSL 3.2.6 30 Sep 2025 (Library: OpenSSL 3.2.6 30 Sep 2025)
pam: pam-1.6.1-8.fc41.x86_64
pamtester: pamtester-0.1.2-27.fc41.x86_64
exit=0

$ shellcheck bin/yk-auth   (before / after)
version: 0.10.0
version: 0.10.0
````
</details>

Written with AI assistance.
