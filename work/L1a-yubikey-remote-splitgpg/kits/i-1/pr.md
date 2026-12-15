Title: yk-auth: refuse login when the key cannot be used

When `yk-secret-key.hex` is empty (as shipped) or not valid hex, `yk-auth` grants the login with no YubiKey present. openssl prints nothing for such a key, `ykchalresp` prints nothing without a YubiKey, and the two empty strings compare equal. With an invalid `nk-hotp-secret` the NitroKey3 path expects `00000000`.

This adds two checks: `yk-auth` now exits 1 when the expected YubiKey response is empty or the NitroKey3 HMAC isn't 64 hex characters. Valid setups behave as before.

Fixes QubesOS/qubes-issues#<ISSUE>

Tested with the real `yk-auth`, PAM 1.6.1 and `pamtester` (PAM service `auth include yubikey` + `auth required pam_deny.so`) and OpenSSL 3.2.6 in a Fedora 41 container. `qvm-run`, `ykchalresp` and `nitropy` were stubs. Not tested on a live dom0 or with real tokens.

| Case | Before | After |
|---|---|---|
| Shipped key file, no YubiKey | granted | denied |
| Key `abc` or `0xINVALIDHEX`, no YubiKey | granted | denied |
| Shipped key file, `login-pass` set, no YubiKey | granted | denied |
| Invalid NitroKey secret, sys-usb prints `00000000` | granted | denied |
| Valid key (also `AA BB CC` form) + YubiKey, with/without `login-pass` | granted | granted |
| Valid NitroKey secret, right OTP, counter advanced | granted | granted |
| Valid key, no YubiKey / wrong OTP / wrong password | denied | denied |

`shellcheck bin/yk-auth` (0.10.0) is clean before and after.

Written with AI assistance.
