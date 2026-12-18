1. This advisory covers two opt-in Qubes OS configurations where a protection can silently stop working: YubiKey authentication and IPv6 firewall rules. It also collects smaller fixes for file transfers, inter-qube communication and several applications.

2. Users who enable YubiKey login in dom0 can authenticate without the key if the secret file is empty or malformed. A configured login password is still required. Users with IPv6 enabled on a qube connected directly to `sys-net` can have traffic continue to pass after changing their firewall policy to `drop` if NetworkManager supplies a scoped link-local nameserver.

3. The YubiKey patch validates the secret and challenge response before accepting authentication and rejects errors when updating the HOTP counter. The firewall patch excludes scoped link-local nameservers from the DNS sets. Other patches address mount handling, relayed qrexec calls, FIDO2 replies and smaller application bugs.

4. An invalid secret caused both sides of the authentication comparison to be empty, so they matched. A scoped nameserver caused the firewall update to fail, leaving the previous rules active. The patches address those causes directly. The rationale for several smaller fixes is not stated.

5. I would check whether the affected-user command can distinguish an unreadable secret file from an empty one, and whether the workaround's wildcard `chmod` is appropriate for every entry in that directory. I'd also ask which of the 22 patches falls outside the 21 reviewed bundles, whether the IPv6 result was reproduced on a running Qubes system, and why the threat-model table says every finding requires an opt-in setting when several smaller findings list none.

6. I would have skimmed these sentences:

   - “Three hostile reviews found no default-install QSB among them.”
   - “The patch folder also has fixes for `vchan-xen`, `img-converter` and `snapd-helper`.”
   - “The audit covered all 17 IPC and app repositories (`1,349` tracked files), and found `qubes-app-thunderbird` and `qubes-app-linux-gpg-sign` clean ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md)).”
   - “Three independent hostile reviews checked all 15 patched repositories (`21` patch bundles).”
   - “The firewall, `conntrack`, IPv6 RDNSS and VPN kill-switch bugs can let unwanted packets through while unpatched, but the check found no way for them to run attacker code: the firewall is memory-safe Python that emits declarative `nf_tables` rules.”
   - “Models used: finding and patches by models the records don't name, review by Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. I would follow the YubiKey proof link to check exactly which authentication paths were exercised. I would also look for the IPv6 packet capture to confirm that the test covered changing an existing policy rather than starting a qube with restrictive rules.
