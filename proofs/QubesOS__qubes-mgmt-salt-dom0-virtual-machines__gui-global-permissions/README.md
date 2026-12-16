# Interface qube keeps global Admin API write access after its permissions are lowered

An attacker who controls an interface qube can still create qubes and set global properties in dom0 after you lower its global permissions in pillar. This affects users who opt into `sys-gui` or one of its variants and later lower the permission, even by removing the qube as documented and setting it up again with `ro`. Shown on Qubes OS 4.3.2 with the stock package: after the change to `ro`, `sys-gui` created a qube and set a global property through the Admin API.

The Salt state for `sys-gui` and its two variants only ever appends the qube's entries to the global policy includes in dom0. After the permission goes from `rwx` to `ro` in pillar, or is removed, the state run reports success and the old entries stay. The pillar key is `admin-global-permissions`. With `ro` in pillar before the first setup, the same call is refused (control run below).

Fix: one commit on main `e0836d5424d9` of QubesOS/qubes-mgmt-salt-dom0-virtual-machines, tree `af8ca7f581a7fdd41994033969cd7b267706592d` ([patch](0001-Remove-stale-global-permissions-of-interface-qubes.patch)). The test builds were made from commit `3a2e74eb83aa`, which has this tree. Only the commit message changed after the test builds.

## Result

Five packages were installed one after another on one Qubes OS 4.3.2 system, and the same script ran for each ([gui-permissions-test.sh](gui-permissions-test.sh)). The second step decides. It sets up `sys-gui` with the shipped pillar, lowers the permission to `ro` and applies the state again. Then `sys-gui` asks dom0 to create a qube and to set a global property.

| Package | `rwx` entries of `sys-gui` left | The two calls from `sys-gui` | Checks that fail |
|---|---|---|---|
| 4.3.19-1, the package in the Qubes OS 4.3 repository | 3 | both work | 11 of 15 |
| main `e0836d5424d9` (4.4.0) | 3 | both work | 11 of 15 |
| the fix on main, `3a2e74eb83aa` | 0 | both refused | none |
| the fix reverted, `0df0adc035a3` (same tree as main) | 3 | both work | 11 of 15 |
| the fix on release4.3, `12331ef0feb8` (4.3.19) | 0 | both refused | none |

Transcripts: [run-stock-4.3.19.log](run-stock-4.3.19.log), [run-main-4.4.0.log](run-main-4.4.0.log), [run-fix-4.4.0.log](run-fix-4.4.0.log), [run-reverted-4.4.0.log](run-reverted-4.4.0.log), [run-fix-release4.3.log](run-fix-release4.3.log).

main, after the change to `ro` and a state run with exit code 0:

```text
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: qube created-from-gui exists
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: stats_interval is 6 (was 3)
```

The fix, same step. The state run removes the three lines:

```text
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Appended 3 lines
     Started: 19:49:59.525482
    Duration: 4.608 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:49:59.530190
    Duration: 8.967 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -8,9 +8,6 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0
                   sys-gui-gpu @adminvm allow target=dom0
                   sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
                   sys-gui-gpu sys-gui-gpu allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time: 884.451 ms
exit code: 0
```

```text
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)
```

## Must keep working

Each row is one check of the script. With the fix, on main and on release4.3, all 15 pass. The last column is the result without it: the stock package, main and the fix reverted agree on every check.

| What a user does | Result with the fix | Without the fix |
|---|---|---|
| A new setup with the shipped pillar (`rwx`) | three `rwx` entries, and `sys-gui` creates a qube and sets a global property | passes |
| A dry run (`test=True`) before the change to `ro` is applied | nothing is written. Salt shows the three lines it would remove | passes |
| Changing `rwx` to `ro` and applying the state | the `rwx` entries go and the `ro` entries come. `admin.vm.List` and `admin.property.Get` work. Creating a qube and setting a global property are refused | fails |
| The other Admin API calls of `sys-gui` after that change | of 492 policy decisions (the 123 Admin API entries of the default policy, each to dom0, `sys-gui`, its client qube and another qube) exactly 66 change: the 22 global write services to dom0, `sys-gui` and the client qube | fails |
| Applying again with the pillar unchanged | no state changes | fails |
| Removing the key and applying | no global entries are left. `admin.vm.List` still works, and the three global calls are refused | fails |
| The other Admin API calls of `sys-gui` with no key | 48 more decisions change, all for global read services. The six that stay are the ones `50-gui-sys-gui.policy` grants | fails |
| Other lines in the include files: the entries of `sys-gui-gpu`, a rule of the user's own, a commented-out line, the header, the `!include` line | unchanged, as are owner (`root:qubes`) and mode (664). No extra file in `include/`. `qubes-policy-lint --include-service` exits 0 | passes |
| Setting `rwx` again | the three entries are back and both write calls work | fails |
| A value that is neither `ro` nor `rwx` | no global entries | fails |
| Applying the state while its pillar top is disabled | no global entries | fails |
| Reverting as documented (`qvm-remove`), then a new setup with `ro` | `ro` entries only, and the write calls are refused | fails |
| Changing `ro` to `rwx` | the `ro` entries go and both write calls work | fails |
| `qvm.sys-gui-gpu` and `qvm.sys-gui-vnc` | render the same two states as `qvm.sys-gui` for `rwx`, `ro` and an empty value | passes |
| A qube renamed through pillar to `sys.gui`, next to `sys-gui` | only the entries of `sys.gui` are removed | fails |

