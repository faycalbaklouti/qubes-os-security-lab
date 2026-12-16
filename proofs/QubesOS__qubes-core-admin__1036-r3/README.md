# QubesOS/qubes-core-admin#1036: a temporary firewall rule stays enforced after a suspend (live test of the commits that ship)

Untrusted software in a qube that the user restricts with firewall rules controls only that qube's own traffic. A temporary rule (`expire=`, what Qube Settings writes for "Allow full access for N min") should stop letting that traffic through at its end. After a suspend, the firewall qube kept enforcing such a rule for as long as it had left when the system went to sleep. Meanwhile `qvm-firewall list` in dom0 already showed it as ended. I showed this on Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1, and the change in QubesOS/qubes-core-admin#1036 removes the rule at the wake-up. The qube gets no more network time than the user granted: it gets the rest of it after the wake-up, so the priority is low.

**Result: confirmed with the stock package, fixed by the change, and back with the stock package installed again.** With the stock package the rule stayed in the firewall qube's QubesDB for 157.8 s after the wake-up. After the rule's end, 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube. With the change, dom0 removed it from QubesDB 1.1 s after the wake-up. With the signed package installed again, it stayed for 131.0 s.

| Run | Time asleep (S3) | Rule A had left when the system went to sleep | Rule A left the firewall qube's QubesDB | Rule A left the firewall qube's nftables | Packets only rule A allowed, reaching the upstream qube after A's end | Rule B (ends about 60 s after the wake-up) left QubesDB |
|---|---|---|---|---|---|---|
| Stock 4.3.53-1 | 205.5 s | 159.3 s | 157.8 s after the wake-up | 171.2 s after the wake-up | 655 UDP, 132 TCP SYN | 101.7 s after its end |
| With the fix (4.3.53-4.rv3ca) | 192.0 s | 146.5 s | 1.1 s after the wake-up | 29.1 s after the wake-up | 26 UDP, 5 TCP SYN | 0.1 s after its end |
| Stock 4.3.53-1 again | 177.8 s | 131.3 s | 131.0 s after the wake-up | 155.1 s after the wake-up | 238 UDP, 51 TCP SYN | 74.0 s after its end |

Evidence tier: live, on one nested Qubes OS 4.3.2 system of our own (Xen in KVM), each arm from a fresh dom0 boot. KSM was on in the host and off in dom0. The results that carry the claim differ by minutes, and nothing here rests on sub-second timing. Not run on real hardware.

## Check it yourself, and a workaround

```
# dom0; <qube> has firewall rules and sits behind sys-firewall
qvm-firewall <qube> add --before 0 accept expire=+300
systemctl suspend                     # wake the machine more than 5 minutes later
qvm-firewall <qube> list              # the temporary rule is no longer listed
qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs <qube> ip)/
```

On an affected system the last command still prints `0000 = action=accept` for the time the rule had left when the system went to sleep. Workaround until the fix is installed: after a wake-up, run `qvm-firewall --reload <qube>`. The earlier proof of this PR ran it, and the entry left QubesDB within 0.3 s: [runs/reverted-stock-labB](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/reverted-stock-labB).

## What the fix does not remove

With the fix, 26 UDP packets and 5 TCP SYNs that rule A no longer allowed still reached the upstream qube, the last one 24.7 s after the wake-up. dom0 removed the rule from the QubesDB of the firewall qube 1.1 s after the wake-up. The firewall qube removed it from its nftables 29.1 s after the wake-up (`nftwatch.log`). The fix acts in dom0 before the qubes resume. The firewall qube applies the change only once it runs again, so dom0 can't shorten that part. Without a suspend, the same firewall qube applied the end of a rule within 0.2 s (`runs/f1-plain-patched/`). So the delay comes from the firewall qube resuming on this test system. How long it takes on real hardware was not measured.

The timer set before the suspend still fires later and saves the same rules again, as every expiry does today.

## Must keep working, with the fix

