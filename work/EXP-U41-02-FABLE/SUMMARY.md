# EXP-U41-02-FABLE: igb, MAC filters requested by a VF (anonymous RFC series for the Linux lists)

## Hold fix of 17 Dec (mail judge JQ-MAIL-IGB, gates a to d)

The mail judge held both mails on 17 Dec (`JUDGE-QUEUE/verdicts/EXP-U41-02-FABLE.json`), and the orchestrator decided how to resolve the hold (`ORCHESTRATOR-DECISIONS.md`, 02:03Z). All four gates are fixed in the files now queued. Claude Opus 5.5 did this work, and GPT 6.3 Astra reviewed it in rounds 14 to 16.

| Gate | What was wrong | What the queued files do now |
|---|---|---|
| (a) AI disclosure | No text said that no person reviewed the series, and "I contribute under a pseudonym" read as if a person had checked it | The cover letter (second paragraph after the bug), both notes below `---` and the report say that AI agents found the bugs, wrote the patches, the scripts and the text, and ran the tests; that models of other families reviewed them; and that no person has reviewed or tested the series. Each asks a maintainer to review it and take it over: an AI agent can't certify the DCO, so there is no Signed-off-by. The models are named right below that paragraph (five `Assisted-by:` lines in the cover letter and the report, three `Models used:` lines in each note). The pseudonym sentences are gone |
| (b) Public reproducer | Three texts called the reproducer private, but the tracker has carried one since 15 Dec | No text calls it private. The cover letter and the report link the advisory and the reproducer folder at commit `12a51e0859991b4e`, and the report says once that security-bugs.rst asks reporters not to publish a reproducer. Following the orchestrator's decision (our research is public), the proof folder now carries this series' three test scripts (`scripts/`). The README section "Not in this folder" became "Test scripts", with the kernel configuration and the QEMU command lines |
| (c) Proof link and bundle | The bundle was missing from the lab-host lane dir; proof_step.py would have left `<PROOF_URL>` in the cover letter | Both bundles are in the lane dir: the rebased `igb-vf-mac-filters.bundle` and the tested `igb-vf-mac-filters-41ffdc2844dc.bundle` (sha256 7083c67b, copied from aws2). proof_step.py fills `<PROOF_URL>` and `PROOF_URL` only in planned files ending in `.md` or `.txt`. So the cover letter is now `series/0000-cover-letter.txt`, and the item's `proof` field names the proof-for-publish folder, which proof_step.py needs to pick the item up. `proof_placeholder_files` lists the two files with a placeholder; the patches have none |
| (d) Base commit | dev-queue was rebased, so `41ffdc2844dc` can no longer be fetched | The two commits were moved onto the dev-queue head `78bbcc7d51cb` with `git rebase --onto`. range-diff gives `=` for both, the diffs and messages are byte for byte the same, and `igb_main.c` is the same blob on both bases. git am applies on that head and on net main, net-next and mainline. W=1 builds of the igb directory there show no output. The cover letter's base-commit is `78bbcc7d51cb`, and the texts say that the tests ran on kernels built from `41ffdc2844dc` |

Found on the way and fixed:
- At `78bbcc7d51cb`, `MAINTAINERS` lists Jacob Keller as a third igb maintainer, and Alexander Lobakin and Maciej Fijalkowski as reviewers (commits of 10 Dec, also in net main, not yet in net-next or mainline). The series now goes To the three maintainers, with the reviewers in Cc. The report goes to the three maintainers. It still Ccs security@kernel.org, now because it is a first report: with three maintainers the two-maintainer case no longer applies, and the report and its temporary section give the new reason.
- `checkpatch.pl` in this tree reports each `Assisted-by:` line as a non-standard signature with an unrecognized address, below `---` too (5 warnings and 5 errors per patch in a first draft). The notes therefore name the models on `Models used:` lines. checkpatch reports only the missing Signed-off-by again.

Not done: the runtime tests were not run on the new head. aws3 and aws4, the KVM hosts the runs need, didn't answer ssh on 17 Dec (connection timeout), and a kernel build with nested KVM guests doesn't belong on the agent host. The texts say so plainly. `igb_main.c`, the only file the series changes, is the same on both heads, and the igb driver differs only in one `memcpy()` length of its AF_XDP zero-copy code (`builds/rebase.txt`). The runners are in `proof-private/kvm-host-logs-and-runners.tar.xz` if a judge wants a rerun.

## What goes where

