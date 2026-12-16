With the package enabled, the YubiKey check at dom0 login passes without a YubiKey if the key file is still the shipped placeholder or the key isn't valid hex. Both openssl and `ykchalresp` return empty strings in that case, so `yk-auth` finds a match. For NitroKey3, an invalid secret produces an empty HMAC, so the USB qube need only print the expected OTP `00000000`.

`yk-auth` now fails if the expected YubiKey response is empty or the NitroKey3 HMAC isn't 64 hex characters.  The bug skips only the second factor. A configured `login-pass` is still required.

[collapsed: Testing and verification]

[collapsed: Before (shipped 1.3.1-1.fc41)]

[collapsed: After (RPM built from this branch)]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
