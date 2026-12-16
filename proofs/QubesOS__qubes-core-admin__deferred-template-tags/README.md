# A running qube's tags follow its new template before it shuts down

The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down. The qrexec policy already uses the updated tags for calls from the old system. I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. It needs an administrator to change the template of a running qube between a Whonix or Kicksecure template and another one, which only Qubes OS 4.4 allows. The early tag update isn't a security issue: only the administrator can change the template, and the same policy decisions will apply when the qube starts with that template.

The extensions update the tags before qubes-core-admin records the template in use. The fix records it first, so the tags stay as they are while the qube runs and follow the new template when it shuts down. It is one commit on QubesOS/qubes-core-admin `main` fb2b66d8 ([fix.patch](fix.patch), tree `38f107f4`).

## Result

Before each template change, every call below printed `Request refused`. After the change, while the qube still ran its old system:

| Run | `qubes-core-dom0` | Whonix-Workstation changed to Fedora: `qubes.GetDate` | Fedora qube changed to Whonix: `sdwdate-gui.ConnectCheck` | Fedora qube changed to a `kicksecure` template: `sdwdate-gui.ConnectCheck` |
|---|---|---|---|---|
| Stock | 4.4.1-1.96 as installed | answered | `y` | `y` |
| Patched | `main` fb2b66d8 plus the fix | refused | refused | refused |
| Reverted | `main` fb2b66d8 | answered | `y` | `y` |

The reverted log is the stock log line for line once timestamps and disposable names are normalized ([compare-arms.sh](scripts/compare-arms.sh)). Only the run label and the package release differ. The evaluated policy in the same runs shows one more difference. After the change in the stock run, the policy asks before the still-running Whonix-Workstation opens URLs or files in `personal`. In the patched run it refuses both, from lines 38 and 43 of the Whonix policy file.

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine, installed from the 14 Dec 2026 development image. KSM was on in the host and off in dom0. The test makes no timing or memory claims. The dom0 packages, from [00-inventory.sh.log](logs/live/00-inventory.sh.log):

```
qubes-core-dom0-4.4.1-1.96.fc41.noarch
qubes-core-dom0-linux-4.4.1-1.30.fc41.x86_64
qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64
python3-qubesadmin-4.4.3-1.64.fc41.noarch
qubes-core-admin-client-4.4.3-1.64.fc41.noarch
qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch
qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch
qubes-db-dom0-4.3.4-1.13.fc41.x86_64
xen-hypervisor-4.22.0-1.18.fc41.x86_64
6.18.66-2.qubes.33.fc41.x86_64
Python 3.13.9
```

The templates were the Whonix 18 Workstation and Gateway templates, Fedora 44 Xfce and Debian 13 Xfce. Section C gave `debian-13-xfce` the `kicksecure` feature and removed it afterwards. Only the `current` dom0 repository was enabled ([03-repos.sh.log](logs/live/03-repos.sh.log)).

The files under test are the upstream ones. These installed files have the same sha256 as on upstream `main` of qubes-core-admin fb2b66d8, qubes-core-admin-addon-whonix cc2b3689 and qubes-core-admin-addon-kicksecure a889f199:

```
4638f4d5e3529b35fcbbd81cf4888edc8739074e70964db69e86704356bf332a  qubes/vm/appvm.py
63521d545924657f5ec3ada4e67f96e29aea0b15cc91ee4455cb2c1cbb201d4e  qubeswhonix/__init__.py
4be2b3d8b5a17dd160dffca394c8402476fb5edc402043374b54a0936ca1e5bf  qubeskicksecure/__init__.py
```

Both test packages were built from the repository's `rpm_spec/core-dom0.spec.in` with rpmbuild in a Fedora 41 container ([build-rpm.sh](scripts/build-rpm.sh), [logs/build/](logs/build/)). The fix package comes from commit `02e01cde`, which is [fix.patch](fix.patch). The commit to submit has the same tree. Only its message is reworded, and it ends with the issue line.

```
4796096424dbc247f638839ca3655ee61681357617e842c4509af0e7aa35028d  qubes-core-dom0-4.4.1-1.main.fc41.noarch.rpm   (fb2b66d8a11b8d11ded97decce978ce9b18c6f28)
1c43a9f1ddcafd0e710cdefcaeaddcfe18f2fba7e96bbcb6e9e87336aa58d3b5  qubes-core-dom0-4.4.1-1.fix.fc41.noarch.rpm    (02e01cde65636af7fa705b6eee5bde6fd0b4199d, tree 38f107f496626a5c92541174a4bcc3f8f54e8b49)
```

