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

## ben-grande's 17 Dec answers on #1029: the regression tests in #1029 and the handler move as a draft PR (17 Dec 14:21-18:40 UTC, Claude Opus 5.5)

ben-grande answered both review threads of QubesOS/qubes-core-admin#1029 on 17 Dec: regression tests for changing the net qube of a running HVM and a Windows HVM are "worth it" even after QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 (r4959710479), and `detach_network()` should move to `property-set:netvm`, "Even if it is a PR separate from this one" (r4959664519). GitHub was checked before writing (snapshot of 15:49 UTC plus two anonymous API calls at 16:40 UTC): nothing newer than his two comments on #1029, nothing new on #231 or #78.

Decision (PLAN.md in ben-threads-2/, plan council rounds 1-3, clean at round 3): #1029 becomes the regression tests (one tests commit; the refusal is dropped, because it would block the switch #231 and #78 make work), and the handler move is a separate PR, opened as a draft because a failed detach now comes after the value is stored, which needs ben's decision. No Windows integration test: the suite skips Windows templates when it finds templates by itself, and a Windows qube with Qubes Windows Tools loses its address after a switch until `network-setup.exe` runs again, on stock and with both fixes; the net.py reply asks ben what the Windows test should check.

### Items queued (all `"lane": "RESUBMIT-V3-core-admin-1029"`, `"priority": "maintainer"`)

| Item | Kind | Target | Tree | Council |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben2-pr1029 | pr-revision, title `tests: change netvm of a running HVM [sec:mid]` | QubesOS/qubes-core-admin#1029 (replaces head 5d9c809f) | `a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc` (head d03c14f3) | plan 1-3; patch `-tests-patch` rounds 1-2; shape `-tests-shape` round 1; prose `-ben2-pr1029-body` rounds 1-2 (clean; round 1's cut dropped the security-grounds verb, restored and re-cut in round 2) |
| RESUBMIT-V3-core-admin-1029-ben2-move-pr | new-pr, draft, `Detach the old net qube in property-set:netvm [bug:low]` | QubesOS/qubes-core-admin | `ef1bd7e445e11fb7d2ebd56583aad96bc4acf467` (head 8bea6f57) | plan 1-3; patch `-move-patch` rounds 1-3 (clean at 3); shape `-move-shape` round 1 (ship); prose `-ben2-move-body` round 1 (clean) |
| RESUBMIT-V3-core-admin-1029-ben2-reply-622 | reply in the net.py:622 thread (in_reply_to 4947011327), after the pr-revision | QubesOS/qubes-core-admin#1029 | n/a | reply `-thread-622-tests` round 1 (clean) |
| RESUBMIT-V3-core-admin-1029-ben2-reply-2052 | reply in the app.py:2052 thread (in_reply_to 4947035467), after the new PR, `fill_links` MOVE_PR_URL | QubesOS/qubes-core-admin#1029 | n/a | reply `-thread-2052-move` round 1 (clean) |

