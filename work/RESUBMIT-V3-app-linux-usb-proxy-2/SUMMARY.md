# SUMMARY: RESUBMIT-V3-app-linux-usb-proxy-2

One PR in scope: QubesOS/qubes-app-linux-usb-proxy#66 `[bug:mid]`. Decision: **keep** the code. The one commit is split into a fix commit and a test commit with the same final tree, and the PR gets a new body. Queued as `pr-revision`.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#66](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/66) `[bug:mid]` | keep, with the commit split and a new body | 2: `3f1786d` fix (core3ext.py), then `9fb3ceb` test (tests.py); tree `8de59312`, the same as the old head `2fcea6e` | 2 files changed, 24 insertions(+), 4 deletions(-) against `4591e95`, before and after | TC_30 with upstream core-admin and core-qrexec on aws2: base 15 OK, fix 15 OK, fix + test 16 OK, test with the fix reverted FAILED (5 subtests), both commits on main `9d4e53d` 16 OK. mypy (CI command) clean on base and branch | 12 Dec bare-metal proof, still valid because the tree is unchanged: [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md); new addendum to publish: `proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/` | `JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-usb-proxy-2-PR-66.json` |

## Council
- Code item `RESUBMIT-V3-app-linux-usb-proxy-2-PR-66`: plan round 1 was blocking. It had 4 points: one fold per run, the package scope of the bare-metal run, the disclosure's wrong "AI found it" (the bug came from a user report), and the short-code behaviour change. All four were answered in RESPONSES.md and FACTS.md, and the addendum page was added for the package scope. The shape round 2 says `ship` on tree `8de59312baa00ec552cee5e1c11feaf36f6b8895` (TREE.txt in the round folder), with no edits after it. Critic: GPT 6.3 Astra.
- Body item `RESUBMIT-V3-app-linux-usb-proxy-2-PR-66-body`: prose rounds 1, 2 and 3 were all clean, and every cut was taken. The final body.md is round 3's cut-body.md, except that `(ADDENDUM_URL)` became `(PROOF_URL)`, which round 3's RESPONSES.md records. Critic: GPT 6.3 Astra.
- Every round has its RESPONSES.md.
- Known gap: the Testing fold has six short result sentences plus two link lines, one more than the three-to-five standard. Rounds 2 and 3 asked the critic to merge them, but it only shortened words. All three rounds are used, so the fold stays as cut. Every sentence in it carries a required fact. The judge may hold the item for this.

## style-check
- body.md (`--kind pr-body --repo QubesOS/qubes-app-linux-usb-proxy --title "q-dev: treat a malformed USB interfaces value as unknown [bug:mid]"`): 0 failures, 0 warnings. Before round 1, four WARNs were fixed in the draft: the lead named code, a parenthetical with dense identifiers, and the disclosure was too long and later had a semicolon.
- Commit messages (`--kind commit-msg`): both had 0 failures and 0 warnings.
- Branch (`--kind shape --git usbp --base 4591e95`): 0 failures, 0 warnings. 12 changed non-test lines, 12 test code lines.
- Addendum README (`--kind issue`): 0 failures and 0 warnings after the fixes. The first run failed for the missing disclosure line and warned about the lead, a parenthetical and identifier density.
- black `-l80 --check` proposes the same 12 lines on the base as on the branch. That comes from black 26.12 version drift, not from our hunks.

## Models, per step
- This lane (`out.jsonl`; `PI_MODEL` claude-opus-5-5): decision, commit split, the test commit's message, unit re-runs, PLAN, FACTS, responses, push.md, queue item and the addendum README were all done by Claude Opus 5.5.
- Body: Claude Opus 5.5 wrote it through prose_writer.py (`WRITER-OUT ... model=claude-opus-5-5`). GPT 6.3 Astra made the cut-only edits. Claude Opus 5.5 (this lane) removed one history sentence, reworded three sentences before round 1 and added the disclosure sentence.
- Critiques: GPT 6.3 Astra in every round (plan 1, shape 2, prose 1-3). No refusal fallback answered.
- Earlier steps (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB):
  - finding: Gemini 4 Carbon (EXP-U2). The issue itself was reported by librootorg on 4 Dec.
  - verification: Claude Fable 5.2 (EXP-U2-ver).
  - code: Claude Fable 5.2 (EXP-U2-ver, ses_d951eab18ffe5pUmWhSeZmWWoD, transcript evidence in the workstation's OpenCode store, not on aws2). That session was a Claude one, not a lanes4 lane, so the code was kept rather than rewritten.
  - original review: unknown.
  - original text: Claude Opus 5.5 (EXP-U2-sub).
  - kind judgement: unknown for the original tag. This lane and plan round 1 re-checked it and kept `bug:mid`.

## For the orchestrator
- Publish `proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/` first. It holds README.md, unit/*.log and other-packages/*.diff, and `git check-ignore` on the tracker shows only the `!proofs/**/*.log` include rule. The body's `PROOF_URL` points to it.
- Duplicate check: #66 is our own PR in docs/submissions.md. No other open PR for qubes-issues#11339 appears in the PR's closing references, and no JUDGE-QUEUE item named it before this one.
- This lane started no VM or qube.
