# RESUBMIT-V3-core-vchan-xen: QubesOS/qubes-core-vchan-xen#49

Result: shape round 4 says ship on tree `4871cd11` (resume of 16 Dec 04:26Z, details below). Before it: held. The patch for #49 was rewritten in this lane on main `866285a` and proven end to end
on bare-metal Qubes OS 4.3.2. The body is written and clean. The council's three rounds (plan,
patch, patch) all blocked, and the last two bugs they found plus one found by the end-to-end run
were fixed afterwards. So the final tree `4871cd11` has had no council round and no shape round.
The skill says to hold after round 3, so the item is queued with a held note, ready to push once a
shape round on that tree says ship.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:36Z (no compaction in this session)
guide read: qubes-core-vchan-xen 2026-12-16T02:36Z

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#49](https://github.com/QubesOS/qubes-core-vchan-xen/pull/49) `[bug:low]` | rewrite (old code mostly written by Gemini, fallback chain duplicated in two owners) | 1 (`9abc46f9a024`, tree `4871cd114c07`); the repository has no unit tests, so no test commit | PR head vs its base +174 -19; earlier rebase `aa5f0b9` vs main +179 -22; final vs main +108 -29 | gcc -Werror (plain, `HAVE_RELEASE_DOMAIN_DOMID_WATCH`, RFC header), `make -C test`, stubdom syntax, 7 RPM builds; bare-metal e2e main / branch / branch+RFC headers / revert, dom0 and qubes | `proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rev-866285a/` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-vchan-xen-PR-49.json`, held: `held/RESUBMIT-V3-core-vchan-xen-PR-49.md` |

## What is open, and what releases it

1. A shape round (`council.py --kind shape`) on tree `4871cd114c07bf424dde0f75be859510c9688324`
   by another family than Claude. That would be round 4 of the code council, past the skill's
   three-round limit, so the orchestrator has to allow it. If it says ship, the item can go out as
   queued. If it says shrink, the code goes back to a writer lane.
2. Optionally a patch round on the same tree first: rounds 2 and 3 reviewed earlier trees, and the
   three fixes after round 3 are listed in `COUNCIL/RESUBMIT-V3-core-vchan-xen-PR-49/round-3/RESPONSES.md`.

The earlier held item `VCHAN-49-revision` (lane VCHAN-49-REV, tree `704a43ed811b`) is replaced by
this one and should be moved to done or dropped, so only one revision of #49 can be pushed.

## Decision (PR-49/DECISION.md)

- Rewrite, not keep. The code on #49 and its rebase came from EXP-U49, where 9 of the 11 assistant
  turns that edit `io.c` ran on Gemini, and the rebase lane has no transcript on aws2. It also had the
  "ioctl, else libxenctrl" fallback written out in two places.
- New shape: one static helper `libvchan__evtchn_status()` in io.c owns EVTCHNOP_status
  (ioctl when `<xen/evtchn.h>` defines `IOCTL_EVTCHN_STATUS`, else libxenctrl opened on first
  use). `libvchan__check_domain_alive()` and `libvchan_is_open()` call it. `use_xc_at_init()` in
  init.c keeps dom0 (`control_d`) and stubdomains on today's path. No local ioctl definition, no
  stored descriptor.
- Every changed line was written in this session by anthropic/claude-opus-5-5.

## Council record

| Round | Kind | Critic | Result | Outcome |
|---|---|---|---|---|
| 1 | plan | openai/gpt-6.3-astra | 6 blocking | all answered, plan revised (no local ABI, ENOSYS+ENOTTY, no stored fd, ...) |
| 2 | patch (tree 381bf019) | openai/gpt-6.3-astra | 4 blocking | wrong header (fixed: Linux UAPI `<xen/evtchn.h>`), sticky EPERM (fixed), errno across close (fixed), e2e (done) |
| 3 | patch (tree 381bf019) | openai/gpt-6.3-astra | 3 blocking | EPERM source (fixed: -2 for open failures), waiting forever on open failure (fixed), e2e (done) |
| body 1 | prose, cut-only + reader | openai/gpt-6.3-astra | clean | 10 cuts taken; one cut fact restored (how dom0 is detected) |

The end-to-end run on tree `ebfac222` found one more bug, which reverses round 1 point 4. Inside a
qube `/proc/xen` is empty (no xenfs), so "keep the privileged path if the file can't be read"
opened libxenctrl in every qube. The ioctl was then never used. Fixed in `use_xc_at_init()`
(missing file = not dom0). The second pass ran on the fixed tree.

