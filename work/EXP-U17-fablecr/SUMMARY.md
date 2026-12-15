# EXP-U17-fablecr: code review of the three EXP-U17 diffs

This is a read-only review. I posted nothing, started no subagents, and changed nothing in the lane's work trees or in the shared repos. I wrote only into this directory.

It ran on `anthropic/claude-fable-5-2` (`PI_PROVIDER=anthropic`, `PI_MODEL=claude-fable-5-2`). The turn carried no refusal-fallback notice, so this is the Fable review and not a fallback.

## Verdicts

| Diff | Commit (parent) | Verdict |
|---|---|---|
| 1. qubes-mgmt-salt, `qubessalt/__init__.py` | `b3e0430f` (on `f3619c8a`) | Needs changes, small. The code does what it says and I found no regression on main. The commit message needs two corrections, and two code touch-ups are worth doing in the same revision. |
| 2. qubes-core-qrexec, `qrexec/policy/parser.py` | `2148ad7f` (on `af105736`) | Needs changes. Two requests instead of one still make the validator read a file outside the policy directory, and one case for local dom0 tools now fails. |
| 3. qubes-mgmt-salt-dom0-virtual-machines, `qvm/sys-gui-gpu.sls` | `a0751b19` (on `e0836d54`) | Correct. |

Each parent is the current upstream `main` head (`git ls-remote` against github.com/QubesOS, 2026-12-13). The qubes-core-admin and qubes-core-admin-client checkouts I read are at the upstream heads too: main `d6f47cb4` and `9bd168a0`, release4.3 `d092db8b` and `57a4b6c6`.

## What this review rests on

There are three kinds of evidence, and I keep them apart below.

Source reading. Line numbers refer to the commits named above.

