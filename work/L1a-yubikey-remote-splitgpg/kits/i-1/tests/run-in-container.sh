#!/bin/bash
# Runs inside a fedora:41 container as root. $1 = path of yk-auth to test.
# Stubs: qvm-run runs its last argument with sh -c (as in sys-usb);
# ykchalresp answers only while /token/yk-key exists (a YubiKey with that
# HMAC key is plugged in); nitropy prints the OTP for /token/nk-secret, or
# the fixed string in /token/nk-reply (a compromised sys-usb).
set -u
YK="$1"
install -m 0755 "$YK" /usr/bin/yk-auth
mkdir -p /usr/local/bin /token
cat > /usr/local/bin/qvm-run <<'S'
#!/bin/sh
for last; do :; done
exec sh -c "$last"
S
cat > /usr/local/bin/ykchalresp <<'S'
#!/bin/sh
# usage: ykchalresp -2 -x <hex>
[ -r /token/yk-key ] || { echo "Yubikey core error: no yubikey present" >&2; exit 1; }
printf '%s' "$3" | xxd -r -ps | openssl dgst -sha1 -mac HMAC -macopt hexkey:"$(cat /token/yk-key)" -r | cut -f1 -d ' '
S
cat > /usr/local/bin/nitropy <<'S'
#!/usr/bin/python3
import base64, hashlib, hmac, os, struct
if os.path.exists("/token/nk-reply"):
    print(open("/token/nk-reply").read().strip()); raise SystemExit
if not os.path.exists("/token/nk-secret"):
    raise SystemExit("no device")
key = base64.b32decode(open("/token/nk-secret").read().strip())
c = int(open("/token/nk-counter").read()) if os.path.exists("/token/nk-counter") else 1
h = hmac.new(key, struct.pack(">Q", c), hashlib.sha256).digest()
o = h[-1] & 0xf
print("%08d" % ((struct.unpack(">I", h[o:o+4])[0] & 0x7fffffff) % 10**8))
open("/token/nk-counter", "w").write(str(c + 1))
S
cat > /usr/local/bin/sudo <<'S'
#!/bin/sh
exec "$@"
S
chmod 0755 /usr/local/bin/*
getent group qubes >/dev/null || groupadd qubes
mkdir -p /etc/qubes/yk-keys /etc/pam.d
cp /src/etc/pam.d/yubikey /etc/pam.d/yubikey
printf 'auth include yubikey\nauth required pam_deny.so\naccount required pam_permit.so\n' > /etc/pam.d/yktest

KEY=0123456789abcdef0123456789abcdef01234567
reset() {
    rm -rf /etc/qubes/yk-keys /token; mkdir -p /etc/qubes/yk-keys /token
    cp /src/etc/qubes/yk-keys/* /etc/qubes/yk-keys/
}
pam() { # "granted" or "denied" through PAM (pam_exec as root, sg qubes)
    if printf '%s\n' "$1" | timeout 20 pamtester -v yktest user authenticate >/dev/null 2>&1; then echo granted; else echo denied; fi
}
fail=0
check() { # name expected actual
    if [ "$2" = "$3" ]; then r=ok; else r=MISMATCH; fail=1; fi
    printf '%-58s expected=%-7s got=%-7s %s\n' "$1" "$2" "$3" "$r"
}
# expected values are the ones a correct yk-auth should give
reset;                                             check "Y1 shipped key file (comment only), no YubiKey" denied "$(pam x)"
reset; echo abc >> /etc/qubes/yk-keys/yk-secret-key.hex; check "Y2 key 'abc' (odd length), no YubiKey" denied "$(pam x)"
reset; echo 0xINVALIDHEX >> /etc/qubes/yk-keys/yk-secret-key.hex; check "Y3 key '0xINVALIDHEX', no YubiKey" denied "$(pam x)"
reset; echo secret >> /etc/qubes/yk-keys/login-pass;   check "Y4 shipped key file, login-pass set, right password, no YubiKey" denied "$(pam secret)"
reset; echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; echo $KEY > /token/yk-key; check "Y5 valid key, YubiKey present" granted "$(pam x)"
reset; echo $KEY | sed 's/../& /g' >> /etc/qubes/yk-keys/yk-secret-key.hex; echo $KEY > /token/yk-key; check "Y6 valid key in 'AA BB CC' form, YubiKey present" granted "$(pam x)"
reset; echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; check "Y7 valid key, no YubiKey" denied "$(pam x)"
reset; echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; echo $KEY > /token/yk-key; echo secret >> /etc/qubes/yk-keys/login-pass; check "Y8 valid key, YubiKey present, login-pass, right password" granted "$(pam secret)"
reset; echo $KEY >> /etc/qubes/yk-keys/yk-secret-key.hex; echo $KEY > /token/yk-key; echo secret >> /etc/qubes/yk-keys/login-pass; check "Y9 valid key, YubiKey present, login-pass, wrong password" denied "$(pam wrong)"
NK=$(printf '12345678901234567890' | base32)
reset; echo '!!!!' > /etc/qubes/yk-keys/nk-hotp-secret; echo 00000000 > /token/nk-reply; check "N1 NitroKey secret invalid, sys-usb replies 00000000" denied "$(pam x)"
reset; echo '!!!!' > /etc/qubes/yk-keys/nk-hotp-secret;  check "N2 NitroKey secret invalid, no reply" denied "$(pam x)"
reset; echo "$NK" > /etc/qubes/yk-keys/nk-hotp-secret; echo "$NK" > /token/nk-secret; check "N3 NitroKey valid secret, right OTP (counter 1)" granted "$(pam x)"
check "N3b dom0 counter advanced to 2" 2 "$(cat /etc/qubes/yk-keys/nk-hotp-counter 2>/dev/null)"
check "N4 NitroKey valid secret, next OTP (counter 2)" granted "$(pam x)"
reset; echo "$NK" > /etc/qubes/yk-keys/nk-hotp-secret; echo 12345678 > /token/nk-reply; check "N5 NitroKey valid secret, wrong OTP" denied "$(pam x)"
echo "openssl: $(openssl version)"; echo "pam: $(rpm -q pam)"; echo "pamtester: $(rpm -q pamtester)"
exit $fail