## End-to-end proof (bare metal, KSM off; full record in the proof README)

- Host: Qubes OS 4.3.2 bare metal, Xen 4.19.6, dom0 kernel 6.18.64, Fedora 44 test templates,
  one boot for all runs. RPMs built in Fedora 41/44 containers from main, the branch, the branch
  against kernel-headers with the RFC ioctl, and the revert (tree identical to main).
- Qubes, restricted privcmd: main and the revert don't boot (`qubes-sysinit` hangs or fails). The
  branch boots. With RFC headers on the ioctl kernel its agents hold no privcmd fd, and a caller
  exits 10 s after its peer is killed. With today's headers libxenctrl opens at the first check,
  and a killed peer is missed (the stated limit).
- Qubes, unrestricted privcmd: main, branch and revert all exit 10 s after the peer is killed.
- dom0, main / branch / revert identical: #48's epoll watch present, 0 ticks while paused,
  `qrexec-client -w 5` exit 125 after 5 s, daemons gone 1372 / 1415 / 1367 ms after their qube
  is killed.
- Normal use in every booted qube and in dom0: 3 MB each way, qvm-copy with matching sha256
  (repeated separately after a stale file broke the pass-2 copy step), GUI window, five dom0
  calls, 50 MB each way from dom0.
- Not tested: stubdomains, sys-gui, network qubes, non-Fedora templates, the open-failure paths
  (code reading only).
- Lab: only throwaway qubes, templates, three VM kernel dirs and one policy file, all removed
  (`left tagged qubes: 0`). dom0 libvchan was swapped under /root/e2e/LOCK only during the dom0
  arms, restored after each (`rpm -V` clean), and logged in SWAP.log (START, SWAP, END).
  The VM kernel module files carry the immutable flag in modules.img, so the copies made for the
  ioctl kernels needed `chattr -i` on the copy (the stock kernel dir is untouched, `rpm -V`
  clean).

## Checks

- Commit message: style-check 0 failures, 0 warnings.
- Body (`PR-49/body.md`): `--kind pr-body` 0 failures, 0 warnings. 248 visible words before the
  cut, about 200 after; the repository's median is 7. That is information, and the length is kept
  because the PR changes behaviour that dom0 and #9717 depend on.
- Branch shape (`PR-49/shape-check.txt`): 0 failures, 4 warnings. Size (137 changed lines): the
  1-5 line variant would leave privcmd open in every agent, which #9717 wants gone. The rest is
  the init decision in both constructors, the one helper and its two callers. same-stmt
  `if (!libvchan__check_domain_alive(ctrl))` three times: these are main's existing call sites,
  with only the arguments changed.
- Proof README `--kind issue`: 0 failures, 28 warnings. They are identifier density, parentheses
  and long sentences in a page of versions, hashes and commands. The values are what a reviewer
  checks, so they stay.
- Tracker .gitignore: no file in the proof folder is ignored (only `!proofs/**/*.log` matches).
- Duplicate check: #49 is our only PR in this repository (docs/submissions.md). Only the held
  VCHAN-49-revision exists for it, and this item replaces it.

## Models used (from this lane's transcript and the council records)