My own scratch runs. I extracted the `qrexec` Python package from `af105736` and `2148ad7f` with `git archive` and imported it from small scripts on the lab build host (Python 3.12.3, boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`). The scripts drive `PolicyAdmin` and the policy parser on a temporary directory. This is not a test on a Qubes system. Scripts and output are in `probes/`; the last section says how to rerun them.

The lane's live R4.3.2 logs in `EXP-U17-rev/logs/`. I read them and quote them where they matter. I did not rerun them.

I did not judge priority or the security rating of any item.

## Diff 1: qubes-mgmt-salt, always create a fresh management DispVM

### (a) Does the old code behave the way the commit message says?

Yes for the main claim. In `qubessalt/__init__.py` on main, lines 145-148 build `disp-mgmt-<target>` cut to 31 characters, and lines 149-150 take `self.app.domains[name]` when a qube with that name exists. The class, template, `internal`, `gui`, `netvm` and `auto_cleanup` settings in lines 152-159 run only in the `except KeyError` branch, so an existing qube is used as it is. Line 162 then gives that qube allow rules for `qubes.Filecopy`, `qubes.VMShell` and `qubes.VMRootShell` to the target with `user=root` (rule text in lines 390-392). Lines 164-165 start it, and lines 187-191 copy the Salt tree with the target's rendered pillar (`pillar/combined.sls`, lines 129-132) into it. The lane's live trace `logs/f01-before.txt` shows the same on R4.3.2 with stock 4.2.4-1.

The sentence about two targets "sharing a 21-character prefix" is right about the name (10 + 21 = 31), but it does not parse as a sentence and "would" is too strong. What the code allows is this: the second worker can find the first worker's DispVM at line 150 and reuse it, so one management DispVM holds allow rules and pillars for both targets. Depending on timing it can instead fail at line 152 because the name already exists.

The message leaves out a second thing the diff fixes. The old cleanup (lines 244-247) ignores only `QubesVMNotStartedError` and `QubesDaemonNoResponseError`. Current qubesd answers a call to a qube that no longer exists with `QubesVMNotFoundError` (core-admin `qubes/api/__init__.py`, main 155-163, release4.3 117-125), which is neither of the two. That is the usual state after a failed `dispvm.start()`, because qubesd has already removed the DispVM (`qubes/vm/dispvm.py`, main 1176-1193, release4.3 1002-1010). So on main the `finally` raises "no such domain" and `run_one` (line 303) reports that instead of the real start error. This is from source reading only; no run exercised it.

### (b) Does the new code do exactly what the message says?

Yes, with small gaps at the edges.

It always creates the qube (patched lines 149-169); no lookup is left. The name is at most 22 + 1 + 8 = 31 characters and passes `validate_name` (`qubes/vm/__init__.py` 44-95 on both branches). What rules out reuse is qubesd refusing an existing name (`qubes/api/admin.py`, main 1706-1716, release4.3 1303-1306), not the random suffix. The retry matches the message. release4.3 raises `QubesValueError`. main raises `QubesVMAlreadyExistsError` (`qubes/exc.py` 78), which the client does not define, so `qubesadmin/base.py` 132-139 turns it into a plain `QubesException`. Both are caught, and a template error is re-raised because the name is then not in `app.domains`. A qube that was never started makes `kill()` raise `QubesVMNotStartedError` (`qubes/vm/qubesvm.py`, main 1989-1996, release4.3 1716-1717) and is then removed through `admin.vm.Remove` (patched lines 258-262).

The gaps:

1. `except KeyError` around the removal works only because the client's `QubesVMNotFoundError` is a subclass of `KeyError` (`qubesadmin/exc.py` 37). `VMCollection.__delitem__` (`qubesadmin/app.py` 174-176) does no local lookup, so no plain `KeyError` can come from it. Naming the exception would say what is meant.
2. Any other error from `admin.vm.Remove` leaves the `finally` and replaces the error that was on its way out, including the `SystemExit` or `KeyboardInterrupt` of an interrupted run. I can name one case, with release4.3 qubesd only: the run is interrupted in the first seconds of `dispvm.start()`. `kill()` raises `QubesVMNotStartedError`, `admin.vm.Remove` waits for the start to finish (`startup_lock`, `qubes/api/admin.py` 1370 and `qubes/vm/qubesvm.py` 1407), and then fails with `QubesVMNotHaltedError` (`qubes/app.py` 560-563; these three are release4.3 line numbers). On main qubesd `kill()` cancels the start and returns (`qubes/vm/qubesvm.py` 1987-1995), so the case does not arise there. Source reading only.
3. Between `add_new_vm` returning and `try:`, and inside `add_new_vm`, an exit signal leaves a qube that nothing reuses or removes. `auto_cleanup` is not set yet, so the boot-time `linux/aux-tools/cleanup-dispvms` skips it too. The old code had a wider window (its lines 152-159 are outside `try`), but it found the leftover again on the next run.
4. About half of the added lines exist only for the retry, and the retry does not serve the stated purpose. With 32 random bits a clash needs a qube that already has the exact name, and without the loop that one target would fail with qubesd's "already exists" error. A maintainer may ask for the loop to go. It is not wrong.

### (c) Any regression for normal use?

None found. The qubesd calls of a normal run are the same as before, minus the first lookup. The lane's live runs on R4.3.2 pass for one target and for two targets with a shared prefix in parallel (`logs/f01-after.txt`, `logs/f01-regressions.txt`). Those runs used a release4.3 build of the patch; nothing was run against main's qubesd. The lane's pylint log for the patched file lists five messages, none on a changed line (57, 98, 326, 331, 343).

Three things change, and the PR text should say so:

1. The name is now `disp-mgmt-<first 12 characters of the target>-<8 hex digits>`. Before, 21 characters of the target survived. In the checkouts I searched, the only other code that uses the old name is qubes-ansible's proxy strategy, for its own DispVM (see the follow-up below); the other hits are test fixtures. A user's own policy line or script that names `disp-mgmt-<target>` stops matching.
2. Every run now has its own set of dom0 log files instead of one set per target. main qubesd removes a qube's logs with the qube (`qubes/vm/qubesvm.py` 2576-2619 and `qubes/config.py` 117-129, added in `01e36751`). release4.3 has no such code, so a backport would let these files pile up in `/var/log/qubes`, `/var/log/xen/console` and `/var/log/libvirt/libxl`.
3. A leftover `disp-mgmt-<target>` from an earlier interrupted run is no longer picked up and cleaned by the next run.

One line is now dead: `if not dispvm.is_running():` (patched 177) is always true. It costs one qubesd call, as before.

### (d) Verdict: needs changes, small

Must change: the commit message. Rewrite the prefix sentence so that it says what happens, and say that the cleanup now also ignores `QubesVMNotFoundError` and why.

Worth doing in the same revision: catch `qubesadmin.exc.QubesVMNotFoundError` by name instead of `KeyError`, and catch `QubesVMError` there as well, so that the cleanup never replaces the original error. Consider dropping the retry loop.

For a release4.3 backport, gap 2 and the log files in (c) matter; on main they do not.

Follow-up, not part of this diff: qubes-ansible's proxy strategy uses the same name and the same lookup-then-reuse pattern (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py` 174-175 and 449-465 at `81a852b5`). I did not analyse it further.

