#!/usr/bin/env python3
"""Lane T5: split-gpg self-check facts and QSB-129 closure notes. Usage: edit.py <tracker dir>"""
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
PROOF = ("https://github.com/faycalbaklouti/qubes-os-security-lab/blob/"
         "be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/"
         "QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md")
X544 = "https://xenbits.xen.org/xsa/advisory-544.html"
X546 = "https://xenbits.xen.org/xsa/advisory-546.html"


def sub(path, old, new):
    p = ROOT / path
    s = p.read_text()
    n = s.count(old)
    if n != 1:
        raise SystemExit(f"{path}: expected 1 match, found {n}: {old[:80]!r}")
    p.write_text(s.replace(old, new))


W = "advisories/WORKAROUNDS.md"
A7 = "advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md"

# ---- split-gpg: WORKAROUNDS section 11
sub(W, "Upstream fixed the memory bug in version 2.0.88. Neither problem was shown on a live system. An earlier",
    "Upstream fixed the memory bug in version 2.0.88. Neither problem was shown on a live system at the time. "
    f"**Corrected 12 Dec:** the trust change has since been shown live on a bare-metal Qubes OS 4.3.2 system with the shipped `qubes-gpg-split` 2.0.87 ([proof]({PROOF})). The memory bug still wasn't. An earlier")
sub(W, "Run this as the vault's user:\n",
    "Run this in bash as the user that owns the vault's keyring (it uses `<(...)`, which plain `sh` doesn't have):\n")
sub(W, "Then run the check again. It must print nothing, and signatures made with that key are reported as `TRUST_UNDEFINED` again.\n",
    "Then run the check again. It must print nothing, and signatures made with that key are reported as `TRUST_UNDEFINED` again.\n\n"
    "**If you use sops with classic Split-GPG** (added 12 Dec): every sops encryption through the stock `qubes-gpg-client-wrapper` "
    "passes `--trusted-key` for each recipient key, so after a sops run the vault treats all of that file's recipients as ultimately trusted, "
    "exactly as after an attack. The check above lists them too. Reset the ones you didn't mean to trust in the same way; the next sops run plants them again. "
    "sops can't avoid this by calling `qubes-gpg-client` directly: that fails on every version with `qubes-gpg-client: unrecognized option '--yes'`, so sops only works through the wrapper. "
    f"Both were seen live with sops 3.13.3 on 2.0.87 and on upstream 2.0.89 ([proof]({PROOF})).\n")
sub(W, "Commands, versions and logs of the bare-metal run: [proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key](../proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md).",
    f"Commands, versions and logs of the bare-metal run: [proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key]({PROOF}) (`phase-shipped.log` sections 5 and 6: the old check printed nothing, the new one printed the planted key).")
sub(W, "(the same changes as the older [`qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch)).\n",
    "(the same changes as the older [`qubes-app-linux-split-gpg.patch`](../patches/qubes-app-linux-split-gpg.patch)). "
    "**Corrected 12 Dec:** a one-commit version of the `--trusted-key` refusal, rebuilt on upstream 2.0.89, was tested live on bare metal: "
    "the vault refused the option, also from an unpatched client, and signing, encryption, `git commit -S` and sops through the wrapper kept working "
    f"([proof]({PROOF})). The s6 commits themselves were not run live.\n")

# ---- split-gpg: advisory 07
sub(A7, "which now passes `--always-trust` in place of `--trusted-key`. Neither was shown live. Decisions",
    "which now passes `--always-trust` in place of `--trusted-key`. Neither was shown live at the time. "
    f"**Corrected 12 Dec:** the trust change was later shown live on bare-metal Qubes OS 4.3.2 ([proof]({PROOF})). Decisions")
sub(A7, "proven on real GnuPG 2.4.4 in Trace 02);",
    f"proven on real GnuPG 2.4.4 in Trace 02 and, Corrected 12 Dec, live between real qubes on bare-metal Qubes OS 4.3.2 with GnuPG 2.4.9 ([proof]({PROOF})));")
sub(A7, "and the header bug stays inside one request's process. Neither was shown live. |",
    "and the header bug stays inside one request's process. **Corrected 12 Dec:** the trust change has since been shown live (see the next rows); the header bug has not. |")
sub(A7, "and the attacker's key already in the vault's keyring, and it was not shown live. |",
    "and the attacker's key already in the vault's keyring. **Corrected 12 Dec:** it was shown live, in throwaway qubes with such a policy. |")
sub(A7, "Memory bug: AddressSanitizer test harness. Neither was attacked on the live Qubes lab. |",
    "Memory bug: AddressSanitizer test harness. **Corrected 12 Dec:** the trust change was then run end to end on a bare-metal Qubes OS 4.3.2 system with the shipped `qubes-gpg-split` 2.0.87 and GnuPG 2.4.9: "
    f"one client's `--trusted-key` call turned another client's `TRUST_UNDEFINED` into `TRUST_ULTIMATE` ([proof]({PROOF})). The memory bug was not attacked live. |")
sub(A7, "The tests ran against a build of the source. The installed binary in the lab's vault was not attacked.",
    "The tests ran against a build of the source. The installed binary in the lab's vault was not attacked. "
    f"**Corrected 12 Dec:** the shipped `qubes-gpg-split-2.0.87-1.fc44` was later attacked live on a bare-metal Qubes OS 4.3.2 system ([proof]({PROOF})).")
