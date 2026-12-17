# ENTRY-L1-WRITER-20261217: [sec:low] issue for the limited GUI domain's local write rights

Result: done. The issue is queued for the judge as `JUDGE-QUEUE/items/ENTRY-L1-WRITER-20261217.json`: a new issue on QubesOS/qubes-issues using the Bug report template. Nothing was posted. The parked item `JUDGE-QUEUE/parked/ENTRY-ADMINAPI-20261217-ver-limited-gui-admin-local-rwx.*` was left untouched.

## Texts

| File (lab host, under runs/completion-20261212/ENTRY-L1-WRITER-20261217/) | sha256 |
|---|---|
| `planned/issue-title.txt`: "Limited sys-gui can assign dom0 PCI devices to qubes it displays [sec:low]" | ce766d0b47a2a2244796cdada2b8a058b791a369a88a36253074ce5eaf766652 |
| `planned/issue-body.md`: the six Bug report headings, one `<PROOF_URL>` placeholder | 68e92c86d18b44f980925c0bbd8a3a7e1d9ebd42c980dd0c026b1d856b513051 |
| `proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/README.md` | 48a277f0f320a41d885ca8f7bd67e7bcaf76da2b8924141658222f8505862a75 |

Brief summary opens with the security grounds. An attacker who controls a limited sys-gui can assign dom0's PCI devices to the qubes it displays and change their settings through the Admin API. "Limited" means the pillar has no `admin-global-permissions` key, the setup marmarek described on #11323. The shipped `rwx` pillar gives full control by design, so the bug affects only users who opted in and then removed the key. The run used the stock packages, and dom0 also accepted the assignment with `ro`.

A second paragraph sets it apart from #11416: the bug appears on a new limited setup, and QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 fixes only the global lines.

The steps are the four that ran, with role names (`test-gui`, `work`). Expected quotes #11323. Actual covers the accepted call, the self-assignment, the property change, the refused calls, and the fact that no device was passed through.

Additional information has:

- the cause, with a permalink to `qvm/template-gui.jinja` lines 55-61;
- the design question "Which local operations should a limited interface qube keep?", with the control run as its trade-off (`admin-local-ro` also refuses `admin.vm.Shutdown`, and the formula appends the lines again); it is not offered as a workaround;
- the `ro` question.

Then come the bold Testing and verification spoiler and two plain folds ("Without the key, then with ro" and "Control: the two lines in admin-local-ro"). Every fenced line is a line of the published logs, with only the qube names replaced.

## Proof folder

`proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/` on the lab host has:

- `README.md`, written by this lane (Claude Opus 5.5);
- the verifier's run under neutral file names, so that no lab host name is in a published file name: `logs/live-run.log`, `logs/after-cleanup.log`, `logs/upstream-heads.log` and `scripts/live-run.sh`;
- this lane's run of the issue's steps as written: `logs/issue-steps.log`, `scripts/issue-steps.sh` and `scripts/step1.sh` to `step4.sh`.

`logs/proof-copy.sha256` in the lane dir lists the source and copy hashes of every copied file; all pairs are identical. The verifier's `logs/duplicate-check.log` is left out. It is an internal record of our own submissions and queue, with internal IDs, and this lane's check is `logs/dup-check.log`.

The README and issue excerpts rename the throwaway qubes. `e2e-admver-gui`, `e2e-admver-work` and `e2e-admver-x` become `test-gui`, `work` and `test-x`, and the second run's `e2e-l1w-*` names map the same way. Both texts say so without spelling the lab names. No file matches the tracker's `.gitignore`, and the evidence check finds 0 missing files.

## The second run (the steps as written)

The steps had been transcribed from the verifier's script and had not run in that form, which D3.5 asks for. After council round 2, I ran the four steps as written on perf2bm (bare metal, Qubes OS 4.3.2, same stock package versions, KSM off), with only the qube names made unique. perf3bm had a non-stock `qubes-core-dom0` test build installed at the time, so it was not used.

The run took 17 Dec 21:36:13-21:36:28Z, under `/root/e2e/LOCK`, with START and END lines in `/root/e2e/SWAP.log`. Every step exited 0. The Assign call answered `0`, and `qubes.xml` and the assigned list show the device with its options. `rpm -V` reports only `.M.......  /var/run/qubes`, the same before and after.

Cleanup: the assignment and both qubes were removed, the include files restored (sha256 identical) and the state, policy and request files deleted. The run dir on perf2bm was removed afterwards. Afterwards no `e2e-l1w` qube was left. The host records (rpm -V and sha256 before and after) are in `logs/second-run/`.

