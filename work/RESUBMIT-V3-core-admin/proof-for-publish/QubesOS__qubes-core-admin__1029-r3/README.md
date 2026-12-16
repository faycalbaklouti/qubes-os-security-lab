# QubesOS/qubes-core-admin#1029: qubesd refuses a netvm change while an HVM uses its emulated network card

Record of the revised pull request, 16 Dec 2026. For QubesOS/qubes-issues#6829. The live test of 14 Dec ran on the code that ships. This page names the two commits that replace the PR's commit, the checks run on each of them, and the model behind each step.

**Result: the bug reproduces on Qubes OS 4.3.2, the change turns it into a refusal with a clear error, and it comes back when the change is taken out.** A running HVM used its emulated network card. With the signed package, changing its net qube succeeded and `qvm-prefs` showed the new value, but its packets kept arriving in the old net qube, even with netvm set to none. With the change the netvm change is refused until the qube is shut down. Qubes whose traffic does follow a change can still switch while running.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Refuse netvm change while the stubdomain has a vif` (`qubes/vm/mix/net.py`, `qubes/app.py`) |
| Commit 2 | `tests: refuse netvm change while the stubdomain has a vif` (`qubes/tests/vm/mix/net.py`, `qubes/tests/app.py`) |
| Tree of commit 2 | `655b64f80aa12ca887177435cf811490ce41c748` |

Signing the commits changes their hashes but not the tree. The live package was built from an earlier tree (`fdbe8d38`) whose two files outside the tests are the same git blobs as here. Only one test line changed after the run, so the installed code is the code that ships. Both commits are in `commits.patch`.

## The live test of 14 Dec

Full record, scripts and logs: [proofs/QubesOS__qubes-core-admin__1029-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/README.md).

| HVM on its emulated card, net qube A; net qube B is the other one | Signed 4.3.55-1 | With the change | Signed 4.3.55-1 again |
|---|---|---|---|
| `qvm-prefs <hvm> netvm <B>` while it runs | exit 0. Its packets keep arriving in A (19 in 20 s), none in B. | refused, exit 1, netvm unchanged | exit 0. 17 in A, none in B. |
| `qvm-prefs <hvm> netvm ''` while it runs | exit 0. 19 packets still arrive in A. | refused, exit 1 | exit 0. 19 still arrive in A. |
| The same change while it is halted, then start it | 19 in B, none in A | 19 in B, none in A | 20 in B, none in A |
| `qubes-prefs default_netvm <B>` while it and three other qubes use the default | exit 0. The three move, its packets stay in the old net qube (19). | refused, exit 1. The default is unchanged and all four keep their traffic. | exit 0, as in the first column |

The system was a nested Qubes OS 4.3.2 with the Linux stubdomain 4.3.4-1 (Xen 4.19.6-7, KSM on in the host and off in dom0), not real hardware. The HVM is the Linux reproducer from the issue: the Fedora 44 template with `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`, which keeps only the emulated card. The patched package was the 4.3 branch (4.3.55) plus the change, built with `rpmbuild` from the repository's spec.

The decisive lines (`logs/run2/s1029-repro-stock/dom0.log` and `s1029-repro-fix/dom0.log` of the record above):

```
# signed 4.3.55-1
### 19:40:23 qvm-prefs test-hvm netvm test-fwb
    exit code 0
    test-hvm     netvm=test-fwb   ip=10.137.0.25  running  vif: backend-domid=115 state=1  
    test-hvm-dm  stubdomain vif: backend-domid=114 state=4  
  19:40:55 capture 2-after-netvm-fwb: UDP packets arriving in each net qube during 20 s, by sending qube
    in test-fwa   hvm=19
    in test-fwb   hvm=0
# with the change
### 19:49:52 qvm-prefs test-hvm netvm test-fwb
qvm-prefs: error: Cannot change netvm of test-hvm until it is shut down: its emulated network card would stay connected to the old netvm
    exit code 1
```

These kept working with the change: running PV, PVH and PV-driver HVM qubes changed to another net qube, to none and back, and their packets followed. A refused `default_netvm` change left the other qubes connected. Setting the netvm the HVM already has, and resetting it to the default, both worked. qubesd's journal had no unhandled exception in any step.

## Checks on each commit, 16 Dec

CI's commands (`./run-tests`, pylint, mypy, black `-l80`) ran in the Fedora 41 test container on the base and on each commit (`ci.md`):

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error (`failed-ids-base.txt`) | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1074 passed; the same 50 ids | clean |

The 50 ids are storage and pool tests that need loop devices, LVM or ZFS, which the container lacks.

The three arms of `test_147_netvm_change_emulated_nic` and `test_210_default_netvm_change_emulated_nic` (`arms.txt`): both fail on the base with only the tests added, pass on commit 2, and fail with the two files outside the tests reverted. The branch merges into `main` fb2b66d8 without conflict, and both test modules pass there apart from the same four pool tests the container can't run.

## Not covered

- A Windows guest and the MiniOS stubdomain.
- A paused HVM on its emulated card is now refused at once, where the change used to be deferred until it resumed. That follows from the code (the check runs before the paused branch) and was not run.
- Real hardware.

## Models used for each step

| Step | Model |
|---|---|
| Finding | users, in QubesOS/qubes-issues#6829 |
| The PR's first commit (replaced, nothing of it ships) | Claude Opus 5.5 |
| Patch (14 Dec) | Claude Fable 5.2 wrote the design, `qubes/app.py`, the check and the fix commit message; Claude Opus 5.5 wrote about 14 test lines and the docstring word "Linux", which Fable read and kept |
| Split into a fix commit and a tests commit, the tests commit message (16 Dec) | Claude Opus 5.5 |
| Live test (14 Dec) | Claude Opus 5.5 wrote the scripts and ran a first run, which failed on an earlier form of the check; Claude Fable 5.2 found the cause, ran the second run on the final code and wrote the record linked above |
| Unit arms and CI | Claude Fable 5.2 (14 Dec, the same tree); Claude Opus 5.5 (16 Dec, each commit) |
| Code review | 14 Dec, four rounds: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; 16 Dec, shape round on the final tree: GPT 6.3 Astra |
| PR text | Claude Opus 5.5, written in a clean context from the fact sheet; cut-only review: PROSE_CRITIC |
| This page | Claude Opus 5.5 |

No person checked these steps by hand.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md`, `failed-ids-base.txt`: CI's commands on the base and on each commit.
- `arms.txt`: the three arms of the new tests.