The runs went in this order: stock, install the fix, patched, install `main`, reverted, install the fix, section G again ([run-order.txt](logs/live/run-order.txt)). Each package change restarts qubesd ([swap-to-fix.sh.log](logs/live/swap-to-fix.sh.log)).

## How to reproduce

In dom0, with a qube based on `whonix-workstation-18`, here `anon-whonix`:

```
qvm-start anon-whonix
qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
qvm-prefs anon-whonix template fedora-44-xfce
qvm-tags anon-whonix | xargs
qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
```

The first call prints `Request refused`. Without the fix, the tags lose `anon-vm` and `sdwdate-gui-client` and the second call prints the dom0 time. With the fix, both calls are refused, and the tags follow the new template when the qube shuts down. The scripts of all three runs are the same apart from two header lines ([arm-1-stock.sh](scripts/arm-1-stock.sh)). Lines starting with `policy:` evaluate the installed policy with the qrexec policy parser. The event lines list what an `admin.Events` client received. The policy evaluator and the event listener are defined at the top of the run scripts.

## Must keep working, checked in the patched run

| What | Section | Result |
|---|---|---|
| A template change of a halted qube | A5, B5 | applies at once, tags follow |
| A running qube after shutdown | A4, B4 | the tags follow the new template (in B4 with `gui-events-max-delay`), and it boots the new template |
| Change and change back while running | A3, B3, C3 | `active_template` default again, tags unchanged, no `gui-events-max-delay` left behind (stock left it at 100 in B3) |
| A second change while running | C2b | the first template stays active |
| A value that isn't a template | B1b | refused, nothing deferred |
| Named disposable | D | behaves like an app qube |
| Unnamed disposable | E | the change is still refused while it runs |
| Disposable template with a running named disposable | G | change accepted and deferred, the disposable boots the new template after restart |
| qubesd restart with a change pending | F | `active_template` kept, tags right |
| Admin API events | A2, B2 | `property-set:active_template` before `property-set:template`, as on stock; with the fix its `oldvalue` is the old template |
| qubesd journal | Z | no tracebacks |

In G3 of the patched run, the first shutdown of the named disposable took 81 s, so `qvm-shutdown` retried once after its 60 s timeout. The qubesd journal shows "Begin shutting down" at 10:12:18 and 10:13:18, and the qube halted at 10:13:39 ([g3-journal.txt](logs/live/g3-journal.txt)). The template of that disposable didn't change, and for the halted disposable template the new handler returns at once. Section G repeated alone with the fix shut it down in 12 s and 8 s ([arm-2g-repeat.sh.log](logs/live/arm-2g-repeat.sh.log)).

## Unit tests, lint and the full suite

The command was `./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py`, in a Fedora 41 container with Python 3.13.9 and pytest 8.3.4 ([unit-checkouts.sh](scripts/unit-checkouts.sh), [trees.txt](logs/unit/trees.txt)). Each run has its complete log in [logs/unit/](logs/unit/):

| Checkout | Result |
|---|---|
| `main` fb2b66d8 | 42 passed |
| `main` with only the test change | 2 failed, 40 passed |
| the fix | 42 passed |
| the fix with `qubes/vm/appvm.py` and `qubes/vm/dispvm.py` from `main` | 2 failed, 40 passed |

The failing tests are `TC_90_AppVM.test_003_template_change_running` and `TC_00_DispVM.test_007_template_change`. They show an extension-style handler getting the new template as `active_template` ([main-new-test.txt](logs/unit/main-new-test.txt)).

Lint and the full suite ran on `main` and on the fix with [ci-run.sh](scripts/ci-run.sh). black, pylint (10.00/10) and mypy pass on both. `./run-tests` ends with 14 failed, 1073 passed, 125 skipped, 3 xfailed and 36 errors on both. Both runs have the same 14 failures and 36 errors, all in storage pool tests. In both logs, 37 of them can't find a `mkfs` tool, 4 can't find an unused loop device, and 9 find a test directory that already exists. The logs are [main](logs/ci/main-fb2b66d8/tests.txt) and [fix](logs/ci/fix-02e01cde/tests.txt).

