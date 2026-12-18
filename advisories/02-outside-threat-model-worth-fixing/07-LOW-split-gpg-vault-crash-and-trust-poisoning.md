# <a name="split-gpg-a-client-qube-can-make-the-key-vault-trust-the-wrong-key-or-crash-it"></a>Split-GPG: a client qube can make the key vault trust the wrong key, or crash the process that serves its request

A client qube of classic Split-GPG can make the key vault treat a key in the vault's keyring as ultimately trusted, for every client and across reboots. If you use classic Split-GPG, check who your vault trusts with [WORKAROUNDS.md, section 11][wa11], and move clients to Split-GPG2 where you can.

This audit reports the trust change upstream as a security issue, [qubes-issues#11398][i11398], tagged `[sec:low]`. On 18 December 2026 the issue had no `security` label. The attacker is a qube that your dom0 policy allows to use the vault through `qubes.Gpg`, for example a compromised mail qube. It passes a GnuPG option that the vault should refuse. The vault then reports signatures made with the attacker's key as fully valid, to every client qube. This needs a `qubes.Gpg` policy rule, which Qubes OS 4.3 does not install, and the attacker's key already in the keyring of the vault. The vault must also accept requests from that client: by default it asks the user and then allows the client for 5 minutes. The live test approved both test clients in the vault beforehand.

On 12 December 2026 it was shown between real qubes on bare-metal Qubes OS 4.3.2 with the shipped package ([proof][proof]). The second review pass had placed this page outside the Qubes threat model on 30 November 2026, before that run. The page stays in this folder so that links to it keep working.

The second bug on this page is a memory bug in the header read. It stays inside the process of one request, nobody demonstrated code execution, and upstream fixed it in version 2.0.88.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM for users of classic Split-GPG (`qubes.Gpg`), LOW overall |
| Threat model | Placed outside on 30 November 2026. This audit tags its report of the trust change `[sec:low]`, and on 18 December 2026 the issue had no `security` label. |
| Shown by | Trust change: a test against the real `gpg` binary (GnuPG 2.4.4), then end to end on bare-metal Qubes OS 4.3.2. Memory bug: an AddressSanitizer test harness. It was not attacked live. |
| Upstream | [qubes-issues#11398][i11398], open. It was filed on 12 December as an issue with the patch linked. The fix followed on 17 December as the pull request [qubes-app-linux-split-gpg#125][pr125] ([test record][proof-pr125]), with no review yet. |
| Fix | A patch in this repository, rebuilt on upstream 2.0.88 |
| Workaround | [WORKAROUNDS.md, section 11][wa11] |

## Plain-English summary

Split-GPG keeps your private keys in an offline "vault" qube. Other qubes, such as a mail qube, send it signing and decryption requests. The vault is supposed to accept only harmless GnuPG options from those client qubes.

Two things go wrong in classic Split-GPG (the `qubes.Gpg` service).

### A client can change who the vault trusts, and the change sticks

The vault lets a client pass `--trusted-key <key>`. GnuPG then treats that key as "ultimately trusted" and stores the result in the vault's trust database (`trustdb.gpg`). From then on, the vault reports signatures made with the attacker's key as fully valid, to every client qube, until the ownertrust of that key is reset.

### A client can corrupt memory in the vault process

If the 8-byte message header arrives in two pieces, the vault writes the rest of it at the wrong offset on its stack. The write can land up to 49 bytes past the end of the 8-byte header buffer, and each such write is at most 7 bytes. On the hardened Fedora builds tested, this aborted the request. Nobody demonstrated code execution. Upstream fixed this in version 2.0.88 (commit `9502b1c`).

Split-GPG2 (the `qubes.Gpg2` service) is a different program and contains none of this code.

## Why it was placed outside the threat model

The second review pass found both bugs real but limited. The trust change needs the attacker's key already in the keyring of the vault and does not happen on plain signing. The header bug stays inside the process of one request, and whether the shipped binary stops it at run time was not settled. The first-pass reviews are summarized under [What the reviews said](#what-the-reviews-said).

The rating is MEDIUM for users of classic Split-GPG: the trust change persists in the vault's `trustdb.gpg`, reaches other client qubes, and is invisible to `--export-ownertrust`. For Qubes OS as a whole it is LOW and not a bulletin, because `qubes.Gpg` has no default R4.3 policy and the attack requires the attacker's key in the vault keyring.

The closest official Qubes bulletins are [QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt) and [QSB-071](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-071-2021.txt). In QSB-084 a Split GPG client could corrupt the `trustdb` of the vault and send commands to its `gpg-agent`. QSB-071 was a Split GPG option filter bypass. The trust change here needs a non-default `qubes.Gpg` policy and the attacker's key already in the keyring of the vault.

Neither bug had been shown live at the time of that pass. On 12 December 2026 the trust change was shown live, in throwaway qubes with such a policy, on bare-metal Qubes OS 4.3.2 ([proof][proof]). The header bug has not been shown live.

## Affected shipped packages

The vault and its clients run `qubes-gpg-split` from their templates. The audit found both bugs in upstream `main` at commit `36bffc2`. The same code is in source tag `v2.0.87`. The `fedora-44-xfce` template of the test system had that version installed, as `qubes-gpg-split-2.0.87-1.fc44`.

Upstream fixed the header-read bug in version 2.0.88. The trust-option bug is still in upstream `main`, version 2.0.89 at commit `7cf7339` on 15 December 2026, and a build of it showed the trust change on 12 December ([proof][proof]).

dom0 has `qubes-gpg-split-dom0` `2.0.87-1.fc41` installed on the test system. The vulnerable code runs in the vault qube, not in dom0.

The first tests ran against a build of the source, and the installed binary in the test vault was not attacked. On 12 December 2026 the shipped `qubes-gpg-split-2.0.87-1.fc44` was attacked live on a bare-metal Qubes OS 4.3.2 system ([proof][proof]).

You are affected only if you use classic Split-GPG, meaning you have a vault qube with keys and another qube that calls `qubes.Gpg` on it. Qubes OS 4.3 installs no `qubes.Gpg` rule. The dom0 package installs its old `$anyvm $anyvm ask` rule only on Fedora 32 and older dom0 releases (`rpm_spec/gpg-split-dom0.spec.in`, lines 51 to 54). The dom0 of the test system had no `qubes.Gpg` rule.

A client can reach the vault only through a rule you, or a guide you followed, added. If that rule says `ask`, the dom0 prompt cannot show which GnuPG options a request carries.

## Real-world impact

The attacker is any qube your dom0 policy allows to use the vault through `qubes.Gpg`. A typical case is a mail qube that was compromised by a malicious attachment.

### The trust change

The attacker's key is treated as ultimately trusted in the vault, and that is stored on disk, so it survives reboots. Signature checks that any other qube runs through the vault then report the attacker's signatures as valid. A signature that the attacker makes with that key can then look like it comes from a trusted signer in another qube. The test showed the change of the trust level, not a forged signature passing verification.

In a test with GnuPG 2.4.4 the planted trust survived later normal use and an unrelated key import. On GnuPG 2.4.5, 2.4.7 and 2.4.9 (tested 12 December 2026) rebuilding the trust database with `gpg --batch --update-trustdb` does **not** clear it. Resetting that key's ownertrust with `gpg --batch --import-ownertrust` does. The planted key does not appear in `gpg --export-ownertrust`, which is how the corrected check in WORKAROUNDS tells it apart from your own keys.

The same client could also pass `--trust-model tofu`, which created a `tofu.db` in the vault. It could pass `--trust-model classic` or `pgp`. Those options rewrite the trust model stored in `trustdb.gpg` for later requests.

### sops users

Every sops encryption through the stock `qubes-gpg-client-wrapper` passes `--trusted-key` for each recipient key. So the vault keeps every recipient of a sops file ultimately trusted afterwards, with no attacker involved. sops can't call `qubes-gpg-client` directly instead: that fails with `qubes-gpg-client: unrecognized option '--yes'` on 2.0.87, on upstream 2.0.89 and with the patch. Through the wrapper sops works with all three. This was seen live with sops 3.13.3 ([proof][proof]).

### The memory bug

The attacker can at least make the vault's `gpg-server` process fail for its own request. On builds without `_FORTIFY_SOURCE`, the stack is corrupted and the message stream goes out of step.

### Limits

Neither bug was shown to expose private keys, and no code execution was demonstrated.

## Step-by-step verification

The pre-fix and first-fix results below come from the first version of the patch. The live run and the current patch are named where they appear. For the rebuilt patch, follow its [evidence summary](../../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md).

Before the fix, the test against the real `gpg` reports:

```text
FAIL: --trusted-key not rejected (exit 0): gpg: key 8AEF7ECECB6ED2FA marked as ultimately trusted
FAIL: third-party signature is 'TRUST_ULTIMATE' after --trusted-key attempts, expected TRUST_UNDEFINED
```

Before the fix, AddressSanitizer reports `stack-buffer-overflow`, `WRITE of size 7`, in `process_in` at `src/multiplex.c:91`, with `'untrusted_hdr' (line 83) <== Memory access at offset 40 overflows this variable`.

With the first version of the fix, every check passes.

On 12 December 2026 the trust change was run end to end on a bare-metal Qubes OS 4.3.2 system with the shipped `qubes-gpg-split` 2.0.87 and GnuPG 2.4.9. The `--trusted-key` call of one client changed the trust that another client got for the key. `TRUST_UNDEFINED` became `TRUST_ULTIMATE` ([proof][proof]).

The full output before the fix is in [`patches/split-gpg-evidence.md`](../../patches/split-gpg-evidence.md) (sections "F1 pre-fix" and "F2 pre-fix"). The full output after the fix is in [`traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt), with its replay [`.cast`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.cast). Part 1 of that trace is a short summary. Part 2 is the `make check` output as recorded.

The current patch has its own tests: on upstream `v2.0.88` run `make -C src check`. Without the patch the `--trusted-key` and `--trust-model` tests fail, and with it all 14 tests pass ([rebuild record](../../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)).

<details>
<summary>Commands that reproduce the first-pass results (first version of the patch only)</summary>

These commands need the first version of the patch file, commit `1c1abb1`, on base `36bffc2`. That version is in the history of this repository (`git log -- patches/qubes-app-linux-split-gpg.patch`). They don't work with the current patch, which leaves `src/multiplex.c` alone and replaces `test-trust-options.sh` with `test_trust_options.py`. Run them on a development machine with `gcc`, `make` and `gpg`, not on your Qubes OS system:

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

These commands were run against patch commit `1c1abb1` and base `36bffc2`, and the results shown above were recorded on 30 November 2026.

</details>

To check your own Qubes OS system, see [Check and protect: Split-GPG][wa11].

## Verified fix

Upstream fixed the header-read bug on 30 November 2026 in commit `9502b1c`, "Fix OOB write in process_in". The version 2.0.88 commit followed, with tag `v2.0.88`. Packages built from it were not checked here.

The patch on this page, [`patches/qubes-app-linux-split-gpg.patch`][patch], was rebuilt in the second pass as 2 commits on `v2.0.88`, `1ab4b59` and `28c4b75`, and re-tested. It keeps only the trust-option change. `--trusted-key` is refused, and `--trust-model` accepts only always, direct and auto in any case. `qubes-gpg-client-wrapper` passes `--always-trust` in place of `--trusted-key`, so sops keeps working ([evidence](../../verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/summary.md)).

The rebuilt patch was rebased and verified with strict `git am` as commits 1-2 of [`saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg-main.patch) (identical `git patch-id`).

With the patch, a client that passes `--trust-model pgp` or `classic` explicitly is refused. Omitting the option still works.

The live test of 12 December used a single-commit form of the `--trusted-key` change on 2.0.89, the patch in the proof folder (tree `507bee8`). It did not test the `--trust-model` limit of the two-commit patch in this repository.

<details>
<summary>The first version of the patch (superseded, kept for the record)</summary>

### The first version

This part describes the first version of the patch (commit `1c1abb1`, 7 files).

| Change | Where |
|---|---|
| Frame headers and data are read through a byte-pointer helper that loops until the full length has arrived. | `src/multiplex.c` |
| `--trusted-key` is removed from the allowed options. | `src/gpg-common.h`, `gpg-client-wrapper` |
| `--trust-model` is limited to `always`, `direct` and `auto`. `tofu`, `tofu+pgp`, `classic` and `pgp` are refused. | `src/gpg-common.c` |
| Two tests are added. One splits the header at every byte offset, and one drives the real `gpg`. | `src/test-multiplex.c`, `src/test-trust-options.sh` |

The independent C review noted two remaining gaps in the version it read. `src/gpg-server.c:38` still reads the 1028-byte command header with a single `read()`, and `process_out` in `src/multiplex.c` still uses single `write()` calls. The first version did not change `src/gpg-server.c`.

</details>

## Immediate workaround

Until a fixed package ships:

1. Move client qubes to Split-GPG2 (`qubes.Gpg2`) where you can.
2. In dom0, look at which qubes may call classic Split-GPG, and remove access you do not need. Only tighten rules. Do not add new `allow` rules.
3. In the vault, run the check for keys that are treated as ultimately trusted although you never marked them so. If it finds one, reset the ownertrust of that key.

The exact commands are in [WORKAROUNDS.md, section 11][wa11]. The check there compares the ultimately trusted keys with `gpg --export-ownertrust`, and the clean-up resets the key's ownertrust. Both were run end to end with GnuPG 2.4.9 and `qubes-gpg-split` 2.0.87 in throwaway qubes on a bare-metal Qubes OS 4.3 system. The clean-up was also run with GnuPG 2.4.5 and 2.4.7 in containers ([record](../../proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/tracker-correction.md)).

## Technical details

Line numbers refer to the audited commit `36bffc2`.

The header bug was pointer arithmetic on a struct pointer, at `src/multiplex.c:91-92`, until upstream fixed it in 2.0.88. `read(fd_input, (&untrusted_hdr)+total_read_len, ...)` advanced in steps of the 8-byte struct instead of one byte. So for a header split after `k` bytes, `read()` wrote the rest at offset `8*k`.

`--trusted-key` is allowed from clients at `src/gpg-common.h:209` (line 207 in tag `v2.0.87`). It is listed in the option allow-list.

The `--trust-model` values are at `src/gpg-common.c:434-444`. The allowed models included ones that write to the vault's trust files.

## What the reviews said

In the second review pass of 30 November 2026, both reviewers downgraded the trust change, one of them to LOW. For the header bug, one reviewer downgraded it and the other placed it outside the threat model as LOW. The earlier reviews are summarized in [Review records](#review-records).

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether either bug could let a client qube take over the instruction pointer (`RIP`) of the vault process. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The `--trusted-key` bug is option-list parsing only. On hardened Fedora 41 and 44 builds the older header bug aborted before a corrupted return address was used. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The `--trusted-key` filter bug is pure option-list parsing: `0` dynamic indirect calls across `1,753` instructions in `parse_options`.

The older bug is the two-piece `read()` of the 8-byte header, already fixed upstream in `2.0.88` (commit `9502b1c`). On hardened Fedora 41/44 builds it aborts in `__stack_chk_fail` / `__read_chk` before `leave` or `ret` can use a corrupted return address or saved `RBP`. That includes the two-frame `RBP` stack-pivot attempts tested in `M1` ([Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)): `SIGABRT` in `libc` `.text`, `canary_hits = 0, PC_CONTROLLED = 0`.

With `2.0.88` (`9502b1c`) and the `s6` option-filter patch applied, all split-header and trust-option tests exit `0` with `0` sanitizer errors and `PC_CONTROLLED = 0`.

The proof index files this result as Class C for the header bug, which the `-fstack-protector-strong` / `_FORTIFY_SOURCE=3` options of Fedora builds contain before `2.0.88`. The `--trusted-key` option filter is Class A2. The result is `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-12-qwt-splitgpg-c.md`](../../verification/pc-control-proofs/proofs/lane-12-qwt-splitgpg-c.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-12-qwt-splitgpg-c.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-12-qwt-splitgpg-c/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. |
| 30 November 2026 | This advisory wrongly said that the default Qubes OS 4.3 policy lets any qube use the vault. That claim was removed. |
| 12 December 2026 | The page said that neither bug was shown live. The trust change was then shown live on bare-metal Qubes OS 4.3.2. The sops finding and the upstream issue were added. |
| 12 December 2026 | The check and the clean-up this page pointed to before were wrong. The old check printed nothing after poisoning on GnuPG 2.4.5, 2.4.7 and 2.4.9, and `gpg --batch --update-trustdb` did not remove the planted trust. WORKAROUNDS section 11 has the corrected ones. |
| 15 December 2026 | The review record said that `classic` and `pgp` still worked in the first version of the patch. That was the earlier draft `6707eea`. The first version, `1c1abb1`, refuses them. |
| 15 December 2026 | The page said in the present tense that both bugs are in upstream `main` at `36bffc2`. That was the audited commit. Upstream `main` at `7cf7339` still has the trust-option bug only. |

## Review records

<details>
<summary>What the earlier reviews found, the ledger rows and the first-pass audit notes</summary>

The first review confirmed both bugs from source. Its caveats: exploitability of the memory bug was not shown, fortified builds abort, and the test harness is built with `-U_FORTIFY_SOURCE`. The second review confirmed both as inside the Qubes threat model at MEDIUM. It also found that `--trust-model classic` and `pgp` still changed the stored trust model in the draft it read, `6707eea`, which still allowed them. The first version described above, `1c1abb1`, refuses them. The current patch refuses both.

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md).

Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md).

Second pass: rows QSB04-TRUST (the trust change) and QSB04-OOB (the header bug) of the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). Both reviewers downgraded the trust change (Gemini to LOW). For the header bug the Claude reviewer downgraded it, and Gemini placed it outside the threat model as LOW. The ledger moved both out of the threat-model folder.

Original first-pass audit notes: [`audit/phase2/split-gpg.md`](../../audit/phase2/split-gpg.md).

</details>

[wa11]: ../WORKAROUNDS.md#11-split-gpg-check-who-your-vault-trusts
[i11398]: https://github.com/QubesOS/qubes-issues/issues/11398
[pr125]: https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125
[proof-pr125]: ../../proofs/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/README.md
[patch]: ../../patches/qubes-app-linux-split-gpg.patch
[proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be0f65d1017cbe70dd27891d4e2fac7c36bfb9d2/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
