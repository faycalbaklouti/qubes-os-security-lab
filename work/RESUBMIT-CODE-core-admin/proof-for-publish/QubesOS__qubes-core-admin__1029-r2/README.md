# QubesOS/qubes-core-admin#1029: qubesd refuses a netvm change while an HVM uses its emulated network card

Live test of the revised commit, 14 Dec 2026. For QubesOS/qubes-issues#6829.

**Result: the bug reproduces on Qubes OS 4.3.2, the commit turns it into a refusal with a clear error, and it comes back when the commit is taken out.** A running HVM used its emulated network card. With the signed package, changing its net qube succeeded and `qvm-prefs` showed the new value, but its packets kept arriving in the old net qube, even with netvm set to none. With the commit the change is refused until the qube is shut down. Qubes whose traffic does follow a change can still switch while running.

| HVM on its emulated card, net qube A; net qube B is the other one | Signed 4.3.55-1 | With the commit | Signed 4.3.55-1 again |
|---|---|---|---|
| `qvm-prefs <hvm> netvm <B>` while it runs | exit 0. Its packets keep arriving in A (19 in 20 s), none in B. | refused, exit 1, netvm unchanged | exit 0. 17 in A, none in B. |
| `qvm-prefs <hvm> netvm ''` while it runs | exit 0. 19 packets still arrive in A. | refused, exit 1 | exit 0. 19 still arrive in A. |
| The same change while it is halted, then start it | 19 in B, none in A | 19 in B, none in A | 20 in B, none in A |
| `qubes-prefs default_netvm <B>` while it and three other qubes use the default | exit 0. The three move, its packets stay in the old net qube (19). | refused, exit 1. The default is unchanged and all four keep their traffic. | exit 0, as in the first column |
| `qubes-prefs --default default_netvm` in the same state | exit 0. 19 packets still arrive in the old net qube. | refused, exit 1 | exit 0. 19 still arrive. |

The refusal reads:

```
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
```

Evidence tier: live, one nested Qubes OS 4.3.2 system (Xen in KVM, KSM on in the host and off in dom0). This is a functional test and nothing here rests on timing. It was not run on real hardware.

## Who is affected

A qube runs as an HVM and its guest has no Xen PV network driver, so it uses the emulated card. The device-model stubdomain backs that card with a network interface of its own. A netvm change moves only the guest's interface. Someone who sets netvm to none to cut such a qube off, or moves it behind a VPN qube, sees the new value while the traffic still leaves through the old net qube.

The commit is a stopgap. It does not move the stubdomain's interface. It refuses the change and says to shut the qube down first.

## Check it yourself

Run this in dom0. The HVM is the Linux reproducer from the issue: the Fedora template with the PV network driver disabled.

```
qvm-create --class AppVM --template fedora-44-xfce --label orange --prop virt_mode=hvm test-hvm
qvm-prefs test-hvm kernelopts "$(qvm-prefs test-hvm kernelopts) xen_emul_unplug=ide-disks module_blacklist=xen_netfront"
qvm-start test-hvm
xl network-list test-hvm-dm          # the stubdomain's interface, connected to the net qube
qvm-prefs test-hvm netvm ''          # succeeds on an affected system
xl network-list test-hvm-dm          # still connected to the same net qube
```

With the commit, the `qvm-prefs` line prints the refusal above and the property keeps its value.

## What was tested

The commit is `Refuse netvm change while the stubdomain has a vif` on qubes-core-admin `main` 54618967, tree `655b64f80aa12ca887177435cf811490ce41c748`.

The patched package is the 4.3 branch (version 4.3.55) plus the commit as it was one step earlier, tree `fdbe8d38b4dbac4ab22501c236ff34b0548118b0`. After the live run, one line of a unit test and one sentence of the commit message changed. The two changed files outside the tests are identical in both trees (`checks/tested-tree-vs-final.txt`), so the installed code is the code of the final commit. The live run was not repeated.

The package was built with `rpmbuild` from the spec file of the repository in a Fedora 41 container. The commit applies to the 4.3 branch without conflict, and the added and removed lines outside the tests are the same as on `main` (`checks/build-rpm.log`).