| Behaviour | Check | Result |
|---|---|---|
| A temporary rule still valid at the wake-up keeps working and ends on time | rule B in `runs/f1-s3-patched/`: 66 packets to 198.51.100.78 passed between the wake-up and its end; its QubesDB entry left 0.1 s after its end | pass |
| Permanent rules after the resume | `runs/f1-s3-patched/`: 826 packets of the allowed flow after the wake-up; 0 forbidden packets in the last 237 s of the run | pass |
| Suspend and resume complete | `runs/f1-s3-patched/states-after-resume.txt`: the client, the firewall qube and the upstream qube are `Running` after the wake-up | pass |
| A halted qube whose `firewall.xml` can't be parsed doesn't stop the resume | `runs/f1-s3-patched/journal-qubesd-firewall.txt`: for the halted qube with the truncated file, qubesd logged `Failed to expire firewall rules: Premature end of data in tag rule line 1, line 1, column 36 (firewall.xml, line 1)` and the resume went on. The file stayed 35 bytes (`firewall-xml-*.txt`) | pass |
| A temporary rule without any suspend ends at its end time | `runs/f1-plain-patched/`: rules of 40 s and 70 s left QubesDB 0.0 s and 0.1 s after their ends, and nftables 0.2 s and 0.1 s after; the stock runs `f1-plain-baseline` and `f1-plain-reverted` for comparison | pass |

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` e4f81ba1 |
| Commit 1 | `tests: give the mock qubes a firewall without rules` (passes on `main`) |
| Commit 2 | `Drop expired firewall rules on resume` (9 lines in `qubes/api/internal.py`) |
| Commit 3 | `tests: drop expired firewall rules on resume` |
| Tree of commit 3 | `4207ceb7078d32d28ce309b858093929ac2214e8` |

The fix saves the firewall of every local qube that has a rule with an end time, inside the loop of `internal.SuspendPost` that already walks the qubes to resume them. Signing the commits changes their hashes but not the tree. `patch/on-main/` has the three commits. `patch/on-v4.3.53/` has the same commits cherry-picked onto tag v4.3.53, which the test package was built from. The fix hunk is the same on both, and the commits also apply to `release4.3` (d092db8b) without conflict.

Earlier runs of this PR, published in [proofs/QubesOS__qubes-core-admin__expire-on-resume](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md), tested an earlier form of the commit that saved the firewalls in a loop of its own before the resume loop. The runs on this page test the tree above.

## How the test works

- Three qubes on a clone of `fedora-44-xfce`: a client, a firewall qube that runs `qubes-firewall` and provides network to the client, and an upstream qube that provides network to the firewall qube. The client's permanent rules are `accept udp 203.0.113.10:9999`, then `drop`.
- Rule A is what Qube Settings writes for "Allow full access for N min": `accept` with an end time, here 300 s. Rule B is `accept dst4=198.51.100.78/32` with an end 405 s away, which falls about 60 s after the wake-up. Both go on top of the permanent rules.
- The client sends ten rounds per second: one UDP packet to the allowed address, one to 198.51.100.77 (allowed only by rule A), one to 198.51.100.78 (allowed by A or B), and every fifth round a TCP SYN to 198.51.100.77:80. Every packet uses a new socket, so each is a new flow.
- The upstream qube captures with tcpdump (`upstream.pcap`) and decodes the same packets. dom0 stamps each decoded line (`arrivals.log`). `pcap-check.txt` in each run compares the two records.
- dom0 logs every change of what `qvm-firewall --raw list` shows for the client (`fwlistwatch.log`), of the client's entries in the firewall qube's QubesDB (`qdbwatch.log`) and of the client's nftables chain in the firewall qube (`nftwatch.log`). `tick.log` records the sleep that dom0's kernel booked.
- The S3 run: both rules are added, 40 s later `systemctl suspend` runs in dom0 with an RTC alarm set for 45 s after rule A's end, and the test watches for 300 s after the wake-up. `L0.log` shows the lab reported as `suspended` by its emulator until the alarm woke it. The no-suspend run adds a 40 s and a 70 s rule and watches them end.
- Each arm starts from a fresh dom0 boot. A halted qube with a truncated `firewall.xml` (35 bytes, `<firewall version="2"><rules><rule>`) exists in every arm.
- The first attempt of the patched arm never reached a test. After its dom0 reboot, the passphrase for the encrypted disk was typed before the prompt was drawn, and the boot waited at the prompt (`logs/screen-patched-unlock.png`). The chain was stopped and that boot was unlocked. `unlock-lab.sh` now types the passphrase again every 45 s until the system switches to its real root. The patched and stock-again arms then ran from a fresh reboot with `chain2.sh` (`logs/chain.log`, `logs/arm-patched.log`). The stock arm ran with the first version, `tools/scripts/unlock-lab-v1.sh`.

## Packages

| Arm | Package |
|---|---|
| Stock | `qubes-core-dom0-4.3.53-1.fc41` as installed from the Qubes OS 4.3.2 image, signed |
| With the fix | `qubes-core-dom0-4.3.53-4.rv3ca.fc41`, built with `rpmbuild --nodeps` from the repository's spec file in a Fedora 41 container (`checks/build.sh`, `checks/build.log`), sha256 `40cfba62eecebe7108b78fb45db0fba9910ce78ab5b827d04195d4ddb72e77e0` |
| Stock again | the signed `qubes-core-dom0-4.3.53-1.fc41` from the `current` repository (sha256 `a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6`), installed with `rpm -U --oldpackage` |

The line "lines of this fix in internal.py" that `swap.sh` prints counts a phrase that the comment splits over two lines, so it prints 0 for both packages. The hash of `internal.py` after each swap identifies the package instead: `c95c43241bced991f99f12fa6ed6405b031198c751b59b383921963c13afb18e` is the file of v4.3.53 plus these commits (the git blob), `397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308` the signed one. `env.txt` of every run records it too.

`checks/cmp-rpm.txt` compares the built package with the signed one: `qubes/api/internal.py`, its test, one man page (build date) and the `.pyc` files differ. The file lists, scriptlets and requirements are identical.

## Unit tests and CI

- `checks/unit-arms.txt`: the new test `test_002_suspend_post_expire_firewall_rules` fails on the base (`main` e4f81ba1) with only the test files added, passes on the branch, and fails again with `qubes/api/internal.py` reverted.
- `checks/ci.md`: the repository's CI commands (pytest under `run-tests`, pylint, mypy, black `-l80`) on the base and on each of the three commits, in a Fedora 41 test container. Each commit has the failing test ids of the base (`checks/failed-ids-base.txt`: storage and pool tests that need loop devices, LVM or ZFS) and nothing else. pylint, mypy and black are clean on all three.
- `checks/merge-with-999.txt`: the branch merges with the current head of QubesOS/qubes-core-admin#999 without conflict, and `qubes/tests/api_internal.py` and `qubes/tests/firewall.py` pass on the merged tree.

## Not covered

- Real hardware.
- A wall-clock step while a temporary rule is active (for example a clock correction through the clock qube). The timer has the same blind spot there, and the fix only acts on resume.

## Files

- `runs/<run>/`: `summary.txt` and `summary.json` (computed by `tools/scripts/analyze-f1.py` from the raw logs), `L0.log`, `env.txt`, `events.log`, the watcher logs, `arrivals.log`, `upstream.pcap`, `pcap-check.txt`, snapshots of `qvm-firewall` and QubesDB, journals. The S3 runs also have `vcpu-snap.log` (CPU time of every vCPU every 5 s) and `top` logs of the three qubes.
- `logs/`: the chain, the arms with their package swaps (hashes, `rpm -K`, `rpm -V`), the preparation and the removal of the test system.
- `tools/`: every script used, with `SHA256SUMS`. `tools/tools/` runs in dom0, `tools/scripts/` on the host that runs the nested test system. They are the scripts of the earlier proof with the lab, qube and folder names changed, plus `swap.sh`, `arm.sh`, `chain.sh` and `chain2.sh`. Host names in two comments are replaced. `unlock-lab.sh` is the version that types again (patched and stock-again arms), `unlock-lab-v1.sh` the one the stock arm used. `SHA256SUMS` lists both.
- `patch/`, `checks/`: as described above.

Models used: finding by Claude Opus 5.5, verification of the first form of the commit by Claude Fable 5.2, patch by Claude Fable 5.2 (the first form and its commit message) and Claude Opus 5.5 (the save moved into the resume loop, the fixture commit, the test and one phrase of the commit message), kind and priority review by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (earlier shape rounds) and by GPT 6.3 Astra (this tree's plan, patch and shape rounds), live test of this tree, unit arms and CI by Claude Opus 5.5, the PR text by Claude Fable 5.1, this page by Claude Opus 5.5, cut-only text review and reader test by GPT 6.3 Astra.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1036 -->
## Models used for each step of QubesOS/qubes-core-admin#1036

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Opus 5.5 (lane EXP-U27, all steps) |
| first head replaced | Claude Fable 5.2 (lane EXP-U27-ver: the first form of the hook, its test and commit message) |
| patch | Claude Fable 5.2 (the first form and its commit message, 14 Dec); Claude Opus 5.5 (16 Dec: the save moved into the resume loop, the fixture commit, the test, one phrase of the commit message, the split) |
| live test | Claude Fable 5.2 (first form, 14 Dec, lane EXP-U27-ver); Claude Opus 5.5 (this tree, 16 Dec, this lane) |
| unit arms ci | Claude Opus 5.5 (16 Dec, per commit) |
| review | Gemini 4 Neon (kind and priority, lane EXP-U27-PR-GEMINI-REVIEW); 14 Dec shape rounds: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; 16 Dec: shape round 1 (shrink), plan round, patch round, shape round 3 (ship): GPT 6.3 Astra |
| text | Claude Fable 5.1 (prose_writer.py in a clean context; MODEL.txt claude-fable-5-1); cut-only round: GPT 6.3 Astra (cuts and the fresh-reader test, round 1 clean); one fact restored by the author (Claude Opus 5.5), see the round's RESPONSES.md |
| proof readme | Claude Opus 5.5 (this lane) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1036 -->
