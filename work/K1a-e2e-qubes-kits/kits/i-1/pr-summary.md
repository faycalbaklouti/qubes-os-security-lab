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

Written with AI assistance.