### Files and lines read for diff 1

- Patch `patches/finding-01-qubes-mgmt-salt.patch`, all of it.
- qubes-mgmt-salt `qubessalt/__init__.py`: main `f3619c8a` whole file (418 lines); patched `b3e0430f` lines 138-182 and 248-270; the diff main against release4.3 `1dbe0784`; `git log -L` for lines 149-159 (oldest commit `0e35693`, 2016).
- qubes-core-admin-client `qubesadmin/app.py` main 65-180 and 399-455, release4.3 52-150 and 321-375; `qubesadmin/exc.py` class list on both; `qubesadmin/base.py` main 108-142; `qubesadmin/vm/__init__.py` main 116-152; `qubesadmin/backup/dispvm.py` main, outline only.
- qubes-core-admin `qubes/api/admin.py` main 1336-1352, 1700-1750, 1787-1825, release4.3 1026-1040, 1227-1322, 1356-1385; `qubes/api/__init__.py` main 140-206 and 456-545, release4.3 105-170 and 336-426; `qubes/exc.py` class list on both; `qubes/vm/qubesvm.py` main 1476-1500, 1979-2030, 2545-2622, release4.3 1397-1475 and 1709-1745; `qubes/vm/dispvm.py` main 830-851 and 1105-1195, release4.3 262-290, 685-706, 933-1012; `qubes/app.py` release4.3 556-585; `qubes/vm/__init__.py` 44-96 on both; `qubes/config.py` main 110-130; `linux/aux-tools/cleanup-dispvms` release4.3.
- Lane logs `logs/f01-before.txt`, `logs/f01-after.txt`, `logs/f01-regressions.txt`, `unit-logs/f01-unit.txt`, `unit-logs/salt-pylint.txt`.
- `git grep disp-mgmt` over every checkout under `/srv/qubes-lab/repos`.

## Diff 2: qubes-core-qrexec, include path checks in ValidateParser

### (a) Does the old code behave the way the commit message says?

Mostly yes. `PolicyAdmin._get_path` limits the file being written to the policy directory and its `include` subdirectory (`qrexec/policy/admin.py` 309-323). The include targets inside the submitted text are not limited. `ValidateParser.resolve_filepath` (`qrexec/policy/parser.py` 2168-2182) only looks the path up in the overrides and then calls `AbstractFileLoader.resolve_filepath` (1949-1970), which opens any regular file. `resolve_dirpath` (2005-2023) accepts any directory. `resolve_path` (2103-2109) joins the path to the policy directory, so an absolute path or `..` leads anywhere. The parser's error text goes back to the caller (`admin.py` 325-333).

Scratch run on main: one `policy.Replace` whose text is `!include <file outside>` is refused with an error that names the outside file and line (`.../dom0_secret.txt:1: wrong number of fields`), so the file was opened and parsed. Whether a word from the file shows up depends on the line. The lane's live trace has `/home/user/u17_dom0_secret.txt:1: invalid action: DOM0_USER_SECRET_8822` and `/etc/fstab:12: invalid action: ext4`; mine shows none. "Parser errors containing tokens" should read "that can contain".

