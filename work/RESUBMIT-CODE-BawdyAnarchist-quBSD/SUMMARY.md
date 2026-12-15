# RESUBMIT-CODE-BawdyAnarchist-quBSD: summary

Lane work by Claude Opus 5.5 on 15 Dec 2026. The writer gate chose Opus 5.5 while Fable 5.2 access is constrained (`family.note`). Host <lab-host> (the machine the `aws4` alias reaches), boot_id f5499e3c-8777-430a-b19c-e05bdad32330. The first run stopped at 13:27Z without a STATUS; the second session resumed from its files and finished at 14:25Z.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) | keep: head `286891d`, tree `30ed3291b92d969a1ac5044eb8c32c7bcec36df2` | `1 file changed, 2 insertions(+), 2 deletions(-)` before and after (same commit) | The repository has no tests and no CI. `style-check --kind commit-msg` and `--kind shape`: 0 failures, 0 warnings. Shape round 1: clean | 12 Dec FreeBSD 14.5 run of the real broker, still valid because both tested files are unchanged: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md) | `JUDGE-QUEUE/items/RESUBMIT-CODE-BawdyAnarchist-quBSD-14.json` (pr-keep) |

## Decision

Keep the code (`PR-14/DECISION.md`, `PR-14/PLAN.md`). The bug is two wrong constants in the release branch of `process_x_events()`, the only code that clears the Ctrl and Shift flags. The commit sets them back to 0, as the broker's first version did. The shape round found nothing to remove. No second place does the same job: `g_clip.ctrl_dn =` and `g_clip.shift_dn =` each have 2 places on base and 2 on head. Rewording the subject to drop the `xephyr-xclip:` prefix would force-push a signed commit whose tree wouldn't change, and all three shape critics said to keep it.

Security grounds (the tag stays `[sec:low]`): a program in a quBSD GUI jail whose Xephyr window the user is typing into can read text copied in another jail's nest without a paste. The broker's spec says its paste check exists to prevent exactly that. Precondition: the opt-in broker is running, the copy is under 20 seconds old, Ctrl was pressed once since the broker started, and the user types a plain `v` in that window. Shown with the real broker on FreeBSD 14.5 (Xvfb host display, two Xephyr nests): 3 of 3 runs served before the fix and 3 of 3 denied with it.

## Who wrote what

- Patch: Claude Opus 5.5 (12 Dec, lane QUBSD-14; re-signed by judge JQ10, Claude Opus 5.5). Claude Opus 5.5 wrote it again from `main` in this lane on 15 Dec with a byte-identical file, and it is kept unchanged.
- Commit message: Claude Opus 5.5 (12 Dec), kept.
- DECISION.md, PLAN.md, FACTS.md, push.md, RESPONSES.md, the bundle and the queue item: Claude Opus 5.5 (this lane).
- Shape review: council round 1 by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Those are two families other than the author's, and each slot was answered by its own model. All three said `ship`, with 0 blocking points.
- PR body: not written here. The prose step writes it again from `PR-14/FACTS.md`, because the current body has text by Gemini 4 Carbon and Gemini 4 Neon (RESUBMIT-ATTRIB).

## Records

- Council: `COUNCIL/RESUBMIT-CODE-BawdyAnarchist-quBSD-14/` has PLAN.md and round-1 (shape: PROMPT, three critiques, SUMMARY `RESULT: clean`, RESPONSES.md answering every point, TREE.txt with `30ed3291`).
- Lane: `PR-14/` holds DECISION.md, PLAN.md, FACTS.md, push.md, `quBSD-14-keep.bundle` (verified in a fresh upstream clone, `logs/bundle-verify.txt`), commit-msg.txt, pr-14-current.patch, REPO-NORMS.md and the `logs/` folder (identity checks, rewrite from `main`, style checks). The lane notes are in NOTES.md.
- Skills: loaded at 11:32Z and again at 13:55Z (session 2, before any edit). No repository guide exists for quBSD, so its norms were measured from its own log (`PR-14/REPO-NORMS.md`).

## Checks that decided nothing needs redoing

- Live state at 13:42Z: `main` `54b18b3`, PR head `286891d`. The GitHub snapshot of 13:08Z shows no comment, review or label by anyone else. The only open PR on the repository is ours (anonymous API, 14:22Z).
- `main`'s `c_code/xephyr-xclip.c` is the file the 12 Dec run tested as stock (blob `076d9a39`), and the PR's file is the tested fix (blob `b9da3c19`). So no new end-to-end run and no proof-for-publish folder were needed.
- Duplicates: docs/submissions.md lists only our #14 and #13. The judge queue holds two items for #14, both done (`QUBSD-14-pr14-rebase`, `QUBSD-14-issue13-comment`), and one retitle of #13 (`PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13`, same `[sec:low]` tag).

## Left for others, and not submitted

- The prose step writes the body from FACTS.md, then a pre-judge adds `body_file` and the verdict. No reply is owed, because nobody asked for a change, so the item has no `reply_file`.
- Not tested, as before: a real Xorg session with jailed apps, quBSD's installer, middle-click paste and lease expiry. The diff touches neither of the last two.
- Two observations stay out of any submission: the spec says the lease is 10 seconds while the code gives 20, and both Ctrl keys share one flag, which fails closed. Neither has user impact worth a maintainer's time.
- VMs: this lane started none. The 12 Dec FreeBSD VM of lane QUBSD-14 is no longer running. The local clones are deleted.