## Duplicate check

`logs/dup-check.log` (17 Dec 20:56Z, extended 21:00Z) covers:

- anonymous GitHub searches on QubesOS/qubes-issues, on the Salt repository and across `org:QubesOS`;
- the open Salt PRs, with #73 and #74 read in full;
- the GitHub snapshot of #11416 and #102 (open, no comments, no reviews);
- tracker `docs/submissions.md` at 34078d13 and advisories 84 and 89;
- the JUDGE-QUEUE items, claimed, done, held and parked dirs.

Nobody has reported or fixed this. The closest items are ours: #11323 (closed, about the backend check under `rwx`), #11416 and Salt #102 (global lines only), and core-admin#1032 (backup-restore tags).

## Council

| Round | Kind | Critic | Result | Answers |
|---|---|---|---|---|
| 1 | plan | GPT 6.3 Astra | blocking: 3 blocking, 9 non-blocking points | `COUNCIL/ENTRY-L1-WRITER-20261217/round-1/RESPONSES.md`; choice recorded in `PLAN.md` |
| 2 | issue: cut and reader on title, body, proof README | GPT 6.3 Astra | clean, 0 open reader points | `round-2/RESPONSES.md`: title 1 cut accepted; body 10 of 12 cuts accepted, 2 rejected (W7/W12 and W10/T7); README 22 cuts accepted |
| 3 | issue: cut and reader on body and README after the second run | GPT 6.3 Astra | clean, 0 open reader points | `round-3/RESPONSES.md`: body 6 of 7 cuts accepted (the rejected one deleted the "what was shown" ground); README 16 of 17 accepted (the rejected one called the cleanup check "independent") |

The final texts are the last round's cut texts, with the rejected cuts kept in the round's input wording and the sentences the reader skimmed deleted, unless they hold a required fact. Each kept or deleted sentence has its reason in RESPONSES.md. The title is round 2's cut text.

## Checks

- `style-check --kind issue --repo QubesOS/qubes-issues --title ...` on the final body (`checks/style-issue.txt`): 0 failures, 1 warning. The warning is S6 on the closing disclosure; I kept it because the disclosure must be one sentence that names every model.
- `style-check --kind issue` on the proof README (`checks/style-proof-readme.txt`): 0 failures, 0 warnings.
- The four step blocks of the body are the step files that ran, byte for byte apart from the three qube names (checked by script).
- Authorship check (`gemini_text_check.py` for this lane): OK for the README, the body and the title. `gemini_overlap.py` against the Gemini lanes (ENTRY-ADMINAPI-20261217-ver, PRIORITY-ENTRY-L1-20261217) finds 0 prose lines in any of the three texts. Three command lines inside the step code fences match the verifier's test script, and those commands then ran as written.
- No code was written for upstream, so no shape check. The test scripts only exercise the finding.

## For the judge

- The issue's Actual says dom0 "saves both options with the assignment in `qubes.xml`". The `grep -C 1` excerpts show the device line and its first option line (`permissive`), and qubesd's assigned list right after shows both options. Neither log prints the second option's `qubes.xml` line.
- The proof page's council row says "a cut pass and a reader test on the issue title and text". Two text rounds ran, and the second also covered the page. I left it as reviewed, because it understates rather than overstates.
- Before posting: publish the proof folder, then replace the one `<PROOF_URL>` with the README permalink.

## Models

| Step | Model |
|---|---|
| finding, first live check (ENTRY-ADMINAPI-20261217) | Claude Opus 5.5, 98 of 98 assistant messages (one ended in a provider error) |
| the run in the proof folder (ENTRY-ADMINAPI-20261217-ver) | Gemini 4 Neon, 36 of 36 assistant messages |
| kind, priority, routing (PRIORITY-ENTRY-L1-20261217) | Gemini 4 Neon, 14 of 14 assistant messages |
| duplicate check, PLAN.md, fact list, the second run (steps as written), proof README, issue title and text, responses, queue item, this summary (this lane) | Claude Opus 5.5, every assistant message (116 at queue time, one ended in a provider error); no refusal fallback answered; Fable was unavailable at the start (`family.note`) |
| council: plan critique (round 1), cut passes and reader tests (rounds 2 and 3) | GPT 6.3 Astra |

## Hosts

- aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636): lane, council, style checks, authorship checks.
- aws (lab host): lane dir, proof folder, planned texts, logs, checks and the queue item.
- perf2bm (bare metal, hostname `dom0`, boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8): the second run only, under the lock. Nothing is left from this lane.
- perf3bm: read only (lock and package check before the run).
- No nested lab or VM was started.
