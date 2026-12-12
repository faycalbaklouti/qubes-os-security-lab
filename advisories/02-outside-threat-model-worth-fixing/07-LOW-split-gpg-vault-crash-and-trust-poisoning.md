# Split-GPG: a client qube can make the key vault trust the wrong key, or crash it

> **Upstream (checked 12 December 2026):** [`QubesOS/qubes-issues#11398`](https://github.com/QubesOS/qubes-issues/issues/11398) (open; filed 12 Dec 2026 as an issue with the patch linked, no PR). Corrected 12 Dec: this line was missing.

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** Both bugs are real but limited. The trust change (QSB04-TRUST) needs the attacker's key already in the vault's keyring and does not happen on plain signing, and this advisory wrongly said the default Qubes 4.3 policy lets any qube use the vault. The header bug (QSB04-OOB) stays inside one request's process; whether the shipped binary stops it at run time was not settled. **Upstream fixed the header bug on 30 November 2026** in commit `9502b1c` ("Fix OOB write in process_in"), followed by the version 2.0.88 commit; packages built from it were not checked here. The trust-option part of our patch was rebuilt on top of that fix and re-tested: [`qubes-app-linux-split-gpg.patch`](../../patches/qubes-app-linux-split-gpg.patch). It keeps sops working through `qubes-gpg-client-wrapper`, which now passes `--always-trust` in place of `--trusted-key`. Neither was shown live at the time. **Corrected 12 Dec:** the trust change was later shown live on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)). Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

| | |
|---|---|
| **Severity** | **MEDIUM for classic Split-GPG (`qubes.Gpg`) users** (persistent cross-qube `vault` `trustdb.gpg` poisoning invisible to `--export-ownertrust`, proven on real GnuPG 2.4.4 in Trace 02 and, Corrected 12 Dec, live between real qubes on bare-metal Qubes OS 4.3.2 with GnuPG 2.4.9 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md))); LOW / Non-QSB overall because `qubes.Gpg` has no default R4.3 policy and requires the attacker's key in the vault keyring |
| **Qubes threat model** | Outside, as decided in the second review pass: the trust change needs the attacker's key already in the vault's keyring and does not happen on plain signing, and the header bug stays inside one request's process. **Corrected 12 Dec:** the trust change has since been shown live (see the next rows); the header bug has not. |
| **Closest official Qubes bulletins** | [QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt) (a Split GPG client could corrupt the vault's `trustdb` and send commands to its `gpg-agent`) and [QSB-071](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-071-2021.txt) (Split GPG option filter bypass). The trust change here needs a non-default `qubes.Gpg` policy and the attacker's key already in the vault's keyring. **Corrected 12 Dec:** it was shown live, in throwaway qubes with such a policy. |
| **How it was proven** | Trust change: test against the real `gpg` binary (GnuPG 2.4.4). Memory bug: AddressSanitizer test harness. **Corrected 12 Dec:** the trust change was then run end to end on a bare-metal Qubes OS 4.3.2 system with the shipped `qubes-gpg-split` 2.0.87 and GnuPG 2.4.9: one client's `--trusted-key` call turned another client's `TRUST_UNDEFINED` into `TRUST_ULTIMATE` ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)). The memory bug was not attacked live. |
| **Hostile review** | Second pass: both reviewers downgraded the trust change (QSB04-TRUST; Gemini to LOW). For the header bug (QSB04-OOB) the Claude lane downgraded it, and Gemini placed it outside the threat model as LOW. The ledger moved both out of the threat-model folder. [What the reviews said](#what-the-reviews-said) covers the first pass. |
| **Fix** | [`patches/qubes-app-linux-split-gpg.patch`](../../patches/qubes-app-linux-split-gpg.patch), rebuilt in the second pass on upstream 2.0.88, which fixed the header bug itself (commit `9502b1c`). It keeps only the trust-option change and keeps sops working. Rebased and strict-`git am`-verified as commits 1–2 of [`saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch) (identical `git patch-id`). |

## Plain-English summary

Split-GPG keeps your private keys in an offline "vault" qube. Other qubes, such as a mail qube, send it signing and decryption requests. The vault is supposed to accept only harmless GnuPG options from those client qubes.

Two things go wrong in classic Split-GPG (the `qubes.Gpg` service):

1. **A client can change who the vault trusts, and the change sticks.** The vault lets a client pass `--trusted-key <key>`. GnuPG then treats that key as "ultimately trusted" and stores the result in the vault's trust database (`trustdb.gpg`). From then on, the vault reports signatures made with the attacker's key as fully valid, to every client qube, until that key's ownertrust is reset.
2. **A client can corrupt memory in the vault process.** If the 8-byte message header arrives in two pieces, the vault writes up to 49 bytes past the end of the 8-byte header buffer on its stack. On hardened Fedora builds this aborts the request. Nobody demonstrated code execution. Upstream fixed this in version 2.0.88 (commit `9502b1c`).

Split-GPG2 (the `qubes.Gpg2` service) is a different program and contains none of this code.

## Affected shipped packages

| Where | Package | What we know |
|---|---|---|
| Qube templates (the vault and its clients) | `qubes-gpg-split` | Found in upstream `main` (commit `36bffc2`). The same code is in source tag `v2.0.87`, which is the version installed in the lab's `fedora-44-xfce` template (`qubes-gpg-split-2.0.87-1.fc44`). |
| dom0 | `qubes-gpg-split-dom0` | `2.0.87-1.fc41` is installed on the lab. The vulnerable code runs in the vault qube, not in dom0. |

The tests ran against a build of the source. The installed binary in the lab's vault was not attacked. **Corrected 12 Dec:** the shipped `qubes-gpg-split-2.0.87-1.fc44` was later attacked live on a bare-metal Qubes OS 4.3.2 system ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)).

You are affected only if you use classic Split-GPG, meaning you have a vault qube with keys and another qube that calls `qubes.Gpg` on it. Qubes 4.3 installs no `qubes.Gpg` rule: the dom0 package installs its old `$anyvm $anyvm ask` rule only on Fedora 32 and older dom0 releases (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54), and the lab's dom0 has no `qubes.Gpg` rule. A client can reach the vault only through a rule you, or a guide you followed, added. If that rule says `ask`, the dom0 prompt cannot show which GnuPG options a request carries.

## Real-world impact

- **Who can attack:** any qube your dom0 policy allows to use the vault through `qubes.Gpg`. A typical case is a mail qube that was compromised by a malicious attachment.
- **Trust change:** the attacker's key is treated as ultimately trusted in the vault, and that is stored on disk, so it survives reboots. Signature checks that any other qube runs through the vault then report the attacker's signatures as valid. A forged email or a tampered download can look correctly signed in a more trusted qube.
- **How long it lasts:** in a test with GnuPG 2.4.4 the planted trust survived later normal use and an unrelated key import. On GnuPG 2.4.5, 2.4.7 and 2.4.9 (tested 12 December 2026) rebuilding the trust database with `gpg --batch --update-trustdb` does **not** clear it. Resetting that key's ownertrust with `gpg --batch --import-ownertrust` does. The planted key does not appear in `gpg --export-ownertrust`, which is how the corrected check in WORKAROUNDS tells it apart from your own keys.
- **Related trust settings:** the same client could also pass `--trust-model tofu` (which created a `tofu.db` in the vault) and `--trust-model classic` or `pgp` (which rewrite the trust model stored in `trustdb.gpg` for later requests).
- **sops users (added 12 Dec):** every sops encryption through the stock `qubes-gpg-client-wrapper` passes `--trusted-key` for each recipient key, so the vault keeps every recipient of a sops file ultimately trusted afterwards, with no attacker involved. sops can't call `qubes-gpg-client` directly instead: on every version that fails with `qubes-gpg-client: unrecognized option '--yes'`. Seen live with sops 3.13.3 on 2.0.87 and upstream 2.0.89 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)).
- **Memory bug:** the attacker can at least make the vault's `gpg-server` process fail for its own request. On builds without `_FORTIFY_SOURCE`, the stack is corrupted and the message stream goes out of step.
- **Limits:** neither bug was shown to expose private keys, and no code execution was demonstrated.

## Step-by-step verification

> **Second review pass:** the test files named below belong to the first version of the patch. For the rebuilt patch, follow its [evidence summary](../../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md).

What the recorded evidence shows:

- **Before the fix, real `gpg`:** the test reports
  `FAIL: --trusted-key not rejected (exit 0): gpg: key 8AEF7ECECB6ED2FA marked as ultimately trusted` and
  `FAIL: third-party signature is 'TRUST_ULTIMATE' after --trusted-key attempts, expected TRUST_UNDEFINED`.
- **Before the fix, AddressSanitizer:** `stack-buffer-overflow`, `WRITE of size 7`, in `process_in` at `src/multiplex.c:91`, with `'untrusted_hdr' (line 83) <== Memory access at offset 40 overflows this variable`.
- **After the fix:** every check passes.

Where to read it:

- Full output before the fix: [`patches/split-gpg-evidence.md`](../../patches/split-gpg-evidence.md) (sections "F1 pre-fix" and "F2 pre-fix").
- Full output after the fix: [`traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt) and its replay [`.cast`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.cast). Part 1 of that trace is a short summary; Part 2 is the verbatim `make check` output.

Reproduce it yourself on a development machine with `gcc`, `make` and `gpg` (not on your Qubes system):

```bash
git clone https://github.com/QubesOS/qubes-app-linux-split-gpg
cd qubes-app-linux-split-gpg
git am /path/to/patches/qubes-app-linux-split-gpg.patch

# After the fix: every line says PASS.
make -C src clean check

# Before the fix: put the old code back but keep the new tests.
git checkout HEAD~1 -- src/multiplex.c src/gpg-common.c src/gpg-common.h gpg-client-wrapper
make -C src clean check                      # AddressSanitizer: stack-buffer-overflow
(cd src && ./test-trust-options.sh)          # "--trusted-key not rejected", 8 checks fail
```

These commands were run again while this page was written, against patch commit `1c1abb1` and base `36bffc2`, with the results shown above.

To check your own Qubes system, see [Check and protect: Split-GPG](../WORKAROUNDS.md#11-split-gpg-check-who-your-vault-trusts).

## Verified fix

> **Second review pass:** this section describes the first version. Upstream fixed the header-read bug on 30 November 2026 (`9502b1c`, tag `v2.0.88`). The rebuilt patch (2 commits on `v2.0.88`) keeps only the trust-option change: `--trusted-key` is refused, `--trust-model` accepts only always, direct and auto in any case, and `qubes-gpg-client-wrapper` passes `--always-trust` in place of `--trusted-key` so sops keeps working ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)).