| What | Where | Files (lab host, `R/EXP-U41-02-FABLE/`) |
|---|---|---|
| Public series `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF` | To: Tony Nguyen, Przemek Kitszel, Jacob Keller. Cc: Alexander Lobakin, Maciej Fijalkowski, Andrew Lunn, David S. Miller, Eric Dumazet, Jakub Kicinski, Paolo Abeni, Yury Kylulin, Vinicius Costa Gomes, <email>, netdev@vger.kernel.org (`get_maintainer.pl` on the two patches at `78bbcc7d51cb`). From: faycalbaklouti <uugzozefng@proton.me>, `git send-email --suppress-cc=all`, cover letter first | `series/0000-cover-letter.txt`, `series/0001-*.patch`, `series/0002-*.patch`; bundle `igb-vf-mac-filters.bundle` |
| Private report with the three test scripts | To: the three igb maintainers. Cc: security@kernel.org (a first report). Sent after the series, naming its Message-ID | `REPORT.txt` (starts with a temporary section that the sender removes) |
| Proof page of the series (tracker) | proof_step.py publishes it before sending and fills its README permalink into the cover letter and the report | `proof-for-publish/linux__igb__vf-mac-filter-requests/` (+ `.SHA256SUMS`) |
| Tracker note, not submitted anywhere | publish in the tracker | `proof-for-publish/linux__igb__vf-mac-filter-tracker-notes/` (unchanged since 15 Dec) |
| Never published | stays on the lab host | `proof-private/` (REPORT.txt, scripts, raw logs, KVM host logs and runners) |

Kind and priority: `[sec:low]` for Linux, in the queue item and the tracker only. Kernel subjects carry the tree and series tags and no kind tag. Queue item: `JUDGE-QUEUE/items/EXP-U41-02-FABLE.json`, updated in place with the new hashes, paths and notes.

## Security grounds

An untrusted guest that controls an igb VF (82576, I350) controls the mailbox requests that the VF sends to the PF. It can take the receive address entry of the PF on the host: the PF stops receiving frames for its own MAC address and the guest gets them. It can take the entry of another VF's extra MAC filter the same way (the VFs' own MACs have reserved entries that these requests never touch). And the PF keeps the filters of a VF across a VF reset, so the next guest that gets the VF receives frames meant for the previous guest's filters. Precondition: SR-IOV on an igb port, a VF passed through to an untrusted guest, and that VF trusted or without a MAC set by the host; igb creates VFs with no MAC and with trust off, so that is the default. A default Qubes OS install creates no VFs and is not affected. Shown on the 82576 that QEMU 8.2.2 emulates, with VF0 passed through to a KVM guest with vfio-pci: before the series receive address register 0 pointed to VF0, the PF got 0 of 3 frames for its address and the guest 3 of 3, and the next guest got 3 of 3 for the old filters; with the series register 0 stayed with the PF, the PF got 3 of 3, and the next guest 0 of 3. On the emulated card the guest still gets copies of the frames for the PF address while it holds its filter. Not shown: real hardware.

## New, regression or remaining gap