The signed package is `qubes-core-dom0` 4.3.55-1 from the Qubes `current-testing` repository, and `rpm -K` reports its signature as OK. The system's own package is 4.3.53-1 from `current`. The test put it back at the end.

The system is Qubes OS 4.3.2 with Xen 4.19.6-7, the Linux stubdomain 4.3.4-1 and dom0 kernel 6.18.66-2.

The HVM under test runs the Fedora 44 template with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`. It keeps only the emulated rtl8139 card and takes its address from the stubdomain's DHCP server, the way an OS without Xen PV drivers does (`scripts/guest-setup.sh`). It sends one UDP packet per second to <public-ip> port 9999. A count in the table is the number of those packets that tcpdump saw arriving in a net qube during 20 seconds. The steps are in `scripts/s1029.sh` and `scripts/chainA2.sh`.

| Name in the logs | Role |
|---|---|
| `test-hvm` | the HVM on its emulated card |
| `test-fwa`, `test-fwb` | net qubes A and B |
| `test-hvmpv` | an HVM whose guest has the PV network driver |
| `test-apvh`, `test-zpvh`, `test-bpv` | two PVH qubes and one PV qube |

## Must keep working

These results are with the patched package (`logs/run2/s1029-regress-fix/`, `logs/run2/s1029-default-fix/`).

| Behaviour | Result |
|---|---|
| A running PV qube changes to net qube B, to none and back to A | pass. Exit 0 each time, and its packets follow (15 in B, none, 15 in A, per 15 s). |
| The same for a running PVH qube | pass (14, none, 14) |
| The same for a running HVM with the PV network driver. Its stubdomain has no interface left | pass (15, none, 15) |
| `default_netvm` changes and changes back while PV, PVH and PV-driver HVM qubes run on it | pass. Exit 0 both ways, and the packets of all four follow. |
| A refused `default_netvm` change leaves the other qubes connected | pass. After the refusal all four still send through the old net qube (20, 20, 19 and 19 packets in 20 s). |
| For the HVM on its emulated card: setting the netvm it already has, and resetting netvm to the default | pass, exit 0 both |
| The same HVM changes its netvm while halted | pass (the table above) |
| qubesd's journal | no unhandled exception in any step |
| The repository's tests and lint on the final commit (`checks/`) | Both new tests fail without the change and pass with it. 1074 tests pass against 1072 on `main`, with the same 50 failing or erroring test ids on both, which are storage and pool tests the container can't run. pylint, mypy and black are clean. |

## A first run failed, and why that matters for 4.3

An earlier form of the check also asked the hypervisor connection whether it is Xen. That attribute exists on `main` and not on the 4.3 branch. The package built from it made every netvm change of a running qube fail, for PV and PVH qubes too (`logs/run1-failed/`):

```
qubesd: AttributeError: 'VMMConnection' object has no attribute 'is_xen'
```

The unit tests and the CI commands run on `main` and could not see this. The check now uses only what both branches have, and the run above is on the final code.

## Not covered

- Real hardware.
- A Windows guest. The HVM here is the Linux reproducer the maintainers asked for.
- The MiniOS stubdomain. The Linux stubdomain removes its interface when the guest's PV driver unplugs the emulated card, which is why HVMs with PV drivers are not refused.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit tests and the repository's CI commands ran on `main`.
- The arms with the signed package ran the issue's scenario and the `default_netvm` case, not the must-keep-working list.

## Files

- `patch/` has the final commit on `main`, and the commit as it was built into the tested package on the 4.3 branch.
- `logs/run2/` has every arm of the run on the final code, with the tcpdump output of each capture, and `chainA2.log` with the package swaps and file hashes.
- `logs/run1-failed/` has the patched arms of the failed first run and the lines from qubesd's journal.
- `checks/` has the package build, the comparison of the tested and the final commit, the unit-test arms and the CI results for `main` and for the final commit.
- `scripts/` has every script used.

The qubes were throwaway qubes on a shared test system. In the copies here their names start with `test-`, and the names of the build machine and of the working directory are replaced. Nothing else in the logs and scripts is changed.

Models used: finding by users (the issue is theirs) and reproduction by Claude Opus 5.5, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
