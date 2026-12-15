# End-to-end proof lanes for already-open PRs (L1..L8 and similar)

Goal (user, 12 Dec): every open PR is FULLY PROVEN: its current head tested end to end in its real environment,
with public raw proof linked from the PR body. Fix blockers instead of stopping. If a PR truly cannot be tested end
to end, it becomes a draft that says exactly what is untested.

Inputs: `/srv/qubes-lab/runs/completion-20261212/PX0-proof-inventory/` (`inventory.json`, `PLAN.md` with a per-PR
plan; local copy `/tmp/opencode/completion-20261212/PX0/PLAN.md`). Read `/tmp/opencode/completion-20261212/BRIEF.md`
first (environments: bare-metal `perf2bm`, nested lab `dom0-raw`, second lab `e2e1-dom0` when announced; perf2bm
approvals and lock; hygiene). Load skills `clear-human-communication` and `qubes-maintainer-review`.
Also load `qubes-code-quality` (C4: three arms, built as shipped) and `qubes-description-quality` (D2.6: the full traces stay folded in the PR, per the user's 14 Dec decision; the visible text passes D0 and its length is reference data; run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` `--kind pr-body` after every body edit and `--kind issue` on every proof README and advisory before publishing).

For each PR in your lane:
1. Re-read the PR live (head SHA, body, comments, reviews, CI). If a maintainer asked for changes, do not
   contradict them; note it.
2. Build the PR head the way it ships when feasible (RPM for dom0/Fedora, DEB for Debian/Whonix templates, the real
   binary/script otherwise; Qubes builder or a matching distro container on AWS), and a stock build of the same base
   for "before". Copying the changed files over an installed package is acceptable only when you also show the
   installed version and file hashes before and after, and restore them.
3. Run the real user-facing scenario before (stock) and after (PR head) on a live Qubes OS system, plus a normal-use
   regression check. Use throwaway qubes and remove them: in your own private lab give them role names (`work`, `vault`, `test-hvm`) so public traces carry no lab names; on shared hosts keep the unique `e2e-<lane>-*` names, and map them to role names in any excerpt meant for publication (say so in the proof README); back up and restore every dom0 file
   you change, under `flock /root/e2e/LOCK` on perf2bm (or the lab's equivalent) for dom0-global steps.
4. Capture proof in `/srv/qubes-lab/runs/completion-20261212/<lane>/proof/<owner>__<repo>__<number>/`:
   `README.md` (PR head SHA tested; environment and versions (`rpm -q`/`dpkg -l`, `uname -r`, `xl info` xen_version);
   exact commands; a 2-4 row before/after table; regression result; what was NOT covered and why), raw logs, and real
   PNG screenshots for anything a user sees (visually inspect each one; non-blank; no secrets on screen). Screenshots
   are full-screen captures of the real display (dom0 root window on `:0`, or the VM's whole framebuffer over
   VNC/QMP), never cropped window grabs or simulated/stub GUI renderings; when the behavior is a sequence, also
   record a short video of the real screen (root-window frames at ~2 fps or x11grab; a WebM/VP9 video uploaded with gh_attach.py and shown in GitHub's inline player), only if it
   helps review, always with the cursor, click markers and pressed keys visible (overlay, or drawn afterwards from the
   run's timestamped event log of pointer moves, clicks and keys). Add
   anything else that spares reviewers a reproduction (pcaps, configs, generated files). (user rules, 12 Dec)
5. Write `proof/<...>/tested-paragraph.md`: the short plain testing-and-verification summary (versions, before/after, normal-use regression check, untested scope, `<PROOF_URL>` placeholder) meant for the PR body's bold collapsed `<details><summary><strong>Testing and verification</strong></summary>` spoiler — NEVER as bare visible text in the PR description (user + marmarek, 15 Dec). Lower-priority raw trace `<details><summary>...</summary>` folds sit below that bold spoiler.
5c. Clarity judgement before every post or edit (user rule, 12 Dec; overrides any checklist): before you change a PR
   body, write the planned body (or the add_traces spec plus the resulting body from a dry run) to your lane dir and
   have it judged by a SEPARATE subagent (model ai-gateway-anthropic/anthropic/claude-opus-5-5) that follows
   `/tmp/opencode/completion-20261212/CLARITY-RULES.md`: what a busy maintainer needs first, which verbatim lines prove
   the claim (visible), at most a few folds worth opening, one link to the full logs, nothing included just to tick a
   box. Apply its judgement, then post. Keep its note in `proof/<...>/clarity.md`.
5b. Publish and link it yourself (12 Dec, removes the orchestrator bottleneck): when a PR's proof is complete run
   `python3 /tmp/opencode/completion-20261212/publish_and_push.py --src <proof dir on AWS> --name <owner>__<repo>__<n>
   --row "| <owner>/<repo>#<n> | <what ran> | <result> | LINK |" --msg
   "proofs: add the end-to-end record for <owner>/<repo>#<n>"`, where LINK is a Markdown link with the text README.md
   pointing at `<owner>__<repo>__<n>/README.md` (tracker lock, scrubbing, secret scans, push; prints
   TRACKER_SHA and the README permalink). Then update the PR body in place with
   `python3 /tmp/opencode/completion-20261212/add_traces.py <spec.json>` (dry run) and `--post`: `insert_text` = the Tested
   paragraph with the README permalink, `insert_marker` = its first words, `blocks` = your traces (files in the
   tracker at TRACKER_SHA), `replace` = exact fixes of stale sentences (e.g. an old "not tested live" line); embed
   full-screen screenshots with `https://github.com/faycalbaklouti/qubes-os-security-lab/raw/<sha>/<path>`, and a video as the
   bare URL printed by `gh_attach.py`, alone in its own paragraph.
   Re-read the PR's comments and reviews first, never change text a maintainer quoted, one edit per PR, and log it:
   `/tmp/opencode/completion-20261212/log_action.sh "edited <owner>/<repo>#<n> body: Tested paragraph + traces at <sha>"`.
5a. Also write `proof/<...>/traces.md` (user rule, 12 Dec): the full test traces ready to paste below the PR
   description, one collapsed block per run, e.g. `<details><summary>Before: main 1.2.3 RPM</summary>` + a fenced
   code block with every command and its verbatim output, then `</details>`; one each for before, after, the
   normal-use regression and unit/CI output. Scrub only secrets and lab host names. No size cap beyond GitHub's
   65,536-character body limit; if a trace cannot fit, keep the complete relevant sections and say where the rest is.
6. If the test shows the PR is wrong or incomplete: fix it with the smallest change, signed commit (local key, see
   BRIEF), `--force-with-lease` push after re-reading the PR, rerun the test on the new head. If you cannot make
   it pass, record it in SUMMARY.md as NEEDS_ATTENTION (do not push half-fixes).
7. Status per PR in `SUMMARY.md` + `status.json`: FULL (proof ready), DRAFT_NEEDED (cannot be tested end to end even
   after fixing blockers; state exactly why), NEEDS_ATTENTION, or SKIPPED (with reason, e.g. maintainer already
   merged/closed).
Never post comments; never mail. Keep AWS disk use modest and clean up builds. Final message: per-PR status table.

## Maintainer-view pre-review (palainp, 12 Dec)
- **Maintainer-view pre-review and calm review replies (palainp, Qubes forum 12 Dec, post 44428/101):** our PRs answered their issue but had "no 'bird's-eye view' of the project", which leaves "a future maintenance burden with a lot of code lines that are very focused on issues", and quick fix pushes after a review left him "wondering if I took enough distance from the issue and the PR to give an approval". So: before any PR is posted, a separate reviewer agent acts as that project's maintainer, reads the repository as a whole (structure, existing helpers, conventions, related code paths) and looks for the more general fix that is still small; issue-shaped code that a maintainer would have to carry is reworked or not sent. After a maintainer's review, don't push an instant fix: redo the maintainer-view review, then push one considered revision with a short reply as soon as it is ready (no fixed waiting period; user, 14 Dec: "no need for arbitrary delays like 24h for anything"), and raise design questions with the maintainer instead of guessing. For palainp's projects (the Mirage unikernels) and any maintainer who asks the same, file the issue first and wait for the maintainers' or users' reaction before sending a PR. Fewer, better PRs beat speed (ben: "Less PRs, but more quality").

## Three-arm proof and regression list (13 Dec, from Trail of Bits' patching playbook, 2026-12-08)
The user asked us to check their playbook (blog.trailofbits.com/2026/12/08/a-patching-playbook-built-from-500-merged-fixes/); three of its practices close gaps in our proofs. Every fix (security fixes first) now shows all three:
- **Reproduce on unmodified code first, by a different agent than the one who patches.** The lane that writes the fix records the baseline reproduction; the verification lane or judge reruns the same PoC on the untouched baseline before reading the patch. If the bug doesn't reproduce there, no patch is sent.
- **Three arms, not two:** the regression test fails on the baseline, passes with the patch, and fails again after the patch is fully reverted (`git revert` or the pre-patch build), so the test is shown to depend on the fix. Put the three results in the proof's before/after table.
- **A written "must keep working" list per change:** before the after-run, list in the proof the user-visible behaviour the patched code path also serves (for example normal firewall rule changes, attaching a non-affected device, the default VPN setup) and check each one after the patch. A judge rejects a proof without that list.

## Judge queue (12 Dec, removes the orchestrator bottleneck)
- When a planned public text is ready (PR body, issue edit, new issue or PR, comment, reply, mail), don't post it and don't wait for the orchestrator: add a manifest to `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/` on AWS as described in `JUDGE-QUEUE/README.md`, then stop. Standing judge workers review and post it.