| Step | Model |
|---|---|
| Finding (original #49, lane EXP-U49) | anthropic/claude-fable-5-2 with gemini-4-neon and gemini-4-carbon |
| Patch rewrite, every line | anthropic/claude-opus-5-5 (this lane; Fable unavailable at start) |
| Plan and patch critique, rounds 1-3 | openai/gpt-6.3-astra |
| Builds, end-to-end runs, proof README | anthropic/claude-opus-5-5 |
| PR body | anthropic/claude-opus-5-5 (prose_writer.py, clean context), cuts by openai/gpt-6.3-astra |
| Shape round 4 (tree `4871cd11`) | openai/gpt-6.3-astra |
| Round-4 responses, queue update, tracker note | anthropic/claude-opus-5-5 |

## Resume, 16 Dec 04:27Z: shape round 4

- skills loaded: qubes-submission-council, qubes-code-quality (with the repository guide) 2026-12-16T04:28Z
- Grant: GRANT-ROUND-4 (orchestrator, 04:26Z). Round 4, `--kind shape`, author anthropic/claude-opus-5-5,
  critic openai/gpt-6.3-astra, on the exact tree in the bundle (`git rev-parse HEAD^{tree}` =
  `4871cd114c07bf424dde0f75be859510c9688324`, commit `9abc46f`, parent main `866285a`, recorded in round-4/TREE).
- Verdict: ship, `RESULT: clean`, 0 blocking points. Every non-blocking point is answered in
  `COUNCIL/RESUBMIT-V3-core-vchan-xen-PR-49/round-4/RESPONSES.md`. Nothing changed after the round:
  tree, bundle (sha256 `76797616...`) and shortstat (+108 -29) are as queued.
- Not applied: a comment-wording point (io.c:70, the -2 return). Applying it would change the tree and need another shape round.
- Out of scope: `libvchan_client_init_async_finish()` returns -1 without freeing ctrl (also on main),
  written up in `notes/client-init-cleanup.md` and not submitted.
- Item updated in place (council_record + round 4, models.review, notes; tree_hash unchanged). `PR-49/SHAPE.md`:
  `SHAPE-SHIP 4871cd114c07bf424dde0f75be859510c9688324`. The orchestrator releases the hold; VCHAN-49-revision stays held as replaced.


## Resume, 16 Dec 07:18Z: answer to the pre-judge hold (automatic round 1)

- skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T07:20Z
- The hold: body round 1 had no RESPONSES.md, the queued body differed from its cut text without
  recorded reasons (`#48's` cut reverted, the RFC sentence the reader skipped kept), and the title
  described the earlier design. Code unchanged: tree `4871cd114c07bf424dde0f75be859510c9688324`,
  head `9abc46f9a024`, same bundle.
- `COUNCIL/RESUBMIT-V3-core-vchan-xen-PR-49-body/round-1/RESPONSES.md`: every cut and reader
  quote answered (control_d restored as a behaviour fact; "from #48" kept for W12, with the earlier
  wrong claim corrected; the RFC sentence dropped, since its lore link is on the proof page).
- Text plan (`PR-49/PLAN-text-holdfix.md`) and plan round `COUNCIL/RESUBMIT-V3-core-vchan-xen-PR-49-body-plan/round-1`
  (openai/gpt-6.3-astra): 4 blocking points, all accepted and answered in its RESPONSES.md:
  one plain fold per run with verbatim lines from the proof logs (the 7-row table stays on the
  proof page); "RFC headers" alone doesn't drop privcmd, it needs the ioctl kernel too (row f4);
  the open failure (peer treated as gone) kept apart from the hypercall Xen refuses (ring flags);
  no edits after the last round.
- FACTS.md corrected. prose_writer.py (claude-opus-5-5, clean context) wrote the body again.
  Author edits were made before round 2 and are listed in its RESPONSES.md (heading removed,
  open-failure sentence made precise, issue line moved below the folds, permalink, disclosure).
- Body round 2 (body and title): clean. Body cuts and reader ai-gateway/gemini/gemini-4-neon (GPT's
  cut answer came back empty), title cuts and reader openai/gpt-6.3-astra. Two cuts taken; the two
  sentences the reader skipped were kept with reasons (who is hit; why the compiled-out ioctl code
  stays).
- `PR-49/body.md` is round 2's `cut-body.md` byte for byte (sha256 `98db29fa...`).
  `PR-49/title.txt` is "Defer opening libxenctrl outside dom0 [bug:low]". style-check
  `--kind pr-body` with that title: 0 failures, 0 warnings (two low INFO passives, answered in
  round-2 RESPONSES). push.md updated (new title; the body already has the permalink, tracker `e6bda377`).
- Item updated in place: `title_file`, title.txt added to `planned`, `council_record` + body-plan,
  `models.text`/`text_plan_review`/`text_review`, notes. tree_hash, head_commit and bundle unchanged.
  Previous body, title and FACTS kept as `*-prev*` in PR-49/.

| Step (this resume) | Model |
|---|---|
| RESPONSES, text plan, FACTS corrections, author edits, disclosure, item update | anthropic/claude-opus-5-5 |
| Body text | anthropic/claude-opus-5-5 (prose_writer.py) |
| Text plan critique | openai/gpt-6.3-astra |
| Body round 2 cuts and reader | ai-gateway/gemini/gemini-4-neon |
| Title round 2 cuts and reader | openai/gpt-6.3-astra |

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#49](https://github.com/QubesOS/qubes-core-vchan-xen/pull/49) `[bug:low]` | rewrite (code unchanged in this resume) | 1 (`9abc46f9a024`, tree `4871cd114c07`), no unit tests in the repository | PR head +174 -19, final +108 -29 | builds with -Werror, `make -C test`, 7 RPMs; bare-metal e2e | tracker `e6bda377` proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a | `JUDGE-QUEUE/items/RESUBMIT-V3-core-vchan-xen-PR-49.json` (updated 07:42Z) |
