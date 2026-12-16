# Split-GPG2 and the signing helper: small gaps in what the vault accepts

The audit found a few requests that Split-GPG2 and a small signing helper in the vault qube handled wrongly. The effects were a garbled confirmation prompt, growing memory use in the vault, and one kind of dom0 `deny` rule that a client could sidestep. The signing helper still allowed that `deny` bypass when it was checked on 15 December 2026, and the Split-GPG2 items were not re-checked. If you have a `deny` rule that names a key fingerprint, read [the fingerprint item](#the-signing-helper-converts-lower-case-fingerprints-too-late) below.

These bugs are not security vulnerabilities under the Qubes threat model. None of them lets a client qube read your keys. The signing helper has one dom0 policy gap. It affects only a `deny` rule written for one spelling of a key fingerprint, when another rule allows the helper. Rules that list what is allowed still hold. The two reviewers disagree on whether the bugs count as inside the threat model, and both rate them LOW. They are still worth fixing because the vault is the place that filters what client qubes may ask for.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside. The reviewers disagree, and both rate the bugs LOW. |
| Shown by | pytest for Split-GPG2 and a shell test for the signing helper, failing before the fix and passing after. Not reproduced on a live Qubes OS system. |
| Upstream | Not sent |
| Fix | Two patches in this repository, with verified successors |

## Plain-English summary

Split-GPG2 is the newer way to keep GnuPG keys in a vault qube. It sits between client qubes and the key agent and filters what clients may ask for. A separate small helper, `qubes-gpg-signer`, lets a qube request a signature with one specific key. Both had minor gaps.

Classic Split-GPG has two other bugs: a client can plant lasting trust in a key, and it can corrupt memory in the vault process. They are described in [their own advisory](07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

## What goes wrong

The audit found the first five items in the Split-GPG2 code it read. Their current upstream state was not re-checked, so they are described in the past tense.

### Split-GPG2 decoded some key descriptions wrongly

Split-GPG2 decoded key descriptions that contain `:` or `\` wrongly. The text shown in the confirmation prompt of the vault could then be garbled.

### Split-GPG2 skipped the curve list for one curve flag

Split-GPG2 skipped its check against the list of allowed elliptic curves for one curve flag, when key generation is allowed. A client allowed to generate keys could request a curve outside the list.

### Split-GPG2 did not wait for a client to read its replies

A client that never reads could make the vault process use more and more memory.

### Split-GPG2 still processed requests sent after a rejected one

After one request was rejected, further requests already sent on the same connection were still processed. They could still raise prompts in the vault.

### Split-GPG2 failed on very long user IDs

Very long user IDs made the request fail. This is a usability problem only. The request failed safely.

### The signing helper converts lower-case fingerprints too late

The helper converts lower-case key fingerprints to upper case after dom0 has already made its policy decision. Upstream `main` still did this when it was checked on 15 December 2026, at commit `22cf787`. Take a dom0 policy that allows the helper in general but has a `deny` rule for one key, written in upper case. A client qube can send the fingerprint of that key in lower or mixed case: no `deny` rule matches it, and the helper signs with the key anyway. Rules that list what is allowed are not affected.

Until a fix ships, list the keys a qube may use in `allow` rules instead of denying single keys.

## Fix and how it was tested

The recorded testing is in [`patches/split-gpg-evidence.md`](../../patches/split-gpg-evidence.md).

[`qubes-app-linux-split-gpg2.patch`](../../patches/qubes-app-linux-split-gpg2.patch) is the single commit `d4a4e81` and touches 2 files. An earlier revision was `aea6c77`. The testing was recorded for its first version (`dcb9db5`).

[`qubes-app-linux-gpg-sign.patch`](../../patches/qubes-app-linux-gpg-sign.patch) is commit `af069f3` and touches 4 files. The testing was recorded for this commit.

Neither patch was sent upstream. A different Split-GPG2 bug, with a demonstrated security impact, was sent separately as [qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366).

### Verified successors (5 December 2026)

Both patches have successors that were verified with strict `git am`.

For `gpg-sign` it is [`pass2-unified/qubes-app-linux-gpg-sign-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-app-linux-gpg-sign-main.patch). It has an identical `git patch-id` and was checked with gcc/clang `-Werror` + ASan/UBSan.

For Split-GPG2 it is commit 1/2 of [`saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch). That commit is rebased and carries the one-line `mypy --strict` fix of 5 December. After it comes [`p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch), which handles a duplicate `--timestamp=` in `GENKEY`.

The older `qubes-app-linux-split-gpg2.patch` still has the bare `dict` annotation. That annotation fails the `mypy --strict` step of the upstream CI.

### What a maintainer should know

The first review found that the first Split-GPG2 patch logged an error and closed the connection twice at the end of every normal session. The published patch is the reworked version.

With the patch of this repository, which was not sent, the signing helper refuses lower-case fingerprints with exit code 16 instead of converting them. Upstream documents the old conversion in the code, so callers that send lower case will need to change.

## Technical details

The description decoding is at `splitgpg2/__init__.py:873`.

The curve check is at `splitgpg2/__init__.py:1283`.

The reply back-pressure is at `splitgpg2/__init__.py:647`.

Requests after a rejection are handled at `splitgpg2/__init__.py:436`.

Long user IDs are handled at `splitgpg2/__init__.py:849`.

The fingerprint case is converted at `qubes-gpg-signer.c:98-100`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the components it covered. Findings in other components were not part of it. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite `M9`/`M10` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

First review: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md). Second review: [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md).

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 07". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase2/split-gpg.md`](../../audit/phase2/split-gpg.md).

</details>

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
