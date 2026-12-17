# IF10-6829-REWORK: qubes-issues#6829 fix reworked so a refused change leaves every qube connected

Status: done (13 Dec 2026, 15:41 to 18:20 UTC). Every step ran on anthropic/claude-opus-5-5; no refusals, no fallback model. Nothing was posted on GitHub, mailing lists or Matrix. The proof is published in the tracker; the PR waits in the judge queue as `IF10-6829-pr-v2`. The private lab is destroyed.

## Result

The held fix (`4d7b3a58`) is reworked as qubes-core-admin commit `bae015cc`. A refused netvm change, including a refused `default_netvm` change, now leaves every qube's network as it was. Proven live in a private nested Qubes OS 4.3.2 lab on four builds of `qubes-core-dom0` (signed stock 4.3.53-1, 4.3.53 with the change, 4.3.53 with the held commit, the change reverted), and with unit tests in the repository's style. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9298af5e26c6e41857726e0dba0f547c4685f21d/proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md (tracker commit `9298af5e26c6e41857726e0dba0f547c4685f21d`; lane copy `proof/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/`). Queue manifest: `JUDGE-QUEUE/items/IF10-6829-pr-v2.json` (copy `planned/IF10-6829-pr-v2.json`).

Claims file: `QubesOS/qubes-issues#6829 IF10-6829-REWORK 2026-12-13T15:44:26Z` (line 25), next to IF10's own claim (line 17), as the same work stream.

## The change

qubes-core-admin commit `bae015cc62fccab4b6c900d9cec39c4b637082c1` on `main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (tree `2ddc1091ec53b8e293cb6739b6d182223499595d`; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; unsigned, for the judge to sign). Files: `fix/qubes-core-admin-6829-v2.patch`, `fix/qubes-core-admin-6829-v2.bundle` (branch `fix/hvm-stubdom-netvm-change`, prerequisite `d6f47cb4`). Commit message ends with `Related to QubesOS/qubes-issues#6829`.

