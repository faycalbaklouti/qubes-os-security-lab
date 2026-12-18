# Submission-kit rules (lanes L1a, L1b, L2, L3a, L3b)

These lanes PREPARE upstream submissions for verified findings that were never submitted. They do not post
anything (no issues, PRs, comments, mails, pushes). A separate skeptical judge decides what goes out.
Read `/tmp/opencode/completion-20261212/BRIEF.md` first (hard rules). Load and follow the skills
`clear-human-communication` and, for QubesOS/* targets, `qubes-maintainer-review`.
Also load `qubes-code-quality` for every patch and `qubes-description-quality` for every planned text; run their final checks (C8, D6) before queueing.
Read the repository's guide in `qubes-code-quality/references/repos/` first, and run `~/.omo/agent/skills/qubes-description-quality/tools/style-check` on every planned text (`--kind mail` for list mail) and commit message before queueing.

Context you must respect:
- On 11 Dec 2026 marmarek (Qubes lead) wrote on `QubesOS/qubes-vmm-xen#230`: "please do not open minor pull
  request, as you are basically doing denial of service on our review." We already have ~80 open PRs upstream.
  So a new QubesOS/* PR is only worth it for a real, tested bug with clear user or security impact. Everything
  else is recorded as "not sent upstream, and why" in the tracker. Sibling/community repos: same spirit.
- Several earlier submissions were rejected for: duplicates of maintainer work, behaviour that is by design
  (`#11367`, `#11365`), over-engineering (`#362`: "literally has a one-line fix"; `#484`: no ctypes), denylists
  instead of allow-lists (`core-agent-windows#21`), and AI-sounding walls of text (`#1006`, `#484`).

For each item in your list:
1. Read the tracker's advisory text and patch (paths given in your prompt; tracker checkout on AWS at
   `/srv/qubes-lab/tracker`, patch bundles under `patches/verified/`).
2. Freshness: fetch the current upstream default branch (fresh blobless clone or `git fetch` in your lane dir;
   do not modify shared working trees). Is the bug still present? Record the SHA. Check upstream commits touching
   the same files since the audit.
3. Duplicates and design intent: search the repo's open AND closed issues and PRs (and `QubesOS/qubes-issues`
   for QubesOS components) for the same topic; read the project's docs to make sure the behaviour is not
   intentional. If someone already reported or fixed it, say so and stop.
4. Threat model: who is the attacker, in which real setup (default install vs opt-in), and what exactly do they
   gain? dom0-on-dom0 and root-in-the-same-qube are not security issues. Say plainly when an item is a
   functional or hardening bug.
5. Verify on current code: a deterministic pre-fix FAIL and post-fix PASS test (pytest for Python, ASan/UBSan
   with -Wall -Wextra -Werror for C, shellcheck/`sh -n` plus a behavioural test for shell, `nft -c -f` / netns
   packet tests for firewall rules). Where the component runs in the live lab and a test cannot disturb shared
   system qubes, also run it live (dom0 via `/srv/qubes-lab/scripts/dom0-exec-locked.sh` on AWS; use a
   throwaway qube you create and delete; never reconfigure sys-net/sys-firewall/sys-usb/sys-whonix
   permanently). Record exact versions. Keep evidence tiers honest.
6. Patch: the smallest idiomatic fix on current upstream, one problem per patch, the project's own tests and
   linters green (pylint/black/mypy where the project uses them, `make check`, etc.), commit message short and
   plain (subject <= 60 chars for QubesOS; `Fixes QubesOS/qubes-issues#N` only if it fully fixes it). Leave
   commits unsigned (the orchestrator signs at submission time); author
   `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
7. Texts: for QubesOS components an issue in the exact official template (### Qubes OS release /
   ### Brief summary / ### Steps to reproduce / ### Expected behavior / ### Actual behavior /
   ### Additional information; ~15-30 lines) and a PR description (about 8-20 lines of summary, then the full test traces: exact commands and verbatim
   output for before, after and the regression check, each in a collapsed <details> block; no arbitrary byte cap,
   never drop important information to save space), both ending with `Written with AI assistance.` For sibling repos: follow that project's
   templates and contribution rules (check CONTRIBUTING, DCO/CLA, AI policy; if the project forbids AI-assisted
   contributions or requires a real-name sign-off, mark the item "do not submit: <policy>"). Lead with what
   breaks for whom; give a 1-3 command reproducer; state what was and was not tested.
7b. End-to-end proof (user rule, 12 Dec): before a kit counts as ready, run the patched component end to end in
   its real environment (see BRIEF "End-to-end proof"), before and after, with a normal-use regression check, and
   store the proof (commands, versions, outputs, screenshots for anything visible) in `kits/<item-id>/proof/`.
   The PR/issue text gets a short "Tested" paragraph that states this and will link the published proof, and
   below it the full verbatim traces of each run in collapsed <details> blocks (user rule, 12 Dec). Screenshots and
   videos are full-screen captures of the real display (dom0 root window or the VM's whole framebuffer), never
   cropped window grabs or simulated GUI; a short video when the behavior is a sequence.
8. Your own priority opinion: SUBMIT (issue+PR), ISSUE_ONLY, COMMENT_ON_EXISTING (e.g. offer a patch on an open
   issue), or DO_NOT_SEND (with the reason from the accepted list), plus the title suffix `[<kind>:<priority>]` (BRIEF "Title suffix"), and for a QubesOS/qubes-issues issue the matching template ("Minor bug report (Markdown template)" for every `:low` report except a feature request).

Output per item in your lane dir: `kits/<item-id>/` containing `VERDICT.md` (facts, tier, versions, attacker,
recommendation), `issue.md`, `pr.md`, `commit-msg.txt`, `patch/*.patch` (git format-patch on the upstream SHA),
`tests/` + `logs/` (pre-fix and post-fix runs). Plus a lane `SUMMARY.md`. Final message: one table row per item.

## Maintainer-view pre-review (palainp, 12 Dec)
- **Maintainer-view pre-review and calm review replies (palainp, Qubes forum 12 Dec, post 44428/101):** our PRs answered their issue but had "no 'bird's-eye view' of the project", which leaves "a future maintenance burden with a lot of code lines that are very focused on issues", and quick fix pushes after a review left him "wondering if I took enough distance from the issue and the PR to give an approval". So: before any PR is posted, a separate reviewer agent acts as that project's maintainer, reads the repository as a whole (structure, existing helpers, conventions, related code paths) and looks for the more general fix that is still small; issue-shaped code that a maintainer would have to carry is reworked or not sent. After a maintainer's review, don't push an instant fix: redo the maintainer-view review, then push one considered revision with a short reply as soon as it is ready (no fixed waiting period; user, 14 Dec: "no need for arbitrary delays like 24h for anything"), and raise design questions with the maintainer instead of guessing. For palainp's projects (the Mirage unikernels) and any maintainer who asks the same, file the issue first and wait for the maintainers' or users' reaction before sending a PR. Fewer, better PRs beat speed (ben: "Less PRs, but more quality").

## Judge queue (12 Dec, removes the orchestrator bottleneck)
- When a planned public text is ready (PR body, issue edit, new issue or PR, comment, reply, mail), don't post it and don't wait for the orchestrator: add a manifest to `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/` on AWS as described in `JUDGE-QUEUE/README.md`, then stop. Standing judge workers review and post it.
