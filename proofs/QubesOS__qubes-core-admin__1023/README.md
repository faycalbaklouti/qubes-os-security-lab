# Limit on qubes.FeaturesRequest: run of the revised change for QubesOS/qubes-core-admin#1023

A qube can keep qubesd busy for many seconds with one call that announces thousands of features.
The call is `qubes.FeaturesRequest`. qubesd saves the `supported-rpc.*` features it announces in
`qubes.xml`. The change refuses a request with more than 1024 features before qubesd reads any
value. This folder has the run of that change on Qubes OS 4.3.2 from 14 Dec 2026: the stock
package, a package built from unmodified `main`, the package with the change, and the stock package
again.

The commit was written again for this revision. The check itself is the one of the first version,
whose runs are in
[`QubesOS__qubes-core-admin__features-request-limit`](../QubesOS__qubes-core-admin__features-request-limit/README.md).

## What was installed

| Run | Package | `qubes/api/misc.py` (sha256, first 8) |
|---|---|---|
| stock, before and after | `qubes-core-dom0-4.3.53-1.fc41` from the `current` repository | `1fde473a` |
| unmodified `main` | built from `main` d6f47cb4 (`4.4.1-1.mainbase`) | `ed099628` |
| with the change | built from the patch in this folder on d6f47cb4, tree `0fb89e09` (`4.4.1-1.pr1023f`) | `bb512bf8` |

The package with the change differs from the unmodified `main` build in `qubes/api/misc.py` and its
test file only.

## Environment

Qubes OS 4.3.2 runs in a virtual machine here (nested, on KVM), with Xen 4.19.6 and dom0 kernel
6.18.64-1.qubes.fc41. One throwaway PVH qube made from the `debian-13-xfce` template sends the
requests as its normal user. The logs call it `small-qube` in place of the lab's own name, and use
`/root/test` for the working directory.

The times below are measured in a nested lab whose outer host has KSM on (dom0 has it off), so they
show the order of magnitude and not what a given machine does. A timing run on bare metal without
KSM is in the earlier folder, in `bm-cross-20000.log`. There a request from a qube whose QubesDB
held 60,000 such entries kept another qube's call waiting for 24.2 s.

## Result

During each request, `qvm-ls` runs in dom0 in a loop. "Longest `qvm-ls`" is the slowest of those
calls.

| Request | stock 4.3.53 | unmodified `main` | with the change | stock again |
|---|---|---|---|---|
| the qube's own post-install scripts: 70 features, 42 of them `supported-rpc.*` | accepted, 42 stored | accepted, 42 stored | accepted, 42 stored | accepted, 42 stored |
| 1024 features | accepted in 1.6 s | accepted in 1.0 s | accepted in 1.3 s, 1024 stored | accepted in 1.1 s |
| 1025 features | accepted, 1025 stored | accepted, 1025 stored | refused in 1.0 s, none stored | accepted, 1025 stored |
| 20,000 features | 22.5 s, longest `qvm-ls` 21.7 s, `qubes.xml` grows by 1.19 MB | 16.7 s, longest `qvm-ls` 16.2 s, grows by 1.19 MB | refused in 0.5 s, longest `qvm-ls` 0.14 s, none stored | 21.0 s, longest `qvm-ls` 20.3 s |

A refused request ends with exit code 2 in the qube, and qubesd logs
`ProtocolError('Too many features requested')`. The script removes the test features after each
case.

## Unit tests

On the branch, the 23 tests of `qubes/tests/api_misc.py` pass. With the check removed, the test for
a request that is too large is the only one that fails. With `<=` changed to `<`, the test for a
request of exactly 1024 features is the only one. The results are in `unit-arms.txt`.

`lint.txt` has black, pylint and mypy on the branch. pylint reports only the Sphinx imports that the
test container lacks, as it does on `main`.

## Not covered

- Real hardware in this run.
- A template that sends its request during a package upgrade. The first case above runs the same
  post-install scripts by hand in an app qube. Four templates were counted on 12 Dec, and they
  request 70 to 83 features.
- A dom0 that runs the rest of 4.4: only `qubes-core-dom0` was swapped, and the other packages
  stayed at 4.3.
- Release 4.3: the commit doesn't apply there as it is.

## Files

| File | What it is |
|---|---|
| `features-stock-before.log` | the run with the stock package |
| `features-main-unpatched.log` | the run with unmodified `main` |
| `features-patched.log` | the run with the change |
| `features-stock-after.log` | the run after the stock package was restored |
| `package-swap.log` | installing the first two test packages and restoring the stock one. The session also tested the packages of two other pull requests. Its last build, "main d6f47cb4 with the FeaturesRequest limit", is an earlier tree of this change with a longer comment, and its run is not in this folder. |
| `package-swap-final-build.log` | installing the package of the final tree and restoring the stock one |
| `scripts/` | what ran |
| `0001-Limit-the-number-of-features-in-qubes.FeaturesReques.patch` | the change |
| `unit-arms.txt`, `lint.txt` | unit test and lint results |

Models used: finding by Claude Fable 5.2, verification by Claude Fable 5.2 and Gemini 4 Carbon, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.

<!-- models: QubesOS/qubes-core-admin#1023 -->
## Models used for each step of QubesOS/qubes-core-admin#1023

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 (lane EXP-U7; attribution.json) |
| verification | Gemini 4 Carbon (lane EXP-U7-ver, 12 Dec; attribution.json); Claude Fable 5.2 (14 Dec lab run of this tree and unit arms, lane RESUBMIT-CODE-core-admin-w2c); Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec): unit arms and CI commands on the split commits |
| code | Gemini 4 Carbon wrote the PR's original commit 84dc557e (replaced; attribution.json); Claude Fable 5.2 wrote every line again (lane RESUBMIT-CODE-core-admin-w2c, transcripts attempt-2 and attempt-3 on aws2); Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec): the split, the tests commit message and the timing sentence of the fix message |
| review | Claude Opus 5.5 (judge JQ18-U7, 12 Dec; attribution.json), GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (council RESUBMIT-CODE-core-admin-w2c-PR1023, rounds 1-4, 14 Dec), Gemini 4 Neon (this lane: plan round 1; GPT 6.3 Astra's answer was cut off and not counted), GPT 6.3 Astra (shape round 2 on tree 0fb89e09, prose round 1) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context; the writer gate ran it on Opus 5.5 because Fable is constrained); cuts and reader check by GPT 6.3 Astra; the lane's edits before and after the cut and the disclosure sentence by Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec) |
| kind judgement | bug:low unchanged (denial of service only): Claude Opus 5.5 (this lane, RESUBMIT-V3-core-admin-6, 16 Dec); Gemini 4 Neon agreed in plan round 1 |
<!-- /models: QubesOS/qubes-core-admin#1023 -->