- `qubes/vm/mix/net.py`: new `NetVMMixin.check_netvm_change(newvalue)`, which changes nothing. It holds the existing check (a running qube can't be attached to a halted netvm, `QubesVMNotStartedError`) and the emulated-card check from the held commit (`QubesVMNotHaltedError` while `/local/domain/<stubdom_xid>/device/vif` is not empty), both only when `not offline_mode and is_running()`. `on_property_pre_set_netvm` calls it first.
- `qubes/app.py`: `on_property_pre_set_default_netvm` first runs `check_netvm_change(newvalue)` for every qube on the default netvm, then runs the existing loop that fires `property-pre-set:netvm` (which detaches). +5 lines; the existing loop is untouched.
- Tests: `test_147_netvm_change_emulated_nic` in `qubes/tests/vm/mix/net.py` (goes through the real `stubdom_xid` property with `xs.read`; covers `xs.ls` returning `["0"]`, `[]` and `None`, the same netvm again, and a halted qube) and `test_210_default_netvm_change_emulated_nic` in `qubes/tests/app.py` (a running qube that sorts before a running emulated-card HVM; a refused set and a refused reset of `default_netvm` must not call `detach_network`; accepted once the card is unplugged).

Why this shape: `_setter_default_netvm` already validates every default-netvm qube before anything changes (network loops), but setters don't run for `None` or for a reset, and on `main` the reset goes through the same pre-set handler (6d07c2cf). So the all-or-nothing check is a first pass in that handler that calls the same helper as the per-qube handler. Restore-on-failure was not chosen: it would have to undo detaches and `deferred-netvm-original` features, and re-attaching can fail too.

## Unit tests and lint (`work/logs/unit.log`, `work/logs/lint.log`; scripts `work/scripts/unit.sh`, `work/scripts/lint.sh`)

| Tree | test_147 | test_210 |
|---|---|---|
| `main` d6f47cb4 + the new tests | fails | fails: `QubesVMNotHaltedError not raised` |
| held 4d7b3a58 + the new tests | fails | fails: `Expected 'detach_network' to not have been called. Called 6 times.` |
| the change bae015cc | passes | passes |
| the change reverted (git revert, tests kept) | fails | fails: `QubesVMNotHaltedError not raised` |

Wider suites (`qubes/tests/vm`, `app.py`, `api_admin.py`, `firewall.py`): 617 passed with the change, 615 on main, the same 6 environment failures on both. Lint with the upstream CI commands: black 26.12.0 `-l80` leaves the four files unchanged; pylint 4.2.0 on the whole package gives the same 5 `sphinx` import messages on main and with the change; mypy 2.4.1 the same 2 errors on both.

## Builds (`work/logs/build-rpm.log`, `work/scripts/build-rpm.sh`, `work/scripts/backport-app.py`)

| Build | sha256 |
|---|---|
| stock `qubes-core-dom0-4.3.53-1` (signed, yum.qubes-os.org r4.3 current; `rpm -K` OK in dom0) | `a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6` |
| `4.3.53-2.if10rwfix`: v4.3.53 + the change (same added and removed lines as the main commit, `fix/backport-v4.3.53.patch`) | `f15d41a6d21eb804d124e935dad2f06a0a0df604bad34801861b0f54dd4b9ca6` |
| `4.3.53-4.if10rwheld`: v4.3.53 + 4d7b3a58 (clean cherry-pick) | `d4cc24ca1a399904812f51525a84bbe84986314625593550b663bd836126def1` |
| `4.3.53-3.if10rwrevert`: the fix tree + git revert (tree identical to v4.3.53) | `38fcf7748f8bd0daf8143e1aa8be2995561a05d3ba19b5f93cf73df7df33c205` |

## Live proof (raw dom0 logs in `work/labout/logs/`, published renamed copy in the proof folder)

Private lab `if10rw` on aws3, booted from `base-20261212.qcow2`, updated to the current security-testing dom0 and VM kernel 6.18.66-2 (`work/labout/logs/00-dom0-update.log`), dom0 boot_id `f84f3606-23d9-4298-9799-d26ae361463e` for every run after the reboot into that kernel (`01-setup.sh` ran before it, on boot_id `de5e5ed4-37ba-457b-82ae-4b97ef6d693a`), Xen 4.19.6-7, xen-hvm-stubdom-linux 4.3.4-1, KSM on at L0. Lab-only settings in `work/labout/logs/00-labfix.log`.

| Run | stock | held 4d7b3a58 | with the change | change reverted |
|---|---|---|---|---|
| running emulated-card HVM, `qvm-prefs netvm test-fwb` | exit 0; next 20 s: test-fwa 19, test-fwb 0 | not run | exit 1, refused; test-fwa 19 | exit 0; test-fwa 19, test-fwb 0 |
| same HVM, `qvm-prefs netvm ''` | exit 0; test-fwa 18, guest curl 301 | not run | exit 1; test-fwa 19 | exit 0; test-fwa 18, curl 301 |
| `qubes-prefs default_netvm test-fwb` with test-a-pvh, test-b-pv, test-z-pvh and the HVM on sys-firewall | exit 0; three move (20/20/19 in test-fwb), HVM stays: 19 in sys-firewall | exit 1, but test-a-pvh and test-b-pv lost their vifs (0 packets, curl 000); test-z-pvh 19, HVM 18 | exit 1; all four keep sending through sys-firewall (19/20/19/18), curl 301 | exit 0, like stock (20/20/20 in test-fwb, HVM 19 in sys-firewall) |

Logs: `repro-{stock,fix,revert}/dom0.log`, `default-{stock,held,fix,revert}/dom0.log`. Must-keep-working list (written 16:08 UTC, before the patched runs, `proof/must-keep-working.md`) all pass with the change: PVH, PV and PV-driver HVM qubes switch test-fwa → test-fwb → none → test-fwa while running with the traffic following each step (`regress-fix/dom0.log`); an emulated-card HVM gets a new netvm while halted (`repro-fix`); `default_netvm` changes back and forth with four qubes running (`default-fix`, part 1); setting the same netvm and resetting it are accepted (part 3); unit suites as above. Swaps and `rpm -V` (only `/var/run/qubes` mode): `work/labout/logs/swap.log`, `rpmV-*.txt`; dom0 is back on the signed stock package at 17:59:34 UTC.

The published scripts are the ones that produced the logs. `work/prep_proof.py` copied them from dom0 (`work/labout/scripts`, whose sha256 matched the copies they were installed from) and applied one documented rename to scripts and logs alike (lab qube prefix to `test-`, lane path to `/root/test-6829`). The files on GitHub at `9298af5e` have the same sha256 as the lane's proof folder (checked for the README, `logs/default-fix/dom0.log` and `scripts/lab/common.sh`).

## Open PR overlap and backport (`work/logs/overlap.log`, `work/scripts/overlap.sh`)

Of the 69 open qubes-core-admin PRs, 21 touch the same files. After each of the 8 that still merge into current main (#1014, #1011, #999, #921, #901, #890, #859, #810), the commit still applies cleanly; the other 13 don't merge into main by themselves. The commit cherry-picks cleanly onto release4.3 d092db8b, whose default_netvm handler also handles reset (v4.3.53's doesn't, so only the set path was run live).

## Aborted attempts (kept in `work/labout/logs/aborted/` and in the proof's `logs/aborted/`)

- `repro-stock-attempt1-port-name-pattern`: stopped at its start. The count pattern expected port `9999`, but `tcpdump -n` prints it as `distinct` (checked in test-fwa: `-n` gives `<public-ip>.distinct`, `-nn` gives `9.9.9.9.9999`). `common.sh` now uses `-nn`.
- `repro-stock-attempt2-hvm-boot-hang`: the HVM hung in early boot after its restart (100% of one vCPU, no console output after "APIC: Switch to symmetric I/O mode setup"). The harness got `start_retry`, the test HVMs `qrexec_timeout` 300.
- `default-stock-attempt1-hvm-not-enough-memory`: the HVM could not start while sys-firewall held 3984 MB of its 4000 MB maxmem; sys-firewall maxmem was capped at 1500.
- `default-stock-attempt2-lab-overloaded`: 9 domains and 3 stubdomains on the lab's 6 vCPUs, host at load 30 of 32; sys-firewall stopped answering. `09-default.sh` now stops test-fwa and the PV-driver HVM where they aren't used.

All four ran on the stock build, before any swap.

## Observations not pursued (for the tracker)

- Stock, pre-existing: when libxl fails to detach one qube's vif during a `default_netvm` change, the loop stops with "Failed to access 'default_netvm' property" and the qubes already detached stay without network while their `netvm` shows the old value. Seen twice on stock 4.3.53-1 in the overloaded runs above (`libvirt.libvirtError: internal error: libxenlight failed to detach network device`; journals `qubesd-journal-16-53.txt` and `qubesd-journal-17-05.txt` in the two `default-stock-attempt*` folders). This change makes refusals all-or-nothing, not libxl failures. Same class as the held note's point 5. No security impact shown.
- The PV-driver HVM's stubdomain keeps a backend entry for its vif (`xl network-list` state -1) after the guest unplugs the emulated card. The frontend `device/vif` directory, which the check reads, is empty, so the change is allowed as intended.
- In part 2 of `09-default.sh` the curl line lists test-hvmpv, which `qvm-run` restarted for that curl after the script had stopped it; the entry means nothing and comes after the capture. Noted in the proof README.

## For the judges

- The brief listed the item as "Fixes QubesOS/qubes-issues#6829"; the commit and body say "Related to", as the previous judge asked and qubes-maintainer-review 0b.6 requires, because the refusal doesn't make the stubdomain follow the change. Switch only if you decide the refusal resolves the issue.
- `[sec:mid]` is proposed in `planned/pr-title.txt`; the priority judge decides.
- `not_before` is 2026-12-13T20:53Z, the next free qubes-core-admin slot (one new PR per 24 h); the held note allows this security-labelled user report to take it ahead of non-security items. Check `matrix-inbox.jsonl` for a maintainer answer after 00:25 UTC first.

## Files in this lane dir

- `SUMMARY.md`, `STATUS`
- `fix/`: the patch, the bundle, the v4.3.53 backport patch
- `planned/`: `pr-title.txt`, `pr-body.md` (42.9k characters, 5 folds, "Written with AI assistance." last), `IF10-6829-pr-v2.json`
- `proof/`: `must-keep-working.md` and the published proof folder
- `work/`: `logs/` (unit, lint, builds, overlap), `scripts/` (unit, lint, build, backport, overlap), `labout/` (raw dom0 logs, as-run lab scripts, `chain-main2.sh`), `prep_proof.py`, `make_traces.py`, `Containerfile.f41`
- `logs/cleanup-aws3.log`

## Cleanup

Private lab `if10rw` on aws3 destroyed at 18:15 UTC: QEMU pid 2123499 stopped, `/srv/e2e/if10rw` deleted, no process with the lab name left (`logs/cleanup-aws3.log`; two early counts there matched the checking command itself, the final check shows 0). dom0 was back on the signed stock package before that. The aws3 work area and the container image `localhost/if10rw-f41` are removed. No shared lab, lock or other lane's files were touched.

## Open

- Judges: sign and push `fix/hvm-stubdom-netvm-change` and open the PR (manifest `IF10-6829-pr-v2`), after the clarity, priority and maintainer-view reviews.
- QubesOS/qubes-issues#6829 stays open after the PR: making the switch work needs the stubdomain's vif to follow the netvm change (libxl and stubdomain work, which marmarek said he would likely do).
- Tracker: the stock libxl-failure observation above.