The policy decisions come from the policy engine of the installed qrexec ([policy-decisions.py](policy-decisions.py)). The three tables of the fix run are in [decisions-fix/](decisions-fix/). They also cover an interface qube that is the audio qube of its client. With `ro` and with no key, every decision for the local services is the same as with `rwx`.

## The steps of the bug report, and the control

The steps of the report on the stock 4.3.19 package ([ticket-steps.log](ticket-steps.log)). Terminal color codes are removed here, and [ticket-steps.raw.log](ticket-steps.raw.log) is the log as captured. Before `qvm-start`, [ticket-steps.sh](ticket-steps.sh) also gives `sys-gui` a longer qrexec timeout and fixed memory, as the main test does, because the test system is a virtual machine:

```text
$ cat /etc/qubes-release; rpm -q qubes-mgmt-salt-dom0-virtual-machines
Qubes release 4.3.2 (R4.3)
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch

# 1. Set up sys-gui with the shipped pillar
$ grep admin-global-permissions /srv/pillar/base/qvm/sys-gui.sls
        admin-global-permissions: 'rwx'
$ sudo qubesctl top.enable qvm.sys-gui > /dev/null
$ sudo qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ sudo qubesctl --dom0-only state.highstate > /dev/null 2>&1; echo "exit code: $?"
exit code: 0
$ sudo qubesctl top.disable qvm.sys-gui > /dev/null

# 2. Lower the permission to ro and apply the state again
$ sudo sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls
$ sudo qubesctl top.enable qvm.sys-gui > /dev/null
$ sudo qubesctl --dom0-only state.highstate 2> /dev/null | tail -n 8; echo "exit code: ${PIPESTATUS[0]}"

Summary for local
------------
Succeeded: 7 (changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 842.320 ms
exit code: 0
$ grep '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx
sys-gui @adminvm allow target=dom0
sys-gui @tag:guivm-sys-gui allow target=dom0
sys-gui sys-gui allow target=dom0

# 3. Create a qube from sys-gui
$ qvm-start sys-gui
$ echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; rc=${PIPESTATUS[1]}; echo; echo "exit code: $rc"
0 
exit code: 0
$ qvm-ls --no-spinner --fields NAME,CLASS,LABEL test
NAME  CLASS  LABEL
test  AppVM  red
```

Control, same package, with `ro` in pillar before the first setup (the first lines of [ro-first.log](ro-first.log)). No qube `test` exists afterwards:

```text
$ cat /etc/qubes-release; rpm -q qubes-mgmt-salt-dom0-virtual-machines
Qubes release 4.3.2 (R4.3)
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch

# Control: ro in pillar before the first setup
$ sudo sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls; grep admin-global-permissions /srv/pillar/base/qvm/sys-gui.sls
        admin-global-permissions: 'ro'
$ sudo qubesctl top.enable qvm.sys-gui > /dev/null
$ sudo qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ sudo qubesctl --dom0-only state.highstate > /dev/null 2>&1; echo "exit code: $?"
exit code: 0
$ sudo qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -c '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:0
/etc/qubes/policy.d/include/admin-global-ro:3
$ qvm-start sys-gui
$ echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; rc=${PIPESTATUS[1]}; echo; echo "exit code: $rc"
Request refused

exit code: 126
```

## How it was built and run

- The four test packages were built from git commits with the source steps of qubes-builderv2 for a Salt formula, and `rpmbuild` ran in a Fedora 41 container ([build-rpms.sh](build-rpms.sh), [build-rpms.log](build-rpms.log)). In each RPM the macro file has the sha256 of the file in its commit. The stock package comes from the Qubes OS repository and carries its signature (`rpm -K` in the transcript).
- [run-arms.sh](run-arms.sh) installs each package with `rpm -Uvh --oldpackage` and clears Salt's cache. Only these test builds need the cache step. They share one changelog date, so rpmbuild gives their files the same mtime. Salt's local file server keeps rendering its cached copy of a file while the mtime is unchanged. Official builds carry the date of their version commit (4.3.19: 21 Oct 2026).
- Test system: Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1, qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, Salt 3007.15, template fedora-44-xfce. dom0 follows the `current` repository, which had no update for it on 14 Dec 2026. `security-testing` offered only kernel 6.18.66-2, and this test doesn't involve the kernel.
- The system is itself a KVM guest, and KSM is on at its host. Nothing here depends on timing or memory accounting.
- Whenever a `file.replace` state runs, Salt 3007.15 on Python 3.13 prints a deprecation warning for its own `re.subn` call. The warning comes from Salt's file module, not from the pattern.

## Not covered