- 2021-12-15 "[net,1/5] igb: Fix removal of unicast MAC filters of VFs" (584af82154f5, v5.16): it moved the address check in front of the request type, and since then the PF rejects every clear request from igbvf. That part is a regression from that commit. It has no security impact of its own once patch 1 is in, so it left the series after council round 6 and is a tracker note with its patch.
- 2026-11-04 "[net] igb: do not let a VF set other VMOLR bits through its frame size" (in Intel's dev-queue as d35911f18804 after the rebase): a different mailbox message (E1000_VF_SET_LPE). No overlap.
- The two causes in the series are gaps that were never fixed: no cleanup of the VF's filters at reset since 4827cc37796a (v4.12), and entry reuse across pools since 872f923c5b38 (v4.18). No report or fix of either was found.

## Duplicates

None. 17 Dec 03:16Z: patchwork netdevbpf and intel-wired-lan, igb and igbvf since the last check (15 Dec 11:46Z): 10 and 9 igb patches, all about runtime PM, XSK, pause or XDP; 0 igbvf. The same queries since 1 Dec return 35 and 33 igb patches, so they work (aws2 `dup/recheck-20261217T031604Z.txt`). The mail judge searched lore over NNTP from 1 Nov to 17 Dec and found no igb VF MAC filter report and no igb post from our address. Earlier checks of 14 and 15 Dec: aws2 `dup/`.

## The fix

Two commits on net-queue dev-queue `78bbcc7d51cb` (7.4.0-rc6), branch `igb-vf-mac-filters-2p` (aws2 `/var/tmp/exp-u41-02-fable/wt`; bundle `igb-vf-mac-filters.bundle`). Author and committer `faycalbaklouti <uugzozefng@proton.me>`, no Signed-off-by, no Co-authored-by. Commits `9fea113a203b` (patch 1, tree `aec7ce4a0f9e`) and `6bce5a023b95` (patch 2). Tree with both patches: `0a534dfe095d909bf8a0df2c1a1262d1a93bdb39`. One file, 27 insertions, 10 deletions. The tested commits on `41ffdc2844dc` (`0833796e1f3c`, `5d2865cd653b`, tree `b4085f3dfdf8`) are kept as branch `igb-vf-mac-filters-2p-41ffdc2844dc` and in `igb-vf-mac-filters-41ffdc2844dc.bundle`.

1. `igb: remove the MAC filters of a VF when the VF is reset` (Fixes: 4827cc37796a): the existing clear loop moves into `igb_clear_vf_mac_filters()`, which the clear request and `igb_vf_reset()` call, as `ixgbe_vf_reset_event()` does.
2. `igb: do not move a MAC filter to another pool` (Fixes: 872f923c5b38): `igb_mac_entry_can_be_used()` reuses an in-use entry of another queue only when the entry or the new filter is a steering filter, so each pool gets its own entry for a shared address, as before v4.18.

Owner and reuse: the filter list of the VFs is owned by `igb_set_vf_mac_filter()` and now cleared in one helper; the receive address table by `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()`, with the reuse decision only in `igb_mac_entry_can_be_used()`. The clear loop is in 1 place on the base and 1 on the head (moved into the helper). Shape rounds 8 and 14 found nothing to remove.

## Proof

On the 82576 that QEMU 8.2.2 emulates (`-device igb`), with KVM, on a KVM host with KSM on (the tests make no timing or memory claim). Kernels built from `41ffdc2844dc`: the base, patch 1, both patches, and the series reverted (the same tree as the base).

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

The decisive lines (guest run): before the series, RAR[0] -> vf0, the PF got 0/3 frames for its own address and the guest 3/3, and the next guest got 3/3 for each old filter; with the series RAR[0] -> pf, PF 3/3, next guest 0/3. The clear group fails on every kernel because the series leaves the clear request alone.

Builds on the new head `78bbcc7d51cb` (17 Dec, aws2, gcc 13.3.0): the igb directory with W=1 under allmodconfig (WERROR and PCI_IOV on) and under x86_64 defconfig with IGB, IGBVF, MACVLAN and PCI_IOV off, before and after the series: rc 0 and no compiler output in all four builds. On the tested base (14 Dec): the same under allmodconfig and allyesconfig after each patch, and full W=1 builds with no new warning or error line. `checkpatch.pl --strict`: only the missing Signed-off-by. `git am` of the two patches as mailed applies on dev-queue `78bbcc7d51cb` (tree `0a534dfe095d`), net main `11c49aab6956`, net-next main `23a60e911818` and mainline `db76e4b3b62c`. Not tested: real 82576 or I350 hardware, i210, and the runtime tests on the new head.

Everything above is on the proof page (`proof-for-publish/linux__igb__vf-mac-filter-requests/`): README, the patches as mailed, the three scripts, the results of every run and the build, rebase, checkpatch, apply and recipient files. A grep before staging found no lab host, lane or qube names in it, and no command lines in `results/`.

## Council record

`python3 /srv/lanes/council.py --item EXP-U41-02-FABLE`; each round's folder (`R/COUNCIL/EXP-U41-02-FABLE/round-N`, aws2 `/srv/lanes/council/EXP-U41-02-FABLE/round-N`) has PROMPT.md or the cut and reader prompts, the inputs, every critic's answer, SUMMARY.md (or SUMMARY-NOTE.md) and RESPONSES.md, which answers every point. "actual" is the model that answered.

| Round | Kind and artifact | Critics that gave a valid review (actual model) | Result |
|---|---|---|---|
| 1 | plan (Claude Opus 5.5) | GPT 6.3 Astra, Gemini 4 Neon | blocking; council.py was killed with the first session, SUMMARY-NOTE.md |
| 2 | plan (Claude Fable 5.2) | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 11 points |
| 3 | mail, three patches | Claude Opus 5.5 | incomplete (one critique), SUMMARY-NOTE.md |
| 4 | mail, three patches | Claude Fable 5.2 slot (Claude Fable 5.2 and Claude Opus 5.5) | incomplete (one critique) |
| 5 | shape, three-patch tree 98b66885 | Gemini 4 Neon, Claude Opus 5.5 | clean, ship |
| 6 | mail, three patches | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 slot (Claude Opus 5.5) | blocking, 6 points; the clear patch left the series |
| 7 | mail, two patches | GPT 6.3 Astra, Claude Fable 5.2 slot (Claude Opus 5.5), Gemini 4 Carbon | clean, non-blocking points applied |
| 8 | shape, tested tree b4085f3dfdf8 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean, all three: ship |
| 9 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, non-blocking points applied |
| 10 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (no point at all) | clean, non-blocking points applied |
| 11 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (no point at all) | clean, non-blocking points applied |
| 12 | mail, two patches | GPT 6.3 Astra, Gemini 4 Neon (no point at all), Gemini 4 Carbon (no point at all) | clean; two errors in the private report fixed |
| 13 | mail, the texts the judge then held | GPT 6.3 Astra, Gemini 4 Neon (no point at all); Gemini 4 Carbon timed out (no review) | clean, no text change |
| 14 | shape, rebased tree 0a534dfe095d | GPT 6.3 Astra | clean, ship, 0 blocking points |
| 15 | mail (cut and reader test), the hold fix: four mail files and the proof README | GPT 6.3 Astra (cutter and reader of all five) | clean, 0 open reader points; cuts to new text taken, rewordings of judged text not |
| 16 | mail (cut and reader test), the files as queued | GPT 6.3 Astra (cutter and reader of all five) | clean, 0 open reader points; no cut or reader answer named a factual error, so nothing changed after it |

Rounds 14 to 16 are above the council's cap of three rounds. They ran on grant files (`GRANT-ROUND-14`, `-15`, `-16` in the item's council folder), which this lane wrote from the orchestrator's resume note of 17 Dec: that note asked for the rebase, one cross-family round on the revised texts, and a re-review if they changed. The council skill's rule 5b of 17 Dec requires another-family review of a rebase and of a hold fix, hence shape round 14. The queued files are the round-16 inputs byte for byte: sha256 in round-16/RESPONSES.md and in the item's planned_sha256.

