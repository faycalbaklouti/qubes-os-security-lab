# SUMMARY: RESUBMIT-V3-core-admin-1029 (16 Dec 2026)

Lane model: Claude Fable 5.1 (anthropic/claude-fable-5-1, PI_MODEL=claude-fable-5-1; the writer gate ran this Fable lane on Fable 5.1). Transcript: /srv/lanes/RESUBMIT-V3-core-admin-1029/out.jsonl on aws2: 813 assistant messages on anthropic/claude-fable-5-1, then a provider failure moved the session to ai-gateway-anthropic/claude-fable-5-1 (3 messages) and to anthropic/claude-opus-5-5 (35 messages, the last ones). The Opus span did only verification and bookkeeping after every submitted artifact was final: the proof-folder ignore check, placing the three queue items, and this file's model record; it wrote no code and no submitted text. Every council critic ran on openai/gpt-6.3-astra (actual: gpt-6.3-astra in every council log).

The proper fix marmarek asked for on QubesOS/qubes-core-admin#1029 (comment 7776100555, 16 Dec 15:27 UTC) exists, is tested end to end on bare metal, and is queued as two new-pr items plus the rewritten #1029 reply.

| Item | Kind | Target | Tree | Council | Queue item |
|---|---|---|---|---|---|
| libxl patch, carried as `0631` in qubes-vmm-xen (one commit on `main` 9b0525df) | new-pr [sec:mid] | QubesOS/qubes-vmm-xen | `6f8017498923c7ababc38affc114d85e1a261e3a` (head 6c740959; the patch's own tree in a xen checkout: b59cb12d) | plan 1 round (blocking, answered); patch: `-xen` rounds 1-3 and `-xen-v2` rounds 1-2 (all points fixed in code); shape: `-xen-v2` round 3 shrink (applied), `-xen-v3` round 1 ship; prose: `-vmm-xen-body` round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-1029-vmm-xen-pr.json |
| stubdomain: `rootfs: run mdev in the standard image too`, `rootfs: bridge a vif that appears after boot` (two commits on `main` 33cfacfd) | new-pr [sec:mid] | QubesOS/qubes-vmm-xen-stubdom-linux | `fadc6a4ff72fb72b231c229ceb53dda82a6d57ba` (head c7bb75c1) | plan (same); patch: `-stubdom` rounds 1-2; shape: round 3 ship; prose: `-stubdom-body` round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-1029-stubdom-pr.json |
| reply to marmarek and ben on #1029 | comment (depends on both PRs) | QubesOS/qubes-core-admin#1029 | n/a | `-reply` round 1 clean (cut-only) | JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-PR-1029-reply-ben.json (same id as the held item; the orchestrator's hold marker must be released) |

Proof folder: `proof-for-publish/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/` (one page for both PRs; README.md written by Claude Fable 5.1; no file name matches the tracker's ignore patterns). Both PR bodies and the reply carry the placeholders PROOF_URL, STUBDOM_PR_URL / VMMXEN_PR_URL for the publisher.

## What the fix is

- libxl (`tools/libs/light/libxl_nic.c`, `libxl_dm.c`, `libxl_internal.h`; patch file `patches/xen-0001-*.patch` in the proof folder): `LIBXL_DEFINE_DEVICE_REMOVE_CUSTOM(nic)` with `libxl__initiate_device_nic_remove()`, which looks the stubdomain's vif of the same devid up in xenstore (`nic_stubdom_vif()`: `libxl__device_exists()`, then `libxl_devid_to_device_nic()`, so it carries its own backend) and removes it before the guest's; `libxl__device_nic_add()` on a hotplug (`aodev->update_json`) adds the guest's nic, then the stubdomain's copy (`libxl__dm_vif_from_hvm_guest_nic()`, the transform `libxl__spawn_stub_dm()` uses, with `backend_domname` cleared on the hotplug copy), replacing a stale stubdomain vif at that devid; on a failed stubdomain add it removes the vifs the operation created, best effort, and returns the add's error. Domain creation and destruction are unchanged. No Signed-off-by (the user's 17:34 UTC comment on #1029); a note below `---` in the patch file says a maintainer needs to sign it off before xen-devel. Nothing is mailed to xen-devel.
- stubdomain (`rootfs/init`, new `rootfs/vif-ifup`, `rootfs/qemu-ifdown`, `rootfs/gen`, `Makefile.stubdom`): `mdev -d` runs in both images; an mdev rule `eth[0-9]* 0:0 660 @/etc/vif-ifup $MDEV` bridges the vif of `device/vif/0` into `br0` the way init does for `eth0` at boot (init now calls the same script); when there is no emulated NIC to serve (unplug marker `/tmp/nic0-deleted` written by `qemu-ifdown`, or no `br0`) the script drops the vif with `qemu-ifdown`, so a PV-driver HVM keeps its return route on its own vif.

## Live results (bare-metal Qubes OS 4.3.2, KSM off, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; lock rules followed, SWAP.log START/END lines written, official packages restored, throwaway qubes removed)

Run 1 (19:52-20:41 UTC; xen packages built from the patch before the last shape shrink, stubdom packages from the shipped tree) and run 2 (20:53-21:16 UTC; xen packages built from the shipped patch, sha256 of the patch file in the build's SOURCES equal to the branch file's; same stubdom packages) give the same results in every arm; run 2 is the record of the shipped trees (logs/run2 in the proof folder), run 1 stays as a second observation (logs/run1).

| Scenario | stock | both changes | libxl change only | stock again |
|---|---|---|---|---|
| HVM on its emulated NIC, `netvm` to another net qube while running | 20/20 s still in the old net qube, 0 in the new; guest cannot reach the new one | 0 old, 20 new; HTTP 200 to the new net qube and two hops away, after ARP flush and DHCP renewal too | stubdomain vif moves, old image cannot bridge it: 0 anywhere (fail closed) | 21 old, 0 new |
| `netvm` none | 20 still in the old | both vifs gone, 0 | 0 | 21 old |
| PV, PVH, PV-driver HVM while running | follow | follow (the PV-driver HVM's stubdomain drops the new vif; route stays on the guest's vif) | n/a | n/a |
| HVM left running from the stock packages (stubdomain vif on A, guest vif on B): none | n/a | both removed (mismatched backends) | n/a | n/a |
| HVM on none with a stale stubdomain vif: to B | n/a | `stubdomain already has vif 0, replacing it`; vif now on B | n/a | n/a |
| HVM started without a net qube, gets one | n/a | run 1 hit a quoting mistake in the test (the HVM kept its net qube); run 2 (corrected): the guest has no NIC at all (QEMU gets its emulated NIC only at start), the stubdomain has no br0, and on the change it drops the new vif at once (state -1, device/vif empty); the net qube's route stays on the guest's own vif; both images | n/a | n/a |

Three arms of the proof: fails on stock, passes with both changes, fails again with the stock packages reinstalled.

## Model record (per step)

| step | model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829); reproduction and the stopgap: the #1029 lanes |
| design (PLAN.md), libxl patch, stubdomain commits, commit messages, test scripts, proof README, fact sheets, queue items | Claude Fable 5.1 (this lane) |
| review: plan round, 5 patch rounds on the libxl patch, 2 on the stubdomain, 3 shape rounds, 3 cut-only prose rounds | GPT 6.3 Astra |
| PR bodies and the #1029 reply | Claude Fable 5.1 (prose_writer.py, MODEL claude-fable-5-1), cut by GPT 6.3 Astra, placeholders and disclosure by this lane |
| package builds and live runs | scripts by Claude Fable 5.1 (Fedora 41 containers on aws2; bare-metal host) |
| proof-folder ignore check, queue placement, final model record | Claude Opus 5.5 (fallback after a provider failure; no code or submitted text) |

## Council notes for the judge

- council.py stops an item after round 3. The libxl patch's record therefore spans three item ids: `RESUBMIT-V3-core-admin-1029-xen` (patch rounds 1-3, every blocking point fixed in code, RESPONSES.md per round), `-xen-v2` (patch rounds 1-2, then round 3 as the shape review, verdict shrink: drop the separate `undo_aodev`; applied), `-xen-v3` (round 1, shape on the exact shipped tree, verdict ship, TREE_HASH recorded). Rejected points, with reasons in the RESPONSES.md files: a checked `libxl_get_stubdom_id()` variant (the PCI code uses the same unchecked lookup), cross-caller serialization (libxl has none for any device type), skipping MiniOS stubdomains (would keep the reported behaviour there), reusing `guest_aodev` for the rollback (then accepted as the shape shrink).
- The five inner shape-check warnings on the embedded patch (size, repeated statements): the size reflects the paired asynchronous operations, the stale-vif replacement and the rollback; the repeated dispatches, force initializers and completion calls serve distinct callback paths.
- Style-check warnings answered: on both PR bodies the one-sentence disclosure is long because the rule asks for one sentence naming what the AI did, what was checked by hand and the models; on the stubdom body the first sentence is long because it carries the four security grounds in the project's form (D4.1). Commit messages and the reply: 0 warnings.
- ben-grande's two inline requests on #1029 (integration tests for a normal and a Windows HVM, the unplug sentence in the commit message; moving `detach_network` to `property-set:netvm`) concern the refusal code the proper fix replaces; the reply says they wait for the maintainers' decision on keeping #1029. Follow-up for the qubes-core-admin rework: an integration test of a change of net qube on a running HVM in `qubes/tests/integ/`.
- Not tested: a Windows guest, the MiniOS stubdomain (not installed on the hosts), a failed stubdomain add (the rollback path was reviewed in five rounds, not run), USB passthrough through the full image after the change (unchanged code).
- Follow-up question for the maintainers, not in these PRs: the stubdomain's DHCP server keeps serving the gateway address the qube started with; the net qube answers ARP for it so traffic flows, but a push of the new gateway (a qrexec call like `qubes.SetAudioVM` plus a QMP `set_link`) would need a qubes-core-admin change.

## Deviations and operational notes

- No nested lab was used: aws3, aws4 and e2e1 did not answer ssh at 18:4x UTC; the runs went to the bare-metal host under its lock (KSM off), which is better for the proof. Its lock was held by another lane between the two runs for 12 minutes.
- The first start of the before arm (19:52 UTC) was aborted during its first scenario to fix the test scripts (the net qubes had no tcpdump; counters moved to nftables; `qvm-prefs ... ip` had to be read after the netvm was set); no package was swapped; a NOTE line in SWAP.log says so.
- Run 1's nonet scenario had a quoting mistake (`"''"` outside `eval` passed the literal `''`), so it exercised a re-set of the same net qube instead; run 2 has the corrected scenario.
- Builds on aws2 in containers (fedora:41 for xen, the existing expu31-fc41 image for the stubdomain), at nice 19, 6 and 8 CPUs.
- Duplicate check: docs/submissions.md and the JUDGE-QUEUE have no item for a libxl or stubdomain fix of #6829; our open qubes-vmm-xen PRs (#224, #226) are unrelated; nobody else has an open PR for this (the issue has no linked PR besides #1029).

STATUS: done: proper fix for QubesOS/qubes-core-admin#1029 built, tested end to end on bare metal (two runs, three arms each), and queued as RESUBMIT-V3-core-admin-1029-vmm-xen-pr and RESUBMIT-V3-core-admin-1029-stubdom-pr (new-pr, priority maintainer, waiting for the release of the pause on new submissions) and RESUBMIT-V3-core-admin-PR-1029-reply-ben (comment, depends on both PRs; its old hold marker must be released by the orchestrator)


## Hold fixes (16 Dec 21:48-22:16 UTC, Claude Opus 5.5)

skills loaded: qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T21:49Z (qubes-code-quality not needed: no code changed).

Holds answered: RESUBMIT-V3-core-admin-1029-stubdom-pr and RESUBMIT-V3-core-admin-1029-vmm-xen-pr (pre-judges of 21:37 and 21:39 UTC), following ORCHESTRATOR-DECISIONS.md 2026-12-16 21:45Z. No code, bundle or tree changed (stubdom tree fadc6a4f, qubes-vmm-xen tree 6f801749).

- Plan: `PLAN-holdfix.md` in this dir. Council `RESUBMIT-V3-core-admin-1029-holdfix-plan` round 1 (blocking, 4 points, answered) and round 2 (blocking, 2 points, answered). Both open points need the orchestrator, so there was no round 3. They are in both items' notes: (1) the critic wants the stubdom body to link the vmm-xen PR through a later edit, which decision (a) rules out; (2) it wants the resolved bodies reviewed, which only a judge can do after the fills, so the notes list the allowed substitutions and the reviewed sha256.
- Stubdom body (`PR-stubdom/body.md`, sha256 017316d8...): the boundary clause is back in the first sentence ("can bypass the user's choice of net qube"). The lead has no counts. The spoiler counts are run 2's (stock 21 in net-a; both changes 0 and 21), matching the folds. Both VMMXEN_PR_URL references are now a plain mention of the separate libxl PR in QubesOS/qubes-vmm-xen; the item has no after or fill_links. One cut-only prose round on the final bytes: `RESUBMIT-V3-core-admin-1029-stubdom-body/round-2`, clean, all 11 cuts taken. The body is that round's cut-body.md byte for byte.
- vmm-xen body (`PR-vmm-xen/body.md`, sha256 cfe6b60e...): one number fixed. The spoiler said the second stock run gave 21 in net-a; the fold under it and the run-2 table show 20 (21:13:23, `hvm=20`). STUBDOM_PR_URL stays twice; the item has `after` and `fill_links` on the stubdom item. One cut-only prose round: `RESUBMIT-V3-core-admin-1029-vmm-xen-body/round-2`, clean, all 10 cuts taken. The body is that round's cut-body.md byte for byte.
- Both bodies: the disclosure sentence now names Claude Opus 5.5 as a writer of the text, next to Fable 5.1. PROOF_URL is back in place of the f8ed577 permalink, and both items' `proof` points at the proof-for-publish folder. The publisher republishes the corrected page once and fills the new permalink.
- Proof page (`proof-for-publish/QubesOS__qubes-vmm-xen__stubdom-nic-hotplug/README.md`, old copy in `proof-README.before-holdfix-20261216.md`): only the `Models used:` line changed. It now names Claude Opus 5.5 for the closing span of the first session from 21:27 UTC and for the hold fixes, and gives no message count, because the judges' counts (45, 75) and mine (15 top-level assistant messages) depend on the counting method. From the transcript: both Fable 5.1 routes returned 404 at 21:26 UTC, and the retry engine moved the session to Opus 5.5. That is an availability fallback, not a refusal, so "no refusal fallback answered any step" stays true. File names pass `git check-ignore` (nothing printed).
- Style checks (`checks/style-holdfix-*.txt`): stubdom body 0 FAIL, 2 WARN; vmm-xen body 0 FAIL, 2 WARN. In both, one WARN is a possessive the cut round introduced (`nic0`'s vif; the stubdomain's vif ... the emulated NIC's traffic), kept because the cut text ships byte for byte, and one is the disclosure sentence, long in its fixed form. Proof README `--kind issue`: 0 FAIL, 74 WARN (77 before; none on the changed line).
- Operational: the first stubdom prose run was killed by a cell time budget (`round-2.killed-20261216T2205Z`). A second attempt ran twice at once into one folder by my mistake (`round-2.mixed-two-runs-20261216T2210Z`, set aside on both hosts). The valid round 2 is a single clean rerun; its cut text matches its cut list.
- Not changed: the #1029 reply (its links are set by the orchestrator), the items' titles, bundles, commits and trees.

Models, hold fixes: text fixes, plan, responses, item updates and proof model line by Claude Opus 5.5 (anthropic/claude-opus-5-5, every assistant message of session 01a280d3). Critique (plan rounds 1-2, prose rounds 2) by GPT 6.3 Astra (openai/gpt-6.3-astra). No refusal fallback answered.

STATUS: done: both held PR items fixed and updated in place (stubdom first; vmm-xen after it with fill_links), each body exactly its clean round-2 cut text, proof page set to republish with the corrected model line; two plan-round points left for the orchestrator in the item notes


## ben-grande's two open review threads on #1029 (17 Dec 03:46-04:30 UTC, Claude Opus 5.5)

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-maintainer-review qubes-submission-council 2026-12-17T03:48:19Z; guide read: qubes-core-admin 2026-12-17T03:48:19Z (both in NOTES.md).

Asked (orchestrator resume note, priority maintainer): decide from the code whether QubesOS/qubes-core-admin#1029 still does something that QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 don't; if not, reply in ben's threads that it doesn't and ask whether to close it; if it stays, revise it the way ben asked.

Decision (PLAN.md in `ben-threads/`, from the PR head 5d9c809f, `main` fb2b66d8 and both PR diffs): #1029 adds only a stopgap. Its one behaviour is the refusal while the stubdomain lists a vif; with both fixes installed, a running HVM on its emulated card moves to the new net qube, and the refusal would block exactly that switch, because the stubdomain still has its vif when the switch starts. So it must not ship with them, and merged first it would need a revert. Its first pass in the `default_netvm` handler and the immediate refusal for a paused HVM exist only for that check. Neither fix changes qubes-core-admin. So #1029 is not revised (no commit-message change, integration tests or `detach_network` move) until the maintainers answer; the three revision tasks were dropped for that reason, and no lab host was used.

Queued (JUDGE-QUEUE/items, `"priority": "maintainer"`, copies in `queue/`):

| Item | Kind | Thread (in_reply_to) | Answers | Text (sha256) | Council |
|---|---|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-thread-622 | reply | net.py:622 (4947011327) | 4947973959: commit message and integration tests | `ben-threads/reply-622/reply-final.txt` (07c5f6a6...) | COUNCIL/RESUBMIT-V3-core-admin-1029-thread-622 round 1 clean |
| RESUBMIT-V3-core-admin-1029-thread-2052 | reply, `after` the 622 item | app.py:2052 (4947035467) | 4948174133: the `pre-set` ordering and the `detach_network` move | `ben-threads/reply-2052/reply-final.txt` (dc8b4182...) | COUNCIL/RESUBMIT-V3-core-admin-1029-thread-2052 round 1 clean |

- 622 says neither request is done yet, because whether the PR stays is open. It explains that the check would block the switch the two fixes make work, and says the switch was tested with a Linux HVM on its emulated card, not with Windows. It then asks two questions: close this PR in favour of the two PRs, and write integration tests for the switch itself (normal and Windows HVM) instead. It closes nothing.
- 2052 explains our 14:53 UTC answer in plain words: only the new check runs earlier, and `pre-set` still starts with it. A later qube can be refused after `pre-set` detached earlier ones, and they then stay without network because the refused change never fires `property-set:default_netvm`. `QubesVMNotStartedError` differs: with the same stopped net qube for every qube, the first running qube refuses before any qube is detached. Moving `detach_network()` would keep the earlier qubes attached; it isn't tried yet. No question.
- Plan council `RESUBMIT-V3-core-admin-1029-ben-threads-plan`: round 1 blocking (3 points: an overbroad `QubesVMNotStartedError` claim, a wrong claim that the stubdomain commit documents the boot-time unplug, and integration tests are not moot for the switch itself), all accepted and fixed; round 2 clean, 10 non-blocking points answered. RESPONSES.md in both rounds.
- Each text: written by prose_writer.py, then edited by the lane before its round (2052's first paragraph said the check "moved", though it still runs in `pre-set`; '#1029' became 'this PR'). One cut-only round with a reader test each, both clean; every cut taken, and each final text is its round's cut-reply.txt byte for byte. The reader's suggestion to delete two 2052 sentences was declined, with the reason in RESPONSES.md: they answer ben's direct request to try the move.
- Style-check `--kind reply` on the final texts: 0 failures each. 622 has one WARN, S6 on the fixed-form disclosure sentence, kept as it is. 2052 has one WARN, W11: three code names in one sentence, the three ben used and needs to find.
- Threads and issue comments re-checked 17 Dec 04:22 UTC (anonymous API): nothing newer than ben's 15:13 UTC comment and our 23:03 UTC comment; head 5d9c809f.

Model record (this resume; transcript `/root/.omo/agent/sessions/--srv-lanes-RESUBMIT-V3-core-admin-1029--/2026-12-17T03-46-06-193Z_01a2821b-*.jsonl`: every assistant message on anthropic/claude-opus-5-5, from 03:47 UTC; no fallback answered):

| step | model |
|---|---|
| code reading and the decision, PLAN.md, fact sheets, edits of both drafts before their rounds, RESPONSES.md, queue items, this section | Claude Opus 5.5 |
| plan critique, rounds 1 and 2 | GPT 6.3 Astra |
| reply texts (prose_writer.py, writer gate) | Claude Opus 5.5 |
| cut and reader, round 1 of each reply | GPT 6.3 Astra |
| the fixes and tests the 622 reply reports (#231, #78) | Claude Fable 5.1, reviewed by GPT 6.3 Astra (16 Dec, above) |

For the orchestrator:
- The held item RESUBMIT-CODE-core-admin-1029 (a pr-revision of #1029 from another lane) should stay held while these replies propose closing the PR.
- If the maintainers want the switch tests, PLAN.md has the follow-up. Reuse `VmNetworkingMixin` in qubes/tests/integ/network.py, add HVM variants, check which net qube gets the traffic, and fail on stock packages for the emulated card. Windows needs a Windows template or openQA. A Windows HVM of another lane is running on perf3bm.
- Operational slip, fixed: at 04:02 UTC an scp put the new ben-threads PLAN.md at the lane root, overwriting the 16 Dec PLAN.md there. I restored it at 04:03 UTC from the hold-fix session's local copy (`holdfix/remote-PLAN.md` on aws2, sha256 ee6aa364..., mtime 22:15:06 kept) and checked the hash on the lab host. The new plan lives only in `ben-threads/PLAN.md`.

STATUS: done: ben-grande's two #1029 threads answered by two queued replies (priority maintainer), which ask whether to close #1029 in favour of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78; no revision, because #1029 is only a stopgap those fixes make obsolete
