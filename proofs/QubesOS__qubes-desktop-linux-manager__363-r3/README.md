# qubes-desktop-linux-manager#363: Qubes Update after an infinite progress value

Qubes Update stops showing the results of an update when a qube's update agent reports an infinite progress value. The fix catches `OverflowError` in the clause that already skips progress lines it can't parse, so the reader goes on to the next line.

The branch has two commits: the one-line fix, then the test that needs it. Its tree is `f97668588633a3800c426f279ca6a8b58eba5f47`, the same tree as the revision `5d114996` that the live run below installed. Only the commit layout and the messages differ.

## Live run on Qubes OS 4.3.2

The full run is on its own page: [QubesOS__qubes-desktop-linux-manager__363-r2](../QubesOS__qubes-desktop-linux-manager__363-r2/README.md). It ran on bare-metal Qubes OS 4.3.2 with the change backported onto `v4.3.26`, because a dom0 package built from `main` doesn't install on 4.3. Two throwaway templates reported 10, inf, 50, 100 and 25, 50, 75, 100 as progress.

| `qubes-update-gui`, both templates | official `4.3.26-1` | `4.3.26` + this change |
|---|---|---|
| GUI log | `OverflowError: cannot convert float infinity to integer` | no traceback |
| row of the template that reported inf | stays at 10%, no result icon | result icon |
| update with only finite values | result icon | result icon |

The decisive lines of its run log, official package:

```
   GUI log: Exception in thread Thread-2 (read_stderrs):
   GUI log: Traceback (most recent call last):
   GUI log: OverflowError: cannot convert float infinity to integer
```

With the change the log has no traceback. On 4.3 the dialog still reaches "Update finished" with Next enabled. On `main` the page instead stays at "Update in progress..." with Next disabled, as a container test on the 363-r2 page shows (`unit-and-ci.txt` there).

The screenshots are [363-official-again-mixed.png](../QubesOS__qubes-desktop-linux-manager__363-r2/363-official-again-mixed.png) and [363-patched-mixed.png](../QubesOS__qubes-desktop-linux-manager__363-r2/363-patched-mixed.png). The logout dialog in the second one came from another test session on the same screen. It covers neither row.

## Unit test and CI

`unit-and-ci.txt` holds the runs in the repository's CI image. The fix commit alone passes the existing suite: 446 passed, 1 skipped. With the test commit, 447 passed, 1 skipped. Pylint gives 10.00/10, and mypy and black are clean on both commits. The new test fails on the code of `main`, passes on the branch and fails again with the fix commit reverted. `main` itself gives 446 passed, 1 skipped.

The CI ran on commits `b6207a7` and `e942a20`. Their messages were reworded afterwards (commits `981a1f8` and `bbe28c2`), and the trees are the same.

## Not covered

A real update with network access. Finite values outside 0-100 aren't part of this change, and they don't stop the reader.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the tests, with nothing checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-manager#363 -->
## Models used for each step of QubesOS/qubes-desktop-linux-manager#363

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: found in the 9-12 Dec expansion passes, no session on record) |
| verification | Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec proof); Claude Opus 5.5 (lane RESUBMIT-CODE-desktop-linux-manager, 15 Dec live run 363-r2 on the same tree); Claude Opus 5.5 (this lane, 16 Dec: CI per commit and three arms in the CI image) |
| code | Claude Opus 5.5 (this lane: every changed line typed in this session, same tree as the 15 Dec revision by Claude Opus 5.5 in lane RESUBMIT-CODE-desktop-linux-manager; original version by Claude Opus 5.5 per attribution.json) |
| review | Claude Opus 5.5 (judge JQ4-L2b, 12 Dec, earlier body), GPT 6.3 Astra and Gemini 4 Neon (council RCODE-dlm-363, 15 Dec, shape ship on the same tree), GPT 6.3 Astra (this lane's council: round 1 plan, round 2 patch clean, round 3 shape ship on f9766858; body rounds 1-2 clean) |
| text | Claude Opus 5.5 (this lane: FACTS.md, prose_writer.py draft, disclosure sentence); cuts by GPT 6.3 Astra (body rounds 1-2); body.md is the last round's cut text byte for byte, nothing restored or changed after the cut |
| kind judgement | unknown (original tag [bug:low]; marmarek labelled it Low priority on 9 Dec); kept unchanged by Claude Opus 5.5 in this lane |
<!-- /models: QubesOS/qubes-desktop-linux-manager#363 -->