## Style check (final texts, `style-check`)

No FAIL anywhere. Warnings, each answered:
- commit messages 1 and 2, the cover letter, both notes below `---`: 0 failures, 0 warnings.
- the report (`--kind mail`, as sent): 1 warning, W11 identifier density on "It ran from a small initramfs whose shell init mounted /proc, /sys, /dev, /tmp and /run first". Kept, as Gemini 4 Neon advised in council round 11: these are the five mounts a maintainer needs to run the script from an initramfs (`ip netns` needs `/run`).
- proof README (`--kind issue --sec`): 2 warnings, the same W11 in its Test scripts section (kept for the same reason) and S6 on the `Models used:` line (the rule puts every step and model on that one line).
- branch (`--kind shape`, tree 0a534dfe095d): WARN size, 37 changed non-test lines: two fixes with one Fixes tag each; 14 lines are the existing seven-line loop moved into the helper; the new logic is one call, one condition and one argument. WARN same-stmt at igb_main.c:7907: the parameter list of `igb_mac_entry_can_be_used()`, in the same form as `igb_add_mac_filter_flags()`; a signature, not duplicated logic.
- `render_md.py --check` on the proof README placed at `proofs/linux__igb__vf-mac-filter-requests/` in a copy of the tracker layout: 0 errors, 0 warnings (its two relative links resolve).
Full output: `style-check-final.txt` in the lane dir.

## Decisions

- Two patches, not three (council round 6, GPT 6.3 Astra): the clear-request fix is a functional regression fix, and our Linux rule sends verified security fixes only. It is in the tracker note.
- Disclosure (gate a): a plain paragraph near the top with the models on disclosure lines right below it. Our style check allows model names only on disclosure lines, and checkpatch rejects `Assisted-by:` in patches, so the cover letter and the report use `Assisted-by:` lines and the patch notes use `Models used:` lines. The commit messages keep their judged sentence ("An AI code review found this. AI tools wrote this patch, the test scripts and this message, and ran the tests.") and name no model.
- Reproducer (gate b): the earlier public reproducer stays public (orchestrator decision; published history is never rewritten). This series' own three scripts are now public too: the orchestrator decided that our research is public with zero embargo (AGENTS.md section 4), and a proof page whose results nobody can rerun is weaker. The report still carries them inline for the maintainers. Both mails say the scripts are on the proof page, so taking `scripts/` out of the folder would need a text change and another round.
- Sending: the user decided on 17 Dec, 01:22Z, that agents send both mails ("Agents send the RFC"). coding-assistants.rst step 9 says the assistant never sends anything itself, so every text says plainly that no person reviewed the series.
- Cover letter file name (gate c): `series/0000-cover-letter.txt`, so that proof_step.py fills its link. git send-email takes any file name; the patches keep `.patch`.
- Council cuts (rounds 15 and 16): cuts to text written for this hold fix were taken; cuts that only reworded text judged clean in rounds 7 to 14 (both commit messages included) were not, under the lane's rule from round 12 that judged text changes only for a factual error.
- Author: `faycalbaklouti <uugzozefng@proton.me>`, as before (AGENTS.md section 7 for list mail).