Proof folder: `proof-for-publish/QubesOS__qubes-core-admin__netvm-change-tests/` (README.md written by Claude Opus 5.5; one page for both PRs and both replies; the host name is scrubbed; no file name matches the tracker's ignore patterns). PR bodies carry PROOF_URL; the 2052 reply carries MOVE_PR_URL.

### Evidence (bare-metal Qubes OS 4.3.2, KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd; LOCK and SWAP.log START/END for every part, stock packages restored with `rpm -V` the same as before, throwaway and test qubes removed)

| Run | Result | Logs (proof folder) |
|---|---|---|
| #1029 tests, stock packages (xen 4.19.6-7, stubdomain 4.3.4-1) | test_115 passes; test_116 fails at the last ping after the switch (`AssertionError: 4 != 0`), IPv4 and IPv6 class | `logs/integration/integ-stock3-v{4,6}.log` |
| #1029 tests, builds of #231 and #78 (`.fix`) | both pass, IPv4 and IPv6 class | `logs/integration/integ-fix3-v{4,6}.log` |
| #1029 tests, stock again | test_116 fails the same way, test_115 passes, both classes | `logs/integration/integ-reverted3-v{4,6}.log` |
| handler change, installed `qubes-core-dom0` 4.3.53 `.r1029` | `default_netvm` set to its current value: stock and stock again disconnect the running qube (no vif, ping exit 2), the change keeps it (vif kept, ping exit 0); other switches as on stock | `logs/run-a.log` |
| handler change, existing network tests 000, 001_* (6), 110-114 | 12 tests pass | `logs/integration/integ-move-{a,b,c}.log` |
| Windows qube with Qubes Windows Tools, stock and `.fix` | vif and route move to the new net qube; Windows keeps only 169.254.25.67 and gets no reply for 60 s; a reply 2 s after `network-setup.exe` reruns; same on both | `logs/run-a.log` |
| unit tests (CI container) | new test_210/test_211 fail on main and with the fix reverted, pass with it; early-write mutant fails test_211 alone; full suite same failures as main; black, pylint 10.00, mypy as main | `logs/unit-arms.txt`, `checks/` |

### Corrections made during the runs (all before any text was written)

- The first version of `test_116` configured the emulated card in the guest; the stock run showed `Error: ipv4: Address already assigned.`: the qube's own network setup configures the card at boot (`get_qubes_managed_iface` picks the interface with the qube's MAC). The setup block was removed.
- The second version took `test0` down in the old net qube; on stock packages `test_116` then passed, because Linux keeps the local route of an address on a downed interface and the old net qube still answers (checked in network namespaces: exit 0 with the link down, exit 1 with the address deleted). The shared helper now deletes the address. Only the third version's runs (part E) are in the PR body; the earlier windows' logs are kept under `logs/superseded/` and `logs/` on the proof page.
- Two lab-only adaptations, not in either PR: `qubes-guid` started for the test qubes (no GUI daemon runs in the host's session, so `qubes.WaitForSession` never returned), and a guard in `remove_vms()` for a dom0 without a default net qube (`qubes/tests/__init__.py:1177`).
- Lab: my stop of part D at 17:46 UTC raced its package swap, so the END line I wrote then was wrong; a correction NOTE followed at 17:47:36 and part D unwound itself (its own END at 17:48:58, stock packages, `rpm -V` same). Our first stock window (part B) ran with qubesd stopped from 16:44 to 17:04 UTC while REV-1438 was running trials; a NOTE for that lane is in SWAP.log (16:51:10) and part B stopped after that window.

### Model record (per step, from the transcript: every assistant message of session 01a28461 is claude-opus-5-5)

| Step | Model |
|---|---|
| decision, plan, fact sheets, proof README, queue items, this summary | Claude Opus 5.5 |
| plan critique (rounds 1-3) | GPT 6.3 Astra |
| #1029 tests commit, from its first version (code and message), and its three versions | Claude Opus 5.5 |
| handler change and its unit tests, both commit messages | Claude Opus 5.5 |
| patch reviews: tests rounds 1-2, handler change rounds 1-3 | GPT 6.3 Astra |
| shape reviews: tests (tree a5de6b3f, ship), handler change (tree ef1bd7e4, ship) | GPT 6.3 Astra |
| run scripts (parts A-E), lab adaptations (guid-watch.sh, the remove_vms() guard), reading the runs | Claude Opus 5.5 |
| #1029 body, draft PR body, net.py reply | Claude Opus 5.5 (prose_writer.py, writer gate) |
| app.py reply | Claude Fable 5.1 (prose_writer.py, writer gate) |
| cut-only rounds with reader test: #1029 body rounds 1-2, draft PR body round 1, both replies round 1 | GPT 6.3 Astra |
| the fixes the tests check (QubesOS/qubes-vmm-xen#231, QubesOS/qubes-vmm-xen-stubdom-linux#78, 16 Dec) | Claude Fable 5.1, reviewed by GPT 6.3 Astra |

No refusal fallback answered any step: every assistant message of this session (01a28461) is claude-opus-5-5, and the council logs name gpt-6.3-astra as the critic of every round.

### Style-check warnings answered

- #1029 body: 0 failures, 1 warning (S6 on the fixed-form disclosure sentence, kept as one sentence). Draft PR body: the same. Both replies: 0 failures, 0 warnings. All three commit messages: 0 failures, 0 warnings. Shape: #1029 branch 0/0; draft branch 0 failures, 1 warning (size, 49 changed non-test lines: moving the detach also moves the deferred-netvm write, lets a deferred change to no net qube fire `property-set:netvm` and drops the netvm guard in `detach_network()`; stated on the proof page and in the shape round's context).
- Proof README (`--kind issue`): 0 failures, 21 warnings, kept as a technical record: S6 long sentences (6) and S11 parentheticals (4) in paragraphs that name versions, log files and commands together; W11 identifier density (7) where a reader must find the test names, functions and paths; W12 possessives (3) on "the host's session", "the framework's cleanup" and "the qube's own network setup", which read plainly.

### Tracker notes (not submitted)

`ben-threads-2/TRACKER-NOTES.md`: default_netvm propagation to templates, the Windows Tools address loss after a switch, the framework's cleanup crash without a default net qube, the inactive stubdomain vif entry that #231 moves for a Windows qube on the Tools driver (worth a look on our own #231), and the lab lock leak by a restarted policy agent.

### For the orchestrator

- The two older #1029 items still in `held/` (RESUBMIT-CODE-core-admin-1029, TIGHTEN-POSTS-20261214-r03-QubesOS-qubes-core-admin-1029) are superseded by RESUBMIT-V3-core-admin-1029-ben2-pr1029 and should stay held or be dropped.
- The draft PR opens as a draft on purpose (open design question on failed detaches), not for missing evidence; qubes-maintainer-review 0b.10 prefers ready PRs, so a judge may want to confirm that choice.
- Order: the pr-revision before the net.py reply (`after`), the draft PR before the app.py reply (`after` plus `fill_links` MOVE_PR_URL); both PR bodies carry PROOF_URL for the one proof folder.
- A side observation for our own QubesOS/qubes-vmm-xen#231 (tracker note 4): for a Windows qube on the Tools driver, #231 re-adds the stubdomain's inactive vif entry on the new net qube; not checked further here.


## Hold fix 17 Dec ~20:30 UTC: #1042 conflict in the move PR body (RESUBMIT-V3-core-admin-1029-ben2-move-pr)

skills loaded: qubes-submission-council, qubes-description-quality, qubes-maintainer-review (overlap rule 3), clear-human-communication by reference 2026-12-17T20:10Z

The pre-judge held the new draft PR "Detach the old net qube in property-set:netvm [bug:low]" because it conflicts with our open QubesOS/qubes-core-admin#1042 and the body didn't say so. I confirmed the conflict: this branch's head 8bea6f57 against #1042's diff on the same base fb2b66d8 gives `CONFLICT (content): Merge conflict in qubes/vm/mix/net.py`, because both edit `on_property_pre_set_netvm` (holdfix-move-1042/conflict-check.txt). Following the orchestrator's decision of 20:06Z, the body now says "#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other." It forces no merge order, and #1042 was not touched.

- Plan (holdfix-move-1042/PLAN.md): 3 `--kind plan` rounds by GPT 6.3 Astra. Round 3 was clean. Round 2 blocked because the trace folds lacked their commands (D2.1 item 5). I took the real commands from the proof scripts (pkg-arm.sh, run-c.sh, exp.sh) and left the output lines unchanged.
- Prose: 3 cut-only rounds by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-core-admin-1029-ben2-move-body-1042/round-1..3), all clean. Rounds 1 and 2 both cut the scope of "no handler refuses" back to a claim that is false on the base commit: `on_property_pre_set_netvm` already raises `QubesVMNotStartedError`, but only before any detach. Round 2's reader misread the cut sentence exactly that way. I restored the scope before rounds 2 and 3, and round 3's cut kept it ("Today, handlers can refuse only before the first detach."). The shipped body and title are round 3's cut byte for byte (body sha256 16128a02...), with no edit after it.
- Style-check on the final bytes: 0 failures, 0 warnings, so there is no WARN to answer.
- Code, branch, bundle, head_commit 8bea6f57 and tree ef1bd7e4 are unchanged. The item was updated in place with planned_sha256, the council rounds, a holdfix_1042 note and the model keys. The earlier body is kept as body-final.prev-*.md and the earlier item as holdfix-move-1042/item.prev-*.json.

Models for this hold fix (from this session): Claude Opus 5.5 wrote the plan, the conflict sentence, the restored fold commands, the scope restorations, every RESPONSES.md and the item update. GPT 6.3 Astra did plan rounds 1-3 and prose cut and reader rounds 1-3. No refusal fallback answered.


## ben-grande's review of draft #1044: one qube's detach failure in the default_netvm loop (17 Dec 21:18-22:55 UTC, Claude Opus 5.5)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-17T21:21:58Z; guide read: qubes-core-admin and family core-admin 2026-12-17T21:21:58Z.

Asked: ben-grande on QubesOS/qubes-core-admin#1044 (issue comment 7821201640, 21:15:25 UTC), quoting our draft note "Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached": "Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also." Re-checked at 22:49 UTC: no newer comment, head still 1a23f94e, still a draft.

Decision (ben3/PLAN.md): one design clearly follows the code base, so it is implemented. `Qubes.on_property_set_default_netvm()` now catches `QubesException` and `libvirtError` for each qube, logs "Cannot update network" with the traceback on that qube's log and goes on, as `NetVMMixin.on_domain_started_net()` does for attach errors; direct `netvm` sets keep raising to their caller. The one open choice, whether a failed detach should also block that qube's traffic through the old net qube, is asked in the reply, and #1044 stays a draft. Rejected: raising after the loop (the Admin API then skips `app.save()`), detaching in pre-set again (ben, r4959664519), a fail-closed block now (nothing in qubesd does it; #1042's helper works on the current netvm after a successful detach).

Code (branch `netvm-detach-on-set`, head 3aa7b55d, tree 6ffe600d050a9c3662df6133b439c9e4a441a8e8, on main fb2b66d8; `git diff --shortstat`: 3 files changed, 130 insertions(+), 33 deletions(-)):

| Commit | Content |
|---|---|
| 7dea8d22 `Continue default_netvm updates after an attach error` | new; qubes/app.py +6 -3 (true on main, where an attach error left later qubes disconnected) |
| 9f5b0e23 `Detach the old net qube in property-set:netvm` | the posted commit, content unchanged |
| 3aa7b55d `tests: keep qubes connected across default_netvm changes` | the posted tests plus `test_212` (detach and attach subtests) and `import libvirt` |

Tests (CI container `localhost/qubes-ci-ca` on aws2; aws3 and aws4 didn't answer ssh):

| Tree | test_212 detach | test_212 attach | test_210/211 |
|---|---|---|---|
| posted tree ef1bd7e4 + tests commit | fails | fails | pass |
| revision | passes | passes | pass (18 passed, 28 subtests) |
| revision, commit 1 reverted | fails | fails | pass |
| main + commit 1 + tests commit | fails | passes | fail |
| main + tests commit | fails | fails | fail |

Full suite: the same 51 failures and errors as main (storage file/reflink, initial pools, extra tests). black 134 files unchanged, pylint 10.00/10, mypy the same 3 errors as main. A first arm run had a wrong logger-name assertion in my test (fixed before any review; kept under logs/unit/superseded-run1/).

Live proof (bare-metal Qubes OS 4.3.2, KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd; /root/e2e/LOCK; SWAP.log START/END for parts F and G; stock qubes-core-dom0-4.3.53-1 reinstalled, `rpm -V` the same as before; default_netvm unset again in qubesd and qubes.xml; 0 test qubes left). Failure method: `xl network-detach` of the middle qube's vif, so libvirt's own detach fails at once for that qube only (dry check passed; the first idea, holding the libvirt job with a core dump into a FIFO, was dropped after plan round 1 showed `libxl_domain_core_dump()` holds the shared libxl context lock). Run G (`qubes-prefs default_netvm net-b` while qube-2's detach fails):

| Package | Exit | default qubesd / qubes.xml | qube-1 | qube-3 |
|---|---|---|---|---|
| stock | 1 | net-a / net-a | no vif | on net-a |
| posted (.r1029) | 1 | net-b / net-a | on net-b | on net-a, netvm shows net-b |
| revision (.r1044) | 0, "Cannot update network" for qube-2 | net-b / net-b | on net-b, ping 0 | on net-b, ping 0 |
| stock again | 1 | net-a / net-a | no vif | on net-a |

Regression cases on the posted package and the revision, each from a reset state, all as expected: ordinary switch, same default again (stock lost all three vifs), refused change to a halted net qube, paused qube (deferred, applied on unpause), failing direct `qvm-prefs` (exit 1). Run F, the first run, is superseded: its reset left qube-2 with an explicit netvm after the direct-set case, so its revision arm never exercised the failure; kept and explained on the proof page.

Texts: PR body (prose_writer.py, Claude Opus 5.5; author edits before round 1; cut-only and reader rounds 1-3 by GPT 6.3 Astra, all clean; two scope fixes between rounds, each with its RESPONSES.md), final = round 3's cut byte for byte, sha256 977896a5... (fill: PROOF_URL only). Reply (prose_writer.py, Claude Opus 5.5; rounds 1-2, clean; one scope fix between them), final = round 2's cut byte for byte, sha256 62536117....

### Queued (JUDGE-QUEUE/items, copies in ben3/queue/, all "priority": "maintainer")

| Item | Kind | Target | Content | Council |
|---|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben3-pr1044 | pr-revision (stays draft) | QubesOS/qubes-core-admin#1044, branch netvm-detach-on-set | ben3/pr/body-final.md, bundle head 3aa7b55d tree 6ffe600d; pr_head_seen 1a23f94e | plan 1-3, patch 1-2, shape 1 (ship), prose 1-3 |
| RESUBMIT-V3-core-admin-1029-ben3-reply-1044 | comment, after the pr-revision | QubesOS/qubes-core-admin#1044 | ben3/reply/reply-final.txt | plan 1-3, reply 1-2 |

Proof folder: proof-for-publish/QubesOS__qubes-core-admin__netvm-detach-failure/ (README.md by Claude Opus 5.5; 43 files; no name ignored by the tracker; host name scrubbed from the logs).

### Style-check warnings answered

- Commit messages (3): 0 failures, 0 warnings. PR body: 0 failures, 0 warnings. Reply: 0 failures, 0 warnings.
- Shape (tree 6ffe600d): size, 58 changed non-test lines: most are the reviewed move commit (net.py 46, app.py 3); the new commit adds 9. Test-ratio 4.2 (72 test lines for 17 non-test lines): three behaviours in the existing TC_90_Qubes fixtures (same default, refusal, a per-qube error with detach and attach cases), below the 120-line limit. Same-stmt `except (qubes.exc.QubesException, libvirt.libvirtError)` 3 times: one per loop that switches qubes' network (net.py's domain-start and domain-shutdown loops and now the default_netvm loop); each loop does its own job, so no shared helper.
- Proof README (`--kind issue`): 0 failures, 19 warnings, kept as a technical record: S6 long sentences and semicolons where a sentence names files, commands and results together; W11 identifier density where readers must find test names and files; W12 one possessive chain; S11 two parentheticals.

### Overlap with our open #1042 (lane RESUBMIT-V3-core-admin-3, not changed from here)

#1042 adds `block_in_netvm()` right after `detach_network()` in `on_property_pre_set_netvm()`; #1044 moves that detach into `on_property_set_netvm()`, so the two still conflict in qubes/vm/mix/net.py (the body keeps the rebase sentence). The new commit touches only qubes/app.py. Whichever is rebased second must move `block_in_netvm()` with the detach; #1042's "detach fails, rules stay" subtest assumes the detach in pre-set. If ben wants a failed detach to fail closed (the reply's question), #1042's drop rules are the natural mechanism, but it would need its own change.

### Model record (this resume; transcript `/root/.omo/agent/sessions/--srv-lanes-RESUBMIT-V3-core-admin-1029--/2026-12-17T21-18-29-199Z_01a285de-*.jsonl`: all 184 assistant messages claude-opus-5-5; the writer gate picked Opus 5.5 at start because Fable was unavailable, an availability choice, err.log; no refusal fallback)

| Step | Model |
|---|---|
| reading the code and threads, design, PLAN.md, RESPONSES.md, the new commit and test_212 (code and messages), unit/lint/live scripts, reading the runs, proof README, fact sheets, queue items, this section | Claude Opus 5.5 |
| plan critique rounds 1-3, patch rounds 1-2, shape round 1 | GPT 6.3 Astra |
| PR text and reply drafts (prose_writer.py) | Claude Opus 5.5 |
| cut-only and reader rounds: PR text 1-3, reply 1-2 | GPT 6.3 Astra |
| the posted move commit and its tests (17 Dec, unchanged) | Claude Opus 5.5, reviewed by GPT 6.3 Astra |

### For the orchestrator

- Plan council RESUBMIT-V3-core-admin-1029-ben3-plan ended blocking at round 3 on one point (the live script's guard for a running template), answered by a fix in the script (run G checks the template's libvirt XML before each switch); please settle it as decision (e) settled this lane's first plan council. Patch, shape, prose and reply rounds ended clean.
- The prose critic cut the explicit "The old vif can stay ..." qualification after ben's quoted sentence in all three rounds; the shipped text says "This can happen even when switching to none." and the Testing section says a failure with the vif still attached wasn't tested live. Restoring the explicit wording would be an edit after the last round and need its own review.
- #1044 stays a draft; the items don't ask for a draft change. The reply names "the new first commit", so it must post after the pr-revision (after/depends_on set).
- Tracker notes (not submitted): ben3/TRACKER-NOTES.md (running templates take part in both default_netvm loops, also on main; the draft's unhandled libvirtError and unsaved qubes.xml).

STATUS: done: ben-grande's #1044 review answered by a pr-revision (new first commit: per-qube catch in the default_netvm loop, tests commit with test_212, live proof on bare metal) and a reply that asks whether a failed detach should also block traffic through the old net qube, both queued with priority maintainer; #1044 stays a draft


## QubesDB errors in the default_netvm loop of #1044 (18 Dec 00:21-02:10 UTC, Claude Opus 5.5)

skills loaded: qubes-code-quality (with the qubes-core-admin guide), qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-18T00:36Z; guide read: qubes-core-admin 2026-12-18T00:36Z.

Asked (orchestrator, from TRACKER-NOTES.md note 3 of lane RESUBMIT-V3-core-admin-3): show with a unit test whether a `qubesdb.Error`, or a libvirt error from `is_running()` of the old net qube, still stops the default_netvm loop on the posted tree of #1044 (head 21dfb6c8, tree 6ffe600d). If it does, prepare the smallest fix in the style of the first commit, with its test in the tests commit. Run the patch council and the shape review, rerun the unit arms and run G, and queue a held pr-revision. No comment on #1044. Checked at 00:35 UTC: #1044 is still a draft at 21dfb6c8, our reply (23:20 UTC) is the last post, and ben-grande hasn't answered.

Answer (scratch unit test in the CI container, qdb/scratch/out-scratch/):

| Error raised once while the first qube switches | main fb2b66d8 | posted 6ffe600d |
|---|---|---|
| `qubesdb.Error`, `reload_connected_ips()` of the old net qube | loop stops | loop stops after that qube (detached; later qubes untouched) |
| `qubesdb.Error`, `reload_connected_ips()` of the new net qube | loop stops | same |
| `qubesdb.Error`, `update_qdb_netvm_entries()` of the qube itself | loop stops | same |
| `libvirtError`, `is_running()` of the old net qube | refused in pre-set, nothing changed | caught; the next qube switches |
| no QubesDB connection (`untrusted_qdb` None, AttributeError) | loop stops | loop stops |

So the posted revision covers the libvirt error but not `qubesdb.Error`, which is a RuntimeError subclass (a dead daemon gives its subclass DisconnectedError). Step 2 applied.

### What was prepared (held)

Branch `netvm-detach-v4` in the lane checkout, head bd78aec6, tree e2c47c7152ec34d3178483c8bdc8c80242c8291c, on main fb2b66d8. `git diff --shortstat fb2b66d8`: 4 files changed, 153 insertions(+), 33 deletions(-) (posted: 3 files, 130 and 33). Bundle sha256 1b6f23aa..., verified: head bd78aec6, tree e2c47c71, three unsigned commits, author faycalbaklouti.

| Commit | Content |
|---|---|
| c5c2eac8 `Continue default_netvm updates after an error` | the posted first commit, plus `qubesdb.Error` in the per-qube tuple (a function-local `import qubesdb  # pylint: disable=import-error`, as at the 5 other places in qubesd); the message names QubesDB writes |
| 97739bd3 `Detach the old net qube in property-set:netvm` | the posted move commit, plus `or newvalue is None` in the detach condition, so repeating a failed change to none retries the detach; one message paragraph added |
| bd78aec6 `tests: keep qubes connected across default_netvm changes` | the posted tests, plus a QubesDB subtest in test_212 and a retry subtest in test_145 |

Beyond the ask: the change to the move commit. Patch rounds 1 and 2 (GPT 6.3 Astra) both blocked on a gap the posted move commit leaves. After a failed detach in `qvm-prefs <qube> netvm ''`, the same command succeeded without a detach, because the set handler runs after the property stores the new value. I reproduced it with a scratch arm and live (run R): stock exits 1 twice; the posted package exits 1, then 0 with nothing logged; v4 exits 1 twice. The shape critic then found the same gap on the reset path, and scratch arms 7 and 8 confirmed it. After a failed detach, a repeated `qvm-prefs -D <qube> netvm` succeeds without a detach on the posted tree and on v4, whether the default is none or another net qube; main retries both. Patch round 3 (Gemini 4 Neon) added two gaps read from the code. After a failed change to none, a change to a running net qube attaches beside the stale interface. A retry doesn't refresh the connected-ips of the original old net qube. All five paths are tabled in qdb/TRACKER-NOTES.md note 1. v4 fixes one of them; the others need a decision based on the attached interface, or a fail-closed rule. That is the question we put to ben at 23:20 UTC.

### Tests

Unit arms (CI container `localhost/qubes-ci-ca`, proof logs/unit/arms/):

| Tree | test_212 QubesDB case | test_145 retry case | other cases |
|---|---|---|---|
| posted head + only the test delta | fails | fails (1 != 2) | pass |
| v4 | passes | passes | pass (6 tests, 3 subtests; net.py 13 passed, 27 subtests) |
| v4 without `qubesdb.Error` | fails | passes | pass |
| v4 without `or newvalue is None` | passes | fails | pass |
| main + the v4 tests commit | fails | passes (main retries) | test_210, test_211 and the test_212 libvirt cases fail |
| main + commit 1 + the v4 tests commit (split option) | passes | passes | test_210, test_211 and the test_212 detach case fail (they need the move) |
| commit 1 alone, commits 1+2 | n/a | n/a | the existing default_netvm and net.py tests pass |

Full suite: v4 and main have the same 51 failures and errors, line for line (TC_80_QubesInitialPools, storage file and reflink, selftest). v4 passes 3 more tests and 4 more subtests. black leaves 134 files unchanged, pylint rates 10.00/10 (findings identical to main), and mypy gives the same 3 errors.

Live: a bare-metal Qubes OS 4.3.2 host, KSM off, boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, under /root/e2e/LOCK. SWAP.log has START and END for part H (01:00-01:12Z) and part J (01:24-01:28Z). After both, the stock package was back, `rpm -V` matched the earlier output, default_netvm was unset in qubesd and qubes.xml before the test qubes were removed, 0 test qubes were left, and the LOCK was free. Packages come from the spec of the repository on tag 4.3.53: posted .r1044 (bf313f8c), intermediate .r1044q (6860929b, the QubesDB catch only) and v4 .r1044r (3559a2d4, sha256 029f02a7...). QubesDB failure method: qubesd opens the connection of the qube through a probe service feature, then the run stops the dom0-side qubesdb-daemon of that qube. The dry check showed DisconnectedError at the next write. One build started against a branch where the delta hadn't applied; I stopped it and its container before it finished, removed its partial output, and rebuilt after a hand edit.

| Run | posted | v4 (run J; the intermediate gave the same in G, H and H2) |
|---|---|---|
| H, the QubesDB daemon of qube-2 stopped | exit 1, unhandled DisconnectedError; qube-3 stays on net-a while netvm shows net-b; qubes.xml keeps net-a | exit 0, one warning for qube-2; qube-1 and qube-3 on net-b; qubes.xml has net-b |
| H2, the QubesDB daemon of net-b stopped | exit 1 at the halted default-dvm; all clients keep net-a; qubes.xml keeps net-a | exit 0, a warning for every qube; no client has a vif; qubes.xml has net-b |
| R, `qvm-prefs qube-2 netvm ''` twice, libvirt detach failing | exit 1, then exit 0 with nothing logged | exit 1 twice (as on stock) |
| G and the regression cases | (run G, 17 Dec) | one warning, the others moved; same default, refused change, paused qube and failing direct change as before |

H2 is the trade-off for ben. When a failure hits every qube, the revision disconnects every follower and saves a consistent default. The posted package keeps them on the old net qube while netvm and qubes.xml disagree. It's in the notes of the item and in FOLD-IN.md. Option E (write connected-ips before the detach) isn't implemented.

### Councils

| Council | Rounds | Result |
|---|---|---|
| RESUBMIT-V3-core-admin-1029-qdb-plan | 1 blocking (2 verification points, fixed), 2 clean | GPT 6.3 Astra |
| RESUBMIT-V3-core-admin-1029-qdb-patch | 1 blocking (the retry gap, H2 results), 2 blocking (the retry gap; fixed in v4), 3 clean | GPT 6.3 Astra in rounds 1-2; Gemini 4 Neon in round 3, after GPT 6.3 Astra returned an empty answer |
| RESUBMIT-V3-core-admin-1029-qdb-shape | 1 and 2 on tree e2c47c71: shrink, with one blocking point each time | GPT 6.3 Astra |

For the orchestrator: the shape council stopped at round 2 with one open point. It asks to hold back the move commit until its recovery after a failed detach is settled; the reset paths can't be fixed in this item. A third round on the same tree would meet the same point. Decide (a) or (b). (a) The revision that answers ben keeps the move, which he asked for in r4959664519, and settles the recovery paths with his answer. (b) Split the per-qube catch (commit 1 with the attach and QubesDB cases of test_212) out of #1044. The unit arm above shows that it works on main alone. The item is held either way. If you prefer the QubesDB catch without the one-term retry fix, that tree is eef8d9d6 (branch netvm-detach-v3; patch rounds 1-2 were on it).

### Queued

- RESUBMIT-V3-core-admin-1029-qdb-pr1044 (pr-revision, "priority": "maintainer", HELD by JUDGE-QUEUE/held/RESUBMIT-V3-core-admin-1029-qdb-pr1044.md, which has the text of the orchestrator plus the open shape point). Bundle head bd78aec6, tree e2c47c71. The body_file is the posted body unchanged (sha256 56daa896); it must be regenerated at fold-in (qdb/FOLD-IN.md, steps 0-4). No reply item: nothing goes to #1044 now.
- Proof folder for publishing: proof-for-publish/QubesOS__qubes-core-admin__netvm-detach-qdb-error/ (README.md by Claude Opus 5.5; the host name is replaced with dom0; file names checked against the .gitignore of the tracker).

### Tracker notes (not submitted; qdb/TRACKER-NOTES.md)

1. The move commit of #1044 loses the recovery of main after a failed detach on five paths; v4 fixes one. Table and evidence are in the note.
2. `untrusted_qdb` returns None when qubesd can't connect to the QubesDB of a running qube, and its callers don't check: an AttributeError still stops the loop, on main too (scratch only).

### Overlap with #1042 (lane RESUBMIT-V3-core-admin-3, not changed from here)

#1042 adds `block_in_netvm()` next to the detach in `on_property_pre_set_netvm()`. #1044 moves that detach into `on_property_set_netvm()`, and v4 adds one term to the detach condition there. The first commit touches only qubes/app.py. Whichever of #1042 and #1044 lands second must be rebased, and the block of #1042 must follow the detach.

### Style-check warnings answered

- Commit messages (3, final): 0 failures, 0 warnings.
- Shape (tree e2c47c71): 0 failures. WARN size, 64 changed non-test lines: 46 are the reviewed move commit (net.py), 18 the first commit (the per-qube catch, with the tuple split by black and the local import). WARN test-ratio, 4.3 (82 test lines for 19 non-test lines): one test per behaviour, in the existing fixtures (same default, refusal, per-qube errors with detach, attach and QubesDB cases, retry), under the 120-line limit. Duplication: one-line `(QubesException, libvirtError)` catches, 2 on base and 2 on head; function-local `import qubesdb`, 5 and 6; `detach_network()` call sites, 2 and 2.
- Proof README (`--kind issue`): 0 failures, 3 warnings kept. The models-line WARN: this is the proof page the rule asks for. W11 twice: readers must find the package name and the file names. The fixed-form model record line is split into short sentences.

### Model record (this resume)

Transcript /root/.omo/agent/sessions/--srv-lanes-RESUBMIT-V3-core-admin-1029--/2026-12-18T00-21-23-173Z_01a28686-*.jsonl: every assistant message is claude-opus-5-5 (204 at 01:37 UTC, none of another model). The writer gate picked Opus 5.5 at start because Fable was unavailable (attempt-6/err.log), and no refusal fallback answered.

| Step | Model |
|---|---|
| reading the code and the notes, the scratch tests, the fix, the retry fix, the test cases, the commit messages, the scripts, the builds, reading the runs, PLAN.md, RESPONSES.md, the tracker notes, FOLD-IN.md, the proof README, the queue item, this section | Claude Opus 5.5 |
| plan critique rounds 1-2, patch rounds 1-2, shape rounds 1-2 | GPT 6.3 Astra |
| patch round 3 | Gemini 4 Neon (GPT 6.3 Astra returned an empty answer) |
