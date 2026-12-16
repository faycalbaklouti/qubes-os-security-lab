# PREJUDGE-20261216-0855-6: summary

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL claude-opus-5-5, provider anthropic, no fallback in this session). I wrote none of the patches or texts. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, written to a temp file and renamed into place. I didn't touch claimed/, held/, done/, prejudge/, any item, body, bundle or other lane's file. I ran no council round and started no subagent.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (with clear-human-communication rules from AGENTS.md) 2026-12-16T09:00Z

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-gui-daemon-2-PR-191 | post | One-line fix on main replaces a 46-line parser rewrite; every check passes. The critics and lane w2a recommended closing #191 (code-analysis find, dom0-only). I let it go on the user's 16 Dec rule, and the orchestrator can still close it. | body 0 FAIL / 1 WARN (lead); commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-gui-daemon-2-PR-195 | post | User-reported dom0 semodule failure (#10373), same compiled module, every check passes. | body 0 FAIL / 2 WARN (lead, W11); commit-msg 0 FAIL / 1 WARN (prefix `selinux:`); shape 0/0 |
| RESUBMIT-V3-gui-daemon-2-PR-196 | post | Same tree as the PR head, new message and body; every check passes. The critics recommended closing it (no known trigger); same note as #191. | body 0 FAIL / 1 WARN (lead); commit-msg 0/0; shape 0 FAIL / 1 WARN (size 32) |
| RESUBMIT-V3-gui-daemon-2-PR-200 | post | Two small commits (abort guard, leak fix) replace the 65+/45- change; tested RPM's `.text` matches this tree. | body 0 FAIL / 1 WARN (lead); commit-msg 0/0 on both; shape 0 FAIL / 4 WARN (same-stmt) |
| RESUBMIT-V3-gui-agent-windows-PR-15-body | post | Body-only edit the orchestrator decided at 07:34Z; describes omeg's approved head 582914b6. | body 0 FAIL / 6 WARN (T1, W5 x2, S6 x3) |
| RESUBMIT-V3-gui-agent-windows-2-PR-16 | hold | omeg approved dc8ae589. The item force-pushes the same tree with only a new commit message, which replaces the approved commit and may dismiss the approval. The orchestrator ruled out the same move for #15. Fix: an orchestrator line naming this item, or a pr-body-edit on dc8ae589 from lane RESUBMIT-V3-gui-agent-windows-2 with the current title and a corrected disclosure. | body 0 FAIL / 1 WARN (S6 disclosure); commit-msg 0/0; shape 0/0 |

## Answers to the warnings

- `lead` (#191, #195, #196, #200): each first sentence names the option, package, X properties or dom0 process the reader must recognise. That is acceptable for these maintainers, and cut-only rounds can't reorder it.
- `W11` (#195): the sentence names the three policy constructs that move. A reviewer needs them.
- `prefix selinux:` (#195 commit): it names the changed directory and is the PR's existing title.
- `size 32` (#196 shape): the reason is in the lane's DECISION.md (the pointer kept for `XFree()`, the moved check). The tree is unchanged from the PR head.
- `same-stmt` x4 (#200 shape): the six existing `pa_stream_cork()` call sites now call the helper. The number of call sites didn't grow.
- #15 body: `T1` "In seamless mode," names the mode the bug needs. `W5` "seamless" is the Qubes mode name. `S6` on line 3 joins the two sides of one effect. `S6` x2 on the disclosure is there because the disclosure must be one sentence.
- `S6` on the #16 disclosure: same reason.

## What I checked

- Bundles: each head's tree equals `tree_hash`. Every patch series equals the last code round's `final.patch` or `final.diff` byte for byte, ignoring index lines and dates. The author and committer are the noreply identity, with no `Co-authored-by` or `Signed-off-by`. None of the repositories has a C test harness, so no test commits apply.
- Bodies: each body is the last prose round's cut text, apart from these changes:
  - The publisher's `PROOF_URL` permalink was filled in.
  - Trailing whitespace was removed.
  - For #195 and #200, the lane deleted the sentences the reader quoted in answer 6, which the round's own next-step instruction allows.
  - For #195, the lane corrected its own disclosure sentence to the true attribution: users reported the bug (attribution.json names Nurmagoz).
  - For #15, the three tracker links were moved from e6bda377 to 238befc8. All of them answer 200.
- Transcripts on aws2: every assistant message is `claude-opus-5-5`, with no fallback, in RESUBMIT-V3-gui-daemon-2 (1035 model fields), RESUBMIT-V3-gui-agent-windows-2 (595) and RESUBMIT-V3-gui-agent-windows (100 plus 290 in attempt-1). lanes4 doesn't resolve, and none of these lanes ran there.
- Proof pages at tracker 238befc8 (origin/main): the body numbers appear there, and each "Models used for each step" table matches attribution.json and the transcripts.
- Priority and kind: no PRIORITY-* verdict and no SEC-KIND-XFAM confirmation covers these PRs. The tags match the linked issues (#11330 and #11356 are both `[bug:low]`).
- Live state at 09:14Z: the PR heads from `git ls-remote` are unchanged (c61820de, 987b810b, bd2b839c, 91b48a02, 582914b6, dc8ae589). The PR pages over HTTPS show no new comment or review by anyone but us; the only other entries are omeg's reviews on #15 and #16 and marmarek assigning omeg.

## What is missing

- **API timeline read:** the final timeline read through the anonymous API failed. Other lanes had used up the quota (0 of 60 left), so I didn't retry. The heads come from git, and the comments and reviews come from the live PR pages instead.
- **Builds:** I didn't rebuild the branches. The per-commit `-Werror` builds with 0 warnings are the lane's record (NOTES.md, build logs).

## Model record

| Step | Model |
|---|---|
| All checks, the style-check runs, the verdicts and this summary | Claude Opus 5.5 (this session; no refusal fallback) |

Scratch (checker outputs, the verdict copies, clones) is under `/srv/lanes/PREJUDGE-20261216-0855-6/scratch/` on aws2. The style-check outputs are copied to `style/` in this lane dir.
