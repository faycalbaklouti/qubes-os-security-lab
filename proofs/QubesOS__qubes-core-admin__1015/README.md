# QubesOS/qubes-core-admin#1015: preloaded disposables follow changes to the firewall and tags of their template (live test)

A preloaded disposable keeps the firewall rules and tags that it copied from its disposable template when it was created. With the stock dom0 package 4.3.53, such a disposable was still handed out after the template got a `drop` rule and a new tag, and its pings got through. With the pull request, qubesd replaced it with a new preloaded disposable that had the new rule and tag, and the pings were dropped. The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM. The logs are [before-stock.txt](logs/before-stock.txt) and [after-pr1015.txt](logs/after-pr1015.txt).

The pull request is still open on 18 Dec 2026, for QubesOS/qubes-issues#11372. Its description now links [a newer record](../QubesOS__qubes-core-admin__1015-r2/README.md) instead of this page. This page tested an earlier head of the PR.

## Result

The disposable template had `preload-dispvm-max=1`, so one disposable waited for use. The test put `drop` first in the template's firewall rules and added the tag `l4tag`.

| Check | Stock 4.3.53 | With #1015 |
|---|---|---|
| Preloaded disposable after the change | the same qube, `disp9235` | replaced, `disp409` to `disp4834` |
| Its `qvm-firewall list` | `accept` | `drop`, `accept` |
| Its tags | no `l4tag` | `l4tag` |
| `qvm-run --dispvm=<template> ping`, 3 sent | ran in the stale preload, 3 received | ran in the new preload, 0 received |
| Regression: the preload refills after use | yes, `disp8431` | yes, `disp6661` |

## One error in the qubesd journal

When the template changed, the old preload `disp409` was still starting. When the PR discarded it, qubesd logged `ERROR: Task exception was never retrieved` with a `QubesVMError: Cannot connect to qrexec agent` traceback. See 15:03:11 in [the journal](logs/qubesd-journal-pr1015-run.txt). The replacement preload started normally. This run didn't check whether stock qubesd logs the same when a preload that is still starting is removed for another reason.

## What was tested

- PR head `cf724bf8ea182be208de3eee8b24445757da0271`, tested as a backport to Qubes OS 4.3. The backport is commit `9e46df8bf5cf4c3d3f89093b417f6ed48ea73803` on `v4.3.53`.
- The runtime changes in `qubes/vm/dispvm.py` and `qubes/vm/mix/dvmtemplate.py` are identical to the PR head. The two test files kept their 4.3 version because of unrelated context conflicts ([backport-equivalence.txt](backport-equivalence.txt)).
- The PR says that without QubesOS/qubes-core-admin#1000, a preload of a template with custom firewall rules is also replaced after qubesd restarts. This run did not restart qubesd between the preload and its use.
- The build was `qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch.rpm`, installed with `rpm -Uvh`. The signed stock `qubes-core-dom0-4.3.53-1.fc41` ran the "before" run and was installed again afterwards ([package-swaps.txt](logs/package-swaps.txt)).
- Qubes OS 4.3.2 ran as a KVM guest with Xen 4.19.6, dom0 boot_id `7f0f933a`. KSM was on at the KVM host, and nothing in this test depends on timing or memory.
- The disposable template was a throwaway qube. Its net qube runs `qubes-firewall` from the stock agent 4.3.48.
- The script is [sadmin.sh](logs/sadmin.sh), case 1015. In the logs, the suffix after `e2e-l4-` identifies each qube: d15 is the disposable template and fws the net qube.

## Not covered

- `main` itself, which needs a Qubes OS 4.4 dom0.

## Files

- [logs/before-stock.txt](logs/before-stock.txt) and [logs/after-pr1015.txt](logs/after-pr1015.txt): the stock and PR runs.
- [logs/qubesd-journal-pr1015-run.txt](logs/qubesd-journal-pr1015-run.txt): the qubesd journal of the run with the PR.
- [logs/admin-1015.log](logs/admin-1015.log): the whole session, package swaps and both runs.
- [logs/package-swaps.txt](logs/package-swaps.txt): the package swaps, the checks after each one and the final restore.
- [logs/sadmin.sh](logs/sadmin.sh): the test cases.
- [logs/runadmin.sh](logs/runadmin.sh): the driver for the stock run, PR run and restore.
- [logs/admin-swap.sh](logs/admin-swap.sh): installs a package in dom0 and restarts qubesd.
- [logs/lib.sh](logs/lib.sh): helpers shared by the scripts.
- [backport-equivalence.txt](backport-equivalence.txt): a file-by-file comparison of the PR and backport changes.
- [logs/rpm-SHA256SUMS](logs/rpm-SHA256SUMS) and [logs/SOURCE_COMMIT](logs/SOURCE_COMMIT): the package hash and source commit.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

<!-- models: QubesOS/qubes-issues#11372 -->
## Models used for each step of QubesOS/qubes-issues#11372

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Fable 5.2, Gemini 4 Carbon |
| review | unknown |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council), restorations and answers to the cuts by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-issues#11372 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