`!include-dir .` does recurse until Python gives up with `RecursionError`. `_validate` does not catch that, so the service answers "Internal error" (`qrexec/tools/qubes_policy_admin.py` 58-75) and writes nothing. A policy file that includes itself does the same, so `!include-dir .` is not a special case.

One thing the message does not say matters for (b). An include file that no policy file references is not parsed at all. `ValidateParser.load_policy_dir` loads only the overrides whose parent is the directory being loaded (2164-2166), and an override in `include/` is loaded only when some file includes it (2171-2179). So `policy.include.Replace` accepts any text for such a file. My scratch run shows this on main and on the patched commit.

### (b) Does the new code do exactly what the message says?

No. It checks an include only when the line stands in a file that this request replaces (`if filepath not in self.overrides: return`, patched line 2176). A caller gets around that with two requests:

1. `policy.include.Replace` for a new include file whose text is `!include <file outside>`. Nothing references the file yet, so it is not parsed and is written as it is.
2. `policy.Replace` for a policy file whose text is `!include include/<that file>`. This target is inside the policy directory, so the new check passes. The nested include now comes from a file on disk and not from an override, so it is not checked, and the outside file is opened and parsed as before.

Scratch run, the same script against both commits (`probes/probe_f02.py`, output in `probes/probe_f02.out`):

| Case | main `af105736` | patched `2148ad7f` |
|---|---|---|
| A. One request, policy file includes an outside file | outside file parsed (`dom0_secret.txt:1: wrong number of fields`) | refused, "only paths inside ... are allowed" |
| B. The two requests above | request 1 accepted; request 2: outside file parsed | request 1 accepted; request 2: outside file parsed, same error text as on main |
| C. Like B, with `!include-dir <outside directory>` | outside `10-x.policy` parsed | outside `10-x.policy` parsed |
| D. One request, policy file includes itself | `RecursionError` | `RecursionError` |
| E. One request, `!include-dir .` | `RecursionError` | refused |
| F1. A file that already has an outside include, saved again unchanged | accepted | refused |
| F2. Another file saved while F1's file is there | accepted | accepted |

So what the message describes ("a Policy Admin RPC request could point an override at files outside policy_path") is still possible after the patch for a caller who may use both `policy.include.Replace` and `policy.Replace`. The shipped default policy grants both through the same include file (`policy.d/90-admin-policy-default.policy` 22-23, `include/admin-policy-rwx`). The recursion sentence is only half addressed (D).

The lane's live runs and the two new unit tests cover the one-request forms only, which is why they pass.

Smaller points. "Strictly inside policy_path" allows any depth below the policy directory, while `ToposortMixIn.save_included_path` (2259-2280) accepts only the policy directory and `include/`; the file would then hold two different rules for the same question. The new error text is modelled on that existing message.

### (c) Any regression for normal use?

One, in the area the message says keeps working. A local administrator's policy file that itself contains an outside `!include` or `!include-dir` can no longer be saved through `PolicyAdmin`, not even unchanged (F1). The dom0 tools take the same path as a remote caller. In dom0, `PolicyClient.call` runs the `policy.*` service through `/usr/bin/qrexec-client` with `DEFAULT:QUBESRPC <call> dom0` (`qrexec/policy/admin_client.py` 132-139, `qrexec/client.py` 83-98), which ends in `PolicyAdmin.handle_request` (`qrexec/tools/qubes_policy_admin.py` 58-60). So `qubes-policy-editor` on such a file would now fail when saving. I saw the refusal at the `PolicyAdmin` level in the scratch run; I did not run the dom0 tools.

