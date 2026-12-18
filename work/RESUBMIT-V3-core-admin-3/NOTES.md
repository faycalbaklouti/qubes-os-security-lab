# RESUBMIT-V3-core-admin-3 lane notes

Lane host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lane dir on the lab host: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-3/.
Model: anthropic/claude-opus-5-5 for every step of this lane (PI_MODEL of this session; family.note: the writer gate moved the lane from Fable 5.2 to Opus 5.5 at 2026-12-16T03:38:03Z because Fable access is constrained).

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T03:43:48Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md e20b9509, references/families/core-admin.md 657e667a) 2026-12-16T03:43:48Z
Also read before the first repository read: /srv/lanes/rules/{ISSUE-FIX-RULES,REVIEW-RULES,CLARITY-RULES,PROOF-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, RESUBMIT-ATTRIB/DEEP-ATTRIB.md and attribution.json (entries for #997, #999, #1006, #1014; #1042 is newer than the file), council.py, prose_writer.py and WRITER-CARD.md, and the sibling lane RESUBMIT-V3-core-admin (its NOTES.md, item and push.md for #1015, its ci-run.sh) as a format reference.

## State read

GitHub snapshot taken 2026-12-16T03:03:15Z (INDEX.json), fork heads read again with git ls-remote at 03:47Z.

| PR | head branch | head | parent | commits | person's review or comment after our last post |
|---|---|---|---|---|---|
| #999 | fix/firewall-expire-reload | 31f22512 | 54618967 | 1 | none: marmarek's review of 11 Dec 19:15Z (changes requested) and 19:37Z were answered on 11 Dec and again on 15 Dec 13:26Z, where we asked him a design question; nothing from him since (his 11 Dec 18:49Z comment is "PipelineRetry") |
| #1042 | fix/firewall-drop-on-disconnect | 167f7fd1 | fb2b66d8 | 1 | none (codecov bot only) |
| #997 | fix/security-hardening | 6a5c0d0a | see PR-997 | 1 | none (codecov bot only) |
| #1006 | qmemman-surplus-rate-limit | 8b194aea | see PR-1006 | 2 | ben-grande 10 Dec 18:46Z, answered by us 10 Dec 18:52Z; nothing since |
| #1014 | fix/dispvm-sync-audiovm-guivm-tags | 2e89e6fd | see PR-1014 | 1 | none (codecov bot only) |

Upstream main fb2b66d8, release4.3 d092db8b (git fetch at 03:47Z).

## The four PRs that are queued

All four kept or reused code written by Claude models (checked in the earlier lanes' transcripts on aws2, see each DECISION.md) and got their tests into separate commits. Shape rounds (one critic each, GPT 6.3 Astra) said ship on the final trees; prose rounds (cut-only, GPT 6.3 Astra) were clean. The PR bodies were written by prose_writer.py in a clean context; its writer gate picked Claude Fable 5.1 every time (MODEL.txt), so the text model is Claude Fable 5.1, with cuts by GPT 6.3 Astra and the disclosure sentence by Claude Opus 5.5.

| PR | queue item | kind | tree | commits | diff against the base, before / after |
|---|---|---|---|---|---|
| #999 | RESUBMIT-V3-core-admin-3-PR-999 | pr-revision | 66e8a93b (= 31f22512) | d888a220 tests, eb0875cb fix, 645f3835 tests | +111 -14 / +111 -14 |
| #1042 | RESUBMIT-V3-core-admin-3-PR-1042 | pr-revision | 4477a14e (= 167f7fd1) | d70f1eb0 fix, b2fcac11 tests | +153 -5 / +153 -5 |
| #1014 | RESUBMIT-V3-core-admin-3-PR-1014 | pr-revision | 6481b6cf (= held rework cd7808ed) | 01382c70 fix, 083173d3 tests | +63 -1 / +46 -1 |
| #997 | RESUBMIT-V3-core-admin-3-PR-997 | pr-revision | 0a3e698a (= held rework e3e4525e) | e3e4525e | +7 / +4 |

No diff grew.

### Duplication counts (C3.7), base / head

- #999: `for rule in self.rules` in `qubes/firewall.py` 1 / 2 (the `min()` in the new helper: `load()` and `clone()` don't go through `save()`'s loop); removed-qube check 0 / 1 (disposables now get timers and are usually removed before their rule expires); `except Exception` 0 / 1 (a damaged `firewall.xml` raises five exception types, and qubesd must still start); `domain-load` handlers in `qubes/vm/mix/net.py` 1 / 2 (the existing one checks for netvm loops and returns early without a net qube). Timer armed (`call_later(`) 1 / 1, earliest expiry computed 1 / 1, `firewall-changed` fired 1 / 1.
- #1042: QubesDB writes for a qube's rules 1 / 1 (`reload_firewall_for_vm()`, now with a drop-all mode); `if newvalue != self.netvm:` 0 / 2: one in the early-return branch for a paused qube, one after `detach_network()`, which can still raise; merging them would rewrite `on_property_pre_set_netvm()`.
- #1014: `clone-properties` handlers 0 / 2, one per extension, each calling the function of its own extension that already sets the tag; the tag logic stays in one place per extension.
- #997: default deny lines for `qubes.Connect*` 1 / 2, one per service, as the file has one block per service.

### style-check WARNs, one sentence each

- #999 commit-msg `prefix`: kept; 11 subjects in the history of `qubes/firewall.py` start with `firewall:`, 8 of them by marmarek.
- #999 shape `size` (44 changed non-test lines): the fix needs three call sites, one helper (four of its lines are main's scheduling code moved), the callback change and the `domain-load` handler with its error path; calling `save()` from `load()` and `clone()` instead doesn't work, because a new disposable has no directory yet and every qubesd start would rewrite the files.
- #999 shape `old-tests` (2 lines removed): both are in `test_006_auto_expire_rules`, which never ran its timer on main and compared a list with itself.
- #1042 shape `size` (46 changed non-test lines): `block_in_netvm()` with its docstring and error path, the drop-all mode of `reload_firewall_for_vm()` with the check for a running qube that shares the address (manually set IPs, QubesOS/qubes-issues#11365), and three call sites; a version without the shared-address check would cut a running qube's rules.
- #1014 body `lead` (the first sentence names the `guivm-<name>` tag): the security grounds must say what the attacker controls, and that is defined by the tag, the term the maintainers use.
- #997 body `T1 framing_opener`: the condition (the service of #703 installed) is why the problem exists at all; leading with it keeps a reader from taking it for a bug in shipped Qubes OS, and the cut round kept it.
- #1014 proof README `W11` and `S6` on two lines of the file list, whose names are the content.
- #997 proof README `lead`: a proof page names its PR first.

### CI note

The first whole-suite runs of #1042 ran three containers side by side and hit the host's inotify instance limit (`EMFILE`, max_user_instances 1024 shared by every lane's processes), which made 16 to 18 storage tests fail differently in each run. They were repeated one at a time (base, fix, tests): 50 failing IDs each, identical to main's, no `EMFILE`. Only the serial runs are in the proof folder.

### Kind of #1014

Changed from `[bug:mid]` to `[sec:low]` on the live result of 14 Dec (DECISION.md of #1014); GPT 6.3 Astra, asked in plan round 2, chose the same. Follow-up for the orchestrator: QubesOS/qubes-issues#11371 (ours) still says `[bug:mid]`; its title and Brief summary need the same change (D4.9).

### Merge order

#999 and #1042 both add a test after `test_180_shutdown` in `qubes/tests/vm/mix/net.py`, so whichever is merged second needs a rebase (`git merge-tree` conflict); each merges into main fb2b66d8 cleanly on its own.

## #1006 implementation (resume, 16 Dec from 06:20Z)

skills loaded: qubes-code-quality, qubes-submission-council (read again after the resume) $(date -u +%FT%TZ)
guide read: qubes-core-admin (references/repos/qubes-core-admin.md) $(date -u +%FT%TZ)
Model: Claude Opus 5.5 (this session).

Owner note (C1.2): Owner: SystemState.do_balance() and is_balance_req_significant() own the balance decision; DomainState holds the per-domain snapshots; qmemmand's GLOBAL_LOCK owns when balances run. Reused: algo.mem_info() (now passed to algo.balance()), the existing significance loop, construct_dominfo(), the avail-mem file writer. Siblings: do_balloon()/do_balloon_dom() unchanged. Places changed: algo.balance(), DomainState, SystemState (significance, do_balance, has_unknown_domains, update_avail_mem_file), qmemmand (worker thread, two notifies, thread start).
Duplication counts (C3.7), main / held tree: mem_info() calls in do_balance 1 / 2 (before the balance and after the targets change, as main computes it once after; balance() no longer computes its own), loops over memset_reqs in is_balance_req_significant 1 / 1, deferred-balance schedulers 0 / 1, bare excepts in qmemmand.py 4 / 5 (the worker, the file's pattern).
Shortstat (C3.8/C6.4) against main: rebase 1f3fc017 +1292 -21 (266 non-test lines); patch round 1 tree 009dba5b +255 -16; round 2 tree 892a74ac +301 -19; round 3 tree 462a9d0c +308 -21 (144 non-test); held tree 9a8323dc +279 -21 (127 non-test). Growth in rounds 1-2 came from tests the critics asked for (worker, pressure, raised-max cases); the held tree is the smallest since round 1 outside tests.
style-check: commit-msg 0 failures, 0 warnings on all three; shape 0 failures; WARN size (127 changed non-test lines: the significance rule, the worker thread and its notifies, and passing mem_info() need them; a 1-5 line fix can't rate-limit without a place that runs the postponed balance); WARN same-stmt (the worker's bare except follows the four in qmemmand.py); WARN old-tests (test_250's call and comment follow the changed balance() signature).
HELD.md is an internal record (style-check --kind issue lists model and host names, which are fine in lane notes); nothing for #1006 goes to proof-for-publish.
Context compaction: none in this session before the last edit.
Cleanup: perf2bm throwaway qubes e2e-rv3ca3-1006-* removed 07:17Z (0 left), stock packages, rpm -V as before, LOCK free; aws2 test containers ran with --rm; worktrees wt1006b and wtfix stay in this lane's scratch clone.



## #1006 patch round r2 (16 Dec, 09:04-09:30Z): held

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T09:04:43Z (after the resume; no compaction before the last edit)
guide read: qubes-core-admin (references/repos/qubes-core-admin.md) 2026-12-16T09:04:43Z
Model: Claude Opus 5.5 for every step; critic GPT 6.3 Astra.

Done as the orchestrator asked at 07:44Z: the worker test has a bounded clock and fails in 0.29 s with the due-time clear removed; the bare except is kept with its reason; the changed-maximum-under-pressure behaviour was measured on the TC_10 fixture. Tree cc4fcced (6f2210d7, df4598b0, 209fa47d), CI for the changed commit is the same as main's, style-check has 0 failures.
Patch round r2 (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-r2-patch/round-1) blocks on two accepted points: balanced_max is recorded after the donor-wait loop, whose refresh_mem_actual() can change mem_max; and no test reaches the worker's timed wait. Held as decided; no shape round, bare-metal run, body, tracker note or queue item. Record: PR-1006/r2/HELD-r2.md, answers in the round's RESPONSES.md. Cleanup: no qube or dom0 change; scratch worktree and refs removed.


## #1006 patch round r2, round 2 (16 Dec, 10:02-10:45Z): held

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T10:03Z (resume; no compaction before the last edit)
guide read: qubes-core-admin (references/repos/qubes-core-admin.md) 2026-12-16T10:03Z
Model: Claude Opus 5.5 for every step; critic GPT 6.3 Astra.
Owner note (C1.2): unchanged; the mem_max copy sits in do_balance()'s existing prev_mem_actual loop.
Duplication counts (C3.7), main / head: loops over dom_dict before the donor wait 1 / 1 (extended, not added); broad excepts in qmemmand.py 0 / 1 (the worker; mem_set() in systemstate.py uses the same form); bare excepts in qmemmand.py 4 / 4.
C3.8 triage of round 1: both blocking points (b), reproduced by the critic, each with a test that fails without the fix; shortstat cc4fcced +285 -21 -> c53cff10 +295 -21.
style-check: commit-msg 0/0 on both commits; shape 0 failures, WARN size (131 non-test lines, the reasons of the earlier passes plus the mem_max copy), WARN old-tests (test_250's call follows balance()'s signature).
Held: patch round 2 blocks on two new points; record PR-1006/r2b/HELD-r2b.md, answers in the round's RESPONSES.md.


## #1006 last try (16 Dec, 10:45-11:25Z): withdrawn

skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality (style-check) 2026-12-16T10:46:33Z (resume; no compaction before the last edit)
guide read: qubes-core-admin (references/repos/qubes-core-admin.md) 2026-12-16T10:46:33Z
Model: Claude Opus 5.5 for every step; critic GPT 6.3 Astra.
Owner note (C1.2): unchanged; the timeout target now goes through do_balance()'s existing mem_set() and recording lines instead of a second mem_set() call.
Duplication counts (C3.7), round 2 input / this tree: mem_set() calls in do_balance() 2 / 1; places that record balanced_used/balanced_max 1 / 1.
C3.8 triage of r2-patch round 2: both blocking points (a) fixed in the owner, each with a test that fails without it; shortstat c53cff10 +295 -21 -> 8bfe8b2b +368 -25 (4 non-test lines changed, the rest the two tests round 2 asked for).
r2-patch round 3 blocked on a new case (reproduced, PR-1006/r2c/repro-round3.txt); per the 10:43Z decision: no revision, withdraw queued.
style-check: commit-msg 0/0 on both commits; shape 0 failures (WARN size 140, WARN old-tests; nothing ships); withdraw comment --kind comment 0/0; public README --kind issue 0/0.


## #1006 withdraw comment, hold fix (16 Dec, 11:48-11:53Z)

Model: Claude Opus 5.5 (this lane). The pre-judge held the withdraw comment because "I split the commits as you asked but haven't pushed the rework." was false. The split (6873d571 tests, 8b194aea change) is on the PR and was announced to ben-grande on 10 Dec 18:52:40Z, as the GitHub snapshot of 11:37:48Z shows. FACTS-comment.md is corrected (old copy FACTS-comment.r1-held.md). prose_writer.py --kind reply rewrote the comment (model=claude-opus-5-5), and council reply round 2 (GPT 6.3 Astra, cut and reader) is clean with all 7 cuts taken; RESPONSES.md is in COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-withdraw/round-2. style-check --kind comment: 0 failures, 0 warnings. The item RESUBMIT-V3-core-admin-3-PR-1006-withdraw was updated in place; the live re-read of #1006 is still for the judge. No plan round: the orchestrator's 11:38Z decision asked only for the rewrite from a corrected fact sheet and round 2 of the reply round, and the plan (option A) is unchanged.


## 17 Dec 2026: QubesOS/qubes-core-admin#1042 revision (resume for the move PR)

Claude Opus 5.5 (this lane), from the orchestrator's decision of 17 Dec 20:06Z. skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication (rules in context, 2026-12-17T22:14Z record).

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1042 | rewrite: write moved to property-set:netvm, addresses saved in the pre-event | 370d5942 fix, fe27dd89 tests (tree c99659fd) | +153 -5 -> +200 -5 | unit: 16 passed; main, PR head and naive move 2 failed each. CI per commit: main's 50 failing IDs, pylint/mypy/black pass. Live on bare-metal 4.3.2 with KSM off: stock 247-415 blocked packets per case (both stock runs), fix 0, L1 limit leaks with both; regression 35/35 per package | proof-for-publish/QubesOS__qubes-core-admin__1042-set-netvm | items/RESUBMIT-V3-core-admin-3-PR-1042.json (pr-revision, after the move PR; done/ record from 16 Dec must be moved by the orchestrator) |

Decision: ben asked on #1029 that pre-event handlers avoid writes. A naive move loses the old addresses: they follow the netvm, so IPv6 and removed-netvm cases kept accept rules (unit fixture). The design saves the addresses in pre-set and writes in set (plan option B, chosen by the plan council). Councils, all with critic GPT 6.3 Astra: plan 3 rounds (clean at 3), patch 3 rounds (round 1 found a hang when a saved netvm loop is repaired on load, round 2 a netvm change during the stopping window, both fixed with tests; clean at 3), shape 3 rounds (two shrink rounds, all removed: the literal drop policy, a test mock, the eager lookups; ship at 3 on c99659fd), prose 1 round (clean; one clause restored, stock range corrected to both runs).

WARNs answered: shape size 63 non-test lines (the snapshot and its comment, the address parameter, the shared-address check, the error path, three call sites, docstrings); body W12 is the cutter's wording and S6 the fixed disclosure; proof README 6 WARNs on file and counter names a proof page needs.

Untested: Debian net qube (no Debian template on the host), qubes-mirage-firewall, the combined tree with the move PR (rebase of whichever lands second).

Lab: perf3bm LOCK taken by 52-all-fix.sh, SWAP.log START 21:06:56Z and END 22:07:53Z, rpm -V clean, 0 throwaway qubes left, boot_id 7824a2b8 in every log. aws2 CI containers ran with --rm and their scratch copies were removed.

Models for each step (this lane, from its transcript): code, tests, commit messages, plan, FACTS, proof README, push.md and item by Claude Opus 5.5. The body by Claude Opus 5.5 through prose_writer.py, cut and reader-tested by GPT 6.3 Astra. Every council round by GPT 6.3 Astra. Earlier steps as in the item's models field (lane EXP-11352-F2-FABLE and this lane's 16 Dec work).


## 17-18 Dec 2026: #1042 and the #1044 rule (resume of 17 Dec 22:55 UTC)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T22:58Z. guide read: qubes-core-admin 2026-12-17T22:58Z (references/repos/qubes-core-admin.md).
Owner note (C1.2): owner `NetVMMixin.block_in_netvm()`, the one helper both the shutdown and the netvm-change paths use. Reused idiom: `on_domain_started_net()`'s per-qube `(QubesException, libvirtError)` catch with a warning. Siblings: `on_domain_shutdown_net()` ignores the same errors. Places changed: `block_in_netvm()` (except tuple, docstring), `qubes/tests/app.py` (test_213, import), `qubes/tests/vm/mix/net.py` (compaction only).
C3.7 counts: `libvirt.libvirtError` in net.py 2 on base, 3 on head, the new one being the tuple in block_in_netvm. `except (qubes.exc.QubesException, libvirt.libvirtError)` stays 2 on both.
C3.8 triage of plan rounds 1-3 (GPT 6.3 Astra): see COUNCIL/RESUBMIT-V3-core-admin-3-PR-1042-rule1044-plan/round-*/RESPONSES.md. Round 3 point 1 is open, (d) proposed, held. `git diff --shortstat fb2b66d8`: before 2 files, +200 -5 (c99659fd), after 3 files, +227 -5 (3d32d322).
WARNs: shape size 64 (the earlier revision's 63 plus the except line; reason as before). Shape test-ratio 120 test code lines for 36 non-test: test_213 is the default_netvm loop test the orchestrator and plan rounds 1-2 asked for, and our own tests were compacted to stay at the 120 limit. Commit-msg INFO W7 "This" (line 6) refers to the previous sentence's case, as reviewed before.
Hold: HELD-r1044.md in PR-1042/r1044/ on the lab host.

- 2026-12-18T00:22:30Z skills loaded: qubes-code-quality, qubes-submission-council, qubes-description-quality, clear-human-communication (resume for #1042 rev-c after plan round 3 was settled). guide read: qubes-core-admin 2026-12-18T00:22:30Z. Writer: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; Fable unavailable per the writer gate).


## 18 Dec 2026: #1042 after plan round 3 was settled (resume of 18 Dec 00:20 UTC)

Written by Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; Fable unavailable per the writer gate).

Plan round 3's RESPONSES.md now carries the orchestrator's C3.8 (d) reasoning with the code path (net.py of tree 2490b1f2: the probe at 656-662, main's lookup at 691, main's early return at 676; libvirt_domain 1185-1193, is_running 3077, the wrappers app.py:63-150, the setter qubes/__init__.py:230-283, fire_event qubes/events.py:245-275).

Patch council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-patch (GPT 6.3 Astra):
- Round 1 on tree 2490b1f2 (rev-d): blocked. Loading a saved netvm loop while the old net qube runs read `ip6` through the loop (test_148 ran offline). Triage (a): the snapshot also requires `self.netvm not in self.app.domains.get_vms_connected_to(self)`, the load check's predicate. test_148 moved into test_147's patched block. Non-blocking taken: the shared-address check compares only the matching family; commit wording. Not taken: "net qube" in the subjects (20 netvm subjects to 0 in net.py's history).
- Round 2 on tree 63f1a955 (rev-e): blocked. A disposable with dispid 0 has no IPv4 address (`get_new_unused_dispid()` draws 0-9999, `vmid_to_ipv4()` rejects 0), so the new address reads raised `ValueError`. Reproduced in the arm with round 2's fix. Triage (a): module-level `_address(vm, addr_family)` returns None for an address that can't be computed. Main's own reads of that address (reload_connected_ips) are (c), a tracker note.
- Round 3 on tree 6412cf53 (rev-f): clean. Non-blocking taken: test_181's shared-address sub-test covers both families (another running qube shares only the IPv4 address; a `continue` -> `return` mutation fails it, the IPv6 accept rule stays), and the fix commit's sentence "Skip addresses qubesd can't compute. A disposable with dispid 0 has no IPv4 address." The fix commit's tree is unchanged (dc6f3d44).

Shape council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-shape round 1 (GPT 6.3 Astra) on tree cf760e768b256e5bb14eeb5b5e765e9f974e42ba (branch rev-g-1042: fix a864a366, tests 9bcf46d5): ship, nothing to remove. Its remark on the ordinary reload's ordering is answered in RESPONSES.md (main removes the IPv4 entries before loading the firewall; now a load failure leaves them as they were).

CI per commit (rcca-f41 container): the fix's tree dc6f3d44 (run as 0a640718) 1072 passed, the tests 9bcf46d5 1075 passed, each with main's 50 container-only failing IDs; pylint 10.00/10, mypy and black clean.

Owner note (C1.2) for `_address()`: the owner of a qube's address is the `ip`/`ip6` property with `_default_ip()`/`_default_ip6()`. The helper sits next to them and is used only by this PR's three new reads (the shared-address check, the snapshot, the shutdown call). Siblings: main's `reload_connected_ips()` and the normal reload path read the address directly and stay as they are.

C3.7 counts in qubes/vm/mix/net.py, base fb2b66d8 -> head: `vm.ip6 if addr_family == 6 else vm.ip` 1 -> 1 (main's loop line moved into `_address()`); `get_vms_connected_to(` 2 -> 3 (only the snapshot reads addresses before a loop is broken); `libvirt.libvirtError` 2 -> 3 (block_in_netvm's except tuple); `except ValueError` 0 -> 1 (`_address()`).

`git diff --shortstat fb2b66d8`: 3d32d322 (plan rounds) 3 files, +227 -5; 2490b1f2 (rev-d) +228 -5; 63f1a955 (rev-e) +230 -5; 6412cf53 (rev-f) +251 -5; cf760e76 (rev-g, ships) +253 -5. Each growth answers a reproduced failure (C3.8 (a)), not size or duplication.

style-check on rev-g: commit messages 0 failures, 0 warnings; shape 0 failures, WARN size 77 (reason in the shape context: snapshot, loop condition, address helper, writer parameter, shared-address check, error path, three call sites, docstrings), test ratio INFO 130/44.

Live run (perf3bm, bare-metal Qubes OS 4.3.2, dom0 without KSM, boot_id 7824a2b8): job 1 (run.sh) 02:05-02:31Z, N1, N2, F1 (libvirt stopped) and L1 on stock, the previous version 4.3.53-2.setb, this version 4.3.53-2.r1044g (v4.3.53 + a864a366, sha256 030c2a5a...) and stock again; job 2 (run-f1v.sh) 02:35-02:51Z, F1v on stock, previous and this version. Both held /root/e2e/LOCK and logged START and END in SWAP.log, ended with the stock package and `rpm -V` the same as before, unset default_netvm, default-dvm's netvm back to the default (it was pinned to its value, none, during the runs), no e2e-rv3d-* qube left. The libvirt units were active again after each F1.
- F1 failed on every package in qubesd's own pre-set check, because 4.3.53's is_running() doesn't cache (main's bec21370 does). So the plan's F1 couldn't separate the packages on 4.3. F1v removed the sharing qube's libvirt domain outside qubesd (virsh undefine, then destroy): 4.3.53 then reports it Halted, but is_running() raises "Domain not found" while libvirt answers for every other qube. Stock completed with no drop rules. The previous version stopped at qube1 (traceback through reload_firewall_for_vm into is_running), and the change wasn't saved by it. This version logged "Cannot block traffic in netvm: Domain not found ..." on qube1, blocked qube2 and saved the change.
- busy() treated dom0's "admin.vm.device.webcam.Attached" warnings for my own new test qubes as another lane's activity (its regex extracts vm.device.webcam). That only delayed each step by about 3 minutes.
- My first ssh start of run.sh put the background command inside an && list, so a remote subshell held the ssh session until run.sh ended. run.sh itself ran under setsid and nohup and wasn't affected.

Prose (council RESUBMIT-V3-core-admin-3-PR-1042-rule1044-prose, GPT 6.3 Astra): round 1 (restarted once within seconds after style-check failed the body on "with KSM off"; the aborted folder is kept on aws2) and round 2 were clean, but round 2 misstated the #1044 tie-in and left an 11-sentence testing fold. FACTS.md then got five one-sentence testing facts, prose_writer.py wrote the body again, and round 3 was clean. Its cut text is body.md, unchanged. style-check on body.md: 0 failures, WARN W12 (cutter's wording), WARN S6 (disclosure).

Proof README (proof-for-publish/QubesOS__qubes-core-admin__1042-rule1044/README.md): style-check --kind issue 0 failures, 0 warnings. The folder includes the unpublished 17 Dec proof as previous-version-20261217/. Every file passed git check-ignore, and lab host names were replaced as in the 17 Dec proof.
