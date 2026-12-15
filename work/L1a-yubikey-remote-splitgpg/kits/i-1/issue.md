Title: qubes-yubikey-dom0: yk-auth accepts any login when the YubiKey key file is empty or invalid

### Qubes OS release

Qubes OS 4.3 (qubes-yubikey-dom0 1.3.1, same code on qubes-app-yubikey main da8f9e3)

### Brief summary

If `auth include yubikey` is in a PAM file but `/etc/qubes/yk-keys/yk-secret-key.hex` is still the shipped comment-only file, or holds a key that isn't valid hex, the screen locker and login accept any input with no YubiKey plugged in.

`openssl dgst ... -macopt hexkey:"$key"` prints nothing for such a key, and `ykchalresp` prints nothing when no YubiKey is present. `yk-auth` then compares two empty strings and exits 0. The user may not notice, because their normal password still works through the rest of the PAM stack.

The NitroKey3 path has the same flaw. With an invalid `nk-hotp-secret` the HMAC is empty, the expected OTP becomes `00000000`, and sys-usb only has to print that.

### Steps to reproduce

1. In dom0, install `qubes-yubikey-dom0` and add `auth include yubikey` at the top of `/etc/pam.d/xfce4-screensaver`. Leave `yk-secret-key.hex` as shipped, or put `abc` in it.
2. Lock the screen with no YubiKey attached to sys-usb.
3. Type anything and press Enter (if `login-pass` is set, type that password).

### Expected behavior

`yk-auth` fails, and the screen stays locked unless the normal dom0 password is typed.

### Actual behavior

The screen unlocks.

### Additional information

The setting is opt-in (package, PAM edit), and the key file can only be written by dom0 root, so this needs an unfinished or mistyped setup, not an attacker who can change dom0 files. In that state, anyone at the keyboard can unlock the screen. For NitroKey3, a compromised sys-usb also has to print `00000000`.

Tested with real `yk-auth`, PAM 1.6.1, `pamtester` and OpenSSL 3.2.6 in a Fedora 41 container, with stub `qvm-run`, `ykchalresp` and `nitropy`. Not tested on a live dom0.

The fix is in PR #<PR>: `yk-auth` exits with failure when the expected value is empty.

Written with AI assistance.