Saving other files keeps working (F2, and the lane's `logs/f02-dom0-regression.txt` for `qubes-global-config` and the policy editor).

The case is rare. Upstream's lint already calls outside includes invalid; the lane's log shows `qubes-policy-lint` rc=1 on stock for such a file. The message should still say it, because after this patch the local case is stricter than the remote case the patch is aimed at.

The runtime loader `FilePolicy` is untouched, so qrexec call handling does not change.

### (d) Verdict: needs changes

1. Close the two-request route and add it as a test. In a scratch copy I changed the condition from "the line is in an override" to "the line is in an override or in any file loaded below one": a depth counter around `load_policy_file` and `load_policy_file_service`, about 20 added lines, in `probes/proto-vs-patched.diff`. With it, request 2 in B and C is refused with the "only paths inside" error and F2 still passes (`probes/proto.out`). All 12 tests of the patched `qrexec/tests/policy/admin.py` pass against it; I ran them through a small stand-in for pytest's `raises` and fixtures (`probes/mini_harness.py`), because one test file had to run against three copies of the package. This is one way to do it, checked only by that scratch run. It also refuses an override that includes a local administrator's include file which has an outside include.
2. Decide F1 on purpose. Either say in the message that a file with an outside include can no longer be saved through the policy API, or apply the check only to callers other than dom0. The service reads its caller from `QREXEC_REMOTE_DOMAIN` (`qubes_policy_admin.py` 49), and the dom0 client names `dom0` as the source in its command (`qrexec/client.py` 95). I read this in the source and did not run it.
3. Drop the recursion sentence from the message, or handle a file that includes itself as well.
4. Write "can contain" for the error text.

The lane already rates this item as hardening with no shown security impact and holds it. With the gap in (b) I would not send it in its current form.

### Files and lines read for diff 2

- Patch `patches/finding-02-qubes-core-qrexec.patch`, all of it.
- qubes-core-qrexec `qrexec/policy/parser.py`: main `af105736` lines 60-92, 1607-1830, 1864-2366; patched `2148ad7f` lines 2134-2225.
- `qrexec/policy/admin.py` main 86-360; `qrexec/policy/admin_client.py` main 20-110 and 132-148; `qrexec/client.py` main, the lines that build the command (25-32, 83-98, by grep); `qrexec/tools/qubes_policy_admin.py` main 40-75; `qrexec/tests/policy/admin.py` main 18-167 and the two new tests (patched 283-372); `policy.d/90-admin-policy-default.policy` main 16-25.
- `git grep` for `ValidateParser`, `PolicyAdmin(` and `PolicyClient` at `2148ad7f`.
- Lane logs `logs/f02-before.txt`, `logs/f02-after.txt`, `logs/f02-dom0-regression.txt`, and `work/variants/old-parser.diff`.

## Diff 3: qubes-mgmt-salt-dom0-virtual-machines, target for the ask rules

### (a) Does the old code behave the way the commit message says?

Yes. In `qvm/sys-gui-gpu.sls` on main, lines 56 and 64 set `ask user=root default_target=sys-gui-gpu`, lines 58 and 66 set `allow user=root target=sys-gui-gpu`, and lines 76-79 write one rule for target `dom0` and one for target `sys-gui-gpu` per service. Without `target=`, `Ask.evaluate` takes the offered targets from every matching allow or ask rule (`qrexec/policy/parser.py` 1288-1297 and `collect_targets_for_ask`, 1864-1933), and an answer is accepted when it is one of them (939-940).

Scratch run with the upstream parser on the rendered lines, together with the `50-config-input.policy` line that `qvm/sys-usb.sls` writes and a default deny (`probes/probe_f03.py`, `probes/probe_f03.out`): for `sys-usb -> dom0` and for `sys-usb -> sys-gui-gpu`, both services give `targets_for_ask=['dom0', 'sys-gui-gpu']` with default `sys-gui-gpu`, and the answer `allow:dom0` yields `AllowResolution target=dom0 user=root`.

Two details the message could add. Keyboard is `deny` by default (line 63), so the keyboard half applies only when the pillar sets `keyboard-action: ask`; mouse is `ask` by default (line 55). And the answer comes from the prompt in the source's GUI domain, so a user who picks dom0 there has the same effect as a GUI domain that answers `allow:dom0`.

### (b) Does the new code do exactly what the message says?

Yes. With `target=sys-gui-gpu`, `Ask.evaluate` offers only that target (1289-1293). The same scratch run with the new lines gives `targets_for_ask=['sys-gui-gpu']` with default `sys-gui-gpu`; `allow:dom0` gives `AccessDenied: target dom0 is not a valid choice`; `allow:sys-gui-gpu` gives `AllowResolution target=sys-gui-gpu user=root`. Both rule lines of each service get the new action. The allow and deny branches are unchanged. The patch applies cleanly to `e0836d54`.

No other state in the repo writes an input rule that sorts before `45-sys-gui-gpu.policy`: `qvm/sys-usb.sls` 118 and `qvm/usb-keyboard.sls` 28 both write `50-config-input.policy`.

### (c) Any regression for normal use?

None for a running sys-gui-gpu setup. The prompt still appears, with sys-gui-gpu preselected.

One choice goes away, and the PR text should name it. Today a user in `ask` mode can pick dom0 in the prompt. While `45-sys-gui-gpu.policy` exists, that is the only way to use a USB mouse in a dom0 session, for example after `qvm.sys-gui-gpu` was applied and before the reboot, or after going back with `qvm.sys-gui-gpu-detach-gpu`, which only detaches the PCI device and leaves the policy file. After the patch such a user has to remove or edit that file. In `allow` mode this is already the case.

Upstream history fits the patch. Commit `5999317` (qubes-issues #9980) added the second rule line only so that sys-gui-gpu is offered at all; its message says nothing about keeping dom0 as a choice.

### (d) Verdict: correct

It is two lines in the same form as the allow branch, and it does what the message says. For the PR text I suggest adding the keyboard default and the dom0 choice that goes away.

### Files and lines read for diff 3

- Patch `patches/finding-03-sys-gui-gpu.patch`, all of it; applied to a scratch copy of `e0836d54:qvm/sys-gui-gpu.sls` with `patch -p1`.
- qubes-mgmt-salt-dom0-virtual-machines at `e0836d54`: `qvm/sys-gui-gpu.sls` whole file (85 lines), `qvm/sys-usb.sls` 90-126, `qvm/sys-gui.sls` whole file, `qvm/usb-keyboard.sls` 1-45, `qvm/template-gui.jinja` whole file, `qvm/sys-gui-gpu-attach-gpu.sls`, `qvm/sys-gui-gpu-detach-gpu.sls`, `pillar/qvm/sys-gui-gpu.sls`; `git grep` for `default_target`, `target=` and `qubes.Input` under `qvm/`.
- History of the ask lines: `c3e00fd` (2020), `d851d62` (2022), `dc193ab` (2024), `5999317` (2025).
- qubes-core-qrexec `qrexec/policy/parser.py` main 878-968, 1240-1350, 1864-1935.

## How to rerun the scratch checks

    F=/srv/qubes-lab/runs/completion-20261212/EXP-U17-fablecr
    Q=/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work/qubes-core-qrexec
    mkdir -p $F/scratch/main $F/scratch/patched
    git -C $Q archive af105736920a03d5ad1baa4c0406c67578404d20 qrexec | tar -x -C $F/scratch/main
    git -C $Q archive 2148ad7ff66428a5c7e8fe6dd71a64521836cf33 qrexec | tar -x -C $F/scratch/patched
    python3 -B $F/probes/probe_f02.py main    $F/scratch/main
    python3 -B $F/probes/probe_f02.py patched $F/scratch/patched
    python3 -B $F/probes/probe_f03.py $F/scratch/main

For the prototype: copy `scratch/patched` to `scratch/proto`, run `python3 -B $F/probes/make_proto.py $F/scratch/proto/qrexec/policy/parser.py`, then run `probe_f02.py proto $F/scratch/proto` and `mini_harness.py $F/scratch/proto $F/scratch/patched/qrexec/tests/policy/admin.py`.

I removed the extracted package copies after the runs. The scripts, their output and the prototype diff stay in `probes/`.
