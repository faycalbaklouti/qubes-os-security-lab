# EXP-U41-02-FABLE: igb, MAC filters requested by a VF (anonymous RFC series for the Linux lists)

## What goes where

| What | Where | Files (lab host, `R/EXP-U41-02-FABLE/`) |
|---|---|---|
| Public series `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF` | To: Tony Nguyen, Przemek Kitszel. Cc: Andrew Lunn, David S. Miller, Eric Dumazet, Jakub Kicinski, Paolo Abeni, Yury Kylulin, Vinicius Costa Gomes, intel-wired-lan@lists.osuosl.org, netdev@vger.kernel.org (`get_maintainer.pl` on the two patches). From: faycalbaklouti <uugzozefng@proton.me>, sent with `git send-email` | `series/0000-cover-letter.patch`, `series/0001-*.patch`, `series/0002-*.patch`; bundle `igb-vf-mac-filters.bundle` |
| Private report with the three test scripts | To: Tony Nguyen, Przemek Kitszel. Cc: security@kernel.org. Sent after the series, naming its Message-ID | `REPORT.txt` (starts with a temporary section that the sender removes) |
| Proof page of the series (tracker) | publish before sending; its README permalink replaces `<PROOF_URL>` in the cover letter and in the report | `proof-for-publish/linux__igb__vf-mac-filter-requests/` (+ `.SHA256SUMS`) |
| Tracker note, not submitted anywhere | publish in the tracker | `proof-for-publish/linux__igb__vf-mac-filter-tracker-notes/` (README = `TRACKER-NOTES.md`, the clear-request patch, its results and build files) |
| Never published | stays on the lab host | `proof-private/` (REPORT.txt, scripts, raw logs, KVM host logs and runners) |

Kind and priority: `[sec:low]` for Linux, in the queue item and the tracker only. Kernel subjects carry the tree and series tags and no kind tag.

## Security grounds

An untrusted guest that controls an igb VF (82576, I350) controls the mailbox requests that the VF sends to the PF. It can take the receive address entry of the PF on the host: the PF stops receiving frames for its own MAC address and the guest gets them. It can take the entry of another VF's extra MAC filter the same way (the VFs' own MACs have reserved entries that these requests never touch). And the PF keeps the filters of a VF across a VF reset, so the next guest that gets the VF receives frames meant for the previous guest's filters. Precondition: SR-IOV on an igb port, a VF passed through to an untrusted guest, and that VF trusted or without a MAC set by the host; igb creates VFs with no MAC and with trust off, so that is the default. A default Qubes OS install creates no VFs and is not affected. Shown on the 82576 that QEMU 8.2.2 emulates, with VF0 passed through to a KVM guest with vfio-pci: before the series receive address register 0 pointed to VF0, the PF got 0 of 3 frames for its address and the guest 3 of 3, and the next guest got 3 of 3 for the old filters; with the series register 0 stayed with the PF, the PF got 3 of 3, and the next guest 0 of 3. Not shown: real hardware.

## New, regression or remaining gap