sub(A7, "- **Memory bug:** the attacker can at least",
    "- **sops users (added 12 Dec):** every sops encryption through the stock `qubes-gpg-client-wrapper` passes `--trusted-key` for each recipient key, so the vault keeps every recipient of a sops file ultimately trusted afterwards, with no attacker involved. "
    "sops can't call `qubes-gpg-client` directly instead: on every version that fails with `qubes-gpg-client: unrecognized option '--yes'`. "
    f"Seen live with sops 3.13.3 on 2.0.87 and upstream 2.0.89 ([proof]({PROOF})).\n"
    "- **Memory bug:** the attacker can at least")
sub(A7, "and the clean-up also with GnuPG 2.4.5 and 2.4.7 in containers.\n",
    f"and the clean-up also with GnuPG 2.4.5 and 2.4.7 in containers ([proof]({PROOF})).\n")

# ---- QSB-129 closure and public-report notes
PUB = (f"[XSA-544]({X544}) says its issue \"was disclosed in public\" and [XSA-546]({X546}) that its issue \"was (also) reported in public\"")
sub("README.md", "Qubes' impact statement: \"this could allow the backend to be compromised, but the most probable outcome is a crash.\" Fixed in the `dom0` kernel packages",
    f"Updated 12 Dec: both issues are closed as completed (`#11315` on 10 December, `#11328` on 12 December). {PUB}. This audit claims no credit for either. "
    "Qubes' impact statement: \"this could allow the backend to be compromised, but the most probable outcome is a crash.\" Fixed in the `dom0` kernel packages")
sub("README.md", "([#11315](https://github.com/QubesOS/qubes-issues/issues/11315), **merged PR [`qubes-linux-kernel#1426`]",
    "([#11315](https://github.com/QubesOS/qubes-issues/issues/11315) closed as completed 10 Dec 2026, **merged PR [`qubes-linux-kernel#1426`]")
sub("README.md", "`dom0` kernel `7.3.7-2`, `6.18.66-2` and `6.12.120-2`; `#11328` closed 12 Dec 2026) |",
    "`dom0` kernel `7.3.7-2`, `6.18.66-2` and `6.12.120-2`; `#11328` closed as completed 12 Dec 2026; XSA-546 notes it was \"(also) reported in public\", no credit claimed here) |")
sub("README.md", "shipped to users by Qubes bulletin [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt), `dom0` kernel `7.3.7-2`, `6.18.66-2` and `6.12.120-2`) |",
    "shipped to users by Qubes bulletin [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt), `dom0` kernel `7.3.7-2`, `6.18.66-2` and `6.12.120-2`; XSA-544 notes it \"was disclosed in public\", no credit claimed here) |")

Q1 = "advisories/01-in-qubes-threat-model-qsb/README.md"
sub(Q1, "([#11315](https://github.com/QubesOS/qubes-issues/issues/11315) closed, upstream **XSA-544**,",
    "([#11315](https://github.com/QubesOS/qubes-issues/issues/11315) closed as completed 10 Dec 2026, upstream **XSA-544** (\"disclosed in public\", no credit claimed here),")
sub(Q1, "`#11328` closed 12 Dec 2026). **Live-verified split fixes:**",
    "`#11328` closed as completed 12 Dec 2026; XSA-546 notes it was \"(also) reported in public\", no credit claimed here). **Live-verified split fixes:**")

sub("advisories/README.md", "(XSA-546 credits Jiwoo Kim, XSA-544 lists no credit) —",
    "(XSA-546 credits Jiwoo Kim, XSA-544 lists no credit; XSA-544 says its issue \"was disclosed in public\" and XSA-546 that its issue \"was (also) reported in public\"; both Qubes issues, `#11315` and `#11328`, are closed as completed; this audit claims no credit) —")

sub("advisories/01-in-qubes-threat-model-qsb/01-HIGH-dom0-kernel-xen-blkback-uaf.md",
    "[`#11315`](https://github.com/QubesOS/qubes-issues/issues/11315) was closed on 10 December 2026.",
    f"[`#11315`](https://github.com/QubesOS/qubes-issues/issues/11315) was closed as completed on 10 December 2026. [XSA-544]({X544}) says its issue \"was disclosed in public\"; this page claims no credit for it.")
sub("advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md",
    "[`#11328`](https://github.com/QubesOS/qubes-issues/issues/11328) was closed on 12 December 2026 after XSA-546 was applied in `qubes-linux-kernel`.",
    f"[`#11328`](https://github.com/QubesOS/qubes-issues/issues/11328) was closed as completed on 12 December 2026 after XSA-546 was applied in `qubes-linux-kernel`. [XSA-546]({X546}) says its issue \"was (also) reported in public\"; this page claims no credit for it.")

sub(W, "Qubes that run their own distribution kernel need that distribution's update. The interim settings below are only for systems that cannot update yet.",
    "Qubes that run their own distribution kernel need that distribution's update. The interim settings below are only for systems that cannot update yet. `#11328` is closed as completed (12 December 2026).")
sub(W, "If you use Anti Evil Maid, reseal afterwards, as the bulletin explains.",
    "If you use Anti Evil Maid, reseal afterwards, as the bulletin explains. `#11315` is closed as completed (10 December 2026); the kernel update is the fix.")
print("OK")
