# EXP-11352-F2-FABLE: summary

A net qube keeps the firewall rules that qubesd published for a qube's address after that qube stops, moves to another net qube or is removed. Those rules then filter the next qube that connects with the address until qubes-firewall has loaded its own, and on stock Qubes OS 4.3.2 packets to blocked destinations passed for 2.2 to 5.8 seconds when a `dsthost=` lookup was slow. The fix is one commit in qubes-core-admin: qubesd publishes drop-all rules for the address when the qube shuts down or changes its net qube. It is tested end to end on bare metal (stock, patched, stock again), and the PR text and the issue comment went through the council until clean. Nothing was posted, pushed or published.

## For the judge

| Item | Queue file | Target | What |
|---|---|---|---|
| Pull request | `JUDGE-QUEUE/items/EXP-11352-F2-FABLE-pr.json` | QubesOS/qubes-core-admin, base `main` fb2b66d8 | "Block a qube's address in the netvm it leaves [sec:low]": one commit 2df43bbae7eb046bf3696da13fc6ca56e77db26a, tree 4477a14e58ac02753aea19fa88c1c6c8ccb3b155, branch `fix/firewall-drop-on-disconnect`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` |
| Comment | `JUDGE-QUEUE/items/EXP-11352-F2-FABLE-6733-comment.json` | QubesOS/qubes-issues#6733 (closed by the EOL bot, not planned) | "Affects 4.3." and the reproduction, posted after the PR with `PR_NUMBER` filled in |
| Proof folder | (published first) | tracker `proofs/QubesOS__qubes-core-admin__stale-firewall-rules/` | README, traces of the three arms, scripts, unit and CI logs, the patch and the merge checks; lab names scrubbed |

Order: (1) publish the proof folder with `publish_and_push.py`; (2) replace the 41 `TRACKER_SHA` in `pr.md` with the tracker commit that holds it; (3) open the PR, signing the commit without changing the tree; (4) post the comment with the PR number. All files are in `/srv/qubes-lab/runs/completion-20261212/EXP-11352-F2-FABLE/` on the lab host; the council records are in `.../COUNCIL/EXP-11352-F2-FABLE{,-pr,-6733}`.

Not queued: `issue.md`, the new-issue text the brief asked for. It stays in the lane folder as a fallback only; it has no council record and no title file, and it would need both, and a shorter pointer form (D3.1), before any use.

## Why a comment on #6733 and not a new issue

QubesOS/qubes-issues#6733 ("Firewall rules are not cleaned up", 3hhh, 2021-06-24) reports exactly this state and both races (address reuse, moving away and back with changed rules). A member answered "worth checking the scope for a race, but I don't think it can happen"; the EOL bot closed it as not planned on 2023-08-05 and asked for a brief comment such as "Affects 4.1" to reopen it. The Qubes issue-tracking page asks for a comment on an existing report, even a closed one, instead of a new issue, and the user's standing rule forbids duplicate submissions of any kind, closed items included ("mustnt do duplicate submissions in general", 14 Dec). Every code council critic who chose (rounds 1-6, 8, 10, 12, 14) picked this option ("B with 2"). The PR carries the explanation and the `[sec:low]` tag; the comment answers the race question with the measured result and points to the PR. No @ben-grande mention: it isn't a new issue, it isn't about disposables or deferred templates, and he wrote 6 of the last 20 commits to `qubes/vm/mix/net.py`, not most.

## The fix and why it is in qubes-core-admin only

The brief asked to weigh both parts of the cause: chains left behind on detach, shutdown or removal, and `apply_rules_family()` resolving `dsthost=` before it replaces an existing chain. The stale rules are published state: qubesd writes `/qubes-firewall/<ip>/` into the net qube's QubesDB and never takes it back, and qubes-firewall applies every entry again at each reload and at service start, so an agent-only change (emptying the chain before the lookup, or in `vif-route-qubes` when the interface goes away) is undone by the next reload, misses the busy-worker case, and would make every qube with a hostname rule lose new connections for the lookup time at each reload (PLAN.md, options A and E). qubesd is the only writer and the only place that knows when a qube stops or leaves. Removing the entries would make released agents report a parse error (`firewall.py` L122-L123), so qubesd writes `{"policy": "drop"}`, the set it already writes for an empty rule list. No dom0-agent coordination and no agent change is needed.

`qubes/vm/mix/net.py`: `reload_firewall_for_vm(vm, attached=True)` writes the drop-all set with `attached=False`, skipping an address that another running qube behind that net qube has (two qubes with one manually set IP); `block_in_netvm()` holds the one error policy (no net qube or no QubesDB connection: nothing; `qubesdb.Error`: a warning, the caller goes on); three callers: `on_domain_shutdown_net`, `on_property_pre_set_netvm` for a paused qube, and after a successful `detach_network()` unless a deferred change is applied. Tests: `test_147_netvm_change_firewall` and `test_181_shutdown_firewall` in `qubes/tests/vm/mix/net.py`. `git diff --stat`: 2 files changed, 153 insertions(+), 5 deletions(-).

What it does not close: a qube that leaves and comes back while qubes-firewall is busy the whole time (case L1) still meets its old chain; the commit message and the PR say so, and TRACKER-NOTES.md note 1 describes the agent-side change that would close it on top of this one.

## Proof (end to end, bare metal)

One bare-metal Qubes OS 4.3.2 host, KSM off in dom0 (`/sys/kernel/mm/ksm/run` 0), Xen 4.19.6, kernel 6.18.64-1; host lock taken 14:31:35Z, job end 15:34:12Z on 15 Dec. Arms: stock `qubes-core-dom0-4.3.53-1.fc41` (signed), the same version rebuilt from tag v4.3.53 plus the commit, stock again (`rpm -K` OK, `rpm -V` clean). Net qubes on `qubes-core-agent-networking` 4.3.48-1.fc44 (Debian 13 net qube: 4.3.47-1+deb13u1), the released agent. The tested `net.py` (sha256 e2c678b9...) is v4.3.53 plus exactly this commit's `net.py` change (checked 22:05 UTC); `main` differs from v4.3.53 in that file only by unrelated upstream lines, and the unit and lint runs used `main` plus the commit.

| Case | Stock | With the fix | Stock again |
|---|---|---|---|
| F2-1 control (net qube never saw the address) | 0 | 0 | 0 |
| F2-2 tightened behind another net qube, moved back | 262 in 2.42 s | 0 | 262 in 2.42 s |
| F2-3 same with address rules, worker busy with another qube's lookup | 286 in 2.65 s | 0 | 297 in 2.75 s |
| F2-4 tightened while halted, then started | 428 in 3.99 s | 0 | 435 in 4.04 s |
| F2-5 qube removed, new qube gets its address | 242 in 2.24 s | 0 | 235 in 2.18 s |
| L1 leave and return while the worker stays busy (not fixed) | 246 in 2.28 s | 242 in 2.24 s | 244 in 2.26 s |
| V1 IPv6 on both net qubes | 848 in 5.78 s | 0 | not run |
| V2 IPv6 on the first net qube only | 361 in 2.73 s | 0 | not run |
| D1 Debian 13 net qube | 264 in 2.44 s | 0 | not run |

Counts are blocked packets (to 198.51.100.77, 198.51.100.78, TCP SYN, and 2001:db8::77 where IPv6 is on) that reached the upstream qube. With a lookup of about 0.1 s (FAST-1 to FAST-5) no blocked packet passed on either package. Regression lists passed on both packages (restarts, rule changes, netvm to another, none, default and while paused, net qube restart, clients and disposables stopped during the net qube's shutdown, shared manual address in turn and overlapping, `net.fake-ip`, an HVM, a `qubes-firewall` restart); S01 logs the same unhandled qubesd exception on both packages (TRACKER-NOTES.md note 8). Unit: the two new tests fail on `main` and with the fix reverted, pass with it; 11 one-change mutants each fail at least one; the CI-equivalent pytest, pylint, mypy and black ran in a Fedora 41 container (pylint, mypy, black exit 0; the whole suite has the same 50 failures or errors on `main` as on the branch). Not run: qubes-mirage-firewall (source read: no rules means drop).

## Council record

| Item | Rounds | Last rounds |
|---|---|---|
| Plan and code (`EXP-11352-F2-FABLE`) | 16 (plan 1-2, patch 3-6, 8, 10, 12, 14, 16, shape 7, 9, 11, 13, 15; 5-7 interrupted) | patch 16 clean (3 valid, 0 blocking, the commit message as committed); shape 15 clean (3 valid, all "ship") on tree 4477a14e58ac02753aea19fa88c1c6c8ccb3b155, unchanged since |
| PR text (`EXP-11352-F2-FABLE-pr`) | 9 (1 incomplete; 2, 3 and 6 blocking; 4, 7, 8 and 9 clean; 5 interrupted) | 9 clean (3 valid, all "ready", no points); `texts/pr.md` and `pr-title.txt` are the bytes round 9 judged |
| Comment (`EXP-11352-F2-FABLE-6733`) | 9 | 9 clean (3 valid, all "ready"); 8 clean (2 valid, Carbon timed out) |

Every round has PROMPT.md, the critiques, SUMMARY.md and RESPONSES.md (the interrupted code rounds 5-7 have INTERRUPTED.md). A critique that timed out or failed is counted as no review. Authors: `anthropic/claude-fable-5-2` for code rounds 1-2, `anthropic/claude-opus-5-5` for every later round.

## Style checks (D6)

| Text | Result | Warnings and answers |
|---|---|---|
| `pr.md` (`--kind pr-body --sec`) | 0 failures, 1 warning | S6 on the `Models used:` line: the disclosure rule needs every model of every step, so it stays one sentence |
| commit message (`--kind commit-msg`) | 0 failures, 0 warnings | |
| branch (`--kind shape --base fb2b66d8`) | 0 failures, 1 warning | size, 46 changed non-test lines (C3.1): one new method holds the single error policy for three callers; one keyword with its docstring; the shared-address guard is required (a second qube with the same manually set IP lost its network without it, code round 1); the drop reuses the existing loop and its rm, write, trigger sequence; three one-statement callers. Shape rounds 13 and 15 (removal only) found nothing to remove |
| `comment-6733.md` (`--kind comment`) | 0 failures, 0 warnings | |
| proof `README.md` (`--kind issue`) | 0 failures, 18 warnings | 15 W11: file, script, package and role names in the sections that tell a reader what to run and where each trace is, which a proof page must name; 2 S11: the parentheses in the list of test qubes and in the capture line, which give each name its role; 1 S6: the `Models used:` line. Render check (`render_md.py --check`): 0 errors, 0 warnings; desktop and phone, light and dark screenshots looked at |
| `issue.md` (fallback, not queued) | 0 failures, 1 warning | S6 on the `Models used:` line |

## Models (from the transcripts, `work/_models.py` over attempts 1-14 and this session)

| When (UTC) | Model | What it wrote |
|---|---|---|
| 14 Dec 19:59-22:07 (attempt 1) | Claude Fable 5.2 | first plan and plan-evidence.md, first patch, most of the test harness (lib.sh, count.py, dnsd.py, probe.py, sniff.py, 00-setup.sh, 10-f2.sh, the regression, IPv6, Debian, swap and cleanup scripts), TRACKER-NOTES.md, build and CI helpers, stock baselines |
| 14 Dec 22:08-23:14 (attempt 1, provider failover) | Claude Opus 5.5 | harness edits (count.py, 10-f2.sh, 12-fast.sh, 22-regress2.sh, 25-ipv6.sh, 30-swap.sh, 50-all.sh), code round 1 responses, a PLAN.md edit, a commit message draft; plan and draft were replaced later |
| 15 Dec 03:04-03:08, 03:08-04:01 (attempt 2) | Fable 5.2, then Opus 5.5 | code that Fable 5.2 replaced in attempt 6; none of it is in the final tree or texts |
| 15 Dec 07:21-08:14 (attempts 3-5) | Fable 5.2 | short runs ending in provider errors |
| 15 Dec 09:30-10:09 (attempt 6) | Fable 5.2 | PLAN.md and the patch written again from `main`: `block_in_netvm()`, `reload_firewall_for_vm(attached=)`, the three callers, `test_147`, `test_181` |
| 15 Dec 10:13 onward (attempts 7-14, this session from 21:07) | Claude Opus 5.5 | the writer the gate chose under the user's rule of 15 Dec (Fable 5.2 constrained; the Fable 5.1 turns in attempts 7-10 all failed, 71 errors, no tool call): the paused-branch comparison, the `block_in_netvm()` docstring, the test fixture and the paused default-netvm sub-test, the commit message, the PR text, the comment, the proof README, this summary |
| critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; Claude Opus 5.5 in code rounds 1-4 (in rounds 3 and 4 the configured Fable 5.2 critic fell back to it) | critiques only; no Gemini model wrote any submitted code or text |

The orchestrator's note asked to redo what Opus wrote after 03:09 UTC. The 03:08-04:01 code is not in the final tree (attempt 6 rewrote the patch from `main`). From 10:13 UTC the user's rule of 15 Dec makes Fable 5.1, else Opus 5.5, the writer while Fable 5.2 is constrained; the writer gate found both Fable models failing at every start since then, including this session's (21:07 UTC, `family.note`), so Opus 5.5 remained the writer and is named in every model line and as `council.py --author`. If Fable 5.2 comes back before posting, the files to hand it are the PR text templates (`texts/pr-visible.tmpl.md`, `texts/pr-testing.tmpl.md`, `work/build_pr3.py`), `texts/comment-6733.md`, `texts/proof-README.md` and the commit message.

## Redone in this session (Opus 5.5, 21:07-22:30 UTC)

- `texts/pr.md` written again from the final run and diff in the two-tier layout of D2.6 (marmarek's request of 15 Dec): visible what and why, the bold Testing and verification fold (new `texts/pr-testing.tmpl.md`), then the trace folds; new security-grounds wording with an outcome-only clause; the range widened to 2.2 to 5.8 s; the documentation link to the type-3 section; fold wording in `work/build_pr3.py` (F2-3 order, the legend, the run location, fold names). PR text rounds 5 (responses; it had been cut off), 6 (blocking), 7, 8 and 9.
- `texts/comment-6733.md`: paragraph 3 names the case its numbers come from and gives lookup times. Comment rounds 7 (responses), 8 and 9.
- Proof `README.md`: code-block languages, the sha256 out of the table, the anchored documentation link, "over" instead of "within", where the scripts must sit, the untested cases as a list; render check 0 errors, 0 warnings.
- `PLAN.md` header and Texts section (who wrote what, the D2.6 layout); `issue.md` (anchored link); `work/queue-facts.json` (#1011 conflicts with its current head and with its planned revision); new `work/finalize_queue.py` and `work/stage_submit2.sh`; `work/build_queue_items2.py`.
- Not changed: the code (tree 4477a14e, commit 2df43bba, as judged in patch round 16 and shape round 15) and the proof traces.

## Duplicate check (fresh, 15 Dec 21:15-21:35 UTC)

GitHub search (anonymous API) across QubesOS/*: firewall items updated since 14:40 UTC, "firewall rules" "not cleaned", `reload_firewall_for_vm`, `block_in_netvm`, "qbs- chain stale", stale netvm firewall rules since 1 Dec, and `involves:faycalbaklouti` firewall since 14:40. No issue or PR by anyone about this finding except #6733 (closed, not planned, 2 comments, unchanged since 2025-01-18). Tracker main 45fe6205 (21:13 UTC): `docs/submissions.md` lists only #11372 for stale firewall rules (preloaded disposables, distinct), no proof folder for this one; `ops/completion-2026-12-12/ACTIONS.md` (checkout 13df56b3, 21:36 UTC): no entry. Judge queue: no item about it. Related and distinct: #11365 and qubes-core-admin#1011 (ours; a merge conflicts with its head a64b06fa in `qubes/vm/mix/net.py` and with its planned revision 1f6843f5 in `qubes/tests/vm/mix/net.py`; whichever is merged second needs a rebase), #11372 and #1015, #11352 (stopping `qubes-firewall.service`), #1036, #999. Our other open PR on the same file, qubes-core-admin#1029 (`[sec:mid]`, head 639dab77), merges cleanly with this commit (`git merge-tree`, exit 0, 22:27 UTC), so the PR text names only #1011. Upstream `main` is still fb2b66d8 (qubes-core-admin) and 573c5c05 (qubes-core-agent-linux), `release4.3` d092db8b, and #6733 is unchanged (checked again at 22:25 UTC).

The Qubes team quoted the data-leaks page's "not intended to be a leak-prevention mechanism" on #11352 today (comment 7734980171); the reporter answered with the type-3 sentence and the team member didn't dispute it. The PR cites only the type-3 section and says the leak is unintentional only when the software isn't malicious; the council judged that framing in PR text rounds 6 to 8 with that exchange as context.

## Hosts and cleanup

Bare-metal host of the runs (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da), checked at 21:10 UTC and again for qubes and folders at 22:04 UTC: no holder of `/root/e2e/LOCK`, no test qubes from this lane, no `/root/e2e/EXP-11352*` or `/root/e2e/run`, stock `qubes-core-dom0-4.3.53-1.fc41` with `rpm -V` clean apart from the pre-existing `/var/run/qubes` mode, KSM 0; SWAP.log ends with this lane's 15:52:20Z note "throwaway qubes ... removed; left on the host: nothing". The second bare-metal host holds nothing from this lane. No VM was started in this session. This session's scratch files on aws2 (`tmp/render-root`, `tmp/m1011`, the render tool's `tmp/node-compile-cache` and seven small helper files, two of them in `/tmp`) are removed; notes from earlier sessions in `tmp/` stay. My cleanup of temporary refs in the lane's clone also deleted `refs/pr/1011` and `refs/pr/1029`, which an earlier session had fetched; both are restored with that session's own command (`git fetch origin pull/1011/head:refs/pr/1011 pull/1029/head:refs/pr/1029`, heads a64b06fa and 639dab77). The clone is back on branch `fix/firewall-drop-on-disconnect` at 2df43bba, tree 4477a14e, with no local changes.

## Caveats

- In the published files the test qubes have role names and the build tag of the test package reads `fix` instead of the internal ones; the README says so. `job.log` and three `events.log` contain the names Qubes gave the test system's disposables (`dispNNNN`), not this workstation's.
- qubes-mirage-firewall not run. Cases where rules can still stay behind and that weren't run are listed in the README and in TRACKER-NOTES.md notes 2 to 5.
- The comment and the PR body carry placeholders (`PR_NUMBER`, `TRACKER_SHA`) that the judge fills; nothing else in them changes.
- TRACKER-NOTES.md: nine observations kept out of the PR (the remaining L1 case with the agent-side fix that would close it, a failed start, a hand-changed address, IPv6 switched off while running, qubesd down at stop, one slow lookup stalling the worker, the `downstream` set at stubdomain unplug, the S01 exception, two items from the verifier lane). None is submitted.

## Where everything is

- Lab host, `/srv/qubes-lab/runs/completion-20261212/EXP-11352-F2-FABLE/`: `pr.md`, `pr-title.txt`, `comment-6733.md`, `fix.bundle` (head 2df43bba on `refs/heads/fix/firewall-drop-on-disconnect`), `fix.patch`, `commit-msg.txt`, `issue.md` (fallback, not queued), `PLAN.md`, `plan-evidence.md`, `NOTES.md`, `TRACKER-NOTES.md`, `proof-for-publish/QubesOS__qubes-core-admin__stale-firewall-rules/` (189 files, 9.3 MB), `proof-raw/`, this file and `STATUS`.
- Lab host, `JUDGE-QUEUE/items/`: `EXP-11352-F2-FABLE-pr.json` and `EXP-11352-F2-FABLE-6733-comment.json` (sha256 of every planned file inside; the comment item depends on the PR item).
- Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-11352-F2-FABLE`, `-pr`, `-6733` on the lab host, and the same under `/srv/lanes/council/` on aws2.
- aws2, `/srv/lanes/EXP-11352-F2-FABLE/`: the lane folder with `texts/`, `work/` (clone, scripts, `queue-facts-final.json`, `council-record.json`), `render-proof-README/` (render screenshots of the proof README) and the transcripts.
