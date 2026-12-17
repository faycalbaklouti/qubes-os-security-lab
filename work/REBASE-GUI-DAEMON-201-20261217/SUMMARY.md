# REBASE-GUI-DAEMON-201-20261217: summary

QubesOS/qubes-gui-daemon#201 ("Keep qube popups below the xfce4-screensaver lock screen [bug:mid]") is rebased onto `main` cd07eadd, which has our #193 since marmarek merged it at 13:55 UTC today. The rebased branch is tested end to end on real hardware and reviewed by another model family. It is queued for the judge as `JUDGE-QUEUE/items/REBASE-GUI-DAEMON-201-20261217.json` (kind `pr-revision`). Nothing was pushed or posted.

## The conflict and its resolution

#193 made `handle_map()` call its new `map_vm_window()` where #201 had moved the stacking check in front of a plain `XMapWindow()`. That one hunk conflicted; commit 1 applied unchanged. The resolution keeps the PR's stacking check and puts it before `map_vm_window()`. For an override-redirect window that helper is exactly `XMapWindow()`, and for managed windows it keeps #193's map-request tracking. The added and removed lines of both commits are byte for byte the PR's; messages and author dates are kept. The functions #193 changed are unchanged on the branch, and nothing else changes: 1 file, 18 insertions, 16 deletions, as before.

| | |
|---|---|
| Head (unsigned) | `880c3b051a92d91c51543bf26828f8599e4da071` |
| Tree | `972b95cfc5d430a80ad695a7662a637d977c19b9` |
| Base | `cd07eadd039f2108985020fb8c28769a92d650f3` |
| Replaces PR head | `3ff5bfcc27134a9ae412d931b5135a3663c1c278` (no comment, review or label; re-read 16:50 UTC) |
| Bundle | `qubes-gui-daemon-201-rebased.bundle`, sha256 `7e668fa27f553eb407e29c4fcd9035820971159e77e867c52c57cfdf12875f71` |

## Results

Builds of `main`, commit 1 and the branch, in a Fedora 41 container with the spec's build dependencies: `make all BACKEND_VMM=xen` with `-Werror`, 0 warnings each; black clean; the 9 mic unit tests pass; RPMs built from the spec. An ASan and UBSan build of qubes-guid runs `--help` and an early exit with no sanitizer error on all three trees. That build needs `-Wno-error=stringop-truncation` for a pre-existing `strncpy()` warning, a false positive (TRACKER-NOTES.md 1).

End to end on bare-metal Qubes OS 4.3.2 (the perf2bm host, KSM off), real xfce4-screensaver lock screen, a qube mapping an override-redirect popup every 100 ms:

| Build | Popup above the blank lock screen | Frames showing it | Above the floaters lock screen | Frames showing it |
|---|---|---|---|---|
| `main` | 15,040 of 15,040 mapped samples | 143 of 5,270 | 14,281 of 14,281 | 431 of 5,459 |
| commit 1 only | 6,486 of 15,001 | 95 of 7,041 | 6,401 of 13,394 | 247 of 5,785 |
| branch | 0 of 18,209 | 0 of 4,628 | 0 of 14,167 | 0 of 7,281 |
| `main` again | 12,797 of 12,797 | 166 of 6,829 | 11,942 of 11,942 | 568 of 7,688 |

Unlocked, the popup is the top-most window in every sample on every build. The #193 checks (withdraw, the override-redirect reproducer with 105 races, the 13-check must-keep list) give identical results on `main` and the branch, the same as #193's run 7. The run held LOCK and LOCK.display from 16:09:51Z to 16:25:19Z, restored the stock packages with `rpm -V` clean, removed its throwaway qube and its kit folder, and logged START, SWAP, END and CLEANUP in SWAP.log.

Proof folder: `proof-for-publish/QubesOS__qubes-gui-daemon__201-rebase/` (README, logs, frame tables, screenshots, patches, build logs, kit). It is not published yet; the proof step publishes it and fills the links in body.md.

## Text

The body is written again, because the live one no longer matches: it says #201 overlaps #193 and that both runs used the PR's original tree. Draft by prose_writer.py (Claude Opus 5.5, clean context); cut-only council with a reader test by GPT 6.3 Astra, clean. Three recorded edits follow the round's rules: an untested-notifications clause restored after a cut turned it into an unsupported claim, "on real hardware" restored, and the #194 sentence the reader skimmed deleted. style-check: body 0 FAIL, 1 WARN (the one-sentence disclosure); commit messages 0 FAIL, 0 WARN; shape 0 FAIL, 1 WARN (34 lines, the PR's size, reasons in NOTES.md); proof README 0 FAIL, 2 WARN (NOTES.md). The title is unchanged.

## Models, per step

| Step | Model |
|---|---|
| Rebase and conflict resolution, test scripts, the run, proof README, notes | Claude Opus 5.5 (this lane; all 153 assistant messages of the transcript up to the queue step are `anthropic/claude-opus-5-5`; Fable was unavailable at the start) |
| Plan review (council round 1) | GPT 6.3 Astra (actual gpt-6.3-astra): choice A, 3 blocking points on the test plan, all accepted |
| Shape review of tree 972b95cf (round 2) | GPT 6.3 Astra (actual gpt-6.3-astra): ship, no blocking point |
| PR body draft | Claude Opus 5.5 via prose_writer.py (MODEL.txt: claude-opus-5-5) |
| PR body cuts and reader test | GPT 6.3 Astra (assigned critic; prose rounds record no actual model) |
| The PR's code before this rebase | Claude Opus 5.5 (13 Dec, and its rewrite of 16 Dec reviewed by GPT 6.3 Astra) |
| #193's test scripts, reused unchanged | Claude Fable 5.1 and Claude Opus 5.5 (that proof's model list) |

## For the judge and the orchestrator

- No reply is owed: nobody has commented on or reviewed #201.
- `main` was still cd07eadd at 16:50 UTC. If it moves before the push, the bundle still applies to its own base; check the PR's mergeability after the push.
- #194 (besendorf) still adds `kscreenlocker_greet` to the same default list; whichever merges second needs a one-line rebase.
- Two pre-existing findings on `main` stay in the tracker (TRACKER-NOTES.md): a GCC false positive that breaks only sanitizer builds, and an 11-byte libconfig leak on an early exit. Neither is worth a PR.
