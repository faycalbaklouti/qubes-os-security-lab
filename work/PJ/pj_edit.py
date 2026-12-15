import pathlib, sys
T = pathlib.Path("/srv/qubes-lab/tracker")
I11351 = "https://github.com/QubesOS/qubes-issues/issues/11351"
I11366 = "https://github.com/QubesOS/qubes-issues/issues/11366"

def sub(rel, old, new, count=1):
    p = T / rel
    s = p.read_text()
    n = s.count(old)
    if n != count:
        sys.exit(f"{rel}: expected {count} match(es), found {n}: {old[:80]!r}")
    p.write_text(s.replace(old, new))
    print("edited", rel)

a08 = "advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md"
sub(a08,
    "only the Qubes Security Team can issue a bulletin.\n",
    "only the Qubes Security Team can issue a bulletin.\n\n"
    f"**Corrected 12 Dec (priority):** the Qubes maintainers labelled [`#11351`]({I11351}) `P: major` on 9 December, so the upstream issue and PR titles end in `[sec:high]`, the tag that matches that label. MEDIUM in this file is our own severity rating against earlier GUI bulletins (QSB-073, QSB-072, QSB-128), not the upstream priority. The test was lab-assisted, as described below.\n")

note08 = "MEDIUM severity in this repository; upstream priority `P: major`, set by the Qubes maintainers, and titles tagged `[sec:high]` (Corrected 12 Dec);"
sub("README.md",
    "PGP-signed PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193); MEDIUM; placement reviewed",
    "PGP-signed PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193); " + note08 + " placement reviewed")
sub("advisories/01-in-qubes-threat-model-qsb/README.md",
    "PGP-signed PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193); MEDIUM; no official Qubes bulletin;",
    "PGP-signed PR [`qubes-gui-daemon#193`](https://github.com/QubesOS/qubes-gui-daemon/pull/193); " + note08 + " no official Qubes bulletin;")

a58 = "advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md"
sub(a58,
    "**HIGH for opt-in `split-gpg2` users with RSA keys** (",
    f"**MEDIUM for opt-in `split-gpg2` users with RSA keys** (Corrected 12 Dec: this file said HIGH. The Qubes maintainers labelled [#11366]({I11366}) `P: default`, the issue and PR titles end in `[sec:mid]`, and the attack needs the opt-in package, an RSA signing subkey, and either `pkdecrypt_autoaccept` or a user who approves a decryption prompt. The file name keeps `HIGH` because upstream posts link it. ")

note58 = "; MEDIUM, Corrected 12 Dec from HIGH: upstream `P: default`, titles `[sec:mid]`"
sub("README.md",
    "[`58-HIGH-OPTIN`](advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md) ([#11366](https://github.com/QubesOS/qubes-issues/issues/11366))",
    "[`58-HIGH-OPTIN`](advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md) ([#11366](https://github.com/QubesOS/qubes-issues/issues/11366)" + note58 + ")")
sub("advisories/02-outside-threat-model-worth-fixing/README.md",
    "Ed25519 not affected). |",
    "Ed25519 not affected). MEDIUM (Corrected 12 Dec from HIGH: upstream `P: default`, titles `[sec:mid]`). |")