## Superseded

`EXP-U41-igb-vf-mac-filter-rfc` (held; patch and text by Gemini 4 Neon) and `EXP-U41-ver-igb-vf-mac-filter-rfc-mail` (held; written by Gemini or during the verifier's GPT 6.3 Astra span) are superseded by this item. Their texts and patches are facts only; never post them.

## Which model did which step

From the session records of this lane (aws2 `/root/.omo/agent/sessions/--srv-lanes-EXP-U41-02-FABLE--/`, the model of each assistant message) and of the finder and verifier lanes.

| Step | Model |
|---|---|
| Finding | Gemini 4 Neon and Claude Fable 5.2 (lane EXP-U41: 627 and 226 assistant messages) |
| Verification | Claude Opus 5.5 and GPT 6.3 Astra (lane EXP-U41-ver: 138 and 100 messages, Claude Fable 5.2 4) |
| Patches as shipped | Claude Fable 5.2 (edits of 14 Dec 19:28Z). Claude Opus 5.5 re-made the two-patch branch with `git commit-tree` on the same trees (14 Dec 22:54Z) and rebased it onto dev-queue `78bbcc7d51cb` (17 Dec 03:00Z, same diffs). A prototype by Claude Opus 5.5 (14 Dec 17:52-17:56Z, refusal fallback) was discarded |
| Test scripts | Claude Fable 5.2 (igb_vf_filter_test.py 19:34-20:22Z, igb_vf_guest_test.py and guest_init.py 20:37Z). One comment line in the header of igb_vf_filter_test.py by Claude Opus 5.5 on 15 Dec |
| Test runs and builds | Claude Fable 5.2 (the runs, per-patch kernels and full W=1 builds of 14 Dec 19:31-20:56Z) and Claude Opus 5.5 (the two-patch runs and builds of 14 Dec 22:56-23:05Z; the checks of 15 Dec; the W=1 builds, checkpatch, get_maintainer and git am checks of 17 Dec on the new head) |
| Texts | Claude Opus 5.5 (commit messages, cover letter, REPORT.txt, proof README, tracker note; the hold fix of 17 Dec), as refusal fallback for Claude Fable 5.2 and 5.1 until 15 Dec and as the writer the writer gate chose on 17 Dec, from first drafts of the report body and proof README by Claude Fable 5.2 (14 Dec 20:00-20:04Z). Wording cuts by GPT 6.3 Astra in round 15, taken where listed in round-15/RESPONSES.md |
| PLAN.md | Claude Fable 5.2 (14 Dec 19:24-19:49Z), from a round-1 plan by Claude Opus 5.5; the round-6 section and the hold-fix section of 17 Dec by Claude Opus 5.5 |
| Council answers (RESPONSES.md) | rounds 1-2 Claude Fable 5.2 and Claude Opus 5.5; rounds 3-16 Claude Opus 5.5 |
| Review | see the council table: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, and Claude Fable 5.2 in part of round 4; rounds 14 to 16 GPT 6.3 Astra |

Assistant messages of this lane by model, from the session records, turns that ended in an error left out. Until 15 Dec 13:40Z: Claude Opus 5.5 307 on the anthropic route and 229 on the ai-gateway-anthropic route; Claude Fable 5.2 221; Claude Fable 5.1 5 (read-only, then declined the turn); GPT 6.3 Astra 4 (read-only status turns as refusal fallback). Session of 17 Dec (hold fix): Claude Opus 5.5 on the anthropic route only, 100 assistant messages from 02:04Z to 2026-12-17T03:37Z (counted before this summary was copied; the session's last few messages come after), no refusal fallback. No Gemini message in this lane: no Gemini model wrote any code or text here.

This summary and the queue item were written by Claude Opus 5.5 (anthropic route).

## Cleanup

- aws2: the worktree `/var/tmp/exp-u41-02-fable/am4` (detached, used for the git am checks and the 17 Dec builds) and the build dirs `build4-allmod` and `build4-noiov` can be deleted once the series is sent, with the kernel clone and work tree in `/var/tmp/exp-u41-02-fable` (the judge needs the branch or the bundle until then). No VM, QEMU process or container was started on 17 Dec.
- aws3 and aws4 were unreachable on 17 Dec; this lane had no VM running there since 15 Dec 13:44Z (the last check).
- Nothing was posted, pushed, mailed or published.