- 2021-12-15 "[net,1/5] igb: Fix removal of unicast MAC filters of VFs" (584af82154f5, v5.16): it moved the address check in front of the request type, and since then the PF rejects every clear request from igbvf. That part is a regression from that commit. It has no security impact of its own once patch 1 is in, so it left the series after council round 6 and is a tracker note with its patch.
- 2026-11-04 "[net] igb: do not let a VF set other VMOLR bits through its frame size" (queued in Intel's dev-queue): a different mailbox message (E1000_VF_SET_LPE). No overlap.
- The two causes in the series are gaps that were never fixed: no cleanup of the VF's filters at reset since 4827cc37796a (v4.12), and entry reuse across pools since 872f923c5b38 (v4.18). No report or fix of either was found.

## Duplicates

None. Searched: patchwork netdevbpf and intel-wired-lan (14 Dec 16:30Z for igb, igbvf, "VF MAC", RAR and "MAC filter" since 2016/2021; re-checked 14 Dec 20:12Z, 15 Dec 10:22Z and 15 Dec 11:46Z for igb and igbvf since 12 Dec: 0 patches; the same query since 1 Nov returns 74 and 76 igb patches, the newest of 11 Dec, so the empty answers are real), the tracker's `docs/submissions.md` of 15 Dec 07:25 UTC (no igb, netdev or intel-wired-lan entry), `RESUBMIT-20261214/ACTIONS.md` (none), and the judge queue (the two earlier igb items are still in `held/` on 15 Dec 11:46Z and were never posted). lore.kernel.org answers non-browser clients with a bot challenge, so the list archive beyond patchwork was not searched. Records: aws2 `/srv/lanes/EXP-U41-02-FABLE/dup/`.

## The fix

Two commits on net-queue dev-queue `41ffdc2844dc` (7.4.0-rc6), branch `igb-vf-mac-filters-2p` (aws2 `/var/tmp/exp-u41-02-fable/wt`; bundle `igb-vf-mac-filters.bundle`). Author and committer `faycalbaklouti <uugzozefng@proton.me>`, no Signed-off-by, no Co-authored-by. Commits `0833796e1f3c` (patch 1) and `5d2865cd653b` (patch 2). Tree with both patches: `b4085f3dfdf89999fdbc2fb1269a233d0e1f235a`; patch 1 alone: `0e4187d932ff6a7b6da6fa6cfe57d85ac064a479`. One file, 27 insertions, 10 deletions.

1. `igb: remove the MAC filters of a VF when the VF is reset` (Fixes: 4827cc37796a): the existing clear loop moves into `igb_clear_vf_mac_filters()`, which the clear request and `igb_vf_reset()` call, as `ixgbe_vf_reset_event()` does.
2. `igb: do not move a MAC filter to another pool` (Fixes: 872f923c5b38): `igb_mac_entry_can_be_used()` reuses an in-use entry of another queue only when the entry or the new filter is a steering filter, so each pool gets its own entry for a shared address, as before v4.18.

Owner and reuse: the filter list of the VFs is owned by `igb_set_vf_mac_filter()` and now cleared in one helper; the receive address table by `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()`, with the reuse decision only in `igb_mac_entry_can_be_used()`. The clear loop is in 1 place on the base and 1 on the head (moved into the helper). The shape round 8 (all three critics: ship) found nothing to remove.

Tracker only: `0001-igb-let-a-VF-clear-its-MAC-filters-again.patch` on top of the series (branch `igb-vf-clear-tracker`, tree `98b668852664061090841570457d85315d3df091`, the tested three-patch tree).

## Proof

On the 82576 that QEMU 8.2.2 emulates (`-device igb`), with KVM, on a KVM host with KSM on (the tests make no timing or memory claim). Kernels: the base, patch 1, both patches, and the series reverted (the same tree as the base).

| Test | Kernel | keep | reset | owner | clear |
|---|---|---|---|---|---|
| PF and both VFs in one kernel | base | 25/25 | 0/6 | 0/11 | 0/5 |
| | patch 1 | 25/25 | 6/6 | 0/11 | 0/5 |
| | both patches | 25/25 | 6/6 | 11/11 | 0/5 |
| | reverted | 25/25 | 0/6 | 0/11 | 0/5 |
| VF0 in a KVM guest (vfio-pci) | base | 6/6 | 0/4 | 0/2 | |
| | patch 1 | 6/6 | 4/4 | 0/2 | |
| | both patches | 6/6 | 4/4 | 2/2 | |
| | reverted | 6/6 | 0/4 | 0/2 | |

The decisive lines (guest run): before the series, RAR[0] -> vf0, the PF got 0/3 frames for its own address and the guest 3/3, and the next guest got 3/3 for each old filter; with the series RAR[0] -> pf, PF 3/3, next guest 0/3. The clear group fails on every kernel because the series leaves the clear request alone; with the tracker patch (tree 98b66885) all 47 and 12 checks passed.

Builds: the igb directory with W=1 under allmodconfig and allyesconfig, at the base and after each patch: rc 0, no compiler output. Full W=1 builds stop on errors in other code with the same 4 warnings and 178/180 errors at the base and after each patch (new lines: 0). igb_main.o with W=1 and CONFIG_PCI_IOV on and off: no output. `checkpatch.pl --strict`: only the missing Signed-off-by. `git am` of the two patches as mailed: applies on net main 548a0565220f and on its new head eb71efcafb3c (15 Dec 11:32Z; in igb only igb_xsk.c changed), and on mainline 741be8d29b7e. Not tested: real 82576 or I350 hardware, i210.

Everything above is on the proof page (`proof-for-publish/linux__igb__vf-mac-filter-requests/`), which has no scripts and no command lines (checked by grep before staging), and no lab host, lane or qube names.

## Council record

`python3 /srv/lanes/council.py --item EXP-U41-02-FABLE`; each round's folder (`R/COUNCIL/EXP-U41-02-FABLE/round-N`, aws2 `/srv/lanes/council/EXP-U41-02-FABLE/round-N`) has PROMPT.md, the inputs, every critic's answer, SUMMARY.md (or SUMMARY-NOTE.md) and RESPONSES.md, which answers every point. "actual" is the model that answered.

| Round | Kind and artifact | Critics that gave a valid review (actual model) | Result |
|---|---|---|---|
| 1 | plan (Claude Opus 5.5) | GPT 6.3 Astra, Gemini 4 Neon | blocking; council.py was killed with the first session, SUMMARY-NOTE.md |
| 2 | plan (Claude Fable 5.2) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 11 points |
| 3 | mail, three patches | Claude Opus 5.5 | incomplete (one critique), SUMMARY-NOTE.md |
| 4 | mail, three patches | Claude Fable 5.2 slot (Claude Fable 5.2 and Claude Opus 5.5) | incomplete (one critique) |
| 5 | shape, three-patch tree 98b66885 | Gemini 4 Neon, Claude Opus 5.5 | clean, ship |
| 6 | mail, three patches | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 slot (Claude Opus 5.5) | blocking, 6 points; the clear patch left the series |
| 7 | mail, two patches | GPT 6.3 Astra, Claude Fable 5.2 slot (Claude Opus 5.5), Gemini 4 Carbon | clean, non-blocking points applied |
| 8 | shape, final tree b4085f3dfdf8 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean, all three: ship |
| 9 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, non-blocking points applied |
| 10 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (no point at all) | clean, non-blocking points applied |
| 11 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (no point at all) | clean, non-blocking points applied |
| 12 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon (no point at all), Gemini 4 Carbon (no point at all) | clean; two errors in the private report fixed (scope sentence, workaround order) |
| 13 | mail, closing: cover letter and patches as in round 12, the report with two fixes | GPT 6.3 Astra, Gemini 4 Neon (no point at all); Gemini 4 Carbon timed out (no review) | clean, no text change |

Rounds 12 and 13 closed the council: after round 12 the texts changed only for factual errors. Round 12 (three clean critiques) found two errors in the private report. A scope sentence said more than the tests showed: "The security impact is limited to hosts that pass VFs through to guests they don't trust" is now "The tests showed the security impact on a host that passed a VF through to an untrusted guest." And the workaround's order undid itself: creating the VFs again gives them no MAC and trust off (`igb_vf_configure()`), so the recreation now comes before setting their MACs. Round 13 judged the report with these fixes, and the cover letter and patches byte for byte as in round 12. GPT 6.3 Astra asked for the register dump behind "in the test it also gave the PF its entry back"; it is line 24 of results/base.txt (`[0]=52:54:00:12:34:56->pf`, the first dump after the VFs were created again), so no text changed.

The council rounds were more than the skill's four because the code was reworked once (three patches to two, after round 6) and each later mail round added wording fixes; every round from 7 on had no blocking point. The texts queued are the round-13 artifacts byte for byte (sha256 in the queue item), and the code is the tree that the shape round 8 judged.

## Style check (final texts, `style-check`)

No FAIL anywhere. Warnings, each answered:
- commit messages 1 and 2, the tracker patch's message, the cover letter, both notes below `---`: 0 failures, 0 warnings.
- the report (`--kind mail`): 1 warning, W11 identifier density on "It ran from a small initramfs whose shell init mounted /proc, /sys, /dev, /tmp and /run first". Kept, as Gemini 4 Neon advised in council round 11: these are the five mounts a maintainer needs to run the script from an initramfs (`ip netns` needs `/run`), and the report goes to two maintainers only.
- proof README (`--kind issue --sec`) and tracker note (`--kind issue`): 1 warning each, S6 on the `Models used:` line. The rule puts every step and model on that one line, so it stays one long sentence.
- branch (`--kind shape`, tree b4085f3dfdf8): WARN size, 37 changed non-test lines: two fixes with one Fixes tag each; 14 lines are the existing seven-line loop moved into the helper; the new logic is one call, one condition and one argument (shape round 8). WARN same-stmt at igb_main.c:7907: the parameter list of `igb_mac_entry_can_be_used()`, in the same form as `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()`; a signature, not duplicated logic.
- `render_md.py --check`: proof README and tracker note 0 errors, 0 warnings.
Full output: `style-check-final.txt` in the lane dir.

## Decisions

- Two patches, not three (council round 6, GPT 6.3 Astra): the clear-request fix is a functional regression fix, and our Linux rule sends verified security fixes only. Its code is unchanged and tested (tree 98b66885 passed all 47 and 12 checks); it is in the tracker note.
- Disclosure: the commit messages say "An AI code review found this. AI tools wrote this patch, the test scripts and this message, and ran the tests."; no text says "I tested", since AI agents ran every test (council round 10). The commit messages name no model because our style check keeps model names to disclosure lines and an `Assisted-by:` trailer makes `checkpatch.pl` in this tree print a warning and an error per line. The cover letter and the report name every model and its steps on `Assisted-by:` lines (6,685 net/main commits since June 2025 use that tag); cover letters and private mails don't enter git history.
- Author: `faycalbaklouti <uugzozefng@proton.me>`, not the GitHub noreply address of the brief: AGENTS.md section 7 puts the Proton address in patch authorship for list mail, the noreply address can't receive replies, and author and sender then match, so `git send-email` adds no in-body From line.
- Sending: `Documentation/process/coding-assistants.rst` step 9 says "the assistant must never send anything itself"; our standing rule lets judges send list mail with `hsend.py`. The queue item asks the user to review and send both mails, or to say that the judge may.
- Reproducer: the public proof page has no scripts and no command lines (checked by grep); the scripts go only to the two maintainers and security@kernel.org (security-bugs.rst).
- Fixes tags: one per patch; no `Cc: stable` trailer in an RFC; the cover letter says when the bugs came in (v4.12 and v4.18) and asks the maintainers to consider both fixes for stable once merged.

## Superseded

`EXP-U41-igb-vf-mac-filter-rfc` (held; patch and text by Gemini 4 Neon) and `EXP-U41-ver-igb-vf-mac-filter-rfc-mail` (held; written by Gemini or during the verifier's GPT 6.3 Astra span) are superseded by this item. Their texts and patches are facts only; never post them.

## Which model did which step

From the session records of this lane (aws2 `/root/.omo/agent/sessions/--srv-lanes-EXP-U41-02-FABLE--/`, the model of each assistant message) and of the finder and verifier lanes.

| Step | Model |
|---|---|
| Finding | Gemini 4 Neon and Claude Fable 5.2 (lane EXP-U41: 627 and 226 assistant messages) |
| Verification | Claude Opus 5.5 and GPT 6.3 Astra (lane EXP-U41-ver: 138 and 100 messages, Claude Fable 5.2 4) |
| Patches as shipped | Claude Fable 5.2 (edits of 14 Dec 19:28Z on a branch reset to dev-queue). The two-patch tree b4085f3d is Fable's "patches 1 and 3" tree of 19:46Z, re-made as a branch by Claude Opus 5.5 at 22:54Z with `git commit-tree` on the same trees. A prototype by Claude Opus 5.5 (17:52-17:56Z, refusal fallback) was discarded |
| Test scripts | Claude Fable 5.2 (igb_vf_filter_test.py 19:34-20:22Z, igb_vf_guest_test.py and guest_init.py 20:37Z). One comment line in the header of igb_vf_filter_test.py by Claude Opus 5.5 on 15 Dec, after two council critics found it stale |
| Test runs and builds | Claude Fable 5.2 (the one-kernel runs, per-patch kernels and full W=1 builds, igb-directory builds, guest runs of 14 Dec 19:31-20:56Z) and Claude Opus 5.5 (the two-patch guest run and builds of 22:56-23:05Z; the igb_main.o W=1 builds, checkpatch, get_maintainer and apply checks of 15 Dec) |
| Texts | Claude Opus 5.5 (commit messages, cover letter, REPORT.txt, proof README, tracker note), as refusal fallback for Claude Fable 5.2 and 5.1, from first drafts of the report body and proof README by Claude Fable 5.2 (14 Dec 20:00-20:04Z) |
| PLAN.md | Claude Fable 5.2 (19:24-19:49Z), from a round-1 plan by Claude Opus 5.5; the round-6 section by Claude Opus 5.5 |
| Council answers (RESPONSES.md) | rounds 1-2 Claude Fable 5.2 and Claude Opus 5.5; rounds 3-13 Claude Opus 5.5 |
| Review | see the council table: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, and Claude Fable 5.2 in part of round 4 |

Assistant messages of this lane by model, counted from the session records on 15 Dec 13:40Z (turns that ended in an error left out): Claude Opus 5.5 307 on the anthropic route (14 Dec 16:47Z to 15 Dec 13:40Z) and 229 on the ai-gateway-anthropic route (14 Dec 22:07Z to 15 Dec 12:07Z); Claude Fable 5.2 221 (14 Dec 16:24Z to 15 Dec 07:25Z; attempts 3 and 4 then ended on provider 503 errors); Claude Fable 5.1 5 (15 Dec 09:36Z to 15 Dec 09:38Z, read-only, then declined the turn); GPT 6.3 Astra 4 (14 Dec 22:25Z to 14 Dec 22:26Z, read-only status turns as refusal fallback). No Gemini message in this lane: no Gemini model wrote any code or text here.

This summary and the queue item were written by Claude Opus 5.5 (anthropic and ai-gateway-anthropic routes).

## Cleanup

- aws4: no VM, QEMU process or container of this lane runs (checked 15 Dec 13:44Z; the six QEMU processes there are other lanes' nested Qubes labs). The full-tree build outputs `build/allmodconfig` and `build/allyesconfig` were removed (12 GB); `/srv/qubes-lab/runs/EXP-U41-02-FABLE` keeps the logs, kernels, initramfs, scripts and sources (7.7 GB) for a rerun. No nested lab was started.
- aws2: the kernel clone and work tree in `/var/tmp/exp-u41-02-fable` stay until the series is sent (the judge needs the branch or the bundle); they can be deleted afterwards.
- Nothing was posted, pushed, mailed or published.
