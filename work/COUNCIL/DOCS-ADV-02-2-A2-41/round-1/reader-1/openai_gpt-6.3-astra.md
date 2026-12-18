1. This advisory covers two failures in optional Qubes configurations: YubiKey authentication can succeed without the key, and stricter IPv6 firewall rules can appear active while the old rules still apply. It also collects smaller fixes across several Qubes components and describes the evidence for them.

2. Users who enable YubiKey authentication in dom0 with an empty or malformed secret can log in without the key. They still need the configured login password, if there is one. Users with IPv6 enabled on a qube connected directly to `sys-net` can unknowingly leave traffic allowed after changing the firewall to `drop` if NetworkManager supplies a link-local nameserver. The consequences for users of several smaller fixes aren't stated.

3. The YubiKey patch rejects invalid secrets and challenge responses. The firewall patch skips scoped link-local nameservers when building DNS sets. Other patches correct mount handling, restrict the qrexec policy fallback and fix several application and protocol errors.

4. Both main fixes address the immediate cause. Failed cryptographic operations produced empty values that compared equal, and unsupported nameserver addresses prevented the firewall update from taking effect. Why all these unrelated findings belong in one advisory is not stated.

5. I'd ask whether the workaround can actually distinguish a valid secret from 40 invalid characters. The character count alone can't. I'd also ask why the page categorically excludes every finding from the threat model, whether the IPv6 failure was reproduced on Qubes itself, and how the 22 patches relate to the 21 reviewed bundles. The claim that the network bugs never run attacker code goes beyond what the three reported checks establish.

6. I skimmed or would have skipped these sentences:

   - “Qubes treated an `xfce4-screensaver` login bypass that needs keyboard access as a security issue in [QSB-111](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-111-2026.txt), but that one needed no opt-in package.”
   - “The patch folder also has fixes for `vchan-xen`, `img-converter` and `snapd-helper`.”
   - “The audit covered all 17 IPC and app repositories (`1,349` tracked files), and found `qubes-app-thunderbird` and `qubes-app-linux-gpg-sign` clean ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md)).”
   - “Three independent hostile reviews checked all 15 patched repositories (`21` patch bundles).”
   - “Corrections on 12 December 2026: The YubiKey fix was sent as qubes-app-yubikey#25.”
   - “The bypass was shown with `pamtester` through the dom0 PAM stack, not on the screen locker or `lightdm`.”
   - “Earlier text wrongly said a configured `login-pass` was unnecessary.”

7. There's no collapsed “Testing and verification” section in this rendering. I'd follow the YubiKey proof link and open “Results, proof files and rerun commands” to check which results came from a live Qubes system and which came from isolated tests.
