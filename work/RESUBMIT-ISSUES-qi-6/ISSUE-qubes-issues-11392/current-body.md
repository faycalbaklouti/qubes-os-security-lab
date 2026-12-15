### Qubes OS release

Qubes OS 4.3 (`QubesOS/qvm-create-windows-qube` `master` `3da35c5`)

### Brief summary

An attacker who controls the GitHub repository that the qvm-create-windows-qube installer clones can put code into dom0 without any maintainer signing key. `install.sh` prints "Good signature" for the signed 2019 root commit, so checking the printed key doesn't help. Only users who install the tool with `install.sh` are affected. Reproduced on Qubes OS 4.3.2: stock `install.sh` printed "Good signature" and installed a tampered `qvm-create-windows-qube` from an unsigned commit into dom0 (QubesOS/qvm-create-windows-qube#102).

`install.sh` verifies the OpenPGP signature of the 2019 root commit and then copies the unverified `HEAD` script into `dom0` `/usr/bin`. If an install fails or is interrupted with Ctrl-C, `windows-mgmt` also keeps its NetVM and the temporary `qubes.Filecopy` allow rule stays behind.

### Steps to reproduce

1. Run `install.sh` against a repo whose root commit is validly signed but whose `HEAD` has an unsigned tampered commit.
2. Observe `install.sh` print `Good signature` for the 2019 root commit and copy the tampered `HEAD` into `dom0`.
3. Interrupt `install.sh` with Ctrl-C during clone and inspect `qvm-prefs windows-mgmt netvm` and the temporary policy rule.

### Expected behavior

`install.sh` verifies `HEAD` (with the caveat that tips signed by a key outside `maintainers.asc`, such as GitHub web-UI merges, will be rejected), clears `windows-mgmt`'s NetVM on exit/signal only when `install.sh` created it, and removes the temporary `qubes.Filecopy` allow rule on error or Ctrl-C.

### Actual behavior

Unsigned commits on top of the 2019 root commit install into `dom0` after displaying a valid signature banner, and interrupted runs leave `windows-mgmt` networked and the temporary policy rule in place.

### Additional information

Tested against the real `install.sh`, real `git`/`gpg`, and upstream history with mocked `qvm-*` commands (current tip `3da35c5` passes with Marek's key in `maintainers.asc`).

PR: https://github.com/QubesOS/qvm-create-windows-qube/pull/102

With an unsigned commit at the head of the clone, the current `install.sh` installs it and the fixed one refuses:

```text
pre unsigned-head: exit=0 netvm=empty test_payload_installed=yes
post unsigned-head: exit=1 netvm=empty test_payload_installed=no
```

A correctly signed head still installs with the fix (`post signed-head-success: exit=0`).

Full output (verbatim; only lab host names removed):

<details><summary>Current install.sh</summary>

The real install.sh with real git and gpg and mocked qvm-* commands. Not run in dom0.

```text
pre unsigned-head: exit=0 netvm=empty test_payload_installed=yes
pre signed-head-success: exit=0 netvm=empty test_payload_installed=yes
pre forced-verify-error: exit=1 netvm=present test_payload_installed=no
pre policy-error: exit=1 remaining_allow_entries=1
pre policy-success: exit=0 remaining_allow_entries=0
pre policy-error-r40: exit=1 remaining_allow_entries=1
pre policy-success-r40: exit=0 remaining_allow_entries=0
pre: ALL ASSERTIONS PASSED
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11392/pre-qubes.log

</details>

<details><summary>With the fix</summary>

```text
post unsigned-head: exit=1 netvm=empty test_payload_installed=no
post signed-head-success: exit=0 netvm=empty test_payload_installed=yes
post forced-verify-error: exit=1 netvm=empty test_payload_installed=no
post policy-error: exit=1 remaining_allow_entries=0
post policy-success: exit=0 remaining_allow_entries=0
post policy-error-r40: exit=1 remaining_allow_entries=0
post policy-success-r40: exit=0 remaining_allow_entries=0
post: ALL ASSERTIONS PASSED
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11392/post-qubes.log

</details>

<details><summary>Signature check of the current tip</summary>

```text
Qubes HEAD 3da35c5dba0de1ba081d6803a5ab701513223972
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg:                using RSA key 0064428F455451B3EBE78A7F063938BA42CFA724
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 0064 428F 4554 51B3 EBE7  8A7F 0639 38BA 42CF A724
Qubes_HEAD_VERIFY_EXIT=0
Arkenoi HEAD 12900c883a2f97d0b6c9aadf6a76b20e447d2946
Arkenoi_HEAD_VERIFY_EXIT=1
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11392/upstream-signature-checks.log

</details>

Written with AI assistance.