[`patches/qubes-app-linux-split-gpg.patch`](../../patches/qubes-app-linux-split-gpg.patch) (commit `1c1abb1`, 7 files):

- Frame headers and data are read through a byte-pointer helper that loops until the full length has arrived (`src/multiplex.c`).
- `--trusted-key` is removed from the allowed options (`src/gpg-common.h`, `gpg-client-wrapper`).
- `--trust-model` is limited to `always`, `direct` and `auto`. `tofu`, `tofu+pgp`, `classic` and `pgp` are refused (`src/gpg-common.c`).
- Two tests are added: `src/test-multiplex.c` splits the header at every byte offset, and `src/test-trust-options.sh` drives the real `gpg`.

Things a maintainer should know before applying it:

- A client that passes `--trust-model pgp` or `classic` explicitly is now refused. Omitting the option still works.
- The independent C review noted two remaining gaps in the version it read: `src/gpg-server.c:38` still reads the 1028-byte command header with a single `read()`, and `process_out` in `src/multiplex.c` still uses single `write()` calls. The published patch does not change `src/gpg-server.c`.

## Immediate workaround

Until a fixed package ships:

1. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can.
2. In dom0, look at which qubes may call classic Split-GPG, and remove access you do not need. Only tighten rules. Do not add new `allow` rules.
3. In the vault, run the check for keys that are treated as ultimately trusted although you never marked them so, and reset that key's ownertrust if it finds one.

