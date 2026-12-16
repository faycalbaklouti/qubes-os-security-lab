# arkenoi/qubes-win-idd-driver#11: end-to-end test of the 16 Dec rework

[PR #11](https://github.com/arkenoi/qubes-win-idd-driver/pull/11) fixes
[issue #10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10). The testbed policy let the management qube
tag any qube `win-idd-testbed` and then open a shell in it. The window screenshot service could return a dom0 window.
This page records the test of the reworked branch on a bare-metal Qubes OS 4.3.2 machine. Three arms ran with the
same driver script.

| Arm | Code |
|---|---|
| before | `main` at `8f8725a583cc19636a9bf73dbb801a624af2e2f0` |
| after | branch head `86360ad27b45e38b263c158afebabb8565f390bf`, tree `378c69163daf419565f80035d44542234a970b2f` |
| reverted | the branch with both commits reverted, which gives the same tree as `main` |

Each arm installs the same three files from its code: the dom0/12 install script, the mgmt/10 policy and the dom0/15
install script. Their sha256 sums are at the top of each log. The packaged RPM installs none of them: no file under
`packaging/` refers to them on `main`.

## Results

| Check | before | after | reverted |
|---|---|---|---|
| `mgmt` tags `work` (an unrelated qube) `win-idd-testbed`, then opens a shell there: dom0/12 alone, mgmt/10 alone, both | allowed | `Request refused` | allowed |
| `mgmt` tags `work` `qwt-bench`, or removes a tag dom0 set on it | allowed | `Request refused` | allowed |
| `testbed` is halted and a dom0 window titled `dom0 notes about <testbed>` is open; `mgmt` asks the service for the windows of `testbed` | the dom0 window, by the rule `title-fallback(no _QUBES_VMNAME)` | nothing, exit 1 | the dom0 window |

Must keep working, with the same result in all three arms:

| Check | Result |
|---|---|
| `mgmt` tags `child` (a qube it created) `win-idd-testbed`, then opens a shell there | works |
| `mgmt` tags `child` `win-idd-subject` and removes that tag, as the upgrade harness does | works |
| `mgmt` removes `win-idd-testbed` from `child` | works |
| `mgmt` lists the tags of `testbed` and opens a shell there | works |
| With mgmt/10 alone, `mgmt` creates a qube, tags it `win-idd-testbed` and `win-idd-subject`, and removes `win-idd-subject` | works |
| The service returns the terminal of a running `testbed`, by the rule `_QUBES_VMNAME` | works |
| The service returns the window of `test-hvm`, an HVM with no OS and no GUI agent, by the rule `_QUBES_VMNAME` | works |

The window of `test-hvm` is drawn by its stubdomain and carries `_QUBES_VMNAME`, as each log shows. The end of each
log lists the qrexec decisions dom0 made for the management qube. With the branch, every call to `work` is denied.

Two facts of Qubes OS that the change relies on, in its source:

- The GUI daemon sets `_QUBES_VMNAME` on every window it creates for a qube
  ([qubes-gui-daemon, `mkwindow()`](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L431-L435)).
- qubesd tags each qube that another qube creates `created-by-<creator>`
  ([qubes-core-admin, `qubes/api/admin.py`](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L1734)).
  It refuses changes to such tags from any qube but dom0
  ([`qubes/ext/admin.py`](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/admin.py#L113-L122)).

CI's offline suites ran on `main` and on each of the two commits (`suites.txt`). All three runs gave the same result
for every suite: 100 passed and 4 failed. The 4 failing suites need PowerShell, which the test machine doesn't have.

## Environment

- Qubes OS 4.3.2 on bare metal: Xen 4.19.6, dom0 kernel 6.18.64, qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0
  4.3.15 and qubes-gui-daemon 4.3.20, with a real Xfce session in dom0. Kernel samepage merging was off in dom0.
- The log of each arm prints the package versions whenever the run takes the test lock of the host. So every check
  ran on the stock packages.
- Script 15 needs scrot and xwininfo. They were installed in dom0 from Fedora 41 packages for the run, and removed
  afterwards.
- The test qubes use the fedora-44-xfce template and have no net qube. Other tests share this host, so the logs use
  names unique to this test. Those names end in -mgmt, -victim, -child, -shot and -hvm. This page and the pull request
  use role names instead:

| Role | Name ends in | What it is |
|---|---|---|
| `mgmt` | -mgmt | the management qube; both policies are installed with `win-idd-mgmt` replaced by its name |
| `work` | -victim | an unrelated qube, with one tag set by dom0 |
| `child` | -child | created by `mgmt` through the Admin API, so qubesd tagged it `created-by-<mgmt>` (`setup.log`) |
| `testbed` | -shot | tagged `win-idd-testbed` by dom0 |
| `test-hvm` | -hvm | an HVM with no OS and no GUI agent, tagged `win-idd-testbed` by dom0 |

## How it ran

The script `driver/setup.sh` created the qubes, and `driver/rv3idd-run.sh` ran each arm as root in dom0. Every call
from `mgmt` is a real qrexec call made inside `mgmt`. Section A installs dom0/12 alone, section B mgmt/10 alone, and
section AB both. Section C installs dom0/15 for `mgmt`. Each section removes its policy files and tags before the next
one starts. In C1, a small dom0 window stands in for any dom0 window whose title names a halted testbed qube. The
script `driver/teardown.sh` removed the qubes afterwards.

The file `rendered-policy.diff` compares the policy that dom0/12 writes on `main` and on the branch. It was made with
`render12.sh`, in an empty directory with only `cat` available.

## Images

Each image is what the service returned to `mgmt`:

- `before/C1-returned.png`: the dom0 window, on `main`. Its title bar starts with `[dom0]`.
- `after/C2-returned.png`: the terminal of the running `testbed`, on the branch.
- `after/C3-returned.png`: the window of `test-hvm`, with SeaBIOS saying "No bootable device", on the branch.

The service captures the screen inside the rectangle of the window, as its header says. Other tests share the screen of
this machine, and a dialog of another test lay over these rectangles. That dialog is blurred in the two `after`
images, because it showed the qube names of that test. In the `before` image only its title bar shows. Nothing else
was edited. Full-screen captures were taken too, but they show the windows of other tests, so they are not published.

## Not covered

- No Windows guest or win-idd driver ran. The change is in dom0 policy and a dom0 service, which don't depend on the
  guest OS.
- The other install scripts of the kit were not installed. When dom0/07 is installed, its full-screen service still
  returns the whole dom0 screen, as its header says. This change doesn't touch it.
- An earlier run on `668c052e` gave the same results (`prelim-668c052e/run.log`). That head differs from the final tree
  only in comments.

## Files

- One folder for each arm, named after it: its log, and the manifests and images the service returned.
- `setup.log` and `teardown.log`: creation and removal of the test qubes.
- `suites.txt`: CI's offline suites on `main` and on each commit.
- `rendered-policy.diff` and `render12.sh`: the policy dom0/12 writes, before and after.
- `driver/`: the scripts that ran the test. Their published copies leave out the internal name of this test, in one
  comment and one log line.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and this text, and no step was done by hand.

<!-- models: arkenoi/qubes-win-idd-driver#11 -->
## Models used for each step of arkenoi/qubes-win-idd-driver#11

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB attribution.json: found in the 9-12 Dec expansion passes; no record ties the session that found it, and DEEP-ATTRIB left it unknown) |
| verification | Claude Opus 5.5: the first end-to-end run of 12 Dec (lane L7-e2e-windows, attribution.json) and this rework's runs (this lane: three arms on bare-metal Qubes OS 4.3.2, CI offline suites on main and both commits, policy render; transcript 536 assistant messages, all anthropic/claude-opus-5-5) |
| code | Claude Opus 5.5 (this lane: both commits, their messages and comments; every changed line written in this session). Replaced: the first patch 66b6a872 by Gemini 4 Neon (attribution.json, DEEP-ATTRIB) |
| review | earlier reviews: unknown (attribution.json: no pre-posting review recorded), code council RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11: round 1 (plan) GPT 6.3 Astra; round 2 (patch) Gemini 4 Neon, after GPT 6.3 Astra failed with an empty answer; round 3 (shape) GPT 6.3 Astra, ship on tree 378c6916, prose council RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-body: round 1, cut-only and reader check by GPT 6.3 Astra, clean, title council RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-title: round 1 (plan) GPT 6.3 Astra, blocking on the title's precision, answered; round 2 (prose, cut-only and reader check) GPT 6.3 Astra, clean |
| text | PR body: Claude Fable 5.1 through prose_writer.py (two clean-context runs, both claude-fable-5-1 per MODEL.txt; the second after FACTS.md got a sharper security lead); cuts and reader check by GPT 6.3 Astra; disclosure sentence and two restorations after the cuts by Claude Opus 5.5 (this lane). FACTS.md, commit messages, push.md and the proof README by Claude Opus 5.5 (this lane). PR title: Claude Opus 5.5 (this lane, 16 Dec, title council round 1), one cut by GPT 6.3 Astra (round 2). Replaced: the original title and body by Gemini 4 Neon (attribution.json) |
| kind judgement | [sec:low]: GPT 6.3 Astra and Gemini 4 Neon (SEC-KIND-SWEEP-20261214; its transcript has 72 and 129 messages), confirmed by Claude Opus 5.5 (SEC-KIND-XFAM, 14 Dec); unchanged here |
| tests | Claude Opus 5.5 (this lane: driver scripts, runs, screenshots and their blurring, proof folder) |
<!-- /models: arkenoi/qubes-win-idd-driver#11 -->

<!-- models: arkenoi/qubes-win-idd-driver#10 -->
## Models used for each step of arkenoi/qubes-win-idd-driver#10

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB attribution.json) |
| verification | Claude Opus 5.5 (12 Dec run, lane L7-e2e-windows; 16 Dec three-arm bare-metal Qubes OS 4.3.2 run on main 8f8725a5 and tree 378c6916, lane RESUBMIT-V3-arkenoi-qubes-win-idd-driver) |
| fix | Claude Opus 5.5 (PR #11 live head 1bd07fbc, tree 378c6916; replaced the first patch 66b6a872 by Gemini 4 Neon) |
| review | GPT 6.3 Astra (PR #11 plan and shape rounds), Gemini 4 Neon (PR #11 patch round) |
| kind judgement | GPT 6.3 Astra and Gemini 4 Neon (SEC-KIND-SWEEP), Claude Opus 5.5 (SEC-KIND-XFAM, PRIORITY-qubes-win-idd-driver-10): [sec:low] |
| earlier text | Gemini 4 Neon (original body), Claude Opus 5.5 (later edits) |
| plan | Claude Opus 5.5 (this lane, PLAN.md and its 16 Dec addendum) |
| plan critique | GPT 6.3 Astra (council round 2) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, model claude-opus-5-5, from FACTS.md updated to PR #11 live head; four restorations of cut facts, in the writer own words, by Claude Opus 5.5 in this lane) |
| text critique | Gemini 4 Neon via ai-gateway (round 1), GPT 6.3 Astra (rounds 3, 4 and after-11 round 1) |
<!-- /models: arkenoi/qubes-win-idd-driver#10 -->