## Not covered

- Real hardware: the run used Qubes OS in a KVM virtual machine. Nothing in the change depends on hardware or timing.
- A real Kicksecure template: section C uses `debian-13-xfce` with the `kicksecure` feature set by hand, which is what the extension reads.
- GUI clients such as Qube Manager and the domains widget weren't run. In the code we read, the domains widget re-reads the template on these events, and `qubesadmin` drops its property cache on every property event.
- Qubes OS 4.3 wasn't run. It refuses to change the template of a running qube.
- Extensions outside the repositories we read that handle `property-set:template`.

## Files

- [logs/live/](logs/live/): the dom0 logs of every run, in the order above.
- [logs/unit/](logs/unit/), [logs/ci/](logs/ci/): the unit tests on four checkouts, and lint and the full suite on `main` and on the fix.
- [logs/build/](logs/build/): rpmbuild logs, source commits, trees and package hashes.
- [scripts/](scripts/): the scripts that produced them. Their host paths were shortened to `$PWD/work`, and the two container images were renamed after what they contain.

Written with AI assistance: AI models found the bug, wrote the patch, the run scripts and this page, and ran the tests in a Qubes OS 4.4.1 development system in a virtual machine and in a container, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1041 -->
## Models used for each step of QubesOS/qubes-core-admin#1041

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon (lane EXP-U36; transcript /srv/lanes/EXP-U36/out.jsonl: claude-fable-5-2 348, gemini-4-carbon 153, gemini-4-neon 102 assistant messages) |
| verification | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (lane EXP-U36-ver); live end-to-end runs and unit/CI runs by Claude Fable 5.2, and the repeat of section G with the log reading by Claude Opus 5.5 (lane EXP-U36-01-FABLE, NOTES.md); this lane re-checked the unchanged branch (Claude Opus 5.5) |
| code | Claude Fable 5.2 wrote the patch and tests (lane EXP-U36-01-FABLE, transcripts /srv/lanes/EXP-U36-01-FABLE/attempt-*/out.jsonl); the commit message was revised by Claude Opus 5.5 on the same tree; kept unchanged |
| review | EXP-U36-01-FABLE council rounds 1-7: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; shape round 5 on tree 38f107f4: ship (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), REV-1041-BEN reply council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, this lane: plan round 1 by GPT 6.3 Astra (blocking, answered); shape round 1 on tree 38f107f4 by GPT 6.3 Astra (shrink to no core-admin change, answered: no code pushed); prose round 2 cut and reader by GPT 6.3 Astra (clean), this lane, body edit: plan round 1 by Gemini 4 Neon (the GPT 6.3 Astra critic failed with empty output; blocking, 4 points answered in RESPONSES.md); prose round 2 cut and reader by GPT 6.3 Astra (clean; 12 cuts declined because they rewrite frozen fold text) |
| text | Body as posted on 15 Dec by Claude Opus 5.5 (earlier lanes), kept except for this lane's edit by Claude Opus 5.5: two sentences deleted from paragraph 2, the one-sentence disclosure, and the proof link hashes repointed; no cut taken |
| kind judgement | [bug:low] by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (COUNCIL/REV-1041-BEN-kind round 1), proposed by Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-core-admin#1041 -->

<!-- models: QubesOS/qubes-issues#11418 -->
## Models used for each step of QubesOS/qubes-issues#11418

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon (lanes EXP-U36, EXP-U36-01-FABLE; from the issue's and proof page's Models used line: the item is newer than RESUBMIT-ATTRIB/attribution.json, generated 2026-12-14T14:51Z, which has no entry for it) |
| verification | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5 (same source) |
| review | earlier: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (same source); this council: GPT 6.3 Astra (round 1 plan critique, rounds 2 and 3 cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then this lane: the disclosure form, fold markers, the fix-pointer sentences, two post-cut word changes), with cuts proposed by GPT 6.3 Astra in the council and taken by this lane; title unchanged (Claude Opus 5.5, lane REV-1041-BEN). Earlier text of the issue: Claude Opus 5.5 |
| kind judgement | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (COUNCIL/REV-1041-BEN-kind, all bug:low after ben-grande's review of #1041), applied by Claude Opus 5.5 (lane REV-1041-BEN); first filed as sec:low by the EXP-U36 lanes |
<!-- /models: QubesOS/qubes-issues#11418 -->
