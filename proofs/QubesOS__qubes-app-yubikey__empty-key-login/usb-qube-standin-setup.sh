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