Exact commands: [WORKAROUNDS.md, section 11](../WORKAROUNDS.md#11-split-gpg-check-who-your-vault-trusts). **Correction (12 December 2026):** the check and the clean-up this page pointed to before were wrong. The old check printed nothing after poisoning on GnuPG 2.4.5, 2.4.7 and 2.4.9, and `gpg --batch --update-trustdb` did not remove the planted trust. WORKAROUNDS section 11 now has a check that compares the ultimately trusted keys with `gpg --export-ownertrust`, and a clean-up that resets the key's ownertrust. Both were run end to end with GnuPG 2.4.9 and `qubes-gpg-split` 2.0.87 in throwaway qubes on a bare-metal Qubes OS 4.3 system, and the clean-up also with GnuPG 2.4.5 and 2.4.7 in containers ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)).

## Technical details

| Item | Location | Notes |
|---|---|---|
| Pointer arithmetic on a struct pointer | `src/multiplex.c:91-92` | `read(fd_input, (&untrusted_hdr)+total_read_len, ...)` advances in steps of the 8-byte struct instead of one byte, so a header split after `k` bytes is written `8*k` bytes in. |
| `--trusted-key` allowed from clients | `src/gpg-common.h:209` (line 207 in tag `v2.0.87`) | Listed in the option allow-list. |
| `--trust-model` values | `src/gpg-common.c:434-444` | Allowed models included ones that write to the vault's trust files. |

## What the reviews said

- First review ([`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md)): both bugs confirmed from source, with the caveat that exploitability of the memory bug was not shown, that fortified builds abort, and that the test harness is built with `-U_FORTIFY_SOURCE`.
- Second review ([`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md)): both confirmed as inside the Qubes threat model at MEDIUM. It also found that `--trust-model classic` and `pgp` still changed the stored trust model in the first version of the patch. The published patch refuses both.

Original first-pass audit notes: [`audit/phase2/split-gpg.md`](../../audit/phase2/split-gpg.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class C (Fedora `-fstack-protector-strong` / `_FORTIFY_SOURCE=3` containment pre-`2.0.88`) & Class A2 (`--trusted-key` option filter) -> `PC_CONTROLLED = 0` pre & post
- **What the proof shows:** In plain English: the `--trusted-key` filter bug is pure option-list parsing (`0` dynamic indirect calls across `1,753` instructions in `parse_options`), and on hardened Fedora 41/44 builds the older 8-byte header two-piece `read()` bug (already fixed upstream in `2.0.88`, commit `9502b1c`) aborts in `__stack_chk_fail` / `__read_chk` **before** `leave` or `ret` can use a corrupted return address or saved `RBP` (including two-frame `RBP` stack-pivot attempts tested in [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`: `SIGABRT` in `libc` `.text`, `canary_hits = 0, PC_CONTROLLED = 0`). With `2.0.88` (`9502b1c`) and the `s6` option-filter patch applied, all split-header and trust-option tests exit `0` with `0` sanitizer errors and `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-12-qwt-splitgpg-c.md`](../../verification/pc-control-proofs/proofs/lane-12-qwt-splitgpg-c.md) (JSON verdict: [`lane-12-qwt-splitgpg-c.json`](../../verification/pc-control-proofs/verdicts/lane-12-qwt-splitgpg-c.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-12-qwt-splitgpg-c/tests/run_test.py
  ```

