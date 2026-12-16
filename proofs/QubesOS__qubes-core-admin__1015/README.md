# QubesOS/qubes-core-admin#1015: preloaded disposables follow template firewall and tag changes (live test)

**Result: the PR fixes the bug in a live Qubes OS 4.3.2 dom0.** A disposable template had
`preload-dispvm-max=1`. After the template got a `drop` rule and a new tag, the stock package kept the
already-preloaded disposable with the old `accept` rules and old tags, and `qvm-run --dispvm` handed it out:
its pings got through. With the PR the preload was replaced by one with the new rules and tag, and the
pings were dropped.

| Check (template: add `drop` at the top, add tag `l4tag`) | Stock 4.3.53 | With #1015 |
|---|---|---|
| Preloaded disposable after the change | same qube (`disp9235`) | replaced (`disp409` -> `disp4834`) |
| Its `qvm-firewall list` | `accept` | `drop`, `accept` |
| Its tags | no `l4tag` | `l4tag` |
| `qvm-run --dispvm=<template> ping` (3 sent) | ran in the stale preload, 3 received | ran in the new preload, 0 received |
| Regression: preload refills after use | yes (`disp8431`) | yes (`disp6661`) |

## Observed
- When the template changed, the old preload (`disp409`) was still starting. The PR discarded it, and qubesd
  logged `ERROR: Task exception was never retrieved` with a `QubesVMError: Cannot connect to qrexec agent`
  traceback for that discarded start (`logs/qubesd-journal-pr1015-run.txt`, 15:03:11). The replacement preload
  started normally. Whether stock qubesd logs the same when a starting preload is removed for another reason
  was not checked.

## What was tested
- PR head tested: `cf724bf8ea182be208de3eee8b24445757da0271`, as a release4.3 backport (commit
  `9e46df8bf5cf4c3d3f89093b417f6ed48ea73803`): the runtime changes in `qubes/vm/dispvm.py` and
  `qubes/vm/mix/dvmtemplate.py` are identical to the PR head; the two test files kept their 4.3 version because
  of unrelated context conflicts (`backport-equivalence.txt`). The PR mentions that without #1000 a preload of a
  template with custom firewall rules is also replaced after a `qubesd` restart; this run did not restart
  `qubesd` between the preload and its use.
- Built as `qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch.rpm`, installed with `rpm -Uvh`; signed stock
  `qubes-core-dom0-4.3.53-1.fc41` for the "before" run and restored afterwards (`logs/package-swaps.txt`).
- Environment: nested Qubes OS 4.3.2 lab on AWS (KVM; KSM on in the host, not relevant here), Xen 4.19.6,
  dom0 boot_id `7f0f933a`; throwaway disposable template `e2e-l4-d15` behind NetVM `e2e-l4-fws` (stock agent
  4.3.48). Script: `logs/sadmin.sh` case `1015`.

## Not covered
- `main` itself (needs a 4.4 dom0).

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