- `sys-gui-gpu` and `sys-gui-vnc` were rendered, not set up. They call the same macro.
- The state was applied with `qubesctl --dom0-only state.highstate`, the dom0 part of the documented `qubesctl --all state.highstate`. The in-qube part of the formula and a login to the `sys-gui` session were not run.
- Sound was not tested, because the test system has no sound device. The policy decisions for an audio client are compared instead.
- The main package (4.4.0) was installed on Qubes OS 4.3.2, not on a 4.4 system.

## Files

- [0001-Remove-stale-global-permissions-of-interface-qubes.patch](0001-Remove-stale-global-permissions-of-interface-qubes.patch): the commit.
- `run-*.log`: the five complete transcripts.
- [gui-permissions-test.sh](gui-permissions-test.sh), [policy-decisions.py](policy-decisions.py), [run-arms.sh](run-arms.sh): the test. It changes a system. Run it only in dom0 of a scratch installation.
- [build-rpms.sh](build-rpms.sh), [build-rpms.log](build-rpms.log): the build.
- [decisions-fix/](decisions-fix/): the policy decisions with `rwx`, `ro` and no key, from the fix run.
- [ticket-steps.sh](ticket-steps.sh), [ticket-steps.log](ticket-steps.log), [ticket-steps.raw.log](ticket-steps.raw.log), [ro-first.log](ro-first.log): the steps of the bug report and the control.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, commit message by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11416 -->
## Models used for each step of QubesOS/qubes-issues#11416

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 |
| verification | Gemini 4 Neon, Claude Fable 5.2 |
| review | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 (earlier); text review GPT 6.3 Astra (council rounds 1 and 3) |
| text | Claude Opus 5.5 (prose_writer.py writer, plus lane edits by Claude Opus 5.5 after rounds 1, 2 and 3) |
| plan | Claude Opus 5.5 (PLAN.md); plan critique GPT 6.3 Astra (council round 2) |
<!-- /models: QubesOS/qubes-issues#11416 -->

<!-- models: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 -->
## Models used for each step of QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U51, 14 Dec: 462 of 462 assistant messages claude-opus-5-5 in /srv/lanes/EXP-U51/out.jsonl). RESUBMIT-ATTRIB/attribution.json (generated 14 Dec 14:51 UTC) predates this PR and has no entry for it, so the steps come from the lanes' transcripts. |
| verification | Gemini 4 Neon (lane EXP-U51-ver, 14 Dec: 68 of 68 assistant messages gemini/gemini-4-neon); the end-to-end runs before and after the change on Qubes OS 4.3.2 by Claude Fable 5.2 (lane EXP-U51-01-FABLE attempts 1 and 2, 14 Dec); the proof binding re-checked by Claude Opus 5.5 in this lane (16 Dec: the PR head's macro file equals the file installed in the fix runs) |
| code | Claude Fable 5.2 wrote the patch (both edit calls on qvm/template-gui.jinja, 14 Dec 18:03:50 and 19:05:17 UTC, /srv/lanes/EXP-U51-01-FABLE/attempt-1 and attempt-2 out.jsonl); commit message by Claude Fable 5.2 and Claude Opus 5.5 in the same lane; kept unchanged in this lane (Claude Opus 5.5) |
| review | COUNCIL/EXP-U51-01-FABLE rounds 1-9 (14-15 Dec): GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2; shape round 3 on tree af8ca7f5: ship from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, pre-judges POSTJUDGE-20261214-2218-1 and POSTJUDGE-20261215-1350-1 (14-15 Dec): Claude Opus 5.5, COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 round 1 (plan, 16 Dec): GPT 6.3 Astra, 3 blocking points answered (2 accepted, 1 rejected with evidence), COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 round 2 (removal-only shape round on tree af8ca7f5, 16 Dec): GPT 6.3 Astra, ship, COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 round 3 (prose, cut-only with reader test, 16 Dec): cuts and reader by Gemini 4 Neon after GPT 6.3 Astra returned an empty answer; blocking (reader gap 3), caused by council.py pasting the critic's described edits as text; none of the critic's words is in the final text, COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102 round 4 (prose, cut-only with reader test, 16 Dec, granted by the orchestrator): GPT 6.3 Astra (cuts and reader), clean, 0 open reader points; 8 of 9 cuts taken, 1 undone to keep the "what was shown" ground |
| text | PR description by Claude Opus 5.5 through prose_writer.py (clean context); fact sheet, plan, round answers and the disclosure sentence by Claude Opus 5.5 in this lane (anthropic route, then the ai-gateway-anthropic route of the same model after a retry); wording cuts from council round 4 by GPT 6.3 Astra taken (removal and shortening only, listed in round-4/RESPONSES.md); no Gemini words in the text |
| kind judgement | [sec:low] by the finder (Claude Opus 5.5) and the verifier (Gemini 4 Neon) on 14 Dec, agreed by the pre-judge (Claude Opus 5.5, POSTJUDGE-20261214-2218-1) and kept by this lane (Claude Opus 5.5); the same tag as QubesOS/qubes-issues#11416 |
<!-- /models: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 -->
