# Council DOCS-ADV-02-2-A2-41, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 42 s |
| reader 41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-41/round-1/cut-41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In dom0 setups that use the optional YubiKey login package, an empty, malformed or CRLF-edited secret file lets the login go through without the YubiKey." WITH "With optional YubiKey login enabled in dom0, an empty, malformed or CRLF-edited secret file lets users log in without the key."
- REPLACE "A YubiKey login password, if one is set, is still required. Without one, any password is accepted." WITH "A configured YubiKey login password is still required. Otherwise, any password works."
- DELETE "It was tested with `pamtester`, not on a live lock screen."
- DELETE "They are still worth fixing: the YubiKey bug silently drops the second factor that the user set up, and the IPv6 bug keeps old `accept` rules working while dom0 shows `drop`."
- REPLACE "Not only the shipped, comment-only `yk-secret-key.hex` but **any malformed, invalid-hex (`0xINVALIDHEX`), odd-length (`abc`) or CRLF-edited `yk-secret-key.hex`** made `openssl dgst` fail with empty output" WITH "The shipped comment-only `yk-secret-key.hex` and **any malformed version, including invalid hex, odd-length or CRLF-edited files**, made `openssl dgst` fail with empty output"
- REPLACE "If a YubiKey login password (`login-pass`) is set, that password is still required." WITH "A configured YubiKey login password (`login-pass`) is still required."
- REPLACE "This was shown with `pamtester` against the dom0 PAM stack ([proof][yk-proof]). The screen locker and `lightdm` themselves were not run." WITH "`pamtester` showed the bypass in the dom0 PAM stack ([proof][yk-proof]). Neither the screen locker nor `lightdm` was tested."
- REPLACE "Only dom0 root can write the key file, so this needs the file to be left as shipped or mistyped by the user." WITH "Only dom0 root can write the file, so it must be left as shipped or mistyped."
- DELETE "In a kernel `ip netns` packet capture, `3/3` IPv6 pings leaked before the fix and `0/3` after it."
- REPLACE "`qfile-unpacker` (`qfile-unpacker.c`) on `main` could be tricked by a local user into unmounting a cross-device mountpoint, and it ran `chroot(".")` underneath the bind mount." WITH "A local user could trick `qfile-unpacker` on `main` into unmounting a cross-device mountpoint. It also ran `chroot(".")` underneath the bind mount."
- REPLACE "The fix refuses that fallback (`47/47` upstream socket tests pass)." WITH "The fix refuses that fallback."
- REPLACE "The command counts the characters in the non-comment lines of the key file, newlines included." WITH "The command counts characters in non-comment lines, including newlines."
- REPLACE "The patches are the `22` files in" WITH "The `22` patches are in"
- REPLACE "The audit covered 17 of 17 IPC and app repositories" WITH "The audit covered all 17 IPC and app repositories"
- REPLACE "Three independent hostile review passes checked all 15 patched repositories" WITH "Three independent hostile reviews checked all 15 patched repositories"
- REPLACE "Already reported by someone else, so not sent (below)" WITH "Already reported by someone else, so not sent"
- REPLACE "Three separate checks asked whether these bugs could let input from another qube take control of an instruction pointer (`RIP`) or run hidden shell or delegate code." WITH "Three checks tested whether input from another qube could hijack the instruction pointer (`RIP`) or run hidden shell or delegate code."
- REPLACE "What the three checks found, the proof files and the commands to re-run them" WITH "Results, proof files and rerun commands"
- REPLACE "a read-only disclosure with no memory write" WITH "a read-only disclosure"
- DELETE "All 24 shell scripts have `0` `eval` calls."
- REPLACE "On 12 December 2026 the page was corrected in three places." WITH "Corrections on 12 December 2026:"
- REPLACE "And earlier text said that no password was needed even with `login-pass` set, which is wrong." WITH "Earlier text wrongly said a configured `login-pass` was unnecessary."
- DELETE "They confirmed `0` default-install QSBs."

### Reader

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
